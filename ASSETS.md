# ASSETS.md — third-party asset & license inventory

**There are no third-party assets in this project.** Every mesh, texture,
icon and sound (there is no audio) was created in code for this prototype:

| Asset | How it was made | License |
|---|---|---|
| City, buildings, roads, props | Godot `BoxMesh`/`CylinderMesh`/`SphereMesh` primitives placed by `scripts/city_builder.gd` | MIT (project license) |
| Building facades | 128×256 window-grid textures generated pixel-by-pixel in `scripts/mat.gd` (`facade_texture`) | MIT |
| Player, NPCs, cars | Primitive bodies assembled in `player.gd` / `npc.gd` / `vehicle.gd` / `traffic.gd` | MIT |
| Sky | Godot `ProceduralSkyMaterial` | MIT |
| App icon | Hand-written `icon.svg` in this repo | MIT |
| Fonts | Godot's built-in default font (no font files shipped) | Godot engine license (MIT) |
| Audio | None — the prototype is silent (see README limitations) | — |

No GTA names, logos, maps, characters, vehicles, music, or ripped assets
are used anywhere. The city ("Kota Senja"), characters and cars are original
primitive-built placeholders.

## Engine

- **Godot Engine 4.3.stable** — MIT License, © Godot Engine contributors.
  The exported APK contains the Godot runtime under its MIT license.
- No plugins, addons, or asset-store items are used, so nothing forbids
  redistribution of this source project.
