//
//  TrackArt.swift
//  4ClimbChariot
//
//  Created by Roman on 12/6/26.
//

import SpriteKit
import UIKit

enum TrackArt {
    static let foothills = texture("OliveSlopeBackdrop")
    private static let foothillsTrack = PaintedTrack(image: UIImage(named: "OliveSlopeTrack")?.cgImage)
    private static let cloudTrack = PaintedTrack(image: UIImage(named: "CloudShelfTerrain")?.cgImage)
    private static let forgeTrack = PaintedTrack(image: UIImage(named: "ForgeTerrain")?.cgImage)
    private static let summitTrack = PaintedTrack(image: UIImage(named: "SummitTerrain")?.cgImage)
    static let clouds = texture("TrackClouds")
    static let caverns = texture("TrackCaverns")
    static let summit = texture("TrackSummit")
    static let groundMarble = texture("GroundMarble")
    static let column = texture("PropColumn")

    static func backdrop(for biome: Biome) -> SKTexture {
        switch biome {
        case .foothills: foothills
        case .clouds: clouds
        case .caverns: caverns
        case .summit: summit
        }
    }

    static func groundTexture(for biome: Biome) -> SKTexture {
        groundMarble
    }

    static func uiImage(for biome: Biome) -> UIImage {
        let name: String
        switch biome {
        case .foothills: name = "OliveSlopeBackdrop"
        case .clouds: name = "TrackClouds"
        case .caverns: name = "TrackCaverns"
        case .summit: name = "TrackSummit"
        }
        return UIImage(named: name) ?? UIImage()
    }

    static func groundFill(for biome: Biome) -> UIColor {
        switch biome {
        case .foothills:
            UIColor(red: 0.42, green: 0.34, blue: 0.24, alpha: 1)
        case .clouds:
            UIColor(red: 0.78, green: 0.84, blue: 0.92, alpha: 1)
        case .caverns:
            UIColor(red: 0.18, green: 0.12, blue: 0.12, alpha: 1)
        case .summit:
            UIColor(red: 0.82, green: 0.88, blue: 0.94, alpha: 1)
        }
    }

    static func groundStroke(for biome: Biome) -> UIColor {
        switch biome {
        case .foothills:
            UIColor(red: 0.72, green: 0.58, blue: 0.36, alpha: 0.95)
        case .summit:
            UIColor.gold.withAlphaComponent(0.9)
        case .clouds:
            UIColor.electric.withAlphaComponent(0.55)
        case .caverns:
            UIColor.lava.withAlphaComponent(0.85)
        }
    }

    static func terrain(for biome: Biome) -> PaintedTrack? {
        switch biome {
        case .foothills: foothillsTrack
        case .clouds: cloudTrack
        case .caverns: forgeTrack
        case .summit: summitTrack
        }
    }

    private static func texture(_ name: String) -> SKTexture {
        if let image = UIImage(named: name) {
            return SKTexture(image: image)
        }
        return SKTexture()
    }
}

/// Maps the painted road lip to the same terrain points used by the simulation.
struct PaintedTrack {
    private static let floor: CGFloat = -520
    private static let sliceWidth = 2
    private let slices: [UIImage]

    init?(image: CGImage?) {
        guard let image else { return nil }
        let width = image.width
        let height = image.height
        guard let context = CGContext(
            data: nil, width: width, height: height, bitsPerComponent: 8,
            bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGBitmapInfo.byteOrder32Big.rawValue | CGImageAlphaInfo.premultipliedLast.rawValue
        ), let data = context.data else { return nil }

        context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        let pixels = data.assumingMemoryBound(to: UInt8.self)
        let stride = context.bytesPerRow
        var columns: [UIImage] = []
        // Four source pixels per two scene points keeps the stonework legible.
        for x in Swift.stride(from: 0, to: width, by: 4) {
            let sliceWidth = min(4, width - x)
            let center = x + sliceWidth / 2
            guard let top = (0..<(height - 3)).first(where: { y in
                pixels[y * stride + center * 4 + 3] > 224
                    && pixels[(y + 3) * stride + center * 4 + 3] > 224
            }), let column = image.cropping(to: CGRect(x: x, y: top, width: sliceWidth, height: height - top)) else { return nil }
            columns.append(UIImage(cgImage: column))
        }
        guard !columns.isEmpty else { return nil }
        slices = columns
    }

    struct Chunk {
        let points: [CGPoint]
        let textureOrigin: Int

        var left: CGFloat { points[0].x }
        var right: CGFloat { points[points.count - 1].x }
    }

    static func chunks(along chain: [CGPoint]) -> [Chunk] {
        guard chain.count > 1 else { return [] }
        let end = chain.count - 1
        let textureOrigin = Int(chain[0].x)
        return stride(from: 0, to: end, by: 48).map { first in
            let last = min(first + 48, end)
            return Chunk(points: Array(chain[first...last]), textureOrigin: textureOrigin)
        }
    }

    func makeNode(for chunk: Chunk) -> SKSpriteNode {
        let chain = chunk.points
        let left = Int(chunk.left)
        let right = Int(chunk.right)
        let top = ceil(chain.map(\.y).max() ?? 0) + 1
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = false
        let size = CGSize(width: CGFloat(right - left), height: top - Self.floor)
        let image = UIGraphicsImageRenderer(size: size, format: format).image { renderer in
            let context = renderer.cgContext
            let clip = CGMutablePath()
            clip.move(to: CGPoint(x: 0, y: top - chain[0].y))
            for point in chain.dropFirst() {
                clip.addLine(to: CGPoint(x: point.x - chunk.left, y: top - point.y))
            }
            clip.addLine(to: CGPoint(x: size.width, y: size.height))
            clip.addLine(to: CGPoint(x: 0, y: size.height))
            clip.closeSubpath()
            context.addPath(clip)
            context.clip()

            var segment = 0
            for x in stride(from: left, to: right, by: Self.sliceWidth) {
                let width = min(Self.sliceWidth, right - x)
                // Begin a little above the clip so the sloped edge has no gaps.
                let startY = Self.height(at: CGFloat(x), along: chain, segment: &segment)
                let endY = Self.height(at: CGFloat(x + width), along: chain, segment: &segment)
                let y = top - max(startY, endY) - 1
                let period = slices.count * 2
                let column = (x - chunk.textureOrigin) / Self.sliceWidth % period
                let index = min(column, period - 1 - column)
                let rect = CGRect(x: CGFloat(x - left), y: y, width: CGFloat(width), height: size.height - y)
                context.saveGState()
                if column >= slices.count {
                    context.translateBy(x: rect.minX + rect.maxX, y: 0)
                    context.scaleBy(x: -1, y: 1)
                }
                slices[index].draw(in: rect)
                context.restoreGState()
            }
        }
        let node = SKSpriteNode(texture: SKTexture(image: image))
        node.anchorPoint = .zero
        node.position = CGPoint(x: chunk.left, y: Self.floor)
        node.size = size
        node.zPosition = 2
        return node
    }

    private static func height(at x: CGFloat, along chain: [CGPoint], segment: inout Int) -> CGFloat {
        while segment + 2 < chain.count, x > chain[segment + 1].x {
            segment += 1
        }
        let start = chain[segment]
        let end = chain[segment + 1]
        return start.y + (end.y - start.y) * (x - start.x) / (end.x - start.x)
    }
}
