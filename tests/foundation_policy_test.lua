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
-- Mock Roblox services and the real WorldConfig geometry. No live DataStore calls.
local function vector(x,y,z)
    return setmetatable({X=x,Y=y,Z=z}, {
        __sub=function(a,b) return vector(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end,
        __index=function(a,k) if k=="Magnitude" then return math.sqrt(a.X^2+a.Y^2+a.Z^2) end end
    })
end
Vector3={new=vector,zero=vector(0,0,0)}
Color3={fromRGB=function(...)return {...}end}
-- Normalize Luau's direct table iteration for the standalone Lua runner.
local file=assert(io.open("src/shared/WorldConfig.luau","r"))
local configSource=file:read("*a"); file:close()
configSource=configSource:gsub("in World%.Zones do","in ipairs(World.Zones) do")
local world=assert(load(configSource,"WorldConfig"))()
local worldFolder={attrs={SpawnX=20,SpawnZ=-40}}
function worldFolder:GetAttribute(k) return self.attrs[k] end
local spawn={Position=vector(20,0,-40)}
local workspaceService={}
function workspaceService:FindFirstChild(name) assert(name==world.WorldName); return worldFolder end
function workspaceService:FindFirstChildWhichIsA(name,recursive) assert(name=="SpawnLocation" and recursive); return spawn end
function workspaceService:GetServerTimeNow() return 123 end
local players={}
local services={
    Players={GetPlayerFromCharacter=function(_,target) return players[target] end},
    Workspace=workspaceService,
    ReplicatedStorage={Riftbound={Shared={WorldConfig={}}}}
}
game={GetService=function(_,name) return assert(services[name]) end}
local function character(x,z,safe)
    local root={Position=vector(x,5,z), IsA=function(_,name) return name=="BasePart" end}
    local c={root=root, attrs={RiftSafeZone=safe}}
    function c:GetAttribute(k) return self.attrs[k] end
    function c:SetAttribute(k,v) self.attrs[k]=v end
    function c:FindFirstChild(k) assert(k=="HumanoidRootPart"); return self.root end
    return c
end
local function addPlayer(char)
    local p={Character=char,attrs={}}
    function p:GetAttribute(k) return self.attrs[k] end
    function p:SetAttribute(k,v) self.attrs[k]=v end
    players[char]=p
    return p
end
local zones=assert(loadfile("src/server/SafeZoneService.luau","t",setmetatable({
    require=function() return world end
},{__index=_G})))()
local P=assert(loadfile("src/server/CombatPolicy.luau","t",setmetatable({
    script={Parent={SafeZoneService={}}}, require=function() return zones end
},{__index=_G})))()
local attacker,other,safePlayer,npc,dummy,safeNPC=character(180,-40,false),character(181,-40,false),
    character(20,-40,false),character(182,-40,false),character(20,-40,false),character(20,-40,true)
local aPlayer,bPlayer,sPlayer=addPlayer(attacker),addPlayer(other),addPlayer(safePlayer)
check(zones.IsProtected(safePlayer), "Haven center protected even without flag")
check(not zones.IsProtected(attacker), "outside Haven")
local edge=character(20+122,-40,false)
check(zones.IsProtected(edge), "Haven boundary inclusive")
edge.root.Position=vector(20+122.01,5,-40)
check(not zones.IsProtected(edge), "immediately outside Haven")
zones.Update(sPlayer)
check(safePlayer:GetAttribute("RiftSafeZone")==true and sPlayer:GetAttribute("RiftZone")=="Haven", "zone tracking for baked place")
check(P.CanPlayerAffect(attacker,other), "open PvP hit")
check(P.CanDamage(other,aPlayer), "open PvP damage")
check(not P.CanDamage(safePlayer,aPlayer), "outside attacker cannot damage Haven player")
check(not P.CanDamage(other,sPlayer), "Haven attacker cannot damage outside player")
check(not P.CanPlayerAffect(safePlayer,other), "Haven attacker cannot apply hostile effects")
check(not P.CanPlayerAffect(attacker,safePlayer), "Haven victim cannot receive hostile effects")
check(not P.CanPlayerAffect(nil,other), "missing caster fails closed")
check(not P.CanPlayerAffect(attacker,attacker), "self target filtered")
check(not P.CanDamage(attacker,aPlayer), "self damage filtered")
check(P.CanPlayerAffect(attacker,npc), "NPC allowed")
check(P.CanPlayerAffect(safePlayer,dummy), "training dummy allowed even in Haven")
check(not P.CanPlayerAffect(attacker,safeNPC), "protected NPC filtered")
check(P.CanDamage(other,nil), "NPC damages player outside safe zone")
check(not P.CanDamage(safePlayer,nil), "NPC blocked in Haven")
check(P.CanDamage(npc,aPlayer), "player damages NPC")
check(P.CanDamage(dummy,sPlayer), "player in Haven damages practice dummy")
check(not P.CanDamage(safeNPC,aPlayer), "protected NPC damage rejected")
check(not P.CanDamage(nil,aPlayer), "missing target refused")
other.root.Position=vector(20,5,-40)
check(not P.CanDamage(other,aPlayer), "delayed hit blocked immediately after entering Haven, before tracker")
other.root.Position=vector(181,5,-40)
check(P.CanDamage(other,aPlayer), "PvP resumes once outside")
aPlayer.Character=nil
check(not P.CanDamage(other,aPlayer) and not P.CanPlayerAffect(attacker,other), "stale attacker refused")
aPlayer.Character=attacker
other.root=nil
check(not P.CanDamage(other,aPlayer), "missing victim root fails closed")
other.root= {Position=vector(181,5,-40),IsA=function()return true end}
worldFolder=nil
check(P.CanDamage(other,aPlayer), "spawn origin fallback")
spawn=nil
check(not P.CanDamage(other,aPlayer) and not P.CanDamage(other,nil), "missing map origin fails closed")
print("PASS: "..n.." isolated policy checks")
