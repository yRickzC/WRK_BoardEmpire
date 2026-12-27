local Board = require(script.Parent.Shared)
local TradeRules = {}
local bankRate = 4

function TradeRules.ownsHarbor(state, player, port)
	local edge = Board.edges[port]
	return edge ~= nil and edge.port ~= nil
		and (math.abs(state.houses[edge.a]) == player or math.abs(state.houses[edge.b]) == player)
end

function TradeRules.rate(state, player, destination, port, give)
	if destination == "Bank" then return bankRate end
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

local function readBundle(bundle)
	if type(bundle) ~= "table" then return nil end
	local amounts = table.create(#Board.goods, 0)
	for resource, amount in pairs(bundle) do
		if not isInteger(resource, 1, #Board.goods) or not isInteger(amount, 0, 2^53 - 1) then return nil end
		amounts[resource] = amount
	end
	return amounts
end

function TradeRules.fits(hand, amounts)
	for resource, amount in ipairs(amounts) do
		if amount > hand[resource] then return false end
	end
	return true
end

function TradeRules.maritimeCredit(state, player, destination, port, give)
	if destination == "Bank" then
		local total = 0
		for _, amount in ipairs(give) do total += amount end
		if total % bankRate ~= 0 then return nil end
		return total / bankRate
	end

	local credit = 0
	for resource, amount in ipairs(give) do
		if amount == 0 then continue end
		local rate = TradeRules.rate(state, player, destination, port, resource)
		if not rate or amount % rate ~= 0 then return nil end
		credit += amount / rate
	end
	return credit
end

function TradeRules.validate(state, player, request)
	if state.phase ~= "Build" or state.turn ~= player or state.actor ~= nil then return nil end
	local give, receive = readBundle(request.give), readBundle(request.receive)
	local hand = state.players[player].hand
	if not give or not receive or not TradeRules.fits(hand, give) then return nil end
	local offered, wanted = 0, 0
	for resource = 1, #Board.goods do
		offered += give[resource]
		wanted += receive[resource]
	end
	if offered == 0 and wanted == 0 then return nil end
	if request.destination == "Player" then
		local partner = request.partner
		if not isInteger(partner, 1, #state.players) or partner == player then return nil end
		return {kind = "Swap", give = give, receive = receive, partner = partner}
	end
	local port = request.port
	if request.destination == "Harbor" and not isInteger(port, 1, #Board.edges) then return nil end
	local credit = TradeRules.maritimeCredit(state, player, request.destination, port, give)
	if wanted == 0 or credit ~= wanted then return nil end
	if request.destination == "Harbor" then
		for resource = 1, #Board.goods do
			if give[resource] > 0 and receive[resource] > 0 then return nil end
		end
	end
	return {kind = "Trade", give = give, receive = receive}
end

function TradeRules.canCompleteSwap(state, player, action)
	return state.phase == "Build" and state.turn == player and state.actor == nil
		and TradeRules.fits(state.players[player].hand, action.give)
		and TradeRules.fits(state.players[action.partner].hand, action.receive)
end

return TradeRules
