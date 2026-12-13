import SwiftUI

struct MenuBarView: View {
    @EnvironmentObject var appState: AppState
    @ObservedObject private var dependencyInstaller = DependencyInstaller.shared
    @State private var modeRailContainerWidth: CGFloat = 0
    @State private var modeRailContentMinX: CGFloat = 0
    @State private var modeRailContentMaxX: CGFloat = 0

    private let popoverMinWidth: CGFloat = 420
    private let popoverIdealWidth: CGFloat = 450
    private let popoverMaxWidth: CGFloat = 520

    private var selectedInputDeviceName: String {
        appState.availableInputDevices.first(where: { $0.uniqueID == appState.settings.selectedInputDeviceID })?.localizedName
            ?? L.tr("Default", "Системный")
    }

    var body: some View {
        VStack(spacing: 0) {
            mainContent
        }
        .frame(
            minWidth: popoverMinWidth,
            idealWidth: popoverIdealWidth,
            maxWidth: popoverMaxWidth,
            alignment: .top
        )
        .fixedSize(horizontal: false, vertical: true)
        .background(VisualEffectView(material: .sidebar, blendingMode: .behindWindow).ignoresSafeArea())
    }

    private var mainContent: some View {
        VStack(spacing: 0) {
            warningCenter

            headerControls
            .padding(.horizontal, 16)
            .padding(.vertical, 10)

            if appState.hasAvailableAIRefinement {
                Divider()

                modeToolbar
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
            }

            // ─── Last Transcription ─────────────
            if let lastText = appState.lastTranscription {
                Divider()
                VStack(alignment: .leading, spacing: 8) {
                    Text(L.tr("Last transcription", "Последняя транскрипция"))
                        .font(SW.labelFont)
                        .foregroundStyle(.secondary)

                    Text(lastText)
                        .font(SW.compactFont)
                        .lineLimit(4)
                        .foregroundStyle(.primary)

                    Button {
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString(lastText, forType: .string)
                        appState.copiedFeedback = true
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                            appState.copiedFeedback = false
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: appState.copiedFeedback ? "checkmark" : "doc.on.doc.fill")
                                .font(.system(size: 12, weight: .semibold))
                            Text(appState.copiedFeedback ? L.tr("Copied", "Скопировано") : L.tr("Copy", "Копировать"))
                                .font(.system(size: 12, weight: .semibold))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 7)
                        .foregroundStyle(.white)
                        .background(
                            RoundedRectangle(cornerRadius: SW.radiusMedium, style: .continuous)
                                .fill(appState.copiedFeedback ? SW.accent.opacity(0.3) : SW.accent)
                        )
                    }
                    .buttonStyle(.swPlainInteractive)
                    .animation(.easeInOut(duration: 0.2), value: appState.copiedFeedback)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
            }

            // ─── Error ──────────────────────────
            if let error = appState.lastError {
                Divider()
                HStack(spacing: 8) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange)

                    VStack(alignment: .leading, spacing: 3) {
                        Text(error)
                            .font(.caption)
                            .foregroundStyle(.orange)
                            .lineLimit(2)

                        if isMissingWhisperCppError {
                            if !dependencyInstaller.isHomebrewInstalled {
                                Text(dependencyInstaller.homebrewStatus.isEmpty ? L.tr("Homebrew required", "Сначала нужен Homebrew") : dependencyInstaller.homebrewStatus)
                                    .font(.system(size: 10))
                                    .foregroundStyle(.orange.opacity(0.85))
                                    .lineLimit(2)
                            } else if dependencyInstaller.isInstallingWhisperCpp {
                                HStack(spacing: 6) {
                                    ProgressView()
                                        .controlSize(.mini)
                                    Text(L.tr("Installing whisper-cpp…", "Устанавливаю whisper-cpp…"))
                                        .font(.system(size: 10, weight: .medium))
                                        .foregroundStyle(.orange)
                                }
                            } else if !dependencyInstaller.whisperCppStatus.isEmpty {
                                Text(dependencyInstaller.whisperCppStatus)
                                    .font(.system(size: 10))
                                    .foregroundStyle(.orange.opacity(0.85))
                                    .lineLimit(2)
                            }
                        }
                    }

                    Spacer()

                    if isMissingWhisperCppError {
                        Button {
                            if dependencyInstaller.isHomebrewInstalled {
                                dependencyInstaller.installWhisperCpp {
                                    if dependencyInstaller.isWhisperCppInstalled {
                                        appState.clearError()
                                    }
                                }
                            } else {
                                dependencyInstaller.installHomebrew()
                            }
                        } label: {
                            Text(dependencyInstaller.isHomebrewInstalled ? L.tr("Install", "Установить") : L.tr("Install Brew", "Установить Brew"))
                                .font(.system(size: 10, weight: .semibold))
                        }
                        .buttonStyle(.swPlainInteractive)
                        .disabled(dependencyInstaller.isInstallingWhisperCpp || dependencyInstaller.isInstallingHomebrew)
                    }

                    Button {
                        appState.clearError()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.orange.opacity(0.8))
                    }
                    .buttonStyle(.swPlainInteractive)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(Color.orange.opacity(0.1))
                .swInteractiveHover(isActive: !isMissingWhisperCppError)
                .onTapGesture {
                    if !isMissingWhisperCppError {
                        appState.clearError()
                    }
                }
            }

            Divider()

            // ─── Navigation ─────────────────────
            VStack(spacing: 0) {
                menuButton(icon: "doc.badge.plus", title: L.tr("Transcribe File...", "Транскрибировать файл...")) {
                    AppDelegate.shared?.showFileTranscription()
                }
                menuButton(icon: "video.badge.waveform", title: L.tr("Import Meet Recording...", "Импортировать запись Meet...")) {
                    AppDelegate.shared?.showFileTranscription()
                    appState.requestGoogleMeetImport()
                }

                menuButton(icon: "clock", title: L.tr("History", "История")) {
                    AppDelegate.shared?.showHistory()
                }
                menuButton(icon: "bubble.left.and.text.bubble.right", title: "AI Chat") {
                    AppDelegate.shared?.showAIChat()
                }
            }

            Divider()

            menuButton(icon: "gear", title: L.tr("Settings", "Настройки")) {
                AppDelegate.shared?.showSettings()
            }
            menuButton(icon: "arrow.clockwise", title: L.tr("Check for Updates...", "Проверить обновления...")) {
                GitHubUpdater.shared.checkForUpdates(manual: true)
            }
            menuButton(icon: "wand.and.stars", title: L.tr("Setup Wizard", "Мастер настройки")) {
                AppDelegate.shared?.showSetupWizard()
            }

            Divider()

            menuButton(icon: "power", title: L.tr("Quit", "Выйти")) {
                NSApplication.shared.terminate(nil)
            }
        }
        .frame(
            minWidth: popoverMinWidth,
            idealWidth: popoverIdealWidth,
            maxWidth: .infinity,
            alignment: .top
        )
        .onAppear {
            if !appState.settings.setupCompleted {
                DispatchQueue.main.async {
                    AppDelegate.shared?.showSetupWizard()
                }
            }
        }
    }

    private var headerControls: some View {
        HStack(spacing: 6) {
            inputDeviceMenu

            sourceMenu

            Spacer(minLength: 6)

            diarizationButton

            recordButton

            if AppState.liveTranslatorFeatureAvailable && appState.settings.liveTranslatorEnabled {
                liveTranslatorButton
            }

            if appState.isProcessingActive {
                ProgressView().controlSize(.mini)
            }
        }
    }

    @ViewBuilder
    private var warningCenter: some View {
        if !appState.isHotkeyTrusted || appState.isAPIKeyInvalid {
            VStack(spacing: 0) {
                if !appState.isHotkeyTrusted {
                    warningRow(
                        title: L.tr("Accessibility access needed", "Нужен Accessibility")
                    ) {
                        appState.requestAccessibilityPermission()
                    }
                }

                if !appState.isHotkeyTrusted && appState.isAPIKeyInvalid {
                    Divider()
                        .padding(.leading, 34)
                }

                if appState.isAPIKeyInvalid {
                    warningRow(
                        title: L.tr("OpenAI API key is invalid", "OpenAI API key недействителен")
                    ) {
                        AppDelegate.shared?.showSettings()
                    }
                }
            }
            .background(
                RoundedRectangle(cornerRadius: SW.radiusMedium, style: .continuous)
                    .fill(SW.warning.opacity(0.12))
            )
            .overlay(
                RoundedRectangle(cornerRadius: SW.radiusMedium, style: .continuous)
                    .strokeBorder(SW.warning.opacity(0.24), lineWidth: 1)
            )
            .padding(.horizontal, 8)
            .padding(.top, 8)
            .padding(.bottom, 4)
        }
    }

    private func warningRow(
        title: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 12))
                    .foregroundStyle(SW.warning)

                Text(title)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(SW.primaryText)
                    .lineLimit(1)

                Spacer(minLength: 8)

                Image(systemName: "arrow.right")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(SW.secondaryText)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .contentShape(Rectangle())
        }
        .buttonStyle(.swPlainInteractive)
    }

    private var modeToolbar: some View {
        let activeModeName = appState.isModeEnabled(appState.settings.selectedMode)
            ? appState.settings.selectedModeName
            : TranscriptionMode.raw.name
        let fadeLeading = modeRailContentMinX < -2
        let fadeTrailing = modeRailContainerWidth > 0 && modeRailContentMaxX > modeRailContainerWidth + 2

        return HStack(spacing: 8) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(appState.settings.allModes) { mode in
                        let isEnabled = appState.isModeEnabled(mode)
                        let isSelected = activeModeName == mode.name

                        Button {
                            guard isEnabled else { return }
                            appState.settings.selectedModeName = mode.name
                            appState.saveSettings()
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: isEnabled ? mode.icon : "lock.fill")
                                    .font(.system(size: 10, weight: .semibold))
                                Text(mode.localizedName)
                                    .font(.system(size: 11, weight: .semibold))
                                    .lineLimit(1)
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 6)
                            .background(isSelected ? SW.accent.opacity(0.14) : SW.rowBackground)
                            .foregroundStyle(isSelected ? SW.accent : (isEnabled ? SW.primaryText : SW.secondaryText))
                            .clipShape(RoundedRectangle(cornerRadius: SW.radiusSmall, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: SW.radiusSmall, style: .continuous)
                                    .strokeBorder(isSelected ? SW.accent.opacity(0.32) : SW.border, lineWidth: 1)
                            )
                        }
                        .buttonStyle(.swPlainInteractive)
                        .disabled(!isEnabled)
                        .help(modeHelpText(for: mode, isEnabled: isEnabled))
                    }
                }
                .background(
                    GeometryReader { geo in
                        let frame = geo.frame(in: .named("modeRail"))
                        Color.clear
                            .preference(key: ModeRailBoundsPreferenceKey.self, value: CGRect(x: frame.minX, y: 0, width: frame.width, height: 1))
                    }
                )
            }
            .coordinateSpace(name: "modeRail")
            .background(
                GeometryReader { geo in
                    Color.clear
                        .onAppear { modeRailContainerWidth = geo.size.width }
                        .onChange(of: geo.size.width) { _, w in modeRailContainerWidth = w }
                }
            )
            .onPreferenceChange(ModeRailBoundsPreferenceKey.self) { rect in
                modeRailContentMinX = rect.minX
                modeRailContentMaxX = rect.maxX
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .mask(
                LinearGradient(
                    stops: [
                        .init(color: fadeLeading ? .clear : .black, location: 0.0),
                        .init(color: .black, location: fadeLeading ? 0.04 : 0.0),
                        .init(color: .black, location: fadeTrailing ? 0.93 : 1.0),
                        .init(color: fadeTrailing ? .clear : .black, location: 1.0)
                    ],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )

        }
    }

    private func modeHelpText(for mode: TranscriptionMode, isEnabled: Bool) -> String {
        if isEnabled {
            return mode.localizedDescription
        }

        if !appState.settings.enablePostProcessing {
            return L.tr("Enable AI Refinement to unlock this mode.", "Включите AI-обработку, чтобы открыть этот режим.")
        }

        return L.tr("This mode is unavailable.", "Этот режим недоступен.")
    }

    private var sourceMenu: some View {
        Menu {
            ForEach(TranscriptionEngineType.allCases, id: \.self) { type in
                Toggle(isOn: Binding(
                    get: { appState.settings.engineType == type },
                    set: { isSelected in
                        if isSelected {
                            appState.settings.engineType = type
                            appState.saveSettings()
                        }
                    }
                )) {
                    Text(type.localizedTitle)
                }
                .disabled(!appState.isTranscriptionEngineSelectableFromMenu(type))
            }
        } label: {
            HStack(spacing: 4) {
                Image(systemName: appState.settings.engineType.icon)
                    .font(.system(size: 8))
                Text(appState.settings.engineType.localizedShortTitle)
                    .font(.system(size: 10, weight: .medium))
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
                Image(systemName: "chevron.down")
                    .font(.system(size: 6))
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(SW.rowBackground)
            .clipShape(RoundedRectangle(cornerRadius: SW.radiusSmall, style: .continuous))
            .swInteractiveHover()
        }
        .menuStyle(.borderlessButton)
        .fixedSize()
    }

    private var inputDeviceMenu: some View {
        Menu {
            Toggle(isOn: Binding(
                get: { appState.settings.selectedInputDeviceID == nil },
                set: { isSelected in
                    if isSelected {
                        appState.settings.selectedInputDeviceID = nil
                        appState.saveSettings()
                    }
                }
            )) {
                Text(L.tr("System Default", "Системный"))
            }

            Divider()

            ForEach(appState.availableInputDevices, id: \.uniqueID) { device in
                Toggle(isOn: Binding(
                    get: { appState.settings.selectedInputDeviceID == device.uniqueID },
                    set: { isSelected in
                        if isSelected {
                            appState.settings.selectedInputDeviceID = device.uniqueID
                            appState.saveSettings()
                        }
                    }
                )) {
                    Text(device.localizedName)
                }
            }
        } label: {
            HStack(spacing: 4) {
                Image(systemName: "mic.fill")
                    .font(.system(size: 8))
                Text(selectedInputDeviceName)
                    .font(.system(size: 10, weight: .medium))
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .frame(maxWidth: 86, alignment: .leading)
                Image(systemName: "chevron.down")
                    .font(.system(size: 6))
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(SW.rowBackground)
            .clipShape(RoundedRectangle(cornerRadius: SW.radiusSmall, style: .continuous))
            .swInteractiveHover()
        }
        .menuStyle(.borderlessButton)
        .frame(maxWidth: 122, alignment: .leading)
        .fixedSize(horizontal: false, vertical: true)
        .help(selectedInputDeviceName)
    }

    private var diarizationButton: some View {
        Button {
            if appState.settings.canUseSpeakerDiarization {
                appState.settings.enableSpeakerDiarization.toggle()
                appState.saveSettings()
            } else {
                appState.showError(L.tr("Use Cloud (OpenAI) and add an OpenAI API key to use diarization.", "Для диаризации выберите Облако (OpenAI) и добавьте OpenAI API key."))
            }
        } label: {
            HStack(spacing: 5) {
                Image(systemName: appState.settings.enableSpeakerDiarization ? "person.2.wave.2.fill" : "person.2.wave.2")
                    .font(.system(size: 10, weight: .semibold))
                Text(appState.settings.enableSpeakerDiarization ? L.tr("Diar On", "Спикеры") : L.tr("Diar", "Спикеры"))
                    .font(.system(size: 10, weight: .semibold))
                    .lineLimit(1)
            }
            .foregroundStyle(appState.settings.enableSpeakerDiarization ? SW.accent : SW.primaryText)
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .background(
                RoundedRectangle(cornerRadius: SW.radiusSmall, style: .continuous)
                    .fill(appState.settings.enableSpeakerDiarization ? SW.accent.opacity(0.12) : SW.rowBackground)
            )
        }
        .buttonStyle(.swPlainInteractive)
        .fixedSize()
        .help(appState.settings.canUseSpeakerDiarization
              ? L.tr("Toggle native OpenAI speaker diarization.", "Включить или выключить нативную OpenAI-диаризацию спикеров.")
              : L.tr("Cloud (OpenAI) and an OpenAI API key are required for diarization.", "Для диаризации нужны Облако (OpenAI) и OpenAI API key."))
    }

    private var recordButton: some View {
        Button {
            appState.toggleFromMenuBar()
        } label: {
            HStack(spacing: 5) {
                Image(systemName: appState.state == .recording ? "stop.fill" : appState.state == .starting ? "hourglass" : "mic.fill")
                    .font(.system(size: 10))
                Text(appState.state == .recording ? L.tr("Stop", "Стоп") : appState.state == .starting ? "..." : L.tr("Rec", "Запись"))
                    .font(.system(size: 10, weight: .semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)
            }
            .foregroundStyle(appState.state == .recording ? .white : .primary)
            .padding(.horizontal, 9)
            .padding(.vertical, 5)
            .frame(minWidth: 54)
            .background(
                RoundedRectangle(cornerRadius: SW.radiusSmall, style: .continuous)
                    .fill(appState.state == .recording ? SW.danger : SW.rowBackground)
            )
        }
        .buttonStyle(.swPlainInteractive)
        .fixedSize()
        .disabled(appState.state == .starting)
    }

    private var liveTranslatorButton: some View {
        Button {
            appState.toggleLiveTranslator()
        } label: {
            HStack(spacing: 5) {
                Image(systemName: appState.showLiveTranslatorOverlay ? "stop.circle.fill" : "captions.bubble.fill")
                    .font(.system(size: 10))
                Text(appState.showLiveTranslatorOverlay ? L.tr("Stop", "Стоп") : L.tr("Live", "Перевод"))
                    .font(.system(size: 10, weight: .semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)
            }
            .foregroundStyle(appState.showLiveTranslatorOverlay ? .white : .primary)
            .padding(.horizontal, 9)
            .padding(.vertical, 5)
            .frame(minWidth: 50)
            .background(
                RoundedRectangle(cornerRadius: SW.radiusSmall, style: .continuous)
                    .fill(appState.showLiveTranslatorOverlay ? SW.accent : SW.rowBackground)
            )
        }
        .buttonStyle(.swPlainInteractive)
        .fixedSize()
    }

    private func menuButton(icon: String, title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
                    .frame(width: 20, alignment: .center)
                Text(title)
                    .font(.system(size: 13))
                    .lineLimit(1)
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .contentShape(Rectangle())
        }
        .buttonStyle(.swPlainInteractive)
    }

    private var isMissingWhisperCppError: Bool {
        guard let err = appState.lastError else { return false }
        return err.localizedCaseInsensitiveContains("whisper-cpp not found")
            || err.localizedCaseInsensitiveContains("whisper.cpp not found")
    }
}

private struct ModeRailBoundsPreferenceKey: PreferenceKey {
    static var defaultValue: CGRect = .zero
    static func reduce(value: inout CGRect, nextValue: () -> CGRect) {
        value = nextValue()
    }
}
