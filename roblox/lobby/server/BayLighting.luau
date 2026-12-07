local CollectionService = game:GetService("CollectionService")
local shared = game:GetService("ReplicatedStorage"):WaitForChild("NOXShared")
local SceneLighting = require(shared.SceneLighting)
local Profiles = require(shared.VisualProfiles)

local BayLighting = {}

local function panel(parent, name, placement, size, face, color, power, shadows)
	local fixture = parent:FindFirstChild(name) or Instance.new("Part")
	fixture.Name, fixture.Size, fixture.CFrame = name, size, placement
	fixture.Transparency, fixture.Anchored, fixture.CastShadow = 1, true, false
	fixture.CanCollide, fixture.CanTouch, fixture.CanQuery = false, false, false
	fixture.Parent = parent
	local light = fixture:FindFirstChildOfClass("SurfaceLight") or Instance.new("SurfaceLight")
	light.Face, light.Color, light.Brightness = face, color, power
	light.Angle, light.Range, light.Shadows = 105, 23, shadows
	light.Parent = fixture
end

function BayLighting.ApplyWorld(world)
	SceneLighting.Apply(world, "Lobby")
	local lighting = world:FindFirstChild("PracticalLighting")
	if not lighting then return end
	SceneLighting.Zone(lighting, "Reception", Vector3.new(25, 9, 58), Vector3.new(94, 28, 51))
	SceneLighting.Zone(lighting, "Garage", Vector3.new(0, 9, -64), Vector3.new(238, 29, 57))
	SceneLighting.Zone(lighting, "Locker", Vector3.new(-91, 8, -14), Vector3.new(55, 26, 35))
	SceneLighting.Zone(lighting, "Archive", Vector3.new(71, 8, 26), Vector3.new(45, 26, 38))
	for _, light in lighting:GetDescendants() do
		if not light:IsA("Light") then continue end
		local name = light.Parent.Name
		local role
		if name:find("WarmReception", 1, true) then
			role = "Reception"
			light.Brightness, light.Range = 2.62, 34
			light.Shadows = name == "LGT_WarmReception_8_-14.2"
		elseif name:find("Room_Archive", 1, true) then
			role = "Archive"
			light.Brightness, light.Range = 2.3, 34
		elseif name:find("Room_Locker", 1, true) then
			role = "Locker"
			light.Brightness, light.Range = 2.75, 35
		end
		if role then light.Color = Color3.fromRGB(table.unpack(Profiles.Zone[role].key)) end
	end
	local deskAim = CFrame.lookAt(Vector3.new(22, 18, 52), Vector3.new(27, 4, 63))
	panel(lighting, "NOXReceptionBounce", deskAim, Vector3.new(4.5, 2, .1), Enum.NormalId.Front,
		Color3.fromRGB(236, 227, 209), .83, false)
	local lockerAim = CFrame.lookAt(Vector3.new(-89, 14, -8), Vector3.new(-92, 4, -18))
	panel(lighting, "NOXLockerFluorescentBounce", lockerAim, Vector3.new(6, 1.5, .1), Enum.NormalId.Front,
		Color3.fromRGB(208, 223, 231), .95, false)
	local archiveAim = CFrame.lookAt(Vector3.new(59, 14, 24), Vector3.new(64, 4, 28))
	panel(lighting, "NOXArchiveDeskBounce", archiveAim, Vector3.new(4, 1.2, .1), Enum.NormalId.Front,
		Color3.fromRGB(231, 224, 190), .84, false)
end

function BayLighting.Headlights(van, origin)
	local devices = {}
	for _, side in { -1, 1 } do
		local name = if side < 0 then "NOXHeadlightLeft" else "NOXHeadlightRight"
		local fixture = van:FindFirstChild(name)
		if not fixture then
			fixture = Instance.new("Part")
			fixture.Name, fixture.Size = name, Vector3.one * .1
			local position = Vector3.new(side * 2.77, 3.47, -9.55)
			fixture.CFrame = origin * CFrame.lookAt(position, position + Vector3.new(side * .034, -.12, -1))
			fixture.Transparency, fixture.Anchored, fixture.CastShadow = 1, true, false
			fixture.CanCollide, fixture.CanTouch, fixture.CanQuery = false, false, false
			local light = Instance.new("SpotLight")
			light.Face, light.Color, light.Angle = Enum.NormalId.Front, Color3.fromRGB(255, 224, 179), 45
			light.Range, light.Brightness, light.Enabled = 37, 2, false
			light.Parent = fixture
			local start, finish = Instance.new("Attachment"), Instance.new("Attachment")
			start.Parent, finish.Parent = fixture, fixture
			finish.Position = Vector3.new(0, 0, -19)
			local beam = Instance.new("Beam")
			beam.Attachment0, beam.Attachment1 = start, finish
			beam.Color, beam.FaceCamera = ColorSequence.new(light.Color), true
			beam.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, .95), NumberSequenceKeypoint.new(.4, .97), NumberSequenceKeypoint.new(1, 1),
			})
			beam.Width0, beam.Width1, beam.Enabled = .62, 8, false
			beam:SetAttribute("NOXActive", false)
			CollectionService:AddTag(beam, "NOXOptionalVFX")
			beam.Parent, fixture.Parent = fixture, van
		end
		table.insert(devices, fixture)
	end
	return devices
end

function BayLighting.SwitchHeadlights(devices, enabled)
	for _, fixture in devices do
		fixture.SpotLight.Enabled = enabled
		fixture.Beam:SetAttribute("NOXActive", enabled)
	end
end

function BayLighting.FrameCrew(bay, origin)
	panel(bay, "CrewOverheadLight", origin * CFrame.new(-2.1, 10.9, 13.2), Vector3.new(4.2, .1, 1.85),
		Enum.NormalId.Bottom, Color3.fromRGB(255, 220, 185), 1.18, true)
	local fill = origin:PointToWorldSpace(Vector3.new(6.6, 6.6, 17.45))
	local aim = origin:PointToWorldSpace(Vector3.new(0, 3.1, 12.15))
	panel(bay, "CrewReflectedFill", CFrame.lookAt(fill, aim), Vector3.new(2.8, 2, .1),
		Enum.NormalId.Front, Color3.fromRGB(187, 202, 218), .80, false)
end

return BayLighting
