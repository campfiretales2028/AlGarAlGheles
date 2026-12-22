extends RefCounted

# Miniature prop illustrations in a shared 32-unit coordinate system.
const PATHS := {
	"salt":'<path fill="#fff" d="M10 9h12l3 19H7z"/><path fill="#83cfe2" d="M9 10V6Q16 0 23 6v4zM9 22h14"/><path d="M14 6h.2M18 6h.2"/>',
	"soap":'<path fill="#48e4c0" d="M12 10h8q6 5 4 18H8q-2-13 4-18Z"/><path d="M16 10V4h9M12 4h4"/><circle fill="white" cx="16" cy="20" r="4"/>',
	"horn":'<path fill="#e93829" d="M9 13l5 15h6l-4-16Z"/><path fill="#ff5241" d="M5 10h9l12-7v19l-12-6H5Z"/><path d="M21 7v12M8 10v6"/>',
	"glue":'<path fill="#ff6432" d="M12 12l4-10 4 10z"/><path fill="white" d="M10 11h12l2 17H8z"/><path fill="#6c7efb" d="M9 16h14v7H9z"/>',
	"wrench":'<path fill="#d5edf7" d="M5 23L16 12Q13 1 25 3l-5 6 3 3 6-5Q31 18 20 17L9 28Q3 30 5 23Z"/>',
	"kettle":'<path d="M9 15Q7 0 16 4Q25 2 24 15" fill="none"/><path fill="#ff9450" d="M9 13h15q8 14-4 14h-9Q5 27 6 20L2 11z"/><path d="M10 10h12M16 8v2"/>',
	"floor_soap":'<path fill="#46cfff" d="M16 3C13 9 6 14 7 20a9 9 0 0018 0C25 14 19 9 16 3Z"/><path stroke="white" d="M11 20l2 3"/>',
	"breaker":'<path fill="#ffd12b" d="M17 2H26L19 13h8L10 30l3-12H5Z"/>',
	"sofa":'<rect x="6" y="6" width="20" height="15" rx="5" fill="#fc8a45"/><path fill="#ffb15c" d="M3 24V13h6v5h14v-5h6v11Z"/><path d="M7 24v3M25 24v3"/>',
	"chair":'<path fill="#ffae56" d="M8 18V5h16v13M6 18h20v4H6Z"/><path d="M8 22v6M24 22v6M14 9v5M18 9v5"/>',
	"hide":'<path fill="white" d="M2 16Q16-2 30 16Q16 34 2 16Z"/><circle cx="16" cy="16" r="5" fill="#25b4ad"/><path d="M5 28L27 4"/>',
	"done":'<path fill="none" stroke-width="5" d="M5 16l7 7L27 8"/>',
	"heart":'<path fill="#ff504b" d="M16 28C-14 8 10-3 16 10C22-3 46 8 16 28Z"/><path stroke="white" d="M7 12l2-2"/>',
	"star":'<path fill="#ffcf32" d="M16 2l5 9 10 1-8 8 2 10-9-5-9 5 2-10-8-8 10-1Z"/>'
}
static var cache := {}

static func get_icon(id: String) -> Texture2D:
	if not cache.has(id):
		var image := Image.new()
		var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="32" height="32" viewBox="0 0 32 32"><g stroke="#132335" stroke-width="2.2" stroke-linejoin="round" stroke-linecap="round">'+str(PATHS[id])+'</g></svg>'
		image.load_svg_from_string(svg,3)
		cache[id] = ImageTexture.create_from_image(image)
	return cache[id]
