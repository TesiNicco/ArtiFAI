#!/usr/bin/env swift
import Foundation

struct CuriosityRow {
    var type: String
    var key: String
    var curiosityIT: String
    var curiosityEN: String
}

func normalize(_ s: String) -> String {
    s.trimmingCharacters(in: .whitespacesAndNewlines)
        .folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current)
        .replacingOccurrences(of: "[^a-z0-9 ]+", with: "", options: .regularExpression)
        .replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
        .trimmingCharacters(in: .whitespacesAndNewlines)
}

let fm = FileManager.default
let cwd = URL(fileURLWithPath: fm.currentDirectoryPath)
let curiosityURL = cwd.appendingPathComponent("curiosity.tsv")
let metadataURL = cwd.appendingPathComponent("6_curated_image_metadata.tsv")

guard
    let curiosityText = try? String(contentsOf: curiosityURL, encoding: .utf8),
    let metadataText = try? String(contentsOf: metadataURL, encoding: .utf8)
else {
    fputs("Missing curiosity.tsv or 6_curated_image_metadata.tsv\n", stderr)
    exit(1)
}

func parseTSV(_ text: String) -> [[String]] {
    text
        .split(whereSeparator: \.isNewline)
        .map { String($0).split(separator: "\t", omittingEmptySubsequences: false).map(String.init) }
}

let mLines = parseTSV(metadataText)
guard let mHeader = mLines.first else { exit(1) }
let artistIdx = mHeader.firstIndex(of: "Artist") ?? 0
let artists = Set(mLines.dropFirst().map { row -> String in
    artistIdx < row.count ? row[artistIdx].trimmingCharacters(in: .whitespacesAndNewlines) : ""
}.filter { !$0.isEmpty })

var canonicalByNorm: [String: String] = [:]
var bySurname: [String: Set<String>] = [:]
for artist in artists {
    canonicalByNorm[normalize(artist)] = artist
    if let surname = normalize(artist).split(separator: " ").last {
        bySurname[String(surname), default: []].insert(artist)
    }
}

let cLines = parseTSV(curiosityText)
guard let cHeader = cLines.first else { exit(1) }
let typeIdx = cHeader.firstIndex(of: "type") ?? 0
let keyIdx = cHeader.firstIndex(of: "key") ?? 1
let itIdx = cHeader.firstIndex(of: "curiosity_IT") ?? 2
let enIdx = cHeader.firstIndex(of: "curiosity_EN") ?? 3

var out: [[String]] = [cHeader]
for row in cLines.dropFirst() {
    var r = row
    while r.count < cHeader.count { r.append("") }
    let type = typeIdx < r.count ? r[typeIdx] : ""
    var key = keyIdx < r.count ? r[keyIdx].trimmingCharacters(in: .whitespacesAndNewlines) : ""

    if type.lowercased() == "artist", !key.isEmpty {
        let normKey = normalize(key)
        if let exact = canonicalByNorm[normKey] {
            key = exact
        } else if let surname = normKey.split(separator: " ").last {
            let matches = bySurname[String(surname)] ?? []
            if matches.count == 1, let only = matches.first {
                key = only
            }
        }
    }

    if keyIdx < r.count { r[keyIdx] = key }
    if itIdx >= r.count { r.append("") }
    if enIdx >= r.count { r.append("") }
    out.append(r)
}

var seen = Set<String>()
var dedup: [[String]] = [cHeader]
for row in out.dropFirst() {
    let type = typeIdx < row.count ? row[typeIdx] : ""
    let key = keyIdx < row.count ? row[keyIdx] : ""
    let it = itIdx < row.count ? row[itIdx] : ""
    let en = enIdx < row.count ? row[enIdx] : ""
    let sig = "\(type)\t\(normalize(key))\t\(it)\t\(en)"
    if seen.contains(sig) { continue }
    seen.insert(sig)
    dedup.append(row)
}

let serialized = dedup.map { $0.joined(separator: "\t") }.joined(separator: "\n") + "\n"
try serialized.write(to: curiosityURL, atomically: true, encoding: .utf8)
print("Harmonized curiosity.tsv entries: \(dedup.count - 1)")
