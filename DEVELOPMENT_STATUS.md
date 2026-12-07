# DEVELOPMENT STATUS — THE LAST HYMN
**VERSION: 4.3 — THE LAST HYMN — HAND-DRAWN CINEMATICS**

## 4.3 — what changed (HAND-DRAWN CINEMATICS)
Every cinematic film was redrawn as traditional 2D animation; the story, characters, words and events are unchanged.
- **Production method (`tools/drawn`):** each character, hand and background is drawn from authored control points
  (smoothed curves, hand-cut edges), painted at 3x and reduced, and lit low-key (figures mostly in shadow, shaped
  by rim light) with a limited palette per shot. Movement is animated as **key drawings with eased in-betweens at
  12 drawings a second**; held drawings are stored once. Each shot is a stack of painted background + animated
  layers, exported as sprite sheets + `film.json` (`python3 tools/drawn/build.py <film>`; `--draft` for a quick look).
  No interpolation of still images, no zoom-on-a-picture shots, no 3D.
- **Player:** `scripts/cinematic/drawn_player.gd` (shots, cuts / dissolves / dips to black, captions and sound cues
  on each shot's clock, 384x216 picture centred with black masks), `drawn_film.gd` (full-screen film + Skip).
- **The Great Silence** (`revelation.gd`, 8 shots, 75 s): the lamplighter, the dead under the shroud, Aurel striking
  the Bell, the Bell at dawn, the veiled woman's tear, Eda humming to Ilyan in the attic, the music box, Ilyan alone.
- **The three endings** (`ending_drawn.gd`): The Keeper's Silence (5 shots, 47 s), The Unsung Dawn (6 shots, 57 s),
  Lullaby (5 shots, 51.5 s). Each with its own score and the `Story.ENDINGS` lines; then the title, and the credits
  roll over the last drawing. Skip goes to the credits; a tap in the credits returns to the title.
- **The eight memories of Eda:** each is now one drawn, animated shot (`assets/drawn/mem_*`) shown in the World while
  the memory's own dialogue is spoken over it; each has a looping element (rain, voice, motes, oar, tears) so it never
  becomes a still. `MemoryStage` remains only as a fallback if a drawn memory is missing.
- The opening stays in the World (the pilgrim waking in the rain); boss intros/defeats stay in-world, unchanged.
- Removed unused scripts: `opening.gd` + `scenes/opening.tscn`, `prologue.gd`, `ending_film.gd`, `story_frames.gd`,
  `ending_frames.gd`. Main menu and gameplay systems untouched. Exports now include `*.json` (film data).
- Tests updated for the drawn films and the in-world opening (menutest, cinetest, autotest).

## 4.3 — tests actually performed
Headless Godot 4.3 on Linux (xvfb + OpenGL for captures), run one at a time:
- **cinetest 99/99 (English) and 99/99 (Georgian):** every memory shows its drawn shot, keeps animating while
  every line is spoken, and is freed afterwards; a memory can't hurt the player; cancel and relive work; each
  ending plays every drawn shot and every epilogue line in order, then the title and credits; Skip goes to the credits.
- **autotest 109/109** (keeper, unsung, lullaby; lullaby also in Georgian): the in-world opening, then the full road.
- **menutest 47/47** (title, bell sequence + skip into the in-world opening, Chapter Replay isolation, *The Great
  Silence* replayed as the drawn film and at the Last Threshold) · **doors 57/57** · **checkpoint 38/38** ·
  **bossrespawn 80/80** · **sweep 104/104**.
- Engine captures of *The Great Silence* and all three endings checked frame by frame; all 26 film captions have
  Georgian text. Android release APK exported (36 MB; all 12 drawn films included).

## 4.3 — honest limits
- The drawings are made by code-driven hand-authored shapes, not by a human animator. They are consistent and
  animated, but simpler than a professional studio's painted animation; faces and hands are stylised.
- Nothing was tested on a real Android device; capture and tests ran headless / under xvfb on Linux.
- Sound effects inside films are cued but were not audible in the headless captures (dummy audio driver).


## 4.2 — what changed (VISUAL, CINEMATIC, LEVEL DESIGN & GAMEPLAY OVERHAUL)
Blasphemous was used as a *quality bar* only (readability, weight, mood). No characters, art, assets,
animations or layouts were taken from it; everything below is drawn by our own generator (`tools/art/gen_v42.py`).
The main menu was deliberately **not** changed.

### Locations — art direction per region
- **Materials per region** (new tileset rows): Parish ashlar, Orchard loam & roots, Reservoir slab with verdigris,
  Underchoir carved stone, Last Bell slate. Solid ground now has *depth* (edge → inner fill → deep fill) instead of
  one repeated tile, and each region has its own platform style and surface crown (grass, moss, algae, wax, frost).
- **Painted room backdrops** generated *from each room's real geometry* (`assets/v42/rooms/<room>_back/_front.png`):
  columns and arches placed between the walls, lancet windows with light shafts, ossuary niches, culverts/pipes and
  water lines, frescoes, bell wheels and ropes, name-tag strings in the orchard; baked ambient occlusion and lamp glow.
  Exterior rooms get gabled parish houses (a few lit windows) or orchard trunks with crowns and ribbons.
- **Nothing floats any more**: every one-way platform gets a support chosen from its surroundings — a bracket into
  the nearest wall, chains/ropes to the ceiling, masonry piers (Parish), iron struts (Reservoir), or a forked dead
  tree (Orchard exterior). Roots, drips and cobwebs hang under ledges.
- **New parallax backgrounds** for all five regions (dithered skies, silhouettes with depth), a **foreground strip**
  per region that scrolls faster than the camera, region-tinted **ambient motes** (ash, spores, droplets, dust),
  slowly breathing light shafts.
- **Memory Veils** are now a shader curtain of drifting mist and half-formed faces with rising motes, instead of
  tiled checker sprites.
- **Guardian arenas are set pieces**: the Abbess's rose window and candle tiers; the cracked glass dome and shard
  chandeliers of the Glass Basin; organ pipes and choir stalls in the Cantor's apse; bronze ribs and inscribed rings
  in the Heart of the Bell; a colossal dead tree and gateposts in the Warden's garden.

### Combat feel
- Every attack has its **own trail** (silver first cut, rising blue second, wide white-gold finisher with ground
  dust, full aerial spin, upward arc, gold heavy blow with an inner arc and floor bursts, double thrust riposte).
- **Anticipation squash** before big blows, **per-attack hit-stop** (light 0.04 s → heavy 0.095 s → riposte 0.13 s),
  **directional sparks** in the trail colour on contact.
- Enemies react to hits: burst away from the blow, a scale punch and a small positional shove (heavily armoured
  enemies barely move), faster hit-flash recovery so the flash reads as an impact, not a tint.

### Guardians
- Each guardian has a **signature colour** (Abbess amber, Warden green-bone, Ondrel cyan, Cantor crimson,
  the Last Hymn pale violet) used by its telegraphs, eruptions and intro.
- **Readable telegraphs**: a star glint at the head — **gold = parryable, red = must dodge** (per-attack table) —
  plus particles gathering inward in the signature colour. Ground warnings are pulsing light columns with a floor
  glyph that quicken three times before the strike. Eruptions throw signature-coloured bursts, grit and a small shake.
- **Directed intros**: on the first encounter the camera reveals the arena, then pushes in to the guardian; the
  awakening flashes in its colour with impacts and ceiling dust.

### Cinematics
- Every film and in-world cutscene was replayed and captured (cinetest, EN + KA). The eight memories were judged
  already distinct (own setting, palette, staging) and kept.
- **Finale redrawn**: Eda's close-up (hair framing the face, softer jaw, sorrowful brows, rim light, tears, the
  dissolve), the meeting hands (sleeve folds, bandage, a hand made of light), and the dawn town (sun rays, clouds,
  belfry, birds, timber-framed houses with smoking chimneys and only a few lit, framed windows, the parish steps).

### Bugs fixed in 4.2
- Region title card, toasts and hints could **stack on top of a guardian title card** → title cards now clear HUD
  overlays first (`hud.clear_overlays()`).
- Platforms visibly **floating in air** in every region → supports (above).
- Reservoir metalwork read as noisy orange rust → verdigris palette, darker chains.
- Parish exterior houses read as modern buildings → gables, chimneys, sparse lit windows.
- Dawn town in the finale read as apartment blocks → timber framing, sparse framed windows.
- During development: a typed-variable parse error in `boss.gd` (would have broken every guardian) and an early
  return on skip inside the boss intro (would have skipped `end()`) were caught by the suites before commit.

## 4.2 — tests actually performed (headless Godot 4.3 on Linux / xvfb + OpenGL for screenshots)
| Suite | Result |
|---|---|
| autotest (EN) / autotest lang=ka | 110/110, 110/110 |
| bossrespawn | 80/80 |
| checkpoint | 38/38 |
| menutest | 48/48 |
| cinetest (EN) / cinetest lang=ka | 115/115, 115/115 (+ captured: all 8 memories, keeper ending) |
| sweep (every room: enemies, interactables, pickups, camera) | 104/104 |
| doors | 57/57 |
| tools/world/reachability.py | ALL REACHABLE |
| roomshots / combatshots / bossshots (new capture tours) | screenshots reviewed by eye |

Note: `bossrespawn` and `checkpoint` share the save file; run them **one at a time** (in parallel they overwrite each
other's save and report false failures — this happened once during 4.2 QA and both passed when rerun serially).

## 4.2 — remaining / known issues & testing limitations
- **No real-device testing.** Nothing was run on a Galaxy S23 or any phone. Performance of the new painted
  backdrops, shaders and particles on device is unmeasured; all checks were headless or under a virtual X server.
- Screenshots were judged by me from captures; there was no human playtest of feel (hit-stop, trails, telegraphs).
- The `roomshots` tour can fall into the orchard_hollow pit while walking (a tour-script artifact, not a game bug);
  objective text in test captures can be stale because the tours reset state.
- Close-ups remain expression frames rather than frame-by-frame animation; Eda's forehead highlight is slightly
  patchy and the closed-eye frame is simple.
- Godot still prints "1 resources still in use at exit" in some test runs (no effect in play).
- The Georgian translation is still not proofread by a native speaker.

---

## 4.1 — what changed
### Errors fixed (found by running every suite and reading every log line)
- **Shot system crash:** `film.gd` assigned a freed layer node to a typed variable before checking it ("Trying to
  assign invalid previously freed instance", every frame) whenever a shot removed one of its own pictures. Fixed;
  dead layers are pruned. The same pattern in the new memory stage is guarded the same way.
- **Skipped films kept running:** after Skip, a film's script resumed when the scene left the tree, and in *The Great
  Silence* the rest of the film raced through its shots during the skip fade. Every film now returns right after each
  wait once skipped (`if _skipped: return`), so nothing runs or waits on a scene that is being replaced.
- **Stuck memory overlay:** enemies kept attacking while a memory vision held the controls. A death or room reload
  then cancelled the cutscene underneath a vision that never closed. Now the pilgrim **cannot be hurt while a
  cinematic holds the controls** (hits and hazards), the dialogue box can be aborted, and a cancelled vision is
  cleared completely. Found by the real-time screenshot run; covered by cinetest.
- **Focus errors on the title** ("grab_focus: !is_inside_tree", "can't grab focus") during the bell sequence: a
  guarded `_safe_focus` is used everywhere. The menu itself is unchanged.
- **Audio still in use at exit:** EXIT (and every test) now goes through `Game.quit_game()`, which saves settings,
  stops and releases every audio player (including a film's own score) and gives the mixer a moment before quitting.
- The old ending scene script (`scripts/ending.gd`) was removed; `scenes/ending.tscn` now runs the new film.

### Memories of Eda — rebuilt (`scripts/cutscene/memory_stage.gd`, art `tools/art/gen_v41.py`)
Each of the eight memories is now a small staged film instead of a flat colour stage with two tiny sprites:
- **its own painted setting in three parallax layers** (far / mid / near, 560×240), moved by a slow virtual camera
  with a hand-held breath: the attic in the rain (Lullaby), the Belfry roof at dawn over the city (Belfry Roof),
  a burial in grey rain with hooded mourners and the open grave (Names), the hollow of unnamed graves with pale
  flowers (Flowers for the Unnamed), the kitchen in late sun with a black ribbon (The Jar), the ferry at dusk with
  lanterns on the water (The Fare), the Underchoir in its bright years with candles and a high window (The
  Audition), and the foundry tower with the new Bell at the first dawn (The First Dawn);
- **animated children**: a new standing rig for Eda and Ilyan (stand, walk, sing with rising notes, speak, plant,
  holding the glinting jar, crying, looking up, reaching) plus the existing sitting rig; figures inside memories
  (the ferryman rowing, the tall man in red, Father with his hammer, swaying mourners);
- **choreography that follows the words**: the dialogue box now emits `line_started`, and every line triggers its
  own beat (camera push, pose, light, particles): the rain quiets in the Lullaby, each name Eda says rises as a small
  light, the ferryman stops rowing to listen, the candles dip when the man in red does not answer, Eda walks to the
  Bell and turns to light at the first dawn;
- breathing candle and window light, rain / dust / petals / glints / sparks, the memory theme instead of ducked
  region music, a fade in from warm white, and a dissolve into motes at the end. The room's music returns after.
- Dialogue text, order and meaning are unchanged; nothing is revealed earlier than before.
- **New: Pause > Memories > "Relive this memory"** plays any found memory again (not during fights or cinematics).

### The final cinematic — one film, three endings (`scripts/cinematic/ending_film.gd`)
Replaces the old static tableau (stopped sprites over a scrolling background). About 90 s per ending, on the shot
system, with **a new score for each ending** (`music/ending_keeper|unsung|lullaby.ogg`, timed to the shots):
- **I. The Heart (all endings):** inside the Bell: turning rings of song, bronze ribs, floating shards; Eda singing
  alone; close-ups of Eda (new 160×120 face: eyes closed singing, opening, tears, a small smile, singing the high
  part, dissolving) and of the masked pilgrim; two hands reaching across the dark until the fingertips touch.
- **II/III The Keeper's Silence:** he walks to her; close-up as the mask comes away (new unmasked face: eyes closed,
  a tear, calm); seen from behind he walks into the growing light while her spectral form thins into one warm light
  that falls toward the city; white; her face in tears, then a small smile. Dawn on the Parish steps (new painted
  dawn city): a girl wakes, Maud's candle passes to her, she hums; the far Belfry rings with a different voice.
- **The Unsung Dawn:** Eda's tears; the charge and strike; the Bell's inside **splits in two and shatters into
  bronze shards**; her singing face dissolves like light; one candle in the dark goes out. Dawn: the city weeping
  on the steps (townsfolk weep/kneel), Maud and Tobiah with sixty-two names rising as lights, the candle going out
  at sunrise; forty days later the same street standing and singing; and the pilgrim alone with the music box.
- **Lullaby:** the music box opens (the hummed melody is deliberately a little flat); she opens her eyes, smiles,
  sings the high part; the Bell's rings **turn** and gold lights rise out of it; the hands meet and hold. Dawn on the
  Belfry roof (the setting of her rooftop memory): brother and sister, she human again, singing at sunrise.
- Captions are exactly `Story.ENDINGS` lines, in order (already translated). Title card (logo + ending name), then
  **the credits roll over the living final scene**. Skip goes to the credits (not past them); a tap there returns
  to the title. Choices, conditions (Lullaby needs all eight memories) and lore are unchanged.

### In-world cinematics
Guardian intros and defeats, ringing the great bell and the final choice now close a vignette around the subject;
a guardian's last blow lands in a short slow-motion beat with a flash and rising motes; the final choice starts
with a slower approach and memory-motes around the camera (now placed relative to the camera, so they appear in
any room). The world camera is not zoomed (the backgrounds are screen-space parallax and would mismatch).

## 4.1 — tests actually performed (headless Godot 4.3 on Linux, real physics, input events)
- **New `-- cinetest`: 115/115 English, 115/115 Georgian.**
  - every memory individually, through the same call the pickup uses: stage built with three paintings and animated
    actors, the camera moves with the lines, every line staged, plays to the end, control returns, stage freed;
  - no damage while a memory plays; cancelling a memory mid-way cleans up; Relive from the pause journal;
  - **all three endings from the real final choice** in the Heart of the Bell (all three options offered with eight
    memories): the right film and score, every epilogue line shown in order, every planned shot played, credits roll
    and name the ending, return to the title, sandbox closed; Skip goes to the credits and nothing overwrites them;
  - the main save file is unchanged by the whole suite.
- Full playtest `-- autotest`: **110/110** English, **110/110** Georgian, and 110/110 each with `ending=keeper` and
  `ending=lullaby` (the default run takes the Unsung ending).
- **menutest 48/48** (the title menu, bell sequence, films, Chapter Replay isolation: the menu is intact) · doors
  57/57 · sweep 104/104 · checkpoint 38/38 · bossrespawn 80/80 · progression solver ALL REACHABLE · translations
  378/378 (one new string, "Relive this memory").
- **Screenshots at the S23 resolution (2340×1080 → 468×216 ×5), reviewed by eye:** each memory at three moments
  (English, and Georgian after the fix), all three ending films at 14 moments each plus credits (English), the Keeper's
  ending in Georgian (captions fit in two lines). Fixes made from what the screenshots showed: a too-strong vignette and
  an over-bright white in the memories, a rotation that showed the edge of the Bell's ring layer, two camera moves
  that pushed characters under the letterbox, and the stuck vision described above.
- **Not tested on a physical Galaxy S23** (no device here). Sound was checked by level analysis of the rendered
  scores, not by listening on a phone. Frame rate on the device is not measured.

## 4.1 — remaining / known issues
- The close-ups (Eda's and Ilyan's faces, the hands) are **expression frames, not frame-by-frame animation**: they
  change expression on the beat and breathe slightly, while the camera, light and particles move. The wide shots and
  memories use animated sprites. The art is procedural pixel art from my pipeline, not hand-painted.
- The pilgrim's in-game sprite still wears the mask in the Lullaby epilogue and in the Heart wide shots; only the
  Keeper's close-up shows him unmasked (as that ending says he sets the mask down).
- Exit-time warnings remain in some *test* runs: a few Tween / coroutine objects in `menutest`, and pending guardian
  coroutines plus their scripts in `autotest`. Both suites force scene and room changes in the middle of
  transitions or guardian death sequences, which normal play cannot do (exits and damage are blocked while a
  cinematic runs). The player-facing paths (EXIT, credits, film skip, every memory, every ending) quit or change scene
  without these warnings in cinetest.
- The Georgian translation is still not proofread by a native speaker.

---

## 4.0 — what changed
### Title screen (new)
- A ruined cathedral built from **parallax layers**: far vault and great stained-glass window, a mid layer of
  cracked pillars, torn banners, broken arches and rubble, and a dark foreground frame. Around these are
  candelabra with flickering light, slowly sweeping god-rays, drifting fog, falling dust and rising embers.
  The camera drifts very slowly the whole time.
- The **Mourning Bell** dominates the screen: 176×196 px with an engraved band of faceless mourners, an
  invented-script inscription, a crack, a wooden yoke with iron straps, chains, and a rope hanging from a
  lever. It hangs as a damped pendulum, so it is never perfectly still.
- Menu items: **CONTINUE · NEW GAME · CHAPTER REPLAY · SETTINGS · CREDITS · EXIT** (plus TEST SELECT in debug
  builds). Each has a selection bar, a warm glow that glides to the focused item, a select sound, a golden press
  pulse and haptics. CONTINUE is greyed out without a save. Panels open with a short fade-and-scale.
  Touch, keyboard and gamepad all work, and Android Back closes panels. A left-side shade keeps the text readable.
- The title lettering is new pixel art in both languages (`assets/v4/title_small_*.png`).
### NEW GAME: ringing the bell (new)
The music withdraws and the camera closes on the bell. The pilgrim's arm, in a ragged indigo sleeve with a
bandaged hand, rises from the lower foreground, closes on the rope and pulls. The bell swings with weight
(physical pendulum): a huge toll with a choir sting, golden rings of sound, dust from the vault, a shudder in
the stone, a warm flash and haptics. The camera then rises into the bell's light, which fades from gold to black
into the opening film. **Skip** is available at any moment (button or Android Back). The bell sound and choir
are new and synthesized (`sfx/bell_pull`, `sfx/rope_creak`).
### Opening film — "THE MAN WHO REMEMBERS A SONG" (new, ~78 s, `scenes/opening.tscn`)
1. **Silence:** black, wind, a metallic sound, a faint melody, breathing. A ruined hall resolves slowly out of
   darkness under a shaft of moonlight from a collapsed vault, while the camera eases back.
2. **The stranger:** close-ups of his face (ceramic half-mask with a painted tear; one human eye that opens,
   looks down, looks up and blinks), then his bandaged hands and the broken music box. Captions: "...where am I?",
   "These hands... these clothes. Whose are they?", "I don't remember anything."
3. **The box plays:** a few notes, and the lid lifts with golden notes rising. A memory floods in as amber light:
   a girl's silhouette singing (her face never shown), a reaching hand, the melody hummed by a voice, a heartbeat
   cut back to his wide eye. Then the memory flickers and tears into motes.
4. **He rises:** he stands, gathers the box and blade ("It is the only thing I have. I will follow it."). The
   camera moves behind him and he walks down a receding nave whose arches slide past toward a far light. One
   toll, then the title **THE LAST HYMN** and the subtitle **ONLY HER SONG REMAINED.**
- Built on a reusable **shot system** (`scripts/cinematic/film.gd`): 2.5D parallax layers driven by a virtual
  camera (pan, zoom, depth), cuts through black, flashes, shake, letterbox, captions and Skip. Every beat is
  locked to the score's clock, with frame time as a floor so the film can never freeze if a device's audio
  clock stalls. Original score `music/opening.ogg`.
- **It does not reveal how Ilyan lost his memories.** His in-world first words no longer name Eda:
  "That song... someone sang it to me." / "I can't remember her face. I can't remember anything." /
  "But the song is still here. I will follow it."
- The old prologue (Orvela, the Great Silence, the Bell, Ilyan & Eda, the last memory) explains the memory loss,
  so it became the later revelation film **"The Great Silence"**. It plays once, on first arrival at the
  **Threshold of the Last Bell**. The World then resumes there from memory, with nothing saved by the detour.
### CHAPTER REPLAY (new)
- **Chapters I–V** (Sunken Parish, Ashen Orchard, Glass Reservoir, Underchoir, Last Bell). Each restarts from its
  beginning with the abilities, guardians, verses, gates and memories the story would have at that point
  (`scripts/data/chapters.gd`).
- **Guardians:** each of the five can be fought alone, starting at its arena Vigil.
- **Films:** The Man Who Remembers a Song, and The Great Silence once seen.
- **Unlocks** are stored separately (`user://hymn_unlocks.json`) and only grow from the real game. Players
  coming from 0.3.x get everything their save already reached. Locked entries are shown greyed out with "locked".
- **Isolation:** replays run in an in-memory **sandbox**. `Game.save_game()`/`delete_save()` do nothing there, so
  autosave, Vigil rest, death and app backgrounding cannot write the slot. Returning to the title ends the sandbox,
  and CONTINUE loads the real pilgrimage. A toast in-game says "CHAPTER REPLAY — progress here is not saved."
### TEST SELECT (debug builds only)
Any region, any guardian, **any room or checkpoint (Vigil)** with that region's progress, and both films. It uses
the same sandbox and never touches the save. It is hidden in release builds (`OS.is_debug_build()`), so the
shipped APK does not show it.
### Georgian typography (fixed)
- GNU Unifont is gone. Georgian now uses **DejaVu Sans** (natural Mkhedruli letterforms; free licence in
  `assets/fonts/DEJAVU_LICENSE.txt`), subset to Latin + Georgian (58 KB). It renders **at 11 px without
  antialiasing**, so it stays crisp and pixel-aligned and matches the cap height of the 10 px English font. The
  hierarchy is the same, with 20 px for large headings.
- All layout fixes made for the oversized Unifont were removed or reduced to near-English values: dialogue box,
  choices, pause column, settings rows, Skip buttons, film captions (one line again), overlays. A baseline nudge
  aligns drawn HUD text with the bitmap font.
- The Georgian title is redrawn from DejaVu Bold pixel glyphs (`title_ka.png`, `title_small_ka.png`).
- 36 new strings translated (menu, Chapter Replay, film captions, awakening lines, credits): **377 / 377
  translated, 0 missing**. The Georgian screenshot run finds **0 untranslated strings** on 18 screens.
### Checkpoints — the Vigil shrine (redesigned)
A gothic reliquary: twin columns, a pointed canopy and a small bell in the niche.
- **Dormant:** cold grey stone and a blue ember.
- **Kindling:** a 10-frame activation (a column of light blooms) with a new sound (breath of air, a flame catching,
  a rising bell chord and choir), sparks, rings, a flash and haptics.
- **Lit:** a flickering candle and orbiting motes.
- **The current respawn Vigil** also breathes a warm halo.
Low ceilings get a 75 % shrine automatically. Function is unchanged: Rest/Leave, kindle-to-save, auto-kindle in
arenas.
### Combat and feel
- A crisp **slash crescent** follows every sword swing (gold for heavy blows and ripostes; rotated for upward
  strikes), and an **impact ring + spark star** with a new impact sound marks every landed blow.
- Guardian **phase changes** release a ring of force, debris, a hit-stop and a flash. **Guardian deaths** send out
  three expanding rings.
- Squash and stretch: on take-off and on hard landings.
### Audio (new, all synthesized in `tools/audio/gen_audio.py v4()`)
Opening score, cathedral menu theme, rope creak, the bell pull with choir, Vigil kindle, impact, whoosh, menu select.

## 4.0 — tests actually performed
All suites drive the real game with input events / real physics (headless Godot 4.3 on Linux):
- **New `-- menutest`: 48/48.** It covers:
  - menu items and order; TEST SELECT shown only in debug; CONTINUE disabled without a save;
  - cathedral layers, camera drift, every panel opening and closing;
  - locked chapters for a fresh player;
  - the bell sequence (arm appears, camera approaches, rope pulled, bell swings and stone shudders), handing over
    to the film, and its **Skip**;
  - film clock and **Skip** into the world; the awakening; no revelation at the start;
  - **Chapter Replay isolation**: start Chapter II, check the state, add an ability, autosave, save, die. The save
    file stays **byte-identical**, leaving ends the sandbox, and CONTINUE restores the real progress at the real
    Vigil;
  - guardian replay (Sister Vessane) and film replay return to the title with the save untouched;
  - the revelation film at the Last Threshold, the World resuming there, and its unlock;
  - the Vigil shrine dormant, kindle and lit states plus the halo;
  - the live switch of the title menu to Georgian.
- **Full playtest (`-- autotest`): 110/110 English, 110/110 Georgian** (updated for the opening film). It also
  checks that the Great Silence is not shown at the start.
- Doorways 57/57 · room sweep 104/104 · final-checkpoint suite 38/38 · guardian respawn 80/80 · progression
  solver ALL REACHABLE · translations 377/377.
- **Screenshot runs at the S23 resolution (2340×1080 → 468×216 ×5)**, reviewed by eye: title, Chapter Replay,
  Test Select, Settings, Credits, the bell sequence frame by frame, 21 frames of the opening film, the awakening,
  in **English and Georgian**, and 18 Georgian gameplay screens.
- **Not tested on a physical Galaxy S23** (no device available here). Touch input is exercised through emulated
  touch/mouse events and the existing multi-touch tests, not real fingers. Frame-rate on the phone is not measured.

## 4.0 — remaining / known issues
- The new art is procedural pixel art made by my pipeline, not hand-painted. The close-ups (face, hands) and the
  memory silhouette are deliberately stylized and simple; a human pixel artist could take them much further.
- Player, enemy and guardian **sprite sheets were not redrawn** in this version. 4.0 adds feedback on top of
  them: slash arcs, impacts, squash and stretch, phase and death effects. A full per-frame redraw of every
  character animation is still open work.
- Environment art for the five regions is unchanged apart from the new shrine; consistency was checked in the
  screenshots but no region was repainted.
- The arm in the bell sequence is aligned to the rope by a computed screen position. On unusual aspect ratios
  (much taller or narrower than 19.5:9) the hand may sit a few pixels off the rope.
- The Georgian translation has still not been proofread by a native speaker.


---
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
