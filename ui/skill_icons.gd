extends RefCounted
# Hand-drawn paths on a 64-unit medallion. The silhouettes also work in grayscale.
const PATHS={
	"hit":["d1613b","M48 12L45 25 28 40 32 45 28 49 22 43 16 50 12 46 19 39 14 33 18 29 23 34 39 16Z"],
	"guard":["258aa9","M32 11Q42 17 50 17Q50 41 32 53Q14 42 14 17Q25 17 32 11Z M32 18V44Q42 36 43 23Z"],
	"bud":["e79a29","M13 23L15 11 27 19 37 19 49 11 51 31Q52 47 32 50Q12 47 13 23Z M32 20L28 30 19 33 28 36 32 45 36 36 45 33 36 30Z"],
	"aim":["347d94","M32 14A18 18 0 1 1 31.9 14Z M32 19A13 13 0 1 0 32.1 19Z M32 26A6 6 0 1 1 31.9 26Z M30 8H34V21H30Z M30 43H34V56H30Z M8 30H21V34H8Z M43 30H56V34H43Z"],
	"focus":["905abd","M35 8L13 37H28L25 56 51 26H36Z"],
	"rush":["c56431","M11 16L32 32 11 48 19 32Z M28 14L54 32 28 50 39 32Z"],
	"crack":["ba533a","M28 13L13 19Q15 42 30 51L25 34 33 30 22 24Z M36 13L51 19Q49 40 36 50L32 36 41 30 31 23Z"],
	"shell":["3b77b6","M11 38Q9 20 25 18Q32 7 39 18Q55 20 53 38L38 47H26Z M19 26L25 41 24 27Z M30 20H34L32 42Z M45 26L39 41 40 27Z"],
	"roots":["389566","M29 50Q32 32 13 34Q9 14 17 14Q33 15 31 30Q35 12 52 14Q53 34 37 33L35 42 48 48 34 46 30 54 26 46 15 49Z"],
	"fast":["239389","M12 25H33L30 18 54 32 30 47 33 39H10L18 34H37V30H20Z"],
	"fire":["dc5430","M30 9Q33 23 19 28L18 21Q3 48 31 53Q18 44 34 30Q31 39 39 39L36 52Q59 43 45 19L42 28Q41 16 30 9Z"],
	"bloom":["40996e","M25 13H39V25H51V39H39V51H25V39H13V25H25Z"],
	"surge":["287aba","M9 35Q31 8 48 19Q55 25 50 34Q42 20 31 36Q19 51 9 35Z M20 48Q32 47 36 39Q42 30 54 42Q44 39 40 48Q31 56 20 48Z"],
	"cut":["6274ca","M10 43L42 11 32 31Z M22 52L54 20 44 40Z"],
	"wave":["286799","M9 41Q23 40 25 26Q31 6 52 21Q34 16 38 34Q40 42 54 40Q44 53 23 46Z"],
	"thorn":["3e875b","M11 39L19 35 13 22 28 30 32 10 37 30 51 21 45 36 54 39 37 43 32 53 26 43Z"],
	"meteor":["ca432d","M53 11L44 36A16 16 0 1 1 26 20L41 13 35 21Z M26 28A9 9 0 1 0 26.1 28Z"],
	"moon":["7751ba","M39 11A21 21 0 1 0 53 39A18 18 0 0 1 39 11Z M44 16L47 23 54 26 47 29 44 36 41 29 34 26 41 23Z"],
	"sword_plume":["3763ae","M32 8L38 34 32 53 26 34Z M11 16L22 25 26 44 15 36Z M53 16L42 25 38 44 49 36Z"],
	"flurry":["298ec3","M10 42L18 18 24 14 19 38Z M21 49L31 16 39 12 30 43Z M35 50L46 22 53 19 44 44Z"],
	"brace":["987349","M10 38L18 21 37 13 51 27 54 42 39 50 19 48Z M20 25L33 20 27 37 14 38Z"],
	"spring":["36a887","M32 10Q17 26 17 37A15 15 0 0 0 47 37Q47 26 32 10Z M30 25H34V33H42V38H34V46H30V38H22V33H30Z"],
	"spine":["a45737","M10 24L23 28 32 10 41 28 54 24 46 43 32 53 18 43Z M32 26L24 38 32 46 40 38Z"],
	"gleam":["a25786","M29 11L35 27 51 34 35 40 29 55 23 40 9 34 23 27Z M46 10L49 17 55 19 49 21 46 28 43 21 37 19 43 17Z"],
	"venom":["7648a1","M17 36Q7 12 32 12Q57 12 47 36L41 40V49H35V43H29V49H23V40Z M20 26L29 29V35H23Z M44 26L35 29V35H41Z"],
	"wellspring":["2386c8","M32 10L38 24 52 28 40 37 44 52 32 43 20 52 24 37 12 28 26 24Z M27 29H37V34H27Z"],
	"blood_mana":["b83244","M32 10Q48 25 48 38A16 16 0 0 1 16 38Q16 25 32 10Z M24 34L32 26 40 34 32 48Z"],
	"gather":["2e9e7e","M32 12A20 20 0 1 0 52 32H44A12 12 0 1 1 32 20V12Z M30 22H34V30H42V34H34V42H30V34H22V30H30Z"],
	"bank_energy":["c58b1f","M14 16H50V32Q50 47 32 54Q14 47 14 32Z M32 21L36 29 44 31 38 36 39 44 32 40 25 44 26 36 20 31 28 29Z"]
}
static var textures={}
static func texture(key):
	if key=="": return null
	if textures.has(key): return textures[key]
	var row=PATHS[key]
	var svg='<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64"><defs><linearGradient id="g" x2="0%" y2="100%"><stop stop-color="#'+Color(row[0]).lightened(.2).to_html(false)+'"/><stop offset="1" stop-color="#'+Color(row[0]).darkened(.28).to_html(false)+'"/></linearGradient></defs><circle cx="32" cy="32" r="31" fill="#15364c"/><circle cx="32" cy="31" r="28" fill="url(#g)" stroke="#fff1bd" stroke-width="2"/><path fill-rule="evenodd" fill="#fff9df" d="'+row[1]+'"/></svg>'
	var image=Image.new()
	if image.load_svg_from_string(svg,2.)!=OK: return null
	image.generate_mipmaps()
	textures[key]=ImageTexture.create_from_image(image)
	return textures[key]
