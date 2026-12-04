class_name CampaignCatalog
extends RefCounted
## The campaigns (docs/CAMPAIGNS.md): eight in a chain, each fought in the enemy's realm, each of six
## battles on designed boards. The texts are in CampaignStory; the boards, baked from the recipes here
## by tools/bake_campaign_maps.gd, in campaigns/maps/.
##
## A battle: {name, rivals: [[primary, secondary], ...] (gods of the enemy pantheon), level (the computer
## players' level on Normal: 0 Novice, 1 Warlord, 2 Strategist), features (the board's obstacles, see
## MapGenerator.generate_designed and docs/CAMPAIGNS.md §5.1), and optionally anchors (where each side's
## region starts, the player first, as [u, v]), size (instead of BATTLE_SIZES: the Epic finale), sites
## (holy sites at chosen places, [{kind, at: [u, v]}], see tools/place_campaign_sites.gd) and ages (a
## shorter calendar, Ages.plan)}. Its size, board, starting lands and fog follow from its place in the
## campaign (BATTLE_SIZES, battle_grid, battle_regions, battle_fog). The mythic mechanics in play follow
## from the campaign's place in the chain (Mechanics.rules_for_campaign, docs/MECHANICS.md §12).

const BATTLES := 6
const BATTLE_SIZES := ["small", "small", "medium", "medium", "large", "large"]
## Where the six medallions stand on the campaign's map (0..1 across and down the picture), unless the
## campaign says ("nodes": on the landmarks of its painted map).
const NODES := [[0.1, 0.74], [0.27, 0.42], [0.44, 0.68], [0.6, 0.34], [0.76, 0.62], [0.9, 0.28]]
const DIFFICULTIES := ["Easy", "Normal", "Hard"]

const CAMPAIGNS: Array[Dictionary] = [
	{"id": "long_winter", "title": "The Long Winter", "player": "greek", "enemy": "norse",
		"nodes": [[0.12, 0.8], [0.2, 0.62], [0.45, 0.63], [0.5, 0.28], [0.7, 0.5], [0.82, 0.21]],
		"battles": [
		{"name": "The Frozen Shore", "rivals": [["thor", "tyr"]], "level": 0, "features": [
			{"kind": "mountains", "path": [[-1.4, -0.15], [-0.4, 0.15], [0.4, -0.1], [1.4, 0.2]], "width": 1.6, "gaps": [0.3, 0.68]}]},
		{"name": "Ironwood", "rivals": [["frigg", "hel"], ["odin", "loki"]], "level": 0, "features": [
			{"kind": "forest", "at": [-0.4, -0.25], "radius": 0.22},
			{"kind": "forest", "at": [0.35, 0.3], "radius": 0.22},
			{"kind": "forest", "at": [0.5, -0.5], "radius": 0.13}]},
		{"name": "The Crevasse Fields", "rivals": [["thor", "loki"], ["frigg", "tyr"]], "level": 1, "features": [
			{"kind": "canyon", "path": [[-1.4, 0.5], [-0.3, 0.1], [0.3, 0.2], [1.4, -0.4]], "width": 1.3, "gaps": [0.32, 0.66]},
			{"kind": "canyon", "path": [[-0.3, -1.3], [-0.12, -0.35]], "width": 1.2},
			{"kind": "canyon", "path": [[0.5, 1.3], [0.42, 0.62]], "width": 1.2}]},
		{"name": "Blizzard over Jötunheim", "rivals": [["odin", "hel"], ["thor", "tyr"]], "level": 1, "features": [
			{"kind": "mountains", "path": [[-0.35, -1.4], [-0.42, 0.0], [-0.3, 1.4]], "width": 1.6, "gaps": [0.3, 0.75]},
			{"kind": "mountains", "path": [[0.38, -1.4], [0.3, 0.0], [0.42, 1.4]], "width": 1.6, "gaps": [0.25, 0.68]}]},
		{"name": "Ginnungagap", "rivals": [["odin", "tyr"], ["thor", "hel"], ["frigg", "loki"]], "level": 1, "features": [
			{"kind": "canyon", "path": [[-1.4, 0.05], [-0.5, -0.1], [0.2, 0.1], [1.4, -0.05]], "width": 1.6, "gaps": [0.33, 0.67]},
			{"kind": "mountains", "path": [[0.1, -1.4], [0.15, -0.45]], "width": 1.8},
			{"kind": "forest", "at": [-0.55, 0.55], "radius": 0.15},
			{"kind": "forest", "at": [0.6, 0.55], "radius": 0.15}]},
		{"name": "The Walls of Asgard", "rivals": [["odin", "loki"], ["thor", "tyr"], ["frigg", "hel"]], "level": 2, "features": [
			{"kind": "mountains", "ring": [0.0, 0.0, 0.48], "width": 1.8, "gaps": [0.08, 0.42, 0.75]},
			{"kind": "forest", "at": [-0.75, 0.35], "radius": 0.12},
			{"kind": "forest", "at": [0.75, -0.3], "radius": 0.12}]},
	]},
	{"id": "two_lands", "title": "The Two Lands", "player": "norse", "enemy": "egyptian",
		"nodes": [[0.13, 0.62], [0.22, 0.3], [0.4, 0.73], [0.48, 0.17], [0.78, 0.7], [0.87, 0.15]],
		"battles": [
		{"name": "The Delta", "rivals": [["isis", "anubis"]], "level": 0, "features": [
			{"kind": "river", "path": [[0.05, 1.4], [0.0, 0.35], [0.0, -0.15]], "width": 1.5, "gaps": [0.5]},
			{"kind": "river", "path": [[0.0, -0.15], [-0.35, -0.55], [-0.55, -1.4]], "width": 1.5, "gaps": [0.55]},
			{"kind": "river", "path": [[0.0, -0.15], [0.35, -0.55], [0.6, -1.4]], "width": 1.5, "gaps": [0.55]}]},
		{"name": "The Red Land", "rivals": [["ra", "set"], ["ptah", "sekhmet"]], "level": 1, "features": [
			{"kind": "dunes", "at": [-0.5, -0.2], "radius": 0.23},
			{"kind": "dunes", "at": [0.45, 0.35], "radius": 0.23},
			{"kind": "dunes", "at": [0.15, -0.55], "radius": 0.13}]},
		{"name": "The Valley of the Kings", "rivals": [["isis", "set"], ["ra", "anubis"]], "level": 1, "features": [
			{"kind": "canyon", "path": [[-1.4, -0.35], [-0.2, -0.45], [1.4, -0.2]], "width": 1.3, "gaps": [0.5]},
			{"kind": "canyon", "path": [[-1.4, 0.4], [0.1, 0.3], [1.4, 0.5]], "width": 1.3, "gaps": [0.3, 0.75]},
			{"kind": "dunes", "at": [-0.05, -0.02], "radius": 0.11}]},
		{"name": "The Sandstorm", "rivals": [["ptah", "sekhmet"], ["ra", "set"]], "level": 1, "features": [
			{"kind": "river", "path": [[0.05, -1.4], [-0.1, -0.2], [0.1, 0.5], [0.0, 1.4]], "gaps": [0.25, 0.6, 0.85]},
			{"kind": "dunes", "at": [-0.6, 0.1], "radius": 0.17},
			{"kind": "dunes", "at": [0.6, -0.2], "radius": 0.17}]},
		{"name": "The Cataracts", "rivals": [["ra", "sekhmet"], ["isis", "set"], ["ptah", "anubis"]], "level": 2, "features": [
			{"kind": "river", "path": [[0.0, -1.4], [0.15, -0.4], [-0.1, 0.3], [0.05, 1.4]], "gaps": [0.2, 0.5, 0.8]},
			{"kind": "dunes", "at": [-0.6, -0.3], "radius": 0.16},
			{"kind": "dunes", "at": [0.6, 0.35], "radius": 0.16},
			{"kind": "canyon", "path": [[-1.4, 0.45], [-0.45, 0.35]], "width": 1.2},
			{"kind": "canyon", "path": [[1.4, -0.4], [0.5, -0.35]], "width": 1.2}]},
		{"name": "The Field of Reeds", "rivals": [["ra", "set"], ["isis", "anubis"], ["ptah", "sekhmet"]], "level": 2, "features": [
			{"kind": "river", "path": [[-1.4, -0.2], [0.0, 0.05], [1.4, -0.1]], "gaps": [0.2, 0.5, 0.8]},
			{"kind": "river", "path": [[-0.3, -1.4], [-0.2, 0.0]], "gaps": [0.5]},
			{"kind": "river", "path": [[0.35, 1.4], [0.25, 0.05]], "gaps": [0.5]}]},
	]},
	{"id": "between_rivers", "title": "Between the Rivers", "player": "egyptian", "enemy": "mesopotamian",
		"nodes": [[0.15, 0.75], [0.42, 0.8], [0.38, 0.46], [0.56, 0.21], [0.76, 0.57], [0.87, 0.15]],
		"battles": [
		{"name": "Eridu by the Sea", "rivals": [["enki", "inanna"]], "level": 1, "features": [
			{"kind": "river", "path": [[-1.4, -0.9], [-0.1, -0.1], [0.6, 0.6], [1.4, 1.0]], "gaps": [0.35, 0.7]},
			{"kind": "swamp", "at": [0.7, 0.6], "radius": 0.15}]},
		{"name": "The Reed Marshes", "rivals": [["utu", "tiamat"], ["marduk", "ereshkigal"]], "level": 1, "features": [
			{"kind": "swamp", "at": [-0.45, 0.2], "radius": 0.21},
			{"kind": "swamp", "at": [0.4, -0.25], "radius": 0.21},
			{"kind": "swamp", "at": [0.05, 0.55], "radius": 0.12}]},
		{"name": "The Two Rivers", "rivals": [["marduk", "inanna"], ["enki", "tiamat"]], "level": 1,
			"anchors": [[-0.7, 0.3], [0.0, -0.3], [0.8, -0.2]], "features": [
			{"kind": "river", "path": [[-1.0, -1.4], [-0.4, -0.3], [0.15, 0.5], [0.4, 1.4]], "gaps": [0.3, 0.7]},
			{"kind": "river", "path": [[-0.2, -1.4], [0.35, -0.5], [0.72, 0.3], [0.85, 1.4]], "gaps": [0.35, 0.7]},
			{"kind": "swamp", "at": [0.5, 0.75], "radius": 0.12}]},
		{"name": "Dust over Akkad", "rivals": [["utu", "ereshkigal"], ["marduk", "tiamat"]], "level": 1, "features": [
			{"kind": "dunes", "at": [-0.5, -0.3], "radius": 0.19},
			{"kind": "dunes", "at": [0.45, 0.4], "radius": 0.19},
			{"kind": "river", "path": [[-1.4, 0.35], [-0.2, 0.15], [0.2, -0.1], [1.4, -0.4]], "gaps": [0.3, 0.7]}]},
		{"name": "The Walls of Uruk", "rivals": [["marduk", "ereshkigal"], ["enki", "inanna"], ["utu", "tiamat"]], "level": 2, "features": [
			{"kind": "river", "path": [[-0.9, -1.4], [-0.35, -0.2], [0.0, 0.6], [0.2, 1.4]], "gaps": [0.25, 0.55, 0.85]},
			{"kind": "river", "path": [[0.2, -1.4], [0.5, -0.4], [0.8, 0.4], [1.0, 1.4]], "gaps": [0.35, 0.75]},
			{"kind": "swamp", "at": [0.42, 0.75], "radius": 0.13},
			{"kind": "dunes", "at": [-0.65, 0.4], "radius": 0.14}]},
		{"name": "The Seven Gates", "rivals": [["marduk", "tiamat"], ["enki", "ereshkigal"], ["utu", "inanna"]], "level": 2, "sites": [{"kind": "sanctuary", "at": [0.0, 0.0]}], "features": [
			{"kind": "river", "ring": [0.0, 0.0, 0.62], "width": 1.5, "gaps": [0.1, 0.35, 0.6, 0.85]},
			{"kind": "swamp", "ring": [0.0, 0.0, 0.3], "width": 1.2, "gaps": [0.15, 0.48, 0.82]}]},
	]},
	{"id": "ganga", "title": "Where the Ganga Flows", "player": "mesopotamian", "enemy": "indian",
		"nodes": [[0.17, 0.61], [0.33, 0.48], [0.45, 0.68], [0.57, 0.36], [0.67, 0.64], [0.83, 0.26]],
		"battles": [
		{"name": "The Indus Crossing", "rivals": [["ganesha", "hanuman"]], "level": 1, "features": [
			{"kind": "river", "path": [[0.1, -1.4], [-0.15, -0.2], [0.1, 0.4], [-0.05, 1.4]], "gaps": [0.3, 0.72]}]},
		{"name": "The Monsoon Forest", "rivals": [["vishnu", "durga"], ["shiva", "indra"]], "level": 1, "features": [
			{"kind": "forest", "at": [-0.45, -0.15], "radius": 0.21},
			{"kind": "forest", "at": [0.4, 0.25], "radius": 0.21},
			{"kind": "forest", "at": [0.0, 0.65], "radius": 0.11}]},
		{"name": "The Western Ghats", "rivals": [["shiva", "hanuman"], ["ganesha", "durga"]], "level": 1,
			"anchors": [[-0.75, 0.0], [0.4, -0.5], [0.45, 0.6]], "features": [
			{"kind": "mountains", "path": [[-0.35, -1.4], [-0.5, -0.3], [-0.3, 0.4], [-0.45, 1.4]], "width": 1.8, "gaps": [0.3, 0.72]},
			{"kind": "river", "path": [[-0.38, 0.05], [0.4, 0.2], [1.4, 0.0]], "gaps": [0.55]}]},
		{"name": "Monsoon over the Deccan", "rivals": [["vishnu", "indra"], ["ganesha", "hanuman"]], "level": 2, "features": [
			{"kind": "river", "path": [[-1.4, -0.4], [-0.2, -0.2], [0.4, -0.45], [1.4, -0.3]], "gaps": [0.3, 0.7]},
			{"kind": "river", "path": [[-1.4, 0.5], [0.0, 0.35], [1.4, 0.55]], "gaps": [0.4, 0.8]},
			{"kind": "forest", "at": [0.0, 0.05], "radius": 0.11}]},
		{"name": "The Gates of the Himalaya", "rivals": [["shiva", "durga"], ["vishnu", "hanuman"], ["ganesha", "indra"]], "level": 2, "features": [
			{"kind": "mountains", "path": [[-1.4, -0.4], [-0.4, -0.5], [0.4, -0.35], [1.4, -0.5]], "width": 2.0, "gaps": [0.25, 0.6, 0.85]},
			{"kind": "river", "path": [[-0.1, -0.42], [0.2, 0.2], [0.6, 0.4], [1.4, 0.6]], "gaps": [0.4, 0.75]},
			{"kind": "forest", "at": [-0.5, 0.45], "radius": 0.15}]},
		{"name": "Mount Kailash", "rivals": [["shiva", "indra"], ["vishnu", "durga"], ["ganesha", "hanuman"]], "level": 2, "sites": [{"kind": "temple", "at": [0.25, 0.25]}], "features": [
			{"kind": "mountains", "at": [0.0, 0.0], "radius": 0.2},
			{"kind": "river", "path": [[0.0, -0.1], [0.1, -0.6], [0.0, -1.4]], "gaps": [0.55]},
			{"kind": "river", "path": [[0.1, 0.0], [0.6, 0.05], [1.4, 0.1]], "gaps": [0.55]},
			{"kind": "river", "path": [[0.0, 0.1], [-0.1, 0.6], [0.0, 1.4]], "gaps": [0.55]},
			{"kind": "river", "path": [[-0.1, 0.0], [-0.6, -0.05], [-1.4, 0.0]], "gaps": [0.55]}]},
	]},
	{"id": "middle_kingdom", "title": "The Middle Kingdom", "player": "indian", "enemy": "chinese",
		"nodes": [[0.15, 0.84], [0.29, 0.47], [0.43, 0.72], [0.55, 0.42], [0.73, 0.67], [0.83, 0.26]],
		"battles": [
		{"name": "The Bamboo Sea", "rivals": [["guan_yu", "nezha"]], "level": 1, "features": [
			{"kind": "forest", "at": [-0.4, -0.2], "radius": 0.19},
			{"kind": "forest", "at": [0.35, 0.3], "radius": 0.19},
			{"kind": "forest", "at": [0.45, -0.45], "radius": 0.11},
			{"kind": "forest", "at": [-0.35, 0.55], "radius": 0.1}]},
		{"name": "The Yellow River", "rivals": [["guanyin", "hou_yi"], ["jade_emperor", "sun_wukong"]], "level": 1, "features": [
			{"kind": "river", "path": [[-1.4, 0.3], [-0.6, -0.3], [0.0, 0.3], [0.6, -0.3], [1.4, 0.2]], "gaps": [0.3, 0.7]}]},
		{"name": "The Three Gorges", "rivals": [["guan_yu", "sun_wukong"], ["guanyin", "nezha"]], "level": 1, "features": [
			{"kind": "canyon", "path": [[-1.4, -0.1], [-0.5, 0.25], [0.3, -0.2], [1.4, 0.15]], "width": 1.4, "gaps": [0.22, 0.5, 0.78]},
			{"kind": "mountains", "at": [-0.55, -0.55], "radius": 0.1},
			{"kind": "mountains", "at": [0.5, 0.6], "radius": 0.1}]},
		{"name": "Mist on the Karst Peaks", "rivals": [["jade_emperor", "hou_yi"], ["guan_yu", "nezha"]], "level": 2, "features": [
			{"kind": "mountains", "at": [-0.6, -0.3], "radius": 0.1},
			{"kind": "mountains", "at": [-0.2, 0.35], "radius": 0.11},
			{"kind": "mountains", "at": [0.15, -0.4], "radius": 0.1},
			{"kind": "mountains", "at": [0.55, 0.2], "radius": 0.11},
			{"kind": "mountains", "at": [0.0, 0.0], "radius": 0.07},
			{"kind": "mountains", "at": [-0.55, 0.55], "radius": 0.07},
			{"kind": "mountains", "at": [0.62, -0.55], "radius": 0.07}]},
		{"name": "The Great Wall", "rivals": [["guan_yu", "hou_yi"], ["guanyin", "sun_wukong"], ["jade_emperor", "nezha"]], "level": 2, "features": [
			{"kind": "mountains", "path": [[-1.4, -0.35], [-0.5, -0.25], [0.3, -0.4], [1.4, -0.3]], "width": 1.6, "gaps": [0.2, 0.5, 0.8]},
			{"kind": "river", "path": [[-1.4, 0.45], [-0.2, 0.25], [0.5, 0.5], [1.4, 0.3]], "gaps": [0.3, 0.7]}]},
		{"name": "The Jade Palace", "rivals": [["jade_emperor", "sun_wukong"], ["guanyin", "hou_yi"], ["guan_yu", "nezha"]], "level": 2, "sites": [{"kind": "temple", "at": [0.18, 0.12]}], "features": [
			{"kind": "canyon", "ring": [0.0, 0.0, 0.5], "width": 1.3, "gaps": [0.0, 0.33, 0.66]},
			{"kind": "forest", "at": [0.0, 0.0], "radius": 0.11},
			{"kind": "forest", "at": [-0.8, 0.4], "radius": 0.1},
			{"kind": "forest", "at": [0.8, -0.4], "radius": 0.1}]},
	]},
	{"id": "jaguar_jungle", "title": "The Jaguar's Jungle", "player": "chinese", "enemy": "mayan",
		"nodes": [[0.12, 0.66], [0.33, 0.5], [0.4, 0.73], [0.56, 0.22], [0.74, 0.62], [0.89, 0.18]],
		"battles": [
		{"name": "Cenote Country", "rivals": [["ix_chel", "huracan"]], "level": 1, "ages": {"last": 1}, "features": [
			{"kind": "canyon", "at": [-0.4, -0.3], "radius": 0.12},
			{"kind": "canyon", "at": [0.35, 0.25], "radius": 0.13},
			{"kind": "canyon", "at": [-0.1, 0.45], "radius": 0.1},
			{"kind": "canyon", "at": [0.45, -0.45], "radius": 0.09},
			{"kind": "canyon", "at": [0.0, 0.0], "radius": 0.08}]},
		{"name": "The Usumacinta", "rivals": [["chaak", "kukulkan"], ["itzamna", "ah_puch"]], "level": 1, "ages": {"last": 2, "long_count": false}, "features": [
			{"kind": "river", "path": [[-0.6, -1.4], [-0.1, -0.4], [0.2, 0.3], [0.5, 1.4]], "gaps": [0.3, 0.7]},
			{"kind": "forest", "at": [0.6, -0.3], "radius": 0.14}]},
		{"name": "The Swamps of Petén", "rivals": [["itzamna", "huracan"], ["chaak", "ah_puch"]], "level": 1, "ages": {"last": 2, "long_count": false}, "features": [
			{"kind": "swamp", "at": [-0.3, -0.1], "radius": 0.2},
			{"kind": "swamp", "at": [0.35, 0.35], "radius": 0.17},
			{"kind": "river", "path": [[0.0, -1.4], [0.2, -0.5], [0.6, -0.1], [1.4, 0.0]], "gaps": [0.5]}]},
		{"name": "Under the Canopy", "rivals": [["ix_chel", "kukulkan"], ["chaak", "huracan"]], "level": 2, "ages": {"long_count": false}, "features": [
			{"kind": "forest", "at": [-0.55, -0.2], "radius": 0.16},
			{"kind": "forest", "at": [0.0, 0.3], "radius": 0.16},
			{"kind": "forest", "at": [0.5, -0.35], "radius": 0.15},
			{"kind": "forest", "at": [-0.2, -0.6], "radius": 0.09},
			{"kind": "forest", "at": [0.6, 0.5], "radius": 0.09}]},
		{"name": "The Ball Court", "rivals": [["itzamna", "kukulkan"], ["chaak", "huracan"], ["ix_chel", "ah_puch"]], "level": 2, "ages": {"long_count": false}, "sites": [{"kind": "gate", "at": [0.0, 0.0]}],
			"anchors": [[0.0, 0.7], [0.0, -0.7], [-0.85, 0.0], [0.85, 0.0]], "features": [
			{"kind": "forest", "path": [[-0.72, -0.28], [0.72, -0.28]], "width": 1.6, "gaps": [0.5]},
			{"kind": "forest", "path": [[-0.72, 0.28], [0.72, 0.28]], "width": 1.6, "gaps": [0.5]}]},
		{"name": "The Road to Xibalba", "rivals": [["itzamna", "ah_puch"], ["chaak", "kukulkan"], ["ix_chel", "huracan"]], "level": 2, "features": [
			{"kind": "river", "path": [[-1.4, -0.5], [-0.4, -0.2], [0.3, -0.55], [1.4, -0.35]], "gaps": [0.3, 0.7]},
			{"kind": "river", "path": [[-1.4, 0.45], [-0.3, 0.25], [0.4, 0.55], [1.4, 0.35]], "gaps": [0.25, 0.75]},
			{"kind": "canyon", "at": [-0.2, 0.0], "radius": 0.09},
			{"kind": "canyon", "at": [0.35, 0.02], "radius": 0.09}]},
	]},
	{"id": "crossroads", "title": "The Crossroads", "player": "mayan", "enemy": "yoruba",
		"nodes": [[0.15, 0.84], [0.43, 0.78], [0.3, 0.42], [0.6, 0.31], [0.73, 0.7], [0.84, 0.19]],
		"battles": [
		{"name": "The Osun Grove", "rivals": [["yemoja", "esu"]], "level": 1, "features": [
			{"kind": "river", "path": [[-1.4, 0.2], [-0.3, -0.1], [0.3, 0.2], [1.4, -0.1]], "gaps": [0.3, 0.7]},
			{"kind": "forest", "at": [0.0, -0.55], "radius": 0.13}]},
		{"name": "Olumo Rock", "rivals": [["obatala", "ogun"], ["shango", "oya"]], "level": 1, "features": [
			{"kind": "mountains", "at": [-0.35, -0.15], "radius": 0.16},
			{"kind": "mountains", "at": [0.35, 0.2], "radius": 0.14},
			{"kind": "mountains", "at": [0.0, 0.55], "radius": 0.09},
			{"kind": "mountains", "at": [0.45, -0.5], "radius": 0.08}]},
		{"name": "The Bend of the Niger", "rivals": [["shango", "esu"], ["yemoja", "ogun"]], "level": 1,
			"anchors": [[-0.7, 0.0], [0.6, -0.5], [0.6, 0.5]], "features": [
			{"kind": "river", "path": [[-1.4, -0.6], [-0.3, -0.45], [0.25, 0.0], [-0.25, 0.5], [-1.4, 0.6]], "gaps": [0.25, 0.5, 0.75]}]},
		{"name": "The Harmattan", "rivals": [["obatala", "oya"], ["shango", "ogun"]], "level": 2, "features": [
			{"kind": "forest", "at": [-0.5, 0.2], "radius": 0.15},
			{"kind": "forest", "at": [0.4, -0.25], "radius": 0.15},
			{"kind": "mountains", "at": [0.0, 0.5], "radius": 0.1},
			{"kind": "mountains", "at": [-0.1, -0.5], "radius": 0.1}]},
		{"name": "The Iron Hills of Ogun", "rivals": [["shango", "ogun"], ["yemoja", "oya"], ["obatala", "esu"]], "level": 2, "features": [
			{"kind": "mountains", "path": [[-1.4, -0.5], [-0.5, -0.3], [0.2, -0.55], [1.4, -0.4]], "width": 1.8, "gaps": [0.3, 0.7]},
			{"kind": "mountains", "path": [[-1.4, 0.5], [-0.4, 0.35], [0.3, 0.55], [1.4, 0.4]], "width": 1.8, "gaps": [0.3, 0.7]},
			{"kind": "river", "path": [[0.0, -0.38], [0.1, 0.0], [0.0, 0.38]], "gaps": [0.5]}]},
		{"name": "The Crossroads", "rivals": [["shango", "esu"], ["yemoja", "ogun"], ["obatala", "oya"]], "level": 2, "sites": [{"kind": "gate", "at": [0.0, 0.0]}], "features": [
			{"kind": "mountains", "path": [[-1.4, -1.4], [1.4, 1.4]], "width": 1.6, "gaps": [0.4, 0.6]},
			{"kind": "mountains", "path": [[1.4, -1.4], [-1.4, 1.4]], "width": 1.6, "gaps": [0.4, 0.6]},
			{"kind": "forest", "at": [0.0, -0.68], "radius": 0.09},
			{"kind": "forest", "at": [0.0, 0.68], "radius": 0.09}]},
	]},
	{"id": "great_ocean", "title": "The Great Ocean", "player": "yoruba", "enemy": "polynesian",
		"nodes": [[0.16, 0.75], [0.32, 0.4], [0.45, 0.72], [0.58, 0.22], [0.74, 0.65], [0.85, 0.3]],
		"battles": [
		{"name": "The Lagoon", "rivals": [["tangaroa", "mahuika"]], "level": 1, "features": [
			{"kind": "river", "at": [0.0, 0.0], "radius": 0.28},
			{"kind": "river", "path": [[0.25, 0.05], [1.4, 0.3]], "gaps": [0.55]}]},
		{"name": "The Fire Mountain", "rivals": [["maui", "tumatauenga"], ["tane", "tawhirimatea"]], "level": 1, "features": [
			{"kind": "mountains", "at": [0.0, -0.1], "radius": 0.15},
			{"kind": "lava", "path": [[-0.05, 0.0], [-0.5, 0.5], [-0.9, 1.4]], "width": 1.3, "gaps": [0.6]},
			{"kind": "lava", "path": [[0.05, 0.0], [0.55, 0.5], [1.0, 1.4]], "width": 1.3, "gaps": [0.55]}]},
		{"name": "The Reef Channels", "rivals": [["tangaroa", "tumatauenga"], ["maui", "mahuika"]], "level": 1,
			"anchors": [[-0.6, 0.5], [0.6, -0.5], [-0.6, -0.5]], "features": [
			{"kind": "river", "path": [[-1.4, -0.1], [0.0, 0.05], [1.4, -0.1]], "gaps": [0.25, 0.75]},
			{"kind": "river", "path": [[0.05, -1.4], [0.0, 0.05]], "gaps": [0.5]},
			{"kind": "river", "path": [[0.0, 0.05], [-0.05, 1.4]], "gaps": [0.5]}]},
		{"name": "The Forest of Tāne", "rivals": [["tane", "tawhirimatea"], ["tangaroa", "mahuika"]], "level": 2, "features": [
			{"kind": "forest", "at": [-0.5, -0.2], "radius": 0.17},
			{"kind": "forest", "at": [0.3, 0.3], "radius": 0.17},
			{"kind": "forest", "at": [0.45, -0.45], "radius": 0.11},
			{"kind": "forest", "at": [-0.3, 0.55], "radius": 0.1}]},
		{"name": "The Lava Fields", "rivals": [["maui", "mahuika"], ["tane", "tumatauenga"], ["tangaroa", "tawhirimatea"]], "level": 2, "features": [
			{"kind": "mountains", "at": [0.45, -0.45], "radius": 0.13},
			{"kind": "lava", "path": [[0.4, -0.4], [0.0, 0.0], [-0.5, 0.4], [-1.4, 0.9]], "width": 1.4, "gaps": [0.45, 0.75]},
			{"kind": "lava", "path": [[0.5, -0.35], [0.7, 0.3], [1.0, 1.4]], "width": 1.4, "gaps": [0.5]},
			{"kind": "forest", "at": [-0.6, -0.4], "radius": 0.13}]},
		{"name": "The Hook of Māui", "rivals": [["maui", "tawhirimatea"], ["tangaroa", "tumatauenga"], ["tane", "mahuika"]], "level": 2, "size": "epic", "features": [
			{"kind": "river", "path": [[-0.1, -1.4], [0.0, -0.4], [0.1, 0.3], [-0.2, 0.65], [-0.6, 0.5], [-0.65, 0.15]], "gaps": [0.3, 0.62]},
			{"kind": "river", "path": [[1.4, -0.05], [0.4, 0.0]], "gaps": [0.5]},
			{"kind": "lava", "at": [0.6, 0.45], "radius": 0.11}]},
	]},
]


static func campaign(id: String) -> Dictionary:
	for c in CAMPAIGNS:
		if c["id"] == id:
			return c
	return {}


static func index_of(id: String) -> int:
	for i in CAMPAIGNS.size():
		if CAMPAIGNS[i]["id"] == id:
			return i
	return -1


## Battle `i` (0..5) of a campaign.
static func battle(id: String, i: int) -> Dictionary:
	return campaign(id)["battles"][i]


static func battle_size(i: int) -> String:
	return BATTLE_SIZES[i]


## The size of battle `i` of a campaign: its own (the Epic finale) or its place's (BATTLE_SIZES). An Epic
## battle is played on a Large board when the Epic size is switched off (Mechanics.EPIC_AVAILABLE).
static func size_of(id: String, i: int) -> String:
	var size: String = battle(id, i).get("size", BATTLE_SIZES[i])
	if size == "epic" and not Mechanics.EPIC_AVAILABLE:
		return "large"
	return size


## Odd battles (the 1st, 3rd, 5th) on squares, even ones on hexagons.
static func battle_grid(i: int) -> String:
	return RealmMap.GRID_SQUARE if i % 2 == 0 else RealmMap.GRID_HEX


## The 3rd and 5th battles start every side in its own region; the others are dealt at random.
static func battle_regions(i: int) -> bool:
	return i == 2 or i == 4


## The 4th battle is fought under fog of war.
static func battle_fog(i: int) -> bool:
	return i == 3


## The computer players' level in a battle at a difficulty (0 Easy, 1 Normal, 2 Hard).
static func rival_level(b: Dictionary, difficulty: int) -> int:
	return clampi(int(b["level"]) + difficulty - 1, 0, AiPlayer.LEVEL_NAMES.size() - 1)


## The obstacles a campaign's boards use (for its briefing), in the order of RealmMap.OBSTACLES.
static func obstacle_kinds(b: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for kind in RealmMap.OBSTACLES:
		for f in b["features"]:
			if f["kind"] == kind and not out.has(kind):
				out.append(kind)
	return out


## Where the medallion of battle `i` stands on the campaign's map (0..1).
static func node(id: String, i: int) -> Vector2:
	var nodes: Array = campaign(id).get("nodes", NODES)
	return Vector2(nodes[i][0], nodes[i][1])


# --- Boards -----------------------------------------------------------------------------------

const MAPS_DIR := "res://campaigns/maps/"
const ASPECT_WIDE := 1.7
const ASPECT_TALL := 0.85


## The board file of battle `i`. An Epic battle with the Epic size switched off reads its Large board
## ("..._large.json").
static func map_path(id: String, i: int, tall: bool) -> String:
	var large: bool = battle(id, i).get("size", "") == "epic" and size_of(id, i) == "large"
	return "%s%s_%d_%s%s.json" % [MAPS_DIR, id, i + 1, "tall" if tall else "wide", "_large" if large else ""]


## The seed a battle's board is baked from first (the baking tool tries the next ones if it fails).
static func base_seed(id: String, i: int) -> int:
	return absi(hash("%s:%d" % [id, i])) % 1000000


## The baked board of battle `i` (tall: for a screen held upright); null if it is missing.
static func load_map(id: String, i: int, tall: bool) -> RealmMap:
	var file := FileAccess.open(map_path(id, i, tall), FileAccess.READ)
	if file == null:
		return null
	var data = JSON.parse_string(file.get_as_text())
	return RealmMap.from_dict(data) if data is Dictionary else null


## Battle `i` of a campaign, ready to play: its board (tall: for a screen held upright), the player
## (with the gods chosen: `primary`, `secondary`) and the rivals at their level for `difficulty`, the
## starting lands and the fog. null if the board is missing.
static func create_match(id: String, i: int, tall: bool, primary: String, secondary: String, difficulty: int,
		rng: RandomNumberGenerator) -> MatchState:
	var m := load_map(id, i, tall)
	if m == null:
		return null
	var c := campaign(id)
	var b: Dictionary = c["battles"][i]
	var defs: Array = [{"name": "You", "pantheon": c["player"], "primary": primary, "secondary": secondary, "is_ai": false}]
	for r: Array in b["rivals"]:
		defs.append({"name": GodCatalog.god(r[0])["name"], "pantheon": c["enemy"], "primary": r[0], "secondary": r[1],
			"is_ai": true, "ai_level": rival_level(b, difficulty)})
	var deal := PackedInt32Array()
	if battle_regions(i):
		deal = regions_deal(m, anchors(b, defs.size()))
	return MatchState.create(m, defs, rng, "milestone", true, deal, Mechanics.rules_for_campaign(id), battle_fog(i),
		b.get("ages", {}))


## The holy sites of battle `i`'s board `m` (docs/MECHANICS.md §12.3), {territory: kind}: the battle's
## chosen sites first, then the rest spread as on a random realm, seeded by the battle; the Oracle only on
## the fog battle. Empty for a campaign that does not use holy sites. tools/place_campaign_sites.gd and
## the baking tool write them into the board files.
static func board_sites(id: String, i: int, m: RealmMap) -> Dictionary:
	if not Mechanics.rules_for_campaign(id).has(Mechanics.SITES):
		return {}
	var rng := RandomNumberGenerator.new()
	rng.seed = base_seed(id, i) + 31
	var preset := HolySites.place_at(m, battle(id, i).get("sites", []))
	return HolySites.place(m, rng, battle_fog(i), preset)


## Where each side's region starts (the player first): the battle's anchors, else evenly round the
## island, the player in the lower left.
static func anchors(b: Dictionary, sides: int) -> Array:
	if b.has("anchors") and b["anchors"].size() >= sides:
		return b["anchors"]
	var out: Array = []
	for k in sides:
		var ang := deg_to_rad(135.0 + 360.0 * k / sides)
		out.append([cos(ang) * 0.6, sin(ang) * 0.6])
	return out


## A regions start (docs/CAMPAIGNS.md §5.4): the seat (0 = the player, then the rivals in order) that
## gets each territory. Every side starts at the territory nearest its anchor; then the side with the
## fewest takes the free territory next to its land nearest its anchor, until each has an even share.
static func regions_deal(m: RealmMap, anchor_list: Array) -> PackedInt32Array:
	var sides := anchor_list.size()
	var n := m.count()
	var deal := PackedInt32Array()
	deal.resize(n)
	deal.fill(-1)
	# The island's frame, so anchors (-1..1) fall on it whatever its size.
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	var centres: Array[Vector2] = []
	for t in m.territories:
		var p := RealmMap.layout_pos(m.grid, t.center)
		centres.append(p)
		lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.y))
		hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.y))
	var mid := (lo + hi) / 2.0
	var half := (hi - lo) / 2.0
	var homes: Array[Vector2] = []
	var counts: Array[int] = []
	var quota: Array[int] = []
	for s in sides:
		var a: Array = anchor_list[s]
		homes.append(mid + Vector2(float(a[0]) * half.x, float(a[1]) * half.y))
		counts.append(0)
		quota.append(n / sides + (1 if s < n % sides else 0))
	var nearest := func(s: int, options: Array) -> int:
		var best := -1
		for t: int in options:
			if best < 0 or centres[t].distance_squared_to(homes[s]) < centres[best].distance_squared_to(homes[s]):
				best = t
		return best
	for s in sides:
		var free: Array = range(n).filter(func(t: int) -> bool: return deal[t] < 0)
		var t: int = nearest.call(s, free)
		deal[t] = s
		counts[s] = 1
	var given := sides
	while given < n:
		var order: Array = range(sides).filter(func(s: int) -> bool: return counts[s] < quota[s])
		order.sort_custom(func(p: int, q: int) -> bool: return counts[p] < counts[q] or (counts[p] == counts[q] and p < q))
		var took := false
		for s: int in order:
			var options := {}
			for t in n:
				if deal[t] == s:
					for nb in m.neighbors(t):
						if deal[nb] < 0:
							options[nb] = true
			if options.is_empty():
				continue
			var pick: int = nearest.call(s, options.keys())
			deal[pick] = s
			counts[s] += 1
			given += 1
			took = true
			break
		if not took:  # walled in: what is left goes to the sides still short, nearest first
			for t in n:
				if deal[t] < 0:
					var s: int = order[0] if not order.is_empty() else 0
					deal[t] = s
					counts[s] += 1
					given += 1
					order = range(sides).filter(func(k: int) -> bool: return counts[k] < quota[k])
	return deal
