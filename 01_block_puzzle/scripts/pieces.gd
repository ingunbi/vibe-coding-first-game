class_name Pieces
extends RefCounted

# 각 블록은 색(color)과 함께 흑백 인쇄에서도 구분되는 무늬(pattern) 번호를 가진다.
# pattern: 0=이중 테두리, 1=대각선 빗금, 2=가운데 점, 3=가로줄, 4=십자
const DEFINITIONS := [
	{"id": 1, "name": "dot_1x1", "cells": [Vector2i(0, 0)], "color": Color(0.24, 0.56, 0.86), "pattern": 0},
	{"id": 2, "name": "bar_2h", "cells": [Vector2i(0, 0), Vector2i(1, 0)], "color": Color(0.20, 0.68, 0.55), "pattern": 1},
	{"id": 3, "name": "bar_2v", "cells": [Vector2i(0, 0), Vector2i(0, 1)], "color": Color(0.20, 0.68, 0.55), "pattern": 1},
	{"id": 4, "name": "bar_3h", "cells": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)], "color": Color(0.90, 0.58, 0.22), "pattern": 2},
	{"id": 5, "name": "bar_3v", "cells": [Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 2)], "color": Color(0.90, 0.58, 0.22), "pattern": 2},
	{"id": 6, "name": "sq_2x2", "cells": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)], "color": Color(0.82, 0.34, 0.36), "pattern": 3},
	{"id": 7, "name": "l_small", "cells": [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1)], "color": Color(0.56, 0.42, 0.82), "pattern": 4},
	{"id": 8, "name": "l_big", "cells": [Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 2), Vector2i(1, 2)], "color": Color(0.32, 0.45, 0.72), "pattern": 0},
	{"id": 9, "name": "t_shape", "cells": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(1, 1)], "color": Color(0.75, 0.48, 0.28), "pattern": 1},
	{"id": 10, "name": "bar_4h", "cells": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0)], "color": Color(0.36, 0.66, 0.36), "pattern": 3},
	{"id": 11, "name": "sq_3x3", "cells": [
		Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0),
		Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1),
		Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2),
	], "color": Color(0.45, 0.36, 0.56), "pattern": 4},
]

static func get_by_id(piece_id: int) -> Dictionary:
	for item in DEFINITIONS:
		if item["id"] == piece_id:
			return item
	return DEFINITIONS[0]

static func random_piece(rng: RandomNumberGenerator) -> Dictionary:
	var idx := rng.randi_range(0, DEFINITIONS.size() - 1)
	return DEFINITIONS[idx].duplicate(true)
