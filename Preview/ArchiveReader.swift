import Foundation

struct ArchiveEntry: Sendable {
    var path: String
    var size: Int64?
    var isDirectory: Bool
    var isSymlink: Bool
    var isEncrypted: Bool
    var modified: Date?
}

struct ArchiveContents: Sendable {
    var entries: [ArchiveEntry]
    var format: String
    var truncated: Bool
}

struct ArchiveError: LocalizedError {
    var errorDescription: String?
}

enum ArchiveReader {
    /// Cap on entries read per archive so a pathological file cannot stall the
    /// Quick Look host. Beyond this the listing is marked truncated.
    static let entryLimit = 50_000

    static func list(at url: URL, limit: Int = entryLimit) throws -> ArchiveContents {
        guard let handle = archive_read_new() else {
            throw ArchiveError(errorDescription: "libarchive를 초기화하지 못했습니다.")
        }
        defer { archive_read_free(handle) }

        archive_read_support_filter_all(handle)
        archive_read_support_format_all(handle)
        // Bids lowest, so it only wins for a bare compressed stream such as
        // foo.txt.gz or foo.Z, which carries no archive format at all.
        archive_read_support_format_raw(handle)

        let opened = url.withUnsafeFileSystemRepresentation { path -> Int32 in
            guard let path else { return Int32(QLA_WARN) }
            return archive_read_open_filename(handle, path, 1 << 16)
        }
        guard opened == QLA_OK || opened == QLA_WARN else {
            throw ArchiveError(errorDescription: errorMessage(handle) ?? "아카이브를 열 수 없습니다.")
        }

        var entries: [ArchiveEntry] = []
        var truncated = false
        var cursor: OpaquePointer?

        while true {
            let status = archive_read_next_header(handle, &cursor)
            if status == QLA_EOF { break }
            guard status == QLA_OK || status == QLA_WARN, let entry = cursor else {
                guard !entries.isEmpty else {
                    throw ArchiveError(errorDescription: errorMessage(handle) ?? "아카이브를 읽을 수 없습니다.")
                }
                truncated = true
                break
            }
            entries.append(read(entry))
            if entries.count >= limit {
                truncated = true
                break
            }
            archive_read_data_skip(handle)
        }

        let format = archive_format_name(handle).map { String(cString: $0) } ?? "Unknown"
        if format == "raw" {
            // The raw reader accepts anything, so it is only trustworthy when a
            // compression filter also matched — otherwise the file is not an
            // archive at all. Its single member is named "data"; show the
            // archive's own name without the compression suffix instead.
            guard archive_filter_code(handle, 0) != QLA_FILTER_NONE else {
                throw ArchiveError(errorDescription: "지원하지 않는 형식이거나 손상된 파일입니다.")
            }
            if entries.count == 1 {
                entries[0].path = url.deletingPathExtension().lastPathComponent
            }
        }
        return ArchiveContents(entries: entries, format: format, truncated: truncated)
    }

    private static func read(_ entry: OpaquePointer) -> ArchiveEntry {
        let type = archive_entry_filetype(entry) & mode_t(QLA_IFMT)
        let mtime = archive_entry_mtime(entry)
        return ArchiveEntry(
            path: pathname(entry),
            size: archive_entry_size_is_set(entry) != 0 ? archive_entry_size(entry) : nil,
            isDirectory: type == mode_t(QLA_IFDIR),
            isSymlink: type == mode_t(QLA_IFLNK),
            isEncrypted: archive_entry_is_encrypted(entry) != 0,
            modified: mtime > 0 ? Date(timeIntervalSince1970: TimeInterval(mtime)) : nil
        )
    }

    /// Zip files written on Korean Windows store CP949 names without the UTF-8
    /// flag, so libarchive's UTF-8 accessor returns NULL for them. Fall back to
    /// the raw bytes and try UTF-8, then CP949, before giving up to a lossy decode.
    private static func pathname(_ entry: OpaquePointer) -> String {
        if let utf8 = archive_entry_pathname_utf8(entry) {
            return String(cString: utf8)
        }
        guard let raw = archive_entry_pathname(entry) else { return "?" }
        let bytes = Data(bytes: raw, count: strlen(raw))
        if let text = String(data: bytes, encoding: .utf8) { return text }
        let cp949 = String.Encoding(
            rawValue: CFStringConvertEncodingToNSStringEncoding(
                CFStringEncoding(CFStringEncodings.dosKorean.rawValue)))
        if let text = String(data: bytes, encoding: cp949) { return text }
        return String(decoding: bytes, as: UTF8.self)
    }

    private static func errorMessage(_ handle: OpaquePointer) -> String? {
        archive_error_string(handle).map { String(cString: $0) }
    }
}
