# Achaea Bashing Queue

The Bashing qemistry queueing system and its attack, shield-break, and retreat dispatch.

Requires Bashing and the [Achaea QeMistry Integration module](https://github.com/keneanung/achaea-qemistry-integration). Select the
`qemistry` system in Bashing to use it.

Replace the old native queueing system in `Local bashing adapters` during migration.
That old script also contains Button 4 wiring, which belongs with the profile's UI
and should be retained separately if the button is in use.

Run `muddler` from the repository root to build the package. The archive is `build/achaea-bashing-queue.mpackage`.

Git-tracked Lua and JSON are the source files. Install the generated archive as a Mudlet module if you want Module Manager ownership. Keep Mudlet sync unchecked for this build artifact and rebuild from source when updating it.

Exported from the Achaea Production Test profile save `2026-12-16#17-21-40.xml`.
