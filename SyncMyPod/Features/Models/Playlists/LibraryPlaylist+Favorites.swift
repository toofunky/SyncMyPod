import Foundation
import SwiftData

extension LibraryPlaylist {
    static let favoritesFilter = #Predicate<LibraryPlaylist> { $0.isFavoriteSongsFlag == true }

    /// Creates the Favorites playlist at the top of the list if the library doesn't have one yet, and keeps it there.
    @discardableResult
    static func ensureFavoriteSongs(in context: ModelContext) -> LibraryPlaylist {
        let descriptor = FetchDescriptor(predicate: favoritesFilter)
        if let existing = try? context.fetch(descriptor).first {
            if existing.name == "Favorites" {
                existing.name = favoritesName
            }
            repairOrder(in: context)
            return existing
        }
        let favorites = LibraryPlaylist(name: favoritesName)
        favorites.isFavoriteSongsFlag = true
        favorites.sortIndex = -1
        context.insert(favorites)
        return favorites
    }

    @discardableResult
    static func ensureFavoriteAlbums(in context: ModelContext) -> LibraryPlaylist {
        let playlists = (try? context.fetch(FetchDescriptor<LibraryPlaylist>())) ?? []
        if let existing = playlists.first(where: \.isFavoriteAlbums) { return existing }
        let playlist = LibraryPlaylist(name: String(localized: "Favorite Albums"))
        playlist.favoriteAlbumIDs = []
        context.insert(playlist)
        repairOrder(in: context)
        return playlist
    }

    func isFavorite(_ track: LibraryTrack) -> Bool {
        trackPaths.contains(track.filePath)
    }

    /// Favoriting skips songs already here; unfavoriting removes every copy.
    func setFavorite(_ tracks: [LibraryTrack], _ isFavorite: Bool) {
        let paths = tracks.map(\.filePath)
        if isFavorite {
            var existing = Set(trackPaths)
            trackPaths += paths.filter { existing.insert($0).inserted }
        } else {
            let removed = Set(paths)
            trackPaths.removeAll { removed.contains($0) }
        }
    }
}
