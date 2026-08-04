import Foundation

enum CheckError: Error {
    case failed(String)
}

@inline(__always)
func expect(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    if !condition() {
        throw CheckError.failed(message)
    }
}

func makeArtwork(
    id: String,
    who: String,
    titleEN: String,
    titleIT: String,
    period: String,
    labelEN: String,
    labelIT: String
) -> ArtworkRecord {
    ArtworkRecord(
        id: id,
        who: who,
        titleRaw: titleEN,
        dated: period,
        file: "wikimedia/\(id).jpg",
        artist: who,
        titleEN: titleEN,
        titleIT: titleIT,
        period: period,
        artisticStyle: labelEN,
        location: "Test Museum",
        license: "CC0",
        source: "Test Source",
        curiosityIT: "",
        curiosityEN: "",
        historicalContextIT: "ctx it",
        descriptionIT: "desc it",
        historicalContextEN: "ctx en",
        descriptionEN: "desc en",
        labelEN: labelEN,
        labelIT: labelIT
    )
}

func testTSVParser() throws {
    let input = """
    who\ttitle\tdated\tfile\tArtist\tTitle\tPeriod
    Artist A\tWork A\t1500\twikimedia/a.jpg\tArtist A\tWork A\t1500
    Artist B\tWork B\t1600\twikimedia/b.jpg\tArtist B\tWork B\t1600
    """
    let rows = try TSVParser.parseWithHeader(input)
    try expect(rows.count == 2, "TSVParser should parse 2 rows")
    try expect(rows[0]["file"] == "wikimedia/a.jpg", "TSVParser first row file mismatch")
}

func testGameEngine(language: SettingsViewModel.Language) throws {
    let engine = GameEngine()
    let artworks = [
        makeArtwork(id: "a", who: "Artist A", titleEN: "A", titleIT: "A IT", period: "1501", labelEN: "Renaissance", labelIT: "Rinascimento"),
        makeArtwork(id: "b", who: "Artist B", titleEN: "B", titleIT: "B IT", period: "1602", labelEN: "Baroque", labelIT: "Barocco"),
        makeArtwork(id: "c", who: "Artist C", titleEN: "C", titleIT: "C IT", period: "1703", labelEN: "Rococo", labelIT: "Rococo"),
        makeArtwork(id: "d", who: "Artist D", titleEN: "D", titleIT: "D IT", period: "1804", labelEN: "Neoclassicism", labelIT: "Neoclassicismo"),
        makeArtwork(id: "e", who: "Artist E", titleEN: "E", titleIT: "E IT", period: "1905", labelEN: "Impressionism", labelIT: "Impressionismo"),
        makeArtwork(id: "f", who: "Artist F", titleEN: "F", titleIT: "F IT", period: "2006", labelEN: "Modernism", labelIT: "Modernismo")
    ]

    for mode in [QuizMode.artist, .style, .period] {
        guard let round = engine.makeRound(from: artworks, language: language, mode: mode) else {
            throw CheckError.failed("GameEngine returned nil round for mode \(mode)")
        }
        try expect(round.choices.count == 4, "Mode \(mode): expected 4 choices")
        try expect(Set(round.choices).count == 4, "Mode \(mode): choices should be unique")
        try expect(round.choices.contains(round.correctAnswer), "Mode \(mode): correct answer not in choices")
    }

    // Time attack should produce at least one valid round from the same dataset.
    guard let taRound = engine.makeRound(from: artworks, language: language, mode: .timeAttack) else {
        throw CheckError.failed("GameEngine returned nil round for time attack")
    }
    try expect(taRound.choices.count == 4, "Time attack: expected 4 choices")

    try expect(engine.isCorrect(selected: " ARTIST A ", correct: "artist a"), "isCorrect should ignore case/whitespace")
}

@main
enum CoreChecksRunner {
    static func main() {
        do {
            try testTSVParser()
            try testGameEngine(language: .italian)
            try testGameEngine(language: .english)
            print("Core checks passed.")
            Foundation.exit(0)
        } catch {
            fputs("Core checks failed: \(error)\n", stderr)
            Foundation.exit(1)
        }
    }
}
