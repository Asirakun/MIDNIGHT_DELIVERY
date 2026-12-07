local MaterialService = game:GetService("MaterialService")

local Art = {}

local function assign(part, key)
	if part.MaterialVariant ~= "" and not part.MaterialVariant:match("^NOX_") then return end
	if part:IsA("MeshPart") and (part.TextureID ~= "" or part:FindFirstChildOfClass("SurfaceAppearance")) then return end
	local name = "NOX_" .. key .. "_" .. part.Material.Name
	if MaterialService:GetMaterialVariant(part.Material, name) then part.MaterialVariant = name end
end

function Art.Savana(van)
	for _, part in van:GetDescendants() do
		if not part:IsA("MeshPart") or part.TextureID ~= "" then continue end
		local name = part.Name
		if name:find("Car_Paint", 1, true) then
			assign(part, "VanPaint")
		elseif name == "Body_Tire" then
			assign(part, "Rubber")
			part.Color = Color3.fromRGB(51, 51, 49)
		elseif name == "Body_Aluminum" or name:find("seat_frame", 1, true) then
			assign(part, "Steel")
		elseif name == "Body_Window" and part.Transparency > .1 then
			part.Material = Enum.Material.Glass
			part.Color = Color3.fromRGB(44, 50, 55)
			part.Reflectance = .02
		elseif name == "Body_Light_Glass" and part.Transparency > .1 then
			part.Material = Enum.Material.Glass
			part.Color = Color3.fromRGB(160, 162, 147)
			part.Reflectance = .04
		elseif name:find("Bulb_White", 1, true) then
			part.Color = Color3.fromRGB(173, 169, 151)
		end
	end
end

function Art.Lobby(world)
	for _, part in world:GetDescendants() do
		if not part:IsA("BasePart") or part.Transparency >= .12 then continue end
		local name, size, color = part.Name, part.Size, part.Color
		if name:find("SCREEN_", 1, true) or part:FindFirstChildWhichIsA("SurfaceGui") then continue end
		if name == "SM_Concourse_Foundation" or name:find("^SM_Concrete") then
			assign(part, "Concrete")
		elseif name:find("_Structure$") and math.max(size.X, size.Y, size.Z) > 8
			and math.max(color.R, color.G, color.B) - math.min(color.R, color.G, color.B) < .14 then
			assign(part, "Concrete")
		elseif name:find("OverheadDoor$", 1) or name:find("^SM_ArchiveCabinet") or name:find("^SM_ArchiveRecordRack") then
			assign(part, "Steel")
		elseif name:find("^SM_CRT_") and size.Magnitude > 2.5 and color.G < .27 and color.B > color.R then
			assign(part, "Steel")
		elseif (name == "SM_Reception_HeroDesk" or name == "SM_Reception_DeskFixturesAndBenches")
			and color.R > color.G * 1.14 and color.R > .17 and size.Magnitude > 4 then
			assign(part, "Timber")
		end
	end
end

function Art.Loop(root)
	local function paint(part)
		if part:IsA("BasePart") and part.Transparency < .15 then
			local material, name = part.Material, part.Name:lower()
			if material == Enum.Material.Asphalt or material == Enum.Material.Pavement or name:find("^sm_road")
				or name:find("asphalt", 1, true) then
				assign(part, "Asphalt")
			elseif material == Enum.Material.Wood or material == Enum.Material.WoodPlanks
				or name:find("siding", 1, true) then
				assign(part, "Timber")
			elseif material == Enum.Material.Concrete then
				assign(part, "Concrete")
			elseif (material == Enum.Material.Metal or material == Enum.Material.DiamondPlate)
				and (name:find("clock", 1, true) or name:find("machin", 1, true)
					or name:find("shelf", 1, true) or name:find("shelv", 1, true)) then
				assign(part, "Steel")
			end
		end
	end
	for _, part in root:GetDescendants() do paint(part) end
	-- Reality Shift swaps models while retaining the material assignment rules.
	root.DescendantAdded:Connect(paint)
end

return Art
