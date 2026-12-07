local chapters = {
	{ id = "the-loop", name = "The Loop", number = "01", genre = "Cooperative road horror",
		duration = "15–25 min", description = "Deliver a package to a district that changes its roads.", available = true },
	{ id = "vertical-town", name = "Vertical Town", number = "02" },
	{ id = "drowned-streets", name = "Drowned Streets", number = "03" },
	{ id = "dead-letter-office", name = "Dead Letter Office", number = "04" },
}
for _, chapter in chapters do
	table.freeze(chapter)
end

return table.freeze({
	LobbyPlaceId = 99651524946277,
	UniverseId = 10781475640,
	Chapter01PlaceId = 73075545151364,
	MaxLobbyPlayers = 24,
	BayCount = 4,
	MaxPartyPlayers = 4,
	DefaultPartyCapacity = 4,
	DefaultPrivacy = "Public",
	ConfigurationTimeout = 45,
	ExitGracePeriod = 5,
	CountdownDuration = 10,
	ArrivalTimeout = 45,
	InviteExpiration = 60,
	SessionLifetime = 600,
	LeaderboardRefreshInterval = 90,
	PhysicalLeaderboardSize = 10,
	DetailedLeaderboardSize = 50,
	BayInteractionDistance = 13,
	Chapters = table.freeze(chapters),
})
