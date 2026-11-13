# Topaz Module Files

## Windows UI rendering

`Topaz.UI` uses Direct2D to draw into a retained DirectComposition virtual
surface for each window. Surface updates preserve pixels outside the damaged
region and are submitted with `IDCompositionDevice.Commit`, without a
swap-chain `Present` wait on the UI thread. Virtual surface resizing avoids
recreating swap-chain buffers or preallocating a monitor-sized render target.

The renderer is intentionally hybrid: native HWND controls retain their input,
accessibility and editing behavior. Controls already captured for composition
continue to use that path; other native controls remain visible through
transparent regions in the composed surface. The GDI redirection surface and
native double buffering are preserved for this interoperability.

Layout remains CPU-side. Interactive resize defers geometry layout until
painting, and scrolling coalesces native positioning and clipping before the
same composition update. Scroll damage is limited to the viewport and moved
native controls. Full `LayoutElements` and `InvalidateElements` calls retain
their explicit layout and full-client repaint semantics. This is not a
replacement of all controls with a compositor-only visual tree.

The Windows regression benchmark covers layout equivalence, interactive resize,
partial damage, scroll/native alignment, DPI changes and multiple windows.
Build and run it from the repository root (adjust the compiler path as needed):

```powershell
fpc -Fumodules -FUbenchmarks\lib -FEbenchmarks\lib -O2 -gl benchmarks\gui-performance.pas
.\benchmarks\lib\gui-performance.exe
```

Keep compiler outputs inside the project. Timings are diagnostic measurements,
not fixed frame-rate guarantees.
