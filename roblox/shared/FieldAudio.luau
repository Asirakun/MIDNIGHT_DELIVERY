local Debris = game:GetService("Debris")
local SoundService = game:GetService("SoundService")
local Devices = require(script.Parent.FieldEquipment)

local Audio = {}

function Audio.Play(key, parent, volume, radio)
	local id = Devices.AudioIds[key]
	if not id then return end
	local sound = Instance.new("Sound")
	sound.Name, sound.SoundId, sound.Volume = key, "rbxassetid://" .. id, math.clamp(volume, 0, 1)
	sound.RollOffMinDistance, sound.RollOffMaxDistance = 3, 24
	if radio then
		local filter = Instance.new("EqualizerSoundEffect")
		filter.LowGain, filter.MidGain, filter.HighGain = -14, 1.4, -10
		filter.Parent = sound
		local compressor = Instance.new("CompressorSoundEffect")
		compressor.Threshold, compressor.Ratio, compressor.Parent = -19, 3, sound
	end
	sound.Parent = parent or SoundService
	sound:Play()
	Debris:AddItem(sound, 6)
	return sound
end

return Audio
