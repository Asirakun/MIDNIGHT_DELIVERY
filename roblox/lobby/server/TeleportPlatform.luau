local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local TeleportService = game:GetService("TeleportService")
local MemoryStoreService = game:GetService("MemoryStoreService")

local Platform = {}

function Platform.Create(config)
	local map = if RunService:IsStudio() then nil else MemoryStoreService:GetHashMap("NOX_ChapterSessions_v1")
	local random = Random.new()
	return {
		available = map ~= nil and game.GameId == config.UniverseId and game.PlaceId == config.LobbyPlaceId,
		now = os.time,
		guid = function() return HttpService:GenerateGUID(false) end,
		seed = function() return random:NextInteger(1, 2147483646) end,
		delay = function(seconds, callback) task.delay(seconds, callback) end,
		store = function(session)
			local result = pcall(map.SetAsync, map, session.id, session, config.SessionLifetime)
			return result
		end,
		teleport = function(session, players)
			local options = Instance.new("TeleportOptions")
			options.ReservedServerId = session.reserved
			options:SetTeleportData({ noxSession = session.id })
			local ok = pcall(TeleportService.TeleportAsync, TeleportService, session.place, players, options)
			return ok
		end,
	}
end

return Platform
