extends RefCounted

# Miniature prop illustrations in a shared 32-unit coordinate system.
# Each icon gets a soft drop shadow, a darker ink outline and a white
# highlight so the props read clearly at badge size (33px) and in bursts.
const PATHS := {
	"washer":'<rect x="4" y="2" width="24" height="28" rx="3" fill="#faf4df"/><path d="M4 9h24M8 6h6M23 6h1"/><circle cx="16" cy="19" r="8" fill="#72c1ef"/><path d="M10 19q4-4 7 0t5-1" fill="none"/>',
	"iron":'<path fill="#fa8773" d="M11 3Q16 10 21 3L30 8 26 15 23 13V29H9V13L6 15 2 8Z"/><path fill="none" d="M11 3l5 8 5-8M16 11v17"/>',
	"whites":'<path fill="#fffced" d="M11 3Q16 10 21 3L30 8 26 15 23 13V29H9V13L6 15 2 8Z"/>',
	"clothesline":'<path d="M1 5q15 7 30 0" fill="none"/><path d="M5 7l9 2-2 15-9-2Z" fill="#8dd7f1"/><path d="M17 9l10-2 2 19-10 2Z" fill="#ff857a"/>',
	"pot":'<path d="M5 13h22l-2 14H7ZM2 15h4m20 0h4" fill="#e86c4a"/><path d="M4 12q12-12 24 0ZM14 5h4" fill="#ffd360"/>',
	"tea":'<path d="M5 12h17l-2 13H8ZM22 14q12 0-1 8M3 27h24" fill="#fff3d2"/><path d="M11 9Q5 5 11 2M17 9q-5-4 0-7" fill="none"/>',
	"doorstep":'<path fill="#a56b42" d="M6 27V3h20v24ZM2 27h28v3H2Z"/><circle cx="20" cy="16" r="2" fill="#ffca5e"/>',
	"garage":'<path fill="#dd9f62" d="M2 12L16 3l14 9v16H2Z"/><path fill="#cee4e9" d="M7 28V13h18v15ZM7 18h18M7 23h18"/>',
	"car":'<path fill="#ffae43" d="M2 24v-8l5-3 3-7h12l4 7 4 3v8Z"/><path d="M7 13h19M5 18h4M23 18h4M6 24v3M26 24v3"/>',
	"basement":'<path d="M3 26h26V11H3Z" fill="#b8844a"/><path d="M10 11V7h12v4M3 16h26M16 16v10"/>',
	"alarm":'<path fill="#ff5844" d="M3 12Q1 0 12 4ZM20 4Q31 0 29 12Z"/><path d="M9 25l-3 4M23 25l3 4"/><circle cx="16" cy="17" r="11" fill="#fff5cc"/><path d="M16 10v7l5 3" fill="none"/>',
	"pigeons":'<path fill="#b3d6e8" d="M2 24l8-8Q12 4 22 5Q29 6 26 16Q26 27 12 26Z"/><path fill="#577798" d="M4 19Q26 10 18 21L3 27Z"/><path fill="#ffbf38" d="M26 10l5 4-6 1z"/><circle cx="22" cy="10" r="1"/>',
	"stairs":'<path fill="#ffc359" d="M3 27v-7h8v-7h8V6h10v21z"/>',
	"salt":'<ellipse cx="16" cy="29" rx="9" ry="2" fill="#132335" opacity=".18" stroke="none"/><path fill="#ffffff" d="M10 9h12l3 19H7z"/><path fill="#83cfe2" d="M9 10V6Q16 0 23 6v4zM9 22h14"/><path fill="#e8f7fc" d="M11 12h3l1 14h-4z" stroke="none"/><path d="M14 6h.2M18 6h.2"/><path fill="#ff6453" d="M13 15h6l.5 4h-7z"/>',
	"soap":'<ellipse cx="16" cy="29" rx="8" ry="2" fill="#132335" opacity=".18" stroke="none"/><path fill="#48e4c0" d="M12 10h8q6 5 4 18H8q-2-13 4-18Z"/><path fill="#8ff5dd" d="M12 12q-2 7-1 14h3q-1-8 0-14z" stroke="none"/><path d="M16 10V4h9M12 4h4"/><circle fill="white" cx="16" cy="20" r="4"/><circle fill="#bff3ff" cx="21" cy="14" r="2.4"/><circle fill="#bff3ff" cx="11" cy="26" r="1.8"/>',
	"horn":'<ellipse cx="15" cy="29" rx="8" ry="2" fill="#132335" opacity=".18" stroke="none"/><path fill="#e93829" d="M9 13l5 15h6l-4-16Z"/><path fill="#ff5241" d="M5 10h9l12-7v19l-12-6H5Z"/><path fill="#ff9a8a" d="M14 9l10-4v4L14 13z" stroke="none"/><path d="M21 7v12M8 10v6"/><path fill="none" stroke="#ffc33a" d="M28 8q3 4 0 8M30 5q4 7 0 14"/>',
	"glue":'<ellipse cx="16" cy="29" rx="8" ry="2" fill="#132335" opacity=".18" stroke="none"/><path fill="#ff6432" d="M12 12l4-10 4 10z"/><path fill="#ffb59d" d="M14 11l2-6 1 6z" stroke="none"/><path fill="white" d="M10 11h12l2 17H8z"/><path fill="#eef4ff" d="M11 13h3l1 13h-4z" stroke="none"/><path fill="#6c7efb" d="M9 16h14v7H9z"/><path fill="#aebaff" d="M12 18h8M12 21h5" stroke="none"/>',
	"wrench":'<ellipse cx="16" cy="29" rx="9" ry="2" fill="#132335" opacity=".18" stroke="none"/><path fill="#d5edf7" d="M5 23L16 12Q13 1 25 3l-5 6 3 3 6-5Q31 18 20 17L9 28Q3 30 5 23Z"/><path fill="#ffffff" d="M8 23L17 14l2 2-9 9q-3 1-2-2z" stroke="none"/><circle fill="#83cfe2" cx="23" cy="9" r="1.6"/>',
	"kettle":'<ellipse cx="16" cy="29" rx="10" ry="2" fill="#132335" opacity=".18" stroke="none"/><path d="M9 15Q7 0 16 4Q25 2 24 15" fill="none"/><path fill="#ff9450" d="M9 13h15q8 14-4 14h-9Q5 27 6 20L2 11z"/><path fill="#ffc49d" d="M10 15h4q-2 6 0 10h-4q-3-5 0-10z" stroke="none"/><path d="M10 10h12M16 8v2"/><path fill="none" stroke="#aedcff" d="M13 6q-2-3 0-5M19 6q-2-3 0-5"/>',
	"floor_soap":'<ellipse cx="16" cy="28" rx="10" ry="2.4" fill="#132335" opacity=".18" stroke="none"/><path fill="#46cfff" d="M16 3C13 9 6 14 7 20a9 9 0 0018 0C25 14 19 9 16 3Z"/><path fill="#bff3ff" d="M12 12q-3 4-2 8h4q-2-4-2-8z" stroke="none"/><path stroke="white" d="M11 20l2 3"/><circle fill="white" cx="22" cy="24" r="2"/><circle fill="white" cx="9" cy="25" r="1.5"/>',
	"breaker":'<path fill="#ffd12b" d="M17 2H26L19 13h8L10 30l3-12H5Z"/><path fill="#fff3b0" d="M17 5h5l-6 9h-4z" stroke="none"/>',
	"sofa":'<ellipse cx="16" cy="29" rx="12" ry="2" fill="#132335" opacity=".18" stroke="none"/><rect x="6" y="6" width="20" height="15" rx="5" fill="#fc8a45"/><path fill="#ffb15c" d="M3 24V13h6v5h14v-5h6v11Z"/><path fill="#ffd0a3" d="M8 8h6v11H8z" stroke="none"/><path d="M7 24v3M25 24v3M16 8v11"/>',
	"chair":'<ellipse cx="16" cy="29" rx="10" ry="2" fill="#132335" opacity=".18" stroke="none"/><path fill="#ffae56" d="M8 18V5h16v13M6 18h20v4H6Z"/><path fill="#ffd0a3" d="M10 7h4v9h-4z" stroke="none"/><path d="M8 22v6M24 22v6M14 9v5M18 9v5"/>',
	"hide":'<path fill="white" d="M2 16Q16-2 30 16Q16 34 2 16Z"/><circle cx="16" cy="16" r="6" fill="#25b4ad"/><circle cx="16" cy="16" r="2.6" fill="#132335"/><circle cx="14.5" cy="14" r="1.2" fill="white" stroke="none"/><path d="M5 28L27 4"/>',
	"done":'<circle cx="16" cy="16" r="13" fill="#64efc7"/><path fill="none" stroke="#0b5c46" stroke-width="5" d="M8 16l5 5L24 10"/>',
	"heart":'<path fill="#ff504b" d="M16 28C-14 8 10-3 16 10C22-3 46 8 16 28Z"/><path fill="#ff9a94" d="M8 9q4-3 7 1q-4 3-7 2z" stroke="none"/><path stroke="white" d="M7 12l2-2"/>',
	"star":'<path fill="#ffcf32" d="M16 2l5 9 10 1-8 8 2 10-9-5-9 5 2-10-8-8 10-1Z"/><path fill="#ffe89a" d="M16 5l3 6-3 3-3-3z" stroke="none"/>',
	"anger":'<path fill="#ff504b" d="M16 3q3 6-2 9q-4 2-3 7q1 6 7 6t7-6q1-4-2-7q3 1 4 4q3-7-3-12q0 4-3 6q1-5-5-7z"/><path fill="#ffb03a" d="M16 13q2 4-1 6q-2 2 0 4q2 2 4 0q2-3-1-6q-1-2-2-4z" stroke="none"/>',
	"spark":'<path fill="#ffe89a" d="M16 1l3 10 10-3-8 7 8 7-10-3-3 10-3-10-10 3 8-7-8-7 10 3z"/>',
	"steam":'<path fill="none" stroke="#aedcff" stroke-width="3.4" d="M10 28q-4-6 0-11t0-11M21 28q-4-6 0-11t0-11"/>',
	"bubble":'<circle cx="13" cy="19" r="9" fill="#bff3ff" opacity=".85"/><circle cx="23" cy="9" r="5" fill="#dff8ff" opacity=".9"/><circle cx="10" cy="15" r="2.4" fill="white" stroke="none"/>',
	"exclaim":'<circle cx="16" cy="16" r="13" fill="#ff6453"/><path fill="white" d="M14 7h4l-1 11h-2z" stroke="none"/><circle cx="16" cy="23" r="2.2" fill="white" stroke="none"/>',
	"clock":'<circle cx="16" cy="17" r="12" fill="#fff2cc"/><path fill="none" stroke-width="3" d="M16 10v7l5 3M12 3h8M16 3v3"/>',
	"trophy":'<path fill="#ffcf32" d="M9 4h14v7q0 8-7 8t-7-8z"/><path fill="none" stroke="#e8a91c" stroke-width="3" d="M9 7H4q0 8 7 8M23 7h5q0 8-7 8"/><path fill="#ffe89a" d="M12 6h4v9h-4z" stroke="none"/><path fill="#e8a91c" d="M14 19h4v5h-4zM9 28h14l-2-4H11z"/>',
	"poof":'<path fill="#eef4ff" d="M8 24a6 6 0 01-1-12 8 8 0 0115-2 6 6 0 012 14z"/><circle cx="12" cy="17" r="2" fill="white" stroke="none"/>'
}
static var cache := {}

const REAL_TOOLS := [
	"salt","soap","horn","glue","wrench","kettle","floor_soap","breaker","sofa","chair",
	"detergent","dye","clothespin","bleach","chili","sugar","oil","paint","flashlight","keys",
	"washer","clothesline","whites","iron","pot","tea","doorstep","garage","car","basement",
	"alarm","pigeons"
]

static func get_icon(id: String) -> Texture2D:
	id = {"roof_chair":"chair","roof_line":"clothesline","garage_step":"doorstep","fuse":"breaker"}.get(id,id)
	if not cache.has(id) and id in REAL_TOOLS:
		var path := "res://assets/art/tools/" + id + ".png"
		if ResourceLoader.exists(path):
			cache[id] = load(path)
	if not cache.has(id):
		var image := Image.new()
		var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="32" height="32" viewBox="0 0 32 32"><g stroke="#132335" stroke-width="2.2" stroke-linejoin="round" stroke-linecap="round">'+str(PATHS.get(id, PATHS["star"]))+'</g></svg>'
		image.load_svg_from_string(svg,3)
		cache[id] = ImageTexture.create_from_image(image)
	return cache[id]
