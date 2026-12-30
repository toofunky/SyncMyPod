import Foundation

nonisolated extension SyncRequest {
    var matchKey: IPodTrackMatchKey {
        var key = IPodTrackMatchKey(tags)
        key.isMusicVideo = kind == .musicVideo
        return key
    }
}
