local Teleport = {}
Teleport.__index = Teleport

function Teleport.new(config, adapter)
	return setmetatable({ config = config, adapter = adapter, active = {}, players = {} }, Teleport)
end

function Teleport:Available()
	local place = self.config.Chapter01PlaceId
	return type(place) == "number" and place > 0 and place ~= self.config.LobbyPlaceId and self.adapter.available
end

function Teleport:Begin(party, players, status)
	if not self:Available() or self.active[party.id] or #players == 0 then
		return false, "DESTINATION_UNAVAILABLE"
	end
	for _, player in players do
		if self.players[player.UserId] then return false, "SHIFT_DEPARTING" end
	end
	local session = {
		id = self.adapter.guid(), reserved = self.adapter.guid(), partyId = party.id,
		sourcePlace = self.config.LobbyPlaceId, universe = self.config.UniverseId,
		place = self.config.Chapter01PlaceId, chapter = party.settings.chapter, difficulty = party.settings.difficulty,
		memberIds = {}, seed = self.adapter.seed(), createdAt = self.adapter.now(),
	}
	session.expiresAt = session.createdAt + self.config.SessionLifetime
	local state = { session = session, pending = {}, attempts = {}, status = status }
	for _, player in players do
		table.insert(session.memberIds, player.UserId)
		state.pending[player.UserId] = player
		self.players[player.UserId] = state
	end
	self.active[party.id] = state
	if not self.adapter.store(session) then
		self:Close(state, "DATA_UNAVAILABLE")
		return false, "DATA_UNAVAILABLE"
	end
	self:Send(state, players)
	return true, state
end

function Teleport:Close(state, reason)
	local key = state.session.partyId
	if self.active[key] ~= state then return end
	self.active[key] = nil
	for _, id in state.session.memberIds do
		if self.players[id] == state then self.players[id] = nil end
	end
	state.status(reason, state.pending)
end

function Teleport:Send(state, players)
	if self.active[state.session.partyId] ~= state then return end
	for _, player in players do
		state.attempts[player.UserId] = (state.attempts[player.UserId] or 0) + 1
	end
	if not self.adapter.teleport(state.session, players) then
		for _, player in players do self:Failed(player, state.session.id) end
	end
end

function Teleport:Failed(player, sessionId)
	local id = player.UserId
	local state = self.players[id]
	if not state or state.session.id ~= sessionId or not state.pending[id] then return end
	if (state.attempts[id] or 0) >= 3 then
		state.pending[id] = nil
		self.players[id] = nil
		state.failed = true
		state.status("TELEPORT_PLAYER_FAILED", { [id] = player })
		if not next(state.pending) then self:Close(state, "TELEPORT_FAILED") end
		return
	end
	local attempt = state.attempts[id]
	self.adapter.delay(attempt, function()
		if self.players[id] == state and state.pending[id] and state.attempts[id] == attempt then
			self:Send(state, { player })
		end
	end)
end

function Teleport:Departed(player)
	local id = player.UserId
	local state = self.players[id]
	if not state then return end
	self.players[id] = nil
	state.pending[id] = nil
	if not next(state.pending) then self:Close(state, if state.failed then "TELEPORT_FAILED" else "TRANSITION_ENDED") end
end

function Teleport:Expire(state)
	if self.active[state.session.partyId] == state then self:Close(state, "TELEPORT_TIMEOUT") end
end

return Teleport
