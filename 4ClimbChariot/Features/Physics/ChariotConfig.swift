//
//  ChariotConfig.swift
//  4ClimbChariot
//
//  Created by Roman on 12/6/26.
//

import Foundation

enum ChariotConfig {
    /// Heavy golden jet-chariot, tuned from Enduro's buggy / pickup mass feel.
    static func make(loadout: UpgradeLoadout) -> BikeConfig {
        var c = BikeConfig.buggy
        c.mass = 620
        c.inertia = 250
        c.wheelbase = 1.35
        c.cogHeight = 0.32
        c.rearRadius = 0.30
        c.frontRadius = 0.30
        c.rearTravelMax = 0.24
        c.frontTravelMax = 0.22
        c.rearSag = 0.08
        c.frontSag = 0.08
        c.rearSpring = 26_000 + Double(loadout.axle) * 3_200
        c.frontSpring = 24_000 + Double(loadout.axle) * 2_800
        c.rearCompDamp = 1_900 + Double(loadout.axle) * 220
        c.rearRebDamp = 3_600 + Double(loadout.axle) * 280
        c.frontCompDamp = 1_700 + Double(loadout.axle) * 200
        c.frontRebDamp = 3_200 + Double(loadout.axle) * 260
        c.bumpStiffness = 260_000
        c.forkRake = 0
        c.swingarmPivotX = -0.22
        c.swingarmPivotY = -0.14
        c.bellyHeight = 0.06
        c.wheelInertia = 2.4
        c.mu = 1.22 + Double(loadout.hooves) * 0.14
        c.airDrag = 0.85
        c.rollingResistance = 0.038
        c.torqueMax = 95 + Double(loadout.horses) * 28
        c.transmission = .cvt
        c.frontDriveShare = 0.35
        c.primaryDrive = 1
        c.finalDrive = 9.5 + Double(loadout.horses) * 0.35
        c.cvtLow = 3.1
        c.cvtHigh = 0.72
        c.cvtShiftRPM = 5_400
        c.idleRPM = 1_000
        c.redline = 7_200
        c.launchRPM = 3_200
        c.engineBrake = 0.28
        c.reverseTorque = 0.55
        c.reverseSpeedMax = 2.8
        c.brakeFrontMax = 1_500
        c.brakeRearMax = 1_100
        c.parkBrake = 900
        c.groundLeanTorque = 180
        c.riderBalance = 2_800 + Double(loadout.axle) * 220
        c.riderBalanceMax = 2_800 + Double(loadout.axle) * 220
        c.climbLean = 0.12
        c.airSpinRate = 1.55
        c.airLevelStiffness = 2_800
        c.airLevelDamping = 1_050
        c.headForward = -0.05
        c.headHeight = 0.58
        c.headRadius = 0.12
        c.crashPitch = 1.7
        c.pixelsPerMeter = 80
        return c
    }

    static func fuelCapacity(loadout: UpgradeLoadout) -> CGFloat {
        115 + CGFloat(loadout.tank) * 34
    }

    static func surface(for biome: Biome, gripBonus: Double) -> SurfaceGrip {
        switch biome {
        case .foothills:
            return SurfaceGrip(grip: 1.05 + gripBonus, rolling: 1, drag: 0)
        case .clouds:
            return SurfaceGrip(grip: 0.42 + gripBonus * 0.5, rolling: 0.7, drag: 0.04)
        case .caverns:
            return SurfaceGrip(grip: 0.95 + gripBonus, rolling: 1.1, drag: 0.02)
        case .summit:
            return SurfaceGrip(grip: 0.34 + gripBonus * 0.55, rolling: 0.6, drag: 0.03)
        }
    }
}
