# QuadSound Arena 3D

A first-person 3D spatial audio arena simulation built in **Godot 4.6.2** using **100% open-source assets** (MIT / CC0 1.0 / SIL OFL 1.1).

## Overview

- **100 ft × 100 ft Square Arena (`30.48 m × 30.48 m`)** divided evenly into four **50 ft × 50 ft** stationary quadrants with always-visible luminous quadrant lines intersecting at `(0, 0)`.
- **5 ft × 5 ft Center Origin Marker**: High-contrast 5-foot diameter target circle and crosshair directly at `(0, 0)`, where the player spawns.
- **Stationary Interior vs. Rotating Outer Square Edge**:
  - Everything inside the inscribed **98 ft diameter circle** (`R = 49 ft`, stopping 1 ft short of the `±50 ft` square edges) remains **completely stationary**.
  - Everything outside that circle—the **100 ft × 100 ft outer square border and its 4 corners**—rotates smoothly **clockwise** or **counter-clockwise** at any speed directly from its current angle.
- **Four Corner Speaker Towers (100 ft Max Output Each)**:
  - Positioned in the 4 corners of the rotating square, facing directly diagonally across `(0, 0)` toward the opposite corner.
  - Real-time 3D spatial audio (`AudioStreamPlayer3D` with `max_distance = 30.48 m` / `100 ft` + `AudioListener3D` on the first-person camera).
  - Independent per-speaker volume sliders, mute toggles, master volume, and live VU level metering.
- **Upload Any Song via Native File Explorer**:
  - Load any `.mp3`, `.wav`, or `.ogg` track from your computer to play in sample-tight sync across all four speakers simultaneously (plus a built-in CC0 demo track ready on launch).

## Controls

| Key / Input | Action |
| :--- | :--- |
| `W / A / S / D` | Walk anywhere across the 100 ft × 100 ft arena |
| `Shift` | Sprint |
| `Mouse` | Look around (in Walk Mode) |
| `Tab` or `Esc` | Toggle Console Mode (unlock mouse cursor for sliders & file upload) |
| `R` | Teleport back to center origin `(0, 0)` |

## Folder Structure

- `Source (Upload to GitHub Repo)/` — Complete Godot 4.6.2 project ready to push to GitHub under the MIT License.
- `Playable Build (Upload to GitHub Releases)/` — Standalone Windows x64 executable (`QuadSoundArena3D.exe` with embedded `.pck`).

## Licensing

- Source code and project files: **MIT License** (see [LICENSE](LICENSE)).
- Third-party 3D models, PBR textures, HDRI environment, fonts, and demo audio: **CC0 1.0 Public Domain / SIL OFL 1.1** (see [ASSETS_LICENSES.md](ASSETS_LICENSES.md)).
