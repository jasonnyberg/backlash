extends RefCounted
## Pure arcade state; independent of rendering and input.
var score: int = 0
var best: int = 0
var lives: int = 5
var shield: float = 100.0
var wave: int = 0
var kills: int = 0
var combo: int = 0
var combo_timer: float = 0.0
var invulnerable: float = 0.0
var missiles: int = 3
var status: String = "title"
var next_life: int = 10000

func start() -> void:
	score = 0
	lives = 5
	shield = 100.0
	wave = 0
	kills = 0
	combo = 0
	combo_timer = 0.0
	invulnerable = 2.0
	missiles = 3
	next_life = 10000
	status = "playing"

func advance_wave() -> int:
	wave += 1
	shield = minf(100.0, shield + 25.0)
	missiles = mini(6, missiles + 1)
	return 4 + wave * 2

func tick(delta: float) -> void:
	invulnerable = maxf(0.0, invulnerable - delta)
	combo_timer = maxf(0.0, combo_timer - delta)
	if combo_timer == 0.0:
		combo = 0

func award(base: int) -> int:
	combo += 1
	combo_timer = 3.5
	var earned: int = base * mini(4, 1 + combo / 3)
	score += earned
	kills += 1
	best = maxi(best, score)
	while score >= next_life:
		lives += 1
		next_life += 10000
	return earned

func damage(amount: float) -> bool:
	if status != "playing" or invulnerable > 0.0:
		return false
	shield = maxf(0.0, shield - amount)
	invulnerable = 0.45
	if shield <= 0.0:
		lives -= 1
		combo = 0
		shield = 100.0
		invulnerable = 3.0
		if lives <= 0:
			status = "over"
	return true

static func segment_hit(a: Vector3, b: Vector3, center: Vector3, radius: float) -> bool:
	var ab: Vector3 = b - a
	var t: float = clampf((center - a).dot(ab) / maxf(ab.length_squared(), 0.000001), 0.0, 1.0)
	return (a + ab * t).distance_squared_to(center) <= radius * radius
