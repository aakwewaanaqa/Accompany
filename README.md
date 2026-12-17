# Accompany

A macOS editor for drawing **vector paths in 3D space**. You place anchors, lines and Bézier curves in a 3D scene, frame them with a camera, and (planned) export what the camera sees as clean 2D SVG.

> **Status:** work in progress. The editor, document saving and multi-document support work today; SVG export is the next milestone.

## Highlights

- **Custom 3D pipeline in pure Swift.** No SceneKit, RealityKit or Metal. World → view → clip → canvas projection, a quaternion fly/orbit camera and near-plane clipping, all drawn with SwiftUI `Canvas`.
- **Perspective-correct Bézier curves.** Curves are sampled as *rational* Béziers in clip space, so they stay correct under perspective instead of being bent in screen space.
- **Anchor-based scene model.** Anchors store world positions; shapes reference anchors by ID. Moving one anchor updates every shape that uses it.
- **Single source of truth.** The whole scene is one value-type `Stage` with a single `mutate` entry point (Redux-style), guarded against re-entrant reads and writes.
- **Modal, keyboard-first input.** A Vim-like state tree of modes (camera → selection → drag → axis/plane lock), where the same key can mean different things per mode. Keymaps are swappable sets.
- **Real documents.** `DocumentGroup` with a custom `.accompany` UTType. Heterogeneous scene objects are saved as tagged JSON, and saving only happens on real edits (camera moves don't mark the document dirty).
- **Multiple documents, no cross-talk.** Each window owns a `Workspace` (scene + tools + input state). Menus resolve the focused window through `@FocusedValue`, and inspector panels follow the focused document.
- **Tested with Swift Testing.** Save/load round-trips for every object kind, document sync logic, and workspace isolation.

## Controls

| Action | Keys |
|---|---|
| Pan camera | `o` / `l` (up / down), `k` / `;` (left / right), `O` / `L` (forward / back) |
| Orbit camera around selection | `K` / `:` |
| Scroll | pan · `Shift`: orbit + dolly · `Option`: look around |
| Grab selected anchors | `g`, then `x` / `y` / `z` to lock an axis, `Shift`+`X` / `Y` / `Z` to lock a plane |
| Confirm / cancel drag | `Return` / `Esc` |
| Anchor · Style · Transform panels | `⌥⌘A` · `⌥⌘P` · `⌥⌘T` |
| Copy / paste style | `⌥⌘C` / `⌥⌘V` |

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
Accompany/Lib/Editor/   app: scene model, documents, tools, input state machine, windows
AccompanyTests/         Swift Testing suites
Docs/Architecture.md    architecture notes (Traditional Chinese)
```
