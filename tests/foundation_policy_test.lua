-- Run from repository root: texlua tests/foundation_policy_test.lua
local S = dofile("src/server/ProfileSession.luau")
local n = 0
local function check(condition, label)
    assert(condition, label)
    n = n + 1
end
local saved = {version=5, coins=50, equippedGear="OldGear",
    inventory={OldGear=2, Potion=1, FutureItem=9}, extra="untouched",
    masteryXP={FutureSpec=123}, quests={completed={FutureQuest=true}, permits={NewPermit=true}},
    specs={unlocked={FutureSpec=true}}}
local a = S.Acquire(saved, "A", 100)
check(a.coins == 50 and saved._riftSession == nil, "acquire preserves original")
check(S.Acquire(nil,"A",100)._riftSession.token=="A", "new profile")
check(S.Owns(a,"A",100), "owner")
check(not S.Owns(a,"B",100), "non-owner")
check(S.Acquire(a,"B",101)==nil, "conflict")
check(S.Write(a,"B",101,nil,{},false)==nil, "non-owner write")
local renewed = S.Write(a,"A",190,nil,{},false)
check(renewed._riftSession.expires==490 and renewed.coins==50, "clean heartbeat")
check(S.Acquire(renewed,"B",489)==nil, "heartbeat blocks takeover")
check(S.Write(renewed,"A",490,nil,{},false)==nil, "expired write")
local b=S.Acquire(renewed,"B",490)
check(S.Owns(b,"B",490), "expired lease takeover")
check(S.Release(b,"A")==nil, "late release can't clear another owner")
check(S.Write(b,"A",491,nil,{},false)==nil, "stale writer refused")
local snapshot={version=5, coins=60, equippedGear="OldGear", inventory={OldGear=2},
    masteryXP={GreatSword=30}, quests={completed={First=true}, permits={RiftInitiate=true}},
    specs={unlocked={VoidDisciple=true}}}
local c=S.Write(b,"B",491,snapshot,{OldGear=true,Potion=true},true)
check(c._riftSession==nil and c.coins==60, "final save releases")
check(c.equippedGear=="OldGear" and c.inventory.OldGear==2, "legacy gear retained")
check(c.inventory.FutureItem==9 and c.inventory.Potion==nil, "unknown kept; consumed known removed")
check(c.extra=="untouched" and c.masteryXP.FutureSpec==123 and c.masteryXP.GreatSword==30, "unrecognized data retained")
check(c.quests.completed.FutureQuest and c.quests.completed.First and c.quests.permits.NewPermit, "quest data preserved")
check(c.specs.unlocked.FutureSpec and c.specs.unlocked.VoidDisciple, "spec data preserved")
check(S.Acquire(c,"C",492)~=nil, "next join")
check(S.Acquire({version=6},"A",100)==nil, "future schema refused")
check(S.Acquire("corrupt","A",100)==nil, "corrupt record refused")
check(S.Acquire({_riftSession={token="A"}},"B",100)==nil, "bad lease refused")
local abandoned=S.Release(a,"A")
check(abandoned._riftSession==nil and abandoned.coins==50, "abandon only clears lock")
local players={}
game={GetService=function(_,name) assert(name=="Players"); return {
    GetPlayerFromCharacter=function(_,target) return players[target] end} end}
local function character(safe)
    return {GetAttribute=function(_,name) assert(name=="RiftSafeZone"); return safe end}
end
local P=dofile("src/server/CombatPolicy.luau")
local player, other, safePlayer, npc, dummy, safeNPC=character(false), character(false), character(true), character(false), character(false), character(true)
players[player],players[other],players[safePlayer]={},{},{}
check(not P.CanPlayerAffect(player,other), "player hit filtered")
check(not P.CanPlayerAffect(nil,other), "delayed effect filtered")
check(not P.CanPlayerAffect(player,player), "self target filtered")
check(P.CanPlayerAffect(player,npc), "NPC allowed")
check(P.CanPlayerAffect(player,dummy), "dummy allowed")
check(not P.CanPlayerAffect(player,safeNPC), "safe target filtered")
check(not P.CanDamage(other,players[player]), "PvP blocked")
check(not P.CanDamage(safePlayer,players[player]), "safe PvP blocked")
check(P.CanDamage(other,nil), "NPC damages player outside safe zone")
check(not P.CanDamage(safePlayer,nil), "NPC blocked in safe zone")
check(P.CanDamage(npc,players[player]), "player damages NPC")
check(not P.CanDamage(nil,players[player]), "missing target refused")
print("PASS: "..n.." isolated policy checks")
