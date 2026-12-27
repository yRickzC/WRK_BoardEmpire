local remote = game.ReplicatedStorage:WaitForChild("Empire")
local player = game:GetService("Players").LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local MatchMenu = require(script.Parent:WaitForChild("MatchMenu"))
local showMenu, destroyMenu = MatchMenu.create(playerGui, function(action, target)
	remote:FireServer("Menu", action, target)
end)
local boardView
local loadingBoard = false
local activeMatch

local function closeMatch()
	local match = activeMatch
	if not match then return end
	activeMatch = nil
	if match.destroy then match.destroy() end
end

local function openBoard(match)
	match.update, match.destroy = boardView.create(playerGui, function(version, request)
		remote:FireServer(version, request, match.id)
	end)
	match.update(table.unpack(match.pending))
	match.pending = nil
end

local stateConnection = remote.OnClientEvent:Connect(function(state, options, version, rolled, matchId)
	if state == "Menu" then
		showMenu(options, version)
		return
	end
	if not state then
		closeMatch()
		return
	end
	state.seat = state.seat or 1
	if not activeMatch or activeMatch.id ~= matchId then
		showMenu("Close")
		closeMatch()
		activeMatch = {id = matchId, version = 0}
	end
	local match = activeMatch
	if version <= match.version then return end
	match.version = version
	if match.update then
		match.update(state, options, version, rolled)
		return
	end
	match.pending = {state, options, version, rolled}
	if boardView then
		openBoard(match)
	elseif not loadingBoard then
		loadingBoard = true
		task.defer(function()
			local ok, result = pcall(require, script.Parent:WaitForChild("BoardView"))
			loadingBoard = false
			if not ok then
				warn("Falha ao carregar o tabuleiro: " .. tostring(result))
				return
			end
			boardView = result
			if activeMatch then openBoard(activeMatch) end
		end)
	end
end)

script.Destroying:Connect(function()
	stateConnection:Disconnect()
	closeMatch()
	destroyMenu()
end)

remote:FireServer("Sync")
