extends Control
## Resolution-independent vector avionics, drawn without external art.
var host: Node3D
var font: Font = ThemeDB.fallback_font
const C = Color("70efff")
const DIM = Color("4c718a")
const WHITE = Color("e0f3ff")
const PINK = Color("ff5d82")
const GOLD = Color("ffd186")
var scale_factor: float = 1.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func text(p: Vector2, value: String, size_px: int = 16, color: Color = WHITE) -> void:
	draw_string(font,p,value,HORIZONTAL_ALIGNMENT_LEFT,-1,size_px,color)

func centered(p: Vector2, value: String, size_px: int = 16, color: Color = WHITE) -> void:
	var w: float = font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,size_px).x
	text(p-Vector2(w/2,0),value,size_px,color)

func line(a: Vector2, b: Vector2, color: Color = DIM, width: float = 1.0) -> void:
	draw_line(a,b,color,width,true)

func panel(rect: Rect2) -> void:
	draw_rect(rect,Color(0.025,0.055,0.1,0.86))
	draw_rect(rect,Color(0.2,0.47,0.59,0.5),false,1)
	line(rect.position,rect.position+Vector2(30,0),C,2)

func _draw() -> void:
	if host == null: return
	var actual: Vector2 = get_viewport_rect().size
	scale_factor = minf(actual.x/1440.0,actual.y/900.0)
	draw_set_transform((actual-Vector2(1440,900)*scale_factor)/2,0,Vector2.ONE*scale_factor)
	var g = host.game
	# Top telemetry band.
	draw_rect(Rect2(0,0,1440,95),Color(0.02,0.035,0.075,0.84))
	line(Vector2(36,94),Vector2(1404,94),DIM)
	text(Vector2(40,39),"B A C K L A S H",23,C)
	text(Vector2(41,64),"N E O N   F R O N T I E R",11,DIM)
	text(Vector2(380,32),"SCORE",11,DIM)
	text(Vector2(380,68),"%08d" % g.score,29)
	text(Vector2(630,32),"PERSONAL BEST",11,DIM)
	text(Vector2(630,65),"%08d" % g.best,22,C)
	text(Vector2(895,32),"SECTOR",11,DIM)
	text(Vector2(895,66),"%02d" % g.wave,26)
	text(Vector2(1040,32),"HOSTILES",11,DIM)
	text(Vector2(1040,66),"%02d" % host.enemies.size(),26,PINK)
	text(Vector2(1210,32),"HULLS REMAINING",11,DIM)
	for i in range(mini(g.lives,10)):
		draw_rect(Rect2(1211+i*26,50,17,14),C)
	# Compass ribbon.
	for i in range(-4,5):
		var x: float = 720+i*60
		line(Vector2(x,114),Vector2(x,120 if i%2 else 126),DIM)
		if i%2 == 0:
			var degrees: int = posmod(int(rad_to_deg(-host.heading))+i*10,360)
			centered(Vector2(x,140),"%03d" % degrees,11,DIM)
	draw_colored_polygon(PackedVector2Array([Vector2(715,104),Vector2(725,104),Vector2(720,111)]),C)
	if g.status == "title":
		_title()
		return
	# Enemy targeting brackets.
	for enemy in host.enemies:
		var pos: Vector3 = enemy.node.position
		if host.camera.is_position_behind(pos): continue
		var point: Vector2 = (host.camera.unproject_position(pos)-(actual-Vector2(1440,900)*scale_factor)/2)/scale_factor
		if point.x < 50 or point.x > 1390 or point.y < 155 or point.y > 680: continue
		var d: float = host.player.distance_to(pos)
		var s: float = clampf(900/d,12,45)
		for side in [-1,1]:
			line(point+Vector2(side*s,-s),point+Vector2(side*s,-s+8),PINK)
			line(point+Vector2(side*s,-s),point+Vector2(side*(s-8),-s),PINK)
			line(point+Vector2(side*s,s),point+Vector2(side*s,s-8),PINK)
		text(point+Vector2(s+5,4),"%dm" % int(d),11,PINK)
	# Reticle.
	var center := Vector2(720,450)
	draw_arc(center,22,0,TAU,40,Color(C,0.35),1,true)
	for side in [-1,1]:
		line(center+Vector2(side*9,0),center+Vector2(side*32,0),C,2)
		line(center+Vector2(0,side*9),center+Vector2(0,side*28),C,2)
	draw_circle(center,2,C)
	text(Vector2(772,454),"PULSE / " + ("VENTING" if host.overheated else "READY"),10,PINK if host.overheated else C)
	# Side flight ladder.
	for i in range(7):
		var y: float = 350+i*28
		line(Vector2(80,y),Vector2(92 if i%2 else 104,y),DIM)
		line(Vector2(1336,y),Vector2(1360,y),DIM)
	text(Vector2(73,325),"VEL",10,DIM)
	text(Vector2(72,577),"%02d" % int(host.velocity.length()),26,C)
	text(Vector2(1320,325),"ALT",10,DIM)
	text(Vector2(1320,577),"02.3",20,C)
	# Lower dashboard.
	panel(Rect2(36,700,270,164))
	text(Vector2(54,725),"SHIELD INTEGRITY",11,DIM)
	text(Vector2(54,765),"%03d" % int(g.shield),32,C if g.shield > 30 else PINK)
	text(Vector2(136,762),"%",14,DIM)
	draw_rect(Rect2(54,784,232,7),Color("1a3047"))
	draw_rect(Rect2(54,784,232*g.shield/100,7),C if g.shield > 30 else PINK)
	text(Vector2(54,824),"HOMING MISSILES",11,DIM)
	text(Vector2(244,827),"%02d" % g.missiles,20,GOLD)
	text(Vector2(54,850),"RMB / E  TO LAUNCH",10,DIM)
	panel(Rect2(1134,700,270,164))
	_radar(Vector2(1269,780))
	text(Vector2(1150,721),"TACTICAL RADAR",10,DIM)
	text(Vector2(1305,850),"210 m",10,DIM)
	# Center console.
	panel(Rect2(460,790,520,74))
	text(Vector2(480,813),"PULSE TEMPERATURE",10,DIM)
	text(Vector2(845,813),"VENTING" if host.overheated else "ONLINE",10,PINK if host.overheated else C)
	draw_rect(Rect2(480,830,480,5),Color("193346"))
	draw_rect(Rect2(480,830,480*host.heat/100,5),PINK if host.overheated else GOLD)
	centered(Vector2(720,855),"WASD  MOVE    SHIFT  BOOST    LMB / SPACE  FIRE    ESC  PAUSE",10,DIM)
	if g.combo > 1 and g.combo_timer > 0:
		centered(Vector2(720,625),"CHAIN %02d    /    x%d" % [g.combo,mini(4,1+g.combo/3)],19,GOLD)
	if host.banner_time > 0:
		centered(Vector2(720,208),host.banner,21,C)
	if g.invulnerable > 0 and g.status == "playing":
		centered(Vector2(720,655),"SHIELD PHASING",11,C)
	if g.shield < 30:
		draw_rect(Rect2(0,0,1440,900),Color(1,0.1,0.2,0.035+0.025*sin(host.clock*7)))
	if host.paused: _overlay("SYSTEM PAUSED","ESC / P TO RESUME")
	if g.status == "over": _overlay("SIGNAL LOST","SCORE  %08d   /   ENTER TO REDEPLOY" % g.score)

func _radar(center: Vector2) -> void:
	for r in [25,50,69]: draw_arc(center,r,0,TAU,64,Color(DIM,0.4),1,true)
	line(center-Vector2(69,0),center+Vector2(69,0),Color(DIM,0.35))
	line(center-Vector2(0,69),center+Vector2(0,69),Color(DIM,0.35))
	var angle: float = host.clock*1.3
	line(center,center+Vector2(sin(angle),cos(angle))*69,Color(C,0.35))
	for enemy in host.enemies:
		var relative: Vector3 = (enemy.node.position-host.player).rotated(Vector3.UP,-host.heading)
		var p := Vector2(relative.x,relative.z)*0.32
		if p.length() > 68: p = p.normalized()*68
		draw_circle(center+p,3,PINK if enemy.kind != 1 else GOLD)
	for pickup in host.pickups:
		var relative: Vector3 = (pickup.node.position-host.player).rotated(Vector3.UP,-host.heading)
		var p := Vector2(relative.x,relative.z)*0.32
		if p.length() < 68: draw_circle(center+p,2,Color("6dffb5"))
	draw_colored_polygon(PackedVector2Array([center+Vector2(0,-6),center+Vector2(-4,4),center+Vector2(4,4)]),C)

func _title() -> void:
	draw_rect(Rect2(0,95,1440,805),Color(0.015,0.025,0.06,0.4))
	text(Vector2(120,259),"N O V A   D I V I S I O N    /    I N T E R C E P T O R   0 7",13,C)
	text(Vector2(112,363),"BACKLASH",104,WHITE)
	text(Vector2(120,408),"N E O N   F R O N T I E R",24,C)
	line(Vector2(120,442),Vector2(670,442),DIM)
	text(Vector2(120,482),"No backup. No extraction. Just one more sector.",20,WHITE)
	text(Vector2(120,516),"Hunt the swarm. Chain your kills. Keep moving.",17,DIM)
	panel(Rect2(120,563,445,64))
	text(Vector2(147,603),"ENTER / CLICK  —  DEPLOY",22,C)
	text(Vector2(120,677),"WASD",14,C)
	text(Vector2(230,677),"Hover / strafe",14,WHITE)
	text(Vector2(120,708),"MOUSE",14,C)
	text(Vector2(230,708),"Aim  •  left fire  •  right missile",14,WHITE)
	text(Vector2(120,739),"SHIFT",14,C)
	text(Vector2(230,739),"Boost  /  arrows to aim without mouse",14,WHITE)
	text(Vector2(120,790),"5 HULLS     /     EXTRA HULL EVERY 10,000 POINTS",12,GOLD)
	text(Vector2(120,839),"AN INDEPENDENT TRIBUTE  •  ORIGINAL PROCEDURAL ART & AUDIO",10,DIM)
	panel(Rect2(1040,310,300,300))
	text(Vector2(1062,343),"MISSION BRIEF / 001",12,C)
	text(Vector2(1062,392),"CLEAR THE PERIMETER",18,WHITE)
	text(Vector2(1062,431),"Drones are converging on",14,DIM)
	text(Vector2(1062,455),"the frontier relay. Eliminate",14,DIM)
	text(Vector2(1062,479),"every contact to advance.",14,DIM)
	text(Vector2(1062,531),"Green salvage restores shields",13,Color("6dffb5"))
	text(Vector2(1062,553),"and replenishes missiles.",13,Color("6dffb5"))
	text(Vector2(1062,589),"M  AUDIO     TAB  MOUSE CAPTURE",10,DIM)

func _overlay(title: String, subtitle: String) -> void:
	draw_rect(Rect2(0,95,1440,805),Color(0.015,0.025,0.06,0.85))
	centered(Vector2(720,419),title,52,WHITE)
	centered(Vector2(720,473),subtitle,17,C)
	centered(Vector2(720,522),"M  TOGGLE AUDIO  /  TAB  TOGGLE MOUSE CAPTURE",11,DIM)
