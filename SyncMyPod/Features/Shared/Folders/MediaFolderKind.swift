import Foundation

/// The folders the app scans or downloads into, which must stay apart.
nonisolated enum MediaFolderKind: CaseIterable, Hashable, Sendable {
    case music
    case podcasts
    case audiobooks
    case musicVideos
    case movies
    case tvShows

    /// "podcast", as in "your podcast folder".
    var name: String {
        switch self {
        case .tvShows: String(localized: "TV show")
        case .movies: String(localized: "movie")
        case .musicVideos: String(localized: "music video")
        case .music: "music"
        case .podcasts: "podcast"
        case .audiobooks: "audiobook"
        }
    }
}
