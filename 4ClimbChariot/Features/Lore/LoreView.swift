//
//  LoreView.swift
//  4ClimbChariot
//
//  Created by Roman on 12/6/26.
//

import SwiftUI

struct LoreView: View {
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        ZStack {
            AppBackgroundView(colors: [OlympusPalette.navy], biome: .summit)
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Button(action: { dismiss() }) {
                        Label("Ascent", systemImage: "chevron.left")
                    }
                    .buttonStyle(BronzeButtonStyle())
                    Text("The charge")
                        .font(.system(.largeTitle, design: .serif).weight(.bold))
                        .accessibilityAddTraits(.isHeader)
                    Text("Zeus gave you one task. Take the sacred fire from the foot of the mountain and carry it to the summit. You are young. The chariot is heavy with gold. The road does not care.")
                    Text("Mythic things line the way. Some are only statues. Others are the mountain itself: cliffs, slick cloud, lava under a low roof, and a wind that tries to turn the rider over.")
                    Text("You do not wager the fire. You spend the coin you pick up, and the team, the axle, the hooves, and the tank stay improved.")
                    ForEach(Biome.allCases) { biome in
                        OlympusCard {
                            VStack(alignment: .leading, spacing: 8) {
                                Label(biome.title, systemImage: biome.symbol)
                                    .font(.headline)
                                    .foregroundStyle(OlympusPalette.gold)
                                Text(biome.summary)
                                    .font(.subheadline)
                                    .foregroundStyle(OlympusPalette.marble.opacity(0.92))
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }
                }
                .frame(maxWidth: 620)
                .font(.body)
                .foregroundStyle(OlympusPalette.marble)
                .padding(.horizontal, 20)
                .padding(.top, 16)
                .padding(.bottom, 28)
                .frame(maxWidth: .infinity)
            }
            .clearScrollBackground()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .transparentScreenChrome()
        .toolbar(.hidden, for: .navigationBar)
        .hidesTabBar()
    }
}
