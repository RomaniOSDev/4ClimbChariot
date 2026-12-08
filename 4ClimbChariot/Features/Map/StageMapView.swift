//
//  StageMapView.swift
//  4ClimbChariot
//
//  Created by Roman on 12/6/26.
//

import Combine
import SwiftUI

struct StageMapView: View {
    @EnvironmentObject private var progress: ProgressStore

    var body: some View {
        NavigationStack {
            ZStack {
                AppBackgroundView(colors: [OlympusPalette.navy])
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        Text("The paths of Olympus")
                            .font(.system(.largeTitle, design: .serif).weight(.bold))
                            .foregroundStyle(OlympusPalette.marble)
                            .accessibilityAddTraits(.isHeader)
                        ForEach(Biome.allCases) { biome in
                            VStack(alignment: .leading, spacing: 10) {
                                biomeHeader(biome)
                                ForEach(StageCatalog.stages(in: biome)) { stage in
                                    stageRow(stage)
                                }
                            }
                        }
                    }
                    .frame(maxWidth: 620)
                    .padding(.horizontal, 20)
                    .padding(.top, 16)
                    .padding(.bottom, tabBarClearance)
                    .frame(maxWidth: .infinity)
                }
                .clearScrollBackground()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .transparentScreenChrome()
            .toolbar(.hidden, for: .navigationBar)
        }
        .background(Color.clear)
    }

    private func biomeHeader(_ biome: Biome) -> some View {
        ZStack(alignment: .bottomLeading) {
            Image(uiImage: TrackArt.uiImage(for: biome))
                .resizable()
                .scaledToFill()
                .frame(height: 128)
                .clipped()
                .overlay {
                    LinearGradient(
                        colors: [.clear, OlympusPalette.ink.opacity(0.82)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                }
            VStack(alignment: .leading, spacing: 4) {
                Label(biome.title, systemImage: biome.symbol)
                    .font(.headline)
                    .foregroundStyle(OlympusPalette.gold)
                Text(biome.summary)
                    .font(.caption)
                    .foregroundStyle(OlympusPalette.marble.opacity(0.9))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(14)
        }
        .clipShape(CutCorner())
        .overlay { CutCorner().strokeBorder(OlympusPalette.gold.opacity(0.65)) }
    }

    @ViewBuilder
    private func stageRow(_ stage: StageDefinition) -> some View {
        if progress.isOpen(stage) {
            NavigationLink {
                GameView(stage: stage)
            } label: {
                rowLabel(stage, locked: false)
            }
            .buttonStyle(.plain)
        } else {
            rowLabel(stage, locked: true)
        }
    }

    private func rowLabel(_ stage: StageDefinition, locked: Bool) -> some View {
        OlympusCard {
            VStack(alignment: .leading, spacing: 9) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Image(systemName: locked ? "lock.fill" : (progress.isCleared(stage) ? "checkmark.seal.fill" : "flag"))
                        .foregroundStyle(OlympusPalette.gold)
                        .accessibilityHidden(true)
                    Text(stage.name)
                        .font(.headline)
                        .foregroundStyle(OlympusPalette.marble)
                    Spacer(minLength: 4)
                    Text("\(stage.distance) paces")
                        .font(.caption.monospacedDigit().weight(.semibold))
                        .foregroundStyle(OlympusPalette.gold)
                }
                Text(stage.blurb)
                    .font(.subheadline)
                    .foregroundStyle(OlympusPalette.marbleDeep)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 14) {
                    routeProfile(stage)
                        .frame(height: 27)
                    if locked {
                        Text("Locked")
                    } else {
                        Label("\(stage.reward)", systemImage: "circle.hexagongrid.fill")
                        Image(systemName: "chevron.right")
                            .accessibilityHidden(true)
                    }
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(OlympusPalette.gold)
            }
        }
        .contentShape(CutCorner())
        .accessibilityElement(children: .combine)
    }

    private func routeProfile(_ stage: StageDefinition) -> some View {
        Canvas { context, size in
            var path = Path()
            var plotting = false
            for index in 0...500 {
                let progress = CGFloat(index) / 500
                let height = TerrainBuilder.heightPixels(at: progress * stage.length, stage: stage)
                guard height > 0 else {
                    plotting = false
                    continue
                }
                let point = CGPoint(x: progress * size.width, y: size.height * (1 - (height - 135) / 310))
                if plotting { path.addLine(to: point) } else { path.move(to: point) }
                plotting = true
            }
            context.stroke(path, with: .color(OlympusPalette.gold.opacity(0.8)), style: StrokeStyle(lineWidth: 1.5, lineCap: .round))
        }
        .accessibilityHidden(true)
    }
}
