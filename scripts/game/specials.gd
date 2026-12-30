extends RefCounted

const REQUIRED := 5
const ITEMS := {
	"orbit_disc": "Solar Orbit", "stingray": "Stingray",
	"jackal": "Dune Jackal", "nautilus": "Nautilus"
}
const HEROES := ["jackal", "nautilus"]
const BLADES := ["orbit_disc", "stingray"]
static var textures := {}

static func owned(id: String) -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var state := tree.root.get_node_or_null("GameState") if tree else null
	return state != null and int(state.special_views.get(id, 0)) >= REQUIRED

# South-facing masks. Weapons point left in grip space, with a shared wrist pivot.
static func art(id: String) -> Texture2D:
	if textures.has(id): return textures[id]
	var paths := ""
	match id:
		"jackal":
			paths = """
			<path fill="#b84b22" d="M62 224L9 19Q88 40 154 95L200 78L246 95Q312 40 391 19L338 224Z"/>
			<path fill="#382037" d="M82 159L38 52L146 131M318 159L362 52L254 131"/>
			<path fill="url(#gold)" d="M39 208L91 126L200 84L309 126L361 208L335 286L267 294L229 365H171L133 294L65 286Z"/>
			<path fill="#23213e" d="M57 186L169 225L200 301L231 225L343 186L304 265L239 287L226 356H174L161 287L96 265Z"/>
			<path fill="#52ffe2" stroke-width="5" d="M86 214L166 240L157 258L116 248ZM314 214L234 240L243 258L284 248Z"/>
			<path fill="#fff8b7" d="M200 110L233 160L200 236L167 160Z"/>
			<path fill="#fa5b32" d="M159 326Q200 306 241 326L222 364H178Z"/>
			<path stroke="#fff6bc" fill="none" d="M79 174L113 140L148 128M252 128L287 140L321 174"/>"""
		"nautilus":
			paths = """
			<circle cx="200" cy="180" r="161" fill="url(#sea)"/>
			<path fill="#242447" d="M58 139Q200 41 342 139L359 249Q200 412 41 249Z"/>
			<rect x="15" y="152" width="56" height="116" rx="19" fill="url(#gold)"/>
			<rect x="329" y="152" width="56" height="116" rx="19" fill="url(#gold)"/>
			<path fill="url(#sea)" d="M79 167Q200 86 321 167L297 253Q200 313 103 253Z"/>
			<path fill="none" stroke="#c0ffff" stroke-width="17" d="M114 182Q155 151 206 154"/>
			<path fill="#eb6966" d="M171 89L159 27Q200 8 241 27L229 89Z"/>
			<circle cx="200" cy="315" r="71" fill="url(#gold)"/>
			<circle cx="200" cy="315" r="45" fill="#302443"/>
			<path stroke="#5fffea" fill="none" d="M182 300V330M200 292V338M218 300V330"/>"""
		"orbit_disc":
			paths = """
			<path fill="url(#gold)" fill-rule="evenodd" d="M249 130A115 115 0 1 1 134 15L109 44Q200 17 249 130ZM192 130A58 58 0 1 0 76 130A58 58 0 1 0 192 130Z"/>
			<path fill="#ff6233" d="M54 91L151 20L116 64ZM201 169L118 244L143 198Z"/>
			<path fill="#432148" d="M201 110H383V150H201Z"/>
			<path stroke="#ffce55" d="M279 111L267 149M317 111L305 149M355 111L343 149"/>
			<circle cx="224" cy="130" r="31" fill="#f53f47"/>"""
		"stingray":
			paths = """
			<path fill="#512694" d="M222 108H383V152H222Z"/>
			<path fill="url(#sea)" d="M8 130L186 73L265 12L238 106L285 130L238 154L265 248L186 187Z"/>
			<path fill="#f3ffff" stroke-width="5" d="M8 130L186 73L161 113L237 130L161 147L186 187Z"/>
			<path fill="#fd68ff" d="M153 130L202 102L234 130L202 158Z"/>
			<path stroke="#62fbff" d="M300 111V149M327 111V149M354 111V149"/>"""
	var h := 400 if HEROES.has(id) else 260
	var svg := """<svg xmlns="http://www.w3.org/2000/svg" width="400" height="%d">
	<defs><linearGradient id="gold" x2="0" y2="1"><stop stop-color="#fff7ae"/><stop offset=".45" stop-color="#ffbc22"/><stop offset="1" stop-color="#bf4826"/></linearGradient>
	<linearGradient id="sea" x2=".3" y2="1"><stop stop-color="#bafffa"/><stop offset=".46" stop-color="#15cde4"/><stop offset="1" stop-color="#4232ad"/></linearGradient></defs>
	<g stroke="#15132b" stroke-width="10" stroke-linejoin="round" stroke-linecap="round">%s</g></svg>""" % [h, paths]
	var image := Image.new()
	if image.load_svg_from_string(svg) != OK: return null
	textures[id] = ImageTexture.create_from_image(image)
	return textures[id]
