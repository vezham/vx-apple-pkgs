# VxCanvas

Boards, cards, strokes and Mac export views. Add the VxCanvas product from vx-apple-pkgs to the target that uses it.

CanvasBoard stores a stable ID, name and CanvasCard values. Cards hold note text, links, drawings or references to externally managed images. Save the Codable board in the host's document format. CanvasPoint coordinates belong to the board.

On macOS, CanvasGrid, CanvasDoodle and CanvasExportCanvas render the board. Supply an image resolver limited to the document's attachments. The editor owns selection, gestures, asset management and file destinations.
