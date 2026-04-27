//
//  RecordedMediaListView.swift
//  MediaPlayerApp
//
//  Created by Mac Mini on 21/04/2026.

import SwiftUI

struct RecordedMediaListView: View {
    @EnvironmentObject private var router: AppRouter
    @EnvironmentObject private var store: MediaStore

    @State private var filter: String = "All"

    @State private var renameItem: MediaItem?
    @State private var renameText: String = ""
    @State private var showRename: Bool = false

    @State private var shareWrapper: IdentifiableURL?

    var body: some View {
        VStack(spacing: 10) {
            HStack {
                Button { router.pop() } label: {
                    Image(systemName: "chevron.left").font(.title3)
                }
                Spacer()
                Text("Recorded Media").font(.headline)
                Spacer()
                // removed extra ellipsis
                Color.clear.frame(width: 24, height: 24)
            }
            .padding(.horizontal)
            .padding(.top, 8)

            Picker("", selection: $filter) {
                Text("All").tag("All")
                Text("Audio").tag("Audio")
                Text("Video").tag("Video")
            }
            .pickerStyle(.segmented)
            .padding(.horizontal)

            List {
                ForEach(filteredItems) { item in
                    MediaRow(
                        item: item,
                        onRename: {
                            renameItem = item
                            renameText = item.name
                            showRename = true
                        },
                        onDelete: { store.delete(item: item) },
                        onShare: { shareWrapper = IdentifiableURL(url: store.shareURL(for: item)) }
                    )
                    .contentShape(Rectangle())
                    .onTapGesture {
                        if item.type == .audio {
                            router.push(.audioPlayer(item, playlist: store.audios))
                        } else {
                            router.push(.videoPlayer(item, playlist: store.videos))
                        }
                    }
                }
            }
            .listStyle(.plain)

            Spacer()
        }
        .navigationBarHidden(true)
        .sheet(item: $shareWrapper) { wrapper in
            ShareSheet(items: [wrapper.url])
        }
        .alert("Rename", isPresented: $showRename) {
            TextField("New name", text: $renameText)
            Button("Cancel", role: .cancel) {
                renameItem = nil
                renameText = ""
            }
            Button("Save") {
                if let item = renameItem {
                    store.rename(item: item, to: renameText)
                }
                renameItem = nil
                renameText = ""
            }
        } message: {
            Text("Enter new name for media")
        }
    }

    private var filteredItems: [MediaItem] {
        switch filter {
        case "Audio": return store.recorded.filter { $0.type == .audio }
        case "Video": return store.recorded.filter { $0.type == .video }
        default: return store.recorded
        }
    }

    private struct IdentifiableURL: Identifiable {
        let id = UUID()
        let url: URL
    }
}
