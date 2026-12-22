--!strict
-- Open-world PvP: both participants must be outside protected zones.
-- NPCs and the practice dummy remain attackable even from Haven.
local Players = game:GetService("Players")
local Zones = require(script.Parent.SafeZoneService)
local Policy = {}

function Policy.CanPlayerAffect(attackerCharacter, target)
	if not target or target == attackerCharacter then return false end
	local victimPlayer = Players:GetPlayerFromCharacter(target)
	if victimPlayer then
		-- An expired/detached caster cannot create new PvP hits.
		if not attackerCharacter then return false end
		local attackerPlayer = Players:GetPlayerFromCharacter(attackerCharacter)
		if not attackerPlayer or attackerPlayer.Character ~= attackerCharacter then return false end
		return not Zones.IsProtected(attackerCharacter) and not Zones.IsProtected(target)
	end
	return target:GetAttribute("RiftSafeZone") ~= true
end

function Policy.CanDamage(target, attacker)
	if not target then return false end
	local victimPlayer = Players:GetPlayerFromCharacter(target)
	if victimPlayer then
		if attacker ~= nil then
			return Policy.CanPlayerAffect(attacker.Character, target)
		end
		-- NPC-origin damage cannot penetrate a safe zone.
		return not Zones.IsProtected(target)
	end
	if attacker and attacker.Character == target then return false end
	return target:GetAttribute("RiftSafeZone") ~= true
end

return Policy
