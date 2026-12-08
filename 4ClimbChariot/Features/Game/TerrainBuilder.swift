//
//  TerrainBuilder.swift
//  4ClimbChariot
//
//  Created by Roman on 12/6/26.
//

import CoreGraphics

struct PickupSpawn {
    enum Kind {
        case coin
        case ambrosia
        case fire
    }

    var kind: Kind
    var position: CGPoint
}

struct PropSpawn {
    enum Kind {
        case tree
        case column
        case statue
        case cloud
    }

    var kind: Kind
    var position: CGPoint
}

struct TerrainMap {
    var ground: [[CGPoint]]
    var cliffs: [[CGPoint]]
    var ceiling: [[CGPoint]]
    var hazards: [CGRect]
    var pickups: [PickupSpawn]
    var props: [PropSpawn]
    var finishX: CGFloat
    var wind: CGFloat
    var friction: CGFloat
}

enum TerrainBuilder {
    private static let sampleStep: CGFloat = 10
    /// Continuous ground height in scene pixels, with gaps as deep pits for the BikeSim.
    static func heightPixels(at x: CGFloat, stage: StageDefinition) -> CGFloat {
        let base: CGFloat = 240
        if isGap(x, stage: stage) { return -420 }
        let left = floor(x / sampleStep) * sampleStep
        let start = height(left, stage: stage, base: base)
        let end = height(left + sampleStep, stage: stage, base: base)
        return start + (end - start) * (x - left) / sampleStep
    }

    static func build(_ stage: StageDefinition) -> TerrainMap {
        let base: CGFloat = 240
        let samples = samples(for: stage, base: base)
        var ground: [[CGPoint]] = []
        var cliffs: [[CGPoint]] = []
        var currentGround: [CGPoint] = []
        var currentCliff: [CGPoint] = []
        var onCliff = false

        func flushGround() {
            if currentGround.count > 1 { ground.append(currentGround) }
            currentGround = []
        }

        func flushCliff() {
            if currentCliff.count > 1 { cliffs.append(currentCliff) }
            currentCliff = []
        }

        for index in samples.indices {
            let sample = samples[index]
            if sample.gap {
                flushGround()
                flushCliff()
                onCliff = false
                continue
            }
            let steep: Bool
            if stage.biome == .foothills {
                steep = false
            } else if index > 0, !samples[index - 1].gap {
                let previous = samples[index - 1].point
                let rise = abs(sample.point.y - previous.y)
                let run = max(1, abs(sample.point.x - previous.x))
                steep = rise / run > 1.15
            } else {
                steep = false
            }
            if steep != onCliff {
                if steep {
                    flushGround()
                    currentCliff = currentGround.isEmpty ? [sample.point] : []
                    if let last = samples[safe: index - 1], !last.gap {
                        currentCliff = [last.point, sample.point]
                    } else {
                        currentCliff = [sample.point]
                    }
                } else {
                    if let last = currentCliff.last {
                        currentGround = [last, sample.point]
                    } else {
                        currentGround = [sample.point]
                    }
                    flushCliff()
                }
                onCliff = steep
            } else if steep {
                currentCliff.append(sample.point)
            } else {
                currentGround.append(sample.point)
            }
        }
        flushGround()
        flushCliff()

        let hazards = lava(stage: stage)
        let ceiling = roof(samples: samples, stage: stage)
        return TerrainMap(
            ground: ground,
            cliffs: cliffs,
            ceiling: ceiling,
            hazards: hazards,
            pickups: pickups(samples: samples, stage: stage),
            props: props(samples: samples, stage: stage),
            finishX: stage.finishX,
            wind: stage.biome.wind,
            friction: stage.biome.wheelFriction
        )
    }

    static func surfaceY(at x: CGFloat, in map: TerrainMap) -> CGFloat? {
        let chains = map.ground + map.cliffs
        for chain in chains {
            guard let first = chain.first, let last = chain.last, x >= first.x, x <= last.x else { continue }
            for index in 1..<chain.count {
                let a = chain[index - 1]
                let b = chain[index]
                if x >= min(a.x, b.x), x <= max(a.x, b.x) {
                    let span = max(0.001, b.x - a.x)
                    let t = (x - a.x) / span
                    return a.y + (b.y - a.y) * t
                }
            }
        }
        return nil
    }

    private struct Sample {
        var point: CGPoint
        var gap: Bool
    }

    private static func samples(for stage: StageDefinition, base: CGFloat) -> [Sample] {
        let regular = stride(from: CGFloat.zero, through: stage.length, by: sampleStep)
        let edges = stage.routeGaps.flatMap { [$0.lowerBound, $0.upperBound] }
        return Set(Array(regular) + edges + [stage.length]).sorted().map { x in
            Sample(point: CGPoint(x: x, y: height(x, stage: stage, base: base)), gap: isGap(x, stage: stage))
        }
    }

    private static func height(_ routeX: CGFloat, stage: StageDefinition, base: CGFloat) -> CGFloat {
        let x = stage.positionInSection(routeX)
        let natural = profile(x, stage: stage, base: base)
        for gap in stage.gaps {
            let fromLip = x - gap.lowerBound
            let fromLanding = x - gap.upperBound
            if fromLip >= -170, fromLip <= 0 {
                let launch = profile(gap.lowerBound, stage: stage, base: base) + 18 + fromLip * 0.19
                let t = (fromLip + 170) / 170
                return natural + (launch - natural) * t * t * (3 - 2 * t)
            }
            if fromLanding >= 0, fromLanding <= 240 {
                let ceiling = profile(gap.lowerBound, stage: stage, base: base) - 25
                let landing = min(profile(gap.upperBound, stage: stage, base: base), ceiling) + fromLanding * 0.06
                let t = 1 - fromLanding / 240
                return natural + (landing - natural) * t * t * (3 - 2 * t)
            }
        }
        return natural
    }

    private static func profile(_ x: CGFloat, stage: StageDefinition, base: CGFloat) -> CGFloat {
        let first: CGFloat = 420
        let last = stage.sectionLength - 260
        guard x > first, x < last else { return base }
        let count = stage.elevations.count - 1
        let index = (x - first) / (last - first) * CGFloat(count)
        let left = min(count - 1, Int(index))
        let fraction = index - CGFloat(left)
        let blend = (1 - cos(.pi * fraction)) / 2
        let rise = stage.elevations[left] + (stage.elevations[left + 1] - stage.elevations[left]) * blend
        return base + rise
    }

    static func isGap(_ x: CGFloat, stage: StageDefinition) -> Bool {
        let position = stage.positionInSection(x)
        return stage.gaps.contains { position > $0.lowerBound && position < $0.upperBound }
    }

    private static func lava(stage: StageDefinition) -> [CGRect] {
        guard stage.biome == .caverns else { return [] }
        return stage.routeGaps.map { gap in
            let lip = min(height(gap.lowerBound, stage: stage, base: 240), height(gap.upperBound, stage: stage, base: 240))
            return CGRect(x: gap.lowerBound, y: -160, width: gap.upperBound - gap.lowerBound, height: lip + 108)
        }
    }

    private static func roof(samples: [Sample], stage: StageDefinition) -> [[CGPoint]] {
        guard stage.biome == .caverns else { return [] }
        let lift: CGFloat = stage.id == 6 ? 230 : 285
        return [samples.map { sample in
            CGPoint(x: sample.point.x, y: sample.point.y + lift + sin(sample.point.x / 260) * 22 + cos(sample.point.x / 66) * 10)
        }]
    }

    private static func pickups(samples: [Sample], stage: StageDefinition) -> [PickupSpawn] {
        let solid = samples.filter { !$0.gap && $0.point.x >= 520 && $0.point.x < stage.length - 250 }
        var previousX: CGFloat = 220
        var nextFuelX: CGFloat = 850
        var items: [PickupSpawn] = []
        for sample in solid where sample.point.x - previousX >= 180 {
            let x = sample.point.x
            // Put support on solid ground with room to settle after a crossing.
            let position = stage.positionInSection(x)
            guard !stage.gaps.contains(where: { position > $0.lowerBound - 55 && position < $0.upperBound + 90 }) else { continue }
            let kind: PickupSpawn.Kind
            if x >= nextFuelX {
                kind = stage.biome == .caverns ? .fire : .ambrosia
                nextFuelX = x + 730
            } else {
                kind = .coin
            }
            items.append(PickupSpawn(kind: kind, position: CGPoint(x: x, y: sample.point.y + 49)))
            previousX = x
        }
        return items
    }

    private static func props(samples: [Sample], stage: StageDefinition) -> [PropSpawn] {
        var items: [PropSpawn] = []
        for sample in samples where !sample.gap {
            let marker = Int(sample.point.x)
            guard marker > 300, marker < Int(stage.length) - 200, marker % 220 < 18 else { continue }
            let kind: PropSpawn.Kind
            switch stage.biome {
            case .foothills:
                guard stage.id == 2, (marker / 220) % 3 == 0 else { continue }
                kind = .column
            case .clouds:
                kind = (marker / 220) % 2 == 0 ? .cloud : .column
            case .caverns:
                kind = .column
            case .summit:
                kind = (marker / 220) % 2 == 0 ? .column : .cloud
            }
            items.append(PropSpawn(kind: kind, position: CGPoint(x: sample.point.x, y: sample.point.y)))

        }
        return items
    }
}

private extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
