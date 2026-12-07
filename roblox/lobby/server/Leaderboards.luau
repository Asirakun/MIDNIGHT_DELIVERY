local DataStoreService = game:GetService("DataStoreService")
local UserService = game:GetService("UserService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Leaderboards = {}
Leaderboards.__index = Leaderboards

function Leaderboards.new(categories, interval, limit, adapter)
	local localMode = RunService:IsStudio()
	local fetch = if adapter then adapter.fetch elseif localMode then function() return true, {} end else function(category, size)
		local store = DataStoreService:GetOrderedDataStore(category.store)
		local ok, pages = pcall(store.GetSortedAsync, store, false, size, 1)
		return ok, if ok then pages:GetCurrentPage() else nil
	end
	return setmetatable({ categories = categories, fetch = fetch, clock = adapter and adapter.clock or os.time,
		interval = interval, limit = limit, cache = {}, studio = localMode,
		names = adapter and adapter.names, users = {} }, Leaderboards)
end

function Leaderboards.Project(categories, userId, profile)
	if RunService:IsStudio() or userId <= 0 then return true end
	local success = true
	for _, category in categories do
		local score = profile[category.field]
		if type(score) == "number" and score == score and score >= 0 and score % 1 == 0 then
			local store = DataStoreService:GetOrderedDataStore(category.store)
			local ok = pcall(store.UpdateAsync, store, tostring(userId), function(current)
				return math.max(tonumber(current) or 0, score)
			end)
			success = success and ok
		end
	end
	return success
end

function Leaderboards:Refresh()
	if self.refreshing then return false end
	self.refreshing = true
	local now = self.clock()
	local names, unique = {}, {}
	for _, category in self.categories do
		local current = self.cache[category.id]
		if not current or now - current.checkedAt >= self.interval then
			local ok, records = self.fetch(category, self.limit)
			if ok then
				local rows = {}
				for _, record in records do
					local userId, score = tonumber(record.key), record.value
					if userId and userId > 0 and userId % 1 == 0 and type(score) == "number" and score > 0 and score % 1 == 0 then
						table.insert(rows, { id = userId, score = score })
						if not self.users[userId] and not unique[userId] then
							unique[userId] = true
							table.insert(names, userId)
						end
					end
				end
				table.sort(rows, function(a, b)
					return if a.score == b.score then a.id < b.id else a.score > b.score
				end)
				while #rows > self.limit do table.remove(rows) end
				self.cache[category.id] = { rows = rows, at = now, checkedAt = now, status = "Available" }
			elseif current then
				current.status = if current.at then "Stale" else "Unavailable"
				current.checkedAt = now
			else
				self.cache[category.id] = { rows = {}, status = "Unavailable", checkedAt = now }
			end
		end
	end
	if #names > 0 then
		local ok, records
		if self.names then
			ok, records = pcall(self.names, names)
		else
			ok, records = pcall(UserService.GetUserInfosByUserIdsAsync, UserService, names)
		end
		if ok then
			for _, record in records do self.users[record.Id] = record end
		end
	end
	self.refreshing = false
	return true
end

function Leaderboards:Snapshot()
	local results = {}
	for _, category in self.categories do
		local current = self.cache[category.id]
		local rows = {}
		for rank, row in current and current.rows or {} do
			local name = self.users[row.id]
			rows[rank] = { rank = rank, id = row.id, score = row.score,
				name = name and name.DisplayName or ("Employee #" .. row.id), user = name and name.Username or nil }
		end
		results[category.id] = { rows = rows, status = current and current.status or "Loading", at = current and current.at }
	end
	return results
end

return Leaderboards
