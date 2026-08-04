//
//  TSVParser.swift
//  ArtiFAI
//
//  Created by Niccolò Tesi on 03/01/26.
//
import Foundation

enum TSVParserError: Error {
    case missingHeader
    case missingRequiredColumns
}

enum TSVParser {
    /// Ritorna array di dizionari [header: value]
    static func parseWithHeader(_ text: String) throws -> [[String: String]] {
        let lines = text
            .split(whereSeparator: \.isNewline)
            .map { String($0) }
            .filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

        guard let headerLine = lines.first else {
            throw TSVParserError.missingHeader
        }

        let headers = headerLine.split(separator: "\t").map { String($0) }
        guard headers.count >= 2 else {
            throw TSVParserError.missingHeader
        }

        var rows: [[String: String]] = []
        for line in lines.dropFirst() {
            let cols = line.split(separator: "\t", omittingEmptySubsequences: false).map { String($0) }
            var dict: [String: String] = [:]
            for (i, h) in headers.enumerated() {
                dict[h] = i < cols.count ? cols[i] : ""
            }
            rows.append(dict)
        }
        return rows
    }
}
