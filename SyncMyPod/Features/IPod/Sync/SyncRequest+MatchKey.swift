import Foundation

nonisolated extension SyncRequest {
    var matchKey: IPodTrackMatchKey {
        var key = IPodTrackMatchKey(tags)
        key.videoKind = kind.videoKind
        return key
    }
}
