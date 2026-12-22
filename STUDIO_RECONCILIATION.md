# Studio reconciliation — Foundation Stabilization 1.0

The supplied binary Roblox backup was inspected read-only. Its 65 Script, LocalScript and ModuleScript sources were extracted for comparison; the place file, assets, third-party modules, owner console scripts outside Rojo's managed subtree, and production data are not uploaded to GitHub.

Compared against the original audited commit, the Studio copy had custom changes in three tracked sources and five Studio-only managed modules.

- GreatSwordMoves: exact Studio source restored, including body-relative shoulder-carry grip. All three shared Spec configurations and SpecRegistry remain identical to the baseline.
- Client entry script: exact Studio source restored, retaining the removal of duplicate legacy Ashley HUD rows. VoidDiscipleHUD, WorldHUD and WorldMapHUD retained as Studio modules; no new activation.
- WorldBuilder_DISABLED: identical to the original WorldBuilder module, renamed to match Studio. WorldVisuals retained. The existing bootstrap will not find an active WorldBuilder, and will retain the existing environment. A warning about a missing WorldBuilder is therefore expected; do not rename it back or run Bake during this test. The existing place must supply the world and any needed region behavior.
- Progression: the Studio owner console hooks for level, mastery, coins and Spec grants were merged into the guarded persistence implementation; checks for owner authorization and closing profiles were added. The existing separate OwnerConsole script and its UI/remote are not added to Rojo or modified. This does not restore gear progression or permit unguarded persistence writes.
- No new move definitions, gear rewards, quests, HUD activations or world assets are introduced. Existing NPC and combat behavior still needs testing in Studio.

Validation: pure policy test suite; comparison of restored sources to the extracted backup; Spec config integrity; and review of diff. This is not a Roblox runtime or actual DataStore test. Only synchronize to the separate private development experience. Keep Studio API access off for first gameplay tests, and never publish these changes to the production experience before validation.
