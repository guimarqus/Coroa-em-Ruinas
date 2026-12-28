class_name ScoreCalculator
extends RefCounted
## Pontuação do MVP (GDD §14.2): função pura, testável sem cena.
## pontos = base + peças_restantes×80 − tempo_s×2 − perdidas×150
##          + bônus do puzzle durante + bônus entre fases (mín. 0).
## Base: vitória 1000; derrota = altura alcançada (%) × 4 (máx. 400).

const WIN_BASE: int = 1000
const LOSE_HEIGHT_MAX: int = 400
const POINTS_PER_PIECE_LEFT: int = 80
const POINTS_PER_SECOND: int = 2
const POINTS_PER_LOST_PIECE: int = 150


static func calculate(won: bool, height_ratio: float, pieces_left: int,
		elapsed_seconds: float, lost_pieces: int,
		puzzle_bonus: int, pending_bonus: int) -> Dictionary:
	var base: int = WIN_BASE if won else int(
		clampf(height_ratio, 0.0, 1.0) * float(LOSE_HEIGHT_MAX))
	var pieces_points: int = maxi(0, pieces_left) * POINTS_PER_PIECE_LEFT
	var time_penalty: int = int(maxf(0.0, elapsed_seconds)) * POINTS_PER_SECOND
	var lost_penalty: int = maxi(0, lost_pieces) * POINTS_PER_LOST_PIECE
	var total: int = maxi(0, base + pieces_points - time_penalty
		- lost_penalty + maxi(0, puzzle_bonus) + maxi(0, pending_bonus))
	return {
		"base": base,
		"pieces": pieces_points,
		"time_penalty": time_penalty,
		"lost_penalty": lost_penalty,
		"puzzle_bonus": maxi(0, puzzle_bonus),
		"pending_bonus": maxi(0, pending_bonus),
		"total": total,
	}


## 1★ por vencer; 2★/3★ pelos limiares da fase (StageDefinition).
static func stars_for(score: int, won: bool,
		star2_score: int, star3_score: int) -> int:
	if not won:
		return 0
	if score >= star3_score:
		return 3
	if score >= star2_score:
		return 2
	return 1
