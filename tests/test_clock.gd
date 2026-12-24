extends SceneTree
const Clock = preload("../game/environment/forest_clock.gd")
var failures := 0

func check(ok: bool, label: String) -> void:
    if not ok:
        failures += 1
        push_error(label)

func _initialize() -> void:
    var clock = Clock.new()
    clock.advance(120.0)
    check(not clock.cycling and clock.hour == 18.25, "Hold sunset during the walk")
    check(not clock.select_preset(5), "Reject weather keys")
    clock.toggle_cycle()
    clock.advance(56.25)
    check(is_equal_approx(clock.hour, 19.0), "Blue hour")
    clock.advance(5 * 75.0)
    check(is_zero_approx(clock.hour), "Wrap at midnight")
    clock.advance(1800.0)
    check(is_zero_approx(clock.hour), "30 minute day")
    for key in [1, 2, 3, 4]:
        clock.select_preset(key)
        clock.advance(3.0)
        clock.advance(12)
        check(clock.hour == Clock.PRESETS[key] and not clock.cycling, "Hold preset %d" % key)
    clock.select_preset(1)
    clock.advance(1.5)
    check(is_equal_approx(clock.hour, 2.125), "Night to dawn across midnight")
    clock.select_preset(3)
    check(is_equal_approx(clock.hour, 2.125), "Interrupt without a jump")
    clock.advance(3.0)
    clock.toggle_cycle()
    for i in range(1440):
        var pair: Dictionary = clock.lighting_interval()
        check(pair.weight >= 0.0 and pair.weight < 1.0, "Interpolation weight")
        var end: float = 24.0 if pair.to_hour == 0.0 else pair.to_hour
        check(is_equal_approx(lerpf(pair.from_hour, end, pair.weight), clock.hour), "Lighting time")
        clock.advance(1.25)
    check(is_equal_approx(clock.hour, 18.25), "Full-day return")
    if failures == 0:
        print("PASS sunset hold, presets, interrupts, midnight and 1440 lighting samples")
    quit(0 if failures == 0 else 1)
