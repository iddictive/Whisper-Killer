<p align="center">
  <img src="assets/app-icon.png" alt="WhisperKiller" width="96" height="96">
</p>

<h1 align="center">WhisperKiller</h1>

<p align="center">macOS menu bar app for local-first dictation, file transcription, Google Meet imports, offline live translation, and Markdown viewing.</p>

<p align="center">
  <a href="https://github.com/iddictive/Whisper-Killer/releases/latest">Download for macOS</a> ·
  <a href="https://www.youtube.com/watch?v=tZfueTfuaJo">4K Video</a> ·
  <a href="#quick-start">Quick start</a> ·
  <a href="#engines">Engines</a> ·
  <a href="CHANGELOG.md">Changelog</a> ·
  <a href="#russian">Русский</a>
</p>

<p align="center">
  <a href="https://github.com/iddictive/Whisper-Killer/releases/latest"><img alt="Latest release" src="https://img.shields.io/github/v/release/iddictive/Whisper-Killer"></a>
  <img alt="macOS 14 or newer" src="https://img.shields.io/badge/macOS-14%2B-333333">
</p>

WhisperKiller turns a global shortcut into speech-to-text anywhere on macOS. Run local models on Apple Silicon or bring your own API key. Manage transcripts, batch audio/video files, Google Meet recordings, AI Chat, local Markdown docs, and settings in one tabbed window.

> [!NOTE]
> **Open-source (`v4.1`) & Private Releases (`v5.0+`)**
>
> The full source code in the public repository is open and auditable up to **v4.1**. Starting with **v5.0**, active development moved to a private repository while **free macOS `.dmg` builds and automatic in-app updates continue to ship in [Releases](https://github.com/iddictive/Whisper-Killer/releases/latest)**.
>
> | Track | Source | What is included |
> | --- | --- | --- |
> | **v4.1 (Open Source)** | Public (`main`) | Core dictation, file/Meet transcription, Parakeet / Whisper / Qwen3-ASR, Cloud presets, Ollama post-processing, AI Chat, History, redesigned onboarding |
> | **v5.0–v5.2.1 (Free DMG Releases)** | Private repo → Public [Releases](https://github.com/iddictive/Whisper-Killer/releases/latest) | Everything in `v4.1` + tabbed workspace with offline **Markdown Viewer** (`⌘5`) and image-embedded `⌘C` copy, focus-pinned **Streaming Dictation** with pure-GPU bezel glint & optical shimmer, **`Classic ⌘V`** direct paste option, **Live Translator** (native macOS on-device + offline Canary), **Cohere 2.0 Nano**, per-app Auto-Enter, **Custom Vocabulary**, profanity cutter, on-device speaker diarization, and word timestamps with local read-aloud |

<p align="center">
  <a href="https://www.youtube.com/watch?v=tZfueTfuaJo">
    <img src="assets/promo-video-en.webp" alt="Watch WhisperKiller 4K 60fps product film on YouTube (English)" width="960">
  </a>
</p>
<p align="center">
  <sub>Watch the 4K 60fps product film on YouTube: <a href="https://www.youtube.com/watch?v=tZfueTfuaJo">English</a> · <a href="https://www.youtube.com/watch?v=EQ1VisE3MnM">Русский</a></sub>
</p>

<p align="center">
  <a href="assets/interface-collage.webp"><img src="assets/interface-collage.webp" alt="WhisperKiller macOS menu bar popover, tabbed workspace, floating streaming pill, and offline Live Translator" width="1040"></a>
</p>

## Quick start

1. Download the latest DMG from [Releases](https://github.com/iddictive/Whisper-Killer/releases/latest) and move the app to Applications.
2. Complete setup and grant **Microphone** permission. **Accessibility** permission is optional: Microphone alone covers app or menu-bar dictation, file transcription, Google Meet imports, History, Markdown viewing, and clipboard copy. Enable Accessibility when you want global shortcuts and automatic text insertion into other apps.
3. Choose a local engine and download its model, or configure Cloud with your API key.
4. Press **Option + Space** to dictate, or switch to hybrid Push-to-Talk to tap for hands-free toggle or hold and release to send.

Official install/build scripts target Apple Silicon and macOS 14 or newer. Local models need an initial download; cloud features require an API key and provider usage charges may apply.

## Why WhisperKiller

- **Zero subscriptions, local-first**: Runs on Apple Silicon via Core ML, MLX, or `whisper.cpp` with no monthly fee or $250 lifetime paywall.
- **Focus-pinned streaming, GPU rim glint & Classic `⌘V` (`v5.0–v5.2.1`)**: Dictate live into native, browser, or Electron editors with automatic pause on window switch, click-to-retarget, voice commands on selected text, and per-app Auto-Enter rules. A layered insertion shimmer and pure-GPU outer window bezel glint trace the target field cleanly, while `Classic ⌘V (Direct)` sits inside `Settings → Capture & Automation → Delivery & Overlay` without hiding any features.
- **Built-in offline Markdown Viewer (`v5.2+`)**: Open `.md` and `.mdx` files from Finder, drag-and-drop, or the **Markdown** (`⌘5`) tab with tables, task lists, callout alerts, code copy buttons, frontmatter chips, outline, image lightbox, and live reload. Pressing `⌘C` on selected text with local images embeds optimized images into web-ready clipboard formats so posts and screenshots paste cleanly into Gmail, Notion, Docs, Slack, and Apple Notes.
- **Google Calendar & Meet import without meeting bots**: Connect Google OAuth in the **Meet** tab to browse your calendar, watch automatically for new recordings with an unread badge, pull files from Drive or by URL, diarize speakers locally, summarize, and query transcripts in AI Chat—no third-party bot joining calls.
- **Out-of-the-box offline Live Translator (`v5.1+`)**: Works immediately using native macOS on-device translation with no API keys or extra downloads, alongside offline Canary speech translation, Ollama, and Cloud providers. A steady two-line overlay shows translation on top and live original speech below for both microphone and system audio.
- **Multi-engine recognition, vocabulary & cleanup**: Switch between Parakeet Ultra / TDT v3, Cohere 2.0 Nano, Qwen3-ASR, `whisper.cpp`, and OpenAI-compatible cloud endpoints. Tune accuracy with Custom Vocabulary, one-click Quick-Teach self-learning, and an opt-in Russian and English profanity cutter behind an `18+` blur toggle.
- **On-device speaker diarization, word timestamps & AI modes**: Separate speakers locally on Apple Silicon, click any word in History to jump to that moment in audio or play it aloud locally, queue audio/video files with range trimming, and apply BYOK or Ollama AI modes.

<p align="center">
  <a href="assets/meet-calendar.webp"><img src="assets/meet-calendar.webp" alt="WhisperKiller Meet Calendar tab for importing Google Meet recordings" width="820"></a>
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
| Native macOS, Canary & Ollama | Built-in macOS live translation (`v5.1+`), offline Canary speech translation (`v5.0+`), and local AI refinement (Ollama) | macOS 14+ / Core ML download / local Ollama install |

Parakeet integration uses [FluidAudio](https://github.com/FluidInference/FluidAudio) under Apache-2.0. The downloaded [Parakeet TDT v3 Core ML model](https://huggingface.co/FluidInference/parakeet-tdt-0.6b-v3-coreml) is derived from NVIDIA Parakeet and licensed under CC BY 4.0.

Cloud defaults to OpenAI. In **Settings → Engine & API**, choose **OpenAI-compatible** to enter another provider's API base URL (including its API path, such as `https://provider.example/v1`) and key. Choose models from the provider's dynamic list or enter an ID manually for transcription, AI refinement and AI Chat. A provider must support `audio/transcriptions` for speech or `chat/completions` for text; its model list may be unavailable, and listing a model does not imply support for every operation. Native speaker diarization remains available with OpenAI.

New installations default to [Parakeet Ultra](https://huggingface.co/FluidInference/parakeet-ultra-coreml), GPT-6 Luna for cloud text processing, and `qwen3.5:4b` for configured Ollama follow-up. Existing saved local model choices and v3 caches are preserved.

## Languages

The app exposes 17 selectable languages plus auto-detect: English, Russian, Spanish, French, German, Italian, Portuguese, Japanese, Korean, Chinese, Arabic, Hindi, Turkish, Polish, Dutch, Swedish, and Ukrainian.

## Build From Source (v4.1 Open-Source Tree)

Building from this repository compiles the open-source **v4.1** tree. For **v5.0–v5.2.1** features, download the latest DMG from [Releases](https://github.com/iddictive/Whisper-Killer/releases/latest).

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
- Microphone permission for dictation
- Accessibility permission (optional): needed only for global shortcuts and automatic text insertion into other apps; `v5.2.1` automatically clears stale Accessibility grants on reinstall or update

---

<a id="russian"></a>

## Русский

WhisperKiller — приложение в строке меню macOS для локальной диктовки, транскрибации файлов, импорта записей Google Meet, офлайн-перевода речи и просмотра Markdown. Нажмите **Option + Space**, чтобы превратить речь в текст, или добавьте аудио и видео в очередь транскрибации.

> [!NOTE]
> **Открытая ветка (`v4.1`) и релизы (`v5.0+`)**
>
> Исходный код в этом репозитории полностью открыт до **v4.1** — его можно изучить и собрать локально. Начиная с **v5.0** разработка перешла в приватный репозиторий, но **бесплатные `.dmg`-сборки и автообновления по-прежнему выходят здесь в [Releases](https://github.com/iddictive/Whisper-Killer/releases/latest)** (актуальный релиз — **v5.2.1**).
>
> В **v5.0–v5.2.1** дополнительно вошли: единое окно со встроенным офлайн **Markdown Viewer** (`⌘5`) и копированием картинок по `⌘C` для веб-редакторов, потоковая диктовка (**Streaming Dictation**) с GPU-бликом рамки окна и мягким шиммером вставки, режим **`Classic ⌘V`** в настройках вставки без скрытия функций, **Live Translator** на системном локальном переводчике macOS и офлайн **Canary**, **Cohere 2.0 Nano**, правила автоотправки по приложениям и сайтам, пользовательский словарь и самообучение, фильтр мата, бесплатная локальная диаризация спикеров на Apple Silicon и кликабельные таймкоды слов с локальной озвучкой.

<p align="center">
  <a href="https://www.youtube.com/watch?v=EQ1VisE3MnM">
    <img src="assets/promo-video-ru.webp" alt="Смотреть 4K 60fps видео-обзор WhisperKiller на YouTube (Русский)" width="960">
  </a>
</p>
<p align="center">
  <sub>Смотреть видео-обзор в 4K 60fps на YouTube: <a href="https://www.youtube.com/watch?v=EQ1VisE3MnM">Русский</a> · <a href="https://www.youtube.com/watch?v=tZfueTfuaJo">English</a></sub>
</p>

### Установка

1. Скачайте DMG из [Releases](https://github.com/iddictive/Whisper-Killer/releases/latest) и перенесите приложение в Applications.
2. Пройдите первоначальную настройку и разрешите доступ к **Микрофону**. **Универсальный доступ (Accessibility)** теперь опционален: без него работают диктовка из приложения и строки меню, транскрибация файлов, импорт Meet, История, Markdown Viewer и копирование в буфер; включите его для глобальных шорткатов и автовставки в другие приложения.
3. Выберите локальный движок и загрузите модель либо настройте Cloud с вашим ключом API.
4. Нажмите **Option + Space** (или настройте гибридный Push-to-Talk: короткое нажатие — запись без удержания, удержание — отправка по отпусканию) либо перетащите запись в окно транскрибации файлов.

Официальные скрипты сборки и установки рассчитаны на Apple Silicon и macOS 14 или новее. Для локальных моделей нужна первоначальная загрузка. Облачная обработка использует ваш ключ API и может оплачиваться по тарифам провайдера.

### Возможности

- **Ноль подписок и локальный приоритет**: Parakeet Ultra / TDT v3, Cohere 2.0 Nano, Qwen3-ASR и `whisper.cpp` на Apple Silicon.
- **Потоковая диктовка, GPU-блик и Classic `⌘V` (`v5.0–v5.2.1`)**: текст печатается по мере речи в нативные, браузерные и Electron-редакторы, ставится на паузу при переключении окон и поддерживает голосовые команды по выделению. В настройках вставки доступен `Classic ⌘V (Direct)` без скрытия остальных разделов, правила **Auto-Enter** для приложений и сайтов, оптический шиммер и GPU-блик рамки окна без нагрузки на CPU.
- **Встроенный офлайн Markdown Viewer (`v5.2+`)**: открывает `.md` и `.mdx` во вкладке **Markdown** (`⌘5`) с таблицами, списками задач, подсветкой кода, оглавлением и живым обновлением. Копирование выделения с локальными картинками по `⌘C` встраивает изображения прямо для вставки в Gmail, Notion, Docs, Slack и Apple Notes.
- **Google Calendar + импорт встреч Meet без ботов**: подключаете Google-аккаунт, приложение само отслеживает новые записи с бейджем непрочитанных, скачивает их из Google Drive и запускает локальную диаризацию, саммари и AI-чат без сторонних ботов.
- **Офлайн Live Translator из коробки (`v5.1+`)**: переводит речь с микрофона или системного звука через встроенный офлайн-переводчик macOS (а также Canary, Ollama или облако) в стабильной двухстрочной панели субтитров.
- **Словарь, самообучение, фильтр мата и AI-режимы**: быстрое дообучение в один клик, опциональный фильтр ненормативной лексики (RU/EN и свои списки за блюром `18+`), кликабельные таймкоды с локальной озвучкой, очередь аудио/видео с обрезкой диапазона и BYOK-пресеты.

### Выбор движка

**Whisper** работает локально через `whisper.cpp`. **Qwen3-ASR** использует управляемое приложением окружение Python/MLX на Apple Silicon. **Parakeet Ultra / TDT v3** и **Cohere 2.0 Nano** работают локально через Core ML. **Cloud** по умолчанию использует OpenAI; можно выбрать OpenAI-совместимого провайдера, указать адрес API и ключ. Модели загружаются из каталога провайдера или задаются вручную. Для транскрибации провайдер должен поддерживать `audio/transcriptions`, для текста — `chat/completions`. Для локальной обработки результатов можно настроить Ollama.

Требования и лицензии моделей приведены в разделе [Engines](#engines). В настройках доступны 17 языков и автоматическое определение.

### Разработка

```bash
git clone https://github.com/iddictive/Whisper-Killer.git
cd Whisper-Killer
make dev
```

`make dev` запускает отдельное приложение для разработки с пересборкой при изменениях. `make verify` выполняет проверки и release-сборку. `make install` собирает, устанавливает приложение в Applications и запускает его.

История изменений — в [CHANGELOG.md](CHANGELOG.md), порядок подготовки релиза — в [docs/releases.md](docs/releases.md).
