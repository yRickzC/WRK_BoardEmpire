local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Rules = require(script.Parent.Rules)
local Match = require(script.Parent.Match)
local Bot = require(script.Parent.Bot)
local Trade = require(ReplicatedStorage.TradeRules)
local MatchSessions = {}

function MatchSessions.create(remote, recordWin, returnToLobby)
	local sessions = {}
	local sequence = 0

	local function send(player, room, rolled)
		local state = room.state
		local seat = room.seats[player]
		local isActor = (state.actor or state.turn) == seat
		local missing = isActor and state.phase == "Build" and {} or nil
		local options = not room.offer and (isActor or state.phase == "Won") and Match.options(state, missing) or {}
		room.options[player] = options
		local view = table.clone(state)
		view.seat, view.me = seat, state.players[seat]
		view.names = table.clone(state.names)
		view.names[seat] = "Você"
		view.roadsMissingMaterials = missing
		view.tradeFeedback = room.feedback[seat]
		view.players = {}
		for index, data in ipairs(state.players) do
			local points = data.points
			if index ~= seat and state.phase ~= "Won" then points = points - data.cards[5] - data.fresh[5] end
			view.players[index] = {points = points, length = data.length, knights = data.knights, total = Rules.total(data.hand),
				developmentTotal = Rules.total(data.cards) + Rules.total(data.fresh)}
		end
		local offer = room.offer
		if offer and offer.receiver == seat then
			local terms = offer.action
			if seat == offer.owner then
				view.incomingOffer = {from = terms.partner, action = {give = terms.receive, receive = terms.give}}
			else
				view.incomingOffer = {from = offer.owner, action = terms}
			end
		end
		remote:FireClient(player, view, options, room.version, rolled, room.id)
	end

	local function publish(room, action)
		local state = room.state
		if state.phase == "Won" and room.ranked and not room.credited then
			room.credited = true
			if room.members[state.turn] then recordWin(room.members[state.turn]) end
		end
		room.version = room.version + 1
		local version = room.version
		local rolled = action ~= nil and (action.kind == "OpeningRoll" or action.kind == "Roll")
		for player in pairs(room.seats) do send(player, room, rolled) end
		if state.phase ~= "Won" and not room.offer and not room.members[state.actor or state.turn] and next(room.seats) then
			task.delay(rolled and 1.75 or 0.65, function()
				if room.version ~= version or not next(room.seats) then return end
				local move = Bot.choose(state, Match.options(state, nil, true))
				if move then
					Match.apply(state, move)
					publish(room, move)
				end
			end)
		end
	end

	local function finishOffer(room, accepted)
		local offer = room.offer
		room.offer = nil
		if accepted then Match.apply(room.state, offer.action) end
		local status = accepted and "Accepted" or "Declined"
		room.feedback[offer.owner] = {status = status, partner = offer.action.partner}
		publish(room)
	end

	local function offerTrade(room, offer)
		room.offer = offer
		room.feedback[offer.owner] = {status = "Waiting", partner = offer.action.partner}
		publish(room)
		task.delay(35, function()
			if room.offer == offer then finishOffer(room, false) end
		end)
	end

	local function negotiate(room, seat, request)
		local action = Trade.validate(room.state, seat, request)
		local status = "Unavailable"
		if action and action.kind == "Swap" then
			if room.members[action.partner] then
				offerTrade(room, {owner = seat, receiver = action.partner, action = action})
				return
			end
			local accepted = Trade.canCompleteSwap(room.state, seat, action)
				and Bot.acceptTrade(room.state, action.partner, action.receive, action.give)
			if accepted then Match.apply(room.state, action) end
			status = accepted and "Accepted" or "Declined"
		elseif action then
			Match.apply(room.state, action)
			status = "Accepted"
		end
		room.feedback[seat] = {status = status}
		publish(room)
	end

	local function answerOffer(room, seat, response)
		local offer = room.offer
		if seat ~= offer.receiver or typeof(response) ~= "table" then return end
		if response.kind == "AnswerOffer" and typeof(response.accept) == "boolean" then
			finishOffer(room, response.accept and Trade.canCompleteSwap(room.state, offer.owner, offer.action))
		elseif response.kind == "CounterOffer" then
			local fromOwner = seat == offer.owner
			local give, receive = response.give, response.receive
			if not fromOwner then give, receive = receive, give end
			local action = Trade.validate(room.state, offer.owner, {
				destination = "Player", partner = offer.action.partner, give = give, receive = receive,
			})
			if action and Trade.canCompleteSwap(room.state, offer.owner, action) then
				offerTrade(room, {owner = offer.owner, receiver = fromOwner and action.partner or offer.owner, action = action})
			else
				finishOffer(room, false)
			end
		end
	end

	local function start(players, ranked, botCount)
		botCount = botCount or 0
		sequence = sequence + 1
		local names = {}
		for seat, player in ipairs(players) do names[seat] = player.Name end
		for _ = 1, botCount do names[#names + 1] = "Bot" end
		local room = {id = sequence, version = 0, state = Rules.new(names), seats = {}, members = players,
			ranked = ranked and botCount == 0, options = {}, feedback = {}, synced = {}}
		for seat, player in ipairs(players) do
			room.seats[player] = seat
			sessions[player] = room
			player.Character:Destroy()
		end
		publish(room)
	end

	local function remove(player)
		local room = sessions[player]
		if not room then return end
		local seat = room.seats[player]
		local offer = room.offer
		sessions[player], room.seats[player], room.members[seat], room.options[player], room.synced[player] = nil, nil, nil, nil, nil
		if room.state.phase == "Won" then return end
		room.state.names[seat] = "Bot"
		room.ranked = false
		if offer and (seat == offer.owner or seat == offer.action.partner) then
			finishOffer(room, false)
		else
			publish(room)
		end
	end

	local function request(player, version, index, matchId)
		local room = sessions[player]
		if not room then return end
		if version == "Sync" and not room.synced[player] then
			room.synced[player] = true
			send(player, room, false)
			return
		end
		if matchId ~= room.id or version ~= room.version then return end
		local seat = room.seats[player]
		if room.offer then
			answerOffer(room, seat, index)
			return
		end
		if typeof(index) == "table" then
			if room.state.turn == seat and room.state.phase == "Build" and room.state.actor == nil then
				negotiate(room, seat, index)
			end
			return
		end
		if typeof(index) ~= "number" then return end
		local action = room.options[player][index]
		if not action then return end
		if action.kind == "ReturnToLobby" then
			if room.state.phase ~= "Won" then return end
			remove(player)
			remote:FireClient(player, nil)
			returnToLobby(player)
		else
			table.clear(room.feedback)
			Match.apply(room.state, action)
			publish(room, action)
		end
	end

	return {start = start, request = request, remove = remove, contains = function(player) return sessions[player] ~= nil end}
end

return MatchSessions
