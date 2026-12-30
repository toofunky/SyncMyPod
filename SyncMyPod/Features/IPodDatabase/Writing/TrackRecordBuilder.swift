import Foundation

/// Builds an `mhit` for an AAC, Apple Lossless or MP3 file. Offsets follow libgpod's documented layout.
nonisolated struct TrackRecordBuilder {
    static let minimumHeaderLength = 0x184
    static let mediaTypeOffset = 0xD0
    static let musicVideoMediaType = VideoKind.musicVideo.rawValue
    static let podcastMediaType: UInt32 = 4
    static let audiobookMediaType: UInt32 = 8
    static let unplayedOffset = 0xB2
    static let unplayedPodcast: UInt8 = 2
    static let playedPodcast: UInt8 = 1
    private static let audioMediaType: UInt32 = 1
    private static let hasArtwork: UInt8 = 1
    private static let noArtwork: UInt8 = 2
    private static let albumIDOffset = 0x120
    private static let artworkIDOffset = 0x160
    private static let dateAddedOffset = 0x68
    private static let lyricsFlagOffset = 0xB0
    private static let releaseDateOffset = 0x8C
    /// libgpod's skip_when_shuffling, remember_playback_position and flag4 (Now Playing shows title and album).
    private static let podcastFlagOffsets = [0xA5, 0xA6, 0xA7]
    /// skip_when_shuffling and remember_playback_position, as iTunes sets for audiobooks.
    private static let audiobookFlagOffsets = [0xA5, 0xA6]
    /// "M4B ", which iTunes gives .m4b files in place of "M4A ".
    private static let m4bFileType: UInt32 = 0x4D34_4220

    let headerLength: Int

    func build(_ draft: ITunesTrackDraft, id: UInt32, databaseID: UInt64, albumID: UInt32) -> ITunesDBRecord {
        let strings = Self.stringRecords(for: draft)
        var mhit = ITunesDBRecordFactory.record("mhit", headerLength: headerLength,
                                                body: .container(strings, trailer: Data()))
        mhit.set(UInt32(strings.count), at: 0x0C)
        writeIdentity(into: &mhit, id: id, databaseID: databaseID, albumID: albumID)
        mhit.set(ITunesTimestamp.seconds(from: draft.dateAdded), at: Self.dateAddedOffset)
        if draft.mediaKind == .podcast { mhit.set(Self.unplayedPodcast, at: Self.unplayedOffset) }
        apply(draft, to: &mhit, includingArtwork: true)
        return mhit
    }

    /// Writes the draft's tags, format and optionally artwork link, leaving IDs, date added and play statistics,
    /// including whether a podcast has been played and where an audiobook was left.
    func apply(_ draft: ITunesTrackDraft, to mhit: inout ITunesDBRecord, includingArtwork: Bool) {
        writeTags(into: &mhit, from: draft)
        writeFormat(into: &mhit, from: draft)
        writeMediaKind(into: &mhit, draft.mediaKind)
        if let episode = draft.tvEpisode {
            mhit.set(UInt32(clamping: episode.season), at: 0xD4)
            mhit.set(UInt32(clamping: episode.number), at: 0xD8)
        }
        if includingArtwork { writeArtwork(into: &mhit, draft.artwork) }
    }

    /// Lists the track under Podcasts or Audiobooks, where it resumes where it was left and isn't shuffled into
    /// music. Music keeps the media type set when the track was created.
    private func writeMediaKind(into mhit: inout ITunesDBRecord, _ kind: ITunesMediaKind) {
        let mediaType: UInt32
        let flagOffsets: [Int]
        switch kind {
        case .music: return
        case .movie, .tvShow:
            mediaType = kind == .movie ? VideoKind.movie.rawValue : VideoKind.tvShow.rawValue
            flagOffsets = [0xB1, 0xA5, 0xA6] // Video, skip during shuffle and resume playback.
        case .musicVideo:
            mediaType = Self.musicVideoMediaType
            flagOffsets = [0xB1] // Movie flag
        case .podcast: (mediaType, flagOffsets) = (Self.podcastMediaType, Self.podcastFlagOffsets)
        case .audiobook: (mediaType, flagOffsets) = (Self.audiobookMediaType, Self.audiobookFlagOffsets)
        }
        mhit.set(mediaType, at: Self.mediaTypeOffset)
        for offset in flagOffsets { mhit.set(UInt8(1), at: offset) }
    }

    static func stringRecords(for draft: ITunesTrackDraft) -> [ITunesDBRecord] {
        let fileType = switch draft.mediaKind {
        case .tvShow: "TV Show"
        case .movie: "Movie"
        case .musicVideo: "Music Video"
        default: draft.codec.iTunesKind
        }
        let fields: [(ITunesStringField, String)] = [
            (.tvShow, draft.tvEpisode?.show ?? ""), (.tvEpisodeID, draft.tvEpisode?.identifier ?? ""),
            (.title, draft.title), (.location, draft.location), (.album, draft.album),
            (.artist, draft.artist), (.genre, draft.genre), (.fileType, fileType),
            (.albumArtist, draft.albumArtist), (.composer, draft.composer),
            (.sortTitle, draft.sortTitle), (.sortArtist, draft.sortArtist), (.sortAlbumArtist, draft.sortAlbumArtist),
            (.sortAlbum, draft.sortAlbum), (.sortComposer, draft.sortComposer)
        ]
        return fields.filter { !$0.1.isEmpty }
            .map { ITunesDBRecordFactory.string(type: $0.0.rawValue, value: $0.1) }
    }

    private func writeIdentity(into mhit: inout ITunesDBRecord, id: UInt32, databaseID: UInt64, albumID: UInt32) {
        mhit.set(id, at: 0x10)
        mhit.set(UInt32(1), at: 0x14)
        mhit.set(databaseID, at: 0x70)
        mhit.set(databaseID, at: 0xA8)
        mhit.set(Self.audioMediaType, at: Self.mediaTypeOffset)
        mhit.set(albumID, at: Self.albumIDOffset)
    }

    private func writeTags(into mhit: inout ITunesDBRecord, from draft: ITunesTrackDraft) {
        mhit.set(ITunesTimestamp.seconds(from: draft.lastModified), at: 0x20)
        mhit.set(UInt32(clamping: Int((draft.duration * 1_000).rounded())), at: 0x28)
        mhit.set(UInt32(clamping: draft.trackNumber), at: 0x2C)
        mhit.set(UInt32(clamping: draft.trackCount), at: 0x30)
        mhit.set(UInt32(clamping: draft.year), at: 0x34)
        mhit.set(UInt32(clamping: draft.discNumber), at: 0x5C)
        mhit.set(UInt32(clamping: draft.discCount), at: 0x60)
        mhit.set(UInt8(draft.hasLyrics ? 1 : 0), at: Self.lyricsFlagOffset)
        if let releaseDate = draft.releaseDate {
            // Release dates are stored in UTC, unlike the iTunesDB's other times.
            mhit.set(ITunesTimestamp.seconds(from: releaseDate, timeZone: .gmt), at: Self.releaseDateOffset)
        }
    }

    /// Sets both the legacy count/size fields and the iTunes 7.1+ `mhii` link, so either firmware style finds it.
    private func writeArtwork(into mhit: inout ITunesDBRecord, _ artwork: ITunesTrackArtwork?) {
        guard let artwork else {
            mhit.set(UInt16(0), at: 0x7C)
            mhit.set(UInt32(0), at: 0x80)
            mhit.set(Self.noArtwork, at: 0xA4)
            mhit.set(UInt32(0), at: Self.artworkIDOffset)
            return
        }
        mhit.set(UInt16(1), at: 0x7C)
        mhit.set(UInt32(clamping: artwork.sourceByteCount), at: 0x80)
        mhit.set(Self.hasArtwork, at: 0xA4)
        mhit.set(artwork.imageID, at: Self.artworkIDOffset)
    }

    private func writeFormat(into mhit: inout ITunesDBRecord, from draft: ITunesTrackDraft) {
        let isM4B = draft.location.lowercased().hasSuffix(".m4b")
        let audioType = isM4B ? Self.m4bFileType : draft.codec.iTunesFileType
        let videoType: UInt32 = switch draft.location.lowercased().suffix(4) {
        case ".m4v": 0x4D34_5620
        case ".mov": 0x4D4F_5620
        default: 0x4D50_3420
        }
        mhit.set(draft.mediaKind == .musicVideo || draft.mediaKind == .movie || draft.mediaKind == .tvShow ? videoType : audioType, at: 0x18)
        mhit.set(UInt32(clamping: draft.fileSize), at: 0x24)
        mhit.set(UInt32(clamping: draft.bitrate), at: 0x38)
        mhit.set(UInt32(clamping: draft.sampleRate) << 16, at: 0x3C)
        mhit.set(UInt16.max, at: 0x7E)
        mhit.set(Float(draft.sampleRate).bitPattern, at: 0x88)
        mhit.set(draft.codec.iTunesFormatMarker, at: 0x90)
    }
}
