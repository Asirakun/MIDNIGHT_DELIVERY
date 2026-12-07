local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Presets = require(script.Parent.VisualProfiles)

local SceneLighting = {}
local function color(channels) return Color3.fromRGB(table.unpack(channels)) end

local function canonical(class, name)
	local chosen = Lighting:FindFirstChild(name) or Lighting:FindFirstChildOfClass(class)
	if not chosen then
		chosen = Instance.new(class)
		chosen.Parent = Lighting
	end
	chosen.Name = name
	for _, current in Lighting:GetChildren() do
		if current.ClassName == class and current ~= chosen and current:IsA("PostEffect") then current.Enabled = false end
	end
	return chosen
end

function SceneLighting.Apply(world, key)
	local preset = assert(Presets.World[key], "Unknown rendering location")
	pcall(function()
		Lighting.LightingStyle = Enum.LightingStyle.Realistic
		Lighting.PrioritizeLightingQuality = true
	end)
	Lighting.GlobalShadows, Lighting.ClockTime = true, preset.clock or 0
	if preset.topShift then Lighting.ColorShift_Top = color(preset.topShift) end
	if preset.bottomShift then Lighting.ColorShift_Bottom = color(preset.bottomShift) end
	Lighting.Brightness, Lighting.ExposureCompensation, Lighting.ShadowSoftness = preset.brightness, preset.exposure, preset.shadow
	Lighting.Ambient, Lighting.OutdoorAmbient = color(preset.ambient), color(preset.outdoor)
	Lighting.EnvironmentDiffuseScale, Lighting.EnvironmentSpecularScale = preset.diffuse, preset.specular

	local atmosphere = canonical("Atmosphere", "NOXAtmosphere")
	atmosphere.Color, atmosphere.Decay = color(preset.atmosphere), color(preset.decay)
	atmosphere.Density, atmosphere.Haze, atmosphere.Glare, atmosphere.Offset = preset.density, preset.haze, 0, .05
	local grade = canonical("ColorCorrectionEffect", "NOXWarehouseGrade")
	local base = preset.grade
	grade.Enabled, grade.Brightness = true, if base then base.brightness else 0
	grade.Contrast, grade.Saturation = if base then base.contrast else .04, if base then base.saturation else -.07
	grade.TintColor = Color3.new(1, 1, 1)
	local bloom = canonical("BloomEffect", "NOXBloom")
	bloom.Threshold, bloom.Size, bloom.Intensity, bloom.Enabled = 2.85, 17, .07, true
	local focus = canonical("DepthOfFieldEffect", "NOXFocus")
	focus.Enabled, focus.NearIntensity, focus.FarIntensity, focus.InFocusRadius = false, .02, .15, 22
	local rays = Lighting:FindFirstChildOfClass("SunRaysEffect")
	if rays then rays.Enabled = false end
	world:SetAttribute("NOXVisualProfile", key)
	if not Presets.Mood[world:GetAttribute("NOXLightingMood")] then
		world:SetAttribute("NOXLightingMood", "Normal Midnight")
	end
end

function SceneLighting.SetMood(world, mood)
	if type(mood) ~= "string" or not Presets.Mood[mood] then return false end
	world:SetAttribute("NOXLightingMood", mood)
	return true
end

function SceneLighting.Zone(parent, id, position, size, profile)
	local name = "NOXVisualZone_" .. id
	local part = parent:FindFirstChild(name) or Instance.new("Part")
	part.Name, part.Size, part.Position = name, size, position
	part.Transparency, part.Anchored, part.CastShadow = 1, true, false
	part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
	part:SetAttribute("Zone", profile or id)
	part.Parent = parent
	CollectionService:AddTag(part, "NOXVisualZone")
end

return SceneLighting
