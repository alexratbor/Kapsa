<p align="center">
  <img src="assets/icon.png" width="128" alt="Kapsa Icon" />
</p>

<h1 align="center">Kapsa</h1>

<p align="center">
  <strong>Нативный архиватор для macOS с раздельной архивацией и шифрованием AES-256</strong><br/>
  <em>Fast, native macOS archiver with per-file hierarchical archiving and AES-256 encryption</em>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/macOS-13.0%2B-333333?style=flat&logo=apple" alt="macOS 13.0+" />
  <img src="https://img.shields.io/badge/Swift-SwiftUI-F05138?style=flat&logo=swift&logoColor=white" alt="SwiftUI" />
  <img src="https://img.shields.io/badge/Crypto-AES--256-0A84FF?style=flat" alt="AES-256" />
  <img src="https://img.shields.io/badge/Version-1.0.0-2EA44F?style=flat" alt="Version 1.0.0" />
</p>

<p align="center">
  <a href="#русский">🇷🇺 Русский</a> &nbsp;·&nbsp; <a href="#english">🇬🇧 English</a>
</p>

---

<a id="русский"></a>

## 🇷🇺 Русский

**Kapsa** — лёгкий нативный архиватор для macOS на Swift и SwiftUI (образ `.dmg` всего ~2.4 МБ, без Electron и тяжёлых рантаймов). Создан для быстрой классической упаковки, пофайловой архивации с сохранением структуры каталогов и пакетной распаковки.

### Ключевые преимущества

- **Раздельная архивация каждого файла с сохранением иерархии папок**  
  В отличие от стандартных архиваторов, которые упаковывают папку только целиком, Kapsa умеет рекурсивно сжимать **каждый файл в отдельный архив** (например, `folder/sub/doc.pdf.7z`), полностью воссоздавая исходную структуру подкаталогов в `<Папка>_archived`. Идеально для облачных дисков, выборочных бэкапов и отправки больших каталогов пофайлово.
- **Пакетная распаковка со вложенной структурой**  
  Перетащите целую папку с десятками вложенных архивов `.zip`, `.7z` или `.rar` — Kapsa сама найдёт и распакует их за один проход в `<Папка>_extracted`, сохранив исходную иерархию каталогов.
- **Шифрование AES-256 с единым паролем**  
  Один пароль автоматически применяется ко всем создаваемым отдельным архивам или ко всей серии зашифрованных архивов при распаковке. Поддержка **7-Zip (`.7z`)** с LZMA2 и шифрованием заголовков (`-mhe=on`), **ZIP** (AES-256) и распаковки **RAR** (создание `.rar` поддерживается при наличии CLI-утилиты RARLAB `rar`).
- **Контроль скорости и целостности**  
  Выбор числа потоков процессора (`1`, `2`, `4`, `8`) и встроенная проверка контрольных сумм **CRC32 / SHA256**.
- **Современный интерфейс с двумя темами (RU / EN)**  
  Наглядная анимация в зоне перетаскивания сразу показывает разницу между режимами. Доступны **Тёмная** (матовый графит) и **Светлая** (тёплые кремово-коричневые тона) темы, мгновенное переключение языка **RU | EN**, журнал операций в реальном времени и быстрый переход в Finder.

### Установка

1. Скачайте **`Kapsa-1.0.0.dmg`** со страницы [Releases](https://github.com/alexratbor/Kapsa/releases).
2. Перетащите **Kapsa.app** в папку **Applications**.
3. При первом запуске (ad-hoc подпись): правый клик по **Kapsa.app → Открыть**.

### Сборка из исходников

- macOS 13.0+
- Xcode Command Line Tools (`swiftc`)

```bash
./build.sh
cp -R build/Kapsa.app /Applications/
```

---

<a id="english"></a>

## 🇬🇧 English

**Kapsa** is a lightweight, native Swift/SwiftUI archiver for macOS (only ~2.4 MB DMG — no Electron or heavy runtimes), built for fast single-archive compression, per-file hierarchical archiving, and batch extraction.

### Key Advantages

- **Per-File Archiving with Full Folder Hierarchy**  
  Unlike standard archivers that only pack a whole folder into one blob, Kapsa recursively compresses **each file into its own archive** (e.g. `folder/sub/doc.pdf.7z`) while recreating the exact directory tree in `<Folder>_archived`. Ideal for cloud sync, selective backups, and sharing large trees file by file.
- **Batch Extraction Preserving Structure**  
  Drop an entire directory filled with nested `.zip`, `.7z`, and `.rar` archives — Kapsa discovers and unpacks all of them in one pass into `<Folder>_extracted`, keeping the original folder layout intact.
- **Strong AES-256 Security with Unified Password**  
  Enter one password and apply it across an entire batch of separate archives or encrypted extractions. Supports **7-Zip (`.7z`)** with LZMA2 and encrypted headers (`-mhe=on`), **ZIP** with AES-256, and **RAR** extraction (plus creation when RARLAB `rar` CLI is installed).
- **Performance & Integrity Control**  
  Choose CPU thread count (`1`, `2`, `4`, `8`) and enable optional **CRC32 / SHA256** checksum verification.
- **Clean, Dual-Theme Native UI (EN / RU)**  
  Live drop-zone animation shows how each mode works at a glance. Includes **Dark** (matte graphite) and **Light** (warm cream & taupe) themes, instant **RU | EN** switching, real-time progress with operation logs, and quick reveal in Finder.

### Installation

1. Download **`Kapsa-1.0.0.dmg`** from [Releases](https://github.com/alexratbor/Kapsa/releases).
2. Drag **Kapsa.app** into **Applications**.
3. On first launch (ad-hoc signed): right-click **Kapsa.app → Open**.

### Build from Source

- macOS 13.0+
- Xcode Command Line Tools (`swiftc`)

```bash
./build.sh
cp -R build/Kapsa.app /Applications/
```

### License

[MIT](LICENSE)
