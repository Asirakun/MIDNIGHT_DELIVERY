local Shared = game:GetService("ReplicatedStorage"):WaitForChild("NOXShared")
local T = require(Shared.Theme)
local UI = require(script.Parent.Components)

local Surface = {}
local stateColors = {
	["79B6A1"] = T.success, ["65BAC7"] = T.cyan, ["FFB45B"] = T.amber, ["B83F3F"] = T.danger:Lerp(T.text, .22),
}

local function dispatch(gui)
	local label = gui:FindFirstChildOfClass("TextLabel")
	if not label then return end
	local plate = UI.Create("Frame", gui, "TerminalFace", {
		Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, BackgroundColor3 = T.background,
	})
	UI.Panel(plate)
	local brand = UI.Label(gui, "CompanyLabel", "NØX EXPRESS   /   DISPATCH", 22, T.amber, T.display, 38)
	brand.Position, brand.Size, brand.ZIndex = UDim2.fromOffset(30, 19), UDim2.new(1, -60, 0, 38), 2
	label.Position, label.Size = UDim2.fromOffset(30, 61), UDim2.new(1, -60, 1, -83)
	label.BackgroundTransparency, label.ZIndex, label.Font = 1, 2, T.mono
	UI.Create("UITextSizeConstraint", label, "ReadoutLimit", { MaxTextSize = 41 })
	local function tint()
		local color = stateColors[label.TextColor3:ToHex():upper()]
		if color and label.TextColor3 ~= color then label.TextColor3 = color end
	end
	label:GetPropertyChangedSignal("TextColor3"):Connect(tint)
	tint()
end

local function hall(gui)
	local parent = gui.Parent
	if not parent or not parent.Name:match("^Screen") then return end
	UI.Create("Frame", gui, "RecordBackdrop", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = T.background, BorderSizePixel = 0 })
	for _, label in gui:GetChildren() do
		if label:IsA("TextLabel") then
			label.ZIndex = 2
			if label.Position.Y.Offset <= 8 then
				label.TextColor3, label.Font = T.amber, T.display
			else
				label.TextColor3, label.Font = T.text, T.mono
			end
		end
	end
end

function Surface.Connect(lobby)
	local function update(gui)
		if not gui:IsA("SurfaceGui") then return end
		task.defer(function()
			if not gui.Parent or gui:FindFirstChild("TerminalFace") or gui:FindFirstChild("RecordBackdrop") then return end
			if gui.Name == "DispatchStatus" then
				dispatch(gui)
			elseif gui:FindFirstAncestor("CourierHall") then
				hall(gui)
			end
		end)
	end
	lobby.DescendantAdded:Connect(update)
	for _, obj in lobby:GetDescendants() do update(obj) end
end

return Surface
