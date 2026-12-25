# SwiftUI and Swift runtime: projects looked at

Looked at on 2026-12-25 (repository pages and READMEs only, nothing built or run).

| project | licence | what it is | for pearOS |
|---|---|---|---|
| [OpenSwiftUIProject/OpenSwiftUI](https://github.com/OpenSwiftUIProject/OpenSwiftUI) | see the coverage report | rewrite of SwiftUI, incomplete | being measured and imported into `SwiftUI`: `openswiftui-coverage.md` |
| [OpenSwiftUIProject/Silica](https://github.com/OpenSwiftUIProject/Silica) | MIT | CoreGraphics-like drawing API in Swift over Cairo and other backends (fork of PureSwift/Silica) | not now: Mac programs need the C interface of CoreGraphics; we have our own start and Reef's |
| [OpenSwiftUIProject/swift-runtime-headers](https://github.com/OpenSwiftUIProject/swift-runtime-headers) | MIT | mirror of runtime headers of swiftlang/swift | nothing new; the runtime build takes the full source |
| [OpenSwiftUIProject/OpenFoundation](https://github.com/OpenSwiftUIProject/OpenFoundation) | Apache-2.0 | a few CF-like macro headers, deprecated by its authors; not a Foundation | no |

What pearOS has today:

* Swift runtime: repository `swift-runtime`, being built from Apple's open source (2026-12-25). Reef's package also ships Swift libraries
  (`reef-frameworks`).
* SwiftUI: no own implementation yet; desktop and apps use Apple's from the Mac. Reef's binaries are an alternative under study
  (docs `development/REEF-FRAMEWORKS.md`).

## Other repositories of OpenSwiftUIProject worth a look (from their descriptions only, 2026-12-25)

| repository | licence | why |
|---|---|---|
| OpenAttributeGraph, Compute | MIT | reimplementations of AttributeGraph, the private engine SwiftUI stands on |
| OpenRenderBox | MIT | RenderBox replacement |
| OpenCombine | MIT | Combine framework (not SwiftUI only: apps import it) |
| OpenObservation | MIT | Observation |
| OpenCoreGraphics | MIT | CoreGraphics names for other platforms |
| IPR | MIT | C++ layer-tree renderer in the style of Core Animation |
| MaterialViewer | MIT | inspects CoreMaterial recipes: may help Liquid Glass |
| InterfaceCoverage | none stated | their SwiftUI coverage reports |
