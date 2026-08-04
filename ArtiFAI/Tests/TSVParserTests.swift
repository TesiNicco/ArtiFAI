import XCTest
@testable import ArtiFAI

final class TSVParserTests: XCTestCase {
    func testParseWithHeaderReadsRowsAndValues() throws {
        let tsv = """
        who\ttitle\tdated\tfile\tArtist\tTitle\tPeriod
        Artist A\tWork A\t1500\twikimedia/a.jpg\tArtist A\tWork A\t1500
        Artist B\tWork B\t1600\twikimedia/b.jpg\tArtist B\tWork B\t1600
        """

        let rows = try TSVParser.parseWithHeader(tsv)
        XCTAssertEqual(rows.count, 2)
        XCTAssertEqual(rows[0]["file"], "wikimedia/a.jpg")
        XCTAssertEqual(rows[1]["Artist"], "Artist B")
    }

    func testParseWithHeaderThrowsOnMissingHeader() {
        XCTAssertThrowsError(try TSVParser.parseWithHeader("")) { error in
            guard case TSVParserError.missingHeader = error else {
                XCTFail("Expected missingHeader, got \(error)")
                return
            }
        }
    }
}
