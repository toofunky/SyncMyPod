import Foundation
import Testing
@testable import SyncMyPod

struct MovieSyncTests {
    @Test func movieScanKeepsItsCategoryAndRejectsInvalidFiles() async throws {
        let volume = try TemporaryIPodVolume(database: nil)
        _ = try volume.makeSourceFile(named: "Movies/Example.mp4")
        let result = await VideoLibrary.scan(volume.url, kind: .movie)
        #expect(result.kind == .movie)
        #expect(result.items.count == 1)
        #expect(result.items.first?.request == nil)
        #expect(result.items.first?.warning != nil)
    }

    @MainActor
    @Test func moviesHaveIndependentOptInAndSelection() async {
        let settings = DeviceSyncSettings(deviceID: "movie-test")
        settings.videoScope = .all
        #expect(settings.movieScope == .none)
        let file = URL(filePath: "/Movies/Example.mp4")
        let movie = SyncRequest(sourceURL: file, tags: TrackTags(title: "Example"), kind: .movie)
        var library = SyncLibrarySnapshot(tracks: [], playlists: [], preservingAlbumArtist: false)
        library.movies = VideoLibrary(kind: .movie, items: [VideoItem(url: file, request: movie, warning: nil)])
        let database = ITunesDatabase(version: 0x19, databaseID: 1, tracks: [], playlists: [])
        func plan() async -> SyncPlan {
            await SyncPlanInput(library: library, selection: settings.selection, onDevice: database,
                                manifest: LoadedSyncManifest()).plan()
        }
        #expect(await plan().isEmpty)
        settings.movieScope = .selected
        settings.selectedMovies = [movie.sourcePath]
        #expect(await plan().requests == [movie])
        #expect(settings.selectedVideos.isEmpty)
        #expect(FolderOverlapError.check("/Videos/Movies", as: .movies, against: [.musicVideos: "/Videos"]) != nil)
    }

    @Test func movieResumesAndDoesNotReplaceMatchingMusicVideo() async throws {
        let database = ITunesDBFixtureBuilder(playlists: [
            FixturePlaylist(id: 1, name: "iPod", isMaster: true, trackIDs: [])
        ], includesAlbumSection: true).build()
        let volume = try TemporaryIPodVolume(database: database)
        let syncer = IPodTrackSyncer(volumeURL: volume.url)
        let tags = TrackTags(title: "Example", fileSize: 1024, duration: 120)
        let source = SyncSource(fileSize: 1024, modificationDate: .now, artworkFingerprint: nil)
        let movie = SyncRequest(sourceURL: try volume.makeSourceFile(named: "Movies/Example.mp4"),
                                tags: tags, source: source, kind: .movie)
        let clip = SyncRequest(sourceURL: try volume.makeSourceFile(named: "Videos/Example.mp4"),
                               tags: tags, source: source, kind: .musicVideo)
        let added = try await syncer.sync(adding: [movie, clip])
        #expect(added.addedCount == 2)
        let id = try #require(added.addedDatabaseIDs[movie.sourcePath])
        let data = try Data(contentsOf: volume.databaseURL)
        let root = try ITunesDBRecordParser(data: data).parse()
        let list = try #require(root.children.first { $0.isSection(.tracks) }?.children.first)
        let record = try #require(list.children.first { $0.uint64(at: 0x70) == id })
        #expect(record.uint32(at: 0xD0) == 2)
        #expect(record.uint8(at: 0xB1) == 1)
        #expect(record.uint8(at: 0xA6) == 1)
        #expect(record.uint8(at: 0xA5) == 1)
        let repeated = try await syncer.sync(adding: [movie, clip])
        #expect(repeated.skipped == 2)
        _ = try await syncer.sync(adding: [], removing: [id])
        let remaining = try ITunesDBParser(data: Data(contentsOf: volume.databaseURL)).parse().tracks
        #expect(remaining.map(\.videoKind) == [.musicVideo])
    }
}
