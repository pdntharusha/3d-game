# Fantasy Town — 3D Game

![Godot](https://img.shields.io/badge/Godot-4.2-478CBF?logo=godotengine&logoColor=white)
![Language](https://img.shields.io/badge/GDScript-100%25-355570?logo=godotengine&logoColor=white)
![Renderer](https://img.shields.io/badge/Renderer-Forward%2B-478CBF)
![Platform](https://img.shields.io/badge/Platform-Windows%20%7C%20Linux%20%7C%20macOS-lightgrey)

A first-person action game built with **Godot 4.2**. You explore a hand-built fantasy
town — watermills, fountains, market stalls and tree-lined roads — while a relentless
enemy chases you through it.

![genre](https://img.shields.io/badge/genre-FPS%20%2F%20Survival-red)

---

## Features

- **First-person player controller** — mouse look with pitch clamping, WASD movement,
  sprint, jump, head-bob and a subtle FOV kick that scales with speed.
- **Weapon system** — raycast-based shooting driven by a `RayCast3D` on the weapon
  barrel, with a firing animation that also acts as the fire-rate limiter.
- **Projectile bullets** — physics-travelled projectiles with raycast hit detection and
  GPU impact particles.
- **Enemy AI** — `NavigationAgent3D` pathfinding that continuously re-targets the player,
  smooth steering, chase/attack animation states and a health system.
- **Per-body-part damage** — enemies are built from hitbox `Area3D` nodes, each with its
  own `damage` export, so headshots and limb shots can be tuned independently.
- **Enemy spawning** — enemies spawn at random points inside the `NavigationRegion3D`
  and respawn on a timer.
- **Damage feedback UI** — a full-screen red flash when the player is hit.
- **Environment kit** — 167+ modular GLB models (walls, roofs, stairs, roads, fountains,
  stalls, trees, watermills) assembled into a full town scene.
- **Interactive grass** — `SimpleGrassTextured` addon with wind, player-push and
  turbulence shader globals.
- **4K PBR materials** — albedo / normal / roughness / AO texture sets for terrain.
- **Audio** — weapon, impact, hit, death and footstep effects plus a 24-second ambient
  loop, all synthesized locally and played through a pooled audio manager.

---

## Controls

| Action | Input |
| --- | --- |
| Start playing (grab the mouse) | Click inside the game |
| Move | `W` `A` `S` `D` |
| Look | Mouse |
| Sprint | `Shift` |
| Jump | `Space` |
| Shoot | Left Mouse Button |
| Release mouse cursor | `Esc` |

The cursor starts free so the game never traps your mouse. Click the game window
to capture it — browsers only allow pointer lock during a click — and press `Esc`
at any time to hand the cursor back.

---

## Getting started

1. Install **Godot 4.2** or newer (standard build, not .NET) from
   [godotengine.org](https://godotengine.org/download).
2. Clone the repository:

   ```bash
   git clone https://github.com/pdntharusha/3d-game.git
   cd 3d-game
   ```

3. Open Godot, choose **Import**, and select `project.godot`.
4. Press **F5** to run. The main scene is `scene/enviorment.tscn`.

> The project uses the **Forward+** renderer and will not run on the Compatibility
> renderer without changes to the materials and the grass shader.

---

## Project structure

```
├── project.godot              # Project config, input map, shader globals
├── Player1.tscn / .gd         # Player: movement, camera, head-bob, shooting
├── enemy.tscn / Enemy.gd      # Simple navigation-driven chaser
├── jolien.tscn / jolien.gd    # Animated enemy with health + attack states
├── juliet.tscn / juliet.gd    # Variant enemy with its own animation tree
├── bullet.tscn / Bullet.gd    # Projectile with raycast hit + particles
├── bodyparts.gd, Area3D.gd    # Reusable body-part hitboxes
├── weapon.tscn                # Viewmodel, animation player, muzzle raycast
├── scene/
│   ├── enviorment.tscn        # Main scene: town, player, spawner, UI
│   ├── enviorment.gd          # Spawning, enemy targeting, hit feedback
│   ├── animated_sword/        # Sword model, shaders, textures
│   └── materials/             # Ground and scrub textures
├── script/GLTF format/        # Modular town kit (walls, roofs, roads, trees…)
├── Collisions models/         # Matching collision scenes for the kit
├── Enemy_jolien/              # Animated enemy model + textures
├── grassrock/, gravel/        # 4K PBR terrain texture sets
├── addons/simplegrasstextured # Interactive grass addon
└── *.tscn                     # Assembled prefabs (houses, barn, fences, trees)
```

---

## How the pieces fit together

- `scene/enviorment.gd` calls `update_target_location()` on every node in the
  `enemies` group each physics frame, so enemies always know where the player is.
- Enemies walk toward the player with `NavigationAgent3D`; when they come within
  `ATTACK_RANGE`, their animation tree switches to the attack state, and the
  `_hit_finished()` animation callback applies damage and knockback to the player.
- Bullets call `hit()` on whatever they collide with if it is in the `enemybody`
  group. Each body part emits `body_part_hit(damage)`, which the enemy listens to
  and subtracts from its health.
- On death, the enemy plays a death animation and frees itself after a delay.

---

## Audio

Every sound in the game is synthesized from scratch by `tools/generate_audio.py`
(numpy for the waveforms, ffmpeg for the music OGG), so there are no third-party
audio licences to worry about. Regenerate everything with:

```bash
python tools/generate_audio.py
```

| File | Used for |
| --- | --- |
| `sfx_shoot.wav` | Player weapon fire |
| `sfx_impact.wav` | Bullet hitting anything |
| `sfx_enemy_hit.wav` | Damage taken by an enemy |
| `sfx_enemy_death.wav` | Enemy death |
| `sfx_player_hit.wav` | Player taking damage |
| `sfx_swing.wav` | Enemy melee attack |
| `sfx_footstep_1..3.wav` | Player footsteps (randomised) |
| `music_town.ogg` | 24 s seamless ambient loop |

`audio_manager.gd` is registered as the **Sfx** autoload. It keeps a pool of 8
non-positional and 24 positional players, so overlapping sounds never cut each other
off:

```gdscript
Sfx.play("shoot", -3.0, randf_range(0.94, 1.06))
Sfx.play_at("impact", global_position, -6.0)
Sfx.play_music()
```

---

## Roadmap / known limitations

- No main menu, pause menu or settings screen yet.
- No player health bar or score — damage is only shown as a screen flash.
- Enemy AI is straight-line pathfinding with no flanking, cover or ranged attacks.
- `ene2799.tmp` and `scene/env*.tmp` are leftover Godot temp files and can be deleted.
- The repository is large (~780 MB) because the terrain textures are 4K; downsizing
  them to 1K–2K would shrink it dramatically without a visible difference at gameplay
  distance.

---

## Assets & credits

- **Engine:** [Godot Engine 4.2](https://godotengine.org) (MIT).
- **Interactive grass:** [SimpleGrassTextured](https://github.com/HungryProton/simple_grass_textured) addon (MIT).
- **Town kit & characters:** modular GLB models sourced from [Sketchfab](https://sketchfab.com);
  see `scene/animated_sword/license.txt` for the sword's license terms.
- **Terrain textures:** 4K PBR sets in the style of [ambientCG](https://ambientcg.com) (CC0).
- **Background art:** fantasy town painting by Freepik; battlemap by BearworksHQ.
  Both are used as scene backdrops — check the original licenses before redistributing
  this project commercially.

If you are the author of an asset used here and want it credited differently or
removed, please open an issue.

---

## License

No license file is included yet. Until one is added, all rights are reserved by the
author. If you intend to share or reuse this project, consider adding an
[MIT](https://choosealicense.com/licenses/mit/) or
[GPL-3.0](https://choosealicense.com/licenses/gpl-3.0/) license.
