# <img src="../images/pen-sketch-icon.svg" width="32" alt=""> Pen Sketch (QField plugin)

A QField app plugin for drawing points, lines and polygons with a pen (or a finger) and saving them as features without opening the attribute form.

Author: motohirooya / License: MIT

Tested on iPad and iPhone.

日本語: [README_ja.md](README_ja.md)

## Preparing in QGIS

Before using the plugin in QField, prepare the output layer in QGIS.

1. **Create a field**
   Add a text field `TYPE` to the output layer to store the type.
2. **Set the symbology**
   Layer Styling → choose "Categorized" and set Value to `TYPE`.
   Edit the symbol, value and legend for each type.
3. **Set a Value Map**
   Layer Properties → Attributes Form → field `TYPE` → Widget Type: "Value Map".
   Edit the values and descriptions. **Use the same values as the categories in step 2.**

![Value Map and categories](images/valuemap_en.png)

- Type buttons show the description; the value is written to the feature.
- When the values match the categories, features are drawn with the symbol of their type.
  Choose "Symbol and text" or "Symbol only" for "Type buttons" in the common settings to show those symbols on the buttons.
- A layer whose `TYPE` field (upper or lower case) has a Value Map appears in the layer list with its types, with nothing to set up.
  For a field with another name, or a layer without types, use "3. Layer settings".

## Install

In QField, go to Settings → Plugins → "Install plugin from URL", enter this URL and enable the plugin.

`https://raw.githubusercontent.com/motohirooya/PenSketch/main/dist/pen-sketch.zip`

## Usage

### 1. First-run settings

Press the <img src="../images/pen-sketch-pen.svg" width="24" alt=""> **pen button** on the toolbar to open the settings screen, choose the two settings below and press OK.

- **Use a pen**
  - On: only the pen draws; fingers pan and zoom the map (for tablets with a pen)
  - Off (default): you can draw with a finger too. Draw with one finger and move the map with two fingers. Tap with a finger to place a point (for phones and devices without a pen)
- **Type buttons**: Text only (default) / Symbol and text / Symbol only
  - Symbols are the legend symbols (step 2 of "Preparing in QGIS"). They can be read when the output layer is expanded in QField's legend
  - Symbol and text: the value's name is shown to the right of the symbol. The text is as wide as with "Text only"; the buttons get wider by the symbol
  - Symbol only: narrow buttons. If a type has no symbol, the buttons show symbol and text

You can change both later in "6. Common settings".

### 2. Pen button and band

- <img src="../images/pen-sketch-pen.svg" width="24" alt=""> **Pen button** (toolbar)
  - Tap: turn Pen Sketch on/off. While it is on, a band is shown at the bottom of the screen
  - Long-press: open "6. Common settings"
- **The band**, from left to right
  - **Draw**: draw on the current layer. The icon is the layer's shape (<img src="../images/pen-sketch-point.svg" width="24" alt=""> Point, <img src="../images/pen-sketch-line.svg" width="24" alt=""> Line, <img src="../images/pen-sketch-polygon.svg" width="24" alt=""> Polygon). Press again to turn it off; the band stays
  - <img src="../images/pen-sketch-select.svg" width="24" alt=""> **Select**: see "5. Select". Long-press to choose its target layer
  - <img src="../images/vertex-tuner-icon.svg" width="24" alt=""> **Vertex Tuner**: shown only when Vertex Tuner is installed; opens its panel. The band is hidden while the panel is open (Vertex Tuner v2.21 or later)
  - **Layer name**: the current output layer. Tap to open the list and choose the layer to draw on. While the list is open, tapping the band closes it
  - <img src="../images/pen-sketch-settings.svg" width="24" alt=""> **Layer settings**: see "3. Layer settings"
- The layer list shows markups (QField 4.4 and later; point, line and polygon for each collection) and map layers
  - Map layers are listed when their `TYPE` field has a Value Map. Other layers can be added in "3. Layer settings"
  - The color of markups is picked from the list on the left (10 colors). With no collection, "New collection" creates one named "Pen Sketch"
- When the feature list opens, the band moves out of its way
- Not available in QField's edit mode (the button turns gray and the band is hidden)

### 3. Layer settings

Press <img src="../images/pen-sketch-settings.svg" width="24" alt=""> at the right end of the band to set up each layer. Pressing OK lets you draw on that layer.

- **Layer**: the layer to set up. Layers that are not in the layer list appear here too
- **Type field (Value Map)**: choose a field with a "Value Map" (see "Preparing in QGIS")
  - A `TYPE` field with a Value Map is chosen from the start
  - **Hide (not in the list)**: keep the layer out of the layer list. This is the default for layers without `TYPE`
  - **(No type)**: list the layer and save only the geometry, with no attribute written
- **Drawing** (Line / Polygon): "Freehand" (default) or "Place vertices", remembered separately for lines and polygons
- Settings are remembered per project
- The plugin does not change layer visibility. To see what you drew on a hidden layer, turn it on in the legend

### 4. Drawing

- When a type field is chosen, type buttons appear on the left of the map. The chosen type is written to the feature
- <img src="../images/pen-sketch-point.svg" width="24" alt=""> **Point**: placed where the pen first touches (only one point even if the pen moves a little)
- <img src="../images/pen-sketch-line.svg" width="24" alt=""> **Line**: saved the moment you lift the pen. The next line you draw becomes a new feature
- <img src="../images/pen-sketch-polygon.svg" width="24" alt=""> **Polygon**: saved the moment you lift the pen, closing the shape from end to start. A self-intersecting shape is not saved and an error is shown
- **Place vertices** (Drawing setting): each pen tap places a vertex (with "Use a pen" off, a finger tap too; a finger drag moves the map)
  - Once a vertex is placed, the buttons on the band become <img src="../images/pen-sketch-confirm.svg" width="24" alt=""> **Confirm**, <img src="../images/pen-sketch-undo.svg" width="24" alt=""> **Undo** and <img src="../images/pen-sketch-discard.svg" width="24" alt=""> **Discard**. You cannot change the layer while drawing
  - Confirm needs 2 points for a line and 3 for a polygon (gray until then). If the shape cannot be saved (e.g. self-intersection), the vertices are kept
  - Vertices stay when you move the map. They are discarded if QField switches to edit mode
- The attribute form does not open. Other attributes are not entered, so required fields must be satisfied by default values

### 5. Select

- Selects the features that touch the area you draw around. Edit or delete them with QField's own tools
- A light touch with the pen clears the selection and closes the list
- The target is the layer shown on the band. Long-press the Select button to fix it to another layer

### 6. Common settings

Long-press the pen button on the toolbar to open them. They are remembered on this device.

- **Use a pen**, **Type buttons**: same as "1. First-run settings"
- **Reset input method**: go back to the first-run settings screen
- **Debug log**: show the activity log (useful when reporting a problem)

The UI is shown in Japanese when QField's language is Japanese, otherwise in English.

## History

- 2026-12-27 v1.52 fixed QField's scale bar and compass staying raised after reinstalling the plugin with the band shown
- 2026-12-26 v1.51 the band sits at the very bottom and QField's scale bar moves above it, as in QField's edit mode
- 2026-12-26 v1.50 QField's compass button, shown when the map is rotated, moves above the band instead of overlapping it
- 2026-12-26 v1.49 Vertex Tuner button on the band (#34); tapping the band again closes the layer list
- 2026-12-26 v1.48 a band at the bottom shows the current layer and holds layer switching, drawing, selecting and settings; one toolbar button (#34)
- 2026-12-25 v1.47 no longer draws on the map through QField's feature list panel, including "Process selected features" (#33)
- 2026-12-23 v1.46 common setting "Type buttons": text only, symbol and text, or symbol only
- 2026-12-18 v1.45 code cleanup (no change in behavior)
- 2026-12-18 v1.44 turning a tool on closes an open Vertex Tuner panel (Vertex Tuner v2.15 or later)
- 2026-12-17 v1.43 with a tool on, the pen could not press items in the settings dialogs and drew on the map behind them; fixed
- 2026-12-17 v1.42 lasso select works on markups; fixed a QField crash when drawing a markup after Vertex Tuner
- 2026-12-16 v1.41 code cleanup (no change in behavior)
- 2026-12-16 v1.40 QField 4.4 markups (per collection) can be the output, with the color picked from the list on the left
- 2026-12-14 v1.35 further reduced the hitch after lifting the pen during a flick (#12)
- 2026-12-14 v1.34 less of a hitch when the pen lifts off during a flick (#12)
- 2026-12-14 v1.33 smoother momentum scrolling after a pen flick (#12)
- 2026-12-14 v1.32 fixed momentum scrolling after a pen flick not moving (#12)
- 2026-12-14 v1.31 flicking the type list with the pen keeps scrolling with momentum, like a finger (#12)
- 2026-12-13 v1.30 the type button list can be scrolled with the pen (#12)
- 2026-12-12 v1.29 the debug log starts with the OS, QField version and screen size (#26)
- 2026-12-12 v1.28 the type button list stays clear of the iPhone notch in landscape (#12)
- 2026-12-12 v1.27 log messages are in English
- 2026-12-12 v1.26 opening the Vertex Tuner panel turns the Pen Sketch tool off (so Vertex Tuner's Move works with the pen)
- 2026-12-12 v1.25 while a tool is on, other plugins' toolbar buttons (e.g. Vertex Tuner) can be pressed with the pen
- 2026-12-11 v1.24 "Place vertices" drawing for Line / Polygon, with Confirm / Undo / Discard buttons while drawing (#19)
- 2026-12-11 v1.23 In QField's edit mode, the tool buttons turn gray and the active tool is turned off; pressing one shows "Not available in edit mode" (#16)
- 2026-12-10 v1.22 When QField is in edit mode, show a message and do not add or select features
- 2026-12-10 v1.21 Close the feature list that QField opens on a pen tap (placing a point, or a tap with Line / Polygon) (v1.17–v1.20 were debug attempts)
- 2026-12-10 v1.16 The plugin's buttons (menu and tools) can be tapped and long-pressed with the pen, also while a tool is on (v1.12–v1.15 were debug attempts)
- 2026-12-10 v1.11 The first-run screen shows the same settings as the common settings
- 2026-12-10 v1.10 The menu button shows the closed icon (▼) until the first-run setting is done
- 2026-12-10 v1.9 Expanding the tool buttons with the menu button turns off the active tool (#15)
- 2026-12-09 v1.8 Only the menu button is shown until the first-run setting is done
- 2026-12-09 v1.7 Input method changed to a "Use a pen" checkbox (off by default) (#14)
- 2026-12-09 v1.6 Line icon changed to a curve (#13)
- 2026-12-09 v1.5 Release. Option to show symbols on type buttons (#6); settings description no longer cut off
- 2026-12-09 v1.4 Symbols on/off in common settings; symbol-only narrow buttons when every type has a symbol (debug)
- 2026-12-09 v1.3 Symbols on type buttons, read from the legend (debug)
- 2026-12-09 v1.2 Debug log button only in common settings
- 2026-12-09 v1.1 Select: fixed not being able to select again after clearing; a light pen touch clears the selection
- 2026-12-09 v1.0 Normal release (detailed investigation logs removed; the debug log screen stays in common settings)
- 2026-12-09 v0.20 On phones, the tool buttons close automatically when a tool is turned on (debug)
- 2026-12-09 v0.19 Fixed the plugin manager description disappearing (one sentence in English and Japanese) (debug)
- 2026-12-09 v0.18 Language changes apply immediately; plugin manager description in English + Japanese (debug)
- 2026-12-09 v0.17 English UI (shown when QField's language is not Japanese) (debug)
- 2026-12-09 v0.16 Larger menu button icon (debug)
- 2026-12-09 v0.15 Fixed not being able to place a point with a finger; removed automatic input detection (debug)
- 2026-12-08 v0.14 Fixed not being able to place a point with a finger; larger menu button icon (debug)
- 2026-12-08 v0.13 Fixed pen lines being cut short; first-run settings screen; menu marker moved to the bottom centre (debug)
- 2026-12-08 v0.12 Fixed the pen no longer drawing; dedicated menu button icon (debug)
- 2026-12-08 v0.11 Collapsible menu button and common settings (input method: auto / pen only / finger too) (debug)
- 2026-12-08 v0.10 Compact type buttons (about 2/3 width; long text is cut at the end) (debug)
- 2026-12-08 v0.9 Visible layers listed first; TYPE field (Value Map) set automatically (debug)
- 2026-12-08 v0.8 Pressing OK in the settings turns the tool on (debug)
- 2026-12-08 v0.7 Removed switching layer visibility (debug)
- 2026-12-08 v0.6 Tried listing layers inside collapsed hidden groups (debug)
- 2026-12-08 v0.5 OK turns the tool on; settings remembered per project; hidden layers selectable (debug)
- 2026-12-08 v0.4 Select fixes (stale selection, 0 results with a self-intersecting lasso, a light touch emptying the list) (debug)
- 2026-12-08 v0.3 Polygon mode (self-intersection is an error) (debug)
- 2026-12-08 v0.2 Select mode (debug)
- 2026-12-07 v0.1 First version (with debug log)

## License

MIT License (see LICENSE at the repository root)
