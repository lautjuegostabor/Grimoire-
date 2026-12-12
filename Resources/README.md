# Grimoire artwork

`Approved/` is the versioned private reference artwork inventory. It is not an IPA, a signed bundle, or a generated fallback. The public branch intentionally does not contain restricted artwork.

One-time import from the exact Grimoire 1.1.0 reference already owned by the user:

```sh
python3 Tools/approved_artwork.py migrate /path/to/Grimoire-1.1.0.ipa
python3 Tools/approved_artwork.py stage
```

The import checks the exact IPA hash and all 233 resource hashes as a deterministic inventory. It rejects an existing destination instead of silently replacing it. Keep the approved source files private and respect their original licenses; never commit the IPA or credentials.

- Host: approved icon, navigation images, headers, previews.
- Notifications: the historical files remain in the immutable reference archive. Both extensions use the same newly generated V2 notification images, derived directly from the approved host launcher at the original dimensions; the build verifies them without altering the archive.
- Widgets: original standalone artwork and font resources, plus the immutable legacy catalog in its own resource bundle. This catalog is not a substitute for the host AppIcon catalog.
- Control symbols: existing SVG source paths in Artwork and their registry in controls.json remain the canonical vector source. Update approved icon variants deliberately, never by downloading alternatives during packaging.

The old design, online icon acquisition and post-packaging artwork substitution scripts are removed. The normal process stages this inventory before Xcode reads it and verifies the finished bundles without modifying their artwork. Any changed resource requires a deliberate inventory review and a new pinned digest. The reference IPA is needed only for the one-time migration.

The inventory is the exact reference from 1.1.0, not an assertion that the known renewal-symbol issue is already corrected. That icon is a separate intentional change. No runtime validation is implied by the resource checks.
