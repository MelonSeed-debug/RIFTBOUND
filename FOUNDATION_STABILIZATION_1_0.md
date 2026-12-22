# RIFTBOUND Foundation Stabilization 1.0

Baseline: GitHub snapshot `1caceda064b7c5e75f502e53a0ab1a7b47d3239a`. Local patch only; nothing published.

## Stages
1. Persistence: existing DataStore name, player keys and version remain unchanged. Atomic UpdateAsync acquisition, ownership validation, 300-second lease renewed every 90 seconds (including clean profiles), conditional release, guarded writes, and unsaved fallback. A failed/late load never authorizes an overwrite. Unknown inventory IDs and other legacy fields are retained on write where possible. The retry HUD distinguishes an unavailable save from a healthy connection.
2. Gear: server rejects gear grants, purchases and equipping; no gear stat multiplier; legacy gear inventory and saved equipped ID retained but inactive. Other items and consumables remain available.
3. Combat: shared server policy prevents unintended PvP within safe zones while retaining open-world PvP at the owner’s direction. See OPEN_WORLD_PVP.md for current zone rules. Ability definitions and all three shared Spec configs remain unchanged. GreatSword positioning was separately reconciled and tuned in Studio.

## Verification executed outside Roblox
Run `texlua tests/foundation_policy_test.lua` (or Lua 5.3/5.4). It covers pure ownership and combat-policy transforms with mocked Roblox player lookup. These are not DataStore integration tests. The patch also undergoes git whitespace and baseline-apply checks.

## Required Studio validation before publishing
Use a separate **test experience/universe**, not a test place within production. DataStores are shared at the universe level. Enable Studio API access only for the isolated test experience. Sync using `rojo serve`, then connect the Rojo Studio plugin.
- Seed synthetic version 4 and 5 records in the test universe, containing levels, XP, coins, gear, consumables, mastery, completed quests, unlocked Specs and unknown IDs. Load, perform gameplay, leave/rejoin; compare saved records, including equippedGear and gear counts. Confirm consuming a potion persists the new count.
- Test fresh join, ordinary rejoin, autosave, disconnect, shutdown and fast reconnect. Using two independent test servers and a controlled test-only DataStore harness, simulate simultaneous acquisition for the same synthetic key, stale writes, timeout, throttling, lease expiry and eventual reconnect. Only one token may save. Confirm fallback remains clearly unsaved and never overwrites the original. Do not build test-only bypasses into production.
- With two Studio clients, test M1 and every move for GreatSword, Ashley Simmons and Void Disciple, AoE, lingering effects, marks and crowd control, inside/outside Haven. Player targets should be protected from damage and new hostile effects if either participant is in Haven; PvP should work outside protected zones. NPC and dummy hits, mastery gain, NPC damage to players outside safe zones and safe-zone protection should still function.
- Test normal quests, Spec selection/unlocks, mastery and inventory UI. Legacy gear shows archived, cannot be purchased/equipped by UI or forged remotes, gives no bonuses. No change to existing Spec unlock requirements.
- Verify Studio output and no Luau errors, especially save timeouts, remotes and mob combat. Monitor DataStore request budgets with typical server population.

## Rollout gate
Back up production profiles using your existing supported Roblox DataStore backup/version workflow before rollout. Drain ALL pre-upgrade live servers before enabling the new build: their old SetAsync writers do not participate in lease ownership. Do not run both implementations concurrently, including during rollback. A server crash or DataStore outage can still lose unsaved changes since the last successful autosave. A lost lease deliberately makes the remaining session non-persistent until rejoin. No production player records were accessed by this patch work. Do not declare production ready until integration tests pass.
