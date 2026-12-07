local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local HttpService = game:GetService("HttpService")
local TeleportService = game:GetService("TeleportService")

local shared = ReplicatedStorage:WaitForChild("NOXShared")
local Config = require(shared.PlaceConfig)
local Staff = require(shared.StaffConfig)
local Profiles = require(shared.Profiles)
local Art = require(shared.ArtMaterials)
local PartyService = require(script.Parent.PartyService)
local Registry = require(script.Parent.BayRegistry)
local StaffService = require(script.Parent.StaffService)
local Teleport = require(script.Parent.TeleportCoordinator)
local Platform = require(script.Parent.TeleportPlatform)
local Departure = require(script.Parent.Departure)
local VanCabins = require(script.Parent.VanCabins)
local BayLighting = require(script.Parent.BayLighting)
local Leaderboards = require(script.Parent.Leaderboards)
local Hall = require(script.Parent.CourierHall)

local Lobby = {}

local function markerPrompt(part, label, action)
	local prompt = part:FindFirstChild("StaffServicePrompt") or Instance.new("ProximityPrompt")
	prompt.Name, prompt.ObjectText, prompt.ActionText = "StaffServicePrompt", label, action
	prompt.RequiresLineOfSight = false
	prompt.MaxActivationDistance = Config.BayInteractionDistance
	prompt.Parent = part
	return prompt
end

local function rootFor(player)
	local character = player.Character
	local human = character and character:FindFirstChildOfClass("Humanoid")
	if human and human.Health > 0 then
		return character:FindFirstChild("HumanoidRootPart")
	end
end

local function friends(player, otherId)
	local ok, value = pcall(player.IsFriendsWithAsync, player, otherId)
	return if ok then value == true else nil
end

local function crewFriends(party, leader)
	local leaderPlayer = Players:GetPlayerByUserId(leader)
	if not leaderPlayer then return false end
	for _, id in party.members do
		if id ~= leader and friends(leaderPlayer, id) ~= true then return false end
	end
	return true
end

function Lobby.Start(world)
	BayLighting.ApplyWorld(world)
	Art.Lobby(world)
	local function now() return workspace:GetServerTimeNow() end
	local service = PartyService.new(Config, now, function() return HttpService:GenerateGUID(false) end)
	local profiles = Profiles.new()
	local staff = StaffService.new(profiles, Staff)
	local boards = Leaderboards.new(Staff.Categories, Config.LeaderboardRefreshInterval, Config.DetailedLeaderboardSize)
	local teleport = Teleport.new(Config, Platform.Create(Config))
	local bays = Registry.Build(world, Config.BayCount)
	local cabins = VanCabins.new()
	local hall = Hall.Build(world, Staff, Config.PhysicalLeaderboardSize)
	hall:Update(boards:Snapshot())
	local tracker = {}
	local terminals = {}
	local order = {}

	for _, key in { "music", "effects", "radio", "ui" } do
		if not SoundService:FindFirstChild("NOX_" .. key) then
			local group = Instance.new("SoundGroup")
			group.Name, group.Parent = "NOX_" .. key, SoundService
		end
	end

	local remotes = Instance.new("Folder")
	remotes.Name = "NOXLobbyRemotes"
	local request = Instance.new("RemoteEvent")
	request.Name, request.Parent = "Request", remotes
	local event = Instance.new("RemoteEvent")
	event.Name, event.Parent = "State", remotes

	local function bayState(index)
		local party = service:GetBay(index)
		local lease = service:Lease(index)
		return (if party then service:Status(party) elseif lease then "CONFIGURING" else "EMPTY"), party, lease
	end

	local function summarize(party)
		local leader = Players:GetPlayerByUserId(party.leader)
		return { id = party.id, bay = party.bay, leader = party.leader,
			leaderName = if leader then leader.DisplayName else "", count = #party.members,
			settings = party.settings, status = service:Status(party), countdown = party.countdown, error = party.error }
	end

	local function send(player, kind, payload)
		if player.Parent ~= Players then return end
		local record = tracker[player]
		if not record then return end
		local current = service:GetFor(player.UserId)
		local list = {}
		for index in bays do
			local status, party, lease = bayState(index)
			list[index] = if party then summarize(party) else {
				bay = index, count = 0, status = status, lease = lease and lease.endsAt,
			}
		end
		local own
		if current then
			own = summarize(current)
			own.members = {}
			for i, id in current.members do
				local member = Players:GetPlayerByUserId(id)
				local profile = profiles:Get(id)
				own.members[i] = { id = id, ready = current.ready[id] == true,
					name = if member then member.DisplayName else "Courier",
					user = if member then member.Name else "",
					connected = member ~= nil, rank = profile and profile.Rank }
			end
		end
		local invite = service:Invitation(player.UserId)
		local inviteParty = invite and service:GetBay(invite.bay)
		local inviteCard
		if invite and inviteParty and invite.partyId == inviteParty.id and invite.inviter == inviteParty.leader then
			inviteCard = summarize(inviteParty)
			inviteCard.endsAt = invite.endsAt
		end
		local roster = {}
		if current and current.leader == player.UserId then
			for _, other in Players:GetPlayers() do
				if other ~= player and not service:GetFor(other.UserId) then
					table.insert(roster, { id = other.UserId, name = other.DisplayName })
				end
			end
		end
		event:FireClient(player, {
			bays = list, own = own, invitation = inviteCard, nearby = record.entry,
			cabin = if current and cabins.riders[player] then bays[current.bay].crewCamera else nil,
			profile = profiles:Snapshot(player.UserId), profileState = record.dataState, roster = roster,
			grace = record.grace, training = staff.training[player] or 0, destination = teleport:Available(),
		}, kind, payload)
	end

	local function updateScreens()
		for index, bay in bays do
			local state, party, lease = bayState(index)
			local second = party and party.countdown and math.ceil(party.countdown - now())
			local key = tostring(party and party.version) .. "/" .. state .. "/" .. tostring(second) .. "/" .. tostring(party and party.error)
			if order[index] ~= key then
				order[index] = key
				Registry.Sync(bay, party, lease, state, now(), Config.MaxPartyPlayers)
			end
		end
	end

	local function broadcast()
		updateScreens()
		for player in tracker do
			if cabins.riders[player] and not service:GetFor(player.UserId) then cabins:Release(player, true) end
			send(player)
		end
	end

	local function notice(player, code)
		send(player, "Notice", code)
	end

	local function viewBay(player, index)
		local party = service:GetFor(player.UserId)
		if party then
			send(player, "Open", { page = "Party" })
			return
		end
		local bay = bays[index]
		local root = rootFor(player)
		if not bay or not root or not Registry.Inside(bay, root.Position) then return end
		local existing = service:GetBay(index)
		if existing then
			local permitted, why = service:CanJoin(player.UserId, existing, false)
			send(player, "Open", { page = "Join", bay = index, eligibility = if permitted then nil else why })
			if why == "FRIENDS_ONLY" then
				task.spawn(function()
					local ok = friends(player, existing.leader)
					local nextRoot = rootFor(player)
					if nextRoot and Registry.Inside(bay, nextRoot.Position) and service:GetBay(index) == existing then
						local allowed, reason = service:CanJoin(player.UserId, existing, ok == true)
						send(player, "Eligibility", { bay = index, allowed = allowed, reason = if ok == nil then "FRIEND_CHECK" else reason })
					end
				end)
			end
			return
		end
		local allowed, lease = service:Grant(player.UserId, index)
		if not allowed then notice(player, lease); return end
		send(player, "Open", { page = "Configure", bay = index, endsAt = lease.endsAt })
		updateScreens()
	end

	local function proximity(player, part)
		local root = rootFor(player)
		return root and part and (root.Position - part.Position).Magnitude <= Config.BayInteractionDistance + 1.5
	end

	local function enterable(player, index)
		local bay = bays[index]
		local root = rootFor(player)
		return bay and root and Registry.Inside(bay, root.Position)
	end

	local function stageParty(player, result, partyOrReason)
		if not result then return false, partyOrReason end
		local party = partyOrReason
		if not cabins:Stage(player, bays[party.bay]) then
			service:Leave(player.UserId)
			broadcast()
			return false, "BOARDING_FAILED"
		end
		send(player, "Staged")
		return true, party
	end

	local function join(player, index)
		if not enterable(player, index) then return false, "GO_TO_BAY" end
		local party = service:GetBay(index)
		if not party then return false, "BAY_CHANGED" end
		local version = party.version
		local verified = false
		if party.settings.privacy == "Friends" then
			verified = friends(player, party.leader)
			if verified == nil then return false, "FRIEND_CHECK" end
			if player.Parent ~= Players or not enterable(player, index) then return false, "GO_TO_BAY" end
		end
		return service:Join(player.UserId, index, party, version, verified)
	end

	local function crewInBay(party)
		local crew = {}
		for _, id in party.members do
			local player = Players:GetPlayerByUserId(id)
			local root = player and rootFor(player)
			if not root or not cabins:Assigned(player, bays[party.bay]) or not profiles:Get(id) then
				return nil
			end
			table.insert(crew, player)
		end
		return crew
	end

	local function prepareDeparture(party, crew)
		local bay = bays[party.bay]
		local cohort = table.clone(party.members)
		local function show(kind, payload)
			for _, player in crew do send(player, kind, payload) end
		end
		local function valid()
			if service:GetBay(party.bay) ~= party or #party.members ~= #cohort then return false end
			for i, id in cohort do
				if party.members[i] ~= id or not cabins:Occupied(crew[i], bay) then return false end
			end
			return true
		end
		local function reset(reason, restore)
			if restore then restore() end
			if service:GetBay(party.bay) == party then
				service:Reset(party, reason)
				for _, player in crew do cabins:Restage(player, bay) end
			end
			show("Restored", reason)
			broadcast()
		end
		for _, player in crew do
			if not cabins:Embark(player, bay) then reset("BOARDING_FAILED"); return end
		end
		task.wait(.28)
		local ran, played, restore = pcall(Departure.Play, bay, show, valid)
		if not ran or not played then reset("BOARDING_FAILED"); return end
		for _, player in crew do
			if not profiles:Renew(player.UserId, false) then reset("DATA_UNAVAILABLE", restore); return end
		end
		if not valid() then reset("COUNTDOWN_CANCELLED", restore); return end
		party.state = "TELEPORTING"
		service:Touch(party, false)
		broadcast()
		local ok, state = teleport:Begin(party, crew, function(reason, pending)
			if reason == "TELEPORT_PLAYER_FAILED" then
				for _, player in pending do notice(player, "TELEPORT_FAILED") end
			elseif reason == "TRANSITION_ENDED" then
				service:Disband(party)
				restore()
				broadcast()
			else
				reset(reason, restore)
				for _, player in crew do
					if player.Parent ~= Players then service:Leave(player.UserId) end
				end
				broadcast()
			end
		end)
		if ok then
			task.delay(30, function() teleport:Expire(state) end)
		elseif party.state == "TELEPORTING" then
			reset(state, restore)
		end
	end

	local function handle(player, action, arg, extra)
		local id = player.UserId
		local current = service:GetFor(id)
		if action == "View" then send(player); return end
		if action == "ConfigureBay" then
			if typeof(arg) == "number" and enterable(player, arg) then viewBay(player, arg) end
			return
		end
		if action == "CancelConfiguration" then
			service:ReleaseLease(id)
			broadcast()
			return
		end
		if action == "Records" then send(player, "Records", boards:Snapshot()); return end
		if action == "Create" then
			if type(arg) ~= "number" or not enterable(player, arg) then return false, "GO_TO_BAY" end
			if not profiles:Get(id) then return false, "DATA_UNAVAILABLE" end
			return stageParty(player, service:Create(id, arg, extra))
		end
		if action == "Join" or (action == "Respond" and arg == true) then
			if not profiles:Get(id) then return false, "DATA_UNAVAILABLE" end
			local invitation = if action == "Respond" then service:Invitation(id) else nil
			local index = if action == "Respond" then invitation and invitation.bay else arg
			if type(index) ~= "number" then return false, "INVITE_UNAVAILABLE" end
			local result, reason = join(player, index)
			if not result and reason == "GO_TO_BAY" then
				return false, "GO_TO_BAY_" .. index
			end
			return stageParty(player, result, reason)
		end
		if action == "Respond" and arg == false then return service:CloseInvite(id, nil, "Declined") end
		if action == "Invite" then
			local target = type(arg) == "number" and arg % 1 == 0 and Players:GetPlayerByUserId(arg)
			if not target or target == player then return false, "INVITE_UNAVAILABLE" end
			local ok, invite = service:Invite(id, arg)
			if ok then send(target, "Invite", { bay = invite.bay }) end
			return ok, invite
		end
		if action == "Revoke" then return service:CloseInvite(arg, id, "Revoked") end
		if action == "Practice" then
			if not proximity(player, terminals.Training) then return false, "GO_TO_TRAINING" end
			if arg == 4 and extra ~= "triangle" then return false, "TRAINING_SEAL" end
			return staff:Practice(player, arg)
		end
		if action == "Settings" and type(arg) == "string" and #arg <= 24 then return staff:Setting(player, arg, extra) end
		if action == "Purchase" then
			if not proximity(player, terminals.Shop) then return false, "GO_TO_SUPPLY" end
			return staff:Purchase(player, arg)
		end
		if action == "Equip" or action == "ResetAppearance" then
			if not proximity(player, terminals.Locker) then return false, "GO_TO_LOCKER" end
			if action == "Equip" then return staff:Equip(player, arg, extra) end
			return staff:Reset(player)
		end
		if not current then return false, "NO_PARTY" end
		if service:IsLocked(current) then return false, "SHIFT_DEPARTING" end
		if action == "Leave" then return service:Leave(id) end
		if action == "Ready" then
			if not enterable(player, current.bay) then return false, "GO_TO_BAY" end
			return service:SetReady(id, arg)
		end
		if current.leader ~= id then return false, "LEADER_ONLY" end
		if action == "Disband" then service:Disband(current); return true end
		if action == "Kick" and type(arg) == "number" and arg ~= id and table.find(current.members, arg) then
			return service:Leave(arg)
		end
		if action == "CancelCountdown" then return service:Cancel(current) end
		if action == "Update" or action == "Transfer" then
			if action == "Transfer" and (type(arg) ~= "number" or not table.find(current.members, arg)) then
				return false, "NO_PARTY"
			end
			local version = current.version
			local needsCheck = (action == "Transfer" and current.settings.privacy == "Friends")
				or (action == "Update" and type(arg) == "table" and arg.privacy == "Friends" and #current.members > 1)
			local verified = if needsCheck then crewFriends(current, if action == "Transfer" then arg else id) else true
			if player.Parent ~= Players or service:GetFor(id) ~= current or current.version ~= version then
				return false, "BAY_CHANGED"
			end
			if action == "Transfer" then return service:Transfer(id, arg, verified) end
			return service:Update(id, arg, verified)
		end
		if action == "Start" then
			if service:Status(current) ~= "READY" then return false, "NOT_READY" end
			if not teleport:Available() then return false, "DESTINATION_UNAVAILABLE" end
			local version = current.version
			if current.settings.privacy == "Friends" and not crewFriends(current, id) then return false, "FRIENDS_ONLY" end
			if service:GetFor(id) ~= current or current.version ~= version then return false, "BAY_CHANGED" end
			if not crewInBay(current) then return false, "CREW_UNAVAILABLE" end
			return service:Start(id, arg)
		end
		return false
	end

	local allowed = {
		View=true, ConfigureBay=true, CancelConfiguration=true, Records=true, Create=true, Join=true, Respond=true,
		Invite=true, Revoke=true, Practice=true, Settings=true, Purchase=true, Equip=true, ResetAppearance=true,
		Leave=true, Ready=true, Disband=true, Kick=true, CancelCountdown=true, Update=true, Transfer=true, Start=true,
	}
	request.OnServerEvent:Connect(function(player, action, value, extra)
		local record = tracker[player]
		if not record or type(action) ~= "string" or #action > 24 or not allowed[action] or record.pending then return end
		local stamp = os.clock()
		if stamp - record.last < .12 then return end
		record.last, record.pending = stamp, true
		local ok, changed, reason = pcall(handle, player, action, value, extra)
		record.pending = false
		if not ok then
			warn("NØX lobby action failed", action, tostring(changed))
			notice(player, "REQUEST_FAILED")
		elseif changed then
			if action == "Purchase" or action == "Equip" then notice(player, "SAVED") end
			broadcast()
		elseif reason then
			notice(player, reason)
		end
	end)

	for _, bay in bays do
		bay.prompt.Triggered:Connect(function(player)
			if proximity(player, bay.terminal) then viewBay(player, bay.index) end
		end)
	end
	local anchors = world.GameplayAnchors
	for _, section in Staff.Sections do
		if section.anchor then
			local part = anchors:FindFirstChild("ANCHOR_" .. section.anchor)
			terminals[section.id] = part
			if part then
				markerPrompt(part, section.label, "Open terminal").Triggered:Connect(function(player)
					if proximity(player, part) then send(player, "Open", { page = section.id }) end
				end)
			end
		end
	end
	terminals.Training = anchors.ANCHOR_TrainingInteraction
	markerPrompt(terminals.Training, "Training Booth", "Practice shift").Triggered:Connect(function(player)
		if proximity(player, terminals.Training) then send(player, "Open", { page = "Training" }) end
	end)
	hall.prompt.Triggered:Connect(function(player)
		if proximity(player, hall.prompt.Parent) then
			send(player, "Open", { page = "Leaderboard" })
			send(player, "Records", boards:Snapshot())
		end
	end)

	local function added(player)
		if tracker[player] then return end
		local record = { last = -1, dataState = "Loading" }
		tracker[player] = record
		local join = player:GetJoinData()
		local returning = Config.Chapter01PlaceId > 0 and join.SourcePlaceId == Config.Chapter01PlaceId
			and join.SourceGameId == Config.UniverseId
		local function spawned(character)
			local root = character:WaitForChild("HumanoidRootPart", 8)
			if not root or player.Character ~= character then return end
			if returning then
				returning = false
				character:PivotTo(anchors.ANCHOR_ReturnFromChapter.CFrame + Vector3.yAxis * 3.5)
				record.returned = true
			end
			staff:Apply(player)
			record.entry = nil
			service:ReleaseLease(player.UserId)
			send(player)
		end
		player.CharacterAdded:Connect(spawned)
		player.CharacterRemoving:Connect(function(character)
			if cabins.riders[player] and cabins.riders[player].character == character then
				cabins:Release(player, false)
				local party = service:GetFor(player.UserId)
				if party and not service:IsLocked(party) then service:Leave(player.UserId) end
				broadcast()
			end
		end)
		if player.Character then task.spawn(spawned, player.Character) end
		task.spawn(function()
			local profile = profiles:Load(player.UserId)
			if not profile and player.Parent == Players then
				task.wait(2)
				if player.Parent == Players then profile = profiles:Load(player.UserId) end
			end
			if player.Parent ~= Players then
				if profile then profiles:Renew(player.UserId, true) end
				return
			end
			record.dataState = if profile then "Available" else "Unavailable"
			if profile then
				staff:Apply(player)
				if profile.TotalDeliveries > 0 or profile.CompletedShifts > 0 then
					task.spawn(Leaderboards.Project, Staff.Categories, player.UserId, profile)
				end
				if record.returned and profile.LastResult then send(player, "Return", profile.LastResult) end
			end
			broadcast()
		end)
	end

	Players.PlayerAdded:Connect(added)
	Players.PlayerRemoving:Connect(function(player)
		local party = service:GetFor(player.UserId)
		cabins:Release(player, false)
		teleport:Departed(player)
		if not party or party.state ~= "TELEPORTING" then service:Leave(player.UserId) end
		service.invited[player.UserId] = nil
		tracker[player], staff.training[player] = nil, nil
		task.spawn(profiles.Renew, profiles, player.UserId, true)
		broadcast()
	end)
	for _, player in Players:GetPlayers() do added(player) end
	TeleportService.TeleportInitFailed:Connect(function(player, _, _, place, opts)
		if opts and place == Config.Chapter01PlaceId then
			local data = opts:GetTeleportData()
			if type(data) == "table" and type(data.noxSession) == "string" then
				teleport:Failed(player, data.noxSession)
			end
		end
	end)
	remotes.Parent = ReplicatedStorage

	task.spawn(function()
		while task.wait(.20) do
			local changed = false
			local stamp = now()
			for player, record in tracker do
				local id = player.UserId
				local root = rootFor(player)
				local party = service:GetFor(id)
				local entry
				if root and not party then
					for index, bay in bays do
						if Registry.Entry(bay, root.Position) then entry = index; break end
					end
				end
				if record.entry ~= entry then
					record.entry = entry
					if entry then viewBay(player, entry) end
					changed = true
				end
				if party and not service:IsLocked(party) then
					local within = root and cabins:Maintain(player)
					if within then
						if record.grace then record.grace = nil; changed = true end
					elseif not record.grace then
						record.grace = stamp + Config.ExitGracePeriod
						if party.countdown then service:Cancel(party); notice(player, "COUNTDOWN_CANCELLED") end
						send(player, "Grace", record.grace)
						changed = true
					elseif record.grace <= stamp then
						service:Leave(id)
						record.grace = nil
						notice(player, "LEFT_BAY")
						changed = true
					end
				end
			end
			for index, bay in bays do
				local party = service:GetBay(index)
				local lease = service.leases[index]
				if lease then
					local player = Players:GetPlayerByUserId(lease.userId)
					if not player or lease.endsAt <= stamp or not enterable(player, index) then
						service.leases[index] = nil
						if player then send(player, "ConfigurationExpired", { bay = index }) end
						changed = true
					end
				end
				if party and party.countdown and party.countdown <= stamp then
					local crew = crewInBay(party)
					if crew and service:BeginDeparture(party) then
						task.spawn(prepareDeparture, party, crew)
					else
						service:Cancel(party)
					end
					changed = true
				end
			end
			for id, invite in service.invited do
				if invite.endsAt <= stamp then service.invited[id] = nil; changed = true end
			end
			if changed then broadcast() else updateScreens() end
		end
	end)

	task.spawn(function()
		while true do
			boards:Refresh()
			hall:Update(boards:Snapshot())
			task.wait(Config.LeaderboardRefreshInterval)
		end
	end)
	task.spawn(function()
		while task.wait(45) do
			for player in tracker do task.spawn(profiles.Renew, profiles, player.UserId, false) end
		end
	end)

	game:BindToClose(function()
		local remaining = 0
		for player in tracker do
			remaining += 1
			task.spawn(function()
				profiles:Renew(player.UserId, true)
				remaining -= 1
			end)
		end
		local limit = os.clock() + 12
		while remaining > 0 and os.clock() < limit do task.wait(.05) end
	end)
	return { bays = bays, hall = hall }
end

return Lobby
