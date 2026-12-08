import Foundation

/// Applied pedal pressure, smoothed toward the rider's requested value from 0 to 1.
/// Pressing follows the pedal's rise curve. Reducing pressure eases off toward the new value.
struct PedalRamp {
    /// Seconds from released to fully on.
    let rise: Double
    /// Seconds from fully on to released.
    let fall: Double
    /// Pedal position along the press, 0...1 in and out, rising.
    let curve: (Double) -> Double

    private(set) var value = 0.0
    private var phase = 0.0
    private var rising = false

    /// The throttle rolls open: gently off idle, quicker through the middle, easing into the stop.
    /// A 0.1 s tap gives about a sixth, the whole twist takes 0.4 s. It snaps shut on a spring.
    static func throttle() -> PedalRamp {
        PedalRamp(rise: 0.4, fall: 0.15) { p in p * p * (3 - 2 * p) }
    }

    /// The brake bites at once and then squeezes harder: a quarter in 0.05 s, full in 0.35 s.
    static func brake() -> PedalRamp {
        PedalRamp(rise: 0.35, fall: 0.12) { p in 1 - (1 - p) * (1 - p) }
    }

    /// Moves toward `target` (1 held, 0 let go, or anything between) over `dt` seconds.
    mutating func update(toward target: Double, dt: Double) {
        if target > value + 0.0001 {
            if !rising {
                phase = position(of: value)
                rising = true
            }
            phase = min(1, phase + dt / rise)
            value = min(target, curve(phase))
        } else {
            rising = false
            value = max(target, value - dt / fall)
        }
    }

    /// Where along the press the pedal sits at `value`; the curve only rises, so halve to it.
    private func position(of value: Double) -> Double {
        var low = 0.0
        var high = 1.0
        for _ in 0 ..< 14 {
            let mid = (low + high) / 2
            if curve(mid) < value { low = mid } else { high = mid }
        }
        return high
    }

    init(
        rise: Double,
        fall: Double,
        curve: @escaping (Double) -> Double
    ) {
        self.rise = rise
        self.fall = fall
        self.curve = curve
    }
}
