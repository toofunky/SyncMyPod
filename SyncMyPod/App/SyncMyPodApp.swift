import SwiftData
import SwiftUI

@main
struct SyncMyPodApp: App {
    @State private var mountWatcher = DeviceMountWatcher()
    @State private var syncModel = DeviceSyncModel()
    @State private var player = MusicPlayerModel()
    @State private var updater = AppUpdater()
    @State private var podcasts = PodcastsModel()
    @State private var podcastDownloads = PodcastDownloads()
    @State private var mediaFolders = MediaFolders()
    @State private var audiobooks = AudiobooksModel()
    private let modelContainer = LibraryStore.makeContainer()
    @AppStorage(AppAppearance.storageKey) private var appearance = AppAppearance.system

    init() {
        _syncModel = State(initialValue: DeviceSyncModel(context: modelContainer.mainContext))
        LibraryFolderAccess.shared.open(in: modelContainer.mainContext)
        LibraryPlaylist.ensureFavoriteSongs(in: modelContainer.mainContext)
        LibraryPlaylist.ensureFavoriteAlbums(in: modelContainer.mainContext)
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(mountWatcher)
                .environment(syncModel)
                .environment(player)
                .environment(podcasts)
                .environment(podcastDownloads)
                .environment(mediaFolders)
                .environment(audiobooks)
                .preferredColorScheme(appearance.colorScheme)
        }
        .modelContainer(modelContainer)
        .commands {
            AboutCommand()
            CheckForUpdatesCommand(updater: updater)
            HelpCommand()
        }

        Settings {
            SettingsView()
                .environment(mediaFolders)
                .preferredColorScheme(appearance.colorScheme)
        }
        .modelContainer(modelContainer)

        Window("About SyncMyPod", id: AboutView.windowID) {
            AboutView()
        }
        .windowResizability(.contentSize)
        .restorationBehavior(.disabled)

        Window("SyncMyPod Help", id: HelpView.windowID) {
            HelpView()
                .preferredColorScheme(appearance.colorScheme)
        }
        .restorationBehavior(.disabled)
    }
}
