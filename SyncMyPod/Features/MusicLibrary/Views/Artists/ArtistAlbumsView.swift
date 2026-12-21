import SwiftData
import SwiftUI

/// Every album by one artist, each followed by its songs.
struct ArtistAlbumsView: View {
    let artistName: String
    let sections: [ArtistAlbumSection]
    @Binding var sortOrder: AlbumSortOrder
    var showPlaylist: ((LibraryPlaylist) -> Void)?

    @Environment(MusicPlayerModel.self) private var player: MusicPlayerModel?
    @Query(sort: LibraryPlaylist.sidebarOrder) private var playlists: [LibraryPlaylist]
    @State private var tagsTracks: [LibraryTrack]?
    @State private var lyricsTrack: LibraryTrack?
    @State private var lyricsTrackToRemove: LibraryTrack?
    @State private var newPlaylistTracks: [LibraryTrack]?
    @State private var duplicateAddition: PlaylistAddition?

    var body: some View {
        VStack(spacing: 0) {
            header
            albumList
        }
        .modifier(TagEditingModifier(tracks: $tagsTracks))
        .modifier(LyricsEditingModifier(editing: $lyricsTrack, removing: $lyricsTrackToRemove))
        .modifier(NewPlaylistModifier(tracks: $newPlaylistTracks))
        .modifier(DuplicatePlaylistSongsModifier(addition: $duplicateAddition))
    }

    private var songActions: SongMenuActions {
        SongMenuActions(editTags: { tagsTracks = $0 }, editLyrics: { lyricsTrack = $0 },
                        removeLyrics: { lyricsTrackToRemove = $0 }, newPlaylist: { newPlaylistTracks = $0 },
                        confirmDuplicates: { duplicateAddition = $0 }, showPlaylist: showPlaylist)
    }

    private var header: some View {
        HStack {
            Text(artistName)
                .font(.title.bold())
                .lineLimit(1)
            Spacer()
            Picker("Sort By", selection: $sortOrder) {
                ForEach(ArtistAlbumSection.sortOrders) { Text($0.title).tag($0) }
            }
            .pickerStyle(.menu)
            .fixedSize()
            .controlSize(.small)
        }
        .padding()
    }

    private var albumList: some View {
        ScrollView {
            LazyVStack(alignment: .leading) {
                ForEach(sections) { section in
                    ArtistAlbumRow(section: section, onPlay: play, playlists: playlists, actions: songActions)
                        .padding(.vertical)
                    if section.id != sections.last?.id {
                        Divider()
                    }
                }
            }
            .padding(.horizontal)
            .padding(.bottom, player == nil ? 0 : MusicPlayerOverlay.clearance)
        }
        // Keep the player clearance inside the content so the bottom rows receive clicks.
        .contentMargins(.bottom, 0, for: .scrollContent)
    }

    /// Plays on through the rest of the album and then the albums below it.
    private func play(_ track: LibraryTrack) {
        let tracks = sections.flatMap(\.tracks)
        guard let index = tracks.firstIndex(where: { $0.id == track.id }) else { return }
        player?.play(tracks, startingAt: index)
    }
}

#if DEBUG
#Preview {
    ArtistAlbumsView(artistName: "OutKast", sections: ArtistAlbumSection.sections(from: LibraryTrack.previewTracks),
                     sortOrder: .constant(.year))
        .frame(width: 500, height: 600)
        .modelContainer(.preview)
}
#endif
