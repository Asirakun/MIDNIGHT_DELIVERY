local CollectionService = game:GetService("CollectionService")
local SceneLighting = require(script.Parent.SceneLighting)
local Layout = require(script.Parent.LoopLampLayout)

local Loop = {}
local bound = setmetatable({}, { __mode = "k" })
local housingColor = Color3.fromRGB(43, 47, 49)
local zones = {
	Forest = "ForgottenForest", House12 = "House12", House404 = "House404",
	Apartment = "Apartment00", Store = "SilentStore", Gas = "GasStation", Tower = "ClockTower",
}
local zoneSizes = {
	Forest = Vector3.new(110, 55, 120), House12 = Vector3.new(60, 57, 70),
	House404 = Vector3.new(60, 57, 70), Apartment = Vector3.new(62, 74, 69),
	Store = Vector3.new(64, 42, 61), Gas = Vector3.new(96, 49, 89), Tower = Vector3.new(70, 91, 76),
}

local function mount(parent, name, cf)
	local part = Instance.new("Part")
	part.Name, part.CFrame, part.Size = name, cf, Vector3.one * .15
	part.Anchored, part.CastShadow, part.Transparency = true, false, 1
	part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
	part.Parent = parent
	return part
end

local function fixedPart(parent, name, cf, size, color, material)
	local part = mount(parent, name, cf)
	part.Size, part.Color, part.Material = size, color, material
	part.Transparency = 0
	return part
end

local function beam(parent, name, a, b, width)
	local length = (b - a).Magnitude
	if length < .02 then return end
	local direction = (b - a).Unit
	local up = if math.abs(direction.Y) > .98 then Vector3.xAxis else Vector3.yAxis
	local cf = CFrame.lookAt((a + b) / 2, b, up)
	fixedPart(parent, name, cf, Vector3.new(width, width, length + .14), housingColor, Enum.Material.Metal)
end

local function housing(fixture, lamp, origin)
	local frame = fixture.CFrame
	local size = if lamp.kind == "Post" then Vector3.new(2.15, .95, .36)
		elseif lamp.kind == "Porch" then Vector3.new(1.3, .88, .32)
		elseif lamp.kind == "Ceiling" and not lamp.point then Vector3.new(2.7, .62, .32)
		else Vector3.new(1.08, .73, .35)
	fixedPart(fixture, "Housing", frame * CFrame.new(0, 0, .25), size, housingColor, Enum.Material.Metal)
	fixedPart(fixture, "Diffuser", frame * CFrame.new(0, 0, .045), Vector3.new(size.X * .86, size.Y * .74, .12),
		lamp.color:Lerp(Color3.new(1, 1, 1), .28), Enum.Material.SmoothPlastic)
	local contact = origin.CFrame:PointToWorldSpace(lamp.mount)
	local back = frame:PointToWorldSpace(Vector3.new(0, 0, .28))
	if lamp.arm then
		local elbow = origin.CFrame:PointToWorldSpace(lamp.arm)
		beam(fixture, "Post", contact, elbow, .26)
		beam(fixture, "Arm", elbow, back, .22)
	else
		beam(fixture, "Bracket", contact, back, .25)
	end
end

local function mist(parent)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = "NOXRoadMist"
	emitter.Texture = "rbxasset://textures/particles/smoke_main.dds"
	emitter.Color = ColorSequence.new(Color3.fromRGB(118, 138, 154))
	emitter.Brightness, emitter.LightInfluence = .35, .7
	emitter.Lifetime, emitter.Speed = NumberRange.new(4, 6), NumberRange.new(.55, 1.2)
	emitter.Acceleration = Vector3.new(.35, .08, .20)
	emitter.Size = NumberSequence.new(5.5, 12)
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(.5, .96), NumberSequenceKeypoint.new(1, 1),
	})
	emitter.Rate, emitter.Enabled = 0, false
	emitter:SetAttribute("NOXBaseRate", 1.25)
	CollectionService:AddTag(emitter, "NOXOptionalVFX")
	emitter.Parent = parent
end

local function build(world, origin)
	local fixtures = Instance.new("Folder")
	fixtures.Name = "NOXChapterPracticalLighting"
	fixtures:SetAttribute("LayoutRevision", Layout.Revision)
	fixtures.Parent = world
	local center = {}
	local forestMists = 0
	for _, lamp in Layout.Lamps do
		local position = origin.CFrame:PointToWorldSpace(lamp.position)
		local direction = origin.CFrame:VectorToWorldSpace(lamp.direction)
		local up = if math.abs(direction:Dot(origin.CFrame.UpVector)) > .99 then origin.CFrame.RightVector else origin.CFrame.UpVector
		local fixture = mount(fixtures, lamp.name, CFrame.lookAt(position, position + direction, up))
		housing(fixture, lamp, origin)
		local light = Instance.new(if lamp.point then "PointLight" else "SpotLight")
		if light:IsA("SpotLight") then
			light.Face = Enum.NormalId.Front
			light.Angle = if lamp.kind == "Aim" then 85 elseif lamp.kind == "Post" then 116 else 133
		end
		light.Brightness, light.Range, light.Color, light.Shadows = lamp.brightness, lamp.range, lamp.color, lamp.shadows
		light.Name = "Practical"
		if lamp.flicker then
			light:SetAttribute("NOXFlickerPeriod", lamp.flicker)
			CollectionService:AddTag(light, "NOXPracticalFlicker")
		end
		light.Parent = fixture
		if lamp.zone == "Forest" then
			SceneLighting.Zone(fixtures, zones.Forest .. "_" .. lamp.name, position, zoneSizes.Forest, zones.Forest)
			if forestMists < 3 then
				mist(mount(fixtures, "NOXRoadMistMount_" .. lamp.name, CFrame.new(position - Vector3.yAxis * 18)))
				forestMists += 1
			end
		elseif lamp.zone then
			local record = center[lamp.zone] or { count = 0, positions = Vector3.zero }
			record.positions += position
			record.count += 1
			center[lamp.zone] = record
		end
	end
	for key, marker in center do
		SceneLighting.Zone(fixtures, zones[key], marker.positions / marker.count, zoneSizes[key])
	end
	SceneLighting.Zone(fixtures, "ForgottenHill", origin.CFrame:PointToWorldSpace(Layout.Hill), Vector3.new(125, 80, 120))
	return fixtures
end

function Loop.Apply(world)
	SceneLighting.Apply(world, "TheLoop")
	local origin = world:FindFirstChild("NOXRenderOrigin")
	if not origin or not origin:IsA("BasePart") or origin:GetAttribute("MetersPerStud") ~= .28 then return false end
	local fixtures = world:FindFirstChild("NOXChapterPracticalLighting")
	if fixtures and fixtures:GetAttribute("LayoutRevision") ~= Layout.Revision then
		fixtures:Destroy()
		fixtures = nil
	end
	fixtures = fixtures or build(world, origin)
	if bound[world] then bound[world]:Disconnect() end
	local lights = {}
	for _, lamp in Layout.Lamps do
		local fixture = fixtures:FindFirstChild(lamp.name)
		local light = fixture and fixture:FindFirstChild("Practical")
		if light and light:IsA("Light") then table.insert(lights, { lamp = lamp, light = light }) end
	end
	local function refresh()
		local mood = world:GetAttribute("NOXLightingMood")
		local ordinary = if mood == "Blackout" then .24 elseif mood == "Emergency" then .55
			elseif mood == "Distortion" then .85 else 1
		for _, item in lights do
			local lamp, light = item.lamp, item.light
			local multiplier = if lamp.name == "LGT_Emergency"
				then (if mood == "Blackout" or mood == "Emergency" or mood == "Finale" then 1 else .32)
				else ordinary
			local brightness = lamp.brightness * multiplier
			light.Brightness = brightness
			light:SetAttribute("NOXSteadyBrightness", brightness)
		end
	end
	bound[world] = world:GetAttributeChangedSignal("NOXLightingMood"):Connect(refresh)
	refresh()
	return true
end

return Loop
