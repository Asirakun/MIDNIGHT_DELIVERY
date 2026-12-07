local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local Staff = require(script.Parent.StaffConfig)
local VisualProfiles = require(script.Parent.VisualProfiles)

local Profiles = {}
Profiles.__index = Profiles
local leaseDuration = 120
local counters = { "Credits", "TotalEXP", "TotalDeliveries", "CompletedShifts", "PerfectShifts",
	"FailedShifts", "RulesViolated", "Playtime" }
local maps = { "UniqueAnomalies", "EvidenceInventory", "OwnedCosmetics", "EquippedCosmetics",
	"CompletedChapters", "UnlockedAchievements", "ProcessedRewardTransactions" }

function Profiles.Normalize(raw)
	local value = if type(raw) == "table" then raw else {}
	for _, key in counters do
		local item = value[key]
		value[key] = if type(item) ~= "number" or item ~= item then 0 else math.max(0, math.floor(item))
	end
	for _, key in maps do
		if type(value[key]) ~= "table" then value[key] = {} end
	end
	if type(value.Settings) ~= "table" then value.Settings = {} end
	for key, fallback in Staff.Settings do
		local setting = value.Settings[key]
		if type(setting) ~= type(fallback) or (type(setting) == "number" and setting ~= setting) then
			value.Settings[key] = fallback
		elseif type(setting) == "number" then
			value.Settings[key] = math.clamp(setting, 0, 1)
		end
	end
	value.Settings.graphics = VisualProfiles.QualityName(value.Settings.graphics) or Staff.Settings.graphics
	value.SchemaVersion = 1
	value.Level = Staff.Level(value.TotalEXP)
	value.Rank = Staff.Rank(value.TotalEXP)
	return value
end

function Profiles.new(useStudio)
	local isStudio = if useStudio == nil then RunService:IsStudio() else useStudio
	return setmetatable({
		store = if isStudio then nil else DataStoreService:GetDataStore("NOX_EmployeeProfiles_v1"),
		entries = {}, development = {}, studio = isStudio,
		owner = if isStudio then "studio" else game.JobId .. ":" .. HttpService:GenerateGUID(false),
	}, Profiles)
end

function Profiles:Update(userId, transform)
	local key = tostring(userId)
	if self.studio then
		local updated = transform(self.development[key])
		if updated then self.development[key] = updated end
		return true, updated
	end
	local now = os.clock()
	for attempt = 1, 3 do
		local ok, updated = pcall(self.store.UpdateAsync, self.store, key, transform)
		if ok then return ok, updated end
		if attempt < 3 and os.clock() - now < 12 then task.wait(attempt * .35) end
	end
	return false
end

function Profiles:Load(userId)
	if self.entries[userId] then return self.entries[userId].data end
	local now = os.time()
	local ok, result = self:Update(userId, function(raw)
		if type(raw) == "table" and type(raw.Lock) == "table"
			and raw.Lock.owner ~= self.owner and (tonumber(raw.Lock.expires) or 0) > now then
			return nil
		end
		local data = Profiles.Normalize(raw)
		data.Lock = { owner = self.owner, expires = now + leaseDuration }
		return data
	end)
	if not ok or not result then return nil end
	self.entries[userId] = { data = result, started = os.time(), loading = false }
	return result
end

function Profiles:Get(userId)
	local entry = self.entries[userId]
	return entry and entry.data
end

function Profiles:VisualSettings(userId)
	local document = self:Get(userId)
	if not document then
		if self.studio then
			document = self.development[tostring(userId)]
		else
			local ok, raw = pcall(self.store.GetAsync, self.store, tostring(userId))
			if ok then document = raw end
		end
	end
	local raw = if type(document) == "table" then document.Settings else nil
	return Profiles.Normalize({ Settings = if type(raw) == "table" then table.clone(raw) else {} }).Settings
end

-- Mutations are transactions on the latest persistent document. A failed read cannot become a blank profile.
function Profiles:Change(userId, transform)
	local entry = self.entries[userId]
	if not entry or entry.busy or entry.releasing then return false, "DATA_UNAVAILABLE" end
	entry.busy = true
	local reason
	local ok, saved = self:Update(userId, function(raw)
		if type(raw) ~= "table" or type(raw.Lock) ~= "table" or raw.Lock.owner ~= self.owner then return nil end
		local value = Profiles.Normalize(raw)
		local allowed
		allowed, reason = transform(value)
		if allowed == false then return nil end
		value.Lock.expires = os.time() + leaseDuration
		return value
	end)
	entry.busy = false
	if ok and saved then
		entry.data = saved
		return true
	end
	return false, reason or "DATA_UNAVAILABLE"
end

function Profiles:Renew(userId, release)
	local entry = self.entries[userId]
	if not entry then return false end
	if release and entry.busy then
		entry.releasing = true
		local deadline = os.clock() + 8
		while entry.busy and os.clock() < deadline do task.wait(.08) end
	end
	if entry.busy then return false end
	entry.busy = true
	local now = os.time()
	local elapsed = math.max(0, now - entry.started)
	local ok, record = self:Update(userId, function(raw)
		if type(raw) ~= "table" or type(raw.Lock) ~= "table" or raw.Lock.owner ~= self.owner then return nil end
		local value = Profiles.Normalize(raw)
		value.Playtime += elapsed
		value.Lock = if release then nil else { owner = self.owner, expires = now + leaseDuration }
		return value
	end)
	entry.busy = false
	if ok and record then
		entry.started, entry.data = now, record
		if release then self.entries[userId] = nil end
		return true
	end
	if release then self.entries[userId] = nil end
	return false
end

function Profiles:Snapshot(userId)
	local entry = self.entries[userId]
	if not entry then return nil end
	local data = table.clone(entry.data)
	data.Lock, data.ProcessedRewardTransactions = nil, nil
	data.Playtime += math.max(0, os.time() - entry.started)
	return data
end

function Profiles:RecordShift(userId, transaction, result)
	assert(type(transaction) == "string" and #transaction > 0 and #transaction < 100)
	local ok, data = self:Update(userId, function(raw)
		local value = Profiles.Normalize(raw)
		if value.ProcessedRewardTransactions[transaction] then return value end
		value.ProcessedRewardTransactions[transaction] = true
		value.TotalDeliveries += if result.delivered then 1 else 0
		value.RulesViolated += if result.violation then 1 else 0
		if result.completed then
			value.CompletedShifts += 1
			value.CompletedChapters["the-loop"] = true
			value.UnlockedAchievements["first-shift"] = true
			value.TotalEXP += 150
			value.Credits += 75
			if not result.violation then value.PerfectShifts += 1 end
		else
			value.FailedShifts += 1
		end
		if result.delivered then
			value.EvidenceInventory["404-manifest"] = true
		end
		value.LastResult = { transaction = transaction, completed = result.completed, delivered = result.delivered, at = os.time() }
		return Profiles.Normalize(value)
	end)
	return ok and data ~= nil, data
end

return Profiles
