//
//  CollectionStore.swift
//  ArtiFAI
//
//  Created by Niccolò Tesi on 05/01/26.
//

import Foundation
import Combine

@MainActor
final class CollectionStore: ObservableObject {
    @Published private(set) var unlockedIDs: Set<String> = []

    private let key = "artifai.collection.unlocked"
    private var saveTask: Task<Void, Never>? = nil

    init() {
        load()
    }

    @discardableResult
    func unlock(_ id: String) -> Bool {
        guard !unlockedIDs.contains(id) else { return false }
        unlockedIDs.insert(id)
        scheduleSave()
        return true
    }

    func isUnlocked(_ id: String) -> Bool {
        unlockedIDs.contains(id)
    }

    func clearAllUnlocked() {
        saveTask?.cancel()
        unlockedIDs.removeAll()
        UserDefaults.standard.removeObject(forKey: key)
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: key) else { return }
        if let arr = try? JSONDecoder().decode([String].self, from: data) {
            unlockedIDs = Set(arr)
        }
    }

    private func scheduleSave() {
        saveTask?.cancel()
        let snapshot = Array(unlockedIDs)
        let storageKey = key

        saveTask = Task.detached(priority: .utility) {
            try? await Task.sleep(nanoseconds: 200_000_000) // coalesce rapid updates
            if Task.isCancelled { return }
            guard let data = try? JSONEncoder().encode(snapshot) else { return }
            UserDefaults.standard.set(data, forKey: storageKey)
        }
    }
}
