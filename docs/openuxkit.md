# OpenUXKit (https://github.com/OpenUXKit/OpenUXKit)

Looked at on 2026-12-25 (README and file list only, nothing built). Decision: not now.

* Open rewrite of Apple's private `UXKit` framework (UIKit-style classes on AppKit), early work in progress.
* **No licence file**: its code must not be used unless the authors add one or give permission.
* It would matter for running the Apple apps that use UXKit (Photos among them) without the Mac cache; it stands on AppKit,
  which we have only in part.
