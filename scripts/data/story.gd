extends RefCounted
## All narrative text for THE LAST HYMN: memories, relics, abilities, NPC dialogue, bosses, endings.

const MEMORY_ORDER := ["mem_lullaby", "mem_rooftop", "mem_names", "mem_garden", "mem_tears", "mem_river", "mem_choir", "mem_bell"]

## Memories of Eda. Each plays a short vision when found; collecting all eight opens the third ending.
const MEMORIES := {
	"mem_lullaby": {"name": "The Lullaby", "region": "The Outskirts",
		"lines": [["eda", "It's the song for when the rain is too loud."], ["eda", "I hum it, and you hum it back. Then the rain gets quieter."],
			["ilyan", "Did it? Did it get quieter?"], ["", "He hummed it back. He does not remember if it worked. He remembers that she was there."]]},
	"mem_rooftop": {"name": "The Belfry Roof", "region": "The Belfry",
		"lines": [["eda", "When the big bell rings at dawn, I'm going to sing louder than it."], ["ilyan", "Nobody's louder than the bell."],
			["eda", "Then I'll be the first."], ["", "She was nine. She was right."]]},
	"mem_names": {"name": "The Names", "region": "The Crypt of Names",
		"lines": [["", "Mother's burial, in the year the voices failed. Half the mourners could no longer speak."],
			["eda", "Hollis. Mara. Old Benet. Tamsin..."], ["ilyan", "What are you doing?"],
			["eda", "Saying their names out loud. So somebody does."]]},
	"mem_garden": {"name": "Flowers for the Unnamed", "region": "The Hollow of Names",
		"lines": [["eda", "Every grave gets a flower. Even the ones with no name."], ["ilyan", "Why? They can't see them."],
			["eda", "Flowers are how the ground remembers out loud."], ["", "The pale flowers still grow there. The Warden never let anyone pick them."]]},
	"mem_tears": {"name": "The Jar", "region": "The Old Cistern",
		"lines": [["", "Ilyan cried for a month after Mother died. Eda followed him with a little glass jar."],
			["ilyan", "Stop it. It's stupid."], ["eda", "I'm keeping them for you. So when you're happy again, you don't lose the part of you that missed her."],
			["", "He laughed. It was the first time in a month."]]},
	"mem_river": {"name": "The Fare", "region": "The Flooded Machinery",
		"lines": [["osk", "Fare's a song. One each."], ["eda", "I'll pay for both of us. He sings flat."],
			["ilyan", "I do not."], ["", "She sang twice. The ferryman stopped rowing to listen."]]},
	"mem_choir": {"name": "The Audition", "region": "The Bell Gallery",
		"lines": [["", "The Underchoir, before it was dark. A tall man in red listened to her with his eyes closed."],
			["cantor", "Such a voice... it could carry a whole city's sorrow."], ["eda", "Is that good?"],
			["", "He did not answer. Ilyan remembers that he did not answer."]]},
	"mem_bell": {"name": "The First Dawn", "region": "The Spiral of Echoes",
		"lines": [["ilyan", "Make it stop, Father. Please. I can't— I can't keep missing her. Make it stop."],
			["aurel", "The Bell is ready. But it needs a voice that can hold everything. Everyone's grief at once."],
			["eda", "Then I'll hold it. You just keep the song, Ilyan. Promise you'll keep the song."],
			["", "The first dawn, the Bell rang. Ilyan forgot why he was crying. He kept the music box anyway. He never knew why."]]},
}

## Where a missing memory might be — vague on purpose, but enough to steer a search.
const MEMORY_HINTS := {
	"mem_lullaby": "On the road through the Parish Square.",
	"mem_rooftop": "Behind cracked stone, high in the Belfry.",
	"mem_names": "Behind a veil of faces in the Crypt of Names.",
	"mem_garden": "Above the Groves of Ash, out of an ordinary leap's reach.",
	"mem_tears": "Behind a veil in the Old Cistern.",
	"mem_river": "Among the flooded machinery of the Reservoir.",
	"mem_choir": "Above the hanging bells of the Underchoir.",
	"mem_bell": "On the Spiral of Echoes, beneath everything.",
}

const RELICS := {
	"relic_vessane_letter": {"name": "An Unsent Letter", "text": "\"To whoever reads this: I have lit four thousand, one hundred and twelve candles. I no longer know whose they are. I only know that if I stop, the dark will win the counting.\" — Sister Vessane"},
	"relic_tobiah_slate": {"name": "A Child's Slate", "text": "A slate covered in rubbed-out chalk. One name was pressed so hard it scratched the stone beneath: EDA."},
	"relic_grafting_knife": {"name": "Grafting Knife", "text": "A gardener's knife, worn to a sliver. Bind the living branch to the dead stock and both will bloom. Maelor tried it on himself."},
	"relic_ondrel_vial": {"name": "Unspilled Vial", "text": "A single tear sealed in reservoir glass. It has not dried in thirty years. It is still warm."},
	"relic_osk_ledger": {"name": "The Ferry Ledger", "text": "Fares paid, in the ferryman's hand: 'a lullaby — a hymn — a drinking song — a lullaby (twice, the girl paid for her brother).'"},
	"relic_cantor_score": {"name": "The Cantor's Score", "text": "Sheet music titled THE LAST HYMN. 'For a single voice, and the whole city.' In the margin: 'She must never stop.'"},
}

const UPGRADES := {
	"heart": {"name": "Heartstring", "text": "A string from an old lute, still taut. Your life grows by one note."},
	"pin": {"name": "Tuning Pin", "text": "A brass pin from the Bell's frame. You can hold one more Resonance."},
}

const ABILITIES := {
	"echo_step": {"name": "Echo Step", "text": "Your body remembers where it was a heartbeat ago.\nPress DODGE in mid-air to dash."},
	"toll_strike": {"name": "Toll Strike", "text": "Spend 1 Resonance with SPECIAL to send a wave of sound.\nIt rings Silent Bells, which open resonance gates.\nBuild Resonance by striking foes and parrying."},
	"rising_verse": {"name": "Rising Verse", "text": "A second breath of the song.\nPress JUMP again in mid-air."},
	"edas_melody": {"name": "Eda's Melody", "text": "You remember the whole song now.\nMemory Veils part before you."},
}

## NPC dialogue: first entry whose condition passes is used. Conditions:
##   "always", "first", "flag:x", "boss:id", "mem>=n", "has:item", "ability:a"
const NPCS := {
	"maud": {"name": "Maud, the Lamplighter", "entries": [
		{"if": "boss:abbess", "lines": [["maud", "The Sanctum's gone quiet. Sister Vessane used to help me trim the wicks."], ["maud", "I'll light one for her. I think I knew her. I think she was kind."]]},
		{"if": "flag:met_maud", "lines": [["maud", "Sixty-two now. I counted twice."], ["ilyan", "A girl. She hummed a tune like this one..."], ["", "Ilyan hums. The candle nearest Maud gutters, then flares."], ["maud", "...Funny. That one always does that. Go up to the Sanctum, pilgrim. The Abbess keeps every candle in Orvela. Maybe she kept one for your girl."]]},
		{"if": "always", "set": "met_maud", "lines": [["maud", "Another pilgrim. Mind the puddles — they remember your boots longer than I will."], ["maud", "I light a candle for every name I've lost. I don't know the names. Only how many."], ["maud", "Sixty-one tonight. Sixty-one people I loved and can't picture."], ["ilyan", "Doesn't that hurt?"], ["maud", "Not at all, dear. That's what frightens me."]]},
	]},
	"tobiah": {"name": "Tobiah, Keeper of the Slate", "entries": [
		{"if": "boss:warden", "lines": [["tobiah", "The Warden stopped shouting at the roots. It's quiet now."], ["ilyan", "His name was Maelor. He asked that you write it down."], ["tobiah", "M... A... E... There. He's real twice now. Same as you."]]},
		{"if": "has:mem_garden", "lines": [["tobiah", "You found the hollow! The flowers there are the oldest. A girl planted them."], ["tobiah", "The Warden told me she sang while she dug. He said it was the only time the orchard wasn't sad."]]},
		{"if": "flag:met_tobiah", "lines": [["tobiah", "The Warden lives up the canopy stair. He buried everyone the Bell made us forget."], ["tobiah", "He says if he lets go of the roots, they'll be forgotten twice. I think he's very tired."]]},
		{"if": "always", "set": "met_tobiah", "lines": [["tobiah", "Don't step on the flowers! Each one is somebody."], ["tobiah", "I write names on my slate. In the morning I don't know who they were — but they were real, because I wrote them."], ["tobiah", "What's yours?"], ["ilyan", "Ilyan."], ["tobiah", "I... L... Y... A... N. There. Now you're real twice."]]},
	]},
	"osk": {"name": "Osk, the Ferryman", "entries": [
		{"if": "boss:ondrel", "lines": [["osk", "Water's lower. First time in thirty years."], ["osk", "Something down there finally let itself cry. Strange. I feel lighter, and I don't know what I lost."]]},
		{"if": "flag:met_osk", "lines": [["osk", "I carried two children across, once. The girl paid twice."], ["osk", "Said the second song was for her brother, so he'd never have to sing alone."], ["osk", "...Your mask. She drew that tear on a scrap of paper for me. Said it was her brother's."]]},
		{"if": "always", "set": "met_osk", "lines": [["osk", "Fare's a song. Coin's no good down here — the water doesn't remember coin."], ["osk", "Every tear the Bell couldn't hold runs down to this place. Saint Ondrel keeps them, in the basin past the flood."], ["osk", "Or they keep her. Hard to tell anymore."]]},
	]},
	"wren": {"name": "Sister Wren of the Muted Choir", "entries": [
		{"if": "boss:cantor", "lines": [["wren", "*Wren opens her mouth. A single note comes out — thin, cracked, hers.*"], ["wren", "*She laughs without sound, and points to the crypt far above, where a sealed door waits.*"]]},
		{"if": "has:mem_choir", "lines": [["wren", "*She writes in the dust: EDA. SHE SANG THE HIGH PART. WE ALL FOLLOWED HER.*"], ["wren", "*She smiles. It looks like it hurts.*"]]},
		{"if": "always", "set": "met_wren", "lines": [["wren", "*The sister cannot speak. She touches her throat, then points toward the apse in the west.*"], ["wren", "*She writes in the dust with one finger: HE TOOK OUR VOICES TO MAKE ONE.*"]]},
	]},
	"aurel": {"name": "Aurel, the Bellwright", "entries": [
		{"if": "mem>=6", "set": "aurel_knows", "lines": [["aurel", "Pilgrim... let me see your face. That mask — the tear on it. Your mother painted that."], ["aurel", "...Ilyan?"], ["aurel", "I made the Bell so you would stop crying. And then I forgot why you cried. I forgot her. I forgot you."], ["ilyan", "She's down there, Father."], ["aurel", "She always was. Every dawn. Go to her, son. I could only ever build things. You remember."]]},
		{"if": "flag:met_aurel", "lines": [["aurel", "Past the veils, the Spiral. Past the Spiral, the Heart. Whatever sings there has been waiting a long time."], ["aurel", "Find the rest of what you've forgotten, pilgrim. I think it will matter, at the end."]]},
		{"if": "always", "set": "met_aurel", "lines": [["aurel", "You've the look of someone I ought to know. I made bells, once. One bell. The last one."], ["aurel", "It needed a voice. A clear one, that could hold everything."], ["aurel", "Do you know what it is to be asked for the thing you love most... and to say yes?"]]},
	]},
}

const SPEAKERS := {
	"ilyan": "Ilyan", "eda": "Eda", "maud": "Maud", "tobiah": "Tobiah", "osk": "Osk", "wren": "Wren", "aurel": "Aurel",
	"cantor": "The Cantor", "vessane": "Sister Vessane", "maelor": "Maelor", "ondrel": "Saint Ondrel", "hymn": "The Last Hymn", "": "",
}

const BOSSES := {
	"abbess": {"title": "SISTER VESSANE", "sub": "the Candle Abbess", "ability": "echo_step",
		"intro": [["vessane", "Another name for the dark. Kneel, child. Let me light you."]],
		"death": [["vessane", "So many candles... and I never knew whose."], ["vessane", "Light one... for me..."]]},
	"warden": {"title": "MAELOR", "sub": "the Grafted Warden", "ability": "toll_strike",
		"intro": [["maelor", "Off my graves! These roots are all that remember them!"]],
		"death": [["maelor", "Tell the boy with the slate..."], ["maelor", "...my name was Maelor. Have him write it down."]]},
	"ondrel": {"title": "ONDREL", "sub": "Saint of the Glass", "ability": "rising_verse",
		"intro": [["ondrel", "Every tear in Orvela runs to me. Will you add yours?"]],
		"death": [["ondrel", "Let it flow. Let them weep."], ["ondrel", "It is... lighter... than I feared."]]},
	"cantor": {"title": "THE THOUSAND-VOICED CANTOR", "sub": "Master of the Underchoir", "ability": "edas_melody",
		"intro": [["cantor", "You hear her too, don't you? My finest pupil. She sings for all of us."], ["cantor", "I will not let you silence her."]],
		"death": [["cantor", "I only wanted her voice heard by everyone..."], ["cantor", "Forgive an old man his choir."]]},
	"hymn": {"title": "EDA", "sub": "the Last Hymn", "ability": "",
		"intro": [["hymn", "...Who are you?"], ["hymn", "Why do you know my song?"]],
		"death": []},
}

const ENDINGS := {
	"keeper": {"title": "The Keeper's Silence",
		"lines": ["Ilyan set down his mask, and stepped into the Bell.", "At dawn, a girl woke on the steps of the Sunken Parish with no memory of how she came there.",
			"An old lamplighter gave her a candle. The girl hummed a tune she did not know she knew.", "Every dawn, the Bell still rings. It rings with a different voice now.", "No one remembers whose."]},
	"unsung": {"title": "The Unsung Dawn",
		"lines": ["The Resonance Blade struck the Bell's heart, and the Last Bell broke.", "Thirty years of grief came home at once. Orvela fell to its knees in the streets and wept.",
			"Maud read sixty-two names aloud. Tobiah's slate filled, and stayed full.", "Eda's voice went out with the Bell, like a candle at morning.",
			"Orvela wept for forty days. Then, slowly, it began to sing again.", "Every song but one. That one, Ilyan kept."]},
	"lullaby": {"title": "Lullaby",
		"lines": ["He did not raise the blade. He opened the music box, and hummed the part she had always waited for.", "She remembered. She sang the high part. He sang flat.",
			"The Bell did not break. It turned. Each dawn, now, it does not take — it gives back.", "One name each morning, so the city can bear to hold it.",
			"The first morning, the name was mine.", "— Eda"]},
}
