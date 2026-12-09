<p align="center">
  <img src="assets/title.png" alt="QLZipList" width="100%">
</p>

<p align="center">
  <b>English</b> · <a href="#korean">한국어</a>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/platform-macOS%2014+-0a84ff?style=flat-square&logo=apple&logoColor=white" alt="platform">
  <img src="https://img.shields.io/badge/Swift-6.0-f05138?style=flat-square&logo=swift&logoColor=white" alt="Swift">
  <img src="https://img.shields.io/badge/Quick%20Look-extension-7c8cf8?style=flat-square" alt="Quick Look extension">
  <img src="https://img.shields.io/badge/dependencies-none-success?style=flat-square" alt="no dependencies">
  <img src="https://img.shields.io/badge/permissions-none-success?style=flat-square" alt="no permissions">
  <a href="https://github.com/TypoStudio/qlziplist/releases/latest"><img src="https://img.shields.io/github/v/release/TypoStudio/qlziplist?style=flat-square&logo=apple&logoColor=white&label=download&color=7c8cf8" alt="download"></a>
</p>

# QLZipList

A macOS Quick Look extension that **shows what is inside an archive as a file tree**. Select a `.zip` in Finder, press the space bar, and you get the whole structure — folders, sizes, and modification dates — without unpacking anything.

<p align="center">
  <img src="assets/demo.png" alt="Previewing a zip file" width="100%">
</p>

## Features

- 🗂 **Real tree, not a flat list** — nested folders are rebuilt from the entry paths, so `tar` and `7z` archives that omit directory entries still show a proper hierarchy.
- 📦 **14 formats, zero dependencies** — zip, tar, tgz, bz2, xz, zstd, lz4, 7z, rar, cab, cpio, xar and more, all from the `libarchive` that already ships with macOS.
- 📅 **Sizes and dates** — every row shows its uncompressed size and modification time; folders show how many files they contain and their total size.
- 🇰🇷 **Handles CP949 file names** — zips made on Korean Windows store names with no UTF-8 flag, and they still read correctly instead of turning into mojibake.
- 🔒 **Encrypted entries are listed** — password-protected zip and rar entries appear with a lock icon; their names are readable even though the contents are not.
- ⚡️ **Fast on big archives** — a 30,000-entry tar parses in about 0.3 s. Reading is capped at 50,000 entries so a pathological file cannot stall Finder.
- 🔐 **Sandboxed, no permissions** — runs in the App Sandbox with read-only access to the file you are previewing. Nothing is ever extracted to disk.

## Install & Run

### Homebrew

```bash
brew install --cask typostudio/tap/qlziplist
```

Then **launch QLZipList once** so macOS registers the extension. After that you can quit it — previews keep working.

The app is unsigned, so if the first launch is blocked by Gatekeeper, clear the quarantine attribute once.

```bash
xattr -dr com.apple.quarantine /Applications/QLZipList.app
```

### Download

Grab `QLZipList-x.y.z.dmg` from the [**latest release**](https://github.com/TypoStudio/qlziplist/releases/latest), open it, and drag `QLZipList.app` into the **Applications** folder. On first launch, right-click → **Open** (unsigned app).

### Build from source

```bash
brew install xcodegen
./build.sh
```

`build.sh` generates the Xcode project, builds Release, installs to `/Applications`, registers the extension and enables it.

### Uninstall

Delete the app. The extension disappears from System Settings immediately — no cleanup command needed.

```bash
rm -rf /Applications/QLZipList.app
```

## Supported formats

| Kind | Formats |
|------|---------|
| Archives | `zip` · `tar` · `7z` · `rar` (v4 and v5) · `cab` · `cpio` · `xar` · `jar` |
| Compressed tarballs | `tgz` · `tbz` · `txz` · `tar.zst` · `tar.lz4` |
| Bare compressed files | `bz2` · `xz` · `zst` · `lz4` — shown as the single file they contain |

`.gz` and `.tar.gz` are left to [QLBigFile](https://github.com/TypoStudio/qlbigfile), which shows the text inside a `.gz` and the same tree for a `.tar.gz`. macOS gives both extensions the same type, and when two Quick Look extensions claim one type only one is ever used. `.tgz` is still handled here.

Two limits worth knowing:

- **7z archives with encrypted headers** cannot be listed at all, because the file names themselves are encrypted. Encrypted *contents* with plain headers list fine.
- **There is no creation date.** For zip, 7z and tar, libarchive reports `archive_entry_birthtime_is_set` as false — the formats simply do not carry one. Only the modification time is shown.

## How it works

The whole thing rests on one convenient fact: **macOS already ships libarchive** at `/usr/lib/libarchive.2.dylib` (3.7.4), and that build has readers for 7z, rar and rar5 compiled in. So rar and 7z support costs nothing — there is no bundled binary, no Homebrew dependency, no `.framework`.

- **Linking** — the macOS SDK ships `libarchive.tbd` but no headers, so [`CArchive/archive_shim.h`](CArchive/archive_shim.h) declares by hand just the read-only subset used here. `archive` and `archive_entry` are opaque in libarchive's public API, so no struct layout is reproduced — only function signatures — and the target links with `-larchive`.
- **Reading** — [`ArchiveReader`](Preview/ArchiveReader.swift) walks headers with `archive_read_next_header` and skips the data, so nothing is decompressed just to list it. The `raw` reader is enabled last and gated on a compression filter actually being detected, which is what makes a bare `notes.txt.bz2` work without a corrupt file being mistaken for a one-entry archive.
- **Names** — `archive_entry_pathname_utf8` returns NULL for a CP949 zip written on Korean Windows, so the raw bytes are decoded as UTF-8, then CP949, before any lossy fallback.
- **Tree** — [`ArchiveTree`](Preview/ArchiveTree.swift) folds the flat entry list into nodes, creating intermediate directories on demand and summing sizes and file counts bottom-up.
- **View** — [`ArchiveTreeView`](Preview/ArchiveTreeView.swift) is a SwiftUI outline hosted in a `QLPreviewingController`. Trees of 300 nodes or fewer open fully expanded; larger ones open collapsed so a huge archive still renders instantly.

### A note for anyone building a Quick Look extension

XcodeGen **generates** the files named by `info.path` and `entitlements.path`. Editing `Preview/Info.plist` or the `.entitlements` files by hand does nothing — the next `xcodegen generate` overwrites them, which silently emptied the entitlements here to `<dict/>`.

An extension that loses `com.apple.security.app-sandbox` this way still builds, still signs, and is still registered by LaunchServices as a `com.apple.quicklook.preview` provider — but `pluginkit` refuses it with no error in any log, and no preview ever appears. Everything therefore lives in [`project.yml`](project.yml).

## Requirements

- macOS 14 (Sonoma) or later
- Xcode 16+ / Swift 6.0 toolchain and [XcodeGen](https://github.com/yonaskolb/XcodeGen) to build from source

## Project structure

```
qlziplist/
├── project.yml                     # XcodeGen spec — also the source of truth
│                                   #   for both Info.plists and entitlements
├── build.sh                        # Generate, build, install, register
├── CArchive/
│   └── archive_shim.h              # Minimal libarchive declarations (bridging header)
├── Preview/
│   ├── ArchiveReader.swift         # libarchive → flat [ArchiveEntry]
│   ├── ArchiveTree.swift           # Flat paths → sorted tree
│   ├── ArchiveTreeView.swift       # SwiftUI outline
│   └── PreviewViewController.swift # QLPreviewingController entry point
├── App/
│   ├── QLZipListApp.swift          # Stub host app; exists only to carry the extension
│   └── AppIcon.icns
└── Icon/                           # Artwork generators, not compiled into any target
    ├── make-icon.swift
    ├── make-banner.swift
    └── make-demo.swift
```

The `.appex` cannot be installed on its own — macOS only registers a Quick Look extension nested inside an app bundle. That is the only reason the host app exists.

## Support

If you like this app, you can support it with a cup of coffee ☕

<a href="https://www.buymeacoffee.com/typ0s2d10" target="_blank"><img src="https://cdn.buymeacoffee.com/buttons/v2/arial-yellow.png" alt="Buy Me A Coffee" height="50"></a>

---

<a id="korean"></a>

<p align="center">
  <a href="#qlziplist">English</a> · <b>한국어</b>
</p>

# QLZipList

압축 파일 안에 뭐가 들었는지 **파일 트리로 보여주는** macOS 훑어보기(Quick Look) 확장입니다. Finder에서 `.zip` 을 선택하고 스페이스바를 누르면, 압축을 풀지 않고도 폴더 구조와 크기·수정일이 한눈에 보입니다.

<p align="center">
  <img src="assets/demo.png" alt="zip 파일 미리보기" width="100%">
</p>

## 기능

- 🗂 **평면 목록이 아닌 진짜 트리** — 경로에서 폴더 구조를 복원하기 때문에, 디렉터리 항목을 넣지 않는 `tar`·`7z` 도 계층이 제대로 보입니다.
- 📦 **14종 포맷, 의존성 0** — zip·tar·tgz·bz2·xz·zstd·lz4·7z·rar·cab·cpio·xar 등을 macOS에 이미 들어 있는 `libarchive` 만으로 처리합니다.
- 📅 **크기와 날짜** — 각 행에 압축 해제 크기와 수정 시각을 표시하고, 폴더에는 포함된 파일 수와 합계 크기를 보여줍니다.
- 🇰🇷 **CP949 파일명 처리** — 한국어 Windows에서 만든 zip은 UTF-8 플래그 없이 이름을 저장하는데, 깨지지 않고 제대로 읽힙니다.
- 🔒 **암호화된 항목도 목록 표시** — 암호가 걸린 zip·rar 항목은 자물쇠 아이콘과 함께 나옵니다. 내용은 못 읽어도 이름은 보입니다.
- ⚡️ **큰 압축 파일에서도 빠름** — 항목 3만 개짜리 tar 를 약 0.3초에 읽습니다. Finder가 멈추지 않도록 5만 개에서 읽기를 중단합니다.
- 🔐 **샌드박스, 권한 불필요** — App Sandbox 안에서 미리보기 중인 파일만 읽기 전용으로 접근합니다. 디스크에 압축을 푸는 일은 없습니다.

## 설치 및 실행

### Homebrew

```bash
brew install --cask typostudio/tap/qlziplist
```

설치 후 **QLZipList 를 한 번 실행**해야 확장이 등록됩니다. 그다음에는 앱을 종료해도 미리보기는 계속 동작합니다.

서명되지 않은 앱이라 첫 실행이 Gatekeeper에 막히면 격리 속성을 한 번 제거하세요.

```bash
xattr -dr com.apple.quarantine /Applications/QLZipList.app
```

### 다운로드

[**최신 릴리즈**](https://github.com/TypoStudio/qlziplist/releases/latest)에서 `QLZipList-x.y.z.dmg` 를 받아 열고, `QLZipList.app` 을 **응용 프로그램** 폴더로 끌어다 놓으세요. 첫 실행 시 우클릭 → **열기** (서명되지 않은 앱).

### 소스에서 빌드

```bash
brew install xcodegen
./build.sh
```

Xcode 프로젝트 생성 → Release 빌드 → `/Applications` 설치 → 확장 등록·활성화까지 한 번에 처리합니다.

### 삭제

앱을 지우면 됩니다. 시스템 설정의 확장 목록에서도 즉시 사라지며, 따로 정리 명령을 실행할 필요가 없습니다.

```bash
rm -rf /Applications/QLZipList.app
```

## 지원 포맷

| 종류 | 포맷 |
|------|------|
| 아카이브 | `zip` · `tar` · `7z` · `rar` (v4·v5) · `cab` · `cpio` · `xar` · `jar` |
| 압축된 tar | `tgz` · `tbz` · `txz` · `tar.zst` · `tar.lz4` |
| 단일 압축 파일 | `bz2` · `xz` · `zst` · `lz4` — 안에 든 파일 하나로 표시 |

`.gz` 와 `.tar.gz` 는 [QLBigFile](https://github.com/TypoStudio/qlbigfile) 이 맡습니다. `.gz` 는 안의 텍스트를, `.tar.gz` 는 같은 트리를 보여 줍니다. macOS가 두 확장자를 같은 타입으로 분류하고, 두 Quick Look 확장이 한 타입을 등록하면 하나만 쓰이기 때문입니다. `.tgz` 는 계속 여기서 처리합니다.

알아둘 제한 두 가지:

- **헤더까지 암호화된 7z** 는 목록 자체를 볼 수 없습니다. 파일 이름이 암호화되어 있기 때문입니다. 헤더가 평문이고 내용만 암호화된 경우는 정상적으로 보입니다.
- **생성일은 표시되지 않습니다.** zip·7z·tar 모두 libarchive의 `archive_entry_birthtime_is_set` 이 false 입니다. 포맷 자체가 생성일을 담지 않기 때문에, 수정일만 표시합니다.

## 동작 원리

핵심은 하나입니다. **macOS에는 이미 libarchive가 들어 있고**(`/usr/lib/libarchive.2.dylib`, 3.7.4), 그 빌드에 7z·rar·rar5 리더가 포함되어 있습니다. 그래서 rar·7z 지원에 추가 비용이 전혀 없습니다 — 번들 바이너리도, Homebrew 의존성도, `.framework` 도 필요 없습니다.

- **링크** — macOS SDK에는 `libarchive.tbd` 는 있지만 헤더가 없어서, [`CArchive/archive_shim.h`](CArchive/archive_shim.h) 에 필요한 읽기 전용 API만 직접 선언했습니다. `archive`·`archive_entry` 는 공개 API에서 불투명 타입이라 구조체 레이아웃을 옮길 필요 없이 함수 시그니처만 적고 `-larchive` 로 링크합니다.
- **읽기** — [`ArchiveReader`](Preview/ArchiveReader.swift) 는 `archive_read_next_header` 로 헤더만 훑고 데이터는 건너뜁니다. 목록을 만들자고 압축을 푸는 일이 없습니다. `raw` 리더는 맨 마지막에 등록하되 압축 필터가 실제로 감지된 경우에만 신뢰하는데, 덕분에 `notes.txt.bz2` 같은 단일 압축 파일은 동작하면서 손상된 파일이 "항목 1개짜리 아카이브"로 둔갑하지 않습니다.
- **파일명** — 한국어 Windows에서 만든 CP949 zip은 `archive_entry_pathname_utf8` 이 NULL 을 반환하므로, 원본 바이트를 UTF-8 → CP949 순으로 해석한 뒤에야 손실 변환으로 넘어갑니다.
- **트리** — [`ArchiveTree`](Preview/ArchiveTree.swift) 가 평면 목록을 노드로 접으면서 중간 디렉터리를 필요할 때 만들고, 크기와 파일 수를 아래에서 위로 합산합니다.
- **화면** — [`ArchiveTreeView`](Preview/ArchiveTreeView.swift) 는 `QLPreviewingController` 안에 올린 SwiftUI 아웃라인입니다. 노드 300개 이하면 전부 펼친 채로, 그보다 크면 접은 채로 열어 큰 압축 파일도 즉시 그려집니다.

### Quick Look 확장을 만들 분들께

XcodeGen은 `info.path` 와 `entitlements.path` 에 적힌 파일을 **직접 생성**합니다. `Preview/Info.plist` 나 `.entitlements` 를 손으로 고쳐도 다음 `xcodegen generate` 에서 덮어써지는데, 이 프로젝트에서도 그렇게 entitlements가 조용히 `<dict/>` 로 비워졌습니다.

이렇게 `com.apple.security.app-sandbox` 를 잃은 확장은 빌드도 되고 서명도 되고 LaunchServices에도 `com.apple.quicklook.preview` 제공자로 등록까지 됩니다. 그런데 `pluginkit` 이 아무 로그도 남기지 않고 거부해서 미리보기가 영영 뜨지 않습니다. 그래서 관련 설정은 전부 [`project.yml`](project.yml) 에 모아 두었습니다.

## 요구 사항

- macOS 14 (Sonoma) 이상
- 소스 빌드 시 Xcode 16+ / Swift 6.0 toolchain 과 [XcodeGen](https://github.com/yonaskolb/XcodeGen)

## 프로젝트 구조

```
qlziplist/
├── project.yml                     # XcodeGen 스펙 — Info.plist 2개와
│                                   #   entitlements 2개의 실질적 원본
├── build.sh                        # 생성·빌드·설치·등록 한 번에
├── CArchive/
│   └── archive_shim.h              # 최소한의 libarchive 선언 (bridging header)
├── Preview/
│   ├── ArchiveReader.swift         # libarchive → 평면 [ArchiveEntry]
│   ├── ArchiveTree.swift           # 평면 경로 → 정렬된 트리
│   ├── ArchiveTreeView.swift       # SwiftUI 아웃라인
│   └── PreviewViewController.swift # QLPreviewingController 진입점
├── App/
│   ├── QLZipListApp.swift          # 스텁 호스트 앱. 확장을 담기 위해서만 존재
│   └── AppIcon.icns
└── Icon/                           # 아트워크 생성 스크립트. 타깃에 포함되지 않음
    ├── make-icon.swift
    ├── make-banner.swift
    └── make-demo.swift
```

`.appex` 만 따로 설치할 수는 없습니다. macOS는 앱 번들 안에 들어 있는 Quick Look 확장만 등록하기 때문이고, 호스트 앱이 존재하는 이유도 그것뿐입니다.

## 후원

이 앱이 마음에 드신다면 커피 한 잔으로 응원해 주세요 ☕

<a href="https://www.buymeacoffee.com/typ0s2d10" target="_blank"><img src="https://cdn.buymeacoffee.com/buttons/v2/arial-yellow.png" alt="Buy Me A Coffee" height="50"></a>
