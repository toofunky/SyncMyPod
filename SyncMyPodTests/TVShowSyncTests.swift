import Foundation
import Testing
@testable import SyncMyPod

struct TVShowSyncTests {
    @Test func embeddedTagsOverrideFileNamesAndSpecialsKeepSeasonZero() {
        let file = URL(filePath: "/TV/Example Show S02E10.mp4")
        let inferred = TVEpisode.resolve(file, show: nil, season: nil, number: nil, tags: AudioTags())
        #expect(inferred == TVEpisode(show: "Example Show", season: 2, number: 10))
        let tagged = TVEpisode.resolve(file, show: "Tagged", season: 0, number: 3, tags: AudioTags())
        #expect(tagged.identifier == "S00E03")
        #expect(tagged.show == "Tagged")
        let nested = TVEpisode.resolve(URL(filePath: "/TV/Series/Season 4/S04E05.mp4"),
                                       show: nil, season: nil, number: nil, tags: AudioTags())
        #expect(nested == TVEpisode(show: "Series", season: 4, number: 5))
    }

    @MainActor
    @Test func tvSelectionIsIndependent() {
        let settings = DeviceSyncSettings(deviceID: "tv")
        settings.movieScope = .all
        #expect(settings.selection.tvScope == .none)
        settings.tvScope = .selected
        settings.selectedTVEpisodes = ["one"]
        #expect(settings.selection.tvEpisodes == ["one"])
        #expect(settings.selectedMovies.isEmpty)
        #expect(FolderOverlapError.check("/TV", as: .tvShows, against: [.movies: "/TV/Movies"]) != nil)
    }

    @Test func episodeRecordsRoundTripAndUsePendingPlayCounts() async throws {
        let database = ITunesDBFixtureBuilder(playlists: [
            FixturePlaylist(id: 1, name: "iPod", isMaster: true, trackIDs: [])
        ], includesAlbumSection: true).build()
        let volume = try TemporaryIPodVolume(database: database)
        let syncer = IPodTrackSyncer(volumeURL: volume.url)
        let source = SyncSource(fileSize: 1024, modificationDate: .now, artworkFingerprint: nil)
        let items = try [10, 2].map { number in
            let url = try volume.makeSourceFile(named: "Series S01E\(number).mp4")
            var tags = TrackTags(title: "Same title", album: "Series", fileSize: 1024, duration: 120,
                                 trackNumber: number, discNumber: 1)
            tags.tvEpisode = TVEpisode(show: "Series", season: 1, number: number)
            let request = SyncRequest(sourceURL: url, tags: tags, source: source, kind: .tvShow)
            return VideoItem(url: url, request: request, warning: nil)
        }.sorted(by: VideoItem.precedes)
        #expect(items.compactMap { $0.episode?.number } == [2, 10])
        let requests = items.compactMap(\.request)
        let added = try await syncer.sync(adding: requests)
        #expect(added.addedCount == 2)
        let data = try Data(contentsOf: volume.databaseURL)
        let tracks = try ITunesDBParser(data: data).parse().tracks
        let first = try #require(tracks.first)
        #expect(first.mediaType == 64)
        #expect(first.strings[.tvShow] == "Series")
        #expect(first.strings[.tvEpisodeID] == "S01E02")
        #expect(IPodTrackMatchKey(first) == requests.first?.matchKey)
        let root = try ITunesDBRecordParser(data: data).parse()
        let list = try #require(root.children.first { $0.isSection(.tracks) }?.children.first)
        let record = try #require(list.children.first)
        #expect(record.uint32(at: 0xD4) == 1)
        #expect(record.uint32(at: 0xD8) == 2)
        #expect(record.uint8(at: 0xB1) == 1)
        #expect(record.uint8(at: 0xA6) == 1)
        var library = VideoLibrary(kind: .tvShow, items: items)
        let manifest = IPodControlFiles(volumeURL: volume.url).manifest()
        library.recordWatched(tracks, pending: [PlayCountEntry(playCount: 1), PlayCountEntry()], manifest: manifest)
        #expect(library.watched == [items[0].id])
        let repeatSync = try await syncer.sync(adding: requests)
        #expect(repeatSync.skipped == 2)
        _ = try await syncer.sync(adding: [], removing: [first.databaseID])
        let remaining = try ITunesDBParser(data: Data(contentsOf: volume.databaseURL)).parse()
        #expect(remaining.tracks.map(\.trackNumber) == [10])
    }
}
