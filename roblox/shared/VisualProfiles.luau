local Profiles = {}

Profiles.Quality = table.freeze({
	Low = { bloom = 0, depth = false, particles = 0, beams = false },
	Medium = { bloom = .035, depth = false, particles = .45, beams = false },
	High = { bloom = .07, depth = false, particles = .7, beams = true },
	Cinematic = { bloom = .11, depth = true, particles = 1, beams = true },
})

function Profiles.QualityName(value)
	if value == "Standard" then return "High" end
	if type(value) == "string" and Profiles.Quality[value] then return value end
end

Profiles.World = table.freeze({
	Lobby = {
		brightness = 2, ambient = { 78, 77, 73 }, outdoor = { 88, 92, 98 },
		diffuse = .47, specular = .72, exposure = -.08, shadow = .30,
		density = .075, haze = .25, atmosphere = { 164, 176, 190 }, decay = { 79, 89, 105 },
	},
	TheLoop = {
		clock = .75, topShift = { 125, 148, 207 }, bottomShift = { 108, 122, 153 },
		brightness = 2.20, ambient = { 113, 122, 148 }, outdoor = { 150, 162, 184 },
		diffuse = .64, specular = .65, exposure = .31, shadow = .40,
		density = .13, haze = .63, atmosphere = { 90, 111, 152 }, decay = { 65, 79, 112 },
		grade = { brightness = .025, contrast = .025, saturation = -.10 },
	},
})

Profiles.Mood = table.freeze({
	["Normal Midnight"] = { exposure = 0, contrast = 0, saturation = 0, tint = { 255, 255, 255 } },
	Distortion = { exposure = -.07, contrast = .025, saturation = -.10, tint = { 230, 240, 255 } },
	Blackout = { exposure = -.28, contrast = .05, saturation = -.14, tint = { 218, 229, 250 } },
	Emergency = { exposure = -.11, contrast = .04, saturation = -.07, tint = { 255, 237, 219 } },
	Finale = { exposure = .02, contrast = .04, saturation = -.04, tint = { 255, 231, 208 } },
})

Profiles.Zone = table.freeze({
	Reception = { exposure = .04, tint = { 255, 243, 223 }, key = { 255, 224, 186 } },
	Garage = { exposure = -.035, tint = { 245, 250, 255 }, key = { 234, 231, 216 } },
	Locker = { exposure = .035, tint = { 232, 244, 255 }, key = { 205, 224, 229 } },
	Archive = { exposure = -.045, tint = { 241, 245, 227 }, key = { 228, 235, 203 } },
	ForgottenForest = { exposure = -.035, tint = { 228, 239, 255 }, key = { 165, 186, 207 } },
	House12 = { exposure = .03, tint = { 255, 241, 217 }, key = { 255, 218, 172 } },
	House404 = { exposure = -.025, tint = { 238, 244, 231 }, key = { 218, 228, 205 } },
	Apartment00 = { exposure = -.05, tint = { 229, 241, 255 }, key = { 185, 209, 224 } },
	SilentStore = { exposure = .035, tint = { 255, 245, 231 }, key = { 241, 223, 193 } },
	GasStation = { exposure = .04, tint = { 240, 246, 255 }, key = { 216, 225, 239 } },
	ForgottenHill = { exposure = -.025, tint = { 229, 238, 255 }, key = { 170, 192, 222 } },
	ClockTower = { exposure = .015, tint = { 255, 239, 213 }, key = { 246, 206, 157 } },
})

Profiles.RouteMood = table.freeze({
	LOBBY = "Normal Midnight", PICKUP = "Normal Midnight", SCAN = "Normal Midnight",
	DELIVER = "Normal Midnight", SHIFT = "Distortion", EXTRACTION = "Finale",
	RESULTS = "Normal Midnight", FAILED = "Normal Midnight",
})

return table.freeze(Profiles)
