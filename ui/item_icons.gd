extends RefCounted
# Inventory glyphs share a 100-unit canvas. Rasterize each variant once.
static var cache={}
const STAR='<path d="M0 -19 Q4 -5 17 -3 L7 5 L10 17 L0 11 L-11 17 L-8 4 L-18 -4 Q-5 -5 0 -19Z" fill="#fff4a7" stroke="#aa5423" stroke-width="2"/>'
const SHAPES={
	"star":'<circle cx="50" cy="54" r="39" fill="#35769d"/><circle cx="50" cy="47" r="39" fill="#93efff"/><circle cx="50" cy="47" r="30" fill="#369fc7" stroke="#e1ffff"/><g transform="translate(50 47) scale(1.35)">'+STAR+'</g>',
	"scarf":'<path fill="#54ace4" d="M52 35L76 25 88 82 63 89Z"/><path fill="#8adfff" d="M31 25L57 39 37 92 11 82Z"/><path fill="#9ae4ff" d="M11 22Q46 -3 87 19Q99 43 76 50Q48 55 15 42Z"/><path stroke="white" d="M39 20V40M29 26L49 35M29 35L49 26M20 74L38 80M67 78L81 74"/>',
	"cap":'<path fill="#ed474c" d="M12 64Q18 -18 72 21L92 52 76 60 64 44 75 70Z"/><circle fill="#fff8ed" cx="83" cy="56" r="13"/><rect x="6" y="59" rx="10" width="75" height="23" fill="#fff8ed"/><g transform="translate(38 41) scale(.67)">'+STAR+'</g>',
	"mitts":'<path fill="#ffedce" d="M20 72L7 40Q1 13 23 15Q34 16 39 35Q50 23 54 41L44 66Z"/><path fill="#fff7e0" d="M56 73L42 52Q38 33 55 41Q63 10 81 21Q97 26 88 50L78 79Z"/><path fill="#efba67" d="M15 70L46 62 51 76 20 85ZM52 67L84 73 80 89 49 82Z"/><circle cx="69" cy="50" r="6" fill="#ec5151"/>',
	"knit":'<path fill="#db3949" d="M32 13L10 27 4 58 21 63 28 48 23 87H77L72 48 79 63 96 58 90 27 68 13Z"/><path fill="#13725e" d="M31 14Q50 41 69 14ZM50 33L34 66H66ZM23 76H77V87H23Z"/><circle cx="50" cy="35" r="5" fill="#ffdc72"/>',
	"gold":'<circle cx="50" cy="53" r="38" fill="#d68126"/><circle cx="50" cy="47" r="38" fill="url(#gold)"/><circle cx="50" cy="47" r="29" fill="#f39a27" stroke="#fff089"/><path d="M21 44 Q34 18 62 21" fill="none" stroke="#ffffde"/><g transform="translate(50 47) scale(1.26)">'+STAR+'</g>',
	"fruit":'<path d="M48 36 Q39 20 51 10" fill="none" stroke="#76442b" stroke-width="6"/><path d="M48 28 Q56 3 85 10 Q78 35 48 28Z" fill="#84d553" stroke="#32654a"/><path d="M49 28 L72 16" stroke="#397948"/><path d="M49 33 C9 16 1 64 33 86 Q44 94 51 88 Q70 96 84 67 C96 39 77 17 49 33Z" fill="url(#body)"/><path d="M24 52 Q26 40 37 41" fill="none" stroke="#fff6cf" stroke-width="7"/><g transform="translate(60 60) rotate(15) scale(.8)">'+STAR+'</g>',
	"ball":'<circle cx="50" cy="52" r="38" fill="#fdf5ce"/><path d="M13 54 Q50 70 87 54 A37 37 0 1 0 13 54Z" fill="url(#body)"/><path d="M17 64 Q51 87 83 64 Q48 110 17 64" stroke="none" fill="#aacfd4"/><path d="M13 53 Q50 67 87 53" fill="none" stroke="#203e59" stroke-width="8"/><path d="M25 40 Q29 29 41 26" stroke="#fffbe6" stroke-width="6" fill="none"/><circle cx="50" cy="59" r="16" fill="url(#gold)"/><circle cx="50" cy="59" r="10" fill="#263c61" stroke="none"/><path d="M50 49L53 56L60 59L53 62L50 69L47 62L40 59L47 56Z" stroke="none" fill="#fffac4"/>',
	"vial":'<rect x="37" y="8" width="26" height="18" rx="4" fill="#c47a45"/><path d="M36 22V35 C-3 55 18 92 50 92 S103 55 64 35V22Z" fill="#e0f9fd"/><path d="M24 53 C45 44 56 61 76 50 C97 96 2 96 24 53Z" fill="url(#body)" stroke="none"/><rect x="30" y="20" width="40" height="11" rx="5" fill="url(#gold)"/><path d="M27 58 L31 50" stroke="#ffffff" stroke-width="6"/>',
	"book":'<rect x="20" y="19" width="61" height="71" rx="8" fill="#fff0bc"/><rect x="19" y="10" width="63" height="69" rx="7" fill="url(#body)"/><path d="M31 11V78 M42 23H72 M42 66H72" stroke="#ffdb80"/><g transform="translate(56 44) scale(.85)">'+STAR+'</g>',
	"ticket":'<g transform="rotate(-18 50 50)"><path d="M9 23H91V41 Q76 50 91 59V77H9V59 Q25 50 9 41Z" fill="url(#body)"/><path d="M68 27V73" stroke="#fff3b6" stroke-dasharray="4 6"/><g transform="translate(42 50)">'+STAR+'</g></g>',
	"xp":'<path d="M50 6 L60 34 L91 37 L68 58 L74 89 L50 73 L24 89 L31 58 L8 37 L39 34Z" fill="url(#body)"/><path d="M50 25 L55 44 L72 45 L57 56 L60 71 L50 62 L38 71 L42 55 L29 45 L45 44Z" fill="#fffece" stroke="none"/>'
}

static func texture(key):
	if cache.has(key): return cache[key]
	var kind=key.trim_suffix(key.right(1)) if key.right(1).is_valid_int() else key
	var tier=clampi(int(key.right(1)),1,5) if key.right(1).is_valid_int() else 1
	var colors={"fruit":["ff6543","d44999","ffac16"],"ball":["2397c6","9250de","fa6939"],"book":["379782","3276bf","9942b9","8a42d2","e9a019"],"hp":["eb3656"],"en":["2481e1"],"ticket":["dc5484"],"xp":["16bfad"]}
	var palette=colors.get(kind,["ec9328"])
	var color=palette[mini(tier-1,palette.size()-1)]
	var shape=SHAPES.get(kind,"")
	if kind in ["hp","en"]:
		shape=SHAPES.vial+('<path d="M50 52V76M38 64H62" stroke="white" stroke-width="8"/>' if kind=="hp" else '<path d="M55 45L37 66H48L45 79L64 57H53Z" fill="#fffbb1" stroke="none"/>')
	if tier>1:
		shape+='<g transform="translate(80 21) scale(.62)">'+STAR+'</g>'
	if tier>2:
		shape+='<g transform="translate(18 25) scale(.52)">'+STAR+'</g>'
	var svg='<svg xmlns="http://www.w3.org/2000/svg" width="100" height="100"><defs><linearGradient id="gold" x2="0%" y2="100%"><stop stop-color="#fff791"/><stop offset="1" stop-color="#ffb025"/></linearGradient><radialGradient id="body" cx="35%" cy="22%" r="80%"><stop stop-color="#fff0c8"/><stop offset=".48" stop-color="#'+color+'"/><stop offset="1" stop-color="#'+Color(color).darkened(.33).to_html(false)+'"/></radialGradient></defs><g stroke="#34324b" stroke-linecap="round" stroke-linejoin="round" stroke-width="4">'+shape+'</g></svg>'
	var img=Image.new()
	if img.load_svg_from_string(svg,2.0)!=OK:
		push_error("Icon: "+key)
		return null
	img.generate_mipmaps()
	cache[key]=ImageTexture.create_from_image(img)
	return cache[key]

static func put(ui,parent,key,x,y,d):
	var icon=ui.rect(TextureRect.new(),parent,x,y,d,d)
	icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	icon.texture=texture(key)
	return icon
