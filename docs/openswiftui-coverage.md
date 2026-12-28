# OpenSwiftUI: coverage against Apple's SwiftUI (2026-12-25)

Imported as a source snapshot into `pearOS-bsd/SwiftUI` under `upstream/SwiftUI` (module names `SwiftUI`, product
`SwiftUICore`, ABI module name `SwiftUI`). Origin: OpenSwiftUI `93700d80` (2026-12-25). Origins, licences and renames:
`SwiftUI/upstream/PROVENANCE.md`.

## Summary

| what | coverage |
|---|---|
| Apple's declared public API, by name | **53.8 %** (5,289 of 9,824) |
| the same, by whole signature | **52.5 %** |
| exported symbol names of the system SwiftUI + SwiftUICore | **54.0 %** (35,366 of 65,524) |
| SwiftUI symbols imported by 14 Mac applications (distinct) | **63.7 %** (2,211 of 3,473); no application complete |
| sample programs using no missing name | **69 %** (56 of 81) |
| written function bodies that are not stubs | **93 %** |
| runs without Apple's AttributeGraph and RenderBox | **no**: the probe crashes creating its first graph attribute |

The big holes are whole views: `List`, `ScrollView`, navigation, `TabView`, `Table`, `Form`, grids, and the material
(glass) API.

## Method and limits

| measure | how | what it does not show |
|---|---|---|
| declared API | `SwiftUI/tools/interface-coverage.py`: public declarations of Apple's `SwiftUI` + `SwiftUICore` `.swiftinterface` (arm64e macOS, SDK 26.5 of the Command Line Tools on the macOS 26.7.2 VM) also declared by the interfaces our build emits. Unavailable-on-macOS and `_` names are left out. Matched by owner, name and labels ("name"), or by the whole declaration ("signature"). | behaviour; a stub counts. Line-based parser of compiler output (self-comparison gives 100 %). |
| exported names | external symbols of our `SwiftUI` and `SwiftUIKernel` objects (debug, x86_64) against `dyld_info -exports` of the 26.7.2 system SwiftUI + SwiftUICore | a lower bound of source compatibility, not proof of ABI compatibility (layouts not checked) |
| application imports | `nm -um` of the Mac's own applications, symbols bound to SwiftUI / SwiftUICore, looked up in ours | only direct imports; a present name can be a stub |
| sample applications | type names and View / Scene modifiers used by 81 programs of `reef-src/tests/swiftui` and `SwiftUI/tests`, looked up among the declarations in our sources (text match) | names only |
| stubs | `SwiftUI/tools/stub-count.py`: every function body classified as real, trap (unimplemented / fatalError), warning, empty, constant return | text heuristic; a "real" body can be partial, an empty one correct |

The build is made without Apple private frameworks (`RENDERBOX=0`, `LINK_*=0`), so code under
`SWIFTUI_LINK_COREUI` (for example named colours) is not compiled and counts as missing.

## Declared API

| kind (public, not underscored) | Apple | by name | % | by signature | % |
|---|---|---|---|---|---|
| methods | 2573 | 1240 | 48.2 | 1209 | 47.0 |
| properties | 2049 | 1246 | 60.8 | 1238 | 60.4 |
| initialisers | 1566 | 692 | 44.2 | 614 | 39.2 |
| conformances | 1506 | 898 | 59.6 | 898 | 59.6 |
| types | 965 | 511 | 53.0 | 511 | 53.0 |
| other (typealiases, ...) | 814 | 464 | 57.0 | 452 | 55.5 |
| enum cases | 274 | 198 | 72.3 | 198 | 72.3 |
| subscripts | 77 | 40 | 51.9 | 38 | 49.4 |
| **all** | **9824** | **5289** | **53.8** | **5158** | **52.5** |

Underscored public API (what the compiler and result builders also use): 1717 of 2712 (63.3 %).

## Exported names and what the Mac's applications import

Of the 65,524 names exported by the system SwiftUI + SwiftUICore (26.7.2), our objects define 35,366 (54.0 %); of the
63,242 Swift symbols under `$s7SwiftUI`, 34,065 (53.9 %). The evaluation of 2026-12-15, with the former module name and a
dynamic build with Apple's frameworks linked, gave 37 %.

SwiftUI symbols imported by the Mac's applications (x86_64) and defined by ours:

| application | imported | defined | % |
|---|---|---|---|
| Clock | 94 | 91 | 96.8 |
| Preview | 362 | 327 | 90.3 |
| Finder | 219 | 192 | 87.7 |
| Notes | 350 | 306 | 87.4 |
| Spotlight | 422 | 362 | 85.8 |
| NotificationCenter | 935 | 797 | 85.2 |
| ControlCenter | 1495 | 1231 | 82.3 |
| Font Book | 1204 | 969 | 80.5 |
| Reminders | 124 | 97 | 78.2 |
| System Settings | 595 | 461 | 77.5 |
| Calculator | 955 | 729 | 76.3 |
| Weather | 1844 | 1352 | 73.3 |
| Passwords | 135 | 98 | 72.6 |
| Dock | 227 | 14 | 6.2 |
| **all of the above (distinct)** | **3473** | **2211** | **63.7** |

The Dock's imports are almost all the material (glass) API (`SwiftUI.Material` and its providers), which is missing.
No application has all its imports, so none of them would load against this build.

## What the sample programs use

84 source files, 81 programs. 88 of 115 public types they use are declared, 92 of 108 View / Scene modifiers.
56 of 81 programs use no missing name (this does not mean they run).

* Missing types: `List`, `ScrollView`, `ScrollViewReader`, `NavigationStack`, `NavigationSplitView`,
  `NavigationSplitViewVisibility`, `NavigationLink`, `NavigationPath`, `TabView`, `Table`, `TableColumn`, `Form`, `Grid`,
  `GridRow`, `GridItem`, `LazyVGrid`, `LazyHGrid`, `LazyVStack`, `OutlineGroup`, `DisclosureGroup`, `TextEditor`,
  `SecureField`, `DatePicker`, `ColorPicker`, `Alert`, `CommandMenu`, `Settings`.
* Missing modifiers: `alert`, `confirmationDialog`, `navigationTitle`, `navigationSubtitle`, `navigationDestination`,
  `navigationSplitViewColumnWidth`, `tabItem`, `listStyle`, `formStyle`, `gridCellAnchor`, `gridCellColumns`,
  `gridCellUnsizedAxes`, `gridColumnAlignment`, `scrollIndicators`, `anchorPreference`, `overlayPreferenceValue`.

## Stubs

| package | function bodies | real | trap | warning | empty | constant | real % |
|---|---|---|---|---|---|---|---|
| SwiftUI (all modules) | 18,839 | 17,523 | 187 | 38 | 205 | 886 | 93.0 |
| OpenAttributeGraph | 795 | 723 | 0 | 0 | 28 | 44 | 90.9 |
| Compute | 940 | 913 | 0 | 0 | 14 | 13 | 97.1 |
| OpenRenderBox | 904 | 610 | 93 | 0 | 170 | 31 | 67.5 |
| OpenCombine | 1,799 | 1,621 | 7 | 0 | 37 | 134 | 90.1 |
| OpenObservation | 151 | 135 | 0 | 0 | 6 | 10 | 89.4 |
| OpenCoreGraphics | 170 | 161 | 0 | 0 | 3 | 6 | 94.7 |

The share of real bodies is of what is written, not of what SwiftUI needs: missing views have no body to count.

## Companion packages

| package | stands in for | measured completeness | licence |
|---|---|---|---|
| OpenAttributeGraph | AttributeGraph | defines 127 of Apple's 195 `AG*` exports (65 %), but the value functions are `// TODO` (`GetValue` returns null, `SetValue` false, `UpdateValue` empty): **its own backend cannot run a view graph** | MIT |
| Compute | AttributeGraph | defines 178 of 195 (91 %), real graph engine | MIT |
| OpenRenderBox | RenderBox | 16 of 25 ObjC classes, 168 of 277 C names mentioned in sources; 33 % of bodies are stubs or empty; the probe got no image with it (0 of 5 scenes, 2026-12-15) | MIT |
| OpenCombine | Combine | 92.0 % of public declarations by name, 76.3 % by signature | MIT |
| OpenObservation | Observation | 61.3 % of the 31 public declarations (only needed where the OS has no Observation) | MIT |
| OpenCoreGraphics | CoreGraphics / QuartzCore types | not measured (small shim; on macOS and pearOS the real frameworks are used) | MIT |
| InterfaceCoverage | (measuring tool) | not imported; same method as our script, needs SwiftSyntax | |

**Use Compute** as the AttributeGraph backend on pearOS (`SWIFTUI_OPENATTRIBUTESHIMS_COMPUTE=1`), or Apple's
AttributeGraph where it is present.

## Licences

All imported code is MIT, Apache-2.0 with the Swift Runtime Library Exception (Swift runtime headers) or APSL-2.0
(headers from Apple open source), all allowed by the project rules. Not imported:

* `DarwinPrivateFrameworks`: MIT label over Apple's private frameworks (interfaces, xcframeworks). Never take it.
* Two headers that are class dumps of Apple binaries (header text mentions classdump-dyld, GPLv3).
* Upstream `Example/` (interface files derived from Apple's, fonts) and `Compute/CompatibilityTesting` (Apple headers).

## What really draws and runs

Verified on the Mac VM (macOS 26.7.2 x86_64, Swift 6.3.3, Command Line Tools) after the import and rename:

* `swift build --product SwiftUI` compiles `SwiftUICore` and `SwiftUI` and emits both interfaces. The test-support
  target pulled into the same build fails there with `no such module 'Testing'` (the Command Line Tools have none).
* The probe (`tests/probe`) builds and links against our SwiftUI, then **crashes** (`EXC_BAD_ACCESS`) in
  `ImageRenderer` -> `ViewGraph.init` -> `GraphHost.Data.init` -> `Attribute.init`: the default OpenAttributeGraph
  backend has no graph. No scene was drawn.
* Apple's SwiftUICore is loaded in the same process (through AppKit), and the Objective-C runtime reports duplicate
  classes: our classes now have Apple's mangled names. On pearOS the two must never be in one process.
* The probe against Apple's SwiftUI hangs on this VM in `MTLCreateSystemDefaultDevice`, so no pixel comparison was made.

Linux (CI, `swift:6.3`): `SwiftUIKernel` and `SwiftUI` build.

Not verified: the Compute backend after the import (the macOS CI runners stayed queued for hours), any build on arm64,
any run on pearOS / FreeBSD, the upstream test suites.

Earlier result with the unrenamed upstream (2026-12-15, `SwiftUI/docs/EVALUATION-2026-12-15.md`): with Compute or Apple's
AttributeGraph and **Apple's** RenderBox, 5 of 5 probe scenes matched Apple's pixel for pixel; with Compute and
OpenRenderBox no image was produced. So nothing draws today without Apple's RenderBox.

## Changes the rename forced

* The core module is `SwiftUIKernel` internally (`-module-alias`): Apple's AppKit imports a module `SwiftUICore`.
* Bridges to Apple's SwiftUI (Bridge and Extension targets, Xcode preview hooks) removed.
* Mangled names written by hand in C and Swift changed their length prefix (`11` -> `7`).

## Where the Compute work stopped (2026-12-25, paused)

Goal: the probe running with the Compute backend, then a window with Text / Button / List-like content on the Mac VM,
then on FreeBSD under darwinator, compared with Apple's SwiftUI (screenshots).

* Tried: `SWIFTUI_OPENATTRIBUTESHIMS_COMPUTE=1 swift build --package-path tests/probe/ours -j 3` (debug, macOS VM,
  SwiftUI `a431aa1`). Stopped on request at step 417 of 487 (compiling `SwiftUIKernel`) with no compile error up to
  there. It was not linked or run: whether Compute fixes the crash at the first attribute is still unknown.
* Nothing changed in `pearOS-bsd/SwiftUI`; no screenshot; no FreeBSD run. Build folders on the Mac VM were deleted.
* Next: repeat the build (needs network for swift-algorithms, Semaphore, swift-sexp), run `Probe`, then write the
  window program (`List` is missing, so use a `VStack` of rows).
* Open risk: on macOS, AppKit loads Apple's SwiftUICore next to ours (duplicate Objective-C class names).

## Apple reference on the existing dv26 image (2026-12-25)

Built the unmodified `SwiftUI/tests/probe` reference on macOS 26.7.2 x86_64 with `swiftc -O` and ran that same
Mach-O on a private VM booted from the existing `dv26.iso` with `cache7.img`, using the image's `wsbsd-gl` mode.
The probe loaded Apple's SwiftUI, SwiftUICore, AttributeGraph and RenderBox in both environments.
`SwiftUI/tools/probe-diff.py` found identical layout traces and image dimensions for all five scenes and an exact
match across all 15,240 pixels. This is the reference for the Compute probe on that image.

A separate `NSHostingView` smoke window built against Apple's SwiftUI showed its text, button, colour bar and
three rows on dv26. A VNC click on the button reached its action. The VM used the image's test-session autologin
after the GL desktop service had started.

## Update 2026-12-28: containers (SwiftUI branch `feat/swiftui-nav`)

`Grid`, `GridRow`, `GridItem`, `LazyVGrid`, `LazyHGrid`, `PinnedScrollableViews`, `NavigationStack`, `NavigationPath`,
`NavigationLink`, `navigationDestination(for:)`, `navigationTitle`, `NavigationSplitView`, `TabView`, `tabItem`,
`Table`, `TableColumn` now exist (partial: see "Containers" in the SwiftUI README).  With the Compute backend they run
on the macOS VM and lay out like Apple's.  The percentages above were not measured again.  The Reef SwiftUI sources
declare these types with unimplemented bodies only, so nothing was taken from them.

## Compute backend running (2026-12-28, `SwiftUI` branch `feat/swiftui-compute`)

The build with `SWIFTUI_OPENATTRIBUTESHIMS_COMPUTE=1` runs.  No crash in the graph.  This replaces the "crashes creating
its first graph attribute" line of the summary for this backend.

| check | macOS 26.7.2 VM | pearOS (dv26.iso + cache7.img, darwinator, GL path) |
|---|---|---|
| probe: layout traces of 5 scenes | identical to Apple's | identical to Apple's |
| probe: view sizes of 5 scenes (also the state change 28x18 to 64x24) | identical | identical |
| probe: images (`ImageRenderer.cgImage`) | none: OpenRenderBox draws nothing | none, same reason |
| `tests/window`: `NSHostingView` with `Text`, `Button`, three rows | draws; click reaches the action and the text updates | draws; VNC click reaches the action and the text updates |

Differences seen in the window against Apple's SwiftUI on macOS: the text is pure black (Apple draws label colour, black
at 85 %), and the button is 1 pt taller, so what follows it sits 1 pt lower.

Two things were needed:

* A program built against our SwiftUI on a Mac also loads the interface of Apple's `SwiftUICore` (AppKit imports it).
  Bodies with equal mangled names are then taken from it and the compiler aborts (`DESERIALIZATION FAILURE ...
  SILFunction type mismatch`).  The test packages turn the mandatory SIL linker off.  That is not enough for functions
  that are inlinable in Apple's interface (`ProposedViewSize(CGSize)`, string interpolation in `Text("...")`): the test
  sources avoid them.  This is a limit of source builds on a Mac; binaries built against Apple's SwiftUI are not
  affected.  A real fix is still open (for example a stripped `SwiftUICore` interface for such builds).
* The button label was empty: the content style asked for the key colour, whose replacement while drawing is not in
  OpenRenderBox.  The text now gets the colour itself.

Not verified: images, any control other than a push button, arm64, the CI run of the new job.

