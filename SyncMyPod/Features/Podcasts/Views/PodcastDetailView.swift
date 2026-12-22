import SwiftData
import SwiftUI

/// A podcast's show details above its episodes.
struct PodcastDetailView: View {
    let podcast: Podcast

    @Environment(PodcastDownloads.self) private var downloads
    @Environment(MediaFolders.self) private var mediaFolders
    @Query private var libraryFolders: [LibraryFolder]
    @Environment(\.modelContext) private var context
    @State private var episodesAwaitingFolder: [PodcastEpisode] = []
    @State private var isChoosingFolder = false

    @State private var showDownloadsOnly = false

    private var visibleEpisodes: [PodcastEpisode] {
        let episodes = podcast.sortedEpisodes
        return showDownloadsOnly ? episodes.filter(\.isDownloaded) : episodes
    }

    private var folder: ManagedFolder { mediaFolders.podcasts }

    var body: some View {
        VStack(spacing: 0) {
            PodcastHeaderView(podcast: podcast)
            Toggle("Only Show Downloaded Episodes", isOn: $showDownloadsOnly)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal)
                .padding(.bottom, 8)
            Divider()
            if podcast.episodes.isEmpty {
                ContentUnavailableView("No Episodes", systemImage: "waveform",
                                       description: Text("This podcast's feed doesn't list any episodes."))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                let episodes = visibleEpisodes
                if episodes.isEmpty {
                    ContentUnavailableView("No Downloaded Episodes", systemImage: "arrow.down.circle",
                                           description: Text("Turn off “Only Show Downloaded Episodes” to see all episodes."))
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    PodcastEpisodeTable(episodes: episodes, downloads: downloads, download: download)
                }
            }
        }
        .mediaFolderChooser(.podcasts, isPresented: $isChoosingFolder, musicFolderPath: libraryFolders.first?.path) { _ in
            download(episodesAwaitingFolder)
            episodesAwaitingFolder = []
        }
        .task { downloads.forgetMissingFiles(of: podcast, context: context) }
    }

    /// Asks for the download folder first if one hasn't been chosen yet.
    private func download(_ episodes: [PodcastEpisode]) {
        guard let url = folder.url else {
            episodesAwaitingFolder = episodes
            isChoosingFolder = true
            return
        }
        downloads.download(episodes, into: url, context: context)
    }
}

#if DEBUG
#Preview {
    PodcastDetailView(podcast: .preview)
        .environment(PodcastsModel())
        .environment(PodcastDownloads())
        .environment(MediaFolders.preview)
        .modelContainer(.preview)
        .frame(width: 720, height: 400)
}
#endif
