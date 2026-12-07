local lobby = workspace:WaitForChild("NOXLobby", 15)
if not lobby then
	warn("Missing Night Shift Terminal model")
	return
end
require(script.Parent.LobbyController).Start(lobby)
