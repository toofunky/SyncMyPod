import SwiftUI

struct TVShowList: View {
    let library: VideoLibrary
    let selection: Binding<Set<String>>?

    var body: some View {
        let shows = Dictionary(grouping: library.items.filter { $0.episode != nil }) { $0.episode?.show ?? "" }
        let skipped = library.items.filter { $0.episode == nil }
        List {
            if let selection {
                Button("Select Unwatched") {
                    selection.wrappedValue = Set(shows.values.joined().map(\.id)).subtracting(library.watched)
                }
            }
            ForEach(shows.keys.sorted { $0.localizedStandardCompare($1) == .orderedAscending }, id: \.self) { name in
                let items = shows[name] ?? []
                let seasons = Dictionary(grouping: items) { $0.episode?.season ?? 0 }
                DisclosureGroup {
                    ForEach(seasons.keys.sorted(), id: \.self) { season in
                        let episodes = seasons[season] ?? []
                        DisclosureGroup {
                            ForEach(episodes) { episode in
                                HStack {
                                    VideoRow(video: episode, selection: selection)
                                    if library.watched.contains(episode.id) {
                                        Label("Watched", systemImage: "checkmark.circle").foregroundStyle(.secondary)
                                    }
                                }
                            }
                        } label: {
                            groupLabel(String(localized: "Season \(season)"), items: episodes)
                        }
                    }
                } label: {
                    groupLabel(name, items: items)
                }
            }
            if !skipped.isEmpty {
                Section("Skipped") {
                    ForEach(skipped) { VideoRow(video: $0, selection: nil) }
                }
            }
        }
    }

    @ViewBuilder
    private func groupLabel(_ name: String, items: [VideoItem]) -> some View {
        if let selection {
            let keys = Set(items.map(\.id))
            let count = keys.intersection(selection.wrappedValue).count
            Toggle(isOn: Binding(get: { count == keys.count }, set: { include in
                if include { selection.wrappedValue.formUnion(keys) }
                else { selection.wrappedValue.subtract(keys) }
            })) {
                Text("\(name) (\(count)/\(keys.count))")
            }
            .toggleStyle(.checkbox)
        } else {
            Text(name)
        }
    }
}
