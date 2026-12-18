# PureDarwin airjitd (to look at later)

Found by the owner, 2026-12-18. Not read in detail yet: only two web pages were read, nothing was cloned or run.

## What it is

`airjitd` is the shader daemon of PureDarwin. From their credits page: "airjitd is our shader daemon. It compiles the GPU code Metal programs ship in Apple's shader format, AIR, so it runs on the GPU through Vulkan, or on the CPU when there's no Vulkan."

- The news page of December 2026 says it translates Metal to Vulkan, and that IOSurface and OpenGL write the results back so that layers drawn on the GPU show up where the compositor expects them. That write-back is what got the Steam sign-in window drawing.
- The Metal frontend is Darling's. Indium's Vulkan backend is replaced by their `indium-pd`, which puts the interface over `airjitd`. Metal support is "in progress".
- They say it is clean-room work, from the observed behaviour of Apple's software.

## Sources

- https://puredarwin.org/news/PureDarwin-2026-12-A-Fresh-Start.html
- https://puredarwin.org/handbook/credits.html
- Main repository, linked from the credits page: https://github.com/PureDarwin/PureDarwin. Not confirmed that `airjitd` is there; neither page gives its own URL.

## Licence

Not stated for their own code. The credits page says its files carry their notice and one includes Yann Collet's xxHash under its BSD licence. Until the licence is read, copy nothing from it (RULES 2): read for ideas only.

## Why it matters to us

It does what our own parts do: `Metal` (the Metal API over Vulkan), `metal2vulkan` (AIR to SPIR-V, GPL, kept as a separate fork), `pear-msl` (shaders from source). To compare, later: how far their AIR translation goes, the IOSurface and OpenGL write-back to the compositor, the CPU fallback, and the licence.

## Open questions

- Where is the source, and under which licence?
- Which AIR instructions and Metal features does it cover?
- Does the compositor write-back differ from our `CAContext` and `CALayerHost` path?

Planned after all applications run on pearOS (owner's order, 2026-12-18).
