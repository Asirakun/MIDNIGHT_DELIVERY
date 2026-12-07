local CollectionService = game:GetService("CollectionService")
local Interaction = require(script.Parent.ChapterInteraction)

local Van = { Tag = "NOXVanTarget" }
local targets = RaycastParams.new()
targets.FilterType = Enum.RaycastFilterType.Include
local blockers = RaycastParams.new()
blockers.RespectCanCollide = true
local parcelRay = RaycastParams.new()

local function throughOpenDoor(van, access, origin, destination)
	local pivot = van:GetPivot()
	local a, b = pivot:PointToObjectSpace(origin), pivot:PointToObjectSpace(destination)
	for _, name in string.split(access, ",") do
		local door = van:FindFirstChild(name)
		if not door or not door:GetAttribute("EntryOpen") then continue end
		local center, size = door:GetAttribute("NOXPortalCenter"), door:GetAttribute("NOXPortalSize")
		local rear = name:sub(1, 4) == "Rear"
		local startAxis, endAxis, plane = a.X, b.X, center.X
		if rear then startAxis, endAxis, plane = a.Z, b.Z, center.Z end
		local step = endAxis - startAxis
		if math.abs(step) < .01 then continue end
		local fraction = (plane - startAxis) / step
		if fraction < 0 or fraction > 1 then continue end
		local crossing = a:Lerp(b, fraction) - center
		local width = if rear then math.abs(crossing.X) else math.abs(crossing.Z)
		if width <= (if rear then size.X else size.Z) * .5 and math.abs(crossing.Y) <= size.Y * .5 then
			return true
		end
	end
	return false
end

local function aimRoot(character, aim)
	if not character or typeof(aim) ~= "CFrame" then return nil end
	local head, root = character:FindFirstChild("Head"), character.PrimaryPart
	if not head or not root or not ((aim.Position - head.Position).Magnitude <= 1.7)
		or not (aim.LookVector.Magnitude > .99) then return nil end
	return root
end

function Van.Focus(van, character, aim)
	local root = aimRoot(character, aim)
	if not van or not root then return nil end

	local included = {}
	for _, target in CollectionService:GetTagged(Van.Tag) do
		if target:IsDescendantOf(van) then table.insert(included, target) end
	end
	targets.FilterDescendantsInstances = included
	local hit = workspace:Raycast(aim.Position, aim.LookVector * 10, targets)
	if not hit then return nil end
	local target = hit.Instance
	local prompt = target:FindFirstChildOfClass("ProximityPrompt")
	if not prompt or not prompt.Enabled or (root.Position - hit.Position).Magnitude > prompt.MaxActivationDistance then return nil end
	blockers.FilterDescendantsInstances = { character, van }
	if not Interaction.Clear(aim.Position, hit.Position, blockers) then return nil end
	local access = target:GetAttribute("NOXDoorAccess")
	if access and not throughOpenDoor(van, access, aim.Position, hit.Position) then return nil end
	return prompt
end

function Van.AimsAtParcel(prompt, character, aim)
	local root = aimRoot(character, aim)
	local reference = prompt:FindFirstChild("NOXAimTarget")
	local target = reference and reference.Value
	local van = target and target:FindFirstAncestor("CourierVan")
	if not root or not van then return false end
	local hull = van:FindFirstChild("ChassisHull")
	parcelRay.FilterDescendantsInstances = if hull then { character, hull } else { character }
	local hit = workspace:Raycast(aim.Position, aim.LookVector * (prompt.MaxActivationDistance + 1.7), parcelRay)
	return hit and hit.Instance == target and (root.Position - hit.Position).Magnitude <= prompt.MaxActivationDistance
		and throughOpenDoor(van, "RearLeft,RearRight", aim.Position, hit.Position) or false
end

function Van.CabinFocus(seat, character, aim)
	if not seat or not seat:GetAttribute("NOXCabinSeat") or typeof(aim) ~= "CFrame" then return nil end
	local van = seat.Parent
	if (van:GetAttribute("Speed") or 0) > 1 then return nil end
	local eye = seat.CFrame:PointToWorldSpace(seat:GetAttribute("NOXCabinEye"))
	if not ((aim.Position - eye).Magnitude <= 1.15 and aim.LookVector.Magnitude > .99) then return nil end

	local access = seat:GetAttribute("NOXExitDoors")
	local panels = {}
	for _, name in string.split(access, ",") do
		local door = van:FindFirstChild(name)
		local panel = door and door:FindFirstChild("DoorTarget")
		if panel then table.insert(panels, panel) end
	end
	targets.FilterDescendantsInstances = panels
	local hit = workspace:Raycast(aim.Position, aim.LookVector * 8, targets)
	if hit then return hit.Instance:FindFirstChildOfClass("ProximityPrompt") end

	-- Pick ground directly beyond the aperture and require a standing-size clear space.
	local pivot = van:GetPivot()
	local side = seat:GetAttribute("NOXExitSide")
	local start = pivot:PointToObjectSpace(aim.Position)
	local direction = pivot:VectorToObjectSpace(aim.LookVector)
	if direction.X * side < .22 then return nil end
	local distance = (side * 5.75 - start.X) / direction.X
	if distance <= 0 or distance > 8.1 then return nil end
	local out = aim.Position + aim.LookVector * distance
	if not throughOpenDoor(van, access, aim.Position, out) then return nil end
	blockers.FilterDescendantsInstances = { character, van }
	if not Interaction.Clear(aim.Position, out, blockers) then return nil end
	local ground = workspace:Raycast(out + Vector3.yAxis * 1.2, -Vector3.yAxis * 7.2, blockers)
	if not ground or ground.Normal.Y < .64 or ground.Position.Y < pivot.Position.Y - 2.3 then return nil end
	local standing = ground.Position + Vector3.yAxis * 3.05
	local ankle = ground.Position + Vector3.yAxis * 1.23
	local clearance = Vector3.yAxis * 3.05
	if workspace:Spherecast(ankle, .88, clearance, blockers)
		or workspace:Spherecast(ankle + clearance, .88, -clearance, blockers) then return nil end
	return seat:FindFirstChild("ExitSeat"), standing
end

return Van
