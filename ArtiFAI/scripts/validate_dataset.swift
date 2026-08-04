#!/usr/bin/env swift

import Foundation

enum Exit {
    static func fail(_ message: String) -> Never {
        fputs("error: \(message)\n", stderr)
        Foundation.exit(1)
    }
}

struct TSVRow {
    let line: Int
    let values: [String: String]
}

func normalize(_ s: String) -> String {
    s.trimmingCharacters(in: .whitespacesAndNewlines)
        .precomposedStringWithCanonicalMapping
        .lowercased()
}

func parseTSV(url: URL) throws -> (headers: [String], rows: [TSVRow]) {
    let data = try Data(contentsOf: url)
    guard let text = String(data: data, encoding: .utf8) else {
        throw NSError(domain: "validate_dataset", code: 1, userInfo: [NSLocalizedDescriptionKey: "TSV is not valid UTF-8"])
    }

    let lines = text
        .split(whereSeparator: \.isNewline)
        .map(String.init)
        .enumerated()
        .filter { !$0.element.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    guard let first = lines.first else {
        throw NSError(domain: "validate_dataset", code: 2, userInfo: [NSLocalizedDescriptionKey: "TSV is empty"])
    }

    let headers = first.element
        .split(separator: "\t", omittingEmptySubsequences: false)
        .map(String.init)

    var rows: [TSVRow] = []
    rows.reserveCapacity(max(0, lines.count - 1))

    for (idx, line) in lines.dropFirst() {
        let cols = line.split(separator: "\t", omittingEmptySubsequences: false).map(String.init)
        var dict: [String: String] = [:]
        for (i, h) in headers.enumerated() {
            dict[h] = i < cols.count ? cols[i] : ""
        }
        rows.append(TSVRow(line: idx + 1, values: dict))
    }

    return (headers, rows)
}

func imageFiles(in root: URL) -> [String: URL] {
    let fm = FileManager.default
    let exts = Set(["jpg", "jpeg", "png"])
    let dirs = ["met_images", "wikimedia"]
    var index: [String: URL] = [:]

    for d in dirs {
        let dirURL = root.appendingPathComponent(d, isDirectory: true)
        guard let enumr = fm.enumerator(at: dirURL, includingPropertiesForKeys: nil) else { continue }
        for case let fileURL as URL in enumr {
            guard exts.contains(fileURL.pathExtension.lowercased()) else { continue }
            let rel = fileURL.path.replacingOccurrences(of: root.path + "/", with: "")
            index[normalize(rel)] = fileURL
        }
    }

    return index
}

let cwd = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
let root = CommandLine.arguments.count > 1
    ? URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
    : cwd

let tsvURL = root.appendingPathComponent("6_curated_image_metadata.tsv")
guard FileManager.default.fileExists(atPath: tsvURL.path) else {
    Exit.fail("missing file: \(tsvURL.path)")
}

do {
    let (headers, rows) = try parseTSV(url: tsvURL)
    let requiredHeaders = ["who", "title", "dated", "file", "Artist", "Title", "Period"]
    let missingHeaders = requiredHeaders.filter { !headers.contains($0) }
    if !missingHeaders.isEmpty {
        Exit.fail("missing required columns: \(missingHeaders.joined(separator: ", "))")
    }

    let filesIndex = imageFiles(in: root)
    var errors: [String] = []
    var warnings: [String] = []
    var seenFileKeys = Set<String>()
    var referencedFileKeys = Set<String>()

    for row in rows {
        let file = (row.values["file"] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if file.isEmpty {
            errors.append("line \(row.line): empty 'file'")
            continue
        }

        let nFile = normalize(file)
        if !seenFileKeys.insert(nFile).inserted {
            errors.append("line \(row.line): duplicate file reference '\(file)'")
        }
        referencedFileKeys.insert(nFile)

        if filesIndex[nFile] == nil {
            errors.append("line \(row.line): missing image for '\(file)'")
        }

        for key in ["who", "title", "dated"] {
            let v = (row.values[key] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            if v.isEmpty {
                warnings.append("line \(row.line): empty '\(key)'")
            }
        }
    }

    let unreferencedCount = filesIndex.keys.filter { !referencedFileKeys.contains($0) }.count

    print("Dataset validation summary")
    print("- root: \(root.path)")
    print("- tsv rows: \(rows.count)")
    print("- indexed images: \(filesIndex.count)")
    print("- unique file references: \(seenFileKeys.count)")
    print("- unreferenced images: \(unreferencedCount)")

    if !warnings.isEmpty {
        print("- warnings: \(warnings.count)")
        for w in warnings.prefix(10) { print("  - \(w)") }
        if warnings.count > 10 { print("  - ... \(warnings.count - 10) more") }
    }

    if !errors.isEmpty {
        print("- errors: \(errors.count)")
        for e in errors.prefix(20) { print("  - \(e)") }
        if errors.count > 20 { print("  - ... \(errors.count - 20) more") }
        Foundation.exit(1)
    }

    print("Validation passed.")
    Foundation.exit(0)
} catch {
    Exit.fail(error.localizedDescription)
}
