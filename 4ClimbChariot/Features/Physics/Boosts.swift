import Foundation

/// The physics of the tuning helpers: a device that works on the vehicle for a few seconds.
/// The game's `AbilityKind` maps onto these; the sim knows nothing about levels or charges.
enum Boost: String, CaseIterable {
    /// Rocket thrust along the nose and lift from the wings, then a short glide.
    case wings
    /// Sucker tyres: more grip, less drag in mud and water, the front pressed down on a climb.
    case gecko
    /// Hydraulic hop: a kick straight up off the ground.
    case hydro
    /// Gyroscope: in the air it turns the vehicle to the ground where it will land.
    case gyro
    /// Wheelie lock: full throttle on the rear, pitch held so it cannot loop out.
    case wheelie
}

/// How strong the helpers are. Shared by every vehicle: forces are given as accelerations or
/// shares of the vehicle's weight, so a quad hops as high as a pit bike.
struct BoostTuning {
    // MARK: Hydro hop

    /// Speed the hop adds along the ground's normal, m/s: about 3.3 m up.
    var hopSpeed = 8.0
    /// Seconds before the hydraulics can hop again.
    var hopCooldown = 3.0

    // MARK: Gecko

    var geckoDuration = 6.0
    /// Multiplies the tyre's grip on whatever surface it is on.
    var geckoGrip = 2.5
    /// Share of mud's extra rolling resistance and of mud and water's drag that is left.
    var geckoSoftGround = 0.5
    /// The front wheel is sucked onto the ground with this share of the vehicle's weight:
    /// it keeps the nose down on a steep climb.
    var geckoPress = 0.35
    /// Ground steeper than this (radians) starts to lose the extra grip, and has none of it at
    /// `geckoWall`: the tyres do not climb walls.
    var geckoSteep = 0.95
    var geckoWall = 1.2

    // MARK: Wings

    /// Seconds of thrust, then seconds of gliding on the wings alone.
    var wingsDuration = 2.0
    var wingsGlide = 1.0
    /// Thrust along the nose, m/s².
    var wingsThrust = 6.0
    /// Lift, m/s² per (m/s)² of forward speed, and its limit. A little over gravity at full
    /// speed: the vehicle climbs to the ceiling and holds there.
    var wingsLift = 0.045
    var wingsLiftMax = 11.0
    /// Sinking, the spread wings brake the fall, per second: a gentle glide down.
    var wingsSinkDrag = 1.2
    /// Thrust fades out towards this speed, m/s.
    var wingsTopSpeed = 16.0
    /// Height above the ground, m, where lift and the upward part of the thrust run out.
    var wingsCeiling = 5.0
    /// Natural frequency, rad/s, of the autopilot that levels the vehicle to the ground ahead
    /// while it comes down on the wings. Pedals override it.
    var wingsLevelRate = 3.0

    // MARK: Gyroscope

    var gyroDuration = 5.0
    /// Share of the pedals' turning power left to the rider while the gyroscope holds the vehicle.
    var gyroPedals = 0.5
    /// Slowest natural frequency, rad/s, the gyroscope levels with. The vehicle's own
    /// `airLevelStiffness` and `airLevelDamping` are used where they are stiffer: a heavy
    /// truck gets a gyroscope as quick as a bike's.
    var gyroRate = 3.5
    /// Damping ratio for the floor above.
    var gyroDampingRatio = 0.8
    /// Seconds ahead the landing is looked for; past that the ground `airLookahead` ahead is used.
    var gyroHorizon = 3.0

    // MARK: Wheelie lock

    var wheelieDuration = 5.0
    /// Target pitch above the ground slope, radians (nose up).
    var wheeliePitch = 0.55
    /// Hard ceiling below `crashPitch` so the lock never lets the rider loop out.
    var wheelieMaxPitch = 1.05
    /// Natural frequency, rad/s, of the pitch spring.
    var wheelieRate = 7.0
    var wheelieDampingRatio = 1.0

    static let standard = BoostTuning()

    init() {}
}

/// What the helpers are doing right now. Timers count down inside `BikeSim.step`, so a paused
/// race stops them and two runs of the same inputs agree exactly.
struct BoostState: Equatable {
    /// Seconds of rocket thrust left, and of gliding after it.
    var wingsThrust = 0.0
    var wingsGlide = 0.0
    /// What the wings were fitted with, for showing how much is left.
    var wingsTotal = 0.0
    var gecko = 0.0
    var geckoTotal = 0.0
    var gyro = 0.0
    var gyroTotal = 0.0
    /// How hard the gyroscope is turning the vehicle, −1...1, positive anticlockwise (nose up);
    /// zero on the ground. For drawing.
    internal(set) var gyroTurn = 0.0
    var wheelie = 0.0
    var wheelieTotal = 0.0
    /// Seconds before the hydraulics can hop again.
    var hopCooldown = 0.0
    /// The hop fires on the next step.
    var hopPending = false
    /// A helper lifted the vehicle into the air since it was last on the ground.
    var lifted = false
    /// Seconds after a hop during which the wheels may still be touching.
    var liftGrace = 0.0

    init() {}

    var wingsActive: Bool { wingsThrust > 0 || wingsGlide > 0 }
    var geckoActive: Bool { gecko > 0 }
    var gyroActive: Bool { gyro > 0 }
    var wheelieActive: Bool { wheelie > 0 }
    var anything: Bool { wingsActive || geckoActive || gyroActive || wheelieActive || hopCooldown > 0 || hopPending || lifted }

    /// Share of the helper's time left, 1 when just switched on, 0 when done. For the hop it
    /// is the cooldown still to run.
    func remaining(_ boost: Boost, tuning: BoostTuning = .standard) -> Double {
        switch boost {
        case .wings: return wingsTotal > 0 ? (wingsThrust + wingsGlide) / wingsTotal : 0
        case .gecko: return geckoTotal > 0 ? gecko / geckoTotal : 0
        case .hydro: return tuning.hopCooldown > 0 ? hopCooldown / tuning.hopCooldown : 0
        case .gyro: return gyroTotal > 0 ? gyro / gyroTotal : 0
        case .wheelie: return wheelieTotal > 0 ? wheelie / wheelieTotal : 0
        }
    }

    /// Seconds before the helper is done (or, for the hop, ready again).
    func secondsLeft(_ boost: Boost) -> Double {
        switch boost {
        case .wings: return wingsThrust + wingsGlide
        case .gecko: return gecko
        case .hydro: return hopCooldown
        case .gyro: return gyro
        case .wheelie: return wheelie
        }
    }

    func isActive(_ boost: Boost) -> Bool {
        switch boost {
        case .wings: return wingsActive
        case .gecko: return geckoActive
        case .hydro: return hopCooldown > 0
        case .gyro: return gyroActive
        case .wheelie: return wheelieActive
        }
    }
}

/// What the helpers add to one step: forces and torque on the chassis, and changes to the tyres.
struct BoostEffect {
    var fx = 0.0
    var fy = 0.0
    var torque = 0.0
    /// Gecko's share of its full effect, 0...1, per wheel (faded out on steep ground).
    var rearGecko = 0.0
    var frontGecko = 0.0
}

extension BikeSim {
    /// Switches a helper on. `durationScale` stretches how long it works (the ability's level).
    /// Returns false if it cannot work now: the hop needs a wheel on the ground and its
    /// cooldown run out, and a helper that is still working is not started again.
    @discardableResult
    func activate(_ boost: Boost, durationScale: Double = 1) -> Bool {
        guard !crashed else { return false }
        let scale = max(0.1, durationScale)
        switch boost {
        case .hydro:
            guard rearGrounded || frontGrounded, boosts.hopCooldown <= 0, !boosts.hopPending else { return false }
            boosts.hopPending = true
            boosts.hopCooldown = boostTuning.hopCooldown
            return true
        case .gecko:
            guard !boosts.geckoActive else { return false }
            boosts.gecko = boostTuning.geckoDuration * scale
            boosts.geckoTotal = boosts.gecko
            return true
        case .wings:
            guard !boosts.wingsActive else { return false }
            boosts.wingsThrust = boostTuning.wingsDuration * scale
            boosts.wingsGlide = boostTuning.wingsGlide
            boosts.wingsTotal = boosts.wingsThrust + boosts.wingsGlide
            return true
        case .gyro:
            guard !boosts.gyroActive else { return false }
            boosts.gyro = boostTuning.gyroDuration * scale
            boosts.gyroTotal = boosts.gyro
            return true
        case .wheelie:
            guard rearGrounded || frontGrounded, !boosts.wheelieActive else { return false }
            boosts.wheelie = boostTuning.wheelieDuration * scale
            boosts.wheelieTotal = boosts.wheelie
            return true
        }
    }

    /// Switches everything off, e.g. after the finish.
    func cutBoosts() {
        boosts.wingsThrust = 0
        boosts.wingsGlide = 0
        boosts.gecko = 0
        boosts.gyro = 0
        boosts.gyroTurn = 0
        boosts.wheelie = 0
        boosts.hopPending = false
    }

    /// Forces and tyre changes from whatever is switched on, for this step. Counts the timers down.
    func applyBoost(rear: WheelContact, front: WheelContact, below: Double, lean: Double, dt: Double) -> BoostEffect {
        var effect = BoostEffect()
        guard boosts.anything else { return effect }
        let c = config
        let t = boostTuning
        let weight = c.mass * 9.81
        let airborne = !rear.touching && !front.touching

        if boosts.hopPending {
            boosts.hopPending = false
            if !airborne {
                // Kick along the ground's normal under the wheels that are down.
                var n: Vec = (0, 0)
                for wheel in [rear, front] where wheel.touching {
                    n = (n.x + wheel.normal.x, n.y + wheel.normal.y)
                }
                let length = max(hypot(n.x, n.y), 1e-6)
                n = (n.x / length, n.y / length)
                let along = state.vx * n.x + state.vy * n.y
                let kick = max(along, 0) + t.hopSpeed - along
                effect.fx += c.mass * kick / dt * n.x
                effect.fy += c.mass * kick / dt * n.y
                boosts.lifted = true
                boosts.liftGrace = 0.25
            }
        }
        boosts.hopCooldown = max(0, boosts.hopCooldown - dt)

        if boosts.geckoActive {
            boosts.gecko = max(0, boosts.gecko - dt)
            func fade(_ normal: Vec) -> Double {
                1 - smoothstep(t.geckoSteep, t.geckoWall, acos(clamp(normal.y, -1, 1)))
            }
            effect.rearGecko = rear.touching ? fade(rear.normal) : 0
            effect.frontGecko = front.touching ? fade(front.normal) : 0
            if !airborne {
                // Suck the front wheel down onto the ground: holds the nose down on a climb.
                let normal: Vec = (-sin(below), cos(below))
                let press = t.geckoPress * weight * fade(normal)
                let hub = front.hub
                let force: Vec = (-normal.x * press, -normal.y * press)
                effect.fx += force.x
                effect.fy += force.y
                effect.torque += cross((hub.x - state.x, hub.y - state.y), force)
            }
        }

        if boosts.wingsActive {
            let thrusting = boosts.wingsThrust > 0
            if thrusting {
                boosts.wingsThrust = max(0, boosts.wingsThrust - dt)
            } else {
                boosts.wingsGlide = max(0, boosts.wingsGlide - dt)
            }
            let height = state.y - groundHeight(state.x)
            let room = 1 - smoothstep(t.wingsCeiling - 1.5, t.wingsCeiling, height)
            let nose: Vec = (cos(state.angle), sin(state.angle))
            if thrusting {
                let speed = hypot(state.vx, state.vy)
                let push = t.wingsThrust * c.mass * (1 - smoothstep(t.wingsTopSpeed - 4, t.wingsTopSpeed, speed))
                effect.fx += push * nose.x
                // Under the ceiling only: the rocket cannot carry it up into the sky.
                let up = push * nose.y
                effect.fy += up > 0 ? up * room : up
            }
            // The wings hold it up in proportion to forward speed squared, while level enough.
            let forward = max(0, state.vx)
            let lift = min(t.wingsLift * forward * forward, t.wingsLiftMax) * max(0, nose.x)
            // Gliding, the lift fades over the last half second.
            let glide = thrusting ? 1 : smoothstep(0, 0.5, boosts.wingsGlide)
            effect.fy += lift * glide * room * c.mass
            if state.vy < 0 {
                effect.fy -= t.wingsSinkDrag * state.vy * c.mass * (thrusting ? 1 : glide)
            }

            if airborne, !thrusting || state.vy < 0 {
                // Coming down: ease the nose to the ground ahead so the landing is not a lottery.
                // Either pedal takes over from it.
                let ahead = clamp(slope(at: state.x + state.vx * c.airLookahead), -0.6, 0.6)
                let k = t.wingsLevelRate
                let hands = 1 - min(1, abs(lean))
                effect.torque += hands * c.inertia * (k * k * wrap(ahead - state.angle) - 2 * k * state.omega)
            }
            boosts.lifted = boosts.lifted || airborne
        }

        if boosts.gyroActive {
            boosts.gyro = max(0, boosts.gyro - dt)
            boosts.gyroTurn = 0
            if airborne {
                let pull = gyroTorque(c: c, t: t)
                effect.torque += pull
                boosts.gyroTurn = clamp(pull / (max(c.airLevelStiffness, c.inertia * t.gyroRate * t.gyroRate) * 0.5), -1, 1)
            }
            if !boosts.gyroActive { boosts.gyroTurn = 0 }
        }

        if boosts.wheelieActive {
            if airborne {
                // Air is the gyroscope's job: the wheelie lock drops as soon as both wheels leave.
                boosts.wheelie = 0
            } else {
                boosts.wheelie = max(0, boosts.wheelie - dt)
                if rear.touching {
                    let pitch = wrap(state.angle - below)
                    let target = min(t.wheeliePitch, t.wheelieMaxPitch)
                    let rate = t.wheelieRate
                    let stiffness = c.inertia * rate * rate
                    let damping = 2 * t.wheelieDampingRatio * c.inertia * rate
                    var pull = stiffness * wrap(target - pitch) - damping * state.omega
                    // Extra push down if somehow past the soft ceiling toward a loop-out.
                    if pitch > t.wheelieMaxPitch {
                        pull -= stiffness * (pitch - t.wheelieMaxPitch) * 2
                    }
                    effect.torque += pull
                }
            }
        }

        // Back on the ground (after the hop's wheels have left it): the next jump is the rider's own.
        boosts.liftGrace = max(0, boosts.liftGrace - dt)
        if !airborne, boosts.liftGrace <= 0, !boosts.wingsActive {
            boosts.lifted = false
        }
        return effect
    }

    /// The gyroscope's pull on the chassis: a spring towards the slope where the vehicle will
    /// come down, and a damper on its spin.
    private func gyroTorque(c: BikeConfig, t: BoostTuning) -> Double {
        let target = clamp(landingSlope(), -c.airLevelLimit, c.airLevelLimit)
        let stiffness = max(c.airLevelStiffness, c.inertia * t.gyroRate * t.gyroRate)
        let damping = max(c.airLevelDamping, 2 * t.gyroDampingRatio * c.inertia * t.gyroRate)
        return stiffness * wrap(target - state.angle) - damping * state.omega
    }

    /// Slope of the ground, across the wheelbase, where the vehicle's flight meets it. The
    /// front wheel touches a little past that point, `airLookahead` seconds of travel at most.
    func landingSlope() -> Double {
        let c = config
        let clearance = c.cogHeight + max(c.rearRadius, c.frontRadius)
        let half = c.wheelbase * 0.5
        let probe = 1.0 / 30.0
        var landing = state.x + state.vx * c.airLookahead
        var time = probe
        while time <= boostTuning.gyroHorizon {
            let x = state.x + state.vx * time
            let y = state.y + state.vy * time - 4.905 * time * time
            if y - clearance <= groundHeight(x) {
                landing = x
                break
            }
            time += probe
        }
        let ahead = landing + state.vx * c.airLookahead * 0.5
        return atan2(groundHeight(ahead + half) - groundHeight(ahead - half), c.wheelbase)
    }

    /// The surface as the gecko tyres feel it: more grip, half the mud and water.
    func geckoSurface(_ surface: SurfaceGrip, share: Double) -> SurfaceGrip {
        guard share > 0 else { return surface }
        let t = boostTuning
        var s = surface
        s.grip *= 1 + (t.geckoGrip - 1) * share
        if s.rolling > 1 {
            s.rolling = 1 + (s.rolling - 1) * (1 - (1 - t.geckoSoftGround) * share)
        }
        s.drag *= 1 - (1 - t.geckoSoftGround) * share
        return s
    }
}
