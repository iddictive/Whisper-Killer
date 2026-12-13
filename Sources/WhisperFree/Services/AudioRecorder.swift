import AVFoundation
import Combine
import CoreAudio

// AVAudioEngine startup may block inside CoreAudio, so AppState can start it off
// the main thread. Published UI state is bridged back through updateObservableState.
final class AudioRecorder: ObservableObject, @unchecked Sendable {
    @Published var audioLevels: [Float] = Array(repeating: 0, count: 30)
    @Published var isRecording = false
    @Published var recordingDuration: TimeInterval = 0
    @Published var error: String?
    @Published var isTooQuiet = false
    @Published var isTooNoisy = false
    @Published var isMicrophoneDenied = false
    private(set) var lastStopFailureMessage: String?

    private var audioEngine: AVAudioEngine?
    private var audioRecorder: AVAudioRecorder?
    private var audioFile: AVAudioFile?
    private var pcmBufferCallback: ((AVAudioPCMBuffer) -> Void)?
    private var recordingURL: URL?
    private var timer: Timer?
    private var startTime: Date?
    private let levelHistoryCount = 30
    private var recentLevels: [Float] = []
    private var smoothedDisplayLevel: Float = 0
    private var estimatedNoiseFloorDb: Float = -55
    private var recordingPeak: Float = 0
    private let minimumCapturedSignalPeak: Float = 0.0001
    
    // Lightweight monitor mode (for Settings live meter)
    private var monitorEngine: AVAudioEngine?
    @Published var isMonitoring = false

    var currentRecordingURL: URL? { recordingURL }

    private func updateObservableState(_ update: @escaping () -> Void) {
        if Thread.isMainThread {
            update()
        } else {
            DispatchQueue.main.sync(execute: update)
        }
    }

    @discardableResult
    func startRecording(
        inputDeviceID: String? = nil,
        onPCMBuffer: ((AVAudioPCMBuffer) -> Void)? = nil
    ) -> Bool {
        // Stop monitor mode if active (avoid two engines on same mic)
        stopMonitoring()
        pcmBufferCallback = onPCMBuffer

        updateObservableState {
            self.error = nil
            self.lastStopFailureMessage = nil
            self.isTooQuiet = false
            self.isTooNoisy = false
            self.isMicrophoneDenied = false
            self.recentLevels.removeAll()
            self.resetLevelTracking()
        }
        
        // 1. Check Microphone Permissions
        let status = AVCaptureDevice.authorizationStatus(for: .audio)
        
        switch status {
        case .authorized:
            return proceedWithRecording(inputDeviceID: inputDeviceID, requiresPCMStream: onPCMBuffer != nil)
        case .notDetermined:
            pcmBufferCallback = nil
            updateObservableState {
                self.error = "Allow microphone access, then start recording again."
            }
            return false
        case .denied, .restricted:
            pcmBufferCallback = nil
            handlePermissionDenied()
            return false
        @unknown default:
            pcmBufferCallback = nil
            handlePermissionDenied()
            return false
        }
    }

    private func handlePermissionDenied() {
        updateObservableState {
            self.isMicrophoneDenied = true
            self.error = "Microphone access denied. Please enable it in System Settings → Privacy & Security."
        }
    }

    private func proceedWithRecording(inputDeviceID: String?, requiresPCMStream: Bool) -> Bool {
        if requiresPCMStream || inputDeviceID != nil {
            if proceedWithAudioEngineRecording(inputDeviceID: inputDeviceID) {
                return true
            }
            // If custom device or AVAudioEngine failed, fall back cleanly to system default AVAudioRecorder.
            pcmBufferCallback = nil
        }
        return proceedWithSystemAudioRecorder(inputDeviceID: inputDeviceID)
    }

    private func proceedWithSystemAudioRecorder(inputDeviceID: String?) -> Bool {
        if inputDeviceID != nil {
            print("whisper_debug: Custom input selection is ignored by AVAudioRecorder backend; using system default input")
        }

        let tempDir = FileManager.default.temporaryDirectory
        let url = tempDir.appendingPathComponent("whisperkiller_\(UUID().uuidString).wav")

        let fileSettings: [String: Any] = [
            AVFormatIDKey: kAudioFormatLinearPCM,
            AVSampleRateKey: 16000,
            AVNumberOfChannelsKey: 1,
            AVLinearPCMBitDepthKey: 16,
            AVLinearPCMIsFloatKey: false,
            AVLinearPCMIsBigEndianKey: false,
            AVLinearPCMIsNonInterleaved: false
        ]

        let recorder: AVAudioRecorder
        do {
            recorder = try AVAudioRecorder(url: url, settings: fileSettings)
        } catch {
            updateObservableState {
                self.error = "Failed to create audio recorder: \(error.localizedDescription)"
            }
            try? FileManager.default.removeItem(at: url)
            return false
        }

        recorder.isMeteringEnabled = true
        guard recorder.prepareToRecord(), recorder.record() else {
            updateObservableState {
                self.error = Self.inputUnavailableMessage
            }
            recorder.stop()
            try? FileManager.default.removeItem(at: url)
            return false
        }

        updateObservableState {
            self.audioRecorder = recorder
            self.recordingURL = url
            self.startTime = Date()
            self.isRecording = true
            self.timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self, weak recorder] _ in
                guard let self, let recorder, let start = self.startTime else { return }
                recorder.updateMeters()

                let level = self.normalizedMeterLevel(fromDecibels: recorder.averagePower(forChannel: 0))
                let peak = self.normalizedMeterLevel(fromDecibels: recorder.peakPower(forChannel: 0))
                self.recordingPeak = max(self.recordingPeak, peak)
                self.recordingDuration = Date().timeIntervalSince(start)
                self.audioLevels.append(level)
                if self.audioLevels.count > self.levelHistoryCount {
                    self.audioLevels.removeFirst()
                }

                self.recentLevels.append(level)
                if self.recentLevels.count > 20 { self.recentLevels.removeFirst() }

                if self.recentLevels.count >= 10 {
                    let avg = self.recentLevels.reduce(0, +) / Float(self.recentLevels.count)
                    self.isTooQuiet = avg < 0.02
                    self.isTooNoisy = avg > 0.99
                }
            }
        }

        print("whisper_debug: AVAudioRecorder started successfully at \(url.path)")
        return true
    }

    private func proceedWithAudioEngineRecording(inputDeviceID: String?) -> Bool {
        let engine = AVAudioEngine()
        let inputNode = engine.inputNode

        if !configureInputDevice(inputDeviceID: inputDeviceID, inputNode: inputNode) {
            cleanupFailedStart(engine: engine, inputNode: inputNode, tapInstalled: false)
            return false
        }

        let outputFormat = inputNode.outputFormat(forBus: 0)
        let inputFormat = inputNode.inputFormat(forBus: 0)
        let recordingFormat = (outputFormat.sampleRate > 0 && outputFormat.channelCount > 0) ? outputFormat : inputFormat
        print("whisper_debug: Input Node Format - Input: \(inputFormat), Output: \(outputFormat)")

        if recordingFormat.sampleRate == 0 || recordingFormat.channelCount == 0 {
            print("❌ Error: Input node has invalid hardware format: \(recordingFormat)")
            updateObservableState {
                self.error = Self.inputUnavailableMessage
            }
            cleanupFailedStart(engine: engine, inputNode: inputNode, tapInstalled: false)
            return false
        }

        // Create temp file for recording
        let tempDir = FileManager.default.temporaryDirectory
        let url = tempDir.appendingPathComponent("whisperkiller_\(UUID().uuidString).wav")

        // Processing format: 16kHz mono float32 (for real-time buffer conversion)
        guard let targetFormat = AVAudioFormat(
            commonFormat: .pcmFormatFloat32,
            sampleRate: 16000,
            channels: 1,
            interleaved: false
        ) else {
            updateObservableState {
                self.error = "Failed to create audio format"
            }
            cleanupFailedStart(engine: engine, inputNode: inputNode, tapInstalled: false)
            return false
        }

        var converter: AVAudioConverter? = AVAudioConverter(from: recordingFormat, to: targetFormat)
        var converterInputFormat: AVAudioFormat = recordingFormat
        if converter == nil {
            print("❌ Error: Failed to create converter from \(recordingFormat) to \(targetFormat)")
            updateObservableState {
                self.error = "Audio format mismatch: \(Int(recordingFormat.sampleRate))Hz to 16kHz"
            }
            cleanupFailedStart(engine: engine, inputNode: inputNode, tapInstalled: false)
            return false
        }

        // File format: 16kHz mono 16-bit integer PCM (required by whisper-cli)
        let fileSettings: [String: Any] = [
            AVFormatIDKey: kAudioFormatLinearPCM,
            AVSampleRateKey: 16000,
            AVNumberOfChannelsKey: 1,
            AVLinearPCMBitDepthKey: 16,
            AVLinearPCMIsFloatKey: false,
            AVLinearPCMIsBigEndianKey: false,
            AVLinearPCMIsNonInterleaved: false
        ]
        
        do {
            let file = try AVAudioFile(forWriting: url, settings: fileSettings)
            updateObservableState {
                self.audioFile = file
                self.recordingURL = url
            }
            print("whisper_debug: Audio file created at \(url.path)")
        } catch {
            updateObservableState {
                self.error = "Failed to create audio file: \(error.localizedDescription)"
            }
            cleanupFailedStart(engine: engine, inputNode: inputNode, tapInstalled: false)
            return false
        }

        var framesCaptured: Int64 = 0
        // Pass format: nil so CoreAudio delivers buffers in the node's live output format (avoids silent taps after device switching).
        inputNode.installTap(onBus: 0, bufferSize: 1024, format: nil) { [weak self] buffer, _ in
            guard let self = self else { return }

            framesCaptured += Int64(buffer.frameLength)
            if framesCaptured % 100 == 0 {
                print("whisper_debug: Captured \(framesCaptured) frames so far...")
            }

            // Calculate level for visualization
            let level = self.calculateLevel(buffer: buffer)

            // Peak detection across all available channels (supports multi-channel USB/audio interfaces)
            let frames = Int(buffer.frameLength)
            var maxPeak: Float = 0
            if let floatChannels = buffer.floatChannelData {
                let channelCount = Int(buffer.format.channelCount)
                for ch in 0..<channelCount {
                    let data = floatChannels[ch]
                    for i in 0..<frames {
                        let sample = abs(data[i])
                        if sample > maxPeak { maxPeak = sample }
                    }
                }
            }
            self.recordingPeak = max(self.recordingPeak, maxPeak)

            if framesCaptured % 100 == 0 {
                print("whisper_debug: Frames: \(framesCaptured), Peak: \(maxPeak), Level: \(level)")
                if maxPeak > 0.0001 {
                    print("whisper_debug: 🔊 SIGNAL DETECTED (via Peak)")
                }
            }

            DispatchQueue.main.async {
                self.audioLevels.append(level)
                if self.audioLevels.count > self.levelHistoryCount {
                    self.audioLevels.removeFirst()
                }

                // Quality alerts logic (sliding window)
                self.recentLevels.append(level)
                if self.recentLevels.count > 20 { self.recentLevels.removeFirst() }

                if self.recentLevels.count >= 10 {
                    let avg = self.recentLevels.reduce(0, +) / Float(self.recentLevels.count)
                    self.isTooQuiet = avg < 0.02
                    self.isTooNoisy = avg > 0.99
                }
            }

            // Lazily refresh converter if the live tap format differs from the initial format.
            if buffer.format != converterInputFormat {
                converter = AVAudioConverter(from: buffer.format, to: targetFormat)
                converterInputFormat = buffer.format
            }
            guard let activeConverter = converter else { return }

            let inputRate = max(buffer.format.sampleRate, 1)
            let frameCount = AVAudioFrameCount(
                ceil(Double(buffer.frameLength) * targetFormat.sampleRate / inputRate)
            ) + 32
            guard let convertedBuffer = AVAudioPCMBuffer(
                pcmFormat: targetFormat,
                frameCapacity: max(frameCount, 1)
            ) else { return }

            activeConverter.reset()
            var didProvideInput = false
            var conversionError: NSError?
            let status = activeConverter.convert(to: convertedBuffer, error: &conversionError) { _, outStatus in
                if didProvideInput {
                    outStatus.pointee = .noDataNow
                    return nil
                }
                didProvideInput = true
                outStatus.pointee = .haveData
                return buffer
            }

            if (status == .haveData || status == .inputRanDry) && convertedBuffer.frameLength > 0 {
                if let file = self.audioFile {
                    do {
                        try file.write(from: convertedBuffer)
                    } catch {
                        print("❌ Error writing to audio file: \(error)")
                    }
                }
                self.pcmBufferCallback?(convertedBuffer)
            } else if status == .error {
                print("❌ Conversion error: \(conversionError?.localizedDescription ?? "Unknown")")
            }
        }

        do {
            engine.prepare()
            try engine.start()
            updateObservableState {
                self.audioEngine = engine
                self.startTime = Date()
                self.isRecording = true
            }
            print("whisper_debug: Audio engine started successfully. Input device enabled.")

            // Update duration timer
            updateObservableState {
                self.timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
                    guard let self = self, let start = self.startTime else { return }
                    self.recordingDuration = Date().timeIntervalSince(start)
                }
            }
            return true
        } catch {
            print("whisper_debug: Failed to start audio engine: \(error)")
            updateObservableState {
                self.error = "Failed to start recording: \(error.localizedDescription)"
            }
            cleanupFailedStart(engine: engine, inputNode: inputNode, tapInstalled: true)
            return false
        }
    }

    private func normalizedMeterLevel(fromDecibels decibels: Float) -> Float {
        guard decibels.isFinite else { return 0 }
        let clamped = min(max(decibels, -60), 0)
        return pow(10, clamped / 40)
    }

    private func configureInputDevice(inputDeviceID: String?, inputNode: AVAudioInputNode) -> Bool {
        let requestedDeviceID = inputDeviceID.flatMap { findDeviceID(uniqueID: $0) }
        if inputDeviceID != nil && requestedDeviceID == nil {
            print("whisper_debug: Selected input device is no longer available; falling back to system default")
        }

        guard let defaultDeviceID = Self.defaultInputDeviceID() else {
            updateObservableState {
                self.error = "No system input microphone found. Check Sound Settings -> Input."
            }
            return false
        }

        let primaryDeviceID = requestedDeviceID ?? defaultDeviceID
        if setInputDevice(primaryDeviceID, inputNode: inputNode) {
            return true
        }

        guard primaryDeviceID != defaultDeviceID else {
            updateObservableState {
                self.error = Self.inputUnavailableMessage
            }
            return false
        }

        print("whisper_debug: Falling back to system default input device after selected device failed")
        if setInputDevice(defaultDeviceID, inputNode: inputNode) {
            return true
        }

        updateObservableState {
            self.error = Self.inputUnavailableMessage
        }
        return false
    }

    private func setInputDevice(_ deviceID: AudioDeviceID, inputNode: AVAudioInputNode) -> Bool {
        guard Self.deviceHasInputChannels(deviceID) else {
            print("whisper_debug: CoreAudio device \(deviceID) has no input channels")
            return false
        }

        guard let audioUnit = inputNode.audioUnit else {
            print("whisper_debug: Input node has no audio unit")
            return false
        }

        var mutableDeviceID = deviceID
        let status = AudioUnitSetProperty(
            audioUnit,
            kAudioOutputUnitProperty_CurrentDevice,
            kAudioUnitScope_Global,
            0,
            &mutableDeviceID,
            UInt32(MemoryLayout<AudioDeviceID>.size)
        )

        if status != noErr {
            print("whisper_debug: Failed to bind input device \(deviceID): \(status)")
            return false
        }

        print("whisper_debug: Bound input device \(deviceID) \(Self.deviceDebugDescription(deviceID))")
        return true
    }

    private func cleanupFailedStart(engine: AVAudioEngine, inputNode: AVAudioInputNode, tapInstalled: Bool) {
        if engine.isRunning {
            engine.stop()
        }
        if tapInstalled {
            inputNode.removeTap(onBus: 0)
        }
        var failedURL: URL?
        updateObservableState {
            failedURL = self.recordingURL
            self.audioEngine = nil
            self.audioRecorder = nil
            self.audioFile = nil
            self.recordingURL = nil
            self.isRecording = false
            self.recordingDuration = 0
            self.audioLevels = Array(repeating: 0, count: self.levelHistoryCount)
            self.recentLevels.removeAll()
            self.resetLevelTracking()
        }
        if let failedURL {
            try? FileManager.default.removeItem(at: failedURL)
        }
    }

    func stopRecording() -> (URL?, TimeInterval) {
        lastStopFailureMessage = nil
        timer?.invalidate()
        timer = nil
        
        if let engine = audioEngine {
            if engine.isRunning {
                engine.stop()
            }
            engine.inputNode.removeTap(onBus: 0)
        }
        if let recorder = audioRecorder {
            recorder.stop()
        }
        
        audioEngine = nil
        audioRecorder = nil
        audioFile = nil
        isRecording = false

        let duration = recordingDuration
        let peak = recordingPeak
        recordingDuration = 0
        audioLevels = Array(repeating: 0, count: levelHistoryCount)
        isTooQuiet = false
        isTooNoisy = false
        recentLevels.removeAll()
        resetLevelTracking()

        // Return nil if recording was too short (< 0.3s)
        guard duration >= 0.3 else {
            print("whisper_debug: Recording too short (\(duration)s)")
            if let url = recordingURL {
                try? FileManager.default.removeItem(at: url)
            }
            return (nil, 0)
        }

        if let url = recordingURL {
            let attributes = try? FileManager.default.attributesOfItem(atPath: url.path)
            let size = attributes?[.size] as? Int64 ?? 0
            print("whisper_debug: Recording stopped. File size: \(size) bytes, duration: \(duration)s")

            guard Self.hasReadableAudioFrames(at: url) else {
                print("whisper_debug: Recording file contains no readable audio frames")
                lastStopFailureMessage = Self.noMicrophoneInputMessage
                try? FileManager.default.removeItem(at: url)
                return (nil, 0)
            }

            guard peak >= minimumCapturedSignalPeak else {
                print("whisper_debug: Recording captured no input signal (peak: \(peak))")
                lastStopFailureMessage = Self.noMicrophoneInputMessage
                try? FileManager.default.removeItem(at: url)
                return (nil, 0)
            }
        }

        return (recordingURL, duration)
    }

    private static func hasReadableAudioFrames(at url: URL) -> Bool {
        guard let file = try? AVAudioFile(forReading: url) else { return false }
        return file.length > 0
    }

    private static let noMicrophoneInputMessage = "No microphone input detected. Check the selected microphone, microphone permission, or whether another app is using the input."

    // MARK: - Monitor Mode (lightweight, no file writing)
    
    func startMonitoring() {
        guard !isMonitoring && !isRecording else { return }
        
        // Ensure clean state
        stopMonitoring()
        
        let status = AVCaptureDevice.authorizationStatus(for: .audio)
        guard status == .authorized else {
            print("whisper_debug: Cannot monitor - mic not authorized (status: \(status.rawValue))")
            return
        }
        
        let engine = AVAudioEngine()
        let inputNode = engine.inputNode
        let format = inputNode.outputFormat(forBus: 0)
        
        guard format.sampleRate > 0 else {
            print("whisper_debug: Cannot monitor - invalid sample rate")
            return
        }
        
        print("whisper_debug: Starting monitor mode. Format: \(format)")
        
        inputNode.installTap(onBus: 0, bufferSize: 1024, format: format) { [weak self] buffer, _ in
            guard let self = self else { return }
            let level = self.calculateLevel(buffer: buffer)
            
            DispatchQueue.main.async {
                self.audioLevels.append(level)
                if self.audioLevels.count > self.levelHistoryCount {
                    self.audioLevels.removeFirst()
                }
                
                self.recentLevels.append(level)
                if self.recentLevels.count > 20 { self.recentLevels.removeFirst() }
                
                if self.recentLevels.count >= 10 {
                    let avg = self.recentLevels.reduce(0, +) / Float(self.recentLevels.count)
                    self.isTooQuiet = avg < 0.02
                    self.isTooNoisy = avg > 0.95
                }
            }
        }
        
        do {
            engine.prepare()
            try engine.start()
            
            DispatchQueue.main.async {
                self.monitorEngine = engine
                self.isMonitoring = true
                self.audioLevels = Array(repeating: 0, count: self.levelHistoryCount)
                self.recentLevels.removeAll()
                self.isTooQuiet = false
                self.isTooNoisy = false
                self.resetLevelTracking()
                print("whisper_debug: Monitor mode started successfully")
            }
        } catch {
            print("whisper_debug: Failed to start monitor: \(error)")
            inputNode.removeTap(onBus: 0)
        }
    }
    
    func stopMonitoring() {
        if let engine = monitorEngine {
            engine.stop()
            engine.inputNode.removeTap(onBus: 0)
            monitorEngine = nil
        }
        
        if isMonitoring {
            DispatchQueue.main.async {
                self.isMonitoring = false
                self.audioLevels = Array(repeating: 0, count: self.levelHistoryCount)
                self.recentLevels.removeAll()
                self.isTooQuiet = false
                self.isTooNoisy = false
                self.resetLevelTracking()
                print("whisper_debug: Monitor mode stopped")
            }
        }
    }

    func cleanup() {
        audioRecorder?.stop()
        audioRecorder = nil
        if let url = recordingURL {
            try? FileManager.default.removeItem(at: url)
        }
        recordingURL = nil
    }

    private func calculateLevel(buffer: AVAudioPCMBuffer) -> Float {
        guard let channelData = buffer.floatChannelData?[0] else { return 0 }
        let frames = Int(buffer.frameLength)
        guard frames > 0 else { return 0 }
        
        var sumSquares: Float = 0
        for i in 0..<frames {
            let sample = channelData[i]
            sumSquares += sample * sample
        }
        
        let rms = sqrt(sumSquares / Float(frames))
        let safeRms = max(rms, 1e-7)
        let levelDb = 20 * log10(safeRms)

        // Update the estimated noise floor only near the quiet end so speech does not
        // drag the baseline upward and compress the meter into saturation.
        let noiseTrackingThreshold = estimatedNoiseFloorDb + 8
        if levelDb < noiseTrackingThreshold {
            estimatedNoiseFloorDb = min(max((estimatedNoiseFloorDb * 0.92) + (levelDb * 0.08), -70), -38)
        }

        let gateDb = estimatedNoiseFloorDb + 6
        let speechCeilingDb: Float = -12
        let normalized = max(0, min((levelDb - gateDb) / (speechCeilingDb - gateDb), 1))
        let shapedLevel = sqrt(normalized)

        let smoothing: Float = shapedLevel > smoothedDisplayLevel ? 0.35 : 0.18
        smoothedDisplayLevel += (shapedLevel - smoothedDisplayLevel) * smoothing

        if smoothedDisplayLevel < 0.015 {
            smoothedDisplayLevel = 0
        }

        return smoothedDisplayLevel
    }

    private func resetLevelTracking() {
        smoothedDisplayLevel = 0
        estimatedNoiseFloorDb = -55
        recordingPeak = 0
    }

    private func findDeviceID(uniqueID: String) -> AudioDeviceID? {
        var propertyAddress = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDevices,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        
        var dataSize: UInt32 = 0
        AudioObjectGetPropertyDataSize(AudioObjectID(kAudioObjectSystemObject), &propertyAddress, 0, nil, &dataSize)
        
        let deviceCount = Int(dataSize) / MemoryLayout<AudioDeviceID>.size
        var deviceIDs = [AudioDeviceID](repeating: 0, count: deviceCount)
        AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &propertyAddress, 0, nil, &dataSize, &deviceIDs)
        
        for id in deviceIDs {
            var namePropertyAddress = AudioObjectPropertyAddress(
                mSelector: kAudioDevicePropertyDeviceUID,
                mScope: kAudioObjectPropertyScopeGlobal,
                mElement: kAudioObjectPropertyElementMain
            )
            
            var uid: Unmanaged<CFString>?
            var uidSize = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
            AudioObjectGetPropertyData(id, &namePropertyAddress, 0, nil, &uidSize, &uid)
            
            if let uidString = uid?.takeRetainedValue() as String?, uidString == uniqueID {
                return id
            }
        }
        return nil
    }

    private static func defaultInputDeviceID() -> AudioDeviceID? {
        var deviceID = AudioDeviceID(kAudioObjectUnknown)
        var size = UInt32(MemoryLayout<AudioDeviceID>.size)
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultInputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )

        let status = AudioObjectGetPropertyData(
            AudioObjectID(kAudioObjectSystemObject),
            &address,
            0,
            nil,
            &size,
            &deviceID
        )

        guard status == noErr, deviceID != AudioDeviceID(kAudioObjectUnknown) else {
            print("whisper_debug: Could not resolve system default input device: \(status)")
            return nil
        }

        return deviceID
    }

    private static func deviceHasInputChannels(_ deviceID: AudioDeviceID) -> Bool {
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyStreamConfiguration,
            mScope: kAudioDevicePropertyScopeInput,
            mElement: kAudioObjectPropertyElementMain
        )
        var dataSize: UInt32 = 0
        let sizeStatus = AudioObjectGetPropertyDataSize(deviceID, &address, 0, nil, &dataSize)
        guard sizeStatus == noErr, dataSize > 0 else { return false }

        let rawPointer = UnsafeMutableRawPointer.allocate(
            byteCount: Int(dataSize),
            alignment: MemoryLayout<AudioBufferList>.alignment
        )
        defer { rawPointer.deallocate() }
        let bufferListPointer = rawPointer.bindMemory(to: AudioBufferList.self, capacity: 1)

        let dataStatus = AudioObjectGetPropertyData(deviceID, &address, 0, nil, &dataSize, bufferListPointer)
        guard dataStatus == noErr else { return false }

        let bufferList = UnsafeMutableAudioBufferListPointer(bufferListPointer)
        return bufferList.contains { $0.mNumberChannels > 0 }
    }

    private static func deviceDebugDescription(_ deviceID: AudioDeviceID) -> String {
        var nameAddress = AudioObjectPropertyAddress(
            mSelector: kAudioObjectPropertyName,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        var uidAddress = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyDeviceUID,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        var name: Unmanaged<CFString>?
        var uid: Unmanaged<CFString>?
        var stringSize = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)

        AudioObjectGetPropertyData(deviceID, &nameAddress, 0, nil, &stringSize, &name)
        stringSize = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
        AudioObjectGetPropertyData(deviceID, &uidAddress, 0, nil, &stringSize, &uid)

        let deviceName = name?.takeRetainedValue() as String? ?? "unknown"
        let deviceUID = uid?.takeRetainedValue() as String? ?? "unknown"
        return "(\(deviceName), uid: \(deviceUID))"
    }

    private static let inputUnavailableMessage = "Microphone input is unavailable. Check Sound Settings -> Input, microphone permission, or close apps that may be holding the device."
    
    deinit {
        _ = stopRecording()
        stopMonitoring()
    }
}
