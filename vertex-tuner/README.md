# <img src="../images/vertex-tuner-icon.svg" width="32" alt=""> Vertex Tuner (QField plugin)

A QField app plugin that tunes the vertices of the selected lines / polygons. It has four modes.

- Insert: a Bezier curve through every original vertex. Unlike the standard smoothing, the vertices stay where they are; points on the curve are added between them.
- Thin: removes vertices while keeping the shape.
- Transform: move, scale and rotate the selected features together.
- Edit: move, add and delete vertices (with snapping).

Author: motohirooya / License: MIT

Tested on iPad.

日本語: [README_ja.md](README_ja.md)

## Preparing in QGIS

Nothing special. Make the line / polygon layer (Multi, Z and M are fine) editable in QField.

## Installation

In QField, open Settings → Plugins → "Install plugin from URL", enter the URL below and enable the plugin.

`https://raw.githubusercontent.com/motohirooya/PenSketch/main/dist/vertex-tuner.zip`

## Usage

1. **Select features**
   Select features (multi-selection; features of one layer only).
2. **Press the button**
   Press the Vertex Tuner button (<img src="../images/vertex-tuner-icon.svg" width="24" alt="">) on the toolbar. A settings panel appears at the bottom and the curve is previewed on the map (resulting line and vertices in blue; while the panel is open, the original line turns translucent gray). You can move the map while the panel is open. Press the button again to close it.
3. **Choose a mode and run**
   Choose the "Insert", "Thin", "Transform" or "Edit" tab at the top of the panel.

   Insert (Bezier curve through the vertices):
   - Roundness: 0% = keep the original polyline, 100% = standard, 200% = bold (default 150%; too high makes it wavy)
   - Min gap: added points are kept at least this far apart on screen (0-40 px). 0 = off. Original vertices are never removed
   - Divisions: how many pieces between two vertices (2-32)

   Thin (only removes vertices; no curve):
   - Thin: removes vertices within this distance (0-20 px on screen, in 0.2 px steps up to 1 px) of the line. The ends are kept. 0 shows the original shape and vertices as they are (to check the source). Useful for hand-drawn lines with many vertices

   Transform (scale and rotate):
   - Drag a selected feature (near a line or point, inside a polygon) to move them all; elsewhere the map pans as usual
   - Scale: 10-300%. Rotate: -180 to 180 degrees (clockwise is +)
   - The base point is the centroid of all selected features (red cross): the area centroid if there are polygons, otherwise the length centroid of the lines, otherwise the mean of the points
   - Scaling and rotation use the centroid after the move
   - The panel always opens with no move, 100% and 0 degrees
   - Works for points too

   Edit (move, add and delete vertices):
   - Choose "Move", "Add" or "Delete". Move: drag a vertex. Add: tap or drag a segment midpoint (hollow square). Delete: tap a vertex (red). Lines keep at least 2 points and polygons at least 3
   - Touching away from the vertices moves the map
   - Vertices at the same spot (polygon start/end, corners shared by selected features) move together; adding to or deleting from a shared edge applies to both features
   - Snap: Off / Visible layers / Same layer. While dragging, the vertex snaps to a vertex within 15 px on screen, otherwise to an edge (an orange circle shows it). "Same layer" includes features that are not selected
   - "Run" saves only the features whose shape changed
   - When you switch tabs after changing a value, editing or transforming, that shape is kept as a provisional result and the next tab starts from it. Switching without touching anything keeps nothing. After that, every tab starts from "no change" (roundness 0%, thin 0 px, 100% / 0 degrees). Nothing is saved until Run
   - "↶ Undo" works in every tab and steps back one operation at a time (slider, move, vertex edit). If the operation was made in another tab, it switches to that tab. Repeated −/+ taps count as one
   - Opening the panel turns off the Pen Sketch tool (so it does not take the vertex edits)
   - For points only Edit > Move is available (the rest is grayed out)

   Thinning first and then inserting gives a smooth curve through fewer vertices. The preview follows the slider. Press "Run" to rewrite and save the selected features.
4. **Log**
   Long-press the toolbar button. Useful for bug reports.

It cannot be used while QField is in edit mode (the button is grayed out and an open panel closes).

Note: running it twice on the same feature treats the added points as vertices, so the point count grows. QField's undo reverts the change.

Markups (QField 4.4): markups can be selected and tuned like features. QField's undo does not revert them.

## History

- 2026-12-28 v2.26 the Log button is gone from the panel (long-press the toolbar button to open the log)
- 2026-12-28 v2.25 tab order is now Insert, Thin, Transform, Edit
- 2026-12-26 v2.24 "↶ Undo" works in every tab (Reset in Transform is gone)
- 2026-12-26 v2.23 after a provisional change, Insert and Thin start from "no change" (roundness 0%, thin 0 px)
- 2026-12-26 v2.22 switching tabs keeps the changes made in the tab as the base for the next tab (saved only on Run)
- 2026-12-26 v2.21 tells Pen Sketch when the panel opens and closes (Pen Sketch v1.49 or later hides its band meanwhile)
- 2026-12-25 v2.20 Transform: drag the selected features to move them together
- 2026-12-25 v2.19 Edit: pressing on QField's feature list panel no longer grabs a vertex hidden under it
- 2026-12-25 v2.18 new Transform tab (scale and rotate the selected features together around their overall centroid)
- 2026-12-18 v2.17 code cleanup (no change in behavior)
- 2026-12-18 v2.16 the button is grayed out in QField edit mode; entering edit mode closes the panel
- 2026-12-18 v2.15 turning on a Pen Sketch tool closes the panel
- 2026-12-17 v2.14 no stale selection of the old shape after rewriting a markup
- 2026-12-17 v2.13 thinning width in 0.2 px steps up to 1 px
- 2026-12-17 v2.12.2 fixed the thinning width and minimum gap when the layer CRS differs from the project CRS
- 2026-12-16 v2.12.1 markups stay in place in projects with a projected CRS
- 2026-12-16 v2.12 code cleanup (no change in behavior)
- 2026-12-16 v2.11 markups (QField 4.4) can be tuned too
- 2026-12-14 v2.9.5 "Copy all" in the log no longer leaves the text selected
- 2026-12-12 v2.9.4 the log starts with the OS, QField version and screen size (#26)
- 2026-12-12 v2.9.3 fixed the preview and vertex dragging being off when the map is rotated (#25)
- 2026-12-12 v2.9.2 log messages are in English
- 2026-12-12 v2.9.1 points can be moved (Edit > Move only)
- 2026-12-12 v2.9 Move mode becomes Edit: add and delete vertices, snapping (Off / Visible layers / Same layer); the mode switch is now tabs
- 2026-12-12 v2.8 Move mode (drag vertices); opening the panel turns off the Pen Sketch tool; Divisions is a slider
- 2026-12-12 v2.7 fixed the selection color sometimes staying gray
- 2026-12-12 v2.6 "Min gap" option for Insert
- 2026-12-12 v2.5 same panel size in both modes
- 2026-12-12 v2.4 faster preview
- 2026-12-12 v2.3 panel buttons work with a pen
- 2026-12-12 v2.2 lighter preview
- 2026-12-11 v2.1 new icon (sharp line with vertices over a smooth curve)
- 2026-12-11 v2.0 renamed to Vertex Tuner; translucent gray selection during preview; smaller vertex dots
- 2026-12-11 v1.9 preview in blue (to stand out from QField's selection color)
- 2026-12-11 v1.8 preview dots show the resulting vertices in both modes
- 2026-12-11 v1.7 thinning width 0 is back (to view the original shape)
- 2026-12-11 v1.6 separate Insert and Thin modes
- 2026-12-11 v1.5 vertex thinning before curving
- 2026-12-11 v1.4 preview curve in magenta
- 2026-12-11 v1.3 easier roundness slider (responds anywhere on the bar, −/+ buttons)
- 2026-12-11 v1.2 settings moved to a bottom panel with a live preview on the map
- 2026-12-11 v1.1 replaced tension with roundness (0-200%) for bolder curves
- 2026-12-11 v1.0 first release (based on the v0.1 debug build)

## License

MIT License ([LICENSE](../LICENSE))
