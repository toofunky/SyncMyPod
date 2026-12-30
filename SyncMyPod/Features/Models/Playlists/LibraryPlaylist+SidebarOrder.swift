import Foundation
import SwiftData
import SwiftUI

extension LibraryPlaylist {
    static let sidebarOrder = [SortDescriptor(\LibraryPlaylist.sortIndex), SortDescriptor(\.createdAt)]

    static func nextSortIndex(after playlists: [LibraryPlaylist]) -> Int {
        (playlists.compactMap(\.sortIndex).max() ?? -1) + 1
    }

    /// Favorites stays first whatever is dropped above it.
    static func move(_ playlists: [LibraryPlaylist], fromOffsets source: IndexSet, toOffset destination: Int) {
        var reordered = playlists
        reordered.move(fromOffsets: source, toOffset: destination)
        let favoritesFirst = reordered.filter(\.isFavoriteSongs)
            + reordered.filter(\.isFavoriteAlbums)
            + reordered.filter { !$0.isBuiltIn }
        for (index, playlist) in favoritesFirst.enumerated() where playlist.sortIndex != index {
            playlist.sortIndex = index
        }
    }

    /// Gives playlists made without a position one at the end, in the order they were made, and puts Favorites
    /// above them all.
    static func repairOrder(in context: ModelContext) {
        let descriptor = FetchDescriptor<LibraryPlaylist>(sortBy: [SortDescriptor(\.createdAt)])
        guard let playlists = try? context.fetch(descriptor) else { return }
        let others = playlists.filter { !$0.isBuiltIn }
        var next = nextSortIndex(after: others)
        for playlist in others where playlist.sortIndex == nil {
            playlist.sortIndex = next
            next += 1
        }
        var lowest = others.compactMap(\.sortIndex).min() ?? 0
        if let albums = playlists.first(where: \.isFavoriteAlbums) {
            if (albums.sortIndex ?? lowest) >= lowest { albums.sortIndex = lowest - 1 }
            lowest = albums.sortIndex ?? lowest
        }
        for favorites in playlists where favorites.isFavoriteSongs && (favorites.sortIndex ?? lowest) >= lowest {
            favorites.sortIndex = lowest - 1
        }
    }
}
