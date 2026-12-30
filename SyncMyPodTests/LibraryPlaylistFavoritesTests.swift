import Foundation
import SwiftData
import Testing
@testable import SyncMyPod

struct LibraryPlaylistFavoritesTests {
    let context: ModelContext

    init() throws {
        let container = try ModelContainer(for: Schema(MusicLibrarySchema.models),
                                           configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        context = ModelContext(container)
    }

    @Test func ensureFavoriteSongsCreatesExactlyOnePlaylist() throws {
        let first = LibraryPlaylist.ensureFavoriteSongs(in: context)
        let second = LibraryPlaylist.ensureFavoriteSongs(in: context)
        #expect(first.playlistID == second.playlistID)
        #expect(first.name == LibraryPlaylist.favoritesName)
        #expect(try context.fetch(FetchDescriptor<LibraryPlaylist>()).count == 1)
    }

    @Test func favoritingSkipsSongsAlreadyFavorited() {
        let favorites = LibraryPlaylist.ensureFavoriteSongs(in: context)
        let tracks = [LibraryTrack(filePath: "/Music/a.m4a"), LibraryTrack(filePath: "/Music/b.m4a")]
        favorites.setFavorite([tracks[0]], true)
        favorites.setFavorite(tracks + [tracks[1]], true)
        #expect(favorites.trackPaths == ["/Music/a.m4a", "/Music/b.m4a"])
        #expect(favorites.isFavorite(tracks[1]))
    }

    @Test func unfavoritingRemovesEveryCopy() {
        let favorites = LibraryPlaylist.ensureFavoriteSongs(in: context)
        let track = LibraryTrack(filePath: "/Music/a.m4a")
        favorites.trackPaths = ["/Music/a.m4a", "/Music/b.m4a", "/Music/a.m4a"]
        favorites.setFavorite([track], false)
        #expect(favorites.trackPaths == ["/Music/b.m4a"])
        #expect(!favorites.isFavorite(track))
    }

    @Test func renamedFavoritesIsStillFound() {
        let favorites = LibraryPlaylist.ensureFavoriteSongs(in: context)
        favorites.name = "Favorite Songs"
        let found = LibraryPlaylist.ensureFavoriteSongs(in: context)
        #expect(found.playlistID == favorites.playlistID)
        #expect(found.isFavoriteSongs)
        #expect(found.name == "Favorite Songs")
    }

    @Test func ordinaryPlaylistsAreNotFavorites() {
        #expect(!LibraryPlaylist(name: "Road Trip").isFavoriteSongs)
    }

    @MainActor
    @Test func favoriteAlbumsFollowLibraryAndSync() throws {
        let songs = LibraryPlaylist.ensureFavoriteSongs(in: context)
        let albums = LibraryPlaylist.ensureFavoriteAlbums(in: context)
        try context.save()
        #expect(LibraryPlaylist.ensureFavoriteAlbums(in: context).playlistID == albums.playlistID)
        #expect(try sidebar() == [songs.name, albums.name])
        let first = LibraryTrack(filePath: "/Music/first.m4a")
        let second = LibraryTrack(filePath: "/Music/second.m4a")
        let other = LibraryTrack(filePath: "/Music/other.m4a")
        first.trackNumber = 1
        second.trackNumber = 2
        other.artist = "Another Artist"
        albums.favoriteAlbumIDs = [first.syncAlbumKey]
        #expect(albums.resolvedPaths(in: [first]) == [first.filePath])
        let tracks = [second, other, first]
        #expect(PlaylistEntry.entries(of: albums, in: tracks).map(\.path) == [first.filePath, second.filePath])
        let snapshot = SyncLibrarySnapshot(tracks: tracks, playlists: [albums], preservingAlbumArtist: true)
        #expect(snapshot.playlistNodes.first?.trackCount == 2)
        #expect(snapshot.playlists.first?.request.tracks.count == 2)
        #expect(songs.trackPaths.isEmpty)
        albums.favoriteAlbumIDs = []
        #expect(albums.resolvedPaths(in: tracks).isEmpty)
    }

    private func sidebar() throws -> [String] {
        try context.fetch(FetchDescriptor(sortBy: LibraryPlaylist.sidebarOrder)).map(\.name)
    }

    @Test func droppingAPlaylistAboveFavoritesKeepsFavoritesFirst() throws {
        LibraryPlaylist.ensureFavoriteSongs(in: context)
        for (index, name) in ["Road Trip", "Gym"].enumerated() {
            let playlist = LibraryPlaylist(name: name)
            playlist.sortIndex = index
            context.insert(playlist)
        }
        let playlists = try context.fetch(FetchDescriptor(sortBy: LibraryPlaylist.sidebarOrder))
        LibraryPlaylist.move(playlists, fromOffsets: [2], toOffset: 0)
        #expect(try sidebar() == [LibraryPlaylist.favoritesName, "Gym", "Road Trip"])
    }

    @Test func playlistsWithoutAPositionGoBelowFavoritesInTheOrderTheyWereMade() throws {
        let favorites = LibraryPlaylist.ensureFavoriteSongs(in: context)
        favorites.sortIndex = 3
        let ordered = LibraryPlaylist(name: "Ordered")
        ordered.sortIndex = 0
        context.insert(ordered)
        for (offset, name) in ["Older", "Newer"].enumerated() {
            let playlist = LibraryPlaylist(name: name)
            playlist.createdAt = .now.addingTimeInterval(Double(offset))
            context.insert(playlist)
        }
        LibraryPlaylist.ensureFavoriteSongs(in: context)
        #expect(try sidebar() == [LibraryPlaylist.favoritesName, "Ordered", "Older", "Newer"])
    }
}
