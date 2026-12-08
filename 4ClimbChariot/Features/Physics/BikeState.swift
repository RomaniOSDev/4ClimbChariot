import Foundation

struct BikeInput {
    /// 0…1 smoothed throttle.
    var throttle: Double = 0
    /// 0…1 front brake.
    var brakeFront: Double = 0
    /// 0…1 rear brake.
    var brakeRear: Double = 0
    /// −1 rearward … +1 forward rider lean. Forward drops the nose in the air.
    var riderLean: Double = 0

    init(
        throttle: Double = 0,
        brakeFront: Double = 0,
        brakeRear: Double = 0,
        riderLean: Double = 0
    ) {
        self.throttle = throttle
        self.brakeFront = brakeFront
        self.brakeRear = brakeRear
        self.riderLean = riderLean
    }
}

struct BikeState: Equatable {
    var x: Double = 0
    var y: Double = 0
    var vx: Double = 0
    var vy: Double = 0
    var angle: Double = 0
    var omega: Double = 0

    /// Suspension compression. 0 = fully extended, travelMax = bottomed.
    var rearTravel: Double = 0
    var rearTravelVel: Double = 0
    var frontTravel: Double = 0
    var frontTravelVel: Double = 0

    /// Wheel spin, rad/s. Positive rolls the bike forward.
    var rearOmega: Double = 0
    var frontOmega: Double = 0

    var rpm: Double = 1_800
    var gear: Int = 0
    var shiftCooldown: Double = 0
    /// Brake held from a standstill backs the bike up until the pedal is released.
    var reversing = false

    /// Visual wheel spin (radians), advanced outside the force model.
    var rearSpin: Double = 0
    var frontSpin: Double = 0

    /// Pose part-way from `self` to `next`, for drawing between fixed physics steps.
    func blended(toward next: BikeState, by t: Double) -> BikeState {
        func mix(_ a: Double, _ b: Double) -> Double { a + (b - a) * t }
        var turn = next.angle - angle
        while turn > .pi { turn -= 2 * .pi }
        while turn < -.pi { turn += 2 * .pi }
        var pose = next
        pose.x = mix(x, next.x)
        pose.y = mix(y, next.y)
        pose.angle = angle + turn * t
        pose.rearTravel = mix(rearTravel, next.rearTravel)
        pose.frontTravel = mix(frontTravel, next.frontTravel)
        pose.rearSpin = mix(rearSpin, next.rearSpin)
        pose.frontSpin = mix(frontSpin, next.frontSpin)
        return pose
    }

    static func atRest(on ground: (Double) -> Double, config: BikeConfig, x: Double) -> BikeState {
        var state = BikeState()
        let half = config.wheelbase * 0.5
        let slope = atan2(ground(x + half) - ground(x - half), config.wheelbase)
        // Tires touch the slope along its normal, so the hubs sit radius / cos(slope) above it.
        let rearY = ground(x - half) + config.rearRadius / cos(slope)
        let frontY = ground(x + half) + config.frontRadius / cos(slope)
        state.angle = atan2(frontY - rearY, config.wheelbase)
        state.x = x - config.cogHeight * sin(state.angle)
        state.y = (rearY + frontY) * 0.5 + config.cogHeight * cos(state.angle)
        state.rearTravel = config.rearSag
        state.frontTravel = config.frontSag
        state.rpm = config.idleRPM
        return state
    }

    init(
        x: Double = 0,
        y: Double = 0,
        vx: Double = 0,
        vy: Double = 0,
        angle: Double = 0,
        omega: Double = 0,
        rearTravel: Double = 0,
        rearTravelVel: Double = 0,
        frontTravel: Double = 0,
        frontTravelVel: Double = 0,
        rearOmega: Double = 0,
        frontOmega: Double = 0,
        rpm: Double = 1_800,
        gear: Int = 0,
        shiftCooldown: Double = 0,
        rearSpin: Double = 0,
        frontSpin: Double = 0
    ) {
        self.x = x
        self.y = y
        self.vx = vx
        self.vy = vy
        self.angle = angle
        self.omega = omega
        self.rearTravel = rearTravel
        self.rearTravelVel = rearTravelVel
        self.frontTravel = frontTravel
        self.frontTravelVel = frontTravelVel
        self.rearOmega = rearOmega
        self.frontOmega = frontOmega
        self.rpm = rpm
        self.gear = gear
        self.shiftCooldown = shiftCooldown
        self.rearSpin = rearSpin
        self.frontSpin = frontSpin
    }
}
