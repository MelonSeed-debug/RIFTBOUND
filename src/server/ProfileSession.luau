--!strict
-- Pure DataStore transforms. No yielding, side effects or Roblox services.
-- All writers must participate in this protocol; drain pre-upgrade servers.
local Session = {}
Session.LeaseSeconds = 300
Session.SchemaVersion = 5

local function copy(value)
	local result = {}
	if type(value) == "table" then
		for k, v in pairs(value) do result[k] = v end
	end
	return result
end

local function supported(value)
	if value == nil then return true end
	if type(value) ~= "table" then return false end
	return value.version == nil or (type(value.version) == "number"
		and value.version >= 0 and value.version <= Session.SchemaVersion)
end

function Session.Owns(record, token, timestamp)
	if type(record) ~= "table" then return false end
	local lock = record._riftSession
	return type(lock) == "table" and lock.token == token
		and type(lock.expires) == "number" and lock.expires > timestamp
end

function Session.Acquire(record, token, timestamp)
	if not supported(record) then return nil end
	local lock = record and record._riftSession
	if lock ~= nil then
		-- Malformed ownership is unsafe to replace automatically.
		if type(lock) ~= "table" or type(lock.token) ~= "string"
			or type(lock.expires) ~= "number" or lock.expires ~= lock.expires then return nil end
		if lock.token ~= token and lock.expires > timestamp then return nil end
	end
	local nextRecord = copy(record)
	nextRecord._riftSession = {token = token, expires = timestamp + Session.LeaseSeconds}
	return nextRecord
end

local function merge(old, new)
	local result = copy(old)
	for k, v in pairs(new) do result[k] = v end
	return result
end

function Session.Write(record, token, timestamp, snapshot, knownItems, release)
	if not supported(record) or not Session.Owns(record, token, timestamp) then return nil end
	local nextRecord = copy(record)
	if snapshot then
		nextRecord = merge(record, snapshot)
		-- Preserve fields/IDs unknown to this build. Known item deletions must
		-- still persist, so replace only the inventory entries we understand.
		local inventory = copy(record.inventory)
		for id in pairs(knownItems) do inventory[id] = nil end
		nextRecord.inventory = merge(inventory, snapshot.inventory)
		nextRecord.masteryXP = merge(record.masteryXP, snapshot.masteryXP)
		local oldQuests = copy(record.quests)
		nextRecord.quests = merge(oldQuests, snapshot.quests)
		nextRecord.quests.completed = merge(oldQuests.completed, snapshot.quests.completed)
		nextRecord.quests.permits = merge(oldQuests.permits, snapshot.quests.permits)
		local oldSpecs = copy(record.specs)
		nextRecord.specs = merge(oldSpecs, snapshot.specs)
		nextRecord.specs.unlocked = merge(oldSpecs.unlocked, snapshot.specs.unlocked)
	end
	if release then
		nextRecord._riftSession = nil
	else
		nextRecord._riftSession = {token = token, expires = timestamp + Session.LeaseSeconds}
	end
	return nextRecord
end

-- Abandon an acquisition that finished after the join watchdog expired.
-- This intentionally changes ONLY the lock, never the saved profile.
function Session.Release(record, token)
	if type(record) ~= "table" then return nil end
	local lock = record._riftSession
	if type(lock) ~= "table" or lock.token ~= token then return nil end
	local nextRecord = copy(record)
	nextRecord._riftSession = nil
	return nextRecord
end

return Session
