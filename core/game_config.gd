class_name GameConfig
extends RefCounted
## Paramètres d'équilibrage du jeu, regroupés ici (pas de valeurs magiques ailleurs).
## Jeu d'exemple du modèle : toucher la cible avant qu'elle disparaisse.

const STARTING_LIVES: int = 3
## Vies rendues par la pub récompensée « Continuer » (une fois par partie).
const REVIVE_LIVES: int = 1
## Taille de la zone de jeu en cases (la cible apparaît sur une case au hasard).
const GRID_COLUMNS: int = 4
const GRID_ROWS: int = 6
## Temps laissé pour toucher la cible, qui raccourcit à chaque point marqué.
const TARGET_SECONDS_START: float = 1.6
const TARGET_SECONDS_MIN: float = 0.5
const TARGET_SECONDS_STEP: float = 0.04
const POINTS_PER_HIT: int = 10


## Temps laissé pour la cible suivante après `hits` points marqués.
static func target_seconds(hits: int) -> float:
	return maxf(TARGET_SECONDS_MIN, TARGET_SECONDS_START - TARGET_SECONDS_STEP * hits)
