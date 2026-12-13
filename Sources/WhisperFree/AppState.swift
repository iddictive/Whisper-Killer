import SwiftUI
import Combine
import AVFoundation

// MARK: - App State

enum AppRecordingState: Equatable {
    case idle
    case starting
    case recording
    case processing
    case typing
}

enum ProcessingStage: String {
    case converting = "Converting..."
    case preparing = "Preparing local engine..."
    case transcribing = "Transcribing..."
    case postProcessing = "Post-processing..."
    case none = ""
}

private struct RecordingProcessingJob {
    let id: UUID
    let audioURL: URL
    let duration: TimeInterval
    let modeName: String
    let engineUsed: String
    var rawText: String = ""
    var processedText: String = ""
    var stage: ProcessingStage = .transcribing
    var progress: Float = 0
}


@MainActor
final class AppState: ObservableObject {
    static let shared = AppState()
    static let liveTranslatorFeatureAvailable = false
    // MARK: - Published State
    @Published var state: AppRecordingState = .idle
    @Published var processingStage: ProcessingStage = .none
    @Published var settings: AppSettings
    @Published var history: [TranscriptionHistoryEntry] = []
    @Published var isCleaningHistoryStorage = false
    @Published var fileTranscriptionQueuePaths = Set<String>()
    @Published var activeMeetImportCount = 0
    @Published var lastError: String?
    @Published var lastTranscription: String?
    @Published var fileTranscriptionImportRequest: FileTranscriptionImportRequest?
    @Published var googleMeetImportRequestID: UUID?
    @Published private(set) var backgroundProcessingCount: Int = 0
    @Published private(set) var processingProgress: Float = 0
    @Published var aiChatConversations: [AIChatConversation] = []
    @Published var availableAIChatModels: [String] = []
    @Published var availableCloudTranscriptionModels: [CloudTranscriptionModel] = []
    @Published var isLoadingAIChatModels = false
    @Published var isAPIKeyInvalid = false
    @Published var apiKeyValidationError: String? = nil

    var hasUsableOpenAIAPIKey: Bool {
        settings.hasOpenAIAPIKey && !isAPIKeyInvalid
    }

    func isModeEnabled(_ mode: TranscriptionMode) -> Bool {
        settings.isModeEnabled(mode)
    }

    func isTranscriptionEngineSelectableFromMenu(_ type: TranscriptionEngineType) -> Bool {
        switch type {
        case .cloud:
            return hasUsableOpenAIAPIKey
        case .parakeet:
            return ParakeetTranscriber.isAppleSilicon
        case .local, .qwenASR:
            return true
        }
    }

    func markAPIKeyInvalid(reason: String? = nil) {
        guard !isAPIKeyInvalid || apiKeyValidationError != reason else { return }
        isAPIKeyInvalid = true
        apiKeyValidationError = reason ?? L.tr("API key is invalid or expired.", "API key недействителен или истёк.")
        selectReadyLocalTranscriptionFallbackIfNeeded()
    }

    func markAPIKeyInvalid(apiKey: String, configuration: CloudAPIConfiguration, reason: String? = nil) {
        guard settings.normalizedAPIKey == apiKey,
              settings.cloudAPIConfiguration == configuration else { return }
        markAPIKeyInvalid(reason: reason)
    }

    func markAPIKeyValid() {
        guard isAPIKeyInvalid || apiKeyValidationError != nil else { return }
        isAPIKeyInvalid = false
        apiKeyValidationError = nil
    }

    @discardableResult
    private func selectReadyLocalTranscriptionFallbackIfNeeded() -> Bool {
        let resolvedEngine = TranscriptionEngineType.resolvedForUse(
            current: settings.engineType,
            isOpenAIUsable: hasUsableOpenAIAPIKey
        ) { type in
            switch type {
            case .parakeet:
                return ParakeetTranscriber.isAppleSilicon
                    && ParakeetModelManager.shared.isModelInstalled
            case .qwenASR:
                return QwenASRTranscriber.isAppleSilicon
                    && QwenASRTranscriber.isRuntimeInstalled
                    && modelManager.isQwenModelDownloaded(settings.qwenASRModel)
            case .local:
                return LocalWhisper.findWhisperBinary() != nil
                    && modelManager.isModelDownloaded(settings.localModelSize)
            case .cloud:
                return false
            }
        }
        guard resolvedEngine != settings.engineType else { return false }

        settings.engineType = resolvedEngine
        saveSettings()
        return true
    }

    func prepareTranscriptionEngineForUse() -> Bool {
        guard settings.engineType == .cloud, !hasUsableOpenAIAPIKey else { return true }
        selectReadyLocalTranscriptionFallbackIfNeeded()
        guard settings.engineType != .cloud else {
            showError("Cloud transcription is unavailable and no ready local model was found.")
            return false
        }
        return true
    }

    func validateAPIKeyIfNeeded() {
        guard settings.hasOpenAIAPIKey else {
            isAPIKeyInvalid = false
            apiKeyValidationError = nil
            selectReadyLocalTranscriptionFallbackIfNeeded()
            return
        }
        let key = settings.normalizedAPIKey
        let configuration = settings.cloudAPIConfiguration
        Task {
            let state = await OpenAIAPIKeyValidator.validate(key, configuration: configuration)
            await MainActor.run {
                guard self.settings.normalizedAPIKey == key,
                      self.settings.cloudAPIConfiguration == configuration else { return }
                switch state {
                case .valid:
                    self.markAPIKeyValid()
                case .invalid:
                    self.markAPIKeyInvalid(reason: L.tr("API key is invalid or expired.", "API key недействителен или истёк."))
                case .failed(let code) where code == 401:
                    self.markAPIKeyInvalid(reason: L.tr("API key rejected (401).", "API key отклонён (401)."))
                default:
                    break
                }
            }
        }
    }
    @Published var hasLoadedOpenAIModelCatalog = false
    @Published var openAIModelCatalogError: String?
    @Published var isAIChatSending = false
    @Published var isAIChatVoiceRecording = false
    @Published var aiChatError: String?
    @Published var aiChatAttachmentError: String?

    @Published var copiedFeedback = false
    @Published var availableInputDevices: [AVCaptureDevice] = []
    private var loadedOpenAIModelCatalogAPIKey = ""
    private var loadedCloudAPIConfiguration: CloudAPIConfiguration?
    private var openAIModelCatalogRequestID: UUID?

    // Statistics calculated directly from history for accuracy/self-healing
    var totalWords: Int {
        history.filter { countsTowardDictationStats($0) }
               .reduce(0) { $0 + $1.processedText.split { $0.isWhitespace }.count }
    }
    var activeHistoryCount: Int {
        history.filter { countsTowardDictationStats($0) }.count
    }
    var fileImportCount: Int {
        history.filter { $0.isFromFileImport }.count
    }
    var totalDuration: TimeInterval {
        history.filter { countsTowardDictationStats($0) }
               .reduce(0) { $0 + $1.duration }
    }
    var averageWPM: Int {
        let minutes = totalDuration / 60.0
        // Safeguard: only show WPM if we have enough data to be meaningful
        guard minutes > 0.05, totalWords > 0 else { return 0 } 
        return Int(Double(totalWords) / minutes)
    }
    var estimatedTimeSaved: TimeInterval {
        // Average person types at ~40 WPM. Dictation + AI is much faster.
        // Formula: (Words / 40) - (Words / WPM) -> approximated as 2.5x duration
        return totalDuration * 2.5
    }

    private func countsTowardDictationStats(_ entry: TranscriptionHistoryEntry) -> Bool {
        !entry.isFromFileImport && !entry.engineUsed.localizedCaseInsensitiveContains("cancelled")
    }

    var isProcessingActive: Bool {
        state == .processing || backgroundProcessingCount > 0
    }

    private var shouldShowOverlay: Bool {
        state == .starting || state == .recording || state == .processing || state == .typing || backgroundProcessingCount > 0 || lastError != nil
    }

    @Published var showOverlayWindow = false {
        didSet {
            if !showOverlayWindow {
                errorTimer?.cancel()
                errorTimer = nil
            }
        }
    }
    @Published var showLiveTranslatorOverlay = false
    @Published var isHotkeyTrusted = false
    @Published var isMicrophoneGranted = false
    @Published var isMicrophoneDenied = false
    @Published var isTranslocated = false
    @Published var isRecordingHotkey = false {
        didSet {
            if isRecordingHotkey {
                hotkeyManager.stop()
                liveTranslatorHotkeyManager.stop()
            } else {
                setupHotkey()
            }
        }
    }

    // MARK: - Services
    let recorder = AudioRecorder()
    private let aiChatRecorder = AudioRecorder()
    let modelManager = ModelManager()
    private let hotkeyManager = HotkeyManager()
    private let liveTranslatorHotkeyManager = HotkeyManager()
    private var cancellables = Set<AnyCancellable>()
    var overlayCancellables = Set<AnyCancellable>()
    private var errorTimer: AnyCancellable?
    
    // Hold-mode tracking
    private var keyDownTime: Date?
    private var isHoldActive = false
    private var pendingStopTask: Task<Void, Never>?
    private var currentProcessingTask: Task<Void, Never>?
    private var currentProcessingToken: UUID?
    private var recordingStartID: UUID?
    private var pendingKeyUpDuringRecordingStartDuration: TimeInterval?
    private var processingQueue: [RecordingProcessingJob] = []
    private var activeProcessingRecording: RecordingProcessingJob?
    private let postReleaseTail: TimeInterval = 0.45
    private let recordingStartTimeout: TimeInterval = 8

    private init() {
        print("🚀 AppState initializing...")
        self.settings = Storage.shared.loadSettings()
        self.history = Storage.shared.loadHistory()
        self.aiChatConversations = Storage.shared.loadAIChatConversations()
        self.settings.normalizeBeforeSaving()
        ParakeetModelManager.shared.selectModel(settings.parakeetModel)
        selectReadyLocalTranscriptionFallbackIfNeeded()
        ensureSelectedAIChatConversation()
        sanitizeDisabledFeatureState()
        Storage.shared.saveSettings(self.settings)
        print("📦 Settings and History loaded")
        
        // Initial setup
        Task {
            if settings.automaticallyChecksForUpdates {
                print("🔄 Triggering automatic update check")
                GitHubUpdater.shared.checkForUpdates()
            }
        }
        
        checkTranslocation()
        checkAccessibility()
        refreshAvailableDevices()
        observeLiveTranslatorState()
        
        // Listen for device changes
        NotificationCenter.default.addObserver(forName: .AVCaptureDeviceWasConnected, object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in
                self?.refreshAvailableDevices()
            }
        }
        NotificationCenter.default.addObserver(forName: .AVCaptureDeviceWasDisconnected, object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in
                self?.refreshAvailableDevices()
            }
        }
        self.isHotkeyTrusted = hotkeyManager.isTrusted
        self.isMicrophoneGranted = AVCaptureDevice.authorizationStatus(for: .audio) == .authorized
        
        print("🔑 Hotkey trusted: \(isHotkeyTrusted)")
        print("🎤 Microphone granted: \(isMicrophoneGranted)")
        setupHotkey()
        startPermissionCheckTimer()
        print("✅ AppState init complete")
    }

    private func checkAccessibility() {
        self.isHotkeyTrusted = hotkeyManager.isTrusted
    }

    private func sanitizeDisabledFeatureState() {
        guard !Self.liveTranslatorFeatureAvailable else { return }

        let hadDisabledFeatureState =
            settings.liveTranslatorEnabled ||
            settings.useScreenCaptureKit ||
            showLiveTranslatorOverlay

        guard hadDisabledFeatureState else { return }

        settings.liveTranslatorEnabled = false
        settings.useScreenCaptureKit = false
        showLiveTranslatorOverlay = false
        Storage.shared.saveSettings(settings)
    }

    private func observeLiveTranslatorState() {
        NotificationCenter.default.publisher(for: .liveTranslatorDidStart)
            .sink { [weak self] _ in
                self?.showLiveTranslatorOverlay = true
            }
            .store(in: &cancellables)

        NotificationCenter.default.publisher(for: .liveTranslatorDidStop)
            .sink { [weak self] _ in
                self?.showLiveTranslatorOverlay = false
            }
            .store(in: &cancellables)

        NotificationCenter.default.publisher(for: .liveTranslatorDidFailToStart)
            .sink { [weak self] notification in
                guard let message = notification.object as? String, !message.isEmpty else { return }
                self?.showError(message)
            }
            .store(in: &cancellables)
    }

    func refreshAvailableDevices() {
        let session = AVCaptureDevice.DiscoverySession(
            deviceTypes: [.microphone, .external],
            mediaType: .audio,
            position: .unspecified
        )
        self.availableInputDevices = session.devices
        repairUnavailableInputDeviceSelections()
    }

    private func repairUnavailableInputDeviceSelections() {
        let availableIDs = Set(availableInputDevices.map(\.uniqueID))
        var changed = false

        if let selectedID = settings.selectedInputDeviceID, !availableIDs.contains(selectedID) {
            settings.selectedInputDeviceID = nil
            changed = true
        }

        if let selectedID = settings.liveTranslatorInputDeviceID, !availableIDs.contains(selectedID) {
            settings.liveTranslatorInputDeviceID = nil
            changed = true
        }

        if changed {
            Storage.shared.saveSettings(settings)
        }
    }

    private func checkTranslocation() {
        // Simple check for App Translocation (security scoping)
        // If the path contains "/AppTranslocation/", it's likely translocated
        let path = Bundle.main.bundlePath
        self.isTranslocated = path.contains("/AppTranslocation/")
        if isTranslocated {
            print("⚠️ App is running in TRANSLOCATED mode. Path: \(path)")
        }
    }

    func clearError() {
        lastError = nil
        errorTimer?.cancel()
        errorTimer = nil
        if state == .idle && backgroundProcessingCount == 0 {
            showOverlayWindow = false
        }
    }

    // MARK: - Settings

    func saveSettings() {
        settings.normalizeBeforeSaving()
        ParakeetModelManager.shared.selectModel(settings.parakeetModel)
        Storage.shared.saveSettings(settings)
        hotkeyManager.config = settings.hotkeyConfig
    }

    var selectedAIChatConversation: AIChatConversation? {
        guard let selectedID = settings.selectedAIChatConversationID else { return aiChatConversations.first }
        return aiChatConversations.first { $0.id == selectedID } ?? aiChatConversations.first
    }

    @discardableResult
    func ensureSelectedAIChatConversation() -> UUID {
        if let selectedID = settings.selectedAIChatConversationID,
           aiChatConversations.contains(where: { $0.id == selectedID }) {
            return selectedID
        }

        if let first = aiChatConversations.first {
            settings.selectedAIChatConversationID = first.id
            return first.id
        }

        let conversation = AIChatConversation(title: L.tr("New Chat", "Новый чат"))
        aiChatConversations = [conversation]
        settings.selectedAIChatConversationID = conversation.id
        Storage.shared.saveAIChatConversations(aiChatConversations)
        return conversation.id
    }

    func selectAIChatConversation(_ id: UUID) {
        guard aiChatConversations.contains(where: { $0.id == id }) else { return }
        settings.selectedAIChatConversationID = id
        aiChatAttachmentError = nil
        saveSettings()
    }

    func createAIChatConversation() {
        let number = aiChatConversations.count + 1
        let conversation = AIChatConversation(title: L.tr("Chat \(number)", "Чат \(number)"))
        aiChatConversations.insert(conversation, at: 0)
        settings.selectedAIChatConversationID = conversation.id
        aiChatAttachmentError = nil
        saveSettings()
        Storage.shared.saveAIChatConversations(aiChatConversations)
    }

    func deleteAIChatConversation(_ id: UUID) {
        aiChatConversations.removeAll { $0.id == id }
        if settings.selectedAIChatConversationID == id {
            settings.selectedAIChatConversationID = aiChatConversations.first?.id
        }
        if aiChatConversations.isEmpty {
            _ = ensureSelectedAIChatConversation()
        } else {
            saveSettings()
            Storage.shared.saveAIChatConversations(aiChatConversations)
        }
    }

    func refreshAIChatModelsIfNeeded(force: Bool = false) {
        refreshOpenAIModelCatalogIfNeeded(force: force)
    }

    func refreshCloudTranscriptionModelsIfNeeded(force: Bool = false) {
        refreshOpenAIModelCatalogIfNeeded(force: force)
    }

    var selectableCloudTranscriptionModels: [CloudTranscriptionModel] {
        if hasLoadedOpenAIModelCatalog {
            return availableCloudTranscriptionModels
        }
        if !settings.hasOpenAIAPIKey, settings.cloudProvider == .openAI {
            return OpenAIModelCatalog.bootstrapTranscriptionModels
        }
        return [settings.cloudTranscriptionModel]
    }

    func invalidateOpenAIModelCatalog() {
        openAIModelCatalogRequestID = nil
        loadedOpenAIModelCatalogAPIKey = ""
        loadedCloudAPIConfiguration = nil
        hasLoadedOpenAIModelCatalog = false
        availableAIChatModels = []
        availableCloudTranscriptionModels = []
        openAIModelCatalogError = nil
        isLoadingAIChatModels = false
    }

    private func refreshOpenAIModelCatalogIfNeeded(force: Bool) {
        guard settings.hasOpenAIAPIKey else {
            invalidateOpenAIModelCatalog()
            return
        }
        let apiKey = settings.normalizedAPIKey
        let configuration = settings.cloudAPIConfiguration
        if !force, hasLoadedOpenAIModelCatalog, loadedOpenAIModelCatalogAPIKey == apiKey,
           loadedCloudAPIConfiguration == configuration { return }
        guard !isLoadingAIChatModels else { return }

        let requestID = UUID()
        openAIModelCatalogRequestID = requestID
        isLoadingAIChatModels = true
        aiChatError = nil
        openAIModelCatalogError = nil

        Task {
            do {
                let catalog = try await OpenAIModelCatalog.fetch(apiKey: apiKey, configuration: configuration)
                let chatModels = catalog.chatModels
                let transcriptionModels = catalog.baseTranscriptionModels
                let diarizationModels = catalog.diarizationModels
                await MainActor.run {
                    guard self.openAIModelCatalogRequestID == requestID,
                          self.settings.normalizedAPIKey == apiKey,
                          self.settings.cloudAPIConfiguration == configuration
                    else { return }

                    self.availableAIChatModels = chatModels
                    self.availableCloudTranscriptionModels = transcriptionModels
                    self.loadedOpenAIModelCatalogAPIKey = apiKey
                    self.loadedCloudAPIConfiguration = configuration
                    self.hasLoadedOpenAIModelCatalog = true
                    self.openAIModelCatalogRequestID = nil

                    var settingsChanged = false
                    let diarizationModel = diarizationModels.first
                    if configuration.isOpenAI, diarizationModel != self.settings.cloudDiarizationModel {
                        self.settings.cloudDiarizationModel = diarizationModel
                        settingsChanged = true
                    }
                    if configuration.isOpenAI, diarizationModel == nil, self.settings.enableSpeakerDiarization {
                        self.settings.enableSpeakerDiarization = false
                        settingsChanged = true
                    }
                    if settingsChanged {
                        self.saveSettings()
                    }
                    self.isLoadingAIChatModels = false
                }
            } catch {
                await MainActor.run {
                    guard self.openAIModelCatalogRequestID == requestID,
                          self.settings.normalizedAPIKey == apiKey,
                          self.settings.cloudAPIConfiguration == configuration else { return }
                    self.aiChatError = error.localizedDescription
                    self.openAIModelCatalogError = error.localizedDescription
                    self.hasLoadedOpenAIModelCatalog = false
                    self.openAIModelCatalogRequestID = nil
                    self.isLoadingAIChatModels = false
                    if error.localizedDescription.contains("401") {
                        self.markAPIKeyInvalid(reason: L.tr("API key is invalid or expired.", "API key недействителен или истёк."))
                    }
                }
            }
        }
    }

    func setAIChatModel(_ model: String) {
        settings.selectedAIChatModel = model
        saveSettings()
    }

    func attachLatestTranscriptionToAIChat() {
        if let last = history.first {
            attachHistoryEntryToAIChat(last)
            return
        }

        if let lastTranscription, !lastTranscription.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            attachToAIChat(
                title: L.tr("Latest transcript", "Последняя транскрипция"),
                content: lastTranscription,
                sourceID: "latest-transcription"
            )
            return
        }

        aiChatAttachmentError = L.tr("No transcript to attach.", "Нет транскрипции для прикрепления.")
    }

    func attachLiveTranslationToAIChat() {
        let manager = LiveTranslatorManager.shared
        let segments = manager.transcriptSegments.suffix(12).map {
            "\($0.originalText)\n-> \($0.translatedText)"
        }
        let fallback = [manager.originalText, manager.translatedText]
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .joined(separator: "\n-> ")
        let content = segments.isEmpty ? fallback : segments.joined(separator: "\n\n")
        guard !content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            aiChatAttachmentError = L.tr("No live translation to attach.", "Нет live-перевода для прикрепления.")
            return
        }
        attachToAIChat(
            title: L.tr("Live translation", "Live-перевод"),
            content: content,
            sourceID: "live-translation"
        )
    }

    func attachHistoryEntryToAIChat(_ entry: TranscriptionHistoryEntry) {
        let title = "\(AIChatSources.title(for: entry)) · \(entry.date.formatted(date: .abbreviated, time: .shortened))"
        attachToAIChat(
            title: title,
            content: AIChatSources.text(for: entry),
            sourceID: "history:\(entry.entryId.uuidString)"
        )
    }

    func removeAIChatAttachment(_ id: UUID) {
        let conversationID = ensureSelectedAIChatConversation()
        guard let index = aiChatConversations.firstIndex(where: { $0.id == conversationID }) else { return }
        aiChatConversations[index].removeAttachment(id: id)
        aiChatConversations[index].updatedAt = Date()
        aiChatConversations.sort { $0.updatedAt > $1.updatedAt }
        aiChatAttachmentError = nil
        Storage.shared.saveAIChatConversations(aiChatConversations)
    }

    func sendAIChatMessage(_ text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        guard settings.hasOpenAIAPIKey else {
            aiChatError = L.tr("Add a Cloud API key in Settings first.", "Сначала добавьте Cloud API key в настройках.")
            return
        }

        let conversationID = ensureSelectedAIChatConversation()
        appendAIChatMessage(
            AIChatMessage(role: .user, content: trimmed),
            to: conversationID
        )
        runAIChatRequest(conversationID: conversationID)
    }

    func toggleAIChatVoiceMessage() {
        if isAIChatVoiceRecording {
            stopAIChatVoiceMessage()
        } else {
            startAIChatVoiceMessage()
        }
    }

    private func attachToAIChat(title: String, content: String, sourceID: String) {
        let trimmed = content.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            aiChatAttachmentError = L.tr("This context is empty.", "Этот контекст пуст.")
            return
        }
        let conversationID = ensureSelectedAIChatConversation()
        guard let index = aiChatConversations.firstIndex(where: { $0.id == conversationID }) else { return }
        aiChatConversations[index].upsertAttachment(
            AIChatMessage(
                role: .user,
                content: "Attached context: \(title)\n\n\(trimmed)",
                attachmentTitle: title,
                attachmentSourceID: sourceID
            )
        )
        aiChatConversations[index].updatedAt = Date()
        aiChatConversations.sort { $0.updatedAt > $1.updatedAt }
        aiChatAttachmentError = nil
        Storage.shared.saveAIChatConversations(aiChatConversations)
    }

    private func appendAIChatMessage(_ message: AIChatMessage, to conversationID: UUID) {
        guard let index = aiChatConversations.firstIndex(where: { $0.id == conversationID }) else { return }
        aiChatConversations[index].messages.append(message)
        aiChatConversations[index].updatedAt = Date()
        updateAIChatTitleIfNeeded(at: index, using: message)
        aiChatConversations.sort { $0.updatedAt > $1.updatedAt }
        Storage.shared.saveAIChatConversations(aiChatConversations)
    }

    private func updateAIChatTitleIfNeeded(at index: Int, using message: AIChatMessage) {
        guard message.role == .user,
              !message.isAttachment,
              aiChatConversations[index].chatMessages.count == 1
        else { return }
        let words = message.content
            .split(whereSeparator: { $0.isWhitespace })
            .prefix(5)
            .joined(separator: " ")
        if !words.isEmpty {
            aiChatConversations[index].title = String(words.prefix(44))
        }
    }

    private func runAIChatRequest(conversationID: UUID) {
        guard let conversation = aiChatConversations.first(where: { $0.id == conversationID }) else { return }
        isAIChatSending = true
        aiChatError = nil
        let requestSettings = settings

        Task {
            do {
                let result = try await AIChatService.send(
                    messages: conversation.messages,
                    model: requestSettings.selectedAIChatModel,
                    apiKey: requestSettings.normalizedAPIKey,
                    configuration: requestSettings.cloudAPIConfiguration
                )
                await MainActor.run {
                    self.appendAIChatMessage(
                        AIChatMessage(role: .assistant, content: result.text),
                        to: conversationID
                    )
                    let usage = UsageLog(
                        date: Date(),
                        modeName: "AI Chat",
                        engine: requestSettings.cloudProvider.rawValue,
                        promptTokens: result.promptTokens,
                        completionTokens: result.completionTokens,
                        totalTokens: result.promptTokens + result.completionTokens,
                        estimatedCost: UsageLog.estimateCost(prompt: result.promptTokens, completion: result.completionTokens,
                                                            engine: .openai, model: requestSettings.selectedAIChatModel,
                                                            configuration: requestSettings.cloudAPIConfiguration)
                    )
                    self.settings.usageLogs.append(usage)
                    self.saveSettings()
                    self.isAIChatSending = false
                }
            } catch {
                await MainActor.run {
                    self.aiChatError = error.localizedDescription
                    self.isAIChatSending = false
                }
            }
        }
    }

    private func startAIChatVoiceMessage() {
        guard state == .idle else {
            aiChatError = L.tr("Finish the current recording first.", "Сначала завершите текущую запись.")
            return
        }

        let status = AVCaptureDevice.authorizationStatus(for: .audio)
        switch status {
        case .authorized:
            guard aiChatRecorder.startRecording(inputDeviceID: settings.selectedInputDeviceID) else {
                aiChatError = aiChatRecorder.error ?? L.tr("Could not start voice message.", "Не удалось начать голосовое сообщение.")
                return
            }
            aiChatError = nil
            isAIChatVoiceRecording = true
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .audio) { [weak self] granted in
                DispatchQueue.main.async {
                    if granted {
                        self?.startAIChatVoiceMessage()
                    } else {
                        self?.aiChatError = "Microphone access denied. Please enable it in System Settings -> Privacy & Security."
                    }
                }
            }
        case .denied, .restricted:
            aiChatError = "Microphone access denied. Please enable it in System Settings -> Privacy & Security."
        @unknown default:
            aiChatError = "Microphone access denied. Please enable it in System Settings -> Privacy & Security."
        }
    }

    private func stopAIChatVoiceMessage() {
        isAIChatVoiceRecording = false
        let (audioURL, _) = aiChatRecorder.stopRecording()
        guard let audioURL else {
            aiChatError = aiChatRecorder.lastStopFailureMessage ?? L.tr("Voice message is too short.", "Голосовое сообщение слишком короткое.")
            return
        }

        guard validateTranscriptionPrerequisites(requiresMicrophone: false) else {
            try? FileManager.default.removeItem(at: audioURL)
            return
        }

        isAIChatSending = true
        aiChatError = nil
        let settingsSnapshot = settings

        Task {
            do {
                let engine = TranscriptionEngineFactory.create(for: settingsSnapshot.engineType, settings: settingsSnapshot)
                let text = try await engine.transcribe(
                    audioURL: audioURL,
                    language: settingsSnapshot.language == "auto" ? nil : settingsSnapshot.language,
                    timeRange: nil,
                    onProgress: nil
                )
                try? FileManager.default.removeItem(at: audioURL)
                await MainActor.run {
                    self.isAIChatSending = false
                    self.sendAIChatMessage(text)
                }
            } catch {
                try? FileManager.default.removeItem(at: audioURL)
                await MainActor.run {
                    self.aiChatError = error.localizedDescription
                    self.isAIChatSending = false
                }
            }
        }
    }

    func requestFileTranscription(urls: [URL]) -> Bool {
        let supportedURLs = FileTranscriptionSupport.supportedURLs(from: urls)
        guard !supportedURLs.isEmpty else {
            showError(L.tr("No supported audio or video files selected.", "Не выбраны поддерживаемые аудио- или видеофайлы."))
            return false
        }

        fileTranscriptionImportRequest = FileTranscriptionImportRequest(urls: supportedURLs)
        return true
    }

    func consumeFileTranscriptionRequest(id: UUID) {
        guard fileTranscriptionImportRequest?.id == id else { return }
        fileTranscriptionImportRequest = nil
    }

    func requestGoogleMeetImport() {
        googleMeetImportRequestID = UUID()
    }

    func consumeGoogleMeetImportRequest(id: UUID) {
        guard googleMeetImportRequestID == id else { return }
        googleMeetImportRequestID = nil
    }

    // MARK: - Hotkey Setup

    func reloadHotkeyManager() {
        hotkeyManager.stop()
        liveTranslatorHotkeyManager.stop()
        setupHotkey()
    }

    func setLiveTranslatorEnabled(_ isEnabled: Bool) {
        guard settings.liveTranslatorEnabled != isEnabled else { return }

        settings.liveTranslatorEnabled = isEnabled
        saveSettings()

        if !isEnabled {
            LiveTranslatorManager.shared.stop()
            showLiveTranslatorOverlay = false
        }

        reloadHotkeyManager()
        NotificationCenter.default.post(
            name: NSNotification.Name("LiveTranslatorSettingsChanged"),
            object: nil
        )
    }

    private func setupHotkey() {
        guard !isRecordingHotkey else { return }
        // Main Dictation Hotkey — never intercept Tab or other system keys while held
        hotkeyManager.config = settings.hotkeyConfig
        hotkeyManager.start(
            promptUser: false, // Don't prompt automatically on launch, user triggers via Settings
            onKeyDown: { [weak self] in self?.handleKeyDown() },
            onKeyUp: { [weak self] in self?.handleKeyUp() }
        )
        
        // Live Translator Hotkey
        if Self.liveTranslatorFeatureAvailable && settings.liveTranslatorEnabled {
            liveTranslatorHotkeyManager.config = settings.liveTranslatorHotkeyConfig
            liveTranslatorHotkeyManager.start(
                promptUser: false,
                onKeyDown: { [weak self] in self?.handleLiveTranslatorKeyDown() },
                onKeyUp: { } // Live translator is a toggle, we only care about onKeyDown
            )
        } else {
            liveTranslatorHotkeyManager.stop()
        }
    }

    func requestAccessibilityPermission(openSettingsDirectly: Bool = false) {
        // First check silently — if already trusted, just update state
        if hotkeyManager.isTrusted {
            self.isHotkeyTrusted = true
            reloadHotkeyManager()
            return
        }
        resetStaleAccessibilityEntries()
        // Not trusted — AXIsProcessTrustedWithOptions(prompt: true) shows the native
        // system dialog with "Deny" / "Open System Settings" buttons.
        let trusted = hotkeyManager.checkTrust(prompt: true)
        self.isHotkeyTrusted = trusted
        if trusted {
            AppDelegate.shared?.hideAccessibilityDragHelper()
            reloadHotkeyManager()
        } else {
            if openSettingsDirectly,
               let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
                NSWorkspace.shared.open(url)
            }
            AppDelegate.shared?.showAccessibilityDragHelper(afterSystemSettingsAppears: true)
        }
    }

    private func resetStaleAccessibilityEntries() {
        var bundleIDs = [
            "com.whisperkiller.app",
            "com.whisperfree.app",
            "com.whisperflow.app",
            "WhisperFree",
            "WhisperFlow"
        ]
        if let currentID = Bundle.main.bundleIdentifier, !bundleIDs.contains(currentID) {
            bundleIDs.insert(currentID, at: 0)
        }

        for bundleID in bundleIDs {
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/bin/tccutil")
            process.arguments = ["reset", "Accessibility", bundleID]
            process.standardOutput = Pipe()
            process.standardError = Pipe()

            do {
                try process.run()
                process.waitUntilExit()
            } catch {
                print("Accessibility reset failed for \(bundleID): \(error)")
            }
        }
    }

    func openMicrophoneSettings() {
        let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Microphone")!
        NSWorkspace.shared.open(url)
    }

    private func startPermissionCheckTimer() {
        // Run every 1 second while in common modes (prevents blocking during UI interaction)
        Timer.publish(every: 1.0, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                guard let self = self else { return }
                let trusted = self.hotkeyManager.isTrusted
                if self.isHotkeyTrusted != trusted {
                    self.isHotkeyTrusted = trusted
                    if trusted {
                        // Automatically start manager if it was blocked before
                        AppDelegate.shared?.hideAccessibilityDragHelper()
                        self.reloadHotkeyManager()
                    } else {
                        self.hotkeyManager.stop()
                        self.liveTranslatorHotkeyManager.stop()
                    }
                }
                
                let micStatus = AVCaptureDevice.authorizationStatus(for: .audio) == .authorized
                if self.isMicrophoneGranted != micStatus {
                    self.isMicrophoneGranted = micStatus
                    if micStatus, let error = self.lastError,
                       error.localizedCaseInsensitiveContains("microphone") {
                        self.clearError()
                    }
                }
                
                let denied = AVCaptureDevice.authorizationStatus(for: .audio) == .denied
                if self.isMicrophoneDenied != denied {
                    self.isMicrophoneDenied = denied
                    // Auto-dismiss permission error overlay when access is granted
                    if !denied, let error = self.lastError, error.localizedCaseInsensitiveContains("microphone") {
                        self.clearError()
                    }
                }
            }
            .store(in: &cancellables)
    }

    // MARK: - Recording Mode Logic
    
    // MARK: Live Translator Toggle
    private func handleLiveTranslatorKeyDown() {
        guard Self.liveTranslatorFeatureAvailable else { return }
        guard settings.liveTranslatorEnabled else { return }
        
        // Microphone permission is required only for microphone capture.
        guard settings.useScreenCaptureKit || AVCaptureDevice.authorizationStatus(for: .audio) == .authorized else {
            DispatchQueue.main.async {
                self.lastError = "Microphone access denied. Please grant permission in System Settings."
                self.showOverlayWindow = true
            }
            return
        }

        toggleLiveTranslator()
    }

    /// Handles quick mode switching (Tab only) while the user holds the dictation hotkey.
    /// Never intercepts letters or digits so normal typing can never be swallowed.
    private nonisolated func handleKeyWhileRecordingHeld(_ keyCode: Int) -> Bool {
        guard keyCode == 48 else { return false } // Tab only
        Task { @MainActor [weak self] in
            guard let self, self.state == .recording else { return }
            self.cycleActiveTranscriptionMode()
        }
        return true
    }

    func cycleActiveTranscriptionMode() {
        let enabled = settings.allModes.filter { isModeEnabled($0) }
        guard enabled.count > 1 else { return }
        if let currentIndex = enabled.firstIndex(where: { $0.name == settings.selectedModeName }) {
            let next = enabled[(currentIndex + 1) % enabled.count]
            settings.selectedModeName = next.name
        } else {
            settings.selectedModeName = enabled[0].name
        }
        saveSettings()
    }

    func selectTranscriptionMode(at index: Int) {
        let enabled = settings.allModes.filter { isModeEnabled($0) }
        guard index >= 0 && index < enabled.count else { return }
        settings.selectedModeName = enabled[index].name
        saveSettings()
    }

    /// True only when AI post-processing modes can actually run (refinement enabled AND Ollama or valid cloud key available).
    var hasAvailableAIRefinement: Bool {
        guard settings.enablePostProcessing else { return false }
        return settings.postProcessingEngine == .ollama || hasUsableOpenAIAPIKey
    }

    // MARK: Main App Hotkey
    private func handleKeyDown() {
        switch settings.recordingMode {
        case .hold:
            if state == .idle {
                keyDownTime = Date()
                startRecording()
            } else if state == .recording, pendingStopTask != nil {
                cancelPendingStopTask()
            }

        case .toggle:
            if state == .recording {
                stopAndTranscribe()
            } else if state == .idle {
                startRecording()
            }

        case .pushToTalk:
            if state == .idle {
                keyDownTime = Date()
                startRecording()
            } else if state == .recording {
                stopAndTranscribe()
            }
        }
    }

    private func handleKeyUp() {
        let now = Date()
        let duration = keyDownTime.map { now.timeIntervalSince($0) } ?? 0

        if state == .starting {
            pendingKeyUpDuringRecordingStartDuration = duration
            keyDownTime = nil
            return
        }
        
        switch settings.recordingMode {
        case .hold:
            if state == .recording {
                // Allow quick 1-2 word dictations ("Yes", "Done"); only cancel accidental taps under 0.35s.
                if duration > 0.35 {
                    scheduleStopAndTranscribe(after: postReleaseTail)
                } else {
                    cancelRecording()
                }
            }

        case .toggle:
            break

        case .pushToTalk:
            if state == .recording {
                if duration >= 0.45 {
                    // It was a long press (PTT), stop on release
                    scheduleStopAndTranscribe(after: postReleaseTail)
                } else {
                    // It was a short tap (< 450ms), let it keep recording (Toggle behavior)
                }
            }
        }
        keyDownTime = nil
    }


    // MARK: - Recording Actions

    private func validateTranscriptionPrerequisites(requiresMicrophone: Bool) -> Bool {
        guard prepareTranscriptionEngineForUse() else { return false }

        if settings.selectedMode.requiresAI && !settings.enablePostProcessing {
            showError("The selected mode requires AI Refinement. Enable it in Settings → Engine & API.")
            return false
        }

        if settings.engineType == .local && !modelManager.isModelDownloaded(settings.localModelSize) {
            showError("Model '\(settings.localModelSize.rawValue)' not downloaded. Go to Settings → Engine to download.")
            return false
        }

        if settings.engineType == .qwenASR && !QwenASRTranscriber.isAppleSilicon {
            showError("Qwen3-ASR MLX requires Apple Silicon. Choose another local engine in Settings.")
            return false
        }

        if settings.engineType == .parakeet && !ParakeetTranscriber.isAppleSilicon {
            showError("Parakeet TDT v3 requires Apple Silicon. Choose another local engine in Settings.")
            return false
        }

        if settings.engineType == .parakeet && !ParakeetModelManager.shared.isModelInstalled {
            showError("Parakeet TDT v3 is not downloaded. Go to Settings → Engine to download it.")
            return false
        }

        if requiresMicrophone {
            guard hotkeyManager.isTrusted else {
                requestAccessibilityPermission(openSettingsDirectly: true)
                showError("Enable Accessibility in System Settings, then start recording again.")
                return false
            }

            switch AVCaptureDevice.authorizationStatus(for: .audio) {
            case .authorized:
                isMicrophoneGranted = true
                isMicrophoneDenied = false
            case .notDetermined:
                isMicrophoneGranted = false
                isMicrophoneDenied = false
                AVCaptureDevice.requestAccess(for: .audio) { [weak self] granted in
                    DispatchQueue.main.async {
                        guard let self else { return }
                        self.isMicrophoneGranted = granted
                        self.isMicrophoneDenied = !granted
                        if granted {
                            self.clearError()
                        } else {
                            self.showError("Enable Microphone in System Settings, then start recording again.")
                        }
                    }
                }
                showError("Allow microphone access, then start recording again.")
                return false
            case .denied, .restricted:
                isMicrophoneGranted = false
                isMicrophoneDenied = true
                showError("Enable Microphone in System Settings, then start recording again.")
                return false
            @unknown default:
                isMicrophoneGranted = false
                isMicrophoneDenied = true
                showError("Enable Microphone in System Settings, then start recording again.")
                return false
            }
        }

        return true
    }

    private func initialTranscriptionStage(for settings: AppSettings) -> ProcessingStage {
        if settings.engineType == .parakeet {
            return .preparing
        }

        guard settings.engineType == .qwenASR else {
            return .transcribing
        }

        let runtimeReady = QwenASRTranscriber.isRuntimeInstalled
        let modelReady = modelManager.isQwenModelDownloaded(settings.qwenASRModel)
        return runtimeReady && modelReady ? .transcribing : .preparing
    }

    func toggleRecording() {
        if state == .recording {
            stopAndTranscribe()
        } else if state == .idle {
            startRecording()
        }
    }

    func startRecording() {
        guard state == .idle && !isCleaningHistoryStorage else { return }
        guard validateTranscriptionPrerequisites(requiresMicrophone: true) else {
            resetFailedRecordingStart(keepErrorOverlay: lastError != nil)
            return
        }
        cancelPendingStopTask()
        refreshAvailableDevices()

        lastError = nil

        let startID = UUID()
        recordingStartID = startID
        pendingKeyUpDuringRecordingStartDuration = nil
        state = .starting
        showOverlayWindow = true

        let selectedInputDeviceID = settings.selectedInputDeviceID
        let recorder = recorder
        DispatchQueue.global(qos: .userInitiated).async { [weak self, recorder] in
            let didStart = recorder.startRecording(inputDeviceID: selectedInputDeviceID)

            DispatchQueue.main.async {
                self?.finishRecordingStart(id: startID, didStart: didStart)
            }
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + recordingStartTimeout) { [weak self] in
            guard let self,
                  self.recordingStartID == startID,
                  self.state == .starting
            else { return }

            self.recordingStartID = nil
            self.pendingKeyUpDuringRecordingStartDuration = nil
            self.state = .idle
            self.refreshBackgroundProcessingState()
            self.showError("Microphone startup timed out. Check Sound Settings -> Input or disconnect the current input device, then try again.")
        }
    }

    private func finishRecordingStart(id: UUID, didStart: Bool) {
        guard recordingStartID == id else {
            if didStart {
                _ = recorder.stopRecording()
                recorder.cleanup()
            }
            return
        }

        recordingStartID = nil

        guard didStart else {
            let message = recorder.error ?? "Could not start recording. Check microphone access and try again."
            resetFailedRecordingStart()
            showError(message)
            return
        }

        state = .recording
        showOverlayWindow = true

        if let duration = pendingKeyUpDuringRecordingStartDuration {
            pendingKeyUpDuringRecordingStartDuration = nil
            switch settings.recordingMode {
            case .hold:
                if duration > 0.35 {
                    scheduleStopAndTranscribe(after: postReleaseTail)
                } else {
                    cancelRecording()
                }
            case .pushToTalk:
                if duration >= 0.45 {
                    scheduleStopAndTranscribe(after: postReleaseTail)
                }
            case .toggle:
                break
            }
        }
    }

    private func resetFailedRecordingStart(keepErrorOverlay: Bool = false) {
        recordingStartID = nil
        pendingKeyUpDuringRecordingStartDuration = nil
        cancelPendingStopTask()
        _ = recorder.stopRecording()
        recorder.stopMonitoring()
        recorder.cleanup()
        state = .idle
        keyDownTime = nil
        refreshBackgroundProcessingState()
        if !keepErrorOverlay && backgroundProcessingCount == 0 {
            showOverlayWindow = false
        }
    }




    func cancelRecording() {
        cancelPendingStopTask()
        if state == .starting {
            recordingStartID = nil
            pendingKeyUpDuringRecordingStartDuration = nil
            state = .idle
            refreshBackgroundProcessingState()
            if backgroundProcessingCount == 0 {
                showOverlayWindow = false
            }
            return
        }

        if state == .processing {
            cancelProcessing()
            return
        }
        
        let (audioURL, duration) = recorder.stopRecording()
        if let audioURL {
            saveCancelledRecordingHistoryEntry(
                audioURL: audioURL,
                duration: duration,
                modeName: settings.selectedMode.name,
                engineUsed: settings.engineType.rawValue + " + Cancelled",
                rawText: "",
                processedText: "",
                preserveSource: false
            )
        }
        recorder.cleanup()
        state = .idle
        refreshBackgroundProcessingState()
    }

    private var currentEngine: TranscriptionEngine?

    func cancelProcessing() {
        guard state == .processing || backgroundProcessingCount > 0 else { return }

        cancelPendingStopTask()
        if let cancelledRecording = activeProcessingRecording {
            saveCancelledRecordingHistoryEntry(
                audioURL: cancelledRecording.audioURL,
                duration: cancelledRecording.duration,
                modeName: cancelledRecording.modeName,
                engineUsed: cancelledRecording.engineUsed + " + Cancelled",
                rawText: cancelledRecording.rawText,
                processedText: cancelledRecording.processedText,
                preserveSource: true
            )
            activeProcessingRecording = nil
        } else if !processingQueue.isEmpty {
            let cancelledRecording = processingQueue.removeFirst()
            saveCancelledRecordingHistoryEntry(
                audioURL: cancelledRecording.audioURL,
                duration: cancelledRecording.duration,
                modeName: cancelledRecording.modeName,
                engineUsed: cancelledRecording.engineUsed + " + Cancelled",
                rawText: cancelledRecording.rawText,
                processedText: cancelledRecording.processedText,
                preserveSource: false
            )
        }
        currentProcessingToken = nil
        currentProcessingTask?.cancel()
        currentProcessingTask = nil
        currentEngine?.cancel()
        currentEngine = nil

        if state == .processing {
            _ = recorder.stopRecording()
            recorder.cleanup()
            state = .idle
        }
        refreshBackgroundProcessingState()
        startNextProcessingJobIfNeeded()
    }

    func retranscribeHistoryEntry(_ entry: TranscriptionHistoryEntry) async {
        guard state == .idle && backgroundProcessingCount == 0 && !isCleaningHistoryStorage else {
            showError("Wait for the current transcription to finish first.")
            return
        }

        guard let path = entry.audioFilePath else {
            showError("No saved audio found for this history entry.")
            return
        }

        guard FileManager.default.fileExists(atPath: path) else {
            showError("Saved audio file is no longer available.")
            return
        }

        guard validateTranscriptionPrerequisites(requiresMicrophone: false) else { return }

        lastError = nil
        state = .processing
        processingStage = initialTranscriptionStage(for: settings)
        processingProgress = 0

        defer {
            currentEngine = nil
            state = .idle
            processingStage = .none
            processingProgress = 0
        }

        do {
            let audioURL = URL(fileURLWithPath: path)
            let fileAttrs = try? FileManager.default.attributesOfItem(atPath: audioURL.path)
            let fileSize = fileAttrs?[.size] as? Int64 ?? 0
            print("whisper_debug: 🔁 Retranscribing audio file: \(audioURL.lastPathComponent), size: \(fileSize) bytes")

            processingStage = initialTranscriptionStage(for: settings)
            let engine = TranscriptionEngineFactory.create(for: settings.engineType, settings: settings)
            currentEngine = engine

            let lang = settings.language == "auto" ? nil : settings.language
            let rawText = try await engine.transcribe(audioURL: audioURL, language: lang, timeRange: nil) { [weak self] progress, _ in
                Task { @MainActor in
                    self?.processingProgress = Self.clampedProcessingProgress(progress)
                }
            }

            guard !rawText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                showError("No speech detected. Try a different recording.")
                return
            }

            var processedText = rawText
            var usage: UsageLog? = nil
            var processingErrorMessage: String?

            let shouldUseNativeDiarization = settings.usesNativeCloudSpeakerDiarization
            let canRunPostProcessing = (settings.postProcessingEngine == .ollama) || hasUsableOpenAIAPIKey
            let shouldRunStandardPostProcessing = !shouldUseNativeDiarization
                && settings.enablePostProcessing
                && canRunPostProcessing
                && settings.selectedMode.name != "Raw"
                && !settings.selectedMode.systemPrompt.isEmpty

            if shouldUseNativeDiarization {
                print("ℹ️ Using native OpenAI diarization; skipping standard AI refinement.")
            } else if shouldRunStandardPostProcessing {
                processingStage = .postProcessing
                processingProgress = max(processingProgress, 0.86)
                do {
                    let processingSettings = settings
                    let processor = PostProcessor(settings: processingSettings)
                    let result = try await processor.process(text: rawText, mode: settings.selectedMode)
                    processedText = result.text
                    processingProgress = max(processingProgress, 0.96)

                    let totalTokens = result.promptTokens + result.completionTokens
                    if totalTokens > 0 {
                        let engine = result.engine
                        usage = UsageLog(
                            date: Date(),
                            modeName: settings.selectedMode.name,
                            engine: engine.rawValue,
                            promptTokens: result.promptTokens,
                            completionTokens: result.completionTokens,
                            totalTokens: totalTokens,
                            estimatedCost: UsageLog.estimateCost(prompt: result.promptTokens, completion: result.completionTokens,
                                                                engine: engine, model: processingSettings.postProcessingModel,
                                                                configuration: processingSettings.cloudAPIConfiguration)
                        )
                    }
                } catch {
                    print("⚠️ AI refinement failed during retranscription: \(error)")
                    processingErrorMessage = error.localizedDescription
                    processingStage = .transcribing
                }
            }

            let filteredRawText = ProfanityFilter.apply(to: rawText, settings: settings)
            let filteredProcessedText = ProfanityFilter.apply(to: processedText, settings: settings)
            let formattedProcessedText = OutputTextFormatter.apply(to: filteredProcessedText, settings: settings)
            let formattedRawText = OutputTextFormatter.apply(to: filteredRawText, settings: settings)

            guard let index = history.firstIndex(where: { $0.entryId == entry.entryId }) else { return }

            history[index].rawText = formattedRawText
            history[index].processedText = formattedProcessedText
            history[index].summaryText = nil
            history[index].processingError = processingErrorMessage
            history[index].modeName = settings.selectedMode.name
            history[index].engineUsed = settings.engineType.rawValue
                + (shouldRunStandardPostProcessing ? " + AI" : "")
                + (shouldUseNativeDiarization ? " + Diarization" : "")
            history[index].usage = usage

            Storage.shared.updateTranscriptionHistoryEntry(history[index])

            if let usage {
                settings.usageLogs.append(usage)
                cleanupOldLogs()
                saveSettings()
            }

            lastTranscription = formattedProcessedText
        } catch {
            if let index = history.firstIndex(where: { $0.entryId == entry.entryId }) {
                history[index].processingError = error.localizedDescription
                Storage.shared.updateTranscriptionHistoryEntry(history[index])
            }
            showError((error as? TranscriptionError)?.overlayDescription ?? error.localizedDescription)
        }
    }

    func stopAndTranscribe() {
        cancelPendingStopTask()
        guard state == .recording else { return }

        let (audioURLOptional, recordingDuration) = recorder.stopRecording()
        guard let audioURL = audioURLOptional else {
            // Recording too short or failed
            if let message = recorder.lastStopFailureMessage {
                showError(message)
            }
            state = .idle
            refreshBackgroundProcessingState()
            return
        }

        let job = RecordingProcessingJob(
            id: UUID(),
            audioURL: audioURL,
            duration: recordingDuration,
            modeName: settings.selectedMode.name,
            engineUsed: settings.engineType.rawValue
        )
        state = .idle
        enqueueRecordingForProcessing(job)
    }

    private func enqueueRecordingForProcessing(_ job: RecordingProcessingJob) {
        processingQueue.append(job)
        refreshBackgroundProcessingState()
        startNextProcessingJobIfNeeded()
    }

    private func startNextProcessingJobIfNeeded() {
        guard activeProcessingRecording == nil,
              currentProcessingTask == nil,
              !processingQueue.isEmpty
        else { return }

        var job = processingQueue.removeFirst()
        job.stage = .transcribing
        job.progress = 0
        activeProcessingRecording = job
        currentProcessingToken = job.id
        refreshBackgroundProcessingState()

        let jobID = job.id
        currentProcessingTask = Task { @MainActor in
            await self.processRecordingJob(id: jobID)
        }
    }

    private func processRecordingJob(id jobID: UUID) async {
        guard let job = activeProcessingRecording, job.id == jobID else { return }

        let audioURL = job.audioURL
        let recordingDuration = job.duration
        let selectedModeName = job.modeName
        let selectedEngine = job.engineUsed
        var rawText = ""
        var processedText = ""
        var usage: UsageLog? = nil
        var processingErrorMessage: String?

        do {
            let fileAttrs = try? FileManager.default.attributesOfItem(atPath: audioURL.path)
            let fileSize = fileAttrs?[.size] as? Int64 ?? 0
            print("whisper_debug: 📁 Audio file for transcription: \(audioURL.lastPathComponent), size: \(fileSize) bytes")

            if fileSize < 1000 {
                print("whisper_debug: ⚠️ WARNING: Audio file is suspiciously small (\(fileSize) bytes)!")
            }

            updateActiveProcessingText(for: jobID, rawText: nil, processedText: nil, stage: initialTranscriptionStage(for: settings))
            let engine = TranscriptionEngineFactory.create(for: settings.engineType, settings: settings)
            currentEngine = engine
            let lang = settings.language == "auto" ? nil : settings.language
            let engineType = settings.engineType
            do {
                rawText = try await engine.transcribe(audioURL: audioURL, language: lang, timeRange: nil) { [weak self] progress, _ in
                    let stage: ProcessingStage? = engineType == .qwenASR || engineType == .parakeet
                        ? (progress < 0.25 ? .preparing : .transcribing)
                        : nil
                    Task { @MainActor in
                        self?.updateActiveProcessingText(
                            for: jobID,
                            rawText: nil,
                            processedText: nil,
                            stage: stage,
                            progress: Self.clampedProcessingProgress(progress)
                        )
                    }
                }
            } catch let cloudError where engineType == .cloud && !(cloudError is CancellationError) {
                // Runtime fallback: if Cloud fails (offline / 429 / 5xx), try a ready local engine automatically.
                let fallbackType = TranscriptionEngineType.preferredLocalFallback { type in
                    switch type {
                    case .parakeet:
                        return ParakeetTranscriber.isAppleSilicon && ParakeetModelManager.shared.isModelInstalled
                    case .qwenASR:
                        return QwenASRTranscriber.isAppleSilicon && QwenASRTranscriber.isRuntimeInstalled && modelManager.isQwenModelDownloaded(settings.qwenASRModel)
                    case .local:
                        return LocalWhisper.findWhisperBinary() != nil && modelManager.isModelDownloaded(settings.localModelSize)
                    case .cloud:
                        return false
                    }
                }
                guard let fallbackType else { throw cloudError }
                let fallbackEngine = TranscriptionEngineFactory.create(for: fallbackType, settings: settings)
                currentEngine = fallbackEngine
                rawText = try await fallbackEngine.transcribe(audioURL: audioURL, language: lang, timeRange: nil, onProgress: nil)
            }
            updateActiveProcessingText(for: jobID, rawText: rawText, processedText: nil, stage: nil, progress: 0.82)
            if currentProcessingToken == jobID {
                currentEngine = nil
            }
            try Task.checkCancellation()

            print("whisper_debug: 📝 Raw transcription result: '\(rawText)' (length: \(rawText.count))")

            let trimmedRawText = rawText.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmedRawText.isEmpty else {
                let errorMessage = "No speech detected. Try speaking more clearly or check your microphone."
                saveFailedRecordingHistoryEntry(
                    audioURL: audioURL,
                    rawText: rawText,
                    processedText: processedText,
                    errorMessage: errorMessage,
                    modeName: selectedModeName,
                    duration: recordingDuration,
                    engineUsed: selectedEngine + " + Error",
                    usage: usage
                )
                finishProcessingJob(id: jobID)
                showError(errorMessage)
                return
            }

            processedText = rawText
            updateActiveProcessingText(for: jobID, rawText: nil, processedText: processedText, stage: nil)

            let shouldUseNativeDiarization = settings.usesNativeCloudSpeakerDiarization
            let canRunPostProcessing = (settings.postProcessingEngine == .ollama) || hasUsableOpenAIAPIKey
            let shouldRunStandardPostProcessing = !shouldUseNativeDiarization
                && settings.enablePostProcessing
                && canRunPostProcessing
                && settings.selectedMode.name != "Raw"
                && !settings.selectedMode.systemPrompt.isEmpty

            if shouldUseNativeDiarization {
                print("ℹ️ Using native OpenAI diarization; skipping standard AI refinement.")
            } else if shouldRunStandardPostProcessing {
                updateActiveProcessingText(for: jobID, rawText: nil, processedText: nil, stage: .postProcessing, progress: 0.86)
                do {
                    let processingSettings = settings
                    let processor = PostProcessor(settings: processingSettings)
                    let result = try await processor.process(text: rawText, mode: settings.selectedMode)
                    try Task.checkCancellation()
                    processedText = result.text
                    updateActiveProcessingText(for: jobID, rawText: nil, processedText: processedText, stage: nil, progress: 0.96)

                    let totalTokens = result.promptTokens + result.completionTokens
                    if totalTokens > 0 {
                        let engine = result.engine
                        usage = UsageLog(
                            date: Date(),
                            modeName: settings.selectedMode.name,
                            engine: engine.rawValue,
                            promptTokens: result.promptTokens,
                            completionTokens: result.completionTokens,
                            totalTokens: totalTokens,
                            estimatedCost: UsageLog.estimateCost(prompt: result.promptTokens, completion: result.completionTokens,
                                                                engine: engine, model: processingSettings.postProcessingModel,
                                                                configuration: processingSettings.cloudAPIConfiguration)
                        )
                    }
                } catch {
                    print("⚠️ AI refinement failed: \(error)")
                    processingErrorMessage = error.localizedDescription
                    self.showError(postProcessingFallbackMessage(for: error))
                    updateActiveProcessingText(for: jobID, rawText: nil, processedText: nil, stage: .transcribing)
                }
            }

            let filteredRawText = ProfanityFilter.apply(to: rawText, settings: settings)
            processedText = ProfanityFilter.apply(to: processedText, settings: settings)
            processedText = OutputTextFormatter.apply(to: processedText, settings: settings)
            let formattedRawText = OutputTextFormatter.apply(to: filteredRawText, settings: settings)
            try Task.checkCancellation()

            if settings.autoTypeResult {
                let shouldOwnTypingState = state != .recording
                if shouldOwnTypingState {
                    state = .typing
                }
                try await Task.sleep(nanoseconds: 50_000_000)
                try Task.checkCancellation()
                AutoTyper.insert(text: processedText, method: settings.insertionMethod)

                if settings.experimentalAutoEnter {
                    AutoTyper.simulateReturn()
                }

                if shouldOwnTypingState, state == .typing {
                    state = .idle
                }
            }

            let wordCount = processedText.split { $0.isWhitespace || $0.isPunctuation }.count
            settings.lifetimeWords += wordCount
            settings.lifetimeDuration += recordingDuration
            saveSettings()

            let persistentAudioPath = persistRecordingAudio(from: audioURL)

            let entry = TranscriptionHistoryEntry(
                rawText: formattedRawText,
                processedText: processedText,
                processingError: processingErrorMessage,
                modeName: selectedModeName,
                duration: recordingDuration,
                engineUsed: selectedEngine + (shouldRunStandardPostProcessing ? " + AI" : "") + (shouldUseNativeDiarization ? " + Diarization" : ""),
                usage: usage,
                audioFilePath: persistentAudioPath,
                ownsAudioFile: persistentAudioPath != nil
            )
            Storage.shared.addTranscriptionHistoryEntry(entry)
            history.insert(entry, at: 0)

            if let u = usage {
                settings.usageLogs.append(u)
                cleanupOldLogs()
            }
            saveSettings()

            lastTranscription = processedText
            finishProcessingJob(id: jobID)
        } catch {
            if Task.isCancelled || error is CancellationError {
                print("whisper_debug: ⏹️ Processing cancelled by user")
                finishProcessingJob(id: jobID)
                return
            }

            print("whisper_debug: ❌ Transcription task failed: \(error)")
            saveFailedRecordingHistoryEntry(
                audioURL: audioURL,
                rawText: rawText,
                processedText: processedText,
                errorMessage: error.localizedDescription,
                modeName: selectedModeName,
                duration: recordingDuration,
                engineUsed: selectedEngine + " + Error",
                usage: usage
            )
            finishProcessingJob(id: jobID)
            showError((error as? TranscriptionError)?.overlayDescription ?? error.localizedDescription)
        }
    }

    private func persistRecordingAudio(from sourceURL: URL, preserveSource: Bool = false) -> String? {
        let fileName = "recording_\(UUID().uuidString).wav"
        let targetURL = Storage.recordingsDirectory.appendingPathComponent(fileName)

        do {
            if FileManager.default.fileExists(atPath: targetURL.path) {
                try FileManager.default.removeItem(at: targetURL)
            }

            if preserveSource {
                try FileManager.default.copyItem(at: sourceURL, to: targetURL)
                print("whisper_debug: 📁 Copied recording to: \(targetURL.path)")
            } else {
                try FileManager.default.moveItem(at: sourceURL, to: targetURL)
                print("whisper_debug: 📁 Moved recording to: \(targetURL.path)")
            }
            return targetURL.path
        } catch {
            print("whisper_debug: ❌ Failed to persist recording: \(error)")
            return nil
        }
    }

    private func refreshBackgroundProcessingState() {
        backgroundProcessingCount = processingQueue.count + (activeProcessingRecording == nil ? 0 : 1)

        if let activeProcessingRecording {
            processingStage = activeProcessingRecording.stage
            processingProgress = activeProcessingRecording.progress
        } else if backgroundProcessingCount == 0 && state != .processing {
            processingStage = .none
            processingProgress = 0
        }

        showOverlayWindow = shouldShowOverlay
    }

    private func finishProcessingJob(id jobID: UUID) {
        if activeProcessingRecording?.id == jobID {
            activeProcessingRecording = nil
        }
        if currentProcessingToken == jobID {
            currentEngine = nil
            currentProcessingTask = nil
            currentProcessingToken = nil
        }
        refreshBackgroundProcessingState()
        startNextProcessingJobIfNeeded()
    }

    private func updateActiveProcessingText(for jobID: UUID, rawText: String?, processedText: String?, stage: ProcessingStage?, progress: Float? = nil) {
        guard var recording = activeProcessingRecording, recording.id == jobID else { return }
        if let rawText {
            recording.rawText = rawText
        }
        if let processedText {
            recording.processedText = processedText
        }
        if let stage {
            recording.stage = stage
        }
        if let progress {
            recording.progress = Self.clampedProcessingProgress(progress)
        }
        activeProcessingRecording = recording
        refreshBackgroundProcessingState()
    }

    private static func clampedProcessingProgress(_ progress: Float) -> Float {
        min(max(progress, 0), 1)
    }

    private func saveCancelledRecordingHistoryEntry(
        audioURL: URL,
        duration: TimeInterval,
        modeName: String,
        engineUsed: String,
        rawText: String,
        processedText: String,
        preserveSource: Bool
    ) {
        let persistentAudioPath = persistRecordingAudio(from: audioURL, preserveSource: preserveSource)
        let filteredRawText = ProfanityFilter.apply(to: rawText, settings: settings)
        let filteredProcessedText = processedText.isEmpty ? "" : ProfanityFilter.apply(to: processedText, settings: settings)
        let entry = TranscriptionHistoryEntry(
            rawText: filteredRawText,
            processedText: filteredProcessedText,
            processingError: L.tr("Recording saved without transcription.", "Запись сохранена без транскрипции."),
            modeName: modeName,
            duration: duration,
            engineUsed: engineUsed,
            audioFilePath: persistentAudioPath,
            ownsAudioFile: persistentAudioPath != nil
        )
        Storage.shared.addTranscriptionHistoryEntry(entry)
        history.insert(entry, at: 0)
    }

    private func saveFailedRecordingHistoryEntry(
        audioURL: URL,
        rawText: String,
        processedText: String,
        errorMessage: String,
        modeName: String,
        duration: TimeInterval,
        engineUsed: String,
        usage: UsageLog?
    ) {
        let persistentAudioPath = persistRecordingAudio(from: audioURL)
        let filteredRawText = ProfanityFilter.apply(to: rawText, settings: settings)
        let fallbackText = processedText.isEmpty ? filteredRawText : ProfanityFilter.apply(to: processedText, settings: settings)
        let entry = TranscriptionHistoryEntry(
            rawText: filteredRawText,
            processedText: fallbackText,
            processingError: errorMessage,
            modeName: modeName,
            duration: duration,
            engineUsed: engineUsed,
            usage: usage,
            audioFilePath: persistentAudioPath,
            ownsAudioFile: persistentAudioPath != nil
        )
        Storage.shared.addTranscriptionHistoryEntry(entry)
        history.insert(entry, at: 0)
    }

    private func scheduleStopAndTranscribe(after delay: TimeInterval) {
        cancelPendingStopTask()
        pendingStopTask = Task { @MainActor [weak self] in
            let delayNanoseconds = UInt64(delay * 1_000_000_000)
            try? await Task.sleep(nanoseconds: delayNanoseconds)
            guard !Task.isCancelled, let self else { return }
            guard self.state == .recording else { return }
            self.stopAndTranscribe()
        }
    }

    private func cancelPendingStopTask() {
        pendingStopTask?.cancel()
        pendingStopTask = nil
    }

    private func postProcessingFallbackMessage(for error: Error) -> String {
        if let transcriptionError = error as? TranscriptionError {
            switch transcriptionError {
            case .noAPIKey:
                return "AI refinement skipped: OpenAI API key is missing. Using the raw transcript."
            case .networkError(let message):
                return "AI refinement failed: \(message) Using the raw transcript."
            case .invalidResponse:
                return "AI refinement failed: invalid response from the AI service. Using the raw transcript."
            case .modelNotDownloaded:
                return "AI refinement failed: local model is missing. Using the raw transcript."
            case .transcriptionFailed(let message):
                return "AI refinement failed: \(message) Using the raw transcript."
            }
        }

        return "AI refinement failed. Using the raw transcript."
    }

    func showError(_ message: String) {
        lastError = message
        showOverlayWindow = true
        
        errorTimer?.cancel()
        errorTimer = Just(())
            .delay(for: .seconds(5), scheduler: RunLoop.main)
            .sink { [weak self] in
                guard let self else { return }
                self.lastError = nil
                self.showOverlayWindow = self.shouldShowOverlay
            }
    }

    // MARK: - Tray toggle (always uses toggle behavior)

    func toggleFromMenuBar() {
        if state == .recording {
            stopAndTranscribe()
        } else if state == .idle {
            startRecording()
        }
    }

    func copyLastTranscription() {
        guard let text = lastTranscription ?? history.first?.preferredDisplayText, !text.isEmpty else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
    }

    func toggleDiarization() {
        if settings.canUseSpeakerDiarization {
            settings.enableSpeakerDiarization.toggle()
            saveSettings()
        } else {
            showError(L.tr("Use Cloud (OpenAI) and add an OpenAI API key to use diarization.", "Для диаризации выберите Облако (OpenAI) и добавьте OpenAI API key."))
        }
    }

    func toggleLiveTranslator() {
        guard Self.liveTranslatorFeatureAvailable else {
            showError("Live Translator is planned for a future release.")
            return
        }
        guard settings.liveTranslatorEnabled else { return }

        if LiveTranslatorManager.shared.isRunning {
            LiveTranslatorManager.shared.stop()
        } else {
            LiveTranslatorManager.shared.start()
        }
    }

    func toggleRussianMicrophoneTranslator() {
        guard Self.liveTranslatorFeatureAvailable else {
            showError("Live Translator is planned for a future release.")
            return
        }
        guard settings.liveTranslatorEnabled else { return }

        if LiveTranslatorManager.shared.isRunning {
            LiveTranslatorManager.shared.stop()
            return
        }

        let status = AVCaptureDevice.authorizationStatus(for: .audio)

        switch status {
        case .authorized:
            startRussianMicrophoneTranslator()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .audio) { [weak self] granted in
                DispatchQueue.main.async {
                    if granted {
                        self?.startRussianMicrophoneTranslator()
                    } else {
                        self?.showError("Microphone access denied. Please enable it in System Settings → Privacy & Security.")
                    }
                }
            }
        case .denied, .restricted:
            showError("Microphone access denied. Please enable it in System Settings → Privacy & Security.")
        @unknown default:
            showError("Microphone access denied. Please enable it in System Settings → Privacy & Security.")
        }
    }

    private func startRussianMicrophoneTranslator() {
        settings.useScreenCaptureKit = false
        settings.liveTranslatorSourceLanguage = "ru"
        settings.liveTranslatorTargetLanguage = "Russian"
        saveSettings()
        NotificationCenter.default.post(name: NSNotification.Name("LiveTranslatorSettingsChanged"), object: nil)
        LiveTranslatorManager.shared.start()
    }

    // MARK: - History

    var canCleanHistoryStorage: Bool {
        state == .idle && !isProcessingActive && fileTranscriptionQueuePaths.isEmpty
            && activeMeetImportCount == 0 && !isCleaningHistoryStorage
    }

    func cleanHistoryStorage(_ cleanup: HistoryStorageCleanup) async throws {
        guard canCleanHistoryStorage else {
            throw NSError(domain: "HistoryStorage", code: 1, userInfo: [NSLocalizedDescriptionKey:
                L.tr("Finish recording and downloads, then clear the file queue before cleaning storage.", "Завершите запись и скачивание, затем освободите очередь файлов перед очисткой.")])
        }
        isCleaningHistoryStorage = true
        defer { isCleaningHistoryStorage = false }

        if cleanup == .downloads {
            defer { reconcileMissingHistoryAudio() }
            _ = try await GoogleMeetDownloadCache.shared.clear()
            return
        }

        let result = try await HistoryStorage.shared.removeRecordings()
        for index in history.indices {
            if let path = history[index].audioFilePath,
               result.removedPaths.contains(URL(fileURLWithPath: path).standardizedFileURL.path) {
                history[index].audioFilePath = nil
                history[index].ownsAudioFile = false
            }
        }
        if cleanup == .history && result.failureCount == 0 { history.removeAll() }
        Storage.shared.saveHistory(history)
        if result.failureCount > 0 {
            throw NSError(domain: "HistoryStorage", code: 2, userInfo: [NSLocalizedDescriptionKey:
                L.tr("Could not delete \(result.failureCount) audio files. Try again after closing apps using them.", "Не удалось удалить аудиофайлы: \(result.failureCount). Закройте приложения, использующие их, и повторите.")])
        }
    }

    private func reconcileMissingHistoryAudio() {
        for index in history.indices {
            if let path = history[index].audioFilePath, !FileManager.default.fileExists(atPath: path) {
                history[index].audioFilePath = nil
                history[index].ownsAudioFile = false
            }
        }
        Storage.shared.saveHistory(history)
    }

    func deleteTranscriptionHistoryEntry(_ entry: TranscriptionHistoryEntry) {
        Storage.shared.deleteTranscriptionHistoryEntry(id: entry.entryId)
        history.removeAll { $0.entryId == entry.entryId }
    }

    func clearHistory() {
        Storage.shared.clearHistory()
        history.removeAll()
    }

    func updateTranscriptionText(entry: TranscriptionHistoryEntry, newText: String) {
        var updatedEntry = entry
        if updatedEntry.summaryText?.isEmpty == false {
            updatedEntry.summaryText = newText
        } else {
            updatedEntry.processedText = newText
        }
        
        // If it has an associated audio file, we could rename it too, 
        // but that might break references if not careful. 
        // For now, let's just update the text in storage and local state.
        
        if let index = history.firstIndex(where: { $0.entryId == entry.entryId }) {
            history[index] = updatedEntry
            Storage.shared.updateTranscriptionHistoryEntry(updatedEntry)
        }
    }

    func saveSummary(entryId: UUID, summary: String, usage: UsageLog?) {
        guard let index = history.firstIndex(where: { $0.entryId == entryId }) else { return }

        history[index].summaryText = summary

        if let usage {
            if let existingUsage = history[index].usage {
                history[index].usage = UsageLog(
                    date: usage.date,
                    modeName: existingUsage.modeName,
                    engine: usage.engine,
                    promptTokens: existingUsage.promptTokens + usage.promptTokens,
                    completionTokens: existingUsage.completionTokens + usage.completionTokens,
                    totalTokens: existingUsage.totalTokens + usage.totalTokens,
                    estimatedCost: existingUsage.estimatedCost.flatMap { previous in usage.estimatedCost.map { previous + $0 } },
                    audioDurationSeconds: existingUsage.audioDurationSeconds ?? usage.audioDurationSeconds
                )
            } else {
                history[index].usage = usage
            }

            settings.usageLogs.append(usage)
            cleanupOldLogs()
            saveSettings()
        }

        Storage.shared.updateTranscriptionHistoryEntry(history[index])
    }

    private func cleanupOldLogs() {
        let sevenDaysAgo = Date().addingTimeInterval(-7 * 24 * 60 * 60)
        settings.usageLogs.removeAll { $0.date < sevenDaysAgo }
    }

    func stopAll() {
        print("🛑 AppState: Stopping all audio services...")
        _ = recorder.stopRecording()
        recorder.stopMonitoring()
        LiveTranslatorManager.shared.stop()
    }

}
