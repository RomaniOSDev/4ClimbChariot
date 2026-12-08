//
//  ChariotScene.swift
//  4ClimbChariot
//
//  Created by Roman on 12/6/26.
//

import SpriteKit
import UIKit

/// SpriteKit view of Enduro Mudgate's BikeSim, with a gold jet-chariot.
final class ChariotScene: SKScene, SKPhysicsContactDelegate {
    private let stage: StageDefinition
    private let session: DriveSession
    private let loadout: UpgradeLoadout
    private let config: BikeConfig
    private let sim: BikeSim
    private var map: TerrainMap?
    private let chassis = SKNode()
    private let rearHub = SKNode()
    private let vehicleArt: SKSpriteNode
    private let nearWheel: SKSpriteNode
    private let farWheel: SKSpriteNode
    private let farAxle = SKNode()
    private let farWheelOffset: CGPoint
    private let nozzleOffset: CGPoint
    private var jetExhaust: SKEmitterNode?
    private let wheelSparks = ChariotArt.wheelSparks()
    private var gasPedal = PedalRamp.throttle()
    private var brakePedal = PedalRamp.brake()
    private var leanSmoothed = 0.0
    private var accumulator: TimeInterval = 0
    private let fixedDt: TimeInterval = 1.0 / 120.0
    private var previous: BikeState
    private var pose: BikeState
    private var fuel: CGFloat = 1
    private var maxFuel: CGFloat = 1
    private var pocket = 0
    private var ended = false
    private var wasAirborne = false
    private var windForce = 0.0
    private let sky = SKSpriteNode()
    private var trackArt: PaintedTrack?
    private var trackChunks: [PaintedTrack.Chunk] = []
    private var visibleTrack: [Int: SKSpriteNode] = [:]
    private let backdrop = SKSpriteNode()
    private let pickupLayer = SKNode()
    private let launchX = StageDefinition.startX

    init(stage: StageDefinition, session: DriveSession, loadout: UpgradeLoadout) {
        self.stage = stage
        self.session = session
        self.loadout = loadout
        let config = ChariotConfig.make(loadout: loadout)
        self.config = config
        let ppm = config.pixelsPerMeter
        let wheelRadius = CGFloat(config.rearRadius * ppm)
        vehicleArt = ChariotArt.vehicleSprite(wheelRadius: wheelRadius)
        nearWheel = ChariotArt.wheelSprite(radius: wheelRadius)
        farWheel = ChariotArt.wheelSprite(radius: CGFloat(config.frontRadius * ppm) * 0.86)
        farWheelOffset = ChariotArt.farWheelOffset(wheelRadius: wheelRadius)
        nozzleOffset = ChariotArt.jetNozzle(wheelRadius: wheelRadius)
        let ground: (Double) -> Double = { xMeters in
            Double(TerrainBuilder.heightPixels(at: CGFloat(xMeters * ppm), stage: stage)) / ppm
        }
        let startX = Double(launchX) / ppm
        let state = BikeState.atRest(on: ground, config: config, x: startX)
        sim = BikeSim(config: config, state: state, groundHeight: ground)
        sim.hasGround = { x in !TerrainBuilder.isGap(CGFloat(x * ppm), stage: stage) }
        sim.surface = { _ in
            ChariotConfig.surface(for: stage.biome, gripBonus: Double(loadout.hooves) * 0.14)
        }
        previous = state
        pose = state
        super.init(size: CGSize(width: 390, height: 844))
        scaleMode = .resizeFill
        backgroundColor = Self.horizon(for: stage.biome)
        fuel = ChariotConfig.fuelCapacity(loadout: loadout) + (stage.sectionLength - 2600) * 0.045
        maxFuel = fuel
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func didMove(to view: SKView) {
        guard map == nil else { return }
        view.isMultipleTouchEnabled = true
        physicsWorld.gravity = .zero
        physicsWorld.contactDelegate = self
        RideHaptics.prepare()

        let built = TerrainBuilder.build(stage)
        map = built
        installCamera()
        trackArt = TrackArt.terrain(for: stage.biome)
        drawGround(built.ground, fill: stage.biome.ground)
        drawGround(built.cliffs, fill: stage.biome.cliff)
        drawRoof(built.ceiling)
        drawHazards(built.hazards)
        drawProps(built.props)
        drawPickups(built.pickups)
        drawFinish(built)
        assembleVehicle()
        syncSprites()
        follow(immediate: true)
    }

    override func didChangeSize(_ oldSize: CGSize) {
        layoutBackdrop()
        if map != nil { follow(immediate: true) }
    }

    override func update(_ currentTime: TimeInterval) {
        guard !ended else { return }
        let frameDt = min(1.0 / 30.0, max(1.0 / 120.0, currentTime - (userData?["t"] as? TimeInterval ?? currentTime)))
        userData = userData ?? NSMutableDictionary()
        userData?["t"] = currentTime

        drive(frameDt: frameDt)
        follow()
        publish()
        checkHazards()
    }

    func didBegin(_ contact: SKPhysicsContact) {
        guard !ended else { return }
        let pair = contact.bodyA.categoryBitMask | contact.bodyB.categoryBitMask
        if pair & PhysicsMask.finish != 0 {
            clear()
        }
        gather(contact)
    }

    private func drive(frameDt: TimeInterval) {
        let throttleHeld = session.throttle && !session.brake && fuel > 0
        let brakeHeld = session.brake
        gasPedal.update(toward: throttleHeld ? 1 : 0, dt: frameDt)
        brakePedal.update(toward: brakeHeld ? 1 : 0, dt: frameDt)
        leanSmoothed += (brakePedal.value - gasPedal.value - leanSmoothed) * min(1, frameDt / 0.2)

        var input = BikeInput()
        input.throttle = gasPedal.value
        input.brakeFront = brakePedal.value * 0.72
        input.brakeRear = brakePedal.value * 0.28
        input.riderLean = leanSmoothed

        if stage.biome == .summit, sim.isAirborne {
            windForce = sin(currentTime * 1.4) * (stage.id == 8 ? 3.2 : 2.2)
            sim.state.vx += windForce * frameDt * 0.35
        }

        accumulator += frameDt
        var steps = 0
        while accumulator >= fixedDt, steps < 4 {
            previous = sim.state
            sim.step(input: input, dt: fixedDt)
            accumulator -= fixedDt
            steps += 1
        }
        if steps == 4 {
            accumulator = 0
            previous = sim.state
        }
        pose = previous.blended(toward: sim.state, by: accumulator / fixedDt)
        syncSprites()
        updateEffects(throttle: gasPedal.value)
        updateHaptics()

        if gasPedal.value > 0.05, fuel > 0 {
            fuel = max(0, fuel - CGFloat(10 + gasPedal.value * 14) * CGFloat(frameDt))
        }

        if sim.crashed {
            spill("The rider hit the ground.")
        }
        if pose.y * config.pixelsPerMeter < -220 {
            spill("The chariot fell from the path.")
        }
    }

    private var currentTime: TimeInterval {
        (userData?["t"] as? TimeInterval) ?? 0
    }

    private func updateEffects(throttle: Double) {
        jetExhaust?.particleBirthRate = CGFloat(throttle * 220)
        wheelSparks.particleBirthRate = throttle > 0.15 && sim.rearGrounded ? 120 : 0
        wheelSparks.position = CGPoint(
            x: rearHub.position.x,
            y: rearHub.position.y - config.rearRadius * config.pixelsPerMeter
        )
        if let exhaust = jetExhaust {
            exhaust.position = vehicleArt.convert(nozzleOffset, to: self)
            exhaust.emissionAngle = .pi + CGFloat(pose.angle)
        }
    }

    private func updateHaptics() {
        let airborne = sim.isAirborne
        if wasAirborne, !airborne {
            RideHaptics.landed()
        } else if !wasAirborne, airborne {
            RideHaptics.lifted()
        }
        wasAirborne = airborne
    }

    private func follow(immediate: Bool = false) {
        guard let camera else { return }
        let ppm = config.pixelsPerMeter
        let lookAhead = min(40, size.width * 0.10)
        let aim = CGPoint(x: pose.x * ppm + lookAhead, y: max(pose.y * ppm + 28, size.height * 0.38))
        if immediate {
            camera.position = aim
        } else {
            camera.position.x += (aim.x - camera.position.x) * 0.18
            camera.position.y += (aim.y - camera.position.y) * 0.12
        }

        let progress = min(1, max(0, (camera.position.x - launchX) / max(1, stage.length - launchX)))
        let horizontalRoom = max(0, backdrop.size.width - size.width)
        backdrop.position.x = horizontalRoom * (0.42 - 0.84 * progress)
        updateVisibleTrack(center: camera.position.x)
    }

    private func publish() {
        let fraction = max(0, fuel / max(1, maxFuel))
        if abs(fraction - session.fuelFraction) > 0.01 {
            session.fuelFraction = fraction
        }
        let paces = Int(max(0, pose.x * config.pixelsPerMeter - launchX) / 10)
        if paces != session.paces { session.paces = paces }
        if pocket != session.collected { session.collected = pocket }
    }

    private func checkHazards() {
        guard let map, !ended else { return }
        let ppm = config.pixelsPerMeter
        let x = CGFloat(pose.x * ppm)
        let y = CGFloat(pose.y * ppm)
        for hazard in map.hazards where hazard.contains(CGPoint(x: x, y: y - 20)) {
            spill("The flame fell into the lava.")
            return
        }
    }

    private func spill(_ reason: String) {
        guard !ended else { return }
        ended = true
        isPaused = true
        RideHaptics.struck()
        session.collected = pocket
        session.end = RunEnd(kind: .spilled(reason), collected: pocket, token: UUID().uuidString)
    }

    private func clear() {
        guard !ended else { return }
        ended = true
        isPaused = true
        RideHaptics.landed()
        session.paces = stage.distance
        session.collected = pocket
        session.end = RunEnd(kind: .cleared, collected: pocket, token: UUID().uuidString)
    }

    private func gather(_ contact: SKPhysicsContact) {
        for node in [contact.bodyA.node, contact.bodyB.node] {
            guard let node, node.parent != nil, let kind = node.userData?["kind"] as? String else { continue }
            node.removeFromParent()
            switch kind {
            case "coin":
                pocket += 1
            case "ambrosia":
                fuel = min(maxFuel, fuel + 36)
            case "fire":
                fuel = min(maxFuel, fuel + 52)
            default:
                break
            }
        }
    }

    private func assembleVehicle() {
        addChild(chassis)
        addChild(rearHub)
        vehicleArt.zPosition = 20
        rearHub.addChild(vehicleArt)
        nearWheel.zPosition = 22
        rearHub.addChild(nearWheel)
        // The far wheel is seen through the perspective of the painted chassis.
        farAxle.position = farWheelOffset
        farAxle.xScale = 0.88
        farAxle.zPosition = -1
        farAxle.addChild(farWheel)
        vehicleArt.addChild(farAxle)

        let exhaust = ChariotArt.jetExhaust()
        exhaust.targetNode = self
        addChild(exhaust)
        jetExhaust = exhaust

        wheelSparks.targetNode = self
        addChild(wheelSparks)

        let sensor = SKPhysicsBody(circleOfRadius: 22)
        sensor.isDynamic = true
        sensor.affectedByGravity = false
        sensor.allowsRotation = false
        sensor.categoryBitMask = PhysicsMask.chassis
        sensor.collisionBitMask = 0
        sensor.contactTestBitMask = PhysicsMask.pickup | PhysicsMask.finish | PhysicsMask.hazard
        chassis.physicsBody = sensor
    }

    private func syncSprites() {
        let ppm = config.pixelsPerMeter
        chassis.position = CGPoint(x: pose.x * ppm, y: pose.y * ppm)
        chassis.zRotation = CGFloat(pose.angle)
        chassis.physicsBody?.velocity = .zero

        let rear = sim.hubWorld(rear: true, in: pose)
        rearHub.position = CGPoint(x: rear.x * ppm, y: rear.y * ppm)
        vehicleArt.zRotation = CGFloat(pose.angle)
        nearWheel.zRotation = -CGFloat(pose.rearSpin)
        farWheel.zRotation = -CGFloat(pose.frontSpin) - vehicleArt.zRotation
        farAxle.position.y = farWheelOffset.y + CGFloat((pose.frontTravel - pose.rearTravel) * ppm) * 0.5
    }

    private func installCamera() {
        let camera = SKCameraNode()
        self.camera = camera
        addChild(camera)

        let colors = Self.skyPair(for: stage.biome)
        sky.texture = ChariotArt.sky(top: colors.0, bottom: colors.1)
        sky.size = size
        sky.zPosition = -40
        camera.addChild(sky)

        backdrop.texture = TrackArt.backdrop(for: stage.biome)
        backdrop.zPosition = -35
        backdrop.alpha = stage.biome == .caverns ? 0.95 : 1
        camera.addChild(backdrop)
        layoutBackdrop()

        addChild(pickupLayer)
    }

    private func layoutBackdrop() {
        sky.size = size
        guard let textureSize = backdrop.texture?.size(), textureSize.width > 0, textureSize.height > 0 else { return }
        let scale = max(size.width / textureSize.width, size.height / textureSize.height)
        backdrop.size = CGSize(width: textureSize.width * scale, height: textureSize.height * scale)
    }

    private func updateVisibleTrack(center: CGFloat) {
        guard let trackArt else { return }
        let preload = size.width / 2 + 500
        let retain = preload + 500
        for (index, chunk) in trackChunks.enumerated() {
            if let node = visibleTrack[index] {
                if chunk.right < center - retain || chunk.left > center + retain {
                    node.removeFromParent()
                    visibleTrack.removeValue(forKey: index)
                }
            } else if chunk.right >= center - preload, chunk.left <= center + preload {
                let node = trackArt.makeNode(for: chunk)
                addChild(node)
                visibleTrack[index] = node
            }
        }
    }

    private func drawGround(_ chains: [[CGPoint]], fill: UIColor) {
        if trackArt != nil {
            for chain in chains where chain.count > 1 {
                var points = chain
                if let first = chain.first, first.x == 0 {
                    points.insert(CGPoint(x: -1_000, y: first.y), at: 0)
                }
                if let last = chain.last, last.x == stage.length {
                    points.append(CGPoint(x: last.x + 1_000, y: last.y))
                }
                trackChunks.append(contentsOf: PaintedTrack.chunks(along: points))
            }
            return
        }

        let stroke = TrackArt.groundStroke(for: stage.biome)
        let groundTex = TrackArt.groundTexture(for: stage.biome)
        for chain in chains where chain.count > 1 {
            let edge = CGMutablePath()
            edge.move(to: chain[0])
            for point in chain.dropFirst() { edge.addLine(to: point) }
            let fillPath = CGMutablePath()
            fillPath.addPath(edge)
            fillPath.addLine(to: CGPoint(x: chain[chain.count - 1].x, y: -520))
            fillPath.addLine(to: CGPoint(x: chain[0].x, y: -520))
            fillPath.closeSubpath()
            let slab = SKShapeNode(path: fillPath)
            slab.fillColor = fill
            slab.fillTexture = groundTex
            slab.lineWidth = 0
            slab.zPosition = 2
            addChild(slab)

            let crest = SKShapeNode(path: edge)
            crest.strokeColor = stroke
            crest.lineWidth = 2
            crest.glowWidth = stage.biome == .caverns ? 2 : 1
            crest.zPosition = 3
            addChild(crest)
        }
    }

    private func drawRoof(_ chains: [[CGPoint]]) {
        for chunk in chains.flatMap(PaintedTrack.chunks(along:)) {
            let chain = chunk.points
            let edge = CGMutablePath()
            edge.move(to: chain[0])
            for point in chain.dropFirst() { edge.addLine(to: point) }
            let upper = CGMutablePath()
            upper.addPath(edge)
            upper.addLine(to: CGPoint(x: chain[chain.count - 1].x, y: 1_600))
            upper.addLine(to: CGPoint(x: chain[0].x, y: 1_600))
            upper.closeSubpath()
            let rock = SKShapeNode(path: upper)
            rock.fillColor = UIColor(red: 0.07, green: 0.05, blue: 0.065, alpha: 0.48)
            rock.lineWidth = 0
            rock.zPosition = -18
            addChild(rock)

        }
    }

    private func drawHazards(_ rects: [CGRect]) {
        for rect in rects {
            let pool = SKShapeNode(rect: rect, cornerRadius: 8)
            pool.fillColor = UIColor.lava.withAlphaComponent(0.9)
            pool.strokeColor = UIColor.gold
            pool.lineWidth = 2
            pool.zPosition = 1
            addChild(pool)
        }
    }

    private func drawProps(_ props: [PropSpawn]) {
        for prop in props where prop.kind != .cloud {
            let sprite = SKSpriteNode(texture: texture(for: prop.kind))
            switch prop.kind {
            case .tree:
                sprite.size = CGSize(width: 54, height: 72)
                sprite.position = CGPoint(x: prop.position.x, y: prop.position.y + 36)
            case .column:
                sprite.size = CGSize(width: 42, height: 118)
                sprite.position = CGPoint(x: prop.position.x, y: prop.position.y + 58)
            case .statue:
                sprite.size = CGSize(width: 52, height: 70)
                sprite.position = CGPoint(x: prop.position.x, y: prop.position.y + 34)
            case .cloud:
                sprite.size = CGSize(width: 100, height: 50)
                sprite.position = CGPoint(x: prop.position.x, y: prop.position.y + 140)
                sprite.alpha = 0.85
            }
            sprite.zPosition = prop.kind == .cloud ? 0 : 3
            addChild(sprite)
        }
    }

    private func drawPickups(_ pickups: [PickupSpawn]) {
        for pickup in pickups {
            let holder = SKNode()
            holder.position = pickup.position
            holder.zPosition = 8
            let kind: String
            let texture: SKTexture
            switch pickup.kind {
            case .coin:
                kind = "coin"
                texture = ChariotArt.coin
            case .ambrosia:
                kind = "ambrosia"
                texture = ChariotArt.ambrosia
            case .fire:
                kind = "fire"
                texture = ChariotArt.fire
            }
            holder.userData = ["kind": kind]
            let icon = SKSpriteNode(texture: texture)
            icon.size = CGSize(width: 28, height: 28)
            icon.run(.repeatForever(.sequence([
                .moveBy(x: 0, y: 7, duration: 0.75),
                .moveBy(x: 0, y: -7, duration: 0.75)
            ])))
            holder.addChild(icon)
            let sensor = SKPhysicsBody(circleOfRadius: 16)
            sensor.isDynamic = false
            sensor.categoryBitMask = PhysicsMask.pickup
            sensor.collisionBitMask = 0
            sensor.contactTestBitMask = PhysicsMask.chassis
            holder.physicsBody = sensor
            pickupLayer.addChild(holder)
        }
    }

    private func drawFinish(_ map: TerrainMap) {
        let ground = TerrainBuilder.heightPixels(at: map.finishX, stage: stage)
        let post = SKSpriteNode(texture: ChariotArt.column)
        post.size = CGSize(width: 28, height: 120)
        post.position = CGPoint(x: map.finishX, y: ground + 60)
        post.zPosition = 6
        addChild(post)
        let flame = SKSpriteNode(texture: ChariotArt.fire)
        flame.size = CGSize(width: 28, height: 36)
        flame.position = CGPoint(x: map.finishX, y: ground + 128)
        flame.zPosition = 7
        flame.run(.repeatForever(.sequence([
            .scale(to: 1.08, duration: 0.25),
            .scale(to: 0.92, duration: 0.25)
        ])))
        addChild(flame)
        let gate = SKNode()
        gate.position = CGPoint(x: map.finishX, y: ground + 80)
        let sensor = SKPhysicsBody(rectangleOf: CGSize(width: 24, height: 170))
        sensor.isDynamic = false
        sensor.categoryBitMask = PhysicsMask.finish
        sensor.collisionBitMask = 0
        sensor.contactTestBitMask = PhysicsMask.chassis
        gate.physicsBody = sensor
        addChild(gate)
    }

    private func texture(for kind: PropSpawn.Kind) -> SKTexture {
        switch kind {
        case .tree: ChariotArt.tree
        case .column: TrackArt.column
        case .statue: ChariotArt.statue
        case .cloud: ChariotArt.cloud
        }
    }

    private static func skyPair(for biome: Biome) -> (UIColor, UIColor) {
        switch biome {
        case .foothills: (.navy, .azure)
        case .clouds: (.azureDeep, .white)
        case .caverns: (.duskDeep, UIColor(red: 0.42, green: 0.12, blue: 0.1, alpha: 1))
        case .summit: (.navy, .ice)
        }
    }

    private static func horizon(for biome: Biome) -> UIColor {
        skyPair(for: biome).0
    }
}
