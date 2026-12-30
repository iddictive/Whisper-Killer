<p align="center">
  <img src="assets/app-icon.png" alt="WhisperKiller" width="96" height="96">
</p>

<h1 align="center">WhisperKiller</h1>

<p align="center"><strong>Press. Speak. Done.</strong><br>Private voice-to-text, meeting transcription, offline live translation, and Markdown viewing for macOS.</p>

<p align="center">
  <a href="https://github.com/iddictive/Whisper-Killer/releases/latest">Download DMG</a> ·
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
    <img src="assets/hero-loop-en.webp" alt="WhisperKiller live streaming dictation with optical shimmer and real-time offline translation on Apple Silicon" width="960">
  </a>
</p>
<p align="center">
  <sub>Click preview to watch the full 4K 60fps film with sound: <a href="https://www.youtube.com/watch?v=tZfueTfuaJo">English</a> · <a href="https://www.youtube.com/watch?v=EQ1VisE3MnM">Русский</a></sub>
</p>

<table>
  <tr>
    <td width="50%">
      <strong>Speak into any macOS app</strong><br>
      Stream clean text straight into native apps, browsers, and Electron editors with automatic pause on window switch, a pure-GPU window bezel glint, and per-app Auto-Enter.
    </td>
    <td width="50%">
      <strong>100% on-device Apple Silicon</strong><br>
      Parakeet, Cohere 2.0 Nano, Qwen3-ASR, and Whisper run locally with zero subscriptions. Bring your own API key only when you want cloud models.
    </td>
  </tr>
  <tr>
    <td width="50%">
      <strong>Offline Live Translator</strong><br>
      Translate microphone or system audio out of the box via native macOS translation or offline Canary in a steady two-line floating bar.
    </td>
    <td width="50%">
      <strong>Bot-free Meet & Markdown viewer</strong><br>
      Import Google Meet recordings straight from Drive with local speaker diarization (no call bots), and open local <code>.md</code> docs with image-embedded <code>⌘C</code> copy.
    </td>
  </tr>
</table>

## Quick start

1. Download the latest DMG from [Releases](https://github.com/iddictive/Whisper-Killer/releases/latest) and drag WhisperKiller into **Applications**.
2. Complete setup and allow **Microphone** access. **Accessibility** permission is optional: Microphone alone powers app and menu-bar dictation, file queues, Meet imports, History, Markdown viewing, and clipboard copy. Turn on Accessibility when you want global shortcuts and automatic pasting into other apps.
3. Pick a local engine and download its model, or connect Cloud with your own API key.
4. Press **Option + Space** to dictate, or switch to hybrid Push-to-Talk (short tap for hands-free toggle, hold and release to send).

## One workspace. Zero friction.

History, Files, Meet, AI Chat, offline **Markdown Viewer (`⌘5`)**, and Settings live in one native macOS window without interrupting active queues. Choose **Streaming**, **Single Block**, or **`Classic ⌘V (Direct)`** inside `Settings → Capture & Automation → Delivery & Overlay` without hiding any features. Highlight text in any app to edit it by voice, add jargon to Custom Vocabulary or Quick-Teach in one click, and copy Markdown selections with local images via `⌘C` cleanly into Gmail, Notion, Google Docs, Slack, and Apple Notes.

<p align="center">
  <a href="assets/interface-collage.webp"><img src="assets/interface-collage.webp" alt="WhisperKiller macOS menu bar popover, tabbed workspace, floating streaming pill, and offline Live Translator" width="960"></a>
</p>

## Meetings without bots. Translation without cloud.

Connect Google OAuth in the **Meet** tab to browse your calendar, detect newly finished recordings automatically with an unread badge, download straight from Drive or by URL, separate speakers locally on Apple Silicon, and query transcripts in AI Chat—with no third-party bot joining calls. Need live captions instead? **Live Translator** runs immediately on native macOS on-device translation (or offline Canary across English and 24 European languages, Ollama, or Cloud) for both microphone and system audio.

<p align="center">
  <a href="assets/meet-calendar.webp"><img src="assets/meet-calendar.webp" alt="WhisperKiller Meet Calendar tab for importing Google Meet recordings" width="820"></a>
</p>

<a id="engines"></a>

## Drop files. Pick any engine.

Drag audio or video recordings into **Files** for batch transcription with range trimming, click any word in History to jump to that exact moment or play it aloud locally, and toggle an opt-in Russian and English profanity cutter behind an `18+` blur. Switch anytime between local Core ML, MLX, `whisper.cpp`, local Ollama, and OpenAI-compatible cloud providers.

<p align="center">
  <a href="assets/files-and-engines.webp"><img src="assets/files-and-engines.webp" alt="WhisperKiller Files batch transcription tab and Engine and API settings" width="960"></a>
</p>

<details>
<summary><strong>Engine matrix, provider setup & 17 supported languages</strong></summary>

<br>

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

## Releases & source code

Full source code in this public repository is open and auditable up to **v4.1**. Starting with **v5.0**, active development moved to a private repository while **free macOS `.dmg` builds and automatic in-app updates continue to ship here in [Releases](https://github.com/iddictive/Whisper-Killer/releases/latest)**.

| Track | Source | Included |
| --- | --- | --- |
| **v4.1 (Open Source)** | Public (`main`) | Core dictation, file and Meet transcription, Parakeet / Whisper / Qwen3-ASR, Cloud presets, Ollama refinement, AI Chat, History, onboarding |
| **v5.0+ (Free DMG Releases)** | Private repo → Public [Releases](https://github.com/iddictive/Whisper-Killer/releases/latest) | Everything in `v4.1` plus tabbed workspace with offline Markdown Viewer (`⌘5`), focus-pinned Streaming Dictation with GPU bezel glint & shimmer, `Classic ⌘V (Direct)`, built-in macOS & Canary Live Translator, Cohere 2.0 Nano, per-app Auto-Enter, Custom Vocabulary, Quick-Teach, profanity cutter, on-device speaker diarization, and word timestamps with local read-aloud |

<details>
<summary><strong>Build from source (v4.1) & system requirements</strong></summary>

<br>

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

## Русский

**Нажал. Сказал. Готово.** Локальная диктовка, транскрибация встреч, офлайн-перевод речи и просмотр Markdown на Apple Silicon — без подписок и обязательного облака.

<p align="center">
  <a href="https://www.youtube.com/watch?v=EQ1VisE3MnM">
    <img src="assets/hero-loop-ru.webp" alt="Потоковая диктовка WhisperKiller с мягким шиммером и живым офлайн-переводом на Apple Silicon" width="960">
  </a>
</p>
<p align="center">
  <sub>Нажмите на превью, чтобы открыть полный 4K 60fps ролик со звуком: <a href="https://www.youtube.com/watch?v=EQ1VisE3MnM">Русский</a> · <a href="https://www.youtube.com/watch?v=tZfueTfuaJo">English</a></sub>
</p>

<table>
  <tr>
    <td width="50%">
      <strong>Диктовка в любое окно macOS</strong><br>
      Потоковая печать прямо в нативные, браузерные и Electron-редакторы с автопаузой при смене окна, GPU-бликом контура, <code>Classic ⌘V</code> и правилами Auto-Enter.
    </td>
    <td width="50%">
      <strong>100% локально на Apple Silicon</strong><br>
      Parakeet, Cohere 2.0 Nano, Qwen3-ASR и Whisper работают на устройстве без подписок. Свой API-ключ нужен только для облачных моделей.
    </td>
  </tr>
  <tr>
    <td width="50%">
      <strong>Офлайн Live Translator из коробки</strong><br>
      Перевод с микрофона или системного звука сразу через встроенный локальный переводчик macOS или офлайн Canary в двухстрочной панели субтитров.
    </td>
    <td width="50%">
      <strong>Meet без ботов и Markdown Viewer</strong><br>
      Импорт записей Google Meet из Drive с локальной диаризацией (без ботов на звонке) и вкладка <strong>Markdown (<code>⌘5</code>)</strong> с копированием картинок по <code>⌘C</code>.
    </td>
  </tr>
</table>

### Быстрый старт

1. Скачайте свежий DMG из [Releases](https://github.com/iddictive/Whisper-Killer/releases/latest) и перенесите приложение в **Applications**.
2. Пройдите настройку и разрешите доступ к **Микрофону**. **Универсальный доступ (Accessibility)** опционален: без него работают диктовка из приложения и строки меню, очередь файлов, импорт Meet, История, Markdown Viewer и копирование в буфер; включите его для глобальных шорткатов и автовставки в другие приложения.
3. Выберите локальный движок и загрузите модель либо укажите свой API-ключ для облака.
4. Нажмите **Option + Space** или включите гибридный Push-to-Talk (короткое нажатие — запись без удержания, удержание — отправка по отпусканию).

### Открытый код и релизы

Исходный код в этом репозитории полностью открыт до **v4.1** — его можно изучить и собрать локально. Начиная с **v5.0** разработка перешла в приватный репозиторий, но **бесплатные `.dmg`-сборки и автообновления по-прежнему выходят здесь в [Releases](https://github.com/iddictive/Whisper-Killer/releases/latest)**.

<details>
<summary><strong>Движки, сборка из исходников (v4.1) и ссылки</strong></summary>

<br>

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
