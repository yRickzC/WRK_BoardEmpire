local B=require(game.ReplicatedStorage.Shared)
local TradeRules=require(game.ReplicatedStorage.TradeRules)
local R=require(script.Parent.Rules)
local Bot={}

local function value(s,v)
	local score=B.nodes[v].port and 2 or 0
	for _,t in B.nodes[v].tiles do
		score = score + math.max(0,6-math.abs(7-s.numbers[t]))
	end
	return score
end

function Bot.choose(s,options)
	local id=s.actor or s.turn
	local hand=s.players[id].hand
	local function weight(o)
		local k,a,b=o.kind,o.a,o.b
		if k=="City" then return 100+value(s,a)
		elseif k=="Village" then return 90+value(s,a)
		elseif k=="Road" then
			local e=B.edges[a]
			local v=R.link(s,e.a) and e.b or e.a
			if R.open(s,v) then return 45+value(s,v) end
			local best=0
			for _,i in B.nodes[v].edges do
				local side=B.edges[i]
				local w=side.a+side.b-v
				if s.roads[i]==0 and R.open(s,w) then best=math.max(best,value(s,w)) end
			end
			return 8+best
		elseif k=="Buy" then return 40
		elseif k=="Card" then return 70
		elseif k=="Roll" then return 80
		elseif k=="Block" then
			local score=0
			for _,v in B.tiles[a].nodes do
				local h=s.houses[v]
				if math.abs(h)==id then score = score - 20
				elseif h~=0 then score = score + s.players[math.abs(h)].points+(h<0 and 3 or 0) end
			end
			return score*(6-math.abs(7-s.numbers[a]))
		elseif k=="Discard" then return hand[a]
		elseif k=="Monopoly" then
			local total = 0
			for player, rival in ipairs(s.players) do
				if player ~= id then total += rival.hand[a] end
			end
			return total
		elseif k=="Gift" then return -hand[a]
		elseif k=="Trade" then return hand[b]==0 and 4+hand[a]*0.1 or -2
		elseif k=="Swap" then return -5
		elseif k=="Steal" then return s.players[a].points end
		return 0
	end
	local best,move=-math.huge,nil
	for _,o in options do
		local score=weight(o)+math.random()
		if score>best then best,move=score,o end
	end
	return move
end

function Bot.proposeTrade(s, partner)
	local id = s.turn
	local hand = s.players[id].hand
	local partnerHand = s.players[partner].hand
	for _, kind in ipairs({"City", "Village", "Road", "Buy"}) do
		local cost = B.cost[kind]
		local missing, wanted = nil, 0
		for resource, amount in ipairs(cost) do
			local shortfall = amount - hand[resource]
			if shortfall > 0 then
				if missing then
					wanted = 0
					break
				end
				missing, wanted = resource, shortfall
			end
		end
		if wanted == 0 or partnerHand[missing] < wanted then continue end
		local preferred, surplus
		for resource, amount in ipairs(cost) do
			local extra = hand[resource] - amount
			if extra >= wanted and (not surplus or extra > surplus) then
				preferred, surplus = resource, extra
			end
		end
		if preferred then
			return TradeRules.validate(s, id, {
				destination = "Player",
				partner = partner,
				give = {[preferred] = wanted},
				receive = {[missing] = wanted},
			})
		end
	end
	return nil
end

function Bot.acceptTrade(s, player, give, receive)
	local hand = s.players[player].hand
	for _, kind in ipairs({"City", "Village", "Road", "Buy"}) do
		local missingBefore, affordableAfter = false, true
		for resource, amount in ipairs(B.cost[kind]) do
			local owned = hand[resource]
			if owned < amount then missingBefore = true end
			if owned - give[resource] + receive[resource] < amount then
				affordableAfter = false
				break
			end
		end
		if missingBefore and affordableAfter then return true end
	end
	local gain = 0
	for resource, owned in ipairs(hand) do
		-- An extra resource matters more when the stock is low.
		gain += math.log(1 + owned - give[resource] + receive[resource]) - math.log(1 + owned)
	end
	return gain > 0
end

return Bot
