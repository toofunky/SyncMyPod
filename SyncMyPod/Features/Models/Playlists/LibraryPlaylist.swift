import Foundation
import SwiftData

@Model
nonisolated final class LibraryPlaylist {
    static let untitledName = "Untitled Playlist"
    static let favoritesName = String(localized: "Favorite Songs")

    @Attribute(.unique) var playlistID: UUID
    var name: String
    var createdAt: Date
    /// Library file paths in play order; a song may appear more than once.
    var trackPaths: [String] = []
    /// Position in the sidebar; nil for playlists that have never been reordered.
    var sortIndex: Int?
    /// Optional because playlists saved before Favorites existed hold `NULL`.
    @Attribute(originalName: "isFavoritesFlag") var isFavoriteSongsFlag: Bool?
    /// Only Favorite Albums stores album IDs. Its songs follow the current library.
    var favoriteAlbumIDs: [String]?

    var isFavoriteAlbums: Bool { favoriteAlbumIDs != nil }
    var isBuiltIn: Bool { isFavoriteSongs || isFavoriteAlbums }

    func resolvedPaths(in tracks: [LibraryTrack]) -> [String] {
        guard let ids = favoriteAlbumIDs else { return trackPaths }
        guard !ids.isEmpty else { return [] }
        let keys = Set(ids)
        let groups = Dictionary(grouping: tracks.filter { keys.contains($0.syncAlbumKey) }, by: \.syncAlbumKey)
        return ids.flatMap { LibraryTrack.albumOrdered(groups[$0] ?? []) }.map(\.filePath)
    }

    init(name: String = LibraryPlaylist.untitledName, trackPaths: [String] = []) {
        playlistID = UUID()
        self.name = name
        createdAt = .now
        self.trackPaths = trackPaths
    }

    /// The built-in playlist of favorite songs, which can be renamed but not deleted.
    var isFavoriteSongs: Bool { isFavoriteSongsFlag ?? false }

    func append(_ tracks: [LibraryTrack]) {
        trackPaths += tracks.map(\.filePath)
    }
}

#if DEBUG
extension LibraryPlaylist {
    static let preview = LibraryPlaylist(name: "Road Trip", trackPaths: LibraryTrack.previewTracks.map(\.filePath))
}
#endif
