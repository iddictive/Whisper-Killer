import SwiftUI
import AVFoundation

struct SetupWizardView: View {
    @EnvironmentObject var appState: AppState
    @ObservedObject var modelManager: ModelManager
    @ObservedObject private var dependencyInstaller = DependencyInstaller.shared
    @ObservedObject private var parakeetModelManager = ParakeetModelManager.shared
    var onComplete: () -> Void

    @State private var currentStep = 0
    @State private var selectedEngine: TranscriptionEngineType = .parakeet
    @State private var selectedCloudProvider: CloudProvider = .openAI
    @State private var customBaseURL = ""
    @State private var apiKey = ""
    @State private var apiValidationState: OpenAIAPIKeyValidationState = .idle
    @State private var selectedModel: LocalModelSize = .recommended
    @State private var selectedQwenModel: QwenASRModel = .recommended
    @State private var micGranted = false
    @State private var homebrewInstalled = false
    @State private var whisperInstalled = false

    private let stepTitles = [
        L.tr("Permissions", "Разрешения"),
        L.tr("Engine", "Движок"),
        L.tr("Ready", "Готово")
    ]

    var body: some View {
        ZStack {
            VisualEffectView(material: .sidebar, blendingMode: .behindWindow).ignoresSafeArea()
            VStack(spacing: 0) {
                stepIndicator.padding(.top, 28).padding(.horizontal, 32).padding(.bottom, 14)
                Divider().opacity(0.08)
                ScrollView(showsIndicators: false) {
                    Group {
                        switch currentStep {
                        case 0: permissionsStep
                        case 1: engineStep
                        default: readyStep
                        }
                    }
                    .padding(.horizontal, 32).padding(.vertical, 20)
                }
                .frame(maxHeight: .infinity)
                Divider().opacity(0.08)
                bottomBar.padding(.horizontal, 32).padding(.vertical, 14)
            }
        }
        .frame(width: 520, height: 450)
        .onAppear {
            selectedEngine = appState.settings.engineType
            selectedCloudProvider = appState.settings.cloudProvider
            customBaseURL = appState.settings.customCloudBaseURL
            apiKey = appState.settings.apiKey(for: selectedCloudProvider)
            selectedModel = appState.settings.localModelSize
            selectedQwenModel = appState.settings.qwenASRModel
            parakeetModelManager.selectModel(appState.settings.parakeetModel)
            parakeetModelManager.refresh()
            refreshStatus()
        }
        .onReceive(Timer.publish(every: 1.0, on: .main, in: .common).autoconnect()) { _ in
            if currentStep == 0 { refreshStatus() }
        }
    }

    // MARK: - Top Step Indicator

    private var stepIndicator: some View {
        HStack(spacing: 8) {
            ForEach(0..<stepTitles.count, id: \.self) { index in
                let isCurrent = index == currentStep
                let isDone = index < currentStep
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) { currentStep = index }
                } label: {
                    HStack(spacing: 6) {
                        Group {
                            if isDone {
                                Image(systemName: "checkmark").font(.system(size: 10, weight: .bold)).foregroundStyle(.white)
                            } else {
                                Text("\(index + 1)").font(.system(size: 11, weight: .semibold)).foregroundStyle(isCurrent ? .white : SW.secondaryText)
                            }
                        }
                        .frame(width: 20, height: 20)
                        .background(Circle().fill(isDone ? SW.success : (isCurrent ? SW.accent : SW.rowBackground)))
                        Text(stepTitles[index])
                            .font(.system(size: 12, weight: isCurrent ? .semibold : .medium))
                            .foregroundStyle(isCurrent ? SW.primaryText : SW.secondaryText)
                            .lineLimit(1)
                            .fixedSize(horizontal: true, vertical: false)
                    }
                    .padding(.horizontal, 10).padding(.vertical, 5)
                    .background(isCurrent ? SW.accent.opacity(0.10) : Color.clear)
                    .clipShape(RoundedRectangle(cornerRadius: SW.radiusSmall, style: .continuous))
                    .fixedSize()
                }
                .buttonStyle(.swPlainInteractive)

                if index < stepTitles.count - 1 {
                    Rectangle().fill(isDone ? SW.success.opacity(0.45) : SW.separator).frame(height: 1).frame(maxWidth: .infinity)
                }
            }
        }
    }

    // MARK: - Step 1: Welcome & Permissions

    private var permissionsStep: some View {
        VStack(spacing: 20) {
            VStack(spacing: 8) {
                Image(nsImage: NSApp.applicationIconImage)
                    .resizable().interpolation(.high).frame(width: 60, height: 60)
                Text("WhisperKiller")
                    .font(.system(size: 20, weight: .bold, design: .rounded)).foregroundStyle(SW.primaryText)
                Text(L.tr("Fast, private voice-to-text anywhere on your Mac.", "Быстрый и приватный голос в текст в любом приложении macOS."))
                    .font(.system(size: 13)).foregroundStyle(SW.secondaryText).multilineTextAlignment(.center)
            }
            .padding(.top, 4)

            VStack(spacing: 10) {
                permissionCard(
                    icon: "mic.fill",
                    title: L.tr("Microphone", "Микрофон"),
                    subtitle: L.tr("Needed to capture your voice for transcription.", "Нужен для записи голоса и распознавания речи."),
                    granted: micGranted,
                    actionTitle: L.tr("Grant", "Выдать")
                ) { requestMicPermission() }
                permissionCard(
                    icon: "hand.raised.fill",
                    title: L.tr("Accessibility", "Универсальный доступ"),
                    subtitle: L.tr("Needed for global hotkeys and pasting text into apps.", "Нужен для глобальных клавиш и вставки текста в приложения."),
                    granted: appState.isHotkeyTrusted,
                    actionTitle: L.tr("Open Settings", "Открыть настройки")
                ) {
                    appState.requestAccessibilityPermission()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { refreshStatus() }
                }
            }

            if appState.isTranslocated {
                HStack(spacing: 10) {
                    Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(SW.warning)
                    Text(L.tr("Move WhisperKiller to Applications so permissions persist.", "Переместите WhisperKiller в «Программы», чтобы разрешения сохранялись."))
                        .font(SW.compactFont).foregroundStyle(SW.secondaryText)
                    Spacer()
                    Button(L.tr("Applications", "Программы")) {
                        NSWorkspace.shared.open(URL(fileURLWithPath: "/Applications"))
                    }
                    .buttonStyle(.bordered).controlSize(.small)
                }
                .swCard()
            }
        }
    }

    private func permissionCard(
        icon: String, title: String, subtitle: String,
        granted: Bool, actionTitle: String, action: @escaping () -> Void
    ) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(granted ? SW.success : SW.accent)
                .frame(width: 36, height: 36)
                .background((granted ? SW.success : SW.accent).opacity(0.13))
                .clipShape(RoundedRectangle(cornerRadius: SW.radiusMedium, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(SW.titleFont).foregroundStyle(SW.primaryText)
                Text(subtitle).font(SW.compactFont).foregroundStyle(SW.secondaryText)
            }
            Spacer(minLength: 8)
            if granted {
                Label(L.tr("Granted", "Выдано"), systemImage: "checkmark.circle.fill")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(SW.success)
                    .padding(.horizontal, 10).padding(.vertical, 5)
                    .background(SW.success.opacity(0.12))
                    .clipShape(Capsule())
            } else {
                Button(actionTitle, action: action).buttonStyle(.borderedProminent).controlSize(.small)
            }
        }
        .swCard()
    }

    // MARK: - Step 2: Choose Engine & Model

    private var engineStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text(L.tr("Choose Transcription Engine", "Выберите движок распознавания"))
                    .font(.system(size: 16, weight: .bold)).foregroundStyle(SW.primaryText)
                Text(L.tr("Run fully offline on Apple Silicon or use a cloud API.", "Работайте полностью офлайн на Apple Silicon или через облачный API."))
                    .font(SW.bodyFont).foregroundStyle(SW.secondaryText)
            }

            TranscriptionEnginePicker(selection: $selectedEngine, presentation: .setupGrid, isReady: isEngineReady) { engine in
                appState.settings.engineType = engine
                appState.saveSettings()
            }

            switch selectedEngine {
            case .parakeet:
                ParakeetSettingsCard(
                    manager: parakeetModelManager,
                    selectedModel: $appState.settings.parakeetModel
                )
                .onChange(of: appState.settings.parakeetModel) { _, model in
                    parakeetModelManager.selectModel(model)
                    appState.saveSettings()
                }
            case .cloud: cloudSetupCard
            case .qwenASR: qwenSetupCard
            case .local: localWhisperSetupCard
            }
        }
    }

    private var cloudSetupCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Picker(L.tr("Provider", "Провайдер"), selection: $selectedCloudProvider) {
                ForEach(CloudProvider.allCases, id: \.self) { Text($0.localizedTitle).tag($0) }
            }
            .pickerStyle(.segmented).controlSize(.small).labelsHidden()
            .onChange(of: selectedCloudProvider) { oldProvider, newProvider in
                appState.settings.setAPIKey(apiKey, for: oldProvider)
                appState.settings.cloudProvider = newProvider
                apiKey = appState.settings.apiKey(for: newProvider)
                apiValidationState = .idle
            }

            if selectedCloudProvider == .custom {
                TextField("https://api.example.com/v1", text: $customBaseURL)
                    .textFieldStyle(.roundedBorder).font(SW.bodyFont)
                    .onChange(of: customBaseURL) { _, _ in apiValidationState = .idle }
            }

            HStack(spacing: 8) {
                MaskedAPIKeyField(apiKey: $apiKey, presentation: .roundedBorder) { apiValidationState = .idle }
                Button { validateCloudAPIKey() } label: {
                    if apiValidationState == .checking { ProgressView().controlSize(.mini) }
                    else { Text(L.tr("Check", "Проверить")) }
                }
                .buttonStyle(.bordered).controlSize(.small)
                .disabled(apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || apiValidationState == .checking)
            }

            HStack {
                if let status = apiValidationText {
                    Label(status, systemImage: apiValidationState == .valid ? "checkmark.circle.fill" : "info.circle.fill")
                        .font(SW.compactFont).foregroundStyle(apiValidationColor)
                }
                Spacer()
                if let url = selectedCloudProvider.apiKeysPageURL {
                    Link(L.tr("Get API key", "Получить ключ"), destination: url).font(SW.compactFont)
                }
            }
        }
        .swCard()
    }

    private var qwenSetupCard: some View {
        let runtimeReady = dependencyInstaller.isQwenASRRuntimeInstalled
        return VStack(alignment: .leading, spacing: 10) {
            dependencyRow(
                installed: runtimeReady,
                title: runtimeReady ? L.tr("MLX Runtime Ready", "MLX Runtime готов") : L.tr("MLX Runtime Required", "Требуется MLX Runtime"),
                isBusy: dependencyInstaller.isInstallingQwenASR || dependencyInstaller.isCheckingQwenASRRuntime,
                actionTitle: L.tr("Install", "Установить"),
                actionEnabled: QwenASRTranscriber.isAppleSilicon
            ) { dependencyInstaller.installQwenASRRuntime() }
            Divider().opacity(0.6)
            ForEach(QwenASRModel.allCases, id: \.self) { model in
                selectableModelRow(
                    title: model.localizedTitle, subtitle: model.sizeDescription,
                    isSelected: selectedQwenModel == model, isDownloaded: modelManager.isQwenModelDownloaded(model),
                    progress: dependencyInstaller.downloadingQwenASRModel == model ? Double(dependencyInstaller.qwenASRModelDownloadProgress) : nil,
                    canDownload: runtimeReady && dependencyInstaller.downloadingQwenASRModel == nil,
                    onSelect: { selectedQwenModel = model },
                    onDownload: { dependencyInstaller.downloadQwenASRModel(model, modelManager: modelManager) { selectedQwenModel = model } }
                )
            }
        }
        .swCard()
    }

    private var localWhisperSetupCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            dependencyRow(
                installed: homebrewInstalled,
                title: homebrewInstalled ? "Homebrew" : L.tr("Homebrew missing", "Homebrew не найден"),
                isBusy: false,
                actionTitle: dependencyInstaller.isInstallingHomebrew ? L.tr("Refresh", "Обновить") : L.tr("Install", "Установить"),
                actionEnabled: true
            ) {
                if dependencyInstaller.isInstallingHomebrew { refreshStatus() }
                else { dependencyInstaller.installHomebrew() }
            }
            dependencyRow(
                installed: whisperInstalled,
                title: whisperInstalled ? "whisper-cpp" : L.tr("whisper-cpp missing", "whisper-cpp не найден"),
                isBusy: dependencyInstaller.isInstallingWhisperCpp,
                actionTitle: L.tr("Install", "Установить"),
                actionEnabled: homebrewInstalled
            ) { dependencyInstaller.installWhisperCpp { refreshStatus() } }
            Divider().opacity(0.6)
            ForEach(LocalModelSize.allCases, id: \.self) { size in
                selectableModelRow(
                    title: size.rawValue, subtitle: "\(size.sizeDescription) · \(size.speedRating)",
                    isSelected: selectedModel == size, isDownloaded: modelManager.isModelDownloaded(size),
                    progress: modelManager.activeDownloads[size.rawValue]?.progress,
                    canDownload: true, onSelect: { selectedModel = size }, onDownload: { modelManager.downloadModel(size) }
                )
            }
        }
        .swCard()
    }

    private func dependencyRow(
        installed: Bool, title: String, isBusy: Bool,
        actionTitle: String, actionEnabled: Bool, action: @escaping () -> Void
    ) -> some View {
        HStack(spacing: 8) {
            Image(systemName: installed ? "checkmark.circle.fill" : "exclamationmark.circle.fill")
                .foregroundStyle(installed ? SW.success : SW.warning)
            Text(title).font(SW.bodyFont.weight(.medium))
            Spacer()
            if !installed {
                if isBusy { ProgressView().controlSize(.small) }
                else { Button(actionTitle, action: action).buttonStyle(.bordered).controlSize(.small).disabled(!actionEnabled) }
            }
        }
    }

    private func selectableModelRow(
        title: String, subtitle: String, isSelected: Bool, isDownloaded: Bool,
        progress: Double?, canDownload: Bool,
        onSelect: @escaping () -> Void, onDownload: @escaping () -> Void
    ) -> some View {
        HStack(spacing: 10) {
            Image(systemName: isSelected ? "largecircle.fill.circle" : "circle")
                .foregroundStyle(isSelected ? SW.accent : SW.secondaryText)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(SW.bodyFont.weight(.semibold))
                Text(subtitle).font(.system(size: 10)).foregroundStyle(SW.secondaryText)
            }
            Spacer()
            if isDownloaded {
                Image(systemName: "checkmark.circle.fill").foregroundStyle(SW.success)
            } else if let progress {
                ProgressView(value: progress).progressViewStyle(.linear).frame(width: 80)
            } else {
                Button(L.tr("Download", "Скачать"), action: onDownload)
                    .buttonStyle(.bordered).controlSize(.small).disabled(!canDownload)
            }
        }
        .padding(.vertical, 3).contentShape(Rectangle()).onTapGesture(perform: onSelect)
    }

    // MARK: - Step 3: Ready to Dictate

    private var readyStep: some View {
        VStack(spacing: 18) {
            VStack(spacing: 8) {
                Image(systemName: "checkmark.seal.fill").font(.system(size: 42)).foregroundStyle(SW.success)
                Text(L.tr("Ready to Dictate", "Всё готово к диктовке"))
                    .font(.system(size: 20, weight: .bold, design: .rounded)).foregroundStyle(SW.primaryText)
                Text(L.tr(
                    "Hold your shortcut in any app to speak, and press Tab while holding to switch modes.",
                    "Удерживайте горячую клавишу в любом приложении для записи, а Tab во время удержания — чтобы сменить режим."
                ))
                .font(SW.bodyFont).foregroundStyle(SW.secondaryText).multilineTextAlignment(.center).padding(.horizontal, 12)
            }
            .padding(.top, 12)

            VStack(spacing: 10) {
                HStack(spacing: 12) {
                    Image(systemName: "keyboard")
                        .font(.system(size: 16, weight: .medium)).foregroundStyle(SW.accent)
                        .frame(width: 32, height: 32).background(SW.accent.opacity(0.12))
                        .clipShape(RoundedRectangle(cornerRadius: SW.radiusMedium, style: .continuous))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(L.tr("Dictation Shortcut", "Горячая клавиша")).font(SW.titleFont)
                        Text(L.tr("Hold to dictate · Tab switches mode", "Удержание для записи · Tab меняет режим"))
                            .font(SW.compactFont).foregroundStyle(SW.secondaryText)
                    }
                    Spacer()
                    Text(appState.settings.hotkeyConfig.displayString)
                        .font(.system(size: 13, weight: .semibold, design: .monospaced))
                        .padding(.horizontal, 12).padding(.vertical, 6)
                        .background(SW.rowBackground)
                        .clipShape(RoundedRectangle(cornerRadius: SW.radiusSmall, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: SW.radiusSmall, style: .continuous).strokeBorder(SW.border, lineWidth: 1))
                }
                .swCard()
            }
        }
    }

    // MARK: - Bottom Bar

    private var bottomBar: some View {
        HStack {
            if currentStep > 0 {
                Button(L.tr("Back", "Назад")) { withAnimation(.easeInOut(duration: 0.2)) { currentStep -= 1 } }
                    .buttonStyle(.bordered)
            }
            Spacer()
            if currentStep < stepTitles.count - 1 {
                Button(L.tr("Continue", "Продолжить")) {
                    refreshStatus()
                    withAnimation(.easeInOut(duration: 0.2)) { currentStep += 1 }
                }
                .buttonStyle(.borderedProminent)
            } else {
                Button(L.tr("Start Using WhisperKiller", "Начать работу с WhisperKiller")) { finishSetup() }
                    .buttonStyle(.borderedProminent)
            }
        }
    }

    // MARK: - Helpers & Actions

    private func isEngineReady(_ type: TranscriptionEngineType) -> Bool {
        switch type {
        case .cloud: return !apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        case .local: return whisperInstalled && modelManager.isModelDownloaded(selectedModel)
        case .qwenASR: return dependencyInstaller.isQwenASRRuntimeInstalled && modelManager.isQwenModelDownloaded(selectedQwenModel)
        case .parakeet: return parakeetModelManager.isModelInstalled
        }
    }

    private var apiValidationText: String? {
        switch apiValidationState {
        case .idle: return nil
        case .checking: return L.tr("Checking key…", "Проверяю ключ…")
        case .valid: return L.tr("Key is valid", "Ключ валиден")
        case .invalid: return L.tr("Key is invalid", "Ключ невалиден")
        case .networkError(let msg): return msg
        case .failed(let code): return L.tr("HTTP \(code)", "HTTP \(code)")
        }
    }

    private var apiValidationColor: Color {
        switch apiValidationState {
        case .valid: return SW.success
        case .invalid, .networkError, .failed: return SW.danger
        case .idle, .checking: return SW.secondaryText
        }
    }

    private func requestMicPermission() {
        AVCaptureDevice.requestAccess(for: .audio) { granted in
            DispatchQueue.main.async {
                micGranted = granted
                if !granted, let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Microphone") {
                    NSWorkspace.shared.open(url)
                }
            }
        }
    }

    private func refreshStatus() {
        micGranted = AVCaptureDevice.authorizationStatus(for: .audio) == .authorized
        dependencyInstaller.refreshHomebrewStatus()
        homebrewInstalled = dependencyInstaller.isHomebrewInstalled
        whisperInstalled = LocalWhisper.findWhisperBinary() != nil
        modelManager.refreshDownloadedModels()
    }

    private func validateCloudAPIKey() {
        apiValidationState = .checking
        let key = apiKey
        let config = CloudAPIConfiguration(provider: selectedCloudProvider, customBaseURL: customBaseURL)
        Task {
            let result = await OpenAIAPIKeyValidator.validate(key, configuration: config)
            await MainActor.run { apiValidationState = result }
        }
    }

    private func finishSetup() {
        appState.settings.cloudProvider = selectedCloudProvider
        appState.settings.customCloudBaseURL = customBaseURL.trimmingCharacters(in: .whitespacesAndNewlines)
        appState.settings.setAPIKey(apiKey.trimmingCharacters(in: .whitespacesAndNewlines), for: selectedCloudProvider)
        appState.invalidateOpenAIModelCatalog()
        appState.settings.engineType = selectedEngine
        appState.settings.localModelSize = selectedModel
        appState.settings.qwenASRModel = selectedQwenModel
        if !appState.settings.hasOpenAIAPIKey { appState.settings.selectedModeName = "Raw" }
        appState.settings.setupCompleted = true
        appState.saveSettings()
        appState.reloadHotkeyManager()
        onComplete()
    }
}
