local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Interact = {}
Interact.Tag = "NOXChapterInteraction"
local callbacks = setmetatable({}, { __mode = "k" })
local pending, recent, remote = {}, {}, nil

local function setup()
	if remote then return end
	remote = Instance.new("RemoteEvent")
	remote.Name = "NOXInteractionIntent"
	remote.Parent = ReplicatedStorage
	Players.PlayerRemoving:Connect(function(player) pending[player], recent[player] = nil, nil end)
	remote.OnServerEvent:Connect(function(player, action, prompt, aim)
		if typeof(prompt) ~= "Instance" or not callbacks[prompt] or not prompt:IsDescendantOf(workspace) then return end
		if action == "Cancel" then
			if pending[player] and pending[player].prompt == prompt then pending[player] = nil end
			return
		end
		if action ~= "Begin" or not prompt.Enabled or not player.Character then return end
		local now = os.clock()
		if now - (recent[player] or 0) < .105 then return end
		recent[player] = now
		local entry = { prompt = prompt, character = player.Character }
		pending[player] = entry
		local function commit()
			if pending[player] ~= entry then return end
			pending[player] = nil
			if prompt.Enabled and prompt:IsDescendantOf(workspace) and player.Character == entry.character then callbacks[prompt](player, aim) end
		end
		if prompt.HoldDuration > 0 then task.delay(prompt.HoldDuration, commit) else commit() end
	end)
end

function Interact.Connect(prompt, callback)
	setup()
	callbacks[prompt] = callback
end

function Interact.Register(prompt, id)
	prompt.Style = Enum.ProximityPromptStyle.Custom
	prompt:SetAttribute("NOXInteraction", id)
	prompt:SetAttribute("NOXKey", prompt.KeyboardKeyCode.Name)
	prompt:SetAttribute("NOXPad", prompt.GamepadKeyCode.Name)
	CollectionService:AddTag(prompt, Interact.Tag)
end

function Interact.Clear(origin, target, params)
	local delta = target - origin
	if delta.Magnitude < .08 then return true end
	return workspace:Raycast(origin, delta.Unit * math.max(delta.Magnitude - .32, 0), params) == nil
end

function Interact.PlayerCanReach(player, target, distance, except)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character.PrimaryPart
	local head = character and character:FindFirstChild("Head")
	if not root or not humanoid or humanoid.Health <= 0 or not head or (root.Position - target.Position).Magnitude > distance then return false end
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = if except then { character, except } else { character }
	params.RespectCanCollide = true
	return Interact.Clear(head.Position, target.Position, params)
end

return Interact
