# xtool (https://github.com/xtool-org/xtool)

Looked at on 2026-12-25 (README only, nothing tried). Decision: not now.

* MIT, written in Swift. A cross-platform "Xcode replacement" without an IDE: builds SwiftPM packages into iOS apps on
  Linux, Windows and macOS, signs and installs them; 2.0 (beta) also builds Xcode projects and macOS apps.
* Needs a Swift toolchain and the Darwin SDK taken from Xcode, which stays under Apple's licence.
* Possible uses later: developers building apps on pearOS without Xcode; cross-building Mac binaries on Linux when
  the GitHub macOS runners are queued. Neither was tried.
