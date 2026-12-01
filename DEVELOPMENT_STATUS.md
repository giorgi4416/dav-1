# DEVELOPMENT STATUS — THE LAST HYMN

_Last updated: 2026-12-01_

## Summary

The complete campaign is implemented and playable from the title screen to all three endings.
Verified headlessly by an automated end-to-end playtest (87/87 checks, all three endings) and a
progression solver; rendered screenshots were checked at Galaxy S23 resolution; a signed arm64
release APK builds from the repository.

## Milestones

| Milestone | Status |
|---|---|
| 1. Foundation — project, landscape Android config, player, camera, movement, combat, touch controls | ✅ |
| 2. Visual identity — pixel-art pipeline, character animations (25 anims), tiles, parallax, lights, particles, HUD | ✅ |
| 3. Gameplay — 8 enemy types, damage/hit-stop, parry/riposte, abilities, checkpoints, upgrades | ✅ |
| 4. Story — dialogue system, 5 NPCs with progression-aware dialogue, cutscene director, opening, memory visions, relics | ✅ |
| 5. World — 5 regions / 22 rooms, connected map, shortcuts, secrets, 5 guardian arenas, gates/veils/breakables/Seal | ✅ |
| 6. Finalization — save/load, settings, original music & SFX, 3 endings + credits, Android export, tests | ✅ |

## Completed systems

- **Player** (`scripts/actors/player.gd`): acceleration/deceleration, walk/run from stick tilt,
  variable jump with a minimum hold for touch taps, coyote time, jump buffer, drop-through platforms,
  3-hit combo, charged heavy, up/aerial/plunge attacks, roll with i-frames, Echo Step air dash,
  Rising Verse double jump, parry window + riposte, projectile reflection, heal, Toll Strike,
  hurt knockback + i-frames, death, swimming, hazards with safe-ground respawn.
- **Enemies** (`enemy.gd` + 8 types) and **guardians** (`boss.gd` + 5): telegraphs, phases,
  ground warnings, arena locking, intros/defeat cinematics, boss bar, parry stuns.
- **World**: data-driven rooms compiled from ASCII (`tools/world/rooms.py`), automatic door
  pairing, greedy-merged colliders, autotiled tiles, backwalls, props, flickering fake lights,
  weather (rain/ash), 3-layer parallax per region.
- **Progression**: abilities, 4 verses → Seal, resonance gates opened by Silent Bells (incl. a
  one-way shortcut opened from below), Memory Veils, breakable walls, 3 Heartstrings, 2 Tuning Pins.
- **UI**: touch controls (multi-touch, floating/fixed stick, size, opacity, swap layout, haptics),
  HUD, toasts, region cards, dialogue with typewriter + choices, pause menu (journal, abilities,
  map, settings), title screen, credits, safe-area margins.
- **Save/Load**: atomic JSON save at Vigils, on pickups, guardian defeats and when the app is
  backgrounded; settings saved separately.
- **Audio**: 10 music tracks + 35 SFX, all synthesized; crossfades, ducking, pooled one-shots.

## Verification performed

- `godot --headless --fixed-fps 60 -- autotest [ending=…]` → **87 passed, 0 failed** for each ending.
- `python3 tools/world/reachability.py` → **ALL REACHABLE**; Orchard sealed without Echo Step,
  Underchoir sealed without Rising Verse; each guardian reachable with exactly the abilities
  available at that point; every memory, relic, upgrade and NPC reachable.
- Screenshots rendered at 2340×1080 (viewport 468×216 ×5) for title, opening, all regions,
  combat, two guardians, memory vision, pause tabs and an ending.
- `godot --export-release "Android"` → signed APK (v1+v2+v3), verified with `apksigner verify`.

## Known limitations

- **Not yet run on a physical Galaxy S23** (no device in the build environment). Performance
  is expected to be far below the S23's budget (a few hundred sprites, CPU particles, no real-time
  lights), but frame pacing, haptics and safe-area insets should be confirmed on the device.
- Art comes from a procedural pixel pipeline rather than frame-by-frame hand animation. It is
  consistent and original but simpler than a hand-painted production; guardians are drawn at
  ~60 px tall inside 96 px frames.
- Endings and memory visions are staged tableaux (animated sprites, light, captions), not fully
  animated cutscenes.
- One save slot. No cloud save.
- Music is synthesized (additive/formant), so the timbre is more "chamber synth" than orchestral.
- The bundled APK was signed with a locally generated key; build your own release key for distribution.

## Next steps (if development continues)

1. Play-test on the S23: tune the joystick dead-zone, button radii and boss damage.
2. Hand-polish key frames (Ilyan's attacks, guardian silhouettes) in an editor such as Aseprite,
   keeping the same palettes and sheet layout so `Sprites.frames()` keeps working.
3. Add per-guardian music variants and an ending-specific credits theme.
4. Add an AAB export and Play Store listing assets.
