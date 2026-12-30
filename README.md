<p align="center">
  <img src="assets/app-icon.png" alt="WhisperKiller" width="96" height="96">
</p>

<h1 align="center">WhisperKiller</h1>

<p align="center"><strong>Instant private voice-to-text, meeting transcription, offline live translation, and Markdown viewing for macOS.</strong></p>

<p align="center">
  <a href="https://github.com/iddictive/Whisper-Killer/releases/latest">Download for macOS</a> ·
  <a href="https://www.youtube.com/watch?v=tZfueTfuaJo">4K Film</a> ·
  <a href="#quick-start">Quick start</a> ·
  <a href="#engines">Engines</a> ·
  <a href="CHANGELOG.md">Changelog</a> ·
  <a href="#russian">Русский</a>
</p>

<p align="center">
  <a href="https://github.com/iddictive/Whisper-Killer/releases/latest"><img alt="Latest release" src="https://img.shields.io/github/v/release/iddictive/Whisper-Killer"></a>
  <img alt="macOS 14 or newer" src="https://img.shields.io/badge/macOS-14%2B-333333">
</p>

<p align="center">
  <a href="https://www.youtube.com/watch?v=tZfueTfuaJo">
    <img src="assets/promo-video-en.webp" alt="Watch WhisperKiller 4K 60fps product film on YouTube (English)" width="960">
  </a>
</p>
<p align="center">
  <sub>Watch the 4K 60fps product film on YouTube: <a href="https://www.youtube.com/watch?v=tZfueTfuaJo">English</a> · <a href="https://www.youtube.com/watch?v=EQ1VisE3MnM">Русский</a></sub>
</p>

Press a shortcut, speak anywhere on macOS, and watch clean text stream straight into your cursor—locally on Apple Silicon with zero subscriptions and zero cloud lock-in. When you need cloud models, bring your own API key.

## Quick start

1. Download the latest DMG from [Releases](https://github.com/iddictive/Whisper-Killer/releases/latest) and move WhisperKiller to **Applications**.
2. Complete setup and grant **Microphone** permission. **Accessibility** permission is optional: Microphone alone covers app and menu-bar dictation, file transcription, Google Meet imports, History, Markdown viewing, and clipboard copy. Enable Accessibility when you want global shortcuts and automatic pasting into other apps.
3. Choose a local engine and download its model, or configure Cloud with your API key.
4. Press **Option + Space** to dictate, or switch to hybrid Push-to-Talk (short tap for hands-free toggle, hold and release to send).

Official install and build scripts target Apple Silicon and macOS 14 or newer. Local models require a one-time download; cloud features use your own API key and provider usage charges may apply.

## Live dictation & workspace

<p align="center">
  <a href="assets/interface-collage.webp"><img src="assets/interface-collage.webp" alt="WhisperKiller macOS menu bar popover, tabbed workspace, floating streaming pill, and offline Live Translator" width="980"></a>
</p>

- **Focus-pinned streaming & GPU rim glint**: Words stream live into native, browser, and Electron editors, pausing automatically if you switch windows and letting you click another field mid-recording. A soft insertion shimmer and pure-GPU outer window bezel glint trace the target field cleanly.
- **Flexible delivery & smart Auto-Enter**: Pick **Streaming**, **Single Block**, or **`Classic ⌘V (Direct)`** inside `Settings → Capture & Automation → Delivery & Overlay` without hiding any features. Per-app and per-website Auto-Enter rules send with `Return` in chat apps, `⌘Return` on GitHub and Linear, and skip `Return` in Mail, Notes, Notion, Obsidian, and Google Docs.
- **Voice commands, Custom Vocabulary & Quick-Teach**: Highlight text in any app and speak a revision command to edit it in place. Add domain terms to Custom Vocabulary or correct a word once in History or the menu bar so WhisperKiller learns it locally.

## Offline Live Translator & bot-free meetings

<p align="center">
  <a href="assets/meet-calendar.webp"><img src="assets/meet-calendar.webp" alt="WhisperKiller Meet Calendar tab for importing Google Meet recordings" width="820"></a>
</p>

- **Out-of-the-box offline Live Translator**: Works immediately via native macOS on-device translation (no API keys or extra downloads needed), alongside offline Canary speech translation across English and 24 European languages, local Ollama, and Cloud providers. A steady two-line floating bar keeps translation on top and live original speech underneath for both microphone and system audio.
- **Google Calendar & Meet without meeting bots**: Connect Google OAuth in the **Meet** tab to browse your calendar, watch automatically for newly finished recordings with an unread badge, import straight from Google Drive or by URL, separate speakers locally on Apple Silicon, summarize, and query transcripts in AI Chat. No third-party bot ever joins your calls.

## Markdown viewer, audio queue & cleanup

- **Built-in offline Markdown Viewer (`⌘5`)**: Open `.md` and `.mdx` files from Finder, drag-and-drop, or the **Markdown** tab with GitHub-flavored tables, task lists, callouts, code copy buttons, frontmatter chips, collapsible outline, image lightbox, live reload, and one-click default `.md` viewer setup. Pressing `⌘C` on selected text with local images embeds optimized images for clean pasting into Gmail, Notion, Google Docs, Slack, and Apple Notes.
- **Audio/video queue, clickable timestamps & opt-in cleanup**: Batch-transcribe audio or video files with range trimming, click any word in History to jump straight to that moment in audio or play it aloud locally, apply custom AI modes via your own API key or local Ollama, and toggle an opt-in Russian and English profanity cutter behind an `18+` blur.

## Engines

<p align="center">
  <a href="assets/files-and-engines.webp"><img src="assets/files-and-engines.webp" alt="WhisperKiller Files batch transcription tab and Engine and API settings" width="980"></a>
</p>

| Engine | Best for | Requirements |
| --- | --- | --- |
| Parakeet Ultra / TDT v3 (`Core ML`) | Fast local multilingual dictation, live streaming, Custom Vocabulary | Apple Silicon + one-time model download (~630 / 480 MB) |
| Cohere 2.0 Nano (`Core ML`) | High-accuracy compact local multilingual transcription | Apple Silicon (~505 MB model download) |
| Qwen3-ASR MLX | Local Apple Silicon transcription (0.6B fast / 1.7B quality) | App-managed Python/MLX runtime + model download |
| Local Whisper (`whisper.cpp`) | Offline dictation and file transcription | `brew install whisper.cpp` + Whisper model |
| Cloud BYOK | OpenAI, Groq, Mistral, OpenRouter, or custom OpenAI-compatible APIs | Your API key (`audio/transcriptions` and `chat/completions`) |
| Native macOS, Canary & Ollama | Built-in macOS live translation, offline Canary speech translation, local AI refinement | macOS 14+ / Core ML download / local Ollama |

Parakeet integration uses [FluidAudio](https://github.com/FluidInference/FluidAudio) under Apache-2.0. The downloaded [Parakeet TDT v3 Core ML model](https://huggingface.co/FluidInference/parakeet-tdt-0.6b-v3-coreml) is derived from NVIDIA Parakeet and licensed under CC BY 4.0.

Cloud defaults to OpenAI. In **Settings → Engine & API**, choose **OpenAI-compatible** to set another provider's base URL (including its API path, such as `https://provider.example/v1`) and key, then pick models from the provider's list or enter an ID manually. Providers must support `audio/transcriptions` for speech or `chat/completions` for text; native cloud speaker diarization remains available with OpenAI.

New installations default to [Parakeet Ultra](https://huggingface.co/FluidInference/parakeet-ultra-coreml), GPT-6 Luna for cloud text processing, and `qwen3.5:4b` for configured Ollama follow-up. Existing saved model choices and v3 caches are preserved.

### Supported languages

WhisperKiller exposes 17 selectable languages plus auto-detect: English, Russian, Spanish, French, German, Italian, Portuguese, Japanese, Korean, Chinese, Arabic, Hindi, Turkish, Polish, Dutch, Swedish, and Ukrainian.

## Releases & source code

The full source code in this public repository is open and auditable up to **v4.1**. Starting with **v5.0**, active development moved to a private repository while **free macOS `.dmg` builds and automatic in-app updates continue to ship here in [Releases](https://github.com/iddictive/Whisper-Killer/releases/latest)**.

| Track | Source | Included |
| --- | --- | --- |
| **v4.1 (Open Source)** | Public (`main`) | Core dictation, file and Meet transcription, Parakeet / Whisper / Qwen3-ASR, Cloud presets, Ollama refinement, AI Chat, History, onboarding |
| **v5.0+ (Free DMG Releases)** | Private repo → Public [Releases](https://github.com/iddictive/Whisper-Killer/releases/latest) | Everything in `v4.1` plus tabbed workspace with offline Markdown Viewer (`⌘5`), focus-pinned Streaming Dictation with GPU bezel glint & shimmer, `Classic ⌘V (Direct)`, built-in macOS & Canary Live Translator, Cohere 2.0 Nano, per-app Auto-Enter, Custom Vocabulary, Quick-Teach, profanity cutter, on-device speaker diarization, and word timestamps with local read-aloud |

## Build from source (v4.1 open-source tree)

Building from this repository compiles the open-source **v4.1** tree. For the latest release features, download the DMG from [Releases](https://github.com/iddictive/Whisper-Killer/releases/latest).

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

`make dev` keeps a separate `WhisperKiller Dev.app` under `.build/dev-runtime`, rebuilding and relaunching only after code-signing verification passes without touching `/Applications/WhisperKiller.app` or macOS permissions.

For release preparation (`make release-prepare`), changelog conventions, and CI validation rules, see [docs/releases.md](docs/releases.md).

## Requirements

- macOS 14 or newer
- Apple Silicon for official install and build scripts
- 8 GB RAM minimum (16 GB or more recommended for larger local models)
- Microphone permission for dictation
- Accessibility permission *(optional)*: needed only for global shortcuts and automatic pasting into other apps; stale Accessibility entries are cleared automatically on reinstall or update

---

<a id="russian"></a>

## Русский

**Локальная диктовка, транскрибация встреч, офлайн-перевод речи и просмотр Markdown на Apple Silicon — без подписок и обязательного облака.**

<p align="center">
  <a href="https://www.youtube.com/watch?v=EQ1VisE3MnM">
    <img src="assets/promo-video-ru.webp" alt="Смотреть 4K 60fps видео-обзор WhisperKiller на YouTube (Русский)" width="960">
  </a>
</p>
<p align="center">
  <sub>Смотреть видео-обзор в 4K 60fps на YouTube: <a href="https://www.youtube.com/watch?v=EQ1VisE3MnM">Русский</a> · <a href="https://www.youtube.com/watch?v=tZfueTfuaJo">English</a></sub>
</p>

Нажмите горячую клавишу и говорите в любом приложении macOS — чистый текст появляется прямо в курсоре. Все основные модели работают локально на Apple Silicon, а для облачных моделей подключается ваш собственный API-ключ.

### Быстрый старт

1. Скачайте свежий DMG из [Releases](https://github.com/iddictive/Whisper-Killer/releases/latest) и перенесите приложение в **Applications**.
2. Пройдите настройку и разрешите доступ к **Микрофону**. **Универсальный доступ (Accessibility)** опционален: без него работают диктовка из приложения и строки меню, транскрибация файлов, импорт Meet, История, Markdown Viewer и копирование в буфер; включите его, когда нужны глобальные шорткаты и автовставка в другие приложения.
3. Выберите локальный движок и загрузите модель либо укажите свой API-ключ для облака.
4. Нажмите **Option + Space** (или настройте гибридный Push-to-Talk: короткое нажатие — запись без удержания, удержание — отправка по отпусканию).

### Что умеет WhisperKiller

- **Потоковая диктовка и умная вставка**: Текст печатается по мере речи в нативные, браузерные и Electron-редакторы, автоматически ставится на паузу при переключении окон и поддерживает голосовые команды по выделенному тексту. В настройках вставки доступен режим `Classic ⌘V (Direct)` без скрытия функций, правила **Auto-Enter** для приложений и сайтов, оптический шиммер и GPU-блик контура окна.
- **Офлайн Live Translator из коробки**: Переводит речь с микрофона или системного звука сразу через встроенный локальный переводчик macOS (а также Canary, Ollama или облако) в стабильной двухстрочной панели субтитров.
- **Google Calendar и Meet без ботов**: Подключите Google-аккаунт во вкладке **Meet** — приложение само отслеживает новые записи с бейджем непрочитанных, скачивает их из Google Drive, разделяет спикеров локально на Apple Silicon, делает саммари и открывает расшифровку в AI-чате.
- **Встроенный офлайн Markdown Viewer (`⌘5`)**: Открывает `.md` и `.mdx` с таблицами, списками задач, подсветкой кода, оглавлением и живым обновлением. Копирование выделения с локальными картинками по `⌘C` встраивает изображения прямо для вставки в Gmail, Notion, Google Docs, Slack и Apple Notes.
- **Словарь, самообучение и очередь файлов**: Пользовательский словарь, быстрое дообучение в один клик, опциональный фильтр мата (RU/EN и свои списки за блюром `18+`), пакетная очередь аудио/видео с обрезкой диапазона, кликабельные таймкоды с локальной озвучкой и BYOK AI-режимы.

### Открытый код и релизы

Исходный код в этом репозитории полностью открыт до **v4.1** — его можно изучить и собрать локально. Начиная с **v5.0** разработка перешла в приватный репозиторий, но **бесплатные `.dmg`-сборки и автообновления по-прежнему выходят здесь в [Releases](https://github.com/iddictive/Whisper-Killer/releases/latest)**.

### Движки и разработка

Локально на Apple Silicon доступны **Parakeet Ultra / TDT v3**, **Cohere 2.0 Nano** (`Core ML`), **Qwen3-ASR** (Python/MLX) и **Whisper** (`whisper.cpp`). Для облака можно подключить OpenAI, Groq, Mistral, OpenRouter или любой OpenAI-совместимый endpoint, а для локальной постобработки — **Ollama**. Требования и лицензии приведены в разделе [Engines](#engines); поддерживаются 17 языков и автоопределение.

```bash
git clone https://github.com/iddictive/Whisper-Killer.git
cd Whisper-Killer
make dev      # локальная сборка с автоперезапуском
make verify   # проверки и release-сборка
make install  # сборка и установка в Applications
```

История изменений — в [CHANGELOG.md](CHANGELOG.md), порядок подготовки релиза — в [docs/releases.md](docs/releases.md).
