class_name ArenaConstants
extends RefCounted

## Exact real-world conversion: 1 international foot = 0.3048 meters.
const FT_TO_M: float = 0.3048
const M_TO_FT: float = 1.0 / 0.3048

## Arena geometry (100 ft x 100 ft square, centered at 0,0)
const ARENA_SIZE_FT: float = 100.0
const ARENA_HALF_FT: float = 50.0
const ARENA_SIZE_M: float = ARENA_SIZE_FT * FT_TO_M
const ARENA_HALF_M: float = ARENA_HALF_FT * FT_TO_M

## Inscribed circle cutting off 1 ft before touching the ±50 ft square edges
const INNER_CIRCLE_RADIUS_FT: float = 49.0
const INNER_CIRCLE_RADIUS_M: float = INNER_CIRCLE_RADIUS_FT * FT_TO_M
const OUTER_CUTOUT_RADIUS_FT: float = 49.25
const OUTER_CUTOUT_RADIUS_M: float = OUTER_CUTOUT_RADIUS_FT * FT_TO_M

## Center coordinate pad: 5 ft x 5 ft circle (diameter = 5 ft, radius = 2.5 ft)
const CENTER_CIRCLE_DIAMETER_FT: float = 5.0
const CENTER_CIRCLE_RADIUS_FT: float = 2.5
const CENTER_CIRCLE_RADIUS_M: float = CENTER_CIRCLE_RADIUS_FT * FT_TO_M

## Speaker acoustics & placement (in the 4 corners of the 100 ft x 100 ft rotating square)
const SPEAKER_MAX_RANGE_FT: float = 100.0
const SPEAKER_MAX_RANGE_M: float = SPEAKER_MAX_RANGE_FT * FT_TO_M
const SPEAKER_CORNER_OFFSET_FT: float = 45.5
const SPEAKER_CORNER_OFFSET_M: float = SPEAKER_CORNER_OFFSET_FT * FT_TO_M

## Walkable margin inside the rotating 100 ft x 100 ft perimeter curb
const PLAYER_SQUARE_CLAMP_FT: float = 48.2
const PLAYER_SQUARE_CLAMP_M: float = PLAYER_SQUARE_CLAMP_FT * FT_TO_M

## Speaker accent colors (NW, NE, SE, SW)
const SPEAKER_COLORS: Array[Color] = [
	Color(0.18, 0.84, 0.98, 1.0), # Speaker 1 (NW) - Cyan
	Color(0.98, 0.65, 0.16, 1.0), # Speaker 2 (NE) - Amber
	Color(0.95, 0.32, 0.68, 1.0), # Speaker 3 (SE) - Magenta
	Color(0.24, 0.90, 0.56, 1.0), # Speaker 4 (SW) - Emerald
]

const SPEAKER_NAMES: Array[String] = [
	"Speaker 1 (NW)",
	"Speaker 2 (NE)",
	"Speaker 3 (SE)",
	"Speaker 4 (SW)",
]

const SPEAKER_SHORT_TAGS: Array[String] = [
	"SPK 1 · NW",
	"SPK 2 · NE",
	"SPK 3 · SE",
	"SPK 4 · SW",
]

const SPEAKER_CORNER_SIGNS: Array[Vector2] = [
	Vector2(-1.0, -1.0), # NW (-X, -Z)
	Vector2(1.0, -1.0),  # NE (+X, -Z)
	Vector2(1.0, 1.0),   # SE (+X, +Z)
	Vector2(-1.0, 1.0),  # SW (-X, +Z)
]

static func ft_to_m(feet: float) -> float:
	return feet * FT_TO_M

static func m_to_ft(meters: float) -> float:
	return meters * M_TO_FT

static func get_quadrant_label(pos_m: Vector3) -> String:
	var x_ft: float = pos_m.x * M_TO_FT
	var z_ft: float = pos_m.z * M_TO_FT
	if Vector2(x_ft, z_ft).length() <= CENTER_CIRCLE_RADIUS_FT:
		return "CENTER (0, 0)"
	if x_ft < 0.0 and z_ft < 0.0:
		return "Q1 · NW"
	if x_ft >= 0.0 and z_ft < 0.0:
		return "Q2 · NE"
	if x_ft >= 0.0 and z_ft >= 0.0:
		return "Q3 · SE"
	return "Q4 · SW"
