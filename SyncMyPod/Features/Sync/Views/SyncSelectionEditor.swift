import SwiftData
import SwiftUI

/// A tab for each kind of content, each choosing to sync all, the selected or none of it. Albums and genres share
/// one scope over songs, and a song syncs when either of them, or a synced playlist, selects it.
struct SyncSelectionEditor: View {
    @Bindable var settings: DeviceSyncSettings
    let library: SyncLibrarySnapshot
    var deviceKind = DeviceKind.iPod
    var includesSpokenWord = false

    @State private var category = SyncCategory.albums

    var body: some View {
        VStack(spacing: 0) {
            ViewThatFits(in: .horizontal) {
                categoryPicker.pickerStyle(.segmented).labelsHidden().fixedSize(horizontal: true, vertical: false)
                categoryPicker.pickerStyle(.menu)
            }
            .padding()
            SyncScopePicker(category: category, scope: scope(for: category))
                .padding([.horizontal, .bottom])
            Divider()
            content
        }
    }

    private var categoryPicker: some View {
        Picker("Show", selection: $category) {
            ForEach(categories) { Text(title(for: $0)).tag($0) }
        }
    }

    private var categories: [SyncCategory] {
        guard includesSpokenWord else { return SyncCategory.musicCategories }
        return SyncCategory.allCases.filter {
            switch $0 {
            case .musicVideos: library.videos != nil
            case .tvShows: library.tvShows != nil
            case .movies: library.movies != nil
            default: true
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        let scope = scope(for: category).wrappedValue
        if category == .tvShows, scope == .all, let shows = library.tvShows {
            VideoList(library: shows)
        } else if category == .movies, scope == .all, let movies = library.movies {
            VideoList(library: movies)
        } else if category == .musicVideos, scope == .all, let videos = library.videos {
            VideoList(library: videos)
        } else if scope == .selected {
            list
        } else {
            SyncScopeNotice(category: category, scope: scope, deviceKind: deviceKind)
        }
    }

    @ViewBuilder
    private var list: some View {
        switch category {
        case .tvShows:
            if let shows = library.tvShows { VideoList(library: shows, selection: $settings.selectedTVEpisodes) }
        case .movies:
            if let movies = library.movies { VideoList(library: movies, selection: $settings.selectedMovies) }
        case .musicVideos:
            if let videos = library.videos { VideoList(library: videos, selection: $settings.selectedVideos) }
        case .albums: SyncAlbumTreeView(artists: library.artists, selection: $settings.selectedAlbums)
        case .genres: SyncGenreListView(genres: library.genres, selection: $settings.selectedGenres)
        case .playlists: SyncPlaylistListView(playlists: library.playlistNodes, selection: $settings.selectedPlaylists)
        case .podcasts: SyncPodcastListView(podcasts: library.podcasts, selection: $settings.selectedPodcasts)
        case .audiobooks: SyncAudiobookListView(audiobooks: library.audiobooks,
                                                selection: $settings.selectedAudiobooks)
        }
    }

    private func scope(for category: SyncCategory) -> Binding<SyncScope> {
        switch category {
        case .tvShows: $settings.tvScope
        case .movies: $settings.movieScope
        case .musicVideos: $settings.videoScope
        case .albums, .genres: $settings.songScope
        case .playlists: $settings.playlistScope
        case .podcasts: $settings.podcastScope
        case .audiobooks: $settings.audiobookScope
        }
    }

    private func title(for category: SyncCategory) -> String {
        switch scope(for: category).wrappedValue {
        case .all: "\(category.title) (All)"
        case .none: category.title
        case .selected:
            selectedCount(in: category) == 0 ? category.title : "\(category.title) (\(selectedCount(in: category)))"
        }
    }

    private func selectedCount(in category: SyncCategory) -> Int {
        switch category {
        case .tvShows: settings.selectedTVEpisodes.count
        case .movies: settings.selectedMovies.count
        case .musicVideos: settings.selectedVideos.count
        case .albums: settings.selectedAlbums.count
        case .genres: settings.selectedGenres.count
        case .playlists: settings.selectedPlaylists.count
        case .podcasts: settings.selectedPodcasts.count
        case .audiobooks: settings.selectedAudiobooks.count
        }
    }
}

#if DEBUG
#Preview {
    let settings = DeviceSyncSettings(deviceID: "preview")
    settings.songScope = .selected
    settings.podcastScope = .none
    return SyncSelectionEditor(settings: settings,
                               library: SyncLibrarySnapshot(tracks: LibraryTrack.previewTracks, playlists: [.preview],
                                                            preservingAlbumArtist: false),
                               includesSpokenWord: true)
        .modelContainer(.preview)
}
#endif
