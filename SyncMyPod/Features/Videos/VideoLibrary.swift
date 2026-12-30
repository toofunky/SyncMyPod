import AVFoundation

nonisolated enum VideoKind: UInt32, Sendable {
    case tvShow = 0x40
    case movie = 0x02
    case musicVideo = 0x20

    var syncKind: SyncMediaKind {
        switch self {
        case .tvShow: .tvShow
        case .movie: .movie
        case .musicVideo: .musicVideo
        }
    }
}

nonisolated extension ITunesTrack {
    var videoKind: VideoKind? { mediaType.flatMap(VideoKind.init(rawValue:)) }
}

nonisolated extension SyncMediaKind {
    var videoKind: VideoKind? {
        switch self {
        case .tvShow: .tvShow
        case .movie: .movie
        case .musicVideo: .musicVideo
        default: nil
        }
    }
}

nonisolated struct VideoItem: Identifiable, Equatable, Sendable {
    let url: URL
    let request: SyncRequest?
    let warning: String?

    var id: String { url.path(percentEncoded: false) }
    var title: String { request?.tags.title ?? url.deletingPathExtension().lastPathComponent }
}

nonisolated struct VideoLibrary: Equatable, Sendable {
    var watched: Set<String> = []
    var kind: VideoKind = .musicVideo
    var items: [VideoItem] = []
    var folderPath: String?
    var error: String?

    @concurrent
    static func scan(_ folder: URL?, kind: VideoKind = .musicVideo, fifthGeneration: Bool = false) async -> VideoLibrary {
        guard let folder else { return VideoLibrary(kind: kind) }
        do {
            var files: [URL] = []
            try collect(folder, into: &files)
            var items: [VideoItem] = []
            for url in files {
                guard !Task.isCancelled else { return VideoLibrary(kind: kind) }
                do {
                    items.append(try await read(url, kind: kind, fifthGeneration: fifthGeneration))
                } catch {
                    items.append(VideoItem(url: url, request: nil, warning: error.localizedDescription))
                }
            }
            return VideoLibrary(kind: kind, items: items.sorted(by: VideoItem.precedes),
                                folderPath: folder.path(percentEncoded: false))
        } catch {
            // An inaccessible or partially scanned folder must never trigger deletion.
            return VideoLibrary(kind: kind, error: error.localizedDescription)
        }
    }

    private static func collect(_ folder: URL, into files: inout [URL]) throws {
        let keys: Set<URLResourceKey> = [.isDirectoryKey, .isRegularFileKey, .isSymbolicLinkKey, .isPackageKey]
        for url in try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: Array(keys),
                                                               options: .skipsHiddenFiles) {
            try Task.checkCancellation()
            let values = try url.resourceValues(forKeys: keys)
            guard values.isSymbolicLink != true, values.isPackage != true else { continue }
            if values.isDirectory == true {
                try collect(url, into: &files)
            } else if values.isRegularFile == true, ["mp4", "m4v", "mov"].contains(url.pathExtension.lowercased()) {
                files.append(url)
            }
        }
    }

    private static func read(_ url: URL, kind: VideoKind, fifthGeneration: Bool) async throws -> VideoItem {
        let asset = AVURLAsset(url: url)
        let values = try url.resourceValues(forKeys: [.fileSizeKey, .contentModificationDateKey])
        guard let size = values.fileSize, size > 0, size <= Int(UInt32.max),
              let date = values.contentModificationDate, try await !asset.load(.hasProtectedContent),
              let video = try await asset.loadTracks(withMediaType: .video).first,
              let format = try await video.load(.formatDescriptions).first,
              format.mediaSubType == .h264 || format.mediaSubType == .mpeg4Video,
              let audio = try await AudioMetadataReader().read(url), audio.codec == .aac,
              audio.duration.isFinite, audio.duration > 0, audio.duration < Double(UInt32.max) / 1000,
              audio.sampleRate <= 48_000, audio.bitrate <= 165,
              let sound = try await asset.loadTracks(withMediaType: .audio).first,
              let channels = try await sound.load(.formatDescriptions).first?.audioStreamBasicDescription?.mChannelsPerFrame,
              channels <= 2 else {
            return VideoItem(url: url, request: nil,
                              warning: String(localized: "Skipped. Use an unprotected H.264 or MPEG-4 video with stereo AAC audio."))
        }
        let dimensions = CMVideoFormatDescriptionGetDimensions(format)
        let fps = try await video.load(.nominalFrameRate)
        let rate = try await video.load(.estimatedDataRate)
        guard dimensions.width <= 640, dimensions.height <= 480, fps <= 30.1, rate <= 2_500_000 else {
            return VideoItem(url: url, request: nil,
                              warning: String(localized: "Skipped. Video exceeds 640 × 480, 30 fps or 2.5 Mbps."))
        }
        let tags = audio.tags
        var track = TrackTags(title: tags.title ?? url.deletingPathExtension().lastPathComponent,
                              artist: tags.artist ?? "", album: tags.album ?? "", albumArtist: tags.albumArtist ?? "",
                              genre: tags.genre ?? "", fileSize: size, duration: audio.duration, year: tags.year ?? 0,
                              bitrate: Int(Double(size) * 0.008 / audio.duration), sampleRate: audio.sampleRate)
        if kind == .tvShow {
            let episode = await TVEpisode.read(asset, tags: tags)
            track.tvEpisode = episode
            track.trackNumber = episode.number
            track.discNumber = episode.season
            if track.album.isEmpty { track.album = episode.show }
        }
        let source = SyncSource(fileSize: size, modificationDate: date, artworkFingerprint: audio.artworkFingerprint)
        let request = SyncRequest(sourceURL: url, tags: track, source: source, kind: kind.syncKind)
        var warning: String?
        if format.mediaSubType == .h264 {
            // AVCDecoderConfigurationRecord starts with version, profile, constraints and level.
            let atoms = CMFormatDescriptionGetExtension(format, extensionKey:
                kCMFormatDescriptionExtension_SampleDescriptionExtensionAtoms) as? [String: Data]
            let avc = atoms?["avcC"]
            if avc?.dropFirst().first != 66 || (avc?.dropFirst(3).first ?? 255) > 30 {
                warning = String(localized: "H.264 profile or level may not play on this iPod.")
            }
            if fifthGeneration && (dimensions.width > 320 || dimensions.height > 240 || rate > 768_000) {
                warning = String(localized: "May require updated fifth-generation iPod firmware or a lower bitrate.")
            }
        }
        return VideoItem(url: url, request: request, warning: warning)
    }
}
