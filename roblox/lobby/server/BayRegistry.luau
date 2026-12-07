local CollectionService = game:GetService("CollectionService")
local Savana = require(script.Parent.SavanaBays)
local BayLighting = require(script.Parent.BayLighting)

local Registry = {}
local colors = {
	EMPTY = Color3.fromHex("79B6A1"), CONFIGURING = Color3.fromHex("65BAC7"),
	RECRUITING = Color3.fromHex("FFB45B"), READY = Color3.fromHex("79B6A1"),
	COUNTDOWN = Color3.fromHex("FFB45B"), DEPARTING = Color3.fromHex("B83F3F"),
	TELEPORTING = Color3.fromHex("B83F3F"), ERROR = Color3.fromHex("B83F3F"),
}
local labels = {
	EMPTY = "AVAILABLE", CONFIGURING = "CONFIGURING", RECRUITING = "RECRUITING",
	READY = "READY", COUNTDOWN = "DEPARTURE COUNTDOWN", DEPARTING = "SHIFT AUTHORIZED",
	TELEPORTING = "CONNECTING", RESETTING = "RESETTING", ERROR = "TELEPORT ERROR",
}

local function statusPanel(parent, face)
	local previous = parent:FindFirstChild("DispatchStatus")
	if previous then previous:Destroy() end
	local surface = Instance.new("SurfaceGui")
	surface.Name = "DispatchStatus"
	surface.Face = face
	surface.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	surface.CanvasSize = Vector2.new(590, 220)
	surface.LightInfluence = .15
	surface.Parent = parent
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundColor3 = Color3.fromHex("101419")
	text.BackgroundTransparency = .03
	text.Font = Enum.Font.Code
	text.TextScaled = true
	text.TextWrapped = true
	text.Parent = surface
	return text
end

function Registry.Build(lobby, count)
	local bays = {}
	local anchors = lobby:WaitForChild("GameplayAnchors")
	for index = 1, count do
		local name = string.format("Bay%02d", index)
		local model = assert(lobby:FindFirstChild(name), name)
		local function marker(id)
			return assert(anchors:FindFirstChild("ANCHOR_" .. name .. "_" .. id), id)
		end
		local zone = marker("JoinZone")
		local seats = model:FindFirstChild("Seats")
		local terminal = marker("Terminal")
		local screen = assert(model:FindFirstChild("SCREEN_" .. name .. "_CRT"), name .. " screen")
		local oldPanel = model:FindFirstChild("CapacityScreen")
		local panel = oldPanel or Instance.new("Part")
		panel.Name = "CapacityScreen"
		panel.Size = Vector3.new(9.2, 2.12, .18)
		panel.CFrame = CFrame.lookAt(zone.Position + Vector3.new(0, 19.4, 6.65),
			zone.Position + Vector3.new(0, 19.4, 10))
		panel.Color = Color3.fromHex("182630")
		panel.Material = Enum.Material.Metal
		panel.Anchored = true
		panel.CanCollide = false
		panel.CanTouch = false
		panel.Parent = model
		local prompt = terminal:FindFirstChild("DispatchPrompt") or Instance.new("ProximityPrompt")
		prompt.Name = "DispatchPrompt"
		prompt.ObjectText = string.format("Delivery Bay %02d", index)
		prompt.ActionText = "Dispatch terminal"
		prompt.RequiresLineOfSight = false
		prompt.MaxActivationDistance = 13
		prompt.Parent = terminal
		local status = Instance.new("PointLight")
		status.Name = "BayStatusLight"
		local previous = panel:FindFirstChild(status.Name)
		if previous then previous:Destroy() end
		status.Range, status.Brightness = 8, .36
		status.Parent = panel
		CollectionService:AddTag(model, "DeliveryBay")
		CollectionService:AddTag(zone, "DeliveryBayZone")
		CollectionService:AddTag(terminal, "BayTerminal")
		CollectionService:AddTag(panel, "BayStatusScreen")
		local camera = marker("DepartureCamera")
		CollectionService:AddTag(camera, "BayDepartureCamera")
		local currentSeats = {}
		for _, key in { "DriverSeat", "PassengerSeat_01", "PassengerSeat_02", "PassengerSeat_03" } do
			local seat = assert(seats:FindFirstChild(key), key)
			seat.CanTouch = false
			table.insert(currentSeats, seat)
		end
		local vanOrigin = marker("VanSpawn")
		local savana, rearDoors = Savana.Park(lobby, name, vanOrigin.CFrame)
		BayLighting.FrameCrew(model, vanOrigin.CFrame)
		local van = {}
		local headlights = {}
		if savana then
			Savana.PlaceSeats(currentSeats, vanOrigin.CFrame)
			headlights = BayLighting.Headlights(savana, vanOrigin.CFrame)
			for _, piece in savana:GetDescendants() do
				if piece:IsA("BasePart") then table.insert(van, piece) end
			end
		else
			for _, part in lobby.Vans:GetChildren() do
				if part:IsA("BasePart") and part.Name:sub(-#name) == name then table.insert(van, part) end
			end
		end
		for _, seat in currentSeats do table.insert(van, seat) end
		local doors = {}
		for _, part in model:GetChildren() do
			if part:IsA("BasePart") and part.Name == "MOV_" .. name .. "_OverheadDoor" then
				table.insert(doors, part)
				CollectionService:AddTag(part, "BayDoor")
			end
		end
		for _, part in van do CollectionService:AddTag(part, "BayVehicle") end
		local crewCamera = CFrame.lookAt(vanOrigin.CFrame:PointToWorldSpace(Vector3.new(5.45, 6.1, 24.1)),
			vanOrigin.CFrame:PointToWorldSpace(Vector3.new(-.20, 3.45, 10.9)))
		bays[index] = { index = index, model = model, zone = zone, terminal = terminal, prompt = prompt, seats = currentSeats,
			exit = marker("DepartureExit"), camera = camera, vanOrigin = vanOrigin, crewCamera = crewCamera,
			cabin = marker("BoardingCamera"), safe = zone.CFrame * CFrame.new(0, 3.3, 10.5),
			screens = { statusPanel(panel, Enum.NormalId.Front), statusPanel(screen, Enum.NormalId.Bottom) },
			light = status, van = van, doors = doors, rearDoors = rearDoors, headlights = headlights,
			halfWidth = if index == 1 or index == count then 12.6 else 10.2 }
	end
	return bays
end

function Registry.Inside(bay, position)
	local p = bay.zone.CFrame:PointToObjectSpace(position)
	return math.abs(p.X) < 28.5 and p.Z > -46.5 and p.Z < 5.1 and p.Y > -1 and p.Y < 15
end

function Registry.Entry(bay, position)
	local p = bay.zone.CFrame:PointToObjectSpace(position)
	return math.abs(p.X) < bay.halfWidth and math.abs(p.Z) < 4.3 and p.Y > -1 and p.Y < 10
end

function Registry.Sync(bay, party, lease, state, now, maxCapacity)
	local info = party and party.settings
	local count, capacity, ready = 0, maxCapacity, 0
	if party then
		count, capacity = #party.members, info.capacity
		for _, id in party.members do if party.ready[id] then ready += 1 end end
	end
	local style = if party and party.error then "ERROR" else state
	local label = labels[style] or style
	if state == "RECRUITING" and count == capacity then label = "CREW FULL" end
	local color = colors[style] or colors.EMPTY
	local lastLine = info and (info.privacy:upper() .. " / READY " .. ready .. "/" .. count) or "DISPATCH TERMINAL"
	if party and party.countdown then
		lastLine = string.format("T−%02d / SHIFT AUTHORIZED", math.max(0, math.ceil(party.countdown - now)))
	end
	local caption = string.format("BAY %02d  •  %s\n%s   %d/%d\n%s", bay.index, label,
		if info then "THE LOOP" else "CREW", count, capacity, lastLine)
	for _, screen in bay.screens do screen.Text, screen.TextColor3 = caption, color end
	bay.light.Color = color
	bay.model:SetAttribute("BayId", bay.index)
	bay.model:SetAttribute("State", style)
	bay.model:SetAttribute("PartyId", party and party.id)
	bay.model:SetAttribute("Occupancy", count)
	bay.model:SetAttribute("Capacity", capacity)
	bay.model:SetAttribute("ChapterId", info and info.chapter)
	bay.model:SetAttribute("Privacy", info and info.privacy)
	bay.model:SetAttribute("CountdownEndsAt", party and party.countdown)
	bay.model:SetAttribute("LeaseEndsAt", lease and lease.endsAt)
end

return Registry
