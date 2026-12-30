import Foundation

nonisolated extension IPodControlFiles {
    /// An empty manifest when there's none or it can't be read, so matching falls back to tags.
    func manifest() -> SyncManifest {
        guard let data = try? Data(contentsOf: manifestURL) else { return SyncManifest() }
        return (try? PropertyListDecoder().decode(SyncManifest.self, from: data)) ?? SyncManifest()
    }

    /// Binary so modification dates round-trip exactly.
    func save(_ manifest: SyncManifest) throws {
        let encoder = PropertyListEncoder()
        encoder.outputFormat = .binary
        try encoder.encode(manifest).write(to: manifestURL, options: .atomic)
    }

    /// The manifest for `onDevice` after relinking renamed files and adopting library files already on the iPod,
    /// saved if that changed it. Pass `libraryFolder` to find entries whose file was deleted.
    @concurrent
    func manifest(adopting requests: [SyncRequest], onDevice: [ITunesTrack],
                  libraryFolder: String?, videos: VideoLibrary? = nil, movies: VideoLibrary? = nil,
                  tvShows: VideoLibrary? = nil) async -> LoadedSyncManifest {
        var manifest = manifest().valid(for: Set(onDevice.map(\.databaseID)))
        let libraryPaths = Set(requests.map(\.sourcePath))
        let videoIDs = Set(onDevice.filter { $0.videoKind != nil }.map(\.databaseID))
        let audioPaths = manifest.entries.filter { !videoIDs.contains($0.value.databaseID) }.keys
        var missing = libraryFolder.map {
            MissingSourceFinder(folderPath: $0).missing(audioPaths, notIn: libraryPaths)
        } ?? []
        // Only manage videos copied by this app. Never adopt an unrelated video just because its tags match.
        let collections = [videos, movies, tvShows].compactMap { $0 }
        let videoRequests = collections.flatMap { $0.items.compactMap(\.request) }
        for videos in collections {
            guard let folder = videos.folderPath else { continue }
            let ids = Set(onDevice.filter { $0.videoKind == videos.kind }.map(\.databaseID))
            let paths = manifest.entries.filter { ids.contains($0.value.databaseID) }.keys
            missing.formUnion(RemovedSourceFinder(folderPath: folder).missing(paths, known: Set(videos.items.map(\.id))))
        }
        let relinked = manifest.relink(requests + videoRequests, onDevice: onDevice, missing: missing)
        let adopted = manifest.adopt(requests, onDevice: onDevice)
        let adoptedLoosely = manifest.adoptLoosely(requests, onDevice: onDevice)
        if relinked || adopted || adoptedLoosely { try? save(manifest) }
        let orphaned = missing.compactMap { manifest.entries[$0]?.databaseID }
        let duplicates = manifest.duplicates(among: onDevice, of: requests)
        return LoadedSyncManifest(manifest: manifest, strayDatabaseIDs: duplicates.union(orphaned))
    }
}
