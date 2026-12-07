local Layout = {}

Layout.Space = table.freeze({ xs = 4, sm = 8, md = 16, lg = 24, xl = 32, section = 40 })

local stationPages = { Configure = true, Join = true, Party = true, Edit = true, Invites = true }

function Layout.Resolve(viewport, touch, page, gallery)
	local station = stationPages[page] == true
	local portrait = viewport.X < viewport.Y and (touch or viewport.X < 640)
	local compact = viewport.Y < 530 and not portrait
	local maxHeight = if not station then 808 elseif portrait or gallery then 632 elseif compact then 402 else 480
	local viewportHeight = math.floor(viewport.Y * (if compact then .96 elseif portrait then .93 else .86))
	local height = math.min(maxHeight, viewportHeight)
	local preferredWidth = viewport.X * (if touch or viewport.X < 790 then .96 else .86)
	local width = math.floor(math.min(if station then 984 else 1440, preferredWidth,
		if portrait then preferredWidth else viewportHeight * (if compact then 2.65 else 1.92) + 112))
	local horizontalNav = not station and (portrait or (touch and compact) or width < 820)
	local sidebar = if station or horizontalNav then 0 else 188
	local padding = if compact or portrait then Layout.Space.md else Layout.Space.lg
	local header = if compact then 52 elseif portrait then 60 else 68
	local navHeight = if horizontalNav then 48 else 0
	local contentWidth = math.max(1, width - sidebar - padding * 2)
	return {
		compact = compact, narrow = portrait or contentWidth < 590, touch = touch,
		width = width, height = height, padding = padding, header = header, sidebar = sidebar,
		horizontalNav = horizontalNav, navHeight = navHeight, station = station,
		contentWidth = contentWidth, bodyTop = header + navHeight + padding,
		bodyLeft = sidebar + padding, footerHeight = if compact then 52 else 56,
	}
end

return Layout
