local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("NOXShared")
local T = require(Shared.Theme)
local UI = require(script.Parent.Components)
local Wearables = require(Shared.WearableVisuals)

local Stage = {}

function Stage.Equipment(parent, item, height)
	local view = UI.Create("ViewportFrame", parent, "EquipmentModel", {
		Size = UDim2.new(1, 0, 0, height), BackgroundColor3 = T.surface, BorderSizePixel = 0,
		Ambient = Color3.fromRGB(151, 153, 137), LightColor = Color3.fromRGB(255, 229, 187),
		LightDirection = Vector3.new(-1, -4, 3),
	})
	local objects = UI.Create("WorldModel", view, "Wearable")
	local model = Wearables.Build(objects, item.id)
	if not model then view:Destroy(); return nil end
	local cf, size = model:GetBoundingBox()
	local direction = Vector3.new(.30, .40, -1).Unit
	local camera = UI.Create("Camera", view, "EquipmentCamera", {
		CFrame = CFrame.lookAt(cf.Position + direction * size.Magnitude * 1.60, cf.Position), FieldOfView = 29,
	})
	view.CurrentCamera = camera
	return view
end

function Stage.Character(parent, ctx, height, fitting)
	local background = UI.Create("Frame", parent, "AvatarStage", {
		Size = UDim2.new(1, 0, 0, height), BackgroundColor3 = T.inset, BorderSizePixel = 0, ClipsDescendants = true,
	})
	if fitting then
		UI.Image(background, "LockerBackdrop", "LockerAlcove", {
			Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Crop, BackgroundTransparency = 1,
		})
	end
	local character = Players.LocalPlayer.Character
	if not character then
		UI.Status(background, "AvatarLoading", ctx.tr("Loading"), "Loading")
		return background
	end
	local oldArchivable = character.Archivable
	character.Archivable = true
	local avatar = character:Clone()
	character.Archivable = oldArchivable
	if not avatar then return background end
	for _, obj in avatar:GetDescendants() do
		if obj:IsA("LuaSourceContainer") or obj:IsA("Sound") or obj:IsA("BillboardGui") then
			obj:Destroy()
		elseif obj:IsA("BasePart") then
			obj.Anchored = true
			obj.LocalTransparencyModifier = 0
		elseif obj:IsA("Humanoid") then
			obj.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		end
	end
	local viewport = UI.Create("ViewportFrame", background, "CharacterPreview", {
		Size = UDim2.new(1, 0, 1, if fitting then -46 else 0), BackgroundTransparency = 1,
		ImageTransparency = 0, ZIndex = 2,
		Active = fitting,
		Ambient = Color3.fromRGB(151, 164, 148), LightColor = Color3.fromRGB(255, 228, 183),
		LightDirection = Vector3.new(-2, -3, 4),
	})
	local world = UI.Create("WorldModel", viewport, "Employee")
	avatar:PivotTo(CFrame.new())
	avatar.Parent = world
	local bounds, size = avatar:GetBoundingBox()
	local aim, half = bounds.Position, size / 2
	local camera = UI.Create("Camera", viewport, "PortraitCamera", { FieldOfView = 34 })
	local neutral = math.rad(17)
	local angle, activeTween = neutral, nil
	local corners = {}
	for _, x in { -1, 1 } do
		for _, y in { -1, 1 } do
			for _, z in { -1, 1 } do
				table.insert(corners, bounds:VectorToWorldSpace(Vector3.new(x * half.X, y * half.Y, z * half.Z)))
			end
		end
	end
	local function pose(animated)
		local axis = Vector3.new(math.sin(angle), .03, -math.cos(angle)).Unit
		local rotation = CFrame.lookAt(Vector3.zero, -axis)
		local aspect = if viewport.AbsoluteSize.Y > 1 then viewport.AbsoluteSize.X / viewport.AbsoluteSize.Y else 1
		local margin = if fitting then .77 else .86
		local tanY = math.tan(math.rad(camera.FieldOfView) * .5) * margin
		local tanX = tanY * math.max(.25, aspect)
		local distance = 2
		for _, point in corners do
			local projected = rotation:VectorToObjectSpace(point)
			distance = math.max(distance, projected.Z + math.max(math.abs(projected.X) / tanX, math.abs(projected.Y) / tanY))
		end
		local shot = CFrame.lookAt(aim + axis * (distance + .15), aim)
		if activeTween then activeTween:Cancel() end
		if animated and UI.motion then
			activeTween = TweenService:Create(camera, TweenInfo.new(.15, Enum.EasingStyle.Quad), { CFrame = shot })
			activeTween:Play()
		else
			camera.CFrame = shot
		end
	end
	pose(false)
	viewport.CurrentCamera = camera
	viewport:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() pose(false) end)
	if fitting then
		local controls = UI.Create("Frame", background, "RotationControls", {
			Position = UDim2.new(.5, -70, 1, -44), Size = UDim2.fromOffset(140, 40), ZIndex = 4,
			BackgroundColor3 = T.background, BackgroundTransparency = .12, BorderSizePixel = 0,
		})
		UI.List(controls, 2, true)
		local function rotate(name, icon, updater, index, flip)
			local key = UI.Button(controls, name, "", function()
				angle = updater(angle)
				pose(true)
			end, nil, icon, 40)
			key.Size, key.LayoutOrder, key.ZIndex = UDim2.fromOffset(44, 40), index, 4
			if flip then key.Icon.Rotation = 180 end
		end
		rotate("RotateLeft", "Back", function(value) return value - math.pi / 5 end, 1)
		rotate("ResetRotation", "Retry", function() return neutral end, 2)
		rotate("RotateRight", "Back", function(value) return value + math.pi / 5 end, 3, true)
		local changed, ended, scroller
		local function release()
			if changed then changed:Disconnect(); changed = nil end
			if ended then ended:Disconnect(); ended = nil end
			if scroller then scroller.ScrollingEnabled = true; scroller = nil end
		end
		background.Destroying:Connect(release)
		viewport.InputBegan:Connect(function(input)
			local touch = input.UserInputType == Enum.UserInputType.Touch
			if not touch and input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
			release()
			local initial = Vector2.new(input.Position.X, input.Position.Y)
			local last, horizontal = initial.X, not touch
			changed = UserInputService.InputChanged:Connect(function(updated)
				if (touch and updated ~= input) or (not touch and updated.UserInputType ~= Enum.UserInputType.MouseMovement) then return end
				local position = Vector2.new(updated.Position.X, updated.Position.Y)
				local delta = position - initial
				if not horizontal and delta.Magnitude >= 8 then
					if math.abs(delta.X) <= math.abs(delta.Y) then release(); return end
					horizontal = true
					local owner = viewport:FindFirstAncestorWhichIsA("ScrollingFrame")
					if owner and owner.ScrollingEnabled then scroller = owner; scroller.ScrollingEnabled = false end
				end
				if horizontal then
					angle += (position.X - last) * .011
					pose(false)
					last = position.X
				end
			end)
			ended = UserInputService.InputEnded:Connect(function(updated)
				if (touch and updated == input) or (not touch and updated.UserInputType == Enum.UserInputType.MouseButton1) then release() end
			end)
		end)
	end
	return background
end

return Stage
