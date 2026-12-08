import Foundation

/// Tunables for the two-axle sim (dirt bike, ATV). All lengths are metres, angles radians, time seconds.
struct BikeConfig {
    enum Transmission {
        /// Sequential gearbox, shifted on road speed; clutch slip at launch.
        case gearbox
        /// Centrifugal clutch and belt drive: the ratio slides to hold the engine at a
        /// throttle-set rpm, so revs stay up and the push is smooth.
        case cvt
    }

    var mass: Double = 160
    var inertia: Double = 40
    var wheelbase: Double = 1.48
    /// Height of the center of mass above the axle line at static sag.
    var cogHeight: Double = 0.55
    var rearRadius: Double = 0.33
    var frontRadius: Double = 0.35
    var rearTravelMax: Double = 0.31
    var frontTravelMax: Double = 0.33
    /// Compression the bike rests at on flat ground.
    var rearSag: Double = 0.10
    var frontSag: Double = 0.10
    var rearSpring: Double = 9_500
    var frontSpring: Double = 9_500
    var rearCompDamp: Double = 1_100
    var rearRebDamp: Double = 1_800
    var frontCompDamp: Double = 1_400
    var frontRebDamp: Double = 2_400
    /// Bump rubber: extra rate over the last `bumpZone` of travel.
    var bumpStiffness: Double = 90_000
    var bumpZone: Double = 0.10
    /// Swingarm pivot on the frame, relative to the center of mass. The rear axle rides an arc
    /// around it; the arm's length puts the axle at (-wheelbase / 2, -cogHeight) at static sag.
    var swingarmPivotX: Double = -0.239
    var swingarmPivotY: Double = -0.455
    /// Fastest a wheel can drop away from the chassis when the ground falls off.
    var extendRate: Double = 4
    /// Lowest point of the frame, measured up from the axle line.
    var bellyHeight: Double = 0.10

    var wheelInertia: Double = 0.85
    var mu: Double = 1.3
    var gravity: Double = 9.81
    var centerAxle: Bool = false
    /// Travel available once the garage fits an optional suspension kit.
    var suspensionKit: (rear: Double, front: Double)?
    var airDrag: Double = 0.35
    /// Rolling drag as a fraction of tire load.
    var rollingResistance: Double = 0.03

    /// Crank torque. Gearing is scaled to the game's speeds: fourth tops out near 22 m/s.
    var torqueMax: Double = 14
    var transmission: Transmission = .gearbox
    /// Share of drive torque sent to the front wheel (0 = rear-wheel drive).
    var frontDriveShare: Double = 0
    var primaryDrive: Double = 4.1
    var finalDrive: Double = 3.8
    var gearRatios: [Double] = [2.8, 2.2, 1.75, 1.2]
    var idleRPM: Double = 1_800
    var redline: Double = 12_000
    /// Clutch slip holds the engine here at full throttle until the wheel catches up.
    var launchRPM: Double = 6_500
    var upshiftRPM: Double = 11_200
    var downshiftRPM: Double = 6_000
    var shiftTime: Double = 0.12
    /// Closed-throttle drag at redline, as a fraction of `torqueMax`.
    var engineBrake: Double = 0.3
    /// Belt ratio range and the engine speed a CVT holds at full throttle.
    var cvtLow: Double = 3.0
    var cvtHigh: Double = 0.75
    var cvtShiftRPM: Double = 5_600
    var reverseTorque: Double = 0.6
    var reverseSpeedMax: Double = 3

    var brakeFrontMax: Double = 560
    var brakeRearMax: Double = 280
    /// Brake torque per wheel the rider holds once stopped with no input.
    var parkBrake: Double = 200
    var parkSpeed: Double = 0.4

    /// Hands off in the air, the rider levels the bike to the ground `airLookahead` seconds ahead.
    var airLevelStiffness: Double = 600
    var airLevelDamping: Double = 200
    var airLookahead: Double = 0.3
    /// Steepest attitude the rider will level to on their own.
    var airLevelLimit: Double = 0.6
    /// Rotation rate full lean holds in the air: brake forward, gas back.
    var airSpinRate: Double = 5
    /// Forward weight shift on the ground at full brake; helps save a wheelie.
    var groundLeanTorque: Double = 300
    /// Rider's weight shift against pitch on the ground, per radian, and its limit.
    var riderBalance: Double = 900
    var riderBalanceMax: Double = 600
    /// How much of an uphill's angle the rider leans into before the front even lifts.
    /// Little on the bike: on a climb it wants to wheelie, and the throttle has to be fed.
    var climbLean: Double = 0.2

    /// Nose-down pitch where the rider starts easing / fully releases the front brake.
    var stoppieSoft: Double = 0.12
    var stoppieHard: Double = 0.40

    /// Rider's helmet relative to the center of mass. Touching the ground with it ends the run.
    var headForward: Double = 0.05
    var headHeight: Double = 0.62
    var headRadius: Double = 0.14
    /// Pitch against the ground beyond which a grounded bike is past saving.
    var crashPitch: Double = 1.75

    /// Scene pixels per simulation metre.
    var pixelsPerMeter: Double = 80
    /// Fork axis tilt from the chassis vertical. The front axle slides up and back along it.
    var forkRake: Double = 0.4229

    static let motocross = BikeConfig()

    /// Utility quad: heavier, low and planted, all-wheel drive through a CVT.
    static let atv: BikeConfig = {
        var c = BikeConfig()
        c.mass = 330
        c.inertia = 70
        c.wheelbase = 0.925
        c.cogHeight = 0.35
        c.rearRadius = 0.25
        c.frontRadius = 0.25
        c.rearTravelMax = 0.20
        c.frontTravelMax = 0.18
        c.rearSag = 0.06
        c.frontSag = 0.06
        c.rearSpring = 18_000
        c.frontSpring = 16_000
        c.rearCompDamp = 1_300
        c.rearRebDamp = 2_600
        c.frontCompDamp = 1_200
        c.frontRebDamp = 2_300
        c.bumpStiffness = 150_000
        c.bumpZone = 0.05
        // Double wishbones move the front axle straight up and down.
        c.forkRake = 0
        c.swingarmPivotX = -0.175
        c.swingarmPivotY = -0.2375
        c.extendRate = 3
        c.bellyHeight = 0.06
        c.wheelInertia = 1.2
        c.mu = 1.5
        c.airDrag = 0.55
        c.rollingResistance = 0.05
        c.torqueMax = 18
        c.transmission = .cvt
        c.frontDriveShare = 0.2
        c.primaryDrive = 1
        c.finalDrive = 14.5
        c.cvtLow = 3.0
        c.cvtHigh = 0.75
        c.cvtShiftRPM = 5_600
        c.idleRPM = 1_500
        c.redline = 8_000
        c.launchRPM = 3_000
        c.engineBrake = 0.2
        c.reverseTorque = 0.5
        c.brakeFrontMax = 900
        c.brakeRearMax = 700
        c.parkBrake = 400
        c.groundLeanTorque = 400
        c.riderBalance = 1000
        c.riderBalanceMax = 750
        // Leans into a climb a little more than the bike: the nose still comes up, less eagerly.
        c.climbLean = 0.3
        c.headForward = -0.0125
        c.headHeight = 0.48
        c.headRadius = 0.094
        c.airSpinRate = 1.6
        c.airLevelStiffness = 1_000
        c.airLevelDamping = 330
        return c
    }()

    /// Spring force at zero travel, chosen so the bike sits at sag under its own weight.
    var rearPreload: Double { mass * 9.81 * 0.5 - rearSpring * rearSag }
    var frontPreload: Double { mass * 9.81 * 0.5 - frontSpring * frontSag }

    var swingarmLength: Double {
        hypot(swingarmPivotX + wheelbase * 0.5, swingarmPivotY + cogHeight)
    }

    /// Sand rail: long-travel arms, low and heavy, a big engine and a four-speed box, some drive
    /// to the front. The dearest vehicle, and the fastest stock.
    /// No rider to throw around: it only pitches on its own weight and the wheels' torque.
    static let buggy: BikeConfig = {
        var c = BikeConfig()
        c.mass = 580
        c.inertia = 232
        c.wheelbase = 1.2
        c.cogHeight = 0.25
        c.rearRadius = 0.275
        c.frontRadius = 0.275
        c.rearTravelMax = 0.28
        c.frontTravelMax = 0.25
        c.rearSag = 0.08
        c.frontSag = 0.08
        c.rearSpring = 24_000
        c.frontSpring = 22_000
        c.rearCompDamp = 1_800
        c.rearRebDamp = 3_400
        c.frontCompDamp = 1_600
        c.frontRebDamp = 3_000
        c.bumpStiffness = 250_000
        c.bumpZone = 0.06
        c.forkRake = 0
        c.swingarmPivotX = -0.175
        c.swingarmPivotY = -0.1
        c.extendRate = 3.5
        c.bellyHeight = 0.05
        c.wheelInertia = 2.0
        c.mu = 1.25
        c.airDrag = 0.9
        c.rollingResistance = 0.04
        c.torqueMax = 130
        c.frontDriveShare = 0.4
        c.primaryDrive = 1
        c.finalDrive = 8.0
        c.gearRatios = [2.4, 1.75, 1.3, 1.05]
        c.idleRPM = 900
        c.redline = 7_000
        c.launchRPM = 3_500
        c.upshiftRPM = 6_600
        c.downshiftRPM = 3_800
        c.shiftTime = 0.25
        c.engineBrake = 0.25
        c.reverseTorque = 0.5
        c.brakeFrontMax = 1_400
        c.brakeRearMax = 1_000
        c.parkBrake = 800
        c.groundLeanTorque = 0
        // No rider to throw around, but the low wide chassis resists pitching either way:
        // it lifts its nose on a climb less than the bike and won't tip onto it after a landing.
        c.riderBalance = 4000
        c.riderBalanceMax = 4000
        c.climbLean = 0
        // Heavy and long: the pedals turn it slowly in the air.
        c.airSpinRate = 1.3
        c.airLevelStiffness = 3_900
        c.airLevelDamping = 1_300
        // The cage roof, not the helmet: it hits the ground first when the buggy goes over.
        c.headForward = -0.075
        c.headHeight = 0.45
        c.headRadius = 0.05
        return c
    }()

    /// A dirt bike shrunk: light, short and quick to spin in the air, short of top speed.
    static let pitbike: BikeConfig = {
        var c = BikeConfig()
        c.mass = 115
        c.inertia = 30
        c.wheelbase = 1.25
        c.cogHeight = 0.47
        // The dirt bike's swingarm pivot, scaled with its art.
        c.swingarmPivotX = -0.202
        c.swingarmPivotY = -0.39
        c.forkRake = 0.4229
        c.rearRadius = 0.28
        c.frontRadius = 0.30
        c.rearTravelMax = 0.24
        c.frontTravelMax = 0.26
        c.rearSag = 0.08
        c.frontSag = 0.08
        c.rearSpring = 7_200
        c.frontSpring = 7_200
        c.rearCompDamp = 800
        c.rearRebDamp = 1_300
        c.frontCompDamp = 1_000
        c.frontRebDamp = 1_700
        c.torqueMax = 9
        c.gearRatios = [2.8, 2.1, 1.65, 1.35]
        c.redline = 11_000
        c.upshiftRPM = 10_300
        c.launchRPM = 6_000
        c.brakeFrontMax = 420
        c.brakeRearMax = 210
        c.parkBrake = 150
        c.airSpinRate = 7
        c.groundLeanTorque = 230
        c.riderBalance = 800
        c.riderBalanceMax = 560
        c.headHeight = 0.55
        c.headRadius = 0.12
        return c
    }()

    /// A desert pickup on long-travel suspension: lighter and lower than the monster truck,
    /// faster across rough ground, still slow to turn in the air.
    static let pickup: BikeConfig = {
        var c = monster
        c.mass = 700
        c.inertia = 320
        c.wheelbase = 1.62
        c.cogHeight = 0.4
        c.rearRadius = 0.425
        c.frontRadius = 0.425
        c.rearTravelMax = 0.36
        c.frontTravelMax = 0.34
        c.rearSag = 0.1
        c.frontSag = 0.1
        c.rearSpring = 24_000
        c.frontSpring = 24_000
        c.rearCompDamp = 2_200
        c.rearRebDamp = 3_900
        c.frontCompDamp = 2_000
        c.frontRebDamp = 3_600
        c.bellyHeight = 0.2
        c.wheelInertia = 3.0
        c.torqueMax = 140
        c.finalDrive = 12
        c.brakeFrontMax = 2_000
        c.brakeRearMax = 1_500
        c.parkBrake = 1_100
        c.airSpinRate = 1.2
        c.headForward = 0.12
        c.headHeight = 0.72
        return c
    }()

    /// Lifted pickup on huge tires: heavy, long travel, a big engine; it barely turns in the air.
    static let monster: BikeConfig = {
        var c = BikeConfig()
        c.mass = 900
        c.inertia = 430
        c.wheelbase = 1.55
        c.cogHeight = 0.45
        c.rearRadius = 0.55
        c.frontRadius = 0.55
        c.rearTravelMax = 0.42
        c.frontTravelMax = 0.40
        c.rearSag = 0.12
        c.frontSag = 0.12
        c.rearSpring = 30_000
        c.frontSpring = 30_000
        c.rearCompDamp = 2_600
        c.rearRebDamp = 4_600
        c.frontCompDamp = 2_400
        c.frontRebDamp = 4_200
        c.bumpStiffness = 320_000
        c.bumpZone = 0.08
        c.forkRake = 0
        c.extendRate = 3.5
        c.bellyHeight = 0.30
        c.wheelInertia = 4.0
        c.mu = 1.3
        c.airDrag = 0.9
        c.rollingResistance = 0.045
        c.torqueMax = 170
        c.frontDriveShare = 0.45
        c.primaryDrive = 1
        c.finalDrive = 14
        c.gearRatios = [2.4, 1.75, 1.3, 1.05]
        c.idleRPM = 800
        c.redline = 6_000
        c.launchRPM = 2_800
        c.upshiftRPM = 5_600
        c.downshiftRPM = 3_200
        c.shiftTime = 0.25
        c.engineBrake = 0.25
        c.reverseTorque = 0.5
        c.brakeFrontMax = 2_400
        c.brakeRearMax = 1_800
        c.parkBrake = 1_400
        c.groundLeanTorque = 0
        c.riderBalance = 5_000
        c.riderBalanceMax = 5_000
        c.climbLean = 0
        c.airSpinRate = 1.0
        c.airLevelDamping = 1_800
        // The cab roof.
        c.headForward = 0.15
        c.headHeight = 0.9
        c.headRadius = 0.08
        return c
    }()

    static let craterRover: BikeConfig = {
        var c = BikeConfig.pickup
        c.mass = 780
        c.inertia = 270
        c.wheelbase = 1.9
        c.rearRadius = 0.3125
        c.frontRadius = 0.3125
        c.cogHeight = 0.54
        c.rearTravelMax = 0.47
        c.frontTravelMax = 0.47
        c.rearSpring = 22_000
        c.frontSpring = 22_000
        c.rearCompDamp = 2_400
        c.frontCompDamp = 2_400
        c.mu = 1.65
        c.frontDriveShare = 0.5
        c.finalDrive = 14
        c.centerAxle = true
        return c
    }()

    static let tractor: BikeConfig = {
        var c = BikeConfig.pickup
        c.mass = 670
        c.inertia = 270
        c.wheelbase = 1.5625
        c.rearRadius = 0.4375
        c.frontRadius = 0.275
        c.cogHeight = 0.52
        c.suspensionKit = (rear: 0.26, front: 0.32)
        c.rearTravelMax = 0
        c.frontTravelMax = 0
        c.rearSag = 0
        c.frontSag = 0
        c.mu = 1.62
        c.frontDriveShare = 0
        c.finalDrive = 14
        c.idleRPM = 750
        c.launchRPM = 2_100
        c.redline = 4_200
        c.upshiftRPM = 3_900
        c.downshiftRPM = 2_050
        c.torqueMax = 145
        c.airSpinRate = 0.9
        c.headHeight = 0.83
        return c
    }()

    func driveRatio(gear: Int) -> Double {
        gearRatios[min(max(gear, 0), gearRatios.count - 1)] * primaryDrive * finalDrive
    }

    /// Overall engine-to-wheel ratio at the bottom and top of the range.
    var lowestRatio: Double {
        transmission == .cvt ? cvtLow * primaryDrive * finalDrive : driveRatio(gear: 0)
    }
    var tallestRatio: Double {
        transmission == .cvt ? cvtHigh * primaryDrive * finalDrive : driveRatio(gear: gearRatios.count - 1)
    }

    /// Share of peak torque at `rpm`: weak off idle, peak at two thirds of redline, fading after.
    func torqueCurve(_ rpm: Double) -> Double {
        let curve: [(Double, Double)] = [
            (redline / 6, 0.25),
            (redline / 3, 0.55),
            (redline / 2, 0.85),
            (redline * 2 / 3, 1.00),
            (redline * 5 / 6, 0.90),
            (redline, 0.70)
        ]
        if rpm <= curve[0].0 { return curve[0].1 }
        for index in 1..<curve.count {
            let right = curve[index]
            let left = curve[index - 1]
            if rpm <= right.0 {
                let t = (rpm - left.0) / max(right.0 - left.0, 1)
                return left.1 + (right.1 - left.1) * t
            }
        }
        return 0.55
    }

    init(
        mass: Double = 160,
        inertia: Double = 40,
        wheelbase: Double = 1.48,
        cogHeight: Double = 0.55,
        rearRadius: Double = 0.33,
        frontRadius: Double = 0.35,
        rearTravelMax: Double = 0.31,
        frontTravelMax: Double = 0.33,
        rearSag: Double = 0.10,
        frontSag: Double = 0.10,
        rearSpring: Double = 9_500,
        frontSpring: Double = 9_500,
        rearCompDamp: Double = 1_100,
        rearRebDamp: Double = 1_800,
        frontCompDamp: Double = 1_400,
        frontRebDamp: Double = 2_400,
        bumpStiffness: Double = 90_000,
        bumpZone: Double = 0.10,
        swingarmPivotX: Double = -0.239,
        swingarmPivotY: Double = -0.455,
        extendRate: Double = 4,
        bellyHeight: Double = 0.10,
        wheelInertia: Double = 0.85,
        mu: Double = 1.3,
        airDrag: Double = 0.35,
        rollingResistance: Double = 0.03,
        torqueMax: Double = 14,
        transmission: Transmission = .gearbox,
        frontDriveShare: Double = 0,
        primaryDrive: Double = 4.1,
        finalDrive: Double = 3.8,
        gearRatios: [Double] = [2.8, 2.2, 1.75, 1.2],
        idleRPM: Double = 1_800,
        redline: Double = 12_000,
        launchRPM: Double = 6_500,
        upshiftRPM: Double = 11_200,
        downshiftRPM: Double = 6_000,
        shiftTime: Double = 0.12,
        engineBrake: Double = 0.3,
        cvtLow: Double = 3.0,
        cvtHigh: Double = 0.75,
        cvtShiftRPM: Double = 5_600,
        reverseTorque: Double = 0.6,
        reverseSpeedMax: Double = 3,
        brakeFrontMax: Double = 560,
        brakeRearMax: Double = 280,
        parkBrake: Double = 200,
        parkSpeed: Double = 0.4,
        airLevelStiffness: Double = 600,
        airLevelDamping: Double = 200,
        airLookahead: Double = 0.3,
        airLevelLimit: Double = 0.6,
        airSpinRate: Double = 5,
        groundLeanTorque: Double = 300,
        riderBalance: Double = 900,
        riderBalanceMax: Double = 600,
        climbLean: Double = 0.2,
        stoppieSoft: Double = 0.12,
        stoppieHard: Double = 0.40,
        headForward: Double = 0.05,
        headHeight: Double = 0.62,
        headRadius: Double = 0.14,
        crashPitch: Double = 1.75,
        pixelsPerMeter: Double = 80,
        forkRake: Double = 0.4229
    ) {
        self.mass = mass
        self.inertia = inertia
        self.wheelbase = wheelbase
        self.cogHeight = cogHeight
        self.rearRadius = rearRadius
        self.frontRadius = frontRadius
        self.rearTravelMax = rearTravelMax
        self.frontTravelMax = frontTravelMax
        self.rearSag = rearSag
        self.frontSag = frontSag
        self.rearSpring = rearSpring
        self.frontSpring = frontSpring
        self.rearCompDamp = rearCompDamp
        self.rearRebDamp = rearRebDamp
        self.frontCompDamp = frontCompDamp
        self.frontRebDamp = frontRebDamp
        self.bumpStiffness = bumpStiffness
        self.bumpZone = bumpZone
        self.swingarmPivotX = swingarmPivotX
        self.swingarmPivotY = swingarmPivotY
        self.extendRate = extendRate
        self.bellyHeight = bellyHeight
        self.wheelInertia = wheelInertia
        self.mu = mu
        self.airDrag = airDrag
        self.rollingResistance = rollingResistance
        self.torqueMax = torqueMax
        self.transmission = transmission
        self.frontDriveShare = frontDriveShare
        self.primaryDrive = primaryDrive
        self.finalDrive = finalDrive
        self.gearRatios = gearRatios
        self.idleRPM = idleRPM
        self.redline = redline
        self.launchRPM = launchRPM
        self.upshiftRPM = upshiftRPM
        self.downshiftRPM = downshiftRPM
        self.shiftTime = shiftTime
        self.engineBrake = engineBrake
        self.cvtLow = cvtLow
        self.cvtHigh = cvtHigh
        self.cvtShiftRPM = cvtShiftRPM
        self.reverseTorque = reverseTorque
        self.reverseSpeedMax = reverseSpeedMax
        self.brakeFrontMax = brakeFrontMax
        self.brakeRearMax = brakeRearMax
        self.parkBrake = parkBrake
        self.parkSpeed = parkSpeed
        self.airLevelStiffness = airLevelStiffness
        self.airLevelDamping = airLevelDamping
        self.airLookahead = airLookahead
        self.airLevelLimit = airLevelLimit
        self.airSpinRate = airSpinRate
        self.groundLeanTorque = groundLeanTorque
        self.riderBalance = riderBalance
        self.riderBalanceMax = riderBalanceMax
        self.climbLean = climbLean
        self.stoppieSoft = stoppieSoft
        self.stoppieHard = stoppieHard
        self.headForward = headForward
        self.headHeight = headHeight
        self.headRadius = headRadius
        self.crashPitch = crashPitch
        self.pixelsPerMeter = pixelsPerMeter
        self.forkRake = forkRake
    }
}
