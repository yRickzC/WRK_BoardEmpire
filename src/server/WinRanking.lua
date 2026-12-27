local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local WinRanking = {}

function WinRanking.start(storeName, limit, display)
	local previewScores = if RunService:IsStudio() then {} else nil
	local store = if previewScores then nil else DataStoreService:GetOrderedDataStore(storeName)
	local names = {}
	local lastEntries
	local refreshPending = false
	local pendingWrites = 0

	local function username(userId)
		local online = Players:GetPlayerByUserId(userId)
		if online then names[userId] = online.Name end
		if not names[userId] then
			local ok, name = pcall(Players.GetNameFromUserIdAsync, Players, userId)
			if ok then names[userId] = name end
		end
		return names[userId] or ("Jogador " .. userId)
	end

	local function refresh()
		local entries = {}
		if previewScores then
			for userId, wins in pairs(previewScores) do
				table.insert(entries, {userId = userId, wins = wins})
			end
			table.sort(entries, function(a, b)
				if a.wins == b.wins then return a.userId < b.userId end
				return a.wins > b.wins
			end)
		else
			local ok, result = pcall(function()
				return store:GetSortedAsync(false, limit, 1):GetCurrentPage()
			end)
			if not ok then
				warn("Falha ao consultar ranking " .. storeName .. ": " .. tostring(result))
				display(lastEntries)
				return
			end
			for _, entry in ipairs(result) do
				local userId = tonumber(string.match(entry.key, "^User_(%d+)$"))
				if userId then table.insert(entries, {userId = userId, wins = entry.value}) end
			end
		end

		local visible = {}
		for index = 1, math.min(limit, #entries) do
			local entry = entries[index]
			visible[index] = {name = username(entry.userId), wins = entry.wins}
		end
		lastEntries = visible
		display(visible)
	end

	local function scheduleRefresh(seconds)
		if refreshPending then return end
		refreshPending = true
		task.delay(seconds, function()
			refresh()
			refreshPending = false
		end)
	end

	scheduleRefresh(0)
	if store then
		task.spawn(function()
			while task.wait(60) do
				scheduleRefresh(0)
			end
		end)
		game:BindToClose(function()
			while pendingWrites > 0 do task.wait() end
		end)
	end

	return function(player)
		local userId = player.UserId
		names[userId] = player.Name
		if previewScores then
			previewScores[userId] = (previewScores[userId] or 0) + 1
			scheduleRefresh(0)
			return
		end
		if userId <= 0 then return end

		pendingWrites += 1
		task.spawn(function()
			local ok, result = pcall(store.IncrementAsync, store, "User_" .. userId, 1)
			pendingWrites -= 1
			if ok then
				scheduleRefresh(3)
			else
				warn("Falha ao registrar vitória em " .. storeName .. ": " .. tostring(result))
			end
		end)
	end
end

return WinRanking
