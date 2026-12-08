//
//  UpgradesView.swift
//  4ClimbChariot
//
//  Created by Roman on 12/6/26.
//

import Combine
import SwiftUI

struct UpgradesView: View {
    @EnvironmentObject private var progress: ProgressStore

    var body: some View {
        NavigationStack {
            ZStack {
                AppBackgroundView(colors: [OlympusPalette.duskDeep], biome: .caverns)
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        Text("The forge")
                            .font(.system(.largeTitle, design: .serif).weight(.bold))
                            .accessibilityAddTraits(.isHeader)
                            .foregroundStyle(OlympusPalette.marble)
                        Text("Spend the coin you gathered. Each improvement stays with the chariot.")
                            .font(.body)
                            .foregroundStyle(OlympusPalette.marble.opacity(0.9))
                        HStack {
                            Label("\(progress.coins) coin", systemImage: "circle.fill")
                                .font(.title3.weight(.semibold))
                                .foregroundStyle(OlympusPalette.gold)
                        }
                        ForEach(UpgradeKind.allCases) { kind in
                            upgradeRow(kind)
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

    private func upgradeRow(_ kind: UpgradeKind) -> some View {
        let level = progress.upgrades.level(of: kind)
        let price = progress.price(of: kind)
        return OlympusCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Image(systemName: kind.symbol)
                        .font(.title3)
                        .foregroundStyle(OlympusPalette.gold)
                        .symbolEffect(.bounce, value: level)
                    Text(kind.title)
                        .font(.headline)
                        .foregroundStyle(OlympusPalette.marble)
                    Spacer()
                    Text("\(level)/\(kind.maxLevel)")
                        .font(.subheadline.monospacedDigit().weight(.semibold))
                        .foregroundStyle(OlympusPalette.marble.opacity(0.8))
                }
                Text(kind.detail)
                    .font(.subheadline)
                    .foregroundStyle(OlympusPalette.marble.opacity(0.88))
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 6) {
                    ForEach(0..<kind.maxLevel, id: \.self) { mark in
                        Capsule()
                            .fill(mark < level ? OlympusPalette.gold : Color.white.opacity(0.16))
                            .frame(height: 6)
                    }
                }
                if let price {
                    Button {
                        progress.buy(kind)
                    } label: {
                        Label(progress.coins >= price ? "Upgrade for \(price) coin" : "Need \(price) coin", systemImage: "hammer")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(BronzeButtonStyle(prominent: true))
                    .disabled(progress.coins < price)
                } else {
                    Text("Fully raised")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(OlympusPalette.gold)
                }
            }
        }
    }
}
