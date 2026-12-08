import Foundation

/// Pure dirt-bike integration. No SpriteKit. Call with a fixed dt (1/120).
///
/// The chassis is one rigid body. Each wheel rides a massless slider along the chassis' up
/// axis, and the spring + damper load on that slider is the tire's normal force. Load
/// transfer, wheelies, stoppies, take-offs and landings all fall out of that one force balance.
final class BikeSim {
    typealias Vec = (x: Double, y: Double)

    let config: BikeConfig
    var state: BikeState
    /// Ground height in metres at world x (metres).
    var groundHeight: (Double) -> Double
    var hasGround: (Double) -> Bool = { _ in true }
    /// How the ground at world x (metres) grips and drags; plain dirt unless set.
    var surface: (Double) -> SurfaceGrip = { _ in .dirt }

    private(set) var rearGrounded = false
    private(set) var frontGrounded = false
    /// Chassis angle above the ground the bike is standing on. Positive is a wheelie.
    private(set) var groundPitch = 0.0
    /// The rider's helmet hit the dirt. The sim stops; the race is over.
    private(set) var crashed = false
    private(set) var centerGrounded = false
    var isAirborne: Bool { !rearGrounded && !frontGrounded && !centerGrounded }
    /// The tuning helpers switched on with `activate`, and how strong they are.
    internal(set) var boosts = BoostState()
    var boostTuning = BoostTuning.standard

    init(config: BikeConfig = .motocross, state: BikeState, groundHeight: @escaping (Double) -> Double) {
        self.config = config
        self.state = state
        self.groundHeight = groundHeight
    }

    /// Everything a step reads from the sim besides its input: restoring it and feeding the same
    /// inputs rides exactly the same way again.
    struct Snapshot: Equatable {
        let state: BikeState
        let boosts: BoostState
        let rearGrounded: Bool
        let frontGrounded: Bool
        let centerGrounded: Bool
        let groundPitch: Double
    }

    func snapshot() -> Snapshot {
        Snapshot(state: state, boosts: boosts, rearGrounded: rearGrounded, frontGrounded: frontGrounded, centerGrounded: centerGrounded, groundPitch: groundPitch)
    }

    /// Puts the vehicle back as it was when `snapshot` was taken, crash or not (the rewind).
    func restore(_ snapshot: Snapshot) {
        state = snapshot.state
        boosts = snapshot.boosts
        rearGrounded = snapshot.rearGrounded
        frontGrounded = snapshot.frontGrounded
        centerGrounded = snapshot.centerGrounded
        groundPitch = snapshot.groundPitch
        crashed = false
    }

    func step(input: BikeInput, dt: Double) {
        guard !crashed else { return }
        let c = config
        let dt = clamp(dt, 1.0 / 240.0, 1.0 / 60.0)
        let weight = c.mass * c.gravity

        let rear = solveWheel(rear: true, dt: dt)
        let front = solveWheel(rear: false, dt: dt)
        var rearLoad = normalLoad(rear, rear: true)
        var frontLoad = normalLoad(front, rear: false)
        let centerHub = world((0, -c.cogHeight))
        var centerForce: Vec = (0, 0)
        centerGrounded = false
        if c.centerAxle {
            let hit = contact(at: centerHub, radius: c.rearRadius)
            let compression = max(0, c.rearSag + hit.pen)
            centerGrounded = compression > 0
            let load = min(weight * 0.65, compression * c.rearSpring * 0.75)
            rearLoad.force *= 1 - load / weight
            frontLoad.force *= 1 - load / weight
            centerForce = (hit.normal.x * load, hit.normal.y * load)
        }
        state.rearTravel = rear.travel
        state.frontTravel = front.travel
        state.rearTravelVel = rearLoad.rate
        state.frontTravelVel = frontLoad.rate
        rearGrounded = rear.touching
        frontGrounded = front.touching

        let forward: Vec = (cos(state.angle), sin(state.angle))
        let along = state.vx * forward.x + state.vy * forward.y
        let half = c.wheelbase * 0.5
        // Pitch is measured against the ground the bike is standing on: the line under both
        // wheels, or the patch under the one wheel that is still down.
        var span: (from: Double, to: Double) = (rear.hub.x, front.hub.x)
        if rearGrounded != frontGrounded {
            let x = rearGrounded ? rear.hub.x : front.hub.x
            span = (x - half * 0.7, x + half * 0.7)
        } else if span.to - span.from < half {
            span = (state.x - half, state.x + half)
        }
        let below: Double
        if hasGround(span.from), hasGround(span.to) {
            below = atan2(groundHeight(span.to) - groundHeight(span.from), span.to - span.from)
        } else {
            // Measure the solid surface near a wheel when the span reaches a gap.
            let reference = rearGrounded ? rear.hub.x : front.hub.x
            let sample = 0.06
            let left = hasGround(reference - sample) ? reference - sample : reference
            let right = hasGround(reference + sample) ? reference + sample : reference
            below = hasGround(reference) && right > left ? atan2(groundHeight(right) - groundHeight(left), right - left) : 0
        }
        let pitch = wrap(state.angle - below)
        groundPitch = pitch
        let boost = applyBoost(rear: rear, front: front, below: below, lean: input.riderLean, dt: dt)

        // Throttle is all the player's: too much of it at low speed loops the bike out.
        // The rider only eases the front brake once the rear wheel comes up.
        // Wheelie lock takes the throttle: full gas while the rear is down.
        let throttle = boosts.wheelieActive && rearGrounded ? 1.0 : input.throttle
        var brakeFront = input.brakeFront
        var brakeRear = input.brakeRear
        if frontGrounded, !rearGrounded {
            brakeFront *= 1 - smoothstep(c.stoppieSoft, c.stoppieHard, -(pitch + state.omega * 0.12))
        }
        if rearGrounded, !frontGrounded {
            // Front wheel in the air: the whole pedal goes to the rear brake to pull it back down.
            brakeRear = min(1, brakeRear + brakeFront)
        }
        if boosts.wheelieActive {
            // Pedals cannot dump the nose while the lock is holding the wheelie.
            brakeFront = 0
            brakeRear = 0
        }

        let braking = input.brakeFront + input.brakeRear > 0.05
        if throttle > 0.05 || !braking {
            state.reversing = false
        } else if abs(along) < 0.3, !isAirborne {
            state.reversing = true
        }

        updateGear(along: along, dt: dt)
        let axleRPM = abs(state.rearOmega) * 30 / .pi
        let ratio: Double
        let clutchRPM: Double
        let rpmCut: Double
        switch c.transmission {
        case .gearbox:
            ratio = c.driveRatio(gear: state.gear)
            clutchRPM = c.idleRPM + throttle * (c.launchRPM - c.idleRPM)
            rpmCut = c.redline
        case .cvt:
            // The belt slides between its limits to hold the engine at the rpm the throttle asks for;
            // until the wheels are fast enough the centrifugal clutch slips at that rpm.
            let target = c.idleRPM + throttle * (c.cvtShiftRPM - c.idleRPM)
            // Clear of the ground, a pinned throttle lets the belt hold a shorter ratio.
            // Blend in over the first part of the jump so small bumps don't change the shift.
            let clearance = isAirborne ? min(rear.gap, front.gap) : 0
            let freeRev = smoothstep(0.30, 0.60, clearance) * smoothstep(0.8, 1, throttle)
            let beltTarget = target + freeRev * (c.redline - target)
            ratio = clamp(beltTarget / max(axleRPM, 1), c.tallestRatio, c.lowestRatio)
            clutchRPM = max(target, throttle > 0.05 ? c.launchRPM : c.idleRPM)
            rpmCut = freeRev > 0 ? c.redline - 0.01 : c.redline
        }
        let wheelRPM = axleRPM * ratio
        let operatingRPM = clamp(max(wheelRPM, clutchRPM), c.idleRPM, c.redline)

        var drive = 0.0
        // In the air the brake only drags the wheels down gently: snatching them to a stop would
        // throw their spin into the frame in one jolt. The pedal still leans the rider forward.
        let airBrake = isAirborne ? 0.12 : 1.0
        var rearBrake = brakeRear * c.brakeRearMax * airBrake
        var frontBrake = brakeFront * c.brakeFrontMax * airBrake
        if state.reversing {
            let room = max(0, 1 - max(0, -along) / c.reverseSpeedMax)
            drive = -c.reverseTorque * c.torqueMax * ratio * room
            state.rpm = c.idleRPM + (c.launchRPM - c.idleRPM) * 0.5
            rearBrake = 0
            frontBrake = 0
        } else if wheelRPM < rpmCut {
            drive = throttle * c.torqueCurve(operatingRPM) * c.torqueMax * ratio
        }
        if !state.reversing {
            // Engine braking fades in as the throttle closes, instead of cutting in all at once.
            let closed = 1 - smoothstep(0, 0.25, throttle)
            let revs = clamp((wheelRPM - c.idleRPM) / (c.redline - c.idleRPM), 0, 1)
            rearBrake += c.engineBrake * c.torqueMax * revs * ratio * closed
        }
        if input.throttle < 0.05, !braking, !isAirborne, abs(along) < c.parkSpeed {
            // Stopped with no input: the rider holds the bike on the brakes.
            rearBrake += c.parkBrake
            frontBrake += c.parkBrake
        }

        var fx = boost.fx + centerForce.x
        var fy = -weight + boost.fy + centerForce.y
        var torque = boost.torque + cross((centerHub.x - state.x, centerHub.y - state.y), centerForce)

        // Parked, each grounded tire cancels its share of any creep.
        let share = rearGrounded && frontGrounded ? 0.5 : 1.0
        let rearGround = geckoSurface(surface(rear.hub.x), share: boost.rearGecko)
        let frontGround = geckoSurface(surface(front.hub.x), share: boost.frontGecko)
        let rearTire = spinWheel(
            omega: state.rearOmega, drive: drive * (1 - c.frontDriveShare), brake: rearBrake,
            radius: c.rearRadius, load: rearLoad.force, contact: rear, ground: rearGround, share: share, dt: dt
        )
        let frontTire = spinWheel(
            omega: state.frontOmega, drive: drive * c.frontDriveShare, brake: frontBrake,
            radius: c.frontRadius, load: frontLoad.force, contact: front, ground: frontGround, share: share, dt: dt
        )
        state.rearOmega = rearTire.omega
        state.frontOmega = frontTire.omega
        if !state.reversing {
            let nextWheelRPM = abs(state.rearOmega) * 30 / .pi * ratio
            let targetRPM = clamp(max(nextWheelRPM, clutchRPM), c.idleRPM, c.redline)
            // The crank follows wheel speed with inertia. A loaded uphill takes longer to rev.
            let climbLoad = isAirborne ? 0 : smoothstep(0.05, 0.65, below)
            let response = isAirborne ? 0.012 : 0.045 + 0.14 * climbLoad
            state.rpm = clamp(
                targetRPM + (state.rpm - targetRPM) * exp(-dt / response), c.idleRPM, c.redline
            )
        }
        for (wheel, load, tire, ground) in [
            (rear, rearLoad.force, rearTire, rearGround), (front, frontLoad.force, frontTire, frontGround)
        ] {
            guard wheel.touching else { continue }
            let tangent: Vec = (wheel.normal.y, -wheel.normal.x)
            // Grass and water hold the wheel back harder the faster it goes through.
            let drag = -ground.drag * load / 9.81 * dot(pointVelocity(wheel.hub), tangent)
            let force: Vec = (
                wheel.normal.x * load + tangent.x * (tire.force + drag),
                wheel.normal.y * load + tangent.y * (tire.force + drag)
            )
            let arm: Vec = (wheel.hub.x - state.x, wheel.hub.y - state.y)
            fx += force.x
            fy += force.y
            torque += cross(arm, force)
        }
        // The frame carries the reaction to whatever the engine and brakes do to the wheels.
        torque += rearTire.axle + frontTire.axle

        let speed = hypot(state.vx, state.vy)
        fx -= c.airDrag * speed * state.vx
        fy -= c.airDrag * speed * state.vy

        let lean = clamp(input.riderLean, -1, 1)
        if isAirborne {
            // Only the pedals turn it: brake drops the nose, gas raises it, all the way round.
            // Hands off, it keeps whatever spin it left the ground with.
            // They take hold as soon as both tires are off the dirt; skimming nose or tail first,
            // the end that is up in the air is what counts.
            let clear = smoothstep(0, 0.08, max(rear.gap, front.gap))
            // Leaning forward over the bars turns it more slowly than sitting back on the gas.
            let rate = lean > 0 ? c.airSpinRate * 0.7 : c.airSpinRate
            // The gyroscope holds the vehicle: the pedals turn it with half the strength.
            let hold = boosts.gyroActive ? boostTuning.gyroPedals : 1
            torque += hold * clear * abs(lean) * c.airLevelDamping * (-lean * rate - state.omega)
            // Skimming the dirt in a low hop, the rider still shifts their weight against the pitch.
            torque -= (1 - clear) * clamp(c.riderBalance * pitch, -c.riderBalanceMax, c.riderBalanceMax)
        } else {
            // The rider shifts their weight against the pitch, and forward on a climb.
            // It slows a wheelie; it cannot stop one.
            let shift = pitch + max(0, below) * c.climbLean
            torque -= clamp(c.riderBalance * shift, -c.riderBalanceMax, c.riderBalanceMax)
            // Brake on the ground also throws that weight forward over the bars.
            torque -= max(0, lean) * c.groundLeanTorque
        }

        state.vx += fx / c.mass * dt
        state.vy += fy / c.mass * dt
        state.omega = clamp(state.omega + torque / c.inertia * dt, -12, 12)
        state.x += state.vx * dt
        state.y += state.vy * dt
        state.angle = wrap(state.angle + state.omega * dt)

        resolveHardContacts()

        // Helmet in the dirt, or the bike on the ground past the point of no return.
        let head = world((c.headForward, c.headHeight))
        let down = !isAirborne || state.y - groundHeight(state.x) < c.cogHeight
        // Wheelie lock: hard ceiling on nose-up pitch so full gas cannot loop out.
        var heldPitch = wrap(state.angle - below)
        let lockedWheelie = boosts.wheelieActive && rearGrounded
        if lockedWheelie {
            let maxPitch = boostTuning.wheelieMaxPitch
            if heldPitch > maxPitch {
                state.angle = below + maxPitch
                state.omega = min(state.omega, 0)
                heldPitch = maxPitch
            } else if heldPitch > boostTuning.wheeliePitch, state.omega > 0 {
                state.omega *= 0.35
            }
        }

        if head.y < groundHeight(head.x) + c.headRadius || (down && abs(heldPitch) > c.crashPitch && !lockedWheelie) {
            crashed = true
        }

        state.rearSpin += state.rearOmega * dt
        state.frontSpin += state.frontOmega * dt
    }

    // MARK: - Geometry

    private func hubLocal(rear: Bool, travel: Double) -> Vec {
        let c = config
        let half = c.wheelbase * 0.5
        let y = -c.cogHeight + (travel - (rear ? c.rearSag : c.frontSag))
        guard rear else {
            // Compressing the fork drives the axle up and back along the fork tubes.
            let stroke = travel - c.frontSag
            return (half - sin(c.forkRake) * stroke, -c.cogHeight + cos(c.forkRake) * stroke)
        }
        // The rear axle swings on the arm, so it moves fore and aft a little as it rises.
        let rise = y - c.swingarmPivotY
        let reach = sqrt(max(c.swingarmLength * c.swingarmLength - rise * rise, 0.01))
        return (c.swingarmPivotX - reach, y)
    }

    private func world(_ local: Vec) -> Vec {
        let ca = cos(state.angle)
        let sa = sin(state.angle)
        return (state.x + local.x * ca - local.y * sa, state.y + local.x * sa + local.y * ca)
    }

    /// Hub position in world metres at the current suspension travel.
    func hubWorld(rear: Bool) -> Vec {
        hubWorld(rear: rear, in: state)
    }

    /// Hub position for any pose of this bike, e.g. one blended between two steps for drawing.
    func hubWorld(rear: Bool, in pose: BikeState) -> Vec {
        let local = hubLocal(rear: rear, travel: rear ? pose.rearTravel : pose.frontTravel)
        let ca = cos(pose.angle)
        let sa = sin(pose.angle)
        return (pose.x + local.x * ca - local.y * sa, pose.y + local.x * sa + local.y * ca)
    }

    private func pointVelocity(_ point: Vec) -> Vec {
        (state.vx - state.omega * (point.y - state.y), state.vy + state.omega * (point.x - state.x))
    }

    func slope(at x: Double) -> Double {
        let sample = 0.06
        return atan2(groundHeight(x + sample) - groundHeight(x - sample), 2 * sample)
    }

    // MARK: - Contact

    private struct Contact {
        /// Positive when the tire overlaps the ground.
        var pen: Double
        var normal: Vec
    }

    struct WheelContact {
        var travel: Double
        var touching: Bool
        /// Clearance between the tire and the ground; zero or less when touching.
        var gap: Double
        var hub: Vec
        var normal: Vec
    }

    /// Tire circle against the terrain: closest point on the surface around the hub.
    private func contact(at hub: Vec, radius: Double) -> Contact {
        let segments = 8
        let span = radius * 1.25
        var best: Vec = (hub.x, groundHeight(hub.x))
        var bestDistance = Double.greatestFiniteMagnitude
        var a: Vec = (hub.x - span, groundHeight(hub.x - span))
        for index in 1...segments {
            let x = hub.x - span + 2 * span * Double(index) / Double(segments)
            let b: Vec = (x, groundHeight(x))
            let edge: Vec = (b.x - a.x, b.y - a.y)
            let t = clamp(((hub.x - a.x) * edge.x + (hub.y - a.y) * edge.y) / (edge.x * edge.x + edge.y * edge.y), 0, 1)
            let point: Vec = (a.x + edge.x * t, a.y + edge.y * t)
            let distance = hypot(hub.x - point.x, hub.y - point.y)
            if distance < bestDistance {
                bestDistance = distance
                best = point
            }
            a = b
        }
        let surface = groundHeight(hub.x)
        let normal: Vec = (hub.x - best.x, hub.y - best.y)
        if hub.y > surface, bestDistance > 1e-4, normal.y > 0.15 * bestDistance {
            return Contact(pen: radius - bestDistance, normal: (normal.x / bestDistance, normal.y / bestDistance))
        }
        // Hub at or under the surface: fall back to the slope right below it.
        let angle = slope(at: hub.x)
        let up: Vec = (-sin(angle), cos(angle))
        return Contact(pen: radius + (surface - hub.y) * up.y, normal: up)
    }

    /// World direction the wheel compresses along: chassis up at the back, the fork tubes at the front.
    private func slideDirection(rear: Bool) -> Vec {
        let tilt = rear ? 0 : config.forkRake
        let local: Vec = (-sin(tilt), cos(tilt))
        let ca = cos(state.angle)
        let sa = sin(state.angle)
        return (local.x * ca - local.y * sa, local.x * sa + local.y * ca)
    }

    /// Slide the wheel along its suspension axis until the tire just touches the ground.
    private func solveWheel(rear: Bool, dt: Double) -> WheelContact {
        let c = config
        let radius = rear ? c.rearRadius : c.frontRadius
        let travelMax = rear ? c.rearTravelMax : c.frontTravelMax
        let previous = rear ? state.rearTravel : state.frontTravel
        let up = slideDirection(rear: rear)

        var travel = previous
        for _ in 0..<4 {
            let hit = contact(at: world(hubLocal(rear: rear, travel: travel)), radius: radius)
            travel = clamp(travel + hit.pen / max(dot(up, hit.normal), 0.3), 0, travelMax)
        }
        // A wheel has mass: it cannot follow a drop-off instantly.
        let slowest = previous - c.extendRate * dt
        let lagging = travel < slowest
        if lagging { travel = slowest }

        let hub = world(hubLocal(rear: rear, travel: travel))
        let hit = contact(at: hub, radius: radius)
        return WheelContact(
            travel: travel, touching: !lagging && hit.pen > -0.004, gap: -hit.pen, hub: hub, normal: hit.normal
        )
    }

    /// Spring + damper force on the slider, as the ground's normal force on the tire.
    private func normalLoad(_ wheel: WheelContact, rear: Bool) -> (force: Double, rate: Double) {
        guard wheel.touching else { return (0, 0) }
        let c = config
        let up = slideDirection(rear: rear)
        let lever = max(dot(up, wheel.normal), 0.5)
        let rate = clamp(-dot(pointVelocity(wheel.hub), wheel.normal) / lever, -12, 12)

        let travelMax = rear ? c.rearTravelMax : c.frontTravelMax
        if travelMax == 0 {
            // Rigid axles have no bump stop or spring travel. The contact solver handles
            // impact impulses, while the tyre carries its share of the vehicle's weight.
            let share = rearGrounded && frontGrounded ? 0.5 : 1.0
            let weight = c.mass * c.gravity
            let impactLoad = min(weight, max(0, rate) * 1_000)
            return (weight * share * wheel.normal.y + impactLoad, 0)
        }
        var force = (rear ? c.rearPreload : c.frontPreload) + (rear ? c.rearSpring : c.frontSpring) * wheel.travel
        if rate > 0 {
            force += (rear ? c.rearCompDamp : c.frontCompDamp) * rate
        } else {
            force += (rear ? c.rearRebDamp : c.frontRebDamp) * rate
        }
        let bumpStart = travelMax - c.bumpZone
        if wheel.travel > bumpStart {
            force += c.bumpStiffness * (wheel.travel - bumpStart)
        }
        return (clamp(force, 0, c.mass * c.gravity * 8) / lever, rate)
    }

    /// Bottomed suspension and the frame's belly are rigid: push out and cancel the closing speed.
    private func resolveHardContacts() {
        let c = config
        for _ in 0..<2 {
            for rear in [true, false] {
                let hub = world(hubLocal(rear: rear, travel: rear ? c.rearTravelMax : c.frontTravelMax))
                let hit = contact(at: hub, radius: rear ? c.rearRadius : c.frontRadius)
                pushOut(point: hub, pen: hit.pen, normal: hit.normal)
            }
            let belly = world((0, -c.cogHeight + c.bellyHeight))
            let angle = slope(at: belly.x)
            let normal: Vec = (-sin(angle), cos(angle))
            pushOut(point: belly, pen: (groundHeight(belly.x) - belly.y) * normal.y, normal: normal)
        }
    }

    private func pushOut(point: Vec, pen: Double, normal: Vec) {
        guard pen > 0 else { return }
        let c = config
        let arm: Vec = (point.x - state.x, point.y - state.y)
        let closing = dot(pointVelocity(point), normal)
        state.x += normal.x * pen
        state.y += normal.y * pen
        guard closing < 0 else { return }
        let lever = cross(arm, normal)
        let impulse = -closing / (1 / c.mass + lever * lever / c.inertia)
        state.vx += normal.x * impulse / c.mass
        state.vy += normal.y * impulse / c.mass
        state.omega += lever * impulse / c.inertia
    }

    // MARK: - Tires

    /// Advances one wheel's spin. Returns the new spin, the tire's force along the ground and
    /// the torque the frame feels through the axle. `share` is this tire's part of a static hold.
    private func spinWheel(
        omega: Double,
        drive: Double,
        brake: Double,
        radius: Double,
        load: Double,
        contact: WheelContact,
        ground surface: SurfaceGrip,
        share: Double,
        dt: Double
    ) -> (omega: Double, force: Double, axle: Double) {
        let c = config
        let mu = c.mu * surface.grip
        let tangent: Vec = (contact.normal.y, -contact.normal.x)
        let arm: Vec = (contact.hub.x - state.x, contact.hub.y - state.y)
        let ground = load > 0 ? dot(pointVelocity(contact.hub), tangent) : 0
        let lever = cross(arm, tangent)
        let inverseMass = 1 / c.mass + lever * lever / c.inertia
        // Soft ground drags on a loaded tire just like a light brake.
        // Capped: deep mud on top of a boggy location would otherwise pin the wheels for good.
        let rolling = min(c.rollingResistance * surface.rolling, 0.15)
        let brake = brake + rolling * load * radius

        // Nearly stopped: if the brake can take what the ground asks for, the wheel stays put.
        if load > 0, abs(omega) < 0.3, abs(ground) < 0.1 {
            // Cancel the creep so far plus what gravity will add along the slope this step.
            let wanted = share * (-ground / (dt * inverseMass) + c.mass * c.gravity * tangent.y)
            let hold = clamp(wanted, -mu * load, mu * load)
            if abs(hold * radius - drive) <= brake {
                return (0, hold, hold * radius)
            }
        }

        // Brakes oppose whichever way the wheel turns (or is being dragged by the ground).
        let turning = abs(omega) > 0.3 ? omega : (load > 0 ? ground / radius : omega)
        let direction: Double = turning > 1e-3 ? 1 : (turning < -1e-3 ? -1 : 0)
        var axle = drive - brake * direction

        // Force that would bring the contact patch to the ground's speed this step, within grip.
        var force = 0.0
        if load > 0 {
            let slip = omega * radius - ground
            let wanted = (slip + axle * radius * dt / c.wheelInertia)
                / (dt * (radius * radius / c.wheelInertia + inverseMass))
            force = clamp(wanted, -mu * load, mu * load)
        }

        var next = omega + (axle - force * radius) * dt / c.wheelInertia
        if brake > 0, direction != 0, next * direction < 0 {
            // A brake can lock the wheel but never spin it backwards.
            next = 0
            axle = c.wheelInertia * (next - omega) / dt + force * radius
        }
        let limit = c.redline * .pi / 30 / c.tallestRatio * 1.5
        return (clamp(next, -limit, limit), force, axle)
    }

    // MARK: - Engine

    /// Shifts on road speed, so wheelspin and air time never walk the gearbox up.
    private func updateGear(along: Double, dt: Double) {
        let c = config
        state.shiftCooldown = max(0, state.shiftCooldown - dt)
        if state.reversing || c.transmission == .cvt {
            state.gear = 0
            return
        }
        state.gear = min(max(state.gear, 0), c.gearRatios.count - 1)
        guard state.shiftCooldown == 0 else { return }
        let roadRPM = abs(along) / c.rearRadius * 30 / .pi * c.driveRatio(gear: state.gear)
        if roadRPM > c.upshiftRPM, state.gear < c.gearRatios.count - 1 {
            state.gear += 1
            state.shiftCooldown = c.shiftTime
        } else if roadRPM < c.downshiftRPM, state.gear > 0 {
            state.gear -= 1
            state.shiftCooldown = c.shiftTime
        }
    }

    // MARK: - Math

    private func dot(_ a: Vec, _ b: Vec) -> Double { a.x * b.x + a.y * b.y }

    func cross(_ a: Vec, _ b: Vec) -> Double { a.x * b.y - a.y * b.x }

    func clamp(_ v: Double, _ a: Double, _ b: Double) -> Double {
        min(max(v, a), b)
    }

    func wrap(_ angle: Double) -> Double {
        var a = angle
        while a > .pi { a -= 2 * .pi }
        while a < -.pi { a += 2 * .pi }
        return a
    }

    func smoothstep(_ edge0: Double, _ edge1: Double, _ x: Double) -> Double {
        let t = clamp((x - edge0) / max(edge1 - edge0, 1e-6), 0, 1)
        return t * t * (3 - 2 * t)
    }
}
