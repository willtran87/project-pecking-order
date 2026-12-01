class_name TributeCardArt
extends RefCounted

## Procedural vector SVG illustration generator & cache for all 12 Relics,
## 4 Executive Pocket Memos, and 4 Rooster Starter Decks.

static var _tex_cache: Dictionary = {}


static func relic_texture(relic_id: StringName) -> Texture2D:
	var key := "relic:%s" % String(relic_id)
	if _tex_cache.has(key):
		return _tex_cache[key] as Texture2D
	var svg := _build_relic_svg(relic_id)
	var tex := _svg_to_texture(svg, 160, 88)
	_tex_cache[key] = tex
	return tex


static func memo_texture(memo_id: StringName) -> Texture2D:
	var key := "memo:%s" % String(memo_id)
	if _tex_cache.has(key):
		return _tex_cache[key] as Texture2D
	var svg := _build_memo_svg(memo_id)
	var tex := _svg_to_texture(svg, 64, 64)
	_tex_cache[key] = tex
	return tex


static func claim_suit_texture(suit_id: StringName) -> Texture2D:
	var key := "suit:%s" % String(suit_id)
	if _tex_cache.has(key):
		return _tex_cache[key] as Texture2D
	var svg := _build_suit_svg(suit_id)
	var tex := _svg_to_texture(svg, 44, 44)
	_tex_cache[key] = tex
	return tex


static func stamp_pack_texture(seal_id: StringName) -> Texture2D:
	var key := "stamp:%s" % String(seal_id)
	if _tex_cache.has(key):
		return _tex_cache[key] as Texture2D
	var svg := _build_stamp_svg(seal_id)
	var tex := _svg_to_texture(svg, 64, 64)
	_tex_cache[key] = tex
	return tex


static func claim_medallion_texture(suit_id: StringName, enhancement: StringName = &"") -> Texture2D:
	var key := "med:%s:%s" % [String(suit_id), String(enhancement)]
	if _tex_cache.has(key):
		return _tex_cache[key] as Texture2D
	var svg := _build_medallion_svg(suit_id, enhancement)
	var tex := _svg_to_texture(svg, 88, 88)
	_tex_cache[key] = tex
	return tex


static func booster_pack_texture(pack_id: StringName) -> Texture2D:
	var key := "pack:%s" % String(pack_id)
	if _tex_cache.has(key):
		return _tex_cache[key] as Texture2D
	var svg := _build_booster_pack_svg(pack_id)
	var tex := _svg_to_texture(svg, 96, 64)
	_tex_cache[key] = tex
	return tex


static func _svg_to_texture(svg: String, fallback_w: int, fallback_h: int) -> Texture2D:
	var img := Image.new()
	var err := img.load_svg_from_string(svg)
	if err != OK or img.is_empty():
		img = Image.create_empty(fallback_w, fallback_h, false, Image.FORMAT_RGBA8)
		img.fill(Color(0.14, 0.24, 0.30, 1.0))
	return ImageTexture.create_from_image(img)


static func _build_relic_svg(relic_id: StringName) -> String:
	var body := ""
	var bg_top := "#17313d"
	var bg_bot := "#0d1d26"
	var rim := "#63c7b2"
	match relic_id:
		&"rubber_stamp_turbo":
			rim = "#7fd8be"
			body = """
				<rect x="42" y="62" width="76" height="12" rx="4" fill="#2c1d18" stroke="#e8c266" stroke-width="2"/>
				<rect x="48" y="72" width="64" height="5" rx="2" fill="#e6534b"/>
				<rect x="54" y="48" width="52" height="15" rx="4" fill="#d9aa4c"/>
				<path d="M71 48 L74 26 C74 16 86 16 86 26 L89 48 Z" fill="#9e392f" stroke="#f5d380" stroke-width="2"/>
				<circle cx="80" cy="21" r="10" fill="#c2463a" stroke="#ffd97d" stroke-width="2"/>
				<path d="M26 68 L36 62 M134 68 L124 62" stroke="#7fd8be" stroke-width="3" stroke-linecap="round"/>
			"""
		&"espresso_iv_drip":
			rim = "#6fd4e8"
			body = """
				<line x1="60" y1="14" x2="60" y2="76" stroke="#cde5ee" stroke-width="4" stroke-linecap="round"/>
				<line x1="44" y1="76" x2="76" y2="76" stroke="#9ec4d4" stroke-width="4" stroke-linecap="round"/>
				<line x1="60" y1="16" x2="96" y2="16" stroke="#cde5ee" stroke-width="3" stroke-linecap="round"/>
				<rect x="80" y="20" width="32" height="38" rx="8" fill="#234857" stroke="#8be8ff" stroke-width="2.5"/>
				<rect x="84" y="34" width="24" height="20" rx="5" fill="#5c331c"/>
				<path d="M96 58 C96 68 118 62 118 72" fill="none" stroke="#6fd4e8" stroke-width="3"/>
				<circle cx="96" cy="27" r="3" fill="#ffe282"/>
			"""
		&"pneumatic_egg_magnet":
			rim = "#a4e386"
			body = """
				<path d="M26 26 Q80 68 134 30" fill="none" stroke="#d4a84f" stroke-width="14" stroke-linecap="round"/>
				<path d="M26 26 Q80 68 134 30" fill="none" stroke="#fff0b8" stroke-width="4" stroke-linecap="round"/>
				<ellipse cx="64" cy="40" rx="9" ry="12" transform="rotate(-18 64 40)" fill="#fff7e6" stroke="#d4a84f" stroke-width="2"/>
				<ellipse cx="98" cy="42" rx="10" ry="13" transform="rotate(16 98 42)" fill="#ffd859" stroke="#fff7cf" stroke-width="2"/>
			"""
		&"executive_stopwatch":
			rim = "#e6cb73"
			body = """
				<rect x="72" y="10" width="16" height="7" rx="3" fill="#ffd978"/>
				<circle cx="80" cy="48" r="28" fill="#1d3340" stroke="#ffd978" stroke-width="4"/>
				<circle cx="80" cy="48" r="21" fill="#fff7e2"/>
				<line x1="80" y1="48" x2="80" y2="33" stroke="#223642" stroke-width="3.5" stroke-linecap="round"/>
				<line x1="80" y1="48" x2="93" y2="48" stroke="#d94e41" stroke-width="3" stroke-linecap="round"/>
				<circle cx="80" cy="48" r="3.5" fill="#d94e41"/>
			"""
		&"double_yolk_incubator":
			bg_top = "#2b2419"
			rim = "#f5b956"
			body = """
				<ellipse cx="80" cy="64" rx="42" ry="12" fill="#3c2b1e" stroke="#f5b956" stroke-width="2.5"/>
				<path d="M44 62 C44 26 116 26 116 62 Z" fill="#ffd978" fill-opacity="0.24" stroke="#ffe599" stroke-width="2.5"/>
				<ellipse cx="68" cy="52" rx="11" ry="15" fill="#fff4dc" stroke="#f5b956" stroke-width="2"/>
				<ellipse cx="92" cy="52" rx="11" ry="15" fill="#ffe17d" stroke="#f5b956" stroke-width="2"/>
				<circle cx="68" cy="54" r="5" fill="#ff9d2e"/>
				<circle cx="92" cy="54" r="5" fill="#ff9d2e"/>
			"""
		&"rooster_megaphone":
			bg_top = "#2e1f1c"
			rim = "#f28e5c"
			body = """
				<polygon points="44,48 108,22 108,68 44,56" fill="#e35646" stroke="#ffd678" stroke-width="2.5"/>
				<rect x="34" y="47" width="12" height="11" rx="3" fill="#ffd678"/>
				<path d="M48 56 L54 74 L64 74 L58 58 Z" fill="#2c3e47" stroke="#ffd678" stroke-width="2"/>
				<path d="M118 32 Q128 45 118 58" fill="none" stroke="#ffe28a" stroke-width="3.5" stroke-linecap="round"/>
				<path d="M126 24 Q140 45 126 66" fill="none" stroke="#ff9e66" stroke-width="3" stroke-linecap="round"/>
			"""
		&"bouncer_goose_whistle":
			bg_top = "#26281b"
			rim = "#f0c75e"
			body = """
				<circle cx="70" cy="48" r="20" fill="#e8c35a" stroke="#fff3bd" stroke-width="2.5"/>
				<rect x="82" y="34" width="36" height="14" rx="4" fill="#e8c35a" stroke="#fff3bd" stroke-width="2.5"/>
				<circle cx="70" cy="48" r="7" fill="#2b2418"/>
				<rect x="52" y="28" width="34" height="8" rx="3" fill="#182229"/>
				<path d="M124 34 L136 26 M126 42 L140 42" stroke="#9ef5be" stroke-width="3" stroke-linecap="round"/>
			"""
		&"adjacent_pneumatic_tube":
			bg_top = "#182b3a"
			rim = "#86c9f5"
			body = """
				<rect x="28" y="48" width="26" height="22" rx="4" fill="#27475c" stroke="#86c9f5" stroke-width="2.5"/>
				<rect x="106" y="48" width="26" height="22" rx="4" fill="#27475c" stroke="#86c9f5" stroke-width="2.5"/>
				<path d="M41 48 C41 16 119 16 119 48" fill="none" stroke="#86c9f5" stroke-width="8" stroke-linecap="round"/>
				<path d="M41 48 C41 16 119 16 119 48" fill="none" stroke="#e8fbff" stroke-width="2.5" stroke-dasharray="6 5"/>
				<circle cx="80" cy="24" r="7" fill="#ffd966" stroke="#ffffff" stroke-width="2"/>
			"""
		&"broken_shell_shelter":
			bg_top = "#2b1d33"
			rim = "#e598eb"
			body = """
				<path d="M52 54 C52 74 108 74 108 54 L98 44 L88 54 L80 42 L70 54 L60 44 Z" fill="#fff4e2" stroke="#ffd866" stroke-width="2.5"/>
				<circle cx="80" cy="36" r="12" fill="#ffb838" stroke="#fff3b8" stroke-width="2"/>
				<text x="80" y="41" font-family="sans-serif" font-size="14" font-weight="bold" text-anchor="middle" fill="#2c1d12">$</text>
			"""
		&"golden_goose_cert":
			bg_top = "#332812"
			rim = "#ffd954"
			body = """
				<rect x="36" y="16" width="88" height="56" rx="6" fill="#fff6db" stroke="#ffd954" stroke-width="3"/>
				<line x1="48" y1="28" x2="112" y2="28" stroke="#9e7b2f" stroke-width="2.5"/>
				<line x1="48" y1="38" x2="96" y2="38" stroke="#b8964b" stroke-width="2"/>
				<line x1="48" y1="47" x2="90" y2="47" stroke="#b8964b" stroke-width="2"/>
				<circle cx="106" cy="52" r="12" fill="#f5b82e" stroke="#9e5a16" stroke-width="2"/>
				<ellipse cx="64" cy="58" rx="8" ry="10" fill="#ffd954" stroke="#b88418" stroke-width="2"/>
			"""
		&"compound_nest_egg":
			bg_top = "#163326"
			rim = "#7ef0a9"
			body = """
				<ellipse cx="80" cy="64" rx="38" ry="11" fill="#6e4e2e" stroke="#d4a857" stroke-width="2.5"/>
				<ellipse cx="66" cy="50" rx="11" ry="15" fill="#7ef0a9" stroke="#e8fff1" stroke-width="2"/>
				<ellipse cx="94" cy="50" rx="11" ry="15" fill="#ffd954" stroke="#fff7cf" stroke-width="2"/>
				<polyline points="34,54 58,36 78,42 122,18" fill="none" stroke="#9ef7be" stroke-width="3.5" stroke-linecap="round" stroke-linejoin="round"/>
				<polygon points="126,16 114,17 121,26" fill="#9ef7be"/>
			"""
		&"shredder_confetti":
			bg_top = "#16322b"
			rim = "#8de8b5"
			body = """
				<rect x="46" y="34" width="68" height="40" rx="6" fill="#233742" stroke="#8de8b5" stroke-width="2.5"/>
				<rect x="52" y="14" width="56" height="22" rx="3" fill="#fff6e0" stroke="#d9b35f" stroke-width="2"/>
				<line x1="62" y1="54" x2="60" y2="78" stroke="#ffd95c" stroke-width="4" stroke-linecap="round"/>
				<line x1="80" y1="54" x2="80" y2="80" stroke="#8de8b5" stroke-width="4" stroke-linecap="round"/>
				<line x1="98" y1="54" x2="100" y2="78" stroke="#ff7ec4" stroke-width="4" stroke-linecap="round"/>
			"""
		&"flush_filing_cabinet":
			bg_top = "#142c3c"
			rim = "#6fd8ff"
			body = """
				<rect x="44" y="14" width="72" height="60" rx="5" fill="#1e3c4f" stroke="#6fd8ff" stroke-width="2.5"/>
				<rect x="50" y="20" width="60" height="14" rx="2" fill="#ffd15c"/>
				<rect x="50" y="37" width="60" height="14" rx="2" fill="#74e8a3"/>
				<rect x="50" y="54" width="60" height="14" rx="2" fill="#c38fff"/>
			"""
		&"straight_conveyor":
			bg_top = "#2e2515"
			rim = "#ffd269"
			body = """
				<rect x="24" y="50" width="112" height="16" rx="8" fill="#3a2f22" stroke="#ffd269" stroke-width="2.5"/>
				<circle cx="40" cy="58" r="5" fill="#ffd269"/>
				<circle cx="80" cy="58" r="5" fill="#ffd269"/>
				<circle cx="120" cy="58" r="5" fill="#ffd269"/>
				<rect x="36" y="24" width="22" height="24" rx="3" fill="#fff5de" stroke="#ffd269" stroke-width="2"/>
				<rect x="69" y="20" width="22" height="28" rx="3" fill="#fff5de" stroke="#ffd269" stroke-width="2"/>
				<rect x="102" y="16" width="22" height="32" rx="3" fill="#fff5de" stroke="#ffd269" stroke-width="2"/>
			"""
		&"vagabond_thermos":
			bg_top = "#2e1f19"
			rim = "#ff9b73"
			body = """
				<rect x="64" y="24" width="32" height="50" rx="6" fill="#c94f38" stroke="#ffd4bd" stroke-width="2.5"/>
				<rect x="68" y="12" width="24" height="12" rx="4" fill="#d9dfe3"/>
				<path d="M96 34 C108 34 108 54 96 54" fill="none" stroke="#ffd4bd" stroke-width="3.5"/>
			"""
		&"open_floor_plan":
			bg_top = "#1f3018"
			rim = "#9ef07f"
			body = """
				<rect x="36" y="42" width="46" height="24" rx="4" fill="#e6b33d" stroke="#fff3bd" stroke-width="2.5"/>
				<path d="M84 36 L104 66 L84 66 Z" fill="#9eaeb8" stroke="#fff3bd" stroke-width="2"/>
				<circle cx="48" cy="68" r="8" fill="#232d33" stroke="#9ef07f" stroke-width="2.5"/>
				<circle cx="72" cy="68" r="8" fill="#232d33" stroke="#9ef07f" stroke-width="2.5"/>
				<line x1="112" y1="30" x2="128" y2="22" stroke="#9ef07f" stroke-width="3" stroke-linecap="round"/>
			"""
		&"encore_red_wax":
			bg_top = "#36151c"
			rim = "#ff6374"
			body = """
				<circle cx="80" cy="44" r="26" fill="#d92b3f" stroke="#ffb3bc" stroke-width="3"/>
				<circle cx="80" cy="44" r="18" fill="#b01e30" stroke="#ffd6dc" stroke-width="2"/>
				<text x="80" y="51" font-family="sans-serif" font-size="18" font-weight="bold" text-anchor="middle" fill="#fff5f7">2×</text>
			"""
		&"glass_incubator":
			bg_top = "#132e38"
			rim = "#9ee8ff"
			body = """
				<polygon points="80,14 114,44 80,74 46,44" fill="#6fe3ff" fill-opacity="0.35" stroke="#dff9ff" stroke-width="3"/>
				<ellipse cx="80" cy="45" rx="11" ry="15" fill="#fff8df" stroke="#ffd95c" stroke-width="2"/>
			"""
		&"blueprint_clipboard":
			bg_top = "#12294a"
			rim = "#75b8ff"
			body = """
				<rect x="34" y="14" width="92" height="60" rx="5" fill="#1b4680" stroke="#9ecbff" stroke-width="2.5"/>
				<line x1="46" y1="30" x2="114" y2="30" stroke="#75b8ff" stroke-width="1.5" stroke-dasharray="4 3"/>
				<line x1="46" y1="58" x2="114" y2="58" stroke="#75b8ff" stroke-width="1.5" stroke-dasharray="4 3"/>
				<path d="M58 44 L98 44 M88 34 L100 44 L88 54" fill="none" stroke="#ffffff" stroke-width="4" stroke-linecap="round" stroke-linejoin="round"/>
			"""
		_:
			bg_top = "#331630"
			rim = "#ff6ec7"
			body = """
				<line x1="80" y1="6" x2="80" y2="22" stroke="#ffe6f7" stroke-width="3"/>
				<circle cx="80" cy="46" r="24" fill="#d952b8" stroke="#fff0fb" stroke-width="3"/>
				<ellipse cx="80" cy="46" rx="24" ry="9" fill="none" stroke="#fff0fb" stroke-width="2"/>
				<ellipse cx="80" cy="46" rx="10" ry="24" fill="none" stroke="#fff0fb" stroke-width="2"/>
				<circle cx="40" cy="28" r="4" fill="#6ef3ff"/>
				<circle cx="122" cy="32" r="4.5" fill="#ffe45e"/>
				<circle cx="46" cy="64" r="3.5" fill="#92f5a6"/>
				<circle cx="118" cy="62" r="4" fill="#ff8ad8"/>
			"""
	return """<svg xmlns="http://www.w3.org/2000/svg" width="160" height="88" viewBox="0 0 160 88">
		<defs>
			<linearGradient id="bg" x1="0" y1="0" x2="0" y2="1">
				<stop offset="0%" stop-color="{TOP}"/>
				<stop offset="100%" stop-color="{BOT}"/>
			</linearGradient>
		</defs>
		<rect x="2" y="2" width="156" height="84" rx="10" fill="url(#bg)" stroke="{RIM}" stroke-width="2.5"/>
		{BODY}
	</svg>""".replace("{TOP}", bg_top).replace("{BOT}", bg_bot).replace("{RIM}", rim).replace("{BODY}", body)


static func _build_memo_svg(memo_id: StringName) -> String:
	var rim := "#92e8a7"
	var body := ""
	match memo_id:
		&"burn_shredder":
			rim = "#ff756b"
			body = """
				<rect x="16" y="12" width="32" height="22" rx="3" fill="#fff4df" stroke="#d9534f" stroke-width="2.5"/>
				<line x1="12" y1="34" x2="52" y2="34" stroke="#ffd866" stroke-width="3.5"/>
				<line x1="21" y1="36" x2="19" y2="52" stroke="#ff756b" stroke-width="3.5" stroke-linecap="round"/>
				<line x1="32" y1="36" x2="32" y2="54" stroke="#ffa85c" stroke-width="3.5" stroke-linecap="round"/>
				<line x1="43" y1="36" x2="45" y2="52" stroke="#ff756b" stroke-width="3.5" stroke-linecap="round"/>
			"""
		&"xerox_clone":
			rim = "#75d4ff"
			body = """
				<rect x="12" y="16" width="24" height="32" rx="4" fill="#23495e" stroke="#75d4ff" stroke-width="2.5"/>
				<rect x="26" y="12" width="24" height="32" rx="4" fill="#ecfbff" stroke="#75d4ff" stroke-width="2.5"/>
				<circle cx="38" cy="28" r="6" fill="#2ea8e6"/>
			"""
		&"glass_coat":
			rim = "#a8f0ff"
			body = """
				<polygon points="32,9 49,26 42,52 22,52 15,26" fill="#8ceaff" fill-opacity="0.45" stroke="#e6fcff" stroke-width="2.5"/>
				<line x1="22" y1="18" x2="42" y2="46" stroke="#ffffff" stroke-width="2.5"/>
			"""
		&"omni_wild_stamp":
			rim = "#e299ff"
			body = """
				<circle cx="24" cy="24" r="9" fill="#ffad2e"/>
				<circle cx="40" cy="24" r="9" fill="#ff5e68"/>
				<circle cx="24" cy="40" r="9" fill="#3cd07d"/>
				<circle cx="40" cy="40" r="9" fill="#aa6eff"/>
				<circle cx="32" cy="32" r="7" fill="#ffffff"/>
			"""
		&"pizza_party_memo":
			rim = "#92e8a7"
			body = """
				<polygon points="32,12 52,48 12,48" fill="#f7c654" stroke="#c96f28" stroke-width="3" stroke-linejoin="round"/>
				<path d="M11 47 Q32 54 53 47" fill="none" stroke="#d98b3a" stroke-width="5" stroke-linecap="round"/>
				<circle cx="32" cy="31" r="4" fill="#d9453a"/>
				<circle cx="25" cy="40" r="3.5" fill="#d9453a"/>
				<circle cx="39" cy="40" r="3.5" fill="#d9453a"/>
			"""
		&"audit_whiteout":
			rim = "#ffe066"
			body = """
				<rect x="20" y="24" width="24" height="28" rx="5" fill="#fff9e6" stroke="#ffd866" stroke-width="2.5"/>
				<rect x="26" y="12" width="12" height="12" rx="2" fill="#f5be42"/>
				<rect x="24" y="33" width="16" height="10" rx="2" fill="#ffe066"/>
			"""
		&"triple_shot_carafe":
			rim = "#6fd4e8"
			body = """
				<rect x="16" y="20" width="26" height="30" rx="5" fill="#274b59" stroke="#7ee8ff" stroke-width="2.5"/>
				<path d="M42 25 C50 25 50 41 42 41" fill="none" stroke="#7ee8ff" stroke-width="3"/>
				<rect x="19" y="30" width="20" height="17" rx="3" fill="#5e3319"/>
				<path d="M24 15 Q26 10 28 15 M34 15 Q36 10 38 15" fill="none" stroke="#ffe58f" stroke-width="2.5" stroke-linecap="round"/>
			"""
		_:
			rim = "#ffab66"
			body = """
				<rect x="14" y="12" width="36" height="40" rx="4" fill="#fff4db" stroke="#ffab66" stroke-width="2.5"/>
				<line x1="20" y1="22" x2="44" y2="22" stroke="#8c5a2b" stroke-width="2.5"/>
				<line x1="20" y1="30" x2="40" y2="30" stroke="#b58352" stroke-width="2"/>
				<circle cx="38" cy="41" r="6" fill="#e6534b"/>
			"""
	return """<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 64 64">
		<rect x="3" y="3" width="58" height="58" rx="10" fill="#13252f" stroke="{RIM}" stroke-width="2.5"/>
		{BODY}
	</svg>""".replace("{RIM}", rim).replace("{BODY}", body)


static func _build_suit_svg(suit_id: StringName) -> String:
	match suit_id:
		&"gold_yolk":
			return """<svg xmlns="http://www.w3.org/2000/svg" width="44" height="44" viewBox="0 0 44 44">
				<ellipse cx="22" cy="23" rx="12" ry="16" fill="#fff6df" stroke="#ffd15c" stroke-width="2.5"/>
				<circle cx="22" cy="26" r="6" fill="#ffad2e"/>
			</svg>"""
		&"fox_hazard":
			return """<svg xmlns="http://www.w3.org/2000/svg" width="44" height="44" viewBox="0 0 44 44">
				<polygon points="10,10 18,20 26,20 34,10 36,28 22,37 8,28" fill="#ff6e6e" stroke="#ffe3dc" stroke-width="2" stroke-linejoin="round"/>
				<circle cx="17" cy="25" r="2.2" fill="#1c1414"/>
				<circle cx="27" cy="25" r="2.2" fill="#1c1414"/>
			</svg>"""
		&"coop_union":
			return """<svg xmlns="http://www.w3.org/2000/svg" width="44" height="44" viewBox="0 0 44 44">
				<path d="M22 7 L36 14 L34 28 Q22 38 22 38 Q22 38 10 28 L8 14 Z" fill="#2d6e4e" stroke="#74e8a3" stroke-width="2.5"/>
				<circle cx="22" cy="22" r="5" fill="#b8ffcf"/>
			</svg>"""
		_:
			return """<svg xmlns="http://www.w3.org/2000/svg" width="44" height="44" viewBox="0 0 44 44">
				<polygon points="8,31 11,15 18,22 22,11 26,22 33,15 36,31" fill="#c38fff" stroke="#f5e8ff" stroke-width="2.2" stroke-linejoin="round"/>
			</svg>"""


static func _build_stamp_svg(seal_id: StringName) -> String:
	var col := "#ff6e7a"
	var txt := "2×"
	if seal_id == &"polychrome":
		col = "#ff82e2"
		txt = "×1.5"
	elif seal_id == &"gold_wax":
		col = "#ffd95c"
		txt = "+$3"
	return """<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 64 64">
		<rect x="4" y="4" width="56" height="56" rx="12" fill="#18242e" stroke="{COL}" stroke-width="2.5"/>
		<circle cx="32" cy="32" r="19" fill="{COL}" fill-opacity="0.28" stroke="{COL}" stroke-width="3"/>
		<text x="32" y="37" font-family="sans-serif" font-size="14" font-weight="bold" text-anchor="middle" fill="#ffffff">{TXT}</text>
	</svg>""".replace("{COL}", col).replace("{TXT}", txt)


static func _build_medallion_svg(suit_id: StringName, enhancement: StringName) -> String:
	if enhancement == &"wild":
		return """<svg xmlns="http://www.w3.org/2000/svg" width="88" height="88" viewBox="0 0 88 88">
			<circle cx="44" cy="44" r="36" fill="#231934" stroke="#e3a6ff" stroke-width="3"/>
			<path d="M44 12 A32 32 0 0 1 76 44 L44 44 Z" fill="#f5a623"/>
			<path d="M76 44 A32 32 0 0 1 44 76 L44 44 Z" fill="#e64c4c"/>
			<path d="M44 76 A32 32 0 0 1 12 44 L44 44 Z" fill="#2ea866"/>
			<path d="M12 44 A32 32 0 0 1 44 12 L44 44 Z" fill="#8f52e0"/>
			<polygon points="44,22 50,38 66,44 50,50 44,66 38,50 22,44 38,38" fill="#fffdf6" stroke="#241830" stroke-width="2"/>
		</svg>"""
	match suit_id:
		&"gold_yolk":
			return """<svg xmlns="http://www.w3.org/2000/svg" width="88" height="88" viewBox="0 0 88 88">
				<circle cx="44" cy="44" r="35" fill="#fff1cc" stroke="#e59a1a" stroke-width="3"/>
				<polygon points="44,8 50,22 65,15 58,29 74,34 61,44 74,54 58,59 65,73 50,66 44,80 38,66 23,73 30,59 14,54 27,44 14,34 30,29 23,15 38,22" fill="#ffd257" opacity="0.55"/>
				<ellipse cx="44" cy="45" rx="18" ry="24" fill="#fffdf7" stroke="#d98714" stroke-width="3"/>
				<circle cx="44" cy="50" r="10" fill="#ff9e1b"/>
				<circle cx="40" cy="46" r="3.5" fill="#ffe89e"/>
			</svg>"""
		&"fox_hazard":
			return """<svg xmlns="http://www.w3.org/2000/svg" width="88" height="88" viewBox="0 0 88 88">
				<circle cx="44" cy="44" r="35" fill="#ffe3df" stroke="#cf3636" stroke-width="3"/>
				<polygon points="18,18 33,34 55,34 70,18 72,50 44,72 16,50" fill="#e0433e" stroke="#6e1616" stroke-width="2.8" stroke-linejoin="round"/>
				<polygon points="24,49 44,70 44,52" fill="#fff7f0"/>
				<polygon points="64,49 44,70 44,52" fill="#fff7f0"/>
				<ellipse cx="34" cy="46" rx="4.5" ry="3" fill="#ffd84d" stroke="#1e1212" stroke-width="1.6"/>
				<ellipse cx="54" cy="46" rx="4.5" ry="3" fill="#ffd84d" stroke="#1e1212" stroke-width="1.6"/>
				<circle cx="44" cy="64" r="4" fill="#241414"/>
			</svg>"""
		&"coop_union":
			return """<svg xmlns="http://www.w3.org/2000/svg" width="88" height="88" viewBox="0 0 88 88">
				<circle cx="44" cy="44" r="35" fill="#dcf7e6" stroke="#23824d" stroke-width="3"/>
				<path d="M44 13 L70 24 L66 52 Q44 74 44 74 Q44 74 22 52 L18 24 Z" fill="#268552" stroke="#144d2e" stroke-width="2.8"/>
				<circle cx="44" cy="34" r="9" fill="#9ef5be"/>
				<circle cx="35" cy="46" r="9" fill="#9ef5be"/>
				<circle cx="53" cy="46" r="9" fill="#9ef5be"/>
				<rect x="42" y="48" width="4" height="14" rx="2" fill="#eafff0"/>
			</svg>"""
		_:
			return """<svg xmlns="http://www.w3.org/2000/svg" width="88" height="88" viewBox="0 0 88 88">
				<circle cx="44" cy="44" r="35" fill="#efe3ff" stroke="#7a3ec9" stroke-width="3"/>
				<polygon points="16,58 22,28 35,41 44,20 53,41 66,28 72,58" fill="#8b4be0" stroke="#3c196e" stroke-width="2.8" stroke-linejoin="round"/>
				<rect x="18" y="58" width="52" height="9" rx="4" fill="#f5c542" stroke="#5e3a0e" stroke-width="2"/>
				<circle cx="44" cy="20" r="4.5" fill="#ffd859"/>
				<circle cx="22" cy="28" r="4" fill="#ff75b5"/>
				<circle cx="66" cy="28" r="4" fill="#6fe8ff"/>
			</svg>"""


static func _build_booster_pack_svg(pack_id: StringName) -> String:
	var c1 := "#5e227a" if pack_id == &"arcana_dossier_pack" else "#194c78"
	var c2 := "#df78ff" if pack_id == &"arcana_dossier_pack" else "#6fe8ff"
	var lbl := "ARCANA" if pack_id == &"arcana_dossier_pack" else "POLICY"
	return """<svg xmlns="http://www.w3.org/2000/svg" width="96" height="64" viewBox="0 0 96 64">
		<polygon points="10,6 86,6 90,14 86,58 10,58 6,14" fill="{C1}" stroke="{C2}" stroke-width="3"/>
		<line x1="10" y1="14" x2="86" y2="14" stroke="#ffffff" stroke-opacity="0.55" stroke-width="2" stroke-dasharray="4,3"/>
		<circle cx="48" cy="36" r="14" fill="{C2}" fill-opacity="0.32" stroke="#ffffff" stroke-width="2"/>
		<text x="48" y="40" font-family="sans-serif" font-size="11" font-weight="bold" text-anchor="middle" fill="#ffffff">{LBL}</text>
	</svg>""".replace("{C1}", c1).replace("{C2}", c2).replace("{LBL}", lbl)
