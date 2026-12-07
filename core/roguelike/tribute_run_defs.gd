class_name TributeRunDefs
extends RefCounted

## Turn-based definitions for "Pecking Order: Rotisserie Tribute".
## Each Shift gives you 5 Work Bells (Turns) to hit the Farmer's Quota Points (PTS).
## Cash ($) is strictly your spendable wallet for Coffee, Relics, Rerolling, and Recruiting Hens.

const BASE_BELLS_PER_SHIFT := 5
const STARTING_BANK_CENTS := 2000
const BASE_REROLL_COST_CENTS := 600
const UNUSED_BELL_BONUS_CENTS := 500
const MAX_POCKET_MEMOS := 2
const CLAIM_HAND_SIZE := 8
const MAX_PLAYED_CLAIMS := 5

const STARTER_DECK_ORDER: Array[StringName] = [
	&"standard_coop",
	&"union_solidarity",
	&"venture_roost",
	&"chaos_kitchen",
]

const STARTER_DECKS := {
	&"standard_coop": {
		"id": &"standard_coop",
		"title": "CLUCKSON'S BUREAU",
		"badge": "BALANCED",
		"color": "f4d37d",
		"starter_workers": [0, 1],
		"starting_bank_cents": 2000,
		"bells_delta": 0,
		"starter_memo": &"pizza_party_memo",
		"summary": "Starts with Mabel + Pip, $20 Cash, 5 Bells/Shift, and 1 Free Pizza Party Memo.",
	},
	&"union_solidarity": {
		"id": &"union_solidarity",
		"title": "SOLIDARITY CO-OP",
		"badge": "CALM +MULT",
		"color": "96d68b",
		"starter_workers": [0, 3],
		"starting_bank_cents": 2200,
		"bells_delta": 0,
		"starter_memo": &"pizza_party_memo",
		"summary": "Starts with Mabel + Dot, +2 Extra Couch Rests/Shift, & +0.40× Mult when all Hens <45% Stress!",
	},
	&"venture_roost": {
		"id": &"venture_roost",
		"title": "VENTURE ROOST",
		"badge": "$42 SEED BANK",
		"color": "b9a5ff",
		"starter_workers": [4, 1],
		"starting_bank_cents": 4200,
		"bells_delta": -1,
		"starter_memo": &"triple_shot_carafe",
		"summary": "Starts with Agnes + Pip, $42 Seed Cash, uncapped $1/$4 Interest, 4 Bells/Shift!",
	},
	&"chaos_kitchen": {
		"id": &"chaos_kitchen",
		"title": "KINTSUGI KITCHEN",
		"badge": "CRACKS = GOLD",
		"color": "ff8b94",
		"starter_workers": [2, 0],
		"starting_bank_cents": 2000,
		"bells_delta": 0,
		"starter_relic": &"broken_shell_shelter",
		"starter_memo": &"audit_whiteout",
		"summary": "Starts with Henrietta + Mabel + Omelette Write-Off Relic! Stress rises 1.4× faster for Kintsugi Gold!",
	},
}

const MEMO_ORDER: Array[StringName] = [
	&"burn_shredder",
	&"xerox_clone",
	&"glass_coat",
	&"omni_wild_stamp",
	&"pizza_party_memo",
	&"audit_whiteout",
	&"triple_shot_carafe",
	&"goose_subpoena",
]

const CLAIM_SUIT_ORDER: Array[StringName] = [
	&"gold_yolk",
	&"fox_hazard",
	&"coop_union",
	&"vip_appeal",
]

const CLAIM_SUITS := {
	&"gold_yolk": {
		"title": "AMBER YOLK",
		"short": "AMBER",
		"color": "d98c14",
		"card_accent": "f0a824",
		"perk": "+25 PTS & +$1",
		"card_perk": "+25 PTS · +$1",
	},
	&"fox_hazard": {
		"title": "RED FOX",
		"short": "RED",
		"color": "cf3a3a",
		"card_accent": "e64c4c",
		"perk": "+35 PTS (+1 Stress)",
		"card_perk": "+35 PTS / +STR",
	},
	&"coop_union": {
		"title": "GREEN COOP",
		"short": "GREEN",
		"color": "288a56",
		"card_accent": "3aa86d",
		"perk": "+20 PTS & Heals Stress",
		"card_perk": "HEALS STRESS",
	},
	&"vip_appeal": {
		"title": "PURPLE VIP",
		"short": "PURPLE",
		"color": "7a42c4",
		"card_accent": "9458e0",
		"perk": "+25 PTS & ×1.25 Mult",
		"card_perk": "×1.25 MULT",
	},
}

const BUREAU_HAND_ORDER: Array[StringName] = [
	&"single_filing",
	&"double_docket",
	&"two_desk_audit",
	&"triple_stamp",
	&"paper_trail",
	&"dept_flush",
	&"full_coop",
	&"class_action",
	&"supreme_court",
]

const BUREAU_HAND_DEFS := {
	&"single_filing": {"title": "HIGH CARD", "chips": 10, "mult_add": 0.0, "lvl_chips": 14, "lvl_mult": 0.25, "color": "9ec4d1"},
	&"double_docket": {"title": "PAIR", "chips": 30, "mult_add": 0.70, "lvl_chips": 28, "lvl_mult": 0.45, "color": "8de8c2"},
	&"two_desk_audit": {"title": "TWO PAIR", "chips": 55, "mult_add": 1.20, "lvl_chips": 35, "lvl_mult": 0.55, "color": "6fd8ff"},
	&"triple_stamp": {"title": "THREE OF A KIND", "chips": 85, "mult_add": 1.85, "lvl_chips": 45, "lvl_mult": 0.75, "color": "ffab66"},
	&"paper_trail": {"title": "STRAIGHT", "chips": 100, "mult_add": 2.10, "lvl_chips": 50, "lvl_mult": 0.85, "color": "ffd66b"},
	&"dept_flush": {"title": "FLUSH", "chips": 115, "mult_add": 2.25, "lvl_chips": 50, "lvl_mult": 0.85, "color": "7ef2a9"},
	&"full_coop": {"title": "FULL HOUSE", "chips": 150, "mult_add": 3.00, "lvl_chips": 60, "lvl_mult": 1.05, "color": "9df5d0"},
	&"class_action": {"title": "FOUR OF A KIND", "chips": 200, "mult_add": 3.90, "lvl_chips": 75, "lvl_mult": 1.35, "color": "ff78d4"},
	&"supreme_court": {"title": "STRAIGHT FLUSH", "chips": 290, "mult_add": 5.60, "lvl_chips": 100, "lvl_mult": 2.00, "color": "ffe066"},
}

const SPECIALIST_TRAIT_ORDER: Array[StringName] = [
	&"copycat_desk",
	&"stress_vampire",
	&"iron_shell",
	&"trail_sprinter",
	&"shred_scaler",
	&"flush_alchemist",
]

const SPECIALIST_TRAITS := {
	&"copycat_desk": {
		"id": &"copycat_desk",
		"badge": "COPYCAT",
		"color": "75b8ff",
		"summary": "Copies +50% of the highest Base Chips among adjacent Hens on every Bell!",
	},
	&"stress_vampire": {
		"id": &"stress_vampire",
		"badge": "VAMPIRE",
		"color": "ff75b5",
		"summary": "Drains -14% Stress from neighbors each Bell for +0.25× Egg Mult per calm drain!",
	},
	&"iron_shell": {
		"id": &"iron_shell",
		"badge": "IRON SHELL",
		"color": "8de8c2",
		"summary": "Cannot lay Cracked Eggs! Converts her current Stress % directly into +Base Chips!",
	},
	&"trail_sprinter": {
		"id": &"trail_sprinter",
		"badge": "TRAIL ×2.2",
		"color": "ffd66b",
		"summary": "Scores ×2.20 Egg Mult whenever you play a PAPER TRAIL or CLASS ACTION!",
	},
	&"shred_scaler": {
		"id": &"shred_scaler",
		"badge": "SHRED +CHIPS",
		"color": "ff9b73",
		"summary": "Gains +14 Base Chips for the entire Shift for every Claim Card you Shred!",
	},
	&"flush_alchemist": {
		"id": &"flush_alchemist",
		"badge": "FLUSH GOLD",
		"color": "c38fff",
		"summary": "Guaranteed 100% Golden Egg whenever you play a DEPT. FLUSH or CLASS ACTION!",
	},
}

const STAMP_PACK_ORDER: Array[StringName] = [
	&"stamp_red_encore",
	&"stamp_polychrome",
	&"stamp_gold_wax",
]

const STAMP_PACK_DEFS := {
	&"stamp_red_encore": {
		"id": &"stamp_red_encore",
		"title": "RED ENCORE WAX PACK",
		"short": "STAMP: 2× ENCORE",
		"seal": &"red_encore",
		"count": 2,
		"cost_cents": 900,
		"color": "ff6e7a",
		"description": "Permanently stamps RED ENCORE (2× Desk Re-Trigger!) onto 2 Claim Cards in your Deck!",
	},
	&"stamp_polychrome": {
		"id": &"stamp_polychrome",
		"title": "POLYCHROME FOIL PACK",
		"short": "STAMP: ×1.5 POLY",
		"seal": &"polychrome",
		"count": 2,
		"cost_cents": 900,
		"color": "ff82e2",
		"description": "Permanently stamps POLYCHROME FOIL (×1.50 Egg Mult!) onto 2 Claim Cards in your Deck!",
	},
	&"stamp_gold_wax": {
		"id": &"stamp_gold_wax",
		"title": "24K PAYROLL WAX PACK",
		"short": "STAMP: +$3 WAX",
		"seal": &"gold_wax",
		"count": 3,
		"cost_cents": 700,
		"color": "ffd95c",
		"description": "Permanently stamps 24K GOLD WAX (+$3 Cash whenever played!) onto 3 Claim Cards in your Deck!",
	},
}

const MEMO_DEFS := {
	&"burn_shredder": {
		"id": &"burn_shredder",
		"title": "INDUSTRIAL BURN ORDER",
		"short": "BURN 2 CARDS",
		"cost_cents": 600,
		"color": "ff756b",
		"description": "Permanently DESTROYS up to 2 selected Claim Cards (or lowest-rank cards) from your Deck forever!",
	},
	&"xerox_clone": {
		"id": &"xerox_clone",
		"title": "XEROX DUPLICATE",
		"short": "XEROX CLONE",
		"cost_cents": 800,
		"color": "75d4ff",
		"description": "Permanently CLONES your 1st selected Claim Card (Rank, Suit, Seal & Glass/Wild!) into your Deck & Hand!",
	},
	&"glass_coat": {
		"id": &"glass_coat",
		"title": "EGGSHELL GLASS GLAZE",
		"short": "GLASS ×2.0",
		"cost_cents": 700,
		"color": "a8f0ff",
		"description": "Coats up to 2 selected Claim Cards in EGGSHELL GLASS (×2.0 Egg Mult when scored, 1-in-4 chance to shatter)!",
	},
	&"omni_wild_stamp": {
		"id": &"omni_wild_stamp",
		"title": "OMNI-SUIT RUBBER STAMP",
		"short": "WILD 4-SUIT",
		"cost_cents": 700,
		"color": "e299ff",
		"description": "Turns up to 2 selected Claim Cards into OMNI-WILD (counts as ALL 4 Suits & triggers all Suit perks)!",
	},
	&"pizza_party_memo": {
		"id": &"pizza_party_memo",
		"title": "PIZZA PARTY MEMO",
		"short": "PIZZA (-STRESS)",
		"cost_cents": 700,
		"color": "92e8a7",
		"description": "Cuts all Hens' Stress by -45%, adds +0.30× Shift Mult, and stamps 1 LUCKY Scratch-Off card!",
	},
	&"audit_whiteout": {
		"id": &"audit_whiteout",
		"title": "24K AUDIT WHITE-OUT",
		"short": "24K WHITEOUT",
		"cost_cents": 800,
		"color": "ffe066",
		"description": "Next Bell has 0% Cracks and +45% Golden & Porcelain Egg chance!",
	},
	&"triple_shot_carafe": {
		"id": &"triple_shot_carafe",
		"title": "TRIPLE-SHOT CARAFE",
		"short": "ALL 2× COFFEE",
		"cost_cents": 900,
		"color": "6fd4e8",
		"description": "Supercharges EVERY active Hen with 2× Espresso Eggs next Bell!",
	},
	&"goose_subpoena": {
		"id": &"goose_subpoena",
		"title": "GOOSE SUBPOENA",
		"short": "+1 BELL & SHOO",
		"cost_cents": 900,
		"color": "ffab66",
		"description": "Grants +1 Extra Work Bell right now AND bounces any lurking Fox!",
	},
}

const VOUCHER_ORDER: Array[StringName] = [
	&"ergonomic_perches",
	&"industrial_shredder",
	&"offshore_nest_egg",
	&"executive_nepotism",
]

const VOUCHER_DEFS := {
	&"ergonomic_perches": {
		"id": &"ergonomic_perches",
		"title": "ERGONOMIC PERCHES",
		"short": "VOUCHER: +1 HAND",
		"cost_cents": 1200,
		"color": "7ef2b3",
		"description": "Permanent Corporate Voucher: +1 Claim Hand Size (deal 9 Cards every Bell for the rest of the run)!",
	},
	&"industrial_shredder": {
		"id": &"industrial_shredder",
		"title": "TURBO SHREDDER PERMIT",
		"short": "VOUCHER: +2 SHREDS",
		"cost_cents": 1000,
		"color": "ff9e80",
		"description": "Permanent Corporate Voucher: +2 Extra Claim Shreds every Shift!",
	},
	&"offshore_nest_egg": {
		"id": &"offshore_nest_egg",
		"title": "OFFSHORE NEST TRUST",
		"short": "VOUCHER: 2× INTEREST",
		"cost_cents": 1200,
		"color": "ffd866",
		"description": "Permanent Corporate Voucher: Doubles your Shift Interest cap up to +$30 per Shift!",
	},
	&"executive_nepotism": {
		"id": &"executive_nepotism",
		"title": "EXECUTIVE NEPOTISM",
		"short": "VOUCHER: ALL HANDS +1",
		"cost_cents": 1400,
		"color": "d49eff",
		"description": "Permanent Corporate Voucher: Upgrades EVERY Bureau Hand Type by +1 Level immediately!",
	},
}

const BOOSTER_PACK_ORDER: Array[StringName] = [
	&"arcana_dossier_pack",
	&"celestial_policy_pack",
]

const BOOSTER_PACK_DEFS := {
	&"arcana_dossier_pack": {
		"id": &"arcana_dossier_pack",
		"title": "FOIL HR ARCANA PACK",
		"short": "FOIL PACK: SCULPT",
		"cost_cents": 600,
		"color": "df88ff",
		"description": "Rip open a crinkly Foil Pack of 3 Deck-Sculpting Dossiers (Burn, Xerox Clone, Glass, Wild)—pick 1!",
	},
	&"celestial_policy_pack": {
		"id": &"celestial_policy_pack",
		"title": "FOIL CELESTIAL PACK",
		"short": "FOIL PACK: HANDS",
		"cost_cents": 600,
		"color": "6fd8ff",
		"description": "Rip open a crinkly Foil Pack of 3 Bureau Hand Level-Ups (including +2 Level surges)—pick 1!",
	},
}

## Physical 3x2 desk grid layout in the 3D office (row-by-row, left-to-right):
## Back row (z = -2.8):  [Desk 0 (West)] — [Desk 1 (Center)] — [Desk 2 (East)]
## Front row (z = +3.0): [Desk 3 (West)] — [Desk 4 (Center)] — [Desk 5 (East)]
const DESK_NEIGHBORS := {
	0: [1, 3],
	1: [0, 2, 4],
	2: [1, 5],
	3: [0, 4],
	4: [3, 5, 1],
	5: [4, 2],
}

## 9-shift 3-Act Quota Targets (in Points, never $, so Score and Cash never conflict!).
## Tuned so Shift 1 takes 2-3 tactical Bells (not 1 click!) and scales across 6 Hens + Relics.
const SHIFT_QUOTA_TARGETS_PTS: Array[int] = [
	500,    # Act I · Shift 1 (500 PTS — 2-4 Bells)
	900,    # Act I · Shift 2 (900 PTS)
	1850,   # Act I · Shift 3 BOSS: Fox Subpoena (1,850 PTS)
	3400,   # Act II · Shift 4 (3,400 PTS)
	6200,   # Act II · Shift 5 (6,200 PTS)
	11200,  # Act II · Shift 6 BOSS: Rooster Micro-Blitz (11,200 PTS)
	19500,  # Act III · Shift 7 (19,500 PTS)
	34000,  # Act III · Shift 8 (34,000 PTS)
	58000,  # Act III · Shift 9 FINAL BOSS: The Farmer's Harvest (58,000 PTS)
]

const BOSS_AUDITS := {
	3: {
		"id": &"fox_subpoena",
		"title": "BOSS AUDIT: FOX SUBPOENA",
		"subtitle": "ALL FOX HAZARD CARDS DEBUFFED (0 Card Chips) & Raider Foxes lurk every Bell!",
		"banner_color": "e68a45",
	},
	6: {
		"id": &"rooster_micro_blitz",
		"title": "BOSS AUDIT: ROOSTER MICRO-BLITZ",
		"subtitle": "NO LAZY FILINGS: Playing <2 Cards or STANDARD FILING halves Mult (×0.5)! Rooster +28% Stress!",
		"banner_color": "d95b5b",
	},
	9: {
		"id": &"farmers_harvest",
		"title": "FINAL BOSS: FARMER'S HARVEST",
		"subtitle": "PAPER RATIONING: Max 1 Shred this Shift, Raider Foxes lurk & Cracked Eggs deduct -80 PTS!",
		"banner_color": "f0b942",
	},
}

## Distinct turn-based synergistic archetypes for the 6 named hens (worker_id 0..5).
const HEN_ARCHETYPES := {
	0: {
		"id": &"gossip_queen",
		"suit": &"gold_yolk",
		"suit_label": "AMBER",
		"role": "AMBER CHEF",
		"tag": "AMBER -> +25 PTS & +$1",
		"color": "f0a824",
		"summary": "AMBER SUIT JOKER: Every Amber card played gives Mabel +25 Chips, +$1 Cash, and +0.25× Mult!",
	},
	1: {
		"id": &"caffeinated_intern",
		"suit": &"coop_union",
		"suit_label": "GREEN",
		"role": "GREEN BARISTA",
		"tag": "GREEN -> HEALS + 2× COF",
		"color": "3aa86d",
		"summary": "GREEN SUIT JOKER: Every Green card heals Stress & adds +22 Chips! Coffee gives Pip 2× Eggs!",
	},
	2: {
		"id": &"kintsugi_artisan",
		"suit": &"gold_yolk",
		"suit_label": "AMBER",
		"role": "GOLD ARTISAN",
		"tag": "AMBER -> GOLD · FIX CRACKS",
		"color": "ffd24d",
		"summary": "AMBER SUIT JOKER: +30 Chips per Amber card! Turns any Cracked Egg into a 2.5× Golden Egg!",
	},
	3: {
		"id": &"union_steward",
		"suit": &"coop_union",
		"suit_label": "GREEN",
		"role": "CALM STEWARD",
		"tag": "GREEN -> +0.35× CALM MULT",
		"color": "52cf88",
		"summary": "GREEN SUIT JOKER: +25 Chips & heals Stress on Green cards! +0.35× Mult when no Hen is in Burnout!",
	},
	4: {
		"id": &"wall_street_hen",
		"suit": &"vip_appeal",
		"suit_label": "PURPLE",
		"role": "PURPLE VIP BROKER",
		"tag": "PURPLE -> ×1.35 MULT",
		"color": "9b5de5",
		"summary": "PURPLE SUIT JOKER: ×1.35 Egg Mult per Purple card played, plus +0.40× Mult per $20 Cash held!",
	},
	5: {
		"id": &"adrenaline_junkie",
		"suit": &"fox_hazard",
		"suit_label": "RED",
		"role": "RED DAREDEVIL",
		"tag": "RED -> UP TO ×3.0!",
		"color": "e64c4c",
		"summary": "RED SUIT JOKER: Never cracks from Stress! +35 Chips per Red card & scales up to ×3.0 Score with Stress!",
	},
}

const RELIC_ORDER: Array[StringName] = [
	&"rubber_stamp_turbo",
	&"espresso_iv_drip",
	&"pneumatic_egg_magnet",
	&"executive_stopwatch",
	&"double_yolk_incubator",
	&"rooster_megaphone",
	&"bouncer_goose_whistle",
	&"adjacent_pneumatic_tube",
	&"broken_shell_shelter",
	&"golden_goose_cert",
	&"compound_nest_egg",
	&"cluck_fever_disco",
	&"shredder_confetti",
	&"flush_filing_cabinet",
	&"straight_conveyor",
	&"vagabond_thermos",
	&"open_floor_plan",
	&"encore_red_wax",
	&"glass_incubator",
	&"blueprint_clipboard",
]

const RELIC_DEFS := {
	&"rubber_stamp_turbo": {
		"title": "HEAVY RUBBER STAMP",
		"rarity": &"common",
		"cost_cents": 1600,
		"max_stacks": 3,
		"badge": "+18 PTS",
		"color": "7fd8be",
		"description": "Adds +18 Base Pts to every Egg laid across all desks on every Bell.",
	},
	&"espresso_iv_drip": {
		"title": "ESPRESSO IV DRIP",
		"rarity": &"common",
		"cost_cents": 1800,
		"max_stacks": 2,
		"badge": "FREE COFFEE",
		"color": "6fd4e8",
		"description": "Coffee Urn costs $0 (instead of $3) and charges 2 Hens at once to lay Double Eggs next Bell!",
	},
	&"pneumatic_egg_magnet": {
		"title": "POLISHED CHUTE",
		"rarity": &"common",
		"cost_cents": 2000,
		"max_stacks": 3,
		"badge": "+0.18×/EGG",
		"color": "a4e386",
		"description": "Every clean Egg laid during a Bell adds +0.18× Shift Mult before the next desk scores!",
	},
	&"executive_stopwatch": {
		"title": "EXTRA WORK BELL",
		"rarity": &"common",
		"cost_cents": 1900,
		"max_stacks": 2,
		"badge": "+1 BELL",
		"color": "e6cb73",
		"description": "+1 extra Work Bell every Shift (unused Bells pay +$5 Cash each when you beat Quota early!).",
	},
	&"double_yolk_incubator": {
		"title": "DOUBLE-YOLK INCUBATOR",
		"rarity": &"uncommon",
		"cost_cents": 2800,
		"max_stacks": 3,
		"badge": "TWIN EGGS",
		"color": "f5b956",
		"description": "40% chance per stack that any Hen lays a Twin Bonus Egg (+100% Pts) when the Bell rings!",
	},
	&"rooster_megaphone": {
		"title": "ROOSTER MEGAPHONE",
		"rarity": &"uncommon",
		"cost_cents": 2600,
		"max_stacks": 2,
		"badge": "ROOSTER 2.6×",
		"color": "f28e5c",
		"description": "Your Rooster-Pinned Hen scores ×2.6 Pts (up from ×2.0) and adds +0.35× Shift Mult per Bell!",
	},
	&"bouncer_goose_whistle": {
		"title": "BOUNCER GOOSE WHISTLE",
		"rarity": &"uncommon",
		"cost_cents": 2400,
		"max_stacks": 2,
		"badge": "1-HIT FOX",
		"color": "f0c75e",
		"description": "Lurking Foxes flee in 1 click, award 3× Bonus Pts, and grant +0.90× Shift Mult!",
	},
	&"adjacent_pneumatic_tube": {
		"title": "NEIGHBORHOOD TUBES",
		"rarity": &"uncommon",
		"cost_cents": 3000,
		"max_stacks": 3,
		"badge": "+20 ADJ PTS",
		"color": "86c9f5",
		"description": "Every occupied adjacent Square gives its neighbors +20 Base Pts on every Bell!",
	},
	&"broken_shell_shelter": {
		"title": "OMELETTE WRITE-OFF",
		"rarity": &"uncommon",
		"cost_cents": 2500,
		"max_stacks": 2,
		"badge": "CRACK PAYS",
		"color": "e598eb",
		"description": "Cracked Eggs & Copier Jams grant +$8 Cash and +0.60× Shift Mult instead of hurting!",
	},
	&"golden_goose_cert": {
		"title": "24K GOOSE CHARTER",
		"rarity": &"rare",
		"cost_cents": 4000,
		"max_stacks": 2,
		"badge": "GOLD +MULT",
		"color": "ffd954",
		"description": "+28% Golden Egg chance (2.5× Pts)! Every Golden Egg adds +0.45× Shift Mult.",
	},
	&"compound_nest_egg": {
		"title": "WALL STREET NEST EGG",
		"rarity": &"rare",
		"cost_cents": 3800,
		"max_stacks": 2,
		"badge": "MAX INTEREST",
		"color": "7ef0a9",
		"description": "End-of-shift Interest pays $1 per $4 Cash held (cap raised from $15 to $45 per stack)!",
	},
	&"cluck_fever_disco": {
		"title": "CLUCK FEVER DISCO BALL",
		"rarity": &"rare",
		"cost_cents": 4500,
		"max_stacks": 1,
		"badge": "FEVER ×1.75",
		"color": "ff6ec7",
		"description": "After 4 clean Eggs in a Shift, CLUCK FEVER ignites: Relic Shelf multiplies Bell Score by ×1.75!",
	},
	&"shredder_confetti": {
		"title": "EXECUTIVE SHREDDER",
		"rarity": &"uncommon",
		"cost_cents": 2500,
		"max_stacks": 3,
		"badge": "SHRED +MULT",
		"color": "8de8b5",
		"description": "+1 Shred per Shift! Every Claim Card you Shred adds +0.20× Shift Mult for the rest of the Shift!",
	},
	&"flush_filing_cabinet": {
		"title": "COLOR-CODED CABINET",
		"rarity": &"uncommon",
		"cost_cents": 2800,
		"max_stacks": 2,
		"badge": "FLUSH ×1.75",
		"color": "6fd8ff",
		"description": "Playing a DEPT. FLUSH or CLASS ACTION multiplies total Bell Score by ×1.75 on your Relic Shelf!",
	},
	&"straight_conveyor": {
		"title": "PAPER-TRAIL CONVEYOR",
		"rarity": &"uncommon",
		"cost_cents": 2600,
		"max_stacks": 2,
		"badge": "TRAIL ×1.6",
		"color": "ffd269",
		"description": "Paper Trails need only 2 sequential ranks (e.g. 5-6) and multiply Bell Score by ×1.60!",
	},
	&"vagabond_thermos": {
		"title": "INTERN'S THERMOS",
		"rarity": &"uncommon",
		"cost_cents": 2400,
		"max_stacks": 2,
		"badge": "LOW $ ×1.65",
		"color": "ff9b73",
		"description": "Ringing the Bell with $8 or less Cash grants +$2 and multiplies Bell Score by ×1.65!",
	},
	&"open_floor_plan": {
		"title": "OPEN-PLAN BULLDOZER",
		"rarity": &"uncommon",
		"cost_cents": 2900,
		"max_stacks": 1,
		"badge": "ALL ADJACENT",
		"color": "9ef07f",
		"description": "Removes cubicle barriers: ALL 6 Perches count as adjacent to EVERY other Perch!",
	},
	&"encore_red_wax": {
		"title": "RED WAX ENCORE",
		"rarity": &"rare",
		"cost_cents": 4000,
		"max_stacks": 1,
		"badge": "ENCORE 2×",
		"color": "ff6374",
		"description": "Your Rooster-Pinned Hen RE-TRIGGERS an extra full Egg Launch on every Work Bell!",
	},
	&"glass_incubator": {
		"title": "CRYSTAL INCUBATOR",
		"rarity": &"rare",
		"cost_cents": 3800,
		"max_stacks": 2,
		"badge": "GOLD ×1.45",
		"color": "9ee8ff",
		"description": "Every Golden or Porcelain Egg laid during a Bell multiplies your Relic Shelf score by ×1.45!",
	},
	&"blueprint_clipboard": {
		"title": "BLUEPRINT CLIPBOARD",
		"rarity": &"rare",
		"cost_cents": 4400,
		"max_stacks": 2,
		"badge": "COPY RIGHT »",
		"color": "75b8ff",
		"description": "Copies the Relic Shelf multiplier of the Relic immediately to its RIGHT! Drag/reorder to aim it!",
	},
}


static func quota_target_for_shift(shift_number: int) -> int:
	if shift_number <= 0:
		return SHIFT_QUOTA_TARGETS_PTS[0]
	if shift_number <= SHIFT_QUOTA_TARGETS_PTS.size():
		return SHIFT_QUOTA_TARGETS_PTS[shift_number - 1]
	var extra_shifts := shift_number - SHIFT_QUOTA_TARGETS_PTS.size()
	var base := float(SHIFT_QUOTA_TARGETS_PTS[SHIFT_QUOTA_TARGETS_PTS.size() - 1])
	return roundi(base * pow(2.05, float(extra_shifts)) / 50.0) * 50


## Kept as alias for callers/tests inspecting shift target.
static func tribute_target_for_shift(shift_number: int) -> int:
	return quota_target_for_shift(shift_number)


static func act_number_for_shift(shift_number: int) -> int:
	if shift_number <= 3:
		return 1
	if shift_number <= 6:
		return 2
	if shift_number <= 9:
		return 3
	return 4


static func boss_audit_for_shift(shift_number: int) -> Dictionary:
	if BOSS_AUDITS.has(shift_number):
		return (BOSS_AUDITS[shift_number] as Dictionary).duplicate(true)
	if shift_number > 9 and shift_number % 3 == 0:
		return {
			"id": &"overtime_audit",
			"title": "OVERTIME BOSS AUDIT · SHIFT %d" % shift_number,
			"subtitle": "Fox Raiders & Rooster Blitz combine! Exponential Quota Check!",
			"banner_color": "ff6b6b",
		}
	return {}


static func hen_plot_unlock_cost_cents(currently_employed: int) -> int:
	match currently_employed:
		1:
			return 1500
		2:
			return 2200
		3:
			return 3600
		4:
			return 5800
		5:
			return 9000
		_:
			return 999999


static func adjacent_desks(desk_index: int) -> Array[int]:
	var out: Array[int] = []
	if DESK_NEIGHBORS.has(desk_index):
		for n_val in DESK_NEIGHBORS[desk_index]:
			out.append(int(n_val))
	return out
