# Kapsa

[English](#english) · [Русский](#русский)

---

<a id="english"></a>

## English

**Kapsa** is a native macOS archiver built with Swift and SwiftUI, featuring single-archive packing, per-file hierarchical archiving, batch extraction, AES-256 encryption, and a clean dual-theme interface.

### Features

- **Archiving Modes**:
  - **Single Archive**: packs all selected files and folders into one archive (`.zip`, `.7z`, `.rar`).
  - **Separate Archives**: recursively traverses the selected folder and packs each file into its own archive (e.g., `folder/sub/doc.pdf.7z`), recreating the original directory hierarchy in `<Folder>_archived`.
- **Batch Extraction**:
  - Extracts single archives or recursively unpacks entire folders of archives (`.zip`, `.7z`, `.rar`) while preserving directory structure in `<Folder>_extracted`.
- **Supported Formats**:
  - **ZIP** — with AES-256 encryption support.
  - **7-Zip (`.7z`)** — LZMA2 compression and encrypted headers (`-mhe=on`).
  - **RAR (`.rar`)** — full extraction via `7za` / `bsdtar`; archive creation when RARLAB `rar` CLI is installed.
- **Security & Verification**:
  - Unified password for batch encryption and decryption.
  - Optional CRC32 / SHA256 integrity verification and configurable CPU thread count (`1`, `2`, `4`, `8`).
- **Modern Native UI**:
  - Animated mode preview inside the drop zone so each mode is clear at a glance.
  - Drag & Drop for files, folders, and archives.
  - **Dark** (matte graphite) and **Light** (warm cream & taupe) themes, plus instant **RU | EN** language switching.
  - Real-time progress sheet with file counters, operation log, and quick reveal in Finder.

### Requirements & Build from Source

- macOS 13.0+
- Xcode Command Line Tools (`swiftc`)

```bash
./build.sh
```

The script compiles the Swift sources into `build/Kapsa.app` and signs the bundle. Copy it to `/Applications` to install:

```bash
cp -R build/Kapsa.app /Applications/
```

### License

[MIT](LICENSE)

---

<a id="русский"></a>

## Русский

**Kapsa** — нативный архиватор для macOS на Swift и SwiftUI с поддержкой упаковки в один общий архив, раздельной архивации каждого файла с сохранением иерархии папок, пакетной распаковки и шифрования AES-256.

### Основные возможности

- **Режимы архивации**:
  - **Один архив**: классическая упаковка выбранных файлов или папки в один общий архив (`.zip`, `.7z`, `.rar`).
  - **Отдельные архивы**: рекурсивно обходит выбранную папку и упаковывает каждый файл в собственный архив (например, `folder/sub/doc.pdf.7z`), полностью воссоздавая структуру подкаталогов в `<Папка>_archived`.
- **Пакетная распаковка с сохранением иерархии**:
  - Распаковка одиночных архивов или целых папок с архивами (`.zip`, `.7z`, `.rar`) с восстановлением исходной структуры каталогов в `<Папка>_extracted`.
- **Поддерживаемые форматы**:
  - **ZIP** — с поддержкой шифрования AES-256.
  - **7-Zip (`.7z`)** — сжатие LZMA2 и шифрование заголовков (`-mhe=on`).
  - **RAR (`.rar`)** — полная распаковка через `7za` / `bsdtar`; создание архивов RAR при наличии установленной утилиты RARLAB `rar`.
- **Безопасность и контроль**:
  - Единый пароль для пакетного шифрования и расшифровки.
  - Настройка количества потоков (`1`, `2`, `4`, `8`) и проверка целостности **CRC32 / SHA256**.
- **Современный интерфейс macOS**:
  - Наглядная анимация режимов в зоне перетаскивания.
  - Drag & Drop для файлов, папок и архивов.
  - **Тёмная** (матовый графит) и **Светлая** (тёплые кремово-коричневые тона) темы, а также мгновенное переключение языка **RU | EN**.
  - Окно прогресса в реальном времени, журнал операций и быстрый переход в Finder по завершении.

### Требования и сборка из исходников

- macOS 13.0+
- Xcode Command Line Tools (`swiftc`)

```bash
./build.sh
```

Скрипт компилирует проект в `build/Kapsa.app` и подписывает бандл. Для установки скопируйте приложение в `/Applications`:

```bash
cp -R build/Kapsa.app /Applications/
```

### Лицензия

[MIT](LICENSE)
