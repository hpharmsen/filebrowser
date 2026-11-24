import FilebrowserCore
import SwiftUI
import UniformTypeIdentifiers

/// One label and value in the data block.
struct MetadataRow: Sendable, Hashable {
    let label: String
    let value: String
}

/// The data block under the preview and in Get info (KTD11).
struct MetadataView: View {
    var rows: [MetadataRow] = []

    var body: some View {
        Grid(alignment: .leadingFirstTextBaseline, horizontalSpacing: 8, verticalSpacing: 4) {
            ForEach(rows, id: \.self) { row in
                GridRow {
                    Text(row.label).foregroundStyle(.secondary).gridColumnAlignment(.trailing)
                    Text(row.value).lineLimit(3).truncationMode(.middle)
                }
            }
        }
        .font(.callout)
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// Name, kind, size and the three dates, from values read during the listing (no I/O).
    static func rows(_ item: FileItem) -> [MetadataRow] {
        let size = item.kind == .file || item.kind == .symlinkToFile
            ? "\(item.size.formatted(.byteCount(style: .file))) (\(item.size.formatted()) bytes)" : "--"
        return [
            MetadataRow(label: "Name", value: item.name),
            MetadataRow(label: "Kind", value: kind(item)),
            MetadataRow(label: "Size", value: size),
            MetadataRow(label: "Created", value: date(item.created)),
            MetadataRow(label: "Modified", value: date(item.modified)),
            MetadataRow(label: "Last opened", value: date(item.accessed)),
        ]
    }

    private static func kind(_ item: FileItem) -> String {
        switch item.kind {
        case .directory: "Folder"
        case .symlinkToDirectory, .symlinkToFile: "Symbolic link"
        case .brokenSymlink: "Broken symbolic link"
        case .file, .package:
            UTType(filenameExtension: item.url.pathExtension)?.localizedDescription ?? "Document"
        }
    }

    private static func date(_ date: Date?) -> String {
        guard let date, date != .distantPast else { return "--" }
        return date.formatted(date: .abbreviated, time: .shortened)
    }
}
