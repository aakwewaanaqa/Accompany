# Accompany

A macOS editor for drawing **vector paths in 3D space**. You draw multi-point Bézier paths in a 3D scene, frame them with a camera, and export what the camera sees as clean 2D SVG.

> **Status:** work in progress. You can already draw, edit, save, preview through a camera and export SVG; path welding and finer handle controls are next.

## Drawing workflow

1. **Place points** with `a`: each point lands under the cursor and continues the selected path.
2. **Curve it** by selecting a point and pressing `h` to grow a smooth pair of handles, then refine with `c` (make collinear) and `e` (equal length).
3. **Shape it** with `g` to move points or handles, locking to an axis or plane when needed; `f` turns the view to face the selection's plane so further edits stay in it.
4. **Frame it** by adding a camera from the current view and pressing `v` to look through it.
5. **Export** with `⇧⌘E` to get an SVG of exactly what the camera frame shows.

## Highlights

- **Custom 3D pipeline in pure Swift.** No SceneKit, RealityKit or Metal. World → view → clip → canvas projection, a quaternion fly/orbit camera and near-plane clipping, all drawn with SwiftUI `Canvas`.
- **Perspective-correct Bézier paths.** Each segment is a 3D cubic sampled as a *rational* Bézier in clip space, so curves stay correct under perspective instead of being bent in screen space.
- **WYSIWYG SVG export.** A pure `(Stage, Camera) -> SVG` function with no UI dependencies, shared with the camera preview, so what you see inside the frame is what gets exported.
- **Drawing on planes in 3D.** Dragging and placing points happen on the plane perpendicular to the view. `f` fits a plane to the selection (least squares) and snaps the camera to face it, which turns any tilted plane into a drawing surface.
- **Anchor-based scene model.** Anchors store world positions; shapes reference anchors by ID. Deleting cleans up only anchors no other shape still uses.
- **Single source of truth with undo.** The whole scene is one value-type `Stage` with a single `mutate` entry point (Redux-style). Undo/redo are just snapshots of that value; a whole drag collapses into one step.
- **Modal, keyboard-first input.** A Vim-like state tree of modes (camera → selection → drag → axis/plane lock → camera preview), where the same key can mean different things per mode.
- **Real documents, multiple windows.** `DocumentGroup` with a custom `.accompany` UTType and tagged JSON. Each window owns a `Workspace` (scene, tools, input state), menus follow the focused window through `@FocusedValue`, and panels follow the focused document.
- **Tested with Swift Testing.** 125 tests covering save/load round-trips, SVG geometry, drawing tools, plane fitting, deletion, undo and workspace isolation.

## Controls

| Action | Keys |
|---|---|
| Add a point (extends the selected path, or starts a new one) | `a` |
| Add a line, curve, circle or camera facing the view | `+` in the sidebar |
| Grow / remove a smooth pair of handles on the selected point | `h` |
| Make the handles collinear · equal length | `c` · `e` |
| Close / open the selected path | `z` |
| Delete selected points (or the selected shapes if no point is selected) | `⌫` |
| Type exact coordinates (position of one point, or the median of several) | X / Y / Z fields in the Anchor panel |
| Select all points of the selected shapes (or all shapes if none is selected) | `⌘A` |
| Face the selection's plane | `f` |
| Grab selected points | `g`, then `x` / `y` / `z` to lock an axis, `Shift`+`X` / `Y` / `Z` to lock a plane; `Return` to confirm, `Esc` or `⌘Z` to cancel |
| Look through the scene camera | `v` (again or `Esc` to leave) |
| Pan camera | `o` / `l` (up / down), `k` / `;` (left / right), `O` / `L` (forward / back) |
| Orbit camera around selection | `K` / `:` |
| Scroll | pan · `Shift`: orbit + dolly · `Option`: look around |
| Pinch (trackpad) | move forward / back along the view |
| Focus the layer list · the canvas | `⌘1` · `⌘0` (or `Esc` in the layer list) |
| Undo · Redo | `⌘Z` · `⇧⌘Z` |
| Export SVG | `⇧⌘E` |
| Anchor · Style panels | `⌥⌘A` · `⌥⌘P` |
| Copy / paste style | `⌥⌘C` / `⌥⌘V` |

Most drawing keys sit under the left hand and the camera keys under the right, so you can fly the camera while you draw.

## Building

Requirements: macOS 15.6+, Xcode with Swift 6.

```sh
open Accompany.xcodeproj    # then Run (⌘R) or Test (⌘U)
# or from the command line:
xcodebuild test -scheme Accompany -destination 'platform=macOS'
```

## Project layout

```
Accompany/Lib/Kernel/   math: vectors with type-tagged spaces, quaternions, camera, rational curves, colors
Accompany/Lib/Editor/   app: scene model, documents, SVG export, tools, input state machine, windows
AccompanyTests/         Swift Testing suites
Docs/Architecture.md    architecture notes (Traditional Chinese)
```
