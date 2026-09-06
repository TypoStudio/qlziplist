import Foundation

final class ArchiveNode: Identifiable {
    let id = UUID()
    let name: String
    let isDirectory: Bool
    /// File size, or the summed uncompressed size of the subtree for directories.
    /// `nil` when the archive does not record it (bare gzip/compress streams).
    let size: Int64?
    /// Number of files in the subtree; 0 for files.
    let fileCount: Int
    let isSymlink: Bool
    let isEncrypted: Bool
    let modified: Date?
    let children: [ArchiveNode]?

    init(name: String, isDirectory: Bool, size: Int64?, fileCount: Int,
         isSymlink: Bool, isEncrypted: Bool, modified: Date?, children: [ArchiveNode]?) {
        self.name = name
        self.isDirectory = isDirectory
        self.size = size
        self.fileCount = fileCount
        self.isSymlink = isSymlink
        self.isEncrypted = isEncrypted
        self.modified = modified
        self.children = children
    }
}

enum ArchiveTree {
    /// Folds the archive's flat entry list into a tree. Intermediate directories
    /// are created on demand because tar and 7z streams often omit them.
    static func build(from entries: [ArchiveEntry]) -> [ArchiveNode] {
        let root = Builder(name: "")
        for entry in entries {
            let parts = entry.path
                .split(separator: "/", omittingEmptySubsequences: true)
                .filter { $0 != "." }
            guard !parts.isEmpty else { continue }

            var node = root
            for part in parts.dropLast() {
                node = node.directory(named: String(part))
            }
            let leaf = node.child(named: String(parts[parts.count - 1]))
            leaf.modified = entry.modified
            if entry.isDirectory {
                leaf.isDirectory = true
            } else {
                leaf.size = entry.size
                leaf.isSymlink = entry.isSymlink
                leaf.isEncrypted = entry.isEncrypted
            }
        }
        return root.freeze().children ?? []
    }

    private final class Builder {
        let name: String
        var isDirectory = false
        var size: Int64?
        var isSymlink = false
        var isEncrypted = false
        var modified: Date?
        var children: [String: Builder] = [:]

        init(name: String) { self.name = name }

        func child(named name: String) -> Builder {
            if let existing = children[name] { return existing }
            let created = Builder(name: name)
            children[name] = created
            return created
        }

        func directory(named name: String) -> Builder {
            let node = child(named: name)
            node.isDirectory = true
            return node
        }

        func freeze() -> ArchiveNode {
            let isDirectory = self.isDirectory || !children.isEmpty
            guard isDirectory else {
                return ArchiveNode(name: name, isDirectory: false, size: size, fileCount: 0,
                                   isSymlink: isSymlink, isEncrypted: isEncrypted,
                                   modified: modified, children: nil)
            }
            let kids = children.values.map { $0.freeze() }.sorted(by: ArchiveTree.order)
            return ArchiveNode(
                name: name,
                isDirectory: true,
                size: kids.reduce(Int64(0)) { $0 + ($1.size ?? 0) },
                fileCount: kids.reduce(0) { $0 + ($1.isDirectory ? $1.fileCount : 1) },
                isSymlink: false,
                isEncrypted: kids.contains { $0.isEncrypted },
                modified: modified,
                children: kids)
        }
    }

    /// Directories first, then localized case-insensitive name order.
    private static func order(_ a: ArchiveNode, _ b: ArchiveNode) -> Bool {
        if a.isDirectory != b.isDirectory { return a.isDirectory }
        return a.name.localizedStandardCompare(b.name) == .orderedAscending
    }

    static func count(_ nodes: [ArchiveNode]) -> Int {
        nodes.reduce(0) { $0 + 1 + count($1.children ?? []) }
    }
}
