extends RefCounted

const CENTER := Vector2(0.5, 0.5)
const PENALTY_GRACE := 2.2
const CHECKPOINT_LIFETIME := 32.0
const CHECKPOINT_REACH := 1.05
const PICKUP_LOCK := 1.0
const PRIZE_STAKE := 100 ## Match-funded winner bonus per unique elimination.
const OPENING_SECONDS := 60.0
const OPENING_BELLS := 15
const TAG_REPEAT_SECONDS := 10.0
const TAG_RETURN_GRACE := 3.5


static func bell_interval(elapsed: float) -> float:
	return 26.0 if elapsed < 120.0 else (22.0 if elapsed < 420.0 else 18.0)


## Length of one tag round: IT players still holding IT at zero are eliminated.
static func tag_timeout(elapsed: float) -> float:
	return 32.0 if elapsed < 120.0 else (26.0 if elapsed < 420.0 else (20.0 if elapsed < 600.0 else 15.0))


static func checkpoint_count(alive: int) -> int:
	return clampi(ceili(alive * 0.09), 2, 10)


static func checkpoint_delay(elapsed: float) -> float:
	return 12.0 if elapsed < 420.0 else 18.0


static func radius(elapsed: float) -> float:
	if elapsed <= 120.0:
		return 112.0
	if elapsed <= 600.0:
		return lerpf(112.0, 18.0, (elapsed - 120.0) / 480.0)
	return lerpf(18.0, 0.1, clampf((elapsed - 600.0) / 120.0, 0.0, 1.0))


static func outside_grace(sudden_death: bool) -> float:
	return 2.0 if sudden_death else 4.0


static func stage(elapsed: float) -> String:
	if elapsed >= 600.0:
		return "SUDDEN DEATH"
	if elapsed >= 420.0:
		return "FINAL RECESS"
	if elapsed >= 120.0:
		return "RING CLOSING"
	return "EXPLORE & COLLECT"
