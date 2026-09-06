#ifndef QLZIPLIST_ARCHIVE_SHIM_H
#define QLZIPLIST_ARCHIVE_SHIM_H

// Minimal declarations for the read-only subset of libarchive used by the
// preview extension. `archive` and `archive_entry` are opaque in libarchive's
// public API, so no struct layout is reproduced here — only function
// signatures. Links against the system /usr/lib/libarchive.2.dylib (3.7.4),
// which ships readers for zip/tar/7z/rar/rar5/cab/cpio/xar and filters for
// gzip/bzip2/xz/lzma/zstd/lz4/compress.

#include <sys/types.h>
#include <stdint.h>

#define QLA_OK    0
#define QLA_EOF   1
#define QLA_WARN  (-20)

#define QLA_FILTER_NONE 0

#define QLA_IFMT  0170000
#define QLA_IFDIR 0040000
#define QLA_IFLNK 0120000

struct archive;
struct archive_entry;

struct archive *archive_read_new(void);
int archive_read_support_filter_all(struct archive *);
int archive_read_support_format_all(struct archive *);
int archive_read_support_format_raw(struct archive *);
int archive_read_open_filename(struct archive *, const char *filename, size_t block_size);
int archive_read_next_header(struct archive *, struct archive_entry **);
int archive_read_data_skip(struct archive *);
int archive_read_free(struct archive *);

const char *archive_error_string(struct archive *);
const char *archive_format_name(struct archive *);
int archive_filter_code(struct archive *, int n);

const char *archive_entry_pathname_utf8(struct archive_entry *);
const char *archive_entry_pathname(struct archive_entry *);
int64_t archive_entry_size(struct archive_entry *);
int archive_entry_size_is_set(struct archive_entry *);
mode_t archive_entry_filetype(struct archive_entry *);
time_t archive_entry_mtime(struct archive_entry *);
int archive_entry_is_encrypted(struct archive_entry *);

#endif
