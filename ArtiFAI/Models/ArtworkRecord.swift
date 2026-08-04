//
//  ArtworkRecord.swift
//  ArtiFAI
//
//  Created by Niccolò Tesi on 03/01/26.
//

import Foundation

struct ArtworkRecord: Identifiable, Hashable {
    let id: String

    let who: String
    let titleRaw: String
    let dated: String
    let file: String

    let artist: String
    let titleEN: String
    let titleIT: String
    let period: String
    let artisticStyle: String
    let location: String
    let license: String
    let source: String
    let curiosityIT: String
    let curiosityEN: String

    let historicalContextIT: String
    let descriptionIT: String
    let historicalContextEN: String
    let descriptionEN: String

    // ✅ nuove colonne nel TSV
    let labelEN: String
    let labelIT: String
}

extension ArtworkRecord {

    var displayArtist: String {
        let w = who.trimmingCharacters(in: .whitespacesAndNewlines)
        return w.isEmpty ? "Unknown" : w
    }

    func displayTitle(language: SettingsViewModel.Language) -> String {
        switch language {
        case .italian:
            let t = titleIT.trimmingCharacters(in: .whitespacesAndNewlines)
            if !t.isEmpty { return t }
            let en = titleEN.trimmingCharacters(in: .whitespacesAndNewlines)
            if !en.isEmpty { return en }
        case .english:
            let en = titleEN.trimmingCharacters(in: .whitespacesAndNewlines)
            if !en.isEmpty { return en }
        }

        let raw = titleRaw.trimmingCharacters(in: .whitespacesAndNewlines)
        return raw.isEmpty ? "Untitled" : raw
    }

    var displayPeriod: String {
        let p = period.trimmingCharacters(in: .whitespacesAndNewlines)
        return p.isEmpty ? "Unknown period" : p
    }

    /// ✅ Stile curato (Label_IT / Label_EN)
    func displayStyle(language: SettingsViewModel.Language) -> String {
        switch language {
        case .italian:
            let s = labelIT.trimmingCharacters(in: .whitespacesAndNewlines)
            if !s.isEmpty { return s }
            let en = labelEN.trimmingCharacters(in: .whitespacesAndNewlines)
            if !en.isEmpty { return en }
        case .english:
            let en = labelEN.trimmingCharacters(in: .whitespacesAndNewlines)
            if !en.isEmpty { return en }
        }
        return ""
    }

    private func romanCentury(_ n: Int) -> String {
        let roman: [(Int, String)] = [
            (1000,"M"),(900,"CM"),(500,"D"),(400,"CD"),
            (100,"C"),(90,"XC"),(50,"L"),(40,"XL"),
            (10,"X"),(9,"IX"),(5,"V"),(4,"IV"),(1,"I")
        ]
        var num = n
        var res = ""
        for (v,s) in roman {
            while num >= v { num -= v; res += s }
        }
        return res
    }
    
    func historicalContextFor(language: SettingsViewModel.Language) -> String {
        language == .italian ? historicalContextIT : historicalContextEN
    }

    func descriptionFor(language: SettingsViewModel.Language) -> String {
        language == .italian ? descriptionIT : descriptionEN
    }

    func artisticStyleFor(language: SettingsViewModel.Language) -> String {
        // se hai Label_IT/Label_EN per stile, usa quelli.
        // se artisticStyle già è ok in entrambe, restituisci quello.
        artisticStyle
    }
}

extension ArtworkRecord {

    /// Chiave stabile: "XVI", "XVII"...
    var centuryKey: String? {
        let text = period.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if text.isEmpty || text.contains("unknown") { return nil }

        let pattern = #"(\d{3,4})"#
        guard
            let regex = try? NSRegularExpression(pattern: pattern),
            let match = regex.firstMatch(in: period, range: NSRange(period.startIndex..., in: period)),
            let yearRange = Range(match.range(at: 1), in: period),
            let year = Int(period[yearRange])
        else { return nil }

        let c = ((year - 1) / 100) + 1
        return romanCentury(c) // ✅ "XVI"
    }

    /// Label per UI: "XVI secolo" / "16th century"
    func centuryLabel(language: SettingsViewModel.Language) -> String? {
        guard let key = centuryKey else { return nil }
        let n = romanToInt(key) ?? 0

        switch language {
        case .italian:
            return "\(key) secolo"
        case .english:
            guard n > 0 else { return "\(key) century" }
            return "\(ordinalEN(n)) century"
        }
    }

    private func romanToInt(_ s: String) -> Int? {
        let map: [Character: Int] = ["I":1,"V":5,"X":10,"L":50,"C":100,"D":500,"M":1000]
        let chars = Array(s.uppercased())
        var total = 0
        var prev = 0
        for ch in chars.reversed() {
            guard let v = map[ch] else { return nil }
            if v < prev { total -= v } else { total += v; prev = v }
        }
        return total
    }

    private func ordinalEN(_ n: Int) -> String {
        let mod100 = n % 100
        if mod100 == 11 || mod100 == 12 || mod100 == 13 { return "\(n)th" }
        switch n % 10 {
        case 1: return "\(n)st"
        case 2: return "\(n)nd"
        case 3: return "\(n)rd"
        default: return "\(n)th"
        }
    }
}

extension ArtworkRecord {

    var displayLocation: String? {
        let t = location.trimmingCharacters(in: .whitespacesAndNewlines)
        return t.isEmpty ? nil : t
    }

    var displayLicense: String? {
        let t = license.trimmingCharacters(in: .whitespacesAndNewlines)
        return t.isEmpty ? nil : t
    }

    var displaySource: String? {
        let t = source.trimmingCharacters(in: .whitespacesAndNewlines)
        return t.isEmpty ? nil : t
    }

    /// ✅ riga: "License (Source)" oppure solo "License"
    var displayLicenseLine: String? {
        guard let lic = displayLicense else { return nil }
        if let src = displaySource {
            return "\(lic) (\(src))"
        }
        return lic
    }

    func curiosityFor(language: SettingsViewModel.Language) -> String? {
        let raw = (language == .italian) ? curiosityIT : curiosityEN
        let t = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        return t.isEmpty ? nil : t
    }
}
