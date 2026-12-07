local SoundService = game:GetService("SoundService")
local Debris = game:GetService("Debris")
local shared = game:GetService("ReplicatedStorage"):WaitForChild("NOXShared")
local Staff = require(shared.StaffConfig)

local Audio = {}
local channels = {
	Warehouse = "music", Conveyor = "effects", Radio = "radio", Terminal = "ui", Confirm = "ui",
	Error = "ui", Ready = "ui", Invite = "ui", Departure = "effects", Engine = "effects",
}

function Audio.Play(name, looped)
	local id = Staff.AudioAssetIds[name]
	if type(id) ~= "number" or id <= 0 or id % 1 ~= 0 then return end
	local sound = Instance.new("Sound")
	sound.Name = "NOX_" .. name
	sound.SoundId = "rbxassetid://" .. id
	sound.SoundGroup = SoundService:FindFirstChild("NOX_" .. channels[name])
	sound.Volume = if looped then .33 else .6
	sound.Looped = looped == true
	sound.Parent = SoundService
	sound:Play()
	if not looped then Debris:AddItem(sound, 20) end
	return sound
end

return Audio
