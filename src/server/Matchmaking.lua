local Matchmaking = {}
local maxSeats = 4

function Matchmaking.create(Players, remote, eligible, startMatch)
	local menus, parties, invitations = {}, {}, {}
	local waiting

	local function send(player, view, data)
		if player.Parent == Players then remote:FireClient(player, "Menu", view, data) end
	end

	local function occupiedSeats(party)
		local total = #party.members + party.bots
		for _ in pairs(party.pending) do total += 1 end
		return total
	end

	local function refresh(party)
		local seats, candidates = {}, {}
		for _, player in ipairs(party.members) do
			table.insert(seats, {name = player.Name, ready = true})
		end
		for _ = 1, party.bots do
			table.insert(seats, {name = "Bot", ready = true, bot = true})
		end
		for player in pairs(party.pending) do table.insert(seats, {name = player.Name, ready = false}) end
		for _, player in ipairs(Players:GetPlayers()) do
			if eligible(player) and not parties[player] and not invitations[player] and player ~= waiting then
				table.insert(candidates, {id = player.UserId, name = player.Name})
			end
		end
		table.sort(candidates, function(a, b) return a.name:lower() < b.name:lower() end)
		for _, player in ipairs(party.members) do
			send(player, "Party", {seats = seats, candidates = candidates, leader = player == party.leader,
				ready = #party.members + party.bots >= 2})
		end
	end

	local function clearInvite(player, party)
		party.pending[player] = nil
		if invitations[player] == party then invitations[player] = nil end
	end

	local function remove(player)
		menus[player] = nil
		if waiting == player then waiting = nil end
		local invite = invitations[player]
		if invite then
			clearInvite(player, invite)
			refresh(invite)
		end
		local party = parties[player]
		if not party then return end
		parties[player] = nil
		if player == party.leader then
			for member in pairs(party.pending) do
				clearInvite(member, party)
				send(member, "Close")
			end
			for _, member in ipairs(party.members) do
				parties[member] = nil
				send(member, "Close")
			end
		else
			table.remove(party.members, table.find(party.members, player))
			refresh(party)
		end
	end

	local function open(player)
		if not eligible(player) then return end
		if parties[player] then refresh(parties[player]) return end
		if invitations[player] then return end
		menus[player] = true
		send(player, player == waiting and "Queue" or "Choose")
	end

	local function request(player, action, targetId)
		if action == "Close" then
			remove(player)
			send(player, "Close")
			return
		end
		if not eligible(player) then return end
		if action == "Accept" then
			local party = invitations[player]
			if not party then return end
			clearInvite(player, party)
			parties[player] = party
			table.insert(party.members, player)
			refresh(party)
			return
		end
		if not menus[player] and not parties[player] then return end
		local party = parties[player]
		if action == "Random" and not party and not invitations[player] then
			if waiting and waiting ~= player and eligible(waiting) then
				local partner = waiting
				waiting = nil
				if startMatch({partner, player}, true) then
					menus[player], menus[partner] = nil, nil
					return
				end
			end
			waiting = player
			send(player, "Queue")
		elseif action == "Party" and not party and not invitations[player] then
			if waiting == player then waiting = nil end
			party = {leader = player, members = {player}, pending = {}, bots = 0}
			parties[player] = party
			refresh(party)
		elseif party and party.leader == player then
			if action == "Refresh" then
				refresh(party)
			elseif action == "AddBot" and occupiedSeats(party) < maxSeats then
				party.bots += 1
				refresh(party)
			elseif action == "RemoveBot" and party.bots > 0 then
				party.bots -= 1
				refresh(party)
			elseif action == "Invite" and typeof(targetId) == "number" then
				if occupiedSeats(party) >= maxSeats then return end
				local target
				for _, candidate in ipairs(Players:GetPlayers()) do
					if candidate.UserId == targetId then target = candidate break end
				end
				if not target or not eligible(target) or parties[target] or invitations[target] or waiting == target then
					refresh(party)
					return
				end
				party.pending[target] = true
				invitations[target] = party
				send(target, "Invite", player.Name)
				refresh(party)
				task.delay(45, function()
					if invitations[target] ~= party then return end
					clearInvite(target, party)
					send(target, "Close")
					refresh(party)
				end)
			elseif action == "Start" and #party.members + party.bots >= 2 then
				local members = table.clone(party.members)
				if not startMatch(members, false, party.bots) then
					send(player, "Notice", "Um jogador está indisponível. Tente novamente.")
					return
				end
				remove(player)
				for _, member in ipairs(members) do menus[member] = nil end
			end
		end
	end

	return {open = open, request = request, remove = remove}
end

return Matchmaking
