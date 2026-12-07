local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Presets = require(script.Parent.VisualProfiles)

local Visual = {}
Visual.__index = Visual

local function product(first, second)
	return Color3.new(first[1] * second[1] / 65025, first[2] * second[2] / 65025, first[3] * second[3] / 65025)
end

function Visual:_optional(object)
	local mode = Presets.Quality[self.quality]
	if object:IsA("ParticleEmitter") then
		local rate = object:GetAttribute("NOXBaseRate")
		if type(rate) == "number" then
			object.Rate = rate * mode.particles
			object.Enabled = object.Rate > 0
		end
	elseif object:IsA("Beam") then
		object.Enabled = mode.beams and not self.reducedFlashing and object:GetAttribute("NOXActive") == true
	end
end

function Visual:_look(zone)
	local grade = Lighting:FindFirstChild("NOXWarehouseGrade")
	if not grade then return end
	if zone == self.zone and self.lastMood == self.world:GetAttribute("NOXLightingMood")
		and self.lastBrightness == self.brightness and self.lastReducedMotion == self.reducedMotion then return end
	self.zone = zone
	self.lastMood = self.world:GetAttribute("NOXLightingMood")
	self.lastBrightness = self.brightness
	self.lastReducedMotion = self.reducedMotion
	local palette = Presets.Zone[zone or ""]
	local profile = Presets.World[self.world:GetAttribute("NOXVisualProfile")]
	local base = profile and profile.grade
	local mood = Presets.Mood[self.lastMood] or Presets.Mood["Normal Midnight"]
	local tint = product(mood.tint, palette and palette.tint or { 255, 255, 255 })
	local target = {
		Brightness = math.clamp((base and base.brightness or 0) + mood.exposure + (palette and palette.exposure or 0) + self.brightness * .20,
			-.32, if base then .24 else .18),
		Contrast = (base and base.contrast or .04) + mood.contrast,
		Saturation = (base and base.saturation or -.07) + mood.saturation,
		TintColor = tint,
	}
	if self.tween then self.tween:Cancel() end
	if self.reducedMotion or self.reducedFlashing then
		-- Every mode changes once; safety cues are never represented by strobing.
		for key, value in target do grade[key] = value end
	else
		self.tween = TweenService:Create(grade, TweenInfo.new(1.3, Enum.EasingStyle.Sine), target)
		self.tween:Play()
	end
end

function Visual:SetSettings(settings)
	local quality = Presets.QualityName(settings.graphics) or "High"
	local reducedFlashing = settings.reducedFlashing == true
	local reducedMotion = settings.reducedMotion == true
	local brightness = math.clamp(tonumber(settings.brightness) or 0, 0, 1)
	if self.quality == quality and self.reducedFlashing == reducedFlashing and self.reducedMotion == reducedMotion
		and self.brightness == brightness then return end
	self.quality, self.reducedFlashing, self.reducedMotion, self.brightness = quality, reducedFlashing, reducedMotion, brightness
	local bloom = Lighting:FindFirstChild("NOXBloom")
	if bloom then
		bloom.Intensity = Presets.Quality[quality].bloom
		bloom.Enabled = bloom.Intensity > 0 and not reducedFlashing
	end
	for _, object in CollectionService:GetTagged("NOXOptionalVFX") do self:_optional(object) end
	self.lastMood = nil
	self:_look(self.zone)
	self:SetCutscene(self.cutscene)
end

function Visual:SetCutscene(active)
	self.cutscene = active == true
	local depth = Lighting:FindFirstChild("NOXFocus")
	if depth then depth.Enabled = self.cutscene and Presets.Quality[self.quality].depth
		and not self.reducedMotion and not self.reducedFlashing end
end

function Visual:_updatePracticals()
	local camera = workspace.CurrentCamera
	local time = workspace:GetServerTimeNow()
	local animate = camera and not self.reducedFlashing and not self.reducedMotion
	for _, light in CollectionService:GetTagged("NOXPracticalFlicker") do
		local fixture = light.Parent
		local steady = light:GetAttribute("NOXSteadyBrightness")
		local period = light:GetAttribute("NOXFlickerPeriod")
		if not light:IsA("Light") or not fixture or not fixture:IsA("BasePart") or not fixture:IsDescendantOf(self.world)
			or type(steady) ~= "number" or type(period) ~= "number" or period <= 0 then continue end
		local brightness = steady
		if animate and (camera.CFrame.Position - fixture.Position).Magnitude <= light.Range + 32 then
			local pulse = (time + period * .37) % period
			if pulse < .85 then
				local dip = .5 - .5 * math.cos(pulse / .85 * 2 * math.pi)
				brightness *= 1 - .55 * dip
			end
		end
		if light.Brightness ~= brightness then light.Brightness = brightness end
	end
end

function Visual.new(world)
	local config = { world = world, quality = "High", brightness = 0, reducedFlashing = false, reducedMotion = false }
	local self = setmetatable(config, Visual)
	local player = Players.LocalPlayer
	local function track(object)
		self:_optional(object)
		if object:IsA("Beam") then object:GetAttributeChangedSignal("NOXActive"):Connect(function() self:_optional(object) end) end
	end
	for _, object in CollectionService:GetTagged("NOXOptionalVFX") do track(object) end
	CollectionService:GetInstanceAddedSignal("NOXOptionalVFX"):Connect(track)
	world:GetAttributeChangedSignal("NOXLightingMood"):Connect(function() self:_look(self.zone) end)
	world:GetAttributeChangedSignal("NOXVisualProfile"):Connect(function() self.lastMood = nil; self:_look(self.zone) end)
	if world:GetAttribute("NOXChapterAssetSet") then
		task.spawn(function()
			while world.Parent do
				self:_updatePracticals()
				task.wait(.075)
			end
		end)
	end
	Lighting.ChildAdded:Connect(function(object)
		if object.Name == "NOXWarehouseGrade" then self.lastMood = nil; self:_look(self.zone) end
		if object.Name == "NOXBloom" then
			object.Intensity = Presets.Quality[self.quality].bloom
			object.Enabled = object.Intensity > 0 and not self.reducedFlashing
		elseif object.Name == "NOXFocus" then self:SetCutscene(self.cutscene) end
	end)
	task.spawn(function()
		while world.Parent do
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			local zone, size
			if root then
				for _, marker in CollectionService:GetTagged("NOXVisualZone") do
					if marker:IsA("BasePart") and marker:IsDescendantOf(world) then
						local point = marker.CFrame:PointToObjectSpace(root.Position)
						local bound = marker.Size * .5
						local volume = bound.X * bound.Y * bound.Z
						if math.abs(point.X) <= bound.X and math.abs(point.Y) <= bound.Y and math.abs(point.Z) <= bound.Z
							and (not size or volume < size) then zone, size = marker:GetAttribute("Zone"), volume end
					end
				end
			end
			self:_look(zone)
			task.wait(.35)
		end
	end)
	return self
end

return Visual
