local Wearables = require(game:GetService("ReplicatedStorage"):WaitForChild("NOXShared").WearableVisuals)
local VisualProfiles = require(game:GetService("ReplicatedStorage"):WaitForChild("NOXShared").VisualProfiles)

local StaffService = {}
StaffService.__index = StaffService

function StaffService.new(profiles, definitions)
	return setmetatable({ profiles = profiles, staff = definitions, training = {}, applied = {} }, StaffService)
end

function StaffService:Apply(player)
	local character = player.Character
	local data = self.profiles:Get(player.UserId)
	if not character or not data then return end
	local old = character:FindFirstChild("NOXAccessories")
	if old then old:Destroy() end
	local display = Instance.new("Folder")
	display.Name = "NOXAccessories"
	for category, id in data.EquippedCosmetics do
		local item = self.staff.Item(id)
		local limb = if category == "Uniform" then (character:FindFirstChild("LeftUpperArm") or character:FindFirstChild("Left Arm"))
			else (character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso"))
		if item and data.OwnedCosmetics[id] and limb and limb:IsA("BasePart") then
			if Wearables.Build(display, id, limb) then continue end
			local body = Instance.new("Part")
			body.Name = item.name
			body.Color = Color3.fromHex(item.color)
			body.Size = if category == "Uniform" then Vector3.new(limb.Size.X + .055, .25, limb.Size.Z + .055)
				else Vector3.new(.48, .32, .045)
			body.CFrame = if category == "Uniform" then limb.CFrame * CFrame.new(0, .18, 0)
				else limb.CFrame * CFrame.new(.37, .13, -limb.Size.Z / 2 - .027)
			body.Massless, body.CanCollide, body.CanQuery, body.CanTouch = true, false, false, false
			body.Material = if category == "Uniform" then Enum.Material.Fabric else Enum.Material.Metal
			local weld = Instance.new("WeldConstraint")
			weld.Part0, weld.Part1, weld.Parent = body, limb, body
			body.Parent = display
		end
	end
	display.Parent = character
end

function StaffService:Purchase(player, id)
	local item = self.staff.Item(id)
	if not item then return false, "INVALID_ITEM" end
	return self.profiles:Change(player.UserId, function(data)
		if data.OwnedCosmetics[id] then return false, "ALREADY_OWNED" end
		if data.Credits < item.price then return false, "INSUFFICIENT_CREDITS" end
		data.Credits -= item.price
		data.OwnedCosmetics[id] = true
		return true
	end)
end

function StaffService:Equip(player, id, equipped)
	local item = self.staff.Item(id)
	if not item or type(equipped) ~= "boolean" then return false, "INVALID_ITEM" end
	local ok, why = self.profiles:Change(player.UserId, function(data)
		if not data.OwnedCosmetics[id] then return false, "NOT_OWNED" end
		if equipped then data.EquippedCosmetics[item.category] = id
		elseif data.EquippedCosmetics[item.category] == id then data.EquippedCosmetics[item.category] = nil end
		return true
	end)
	if ok then self:Apply(player) end
	return ok, why
end

function StaffService:Reset(player)
	local ok, reason = self.profiles:Change(player.UserId, function(data)
		data.EquippedCosmetics = {}
		return true
	end)
	if ok then self:Apply(player) end
	return ok, reason
end

function StaffService:Setting(player, key, value)
	local default = self.staff.Settings[key]
	if default == nil or type(value) ~= type(default) then return false, "INVALID_SETTINGS" end
	if key == "language" and value ~= "auto" and value ~= "en" and value ~= "id" then return false, "INVALID_SETTINGS" end
	if key == "graphics" then
		value = VisualProfiles.QualityName(value)
		if not value then return false, "INVALID_SETTINGS" end
	end
	if type(default) == "number" and (value ~= value or value < 0 or value > 1) then return false, "INVALID_SETTINGS" end
	return self.profiles:Change(player.UserId, function(data)
		data.Settings[key] = value
		return true
	end)
end

function StaffService:Practice(player, step)
	local previous = self.training[player] or 0
	if previous == #self.staff.Training then previous = 0 end
	if step ~= previous + 1 then return false, "TRAINING_ORDER" end
	self.training[player] = step
	return true
end

return StaffService
