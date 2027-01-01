# VxMarkup

Annotation editing, geometry and image export. Add the VxMarkup product from vx-apple-pkgs to the target that uses it.

Use AnnotationGeometry to map the selection to image coordinates. AnnotationDocument owns edits, undo and redo. Keep the source image unchanged. On macOS, pass the current annotations to AnnotationRenderer for drawing, PNG or PDF export. On iOS, provide a renderer in the host app.

Capture permission, selection of a window or page and the export destination belong to the host. Pass the original display scale to the renderer.
