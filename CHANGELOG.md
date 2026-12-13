# Changelog

All notable updates to WhisperKiller — written for the people who use it every day.

## [Unreleased]

## [5.0.3] - 2026-12-13

### Added
- **Smart caret-jump guard during live streaming**: Clicking earlier in your text or switching apps with `Cmd+Tab` pauses live typing instead of splitting words mid-sentence. In native apps, Electron (VS Code, Antigravity, Slack, Notion), and Chromium/Web apps (Chrome, ChatGPT, Codex), WhisperKiller wakes native Accessibility trees and tracks your real blinking caret — automatically resuming when you return to the end or click `⏸` in the pill.
- **Post-delivery status pill**: After dictation finishes (`Sent`, `Inserted`, or `Copied`), the floating pill stays visible for ~3 seconds with a one-click `Copy` button (hidden when already copied) and full transcript preview on hover; hovering pauses auto-dismiss.

### Changed
- **Cleaner floating pill**: Moved the streaming lightning toggle to the right of the timer right before the close button, with flicker-free `⚡ ↔ ⏸` transitions.
- **More responsive live waveform**: Removed the half-second right-edge lag, adapted gain automatically for calm speech from a distance, eliminated false `Low` warnings, and added per-bar red clipping indicators strictly for real microphone overload.
- **Smoother Dev workflow**: Launching the Dev build automatically closes any running production instance so hotkeys never collide.

---

## [5.0.2] - 2026-12-13

### Added
- **Smarter, smoother live streaming**: Dictation keeps rolling phrase context as you speak, cutting word errors roughly in half and eliminating stray "Thank you" / "Yeah" hallucinations during pauses. Choose **Auto**, **Fast**, or **Balanced** in Settings.
- **Adaptive Self-Learning (`Settings → Learning`)**: WhisperKiller quietly learns your jargon, product names, and mixed-language terms from your active window, manual edits after pasting, and optional AI Mentor distillation — then applies fixes locally in milliseconds.

### Changed
- **New macOS app icon**: Solid 3D glass microphone icon with a dark obsidian finish across Dock, Finder, Setup Wizard, and Menu Bar.
- **Cleaner Settings**: Self-learning now lives in its own tab, dividers are softer, and empty unreleased cards stay hidden in Changelog.

### Fixed
- **Clean streaming finish & Auto-Enter**: Fixed duplicated words at phrase seams and ensured the final words always land in your text field before Auto-Enter sends the message.
- **Reliable formatting & manual rules**: Multi-line pastes keep all line breaks and symbols intact, and you can pin casing-only rules like `github → GitHub`.

---

## [5.0.1] - 2026-12-13

### Fixed
- **Menu Bar layout**: Kept the microphone picker compact so long device names never push header buttons off-screen.
- **Setup Wizard**: Restored the GitHub Star card on the final step and cleaned up stale hotkey hints.

---

## [5.0] - 2026-12-13

### Added
- **Live Streaming Dictation**: Words appear directly inside your active app as you speak, with automatic focus pinning (switch apps mid-sentence and WhisperKiller pauses typing until you come back).
- **Rebuilt Live Translator**: Real-time translation for both your microphone and system audio (calls, streams, videos) in a resizable floating subtitle window — including 100% offline translation on Apple Silicon.
- **Local Speaker Diarization & Custom Vocabulary**: Automatically separate speakers in meetings and boost custom terms, names, and jargon locally for free.
- **Clickable Word Timestamps & Local Read-Aloud**: Click any word in a saved transcript to jump straight to that moment in the audio, or listen to transcripts and AI Chat replies aloud offline.
- **More Cloud & Local Choices**: One-click presets for OpenAI, Groq, Mistral, OpenRouter, custom OpenAI-compatible endpoints, and Cohere 2.0 Nano.
- **New 3-Step Onboarding**: Faster, cleaner first-run setup (`Permissions → Engine → Ready`).

### Changed
- **Instant repeat dictations**: Your active local model stays warm in memory while you work and automatically frees RAM when idle.
- **Cleaner interface**: Quieter hover states, smoother scrolling, and AI mode controls stay out of your way unless an AI provider is configured.

### Fixed
- **Permissions & hotkeys**: Clicking Record without Accessibility permission takes you straight to System Settings, clipboard contents are reliably restored after pasting, emoji insert cleanly, and custom microphone switching works reliably.

---

## [4.0.3] - 2026-10-06

### Fixed
- **Smoother recording pill**: The floating capsule fades in and out cleanly without flickering when you start and stop quickly.
- **Permission prompt**: The Accessibility helper card stays out of the way instead of stealing focus from System Settings.

---

## [4.0.2] - 2026-10-05

### Fixed
- **Reliable global hotkeys**: Hotkeys cleanly recover if Accessibility access is toggled or restarted, without ever blocking normal keyboard input.
- **Cleaner error messages**: Recording errors stay compact on a single line in the floating pill while keeping full details in History.
- **Local model loading**: Existing local Whisper models are preserved and detected reliably after updates.

---

## [4.0.1] - 2026-10-05

### Added
- **Parakeet Ultra**: Faster, sharper on-device Apple Silicon speech recognition with zero cloud fees.
- **History Storage Manager**: See how much space recordings, Meet imports, and models use — and delete audio files while keeping your text transcripts.
- **Custom OpenAI-Compatible Providers**: Plug in any compatible API endpoint and choose models freely for dictation, formatting, and AI Chat.

### Changed
- **Refreshed History & Capsule**: Lighter borderless history cards, sticky search, smoother capsule animations that respect Reduce Motion, and cleaner window headers.
- **Updated default models**: Newer local and cloud defaults for fresh installs while preserving your existing choices.

### Fixed
- **Safe cleanup during imports**: Active Google Meet and Drive downloads finish cleanly before storage cleanup runs.
- **Settings & local Whisper**: Unified Settings window behavior and prevented local Whisper from hanging on newer installs.

---

## [3.58] - 2026-09-22

### Fixed
- **Accurate in-app release notes**: Installed builds show release notes matching your actual version.

---

## [3.57] - 2026-09-22

### Changed
- **Cleaner AI Chat controls**: Harmonized voice, send, and picker buttons, and hid model selectors when no API key is set.

---

## [3.56] - 2026-09-22

### Changed
- **AI Chat transcript workspace**: Search your full history, attach multiple voice notes or meeting transcripts at once, and kick off summaries or action items in one click.
- **Richer chat context**: Attached transcripts keep their full text across longer follow-up conversations.

---

## [3.55] - 2026-09-16

### Added
- **Spotlight Search**: Find past dictations and meeting notes straight from macOS Spotlight and Shortcuts.

### Fixed
- **History toolbar**: Polished titlebar actions and button behavior in the History window.

---

## [3.54] - 2026-09-12

### Fixed
- **Clearer update alerts**: Release highlights stay readable in compact update dialogs.

---

## [3.53] - 2026-09-12

### Changed
- **Clearer update checks**: Manual update checks always confirm whether you're up to date and show top highlights for new versions.
- **Unified warning bar**: Accessibility and API key alerts share one clean banner in the main menu.
- **Automatic local fallback**: If cloud credentials are missing or invalid, recordings automatically fall back to your ready local engine instead of failing.

---

## [3.52] - 2026-09-12

### Removed
- **Retired experimental engine**: Removed GigaAM to keep the engine list focused and reliable.

### Changed
- **Smooth migration & unified picker**: Users on retired engines keep all other preferences, and engine selection looks consistent across Settings and Setup Wizard.

---

## [3.51] - 2026-09-10

### Added
- **Live API key validation**: Immediately flags expired or invalid API keys so you never lose a dictation to an auth error.
- **In-Wizard model downloads**: Download local speech models with live progress bars right inside the Setup Wizard.

### Changed
- **Refreshed Setup Wizard**: Native macOS translucent styling, clear engine readiness indicators, and a cleaner finish screen.

### Fixed
- **Offline changelog**: Release notes are available inside the app even without an internet connection.

---

## [3.50] - 2026-09-10

### Added
- **Text Casing & Punctuation Controls**: Choose `lowercase`, `UPPERCASE`, `Sentence case`, or `Title Case`, toggle punctuation on/off, or strip specific marks (periods, commas, dashes, quotes) with a live preview.
- **In-App Changelog**: Browse release notes directly inside Settings.

### Changed
- **Native macOS feel**: Quieter, native button hover feedback and cleaner engine labels in the menu bar.

### Fixed
- **Settings & menu spacing**: Smoother scrolling fade under window headers and cleaner dropdown alignment.

---

## [3.49] - 2026-09-10

### Fixed
- **Window restoration**: Minimized standalone windows now reopen reliably from the menu bar.

---

## [3.48] - 2026-09-10

### Added
- **Parakeet Offline Engine**: Fast on-device Apple Silicon speech recognition with zero cloud fees.

### Changed
- **Unified window styling**: Consistent native glass backgrounds and tighter Settings layout across all windows.

---

## [3.47] - 2026-09-04

### Added
- **Automatic new cloud models**: New OpenAI transcription models appear automatically without waiting for an app update.

### Performance
- **Faster cloud uploads**: Smaller, optimized audio uploads for snappier cloud transcription.

---

## [3.46] - 2026-08-28

### Security
- **Signed releases**: Stricter macOS code signing across release builds so permissions stay intact across updates.

---

## [3.45] - 2026-08-28

### Changed
- **Live Translator & permissions**: Refined floating subtitle controls and kept Accessibility permissions intact across windows.

---

## [3.44] - 2026-07-24

### Added
- **Cleaner AI Chat context**: Attached transcripts stay cleanly separated from your prompts, with support for selecting across recent model generations.

---

## [3.43] - 2026-07-24

### Changed
- **File Queue & Meet cache**: Simpler completed file cards and local caching for Google Meet recordings so files aren't re-downloaded.

---

## [3.40] - 2026-06-26

### Changed
- **Native macOS dialogs**: Switched update prompts and permission notices to standard macOS alerts.

---

## [3.35] - 2026-06-08

### Added
- **Optional Dock Mode**: Run WhisperKiller as a standard Dock app or keep it menu-bar-only.
- **Reliable microphone startup**: Prevented audio input stalls when launching dictation.

---

## [3.20] - 2026-05-28

### Added
- **Cloud Speaker Diarization**: Identify different speakers in cloud transcriptions.
- **Live progress pill**: See transcription stages and progress directly inside the floating pill.
- **Masked API keys**: Stored API keys stay hidden in Settings.

---

## [3.10] - 2026-05-21

### Added
- **Floating AI Chat**: Dedicated window for quick questions, rewrites, and summaries.
- **Google Meet Import**: Connect your Google Calendar to import and transcribe recorded Meet sessions directly.
- **Smarter batch queues**: Automatic retries and pacing for large multi-file transcription queues.

---

## [3.0] - 2026-05-01

### Changed
- **Full interface refresh**: Rebuilt Menu Bar, File Queue, History, Settings, and Setup Wizard.

### Fixed
- **Cleaner transcripts & insertion**: Better filtering of stray subtitle credits/repetitions, upfront permission checks, and cleaner modifier-key release after pasting.

---

## [2.0.72] - 2026-04-29

### Added
- **Guided local Whisper install**: One-click local Whisper setup right from the app.

---

## [2.0.71] - 2026-04-15

### Fixed
- **Compact menu bar popover**: Removed extra blank space at the bottom of the menu.

---

## [2.0.70] - 2026-04-15

### Changed
- **Cancel anytime**: Added cancellation during local transcription and AI processing.

---

## [2.0.69] - 2026-04-06

### Fixed
- **Adaptive menu bar height**: Popover resizes cleanly to fit its current content.

---

## [2.0.68] - 2026-04-06

### Added
- **Built-in profanity filters**: Included English and Russian wordlists out of the box.

---

## [2.0.67] - 2026-04-05

### Added
- **Custom profanity lists**: Import and manage your own filtered wordlists in Settings.

---

## [2.0.66] - 2026-03-31

### Fixed
- **Never lose a recording**: Failed transcriptions keep their audio saved in History so you can retry later.

---

## [2.0.65] - 2026-03-29

### Fixed
- **Smoother recovery**: Improved API key checks, saved-recording recovery, and overlay positioning.

---

## [2.0.64] - 2026-03-26

### Fixed
- **Clean speech endings**: Preserved the final words when releasing the hotkey and stabilized app updates.

---

## [2.0.63] - 2026-03-26

### Added
- **Re-transcribe from History**: Re-run any saved recording with a different engine or mode.

---

## [2.0.62] - 2026-03-26

### Added
- **User Story mode**: Turn spoken product requirements into structured user stories with acceptance criteria.

### Changed
- **Live Translator**: Improved microphone and system-audio translation quality.

---

## [2.0.61] - 2026-03-25

### Added
- **Automatic file summaries**: Imported files get an automatic summary saved alongside the transcript.

---

## [2.0.60] - 2026-03-25

### Fixed
- **Unified speaker separation**: Simplified cloud speaker diarization through OpenAI.

---

## [2.0.59] - 2026-03-09

### Fixed
- **Local transcription stability**: Fixed hangs, voice-detection crashes, and first-run defaults.

---

## [2.0.58] - 2026-03-06

### Changed
- **File transcription polish**: Cleaner queue cards, better time-range selection, and fewer Whisper artifacts.

---

## [2.0.57] - 2026-03-06

### Added
- **Audio/video trimming**: Pick the exact start and end range to transcribe with a dual slider.

### Changed
- **Fresh accent color**: Switched the app accent to native blue.

---

## [2.0.56] - 2026-03-06

### Changed
- **Easier file queue buttons**: Larger Start and Cancel buttons on queue cards.

---

## [2.0.55] - 2026-03-06

### Changed
- **Start on your cue**: Imported files wait until you hit Start or Start All instead of running immediately.

---

## [2.0.54] - 2026-03-06

### Fixed
- **Cleaner cloud transcripts**: Suppressed stray subtitle credits and repeated closing phrases.

---

## [2.0.53] - 2026-03-06

### Changed
- **Redesigned file queue**: Cleaner cards and better transcript cleanup.

---

## [2.0.52] - 2026-03-05

### Fixed
- **No window jitter**: Switching apps with Cmd-Tab while recording no longer shakes the overlay.

---

## [2.0.51] - 2026-03-05

### Added
- **Background file queue**: Drop audio or video files to transcribe in the background with speaker separation and progress tracking.

### Changed
- **Cleaner Settings & stats**: Reorganized Settings and kept file imports separate from live dictation stats.

### Fixed
- **Settings survive updates**: Saved preferences and macOS permissions persist cleanly across updates.

---

## [2.0.35] - 2026-03-04

### Added
- **Optional Auto-Enter**: Automatically press Enter after inserting dictated text.

---

## [2.0.34] - 2026-03-04

### Changed
- **GitHub updates & monochrome icon**: Added GitHub release update checks, refined the recording pill, and added a monochrome menu bar icon option.

---

## [2.0.0] - 2026-03-04

### Added
- **Initial public release**: Menu bar dictation with custom hotkeys, local Whisper and OpenAI cloud transcription, instant paste/typing, History, AI formatting modes (`Dictation`, `Email`, `Code`, `Notes`), and automatic updates.

---

## [1.0]

### Added
- **Early prototype**: Global hotkey voice recording with local Whisper transcription and automatic text insertion.
