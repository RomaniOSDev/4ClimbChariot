import SwiftUI

struct OnboardingView: View {
    let finish: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var selection = 0

    private struct Step {
        let title: String
        let text: String
        let biome: Biome
        let symbol: String
    }

    private let steps = [
        Step(title: "Carry the flame", text: "Drive Zeus’s jet chariot from the olive slopes to the summit of Olympus.", biome: .foothills, symbol: "flame"),
        Step(title: "Find your rhythm", text: "Hold Gas to accelerate. Ease off before a crest, and use Brake to slow down or reverse.", biome: .clouds, symbol: "pedal.accelerator"),
        Step(title: "Build a stronger chariot", text: "Refill ambrosia on the road and spend your coins at the Forge. Reach the finish to unlock the next path.", biome: .caverns, symbol: "hammer")
    ]

    var body: some View {
        ZStack {
            AppBackgroundView(colors: [OlympusPalette.navy], biome: steps[selection].biome)
            VStack(spacing: 0) {
                HStack {
                    if selection > 0 {
                        Button {
                            move(to: selection - 1)
                        } label: {
                            Label("Back", systemImage: "chevron.left")
                        }
                        .buttonStyle(BronzeButtonStyle())
                    }
                    Spacer()
                    Button("Skip", action: finish)
                        .buttonStyle(BronzeButtonStyle())
                }
                TabView(selection: $selection) {
                    ForEach(steps.indices, id: \.self) { index in
                        page(steps[index], showChariot: index == 0)
                            .tag(index)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))

                HStack(spacing: 7) {
                    ForEach(steps.indices, id: \.self) { index in
                        Capsule()
                            .fill(OlympusPalette.gold.opacity(selection == index ? 1 : 0.30))
                            .frame(width: selection == index ? 28 : 10, height: 4)
                    }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Step \(selection + 1) of \(steps.count)")
                .padding(.bottom, 16)

                Button {
                    if selection == steps.count - 1 {
                        finish()
                    } else {
                        move(to: selection + 1)
                    }
                } label: {
                    Label(selection == steps.count - 1 ? "Enter Olympus" : "Continue", systemImage: "arrow.right")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(BronzeButtonStyle(prominent: true))
            }
            .frame(maxWidth: 560)
            .padding(.horizontal, 22)
            .padding(.vertical, 12)
        }
    }

    private func page(_ step: Step, showChariot: Bool) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                if showChariot {
                    Image(uiImage: ChariotArt.bannerImage)
                        .resizable()
                        .scaledToFit()
                        .frame(maxWidth: 480)
                        .accessibilityHidden(true)
                } else {
                    Image(systemName: step.symbol)
                        .font(.largeTitle.weight(.semibold))
                        .foregroundStyle(OlympusPalette.gold)
                        .frame(width: 76, height: 76)
                        .background { BronzeFrame(cut: 20) }
                        .accessibilityHidden(true)
                }
                Text(step.title)
                    .font(.system(.largeTitle, design: .serif).weight(.bold))
                    .accessibilityAddTraits(.isHeader)
                Text(step.text)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .foregroundStyle(OlympusPalette.marble)
            .padding(.horizontal, 4)
            .padding(.vertical, 38)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .defaultScrollAnchor(.center)
    }

    private func move(to index: Int) {
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.25)) {
            selection = index
        }
    }
}
