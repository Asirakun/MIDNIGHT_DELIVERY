local Players = game:GetService("Players")
local Hall = {}
Hall.__index = Hall
local dark, steel, cream = Color3.fromHex("182630"), Color3.fromHex("454C50"), Color3.fromHex("D6C9AD")
local podiumColors = { Color3.fromHex("A0814A"), Color3.fromHex("78878D"), Color3.fromHex("94634E") }

local function part(parent, name, size, position, color, collision)
	local item = Instance.new("Part")
	item.Name, item.Size, item.Position, item.Color = name, size, position, color
	item.Material, item.Anchored = Enum.Material.Metal, true
	item.CanTouch, item.CanCollide = false, collision == true
	item.Parent = parent
	return item
end

local function panel(parent, title, size, y, textSize, color, font)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.new(1, -26, 0, size)
	label.Position = UDim2.fromOffset(13, y)
	label.Font, label.Text, label.TextSize, label.TextColor3 = font, title, textSize, color
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextYAlignment = Enum.TextYAlignment.Center
	label.TextTruncate = Enum.TextTruncate.AtEnd
	label.Parent = parent
	return label
end

local function surface(part)
	local ui = Instance.new("SurfaceGui")
	ui.Face, ui.LightInfluence = Enum.NormalId.Front, .10
	ui.CanvasSize = Vector2.new(450, 520)
	ui.Parent = part
	return ui
end

local function mannequin(parent, anchor)
	local m = Instance.new("Model")
	m.Name = "CourierMannequin"
	for _, item in {
		{ "Torso", Vector3.new(1.95, 2.05, 1.0), Vector3.new(0, 2.93, 0), dark },
		{ "Head", Vector3.new(.96, .95, .93), Vector3.new(0, 4.4, 0), steel },
		{ "Visor", Vector3.new(.90, .20, .1), Vector3.new(0, 4.42, -.48), dark },
		{ "LeftArm", Vector3.new(.52, 2.0, .55), Vector3.new(-1.23, 2.87, 0), steel },
		{ "RightArm", Vector3.new(.52, 2.0, .55), Vector3.new(1.23, 2.87, 0), steel },
		{ "LeftLeg", Vector3.new(.79, 1.88, .77), Vector3.new(-.48, .94, 0), dark },
		{ "RightLeg", Vector3.new(.79, 1.88, .77), Vector3.new(.48, .94, 0), dark },
	} do
		part(m, item[1], item[2], anchor.Position + item[3], item[4])
	end
	m.Parent = parent
	return m
end

function Hall.Build(lobby, staff, rows)
	local old = lobby:FindFirstChild("CourierHall")
	if old then old:Destroy() end
	local model = Instance.new("Model")
	model.Name = "CourierHall"
	local center = Vector3.new(76, 0, 86.4)
	part(model, "LeaderboardFrame", Vector3.new(43.8, 15.5, 1.45), center + Vector3.new(0, 8.05, 0), steel)
	local header = part(model, "CompanyHeader", Vector3.new(42.6, 2.35, .38), center + Vector3.new(0, 14.1, -.88), dark)
	local ui = surface(header)
	ui.CanvasSize = Vector2.new(1100, 66)
	panel(ui, "NØX EXPRESS   /   HALL OF DISTINGUISHED COURIERS", 66, 0, 37, cream, Enum.Font.GothamBold)
	local screens, podiums = {}, {}
	for index, category in staff.Categories do
		local x = (index - 2) * 14.3
		local p = part(model, "Screen" .. category.field:gsub("^Total", ""), Vector3.new(13.3, 9.7, .50),
			center + Vector3.new(x, 7.66, -1), dark)
		local board = surface(p)
		panel(board, category.name:upper(), 54, 6, 29, cream, Enum.Font.GothamBold)
		local list = {}
		for row = 1, rows do
			list[row] = panel(board, "", 37, 62 + (row - 1) * 39, 23, cream, Enum.Font.Code)
		end
		local empty = panel(board, "", 106, 200, 24, cream, Enum.Font.Code)
		empty.TextXAlignment = Enum.TextXAlignment.Center
		screens[category.id] = { rows = list, empty = empty, status = panel(board, "", 33, 479, 19, cream, Enum.Font.Code) }
		local rank = ({ 2, 1, 3 })[index]
		local height = ({ 1.75, 1.25, .9 })[rank]
		local location = center + Vector3.new(x, 0, -10.5)
		local base = part(model, string.format("PodiumRank%02d", rank), Vector3.new(5.5, height, 4.1),
			location + Vector3.yAxis * (height / 2), podiumColors[rank], true)
		local labelUi = surface(base)
		labelUi.CanvasSize = Vector2.new(380, 100)
		local label = panel(labelUi, "", 86, 3, 28, Color3.fromHex("101419"), Enum.Font.GothamBold)
		local anchor = part(model, string.format("AvatarAnchor%02d", rank), Vector3.one * .12,
			location + Vector3.yAxis * (height + .02), dark)
		anchor.Transparency = 1
		local lamp = part(model, "PodiumLamp" .. rank, Vector3.new(2.1, .27, .62),
			location + Vector3.new(0, 11.2, -.55), steel)
		local spot = Instance.new("SpotLight")
		spot.Face, spot.Range, spot.Angle, spot.Brightness = Enum.NormalId.Bottom, 16, 62, 2.4
		spot.Color, spot.Parent = cream, lamp
		podiums[rank] = { anchor = anchor, label = label, visual = mannequin(model, anchor) }
	end
	for index = -6, 6 do
		local stripe = part(model, "SafetyMark", Vector3.new(1.6, .024, .34),
			center + Vector3.new(index * 3.28, .02, -7.7), podiumColors[1])
		stripe.Orientation = Vector3.new(0, -24, 0)
	end
	local terminal = part(model, "DetailTerminal", Vector3.new(3.1, 3.4, 1.3),
		center + Vector3.new(23.2, 1.72, -5), dark, true)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText, prompt.ActionText = "Hall of Couriers", "Read global records"
	prompt.MaxActivationDistance, prompt.RequiresLineOfSight = 12, false
	prompt.Parent = terminal
	model.Parent = lobby
	return setmetatable({ model = model, screens = screens, podiums = podiums, prompt = prompt }, Hall)
end

function Hall:Update(snapshot)
	for id, screen in self.screens do
		local result = snapshot[id]
		for i, label in screen.rows do
			local row = result.rows[i]
			label.Text = if row then string.format("%02d  %-19s %5d", i, row.name, row.score) else ""
		end
		screen.empty.Text = if #result.rows > 0 then "" elseif result.status == "Available" then "NO VERIFIED RESULTS" else result.status:upper()
		screen.status.Text = if result.status == "Stale" then "LAST VERIFIED SNAPSHOT" else "GLOBAL RECORDS • TOP 10"
	end
	for rank, podium in self.podiums do
		local row = snapshot.deliveries.rows[rank]
		local id = row and row.id
		podium.label.Text = string.format("%02d  %s", rank, row and row.name or "VACANT")
		if podium.id ~= id then
			podium.id = id
			podium.visual:Destroy()
			podium.visual = mannequin(self.model, podium.anchor)
			if id then
				task.spawn(function()
					local ok, avatar = pcall(Players.CreateHumanoidModelFromUserIdAsync, Players, id)
					if not ok then return end
					if podium.id ~= id or not self.model.Parent then avatar:Destroy(); return end
					for _, child in avatar:GetDescendants() do
						if child:IsA("LuaSourceContainer") or child:IsA("Sound") then child:Destroy()
						elseif child:IsA("BasePart") then
							child.Anchored, child.CanCollide, child.CanTouch, child.CanQuery = true, false, false, false
						end
					end
					local pivot = avatar:GetPivot()
					local bounds, size = avatar:GetBoundingBox()
					local offset = pivot.Position.Y - bounds.Position.Y + size.Y / 2
					avatar:PivotTo(podium.anchor.CFrame * CFrame.new(0, offset, 0))
					podium.visual:Destroy()
					podium.visual = avatar
					avatar.Parent = self.model
				end)
			end
		end
	end
end

return Hall
