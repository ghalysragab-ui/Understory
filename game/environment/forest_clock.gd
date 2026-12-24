extends RefCounted
## One source of time for sky, lamps, shadows and water. No scene or renderer required.
## Feed advance() real delta each frame. Do not pause the scene tree to hold a time.

const DAY_SECONDS := 1800.0
const TRANSITION_SECONDS := 3.0
const PRESETS := {1: 6.25, 2: 12.5, 3: 18.25, 4: 22.0}
# Decimal hours. The renderer supplies a lighting state for every key.
const KEYS := [0.0, 5.0, 6.25, 9.0, 12.5, 15.5, 17.75, 18.25, 19.0, 22.0]

var hour: float = PRESETS[3]
var cycling := false
var _elapsed := TRANSITION_SECONDS
var _start := 0.0
var _distance := 0.0


func select_preset(key: int) -> bool:
    if not PRESETS.has(key):
        return false
    cycling = false
    _start = hour
    # Follow the shorter arc, including across midnight.
    _distance = wrapf(float(PRESETS[key]) - hour + 12.0, 0.0, 24.0) - 12.0
    _elapsed = 0.0
    return true


func toggle_cycle() -> void:
    _elapsed = TRANSITION_SECONDS
    cycling = not cycling


func advance(delta: float) -> void:
    if delta <= 0.0:
        return
    if cycling:
        hour = wrapf(hour + delta * 24.0 / DAY_SECONDS, 0.0, 24.0)
    elif _elapsed < TRANSITION_SECONDS:
        _elapsed = minf(_elapsed + delta, TRANSITION_SECONDS)
        var blend := smoothstep(0.0, TRANSITION_SECONDS, _elapsed)
        hour = wrapf(_start + blend * _distance, 0.0, 24.0)


func lighting_interval() -> Dictionary:
    # Use this weight to blend light, sky and fog. Use lerp_angle for angles.
    for i in range(KEYS.size()):
        var start: float = KEYS[i]
        var end: float = KEYS[i + 1] if i + 1 < KEYS.size() else 24.0
        if hour < end:
            return {"from_hour": start, "to_hour": fmod(end, 24.0),
                    "weight": (hour - start) / (end - start)}
    return {}
