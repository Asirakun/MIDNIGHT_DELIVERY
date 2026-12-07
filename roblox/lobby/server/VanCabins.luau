local RunService = game:GetService("RunService")
local Poses = require(script.Parent.CrewPoses)

local Cabins = {}
Cabins.__index = Cabins
local exits = { CFrame.new(), CFrame.new(3, 0, 0), CFrame.new(-3, 0, 0), CFrame.new(0, 0, 3) }

function Cabins.new()
	return setmetatable({ riders = {}, assigned = {} }, Cabins)
end

local function sit(rider)
	local seat, character, humanoid = rider.seat, rider.character, rider.humanoid
	if seat.Occupant == humanoid then return end
	if seat.Occupant or humanoid.Health <= 0 then return end
	humanoid:Move(Vector3.zero)
	humanoid.Jump = false
	character:PivotTo(seat.CFrame + Vector3.yAxis * 2.35)
	seat:Sit(humanoid)
end

local function detach(rider)
	local weld = rider.seat:FindFirstChild("SeatWeld")
	if weld and weld:IsA("Weld") and weld.Part1 and weld.Part1:IsDescendantOf(rider.character) then weld:Destroy() end
	rider.humanoid.Sit = false
end

local function stage(rider)
	detach(rider)
	if rider.animate and rider.animate.Parent then rider.animate.Disabled = true end
	local animator = rider.humanoid:FindFirstChildOfClass("Animator")
	if animator then
		for _, track in animator:GetPlayingAnimationTracks() do track:Stop(0) end
	end
	rider.root.Anchored = true
	rider.root.AssemblyLinearVelocity, rider.root.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
	Poses.Apply(rider)
	rider.humanoid:SetStateEnabled(Enum.HumanoidStateType.Seated, false)
	if rider.humanoid:GetState() == Enum.HumanoidStateType.Seated then
		rider.humanoid:ChangeState(Enum.HumanoidStateType.Running)
	end
	rider.staged = true
end

local function clearStage(rider)
	if not rider.staged then return end
	Poses.Clear(rider)
	rider.root.Anchored = rider.anchored
	rider.humanoid:SetStateEnabled(Enum.HumanoidStateType.Seated, rider.seating)
	if rider.animate and rider.animate.Parent then rider.animate.Disabled = rider.animationDisabled end
	rider.staged = false
end

function Cabins:Stage(player, bay)
	if self.riders[player] then return self.riders[player].bay == bay end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not humanoid or humanoid.Health <= 0 then return false end
	local seat, slot
	for index, candidate in bay.seats do
		if not self.assigned[candidate] and not candidate.Occupant then
			seat, slot = candidate, index
			break
		end
	end
	if not seat then return false end
	local rider = {
		bay = bay, character = character, humanoid = humanoid, root = root, seat = seat, slot = slot,
		jumping = humanoid:GetStateEnabled(Enum.HumanoidStateType.Jumping),
		seating = humanoid:GetStateEnabled(Enum.HumanoidStateType.Seated),
		walkSpeed = humanoid.WalkSpeed, autoRotate = humanoid.AutoRotate, anchored = root.Anchored,
	}
	local animate = character:FindFirstChild("Animate")
	if animate and animate:IsA("BaseScript") then
		rider.animate, rider.animationDisabled = animate, animate.Disabled
	end
	self.riders[player], self.assigned[seat] = rider, player
	humanoid.WalkSpeed = 0
	humanoid.AutoRotate = false
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
	stage(rider)
	return true
end

function Cabins:Embark(player, bay)
	if not self:Assigned(player, bay) then return false end
	local rider = self.riders[player]
	if rider.seat.Occupant and rider.seat.Occupant ~= rider.humanoid then return false end
	clearStage(rider)
	sit(rider)
	return true
end

function Cabins:Assigned(player, bay)
	local rider = self.riders[player]
	return rider and rider.bay == bay and rider.character == player.Character
		and rider.root.Parent and rider.humanoid.Health > 0
end

function Cabins:Restage(player, bay)
	if not self:Assigned(player, bay) then return end
	local rider = self.riders[player]
	if rider.staged then return end
	detach(rider)
	rider.humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
	local deadline = os.clock() + .18
	while rider.humanoid.SeatPart and os.clock() < deadline and self.riders[player] == rider do
		RunService.Heartbeat:Wait()
	end
	if self.riders[player] == rider and self:Assigned(player, bay) then stage(rider) end
end

function Cabins:Occupied(player, bay)
	local rider = self.riders[player]
	return rider and rider.bay == bay and rider.character == player.Character
		and rider.humanoid.Health > 0 and rider.seat.Occupant == rider.humanoid
end

function Cabins:Maintain(player)
	local rider = self.riders[player]
	if not rider or rider.character ~= player.Character or rider.humanoid.Health <= 0 then return false end
	if not rider.staged then sit(rider) end
	return true
end

function Cabins:Release(player, exitCabin)
	local rider = self.riders[player]
	if not rider then return end
	local humanoid, seat, character, root = rider.humanoid, rider.seat, rider.character, rider.root
	self.riders[player], self.assigned[seat] = nil, nil
	clearStage(rider)
	detach(rider)
	if humanoid.Parent then
		humanoid.WalkSpeed = rider.walkSpeed
		humanoid.AutoRotate = rider.autoRotate
		humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, rider.jumping)
	end
	if not exitCabin then return end
	task.spawn(function()
		RunService.Heartbeat:Wait()
		if self.riders[player] or player.Character ~= character or not root.Parent or humanoid.Health <= 0 then return end
		local owned = root:CanSetNetworkOwnership()
		if owned then root:SetNetworkOwner(nil) end
		character:PivotTo(rider.bay.safe * exits[rider.slot])
		root.AssemblyLinearVelocity, root.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
		if owned then
			task.delay(.2, function()
				if root.Parent and root:CanSetNetworkOwnership() then root:SetNetworkOwnershipAuto() end
			end)
		end
	end)
end

return Cabins
