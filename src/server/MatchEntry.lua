local Matchmaking = require(script.Parent.Matchmaking)
local MatchSessions = require(script.Parent.MatchSessions)
local MatchEntry = {}

function MatchEntry.bind(players, remote, eligible, startSoloParty, recordWin, spawnInLobby)
	local sessions = MatchSessions.create(remote, recordWin, spawnInLobby)

	local function canJoin(player)
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		return not sessions.contains(player) and eligible(player) and humanoid ~= nil and humanoid.Health > 0
	end

	local lobby = Matchmaking.create(players, remote, canJoin, function(members, ranked, botCount)
		for _, player in ipairs(members) do
			if not canJoin(player) then return false end
		end
		if #members == 1 and botCount == 2 then
			startSoloParty(members[1])
		else
			sessions.start(members, ranked, botCount)
		end
		return true
	end)

	remote.OnServerEvent:Connect(function(player, version, index, matchId)
		if sessions.contains(player) then
			sessions.request(player, version, index, matchId)
		elseif version == "Menu" and eligible(player) then
			lobby.request(player, index, matchId)
		end
	end)
	players.PlayerRemoving:Connect(function(player)
		lobby.remove(player)
		sessions.remove(player)
	end)

	return {open = lobby.open, contains = sessions.contains, close = function(player)
		lobby.request(player, "Close")
	end}
end

return MatchEntry
