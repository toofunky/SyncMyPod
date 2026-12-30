import Foundation

/// The question a sync asks before removing songs, podcast episodes and audiobook files from a device.
nonisolated enum SyncRemovalWording {
    /// "Remove 2 songs and 1 episode from the iPod?"
    static func title(songs: Int, episodes: Int, audiobookFiles: Int = 0, videos: Int = 0, movies: Int = 0, tvEpisodes: Int = 0, deviceKind: DeviceKind) -> String {
        let counts = [count(songs, "song"), count(episodes, "episode"), count(audiobookFiles, "audiobook file"),
                      count(videos, "music video"), count(movies, "movie"), count(tvEpisodes, "TV episode")]
            .compactMap { $0 }
        return "Remove \(counts.isEmpty ? "0 songs" : counts.joined(separator: " and ")) from the \(deviceKind.name)?"
    }

    private static func count(_ number: Int, _ noun: String) -> String? {
        number == 0 ? nil : "\(number) \(noun)\(number == 1 ? "" : "s")"
    }
}
