extends SceneTree

const State = preload("res://scripts/game_state.gd")
var checks: int = 0
var failures: int = 0

func check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: ",label)

func _initialize() -> void:
	var g = State.new()
	g.best = 9000
	g.start()
	check(g.lives == 5 and g.shield == 100,"five hulls, full shields")
	check(g.best == 9000,"restart preserves best")
	check(g.status == "playing" and g.score == 0,"new game resets score and phase")
	check(not g.damage(500),"spawn protection blocks damage")
	g.tick(3)
	check(g.damage(22) and g.shield == 78,"normal damage")
	check(not g.damage(22),"hit grace period")
	g.tick(1)
	check(g.damage(100) and g.lives == 4 and g.shield == 100,"hull loss restores shield")
	check(g.invulnerable == 3,"respawn protection")
	check(g.advance_wave() == 6 and g.wave == 1,"first wave count")
	check(g.advance_wave() == 8 and g.wave == 2,"wave escalation")
	g.missiles = 6
	g.advance_wave()
	check(g.missiles == 6,"missile cap")
	g.shield = 50
	g.advance_wave()
	check(g.shield == 75,"wave clear repairs shield")
	g.combo = 0
	check(g.award(150) == 150,"first kill base score")
	g.award(150)
	check(g.award(150) == 300,"third kill doubles combo")
	for i in range(20): g.award(150)
	check(g.award(150) == 600,"combo caps at four times")
	g.tick(4)
	check(g.combo == 0 and g.award(150) == 150,"combo expires")
	g.score = 9990
	g.next_life = 10000
	var before: int = g.lives
	g.award(150)
	check(g.lives == before+1 and g.next_life == 20000,"extra hull at ten thousand")
	g.score = 29990
	g.award(150)
	check(g.lives == before+3 and g.next_life == 40000,"multiple thresholds handled")
	check(g.best == g.score,"personal best tracks score")
	g.lives = 1
	g.tick(5)
	g.damage(100)
	check(g.status == "over" and g.lives == 0,"game over at zero hulls")
	check(not g.damage(100),"no damage after game over")
	check(State.segment_hit(Vector3.ZERO,Vector3(100,0,0),Vector3(50,0,0),1),"swept hits prevent tunneling")
	check(not State.segment_hit(Vector3.ZERO,Vector3(100,0,0),Vector3(50,3,0),1),"swept miss")
	check(not State.segment_hit(Vector3.ZERO,Vector3(1,0,0),Vector3(10,0,0),1),"segment not infinite ray")
	check(State.segment_hit(Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,1),"zero length overlap")
	print("STATE_TESTS checks=",checks," failures=",failures)
	call_deferred("_integration")

func _integration() -> void:
	var main = load("res://scripts/main.gd").new()
	root.add_child(main)
	await process_frame
	main._start()
	check(main.game.status == "playing","scene deploy")
	main._next_wave()
	check(main.enemies.size() == 6,"scene spawns full first wave")
	main.enemies[0].node.position = Vector3(0,2.3,0)
	main.enemies[0].hp = 1
	main._spawn_shot(Vector3(0,2.3,10),Vector3(0,0,-200),false,false)
	main._update_shots(0.1)
	check(main.enemies.size() == 5 and main.game.score > 0,"actual shot kills enemy and awards score")
	main.game.invulnerable = 0
	main._spawn_shot(main.player+Vector3(0,0,-10),Vector3(0,0,200),true,false)
	main._update_shots(0.1)
	check(main.game.shield < 100,"enemy shot damages player")
	main.game.invulnerable = 0
	main.game.lives = 1
	main.game.damage(100)
	check(main.game.status == "over","integrated game over")
	main._start()
	check(main.enemies.is_empty() and main.shots.is_empty() and main.game.lives == 5,"restart clears entities and resets hulls")
	check(main.velocity == Vector3.ZERO and main.heat == 0,"restart resets movement and temperature")
	main._next_wave()
	while not main.enemies.is_empty(): main._destroy_enemy(0)
	check(main.enemies.is_empty() and main.game.kills == 6,"full sector clear")
	main._next_wave()
	check(main.game.wave == 2 and main.enemies.size() == 8,"second sector spawns")
	var obstacle: Dictionary = main.obstacles[0]
	var resolved: Vector3 = main._resolve_obstacles(obstacle.pos + Vector3(0,2,0))
	check(Vector2(resolved.x-obstacle.pos.x,resolved.z-obstacle.pos.z).length() >= 4.49,"solid obstacle pushes hovercraft outside")
	var old_shots: int = main.shots.size()
	main._spawn_shot(obstacle.pos+Vector3(0,1,10),Vector3(0,0,-100),false,false)
	main._update_shots(0.2)
	check(main.shots.size() <= old_shots,"structures stop projectiles")
	main._start()
	main._spawn_enemy(Vector3(0,2.3,0),1)
	main._spawn_shot(Vector3(0,2.3,10),Vector3(0,0,-100),false,true)
	main._update_shots(0.1)
	check(main.enemies.is_empty() and main.game.score == 250,"homing missile destroys heavy target")
	var salvage := Node3D.new()
	main.add_child(salvage)
	salvage.position = main.player
	main.pickups.append({"node":salvage,"ttl":10.0})
	main.game.shield = 40
	main.game.missiles = 0
	main._update_pickups(0.01)
	check(main.game.shield == 70 and main.game.missiles == 1 and main.pickups.is_empty(),"salvage restores shield and missile")
	main.heat = 95
	main.overheated = true
	main._update_player(3.0)
	check(not main.overheated and main.heat < 30,"overheated cannons cool and unlock")
	main.paused = true
	var saved_shield: float = main.game.shield
	var saved_clock: float = main.clock
	main._process(0.1)
	check(main.game.shield == saved_shield and main.clock == saved_clock,"pause freezes simulation clock")
	main._stop_audio()
	await create_timer(0.15).timeout
	main.queue_free()
	await process_frame
	print("ALL_TESTS checks=",checks," failures=",failures)
	quit(1 if failures else 0)
