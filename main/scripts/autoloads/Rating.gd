extends Node

signal rating_changed(new_stars: float, new_rep: int)

var stars: float = 2.5
var reputation: int = 0
var reviews_count: int = 0
var restaurant_stage: int = 1

var daily_reviews: Array[Dictionary] = []


func add_review(score: float) -> void:
	if is_nan(score) or is_inf(score):
		score = 2.5
	score = clampf(score, 1.0, 5.0)
	reviews_count += 1
	stars = clampf(lerpf(stars, score, 0.15), 1.0, 5.0)
	reputation = maxi(0, reputation + int(round((score - 2.5) * 10.0)))
	rating_changed.emit(stars, reputation)


func submit_detailed_review(
	reviewer: String,
	quality: String,
	wait_ratio: float,
	saw_dirty: bool,
	price_fair: bool,
	staff_happy: float = 100.0
) -> float:
	if not (quality in ["perfect", "good", "undercooked"]):
		quality = "good"
	wait_ratio = clampf(wait_ratio, 0.0, 1.0)
	if is_nan(staff_happy) or is_inf(staff_happy):
		staff_happy = 100.0
	staff_happy = clampf(staff_happy, 0.0, 100.0)

	var score := 3.5
	match quality:
		"perfect":
			score += 1.2
		"good":
			score += 0.3
		"undercooked":
			score -= 1.4

	if wait_ratio > 0.65:
		score += 0.5
	elif wait_ratio < 0.25:
		score -= 1.0

	if saw_dirty:
		score -= 0.9
	if not price_fair:
		score -= 0.4
	if staff_happy < 45.0:
		score -= 0.3

	score = clampf(score, 1.0, 5.0)
	var line := _build_comment(quality, wait_ratio, saw_dirty, score)
	daily_reviews.append({
		"who": reviewer if not reviewer.is_empty() else "Customer",
		"stars": snappedf(score, 0.5),
		"text": line,
	})
	add_review(score)
	return score


func get_daily_review_lines(limit: int = 3) -> String:
	if daily_reviews.is_empty():
		return "no reviews today"
	var out: Array[String] = []
	var start := maxi(0, daily_reviews.size() - maxi(1, limit))
	for i in range(start, daily_reviews.size()):
		var review: Dictionary = daily_reviews[i]
		out.append("%s (%.1f*): \"%s\"" % [
			str(review.get("who", "Customer")),
			float(review.get("stars", 3.0)),
			str(review.get("text", "")),
		])
	return "\n".join(out)


func reset_daily_reviews() -> void:
	daily_reviews.clear()


func _build_comment(quality: String, wait_ratio: float, saw_dirty: bool, score: float) -> String:
	if quality == "undercooked":
		return "Food came out raw"
	if saw_dirty:
		return "Table wasnt wiped down"
	if wait_ratio < 0.25:
		return "long wait, almost left"
	if quality == "perfect" and score >= 4.5:
		return "best late night plate in town"
	if score >= 4.0:
		return "warm, quick, would come back"
	return "decent spot nothing fancy"
