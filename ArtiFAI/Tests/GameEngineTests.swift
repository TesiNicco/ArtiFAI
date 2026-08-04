import XCTest
@testable import ArtiFAI

final class GameEngineTests: XCTestCase {
    private let engine = GameEngine()

    func testArtistRoundHasFourUniqueChoicesAndCorrectAnswer() {
        let artworks = sampleArtworks()
        let round = engine.makeRound(from: artworks, language: .english, mode: .artist)

        XCTAssertNotNil(round)
        XCTAssertEqual(round?.choices.count, 4)
        XCTAssertEqual(Set(round?.choices ?? []).count, 4)
        XCTAssertTrue(round?.choices.contains(round?.correctAnswer ?? "") ?? false)
    }

    func testStyleRoundSkipsUnknownStyles() {
        let artworks = sampleArtworks() + [
            makeArtwork(
                id: "unknown-style",
                who: "Unknown Artist",
                period: "1900",
                labelEN: "Unknown",
                labelIT: "Sconosciuto"
            )
        ]

        let round = engine.makeRound(from: artworks, language: .english, mode: .style)
        XCTAssertNotNil(round)
        XCTAssertFalse(round?.choices.contains(where: { $0.lowercased().contains("unknown") }) ?? true)
    }

    func testPeriodRoundUsesCenturyLabels() {
        let round = engine.makeRound(from: sampleArtworks(), language: .english, mode: .period)
        XCTAssertNotNil(round)
        XCTAssertTrue(round?.correctAnswer.contains("century") ?? false)
    }

    func testTimeAttackProducesRound() {
        let round = engine.makeRound(from: sampleArtworks(), language: .italian, mode: .timeAttack)
        XCTAssertNotNil(round)
        XCTAssertEqual(round?.choices.count, 4)
    }

    func testProModeProducesRound() {
        let round = engine.makeRound(from: sampleArtworks(), language: .english, mode: .pro)
        XCTAssertNotNil(round)
        XCTAssertEqual(round?.mode, .pro)
        XCTAssertEqual(round?.choices.count, 4)
        XCTAssertTrue(round?.choices.contains(round?.correctAnswer ?? "") ?? false)
    }

    func testIsCorrectIgnoresCaseAndWhitespace() {
        XCTAssertTrue(engine.isCorrect(selected: "  CARAVAGGIO ", correct: "caravaggio"))
    }
}

private func sampleArtworks() -> [ArtworkRecord] {
    [
        makeArtwork(id: "a1", who: "Caravaggio", period: "1597", labelEN: "Baroque", labelIT: "Barocco"),
        makeArtwork(id: "a2", who: "Giotto", period: "1320", labelEN: "Proto-Renaissance", labelIT: "Prerinascimento"),
        makeArtwork(id: "a3", who: "Monet", period: "1874", labelEN: "Impressionism", labelIT: "Impressionismo"),
        makeArtwork(id: "a4", who: "Van Gogh", period: "1889", labelEN: "Post-Impressionism", labelIT: "Post-Impressionismo"),
        makeArtwork(id: "a5", who: "Cezanne", period: "1890", labelEN: "Modernism", labelIT: "Modernismo"),
        makeArtwork(id: "a6", who: "Rubens", period: "1625", labelEN: "Baroque", labelIT: "Barocco"),
    ]
}

private func makeArtwork(
    id: String,
    who: String,
    period: String,
    labelEN: String,
    labelIT: String
) -> ArtworkRecord {
    ArtworkRecord(
        id: id,
        who: who,
        titleRaw: "Title \(id)",
        dated: period,
        file: "wikimedia/\(id).jpg",
        artist: who,
        titleEN: "Title \(id)",
        titleIT: "Titolo \(id)",
        period: period,
        artisticStyle: labelEN,
        location: "Test Museum",
        license: "CC0",
        source: "Test Source",
        curiosityIT: "",
        curiosityEN: "",
        historicalContextIT: "Contesto",
        descriptionIT: "Descrizione",
        historicalContextEN: "Context",
        descriptionEN: "Description",
        labelEN: labelEN,
        labelIT: labelIT
    )
}
