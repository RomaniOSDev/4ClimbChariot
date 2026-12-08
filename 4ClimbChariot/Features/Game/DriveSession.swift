//
//  DriveSession.swift
//  4ClimbChariot
//
//  Created by Roman on 12/6/26.
//

import Combine
import UIKit

enum PhysicsMask {
    static let terrain: UInt32 = 1 << 0
    static let cliff: UInt32 = 1 << 1
    static let wheel: UInt32 = 1 << 2
    static let chassis: UInt32 = 1 << 3
    static let head: UInt32 = 1 << 4
    static let pickup: UInt32 = 1 << 5
    static let hazard: UInt32 = 1 << 6
    static let finish: UInt32 = 1 << 7
    static let roof: UInt32 = 1 << 8
}

enum RunKind: Equatable {
    case cleared
    case spilled(String)
}

struct RunEnd: Equatable {
    var kind: RunKind
    var collected: Int
    var token: String
}

final class DriveSession: ObservableObject {
    @Published var fuelFraction: CGFloat = 1
    @Published var collected: Int = 0
    @Published var paces: Int = 0
    @Published var end: RunEnd?
    var throttle = false
    var brake = false
}

enum RideHaptics {
    private static let lift = UIImpactFeedbackGenerator(style: .light)
    private static let land = UIImpactFeedbackGenerator(style: .medium)
    private static let hit = UIImpactFeedbackGenerator(style: .heavy)

    static func prepare() {
        lift.prepare()
        land.prepare()
        hit.prepare()
    }

    static func lifted() {
        lift.impactOccurred(intensity: 0.7)
        lift.prepare()
    }

    static func landed() {
        land.impactOccurred(intensity: 0.85)
        land.prepare()
    }

    static func struck() {
        hit.impactOccurred()
        hit.prepare()
    }
}
