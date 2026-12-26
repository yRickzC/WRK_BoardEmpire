local Board = require(script.Parent.Shared)
local TradeRules = {}

function TradeRules.ownsHarbor(state, player, port)
	local edge = Board.edges[port]
	return edge ~= nil and edge.port ~= nil
		and (math.abs(state.houses[edge.a]) == player or math.abs(state.houses[edge.b]) == player)
end

function TradeRules.rate(state, player, destination, port, give)
	if destination == "Bank" then return 4 end
	if destination == "Harbor" and TradeRules.ownsHarbor(state, player, port) then
		local cargo = Board.edges[port].port
		if cargo == 0 then return 3 end
		if cargo == give then return 2 end
	end
	return nil
end

local function isInteger(value, min, max)
	return type(value) == "number" and value >= min and value <= max and value % 1 == 0
end

function TradeRules.validate(state, player, request)
	if state.phase ~= "Build" or state.turn ~= player or state.actor ~= nil then return nil end
	local give, receive = request.give, request.receive
	if not isInteger(give, 1, #Board.goods) or not isInteger(receive, 1, #Board.goods) or give == receive then return nil end
	local hand = state.players[player].hand
	if request.destination == "Player" then
		local partner, offered, wanted = request.partner, request.offered, request.wanted
		if not isInteger(partner, 1, #state.players) or partner == player then return nil end
		if not isInteger(offered, 1, hand[give]) or not isInteger(wanted, 1, 19) then return nil end
		return {kind = "Swap", a = give, b = receive, partner = partner, offered = offered, wanted = wanted}
	end
	local port = request.port
	if request.destination == "Harbor" and not isInteger(port, 1, #Board.edges) then return nil end
	local rate = TradeRules.rate(state, player, request.destination, port, give)
	local amount = request.wanted
	if not rate or not isInteger(amount, 1, math.min(math.floor(hand[give] / rate), state.bank[receive])) then return nil end
	return {kind = "Trade", a = give, b = receive, amount = amount, rate = rate}
end

function TradeRules.canCompleteSwap(state, player, action)
	return state.phase == "Build" and state.turn == player and state.actor == nil
		and state.players[player].hand[action.a] >= action.offered
		and state.players[action.partner].hand[action.b] >= action.wanted
end

return TradeRules
