//
//  StageCatalog.swift
//  4ClimbChariot
//
//  Created by Roman on 12/6/26.
//

import SwiftUI
import UIKit

enum Biome: String, CaseIterable, Identifiable {
    case foothills
    case clouds
    case caverns
    case summit

    var id: String { rawValue }

    var title: String {
        switch self {
        case .foothills: "Foothills"
        case .clouds: "Cloud shelf"
        case .caverns: "Hephaestus tunnels"
        case .summit: "The summit"
        }
    }

    var summary: String {
        switch self {
        case .foothills:
            "Low hills, olive trees, and stone centaurs. The fire is easiest to keep here."
        case .clouds:
            "Floating shelves. The stone is slick, and the gaps ask for a committed jump."
        case .caverns:
            "Dark cuts of the forge. Lava waits in the breaks. Sacred fire refills the tank."
        case .summit:
            "Ice and marble. A hard wind shoves the chariot while it is in the air."
        }
    }

    var symbol: String {
        switch self {
        case .foothills: "leaf.fill"
        case .clouds: "cloud.fill"
        case .caverns: "flame.fill"
        case .summit: "wind"
        }
    }

    var sky: [Color] {
        switch self {
        case .foothills:
            [OlympusPalette.navy, OlympusPalette.azureDeep, OlympusPalette.gold.opacity(0.35)]
        case .clouds:
            [OlympusPalette.navy, OlympusPalette.electric.opacity(0.55), OlympusPalette.marble.opacity(0.9)]
        case .caverns:
            [OlympusPalette.ink, Color(red: 0.28, green: 0.10, blue: 0.12), OlympusPalette.lava.opacity(0.55)]
        case .summit:
            [OlympusPalette.navy, OlympusPalette.duskDeep, OlympusPalette.iceColor]
        }
    }

    var ground: UIColor {
        switch self {
        case .foothills:
            UIColor(red: 0.28, green: 0.32, blue: 0.40, alpha: 1)
        case .clouds:
            UIColor(red: 0.78, green: 0.84, blue: 0.92, alpha: 1)
        case .caverns:
            UIColor(red: 0.18, green: 0.12, blue: 0.12, alpha: 1)
        case .summit:
            UIColor(red: 0.82, green: 0.88, blue: 0.94, alpha: 1)
        }
    }

    var cliff: UIColor {
        switch self {
        case .foothills: UIColor(red: 0.38, green: 0.32, blue: 0.26, alpha: 1)
        case .clouds: UIColor(red: 0.62, green: 0.70, blue: 0.82, alpha: 1)
        case .caverns: UIColor(red: 0.16, green: 0.10, blue: 0.12, alpha: 1)
        case .summit: UIColor(red: 0.70, green: 0.76, blue: 0.84, alpha: 1)
        }
    }

    var wheelFriction: CGFloat {
        switch self {
        case .foothills: 1.05
        case .clouds: 0.28
        case .caverns: 0.92
        case .summit: 0.18
        }
    }

    var wind: CGFloat {
        self == .summit ? 8 : 0
    }
}

extension OlympusPalette {
    static let iceColor = Color(uiColor: .ice)
}

struct StageDefinition: Identifiable {
    let id: Int
    let biome: Biome
    let name: String
    let blurb: String
    let sectionLength: CGFloat
    let reward: Int
    let elevations: [CGFloat]
    let gaps: [ClosedRange<CGFloat>]

    static let startX: CGFloat = 210
    static let finishRunout: CGFloat = 120
    private static let sectionCount = 5

    private var sectionDistance: CGFloat { sectionLength - Self.startX - Self.finishRunout }
    var finishX: CGFloat { Self.startX + sectionDistance * CGFloat(Self.sectionCount) }
    var length: CGFloat { finishX + Self.finishRunout }
    var distance: Int { Int((finishX - Self.startX) / 10) }

    var routeGaps: [ClosedRange<CGFloat>] {
        (0..<Self.sectionCount).flatMap { section in
            let offset = CGFloat(section) * sectionDistance
            return gaps.map { ($0.lowerBound + offset)...($0.upperBound + offset) }
        }
    }

    /// The authored section begins and ends on level ground.
    func positionInSection(_ x: CGFloat) -> CGFloat {
        guard x > Self.startX, x < finishX else { return x < finishX ? x : sectionLength }
        return Self.startX + (x - Self.startX).truncatingRemainder(dividingBy: sectionDistance)
    }
}

enum UpgradeKind: String, CaseIterable, Identifiable {
    case horses
    case axle
    case hooves
    case tank

    var id: String { rawValue }
    var maxLevel: Int { 5 }

    var title: String {
        switch self {
        case .horses: "Jet core"
        case .axle: "Axle"
        case .hooves: "Rims"
        case .tank: "Tank"
        }
    }

    var detail: String {
        switch self {
        case .horses: "A hotter jet. Raises thrust and top speed."
        case .axle: "A stiffer axle. Steadies the body over ruts."
        case .hooves: "Sharper rims. More grip on ice and cloud."
        case .tank: "A deeper tank. Holds more ambrosia."
        }
    }

    var symbol: String {
        switch self {
        case .horses: "flame.fill"
        case .axle: "arrow.up.and.down"
        case .hooves: "circle.circle"
        case .tank: "drop.fill"
        }
    }

    func cost(at level: Int) -> Int {
        [40, 80, 130, 190, 260][min(level, 4)]
    }
}

struct UpgradeLoadout: Codable, Equatable {
    var horses = 0
    var axle = 0
    var hooves = 0
    var tank = 0

    func level(of kind: UpgradeKind) -> Int {
        switch kind {
        case .horses: horses
        case .axle: axle
        case .hooves: hooves
        case .tank: tank
        }
    }

    mutating func raise(_ kind: UpgradeKind) {
        switch kind {
        case .horses: horses = min(kind.maxLevel, horses + 1)
        case .axle: axle = min(kind.maxLevel, axle + 1)
        case .hooves: hooves = min(kind.maxLevel, hooves + 1)
        case .tank: tank = min(kind.maxLevel, tank + 1)
        }
    }

}

enum StageCatalog {
    static let stages: [StageDefinition] = [
        StageDefinition(id: 0, biome: .foothills, name: "Olive Slope", blurb: "Long descents and gentle climbs through the orchards.", sectionLength: 4600, reward: 36,
                        elevations: [0, -38, 45, -74, 26, 74, -22, 42, 0], gaps: []),
        StageDefinition(id: 1, biome: .foothills, name: "Centaur Ridge", blurb: "Close-set ridges give way to a long descent.", sectionLength: 5250, reward: 44,
                        elevations: [0, 60, -36, 82, -12, 72, -58, -84, 18, 54, 0], gaps: []),
        StageDefinition(id: 2, biome: .foothills, name: "Column Road", blurb: "Broad terraces climb to the high colonnade.", sectionLength: 5900, reward: 52,
                        elevations: [0, 36, 36, 102, 102, 162, 162, 82, 82, 14, 14, 0], gaps: []),
        StageDefinition(id: 3, biome: .clouds, name: "Drift Shelf", blurb: "Build speed on long shelves before three open crossings.", sectionLength: 5400, reward: 60,
                        elevations: [0, 56, -42, -4, 66, -36, 44, -30, 0], gaps: [1140...1240, 2600...2720, 4030...4150]),
        StageDefinition(id: 4, biome: .clouds, name: "High Drift", blurb: "Linked crossings land on short, slippery shelves.", sectionLength: 6250, reward: 70,
                        elevations: [0, 66, -34, 55, -66, 82, -48, 62, -60, 42, 0], gaps: [1250...1380, 2200...2340, 3490...3630, 4400...4510, 5060...5210]),
        StageDefinition(id: 5, biome: .caverns, name: "Ember Tunnel", blurb: "Low basalt galleries alternate with short lava crossings.", sectionLength: 5850, reward: 78,
                        elevations: [0, -45, 28, -58, 59, -35, 44, -60, 30, 0], gaps: [1550...1650, 3120...3230, 4700...4820]),
        StageDefinition(id: 6, biome: .caverns, name: "Forge Vein", blurb: "Deeper bowls and staggered lava pits break up the furnace floor.", sectionLength: 6750, reward: 90,
                        elevations: [0, 38, -88, 52, -62, 70, -95, 55, -44, 80, -34, 0], gaps: [1380...1480, 2450...2570, 3730...3860, 4560...4660, 5610...5750]),
        StageDefinition(id: 7, biome: .summit, name: "Marble Gale", blurb: "Long icy climbs and exposed crests catch the wind.", sectionLength: 6300, reward: 100,
                        elevations: [0, -40, 108, 146, 18, 132, 45, -36, 120, 10, 0], gaps: []),
        StageDefinition(id: 8, biome: .summit, name: "Frozen Crown", blurb: "A high traverse, two exposed breaks and the final climb.", sectionLength: 7350, reward: 120,
                        elevations: [0, 92, 148, 42, 170, 144, -22, 116, 160, -38, 95, 0], gaps: [3100...3220, 5020...5160])
    ]

    static func stages(in biome: Biome) -> [StageDefinition] {
        stages.filter { $0.biome == biome }
    }
}
