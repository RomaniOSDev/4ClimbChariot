//
//  GameView.swift
//  4ClimbChariot
//
//  Created by Roman on 12/6/26.
//

import Combine
import SpriteKit
import SwiftUI

struct GameView: View {
    @EnvironmentObject private var progress: ProgressStore
    @Environment(\.dismiss) private var dismiss
    let stage: StageDefinition
    @State private var kit: RunKit?

    var body: some View {
        ZStack {
            AppBackgroundView(colors: stage.biome.sky, biome: stage.biome)
            if let kit {
                RidePlayfield(stage: stage, kit: kit) {
                    self.kit = RunKit(stage: stage, loadout: progress.upgrades)
                } onLeave: {
                    dismiss()
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .hidesTabBar()
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .navigationBar)
        .onAppear {
            if kit == nil {
                kit = RunKit(stage: stage, loadout: progress.upgrades)
            }
        }
    }
}

private struct RunKit {
    let session: DriveSession
    let scene: ChariotScene

    init(stage: StageDefinition, loadout: UpgradeLoadout) {
        let session = DriveSession()
        self.session = session
        scene = ChariotScene(stage: stage, session: session, loadout: loadout)
    }
}

private struct RidePlayfield: View {
    @EnvironmentObject private var progress: ProgressStore
    @ObservedObject var session: DriveSession
    let stage: StageDefinition
    let scene: ChariotScene
    let onRetry: () -> Void
    let onLeave: () -> Void

    init(stage: StageDefinition, kit: RunKit, onRetry: @escaping () -> Void, onLeave: @escaping () -> Void) {
        self.stage = stage
        session = kit.session
        scene = kit.scene
        self.onRetry = onRetry
        self.onLeave = onLeave
    }

    var body: some View {
        ZStack {
            SpriteView(scene: scene)
                .ignoresSafeArea()
            if session.end == nil {
                controls
            }
        }
        .overlay(alignment: .top) {
            GameHUDView(onClose: onLeave) {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(stage.name)
                            .font(.headline)
                            .foregroundStyle(OlympusPalette.marble)
                        Spacer(minLength: 6)
                        Label("\(session.collected)", systemImage: "circle.hexagongrid.fill")
                            .foregroundStyle(OlympusPalette.gold)
                    }
                    HStack(spacing: 8) {
                        fuelMeter
                        Spacer(minLength: 4)
                        Text("\(min(session.paces, stage.distance))/\(stage.distance)")
                            .accessibilityLabel("\(session.paces) of \(stage.distance) paces")
                    }
                }
                .font(.caption.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(OlympusPalette.marble)
                .padding(.trailing, 4)
            }
        }
        .overlay {
            if let end = session.end {
                result(end)
            }
        }
        .onChange(of: session.end) { _, end in
            guard let end else { return }
            progress.resolve(stage: stage, end: end)
        }
    }

    private var fuelMeter: some View {
        HStack(spacing: 6) {
            Image(systemName: "drop.fill")
                .font(.caption2)
                .foregroundStyle(OlympusPalette.gold)
            Capsule()
                .fill(Color.white.opacity(0.16))
                .frame(width: 72, height: 8)
                .overlay(alignment: .leading) {
                    Capsule()
                        .fill(session.fuelFraction < 0.25 ? OlympusPalette.lava : OlympusPalette.gold)
                        .frame(width: 72 * session.fuelFraction)
                }
        }
    }

    private var controls: some View {
        HStack {
            HoldPad(title: "Brake", symbol: "backward.fill", tint: OlympusPalette.azure) { down in
                session.brake = down
            }
            Spacer()
            HoldPad(title: "Gas", symbol: "flame.fill", tint: OlympusPalette.gold) { down in
                session.throttle = down
            }
        }
        .padding(.horizontal, 22)
        .padding(.bottom, 18)
        .frame(maxHeight: .infinity, alignment: .bottom)
    }

    private func result(_ end: RunEnd) -> some View {
        ZStack {
            Color.black.opacity(0.45).ignoresSafeArea()
            VStack(alignment: .leading, spacing: 14) {
                Text(title(for: end))
                    .font(.system(.title2, design: .serif).weight(.semibold))
                    .foregroundStyle(OlympusPalette.marble)
                Text(detail(for: end))
                    .font(.body)
                    .foregroundStyle(OlympusPalette.marble.opacity(0.9))
                    .fixedSize(horizontal: false, vertical: true)
                HStack {
                    Label("\(end.collected)", systemImage: "circle.fill")
                    if case .cleared = end.kind {
                        Label("+\(stage.reward)", systemImage: "flag.fill")
                    }
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(OlympusPalette.gold)
                Button(action: onRetry) {
                    Text("Ride again")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(BronzeButtonStyle(prominent: true))
                Button(action: onLeave) {
                    Text("Leave the path")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(BronzeButtonStyle())
            }
            .padding(20)
            .background { BronzeFrame(cut: 18) }
            .frame(maxWidth: 420)
            .padding(.horizontal, 28)
        }
    }

    private func title(for end: RunEnd) -> String {
        switch end.kind {
        case .cleared: "The flame holds"
        case .spilled: "The flame spilled"
        }
    }

    private func detail(for end: RunEnd) -> String {
        switch end.kind {
        case .cleared:
            "This belt is behind you. The coin is yours, and the next path is open."
        case .spilled(let reason):
            reason
        }
    }
}

private struct HoldPad: View {
    let title: String
    let symbol: String
    let tint: Color
    let onChange: (Bool) -> Void
    @State private var held = false

    var body: some View {
        VStack(spacing: 6) {
            ZStack {
                BronzeFrame(accent: tint, surface: held ? OlympusPalette.navy : OlympusPalette.slate, cut: 23, pressed: held)
                Image(systemName: symbol)
                    .font(.title.weight(.semibold))
                    .foregroundStyle(tint)
                    .scaleEffect(held ? 0.9 : 1)
                TouchCatcher { down in
                    held = down
                    onChange(down)
                }
            }
            .frame(width: 84, height: 76)
            Text(title)
                .font(.caption.weight(.bold))
                .foregroundStyle(OlympusPalette.marble)
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(OlympusPalette.obsidian.opacity(0.94), in: CutCorner(cut: 4))
        }
        .shadow(color: .black.opacity(0.4), radius: 7, y: 4)
    }
}

private struct TouchCatcher: UIViewRepresentable {
    var onChange: (Bool) -> Void

    func makeUIView(context: Context) -> TouchView {
        let view = TouchView()
        view.onChange = onChange
        return view
    }

    func updateUIView(_ uiView: TouchView, context: Context) {
        uiView.onChange = onChange
    }

    final class TouchView: UIView {
        var onChange: (Bool) -> Void = { _ in }
        private var active = 0

        override init(frame: CGRect) {
            super.init(frame: frame)
            isMultipleTouchEnabled = true
            backgroundColor = .clear
        }

        required init?(coder: NSCoder) {
            fatalError("init(coder:) has not been implemented")
        }

        override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
            active += touches.count
            if active == touches.count { onChange(true) }
        }

        override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
            active = max(0, active - touches.count)
            if active == 0 { onChange(false) }
        }

        override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
            active = max(0, active - touches.count)
            if active == 0 { onChange(false) }
        }
    }
}
