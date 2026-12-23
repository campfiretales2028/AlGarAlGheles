extends RefCounted
## Each row pairs a pickup with its destination. Stops use that same destination.
const ITEMS := {
	1: [["salt","kettle"],["soap","floor_soap"],["horn","sofa"],["glue","chair"],["wrench","breaker"]],
	2: [["detergent","washer"],["soap","floor_soap"],["clothespin","clothesline"],["dye","whites"],["bleach","iron"]],
	3: [["chili","pot"],["sugar","tea"],["oil","doorstep"],["soap","floor_soap"],["horn","sofa"]],
	4: [["paint","roof_chair"],["clothespin","roof_line"],["bleach","iron"],["soap","floor_soap"],["glue","chair"]],
	5: [["keys","garage"],["flashlight","basement"],["oil","garage_step"],["wrench","fuse"],["horn","car"]]
}
const APARTMENT := [Vector2(118,452),Vector2(242,458),Vector2(397,432),Vector2(784,466),Vector2(1216,516)]
const BASEMENT := [Vector2(131,469),Vector2(350,419),Vector2(560,459),Vector2(706,466),Vector2(1192,450)]
# Place, position, voice, reaction animation and sound family.
const DEST := {
	"kettle":["kitchen",Vector2(72,370),"abdo_prank_tea","kettle"],
	"floor_soap":["hallway",Vector2(485,518),"abdo_prank_soap","floor_soap"],
	"sofa":["living",Vector2(655,418),"abdo_prank_horn","sofa"],
	"chair":["balcony",Vector2(1129,452),"abdo_prank_glue","chair"],
	"breaker":["hallway",Vector2(378,308),"abdo_prank_tv","breaker"],
	"washer":["kitchen",Vector2(72,351),"abdo_washer","washer"],
	"clothesline":["balcony",Vector2(1145,335),"abdo_clothesline","clothesline"],
	"iron":["hallway",Vector2(363,311),"abdo_shirt","iron"],
	"whites":["living",Vector2(674,420),"abdo_whites","whites"],
	"pot":["kitchen",Vector2(72,364),"abdo_pot","pot"],
	"tea":["kitchen",Vector2(214,338),"abdo_sweet","tea"],
	"doorstep":["hallway",Vector2(330,518),"abdo_doorstep","floor_soap"],
	"roof_chair":["roof",Vector2(913,460),"abdo_roofchair","roof_chair"],
	"roof_line":["roof",Vector2(1160,298),"abdo_clothesline","clothesline"],
	"garage":["garage",Vector2(78,342),"abdo_garage","garage"],
	"basement":["storage",Vector2(1130,321),"abdo_basement","basement"],
	"garage_step":["entrance",Vector2(860,528),"abdo_doorstep","floor_soap"],
	"fuse":["entrance",Vector2(754,328),"abdo_blackout","breaker"],
	"car":["garage",Vector2(270,372),"abdo_prank_horn","sofa"],
	"alarm":["bedroom",Vector2(175,350),"abdo_alarm","alarm"],
	"pigeons":["roof",Vector2(1020,336),"abdo_pigeons","pigeons"]
}
const ROUTE := {
	1:["sofa","floor_soap","kettle","breaker","chair"],
	2:["whites","floor_soap","washer","iron","clothesline"],
	3:["sofa","floor_soap","doorstep","pot","tea"],
	4:["chair","floor_soap","iron"],
	5:["fuse","car","garage","basement","garage_step"]
}
const UPPER := ["alarm","pigeons"]
const ROOFTOP := ["alarm","roof_chair","pigeons","roof_line"]

static func target(id: String, needs: String) -> Dictionary:
	var spec: Array = DEST[id]
	var upper: bool = spec[0] in ["bedroom","roof"]
	return {"id":id,"room":spec[0],"x":spec[1].x,"y":spec[1].y,"needs":needs,
		"voice":spec[2],"reaction":spec[3],"upper":upper,"armed":false,"done":false,
		"duration":2.1 if id == "pigeons" else 1.5}

static func stop(id: String) -> Dictionary:
	var spec: Array = DEST[id]
	var idle := {"sofa":"abdo_match_watch","kettle":"abdo_tea_make","tea":"abdo_tea_make",
		"chair":"abdo_balcony","alarm":"abdo_bedroom","pigeons":"abdo_roof"}
	return {"target":id,"x":spec[1].x,"room":spec[0],"voice":idle.get(id,""),
		"wait":1.4 if spec[3] == "floor_soap" else 3.0}
