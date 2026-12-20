import SwiftData
import SwiftUI

struct LibraryTrackTableView: View {
    private static let nowPlayingColumnWidth = 16.0
    private static let autoscrollDelay = Duration.milliseconds(350)

    private struct AutoscrollRequest: Equatable {
        let trackPath: String
        let nonce: Int
    }

    let tracks: [LibraryTrack]
    @Binding var selection: Set<LibraryTrack.ID>
    var searchText = ""
    var showPlaylist: ((LibraryPlaylist) -> Void)?

    @Environment(MusicPlayerModel.self) private var player: MusicPlayerModel?
    @Query(sort: LibraryPlaylist.sidebarOrder) private var playlists: [LibraryPlaylist]
    @State private var sortOrder = [KeyPathComparator(\LibraryTrack.albumArtist)]
    @State private var sortedTracks: [LibraryTrack] = []
    @State private var sortKeys: [LibraryTrackSortKey] = []
    @State private var sortedBy: KeyPathComparator<LibraryTrack>?
    @State private var filteredBy = ""
    @State private var scrollTarget: LibraryTrack.ID?
    @State private var autoscrollRequest: AutoscrollRequest?
    @State private var autoscrollNonce = 0
    @State private var skipAutoscrollForPath: String?
    @State private var tagsTracks: [LibraryTrack]?
    @State private var lyricsTrack: LibraryTrack?
    @State private var lyricsTrackToRemove: LibraryTrack?
    @State private var newPlaylistTracks: [LibraryTrack]?
    @State private var duplicateAddition: PlaylistAddition?
    @AppStorage("libraryTableColumns") private var columnCustomization = TableColumnCustomization<LibraryTrack>()

    var body: some View {
        ScrollViewReader { proxy in
            table
                .onChange(of: scrollTarget) {
                    guard let scrollTarget else { return }
                    proxy.scrollTo(scrollTarget, anchor: .center)
                    self.scrollTarget = nil
                }
        }
        .onChange(of: selection.isEmpty, initial: true) {
            player?.hasSongSelection = !selection.isEmpty
        }
        .onDisappear {
            player?.visibleSongs = []
            player?.hasSongSelection = false
        }
        .toolbar {
            ToolbarItem {
                Button("Edit Tags…", systemImage: "tag") { tagsTracks = shownTracks(selection) }
                    .keyboardShortcut("i")
                    .disabled(selection.isEmpty)
            }
        }
    }

    private var table: some View {
        Table(sortedTracks, selection: $selection, sortOrder: $sortOrder,
              columnCustomization: $columnCustomization) {
            nowPlayingColumn
            positionColumns
            tagColumns
            audioColumns
        }
        // A fresh table lays out only visible rows; diffing a reorder or inserted search results
        // builds a row view for every changed track.
        .id(sortedBy)
        .id(filteredBy)
        .contextMenu(forSelectionType: LibraryTrack.ID.self) { ids in
            LibraryTrackContextMenu(tracks: shownTracks(ids), playlists: playlists, actions: songActions)
        } primaryAction: { ids in
            play(ids)
        }
        .modifier(TagEditingModifier(tracks: $tagsTracks))
        .modifier(LyricsEditingModifier(editing: $lyricsTrack, removing: $lyricsTrackToRemove))
        .modifier(NewPlaylistModifier(tracks: $newPlaylistTracks))
        .modifier(DuplicatePlaylistSongsModifier(addition: $duplicateAddition))
        .onChange(of: tracks) {
            sortKeys = LibraryTrack.sortKeys(for: tracks)
            updateRows()
        }
        .onAppear {
            skipAutoscrollForPath = nil
            sortKeys = LibraryTrack.sortKeys(for: tracks)
            updateRows(revealingSelection: true)
        }
        .onChange(of: sortOrder) { updateRows(revealingSelection: true) }
        .onChange(of: searchText) { updateRows(revealingSelection: true) }
        .onChange(of: player?.currentTrack?.filePath) { _, newPath in
            guard let newPath else {
                autoscrollRequest = nil
                return
            }
            if skipAutoscrollForPath == newPath {
                skipAutoscrollForPath = nil
                autoscrollRequest = nil
            } else {
                requestAutoscrollToPlayingTrack(for: newPath)
            }
        }
        .task(id: autoscrollRequest) {
            guard let request = autoscrollRequest else { return }
            try? await Task.sleep(for: Self.autoscrollDelay)
            guard !Task.isCancelled else { return }
            scrollTarget = sortedTracks.first { $0.filePath == request.trackPath }?.id
        }
    }

    /// Every column must sort; file paths aren't a sort field, so clicking this one restores the default order.
    private var nowPlayingColumn: some TableColumnContent<LibraryTrack, KeyPathComparator<LibraryTrack>> {
        TableColumn("", sortUsing: KeyPathComparator(\LibraryTrack.filePath)) { track in
            NowPlayingIndicator(track: track)
        }
        .width(Self.nowPlayingColumnWidth)
        .customizationID("nowPlaying")
        .disabledCustomizationBehavior(.all)
    }

    @TableColumnBuilder<LibraryTrack, KeyPathComparator<LibraryTrack>>
    private var positionColumns: some TableColumnContent<LibraryTrack, KeyPathComparator<LibraryTrack>> {
        TableColumn("Track #", value: \.trackNumber) { track in
            Text(track.trackPosition.displayText)
                .monospacedDigit()
        }
        .customizationID("trackNumber")
        TableColumn("Disc #", value: \.discNumber) { track in
            Text(track.discPosition.displayText)
                .monospacedDigit()
        }
        .customizationID("discNumber")
    }

    @TableColumnBuilder<LibraryTrack, KeyPathComparator<LibraryTrack>>
    private var tagColumns: some TableColumnContent<LibraryTrack, KeyPathComparator<LibraryTrack>> {
        TableColumn("Title", value: \.title) { LibraryTrackTitleCell(track: $0) }
            .customizationID("title")
            .disabledCustomizationBehavior(.visibility)
        TableColumn("Artist", value: \.artist)
            .customizationID("artist")
        TableColumn("Album Artist", value: \.albumArtist)
            .customizationID("albumArtist")
        TableColumn("Album", value: \.album)
            .customizationID("album")
        TableColumn("Composer", value: \.composer)
            .customizationID("composer")
            .defaultVisibility(.hidden)
        TableColumn("Genre", value: \.genre)
            .customizationID("genre")
        TableColumn("Year", value: \.year) { track in
            Text(track.yearText)
                .monospacedDigit()
        }
        .customizationID("year")
    }

    @TableColumnBuilder<LibraryTrack, KeyPathComparator<LibraryTrack>>
    private var audioColumns: some TableColumnContent<LibraryTrack, KeyPathComparator<LibraryTrack>> {
        TableColumn("Time", value: \.duration) { track in
            Text(Duration.seconds(track.duration), format: .time(pattern: .minuteSecond))
                .monospacedDigit()
        }
        .customizationID("duration")
        TableColumn("Bitrate", value: \.bitrate) { track in
            Text("\(track.bitrate) kbps")
                .monospacedDigit()
        }
        .customizationID("bitrate")
        TableColumn("Codec", value: \.codecName)
            .customizationID("codec")
    }

    /// Also drops hidden tracks from the selection so Edit Tags never edits rows the search hides.
    /// Revealing scrolls to the first selected row, since a rebuilt table starts at the top.
    private func updateRows(revealingSelection: Bool = false) {
        sortedBy = sortOrder.first
        filteredBy = searchText
        let query = TrackSearchQuery(searchText)
        let keys = sortKeys.filter { $0.matches(query) }
        if let primary = sortedBy {
            sortedTracks = LibraryTrack.sorted(tracks, keys: keys, by: primary)
        } else {
            sortedTracks = keys.map { tracks[$0.index] }
        }
        player?.visibleSongs = sortedTracks
        selection.formIntersection(sortedTracks.map(\.id))
        if revealingSelection {
            scrollTarget = sortedTracks.first { selection.contains($0.id) }?.id
            if scrollTarget == nil {
                requestAutoscrollToPlayingTrack()
            } else {
                autoscrollRequest = nil
            }
        }
    }

    private func requestAutoscrollToPlayingTrack(for path: String? = nil) {
        guard let targetPath = path ?? player?.currentTrack?.filePath,
              sortedTracks.contains(where: { $0.filePath == targetPath }) else {
            autoscrollRequest = nil
            return
        }
        autoscrollNonce += 1
        autoscrollRequest = AutoscrollRequest(trackPath: targetPath, nonce: autoscrollNonce)
    }

    private func shownTracks(_ ids: Set<LibraryTrack.ID>) -> [LibraryTrack] {
        sortedTracks.filter { ids.contains($0.id) }
    }

    private var songActions: SongMenuActions {
        SongMenuActions(editTags: { tagsTracks = $0 }, editLyrics: { lyricsTrack = $0 },
                        removeLyrics: { lyricsTrackToRemove = $0 }, newPlaylist: { newPlaylistTracks = $0 },
                        confirmDuplicates: { duplicateAddition = $0 }, showPlaylist: showPlaylist)
    }

    /// Plays the first double-clicked song, then the ones after it in the order shown.
    private func play(_ ids: Set<LibraryTrack.ID>) {
        guard let index = sortedTracks.firstIndex(where: { ids.contains($0.id) }) else { return }
        let track = sortedTracks[index]
        skipAutoscrollForPath = track.filePath == player?.currentTrack?.filePath ? nil : track.filePath
        autoscrollRequest = nil
        player?.play(sortedTracks, startingAt: index)
    }
}

#if DEBUG
#Preview {
    LibraryTrackTableView(tracks: LibraryTrack.previewTracks, selection: .constant([]))
        .environment(\.libraryAddTargets, LibraryAddTarget.previews)
        .modelContainer(.emptyPreview)
}
#endif
