# menubar-wire: how the menu bar of macOS 26 reaches the screen

The menu bar on the left (the Apple menu, the bold application name, File, Edit, ...) is not drawn on the screen by the application.

## What the application does (AppKit, macOS 26.7.2)

AppKit draws the titles into four windows of its own: `NSMenuBarReplicantWindow`, 1280 x 30 here, as wide as the display. They are never ordered in.

| key | ink | state |
|---|---|---|
| `kSLMenuBarImageWindowLight` | light | active |
| `kSLMenuBarImageWindowDark` | dark | active |
| `kSLMenuBarInactiveImageWindowLight` | light | inactive |
| `kSLMenuBarInactiveImageWindowDark` | dark | inactive |

Each window has a layer tree. The root is `NSCGSWindow`, with a capture `CABackdropLayer` and an `NSMenuBarReplicantWindowFrame` view. The Apple logo is part of the image: x 20..33, y 6..21. The first menu ends at x 44.

The call path is `-[NSMenuBarImpl viewDidLayout]` > `+[NSMenuBarPresentationInstance update]` > `+[NSCGSSpace setMenuBarSettings:globalSettings:]` > `SLSTransactionSetMenuBars`. It hands over the four window ids, the flags, the display, the space left for status items, `kSLMenuBarFirstMenuMaxX` and `menuBarTitleBreakOffsetsArray`, which is where each title ends.

`mbdump` shows what TextEdit gives:

```
kSLMenuBarFirstMenuMaxX = 44; kSLMenuBarImageWindowDark = 679; kSLMenuBarImageWindowLight = 678;
kSLMenuBarInactiveImageWindowDark = 681; kSLMenuBarInactiveImageWindowLight = 680; kSLMenuBarIsRevealedKey = 1;
kSLMenuBarRevealDurationKey = 0; menuBarDisplayID = 836014528; menuBarFlags = 2; menuBarStatusBarAvailableSpace = 847;
menuBarTitleBreakOffsetsArray = (44, 117, 159, 203, 266, 316, 385, 433)
global: kSLSMenuBarDifferentiateWithoutColor = 0; kSLSMenuBarHasHiddenUserspaceBarKey = 0; kSLSMenuBarIncreasedContrast = 0;
        kSLSMenuBarReduceTransparency = 0; menuBarRTL = 0
```

The window server shows the bar in its own window: `Window Server | Menubar | layer 24 | 1280 x 30 at 0,0`. The status items of ControlCenter sit at layer 25 above it. This comes from `CGWindowList` on the Mac VM.

## The transaction is fenced to a CoreAnimation commit

`sls_transaction_commit_ca` (decompiled) works in two steps:

1. It puts the encoded operations into the payload of the client's `CAContext`: `{ SLSTxn: data, SLSTxnID, SLSSID }`, through `-[CAContext setPayload:]`. The payload travels as command 8 of the commit, a CF dictionary.
2. `SLSTransactionPostCommit` then sends message `0x7767`. It carries a send right of a fresh completion port, which the client watches with a dispatch source. `_SLSTransactionWaitSource` receives one message of up to 0x34 bytes there and reads a timestamp at 0x18.

Operation `0x60` (96) of SkyLight 26.7.2 is `SetMenuBars`. The layout below is read from the decompile and checked against a commit captured on pearOS:

- Global settings: 4 packed numbers, 4 floats, 6 flag bytes.
- An array of bars (a packed count). Each bar has:
  - 4 packed window ids (Light, Dark, InactiveLight, InactiveDark);
  - packed flags, display and a u64;
  - 2 floats (revealed, reveal duration);
  - packed status space and first-menu end;
  - 8 doubles (two rectangles, `CGRectNull` without a titles array);
  - an array of packed break offsets.

## What it took on pearOS

| symptom | cause | fix |
|---|---|---|
| the window server never saw operation 0x60 | it came in the CA payload, which `ca_scene.c` skipped | `ca_set_payload_handler`, `sls_transaction_apply` |
| fenced transactions aborted | operations 17, 71 and 106 were not decoded | accepted (wid + numbers) |
| clients died with SIGILL in `_dispatch_kq_poll` | the completion port of every commit was never answered | wsbridge answers `0x7767` at once |
| `isOnActiveSpace` was 0 for the images | the window memory was the pixel backing (0 at 0x6c), and CopySpacesForWindows ignored mask 0x20000 | `wsd_window_state_shm` (-1 at 0x6c, as on the Mac); mask 0x20000 includes windows that are not ordered in (Mac: 7 and 0x10007 give nothing, 0x20007 and 0x30007 give the current space) |
| the image layer trees never arrived | darwinator allowed 8 port descriptors per message; the commit of an image window carries 9 memory entries (`MACH_SEND_INVALID_DATA`) | 64 |

## Tools

All of them build on the Mac. `sync-lab.sh` runs on the laptop.

| tool | what it does |
|---|---|
| `mbdump.c` | dylib: logs `SLSTransactionSetMenuBars`, `SLSSetMenuBars` and the commits to `$TMPDIR/mbdump-<pid>.txt` |
| `mbtrace.m` | dylib: logs the AppKit steps, the image windows (class, visible, occlusion, `isOnActiveSpace`, layers), the spaces per mask and the CAContext options |
| `catrace.c` | dylib: logs the CA commit messages (id, descriptors, context, send result) |
| `mbwin.m` | prints the `CGWindowList` entry of a window id and saves its image |
| `mbapp.m` | a plain AppKit program with TextEdit's menus. On pearOS, run it with `-NSAutomaticWindowAnimationsEnabled NO`, because the order-in animation still hits a darwinator workloop bug |
| `sync-lab.sh` | copies SkyLight, WindowServer and Metal to the lab VM and rebuilds WindowServer |

## Open

- **Vertical offset:** the titles are drawn 2 px lower on pearOS than in the Mac image. The horizontal layout is identical: "mbapp" covers x 54..98 on both, "File" 120..139. The offset comes from the CA painter (`ca_scene.c`).
- **Ink:** the Mac's light image has its text at alpha 0.6. On screen, the Mac shows it at alpha / 0.6, so full coverage is white. pearOS draws the text at about 228 of 255 where the Mac shows 255.
- **Help menu:** the "Help" title is missing on pearOS. It sits in the ninth sublayer of the dark image.
- **Inactive images, highlight, clicks:**
  - The inactive images are not used yet.
  - The highlight of an open menu is not handled.
  - Clicks on the bar do not reach the application's menu tracking.
- **Light or dark ink:** the threshold is not measured. The Mac's window server uses the average colour under the bar (`Payload::average_color`).
- **Workloop crash:** darwinator workloop delivery fails during AppKit's window animation (SIGILL in `_dispatch_kq_poll`, rax 0x18).
