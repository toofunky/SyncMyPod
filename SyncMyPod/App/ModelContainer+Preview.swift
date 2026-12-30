import SwiftData

#if DEBUG
extension ModelContainer {
    static let preview: ModelContainer = {
        let container = makeInMemory()
        container.mainContext.insert(LibraryFolder.preview)
        LibraryTrack.previewTracks.forEach(container.mainContext.insert)
        container.mainContext.insert(LibraryPlaylist.preview)
        LibraryPlaylist.ensureFavoriteSongs(in: container.mainContext)
        LibraryPlaylist.ensureFavoriteAlbums(in: container.mainContext)
            .setFavorite([LibraryTrack.previewTracks[0]], true)
        container.mainContext.insert(Podcast.preview)
        container.mainContext.insert(Audiobook.preview)
        return container
    }()

    static let emptyPreview = makeInMemory()

    static func makeInMemory() -> ModelContainer {
        do {
            return try ModelContainer(for: Schema(MusicLibrarySchema.models),
                                      configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        } catch {
            fatalError("Couldn't create in-memory container: \(error)")
        }
    }
}
#endif
