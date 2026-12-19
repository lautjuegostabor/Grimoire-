# Package contents and integrity

The locally generated full extraction archive is `clearcontrol-grimoire-teclado-extracted.zip`.

- ZIP integrity check: passed (`unzip -t`).
- Archive entries: 5,238 total, including 2,091 directories and 3,147 file entries.
- `gboard_re/`: 817 extracted files, 200,392,045 bytes uncompressed.
- `ipa_work/`: 2,328 extracted files, 116,017,183 bytes uncompressed.
- Combined extracted tree: 3,145 files, 316,409,228 bytes uncompressed.
- The other two file entries are contact-sheet images at the archive root.
- Full archive size: 120,666,974 bytes (about 116 MiB).

The source IPA files and ZIPs are hashed in `SOURCE_ARCHIVES_SHA256SUMS.txt`.

## Important publication status

This Git branch contains the text reports, metadata, and icon audit currently committed under `ReverseEngineering/`. The complete 116 MiB ZIP and the original IPA binaries are **not** Git blobs in this repository. The connected GitHub interface available in this session exposes text/blob/tree operations but no binary-file upload or release-asset upload operation; therefore the archive could be fully extracted and integrity-checked locally, but not copied into this branch in this run. This record is deliberately explicit so the repository does not claim to contain binary payloads it does not have.
