# Achaea Enchanter

A Muddler package that runs Achaea enchanting rituals through the in-game full queue. It has no ledger dependency.

## Use

`enchant [count] <enchantment> [item]` invokes the recipe selected by its configured enchantment name. The optional count precedes the enchantment. Item enchantments resolve an inventory item from the supplied text; sigil routines use the appropriate ritual flow. See `src/scripts/achaea-enchanter/script.lua` for the implemented recipes and requirements.

The package tracks items using GMCP, prepares ritual commands, and advances its local queue when the existing system queue-running message is observed. Queue completion is not independent confirmation of successful production.

## Dependencies

Mudlet with Achaea GMCP item updates, the in-game full queue, and suitable ritual facilities, items, materials, gold, and abilities. The item tracker uses `getNewIDManager()` supplied by the existing profile, plus Mudlet string/table helpers. The package is independent of the ledger, but this existing profile helper dependency must be addressed before claiming portability to a fresh profile.

## Build

Run `muddler` from the project root. The `mfile` names the output package `achaea-enchanter`; generated XML and `.mpackage` files go in `build/`.

## Architecture boundary

This tool owns ritual execution and its recipe data. Future production reporting and accounting integrations must remain optional. This setup documents existing behavior and does not install or change live rituals.
