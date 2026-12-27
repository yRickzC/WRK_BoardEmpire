local Lobby = {}
local rankingSize = 5

local function bindRanking(board)
	local panel = board.Leaderboard.Display
	local status = panel.Status
	local rows = table.create(rankingSize)
	for index = 1, rankingSize do
		rows[index] = panel["Row" .. index]
	end

	return function(entries)
		for index, row in ipairs(rows) do
			local entry = entries and entries[index]
			row.Visible = entry ~= nil
			if entry then
				row.PlayerName.Text = entry.name
				row.Wins.Text = tostring(entry.wins)
			end
		end
		status.Visible = entries == nil or #entries == 0
		status.Text = if entries then "Nenhuma vitória registrada" else "Ranking indisponível"
	end
end

local function bindShop(shop, enter)
	local attachment = shop.GameTable.Interaction
	local prompt = attachment.Play
	prompt.Triggered:Connect(function(player)
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not root or not humanoid or humanoid.Health <= 0 then return end
		if (root.Position - attachment.WorldPosition).Magnitude > prompt.MaxActivationDistance then return end
		enter(player)
	end)
end

function Lobby.bind(model, games)
	local displays = {}
	for _, game in ipairs(games) do
		displays[game.id] = bindRanking(model.TownSquareLeaderboards[game.id])
		bindShop(model.GameShops[game.id], game.enter)
	end
	return model.LobbySpawn, displays, rankingSize
end

return Lobby
