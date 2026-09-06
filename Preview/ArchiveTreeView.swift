import SwiftUI

struct ArchiveTreeView: View {
    /// Above this many nodes the tree opens collapsed, so a huge archive still
    /// renders instantly.
    private static let autoExpandLimit = 300

    let title: String
    let contents: ArchiveContents
    let nodes: [ArchiveNode]

    @State private var expanded: Set<ArchiveNode.ID>

    init(title: String, contents: ArchiveContents, nodes: [ArchiveNode]) {
        self.title = title
        self.contents = contents
        self.nodes = nodes
        let shouldExpand = ArchiveTree.count(nodes) <= Self.autoExpandLimit
        _expanded = State(initialValue: shouldExpand ? Self.directoryIDs(nodes) : [])
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            Divider()
            List {
                ForEach(nodes) { node in
                    NodeRow(node: node, expanded: $expanded)
                }
            }
            .listStyle(.inset)
            .environment(\.defaultMinListRowHeight, 20)
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .lineLimit(1)
                .truncationMode(.middle)
            Text(subtitle)
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var subtitle: String {
        let files = nodes.reduce(0) { $0 + ($1.isDirectory ? $1.fileCount : 1) }
        let total = nodes.reduce(Int64(0)) { $0 + ($1.size ?? 0) }
        var parts = [contents.format, "\(files)개 항목", ByteFormat.string(total)]
        if contents.truncated { parts.append("일부만 표시됨") }
        return parts.joined(separator: " · ")
    }

    private static func directoryIDs(_ nodes: [ArchiveNode]) -> Set<ArchiveNode.ID> {
        var ids: Set<ArchiveNode.ID> = []
        for node in nodes where node.isDirectory {
            ids.insert(node.id)
            ids.formUnion(directoryIDs(node.children ?? []))
        }
        return ids
    }
}

private struct NodeRow: View {
    let node: ArchiveNode
    @Binding var expanded: Set<ArchiveNode.ID>

    var body: some View {
        if let children = node.children {
            DisclosureGroup(isExpanded: isExpanded) {
                ForEach(children) { child in
                    NodeRow(node: child, expanded: $expanded)
                }
            } label: {
                label
            }
        } else {
            label
        }
    }

    private var isExpanded: Binding<Bool> {
        Binding(
            get: { expanded.contains(node.id) },
            set: { isOn in
                if isOn { expanded.insert(node.id) } else { expanded.remove(node.id) }
            })
    }

    private var label: some View {
        HStack(spacing: 6) {
            Image(systemName: symbol)
                .foregroundStyle(node.isDirectory ? Color.accentColor : Color.secondary)
                .frame(width: 14)
            Text(node.name)
                .lineLimit(1)
                .truncationMode(.middle)
            if node.isEncrypted {
                Image(systemName: "lock.fill")
                    .foregroundStyle(.secondary)
                    .imageScale(.small)
            }
            Spacer(minLength: 12)
            Text(DateFormat.string(node.modified))
                .font(.system(size: 10).monospacedDigit())
                .foregroundStyle(.tertiary)
            Text(detail)
                .font(.system(size: 10).monospacedDigit())
                .foregroundStyle(.secondary)
                .frame(minWidth: 62, alignment: .trailing)
        }
        .font(.system(size: 11))
    }

    private var symbol: String {
        if node.isDirectory { return "folder.fill" }
        if node.isSymlink { return "arrow.turn.up.right" }
        return "doc"
    }

    private var detail: String {
        node.isDirectory
            ? "\(node.fileCount) · \(ByteFormat.string(node.size))"
            : ByteFormat.string(node.size)
    }
}

/// Archives record only a modification time — `birthtime_is_set` is false for
/// zip, 7z and tar alike, so there is no creation date to show.
enum DateFormat {
    private static let style = Date.VerbatimFormatStyle(
        format: """
            \(year: .twoDigits)-\(month: .twoDigits)-\(day: .twoDigits) \
            \(hour: .twoDigits(clock: .twentyFourHour, hourCycle: .zeroBased)):\(minute: .twoDigits)
            """,
        timeZone: .current,
        calendar: .current)

    static func string(_ date: Date?) -> String {
        date.map(style.format) ?? ""
    }
}

enum ByteFormat {
    static func string(_ bytes: Int64?) -> String {
        guard let bytes else { return "—" }
        return bytes.formatted(.byteCount(style: .file))
    }
}
