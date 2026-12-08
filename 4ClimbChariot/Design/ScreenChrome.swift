//
//  ScreenChrome.swift
//  4ClimbChariot
//
//  Created by Roman on 12/6/26.
//

import Combine
import SwiftUI

enum AppTab: Hashable {
    case ascent
    case belts
    case forge

    var title: String {
        switch self {
        case .ascent: "Ascent"
        case .belts: "Belts"
        case .forge: "Forge"
        }
    }

    var symbol: String {
        switch self {
        case .ascent: "flame.fill"
        case .belts: "mountain.2.fill"
        case .forge: "hammer.fill"
        }
    }
}

final class TabVisibility: ObservableObject {
    @Published var hiddenCount = 0
    var isHidden: Bool { hiddenCount > 0 }
}

private struct TabSelectionKey: EnvironmentKey {
    static let defaultValue: Binding<AppTab>? = nil
}

extension EnvironmentValues {
    var tabSelection: Binding<AppTab>? {
        get { self[TabSelectionKey.self] }
        set { self[TabSelectionKey.self] = newValue }
    }
}

extension View {
    func clearScrollBackground() -> some View {
        scrollContentBackground(.hidden)
            .background(Color.clear)
    }

    func transparentScreenChrome() -> some View {
        background(Color.clear)
    }

    func hidesTabBar() -> some View {
        modifier(HideTabBarModifier())
    }
}

struct HideTabBarModifier: ViewModifier {
    @EnvironmentObject private var tabs: TabVisibility
    @State private var held = false

    func body(content: Content) -> some View {
        content
            .onAppear {
                guard !held else { return }
                held = true
                tabs.hiddenCount += 1
            }
            .onDisappear {
                guard held else { return }
                held = false
                tabs.hiddenCount = max(0, tabs.hiddenCount - 1)
            }
    }
}

struct AppBackgroundView: View {
    var colors: [Color]
    var biome: Biome = .foothills

    var body: some View {
        GeometryReader { proxy in
            Image(uiImage: TrackArt.uiImage(for: biome))
                .resizable()
                .scaledToFill()
                .frame(width: proxy.size.width, height: proxy.size.height)
                .clipped()
                .overlay {
                    LinearGradient(
                        colors: [OlympusPalette.obsidian.opacity(0.45), colors.first?.opacity(0.66) ?? .clear, OlympusPalette.obsidian],
                        startPoint: .top, endPoint: .bottom
                    )
                }
        }
        .background(OlympusPalette.obsidian)
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}

struct CutCorner: InsettableShape {
    var cut: CGFloat = 12
    private var insetAmount: CGFloat = 0

    init(cut: CGFloat = 12) { self.cut = cut }

    func path(in rect: CGRect) -> Path {
        let r = rect.insetBy(dx: insetAmount, dy: insetAmount)
        let d = min(cut, r.width / 2, r.height / 2)
        guard d > 0 else { return Path() }
        return Path { path in
            path.move(to: CGPoint(x: r.minX + d, y: r.minY))
            path.addLines([
                CGPoint(x: r.minX + d, y: r.minY), CGPoint(x: r.maxX - d, y: r.minY),
                CGPoint(x: r.maxX, y: r.minY + d), CGPoint(x: r.maxX, y: r.maxY - d),
                CGPoint(x: r.maxX - d, y: r.maxY), CGPoint(x: r.minX + d, y: r.maxY),
                CGPoint(x: r.minX, y: r.maxY - d), CGPoint(x: r.minX, y: r.minY + d)
            ])
            path.closeSubpath()
        }
    }

    func inset(by amount: CGFloat) -> Self {
        var shape = self
        shape.insetAmount += amount
        return shape
    }
}

struct BronzeFrame: View {
    var accent: Color = OlympusPalette.gold
    var surface: Color = OlympusPalette.slate
    var bright = false
    var cut: CGFloat = 12
    var pressed = false

    var body: some View {
        let shape = CutCorner(cut: cut)
        shape
            .fill(LinearGradient(
                colors: bright
                    ? [OlympusPalette.marble, accent, OlympusPalette.goldDeep]
                    : [surface, OlympusPalette.obsidian],
                startPoint: .topLeading, endPoint: .bottomTrailing
            ))
            .overlay {
                shape.strokeBorder(LinearGradient(
                    colors: [accent.opacity(0.95), accent.opacity(0.19), accent.opacity(0.6)],
                    startPoint: .top, endPoint: .bottom
                ), lineWidth: 1)
            }
            .overlay {
                shape.inset(by: 4).strokeBorder(accent.opacity(pressed ? 0.6 : 0.28), lineWidth: 1)
            }
            .accessibilityHidden(true)
    }
}

struct BronzeButtonStyle: ButtonStyle {
    var prominent = false
    @Environment(\.isEnabled) private var enabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.bold))
            .foregroundStyle(prominent && enabled ? OlympusPalette.obsidian : OlympusPalette.marble)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 14)
            .padding(.vertical, 11)
            .frame(minHeight: 48)
            .background {
                BronzeFrame(bright: prominent && enabled, cut: 10, pressed: configuration.isPressed)
            }
            .contentShape(CutCorner(cut: 10))
            .opacity(enabled ? 1 : 0.55)
            .brightness(configuration.isPressed ? -0.10 : 0)
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.97 : 1)
    }
}

struct OlympusCard<Content: View>: View {
    var fill: Color = OlympusPalette.slate
    @ViewBuilder var content: () -> Content

    var body: some View {
        content()
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background { BronzeFrame(surface: fill) }
    }
}

struct GameHUDView<Content: View>: View {
    let onClose: () -> Void
    @ViewBuilder var content: () -> Content

    var body: some View {
        HStack(spacing: 12) {
            Button(action: onClose) {
                Image(systemName: "xmark")
                    .accessibilityLabel("Leave the race")
            }
            .buttonStyle(BronzeButtonStyle())
            content()
        }
        .padding(8)
        .background { BronzeFrame(cut: 14) }
        .padding(.horizontal, 14)
        .padding(.top, 6)
    }
}

struct OlympusTabBar: View {
    @Binding var tab: AppTab

    var body: some View {
        HStack(spacing: 4) {
            ForEach([AppTab.ascent, .belts, .forge], id: \.self) { item in
                Button {
                    tab = item
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: item.symbol)
                            .font(.headline)
                        Text(item.title)
                            .font(.caption.weight(.semibold))
                    }
                    .foregroundStyle(tab == item ? OlympusPalette.gold : OlympusPalette.marble)
                    .frame(maxWidth: .infinity, minHeight: 54)
                    .background {
                        if tab == item { BronzeFrame(surface: OlympusPalette.navy, cut: 8) }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(tab == item ? .isSelected : [])
            }
        }
        .padding(6)
        .background { BronzeFrame(cut: 14) }
        .padding(.horizontal, 18)
        .padding(.bottom, 6)
    }
}

let tabBarClearance: CGFloat = 98
