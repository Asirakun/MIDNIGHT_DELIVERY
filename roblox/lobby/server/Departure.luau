local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local BayLighting = require(script.Parent.BayLighting)

local Departure = {}

local function snapshots(parts)
	local records = {}
	for _, part in parts do
		records[part] = part.CFrame
	end
	return records
end

local function move(records, offset)
	for part, transform in records do
		if part.Parent then part.CFrame = transform + offset end
	end
end

local function sweep(duration, advance)
	local start = workspace:GetServerTimeNow()
	repeat
		local linear = math.min((workspace:GetServerTimeNow() - start) / duration, 1)
		advance(TweenService:GetValue(linear, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut))
		if linear >= 1 then break end
		RunService.Heartbeat:Wait()
	until false
end

function Departure.Play(bay, show, valid)
	if not valid() then return false end
	local van
	local garage = snapshots(bay.doors)
	local function restore()
		BayLighting.SwitchHeadlights(bay.headlights or {}, false)
		move(garage, Vector3.zero)
		if van then move(van, Vector3.zero) end
		for _, door in bay.rearDoors or {} do
			door.model:PivotTo(door.closed * CFrame.Angles(0, door.angle, 0))
		end
	end
	local ok, played = pcall(function()
		local target = bay.vanOrigin.Position + Vector3.yAxis * 3.1
		show("Cutscene", { camera = bay.camera.Position, target = target, cabin = bay.cabin.Position })
		sweep(1.12, function(p)
			move(garage, Vector3.yAxis * (4.5 * p))
			for _, door in bay.rearDoors or {} do
				door.model:PivotTo(door.closed * CFrame.Angles(0, door.angle * (1 - p), 0))
			end
		end)
		if not valid() then return false end
		BayLighting.SwitchHeadlights(bay.headlights or {}, true)
		van = snapshots(bay.van)
		local offset = bay.exit.Position - bay.vanOrigin.Position
		sweep(2.8, function(p) move(van, offset * p) end)
		if not valid() then return false end
		show("Loading")
		return true
	end)
	if not ok or not played then
		restore()
		if not ok then warn("NØX departure interrupted", played) end
		return false
	end
	return true, restore
end

return Departure
