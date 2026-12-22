--!strict
-- PvE-first authority: player-origin attacks/status effects cannot target
-- another live player character. NPC damage and the practice dummy still work.
local Players = game:GetService("Players")

local Policy = {}

function Policy.CanPlayerAffect(attackerCharacter, target)
	if not target or target == attackerCharacter then return false end
	if Players:GetPlayerFromCharacter(target) ~= nil then return false end
	return target:GetAttribute("RiftSafeZone") ~= true
end

function Policy.CanDamage(target, attacker)
	if not target then return false end
	local victimPlayer = Players:GetPlayerFromCharacter(target)
	if victimPlayer then
		-- Every existing player-origin damage path passes its Player, including
		-- delayed effects. Do not depend on a possibly missing attacker rig.
		if attacker ~= nil then return false end
		return target:GetAttribute("RiftSafeZone") ~= true
	end
	return true
end

return Policy
