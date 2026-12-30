# Changelog

All notable updates to WhisperKiller — written for the people who use it every day.

## [Unreleased]

## [5.2.1] - 2026-12-29

### Fixed
- **Eliminated Window-Rim `RenderBox` Crash & Fixed Bezel Alignment**: Rebuilt the outer window border glint onto pure GPU `QuartzCore` (`CAShapeLayer` + `CAGradientLayer`) instead of a full-screen async SwiftUI `Canvas` with offscreen blur passes—preventing macOS `RB::SurfacePool` heap corruption crashes, dropping per-frame CPU overhead to zero, overriding `constrainFrameRect` so maximized windows never shift the glint down behind the menu bar, and locking geometry to WindowServer's exact `kCGWindowBounds` while ignoring off-screen Stage Manager strips.
- **More Reliable Auto-Enter in Non-Empty & Web/Electron Chat Inputs**: Clamped out-of-range `AXSelectedTextRange` offsets instead of aborting paste and Auto-Enter, confirmed edits on upward box expansion, leftward line wrap, caret-range advance, and reformatted paste growth, and added stale-`AXValue` web/Electron composer fallback across both direct `insert()` and `finishStreaming()`.
- **Clean Accessibility Reinstall Flow**: Both `GitHubUpdater` and local install scripts now detect ad-hoc `cdhash` changes and automatically clear dead Accessibility TCC entries before relaunch so re-enabling works on the first try, while preserving grants untouched whenever a stable signing certificate is present.

---

## [5.2] - 2026-12-27

### Added
- **Built-in Markdown Viewer with Web-Ready `⌘C` Copy**: Open `.md`, `.markdown`, `.mkd`, `.mdown`, and `.mdx` files from Finder, drag-and-drop, or the new **Markdown** (`⌘5`) tab with offline GitHub-flavored rendering (tables, task lists, callout alerts, code copy buttons, frontmatter chips, collapsible outline, image lightbox, and live file reload). Selecting text with local images and pressing `⌘C` (or `⌘⇧C` for the full document) embeds optimized images across HTML, WebArchive, RTFD, and RTF so formatting and screenshots paste cleanly into web editors, Gmail, Notion, Docs, Slack, and Apple Notes. Set WhisperKiller as your default `.md` viewer in one click.

### Improved
- **Layered Optical Insertion Shimmer & Prismatic Window Glint**: Rebuilt the text-insertion highlight with a soft chromatic veil, angled specular caustic ribbon, feathered four-edge masks that eliminate hard window-edge clipping at every animation frame, and a matching prismatic bezel glint.
- **Streamlined Delivery Settings (`Classic ⌘V` Without Hiding Features)**: Removed the duplicate global Work Mode switcher from the sidebar and App tab so `Classic ⌘V (Direct)` now lives right inside `Settings → Capture & Automation → Delivery & Overlay` alongside Streaming, Single Block, and Auto-Enter—without hiding Meet, AI Chat, AI Modes, Learning, Profanity Cutter, or Live Translator.
- **Clearer Push to Talk Guidance**: Updated Push to Talk copy to explain its hybrid behavior (short tap for hands-free toggle, hold and release to send).

### Fixed
- **More Reliable Smart Auto-Enter in Web & Electron Inputs**: Added the non-settable web/Electron composer fallback to direct `insert()` delivery so Auto-Enter no longer skips pressing Return when a rich editor leaves `AXValue` unchanged after paste or typing.
- **History Cards & Meet Header Polish**: Aligned History cards, search bar, and stats header onto the standard `SW.card` surface instead of dark sunken panels, and removed the redundant secondary Meet Calendar header and orphaned trash icon inside the main tabbed window.
- **No More Duplicate WhisperKiller Entries in Finder**: Dev builds no longer register duplicate `Open With` / `Services` handlers, release deploys no longer leave unpacked `dist/WhisperKiller.app` copies on disk, and local installs automatically prune stale LaunchServices entries and refresh Finder Services.

---

## [5.1] - 2026-12-22

### Improved
- **Significantly Higher Speech Recognition Accuracy**: Rebuilt the live audio capture and resampling pipeline for zero lost samples across continuous speech, full-volume multi-channel XLR/USB microphone input, and dramatically cleaner word recognition across fast speech, quiet endings, and mixed terminology. Trailing words now appear ~0.5s after you pause without inserting unwanted mid-sentence periods on breathing pauses.
- **Accessibility Permission Is Now Optional**: You no longer need to grant macOS Accessibility access unless you want automatic text insertion or global shortcuts inside other apps. Dictation from the app or menu bar, audio/video file transcription, Google Meet imports, History, and one-click clipboard copy all work with Microphone access alone—without nagging system popups.

### Added
- **Full Smart Mode vs. Classic `⌘V` Compatibility Switcher**: Full Smart Mode remains active out of the box with live streaming, border glint, AI modes, profanity cutter, adaptive self-learning, and app rules—plus a sleek one-click **Classic (`⌘V`)** mode switcher in Settings that hides ~80% of smart settings down to pure, rock-solid clipboard `⌘V` paste (with optional `Enter`) while keeping every smart setting intact whenever you switch back.
- **Translucent Window Border Glint & Text Glow**: Keeps the soft luminous text sweep inside the input field while a slow, hairline translucent glint gently traces the outer rounded border of the target application or popup window during both Live Streaming and Single Block insertion (toggleable in `Settings → Capture & Automation`).
- **Built-in Russian & English Profanity Cutter (with 18+ Privacy Blur)**: Toggle the new speech profanity cutter in `Settings → Text & Profanity` behind an `18+` confirmation blur (while keeping Formatting open below), with separate one-click checkboxes for the built-in Russian and English swear dictionaries, an `(i)` format guide for custom `.txt` / `.csv` / `.json` wordlists, neural speech-model swear cleanup, automatic punctuation/capitalization repair, and zero false matches on normal words.
- **Built-in macOS Live Translation & Steady Two-Line Subtitles**: Live Translator now works out of the box using native macOS on-device translation—no API keys or extra downloads needed—alongside offline Canary speech translation across English and 24 European languages, Ollama, and Cloud providers. Subtitles stay anchored in a flicker-free two-line bar (bold translation on top, live original speech underneath) with automatic two-way microphone language detection.
- **App & Website Auto-Enter Rules**: Built-in routing automatically sends with `Return` in chat apps, `⌘Return` on GitHub and Linear, and safely skips `Return` in Mail, Notes, Notion, Obsidian, and Google Docs—with custom per-app and per-website rules in Settings.
- **Voice Commands on Selected Text & One-Click Quick-Teach**: Optionally highlight text in any app, hold your shortcut, and speak an instruction ("Make it shorter", "Fix grammar", "More polite") to transform it in place, or fix uncertain words in History and the Menu Bar in one click so WhisperKiller remembers them next time.
- **Automatic Google Meet Recording Watcher**: Newly finished Google Meet recordings appear automatically with an unread count badge on the Meet tab and optional background transcription.

### Changed
- **120 FPS Smooth Scrolling, Zero Idle Overhead & Crisp Settings Alignment**: Decoupled background audio metering from workspace windows, unmounted inactive tabs, removed offscreen scroll masks and background polling timers for zero impact on fullscreen games, standardized every Settings card onto flush-left labels and flush-right switches/dropdowns (including the Live Translator source selector), and moved detailed format hints into compact `(i)` popovers.
- **Higher-Contrast AI Chat**: AI Chat switches onto a denser, higher-contrast window surface with distinct message cards for comfortable reading while keeping the airy translucent glass on every other tab.

### Fixed
- **Floating & Popup Window Dictation + Menu-Bar Click-Outside Dismissal**: Dictating into floating overlays, quick launchers, popovers, and browser extension popups now types directly into the focused popup instead of leaking into the active app window behind it, and clicking anywhere outside the menu-bar popover (or pressing `Escape`) dismisses it immediately even when opened in the background.
- **No More Hanging or Duplicate macOS Permission Popups**: Eliminated duplicate `"Device Control and Data Access"` system alerts that could stack or stay hanging behind System Settings after app updates or dictations without Accessibility enabled.
- **Zero-Freeze Shortcuts & Empty-Editor Auto-Enter**: Moved global shortcuts to native macOS Carbon hotkeys and lightweight non-blocking Accessibility checks so typing and switching apps stay instant, and fixed Auto-Enter on the very first dictation into empty rich-text chat composers.

---

## [5.0.10] - 2026-12-21

### Fixed
- **Words stay in order during live dictation**: Fixed parts of words jumping to the end of an insertion or splitting with stray spaces while dictating into chat apps and web editors.
- **Live formatting matches your settings**: Lowercase and punctuation preferences now apply right as text streams in, not just when saved to History.

---

## [5.0.9] - 2026-12-20

### Added
- **One window for everything**: History, Files, Meet, AI Chat, and Settings now live in a single tabbed window (`⌘1`–`⌘5`), so you can jump between them without juggling windows or losing an active file queue.
- **Voice-replace any selection**: Highlight text before pressing the recording shortcut to replace only that selection with your finished dictation—even while Streaming mode is enabled.

### Changed
- **Cleaner menu bar and workspace**: Refreshed the menu bar menu and Accessibility setup card, moved Google Meet into its own top-level tab, redesigned the Files drop zone, and simplified the Engine & API settings view.

### Fixed
- **More reliable dictation and Auto-Enter**: Fixed false "Not inserted" warnings after live dictation, improved first-try Auto-Enter in chat and web apps, and made clicking into any text field mid-recording send your dictation there.
- **Smoother everyday polish**: The recording pill appears and disappears cleanly without stray flashes, Settings preview only shows when you adjust it, accidental silent taps no longer trigger an error, and action buttons like Copy no longer jump in size when clicked.

---

## [5.0.8] - 2026-12-20

### Fixed
- You can start speaking before choosing a text field. Click an editable field while recording to direct the dictation there. Switching apps alone won’t redirect it.
- Auto-Enter can now recognize the first insertion in more empty fields with placeholder text.
- Quickly pressing the recording shortcut again after releasing it no longer discards the recording. Separate dictations appended to the same unchanged draft stay separated.

---

## [5.0.7] - 2026-12-20

### Fixed
- ChatGPT for Mac receives completed Single Block dictations without using Cmd+V, so an older clipboard item cannot replace the new text during automatic insertion.
- Auto-Enter stays tied to the original editor, including supported floating fields. A paste is skipped if another app has replaced the clipboard before Cmd+V.
- The recording indicator keeps its height as it changes states. Drag it directly to move it, and use the separate scale slider in Settings.

---

## [5.0.6] - 2026-12-20

### Added
- Resize the recording pill with a live preview. Drag it along the top of the screen to snap to a screen edge, the notch, or the WhisperKiller menu bar icon. Choose whether it appears at the top, from the icon, or from the app window.

### Fixed
- Start another recording while the previous one is processing. The earlier result stays in History instead of typing into the new field.
- Auto-Enter now works on the first insertion into an empty rich-text field that exposes a placeholder line break.
- Choose Streaming or Single Block in either the recording pill or Settings. Both controls save the same choice.
- Live dictation waits while you select text instead of replacing your selection.

---

## [5.0.5] - 2026-12-19

### Fixed
- Live dictation resumes at the actual end of the field after you shorten a draft.
- In editors that don't expose their caret to macOS, a click no longer leaves dictation stuck in a pause. A detected move back into the draft still pauses, and switching apps still protects the original target.
- Stopping dictation rechecks the field before inserting the final words. If a live chunk was interrupted partway through, the full transcript is copied instead of automatically sending an incomplete message.

---

## [5.0.4] - 2026-12-19

### Fixed
- Clipboard paste no longer restores an older clipboard entry on a timer while the destination is still handling the paste. The fresh transcript stays in the clipboard. Choose Typing instead to keep the clipboard untouched during normal insertion.
- Auto-Enter waits for text readback in supported fields. Apps that do not expose their text continue to use the normal keyboard sequence.
- Dictation stays with the app it started in. If you switch apps, it won’t type or send into the new one. App-switch shortcuts remain available.
- Added VoiceOver labels for recording and transcription controls.

### Changed
- Sharpened the microphone icon for the Dock and menu bar.

---

## [5.0.3] - 2026-12-13

### Added
- **Smart pause while you edit or switch apps**: Click earlier in your text or switch windows with `Cmd+Tab` mid-sentence — WhisperKiller pauses live typing instead of splitting your words, and resumes smoothly when you come back (or click `⏸` in the pill). Works across native Mac apps, browsers, VS Code, Slack, ChatGPT, and more.
- **Quick status pill after dictation**: After your text is sent, inserted, or copied, the floating pill stays up for a few seconds with a one-click **Copy** button and full text preview on hover — and stays open while your cursor is over it.

### Changed
- **Cleaner floating pill**: Moved the live-streaming toggle next to the close button with smooth, flicker-free transitions.
- **More responsive live waveform**: Instant reaction with no trailing lag, clearer movement when speaking calmly from a distance, fewer false "Low" warnings, and red peak bars only when your microphone actually clips.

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
