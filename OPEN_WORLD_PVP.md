# Open-world PvP — Foundation 1.0 policy update

This supersedes the initial PvE-only Foundation combat rule at the project owner's direction. Player-versus-player combat is enabled everywhere outside configured safe zones. Both player characters must be outside protection at hit/effect time. NPC damage into Haven is blocked; NPCs and the practice dummy remain targetable.

The Studio backup contains a baked `RIFTBOUND World` with SpawnX=0 and SpawnZ=0. The existing WorldConfig defines Haven as a radius of 122 studs around the hub. The standalone server-side SafeZoneService resolves positions against these configured coordinates (or a SpawnLocation fallback), publishes region attributes for the HUD/quests, and checks protection synchronously for each player-directed attack. Missing character roots or map origin fail closed. WorldBuilder_DISABLED stays disabled: no world rebuilding or asset deletion. Other safe areas can be added through the shared zone geometry later.

No new hits or hostile status applications can cross a protected boundary. Delayed health damage is checked each tick; existing timed debuffs already applied outside the zone may expire normally after entry. No combat-log penalties, death losses, player-kill rewards, or new balancing are added. All three Specs, sword grip, saves and gear restrictions are retained. PvP balance, respawn behavior and map boundaries require Studio testing.

## Studio validation — isolated development experience only
- API access off. Start Server & Clients with two players. Verify region HUD marks Haven safe and wilderness open.
- Both inside Haven: no player damage, new hostile status, guard break or knockback. Repeat with one player inside, one outside, attacking in both directions.
- Both outside Haven: M1, heavy, GreatSword, Ashley and Void Disciple attacks should affect the other player. Repeat for projectiles and delayed effects while the target or caster crosses the boundary. Allow time for previously applied debuffs to expire; no new hostile effects or damage in Haven.
- NPCs cannot attack players in Haven; players can still train on dummy. Confirm NPC combat outside and no unexpected player-kill rewards.
- Inspect actual Haven edge against the configured 122-stud radius; if the visual map extends beyond this boundary, adjust WorldConfig after user review.
- Pure policy checks use synthetic Roblox mocks; not live multiplayer or DataStore integration tests.
