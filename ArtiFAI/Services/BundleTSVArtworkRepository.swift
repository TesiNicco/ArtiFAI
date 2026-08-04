//
//  BundleTSVArtworkRepository.swift
//  ArtiFAI
//
//  Created by Niccolò Tesi on 03/01/26.
//

import Foundation

protocol ArtworkRepository {
    func loadArtworks() throws -> [ArtworkRecord]
}

enum ArtworkRepositoryError: Error {
    case missingTSV
    case decodingFailed
}

final class BundleTSVArtworkRepository: ArtworkRepository {
    private let filename: String
    private static var cache: [String: [ArtworkRecord]] = [:]
    private static let cacheLock = NSLock()

    init(filename: String = "6_curated_image_metadata") {
        self.filename = filename
    }

    static func prewarmDefaultData() {
        _ = try? BundleTSVArtworkRepository().loadArtworks()
    }

    func loadArtworks() throws -> [ArtworkRecord] {
        Self.cacheLock.lock()
        if let cached = Self.cache[filename] {
            Self.cacheLock.unlock()
            return cached
        }
        Self.cacheLock.unlock()

        guard let url = Bundle.main.url(forResource: filename, withExtension: "tsv") else {
            throw ArtworkRepositoryError.missingTSV
        }

        let data = try Data(contentsOf: url)
        guard let text = String(data: data, encoding: .utf8) else {
            throw ArtworkRepositoryError.decodingFailed
        }

        let dictRows = try TSVParser.parseWithHeader(text)

        // ✅ richieste minime
        let required = ["file", "Artist", "Title", "Period"]
        for key in required {
            if dictRows.first?[key] == nil {
                throw TSVParserError.missingRequiredColumns
            }
        }

        var out: [ArtworkRecord] = []
        out.reserveCapacity(dictRows.count)

        for row in dictRows {
            let file = (row["file"] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            if file.isEmpty { continue }

            let who = (row["who"] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            let titleRaw = (row["title"] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            let dated = (row["dated"] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)

            let artist = (row["Artist"] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            let titleEN = (row["Title"] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            let titleIT = (row["title_italian"] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            let period = (row["Period"] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            let artisticStyle = (row["Artistic_Style"] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)

            // ✅ nuove colonne
            let location = (row["Location"] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            let license  = (row["License"] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            let source   = (row["Source"] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            let curiosityIT = (row["curiosity_IT"] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            let curiosityEN = (row["curiosity_EN"] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)

            let historicalContextIT = (row["Historical_Context_IT"] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            let descriptionIT = (row["Description_IT"] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            let historicalContextEN = (row["Historical_Context_EN"] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            let descriptionEN = (row["Description_EN"] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)

            let labelEN = (row["Label_EN"] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            let labelIT = (row["Label_IT"] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)

            out.append(
                ArtworkRecord(
                    id: file,
                    who: who,
                    titleRaw: titleRaw,
                    dated: dated,
                    file: file,
                    artist: artist,
                    titleEN: titleEN,
                    titleIT: titleIT,
                    period: period,
                    artisticStyle: artisticStyle,

                    // ✅ QUI DEVONO STARE PRIMA dei testi lunghi (come nel tuo struct)
                    location: location,
                    license: license,
                    source: source,
                    curiosityIT: curiosityIT,
                    curiosityEN: curiosityEN,

                    historicalContextIT: historicalContextIT,
                    descriptionIT: descriptionIT,
                    historicalContextEN: historicalContextEN,
                    descriptionEN: descriptionEN,

                    labelEN: labelEN,
                    labelIT: labelIT
                )
            )
        }

        Self.cacheLock.lock()
        Self.cache[filename] = out
        Self.cacheLock.unlock()

        return out
    }
}
