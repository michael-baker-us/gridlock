extends RefCounted
## Local field coordinates. The same play scales to the full-size Bonus pitch
## and the small, raised Tour stadium without changing the player height.
var field := Transform3D.IDENTITY
var half_size := Vector2.ZERO
var yaw := 0.0
var cricket := false
var player_scale := 1.0

func stadium(site: Dictionary, oval: bool) -> void:
	cricket = oval
	yaw = site.yaw
	field = Transform3D(Basis(Vector3.UP,yaw),site.position+Vector3.UP*(1.21 if oval else 1.18))
	half_size = site.size*Vector2(0.18,0.21)
	player_scale = 0.89

func park(bounds: Rect2) -> void:
	var at := bounds.get_center()
	field.origin = Vector3(at.x,0.14,at.y)
	half_size = Vector2(1.87,2.96)

func _point(p: Vector2) -> Vector3:
	return field*Vector3(p.x*half_size.x,0,p.y*half_size.y)

func _player(life: MultiMeshInstance3D, p: Vector2, shirt: Color, stride: float) -> void:
	var at := _point(p)
	var step := 0.052*sin(stride)
	for foot in [-1,1]:
		var boot := Vector3(0.053*foot,0.065,step*foot).rotated(Vector3.UP,yaw)
		life.block(at+boot*player_scale,Vector3(0.075,0.13,0.085)*player_scale,Color("#243953"),yaw)
	life.block(at+Vector3.UP*(0.205+absf(step)*0.34)*player_scale,Vector3(0.235,0.20,0.165)*player_scale,shirt,yaw)
	life.block(at+Vector3.UP*(0.378+absf(step)*0.34)*player_scale,Vector3.ONE*0.15*player_scale,Color("#a86546"),yaw)

func _ball(life: MultiMeshInstance3D, p: Vector2, lift: float) -> void:
	var ground := _point(p)
	life.block(ground+Vector3.UP*0.012,Vector3(0.18,0.018,0.14)*player_scale,Color("#47744c"),yaw)
	life.block(ground+Vector3.UP*(0.084+lift),Vector3.ONE*0.166*player_scale,Color.WHITE,yaw)

func football(life: MultiMeshInstance3D, t: float) -> void:
	# Pass out of defence, cross, shoot, save. The keeper starts the return
	# attack. Interpolate over the same anchors used by the runners.
	var red := Color("#ec492e")
	var blue := Color("#2456bb")
	var phase := fposmod(t,18.0)
	var side := 1.0 if phase<9 else -1.0
	var sec := fposmod(phase,9.0)
	var push := smoothstep(0.6,4.4,sec)-smoothstep(6.3,8.7,sec)
	var left := Vector2(-0.54,-0.39+0.68*push)
	var right := Vector2(0.50,0.08+0.52*push)
	var goalie := Vector2(0.20*(smoothstep(4.6,5.3,sec)-smoothstep(6.0,7.4,sec)),0.89)
	var start := Vector2(0,-0.89)
	var attack := red if side>0 else blue
	var defend := blue if side>0 else red
	_player(life,start*side,attack,0)
	_player(life,goalie*side,defend,goalie.x*30)
	_player(life,left*side,attack,push*22)
	_player(life,right*side,attack,push*19)
	_player(life,Vector2(-0.50,-0.08+0.68*push)*side,defend,push*20)
	_player(life,Vector2(0.54-0.32*sin(PI*push),0.39-0.19*push)*side,defend,push*12)
	var a := smoothstep(0.6,1.65,sec)
	var b := smoothstep(2.5,3.65,sec)
	var c := smoothstep(4.6,5.35,sec)
	var ball := start.lerp(left,a).lerp(right,b).lerp(goalie,c)
	_ball(life,(ball+Vector2(0,0.15*(1-2*c)))*side,0.34*4*b*(1-b)+0.16*4*c*(1-c))

func delivery(life: MultiMeshInstance3D, t: float) -> void:
	# One bounce before the bat, a cut to the outfield and a return throw.
	var sec := fposmod(t,12)
	var run_up := smoothstep(0.5,2.0,sec)-smoothstep(6,9,sec)
	var chase := smoothstep(2.8,4.1,sec)-smoothstep(6,8.6,sec)
	var bowler := Vector2(0,-0.97+0.41*run_up)
	var batter := Vector2(0.11,0.68)
	var fielder := Vector2(-0.88+0.09*chase,-0.22+0.49*chase)
	var whites := Color("#fff4d8")
	_player(life,bowler,whites,run_up*18)
	_player(life,batter,Color("#e8b33a"),0)
	_player(life,Vector2(-0.17,-0.68),Color("#e8b33a"),0)
	_player(life,fielder,whites,chase*14)
	_player(life,Vector2(0.85,-0.1),whites,0)
	_player(life,Vector2(0,1.04),whites,0)
	var swing := smoothstep(2.48,2.84,sec)-smoothstep(3.2,3.9,sec)
	life.block(_point(batter)+Vector3(-0.16,0.14,0).rotated(Vector3.UP,yaw),Vector3(0.07,0.33,0.07),Color("#d1a578"),yaw,-1.1*swing)
	var bowl := smoothstep(2,2.8,sec)
	var hit := smoothstep(2.8,4.1,sec)
	var back := smoothstep(5,6,sec)
	var ball := bowler.lerp(Vector2(0,0.62),bowl).lerp(fielder,hit).lerp(bowler,back)
	var height := absf(0.30-0.42*bowl)*(1-hit)+0.7*hit*(1-hit)+1.36*back*(1-back)+0.3*back
	_ball(life,ball,height)
