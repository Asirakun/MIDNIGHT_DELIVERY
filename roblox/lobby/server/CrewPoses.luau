local Poses = {}

local slots = {
	{ x = -.82, z = 10.72, yaw = 153, cushion = 2.24, posture = "bumper" },
	{ x = 3.57, z = 12.72, yaw = 204, posture = "lean" },
	{ x = -3.3, z = 14.65, yaw = 190, cushion = .14, posture = "ground" },
	{ x = -5.65, z = 11.35, yaw = 152, posture = "rest" },
}

local poses = {
	bumper = {
		Waist = { 7, 0, 0 }, Neck = { -5, -10, 0 },
		LeftHip = { 91, 0, -5 }, RightHip = { 86, 0, 4 },
		LeftKnee = { -87 }, RightKnee = { -81 },
		LeftShoulder = { 17, 0, -8 }, RightShoulder = { 23, 0, 8 },
		LeftElbow = { 25 }, RightElbow = { 23 },
	},
	lean = {
		Waist = { -11, 6, -9 }, Neck = { 6, -12, 7 },
		LeftHip = { 13, 0, -7 }, RightHip = { -4, 0, 5 }, LeftKnee = { -17 }, LeftAnkle = { 7 },
		LeftShoulder = { 15, 0, -13 }, RightShoulder = { 24, 5, 12 },
		LeftElbow = { 29 }, RightElbow = { 46 },
	},
	ground = {
		Waist = { 13, 0, 3 }, Neck = { -9, 9, 0 },
		LeftHip = { 111, 0, -10 }, RightHip = { 100, 0, 8 },
		LeftKnee = { -26 }, RightKnee = { -12 }, LeftAnkle = { -7 }, RightAnkle = { -4 },
		LeftShoulder = { 36, 0, -11 }, RightShoulder = { 26, 0, 12 },
		LeftElbow = { 21 }, RightElbow = { 34 },
	},
	rest = {
		Waist = { -8, -8, 10 }, Neck = { 3, 14, -9 },
		LeftHip = { -3, 0, -7 }, RightHip = { 15, 0, 4 }, RightKnee = { -20 }, RightAnkle = { 10 },
		LeftShoulder = { 14, 0, -12 }, RightShoulder = { -6, 0, 18 },
		LeftElbow = { 43 }, RightElbow = { 25 },
	},
}

local r6 = {
	["Left Hip"] = "LeftHip", ["Right Hip"] = "RightHip", ["Left Shoulder"] = "LeftShoulder",
	["Right Shoulder"] = "RightShoulder", RootJoint = "Waist",
}

local lowerBody = { LeftFoot = true, RightFoot = true, ["Left Leg"] = true, ["Right Leg"] = true }

local function underside(transform, size)
	return transform.Position.Y - (
		math.abs(transform.RightVector.Y) * size.X + math.abs(transform.UpVector.Y) * size.Y
			+ math.abs(transform.LookVector.Y) * size.Z
	) / 2
end

local function rigFrames(root, links, posed)
	local children = {}
	for _, link in links do
		local segment = children[link.from]
		if not segment then segment = {}; children[link.from] = segment end
		table.insert(segment, link)
	end
	local frames = {}
	local function visit(part, transform)
		if frames[part] then return end
		frames[part] = transform
		for _, link in children[part] or {} do
			visit(link.to, transform * (if posed then link.posed else link.base) * link.inverse)
		end
	end
	visit(root, CFrame.identity)
	return frames
end

function Poses.Apply(rider)
	local slot = slots[rider.slot]
	local pose = poses[slot.posture]
	local rigIsR6 = rider.humanoid.RigType == Enum.HumanoidRigType.R6
	local links, changed, anchors = {}, {}, {}
	local character = rider.character
	for _, joint in character:GetDescendants() do
		local from, to, base, other
		if joint:IsA("Motor6D") then
			from, to, base, other = joint.Part0, joint.Part1, joint.C0, joint.C1
		elseif joint:IsA("AnimationConstraint") and joint.Attachment0 and joint.Attachment1 then
			local a, b = joint.Attachment0, joint.Attachment1
			from, to, base, other = a.Parent, b.Parent, a.CFrame, b.CFrame
		end
		if from and to and from.Parent == character and to.Parent == character then
			local name = r6[joint.Name] or joint.Name
			local angle = pose[name] or { 0 }
			local x, y, z = angle[1], angle[2] or 0, angle[3] or 0
			if rigIsR6 and slot.cushion and name:find("Hip") then x = if slot.posture == "ground" then 87 else 83 end
			local rotation = CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
			table.insert(links, { from = from, to = to, base = base, inverse = other:Inverse(),
				posed = CFrame.new(base.Position) * rotation * base.Rotation })
			changed[joint] = joint.Enabled
		elseif joint:IsA("BallSocketConstraint") then
			changed[joint] = joint.Enabled
		end
	end
	local frames = rigFrames(rider.root, links, true)
	local neutral = rigFrames(rider.root, links, false)
	local pelvis = character:FindFirstChild(if rigIsR6 then "Torso" else "LowerTorso")
	local dock = rider.bay.vanOrigin.CFrame
	local point = dock:PointToWorldSpace(Vector3.new(slot.x, 0, slot.z))
	local params = RaycastParams.new()
	params.FilterType, params.FilterDescendantsInstances = Enum.RaycastFilterType.Exclude, { character, workspace.NOXLobby.Vans }
	local ground = workspace:Raycast(point + Vector3.yAxis * .65, Vector3.new(0, -3, 0), params)
	local floor = if ground then ground.Position.Y else dock.Position.Y
	local feet, hip = math.huge, nil
	for part, transform in frames do
		if lowerBody[part.Name] then feet = math.min(feet, underside(transform, part.Size)) end
		if part == pelvis then hip = underside(transform, part.Size) end
	end
	local height = if feet < math.huge then -feet + .04 else rider.root.Size.Y * 1.5
	if slot.cushion and hip then height = math.max(slot.cushion + dock.Y - floor - hip, height) end
	local poseRoot = dock * CFrame.new(slot.x, height + floor - dock.Position.Y, slot.z)
		* CFrame.Angles(0, math.rad(slot.yaw), 0)
	local requiresNeck = rider.humanoid.RequiresNeck
	rider.humanoid.RequiresNeck = false
	for joint in changed do joint.Enabled = false end
	for part in frames do
		anchors[part] = { anchored = part.Anchored, collide = part.CanCollide }
		part.Anchored, part.CanCollide = true, false
	end
	for part, transform in frames do part.CFrame = poseRoot * transform end
	rider.pose = { anchors = anchors, joints = changed, neutral = neutral, requiresNeck = requiresNeck }
end

function Poses.Clear(rider)
	local pose = rider.pose
	if not pose then return end
	local location = rider.root.CFrame
	for part, transform in pose.neutral do
		if part.Parent then part.CFrame = location * transform end
	end
	for joint, enabled in pose.joints do
		if joint.Parent then joint.Enabled = enabled end
	end
	for part, saved in pose.anchors do
		if part.Parent then part.Anchored, part.CanCollide = saved.anchored, saved.collide end
	end
	if rider.humanoid.Parent then rider.humanoid.RequiresNeck = pose.requiresNeck end
	rider.pose = nil
end

return Poses
