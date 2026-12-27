extends Node

signal rating_changed(new_stars: float, new_rep: int)

var stars: float = 2.5
var reputation: int = 0
var reviews_count: int = 0
var restaurant_stage: int = 1
func add_review(score: float) -> void:
	score = clampf(score, 1, 5)
	reviews_count += 1
	stars = lerpf(stars, score, 0.15)
	reputation += int((score - 2.5) * 10)
	reputation = maxi(0, reputation)
	rating_changed.emit(stars, reputation)
