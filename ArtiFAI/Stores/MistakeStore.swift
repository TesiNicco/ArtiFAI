//
//  MistakeStore.swift
//  ArtiFAI
//
//  Created by Codex on 07/03/26.
//

import Foundation
import Combine

@MainActor
final class MistakeStore: ObservableObject {
    @Published private(set) var weights: [String: Double] = [:] // artworkID -> weight

    private let key = "artifai.mistake.weights.v1"
    private var saveTask: Task<Void, Never>? = nil

    init() {
        load()
    }

    func recordWrong(artworkID: String) {
        let current = weights[artworkID] ?? 0
        weights[artworkID] = min(8.0, current + 1.0)
        scheduleSave()
    }

    func recordCorrect(artworkID: String) {
        let current = weights[artworkID] ?? 0
        let next = max(0, current - 0.6)
        if next <= 0.0001 {
            weights.removeValue(forKey: artworkID)
        } else {
            weights[artworkID] = next
        }
        scheduleSave()
    }

    func weight(for artworkID: String) -> Double {
        max(0, weights[artworkID] ?? 0)
    }

    func clearAll() {
        saveTask?.cancel()
        weights = [:]
        UserDefaults.standard.removeObject(forKey: key)
    }

    private func scheduleSave() {
        saveTask?.cancel()
        let snapshot = weights
        let storageKey = key

        saveTask = Task.detached(priority: .utility) {
            try? await Task.sleep(nanoseconds: 200_000_000) // coalesce rapid updates
            if Task.isCancelled { return }
            guard let data = try? JSONEncoder().encode(snapshot) else { return }
            UserDefaults.standard.set(data, forKey: storageKey)
        }
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: key),
              let decoded = try? JSONDecoder().decode([String: Double].self, from: data) else { return }
        weights = decoded
    }
}
