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
			<path fill="#4f2437" d="M53 113H378L390 130L378 147H53Z"/>
			<path stroke="#fdb656" d="M225 114L208 146M260 114L243 146M295 114L278 146M330 114L313 146M365 114L348 146"/>
			<path fill="url(#gold)" d="M28 15Q110 67 213 22L190 88L147 123L190 172L213 238Q110 193 28 245L59 180L22 130L59 80Z"/>
			<path fill="#b42734" d="M64 48L111 66L181 53L159 87L112 104L159 173L181 207L111 194L64 212L91 168L48 130L91 92Z"/>
			<path fill="#fff5c1" stroke-width="4" d="M29 15Q110 67 213 22Q137 86 56 46ZM29 245Q110 193 213 238Q137 174 56 214Z"/>
			<circle cx="116" cy="130" r="41" fill="#502244"/>
			<path fill="#ff7222" stroke="#ffe579" stroke-width="6" d="M116 98L142 130L116 162L90 130Z"/>
			<path fill="#fffdda" stroke="none" d="M116 106L119 130L100 130Z"/>"""
		"stingray":
			paths = """
			<path fill="#311950" d="M255 111H377L392 130L377 149H255Z"/>
			<path stroke="#8bf8ff" d="M285 114L301 146M313 114L329 146M341 114L357 146"/>
			<path fill="url(#sea)" d="M7 36Q107 102 256 90L277 155Q113 202 7 36Z"/>
			<path fill="#ecffff" stroke-width="4" d="M7 36Q108 128 243 126L253 150Q111 189 7 36Z"/>
			<path fill="#4930ae" d="M228 45Q291 107 269 186L217 222L235 160L196 130L233 99Z"/>
			<path stroke="#65eeff" stroke-width="6" fill="none" d="M235 67L256 108M257 157L231 196M207 109L130 97"/>
			<path fill="#fd68ff" d="M207 130L248 108L273 130L248 152Z"/>"""
	var h := 400 if HEROES.has(id) else 260
	var svg := """<svg xmlns="http://www.w3.org/2000/svg" width="400" height="%d">
	<defs><linearGradient id="gold" x2="0" y2="1"><stop stop-color="#fff7ae"/><stop offset=".45" stop-color="#ffbc22"/><stop offset="1" stop-color="#bf4826"/></linearGradient>
	<linearGradient id="sea" x2=".3" y2="1"><stop stop-color="#bafffa"/><stop offset=".46" stop-color="#15cde4"/><stop offset="1" stop-color="#4232ad"/></linearGradient></defs>
	<g stroke="#15132b" stroke-width="10" stroke-linejoin="round" stroke-linecap="round">%s</g></svg>""" % [h, paths]
	var image := Image.new()
	if image.load_svg_from_string(svg) != OK: return null
	textures[id] = ImageTexture.create_from_image(image)
	return textures[id]
