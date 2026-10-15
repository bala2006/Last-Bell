extends RefCounted
## Authoritative match rules: points, mistakes, eliminations, standings and the clock.

enum Phase { READY, PLAYING, PAUSED, FINISHED }

const MAX_PLAYERS := 50
const DURATION := 600.0
const START_POINTS := 15
const MAX_POINTS := 15 ## Points never exceed the starting total.
const CHECKPOINT_POINTS := 3
const PENALTY := 1

var phase := Phase.READY
var duration := DURATION ## 0 means untimed (training).
var elapsed := 0.0
var sudden_death := false
var scores: Array[int] = []
var mistakes: Array[int] = []
var checkpoints: Array[int] = []
var alive: Array[bool] = []
var eliminated_at: Array[float] = []
var elimination_order: Array[int] = []


func start(count: int, match_duration := DURATION) -> void:
	duration = maxf(0.0, match_duration)
	phase = Phase.PLAYING
	elapsed = 0.0
	sudden_death = false
	scores.clear()
	mistakes.clear()
	checkpoints.clear()
	alive.clear()
	eliminated_at.clear()
	elimination_order.clear()
	for id in clampi(count, 2, MAX_PLAYERS):
		scores.append(START_POINTS)
		mistakes.append(0)
		checkpoints.append(0)
		alive.append(true)
		eliminated_at.append(-1.0)


func tick(delta: float) -> void:
	if phase != Phase.PLAYING:
		return
	elapsed += maxf(0.0, delta)
	if duration > 0.0 and elapsed >= duration:
		sudden_death = true


func remaining() -> float:
	return INF if duration <= 0.0 else maxf(duration - elapsed, 0.0)


func pause() -> void:
	if phase == Phase.PLAYING:
		phase = Phase.PAUSED


func resume() -> void:
	if phase == Phase.PAUSED:
		phase = Phase.PLAYING


func is_alive(id: int) -> bool:
	return id >= 0 and id < alive.size() and alive[id]


func alive_count() -> int:
	return alive.count(true)


## True when a checkpoint would do nothing (already at the 15-point cap).
func is_full(id: int) -> bool:
	return id >= 0 and id < scores.size() and scores[id] >= MAX_POINTS


func collect_checkpoint(id: int, allow_full := false) -> bool:
	if phase != Phase.PLAYING or not is_alive(id) or sudden_death or (is_full(id) and not allow_full):
		return false
	scores[id] = mini(MAX_POINTS, scores[id] + CHECKPOINT_POINTS)
	checkpoints[id] += 1
	return true


## Returns true when this penalty eliminated the player.
func penalize(id: int) -> bool:
	if phase != Phase.PLAYING or not is_alive(id):
		return false
	mistakes[id] += 1
	scores[id] = maxi(0, scores[id] - PENALTY)
	if scores[id] == 0:
		eliminate(id)
		return true
	return false


func eliminate(id: int) -> void:
	if phase != Phase.PLAYING or not is_alive(id):
		return
	alive[id] = false
	eliminated_at[id] = elapsed
	elimination_order.append(id)
	if alive_count() <= 1:
		phase = Phase.FINISHED


## Survivors by score (fewer mistakes break ties), then eliminated players by survival time.
func standings() -> Array[int]:
	var survivors: Array[int] = []
	for id in scores.size():
		if alive[id]:
			survivors.append(id)
	survivors.sort_custom(func(a: int, b: int) -> bool:
		if scores[a] != scores[b]:
			return scores[a] > scores[b]
		if mistakes[a] != mistakes[b]:
			return mistakes[a] < mistakes[b]
		return a < b)
	for i in range(elimination_order.size() - 1, -1, -1):
		survivors.append(elimination_order[i])
	return survivors


func rank(id: int) -> int:
	return standings().find(id) + 1


func winners() -> Array[int]:
	var result: Array[int] = []
	if phase == Phase.FINISHED:
		for id in alive.size():
			if alive[id]:
				result.append(id)
	return result
