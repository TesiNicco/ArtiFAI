//
//  CuriosityStore.swift
//  ArtiFAI
//
//  Created by Codex on 07/03/26.
//

import Foundation
import Combine

enum CuriosityType: String {
    case artist
    case style
    case period
}

@MainActor
final class CuriosityStore: ObservableObject {
    private var dataIT: [String: [String]] = [:] // type|key -> curiosities
    private var dataEN: [String: [String]] = [:]
    private var loaded = false

    func curiosities(
        type: CuriosityType,
        key: String,
        language: SettingsViewModel.Language
    ) -> [String] {
        ensureLoaded()
        let k = storageKey(type: type, key: key)
        switch language {
        case .italian: return dataIT[k] ?? []
        case .english: return dataEN[k] ?? []
        }
    }

    private func ensureLoaded() {
        guard !loaded else { return }
        loaded = true

        guard let url = Bundle.main.url(forResource: "curiosity", withExtension: "tsv"),
              let content = try? String(contentsOf: url, encoding: .utf8),
              let rows = try? TSVParser.parseWithHeader(content) else { return }

        for row in rows {
            let typeRaw = (row["type"] ?? "").trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            let keyRaw = (row["key"] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            let it = (row["curiosity_IT"] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            let en = (row["curiosity_EN"] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            guard let type = CuriosityType(rawValue: typeRaw), !keyRaw.isEmpty else { continue }

            let storage = storageKey(type: type, key: keyRaw)
            if !it.isEmpty { dataIT[storage, default: []].append(it) }
            if !en.isEmpty { dataEN[storage, default: []].append(en) }
        }
    }

    private func storageKey(type: CuriosityType, key: String) -> String {
        "\(type.rawValue)|\(normalizedKey(key))"
    }

    func normalizedKey(_ s: String) -> String {
        s.trimmingCharacters(in: .whitespacesAndNewlines)
            .precomposedStringWithCanonicalMapping
            .lowercased()
    }
}
