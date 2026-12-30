import Foundation

extension HelpTopic {
    var summary: String {
        switch self {
        case .gettingStarted: "Get your music from a folder on your Mac onto a click-wheel iPod in four steps."
        case .musicLibrary: "SyncMyPod reads your music straight from a folder of audio files."
        case .tagEditor: "Fix song details and cover art without leaving the app."
        case .playlists: "Build playlists in SyncMyPod and take them with you on your iPod."
        case .podcasts: "Subscribe to podcasts, download episodes and take them with you."
        case .audiobooks: "Listen to audiobooks from a folder on your Mac and pick up where you left off."
        case .videos: String(localized: "Prepare videos in HandBrake and sync them to an iPod video or classic.")
        case .syncing: "Choose what goes on your iPod and keep it up to date."
        case .audioPlayer: "Take your music to a digital audio player or memory card."
        case .troubleshooting: "Solutions to common problems."
        }
    }

    var sections: [HelpSection] {
        switch self {
        case .gettingStarted: Self.gettingStartedSections
        case .musicLibrary: Self.musicLibrarySections
        case .tagEditor: Self.tagEditorSections
        case .playlists: Self.playlistSections
        case .podcasts: Self.podcastSections
        case .audiobooks: Self.audiobookSections
        case .videos: Self.videoSections
        case .syncing: Self.syncingSections
        case .audioPlayer: Self.audioPlayerSections
        case .troubleshooting: Self.troubleshootingSections
        }
    }

    private static let gettingStartedSections = [
        HelpSection(heading: "Before You Begin",
                    body: "You need an iPod (video) 5G or 5.5G, or an iPod classic 6G, 6.5G or 7G. Turn on disk mode "
                        + "so the iPod mounts as a volume in Finder. You don't need iTunes, Music or Finder to sync."),
        HelpSection(heading: "1. Choose Your Music Folder",
                    body: "Select **Songs** in the sidebar, click **Choose Folder…**, then pick "
                        + "the folder that contains your music. SyncMyPod scans it and lists every song it finds. "
                        + "Select **Albums** to browse your library by cover art."),
        HelpSection(heading: "2. Connect Your iPod",
                    body: "Plug in your iPod with a USB cable. Select **iPod** in the sidebar to see its songs, "
                        + "sync options and device details."),
        HelpSection(heading: "3. Choose What to Sync",
                    body: "In the **Sync** tab, choose a tab such as **Albums** or **Podcasts**, then choose **All**, "
                        + "**Selected** or **None** for it. With **Selected**, check the items you want."),
        HelpSection(heading: "4. Sync",
                    body: "Click **Sync Now**. Wait for the sync to finish before you eject the iPod."),
    ]

    private static let musicLibrarySections = [
        HelpSection(heading: "Supported Files",
                    body: "SyncMyPod reads AAC and Apple Lossless (`.m4a`), MP3, FLAC, AIFF and WAV files. "
                        + "FLAC, AIFF and WAV songs sync only to other audio players, not to iPods. Your songs stay "
                        + "where they are on disk. SyncMyPod never moves or renames them."),
        HelpSection(heading: "Choosing and Rescanning",
                    body: "Click **Choose Folder…** in the toolbar to switch to a different folder. When you add, "
                        + "remove or change files in Finder, click **Rescan** to update the library."),
        HelpSection(heading: "Browsing",
                    body: "Click a column heading to sort the list by that column. Click it again to reverse "
                        + "the order."),
        HelpSection(heading: "Adding Songs Quickly",
                    body: "To copy a few songs without changing your sync settings, select them, Control-click, "
                        + "then choose **Add to iPod**. Your iPod must be connected."),
        HelpSection(heading: "Light and Dark Mode",
                    body: "Use the toolbar button to switch between light and dark mode."),
    ]

    private static let tagEditorSections = [
        HelpSection(heading: "Opening the Tag Editor",
                    body: "Select one or more songs in Songs, then click **Edit Tags…** in the toolbar or press "
                        + "Command-I. You can also Control-click the songs and choose **Edit Tags…**. In Artists, "
                        + "or in an album's song list in Albums, Control-click a song to edit its tags."),
        HelpSection(heading: "Editing Several Songs",
                    body: "When the selected songs have different values for a field, the field shows **Mixed**. "
                        + "Anything you type replaces the value for every selected song."),
        HelpSection(heading: "Cover Art",
                    body: "Drag a JPEG or PNG image onto the artwork well, or click **Choose…** to pick one. "
                        + "Click **Remove** to delete the artwork."),
        HelpSection(heading: "Sort Order",
                    body: "The **Sorting** tab sets the names a song sorts by, such as sorting David Bowie as "
                        + "\"Bowie, David\". When a field is empty, the song sorts by its name without a leading "
                        + "\"A\", \"An\" or \"The\", as iTunes does."),
        HelpSection(heading: "Saving Changes",
                    body: "Click **Save** to write your changes to the music files, or **Cancel** to discard them. "
                        + "If a scan or sync is running, saving resumes once it finishes. On the next sync, "
                        + "the changed songs are updated on your iPod."),
    ]

    private static let playlistSections = [
        HelpSection(heading: "Creating a Playlist",
                    body: "Select **Playlists** in the sidebar, then click the **+** button at the top right. Type a name at the top "
                        + "of the playlist."),
        HelpSection(heading: "Adding Songs",
                    body: "In Songs, select songs, Control-click, then choose **Add to Playlist**. Pick "
                        + "a playlist, or choose **New Playlist** to create one from the selection. In Artists, "
                        + "or in an album's song list in Albums, Control-click a song to add it the same way."),
        HelpSection(heading: "Arranging and Removing Songs",
                    body: "Drag songs to change their order. To take songs out, select them, Control-click, then "
                        + "choose **Remove from Playlist**. The songs stay in your library."),
        HelpSection(heading: "Deleting a Playlist",
                    body: "Control-click the playlist in the sidebar, then choose **Delete Playlist**."),
        HelpSection(heading: "Putting Playlists on Your iPod",
                    body: "In the **Sync** tab's **Playlists** tab, choose **All Playlists**, or choose **Selected** "
                        + "and check the playlists you want. A playlist's songs are copied with it."),
    ]

    private static let syncingSections = [
        HelpSection(heading: "The iPod Tabs",
                    body: "**Library** shows the songs and playlists already on the iPod. **Sync** is where you "
                        + "choose what to copy. **Settings** holds options for how songs are copied. **Device** "
                        + "shows the model, capacity and other details."),
        HelpSection(heading: "Choosing What to Sync",
                    body: "Songs, playlists, podcasts and audiobooks each have their own choice: **All**, "
                        + "**Selected** or **None**. The **Albums** and **Genres** tabs share the songs choice; with "
                        + "**Selected**, a song is copied if its album or genre is checked. Songs in a synced "
                        + "playlist are always copied. SyncMyPod remembers your choices for each iPod."),
        HelpSection(heading: "Before You Sync",
                    body: "The bar at the bottom shows how many songs will be added, updated and removed, and how "
                        + "much free space the iPod has. **Sync Now** is unavailable if the songs won't fit."),
        HelpSection(heading: "Removing Songs",
                    body: "Songs that are no longer selected, whose files were deleted, or that duplicate another "
                        + "song are removed from the iPod. SyncMyPod asks before it removes anything. Your music "
                        + "library isn't affected."),
        HelpSection(heading: "Preserve Album Artist",
                    body: "When a song's artist differs from its album artist, this option in **Settings** files "
                        + "the song under the album artist and adds the guest artist to the title. This keeps "
                        + "albums together when you browse by artist. Your music files aren't changed."),
        HelpSection(heading: "Lyrics",
                    body: "Lyrics embedded in a song are shown on the iPod. Turn on **Sync Lyrics Sidecar** in "
                        + "**Settings** to also add the lyrics from a song's .lrc file when the song has none of "
                        + "its own. The iPod shows them as plain text, without timings. Your music files aren't "
                        + "changed. Lyrics aren't shown on the iPod nano (6th and 7th generation)."),
        HelpSection(heading: "Play Counts",
                    body: "Songs you play on the iPod are counted, and SyncMyPod merges those play counts during "
                        + "the next sync."),
    ]

    private static let audioPlayerSections = [
        HelpSection(heading: "Adding a Player",
                    body: "Connect your player so its drive or memory card appears in Finder. Click **Add Player…** "
                        + "under Devices in the sidebar, choose the folder to sync music into, give the player a "
                        + "name, then click **Add Player**. The setup is saved on the player itself, so it's "
                        + "recognized whenever you connect it, on any Mac."),
        HelpSection(heading: "Music and Playlist Folders",
                    body: "Choose where songs and playlists go inside the player's folder, or leave them blank to "
                        + "use the folder itself. Songs are filed in folders by album artist and album, and "
                        + "playlists are saved as .m3u8 files that most players understand. For players such as "
                        + "Sonos that only read .m3u playlists, change **Playlist Format** to .m3u (Windows "
                        + "Latin-1). Songs with names Latin-1 can't hold, such as Japanese or Cyrillic ones, are "
                        + "left out of .m3u playlists but still copied."),
        HelpSection(heading: "Choosing What to Sync",
                    body: "In the **Sync** tab, songs, playlists, podcasts and audiobooks each have their own "
                        + "choice: **All**, **Selected** or **None**. The **Albums** and **Genres** tabs share the "
                        + "songs choice. FLAC, AIFF and WAV songs are copied too. "
                        + "SyncMyPod remembers your choices for each player."),
        HelpSection(heading: "Before You Sync",
                    body: "The bar at the bottom shows how many songs will be added, updated and removed, and how "
                        + "much free space the player has. Click **Sync Now** and wait for the sync to finish "
                        + "before you eject the player."),
        HelpSection(heading: "Removing Songs",
                    body: "Songs that are no longer selected or whose files were deleted are removed from the "
                        + "player. SyncMyPod asks first, and only removes songs it copied. Anything else on the "
                        + "player is left alone, and your music library isn't affected."),
        HelpSection(heading: "Player Settings",
                    body: "The **Settings** tab tailors the copies to your player. Add track numbers to file "
                        + "names for players that sort by name, keep albums together under the album artist, "
                        + "copy album covers, shrink oversized artwork, and copy .lrc files for synced lyrics. "
                        + "Click the info "
                        + "button beside an option to learn more."),
        HelpSection(heading: "Changing or Forgetting a Player",
                    body: "If you change the music folder, songs already on the player are moved at the next "
                        + "sync. Click **Forget Player…** to stop SyncMyPod recognizing the player. The music "
                        + "and playlists on it stay where they are."),
    ]

    private static let troubleshootingSections = [
        HelpSection(heading: "My iPod Doesn't Appear",
                    body: "Make sure disk mode is on and the iPod appears in Finder. Only click-wheel iPods with "
                        + "video (5G and later) and iPod classic models are supported."),
        HelpSection(heading: "My Changes Disappear After Syncing",
                    body: "If Finder or Music also manages your iPod, it can replace SyncMyPod's changes a few "
                        + "seconds after a sync. SyncMyPod warns you when this happens. In Music › Settings › "
                        + "Devices, turn on “Prevent iPods, iPhones, and iPads from syncing automatically”, then "
                        + "sync again."),
        HelpSection(heading: "Not Enough Space",
                    body: "Choose **Selected** for songs, playlists, podcasts or audiobooks, or **None** for some of "
                        + "them, and check fewer items until the selection fits."),
        HelpSection(heading: "Songs Are Missing From the Library",
                    body: "Check that the files are AAC, Apple Lossless, MP3, FLAC, AIFF or WAV and are inside your "
                        + "music folder, then click **Rescan**. FLAC, AIFF and WAV songs appear in your library "
                        + "but sync only to other audio players. They're never copied to an iPod."),
        HelpSection(heading: "Songs Are Missing on an Audio Player After Syncing",
                    body: "Some audio players don't notice new music until they rescan their storage. If synced "
                        + "songs don't appear, eject the player, then run a library scan or media update from its "
                        + "settings. Some players scan automatically when restarted. Check your player's manual "
                        + "for details."),
    ]
}
