import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var progress: ProgressStore
    @Environment(\.tabSelection) private var tabSelection

    private var featured: StageDefinition {
        let available = StageCatalog.stages.filter(progress.isOpen)
        return available.first { !progress.isCleared($0) } ?? available.last ?? StageCatalog.stages[0]
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AppBackgroundView(colors: [OlympusPalette.navy])
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        header
                        hero
                        route(featured)
                        shortcuts
                    }
                    .foregroundStyle(OlympusPalette.marble)
                    .frame(maxWidth: 560)
                    .padding(.horizontal, 20)
                    .padding(.top, 12)
                    .padding(.bottom, tabBarClearance)
                    .frame(maxWidth: .infinity)
                }
                .clearScrollBackground()
            }
            .navigationDestination(for: Int.self) { id in
                if let stage = StageCatalog.stages.first(where: { $0.id == id }) {
                    GameView(stage: stage)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    private var header: some View {
        HStack(spacing: 12) {
            Label("\(progress.coins) coin", systemImage: "circle.hexagongrid.fill")
                .monospacedDigit()
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(OlympusPalette.gold)
            Spacer()
            NavigationLink {
                SettingsView()
            } label: {
                Image(systemName: "gearshape")
                    .accessibilityLabel("Settings")
            }
            .buttonStyle(BronzeButtonStyle())
        }
    }

    private var hero: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Carry the flame upward")
                .font(.system(.largeTitle, design: .serif).weight(.bold))
                .accessibilityAddTraits(.isHeader)
            Image(uiImage: ChariotArt.bannerImage)
                .resizable()
                .scaledToFit()
                .frame(maxWidth: 460)
                .padding(.vertical, 14)
                .frame(maxWidth: .infinity)
                .accessibilityHidden(true)
        }
    }

    private func route(_ stage: StageDefinition) -> some View {
        OlympusCard {
            VStack(alignment: .leading, spacing: 9) {
                HStack(alignment: .firstTextBaseline, spacing: 7) {
                    Text(stage.name)
                        .font(.system(.title2, design: .serif).weight(.bold))
                    Spacer(minLength: 4)
                    Label("\(stage.distance) paces", systemImage: "flag")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(OlympusPalette.gold)
                }
                Text(stage.blurb)
                    .font(.subheadline)
                    .foregroundStyle(OlympusPalette.marbleDeep)
                NavigationLink(value: stage.id) {
                    Label(progress.isCleared(stage) ? "Ride again" : "Start race", systemImage: "play.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(BronzeButtonStyle(prominent: true))
            }
        }
    }

    private var shortcuts: some View {
        VStack(alignment: .leading, spacing: 9) {
            Button {
                tabSelection?.wrappedValue = .belts
            } label: {
                HStack {
                    Label("Route map", systemImage: "mountain.2")
                    Spacer()
                    Text("\(progress.cleared.count)/\(StageCatalog.stages.count)")
                        .monospacedDigit()
                        .foregroundStyle(OlympusPalette.gold)
                }
            }
            .buttonStyle(BronzeButtonStyle())
            NavigationLink {
                LoreView()
            } label: {
                Label("Read the charge", systemImage: "book.closed")
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(BronzeButtonStyle())
        }
    }
}
