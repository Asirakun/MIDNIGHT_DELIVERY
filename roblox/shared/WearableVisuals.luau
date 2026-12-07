local Geometry = require(script.Parent.WearableGeometry)
local Wearables = {}
local minSize = Vector3.new(.001, .001, .001)

function Wearables.Build(parent, id, attachment)
	local records = Geometry[id]
	if not records then return nil end
	local model = Instance.new("Model")
	model.Name = id
	local base = CFrame.new()
	local scale = Vector3.one
	if attachment then
		local dims = attachment.Size
		if id == "brass-id" then
			base = attachment.CFrame * CFrame.new(dims.X * .22, dims.Y * .17, -dims.Z / 2 - .045)
		else
			scale = Vector3.new(dims.X / .53, 1, dims.Z / .53)
			base = attachment.CFrame * CFrame.new(0, dims.Y * .18, 0)
		end
	end
	for _, spec in records do
		local name, center, dims, color, finish, yaw, roll = table.unpack(spec)
		local xFactor = Vector2.new(scale.X * math.cos(yaw), scale.Z * math.sin(yaw)).Magnitude
		local zFactor = Vector2.new(scale.X * math.sin(yaw), scale.Z * math.cos(yaw)).Magnitude
		local piece = Instance.new("Part")
		piece.Name, piece.Color, piece.Material = name, color, finish
		local size = dims * Vector3.new(xFactor, 1, zFactor)
		piece.Size = Vector3.new(math.max(minSize.X, size.X), math.max(minSize.Y, size.Y), math.max(minSize.Z, size.Z))
		piece.CFrame = base * CFrame.new(center * scale) * CFrame.Angles(0, yaw, roll)
		piece.Anchored, piece.Massless = attachment == nil, true
		piece.CanCollide, piece.CanTouch, piece.CanQuery, piece.CastShadow = false, false, false, false
		piece.TopSurface, piece.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		piece.Parent = model
		if attachment then
			local weld = Instance.new("WeldConstraint")
			weld.Part0, weld.Part1, weld.Parent = attachment, piece, piece
		end
	end
	model.Parent = parent
	return model
end

return Wearables
