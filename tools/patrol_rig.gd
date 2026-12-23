extends Node3D
## Orthographic 3D patrol rig with side-projected costume textures. Coordinates refer to the last pose of each patrol sheet.
const LEFT := 949
const REAR := Color(0.73,0.73,0.78)
const HIP := Vector2(84,240)
const KNEE := Vector2(115,319)
const ANKLE := Vector2(137,398)
var sheet: Texture2D
var kind: String
var phase := 0.0
var weight := 0.0
var step_length: float
var center: float
var sole: float
var body: PackedVector2Array
var shoe: PackedVector2Array
var pivot: Vector2

func _init(role: String) -> void:
	kind = role
	sheet = load("res://assets/art/%s_sheet.png" % role)
	scale = Vector3.ONE * 336.0 / sheet.get_height()
	match role:
		"daughter":
			center = 84
			step_length = 43
			sole = 30
			pivot = ANKLE
			body = _points([0,0,194,0,194,226,120,237,54,229,0,229])
			shoe = _points([124,394,145,385,194,390,194,415,178,423,143,432,132,431,130,408])
		"wife":
			center = 90
			step_length = 36
			sole = 18
			pivot = Vector2(146,342)
			body = _points([0,0,194,0,194,318,164,322,130,335,105,342,80,340,45,332,16,316,0,315])
			shoe = _points([128,335,151,325,155,332,194,332,194,363,128,363])
		"bawab":
			center = 89
			step_length = 40
			sole = 19
			pivot = Vector2(135,301)
			body = _points([5,0,194,0,194,283,147,284,119,297,100,300,96,296,78,297,53,290,30,274,5,269])
			shoe = _points([120,295,137,286,143,291,194,291,194,322,120,322])

func _points(coords: Array) -> PackedVector2Array:
	var result := PackedVector2Array()
	for i in range(0,coords.size(),2):
		result.append(Vector2(coords[i],coords[i+1]))
	return result

# Form rounded sections along the limb axis. The UVs stay in the original
# costume space, including the ink outlines and gaps around hair and props.
func _volume(outline: PackedVector2Array, a: Vector2, b: Vector2, start: Vector3, end: Vector3,
		depth: float, tint: Color, torso := false) -> void:
	var axis := (b-a).normalized()
	var right := axis.orthogonal()
	var up := (end-start).normalized()
	var side := Vector3.BACK.cross(up).normalized()
	var normal := up.cross(side).normalized()
	var local := PackedVector2Array()
	var rows: Array[float] = []
	for p in outline:
		var h := (p-a).dot(axis)
		local.append(Vector2((p-a).dot(right),h))
		if not rows.has(h): rows.append(h)
	rows.sort()
	var samples: Array[float] = []
	for i in rows.size()-1:
		var count := maxi(1,ceili((rows[i+1]-rows[i])/5.0))
		for j in count: samples.append(lerpf(rows[i],rows[i+1],float(j)/count))
	samples.append(rows.back())
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prev := -1
	const N := 32
	for h in samples:
		var lo := INF
		var hi := -INF
		for i in local.size():
			var p := local[i-1]
			var q := local[i]
			if h < minf(p.y,q.y) or h > maxf(p.y,q.y) or p.y == q.y: continue
			var x := lerpf(p.x,q.x,(h-p.y)/(q.y-p.y))
			lo = minf(lo,x)
			hi = maxf(hi,x)
		if hi < lo: continue
		for j in N:
			var theta := TAU*j/N
			var x := lerpf(lo,hi,0.5+0.5*cos(theta))
			var uv := a+axis*h+right*x
			var z := depth*sin(theta)*minf(1.0,(hi-lo)/depth)
			var pos := start+(end-start)*h/a.distance_to(b)+side*x+normal*z
			if torso:
				var v := uv.y/sheet.get_height()
				var twist := cos(phase*TAU)*weight
				var chest := smoothstep(0.08,0.34,v)*(1.0-smoothstep(0.42,0.65,v))
				var hem := smoothstep(0.64,0.96,v)
				pos = start+(pos-start).rotated(Vector3.UP,twist*(0.115*chest-0.05*hem))
				if kind == "wife":
					var sleeve := smoothstep(85,195,uv.y)*(1.0-smoothstep(224,280,uv.y))
					pos.x -= 9.0*twist*sleeve*(1.0-smoothstep(95,145,uv.x))
				pos.x += hem*weight*(5.0*sin(phase*TAU-0.4)+4.0*sin(phase*TAU*2))
				pos.y += hem*weight*cos(phase*TAU*2)*x*0.036
			mesh.set_uv((uv+Vector2(LEFT,0))/sheet.get_size())
			mesh.add_vertex(pos)
		prev+=1
		if prev == 0: continue
		for j in N:
			var i := (prev-1)*N+j
			var k := (prev-1)*N+(j+1)%N
			for index in [i,k,i+N,k,k+N,i+N]: mesh.add_index(index)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold = 0.48
	mat.albedo_texture = sheet
	mat.albedo_color = tint
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var model := MeshInstance3D.new()
	model.mesh = mesh.commit()
	model.material_override = mat
	add_child(model)

func pose(t: float, amount: float) -> void:
	for child in get_children(): child.free()
	phase = t
	weight = amount
	var jeans := kind == "daughter"
	var passing := pow(sin(TAU*t),2.0)
	var height := float(sheet.get_height())-2.0+(6.0*passing-2.0)*weight
	if jeans: height = 435.0+(10.0*passing-12.0)*weight
	var yaw := weight*cos(t*TAU)*0.115
	var hip := Vector3(0,height-240 if jeans else height*0.44,0)
	var crown := Vector3(weight*(2.0+sin(2.0*TAU*t)*1.5),height,0)
	_volume(body,Vector2(center,0),Vector2(center,220),crown,Vector3(0,height-220,0),54,Color.WHITE,true)
	for sign_z in [-1.0,1.0]:
		var u := fposmod(t+(0.5 if sign_z<0 else 0.0),1.0)
		var swing := maxf(0,2*u-1)
		var lift := sin(PI*swing)*weight
		var progress := 2*u if u <= 0.5 else 1.0-smoothstep(0,1,swing)
		var x := lerpf(13*sign_z,(0.5-progress)*step_length*2.0/scale.y,weight)
		var ankle := Vector3(x,sole+lift*(26 if jeans else 16),sign_z*19)
		var joint := hip+Vector3(0,0,sign_z*17).rotated(Vector3.UP,yaw)
		var axis := ankle-joint
		var length := 83.0 if jeans else height*0.22
		var bend := sqrt(maxf(0.0,length*length-axis.length_squared()*0.25))
		var knee := joint+axis*0.5+Vector3.BACK.cross(axis).normalized()*bend
		var color := REAR if sign_z<0 else Color.WHITE
		if jeans:
			var thigh := _points([55,229,110,235,113,250,131,316,128,328,102,329,92,310,68,267,54,249])
			var shin := _points([99,313,129,310,131,335,150,387,121,399,102,349])
			_volume(thigh,HIP,KNEE,joint,knee,16,color)
			_volume(shin,KNEE,ANKLE,knee,ankle,13,color)
		else:
			var calf := MeshInstance3D.new()
			var cylinder := CylinderMesh.new()
			cylinder.top_radius = 9
			cylinder.bottom_radius = 10
			# The robe hides the knee. Keep the visible calf inside its hem.
			var cuff := ankle.lerp(knee,0.38)
			cuff.x = clampf(cuff.x,-31.0,31.0)
			cylinder.height = ankle.distance_to(cuff)
			calf.mesh = cylinder
			var skin := StandardMaterial3D.new()
			skin.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			skin.albedo_color = Color("#cc7940")*color
			calf.material_override = skin
			calf.position = (cuff+ankle)*0.5
			calf.quaternion = Quaternion(Vector3.UP,(knee-ankle).normalized())
			add_child(calf)
		var roll := (0.24 if jeans else 0.31)+lift*(0.60-0.97*swing)
		var toe := Vector3.RIGHT.rotated(Vector3.BACK,-roll).rotated(Vector3.UP,-sign_z*0.09)
		_volume(shoe,pivot,pivot+Vector2.RIGHT,ankle,ankle+toe,11,color)
