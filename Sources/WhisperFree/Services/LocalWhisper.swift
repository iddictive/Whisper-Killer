import Foundation
import AVFoundation
import CoreMedia

/// Local transcription using whisper.cpp CLI binary.
/// Install via: `brew install whisper.cpp`
/// Models are downloaded automatically by ModelManager to ~/Library/Application Support/WhisperFree/Models/
final class LocalWhisper: TranscriptionEngine, @unchecked Sendable {
    private let modelSize: LocalModelSize
    private var currentProcess: Process?

    init(modelSize: LocalModelSize) {
        self.modelSize = modelSize
    }

    func pause() {
        if let pid = currentProcess?.processIdentifier {
            kill(pid, SIGSTOP)
        }
    }

    func resume() {
        if let pid = currentProcess?.processIdentifier {
            kill(pid, SIGCONT)
        }
    }

    func cancel() {
        currentProcess?.terminate()
    }

    func transcribe(audioURL: URL, language: String?, timeRange: CMTimeRange?, onProgress: ((Float, TimeInterval?) -> Void)?) async throws -> String {
        let startTime = Date()
        
        // Stage 1: Convert/Extract audio (0-10% of total progress)
        // Skip conversion if file is already 16kHz WAV AND no trimming is needed
        let wavURL: URL
        let shouldCleanupWav: Bool
        
        let needsTrimming = timeRange != nil
        
        if isAlready16kHzWav(audioURL) && !needsTrimming {
            print("whisper_debug: ✅ Audio is already 16kHz WAV and no trimming required, skipping conversion")
            wavURL = audioURL
            shouldCleanupWav = false
        } else {
            print("whisper_debug: 🔄 Converting/Trimming audio to 16kHz WAV (Trimming: \(needsTrimming))...")
            wavURL = try await convertTo16kHzWav(audioURL, timeRange: timeRange) { conversionProgress in
                let totalProgress = conversionProgress * 0.1
                onProgress?(totalProgress, nil)
            }
            shouldCleanupWav = true
        }
        defer { if shouldCleanupWav { try? FileManager.default.removeItem(at: wavURL) } }

        let modelPath = await MainActor.run {
            AppState.shared.modelManager.findModelPath(for: self.modelSize)?.path
        }
        
        guard let path = modelPath else {
            throw TranscriptionError.modelNotDownloaded
        }

        // Diagnostic: check model file access
        if !FileManager.default.fileExists(atPath: path) {
            print("whisper_debug: ❌ Model file NOT FOUND at path: \(path)")
            throw TranscriptionError.modelNotDownloaded
        }
        
        if !FileManager.default.isReadableFile(atPath: path) {
            print("whisper_debug: ❌ Model file is NOT READABLE at path: \(path)")
            throw TranscriptionError.transcriptionFailed("Local model is not readable. Check Engine & API.")
        }
        
        let fileSize = (try? FileManager.default.attributesOfItem(atPath: path)[.size] as? Int64) ?? 0
        print("whisper_debug: 📄 Model file: \(path), size: \(fileSize) bytes")

        let whisperBinary = Self.findWhisperBinary()
        guard let binary = whisperBinary else {
            throw TranscriptionError.transcriptionFailed("whisper.cpp not found. Install it with brew install whisper.cpp.")
        }

        return try await withCheckedThrowingContinuation { continuation in
            let process = Process()
            self.currentProcess = process
            process.executableURL = URL(fileURLWithPath: binary)

            var args = [
                "--model", path,
                "--file", wavURL.path,
                "--no-timestamps",
                "--print-progress",
                "--threads", "\(max(1, ProcessInfo.processInfo.activeProcessorCount - 2))"
            ]

            let supportedArguments = Self.supportedWhisperArguments(for: binary)
            if supportedArguments.contains("--suppress-nst") {
                args.append("--suppress-nst")
            }
            if supportedArguments.contains("--max-context") {
                args += ["--max-context", "0"]
            }

            let effectiveLanguage = modelSize.forcesEnglishDecoding ? "en" : (language ?? "auto")
            args += ["--language", effectiveLanguage]

            process.arguments = args
            print("whisper_debug: 🚀 Running: \(binary) \(args.joined(separator: " "))")

            let outputPipe = Pipe()
            let errorPipe = Pipe()
            process.standardOutput = outputPipe
            process.standardError = errorPipe

            // Add timeout mechanism (1 hour for long recordings)
            let timeoutSeconds: Double = 3600
            let timedOut = ThreadSafeFlag(false)
            let timer = DispatchSource.makeTimerSource(queue: DispatchQueue.global())
            timer.schedule(deadline: .now() + timeoutSeconds)
            timer.setEventHandler {
                timedOut.set(true)
                if process.isRunning {
                    print("whisper_debug: ⏰ Transcription TIMEOUT (\(timeoutSeconds)s). Terminating process.")
                    process.terminate()
                }
            }
            timer.resume()

            let outputAccumulator = DataAccumulator()
            let errorAccumulator = DataAccumulator()

            outputPipe.fileHandleForReading.readabilityHandler = { handle in
                let chunk = handle.availableData
                guard !chunk.isEmpty else { return }
                
                outputAccumulator.append(chunk)
                
                // Parse progress from stdout (some whisper versions output here)
                if let text = String(data: chunk, encoding: .utf8) {
                    let lines = text.components(separatedBy: .newlines)
                    for line in lines where line.contains("progress =") {
                        if let percent = self.extractProgress(from: line) {
                            let totalProgress = 0.15 + (percent * 0.85)
                            var remainingTime: TimeInterval?
                            if totalProgress > 0.20 {
                                let elapsed = Date().timeIntervalSince(startTime)
                                let estimatedTotal = elapsed / Double(totalProgress)
                                remainingTime = max(0, estimatedTotal - elapsed)
                            }
                            onProgress?(totalProgress, remainingTime)
                        }
                    }
                }
            }

            errorPipe.fileHandleForReading.readabilityHandler = { handle in
                let chunk = handle.availableData
                guard !chunk.isEmpty else { return }
                
                errorAccumulator.append(chunk)
                
                if let text = String(data: chunk, encoding: .utf8) {
                    // Log important error messages to console immediately
                    if text.contains("error") || text.contains("failed") || text.contains("loading model") {
                        print("whisper_debug: ⚠️ stderr: \(text.trimmingCharacters(in: .whitespacesAndNewlines))")
                    }
                    
                    let lines = text.components(separatedBy: .newlines)
                    for line in lines where line.contains("progress =") {
                        if let percent = self.extractProgress(from: line) {
                            let totalProgress = 0.15 + (percent * 0.85)
                            var remainingTime: TimeInterval?
                            if totalProgress > 0.20 {
                                let elapsed = Date().timeIntervalSince(startTime)
                                let estimatedTotal = elapsed / Double(totalProgress)
                                remainingTime = max(0, estimatedTotal - elapsed)
                            }
                            onProgress?(totalProgress, remainingTime)
                        }
                    }
                }
            }

            process.terminationHandler = { [weak self] p in
                timer.cancel()
                self?.currentProcess = nil
                
                // Drain any remaining data and stop handlers
                outputPipe.fileHandleForReading.readabilityHandler = nil
                errorPipe.fileHandleForReading.readabilityHandler = nil
                
                // Final read just in case
                if let remaining = try? outputPipe.fileHandleForReading.readToEnd() {
                    outputAccumulator.append(remaining)
                }
                if p.terminationStatus == 0 {
                    let text = String(data: outputAccumulator.getData(), encoding: .utf8) ?? ""
                    let parsed = self?.parseWhisperOutput(text) ?? ""
                    continuation.resume(returning: parsed)
                } else {
                    if timedOut.get() {
                        continuation.resume(throwing: TranscriptionError.transcriptionFailed("Transcription timed out after \(Int(timeoutSeconds)) seconds."))
                    } else {
                        let errorOutput = String(data: errorAccumulator.getData(), encoding: .utf8) ?? "Unknown error"
                        print("whisper_debug: ❌ whisper-cli failed (status \(p.terminationStatus)): \(errorOutput)")
                        continuation.resume(throwing: TranscriptionError.transcriptionFailed(errorOutput))
                    }
                }
            }

            do {
                try process.run()
                // Immediately report small progress to show "Initializing" state
                onProgress?(0.12, nil)
            } catch {
                timer.cancel()
                continuation.resume(throwing: TranscriptionError.transcriptionFailed(error.localizedDescription))
            }
        }
    }

    static func findWhisperBinary() -> String? {
        let possiblePaths = [
            "/opt/homebrew/bin/whisper-cli",
            "/opt/homebrew/bin/whisper-cpp",
            "/opt/homebrew/bin/main",
            "/usr/local/bin/whisper-cli",
            "/usr/local/bin/whisper-cpp",
            "/usr/local/bin/main",
            "/usr/bin/whisper-cli",
            "/usr/bin/whisper-cpp",
            "/usr/bin/whisper"
        ]

        for path in possiblePaths {
            if FileManager.default.fileExists(atPath: path) && FileManager.default.isExecutableFile(atPath: path) {
                return path
            }
            // Try resolving symlinks as a fallback
            let url = URL(fileURLWithPath: path).resolvingSymlinksInPath()
            if url.path != path {
                if FileManager.default.fileExists(atPath: url.path) && FileManager.default.isExecutableFile(atPath: url.path) {
                    return url.path
                }
            }
        }

        // Try `which` for both names as fallback
        for name in ["whisper-cli", "whisper-cpp", "main"] {
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/bin/which")
            process.arguments = [name]
            let pipe = Pipe()
            process.standardOutput = pipe
            try? process.run()
            process.waitUntilExit()

            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            let path = String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines)
            if let path = path, !path.isEmpty, FileManager.default.isExecutableFile(atPath: path) {
                return path
            }
        }

        return nil
    }

    private func convertTo16kHzWav(_ inputURL: URL, timeRange: CMTimeRange?, onProgress: @escaping (Float) -> Void) async throws -> URL {
        let outputURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("whisper_input_\(UUID().uuidString).wav")

        let asset = AVURLAsset(url: inputURL)
        
        // Use provided timeRange or full duration
        let actualDuration: Double
        if let range = timeRange {
            actualDuration = range.duration.seconds
        } else {
            actualDuration = try await asset.load(.duration).seconds
        }
        
        guard let track = try await asset.loadTracks(withMediaType: .audio).first else {
            throw TranscriptionError.transcriptionFailed("Could not load audio track")
        }

        let reader = try AVAssetReader(asset: asset)
        if let range = timeRange {
            reader.timeRange = range
        }
        let outputSettings: [String: Any] = [
            AVFormatIDKey: kAudioFormatLinearPCM,
            AVSampleRateKey: 16000,
            AVNumberOfChannelsKey: 1,
            AVLinearPCMBitDepthKey: 16,
            AVLinearPCMIsFloatKey: false,
            AVLinearPCMIsBigEndianKey: false,
            AVLinearPCMIsNonInterleaved: false
        ]
        
        let trackOutput = AVAssetReaderTrackOutput(track: track, outputSettings: outputSettings)
        reader.add(trackOutput)

        let writer = try AVAssetWriter(outputURL: outputURL, fileType: .wav)
        let writerInput = AVAssetWriterInput(mediaType: .audio, outputSettings: outputSettings)
        writerInput.expectsMediaDataInRealTime = false
        writer.add(writerInput)

        reader.startReading()
        writer.startWriting()
        writer.startSession(atSourceTime: .zero)

        final class ConversionContext: @unchecked Sendable {
            let reader: AVAssetReader
            let writer: AVAssetWriter
            let writerInput: AVAssetWriterInput
            let trackOutput: AVAssetReaderTrackOutput
            let duration: Double
            var isResumed = false
            
            init(reader: AVAssetReader, writer: AVAssetWriter, writerInput: AVAssetWriterInput, trackOutput: AVAssetReaderTrackOutput, duration: Double) {
                self.reader = reader
                self.writer = writer
                self.writerInput = writerInput
                self.trackOutput = trackOutput
                self.duration = duration
            }
        }
        
        let context = ConversionContext(reader: reader, writer: writer, writerInput: writerInput, trackOutput: trackOutput, duration: actualDuration)

        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            let queue = DispatchQueue(label: "audioConvertQueue")
            
            context.writerInput.requestMediaDataWhenReady(on: queue) {
                while context.writerInput.isReadyForMoreMediaData {
                    if let buffer = context.trackOutput.copyNextSampleBuffer() {
                        let time = CMSampleBufferGetPresentationTimeStamp(buffer).seconds
                        
                        // Calculate relative progress within the segment
                        let startTime = context.reader.timeRange.start.seconds
                        let relativeTime = time - (startTime > 0 ? startTime : 0)
                        let progress = Float(max(0, relativeTime) / context.duration)
                        onProgress(min(1.0, progress))
                        
                        context.writerInput.append(buffer)
                    } else {
                        if !context.isResumed {
                            context.isResumed = true
                            context.writerInput.markAsFinished()
                            
                            if let error = context.reader.error ?? context.writer.error {
                                continuation.resume(throwing: error)
                            } else {
                                continuation.resume()
                            }
                        }
                        break
                    }
                }
            }
        }
        
        await writer.finishWriting()
        onProgress(1.0)
        return outputURL
    }

    // MARK: - Check if already 16kHz WAV
    
    private func isAlready16kHzWav(_ url: URL) -> Bool {
        guard url.pathExtension.lowercased() == "wav" else { return false }
        do {
            let file = try AVAudioFile(forReading: url)
            let format = file.processingFormat
            let is16k = abs(format.sampleRate - 16000) < 100 // tolerance
            let isMono = format.channelCount == 1
            print("whisper_debug: File check: \(url.lastPathComponent) → \(format.sampleRate)Hz, \(format.channelCount)ch → skip=\(is16k && isMono)")
            return is16k && isMono
        } catch {
            print("whisper_debug: Cannot read audio file for format check: \(error)")
            return false
        }
    }

    // MARK: - Parse output

    private func parseWhisperOutput(_ raw: String) -> String {
        print("whisper_debug: 🔍 Raw whisper-cli output (\(raw.count) chars):")
        print("whisper_debug: ---BEGIN---")
        print(raw)
        print("whisper_debug: ---END---")

        let lines = raw
            .components(separatedBy: .newlines)
            .map(cleanWhisperOutputLine)
        let textLines = lines.filter { !$0.isEmpty }

        // Repetition Filter: Remove exact duplicate lines that often appear at the end
        var uniqueLines: [String] = []
        for line in textLines {
            if uniqueLines.last != line {
                uniqueLines.append(line)
            }
        }

        let result = TranscriptSanitizer.cleanWhisperText(uniqueLines.joined(separator: " "))
        print("whisper_debug: 📝 Parsed result: '\(result)' (kept \(uniqueLines.count)/\(lines.count) lines)")
        return result
    }

    private func cleanWhisperOutputLine(_ rawLine: String) -> String {
        let metadataPatterns = [
            #"whisper_print_progress_callback:\s*progress\s*=\s*\d+%"#,
            #"whisper_print_timings:[^\n]*"#,
            #"whisper_full_with_state:[^\n]*"#,
            #"whisper_(?:init|model_load|backend_init)[^\n]*"#,
            #"ggml_[^\n]*"#,
            #"system_info:[^\n]*"#,
            #"main:[^\n]*"#
        ]

        var line = rawLine
        for pattern in metadataPatterns {
            line = line.replacingOccurrences(
                of: pattern,
                with: "",
                options: .regularExpression
            )
        }

        let blacklist = [
            "DimaTorzok",
            "субтитры сделал",
            "Добавил субтитры",
            "Субтитры подготовил",
            "Отредактировал",
            "Продолжение следует",
            "To be continued",
            "Subtitles by",
            "Translated by",
            "Edited by",
            "Thank you.", // Common silence hallucination
            "Thank you for watching!",
            "Подпишитесь на канал"
        ]

        for phrase in blacklist {
            line = line.replacingOccurrences(of: phrase, with: "", options: .caseInsensitive)
        }

        line = line.replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
        return line.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static let argumentsCacheLock = NSLock()
    private static var cachedWhisperArguments: [String: Set<String>] = [:]

    private static func supportedWhisperArguments(for binary: String) -> Set<String> {
        argumentsCacheLock.lock()
        if let cached = cachedWhisperArguments[binary] {
            argumentsCacheLock.unlock()
            return cached
        }
        argumentsCacheLock.unlock()

        let process = Process()
        process.executableURL = URL(fileURLWithPath: binary)
        process.arguments = ["--help"]

        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = pipe

        let data: Data
        do {
            try process.run()
            // Drain while the child is running: newer CLI help fills the pipe buffer.
            data = pipe.fileHandleForReading.readDataToEndOfFile()
            process.waitUntilExit()
        } catch {
            return []
        }

        let helpText = String(data: data, encoding: .utf8) ?? ""
        let regex = try? NSRegularExpression(pattern: #"--[A-Za-z0-9][A-Za-z0-9-]*"#)
        let range = NSRange(helpText.startIndex..<helpText.endIndex, in: helpText)
        let matches = regex?.matches(in: helpText, options: [], range: range) ?? []
        let parsed = Set(matches.compactMap { Range($0.range, in: helpText).map { String(helpText[$0]) } })
        if !parsed.isEmpty {
            argumentsCacheLock.lock()
            cachedWhisperArguments[binary] = parsed
            argumentsCacheLock.unlock()
        }
        return parsed
    }

    private func extractProgress(from line: String) -> Float? {
        // Look for "progress = 42%" or "[ 42%] progress = 42%"
        // Using a simpler but more robust split search if regex is overkill
        if let progressPart = line.components(separatedBy: "progress =").last?.trimmingCharacters(in: .whitespaces),
           let percentStr = progressPart.components(separatedBy: "%").first,
           let percent = Float(percentStr.trimmingCharacters(in: .whitespaces)) {
            return min(percent / 100.0, 1.0)
        }
        
        // Fallback to regex for patterns like "[ 42%]"
        let pattern = "(\\d+)%"
        if let regex = try? NSRegularExpression(pattern: pattern, options: []) {
            let nsRange = NSRange(line.startIndex..<line.endIndex, in: line)
            if let match = regex.firstMatch(in: line, options: [], range: nsRange) {
                if let range = Range(match.range(at: 1), in: line),
                   let percent = Float(line[range]) {
                    return min(percent / 100.0, 1.0)
                }
            }
        }
        return nil
    }
}

final class DataAccumulator: @unchecked Sendable {
    private var data = Data()
    private let queue = DispatchQueue(label: "com.whisperkiller.dataAccumulator")
    
    func append(_ other: Data) {
        queue.async {
            self.data.append(other)
        }
    }
    
    func getData() -> Data {
        queue.sync {
            return self.data
        }
    }
}

final class ThreadSafeFlag: @unchecked Sendable {
    private var value: Bool
    private let lock = NSLock()
    
    init(_ value: Bool) {
        self.value = value
    }
    
    func set(_ newValue: Bool) {
        lock.lock()
        value = newValue
        lock.unlock()
    }
    
    func get() -> Bool {
        lock.lock()
        defer { lock.unlock() }
        return value
    }
}
