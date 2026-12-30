import Foundation
import Testing
@testable import SyncMyPod

struct MusicVideoSyncTests {
    @Test func videoAndSongWithIdenticalTagsSyncIndependently() async throws {
        let database = ITunesDBFixtureBuilder(playlists: [
            FixturePlaylist(id: 1, name: "iPod", isMaster: true, trackIDs: [])
        ], includesAlbumSection: true).build()
        let volume = try TemporaryIPodVolume(database: database)
        let syncer = IPodTrackSyncer(volumeURL: volume.url)
        let song = try volume.makeSourceFile()
        let file = try volume.makeSourceFile(named: "video.mp4")
        let tags = TrackTags(title: "Same", artist: "Artist", fileSize: 1024, duration: 120)
        let source = SyncSource(fileSize: 1024, modificationDate: .now, artworkFingerprint: nil)
        let audio = SyncRequest(sourceURL: song, tags: tags, source: source)
        let video = SyncRequest(sourceURL: file, tags: tags, source: source, kind: .musicVideo)
        let added = try await syncer.sync(adding: [audio, video])
        #expect(added.addedCount == 2)
        let id = try #require(added.addedDatabaseIDs[video.sourcePath])
        let written = try Data(contentsOf: volume.databaseURL)
        let tracks = try ITunesDBParser(data: written).parse().tracks
        let movie = try #require(tracks.first { $0.databaseID == id })
        #expect(movie.mediaType == 32)
        #expect(movie.location?.hasSuffix(".mp4") == true)
        #expect(!LooseTrackMatch.matches(audio, movie))
        let root = try ITunesDBRecordParser(data: written).parse()
        let list = try #require(root.children.first { $0.isSection(.tracks) }?.children.first)
        let record = try #require(list.children.first { $0.uint64(at: 0x70) == id })
        #expect(record.uint8(at: 0xB1) == 1)
        #expect(record.uint32(at: 0x18) == 0x4D50_3420)
        let repeated = try await syncer.sync(adding: [video])
        #expect(repeated.skipped == 1)
        let changed = SyncSource(fileSize: 1024, modificationDate: source.modificationDate.addingTimeInterval(1),
                                 artworkFingerprint: nil)
        let updated = try await syncer.sync(adding: [
            SyncRequest(sourceURL: file, tags: tags, source: changed, kind: .musicVideo)
        ])
        #expect(updated.updatedDatabaseIDs[video.sourcePath] == id)
        let removed = try await syncer.sync(adding: [], removing: [id])
        #expect(removed.removed == 1)
        let remaining = try ITunesDBParser(data: Data(contentsOf: volume.databaseURL)).parse().tracks
        #expect(remaining.map(\.mediaType) == [1])
        #expect(FileManager.default.fileExists(atPath: video.sourcePath))
    }

    @MainActor
    @Test func videoSelectionDefaultsOff() {
        let settings = DeviceSyncSettings(deviceID: "test")
        #expect(settings.selection.videoScope == .none)
        settings.videoScope = .selected
        settings.selectedVideos = ["one"]
        #expect(settings.selection.videos == ["one"])
        #expect(IPodDevice.preview.supportsMusicVideos)
        #expect(!IPodDevice.previewNano.supportsMusicVideos)
    }

    @MainActor
    @Test func plansOnlyPlayableVideosInScope() async {
        var library = SyncLibrarySnapshot(tracks: [], playlists: [], preservingAlbumArtist: false)
        let request = SyncRequest(sourceURL: URL(filePath: "/Videos/one.mp4"), tags: TrackTags(title: "One"),
                                  kind: .musicVideo)
        library.videos = VideoLibrary(items: [
            MusicVideo(url: request.sourceURL, request: request, warning: "Profile warning"),
            MusicVideo(url: URL(filePath: "/Videos/two.mov"), request: nil, warning: "Skipped")
        ])
        let empty = ITunesDatabase(version: 0x19, databaseID: 1, tracks: [], playlists: [])
        func plan(_ scope: SyncScope, selected: Set<String> = []) async -> SyncPlan {
            let selection = SyncSelection(videoScope: scope, videos: selected)
            return await SyncPlanInput(library: library, selection: selection, onDevice: empty,
                                       manifest: LoadedSyncManifest()).plan()
        }
        #expect(await plan(.none).isEmpty)
        #expect(await plan(.selected).isEmpty)
        #expect(await plan(.selected, selected: [request.sourcePath]).requests == [request])
        #expect(await plan(.all).requests == [request])
    }

    @Test func unavailableFolderIsDistinctFromEmptyFolder() async throws {
        let volume = try TemporaryIPodVolume(database: nil)
        let missing = await VideoLibrary.scan(volume.url.appending(path: "absent"))
        #expect(missing.error != nil)
        #expect(missing.folderPath == nil)
        let empty = await VideoLibrary.scan(volume.url)
        #expect(empty.folderPath != nil)
        #expect(empty.items.isEmpty)
    }
}
