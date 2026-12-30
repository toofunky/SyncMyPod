import Foundation

nonisolated extension ITunesMediaKind {
    init(_ kind: SyncMediaKind) {
        switch kind {
        case .tvShow: self = .tvShow
        case .movie: self = .movie
        case .musicVideo: self = .musicVideo
        case .music: self = .music
        case .podcast: self = .podcast
        case .audiobook: self = .audiobook
        }
    }
}
