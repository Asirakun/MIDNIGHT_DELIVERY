local ServerStorage = game:GetService("ServerStorage")
local Art = require(game:GetService("ReplicatedStorage"):WaitForChild("NOXShared").ArtMaterials)

local Savana = {}
local seatPositions = {
	Vector3.new(-.475, .93, -1.00) / .28, Vector3.new(.475, .93, -1.00) / .28,
	Vector3.new(-.48, .91, .84) / .28, Vector3.new(.48, .91, .84) / .28,
}
local hinges = {
	{ "RearRight", Vector3.new(-.803, .72, 2.620) / .28, math.rad(-104) },
	{ "RearLeft", Vector3.new(.800, .72, 2.620) / .28, math.rad(104) },
}
local badges = { Body_Gold_Logo = true, Body_Red_Logo = true, RearLeft_Red_Logo = true, RearLeft_Mirror = true }

function Savana.RemoveBadges(model)
	for _, piece in model:GetDescendants() do
		if badges[piece.Name] then piece:Destroy() end
	end
end

local function bodyPart(parent, name, cf, size)
	local part = Instance.new("Part")
	part.Name, part.Size, part.CFrame = name, size, cf
	part.Anchored, part.Transparency = true, 1
	part.CanTouch, part.CastShadow = false, false
	part.Parent = parent
	return part
end

function Savana.Park(lobby, name, origin)
	local fleet = lobby.Vans
	local parked = fleet:FindFirstChild("Savana_" .. name)
	if not parked then
		local template = ServerStorage:FindFirstChild("NOXSavana")
		if not template then return end
		parked = template:Clone()
		parked.Name = "Savana_" .. name
		parked.Parent = fleet
	end
	parked:PivotTo(origin)
	Savana.RemoveBadges(parked)
	local grille = parked:FindFirstChild("UnbrandedGrilleInset")
	if not grille then
		grille = bodyPart(parked, "UnbrandedGrilleInset", origin * CFrame.new(0, 3.19, -9.667), Vector3.new(1.67, .40, .04))
		grille.Color, grille.Material, grille.Transparency = Color3.fromRGB(29, 29, 28), Enum.Material.Metal, 0
		grille.CanCollide, grille.CanQuery = false, false
	end
	local doorMotion = {}
	for _, hinge in hinges do
		local key, point, angle = table.unpack(hinge)
		local model = parked:FindFirstChild(key)
		if model then
			local closed = origin * CFrame.new(point)
			if not parked:GetAttribute("RearDoorsParked") then
				model.WorldPivot = closed
				model:PivotTo(closed * CFrame.Angles(0, angle, 0))
			end
			table.insert(doorMotion, { model = model, closed = closed, angle = angle })
		end
	end
	parked:SetAttribute("RearDoorsParked", true)
	for _, old in fleet:GetChildren() do
		if old:IsA("BasePart") and old.Name:sub(-#name) == name then
			old.Transparency, old.CanCollide, old.CanTouch, old.CanQuery = 1, false, false, false
			for _, decoration in old:GetDescendants() do
				if decoration:IsA("SurfaceGui") or decoration:IsA("BillboardGui") then decoration.Enabled = false end
				if decoration:IsA("Decal") then decoration.Transparency = 1 end
				if decoration:IsA("Light") then decoration.Enabled = false end
			end
		end
	end
	local signs = lobby:FindFirstChild("Signage")
	for _, panel in { { "L", 1 }, { "R", -1 } } do
		local side, direction = table.unpack(panel)
		local id = "SIGN_VanNOX_" .. name .. side
		local plate = parked:FindFirstChild(id) or (signs and signs:FindFirstChild(id))
		if plate then
			local position = origin:PointToWorldSpace(Vector3.new(3.68 * direction, 5.27, 1.37))
			plate.CFrame = CFrame.lookAt(position, position + origin.RightVector * direction)
			plate.Size, plate.Parent = Vector3.new(4.4, .73, .025), parked
		end
	end
	if not parked:FindFirstChild("CabinFloor") then
		bodyPart(parked, "CabinFloor", origin * CFrame.new(0, 2.17, .7), Vector3.new(6.38, .24, 16.65))
		for _, side in { -1, 1 } do
			bodyPart(parked, if side < 0 then "CabinLeft" else "CabinRight",
				origin * CFrame.new(side * 3.25, 4.33, .59), Vector3.new(.20, 4.4, 17.0))
		end
		bodyPart(parked, "CabinNose", origin * CFrame.new(0, 3.53, -8.03), Vector3.new(6.25, 5.15, .20))
		local fixture = bodyPart(parked, "CabinDome", origin * CFrame.new(0, 6.62, 1.50), Vector3.new(.16, .16, .16))
		fixture.CanCollide, fixture.CanQuery = false, false
		local fill = Instance.new("PointLight")
		fill.Name = "NOXCabinLight"
		fill.Parent = fixture
	end
	local dome = parked:FindFirstChild("CabinDome")
	local glow = dome and dome:FindFirstChildOfClass("PointLight")
	if glow then glow.Color, glow.Brightness, glow.Range = Color3.fromRGB(249, 230, 200), 2.25, 15 end
	Art.Savana(parked)
	return parked, doorMotion
end

function Savana.PlaceSeats(seats, origin)
	for index, seat in seats do
		seat.CFrame = origin * CFrame.new(seatPositions[index])
		seat.Size = Vector3.new(1.55, .18, 1.58)
	end
end

return Savana
