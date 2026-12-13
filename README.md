# Top-Down Shooter / Vampire Survivors Clone

A complete, asset-free 2D survivor-style shooter built for **Godot 4.7** with typed GDScript.
All art is generated at runtime (procedural drawing, shapes and labels) and baked into small
in-memory sprite atlases, so the project runs immediately with no missing image, font, or audio
files.

The interface uses a soft **baby-blue "starlight" theme** with pink accents: rounded glass panels,
a pulsing heart, animated health/XP bars, floating sparkles, a wave banner, a full how-to-play card,
and level-up cards that pop in and lift on hover.

Text is set in a chunky pixel display font baked at runtime from a hand-authored 5x7 glyph atlas,
so the game keeps its arcade look without shipping a `.ttf` or bitmap-font file. Magenta display
titles use a dark offset "extrusion" shadow for the outlined/bevelled feel, and every glyph snaps
to an integer pixel scale with nearest filtering so the type stays crisp from the HUD to the
game-over card.

## Preview

| How to play | In-game HUD |
| --- | --- |
| ![Intro guide](docs/preview_intro.png) | ![HUD](docs/preview_hud.png) |

| Level-up draft | Game over |
| --- | --- |
| ![Level-up draft](docs/preview_levelup.png) | ![Game over](docs/preview_gameover.png) |

## Running

Open the project in Godot 4.x and press **F5**, or run:

```bash
godot --path .
```

The configured main scene is `res://scenes/main/Main.tscn`, at a **1280x720** viewport using the
`canvas_items` stretch mode.

### First launch

The game starts with the **Starlight Survivor** guide. The tree is paused while it is open:

- Click **START GAME**, or
- press any key.

The wave banner then appears and the run begins.

## Controls

| Action | Keys |
| --- | --- |
| Move | `WASD` or Arrow keys |
| Fire | Automatic - targets the nearest enemy within 450 px |
| Pause / resume | `Tab` |
| Pick a level-up card | Mouse click, or `1` / `2` / `3` |
| Restart after death | **TRY AGAIN** button, or `R` / `Enter` / `Space` |
| Dismiss the intro | Any key or the **START GAME** button |

## How a Run Works

1. **Move** around the arena. Your weapon fires on its own, so movement and positioning are the
   main skills.
2. **Kill enemies** to drop XP gems. Walk near gems and they magnetise toward you.
3. **Collect enough XP** to level up. The game pauses and offers three random blessings.
4. **Pick one blessing** with the mouse or the number keys. The game resumes instantly.
5. **Survive escalating 30-second waves.** Every wave makes enemies tougher, faster and more
   numerous. When your HP reaches zero, the game-over panel shows your survival time, level and
   kill count.

## Player

Defined in `scripts/player/player.gd`.

| Stat | Starting value |
| --- | --- |
| Max HP | 100 |
| Move speed | 240 px/s |
| Pickup radius | 80 px |
| Base damage | 20 |
| Fire interval | 0.45 s |
| Target range | 450 px |
| Projectiles per shot | 1 |
| Pierce | 0 |
| Invulnerability after a hit | 0.4 s |

- Movement is normalised 8-direction input with smooth velocity interpolation.
- The camera follows with smoothing and receives a small shake when you are hit.
- While invulnerable, the player flickers and tints red.
- The player is drawn as a tiny chibi survivor: bobbing head, pink hair bow, swinging legs,
  two-handed gun pose, and a small recoil kick when firing. When aiming upward the weapon
  shifts beside the head so the face stays visible.
- The pose is baked at startup into an **8-direction x 6-frame** atlas. Gameplay swaps one
  atlas frame at 30 Hz instead of re-tessellating the character every frame; the idle bob and
  recoil are applied with a cheap sprite offset.
- The weapon aims at the nearest enemy in range. If there is no target, it keeps its last facing.
- Multishot adds projectiles in a tight 8-degree fan.
- XP required for the next level is `round(50 * 1.25^(level - 1))`.

## Weapon and Projectiles

Defined in `scripts/projectiles/bullet.gd`.

- Bullet speed: **820 px/s**.
- Lifetime: **2 seconds**, plus an off-screen cleanup check.
- Each bullet remembers which enemies it has already hit, so one bullet cannot damage the same
  enemy twice.
- Piercing Rounds subtract one pierce charge per enemy. At zero remaining charges the bullet is
  freed.
- Bullets use a direct radius check against the shared enemy list. Enemies are plain `Node2D`
  actors, so no physics broadphase is needed for projectile hits.

## Enemies

Defined in `scripts/enemies/enemy.gd` and `scripts/enemies/enemy_art.gd`. Enemies are lightweight
`Node2D` actors that steer toward the player, push away from each other (crowd separation), flash
white when hit, and show a small health bar once damaged. Each archetype is a hand-drawn little
creature with its own silhouette and walk cycle, baked into a **4-facing x 6-frame** atlas.
`EnemyRenderer` batches every enemy into a single canvas item and culls off-screen ones.

| Archetype | Look | Base HP | Speed | Contact damage | XP gem |
| --- | --- | --- | --- | --- | --- |
| Swarmer | Red horned imp | 24 | 95 | 8 | Blue, 10 XP |
| Runner | Yellow antenna gremlin | 14 | 180 | 6 | Green, 25 XP |
| Brute | Purple tusked ogre | 140 | 62 | 18 | Gold, 50 XP |

Wave scaling:

- HP: `1 + 0.22 * (wave - 1)`
- Speed: `min(1 + 0.035 * (wave - 1), 1.55)`
- Contact damage: `1 + 0.12 * (wave - 1)`

Enemies can damage the player once every **0.8 seconds** while touching them. Brutes are knocked
back less than smaller enemies.

## Waves and Spawning

Defined in `scripts/main/main.gd`.

- A wave lasts **30 seconds**.
- Spawn interval: `max(0.28, 1.45 - 0.075 * (wave - 1))`.
- Enemies spawn just outside the camera, so they enter from off-screen.
- Brute chance: `min(0.06 + 0.012 * (wave - 1), 0.24)`.
- Runner chance: `min(0.16 + 0.02 * (wave - 1), 0.42)`.
- Otherwise a Swarmer pack spawns: `2 + min(4, (wave - 1) / 3)` enemies.
- Runner packs grow by one every five waves, up to three.

## XP Gems

Defined in `scripts/pickups/xp_gem.gd`.

- **Blue** = 10 XP, **Green** = 25 XP, **Gold** = 50 XP.
- Gems bob and gleam in place.
- Once inside the player's pickup radius they accelerate toward the player and are collected at
  14 px.
- Gems are `Node2D` nodes drawn procedurally as faceted diamonds.

## Level-Up Draft

Defined in `scripts/ui/level_up_modal.gd` and `scripts/resources/upgrade_data.gd`.

Seven upgrades are in the pool. Each level-up shuffles the pool and offers three cards:

| Upgrade | Effect |
| --- | --- |
| Rapid Fire | Attack speed +20% |
| Heavy Caliber | Projectile damage +25% |
| Multishot | +1 projectile per burst |
| Piercing Rounds | +1 enemy pierced per bullet |
| Magnet Field | Pickup radius +40% |
| Vitality | +25 Max HP and heal 25 HP |
| Swiftness | Move speed +15% |

The modal pauses the tree, fades in a dim layer, pops the panel in, then staggers the three cards.
Cards lift on hover/focus with an accent border and display a procedural icon for each blessing.
Choosing a card emits `upgrade_chosen(id)`; `Main` applies the effect, shows an
`ACQUIRED: ...` toast, and resumes play. Multiple level-ups in the same frame are queued and shown
one after another.

## HUD and UI

The HUD and modal scenes are intentionally thin (`CanvasLayer` roots); their complete layout and
styling are built in GDScript so the look stays consistent and asset-free.

- `scripts/ui/hud.gd` - top bar, health/XP bars, timer, wave, kills, stats, banners, pause and
  game-over panels, plus the intro guide.
- `scripts/ui/pixel_font.gd` - builds the asset-free pixel font and its glyph atlas at runtime.
- `scripts/ui/pixel_theme.gd` - autoload that installs the pixel font before any UI is built.
- `scripts/ui/heart_icon.gd` - pulsing procedural heart.
- `scripts/ui/sparkle_field.gd` - drifting pastel sparkles and hearts.
- `scripts/ui/upgrade_icon.gd` - procedural icons for the seven blessings.
- `scripts/ui/level_up_modal.gd` - animated draft cards.

UI details:

- Health bar is soft pink with a rounded fill and pulses when HP is low.
- XP bar is baby blue and eases toward its new value instead of snapping.
- The timer bumps slightly each second.
- Wave banners scale in, hold, then fade.
- Upgrade toasts fade in at the bottom of the screen.
- Pause and game-over panels pop in with a soft bounce.
- `TRY AGAIN` gently pulses on the game-over screen.
- The intro guide sits slightly below the exact screen centre so the top bar stays readable
  behind it, and it lists `Tab` as the pause key.
- Text uses `PixelFont`, a runtime 5x7 bitmap face. Glyph sizes snap to whole-pixel scales and
  every label/texture filter is nearest, so the type never blurs. Lowercase maps to uppercase for
  the all-caps arcade look.
- `STARLIGHT SURVIVOR`, `LEVEL UP!` and `GAME OVER` are magenta with a dark maroon block shadow;
  HUD readouts use white, baby-blue and pink with a smaller shadow.

## Performance Notes

All art is still procedural, but it is baked into textures before gameplay draws it. That is what
keeps the frame rate high on weak GPUs:

- Player poses are baked at startup into an **8-direction x 6-frame** atlas and enemies into a
  **4-facing x 6-frame** atlas. Actors render as textured quads instead of re-tessellating
  polygons every frame.
- `EnemyRenderer` draws every enemy in the wave from a single canvas item and skips anything
  outside the camera.
- The arena grid is baked into one tiling texture; only the star twinkles redraw, at 10 Hz.
- The pickup-radius ring is its own canvas item and only redraws when the radius changes.
- Enemies are plain `Node2D` actors with no physics body, and bullets resolve hits with one direct
  distance check against the shared enemy list, so there is no 2D physics broadphase to pay for.
- Crowd separation is staggered: each enemy refreshes its neighbour scan every fourth frame, which
  keeps even 100+ enemies cheap.
- HUD sparkles are drawn with two MultiMeshes (two draw calls for all 16 particles), and the
  pulsing heart is a baked texture animated through its transform scale instead of a per-frame
  `_draw()`.
- The player pose updates at 30 Hz; idle bob and recoil are sprite offsets, not redraws.
- The pixel font builds once in roughly 46 ms at startup, then all text draws from one shared glyph
  atlas. Labels only redraw when their text changes, so the font adds no meaningful frame cost.

Measured on a machine with an Intel HD 520 running through ANGLE at 1280x720 windowed: the idle
scene holds the 60 FPS cap, about **57 FPS with 30 enemies**, **48 FPS with 60** and **26 FPS with
120** all on screen. Before the batching work the same 30-enemy scene ran at single-digit FPS.

## Project Structure

```
project.godot
scenes/
  main/Main.tscn
  player/Player.tscn
  enemies/Enemy.tscn
  projectiles/Bullet.tscn
  pickups/XpGem.tscn
  effects/DamageNumber.tscn
  ui/HUD.tscn
  ui/LevelUpModal.tscn
scripts/
  main/main.gd             # intro state, waves, spawning, pause/game-over flow
  main/arena_floor.gd      # baked tiling grid with twinkling starlight
  player/player.gd         # movement, stats, auto-fire, XP, upgrades
  player/player_art.gd     # bakes the 8-direction player atlas
  player/pickup_ring.gd    # cached pickup-radius circle
  enemies/enemy.gd         # three archetypes, steering, separation, contact damage
  enemies/enemy_art.gd     # bakes the 4-facing enemy atlases
  enemies/enemy_renderer.gd # batches all enemies into one canvas item
  projectiles/bullet.gd    # movement, off-screen cleanup, pierce
  pickups/xp_gem.gd        # colour-coded XP and magnet pickup
  effects/damage_number.gd # floating combat numbers
  ui/hud.gd                # procedural HUD, intro, pause and game-over UI
  ui/level_up_modal.gd     # animated level-up draft
  ui/pixel_font.gd         # runtime 5x7 pixel font atlas
  ui/pixel_theme.gd        # autoload that installs the font
  ui/heart_icon.gd         # baked pulsing heart
  ui/sparkle_field.gd      # ambient sparkles drawn with MultiMeshes
  ui/upgrade_icon.gd       # procedural upgrade pictograms
  resources/upgrade_data.gd
```

## Input Map

`project.godot` defines:

- `move_up`: `W`, `Up`
- `move_down`: `S`, `Down`
- `move_left`: `A`, `Left`
- `move_right`: `D`, `Right`
- `pause`: `Tab`

Restart keys (`R`, `Enter`, `Space`) are handled by the HUD when the game-over panel is visible.

## Tuning and Customisation

Most values are constants or `@export` variables:

- Player stats and XP curve: `scripts/player/player.gd` (`BASE_FIRE_INTERVAL`, `BASE_DAMAGE`,
  `TARGET_RANGE`, `XP_BASE`, `XP_GROWTH`, exported stats).
- Enemy health, speed, damage, XP and wave scaling: `scripts/enemies/enemy.gd`.
- Wave length, spawn rate and archetype chances: `scripts/main/main.gd`.
- Upgrade effects and descriptions: `scripts/resources/upgrade_data.gd` and
  `Player.apply_upgrade()`.
- UI colours and panel styling: the colour constants at the top of `scripts/ui/hud.gd` and
  `scripts/ui/level_up_modal.gd`.
- Font look: edit the `GLYPHS` dictionary and `CELL`/`GLYPH_WIDTH`/`GLYPH_HEIGHT` in
  `scripts/ui/pixel_font.gd`; font sizes are set per label in `hud.gd` and `level_up_modal.gd`.

## Verification

- `godot --headless --path . --quit` loads with no parser, scene or resource errors.
- A temporary headless smoke test (used during development, not shipped) exercised: intro pause,
  start flow, enemy spawn, bullet damage, kills, gem drop, XP level-up, three-card draft, upgrade
  application, resume, manual pause and resume, player death, game-over panel, and restart stats.
- Pause was re-checked after clicking **START GAME**, after a level-up card pick, and with a
  focused UI button: `Tab` pauses and resumes in every case because `Main` reads the action in
  `_input()` before Godot's `ui_focus_next` focus navigation can consume it.
- Rendering checks confirmed the intro guide, HUD, level-up draft and game-over panel fit the
  1280x720 viewport without overlap.
- The pixel font was checked at 1280x720 across the intro, HUD, damage numbers, pause card,
  level-up draft and game-over card: all glyphs are crisp, unclipped and aligned to whole pixels.
