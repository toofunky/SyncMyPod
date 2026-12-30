import AVFoundation

nonisolated struct TVEpisode: Hashable, Sendable {
    let show: String
    let season: Int
    let number: Int

    var identifier: String { String(format: "S%02dE%02d", season, number) }

    static func read(_ asset: AVURLAsset, tags: AudioTags) async -> TVEpisode {
        let items = (try? await asset.load(.metadata)) ?? []
        func item(_ key: String) -> AVMetadataItem? {
            items.first { $0.identifier?.rawValue.hasSuffix("/" + key) == true }
        }
        func integer(_ key: String) async -> Int? {
            if let value = try? await item(key)?.load(.numberValue) { return value.intValue }
            if let value = try? await item(key)?.load(.stringValue) { return Int(value) }
            return nil
        }
        return await resolve(asset.url, show: try? item("tvsh")?.load(.stringValue),
                             season: integer("tvsn"), number: integer("tves"), tags: tags)
    }

    static func resolve(_ url: URL, show: String?, season: Int?, number: Int?, tags: AudioTags) -> TVEpisode {
        let name = url.deletingPathExtension().lastPathComponent
        let match = name.firstMatch(of: /(?i)s([0-9]{1,4})e([0-9]{1,5})/)
        let prefix = match.map { String(name[..<$0.range.lowerBound]).trimmingCharacters(in: CharacterSet(charactersIn: " .-_")) }
        let parent = url.deletingLastPathComponent()
        let seasonFolder = parent.lastPathComponent.wholeMatch(of: /(?i)season[ ._-]*([0-9]{1,4})/)
        let folderShow = seasonFolder == nil ? parent.lastPathComponent : parent.deletingLastPathComponent().lastPathComponent
        let candidates = [show, prefix, seasonFolder == nil ? nil : folderShow, tags.album, folderShow]
        let title = candidates.compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .first { !$0.isEmpty } ?? String(localized: "Unknown Show")
        let inferredSeason = match.flatMap { Int($0.1) } ?? seasonFolder.flatMap { Int($0.1) }
        let inferredNumber = match.flatMap { Int($0.2) } ?? tags.track.number
        return TVEpisode(show: title, season: max(0, season ?? inferredSeason ?? 1),
                         number: max(0, number ?? inferredNumber))
    }
}

nonisolated extension VideoItem {
    var episode: TVEpisode? { request?.tags.tvEpisode }

    static func precedes(_ lhs: VideoItem, _ rhs: VideoItem) -> Bool {
        if let a = lhs.episode, let b = rhs.episode {
            if a.show != b.show { return a.show.localizedStandardCompare(b.show) == .orderedAscending }
            if a.season != b.season { return a.season < b.season }
            if a.number != b.number { return a.number < b.number }
        } else if lhs.episode != nil || rhs.episode != nil {
            return lhs.episode != nil
        }
        return lhs.title.localizedStandardCompare(rhs.title) == .orderedAscending
    }
}

nonisolated extension VideoLibrary {
    mutating func recordWatched(_ tracks: [ITunesTrack], pending: [PlayCountEntry]?, manifest: SyncManifest) {
        // Pending play counts use the database's track order, including non-video items.
        let played = Set(tracks.enumerated().compactMap { index, track -> UInt64? in
            guard track.videoKind == .tvShow else { return nil }
            let recentlyPlayed = pending?.count == tracks.count && (pending?[index].playCount ?? 0) > 0
            return track.playCount > 0 || recentlyPlayed ? track.databaseID : nil
        })
        watched = Set(manifest.entries.filter { played.contains($0.value.databaseID) }.keys)
    }
}
