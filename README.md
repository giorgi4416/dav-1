# THE LAST HYMN — VERSION 4.2

*An original dark-gothic pixel-art action metroidvania for Android phones.*

> Orvela, thirty years after the Great Silence. Every dawn the Mourning Bell rings and the city
> forgets a little more of what it grieved — and then whom. Ilyan, a masked pilgrim with a
> tuning-fork blade and a broken music box, remembers one person no one else does: his sister
> **Eda**. He cannot recall her face. Only the song she used to hum.

- **Engine:** Godot 4.3 (GDScript), GL Compatibility renderer, landscape, touch-first
- **Target:** Samsung Galaxy S23 (and other Android phones/tablets), 60 FPS, fully offline, no ads, no accounts
- **Length:** five regions, 24 connected rooms, 5 guardians, 8 memories, 3 endings
- **Languages:** English and Georgian (ქართული) — switch any time in Settings

---

## The game

| Region | Identity | Guardian | Ability gained |
|---|---|---|---|
| I. The Sunken Parish | rain, candlelight, ruined church | **Sister Vessane**, the Candle Abbess | Echo Step (air dash) |
| II. The Ashen Orchard | pale sky, black branches, falling ash | **Maelor**, the Grafted Warden | Toll Strike (resonance wave) |
| III. The Glass Reservoir | blue-green water, aqueducts, tear-glass | **Ondrel**, Saint of the Glass | Rising Verse (double jump) |
| IV. The Underchoir | crimson & ivory cathedral, hanging bells | **The Thousand-Voiced Cantor** | Eda's Melody (parts Memory Veils) |
| V. The Last Bell | violet void, spectral rings | **Eda, the Last Hymn** | — the final choice |

Each guardian also leaves a **Verse of the Bell**; four verses open the Seal beneath the Crypt of Names.

**Combat:** three-hit combo, hold-to-charge heavy blow, up/aerial attacks, downward plunge (pogo),
dodge roll with i-frames, parry → riposte, parried projectiles reflect for triple damage,
hit-stop, screen shake, impact particles, smear frames. Enemies telegraph every attack.
Eight enemy types with different behaviours (shield-guard, swoop, leap, lob, ambush from water,
teleport-and-sing, armoured slam). **Resonance** (built by hitting and parrying) powers Toll Strike.
The **music box** heals; charges refill at **Vigils** (checkpoints that also save).

**Hand-drawn cinematics (4.3):** *The Great Silence*, the three endings and the eight memories of Eda are
drawn, frame-by-frame animated films (12 drawings a second, key drawings with in-betweens, painted backgrounds,
low-key rim lighting), built from code by `tools/drawn` and played by `scripts/cinematic/drawn_player.gd`.
The story opens in the World itself (the pilgrim wakes in the rain).

**Title & films (4.0):** a cathedral title screen around the Mourning Bell; NEW GAME rings it by hand;
the revelation film *The Great Silence* late in the story;
**CHAPTER REPLAY** (regions, guardians, films — in a sandbox that never touches your save) and a debug-only TEST SELECT.

**Visual & combat overhaul (4.2):** every region has its own materials, painted room backdrops built from the
room's geometry, new parallax skies, foreground layers and ambient motes; no platform floats any more (brackets,
chains, piers, struts, trees); every attack has its own trail, hit-stop and sparks; guardians have signature
colours, gold/red parry-or-dodge glints, light-column warnings, set-piece arenas and directed intros; the finale's
close-ups, hands and dawn town were redrawn. See `DEVELOPMENT_STATUS.md` for details and honest test notes.

**Memories & finale (4.1):** each of the eight memories of Eda can be relived from Pause > Memories. Each ending
has its own score, and the credits roll over its last drawing.

**Story:** NPCs whose dialogue changes as you progress (Maud, Tobiah, Osk, Wren, Aurel),
six lore relics, eight memory visions of Eda, two films, guardian intros and deaths,
and three endings — *The Keeper's Silence*, *The Unsung Dawn*, and *Lullaby* (needs all 8 memories).

## Touch controls

```
 ┌────────────────────────────────────────────────────────── ⏸ ┐
 │ ♥♥♥♥♥♥  ◉◉◉  ▣▣                                          │
 │                                              (interact)    │
 │                                         heal    parry  dodge│
 │   ( floating                         special               │
 │     joystick )                              ATTACK   JUMP  │
 └─────────────────────────────────────────────────────────────┘
```

- **Left thumb:** floating joystick anywhere on the left 45 % of the screen (or fixed, in Settings).
  Light tilt = walk, full tilt = run. Up + Attack = upward strike. Down + Attack in the air = plunge.
  Down + Jump on a platform = drop through.
- **Right thumb:** Attack (hold to charge), Jump (hold for higher), Dodge (in the air: Echo Step),
  Parry, Special (Toll Strike), Heal. Interact appears only when something can be used.
- Full multi-touch — move, jump and attack at the same time. Generous hit radii, haptic ticks.
- Settings: music/SFX volume, control size, control opacity, swap Attack/Jump, fixed joystick,
  vibration, screen shake, FPS counter. Android back button opens/closes the pause menu.
- Keyboard/gamepad also work for desktop testing (A/D move, Space jump, J attack, L dodge, I parry, U special, H heal, E interact, Esc pause).

## Project layout

```
project.godot            Android-first settings (384x216 base, viewport stretch, integer scale, landscape)
export_presets.cfg       Android preset (arm64, immersive, vibrate permission)
scenes/                  main (title), world (gameplay), ending
scripts/
  autoload/              Game (state, saves, settings, input map), Audio, Sprites, Fx
  world/                 world.gd (rooms, camera, transitions, death/respawn), room_builder.gd
  actors/                player.gd, enemy.gd, boss.gd, hitbox.gd, projectile.gd, enemies/*, bosses/*
  objects/               npc, pickup, vigil, silent_bell, gate, veil, breakable, seal_door, hazard, water_zone
  ui/                    hud, touch_controls, dialogue_box, pause_menu, map_view, settings_panel, ui_theme
  cutscene/cutscene.gd   in-world director: awakening, memory visions, boss intros/defeats, final choice
  cinematic/             film.gd (shot system), drawn_player.gd + drawn_film.gd (hand-drawn films), revelation.gd (The Great Silence), ending_drawn.gd (the three endings)
  data/                  story.gd (all narrative text), chapters.gd (Chapter Replay states), rooms.gd + sprite_meta.gd + lang_ka.gd (generated)
assets/                  generated pixel art, tiles, backgrounds, font, music (ogg), sfx (wav)
tools/                   asset & world pipeline (excluded from the game export)
  art/                   gen_player.py, gen_creatures.py, gen_world.py, gen_font.py
  audio/gen_audio.py     the whole soundtrack and every sound effect, synthesized
  world/rooms.py         the hand-authored ASCII world → build_rooms.py → scripts/data/rooms.gd
  world/reachability.py  progression solver (proves the campaign is completable in order)
tests/                   autotest.gd (end-to-end playtest), shots.gd (screenshots) — excluded from export
```

All art, music, sound, text and code are original and were made for this project.
The pixel art is produced by a deterministic procedural pipeline (pose-based character rigs,
hand-tuned palettes, 1-px outlines, smear frames, ordered dithering); the soundtrack is
additive/formant synthesis built around Eda's leitmotif.

## Running

1. Install **Godot 4.3** (standard build).
2. Open `project.godot` and press Play. On desktop the mouse emulates touch.

Regenerating assets (optional, needs Python 3 + Pillow + numpy + ffmpeg):

```bash
python3 tools/art/gen_player.py && python3 tools/art/gen_creatures.py && python3 tools/art/gen_font.py && python3 tools/art/gen_world.py
python3 tools/art/gen_cinematic.py && python3 tools/art/gen_v4.py   # films, title menu, shrine, VFX
python3 tools/drawn/build.py revelation   # one hand-drawn film (also keeper, unsung, lullaby, mem_*); --draft for a quick look
python3 tools/audio/gen_audio.py          # ~1 min
python3 tools/world/build_rooms.py        # after editing tools/world/rooms.py
python3 tools/world/reachability.py       # verify progression
```

## Testing

```bash
godot --headless --fixed-fps 60 -- autotest                 # 110 end-to-end checks, exits non-zero on failure
godot --headless --fixed-fps 60 -- menutest                 # 4.0 title, bell sequence, films, Chapter Replay isolation
godot --headless --fixed-fps 60 -- autotest ending=lullaby  # choose which ending the test takes
godot --headless --fixed-fps 60 -- cinetest                 # every memory, relive, all three ending films, skip
xvfb-run -s "-screen 0 2340x1080x24" godot --rendering-driver opengl3 --resolution 2340x1080 -- cinetest out=/tmp/cine/ [lang=ka] [only=mem|end|keeper|unsung|lullaby|skip]
xvfb-run -a -s "-screen 0 2340x1080x24" godot --rendering-driver opengl3 --fixed-fps 60 -- roomshots|combatshots|bossshots out=/tmp/shots/   # 4.2 capture tours
xvfb-run -s "-screen 0 2340x1080x24" godot --rendering-driver opengl3 -- shots out=/tmp/shots/
```

The autotest drives the real game with input events: new game & opening cinematic, movement,
jumping, multi-touch joystick + buttons, combat, parry, heal, dodge i-frames, every room, every
room exit, gates, all four guardians (arena lock, patterns, defeat, ability, unlock), save/load,
memory visions, Vigil rest, the Seal, the finale, the final choice and the ending.

## Building the Android APK

**Requirements:** Godot 4.3 + its export templates, JDK 17+, Android SDK with
`build-tools` (for `apksigner`) and `platform-tools`.

1. *Editor → Manage Export Templates* → download 4.3 templates.
2. *Editor Settings → Export → Android*: set the Android SDK path, Java SDK path and a debug keystore.
3. Create a release keystore (keep it private, never commit it):
   ```bash
   keytool -genkeypair -v -keystore release.keystore -alias lasthymn -keyalg RSA -keysize 2048 -validity 10000
   ```
4. *Project → Export → Android* → set the release keystore (or use env vars below) → **Export Project**.

Headless (CI) build:

```bash
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH=/path/release.keystore
export GODOT_ANDROID_KEYSTORE_RELEASE_USER=lasthymn
export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=********
godot --headless --export-release "Android" build/TheLastHymn.apk
```

Install on the Galaxy S23: enable *Developer options → USB debugging*, then
`adb install -r build/TheLastHymn.apk` — or copy the APK to the phone and open it
(allow "Install unknown apps" for your file manager).

The preset builds **arm64-v8a** only (every current Android phone). Package: `com.lasthymn.game`.
For Google Play, switch `gradle_build/export_format` to AAB and sign with your own upload key.

## Display & performance notes

- Base resolution 384×216, `stretch=viewport`, `aspect=expand`, `scale_mode=integer`:
  on the S23 (2340×1080) the game renders at **468×216 scaled exactly ×5** — crisp pixels,
  no distortion; wider/taller screens simply see a little more of the world.
- Safe-area insets (punch-hole camera, rounded corners) are respected by the HUD and controls.
- GL Compatibility renderer, nearest filtering, pixel snapping, CPU particles, additive sprite
  "lights" instead of real-time 2D lights, merged rectangle colliders, cached SpriteFrames/TileSets.
- Pausing on app switch; progress auto-saves to the last Vigil when the app is backgrounded.
