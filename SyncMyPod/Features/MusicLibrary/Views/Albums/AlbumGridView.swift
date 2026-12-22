import SwiftData
import SwiftUI

struct AlbumGridView: View {
    private static let gridSpacing = 16.0

    let tracks: [LibraryTrack]
    var searchText = ""
    @Binding var selection: LibraryAlbum.ID?

    @Environment(MusicPlayerModel.self) private var player: MusicPlayerModel?
    @AppStorage("albumGridColumns") private var columnCount = 4.0
    @AppStorage("albumSortOrder") private var sortOrder = AlbumSortOrder.albumArtist
    @State private var albums: [LibraryAlbum] = []
    @State private var visibleAlbums: [LibraryAlbum] = []
    @State private var scrollTarget: LibraryAlbum.ID?
    @State private var selectedTrackID: LibraryTrack.ID?

    var body: some View {
        VStack(spacing: 0) {
            AlbumGridControls(sortOrder: $sortOrder, columnCount: $columnCount)
            grid
        }
        .overlay {
            if visibleAlbums.isEmpty && !searchText.isEmpty {
                ContentUnavailableView.search(text: searchText)
            }
        }
        .onChange(of: tracks) { reloadAlbums() }
        .onModelContextSave { reloadAlbums() }
        .onAppear {
            albums = LibraryAlbum.albums(from: tracks)
            updateVisibleAlbums(revealingSelection: true)
        }
        .onChange(of: selection, initial: true) { rememberSelectedTrack() }
        .onChange(of: sortOrder) { updateVisibleAlbums(revealingSelection: true) }
        .onChange(of: searchText) { updateVisibleAlbums(revealingSelection: true) }
    }

    private var grid: some View {
        ScrollViewReader { proxy in
            scrollView
                .onChange(of: scrollTarget) {
                    guard let scrollTarget else { return }
                    proxy.scrollTo(scrollTarget, anchor: .center)
                    self.scrollTarget = nil
                }
        }
    }

    private var scrollView: some View {
        ScrollView {
            LazyVGrid(columns: gridColumns, spacing: Self.gridSpacing) {
                ForEach(visibleAlbums) { album in
                    Button { toggle(album) } label: {
                        AlbumGridCell(album: album, isSelected: album.id == selection)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding()
            .padding(.bottom, player == nil ? 0 : MusicPlayerOverlay.clearance)
        }
        // Keep the player clearance inside the content so the bottom rows receive clicks.
        .contentMargins(.bottom, 0, for: .scrollContent)
    }

    private var gridColumns: [GridItem] {
        let range = AlbumGridControls.columnRange
        let count = Int(min(max(columnCount, range.lowerBound), range.upperBound))
        return Array(repeating: GridItem(.flexible(), spacing: Self.gridSpacing, alignment: .top), count: count)
    }

    private func toggle(_ album: LibraryAlbum) {
        selection = selection == album.id ? nil : album.id
    }

    /// Changing an album's artist or title gives it a new ID, so the selection follows one of its songs.
    private func reloadAlbums() {
        albums = LibraryAlbum.albums(from: tracks)
        let isSelectionGone = selection.map { id in !albums.contains { $0.id == id } } ?? false
        if isSelectionGone {
            selection = tracks.first { $0.id == selectedTrackID }?.syncAlbumKey
        }
        updateVisibleAlbums(revealingSelection: isSelectionGone)
    }

    private func rememberSelectedTrack() {
        selectedTrackID = tracks.first { $0.syncAlbumKey == selection }?.id
    }

    private func updateVisibleAlbums(revealingSelection: Bool = false) {
        let query = TrackSearchQuery(searchText)
        visibleAlbums = sortOrder.sorted(albums.filter { $0.matches(query) })
        if revealingSelection, let selection, visibleAlbums.contains(where: { $0.id == selection }) {
            scrollTarget = selection
        }
    }
}

#if DEBUG
#Preview {
    @Previewable @State var selection: LibraryAlbum.ID?
    AlbumGridView(tracks: LibraryTrack.previewTracks, selection: $selection)
        .frame(width: 700, height: 500)
}
#endif
