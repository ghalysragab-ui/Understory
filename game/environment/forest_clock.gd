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

# Calendar counters advance only with the existing day cycle. A lighting
# preset can cross midnight visually without skipping a date.
const MONTH_LENGTHS := [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
const MONTH_NAMES := ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
# Elapsed calendar time from cycling alone, excluding lighting presets and date edits.
var elapsed_days := 0.0
var day := 0
var year := 1
var month := 1
var day_of_month := 1
var month_fraction: float:
    get:
        return (day_of_month - 1 + hour / 24.0) / days_in_month()

var _elapsed := TRANSITION_SECONDS
var _start := 0.0
var _distance := 0.0


func set_hour(h: float) -> void:
    # Both slider endpoints denote midnight on the selected date.
    cycling = false
    _elapsed = TRANSITION_SECONDS
    hour = fmod(clampf(h, 0.0, 24.0), 24.0)


func set_month(m: int) -> void:
    # Move between month starts using the actual lengths for this year.
    var target := clampi(m, 1, 12)
    day -= day_of_month - 1
    while month > target:
        month -= 1
        day -= days_in_month()
    while month < target:
        day += days_in_month()
        month += 1
    day_of_month = mini(day_of_month, days_in_month())
    day += day_of_month - 1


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
        elapsed_days += delta / DAY_SECONDS
        var total := hour + delta * 24.0 / DAY_SECONDS
        var crossed := floori((total + 1.0e-9) / 24.0)
        if crossed > 0:
            _add_days(crossed)
        hour = maxf(0.0, total - 24.0 * crossed)
    elif _elapsed < TRANSITION_SECONDS:
        _elapsed = minf(_elapsed + delta, TRANSITION_SECONDS)
        var blend := smoothstep(0.0, TRANSITION_SECONDS, _elapsed)
        hour = wrapf(_start + blend * _distance, 0.0, 24.0)


func days_in_month() -> int:
    if month == 2 and year % 4 == 0 and (year % 100 != 0 or year % 400 == 0):
        return 29
    return MONTH_LENGTHS[month - 1]


func _add_days(count: int) -> void:
    day += count
    day_of_month += count
    while day_of_month > days_in_month():
        day_of_month -= days_in_month()
        month += 1
        if month > 12:
            year += 1
            month = 1


func next_month() -> void:
    _add_days(days_in_month() - day_of_month + 1)


func date_text() -> String:
    return "%d %s  ·  Year %d" % [day_of_month, MONTH_NAMES[month - 1], year]


func lighting_interval() -> Dictionary:
    # Use this weight to blend light, sky and fog. Use lerp_angle for angles.
    for i in range(KEYS.size()):
        var start: float = KEYS[i]
        var end: float = KEYS[i + 1] if i + 1 < KEYS.size() else 24.0
        if hour < end:
            return {"from_hour": start, "to_hour": fmod(end, 24.0),
                    "weight": (hour - start) / (end - start)}
    return {}
