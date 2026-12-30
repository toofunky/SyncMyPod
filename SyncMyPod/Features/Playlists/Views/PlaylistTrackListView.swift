import SwiftData
import SwiftUI

struct PlaylistTrackListView: View {
    @Bindable var playlist: LibraryPlaylist
    let entries: [PlaylistEntry]

    @Binding var selection: Set<PlaylistEntry.ID>

    @Environment(MusicPlayerModel.self) private var player: MusicPlayerModel?
    @Query(filter: LibraryPlaylist.favoritesFilter) private var favorites: [LibraryPlaylist]
    @State private var lyricsTrack: LibraryTrack?
    @State private var lyricsTrackToRemove: LibraryTrack?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            PlaylistHeaderView(playlist: playlist, entries: entries)
            Divider()
            if entries.isEmpty {
                ContentUnavailableView("No Songs", systemImage: "music.note", description: Text(emptyMessage))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                trackList
            }
        }
    }

    private var emptyMessage: LocalizedStringKey {
        if playlist.isFavoriteAlbums { return "Click the heart beside an album title in Albums." }
        return playlist.isFavoriteSongs
            ? "Right-click songs in Songs and choose “Favorite”."
            : "Add songs from Music Library with “Add to Playlist”."
    }

    private var trackList: some View {
        ScrollViewReader { proxy in
            list
                .onAppear {
                    guard let first = selection.filter({ $0 < entries.count }).min() else { return }
                    proxy.scrollTo(first, anchor: .center)
                }
        }
    }

    private var list: some View {
        List(selection: $selection) {
            ForEach(entries) {
                PlaylistTrackRow(entry: $0)
                    .moveDisabled(playlist.isFavoriteAlbums)
            }
                .onMove { offsets, destination in
                    playlist.trackPaths.move(fromOffsets: offsets, toOffset: destination)
                    selection = []
                }
        }
        .contextMenu(forSelectionType: PlaylistEntry.ID.self) { ids in
            Button("Remove from Playlist", systemImage: "minus.circle") { remove(ids) }
                .disabled(ids.isEmpty || playlist.isFavoriteAlbums)
            Divider()
            SongMenuItems(tracks: tracks(ids), favorites: favorites.first,
                          actions: SongMenuActions(editLyrics: { lyricsTrack = $0 },
                                                   removeLyrics: { lyricsTrackToRemove = $0 }))
        } primaryAction: { ids in
            play(ids)
        }
        .onDeleteCommand { remove(selection) }
        .modifier(LyricsEditingModifier(editing: $lyricsTrack, removing: $lyricsTrackToRemove))
        // Rows are identified by position, so unfavoriting from Favorites would leave the selection on other songs.
        .onChange(of: entries.count) { selection = [] }
    }

    /// The selected songs in playlist order, each once; songs missing from the library are skipped.
    private func tracks(_ ids: Set<PlaylistEntry.ID>) -> [LibraryTrack] {
        var seen = Set<String>()
        return entries.filter { ids.contains($0.id) }.compactMap(\.track).filter { seen.insert($0.filePath).inserted }
    }

    /// Songs missing from the library are skipped.
    private func play(_ ids: Set<PlaylistEntry.ID>) {
        guard let id = ids.min(), entries.indices.contains(id), entries[id].track != nil else { return }
        let tracks = entries.compactMap(\.track)
        player?.play(tracks, startingAt: entries[..<id].count { $0.track != nil })
    }

    private func remove(_ ids: Set<PlaylistEntry.ID>) {
        guard !playlist.isFavoriteAlbums else { return }
        playlist.trackPaths.remove(atOffsets: IndexSet(ids))
        selection = []
    }
}

#if DEBUG
#Preview {
    let playlist = LibraryPlaylist.preview
    PlaylistTrackListView(playlist: playlist,
                          entries: PlaylistEntry.entries(of: playlist, in: LibraryTrack.previewTracks),
                          selection: .constant([]))
        .modelContainer(.emptyPreview)
}
#endif
