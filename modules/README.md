# Topaz Module Files

GUI elements support `InvalidateArea(x, y, width, height)` for repainting a
positive-sized area in element-local coordinates. During a paint callback,
`Canvas.IntersectsDirty(x, y, width, height)` tests the original element-local
dirty rectangle; coordinates are not adjusted for canvas transforms. On an
off-screen graphic canvas it returns true.
