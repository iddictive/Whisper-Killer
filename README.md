<p align="center">
  <img src="assets/app-icon.png" alt="WhisperKiller" width="96" height="96">
</p>

<h1 align="center">WhisperKiller</h1>

<p align="center">Local-first dictation, file transcription, Google Meet imports, and offline live translation for macOS.</p>

<p align="center">
  <a href="https://github.com/iddictive/Whisper-Killer/releases/latest">Download for macOS</a> ·
  <a href="#quick-start">Quick start</a> ·
  <a href="#engines">Engines</a> ·
  <a href="CHANGELOG.md">Changelog</a> ·
  <a href="#russian">Русский</a>
</p>

<p align="center">
  <a href="https://github.com/iddictive/Whisper-Killer/releases/latest"><img alt="Latest release" src="https://img.shields.io/github/v/release/iddictive/Whisper-Killer"></a>
  <img alt="macOS 14 or newer" src="https://img.shields.io/badge/macOS-14%2B-333333">
</p>

WhisperKiller turns a global shortcut into speech-to-text anywhere on macOS. Run local models on Apple Silicon with Parakeet, Cohere 2.0 Nano, Qwen3-ASR, or Whisper, or bring your own API key. Manage transcripts, batch audio/video files, Google Meet recordings, AI Chat, and settings in one tabbed macOS workspace.

> [!NOTE]
> **Open-source (`v4.1`) & Private Releases (`v5.0+`)**
>
> The full source code in the public repository is open and auditable up to **v4.1**. Starting with **v5.0**, active development moved to a private repository while **free macOS `.dmg` builds and automatic in-app updates continue to ship in [Releases](https://github.com/iddictive/Whisper-Killer/releases/latest)**.
>
> | Track | Source | What is included |
> | --- | --- | --- |
> | **v4.1 (Open Source)** | Public (`main`) | Core dictation, file/Meet transcription, Parakeet / Whisper / Qwen3-ASR, Cloud presets (OpenAI, Groq, Mistral, OpenRouter, Custom), Ollama post-processing, AI Chat, History, redesigned onboarding |
> | **v5.0+ (Free DMG Releases)** | Private repo → Public [Releases](https://github.com/iddictive/Whisper-Killer/releases/latest) | Everything in `v4.1` + unified 5-tab workspace (`History`, `Files`, `Meet`, `AI Chat`, `Settings`), focus-pinned **Streaming Dictation** with selection replacement, **Live Translator** (Mic + System Audio + offline **Canary ANE** + **Silero VAD**), **Cohere 2.0 Nano**, **Custom Vocabulary**, on-device **Speaker Diarization**, and clickable **Word Timestamps + local TTS** |

<p align="center">
  <a href="assets/interface-collage.webp"><img src="assets/interface-collage.webp" alt="WhisperKiller macOS menu bar popover, unified History, Files, Meet, AI Chat, and Settings workspace, floating streaming pill, and offline Live Translator" width="1040"></a>
</p>

## Quick start

1. Download the DMG from [Releases](https://github.com/iddictive/Whisper-Killer/releases/latest) and move the app to Applications.
2. Complete setup and grant Microphone and Accessibility permissions.
3. Choose a transcription engine and download its model, or configure Cloud with your API key.
4. Press **Option + Space** to dictate, or open file transcription and drop in a recording.

Official install/build scripts target Apple Silicon and macOS 14 or newer. Local models need an initial download; cloud features require an API key and provider usage charges may apply.

## Why WhisperKiller

- **Zero subscriptions, local-first**: Runs on Apple Silicon via Core ML, MLX, or `whisper.cpp` with no monthly fee or $250 lifetime paywall.
- **Focus-pinned streaming & selection replace (`v5.0+`)**: Dictate live into native, browser, or Electron editors with automatic pause on window switch, click-to-retarget mid-recording, Auto-Enter, and voice replacement of highlighted text.
- **One unified macOS workspace (`v5.0+`)**: Switch cleanly between **History**, **Files**, **Meet**, **AI Chat**, and **Settings** (`⌘1`–`⌘5`) without juggling windows or interrupting active queues.
- **Google Calendar & Meet import without meeting bots**: Connect Google OAuth to browse your calendar directly in the **Meet** tab, pull recordings straight from Drive (or via URL), diarize speakers, summarize, and query transcripts in AI Chat—no third-party bot joining calls.
- **Offline Live Translator (`v5.0+`)**: Translates microphone or system audio locally via Canary on the Apple Neural Engine (or Cloud / Ollama) in a draggable, resizable overlay.
- **Multi-engine recognition & Custom Vocabulary**: Parakeet Ultra / TDT v3, Cohere 2.0 Nano (`v5.0+`), Qwen3-ASR (MLX), `whisper.cpp`, plus OpenAI / Groq / Mistral / OpenRouter / custom OpenAI-compatible endpoints.
- **On-device speaker diarization, word timestamps & TTS (`v5.0+`)**: Local Apple Silicon speaker separation, click-a-word audio playback in History, and local text-to-speech playback.
- **True BYOK AI modes & AI Chat**: Raw, Dictation, Email, Code, Notes, and custom prompts via your own cloud key or local Ollama; searchable transcript history, audio/video batch queue with range trimming, and custom profanity dictionaries.

<p align="center">
  <a href="assets/meet-calendar.webp"><img src="assets/meet-calendar.webp" alt="WhisperKiller standalone Meet Calendar tab for importing Google Meet recordings" width="820"></a>
</p>

## Engines

<p align="center">
  <a href="assets/files-and-engines.webp"><img src="assets/files-and-engines.webp" alt="WhisperKiller Files batch transcription tab and Engine and API settings" width="1040"></a>
</p>

| Engine | Use it for | Requirements |
| --- | --- | --- |
| Parakeet Ultra / TDT v3 (`Core ML`) | Fast local multilingual dictation, streaming (`v5.0+`), Custom Vocabulary (`v5.0+`) | Apple Silicon and one-time model download (~630 / 480 MB) |
| Cohere 2.0 Nano (`Core ML`, `v5.0+`) | High-accuracy compact multilingual local transcription | Apple Silicon (~505 MB model download) |
| Qwen3-ASR MLX | Local transcription on Apple Silicon (0.6B fast / 1.7B quality) | App-managed Python/MLX runtime and model download |
| Local Whisper (`whisper.cpp`) | Offline dictation and file transcription | `brew install whisper.cpp` plus downloaded Whisper model |
| Cloud BYOK | OpenAI, Groq, Mistral, OpenRouter, or custom OpenAI-compatible APIs | Your API key (supports `audio/transcriptions` and `chat/completions`) |
| Ollama & Canary ANE | Local AI refinement/summaries (Ollama) and offline speech translation (`Canary ANE` in `v5.0+`) | Local Ollama install / Core ML download |

Parakeet integration uses [FluidAudio](https://github.com/FluidInference/FluidAudio) under Apache-2.0. The downloaded [Parakeet TDT v3 Core ML model](https://huggingface.co/FluidInference/parakeet-tdt-0.6b-v3-coreml) is derived from NVIDIA Parakeet and licensed under CC BY 4.0.

Cloud defaults to OpenAI. In **Settings → Engine & API**, choose **OpenAI-compatible** to enter another provider's API base URL (including its API path, such as `https://provider.example/v1`) and key. Choose models from the provider's dynamic list or enter an ID manually for transcription, AI refinement and AI Chat. A provider must support `audio/transcriptions` for speech or `chat/completions` for text; its model list may be unavailable, and listing a model does not imply support for every operation. Native speaker diarization remains available with OpenAI.

New installations default to [Parakeet Ultra](https://huggingface.co/FluidInference/parakeet-ultra-coreml), GPT-6 Luna for cloud text processing, and `qwen3.5:4b` for configured Ollama follow-up. Existing saved local model choices and v3 caches are preserved.

## Languages

The app exposes 17 selectable languages plus auto-detect: English, Russian, Spanish, French, German, Italian, Portuguese, Japanese, Korean, Chinese, Arabic, Hindi, Turkish, Polish, Dutch, Swedish, and Ukrainian.

## Build From Source (v4.1 Open-Source Tree)

Building from this repository compiles the open-source **v4.1** tree. For **v5.0+** features, download the latest DMG from [Releases](https://github.com/iddictive/Whisper-Killer/releases/latest).

```bash
git clone https://github.com/iddictive/Whisper-Killer.git
cd Whisper-Killer
make install
```

Useful commands:

```bash
make dev      # persistent local debug app with automatic rebuild + relaunch
make install  # build, install to /Applications, and launch
make verify   # run tests and verify release build
```

`make dev` keeps a separate `WhisperKiller Dev.app` under `.build/dev-runtime`.
Swift and resource changes trigger an incremental debug build and relaunch only
after the new bundle passes code-signing verification. It does not create a DMG,
replace `/Applications/WhisperKiller.app`, or reset macOS permissions.

### Preparing a release

Write user-facing changes under `Unreleased` in `CHANGELOG.md`. When the batch is
ready, run `make release-prepare`: it reads remote release tags, moves those notes to
the next version with a UTC date, and updates both bundle version fields.
Review and commit the changelog and `Info.plist` together, then push to `main`
when publication is intended. Preparation itself does not commit or publish.

CI validates that the version and notes agree, runs tests, and publishes only a
new prepared version. The tag points to that exact commit; the DMG, bundled
changelog, and GitHub release notes use the same version and content. Ordinary
pushes with an already released version run tests without creating another
release. See [the release contract](docs/releases.md) for validation and retries.

## Requirements

- macOS 14 or newer
- Apple Silicon for the official install/build scripts
- 8 GB RAM minimum; 16 GB or more for larger local models
- Accessibility permission for global shortcuts and text insertion
- Microphone permission for dictation

---

<a id="russian"></a>

## Русский

WhisperKiller — диктовка и транскрибация файлов из строки меню macOS. Нажмите **Option + Space**, чтобы превратить речь в текст, или добавьте аудио и видео в очередь транскрибации. Готовую расшифровку можно обработать, вставить в другое приложение и найти в истории.

> [!NOTE]
> **Открытая ветка (`v4.1`) и релизы (`v5.0+`)**
>
> Исходный код в этом репозитории полностью открыт до **v4.1** — его можно изучить и собрать локально. Начиная с **v5.0** разработка перешла в приватный репозиторий, но **бесплатные `.dmg`-сборки и автообновления по-прежнему выходят здесь в [Releases](https://github.com/iddictive/Whisper-Killer/releases/latest)**.
>
> В **v5.0+** дополнительно вошли: единое окно с вкладками **История**, **Файлы**, **Meet**, **AI Chat** и **Настройки** (`⌘1`–`⌘5`), потоковая диктовка с контролем фокуса и заменой выделенного текста (**Streaming Dictation**), переписанный **Live Translator** (микрофон + системный звук + офлайн-перевод **Canary ANE** + **Silero VAD**), **Cohere 2.0 Nano**, пользовательский словарь (**Custom Vocabulary**), бесплатная локальная диаризация спикеров на Apple Silicon и кликабельные таймкоды слов с локальным озвучиванием (**TTS**).

### Установка

1. Скачайте DMG из [Releases](https://github.com/iddictive/Whisper-Killer/releases/latest) и перенесите приложение в Applications.
2. Пройдите первоначальную настройку и разрешите доступ к микрофону и Универсальному доступу.
3. Выберите локальный движок и загрузите модель либо настройте Cloud с вашим ключом API.
4. Начните диктовку горячей клавишей или перетащите запись в окно транскрибации файлов.

Официальные скрипты сборки и установки рассчитаны на Apple Silicon и macOS 14 или новее. Для локальных моделей нужна первоначальная загрузка. Облачная обработка использует ваш ключ API и может оплачиваться по тарифам провайдера.

### Возможности

- **Ноль подписок и локальный приоритет**: Parakeet Ultra / TDT v3, Cohere 2.0 Nano (`v5.0+`), Qwen3-ASR (MLX) и `whisper.cpp` на Apple Silicon.
- **Потоковая диктовка с контролем фокуса (`v5.0+`)**: текст печатается по мере речи и автоматически встаёт на паузу, если переключиться в другое окно.
- **Google Calendar + импорт встреч Meet без ботов**: подключаете Google-аккаунт, видите встречи в календаре прямо в приложении, в один клик скачиваете запись из Google Drive и прогоняете расшифровку с диаризацией, саммари и AI-чатом.
- **Офлайн Live Translator (`v5.0+`)**: перевод речи с микрофона или системного звука (Canary ANE / облако / Ollama) в плавающем оверлее с изменением размера.
- **Локальная диаризация, таймкоды и TTS (`v5.0+`)**: бесплатное разделение спикеров, перемотка аудио кликом по слову в истории и локальная озвучка текста.
- **BYOK AI-режимы и пресеты**: OpenAI, Groq, Mistral, OpenRouter, свой endpoint или локальная Ollama; режимы для диктовки, писем, кода, заметок и собственные промпты.
- **Очередь аудио/видео с обрезкой диапазона** и поиск по всей истории транскрибаций.

### Выбор движка

**Whisper** работает локально через `whisper.cpp`. **Qwen3-ASR** использует управляемое приложением окружение Python/MLX на Apple Silicon. **Parakeet Ultra / TDT v3** работает локально через Core ML. **Cloud** по умолчанию использует OpenAI; можно выбрать OpenAI-совместимого провайдера, указать адрес API и ключ. Модели загружаются из каталога провайдера или задаются вручную. Для транскрибации провайдер должен поддерживать `audio/transcriptions`, для текста — `chat/completions`. Для локальной обработки результатов можно настроить Ollama.

Требования и лицензии моделей приведены в разделе [Engines](#engines). В настройках доступны 17 языков и автоматическое определение.

### Разработка

```bash
git clone https://github.com/iddictive/Whisper-Killer.git
cd Whisper-Killer
make dev
```

`make dev` запускает отдельное приложение для разработки с пересборкой при изменениях. `make verify` выполняет проверки и release-сборку. `make install` собирает, устанавливает приложение в Applications и запускает его.

История изменений — в [CHANGELOG.md](CHANGELOG.md), порядок подготовки релиза — в [docs/releases.md](docs/releases.md).
