import SwiftUI
import PhotosUI
import UniformTypeIdentifiers

struct HomeView: View {
    @EnvironmentObject private var router: AppRouter
    @EnvironmentObject private var store: MediaStore

    @State private var tab: MediaType = .audio

    // Import Video (Photos)
    @State private var pickerItem: PhotosPickerItem?
    @State private var isImporting = false

    // Import Audio (Files)
    @State private var showAudioPicker: Bool = false

    // Add Panel
    @State private var showAddPanel: Bool = true

    // Rename
    @State private var renameItem: MediaItem?
    @State private var renameText: String = ""
    @State private var showRename: Bool = false

    // Share
    @State private var shareWrapper: IdentifiableURL?

    var body: some View {
        VStack(spacing: 0) {
            header

            Picker("", selection: $tab) {
                Text("Audio").tag(MediaType.audio)
                Text("Video").tag(MediaType.video)
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 6)

            List {
                Section {
                    ForEach(tab == .audio ? store.audios : store.videos) { item in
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
                        .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                    }
                } header: {
                    Text(tab == .audio ? "Audio Files" : "Video Files")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .textCase(nil)
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .background(Color(.systemGroupedBackground))
        }
        .background(Color(.systemGroupedBackground))
        .navigationBarHidden(true)

        // Bottom panel
        .safeAreaInset(edge: .bottom) {
            if showAddPanel {
                addMediaPanel
            } else {
                Color.clear.frame(height: 18)
            }
        }

        // Floating plus / close button
        .overlay(alignment: .bottomTrailing) {
            Button {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.9)) {
                    showAddPanel.toggle()
                }
            } label: {
                Image(systemName: showAddPanel ? "xmark" : "plus")
                    .font(.title2.bold())
                    .foregroundStyle(.white)
                    .frame(width: 58, height: 58)
                    .background(
                        LinearGradient(
                            colors: [Color.purple, Color.pink.opacity(0.85)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .clipShape(Circle())
                    .shadow(color: .purple.opacity(0.35), radius: 12, x: 0, y: 6)
            }
            .padding(.trailing, 18)
            .padding(.bottom, showAddPanel ? 140 : 24)
        }

        // Share
        .sheet(item: $shareWrapper) { wrapper in
            ShareSheet(items: [wrapper.url])
        }

        // Audio picker
        .sheet(isPresented: $showAudioPicker) {
            DocumentPicker(types: [.audio, .mp3, .mpeg4Audio, .wav, .aiff]) { urls in
                guard let picked = urls.first else { return }
                importAudio(from: picked)
            }
        }

        // Rename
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

    // MARK: - Header

    private var header: some View {
        HStack {
            Button {
                router.push(.recordedList)
            } label: {
                Image(systemName: "line.3.horizontal")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.blue)
                    .frame(width: 38, height: 38)
                    .background(Color.black.opacity(0.06))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }

            Spacer()

            Text("Media Library")
                .font(.headline.weight(.bold))

            Spacer()

            Button {
                router.push(.liveStreaming)
            } label: {
                Image(systemName: "magnifyingglass")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.blue)
                    .frame(width: 38, height: 38)
                    .background(Color.black.opacity(0.06))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 10)
        .padding(.bottom, 8)
        .background(Color(.systemGroupedBackground))
    }


    private var addMediaPanel: some View {
        VStack(spacing: 14) {
            Text("Add Media")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
                .padding(.top, 14)

            HStack(spacing: 20) {
                PhotosPicker(selection: $pickerItem, matching: .videos) {
                    AddMediaButton(title: "Import\nVideo", system: "photo.on.rectangle")
                }
                .onChange(of: pickerItem) { _, newValue in
                    guard let newValue else { return }
                    importVideo(from: newValue)
                }

                Button { showAudioPicker = true } label: {
                    AddMediaButton(title: "Import\nAudio", system: "doc")
                }

                Button { } label: {
                    AddMediaButton(title: "Record\nVideo", system: "video")
                }
                .simultaneousGesture(TapGesture().onEnded {
                    RecorderCoordinator.presentVideoRecorder { url in
                        guard let url else { return }
                        Task { @MainActor in
                            store.add(MediaItem(name: "Video Recording", url: url, type: .video))
                        }
                    }
                })

                Button { } label: {
                    AddMediaButton(title: "Record\nAudio", system: "mic")
                }
                .simultaneousGesture(TapGesture().onEnded {
                    RecorderCoordinator.presentAudioRecorder { url in
                        guard let url else { return }
                        Task { @MainActor in
                            store.add(MediaItem(name: "Audio Recording", url: url, type: .audio))
                        }
                    }
                })
            }
            .padding(.bottom, 12)
        }
        .frame(maxWidth: .infinity)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 26))
        .padding(.horizontal, 12)
        .padding(.bottom, 8)
        .contentShape(Rectangle())
    }

    private func importVideo(from item: PhotosPickerItem) {
        guard !isImporting else { return }
        isImporting = true

        Task {
            defer { isImporting = false }

            do {
                // Try to get original file URL (best)
                if let url = try await item.loadTransferable(type: URL.self) {
                    let ext = url.pathExtension.isEmpty ? "mov" : url.pathExtension
                    let data = try Data(contentsOf: url)
                    let fileURL = try FileSaver.saveToDocuments(data: data, suggestedName: "imported_video", ext: ext)

                    await MainActor.run {
                        store.add(MediaItem(name: "Imported Video", url: fileURL, type: .video))
                    }
                    return
                }

                // Fallback to Data (if URL transferable not available)
                if let data = try await item.loadTransferable(type: Data.self) {
                    // default fallback ext
                    let fileURL = try FileSaver.saveToDocuments(data: data, suggestedName: "imported_video", ext: "mov")
                    await MainActor.run {
                        store.add(MediaItem(name: "Imported Video", url: fileURL, type: .video))
                    }
                }
            } catch {
                // ignore (simple)
            }
        }
    }

    private func importAudio(from pickedURL: URL) {
        Task {
            var didAccess = false
            if pickedURL.startAccessingSecurityScopedResource() {
                didAccess = true
            }
            defer {
                if didAccess { pickedURL.stopAccessingSecurityScopedResource() }
            }

            do {
                // Copy into Documents (persistable)
                let destURL = try FileSaver.copyToDocuments(from: pickedURL, suggestedName: "imported_audio")

                await MainActor.run {
                    store.add(
                        MediaItem(
                            name: pickedURL.deletingPathExtension().lastPathComponent,
                            url: destURL,
                            type: .audio
                        )
                    )
                }
            } catch {
                // Optional: show error in UI if you want
            }
        }
    }

    private struct IdentifiableURL: Identifiable {
        let id = UUID()
        let url: URL
    }
}

private struct AddMediaButton: View {
    let title: String
    let system: String

    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                RoundedRectangle(cornerRadius: 14)
                    .fill(Color.purple.opacity(0.12))
                    .frame(width: 54, height: 54)

                Image(systemName: system)
                    .font(.title3)
                    .foregroundStyle(.purple)
            }

            Text(title)
                .font(.caption2)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
        }
    }
}
