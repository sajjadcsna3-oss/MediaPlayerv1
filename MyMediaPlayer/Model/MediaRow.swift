//
// MediaRow.swift
// MediaPlayerApp
//
// Created by Mac Mini on 21/04/2026.
//
import SwiftUI

struct MediaRow: View {
    @EnvironmentObject private var store: MediaStore

    let item: MediaItem
    var onRename: () -> Void
    var onDelete: () -> Void
    var onShare: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            thumb

            VStack(alignment: .leading, spacing: 6) {
                Text(item.name)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)

                HStack(spacing: 6) {
                    statusBadge(title: item.url.isFileURL ? "Local" : "Remote")
                    Text(store.durationText(for: item))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            Menu {
                Button("Rename", systemImage: "pencil") { onRename() }
                Button("Share", systemImage: "square.and.arrow.up") { onShare() }
                Divider()
                Button("Delete", systemImage: "trash", role: .destructive) { onDelete() }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .frame(width: 30, height: 30)
            }
        }
        .padding(14)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .shadow(color: .black.opacity(0.04), radius: 8, x: 0, y: 4)
        .onAppear {
            store.requestDuration(for: item)
            store.requestThumbnail(for: item)
        }
    }

    @ViewBuilder
    private var thumb: some View {
        if item.type == .video, let img = store.thumbnail(for: item) {
            img
                .resizable()
                .scaledToFill()
                .frame(width: 58, height: 58)
                .clipShape(RoundedRectangle(cornerRadius: 12))
        } else {
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.purple.opacity(0.12))
                    .frame(width: 58, height: 58)

                Image(systemName: item.type == .audio ? "music.note" : "film")
                    .font(.title3)
                    .foregroundStyle(.purple)
            }
        }
    }

    private func statusBadge(title: String) -> some View {
        Text(title)
            .font(.caption2.weight(.medium))
            .foregroundStyle(.secondary)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Color.gray.opacity(0.10))
            .clipShape(Capsule())
    }
}
