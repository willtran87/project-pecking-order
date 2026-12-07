class_name TributeCardArt
extends RefCounted

## Collector-grade Art-Deco vector SVG illustration generator & cache for:
## - Full bespoke Playing Card faces (symmetric corner indices, guilloche paper,
##   court regalia for Ranks 8-10, wax seals, steel paperclips, glass facets)
## - All 20 Synergy Relics (scenic framed Joker illustrations)
## - Executive Pocket Memos, Wax Stamp Packs, and Foil Booster Packs.

static var _tex_cache: Dictionary = {}


static func claim_card_face_texture(
	suit_id: StringName,
	rank: int,
	chips: int,
	enhancement: StringName = &"",
	seal: StringName = &"",
	in_tray: StringName = &"",
	selected: bool = false,
	debuffed: bool = false,
) -> Texture2D:
	var key := "card:%s:%d:%d:%s:%s:%s:%d:%d" % [
		String(suit_id),
		rank,
		chips,
		String(enhancement),
		String(seal),
		String(in_tray),
		1 if selected else 0,
		1 if debuffed else 0,
	]
	if _tex_cache.has(key):
		return _tex_cache[key] as Texture2D
	var svg := _build_full_playing_card_svg(suit_id, rank, chips, enhancement, seal, in_tray, selected, debuffed)
	var tex := _svg_to_texture(svg, 208, 292)
	_tex_cache[key] = tex
	return tex


static func relic_texture(relic_id: StringName) -> Texture2D:
	var key := "relic_v2:%s" % String(relic_id)
	if _tex_cache.has(key):
		return _tex_cache[key] as Texture2D
	var svg := _build_relic_svg(relic_id)
	var tex := _svg_to_texture(svg, 280, 160)
	_tex_cache[key] = tex
	return tex


static func memo_texture(memo_id: StringName) -> Texture2D:
	var key := "memo_v2:%s" % String(memo_id)
	if _tex_cache.has(key):
		return _tex_cache[key] as Texture2D
	var svg := _build_memo_svg(memo_id)
	var tex := _svg_to_texture(svg, 72, 72)
	_tex_cache[key] = tex
	return tex


static func claim_suit_texture(suit_id: StringName) -> Texture2D:
	var key := "suit_v2:%s" % String(suit_id)
	if _tex_cache.has(key):
		return _tex_cache[key] as Texture2D
	var svg := _build_suit_svg(suit_id)
	var tex := _svg_to_texture(svg, 48, 48)
	_tex_cache[key] = tex
	return tex


static func stamp_pack_texture(seal_id: StringName) -> Texture2D:
	var key := "stamp_v2:%s" % String(seal_id)
	if _tex_cache.has(key):
		return _tex_cache[key] as Texture2D
	var svg := _build_stamp_svg(seal_id)
	var tex := _svg_to_texture(svg, 72, 72)
	_tex_cache[key] = tex
	return tex


static func claim_medallion_texture(suit_id: StringName, enhancement: StringName = &"") -> Texture2D:
	var key := "med_v2:%s:%s" % [String(suit_id), String(enhancement)]
	if _tex_cache.has(key):
		return _tex_cache[key] as Texture2D
	var svg := _build_medallion_svg(suit_id, enhancement)
	var tex := _svg_to_texture(svg, 96, 96)
	_tex_cache[key] = tex
	return tex


static func booster_pack_texture(pack_id: StringName) -> Texture2D:
	var key := "pack_v2:%s" % String(pack_id)
	if _tex_cache.has(key):
		return _tex_cache[key] as Texture2D
	var svg := _build_booster_pack_svg(pack_id)
	var tex := _svg_to_texture(svg, 112, 76)
	_tex_cache[key] = tex
	return tex


static func _svg_to_texture(svg: String, fallback_w: int, fallback_h: int) -> Texture2D:
	var img := Image.new()
	var err := img.load_svg_from_string(svg)
	if err != OK or img.is_empty():
		img = Image.create_empty(fallback_w, fallback_h, false, Image.FORMAT_RGBA8)
		img.fill(Color(0.14, 0.24, 0.30, 1.0))
	return ImageTexture.create_from_image(img)


static func _build_full_playing_card_svg(
	suit_id: StringName,
	rank: int,
	chips: int,
	enhancement: StringName,
	seal: StringName,
	in_tray: StringName,
	selected: bool,
	debuffed: bool,
) -> String:
	# Suit ink & trim palette
	var ink := "#b86b0b"
	var trim := "#e09b24"
	var soft_halo := "#ffe8a3"
	var suit_pip := ""
	match suit_id:
		&"gold_yolk":
			ink = "#9e5808"
			trim = "#e59a1a"
			soft_halo = "#ffebb3"
			suit_pip = """<ellipse cx="0" cy="0" rx="8.5" ry="11.5" fill="#fff7df" stroke="#d98714" stroke-width="2.2"/><circle cx="0" cy="2.5" r="4.8" fill="#ff9e1b"/>"""
		&"fox_hazard":
			ink = "#a82024"
			trim = "#d93b3b"
			soft_halo = "#ffd6d1"
			suit_pip = """<polygon points="-9,-9 -3,-1 3,-1 9,-9 10,4 0,12 -10,4" fill="#e0433e" stroke="#6e1616" stroke-width="1.8" stroke-linejoin="round"/><circle cx="-3.5" cy="2" r="1.5" fill="#ffd84d"/><circle cx="3.5" cy="2" r="1.5" fill="#ffd84d"/>"""
		&"coop_union":
			ink = "#16693d"
			trim = "#268f58"
			soft_halo = "#ccf5dd"
			suit_pip = """<path d="M0,-11 L10,-6 L8.5,5 Q0,12 0,12 Q0,12 -8.5,5 L-10,-6 Z" fill="#268552" stroke="#114528" stroke-width="1.9"/><circle cx="0" cy="-1" r="3.8" fill="#a8f7c6"/>"""
		_:
			ink = "#5c259e"
			trim = "#8844d9"
			soft_halo = "#e8d4ff"
			suit_pip = """<polygon points="-10,7 -8,-6 -3,0 0,-9 3,0 8,-6 10,7" fill="#8b4be0" stroke="#391569" stroke-width="1.8" stroke-linejoin="round"/><rect x="-9" y="7" width="18" height="3.5" rx="1.5" fill="#f5c542"/>"""

	if enhancement == &"wild":
		ink = "#5e229e"
		trim = "#b35cff"
		soft_halo = "#f2dbff"

	# Cardstock paper gradient
	var paper_a := "#fffdf8"
	var paper_b := "#f5ebd4"
	var outer_stroke := "#18d48b" if selected else trim
	var outer_width := "6" if selected else "4"
	var fx_overlay := ""

	if debuffed:
		paper_a = "#e0d9cf"
		paper_b = "#c9bfb2"
		ink = "#6e655c"
		trim = "#8a7f73"
		outer_stroke = "#7a6e63"
		fx_overlay += """<line x1="28" y1="44" x2="180" y2="248" stroke="#8a2c2c" stroke-width="5" stroke-opacity="0.42" stroke-linecap="round"/>
		<line x1="180" y1="44" x2="28" y2="248" stroke="#8a2c2c" stroke-width="5" stroke-opacity="0.42" stroke-linecap="round"/>"""
	elif enhancement == &"glass":
		paper_a = "#f2fdff"
		paper_b = "#cdefff"
		outer_stroke = "#18d48b" if selected else "#52ccf5"
		fx_overlay += """
			<polygon points="14,36 96,14 52,138 14,112" fill="#ffffff" fill-opacity="0.45"/>
			<polygon points="194,82 128,168 194,210" fill="#8ae5ff" fill-opacity="0.26"/>
			<line x1="24" y1="26" x2="184" y2="262" stroke="#ffffff" stroke-width="2.5" stroke-opacity="0.65"/>
			<line x1="56" y1="18" x2="190" y2="196" stroke="#a6ecff" stroke-width="1.8" stroke-opacity="0.55"/>
		"""
	elif enhancement == &"wild":
		paper_a = "#fdf7ff"
		paper_b = "#edd9ff"
		fx_overlay += """
			<circle cx="104" cy="138" r="76" fill="none" stroke="#d49eff" stroke-width="1.6" stroke-dasharray="5 4"/>
		"""
	elif enhancement == &"lucky":
		paper_a = "#fffef5"
		paper_b = "#f5ebc4"
		fx_overlay += """
			<circle cx="104" cy="138" r="72" fill="none" stroke="#ebd06b" stroke-width="2" stroke-dasharray="3 5"/>
		"""
	elif in_tray == &"steel_clip":
		paper_a = "#f5f9fc"
		paper_b = "#dce6f0"
	elif in_tray == &"bond_coupon":
		paper_a = "#fffdf2"
		paper_b = "#f9e7b2"

	# Center Crest Artwork (Court Regalia for Ranks 8, 9, 10!)
	var is_court := rank >= 8
	var center_art := _build_card_center_illustration(suit_id, enhancement, is_court, soft_halo)

	# Physical Attachments (Paperclip, Bond perforation, Wax Seal)
	var attachments := ""
	if in_tray == &"steel_clip":
		attachments += """
			<path d="M148,4 L148,46 C148,58 168,58 168,46 L168,14 C168,7 155,7 155,14 L155,41" fill="none" stroke="#536878" stroke-width="5.5" stroke-linecap="round"/>
			<path d="M148,4 L148,46 C148,58 168,58 168,46 L168,14 C168,7 155,7 155,14 L155,41" fill="none" stroke="#e6f2fa" stroke-width="2.0" stroke-linecap="round"/>
		"""
	elif in_tray == &"bond_coupon":
		attachments += """
			<line x1="18" y1="224" x2="190" y2="224" stroke="#b88418" stroke-width="2" stroke-dasharray="5 4"/>
			<circle cx="14" cy="224" r="5" fill="#182b24"/>
			<circle cx="194" cy="224" r="5" fill="#182b24"/>
		"""

	if seal != &"":
		var w_fill := "#cf2538"
		var w_rim := "#ff9aa6"
		var w_txt := "2×"
		if seal == &"polychrome":
			w_fill = "#8c26b8"
			w_rim = "#f5a8ff"
			w_txt = "×1.5"
		elif seal == &"gold_wax":
			w_fill = "#c98a12"
			w_rim = "#ffea8a"
			w_txt = "+$3"
		attachments += """
			<g transform="translate(162, 54)">
				<polygon points="-8,14 -15,34 -6,29 0,36 4,16" fill="{WF}" opacity="0.9"/>
				<polygon points="8,14 15,34 6,29 0,36 -4,16" fill="{WF}" opacity="0.78"/>
				<circle cx="0" cy="0" r="22" fill="{WF}" stroke="{WR}" stroke-width="2.4"/>
				<circle cx="0" cy="0" r="15.5" fill="none" stroke="#fff6e8" stroke-width="1.6" stroke-dasharray="3 2"/>
			</g>
		""".replace("{WF}", w_fill).replace("{WR}", w_rim)

	# Crisp Bottom Ribbon Pill (text rendered crisply via native Godot Label!)
	var pill_bg := "#ede1c7"
	var pill_stroke := trim
	if debuffed:
		pill_bg = "#522424"
		pill_stroke = "#a84c4c"
	elif enhancement == &"glass":
		pill_bg = "#135875"
		pill_stroke = "#7be3ff"
	elif enhancement == &"wild":
		pill_bg = "#4d207a"
		pill_stroke = "#d596ff"
	elif seal == &"red_encore":
		pill_bg = "#7d1b29"
		pill_stroke = "#ff8c9b"
	elif seal == &"polychrome":
		pill_bg = "#691d82"
		pill_stroke = "#f099ff"
	elif seal == &"gold_wax":
		pill_bg = "#785008"
		pill_stroke = "#ffdf73"
	elif enhancement == &"lucky":
		pill_bg = "#1f6138"
		pill_stroke = "#82f0a9"
	elif in_tray == &"steel_clip":
		pill_bg = "#1f496b"
		pill_stroke = "#8cd0ff"
	elif in_tray == &"bond_coupon":
		pill_bg = "#215c3d"
		pill_stroke = "#85eba8"
	elif selected:
		pill_bg = "#146947"
		pill_stroke = "#6ff0b4"

	return """<svg xmlns="http://www.w3.org/2000/svg" width="208" height="292" viewBox="0 0 208 292">
		<defs>
			<linearGradient id="cardstock" x1="0" y1="0" x2="0.2" y2="1">
				<stop offset="0%" stop-color="{PA}"/>
				<stop offset="100%" stop-color="{PB}"/>
			</linearGradient>
		</defs>
		<!-- Outer Poker Card Body -->
		<rect x="4" y="4" width="200" height="284" rx="16" fill="url(#cardstock)" stroke="{OSTROKE}" stroke-width="{OWIDTH}"/>
		<!-- Art-Deco Inner Pinstripe Frame -->
		<rect x="14" y="14" width="180" height="264" rx="10" fill="none" stroke="{TRIM}" stroke-width="1.6" stroke-opacity="0.62"/>
		<rect x="18" y="18" width="172" height="256" rx="7" fill="none" stroke="{TRIM}" stroke-width="0.9" stroke-opacity="0.35"/>
		<!-- Subtle Corner Filigree Diamonds -->
		<polygon points="18,32 23,27 28,32 23,37" fill="{TRIM}" fill-opacity="0.32"/>
		<polygon points="180,32 185,27 190,32 185,37" fill="{TRIM}" fill-opacity="0.32"/>
		<polygon points="18,260 23,255 28,260 23,265" fill="{TRIM}" fill-opacity="0.32"/>
		<polygon points="180,260 185,255 190,260 185,265" fill="{TRIM}" fill-opacity="0.32"/>

		<!-- Top-Left & Mirrored Bottom-Right Suit Pips (paired with native Rank Labels) -->
		<g transform="translate(35, 73)">{PIP}</g>
		<g transform="translate(208, 292) rotate(180)">
			<g transform="translate(35, 73)">{PIP}</g>
		</g>

		<!-- Center Medallion & Court Illustration -->
		<g transform="translate(104, 134)">
			{CENTER}
		</g>

		{FX}
		{ATTACH}

		<!-- Unclipped Bottom Ribbon Badge Frame -->
		<rect x="26" y="232" width="156" height="30" rx="9" fill="{PBG}" stroke="{PST}" stroke-width="2"/>
	</svg>""".replace("{PA}", paper_a).replace("{PB}", paper_b).replace("{OSTROKE}", outer_stroke).replace("{OWIDTH}", outer_width).replace("{TRIM}", trim).replace("{PIP}", suit_pip).replace("{CENTER}", center_art).replace("{FX}", fx_overlay).replace("{ATTACH}", attachments).replace("{PBG}", pill_bg).replace("{PST}", pill_stroke)


static func _build_card_center_illustration(suit_id: StringName, enhancement: StringName, is_court: bool, soft_halo: String) -> String:
	var crown_top := ""
	if is_court:
		crown_top = """
			<polygon points="-24,-54 -18,-72 -8,-61 0,-76 8,-61 18,-72 24,-54" fill="#ffd64d" stroke="#7a4c08" stroke-width="2.4" stroke-linejoin="round"/>
			<circle cx="0" cy="-76" r="3.5" fill="#ff5470"/>
			<circle cx="-18" cy="-72" r="3" fill="#6fe8ff"/>
			<circle cx="18" cy="-72" r="3" fill="#6fe8ff"/>
		"""
	if enhancement == &"wild":
		return """
			<circle cx="0" cy="0" r="58" fill="#2c1942" stroke="#d58cff" stroke-width="3.5"/>
			<circle cx="0" cy="0" r="50" fill="none" stroke="#ffd86b" stroke-width="1.8" stroke-dasharray="4 3"/>
			<path d="M0,-46 A46,46 0 0,1 46,0 L0,0 Z" fill="#f5a623"/>
			<path d="M46,0 A46,46 0 0,1 0,46 L0,0 Z" fill="#e64c4c"/>
			<path d="M0,46 A46,46 0 0,1 -46,0 L0,0 Z" fill="#28a866"/>
			<path d="M-46,0 A46,46 0 0,1 0,-46 L0,0 Z" fill="#8f52e0"/>
			<polygon points="0,-34 9,-9 34,0 9,9 0,34 -9,9 -34,0 -9,-9" fill="#fffdf7" stroke="#241436" stroke-width="2.6"/>
			<circle cx="0" cy="0" r="8" fill="#ffd859" stroke="#241436" stroke-width="2"/>
		""" + crown_top

	match suit_id:
		&"gold_yolk":
			return """
				<circle cx="0" cy="0" r="56" fill="{HALO}" stroke="#e59a1a" stroke-width="3"/>
				<circle cx="0" cy="0" r="48" fill="none" stroke="#c97c10" stroke-width="1.4" stroke-dasharray="5 3"/>
				<!-- Art-Deco Sunburst Rays -->
				<polygon points="0,-50 8,-24 34,-34 18,-10 48,0 18,10 34,34 8,24 0,50 -8,24 -34,34 -18,10 -48,0 -18,-10 -34,-34 -8,-24" fill="#ffc947" fill-opacity="0.52"/>
				<!-- Brass Chalice Pedestal -->
				<path d="M-24,22 Q0,40 24,22 L16,38 L26,44 L-26,44 L-16,38 Z" fill="#d99016" stroke="#6e4206" stroke-width="2.4" stroke-linejoin="round"/>
				<!-- Shaded Ivory & Gold Egg -->
				<ellipse cx="0" cy="-2" rx="25" ry="33" fill="#fffdf6" stroke="#b86b0b" stroke-width="3"/>
				<ellipse cx="3" cy="4" rx="20" ry="26" fill="#fff3cf"/>
				<circle cx="0" cy="8" r="14" fill="#ff9d14" stroke="#cc6b04" stroke-width="2"/>
				<circle cx="-5" cy="3" r="4.8" fill="#ffe89c"/>
				<ellipse cx="-9" cy="-16" rx="4" ry="8" transform="rotate(-22 -9 -16)" fill="#ffffff"/>
			""".replace("{HALO}", soft_halo) + crown_top
		&"fox_hazard":
			return """
				<circle cx="0" cy="0" r="56" fill="{HALO}" stroke="#cf3636" stroke-width="3"/>
				<circle cx="0" cy="0" r="48" fill="none" stroke="#9e2121" stroke-width="1.4" stroke-dasharray="6 3"/>
				<!-- Corporate Collar & Gold Tie -->
				<polygon points="-28,28 0,46 28,28 18,48 -18,48" fill="#242b35" stroke="#14181f" stroke-width="2"/>
				<polygon points="-5,30 5,30 7,47 0,52 -7,47" fill="#ffd24c" stroke="#7a4c08" stroke-width="1.6"/>
				<!-- Sly Art-Deco Fox Head -->
				<polygon points="-38,-38 -14,-12 14,-12 38,-38 42,8 0,40 -42,8" fill="#e0433e" stroke="#5c1111" stroke-width="3" stroke-linejoin="round"/>
				<polygon points="-31,-30 -17,-12 -33,-4" fill="#ffb3ab"/>
				<polygon points="31,-30 17,-12 33,-4" fill="#ffb3ab"/>
				<!-- Cream Cheek Ruffs -->
				<polygon points="-38,6 0,38 0,12 -22,0" fill="#fff8f0"/>
				<polygon points="38,6 0,38 0,12 22,0" fill="#fff8f0"/>
				<!-- Amber Slit Eyes & Snout -->
				<polygon points="-23,-2 -8,3 -14,9 -26,4" fill="#ffe047" stroke="#1f1010" stroke-width="2"/>
				<polygon points="23,-2 8,3 14,9 26,4" fill="#ffe047" stroke="#1f1010" stroke-width="2"/>
				<line x1="-16" y1="0" x2="-16" y2="7" stroke="#1f1010" stroke-width="2.2"/>
				<line x1="16" y1="0" x2="16" y2="7" stroke="#1f1010" stroke-width="2.2"/>
				<polygon points="-6,28 6,28 0,36" fill="#1f1212"/>
			""".replace("{HALO}", soft_halo) + crown_top
		&"coop_union":
			return """
				<circle cx="0" cy="0" r="56" fill="{HALO}" stroke="#23824d" stroke-width="3"/>
				<circle cx="0" cy="0" r="48" fill="none" stroke="#186138" stroke-width="1.4" stroke-dasharray="5 3"/>
				<!-- Heraldic Emerald Guild Shield -->
				<path d="M0,-44 L38,-28 L33,12 Q0,46 0,46 Q0,46 -33,12 L-38,-28 Z" fill="#1e7a48" stroke="#0e3d23" stroke-width="3.2" stroke-linejoin="round"/>
				<path d="M0,-36 L29,-23 L25,9 Q0,36 0,36 L0,-36 Z" fill="#2ca162" fill-opacity="0.55"/>
				<path d="M0,-36 L29,-23 L25,9 Q0,36 0,36 Q0,36 -25,9 L-29,-23 Z" fill="none" stroke="#ffd966" stroke-width="2"/>
				<!-- Golden Coop Egg & Three Union Stars -->
				<ellipse cx="0" cy="2" rx="14" ry="19" fill="#fff9e6" stroke="#ffd24d" stroke-width="2.6"/>
				<circle cx="0" cy="6" r="7" fill="#74f0a8"/>
				<circle cx="-16" cy="-18" r="3.5" fill="#ffe478"/>
				<circle cx="0" cy="-22" r="4" fill="#ffe478"/>
				<circle cx="16" cy="-18" r="3.5" fill="#ffe478"/>
			""".replace("{HALO}", soft_halo) + crown_top
		_:
			return """
				<circle cx="0" cy="0" r="56" fill="{HALO}" stroke="#7a3ec9" stroke-width="3"/>
				<circle cx="0" cy="0" r="48" fill="none" stroke="#5a289c" stroke-width="1.4" stroke-dasharray="5 3"/>
				<!-- Velvet Cushion -->
				<path d="M-36,24 Q0,14 36,24 Q40,40 28,42 Q0,36 -28,42 Q-40,40 -36,24 Z" fill="#5e2196" stroke="#2f0d52" stroke-width="2.6"/>
				<circle cx="-34" cy="36" r="5" fill="#ffd24d"/>
				<circle cx="34" cy="36" r="5" fill="#ffd24d"/>
				<!-- Jeweled Faberge Egg -->
				<ellipse cx="0" cy="-2" rx="24" ry="32" fill="#9c56ed" stroke="#3c146e" stroke-width="3"/>
				<path d="M-23,-2 L0,-24 L23,-2 L0,20 Z" fill="none" stroke="#ffd859" stroke-width="2.6"/>
				<line x1="-24" y1="-2" x2="24" y2="-2" stroke="#ffd859" stroke-width="2.6"/>
				<circle cx="0" cy="-2" r="7.5" fill="#ff5c9e" stroke="#fff6ff" stroke-width="2"/>
				<circle cx="-13" cy="-2" r="3.5" fill="#70eeff"/>
				<circle cx="13" cy="-2" r="3.5" fill="#70eeff"/>
			""".replace("{HALO}", soft_halo) + crown_top


static func _build_relic_svg(relic_id: StringName) -> String:
	var body := ""
	var bg_top := "#183542"
	var bg_bot := "#0c1b24"
	var glow := "#356d7a"
	var rim := "#7ad9c1"
	match relic_id:
		&"blueprint_clipboard":
			bg_top = "#163b6e"
			bg_bot = "#0b1f3d"
			glow = "#2c6ec9"
			rim = "#8ac4ff"
			body = """
				<!-- Architectural Blueprint Sheet with Grid & Brass Clip -->
				<rect x="44" y="18" width="192" height="124" rx="8" fill="#1b4f94" stroke="#a6d4ff" stroke-width="3"/>
				<rect x="52" y="26" width="176" height="108" fill="none" stroke="#6eb2ff" stroke-width="1.2" stroke-dasharray="4 4"/>
				<line x1="96" y1="26" x2="96" y2="134" stroke="#6eb2ff" stroke-width="1" stroke-opacity="0.45"/>
				<line x1="140" y1="26" x2="140" y2="134" stroke="#6eb2ff" stroke-width="1" stroke-opacity="0.45"/>
				<line x1="184" y1="26" x2="184" y2="134" stroke="#6eb2ff" stroke-width="1" stroke-opacity="0.45"/>
				<line x1="52" y1="62" x2="228" y2="62" stroke="#6eb2ff" stroke-width="1" stroke-opacity="0.45"/>
				<line x1="52" y1="98" x2="228" y2="98" stroke="#6eb2ff" stroke-width="1" stroke-opacity="0.45"/>
				<!-- Brass Clipboard Clamp -->
				<rect x="108" y="10" width="64" height="16" rx="5" fill="#e6b84c" stroke="#fff3c4" stroke-width="2"/>
				<!-- Clone Schematic Cards & Bold Copy Arrow -->
				<rect x="68" y="46" width="44" height="62" rx="5" fill="#153c73" stroke="#ffffff" stroke-width="2.5" stroke-dasharray="5 3"/>
				<rect x="168" y="46" width="44" height="62" rx="5" fill="#2968b8" stroke="#ffffff" stroke-width="3"/>
				<circle cx="190" cy="77" r="11" fill="#ffd95e" stroke="#ffffff" stroke-width="2"/>
				<path d="M122 77 L156 77 M144 64 L159 77 L144 90" fill="none" stroke="#ffffff" stroke-width="6" stroke-linecap="round" stroke-linejoin="round"/>
			"""
		&"encore_red_wax":
			bg_top = "#421622"
			bg_bot = "#1f0910"
			glow = "#9e243b"
			rim = "#ff7a8a"
			body = """
				<!-- Cream Parchment Envelope + Ribbon Tails + Embossed Crimson Wax Seal -->
				<rect x="52" y="22" width="176" height="116" rx="8" fill="#fbf0d9" stroke="#d9b26f" stroke-width="2.5"/>
				<polyline points="54,24 140,86 226,24" fill="none" stroke="#cfa35c" stroke-width="2.5"/>
				<polygon points="126,90 108,146 126,136 138,148" fill="#b81d33"/>
				<polygon points="154,90 172,146 154,136 142,148" fill="#991528"/>
				<circle cx="140" cy="82" r="40" fill="#d9263e" stroke="#ff9eab" stroke-width="3.5"/>
				<circle cx="140" cy="82" r="30" fill="#b3192e" stroke="#ffd4da" stroke-width="2" stroke-dasharray="5 3"/>
				<polygon points="124,68 129,78 140,78 131,85 135,96 124,89 113,96 117,85 108,78 119,78" fill="#fff7f8"/>
				<polygon points="156,68 161,78 172,78 163,85 167,96 156,89 145,96 149,85 140,78 151,78" fill="#ffe082"/>
				<circle cx="88" cy="48" r="4" fill="#ffd86b"/>
				<circle cx="194" cy="52" r="4.5" fill="#ffd86b"/>
			"""
		&"flush_filing_cabinet":
			bg_top = "#163345"
			bg_bot = "#0b1a24"
			glow = "#2a6f8f"
			rim = "#78dcff"
			body = """
				<!-- Luxury Brass-Trimmed 4-Suit Filing Credenza -->
				<rect x="74" y="14" width="132" height="132" rx="8" fill="#1e4259" stroke="#8ce2ff" stroke-width="3"/>
				<rect x="86" y="24" width="108" height="24" rx="4" fill="#f5ad24" stroke="#fff3c4" stroke-width="2"/>
				<rect x="128" y="33" width="24" height="6" rx="3" fill="#5e3a08"/>
				<rect x="86" y="53" width="108" height="24" rx="4" fill="#e04848" stroke="#ffd4d4" stroke-width="2"/>
				<rect x="128" y="62" width="24" height="6" rx="3" fill="#5c1414"/>
				<rect x="86" y="82" width="108" height="24" rx="4" fill="#2da866" stroke="#c8ffe0" stroke-width="2"/>
				<rect x="128" y="91" width="24" height="6" rx="3" fill="#0f4528"/>
				<rect x="86" y="111" width="108" height="24" rx="4" fill="#8f4ee0" stroke="#ebd4ff" stroke-width="2"/>
				<rect x="128" y="120" width="24" height="6" rx="3" fill="#351463"/>
			"""
		&"rubber_stamp_turbo":
			rim = "#7fd8be"
			body = """
				<ellipse cx="140" cy="134" rx="74" ry="12" fill="#e6534b" fill-opacity="0.38"/>
				<rect x="76" y="106" width="128" height="20" rx="6" fill="#2c1d18" stroke="#f0c869" stroke-width="3"/>
				<rect x="84" y="124" width="112" height="8" rx="3" fill="#ff5e54"/>
				<rect x="96" y="84" width="88" height="24" rx="6" fill="#e0ad46" stroke="#fff1ba" stroke-width="2.2"/>
				<path d="M124 84 L130 44 C130 26 150 26 150 44 L156 84 Z" fill="#a8352b" stroke="#ffd980" stroke-width="2.8"/>
				<circle cx="140" cy="32" r="18" fill="#cf4538" stroke="#ffe291" stroke-width="3"/>
				<path d="M46 118 L66 106 M234 118 L214 106 M52 94 L72 92 M228 94 L208 92" stroke="#8cf5d4" stroke-width="4.5" stroke-linecap="round"/>
			"""
		&"espresso_iv_drip":
			bg_top = "#153645"
			glow = "#2c7a94"
			rim = "#7be3f7"
			body = """
				<line x1="96" y1="18" x2="96" y2="140" stroke="#d9eff7" stroke-width="6" stroke-linecap="round"/>
				<line x1="68" y1="140" x2="124" y2="140" stroke="#9ec4d4" stroke-width="6" stroke-linecap="round"/>
				<line x1="96" y1="22" x2="168" y2="22" stroke="#d9eff7" stroke-width="5" stroke-linecap="round"/>
				<rect x="136" y="30" width="64" height="76" rx="14" fill="#214959" stroke="#94eeff" stroke-width="3"/>
				<rect x="143" y="54" width="50" height="45" rx="9" fill="#5e3219"/>
				<ellipse cx="168" cy="56" rx="24" ry="5" fill="#d99b52"/>
				<path d="M168 106 C168 128 212 116 212 138" fill="none" stroke="#7be3f7" stroke-width="4.5" stroke-linecap="round"/>
				<circle cx="168" cy="42" r="5" fill="#ffe282"/>
			"""
		&"pneumatic_egg_magnet":
			rim = "#a4e386"
			body = """
				<path d="M56 44 Q140 132 224 48" fill="none" stroke="#d9483b" stroke-width="22" stroke-linecap="round"/>
				<path d="M56 44 L76 62 M224 48 L204 64" stroke="#dce6ed" stroke-width="22" stroke-linecap="round"/>
				<path d="M56 44 Q140 132 224 48" fill="none" stroke="#ffd978" stroke-width="4" stroke-dasharray="8 6"/>
				<ellipse cx="114" cy="56" rx="15" ry="20" transform="rotate(-18 114 56)" fill="#fff8e6" stroke="#d99b26" stroke-width="2.8"/>
				<ellipse cx="168" cy="58" rx="16" ry="22" transform="rotate(16 168 58)" fill="#ffd859" stroke="#fff9d6" stroke-width="2.8"/>
			"""
		&"executive_stopwatch":
			bg_top = "#2b2618"
			glow = "#8a6d24"
			rim = "#f5d46e"
			body = """
				<rect x="126" y="12" width="28" height="12" rx="4" fill="#ffd978" stroke="#8a5a10" stroke-width="2"/>
				<circle cx="140" cy="86" r="52" fill="#d9a438" stroke="#fff1b8" stroke-width="3.5"/>
				<circle cx="140" cy="86" r="41" fill="#fff9e8" stroke="#8f6314" stroke-width="2.5"/>
				<path d="M140,45 A41,41 0 0,1 181,86 L140,86 Z" fill="#ff6b57" fill-opacity="0.35"/>
				<line x1="140" y1="86" x2="140" y2="56" stroke="#1e2d38" stroke-width="5" stroke-linecap="round"/>
				<line x1="140" y1="86" x2="168" y2="86" stroke="#d93b2b" stroke-width="4.5" stroke-linecap="round"/>
				<circle cx="140" cy="86" r="6" fill="#d93b2b"/>
			"""
		&"double_yolk_incubator":
			bg_top = "#332615"
			glow = "#9e6919"
			rim = "#ffc45c"
			body = """
				<ellipse cx="140" cy="124" rx="78" ry="20" fill="#422d1b" stroke="#ffc45c" stroke-width="3"/>
				<path d="M72 120 C72 36 208 36 208 120 Z" fill="#ffe28a" fill-opacity="0.25" stroke="#ffebb3" stroke-width="3.2"/>
				<ellipse cx="116" cy="94" rx="21" ry="28" fill="#fff7e2" stroke="#e59a1a" stroke-width="2.8"/>
				<ellipse cx="164" cy="94" rx="21" ry="28" fill="#ffe484" stroke="#e59a1a" stroke-width="2.8"/>
				<circle cx="116" cy="98" r="10" fill="#ff961f"/>
				<circle cx="164" cy="98" r="10" fill="#ff961f"/>
			"""
		&"rooster_megaphone":
			bg_top = "#381e1a"
			glow = "#9e3b28"
			rim = "#ff9966"
			body = """
				<polygon points="72,86 188,36 188,124 72,102" fill="#e64c3c" stroke="#ffe082" stroke-width="3.5" stroke-linejoin="round"/>
				<rect x="54" y="84" width="22" height="20" rx="5" fill="#ffd670" stroke="#7a4508" stroke-width="2"/>
				<path d="M84 102 L96 138 L114 138 L102 105 Z" fill="#263842" stroke="#ffe082" stroke-width="2.5"/>
				<path d="M204 54 Q224 80 204 106" fill="none" stroke="#ffe896" stroke-width="5" stroke-linecap="round"/>
				<path d="M220 38 Q248 80 220 122" fill="none" stroke="#ff9966" stroke-width="4.5" stroke-linecap="round"/>
			"""
		&"bouncer_goose_whistle":
			bg_top = "#2b2e1a"
			glow = "#787d28"
			rim = "#f5cf64"
			body = """
				<circle cx="118" cy="88" r="38" fill="#ebc554" stroke="#fff5c4" stroke-width="3.5"/>
				<rect x="142" y="60" width="68" height="26" rx="7" fill="#ebc554" stroke="#fff5c4" stroke-width="3.5"/>
				<circle cx="118" cy="88" r="14" fill="#261f14"/>
				<rect x="86" y="48" width="64" height="15" rx="4" fill="#141d24" stroke="#8cf5be" stroke-width="2"/>
				<path d="M218 58 L240 42 M222 74 L246 74" stroke="#9ef5be" stroke-width="4.5" stroke-linecap="round"/>
			"""
		&"adjacent_pneumatic_tube":
			bg_top = "#162d40"
			glow = "#2b6c99"
			rim = "#8ad0ff"
			body = """
				<rect x="48" y="88" width="48" height="40" rx="6" fill="#274b63" stroke="#8ad0ff" stroke-width="3"/>
				<rect x="184" y="88" width="48" height="40" rx="6" fill="#274b63" stroke="#8ad0ff" stroke-width="3"/>
				<path d="M72 88 C72 22 208 22 208 88" fill="none" stroke="#7cc8fa" stroke-width="16" stroke-linecap="round"/>
				<path d="M72 88 C72 22 208 22 208 88" fill="none" stroke="#effbff" stroke-width="4" stroke-dasharray="10 8"/>
				<circle cx="140" cy="40" r="14" fill="#ffd95e" stroke="#ffffff" stroke-width="3"/>
			"""
		&"broken_shell_shelter":
			bg_top = "#2e1c38"
			glow = "#7c3b99"
			rim = "#eba2f5"
			body = """
				<path d="M84 96 C84 138 196 138 196 96 L176 78 L158 96 L140 72 L122 96 L104 78 Z" fill="#fff6e5" stroke="#ffd866" stroke-width="3.5" stroke-linejoin="round"/>
				<circle cx="140" cy="54" r="24" fill="#ffba38" stroke="#fff5bf" stroke-width="3"/>
				<line x1="140" y1="38" x2="140" y2="70" stroke="#36210a" stroke-width="3.5" stroke-linecap="round"/>
				<path d="M148 45 C132 42 130 53 140 54 C150 55 148 66 132 63" fill="none" stroke="#36210a" stroke-width="3.5" stroke-linecap="round"/>
			"""
		&"golden_goose_cert":
			bg_top = "#382b10"
			glow = "#9e761b"
			rim = "#ffde59"
			body = """
				<rect x="58" y="24" width="164" height="112" rx="9" fill="#fff7df" stroke="#ffde59" stroke-width="3.5"/>
				<rect x="68" y="34" width="144" height="92" rx="5" fill="none" stroke="#cfa13c" stroke-width="1.6"/>
				<line x1="84" y1="54" x2="196" y2="54" stroke="#8f6c22" stroke-width="4"/>
				<line x1="84" y1="74" x2="168" y2="74" stroke="#b89344" stroke-width="3"/>
				<line x1="84" y1="92" x2="156" y2="92" stroke="#b89344" stroke-width="3"/>
				<circle cx="186" cy="96" r="20" fill="#f5b427" stroke="#8f4c0e" stroke-width="2.8"/>
				<ellipse cx="108" cy="108" rx="13" ry="17" fill="#ffde59" stroke="#9e6d11" stroke-width="2.5"/>
			"""
		&"compound_nest_egg":
			bg_top = "#143627"
			glow = "#268255"
			rim = "#82f5b0"
			body = """
				<ellipse cx="140" cy="122" rx="70" ry="18" fill="#704e2c" stroke="#deb05d" stroke-width="3"/>
				<ellipse cx="116" cy="92" rx="20" ry="27" fill="#82f5b0" stroke="#ebfff2" stroke-width="2.8"/>
				<ellipse cx="164" cy="92" rx="20" ry="27" fill="#ffde59" stroke="#fff8d4" stroke-width="2.8"/>
				<polyline points="56,102 102,68 138,78 218,28" fill="none" stroke="#a6ffca" stroke-width="6" stroke-linecap="round" stroke-linejoin="round"/>
				<polygon points="226,24 204,25 216,44" fill="#a6ffca"/>
			"""
		&"shredder_confetti":
			bg_top = "#16332c"
			glow = "#267a63"
			rim = "#92f0bc"
			body = """
				<rect x="82" y="60" width="116" height="68" rx="9" fill="#243a45" stroke="#92f0bc" stroke-width="3"/>
				<rect x="94" y="20" width="92" height="42" rx="5" fill="#fff7e2" stroke="#deb55e" stroke-width="2.5"/>
				<line x1="110" y1="96" x2="104" y2="144" stroke="#ffde59" stroke-width="6" stroke-linecap="round"/>
				<line x1="140" y1="96" x2="140" y2="148" stroke="#92f0bc" stroke-width="6" stroke-linecap="round"/>
				<line x1="170" y1="96" x2="176" y2="144" stroke="#ff82ca" stroke-width="6" stroke-linecap="round"/>
			"""
		&"straight_conveyor":
			bg_top = "#302614"
			glow = "#8c6820"
			rim = "#ffd66e"
			body = """
				<rect x="42" y="96" width="196" height="28" rx="14" fill="#3d3122" stroke="#ffd66e" stroke-width="3"/>
				<circle cx="70" cy="110" r="8" fill="#ffd66e"/>
				<circle cx="140" cy="110" r="8" fill="#ffd66e"/>
				<circle cx="210" cy="110" r="8" fill="#ffd66e"/>
				<rect x="64" y="48" width="38" height="44" rx="5" fill="#fff7e2" stroke="#ffd66e" stroke-width="2.5"/>
				<rect x="121" y="38" width="38" height="54" rx="5" fill="#fff7e2" stroke="#ffd66e" stroke-width="2.5"/>
				<rect x="178" y="28" width="38" height="64" rx="5" fill="#fff7e2" stroke="#ffd66e" stroke-width="2.5"/>
			"""
		&"vagabond_thermos":
			bg_top = "#332019"
			glow = "#8f452b"
			rim = "#ffa680"
			body = """
				<rect x="108" y="40" width="64" height="98" rx="12" fill="#cf4e36" stroke="#ffd8c4" stroke-width="3"/>
				<rect x="116" y="18" width="48" height="22" rx="7" fill="#dee5eb" stroke="#ffffff" stroke-width="2"/>
				<path d="M172 58 C196 58 196 98 172 98" fill="none" stroke="#ffd8c4" stroke-width="6" stroke-linecap="round"/>
				<rect x="118" y="72" width="44" height="28" rx="4" fill="#ffd970"/>
			"""
		&"open_floor_plan":
			bg_top = "#1f3318"
			glow = "#4c8529"
			rim = "#a4f584"
			body = """
				<rect x="64" y="74" width="88" height="44" rx="7" fill="#ebb538" stroke="#fff5c4" stroke-width="3"/>
				<path d="M156 62 L196 118 L156 118 Z" fill="#a2b4bf" stroke="#fff5c4" stroke-width="2.5"/>
				<circle cx="88" cy="122" r="15" fill="#232d33" stroke="#a4f584" stroke-width="3"/>
				<circle cx="132" cy="122" r="15" fill="#232d33" stroke="#a4f584" stroke-width="3"/>
			"""
		&"glass_incubator":
			bg_top = "#12303b"
			glow = "#257b96"
			rim = "#a6eeff"
			body = """
				<polygon points="140,18 206,80 140,142 74,80" fill="#7be8ff" fill-opacity="0.36" stroke="#e6fcff" stroke-width="3.5"/>
				<line x1="106" y1="48" x2="174" y2="112" stroke="#ffffff" stroke-width="2.5" stroke-opacity="0.7"/>
				<ellipse cx="140" cy="82" rx="22" ry="30" fill="#fff9e3" stroke="#ffdc63" stroke-width="3"/>
				<circle cx="140" cy="88" r="10" fill="#ff9d1c"/>
			"""
		_:
			bg_top = "#381635"
			bg_bot = "#1a0919"
			glow = "#96298c"
			rim = "#ff78cf"
			body = """
				<line x1="140" y1="8" x2="140" y2="36" stroke="#ffeaf8" stroke-width="4"/>
				<circle cx="140" cy="82" r="46" fill="#de4eb8" stroke="#fff2fc" stroke-width="3.5"/>
				<ellipse cx="140" cy="82" rx="46" ry="17" fill="none" stroke="#fff2fc" stroke-width="2.4"/>
				<ellipse cx="140" cy="82" rx="19" ry="46" fill="none" stroke="#fff2fc" stroke-width="2.4"/>
				<circle cx="68" cy="48" r="7" fill="#70f5ff"/>
				<circle cx="216" cy="54" r="8" fill="#ffe663"/>
				<circle cx="78" cy="118" r="6.5" fill="#96f7ac"/>
				<circle cx="208" cy="114" r="7.5" fill="#ff91de"/>
			"""

	return """<svg xmlns="http://www.w3.org/2000/svg" width="280" height="160" viewBox="0 0 280 160">
		<defs>
			<linearGradient id="rbg" x1="0" y1="0" x2="0" y2="1">
				<stop offset="0%" stop-color="{TOP}"/>
				<stop offset="100%" stop-color="{BOT}"/>
			</linearGradient>
			<radialGradient id="rglow" cx="50%" cy="50%" r="55%">
				<stop offset="0%" stop-color="{GLOW}" stop-opacity="0.58"/>
				<stop offset="100%" stop-color="{BOT}" stop-opacity="0.0"/>
			</radialGradient>
		</defs>
		<rect x="3" y="3" width="274" height="154" rx="14" fill="url(#rbg)" stroke="{RIM}" stroke-width="3.5"/>
		<rect x="10" y="10" width="260" height="140" rx="9" fill="url(#rglow)" stroke="{RIM}" stroke-width="1.2" stroke-opacity="0.48"/>
		<!-- Art-Deco Corner Brackets -->
		<polyline points="16,30 16,16 30,16" fill="none" stroke="{RIM}" stroke-width="2.4"/>
		<polyline points="250,16 264,16 264,30" fill="none" stroke="{RIM}" stroke-width="2.4"/>
		<polyline points="16,130 16,144 30,144" fill="none" stroke="{RIM}" stroke-width="2.4"/>
		<polyline points="250,144 264,144 264,130" fill="none" stroke="{RIM}" stroke-width="2.4"/>
		{BODY}
	</svg>""".replace("{TOP}", bg_top).replace("{BOT}", bg_bot).replace("{GLOW}", glow).replace("{RIM}", rim).replace("{BODY}", body)


static func _build_memo_svg(memo_id: StringName) -> String:
	var rim := "#92e8a7"
	var body := ""
	match memo_id:
		&"burn_shredder":
			rim = "#ff756b"
			body = """
				<rect x="18" y="12" width="36" height="24" rx="4" fill="#fff5e0" stroke="#d94e4a" stroke-width="2.6"/>
				<line x1="12" y1="38" x2="60" y2="38" stroke="#ffd866" stroke-width="4"/>
				<line x1="23" y1="41" x2="20" y2="59" stroke="#ff756b" stroke-width="4" stroke-linecap="round"/>
				<line x1="36" y1="41" x2="36" y2="61" stroke="#ffa85c" stroke-width="4" stroke-linecap="round"/>
				<line x1="49" y1="41" x2="52" y2="59" stroke="#ff756b" stroke-width="4" stroke-linecap="round"/>
			"""
		&"xerox_clone":
			rim = "#75d4ff"
			body = """
				<rect x="14" y="18" width="28" height="38" rx="5" fill="#23495e" stroke="#75d4ff" stroke-width="2.6"/>
				<rect x="30" y="12" width="28" height="38" rx="5" fill="#effcff" stroke="#75d4ff" stroke-width="2.8"/>
				<circle cx="44" cy="31" r="7" fill="#2ea8e6"/>
			"""
		&"glass_coat":
			rim = "#a8f0ff"
			body = """
				<polygon points="36,10 56,29 48,59 24,59 16,29" fill="#8ceaff" fill-opacity="0.48" stroke="#e6fcff" stroke-width="2.8"/>
				<line x1="25" y1="20" x2="47" y2="52" stroke="#ffffff" stroke-width="2.8"/>
			"""
		&"omni_wild_stamp":
			rim = "#e299ff"
			body = """
				<circle cx="27" cy="27" r="11" fill="#ffad2e"/>
				<circle cx="45" cy="27" r="11" fill="#ff5e68"/>
				<circle cx="27" cy="45" r="11" fill="#3cd07d"/>
				<circle cx="45" cy="45" r="11" fill="#aa6eff"/>
				<circle cx="36" cy="36" r="8" fill="#ffffff"/>
			"""
		&"pizza_party_memo":
			rim = "#92e8a7"
			body = """
				<polygon points="36,12 58,54 14,54" fill="#f7c654" stroke="#c96f28" stroke-width="3.2" stroke-linejoin="round"/>
				<path d="M13 53 Q36 61 59 53" fill="none" stroke="#d98b3a" stroke-width="5.5" stroke-linecap="round"/>
				<circle cx="36" cy="34" r="4.5" fill="#d9453a"/>
				<circle cx="28" cy="45" r="4" fill="#d9453a"/>
				<circle cx="44" cy="45" r="4" fill="#d9453a"/>
			"""
		&"audit_whiteout":
			rim = "#ffe066"
			body = """
				<rect x="22" y="26" width="28" height="32" rx="6" fill="#fff9e6" stroke="#ffd866" stroke-width="2.8"/>
				<rect x="29" y="13" width="14" height="13" rx="3" fill="#f5be42"/>
				<rect x="27" y="36" width="18" height="12" rx="2.5" fill="#ffe066"/>
			"""
		&"triple_shot_carafe":
			rim = "#6fd4e8"
			body = """
				<rect x="18" y="22" width="30" height="34" rx="6" fill="#274b59" stroke="#7ee8ff" stroke-width="2.8"/>
				<path d="M48 28 C57 28 57 46 48 46" fill="none" stroke="#7ee8ff" stroke-width="3.5"/>
				<rect x="22" y="34" width="22" height="19" rx="3.5" fill="#5e3319"/>
			"""
		_:
			rim = "#ffab66"
			body = """
				<rect x="16" y="13" width="40" height="46" rx="5" fill="#fff4db" stroke="#ffab66" stroke-width="2.8"/>
				<line x1="23" y1="25" x2="49" y2="25" stroke="#8c5a2b" stroke-width="3"/>
				<line x1="23" y1="34" x2="45" y2="34" stroke="#b58352" stroke-width="2.4"/>
				<circle cx="43" cy="47" r="7" fill="#e6534b"/>
			"""
	return """<svg xmlns="http://www.w3.org/2000/svg" width="72" height="72" viewBox="0 0 72 72">
		<rect x="3" y="3" width="66" height="66" rx="12" fill="#13252f" stroke="{RIM}" stroke-width="3"/>
		{BODY}
	</svg>""".replace("{RIM}", rim).replace("{BODY}", body)


static func _build_suit_svg(suit_id: StringName) -> String:
	match suit_id:
		&"gold_yolk":
			return """<svg xmlns="http://www.w3.org/2000/svg" width="48" height="48" viewBox="0 0 48 48">
				<ellipse cx="24" cy="24" rx="14" ry="18" fill="#fff7e0" stroke="#e59a1a" stroke-width="2.8"/>
				<circle cx="24" cy="28" r="7" fill="#ff9e1b"/>
			</svg>"""
		&"fox_hazard":
			return """<svg xmlns="http://www.w3.org/2000/svg" width="48" height="48" viewBox="0 0 48 48">
				<polygon points="10,10 19,21 29,21 38,10 40,30 24,40 8,30" fill="#e0433e" stroke="#6e1616" stroke-width="2.4" stroke-linejoin="round"/>
				<circle cx="18" cy="26" r="2.5" fill="#ffd84d"/>
				<circle cx="30" cy="26" r="2.5" fill="#ffd84d"/>
			</svg>"""
		&"coop_union":
			return """<svg xmlns="http://www.w3.org/2000/svg" width="48" height="48" viewBox="0 0 48 48">
				<path d="M24 7 L40 15 L37 31 Q24 41 24 41 Q24 41 11 31 L8 15 Z" fill="#268552" stroke="#114528" stroke-width="2.6"/>
				<circle cx="24" cy="23" r="6" fill="#a8f7c6"/>
			</svg>"""
		_:
			return """<svg xmlns="http://www.w3.org/2000/svg" width="48" height="48" viewBox="0 0 48 48">
				<polygon points="8,34 11,16 19,24 24,11 29,24 37,16 40,34" fill="#8b4be0" stroke="#3c196e" stroke-width="2.4" stroke-linejoin="round"/>
				<rect x="10" y="34" width="28" height="5" rx="2" fill="#f5c542"/>
			</svg>"""


static func _build_stamp_svg(seal_id: StringName) -> String:
	var col := "#ff6e7a"
	var fill_c := "#b81d33"
	if seal_id == &"polychrome":
		col = "#ff94eb"
		fill_c = "#7a1f9e"
	elif seal_id == &"gold_wax":
		col = "#ffe066"
		fill_c = "#b37b12"
	return """<svg xmlns="http://www.w3.org/2000/svg" width="72" height="72" viewBox="0 0 72 72">
		<rect x="4" y="4" width="64" height="64" rx="14" fill="#18242e" stroke="{COL}" stroke-width="2.8"/>
		<circle cx="36" cy="36" r="23" fill="{FILL}" stroke="{COL}" stroke-width="3"/>
		<circle cx="36" cy="36" r="17" fill="none" stroke="#fff7eb" stroke-width="1.5" stroke-dasharray="3 2"/>
		<polygon points="36,23 39.5,31 48,31.5 41.5,37 43.5,45.5 36,41 28.5,45.5 30.5,37 24,31.5 32.5,31" fill="#ffffff"/>
	</svg>""".replace("{COL}", col).replace("{FILL}", fill_c)


static func _build_medallion_svg(suit_id: StringName, enhancement: StringName) -> String:
	var inner := _build_card_center_illustration(suit_id, enhancement, false, "#fff3d4")
	return """<svg xmlns="http://www.w3.org/2000/svg" width="96" height="96" viewBox="0 0 96 96">
		<g transform="translate(48, 48) scale(0.78)">{INNER}</g>
	</svg>""".replace("{INNER}", inner)


static func _build_booster_pack_svg(pack_id: StringName) -> String:
	var c1 := "#4c1b6e" if pack_id == &"arcana_dossier_pack" else "#15436e"
	var c2 := "#e58aff" if pack_id == &"arcana_dossier_pack" else "#78ebff"
	var gold := "#ffd966"
	return """<svg xmlns="http://www.w3.org/2000/svg" width="112" height="76" viewBox="0 0 112 76">
		<!-- Crimped Foil Booster Wrapper -->
		<polygon points="14,6 98,6 104,15 98,70 14,70 8,15" fill="{C1}" stroke="{C2}" stroke-width="3"/>
		<rect x="14" y="6" width="84" height="8" fill="{GOLD}" fill-opacity="0.85"/>
		<rect x="14" y="62" width="84" height="8" fill="{GOLD}" fill-opacity="0.85"/>
		<line x1="12" y1="16" x2="100" y2="16" stroke="#ffffff" stroke-opacity="0.6" stroke-width="2" stroke-dasharray="4,3"/>
		<circle cx="56" cy="39" r="17" fill="{C2}" fill-opacity="0.32" stroke="#ffffff" stroke-width="2.2"/>
		<polygon points="56,25 60,35 70,36 62,42 64.5,52 56,46.5 47.5,52 50,42 42,36 52,35" fill="#fff8e6"/>
	</svg>""".replace("{C1}", c1).replace("{C2}", c2).replace("{GOLD}", gold)
