import SwiftData
import SwiftUI

struct AlbumFavoriteToggle: View {
    @Environment(\.modelContext) private var context
    @Environment(\.favoriteAlbumIDs) private var favoriteAlbumIDs

    let albumID: LibraryAlbum.ID

    var body: some View {
        let isFavorite = favoriteAlbumIDs.contains(albumID)
        Toggle(isOn: Binding(get: { isFavorite }, set: { enabled in
            let playlist = LibraryPlaylist.ensureFavoriteAlbums(in: context)
            var ids = playlist.favoriteAlbumIDs ?? []
            ids.removeAll { $0 == albumID }
            if enabled { ids.append(albumID) }
            playlist.favoriteAlbumIDs = ids
        })) {
            Label("Favorite Album", systemImage: isFavorite ? "heart.fill" : "heart")
                .labelStyle(.iconOnly)
                .foregroundStyle(isFavorite ? Color.red : Color.secondary)
        }
        .toggleStyle(.button)
        .buttonStyle(.plain)
        .help("Favorite Album")
    }
}
