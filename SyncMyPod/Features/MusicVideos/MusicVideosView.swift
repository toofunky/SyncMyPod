import AVFoundation
import SwiftUI

struct MusicVideosView: View {
    @Environment(MediaFolders.self) private var folders
    @State private var library: VideoLibrary?
    @State private var choosing = false
    @State private var refresh = UUID()

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(folders.videos.path ?? String(localized: "No video folder selected"))
                    .lineLimit(1).truncationMode(.middle).foregroundStyle(.secondary)
                Spacer()
                Button("Choose Folder…") { choosing = true }
                Button("Rescan", systemImage: "arrow.clockwise") { refresh = UUID() }
                    .disabled(folders.videos.url == nil || library == nil)
            }
            .padding()
            Divider()
            if let library {
                VideoList(library: library)
            } else {
                ProgressView("Scanning videos…").frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .navigationTitle("Music Videos")
        .task(id: refresh) {
            library = nil
            let result = await VideoLibrary.scan(folders.videos.url)
            if !Task.isCancelled { library = result }
        }
        .mediaFolderChooser(.musicVideos, isPresented: $choosing, musicFolderPath: nil) { _ in
            refresh = UUID()
        }
    }
}

struct VideoList: View {
    let library: VideoLibrary
    var selection: Binding<Set<String>>?

    var body: some View {
        if library.items.isEmpty {
            ContentUnavailableView("No Music Videos", systemImage: "music.note.tv",
                                   description: Text(library.error ?? String(localized: "Choose a folder with MP4, M4V or MOV files in Music Videos.")))
        } else {
            List(library.items) { video in
                HStack(spacing: 12) {
                    if let selection {
                        Toggle(video.title, isOn: Binding(get: { selection.wrappedValue.contains(video.id) }, set: {
                            if $0 { selection.wrappedValue.insert(video.id) } else { selection.wrappedValue.remove(video.id) }
                        }))
                        .labelsHidden().disabled(video.request == nil)
                    }
                    VideoThumbnail(video: video)
                    VStack(alignment: .leading) {
                        Text(video.title).font(.headline)
                        if let tags = video.request?.tags {
                            Text([tags.artist, tags.album].filter { !$0.isEmpty }.joined(separator: " · "))
                                .foregroundStyle(.secondary)
                        }
                        if let warning = video.warning {
                            Label(warning, systemImage: "exclamationmark.triangle").font(.callout)
                        }
                    }
                    Spacer()
                    if let tags = video.request?.tags {
                        Text(Duration.seconds(tags.duration), format: .time(pattern: .minuteSecond))
                            .monospacedDigit()
                    }
                }
                .help(video.id)
            }
        }
    }
}

private struct VideoThumbnail: View {
    let video: MusicVideo
    @State private var image: CGImage?

    var body: some View {
        Group {
            if let image {
                Image(decorative: image, scale: 1).resizable().scaledToFit()
            } else {
                Image(systemName: "film").foregroundStyle(.secondary)
            }
        }
        .frame(width: 80, height: 54)
        .task(id: video.request?.source?.modificationDate) {
            guard let tags = video.request?.tags else { return }
            let generator = AVAssetImageGenerator(asset: AVURLAsset(url: video.url))
            generator.appliesPreferredTrackTransform = true
            generator.maximumSize = CGSize(width: 160, height: 108)
            let time = CMTime(seconds: min(10, tags.duration / 4), preferredTimescale: 600)
            image = try? await generator.image(at: time).image
        }
    }
}
