import Foundation
import Synchronization
import Testing
@testable import SonorusCore

private let track = Track(id: "1", title: "Yellow - 2011 Remaster", artist: "Coldplay", album: "Parachutes", duration: 266.7)
private let lrc = "[00:01.00] Hello"

@Suite struct LRCLIBTests {
    /// Answers each path with a canned status and body.
    private func client(_ answers: [String: (Int, String)]) -> LRCLIB {
        LRCLIB { request in
            let answer = answers[request.url!.path()] ?? (500, "")
            return (Data(answer.1.utf8), answer.0)
        }
    }

    private func record(_ name: String, _ duration: Double, synced: String? = lrc, instrumental: Bool = false) -> String {
        let lyrics = synced.map { "\"\($0)\"" } ?? "null"
        return #"{"trackName":"\#(name)","duration":\#(duration),"instrumental":\#(instrumental),"syncedLyrics":\#(lyrics)}"#
    }

    @Test func usesTheExactMatch() async throws {
        let result = try await client(["/api/get": (200, record("Yellow", 267))]).lyrics(for: track)
        #expect(result == .synced(lrc: lrc))
    }

    @Test func recognisesInstrumentals() async throws {
        let result = try await client(["/api/get": (200, record("Yellow", 267, synced: nil, instrumental: true))]).lyrics(for: track)
        #expect(result == .instrumental)
    }

    @Test func searchesWhenThereIsNoExactMatch() async throws {
        let found = "[\(record("Yellow", 290, synced: "[00:01.00] Live")),\(record("Yellow", 269, synced: "[00:01.00] Near")),\(record("Yellow", 267)),\(record("Yellow Song", 267, synced: "[00:01.00] Other"))]"
        let result = try await client(["/api/get": (404, "{}"), "/api/search": (200, found)]).lyrics(for: track)
        #expect(result == .synced(lrc: lrc))
    }

    @Test func rejectsRecordingsOfAnotherLength() async throws {
        let result = try await client(["/api/get": (404, "{}"), "/api/search": (200, "[\(record("Yellow", 290))]")]).lyrics(for: track)
        #expect(result == .notFound)
    }

    @Test func reportsAServerProblemAsAFailure() async {
        await #expect(throws: URLError.self) { try await client([:]).lyrics(for: track) }
    }

    @Test func escapesPlusAndAmpersand() async throws {
        let seen = Mutex("")
        let client = LRCLIB { request in
            seen.withLock { $0 = request.url!.absoluteString }
            return (Data(#"{"trackName":"x","duration":1,"instrumental":true}"#.utf8), 200)
        }
        _ = try await client.lyrics(for: Track(id: "1", title: "1+1 & more", artist: "B", album: "C", duration: 1))
        #expect(seen.withLock { $0 }.contains("track_name=1%2B1%20%26%20more"))
    }

    @Test(arguments: [
        ("Yellow - 2011 Remaster", "Yellow"),
        ("Yellow - Remastered 2011", "Yellow"),
        ("Stay (feat. Someone Else)", "Stay"),
        ("Stay [with Someone]", "Stay"),
        ("Hati-Hati di Jalan", "Hati-Hati di Jalan"),
        ("Lost - Found", "Lost - Found"),
        ("Alive", "Alive"),
    ])
    func simplifiesTitles(title: String, expected: String) {
        #expect(SongTitle.simplified(title) == expected)
    }
}

@Suite struct LyricsStoreTests {
    private final class CountingSource: LyricsSource {
        let calls = Mutex(0)
        let result: LyricsResult?
        init(_ result: LyricsResult?) { self.result = result }
        func lyrics(for track: Track) async throws -> LyricsResult {
            calls.withLock { $0 += 1 }
            guard let result else { throw URLError(.notConnectedToInternet) }
            return result
        }
    }

    private let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)

    @Test func remembersLyricsAcrossLaunchesAndPlayers() async throws {
        defer { try? FileManager.default.removeItem(at: folder) }
        let source = CountingSource(.synced(lrc: lrc))
        _ = try await LyricsStore(source: source, folder: folder).lyrics(for: track)
        var sameSong = track
        sameSong.id = "apple-music-id"
        let again = try await LyricsStore(source: source, folder: folder).lyrics(for: sameSong)
        #expect(again == .synced(lrc: lrc))
        #expect(source.calls.withLock { $0 } == 1)
    }

    @Test func looksAgainForMissingSongsLater() async throws {
        defer { try? FileManager.default.removeItem(at: folder) }
        let source = CountingSource(.notFound)
        let store = LyricsStore(source: source, folder: folder)
        _ = try await store.lyrics(for: track)
        _ = try await store.lyrics(for: track)
        #expect(source.calls.withLock { $0 } == 1)

        let later = Date() + LyricsStore.notFoundLifetime + 60
        _ = try await LyricsStore(source: source, folder: folder, now: { later }).lyrics(for: track)
        #expect(source.calls.withLock { $0 } == 2)
    }

    @Test func doesNotSaveFailures() async {
        defer { try? FileManager.default.removeItem(at: folder) }
        let source = CountingSource(nil)
        let store = LyricsStore(source: source, folder: folder)
        for _ in 1...2 { await #expect(throws: URLError.self) { try await store.lyrics(for: track) } }
        #expect(source.calls.withLock { $0 } == 2)
    }
}
