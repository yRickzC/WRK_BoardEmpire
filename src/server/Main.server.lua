local Players=game:GetService("Players")
local R=require(script.Parent.Rules)
local Match=require(script.Parent.Match)
local Bot=require(script.Parent.Bot)
local TradeRules=require(game.ReplicatedStorage.TradeRules)
local remote=Instance.new("RemoteEvent")
remote.Name="Empire"
local sessions={}
Players.CharacterAutoLoads=false

local function publish(player,room,action)
	local s=room.state
	if action and action.kind=="End" then room.botTradeAttempted=false end
	room.version = room.version + 1
	local bot=s.phase~="Won" and (s.actor or s.turn)~=1
	local roadsMissingMaterials=not bot and s.phase=="Build" and {} or nil
	local options=Match.options(s,roadsMissingMaterials)
	room.options=(bot or room.offer~=nil or room.incomingOffer~=nil) and {} or options
	local view=table.clone(s)
	view.roadsMissingMaterials=roadsMissingMaterials
	view.deck=#s.deck
	view.players={}
	for i,p in s.players do
		view.players[i]={points=p.points,length=p.length,knights=p.knights,total=R.total(p.hand)}
		if i~=1 and s.phase~="Won" then view.players[i].points = view.players[i].points - p.cards[5]-p.fresh[5] end
	end
	view.me=s.players[1]
	view.tradeFeedback=room.tradeFeedback
	view.incomingOffer=room.incomingOffer
	local openingRoll=action~=nil and action.kind=="OpeningRoll"
	local rolled=openingRoll or (action~=nil and action.kind=="Roll")
	remote:FireClient(player,view,room.options,room.version,rolled)
	if bot and not room.incomingOffer then
		task.delay(openingRoll and 1.75 or 0.65,function()
			if sessions[player]~=room then return end
			if s.phase=="Build" and not room.botTradeAttempted then
				room.botTradeAttempted=true
				local offer=Bot.proposeTrade(s,1)
				if offer then
					room.incomingOffer={from=s.turn,action=offer}
					publish(player,room)
					return
				end
			end
			local move=Bot.choose(s,options)
			Match.apply(s,move)
			publish(player,room,move)
		end)
	end
end

local function negotiate(player,room,request)
	local action=TradeRules.validate(room.state,1,request)
	if not action then
		room.tradeFeedback={status="Unavailable"}
	elseif action.kind=="Swap" then
		room.offer=action
		room.tradeFeedback={status="Waiting",partner=action.partner}
		task.delay(1.3,function()
			if sessions[player]~=room or room.offer~=action then return end
			local state=room.state
			local hand=state.players[action.partner].hand
			local accepts=TradeRules.canCompleteSwap(state,1,action)
				and hand[action.b]>action.wanted and action.offered>=action.wanted
				and (hand[action.a]==0 or action.offered>action.wanted)
			room.offer=nil
			if accepts then Match.apply(state,action) end
			room.tradeFeedback={status=accepts and "Accepted" or "Declined",partner=action.partner}
			publish(player,room)
		end)
	else
		Match.apply(room.state,action)
		room.tradeFeedback={status="Accepted"}
	end
	publish(player,room)
end

local function answerOffer(player,room,response)
	local offer=room.incomingOffer
	if typeof(response)~="table" or offer.status=="Waiting" or offer.status=="Accepted" then return end
	if response.kind=="CounterOffer" then
		local action=TradeRules.validate(room.state,offer.from,{
			destination="Player",
			partner=1,
			give=response.receive,
			receive=response.give,
			offered=response.wanted,
			wanted=response.offered,
		})
		offer.status="Waiting"
		publish(player,room)
		task.delay(1,function()
			if sessions[player]~=room or room.incomingOffer~=offer then return end
			local state=room.state
			if action and TradeRules.canCompleteSwap(state,offer.from,action) and Bot.acceptCounter(state,action) then
				Match.apply(state,action)
				offer.status="Accepted"
				publish(player,room)
				task.delay(1.2,function()
					if sessions[player]~=room or room.incomingOffer~=offer then return end
					room.incomingOffer=nil
					publish(player,room)
				end)
			else
				offer.status="Declined"
				publish(player,room)
			end
		end)
		return
	end
	if response.kind~="AnswerOffer" or typeof(response.accept)~="boolean" then return end
	room.incomingOffer=nil
	if response.accept and TradeRules.canCompleteSwap(room.state,offer.from,offer.action) then
		Match.apply(room.state,offer.action)
	end
	publish(player,room)
end

remote.OnServerEvent:Connect(function(player,version,index)
	local room=sessions[player]
	local action
	if not room then
		if version~=0 then return end
		room={state=R.new(),version=0}
		sessions[player]=room
	else
		if version~=room.version or room.offer then return end
		if room.incomingOffer then
			answerOffer(player,room,index)
			return
		end
		if typeof(index)=="table" then
			if room.state.turn==1 and room.state.phase=="Build" and room.state.actor==nil then negotiate(player,room,index) end
			return
		end
		if typeof(index)~="number" then return end
		action=room.options[index]
		if not action then return end
		room.tradeFeedback=nil
		if action.kind=="Restart" then room.state=R.new() else Match.apply(room.state,action) end
	end
	publish(player,room,action)
end)
Players.PlayerRemoving:Connect(function(player) sessions[player]=nil end)
remote.Parent=game.ReplicatedStorage
