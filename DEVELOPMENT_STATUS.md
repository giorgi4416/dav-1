# DEVELOPMENT STATUS — THE LAST HYMN — ALPHA 0.3.1 (Final Boss Checkpoint Fix)

## Alpha 0.3.1 hotfix — guardian respawn checkpoints
**Reproduced first:** with a Vigil lit earlier, dying to **the Thousand-Voiced Cantor** respawned the pilgrim in
*The Singing Descent* — three rooms away. Cause: the Apse of the Cantor (and the other guardian arenas except the
Heart of the Bell) had no Vigil, so death returned you to the last Vigil you had lit anywhere.

**Fix**
- A Vigil now stands **inside every guardian arena, right at the entrance** and outside the guardian's wake range:
  Apse of the Cantor (east door, where you arrive from the Bell Gallery), Sanctum of Candles, the Warden's Garden,
  the Glass Basin, and (since 0.3) the Heart of the Bell.
- **A Vigil inside an arena kindles itself the moment you enter the room** — the checkpoint is guaranteed to be
  active and **saved** before the fight can start. Ordinary Vigils elsewhere are unchanged (kindle on interaction).
- On death: respawn beside the arena entrance with full health, working controls, the guardian rebuilt at full
  health and the arena open; walk forward to retry immediately.

**Verified (`-- bossrespawn`, real door entry, real deaths): 80/80** — for each of the 5 guardians (Cantor first):
walk in through the real door → checkpoint activates on entry → start the fight, take the boss to 40 %, die —
**three times** — each respawn measured at **16 px from the arena Vigil, in the arena room**, full health,
controls & UI, boss reset; then wipe memory → reload the save → **Continue starts beside the arena**.
Regression: playtest 110/110 (English) and 110/110 (Georgian), doorways 57/57, room sweep 104/104 (includes the
new Vigils), final-checkpoint suite 38/38, progression solver ALL REACHABLE, translations 350/350.
Not tested on a physical Galaxy S23.


## Alpha 0.3 — completed
### Final boss checkpoint
- New **Vigil at the entrance of the Heart of the Bell** (inside the arena, outside the Last Hymn's wake range).
- **Kindling any Vigil now activates it permanently at once**: it becomes the respawn point and is **saved immediately** (no need to rest). Activation plays a burst, two light rings, a soft flash, haptics, the save indicator and the toast "Vigil kindled — you will return here".
- Dying in the final fight → respawn **at the entrance Vigil**, full health, controls/UI restored (`Player.revive` also clears any cutscene lock), boss rebuilt at full health with the arena open; walking forward restarts the fight immediately. No travel through earlier rooms.
- Pausing is blocked during the rest animation / room transitions (found while testing: pausing mid-rest let the rest finish later behind another room).

### Georgian (ქართული)
- Built on Godot's TranslationServer: English text is the key, `scripts/data/lang_ka.gd` (generated from `tools/i18n/ka.py`) holds **350 hand-written translations** covering menus, settings, HUD, objectives, tutorial hints, every NPC and boss line, memories, relics, abilities, upgrades, notifications, region and room names, prologue captions, cinematics, the final choice, all three endings and both credit rolls.
- `tools/i18n/extract.py` scans the code and story data for every player-facing string and reports untranslated ones: **350 / 350 translated, 0 missing**.
- **Language selector** in Settings (title screen and pause menu): English / ქართული. Switching is **instant, without restart** — menus rebuild, HUD/dialogue/objectives re-render, and it is **reversible**. Saved with the other settings.
- **Font:** the original "Vigil" pixel font has no Georgian letters, so Georgian uses **GNU Unifont 15.1** (pixel font, full Mkhedruli; SIL OFL 1.1, licence in `assets/fonts/UNIFONT_LICENSE.txt`), subset to 14 KB, rendered at 16/32 px only so it stays crisp.
- Layout adapted for Georgian: word-wrapped objective line, hints and toasts; taller/wider dialogue panel and choice buttons; wider pause column, settings labels, Skip buttons and overlays; two-line prologue captions; a **Georgian title logo** (pixel lettering "უკანასკნელი ჰიმნი"); toasts wait while a dialogue/menu is open instead of overlapping it.

### Tests actually performed (Alpha 0.3)
- **Final boss checkpoint (`-- checkpoint`): 38/38** — walk from the Spiral into the Heart through the real door; kindle the Vigil with the interact button; activation written to the save file; **die three times mid-fight** — each time: respawn in the Heart at the entrance Vigil, full health, controls & UI working, the Last Hymn reset to full health with the arena open, the player can move and the fight restarts; then wipe memory → load save → **Continue starts at the entrance Vigil**; live language switch to Georgian and back during gameplay.
- **Georgian screenshot run (`-- shots_ka`)**: title, settings, prologue, awakening dialogue, HUD/hints, NPC dialogue, Vigil menu, toasts, pause (map, memories, abilities, settings), **live switch to English and back**, boss card, boss bar, memory vision, ending. The run includes an automatic detector that scans every visible Label/Button/RichTextLabel for Latin words: **0 untranslated strings** on the Georgian screens.
- Full playtest **110/110 in English and 110/110 in Georgian**; doorways 57/57; room sweep 96/96; progression solver ALL REACHABLE.
- **Not tested on a physical Galaxy S23.** Georgian has not been reviewed by a native-speaker proofreader yet — the translation was written with care for tone, but a native review is recommended.

### Remaining / known
- The original English title logo and the in-world pixel art contain no text, so nothing else needs localizing; the Latin-only tags "ALPHA", "FPS" and the language button "English" stay in Latin script by design.
- Georgian Unifont text is larger (16 px) than the English pixel font (10 px); long screens (credits, ability descriptions) scroll.


## Alpha 0.2.2 — bugs found
| # | Bug | Where | Root cause | Status |
|---|---|---|---|---|
| 1 | **Descending from the Ashen Orchard throws you back up** (the reported bug) | Groves of Ash → Drowned Stair (also Crypt → Old Cistern) | Regression from 0.2.1: the "lift the player out of stone" safety check treated **opened** gates as solid. Dropping through the open gate you landed on the Stair's (open) gate tiles, were lifted above the room's top edge and sent straight back to the Groves. | **Fixed** — only things solid *right now* count; it can never lift you out through the top of a room. |
| 2 | Opened gates still collided for one frame after a room load (player shoved sideways into a wall in narrow shafts) | Crypt ↔ Cistern shaft | Opened gates were built and then queued for deletion; queued bodies still collide that frame. | **Fixed** — opened gates are never built; veils are non-solid once Eda's Melody is known. |
| 3 | Crypt shaft not above the Cistern hole — falling warped you 4 tiles sideways | Crypt of Names / Old Cistern | Map data: the shaft (x186–187) and the hole (x190–191) did not line up; the transition code silently warped you. | **Fixed** — shaft realigned; up/down links now require a real overlap (no sideways warps). |
| 4 | Cistern → Ascent of Bells shortcut sealed; the realigned shaft would also drop you into empty space | Old Cistern | Solid floor above the shaft; shaft not over the Ascent's gate. | **Fixed** — open shaft straight down over the gate. |
| 5 | Jumping above the Groves' sky could warp you sideways into the Hollow of Names; the Edge had a bogus "up" link | Ashen Orchard | Vertical exits were matched with a tolerance instead of a true overlap. | **Fixed** (data + runtime overlap check). |
| 6 | Hollow of Names: jumping up into it you usually fell straight back out | Hollow of Names | No ledge under the entrance hole. | **Fixed** — a one-way ledge spans the hole. |
| 7 | Climbing up through a floor opening sometimes didn't clear the lip | all upward exits | Arrival boost too weak; arrivals not centred in narrow shafts. | **Fixed** — stronger boost, centred arrival. |

## Alpha 0.2.2 — areas tested (headless, real physics, automated)
- **Every doorway in the game (51)**, walked / fallen / jumped through with real movement, then watched for 1.5 s: correct room, no bounce, not inside terrain, camera inside the room, no hazard damage. **51/51.**
- **The reported scenario end to end**: Groves of Ash with the gate closed → ring the Silent Bell with the interact button → gate opens → walk into the shaft → fall into the Drowned Stair → land on a floor, no bounce, camera and controls intact. **Pass.**
- **Room sweep, all 24 rooms**: enemies run 8 s of AI (none leave the room or end up inside terrain); every Vigil / NPC / bell / seal shows a prompt, works through the interact button and returns control & UI; every pickup collects; camera within limits. **94/94.**
- **Full playtest**: **110/110** for each of the three endings (prologue, Region I main-route bot, bell, Vigil ×3, bosses, save/load, finale).
- **Progression solver**: ALL REACHABLE; Orchard sealed without Echo Step; Underchoir sealed without Rising Verse; backtracking routes (Cistern ↔ Crypt, Ascent → Cistern, Stair ↔ Groves) linked.

## Alpha 0.2.2 — remaining / unverified
- **Not verified on a physical Galaxy S23** (no device here). Touch input was tested only through simulated multi-touch events, not on real hardware.
- Not covered by the bots: full manual combat runs through Regions III–V (boss fights are tested with an invulnerable player; difficulty balance is unverified).
- The Halls → Drowned Stair water channel sinks you on down into the Flooded Machinery if you arrive underwater — intended route, but it may surprise players.
- Your screenshot did not come through with the message; if the bug you saw is somewhere other than the Groves gate shaft, please send the room name.


## Alpha 0.2.1 hotfix
**Bugs found and fixed**
- **Doorway ping-pong (serious):** on a room change the previous room's colliders stayed in the physics space for one extra frame (queued for deletion), so the arriving player could overlap the old room's wall and be shoved straight back through the door — repeatedly. Old rooms are now detached immediately; arrivals are also lifted out of any stone (`World._unstick`). The Outskirts → Square seam now has matching floor heights.
- **Main-road trap:** a 2-tile pillar on the Outskirts dropped the player straight into the spike pit with one tile to land on. Removed; clean run-up before the thorns.
- **Nave bell ambush:** the floor-level wraith that circled the Great Bell (and could interrupt ringing it) was removed.

**Easier platforming:** jump ≈ 4.6 tiles (was 4.1), run 124 px/s (was 112), stronger air control (+50 %), coyote time 0.15 s, jump buffer 0.2 s, **ledge assist** (catching a ledge lip lifts you over it), queued attacks after being hit, larger touch hit-areas. Ability gates were re-checked and re-tuned (Echo Step gap 7 tiles, Glass Basin ledge 6 tiles) so progression order is unchanged.

**Navigation:** an **objective compass** (small gold chevron at the screen edge pointing to the goal, or to the exit that leads toward it — computed by a search over the room graph, so it also says when to go back); the **objective line is now always visible**; every doorway has a faint glow; memories show a prompt when you are near.

**Tests performed:** headless playtest **110/110 for each of the three endings**, including a new **bot that walks the real main road with real physics and jump inputs** from the start → Square → first memory → Nave → stands at the Great Bell → presses the real *interact* button → bell rings → Belfry gate opens → compass turns to the Belfry exit. Progression solver: ALL REACHABLE, gates intact. Screenshots checked. Still **not tested on a physical S23**.


## Alpha 0.2 changelog

### Fixed bugs (root causes found in code)
| Bug | Cause | Fix |
|---|---|---|
| **REST at a Vigil froze the game; HUD/controls vanished** | `Vigil.interact()` awaited `World.rest_at_vigil()`, which reloads the room to respawn enemies — freeing the Vigil mid-coroutine, so `player.control_locked = false` never ran. Touch controls hide while the player is locked. | The rest sequence is now owned by the World (which survives the reload) and always unlocks. The Vigil opens a **Rest / Leave** menu; resting plays a new kneeling *rest* animation, heals, saves, sets respawn, returns control. Tested 3× in a row. |
| **Floating decorations** | Props spawned at the bottom of the ASCII row they were written on, often 1–4 tiles above the floor; lanterns/banners outdoors "hung" from the sky. | `RoomBuilder.ground()` drops every grounded prop, NPC, Vigil and bell onto the first floor beneath it; contact shadows added; hanging props under open sky are mounted on posts. Memories float on purpose, a little above the surface. |
| **Bell dead end in Region I** | The only bell in the Parish (Crypt) needs Toll Strike from the 2nd region's guardian; the real route was unmarked. | New **Great Bell** in the Nave: tap the eye button; without the memory it explains exactly what is missing and where; with it, Ilyan hums Eda's song, the bell rings (cinematic, shockwaves, dust, light flare, camera pan) and the gate to the Belfry opens. Silent Bells now explain their requirement and can be rung via the interact button. |
| **First memory unreachable** | It sat on a ledge requiring the double jump. | Moved onto the main road in the Parish Square with a visible column of light, approach glow + sound. |

### New / improved systems
- **Opening cinematic** (`scenes/prologue.tscn`, ~80 s, six scenes synced to a new score): Orvela before the Silence → the Great Silence → the Mourning Bell is raised and rings (shockwave, colour drains, a mother forgets her child) → Ilyan and Eda (she hums, gives him the music box) → the last memory (she flickers out) → **in-game awakening**: Ilyan wakes in the rain, the bell tolls, title card, gameplay. Always-visible **Skip** button; Android back also skips; completion saved; **Prologue** replay on the title menu.
- **Objective line** (`Game.objective()`), shown under the HUD on region change / story beats and in the pause menu.
- **Contextual tutorial** — one short line at a time (move, jump, thorns, attack, heavy, dodge, Vigil, memory, bell, climbing, healing).
- **Memory Archive** (Pause ▸ Memories): progress bar, discovery order, full vision text, location hints for missing memories, relics. A toast confirms every memory is kept.
- Parish atmosphere: stained-glass windows with coloured light, candelabra smoke, drifting fog layer per region, contact shadows.
- New art: Great Bell (idle / ring / awakened), Ilyan *rest* + *wake* animations and a livelier 10-frame idle (cloak hem, scarf, breath), townsfolk (5 types × walk/stand/kneel/weep/blank/reach, workers pulling), large child sprites of Eda (idle, humming with notes, giving the box) and Ilyan (listening, reaching, holding), the Mourning Bell, the family home, fog, stained glass.
- New audio: 88 s prologue score built on Eda's melody; a distinctive `great_bell` sound.
- Version: **ALPHA 0.2** (title footer, awakening card, APK `0.2.0-alpha` / versionCode 2).

### Tests actually performed (Alpha 0.2)
- Headless end-to-end playtest: **104 / 104 passed** for each of the three endings. New checks: New Game opens the prologue; score clock advances; Skip hands over to gameplay and saves completion; Great Bell explains the missing memory; objective points to it; memory pickup → vision → archive; Great Bell rings and opens the Belfry gate; control returns after the cinematic; **REST three times in a row** — controls, UI and movement return, HP restored, respawn set.
- Progression solver: Region I completable with **no abilities** (memory → great bell → Belfry → Abbess); all later gates intact; ALL REACHABLE.
- Rendered screenshots at 2340×1080 of prologue scenes, awakening, Parish rooms, Great Bell, Vigil menu, resting, memory archive.
- **Not tested on a physical Galaxy S23** (no device here); the earlier install problem on the user's phone is a device-side install block (Play Protect / Auto Blocker / storage), not a game bug.

### Remaining problems / next steps
- Enemy animations were not redrawn this round (telegraph flashes and wind-ups exist; dedicated recovery frames do not).
- Regions II–V did not receive the Parish's visual pass (they did get grounding, shadows and fog).
- Prologue townsfolk are small 24×32 figures; a hand-drawn close-up pass would strengthen scenes 2–3.

---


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
