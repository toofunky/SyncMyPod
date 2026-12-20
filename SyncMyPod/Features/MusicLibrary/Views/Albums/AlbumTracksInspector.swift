import SwiftData
import SwiftUI

struct AlbumTracksInspector: View {
    let albumID: LibraryAlbum.ID?
    var showPlaylist: ((LibraryPlaylist) -> Void)?

    @Environment(MusicPlayerModel.self) private var player: MusicPlayerModel?
    @Query private var tracks: [LibraryTrack]
    @Query(sort: LibraryPlaylist.sidebarOrder) private var playlists: [LibraryPlaylist]
    @State private var albumTracks: [LibraryTrack] = []
    @State private var tagsTracks: [LibraryTrack]?
    @State private var lyricsTrack: LibraryTrack?
    @State private var lyricsTrackToRemove: LibraryTrack?
    @State private var newPlaylistTracks: [LibraryTrack]?
    @State private var duplicateAddition: PlaylistAddition?

    var body: some View {
        content
            .modifier(TagEditingModifier(tracks: $tagsTracks))
            .modifier(LyricsEditingModifier(editing: $lyricsTrack, removing: $lyricsTrackToRemove))
            .modifier(NewPlaylistModifier(tracks: $newPlaylistTracks))
            .modifier(DuplicatePlaylistSongsModifier(addition: $duplicateAddition))
            .onChange(of: albumID, initial: true) { updateAlbumTracks() }
            .onChange(of: tracks) { updateAlbumTracks() }
            .onModelContextSave { updateAlbumTracks() }
    }

    @ViewBuilder
    private var content: some View {
        if let albumID, !albumTracks.isEmpty {
            // Measure the square artwork and tracks together to avoid AppKit list row remeasurement loops.
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    AlbumTracksHeader(album: LibraryAlbum(key: albumID, tracks: albumTracks),
                                      duration: albumTracks.reduce(0) { $0 + $1.duration })
                        .padding(.bottom, 6)
                    ForEach(discNumbers, id: \.self) { disc in
                        discSection(disc)
                    }
                }
                .padding()
                .padding(.bottom, player == nil ? 0 : MusicPlayerOverlay.clearance)
            }
            // Keep player clearance in the scrolling content so the entire viewport accepts clicks.
            .contentMargins(.bottom, 0, for: .scrollContent)
            .id(albumID)
        } else {
            ContentUnavailableView("No Album Selected", systemImage: "square.stack",
                                   description: Text("Click an album to see its songs."))
        }
    }

    @ViewBuilder
    private func discSection(_ disc: Int) -> some View {
        let rows = ForEach(albumTracks.filter { $0.discNumber == disc }) { track in
            AlbumTrackRow(track: track, albumArtist: albumTracks[0].syncArtist)
                // Keep the space between titles inside each row's double-click target.
                .padding(.vertical, 6)
                .contentShape(.rect)
                .simultaneousGesture(TapGesture(count: 2).onEnded { play(track) })
                .contextMenu {
                    LibraryTrackContextMenu(tracks: [track], playlists: playlists, actions: songActions)
                }
        }
        if discNumbers.count > 1 {
            Section(disc > 0 ? "Disc \(disc)" : "Other") { rows }
        } else {
            Section { rows }
        }
    }

    private var songActions: SongMenuActions {
        SongMenuActions(editTags: { tagsTracks = $0 }, editLyrics: { lyricsTrack = $0 },
                        removeLyrics: { lyricsTrackToRemove = $0 }, newPlaylist: { newPlaylistTracks = $0 },
                        confirmDuplicates: { duplicateAddition = $0 }, showPlaylist: showPlaylist)
    }

    private var discNumbers: [Int] {
        var seen = Set<Int>()
        return albumTracks.map(\.discNumber).filter { seen.insert($0).inserted }
    }

    private func play(_ track: LibraryTrack) {
        guard let index = albumTracks.firstIndex(where: { $0.id == track.id }) else { return }
        player?.play(albumTracks, startingAt: index)
    }

    private func updateAlbumTracks() {
        guard let albumID else { return albumTracks = [] }
        albumTracks = LibraryTrack.albumOrdered(tracks.filter { $0.syncAlbumKey == albumID })
    }
}

#if DEBUG
#Preview {
    AlbumTracksInspector(albumID: LibraryAlbum.preview.id)
        .modelContainer(.preview)
}
#endif
