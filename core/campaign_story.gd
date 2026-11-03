class_name CampaignStory
extends RefCounted
## The campaigns' texts (docs/CAMPAIGNS.md §7): per campaign an opening and an ending, and per battle a
## briefing and a line after the victory. The realms of the gods are islands drifting on the winds of the
## upper sky; where two touch, their gods contest the land, and the defeated carry the journey onward.

const TEXT := {
	"long_winter": {
		"intro": "The realms of the gods float on the winds of the upper sky, each an island above its own people. This age the winds have turned. From the north a realm of ice and iron drifts towards Olympus, and where its shore grinds against Greek soil the olive groves freeze in a night.\n\nZeus will not wait for winter to reach his throne. He gathers the gods of Olympus and crosses the frost line into the land of the Æsir.",
		"outro": "The last hall of Asgard opens its doors. Odin, one-eyed and unbowed, meets Zeus at the threshold and does not reach for his spear.\n\n\"We did not come south to conquer,\" he says. \"Our island was pushed. Something drags the realms together, and my ravens saw where the pull is strongest: south, past the sea of sand, where a great river runs through the sky.\" The Norse gods set out to find it.",
		"battles": [
			["The frost has reached the shore where the Greek fleet lands. A ridge of snow-capped mountains cuts the coast in two, crossed by only two passes. Mountains cannot be crossed: lands on either side of them are not neighbours, however close they look.",
				"Thor's warband falls back into the snow. The coast is Greek again, and the first pass is open."],
			["Beyond the shore lies Ironwood, a forest so thick no army can march through it. Frigg and Odin hold the clearings between the trees. Their gods will fight each other as readily as you: let them.",
				"The clearings of Ironwood fall silent. Somewhere among the pines, a wolf howls at the sound of Greek bronze."],
			["The ice fields are split by crevasses, their floors lost in blue shadow. Your army holds the southern fields; the gods of Asgard hold the rest. Only the snow bridges between the cracks can be crossed.",
				"The crevasse fields are yours. Frost giants watch from the far ridge and do not come down."],
			["A blizzard rolls off the mountains of Jötunheim. In the snow you will see only your own lands and those beside them. Two ridges divide the valley into three, each joined to the next by two narrow passes.",
				"The blizzard breaks, and the valleys beneath it fly the colours of Olympus."],
			["Ginnungagap, the yawning void where the world began, splits this land from west to east. Two crossings span it. Three gods of the North hold their own corners, and you hold the fourth.",
				"Across the void the Greek line holds. Only Asgard itself remains."],
			["Asgard stands within a ring of mountains, entered by three gates. All three of its great gods await you inside and around the walls. Win here, and the North will listen.",
				"The gates of Asgard stand open. The Æsir lower their shields."],
		],
	},
	"two_lands": {
		"intro": "Odin's ravens were right. South of the sea of sand, a realm of gold and river-green drifts high in the sky, and every island near it is pulled in its wake. The Norse gods, humbled but not broken, take ship on the winds to learn why.\n\nThe gods of Egypt do not welcome travellers who come armed. Ra rises over the Nile, and the Two Lands prepare for war.",
		"outro": "In the Field of Reeds, where the blessed dead tend endless harvests, Ra's sun boat comes to rest. \"The pull is not ours,\" he tells Odin. \"Each dawn I sail east and feel it: a current in the sky, drawing us towards the land between the two rivers.\"\n\nThe Egyptian gods will go and see for themselves. Odin, who has seen enough war, wishes them well.",
		"battles": [
			["The Nile splits into the fingers of its delta before it reaches the sea. Each branch can be forded in one place only. Isis and Anubis watch the crossings.",
				"The delta is yours. The papyrus bends in the wind as your army passes."],
			["Beyond the green strip of the river lies the Red Land, a desert of dunes no army can cross. Ra and Ptah hold the gravel between the sand seas.",
				"The Red Land's oases fly your banners. The dunes keep shifting, indifferent."],
			["The Valley of the Kings lies between two dry gorges. You hold the southern cliffs, the gods of Egypt the rest. Each gorge can be crossed only where its walls have fallen.",
				"The valley's tombs are sealed again, untouched. Your army moves on."],
			["A sandstorm hides the land. You will see only your own lands and those beside them. The Nile runs through the middle, fordable in three places.",
				"The storm passes. Where the river was guarded, it is now yours."],
			["At the cataracts the Nile tumbles over granite and can be crossed in only three places. Three gods of Egypt hold the banks, and the desert presses in from both sides.",
				"The cataracts roar beneath your banners. Ahead lies the Field of Reeds."],
			["Aaru, the Field of Reeds, the paradise of the blessed dead, is laced with channels and fords. Ra, Isis and Ptah make their last stand here.",
				"The channels of Aaru run calm. Ra lowers his sun disc in greeting."],
		],
	},
	"between_rivers": {
		"intro": "Between the Tigris and the Euphrates lies a realm of reed marshes and walled cities, the oldest cities ever raised. Ra's sun boat follows the current in the sky to its shore, and finds the gods of Sumer and Babylon already armed.\n\nThey too have felt the pull, and they too suspect their neighbours. Only a war will settle who is to blame.",
		"outro": "Before the seventh gate of the underworld, Marduk meets Ra and offers him a clay tablet. On it the stars are marked as they were at the creation, and every realm of the gods is drawn where it first floated.\n\n\"They are all moving,\" Marduk says, \"and they move towards the east, beyond the mountains where the Ganga is born.\" The Mesopotamian gods march east with the tablet.",
		"battles": [
			["Eridu, the first city, stands where the river meets the sea. The river crosses the land with two fords, and a marsh guards its mouth. Swamps cannot be crossed.",
				"Eridu's temple of Enki opens its doors to you. The waters of the Abzu are calm."],
			["The reed marshes are a maze of water and green walls. Utu and Marduk hold the dry ground between them.",
				"The marsh Arabs' reed houses fly your banners. The herons return."],
			["Two great rivers run side by side through this land, each fordable in two places. You hold the western bank; Marduk holds the middle ground, Enki the east.",
				"Both rivers are yours. Between them, the fields turn green again."],
			["Dust blows off the desert of Akkad, and you will see only your own lands and those beside them. A river cuts the land in two, with dunes on either side.",
				"The dust settles over Akkad, and the land beneath it is yours."],
			["Uruk's walls were built by a king who sought to live forever. Two rivers, a marsh and the desert surround it, and three gods hold its quarters.",
				"Uruk is yours. Its walls, at least, will last forever."],
			["Ereshkigal's underworld has seven gates. Here they are four fords across an outer river and three paths through an inner marsh. Every god of the land waits within.",
				"The seventh gate opens. Even Ereshkigal inclines her head."],
		],
	},
	"ganga": {
		"intro": "Marduk's tablet points east, to a realm where snow-capped mountains feed a sacred river. The Mesopotamian gods cross the deserts in the sky and find the realm of the Ganga in the full rage of the monsoon.\n\nThe gods of India see an army at their door and rise to meet it.",
		"outro": "At the foot of Mount Kailash, Shiva opens his third eye and looks for a long time at the stars on Marduk's tablet.\n\n\"The current runs further than our mountains,\" he says. \"It runs through the Middle Kingdom, where the Jade Emperor keeps the register of heaven. If anyone knows its source, he does.\" The gods of India leave the monsoon behind and go north-east.",
		"battles": [
			["The Indus runs from north to south across the land, fordable in two places. Ganesha, remover of obstacles, guards the crossings.",
				"The Indus is crossed. Ganesha steps aside, a smile on his face."],
			["The monsoon forest grows too dense to march through. Vishnu and Shiva hold the clearings between the trees.",
				"The rain eases. The clearings are yours."],
			["The Western Ghats run along the coast, crossed by two passes, with a river flowing from them to the sea. You hold the coast; Shiva and Ganesha hold the plateau beyond.",
				"The Ghats are yours, and the river flows past your camps."],
			["The monsoon falls in sheets, and you will see only your own lands and those beside them. Two rivers in flood cut the Deccan into three bands.",
				"The rains pass. The Deccan steams in the sun, and it is yours."],
			["The Himalaya wall off the north, crossed by three passes, and the Ganga flows from them to the sea. Three gods of India hold the mountains, the river and the plains.",
				"The passes of the Himalaya fly your banners. Only Kailash remains."],
			["Mount Kailash stands at the centre of the world, and four rivers flow from it. Each can be forded in one place only. The gods of India make their stand around the holy mountain.",
				"The four rivers run peacefully. On Kailash, Shiva sets down his trident."],
		],
	},
	"middle_kingdom": {
		"intro": "The register of heaven is kept in the Jade Palace, at the centre of a realm of karst peaks, gorges and bamboo forests. The gods of India arrive with their questions, and find the Great Wall manned.\n\nThe Jade Emperor does not open his register to strangers. He opens it to those who have earned it.",
		"outro": "In the Jade Palace, the Jade Emperor opens the register of heaven. Every realm is written there, and beside each a line in red: the current that carries it.\n\nAll the lines run east, across the ocean, to a land of jungles and stepped pyramids, where time is counted in great cycles. \"The Maya count the days of the world,\" says Guanyin. \"Perhaps they know which day this is.\"",
		"battles": [
			["The bamboo sea rustles on every side, too dense to march through. Guan Yu and Nezha hold the open ground.",
				"The bamboo bends as your army passes, and does not break."],
			["The Yellow River winds across the land in great loops, fordable in two places. Guanyin and the Jade Emperor watch the fords.",
				"The Yellow River runs quiet. Its fords are yours."],
			["The Three Gorges split the land, their walls too steep to climb, crossed in three places. You hold the southern bank, Guan Yu and Guanyin the rest.",
				"The gorges are yours. Their echoes carry your victory upriver."],
			["Mist rises between the karst peaks, and you will see only your own lands and those beside them. The pillars of stone stand scattered across the land.",
				"The mist lifts. Every peak in sight flies your banners."],
			["The Great Wall runs across the north, its three gates guarded, and a river runs across the south. Three gods hold the wall, the river and the land between.",
				"The gates of the Great Wall stand open. The road to the Jade Palace is clear."],
			["The Jade Palace stands on a terrace ringed by a deep gorge, entered by three bridges. The gods of heaven await you there.",
				"The Jade Emperor rises from his throne and bows to his guests."],
		],
	},
	"jaguar_jungle": {
		"intro": "Across the ocean, a realm of jungle, sinkholes and stepped pyramids drifts at the end of the red lines. The gods of China cross the sky and land among the trees.\n\nThe Maya gods count the days, and they know this one: the end of a great cycle, when the world is unmade and made again. They will not let strangers interrupt it.",
		"outro": "On the road to Xibalba, the lords of the underworld stand aside, and Itzamna unrolls a codex of the cycles.\n\n\"The current is the turning of the cycle,\" he says, \"but it began in the east, across the ocean, at the crossroads where the Yoruba gods meet. Èṣù keeps the crossroads. Ask him which road the world is taking.\"",
		"battles": [
			["The land is pocked with cenotes, deep sinkholes of blue water. Like canyons, they cannot be crossed. Ix Chel and Huracan hold the ground between them.",
				"The cenotes reflect your banners. The rain god's offerings are left untouched."],
			["The Usumacinta winds through the jungle, fordable in two places. Chaak and Itzamna watch the crossings.",
				"The river is yours. The howler monkeys fall silent."],
			["The swamps of Petén swallow armies. You hold the dry ground to the south, Itzamna and Chaak the rest.",
				"The swamps are crossed, and the city beyond them opens its gates."],
			["Under the canopy, you will see only your own lands and those beside them. The jungle stands thick between the clearings.",
				"Light breaks through the canopy over your banners."],
			["The great ball court lies between two walls of jungle, open at the ends and in the middle. You hold the south; three gods hold the north and the two ends.",
				"The ball has passed through the stone ring. The game is yours."],
			["The road to Xibalba crosses two rivers and passes the mouths of the underworld. Every god of the Maya waits along it.",
				"Xibalba's lords bow. The cycle turns, and the world goes on."],
		],
	},
	"crossroads": {
		"intro": "Itzamna's codex points across the ocean, to a realm of savanna, sacred groves and great rivers, where every road meets at a single crossroads. The Maya gods follow it.\n\nAt Ile-Ife, where the world began, the Orishas see strangers on their roads. Shango's thunder rolls.",
		"outro": "At the crossroads, Èṣù laughs and takes the Maya gods' offering. \"Every road leads somewhere,\" he says. \"This one leads to the sea. Yemoja knows it well: the realms are being drawn towards the Great Ocean, where the islands of the Polynesian gods were fished from the deep.\"\n\nThe Yoruba gods take the road to the sea.",
		"battles": [
			["The Osun river runs past a sacred grove. The river can be forded in two places; the grove cannot be entered. Yemoja and Èṣù await you.",
				"The waters of the Osun run clear. The grove keeps its peace."],
			["Great domes of granite rise from the savanna, like Olumo Rock, where the people once took refuge. They cannot be crossed. Obatala and Shango hold the plain.",
				"The rocks stand where they always have, and the savanna around them is yours."],
			["The Niger makes a great bend, and you hold the land inside it. The river can be forded in three places. Shango and Yemoja hold the land beyond.",
				"The bend of the Niger is yours. Fishermen return to the river."],
			["The harmattan blows dust off the desert, and you will see only your own lands and those beside them. Groves and rocks stand scattered across the land.",
				"The harmattan dies down. The land beneath the dust is yours."],
			["Ogun's iron hills run in two ridges, each crossed by two passes, with a river between them. Three Orishas hold the hills.",
				"The forges in the iron hills go cold. Ogun sets down his machete."],
			["Two mountain ridges cross at the centre of the land, forming the crossroads. Their passes lie near the meeting point. Every Orisha waits there.",
				"Èṣù laughs at the crossroads. You chose the right road."],
		],
	},
	"great_ocean": {
		"intro": "At the edge of the sky, where the clouds meet the Great Ocean, lies a realm of volcanoes, lagoons and forests. Its islands were fished up from the deep by Māui's hook. Every realm in the sky is drifting towards it.\n\nThe Yoruba gods arrive on the tide. Tangaroa rises from the sea to meet them.",
		"outro": "On the hook of Māui, the last battle ends. Tangaroa, lord of the ocean, speaks for the gods of Polynesia.\n\n\"The islands of the sky were fished up from my ocean long ago, every one of them. Now the tide is rising, and it is calling them home.\" Māui smiles. \"Then let them come home together.\"\n\nThe nine realms settle side by side, an archipelago in the sky. The gods who fought across it are neighbours now, and the winds are calm.",
		"battles": [
			["The island rings a lagoon of turquoise water, with a channel out to the sea. Water cannot be crossed. Tangaroa and Mahuika hold the shore.",
				"The lagoon is calm. Your canoes rest on its shore."],
			["A volcano rises at the island's heart, and two rivers of lava run from it to the sea. Each can be crossed in one place where the lava has cooled.",
				"The fire mountain sleeps. Mahuika's fire burns low."],
			["Channels of the sea cut the island into four islets, joined by reefs. You hold the south-west; Tangaroa and Māui hold the north.",
				"The reefs are yours. The channels belong to the fish again."],
			["In the forest of Tāne, the trees hold up the sky, and you will see only your own lands and those beside them.",
				"The forest of Tāne stands as it always has. You walk out from under it."],
			["Lava flows from a volcano across the land, crossed in three places where it has cooled. Three gods hold the fields of black rock.",
				"The lava fields cool. On them, the first ferns grow."],
			["Māui's hook, the channel that fished up these islands, cuts the land in its curve. Every god of the Great Ocean waits for you.",
				"The hook of Māui is still. The tide has turned."],
		],
	},
}


static func intro(id: String) -> String:
	return TEXT[id]["intro"]


static func outro(id: String) -> String:
	return TEXT[id]["outro"]


static func briefing(id: String, i: int) -> String:
	return TEXT[id]["battles"][i][0]


static func victory(id: String, i: int) -> String:
	return TEXT[id]["battles"][i][1]
