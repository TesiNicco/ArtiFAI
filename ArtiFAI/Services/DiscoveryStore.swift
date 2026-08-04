//
//  DiscoveryStore.swift
//  ArtiFAI
//
//  Created by Codex on 07/03/26.
//

import Foundation
import Combine

@MainActor
final class DiscoveryStore: ObservableObject {
    @Published private(set) var todayUnlockedArtworkIDs: Set<String> = []
    @Published private(set) var todayUnlockedMedals: Set<String> = []

    private let artworkKey = "artifai.discovery.artworks.v1"
    private let medalKey = "artifai.discovery.medals.v1"
    private let dayKeyStorage = "artifai.discovery.day.v1"

    init() {
        load()
        rolloverIfNeeded()
    }

    func recordArtworkUnlock(id: String) {
        rolloverIfNeeded()
        todayUnlockedArtworkIDs.insert(id)
        save()
    }

    func recordMedalUnlock(name: String) {
        rolloverIfNeeded()
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        todayUnlockedMedals.insert(trimmed)
        save()
    }

    func recordMedalUnlock(names: [String]) {
        for n in names {
            recordMedalUnlock(name: n)
        }
    }

    private func rolloverIfNeeded() {
        let today = dayKey(for: Date())
        let stored = UserDefaults.standard.string(forKey: dayKeyStorage) ?? today
        guard stored != today else { return }

        todayUnlockedArtworkIDs = []
        todayUnlockedMedals = []
        UserDefaults.standard.set(today, forKey: dayKeyStorage)
        save()
    }

    private func dayKey(for date: Date) -> String {
        let fmt = DateFormatter()
        fmt.calendar = Calendar(identifier: .gregorian)
        fmt.timeZone = .autoupdatingCurrent
        fmt.dateFormat = "yyyy-MM-dd"
        return fmt.string(from: date)
    }

    private func load() {
        let today = dayKey(for: Date())
        let stored = UserDefaults.standard.string(forKey: dayKeyStorage) ?? today
        UserDefaults.standard.set(stored, forKey: dayKeyStorage)

        if stored == today {
            if let arr = UserDefaults.standard.array(forKey: artworkKey) as? [String] {
                todayUnlockedArtworkIDs = Set(arr)
            }
            if let arr = UserDefaults.standard.array(forKey: medalKey) as? [String] {
                todayUnlockedMedals = Set(arr)
            }
        } else {
            todayUnlockedArtworkIDs = []
            todayUnlockedMedals = []
        }
    }

    private func save() {
        UserDefaults.standard.set(Array(todayUnlockedArtworkIDs), forKey: artworkKey)
        UserDefaults.standard.set(Array(todayUnlockedMedals), forKey: medalKey)
        UserDefaults.standard.set(dayKey(for: Date()), forKey: dayKeyStorage)
    }
}
