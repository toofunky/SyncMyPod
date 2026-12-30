import Foundation

extension HelpTopic {
    static let videoSections = [
        HelpSection(heading: String(localized: "Choose separate folders"), body: String(localized: """
            In the sidebar, open Movies, Music Videos or TV Shows and click Choose Folder. Pick a separate folder for each category. SyncMyPod scans subfolders for MP4, M4V and MOV files. The folder determines which iPod menu lists each video. Click Rescan after adding or re-encoding files.
            """)),
        HelpSection(heading: String(localized: "Sync to your iPod"), body: String(localized: """
            Select your iPod video or classic, open Sync and choose Movies, Music Videos or TV Shows. Each starts at None. Choose All or Selected, review any warnings, then click Sync Now. A warning means playback is uncertain. Files marked Skipped won’t transfer. SyncMyPod copies files without converting them.

            After ejecting, open Videos on the iPod. Movies are set to remember where you stopped. To remove a synced movie, deselect it and confirm the removal on your next sync. Your Mac copy stays in place.
            """)),
        HelpSection(heading: String(localized: "Organize TV shows"), body: String(localized: """
            Use embedded show, season and episode tags or name files like Example Show S01E02.mp4. Under Selected, expand a show and season to choose individual episodes, or use the checkboxes to select a whole group. Select Unwatched replaces the selection using plays recorded for episodes currently on this iPod. Episodes without a recorded play count are included.
            """)),
        HelpSection(heading: String(localized: "Prepare a video in HandBrake"), body: String(localized: """
            Start with an unprotected source and save the output to a new MP4 file. Choose H.264 (x264), Baseline profile and constant frame rate. Match the source up to 30 fps. Turn off anamorphic sizing, keep the aspect ratio and don’t upscale. Use AAC stereo audio at 128 kbps and 44.1 kHz. Try a short chapter before encoding an entire movie.
            """)),
        HelpSection(heading: String(localized: "iPod video (5G and 5.5G)"), body: String(localized: """
            Limit the picture to 320 × 240. A widescreen movie can be 320 × 180. Choose Level 1.3 and an average video bitrate of 600 kbps. Enable iPod 5G Support if available. In the x264 additional options field enter ref=1:vbv-maxrate=768:vbv-bufsize=768
            """)),
        HelpSection(heading: String(localized: "iPod classic"), body: String(localized: """
            Limit the picture to 640 × 480. Choose Level 3.0 and an average video bitrate of 2,000 kbps. If a video appears on the iPod but won’t play, try the more conservative 5G settings. An MP4 extension alone doesn’t guarantee playback.
            """))
    ]
}
