//
//  ProgressStore.swift
//  4ClimbChariot
//
//  Created by Roman on 12/6/26.
//

import Combine
import Foundation

final class ProgressStore: ObservableObject {
    @Published private(set) var coins: Int
    @Published private(set) var unlockedThrough: Int
    @Published private(set) var upgrades: UpgradeLoadout
    @Published private(set) var cleared: Set<Int>

    private var resolvedRuns: Set<String> = []

    init() {
        let saved = UserDefaults.standard.data(forKey: Self.storageKey)
            .flatMap { try? JSONDecoder().decode(Snapshot.self, from: $0) }
        coins = saved?.coins ?? 0
        unlockedThrough = saved?.unlockedThrough ?? 0
        upgrades = saved?.upgrades ?? UpgradeLoadout()
        cleared = Set(saved?.cleared ?? [])
    }

    func isOpen(_ stage: StageDefinition) -> Bool {
        stage.id <= unlockedThrough
    }

    func isCleared(_ stage: StageDefinition) -> Bool {
        cleared.contains(stage.id)
    }

    func price(of kind: UpgradeKind) -> Int? {
        let level = upgrades.level(of: kind)
        guard level < kind.maxLevel else { return nil }
        return kind.cost(at: level)
    }

    func buy(_ kind: UpgradeKind) {
        guard let price = price(of: kind), coins >= price else { return }
        coins -= price
        upgrades.raise(kind)
        persist()
    }

    func resolve(stage: StageDefinition, end: RunEnd) {
        guard resolvedRuns.insert(end.token).inserted else { return }
        coins += end.collected
        if case .cleared = end.kind {
            coins += stage.reward
            cleared.insert(stage.id)
            let frontier = min(stage.id + 1, StageCatalog.stages.count - 1)
            unlockedThrough = max(unlockedThrough, frontier)
        }
        persist()
    }

    private func persist() {
        let snapshot = Snapshot(
            coins: coins,
            unlockedThrough: unlockedThrough,
            upgrades: upgrades,
            cleared: Array(cleared)
        )
        if let data = try? JSONEncoder().encode(snapshot) {
            UserDefaults.standard.set(data, forKey: Self.storageKey)
        }
    }

    private static let storageKey = "olympus.progress.v1"

    private struct Snapshot: Codable {
        var coins: Int
        var unlockedThrough: Int
        var upgrades: UpgradeLoadout
        var cleared: [Int]
    }
}
