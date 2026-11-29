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
| `click.c`, `evtap.c` | post a click; log the window and pid a click goes to |
| `mbapp.m` | a plain AppKit program with TextEdit's menus (window animations work on pearOS since darwinator 72a0042) |
| `sync-lab.sh` | copies SkyLight, WindowServer and Metal to the lab VM and rebuilds WindowServer |

## Clicks and the highlight of an open menu

- **A click on the bar.** On the Mac it reaches the application whose bar it is with no window under the pointer: window number 0, target pid = the application (`evtap.c`, a listen-only session tap).
- **Finding the title.** AppKit finds the title with `-[NSMenuBarImpl viewAtCurrentMouseLocation]`, that is `+[NSEvent mouseLocation]`. `SLSGetCurrentCursorLocation` (decompiled) reads two floats, x and y with the origin top left, at the start of the first `GetEventShmem` region (the event scoreboard). On pearOS that region stayed zero, so every click opened the Apple menu.
- **While a menu is open.** AppKit sets the connection property `kSLMenuBarTrackingIsActive` to the display UUID, and clears it when the menu closes (`mbdump.c`).
- **The highlight.** The capsule around the open title is not in AppKit's images. No other window shows it either (`CGWindowList` lists only the menu window at layer 101), so the window server draws it. Measured: from the title's cell − 5 to its end + 4 (File, cell 109..151: 104..155), rows 3..26, radius 12. It adds about +36 of light at the top and +28 at the bottom on every channel.
- **pearOS now.** It does the same:
  - `sls_scoreboard_set_cursor`;
  - "Menubar" takes clicks and hands them over as window-0 events;
  - `sls_menubar_tracking` draws the capsule under the title the pointer is over.

## Result

The test program's bar on pearOS against the Mac:

- titles at the same pixels, row for row and column for column;
- ink equal to the Mac screen (alpha of the image / 0.6, rms 0.15);
- the pear in the logo cell;
- File opens the File menu with the highlight around the title.

## Open

- **Inactive images (done 2026-11-29).** The Mac uses them after `SLSResignActiveAppearanceWhileActive`, MIG 30549 (`__XResignActiveAppearanceWhileActive`, disassembled).
  - Only the foreground connection may ask; any other gets 1010.
  - The window server keeps that connection and shows its inactive images.
  - It forgets the connection when another application comes to the front, or when a status item is clicked (`PKGWindowClearForcedInactiveMenuBarIfNeeded`, called from `PKGRetargetEventForStatusItems`).
  - On several displays the bar of a display without the active menu bar is inactive too (`PKGSetDisplayContainingActiveMenuBar`). pearOS has one display.
- **Light or dark ink (measured 2026-11-29, Mac VM, dark appearance).** The desktop picture was a uniform grey of luma v; the bar was captured with `screencapture` (`gray.sh`).

  | v | ink | bar background |
  |---|---|---|
  | 60..110 | light | v |
  | 120 / 150 / 170 / 190 / 193 | light | 112 / 121 / 129 / 139 / 142 |
  | 195 / 200 / 220 / 240 | dark | 207 / 211 / 224 / 241 |

  - The switch is between 193 and 195. Under light ink the bar darkens a bright picture; under dark ink it lightens it.
  - `sls_menubar.c` uses these tables and interpolates between them.
  - Not measured: the light appearance, and pictures that are not uniform. The average of the area under the bar decides, as `Payload::average_color` does.
- **Highlight look (measured 2026-11-29):** white with an alpha of 0.133 at the top and 0.098 at the bottom over the bar. With Finder's File menu open over a grey picture it adds +19 at row 4 and +14 at row 25 to a bar of 112. Rows 3..26, radius 12, a one-pixel anti-aliased edge, no rim (`cap.sh`).
- **Our own AppKit:** `AppKit/back-wsd` still draws a level-20 bar of its own. It should hand its bar over the same way.
- **Workloop crash:** fixed. The SIGILL in `_dispatch_kq_poll` during the order-in animation came from the darwinator workqueue: with every pool thread busy, events stayed unread. darwinator 72a0042 keeps one parked thread.
