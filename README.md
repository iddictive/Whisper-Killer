<div align="center">
  <p><img src="assets/app-icon.png" alt="" width="76" height="76" /></p>
  <p>
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="assets/whisperkiller-wordmark-dark.svg" />
      <source media="(prefers-color-scheme: light)" srcset="assets/whisperkiller-wordmark-light.svg" />
      <img alt="WhisperKiller" src="assets/whisperkiller-wordmark-light.svg" width="259" />
    </picture>
  </p>
  <p><strong>Press. Speak. Done.</strong> — Private voice-to-text, live translation, and Markdown on Apple Silicon.</p>
  <p>
    <a href="https://github.com/iddictive/Whisper-Killer/releases/latest"><strong>Download DMG</strong></a>
    &nbsp;&nbsp;·&nbsp;&nbsp;
    <a href="https://www.youtube.com/watch?v=tZfueTfuaJo">4K Film</a>
    &nbsp;&nbsp;·&nbsp;&nbsp;
    <a href="#quick-start">Quick start</a>
    &nbsp;&nbsp;·&nbsp;&nbsp;
    <a href="CHANGELOG.md">Changelog</a>
    &nbsp;&nbsp;·&nbsp;&nbsp;
    <a href="#russian">Русский</a>
  </p>
  <p>
    <a href="https://github.com/iddictive/Whisper-Killer/releases/latest"><img alt="Latest release" src="https://img.shields.io/github/v/release/iddictive/Whisper-Killer?color=333333&labelColor=1f2328" /></a>
  </p>
</div>

<p align="center">
  <a href="https://www.youtube.com/watch?v=tZfueTfuaJo">
    <img src="assets/hero-loop-en.webp" alt="WhisperKiller live streaming dictation with optical shimmer and real-time offline translation on Apple Silicon" width="960" />
  </a>
  <br />
  <sub><i>Watch full 4K60 film with sound: <a href="https://www.youtube.com/watch?v=tZfueTfuaJo">English</a> · <a href="https://www.youtube.com/watch?v=EQ1VisE3MnM">Русский</a></i></sub>
</p>

<br />

### Highlights

- **Speak anywhere.** Live streaming types into native, browser, and Electron apps with window-switch pause and `Classic ⌘V (Direct)`.
- **100% on-device.** Parakeet, Cohere 2.0 Nano, Qwen3-ASR, and Whisper run locally on Apple Silicon; bring an API key only for cloud models.
- **Offline Live Translator.** Translate microphone or system audio out of the box via macOS on-device translation or offline Canary.
- **Meet & Markdown.** Import Google Meet recordings from Drive with local speaker separation, and view `.md` docs (`⌘5`) with embedded-image `⌘C` copy.

<br />

### Quick start

1. Download the latest DMG from [Releases](https://github.com/iddictive/Whisper-Killer/releases/latest) and drag WhisperKiller into **Applications**.
2. Allow **Microphone** access (**Accessibility** is optional—turn it on only for global shortcuts and automatic pasting into other apps).
3. Pick a local engine and download its model, or connect an OpenAI-compatible API key.
4. Press **Option + Space** to dictate, or switch to hybrid Push-to-Talk (tap to toggle, hold to send).

<br />

### One workspace

History, Files, Meet, AI Chat, offline Markdown Viewer (`⌘5`), and Settings live in one native macOS window without interrupting active queues.

<p align="center">
  <a href="assets/interface-collage.webp"><img src="assets/interface-collage.webp" alt="WhisperKiller macOS menu bar popover, tabbed workspace, floating streaming pill, and offline Live Translator" width="960" /></a>
</p>

<br />

### Meetings without bots

Connect Google OAuth in **Meet** to auto-detect Drive recordings with local speaker separation—or run **Live Translator** on microphone and system audio offline.

<p align="center">
  <a href="assets/meet-calendar.webp"><img src="assets/meet-calendar.webp" alt="WhisperKiller Meet Calendar tab for importing Google Meet recordings" width="820" /></a>
</p>

<br />

<a id="engines"></a>

### Drop files, pick any engine

Batch-transcribe audio or video with range trimming, word-level playback, an opt-in profanity filter, and instant switching across Core ML, MLX, `whisper.cpp`, Ollama, or cloud BYOK.

<p align="center">
  <a href="assets/files-and-engines.webp"><img src="assets/files-and-engines.webp" alt="WhisperKiller Files batch transcription tab and Engine and API settings" width="960" /></a>
</p>

<details>
<summary><strong>Engine matrix, provider setup & 17 supported languages</strong></summary>

<br />

| Engine | Best for | Requirements |
| --- | --- | --- |
| Parakeet Ultra / TDT v3 (`Core ML`) | Fast local multilingual dictation, live streaming, Custom Vocabulary | Apple Silicon + one-time model download (~630 / 480 MB) |
| Cohere 2.0 Nano (`Core ML`) | High-accuracy compact local multilingual transcription | Apple Silicon (~505 MB model download) |
| Qwen3-ASR MLX | Local Apple Silicon transcription (0.6B fast / 1.7B quality) | App-managed Python/MLX runtime + model download |
| Local Whisper (`whisper.cpp`) | Offline dictation and file transcription | `brew install whisper.cpp` + Whisper model |
| Cloud BYOK | OpenAI, Groq, Mistral, OpenRouter, or custom OpenAI-compatible APIs | Your API key (`audio/transcriptions` and `chat/completions`) |
| Native macOS, Canary & Ollama | Out-of-the-box macOS live translation, offline Canary speech translation, local AI refinement | macOS 14+ / Core ML download / local Ollama |

Parakeet integration uses [FluidAudio](https://github.com/FluidInference/FluidAudio) under Apache-2.0. The downloaded [Parakeet TDT v3 Core ML model](https://huggingface.co/FluidInference/parakeet-tdt-0.6b-v3-coreml) is derived from NVIDIA Parakeet and licensed under CC BY 4.0.

Cloud defaults to OpenAI. In **Settings → Engine & API**, choose **OpenAI-compatible** to set another provider's base URL (including its API path, such as `https://provider.example/v1`) and key, then pick models from the provider's list or enter an ID manually. Providers must support `audio/transcriptions` for speech or `chat/completions` for text; native cloud speaker diarization remains available with OpenAI. New installations default to [Parakeet Ultra](https://huggingface.co/FluidInference/parakeet-ultra-coreml), GPT-6 Luna for cloud text processing, and `qwen3.5:4b` for configured Ollama follow-up while preserving existing saved local choices.

WhisperKiller exposes 17 selectable languages plus auto-detect: English, Russian, Spanish, French, German, Italian, Portuguese, Japanese, Korean, Chinese, Arabic, Hindi, Turkish, Polish, Dutch, Swedish, and Ukrainian.

</details>

<br />

### Releases and source code

Public source code in this repository is open and auditable through **v4.1**; starting with **v5.0**, development moved to a private repository while free macOS `.dmg` builds and in-app updates continue in [Releases](https://github.com/iddictive/Whisper-Killer/releases/latest).

| Track | Source | Included |
| --- | --- | --- |
| **v4.1 (Open Source)** | Public (`main`) | Core dictation, file and Meet transcription, Parakeet / Whisper / Qwen3-ASR, Cloud presets, Ollama refinement, AI Chat, History |
| **v5.0+ (Free DMG Releases)** | Private repo → Public [Releases](https://github.com/iddictive/Whisper-Killer/releases/latest) | Everything in `v4.1` plus tabbed workspace with offline Markdown Viewer (`⌘5`), focus-pinned Streaming Dictation with GPU bezel glint & shimmer, `Classic ⌘V (Direct)`, macOS & Canary Live Translator, Cohere 2.0 Nano, per-app Auto-Enter, Custom Vocabulary, Quick-Teach, profanity filter, local speaker diarization, and word timestamps with local read-aloud |

<details>
<summary><strong>Build from source (v4.1) & system requirements</strong></summary>

<br />

Building from this repository compiles the open-source **v4.1** tree. For the latest release features, download the DMG from [Releases](https://github.com/iddictive/Whisper-Killer/releases/latest).

```bash
git clone https://github.com/iddictive/Whisper-Killer.git
cd Whisper-Killer
make install
```

```bash
make dev      # persistent local debug app with automatic rebuild + relaunch
make install  # build, install to /Applications, and launch
make verify   # run tests and verify release build
```

`make dev` keeps a separate `WhisperKiller Dev.app` under `.build/dev-runtime`, rebuilding and relaunching only after code-signing verification passes without touching `/Applications/WhisperKiller.app` or macOS permissions. See [docs/releases.md](docs/releases.md) for `make release-prepare` and CI validation rules.

**Requirements:** macOS 14 or newer · Apple Silicon for official install and build scripts · 8 GB RAM minimum (16 GB+ for larger local models) · Microphone permission · Optional Accessibility permission for global shortcuts and automatic pasting into other apps (stale entries are cleared automatically on reinstall or update).

</details>

---

<a id="russian"></a>

### Русский

**Нажал. Сказал. Готово.** Локальная диктовка, транскрибация встреч, офлайн-перевод речи и Markdown на Apple Silicon — без подписок.

<p align="center">
  <a href="https://www.youtube.com/watch?v=EQ1VisE3MnM">
    <img src="assets/hero-loop-ru.webp" alt="Потоковая диктовка WhisperKiller с мягким шиммером и живым офлайн-переводом на Apple Silicon" width="960" />
  </a>
  <br />
  <sub><i>Смотреть полный 4K60 ролик со звуком: <a href="https://www.youtube.com/watch?v=EQ1VisE3MnM">Русский</a> · <a href="https://www.youtube.com/watch?v=tZfueTfuaJo">English</a></i></sub>
</p>

<br />

- **Диктовка в любое окно.** Потоковая печать в нативные, браузерные и Electron-приложения с автопаузой при смене окна и `Classic ⌘V (Direct)`.
- **100% локально на Apple Silicon.** Parakeet, Cohere 2.0 Nano, Qwen3-ASR и Whisper работают на устройстве; свой API-ключ нужен только для облака.
- **Офлайн Live Translator.** Перевод микрофона и системного звука из коробки через локальный переводчик macOS или офлайн Canary.
- **Meet без ботов и Markdown.** Импорт записей Google Meet из Drive с локальной диаризацией и просмотр `.md` (`⌘5`) с копированием картинок по `⌘C`.

<br />

#### Быстрый старт

1. Скачайте свежий DMG из [Releases](https://github.com/iddictive/Whisper-Killer/releases/latest) и перенесите приложение в **Applications**.
2. Разрешите доступ к **Микрофону** (**Универсальный доступ / Accessibility** опционален: нужен только для глобальных шорткатов и автовставки в другие приложения).
3. Выберите локальный движок и загрузите модель либо укажите свой API-ключ для облака.
4. Нажмите **Option + Space** для диктовки или переключитесь на гибридный Push-to-Talk (тап включает и выключает запись, удержание отправляет по отпусканию).

<br />

#### Открытый код и релизы

Исходный код в этом репозитории открыт до **v4.1**; начиная с **v5.0** разработка перешла в приватный репозиторий, а бесплатные `.dmg`-сборки и автообновления продолжают выходить в [Releases](https://github.com/iddictive/Whisper-Killer/releases/latest).

<details>
<summary><strong>Движки, сборка из исходников (v4.1) и ссылки</strong></summary>

<br />

На Apple Silicon локально доступны **Parakeet Ultra / TDT v3**, **Cohere 2.0 Nano** (`Core ML`), **Qwen3-ASR** (Python/MLX) и **Whisper** (`whisper.cpp`), для постобработки — **Ollama**, а для облака — OpenAI, Groq, Mistral, OpenRouter или любой OpenAI-совместимый endpoint. Поддерживаются 17 языков и автоопределение (подробная таблица — в разделе [Engines](#engines)).

```bash
git clone https://github.com/iddictive/Whisper-Killer.git
cd Whisper-Killer
make dev      # локальная сборка с автоперезапуском
make verify   # проверки и release-сборка
make install  # сборка и установка в Applications
```

История изменений — в [CHANGELOG.md](CHANGELOG.md), порядок подготовки релиза — в [docs/releases.md](docs/releases.md).

</details>
