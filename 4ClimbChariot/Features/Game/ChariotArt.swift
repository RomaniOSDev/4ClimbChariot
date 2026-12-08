//
//  ChariotArt.swift
//  4ClimbChariot
//
//  Created by Roman on 12/6/26.
//

import SpriteKit
import UIKit

/// Painted chariot / rider sprites plus small procedural props.
enum ChariotArt {
    static let bodyImage = UIImage(named: "ChariotBody") ?? UIImage(named: "ChariotBanner") ?? render(CGSize(width: 520, height: 220), drawBodyFallback)
    static let wheelImage = UIImage(named: "ChariotWheel") ?? render(CGSize(width: 180, height: 180), drawWheelFallback)
    static let jetImage = UIImage(named: "ChariotJet") ?? render(CGSize(width: 220, height: 140), drawJetFallback)
    static let riderImage = UIImage(named: "ChariotRider") ?? render(CGSize(width: 160, height: 220), drawRiderFallback)
    static let bannerImage = UIImage(named: "StormChariot") ?? UIImage(named: "ChariotBanner") ?? bodyImage
    static let sparkImage = render(CGSize(width: 20, height: 20), drawSpark)
    static let columnImage = render(CGSize(width: 80, height: 220), drawColumn)
    static let treeImage = render(CGSize(width: 120, height: 160), drawTree)
    static let statueImage = render(CGSize(width: 120, height: 160), drawStatue)
    static let cloudImage = render(CGSize(width: 180, height: 90), drawCloud)
    static let coinImage = render(CGSize(width: 64, height: 64), drawCoin)
    static let ambrosiaImage = render(CGSize(width: 64, height: 64), drawAmbrosia)
    static let fireImage = render(CGSize(width: 64, height: 72), drawFire)

    static let body = SKTexture(image: bodyImage)
    static let wheel = SKTexture(image: wheelImage)
    static let jet = SKTexture(image: jetImage)
    static let rider = SKTexture(image: riderImage)
    static let banner = SKTexture(image: bannerImage)
    static let spark = SKTexture(image: sparkImage)
    static let column = SKTexture(image: columnImage)
    static let tree = SKTexture(image: treeImage)
    static let statue = SKTexture(image: statueImage)
    static let cloud = SKTexture(image: cloudImage)
    static let coin = SKTexture(image: coinImage)
    static let ambrosia = SKTexture(image: ambrosiaImage)
    static let fire = SKTexture(image: fireImage)

    static func sky(top: UIColor, bottom: UIColor) -> SKTexture {
        SKTexture(image: render(CGSize(width: 32, height: 128)) { ctx, canvas in
            let colors = [top.cgColor, bottom.cgColor] as CFArray
            let space = CGColorSpaceCreateDeviceRGB()
            guard let gradient = CGGradient(colorsSpace: space, colors: colors, locations: [0, 1]) else { return }
            ctx.drawLinearGradient(
                gradient,
                start: CGPoint(x: 0, y: canvas.height),
                end: .zero,
                options: []
            )
        })
    }

    private static let stormChassis = UIImage(named: "StormChassis") ?? bodyImage
    private static let stormWheel = SKTexture(image: UIImage(named: "StormWheel") ?? wheelImage)
    // Sprite anchors measured from the upper-left corner of the original artwork.
    private static let chassisHub = CGPoint(x: 410, y: 614)
    private static let farHub = CGPoint(x: 842, y: 558)
    private static let paintedRadius: CGFloat = 256
    private static let paintedNozzle = CGPoint(x: 1291, y: 402)

    static func vehicleSprite(wheelRadius: CGFloat) -> SKSpriteNode {
        let sprite = SKSpriteNode(texture: SKTexture(image: stormChassis))
        let scale = wheelRadius / paintedRadius
        sprite.size = CGSize(width: stormChassis.size.width * scale, height: stormChassis.size.height * scale)
        sprite.anchorPoint = CGPoint(
            x: chassisHub.x / stormChassis.size.width,
            y: 1 - chassisHub.y / stormChassis.size.height
        )
        return sprite
    }

    static func wheelSprite(radius: CGFloat) -> SKSpriteNode {
        let sprite = SKSpriteNode(texture: stormWheel)
        // The rim occupies 1,171 of the 1,254 source pixels.
        let diameter = 2 * radius * (1254.0 / 1171)
        sprite.size = CGSize(width: diameter, height: diameter)
        sprite.anchorPoint = CGPoint(x: 0.496, y: 0.502)
        return sprite
    }

    static func farWheelOffset(wheelRadius: CGFloat) -> CGPoint {
        offset(to: farHub, wheelRadius: wheelRadius)
    }

    static func jetNozzle(wheelRadius: CGFloat) -> CGPoint {
        offset(to: paintedNozzle, wheelRadius: wheelRadius)
    }

    private static func offset(to point: CGPoint, wheelRadius: CGFloat) -> CGPoint {
        let scale = wheelRadius / paintedRadius
        return CGPoint(x: (point.x - chassisHub.x) * scale, y: (chassisHub.y - point.y) * scale)
    }

    static func jetExhaust() -> SKEmitterNode {
        let emitter = SKEmitterNode()
        emitter.particleTexture = spark
        emitter.particleBirthRate = 0
        emitter.particleLifetime = 0.35
        emitter.particleLifetimeRange = 0.12
        emitter.particleSpeed = 240
        emitter.particleSpeedRange = 90
        emitter.emissionAngle = .pi
        emitter.emissionAngleRange = 0.45
        emitter.particleScale = 0.5
        emitter.particleScaleRange = 0.28
        emitter.particleScaleSpeed = -0.95
        emitter.particleAlphaSpeed = -2.4
        emitter.particleColor = .electric
        emitter.particleColorBlendFactor = 1
        emitter.particleColorSequence = SKKeyframeSequence(
            keyframeValues: [UIColor.electric, UIColor.gold, UIColor.white],
            times: [0, 0.45, 1]
        )
        emitter.zPosition = 8
        return emitter
    }

    static func wheelSparks() -> SKEmitterNode {
        let emitter = SKEmitterNode()
        emitter.particleTexture = spark
        emitter.particleBirthRate = 0
        emitter.particleLifetime = 0.28
        emitter.particleSpeed = 150
        emitter.particleSpeedRange = 70
        emitter.emissionAngle = .pi
        emitter.emissionAngleRange = 0.9
        emitter.particleScale = 0.32
        emitter.particleScaleSpeed = -0.55
        emitter.particleAlphaSpeed = -2.2
        emitter.particleColor = .gold
        emitter.particleColorBlendFactor = 1
        emitter.zPosition = 12
        return emitter
    }

    private nonisolated static func render(_ size: CGSize, _ draw: (CGContext, CGSize) -> Void) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 2
        format.opaque = false
        return UIGraphicsImageRenderer(size: size, format: format).image { renderer in
            draw(renderer.cgContext, size)
        }
    }

    private nonisolated static func drawBodyFallback(_ ctx: CGContext, _ size: CGSize) {
        ctx.setFillColor(UIColor.goldDeep.cgColor)
        ctx.fill(CGRect(x: 40, y: 70, width: 360, height: 110))
    }

    private nonisolated static func drawWheelFallback(_ ctx: CGContext, _ size: CGSize) {
        ctx.setFillColor(UIColor.gold.cgColor)
        ctx.fillEllipse(in: CGRect(x: 8, y: 8, width: size.width - 16, height: size.height - 16))
    }

    private nonisolated static func drawJetFallback(_ ctx: CGContext, _ size: CGSize) {
        ctx.setFillColor(UIColor.goldDeep.cgColor)
        ctx.fillEllipse(in: CGRect(x: 30, y: 28, width: 150, height: 84))
        ctx.setFillColor(UIColor.electric.cgColor)
        ctx.fillEllipse(in: CGRect(x: 96, y: 62, width: 24, height: 24))
    }

    private nonisolated static func drawRiderFallback(_ ctx: CGContext, _ size: CGSize) {
        ctx.setFillColor(UIColor.gold.cgColor)
        ctx.fillEllipse(in: CGRect(x: 50, y: 20, width: 60, height: 60))
    }

    private nonisolated static func drawSpark(_ ctx: CGContext, _ size: CGSize) {
        ctx.setFillColor(UIColor.electric.cgColor)
        ctx.fillEllipse(in: CGRect(x: 2, y: 2, width: 16, height: 16))
        ctx.setFillColor(UIColor.white.cgColor)
        ctx.fillEllipse(in: CGRect(x: 6, y: 6, width: 8, height: 8))
    }

    private nonisolated static func drawColumn(_ ctx: CGContext, _ size: CGSize) {
        ctx.setFillColor(UIColor.marble.cgColor)
        ctx.fill(CGRect(x: 18, y: 16, width: 44, height: size.height - 36))
        ctx.setFillColor(UIColor.marbleDeep.cgColor)
        ctx.fill(CGRect(x: 8, y: size.height - 28, width: 64, height: 16))
        ctx.fill(CGRect(x: 10, y: 6, width: 60, height: 18))
        ctx.setStrokeColor(UIColor.gold.withAlphaComponent(0.85).cgColor)
        ctx.setLineWidth(2)
        ctx.stroke(CGRect(x: 18, y: 16, width: 44, height: size.height - 36))
    }

    private nonisolated static func drawTree(_ ctx: CGContext, _ size: CGSize) {
        ctx.setFillColor(UIColor.soil.cgColor)
        ctx.fill(CGRect(x: 54, y: 0, width: 12, height: 70))
        ctx.setFillColor(UIColor.olive.cgColor)
        ctx.fillEllipse(in: CGRect(x: 24, y: 48, width: 72, height: 56))
        ctx.setFillColor(UIColor.olive.withAlphaComponent(0.85).cgColor)
        ctx.fillEllipse(in: CGRect(x: 36, y: 78, width: 52, height: 44))
    }

    private nonisolated static func drawStatue(_ ctx: CGContext, _ size: CGSize) {
        ctx.setFillColor(UIColor.marbleDeep.cgColor)
        ctx.fillEllipse(in: CGRect(x: 18, y: 28, width: 70, height: 36))
        ctx.fillEllipse(in: CGRect(x: 70, y: 70, width: 28, height: 24))
    }

    private nonisolated static func drawCloud(_ ctx: CGContext, _ size: CGSize) {
        ctx.setFillColor(UIColor.white.withAlphaComponent(0.92).cgColor)
        ctx.fillEllipse(in: CGRect(x: 16, y: 16, width: 70, height: 48))
        ctx.fillEllipse(in: CGRect(x: 52, y: 28, width: 90, height: 50))
        ctx.fillEllipse(in: CGRect(x: 96, y: 18, width: 64, height: 42))
    }

    private nonisolated static func drawCoin(_ ctx: CGContext, _ size: CGSize) {
        ctx.setFillColor(UIColor.goldDeep.cgColor)
        ctx.fillEllipse(in: CGRect(x: 4, y: 4, width: 56, height: 56))
        ctx.setFillColor(UIColor.gold.cgColor)
        ctx.fillEllipse(in: CGRect(x: 10, y: 10, width: 44, height: 44))
        ctx.setStrokeColor(UIColor.electric.cgColor)
        ctx.setLineWidth(2)
        ctx.strokeEllipse(in: CGRect(x: 16, y: 16, width: 32, height: 32))
    }

    private nonisolated static func drawAmbrosia(_ ctx: CGContext, _ size: CGSize) {
        ctx.setFillColor(UIColor.dusk.cgColor)
        ctx.fillEllipse(in: CGRect(x: 8, y: 8, width: 48, height: 48))
        ctx.setFillColor(UIColor.electric.cgColor)
        ctx.fillEllipse(in: CGRect(x: 22, y: 22, width: 20, height: 20))
        ctx.setStrokeColor(UIColor.gold.cgColor)
        ctx.setLineWidth(3)
        ctx.strokeEllipse(in: CGRect(x: 8, y: 8, width: 48, height: 48))
    }

    private nonisolated static func drawFire(_ ctx: CGContext, _ size: CGSize) {
        ctx.setFillColor(UIColor.lava.cgColor)
        ctx.move(to: CGPoint(x: 32, y: 68))
        ctx.addQuadCurve(to: CGPoint(x: 32, y: 8), control: CGPoint(x: 64, y: 40))
        ctx.addQuadCurve(to: CGPoint(x: 32, y: 68), control: CGPoint(x: 0, y: 40))
        ctx.fillPath()
        ctx.setFillColor(UIColor.electric.cgColor)
        ctx.move(to: CGPoint(x: 32, y: 52))
        ctx.addQuadCurve(to: CGPoint(x: 32, y: 20), control: CGPoint(x: 50, y: 36))
        ctx.addQuadCurve(to: CGPoint(x: 32, y: 52), control: CGPoint(x: 16, y: 36))
        ctx.fillPath()
    }
}
