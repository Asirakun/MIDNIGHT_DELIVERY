local Contract = {}

function Contract.Validate(config, join, session, userId, privateId, job, now)
	local data = join.TeleportData
	if join.SourcePlaceId ~= config.LobbyPlaceId or join.SourceGameId ~= config.UniverseId
		or type(data) ~= "table" or type(data.noxSession) ~= "string" or #data.noxSession ~= 36
		or type(session) ~= "table" then return false end
	return session.id == data.noxSession and session.chapter == "the-loop" and session.place == config.Chapter01PlaceId
		and session.universe == config.UniverseId and session.sourcePlace == config.LobbyPlaceId
		and session.reserved == privateId and type(session.expiresAt) == "number" and session.expiresAt > now
		and type(session.memberIds) == "table" and table.find(session.memberIds, userId) ~= nil
		and (not session.job or session.job == job)
end

return Contract
