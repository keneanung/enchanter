# Achaea Enchanter

A Muddler package that runs Achaea enchanting rituals through the in-game full queue. It has no ledger dependency.

## Use

`enchant [count] <enchantment> [item]` invokes the recipe selected by its configured enchantment name. The optional count precedes the enchantment. Item enchantments resolve an inventory item from the supplied text; sigil routines use the appropriate ritual flow. See `src/scripts/achaea-enchanter/recipes.lua` for the implemented recipes and requirements.

The package tracks items using GMCP, prepares ritual commands, and advances its local queue when the existing system queue-running message is observed. Queue completion is not independent confirmation of successful production.

## Dependencies

Mudlet with Achaea GMCP item updates, the in-game full queue, and suitable ritual facilities, items, materials, gold, and abilities. The item tracker owns its GMCP event handlers and replaces them on script reload; it requires no profile ID-manager or string/table helpers. Tracking starts with received GMCP item lists/updates; it does not send inventory commands on load. Two ouroboroi must be known in the room before dispatch.

## Build

Run `muddler` from the project root. The `mfile` names the output package `achaea-enchanter`; generated XML and `.mpackage` files go in `build/`.

## Architecture boundary

This tool owns ritual execution and its recipe data. Future production reporting and accounting integrations must remain optional. This setup documents existing behavior and does not install or change live rituals.

## Optional provider API

`keneanung.enchanter.getRecipe(id)` returns a defensive snapshot or nil. `listRecipes()` returns sorted local IDs; `capabilities()` describes the provider. Each recipe has stable local `id`, `revision`, `type`, `name`, `inputs` (`material_id`, `quantity`, `unit`), unchanged `commodities`, ritual `steps`, optional `postActions`, and `auxiliary_actions`. Execution reads this same definition. Quantities describe expected recipe materials per ritual unit; they never assert actual consumption or output. `flipcoin` and `crush kola` actions are listed separately with unknown quantities; they are not guessed or multiplied by batch size. Provider IDs such as `dust` and `stagshorn` are intentionally unmapped local references.

`observe(function(event, payload) ... end)` returns a token removed by `unobserve(token)`. Payloads are copied separately for every observer; errors are reported and isolated. Events are `requested` (validated local request), `ritual_started` (first local command dispatch boundary), and `commands_drained` (local ritual commands exhausted). Each payload has a incarnation-prefixed `request_id`, `provider_instance_id`, `recipe_id`, `recipe_revision`, `count`, and optional resolved `target_id`. The incarnation combines a runtime table token and timestamps; script reloads retain it and the monotonic counter. A new Lua runtime creates a new incarnation without disk or ledger requirements. Integrations retain their own durable accounting identity. These events do not prove in-game start, consumption, completion, or success. There is no success callback. No cancellation/error output is inferred from unverified game text.

The enchanter does not post accounting. Increment 4 integrations require explicit review of evidence and explicit posting even for apparently conclusive results.

## Verification

Run `busted tests/enchanter_spec.lua` from the repository root. Tests use mocked sends and pre-refactor recipe fixtures, verify every ritual action sequence and material definition, batched/repeated requests, target/count validation, defensive API snapshots, observer isolation, conditional auxiliary retrieval and queue pacing. Tests never send live game commands.
