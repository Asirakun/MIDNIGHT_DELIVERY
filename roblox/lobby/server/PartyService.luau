local PartyService = {}
PartyService.__index = PartyService

local privacyModes = { Public = true, Friends = true, Invite = true }
local locked = { DEPARTING = true, TELEPORTING = true, RESETTING = true }

function PartyService.new(config, clock, guid)
	return setmetatable({
		cfg = config, clock = clock, guid = guid, bays = {}, members = {}, leases = {}, invited = {},
	}, PartyService)
end

function PartyService:GetBay(bay)
	return self.bays[bay]
end

function PartyService:GetFor(userId)
	return self.bays[self.members[userId]]
end

function PartyService:Lease(bay)
	local lease = self.leases[bay]
	if lease and lease.endsAt <= self.clock() then
		self.leases[bay] = nil
		return nil
	end
	return lease
end

function PartyService:Grant(userId, bay)
	if type(bay) ~= "number" or bay % 1 ~= 0 or bay < 1 or bay > self.cfg.BayCount then
		return false, "INVALID_BAY"
	end
	if self:GetFor(userId) or self.bays[bay] then
		return false, "BAY_OCCUPIED"
	end
	local lease = self:Lease(bay)
	if lease then
		return lease.userId == userId, if lease.userId == userId then lease else "BAY_CONFIGURING"
	end
	self:ReleaseLease(userId)
	lease = { userId = userId, endsAt = self.clock() + self.cfg.ConfigurationTimeout }
	self.leases[bay] = lease
	return true, lease
end

function PartyService:ReleaseLease(userId)
	for bay, lease in self.leases do
		if lease.userId == userId then
			self.leases[bay] = nil
			return bay
		end
	end
end

function PartyService:Settings(data, memberCount)
	if type(data) ~= "table" or type(data.capacity) ~= "number" or data.capacity % 1 ~= 0
		or data.capacity < memberCount or data.capacity > self.cfg.MaxPartyPlayers
		or type(data.privacy) ~= "string" or not privacyModes[data.privacy]
		or data.difficulty ~= "Normal" or type(data.waitForFull) ~= "boolean" then
		return nil
	end
	for _, chapter in self.cfg.Chapters do
		if chapter.available and chapter.id == data.chapter then
			return { chapter = chapter.id, capacity = data.capacity, privacy = data.privacy,
				difficulty = data.difficulty, waitForFull = data.waitForFull }
		end
	end
end

function PartyService:Touch(party, resetReady)
	party.version += 1
	party.lastActivityAt = self.clock()
	party.error = nil
	if resetReady then
		table.clear(party.ready)
		party.countdown = nil
	end
end

function PartyService:Create(userId, bay, settings)
	local lease = self:Lease(bay)
	if not lease or lease.userId ~= userId or self.bays[bay] or self:GetFor(userId) then
		return false, "CONFIG_EXPIRED"
	end
	local validated = self:Settings(settings, 1)
	if not validated then
		return false, "INVALID_SETTINGS"
	end
	local now = self.clock()
	local party = {
		id = self.guid(), bay = bay, leader = userId, members = { userId }, ready = {},
		settings = validated, state = nil, createdAt = now, lastActivityAt = now, version = 1,
	}
	self.bays[bay], self.members[userId], self.leases[bay] = party, bay, nil
	return true, party
end

function PartyService:Invitation(userId, party)
	local record = self.invited[userId]
	if record and record.endsAt > self.clock() and record.status == "Pending"
		and (not party or (record.partyId == party.id and record.inviter == party.leader)) then
		return record
	end
end

function PartyService:Invite(inviter, userId)
	local party = self:GetFor(inviter)
	if not party or party.leader ~= inviter or party.countdown or locked[party.state] then
		return false, "LEADER_ONLY"
	end
	if self:GetFor(userId) or #party.members >= party.settings.capacity or self:Invitation(userId) then
		return false, "INVITE_UNAVAILABLE"
	end
	local record = { partyId = party.id, bay = party.bay, inviter = inviter, invitee = userId,
		endsAt = self.clock() + self.cfg.InviteExpiration, status = "Pending" }
	self.invited[userId] = record
	return true, record
end

function PartyService:CloseInvite(userId, inviter, status)
	local record = self:Invitation(userId)
	if record and (not inviter or record.inviter == inviter) then
		self.invited[userId] = nil
		record.status = status
		return true
	end
	return false, "INVITE_UNAVAILABLE"
end

function PartyService:CanJoin(userId, party, friendshipVerified)
	if not party then return false, "BAY_CHANGED" end
	if self:GetFor(userId) then return false, "ALREADY_MEMBER" end
	if party.countdown or locked[party.state] then return false, "SHIFT_DEPARTING" end
	if #party.members >= party.settings.capacity then return false, "BAY_FULL" end
	if party.settings.privacy == "Friends" and not friendshipVerified then return false, "FRIENDS_ONLY" end
	if party.settings.privacy == "Invite" and not self:Invitation(userId, party) then return false, "INVITATION_REQUIRED" end
	return true
end

function PartyService:Join(userId, bay, party, version, verified)
	if self.bays[bay] ~= party or not party or party.version ~= version then
		return false, "BAY_CHANGED"
	end
	local ok, reason = self:CanJoin(userId, party, verified)
	if not ok then return false, reason end
	table.insert(party.members, userId)
	self.members[userId] = bay
	self:CloseInvite(userId, nil, "Accepted")
	self:ReleaseLease(userId)
	self:Touch(party, true)
	return true, party
end

function PartyService:Disband(party)
	for _, userId in party.members do self.members[userId] = nil end
	for userId, invite in self.invited do
		if invite.partyId == party.id then self.invited[userId] = nil end
	end
	self.bays[party.bay] = nil
end

function PartyService:Leave(userId)
	self:ReleaseLease(userId)
	local party = self:GetFor(userId)
	if not party then return false, "NO_PARTY" end
	if #party.members == 1 or (party.leader == userId and party.settings.privacy == "Friends") then
		self:Disband(party)
		return true, party
	end
	table.remove(party.members, table.find(party.members, userId))
	self.members[userId] = nil
	if party.leader == userId then
		party.leader = party.members[1]
		for id, invite in self.invited do
			if invite.partyId == party.id then self.invited[id] = nil end
		end
	end
	self:Touch(party, true)
	return true, party
end

function PartyService:Update(userId, settings, friendsVerified)
	local party = self:GetFor(userId)
	if not party or party.leader ~= userId then return false, "LEADER_ONLY" end
	if locked[party.state] then return false, "SHIFT_DEPARTING" end
	local validated = self:Settings(settings, #party.members)
	if not validated then return false, "INVALID_SETTINGS" end
	if validated.privacy == "Friends" and #party.members > 1 and not friendsVerified then
		return false, "FRIENDS_ONLY"
	end
	party.settings = validated
	self:Touch(party, true)
	return true, party
end

function PartyService:Transfer(userId, target, friendsVerified)
	local party = self:GetFor(userId)
	if not party or party.leader ~= userId then return false, "LEADER_ONLY" end
	if locked[party.state] or party == nil then return false, "SHIFT_DEPARTING" end
	if target == userId or not table.find(party.members, target) then return false, "NO_PARTY" end
	if party.settings.privacy == "Friends" and not friendsVerified then return false, "FRIENDS_ONLY" end
	for id, invite in self.invited do
		if invite.partyId == party.id then self.invited[id] = nil end
	end
	party.leader = target
	self:Touch(party, true)
	return true, party
end

function PartyService:SetReady(userId, ready)
	local party = self:GetFor(userId)
	if not party or type(ready) ~= "boolean" then return false, "INVALID_READY" end
	if locked[party.state] then return false, "SHIFT_DEPARTING" end
	if not ready then party.countdown = nil end
	party.ready[userId] = ready or nil
	self:Touch(party, false)
	return true, party
end

function PartyService:Status(party)
	if party.state then return party.state end
	if party.countdown then return "COUNTDOWN" end
	for _, userId in party.members do
		if not party.ready[userId] then return "RECRUITING" end
	end
	return "READY"
end

function PartyService:Start(userId, permitPartial)
	local party = self:GetFor(userId)
	if not party or party.leader ~= userId then return false, "LEADER_ONLY" end
	if self:Status(party) ~= "READY" then return false, "NOT_READY" end
	if #party.members < party.settings.capacity then
		if party.settings.waitForFull then return false, "WAITING_FOR_CREW" end
		if permitPartial ~= true then return false, "CONFIRM_PARTIAL" end
	end
	party.countdown = self.clock() + self.cfg.CountdownDuration
	self:Touch(party, false)
	return true, party
end

function PartyService:Cancel(party)
	if not party.countdown or locked[party.state] then return false, "NOT_COUNTING" end
	party.countdown = nil
	self:Touch(party, false)
	return true, party
end

function PartyService:BeginDeparture(party)
	if not party.countdown or self.clock() < party.countdown or self:GetBay(party.bay) ~= party then
		return false
	end
	party.countdown = nil
	party.state = "DEPARTING"
	self:Touch(party, false)
	return true
end

function PartyService:Reset(party, reason)
	party.countdown = nil
	party.state = nil
	self:Touch(party, true)
	party.error = reason
end

function PartyService:IsLocked(party)
	return locked[party.state] == true
end

return PartyService
