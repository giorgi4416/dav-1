extends RefCounted
## CHAPTER REPLAY / TEST SELECT data. Each entry builds a self-contained in-memory state that matches
## the story at that point; it is played in Game's sandbox and is never written to the save slot.

const CHAPTERS := [
	{"id": "parish", "num": "I", "name": "The Sunken Parish", "room": "parish_outskirts", "spawn": "start"},
	{"id": "orchard", "num": "II", "name": "The Ashen Orchard", "room": "orchard_edge", "spawn": "edge_W"},
	{"id": "reservoir", "num": "III", "name": "The Glass Reservoir", "room": "reservoir_stair", "spawn": "vigil"},
	{"id": "underchoir", "num": "IV", "name": "The Underchoir", "room": "underchoir_descent", "spawn": "vigil"},
	{"id": "lastbell", "num": "V", "name": "The Last Bell", "room": "last_threshold", "spawn": "vigil"},
]

const BOSSES := [
	{"id": "abbess", "name": "Sister Vessane", "room": "abbess_sanctum", "stage": "parish"},
	{"id": "warden", "name": "Maelor, the Grafted Warden", "room": "warden_garden", "stage": "orchard"},
	{"id": "ondrel", "name": "Ondrel, Saint of the Glass", "room": "glass_basin", "stage": "reservoir"},
	{"id": "cantor", "name": "The Thousand-Voiced Cantor", "room": "cantor_apse", "stage": "underchoir"},
	{"id": "hymn", "name": "Eda, the Last Hymn", "room": "bell_heart", "stage": "lastbell"},
]

const FILMS := [
	{"id": "opening", "name": "The Man Who Remembers a Song"},
	{"id": "revelation", "name": "The Great Silence"},
]

const ORDER := ["parish", "orchard", "reservoir", "underchoir", "lastbell"]
const ABIL := ["echo_step", "toll_strike", "rising_verse", "edas_melody"]
const BOSS_ORDER := ["abbess", "warden", "ondrel", "cantor"]
const GATES := {"orchard": ["gate_parish_nave"], "reservoir": ["gate_orchard_groves"], "underchoir": [],
	"lastbell": ["seal", "gate_parish_crypt", "gate_underchoir_ascent"]}
const VIGIL_BEFORE := {"orchard": "abbess_sanctum"}

## Progress as it stands when the player first enters chapter `stage`.
static func base_state(stage: String) -> Dictionary:
	var k: int = max(0, ORDER.find(stage))
	var seen := ["opening"]
	var opened: Array = []
	for i in range(1, k + 1):
		opened.append_array(GATES[ORDER[i]])
	for i in k:
		seen.append("intro_" + BOSS_ORDER[i])
	if stage == "lastbell":
		seen.append("prologue")      # the revelation film is offered separately under FILMS
	return {
		"room": "parish_outskirts", "spawn": "start",
		"abilities": ABIL.slice(0, k), "bosses": BOSS_ORDER.slice(0, k), "verses": k,
		"memories": ["mem_lullaby"] if k > 0 else [], "flags": {"bell_hint": true} if k > 0 else {},
		"opened": opened, "seen_cutscenes": seen,
		"hp_max": 6 + min(k, 3), "res_max": 3 + min(k, 2), "flasks_max": 2 + min(k, 2) / 2,
		"vigil_room": "",
	}

static func chapter_state(c: Dictionary) -> Dictionary:
	var st := base_state(c.id)
	st.room = c.room
	st.spawn = c.spawn
	st.vigil_room = VIGIL_BEFORE.get(c.id, c.room if c.spawn == "vigil" else "")
	return st

static func boss_state(b: Dictionary) -> Dictionary:
	var st := base_state(b.stage)
	if b.id == "abbess":
		st.memories = ["mem_lullaby"]
		st.flags = {"bell_hint": true}
		st.opened = ["gate_parish_nave"]
	st.room = b.room
	st.spawn = "vigil"
	st.vigil_room = b.room
	return st

## Debug TEST SELECT: any room, with the progress of the region it belongs to.
static func room_state(room_id: String) -> Dictionary:
	var Rooms = load("res://scripts/data/rooms.gd")
	var region: String = Rooms.ROOMS[room_id].region
	var st := base_state(region)
	st.room = room_id
	st.spawn = "vigil"
	st.vigil_room = room_id if "C" in "".join(Rooms.ROOMS[room_id].rows) else ""
	return st
