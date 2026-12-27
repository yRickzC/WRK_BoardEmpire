local Players=game:GetService("Players")
local R=require(script.Parent.Rules)
local Match=require(script.Parent.Match)
local Bot=require(script.Parent.Bot)
local Lobby=require(script.Parent.Lobby)
local WinRanking=require(script.Parent.WinRanking)
local MatchEntry=require(script.Parent.MatchEntry)
local TradeRules=require(game.ReplicatedStorage.TradeRules)
local remote=Instance.new("RemoteEvent")
remote.Name="Empire"
local sessions={}
local loadingCharacters={}
local nextMatchId=0
local lobbySpawn
local recordWin
local entry
Players.CharacterAutoLoads=false

local function spawnInLobby(player)
	if player.Parent~=Players or sessions[player] or entry.contains(player) or loadingCharacters[player] then return end
	loadingCharacters[player]=true
	player.RespawnLocation=lobbySpawn
	local ok, problem=pcall(player.LoadCharacterAsync,player)
	loadingCharacters[player]=nil
	if not ok and player.Parent==Players then
		warn("Falha ao carregar avatar do lobby: "..tostring(problem))
		task.delay(Players.RespawnTime,spawnInLobby,player)
	end
end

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
	view.players={}
	for i,p in s.players do
		view.players[i]={points=p.points,length=p.length,knights=p.knights,total=R.total(p.hand),
			developmentTotal=R.total(p.cards)+R.total(p.fresh)}
		if i~=1 and s.phase~="Won" then view.players[i].points = view.players[i].points - p.cards[5]-p.fresh[5] end
	end
	view.me=s.players[1]
	view.tradeFeedback=room.tradeFeedback
	view.incomingOffer=room.incomingOffer
	room.view=view
	local openingRoll=action~=nil and action.kind=="OpeningRoll"
	local rolled=openingRoll or (action~=nil and action.kind=="Roll")
	remote:FireClient(player,view,room.options,room.version,rolled,room.id)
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
			local accepts=TradeRules.canCompleteSwap(state,1,action)
				and Bot.acceptTrade(state,action.partner,action.receive,action.give)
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
		})
		offer.status="Waiting"
		publish(player,room)
		task.delay(1,function()
			if sessions[player]~=room or room.incomingOffer~=offer then return end
			local state=room.state
			if action and TradeRules.canCompleteSwap(state,offer.from,action)
				and Bot.acceptTrade(state,offer.from,action.give,action.receive) then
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

local function enterEmpire(player)
	if sessions[player] or loadingCharacters[player] then return end
	nextMatchId+=1
	local room={id=-nextMatchId,state=R.new(),version=0}
	sessions[player]=room
	player.Character:Destroy()
	publish(player,room)
end

entry=MatchEntry.bind(Players,remote,function(player)
	return player.Parent==Players and not sessions[player] and not loadingCharacters[player]
end,enterEmpire,function(player) recordWin(player) end,spawnInLobby)

local displays, rankingSize
lobbySpawn,displays,rankingSize=Lobby.bind(workspace:WaitForChild("Lobby"),{
	{id="Empire",enter=entry.open},
})
recordWin=WinRanking.start("BoardEmpireWins_v1",rankingSize,displays.Empire)

remote.OnServerEvent:Connect(function(player,version,index,matchId)
	local room=sessions[player]
	if not room then return end
	if version=="Sync" and not room.synced then
		room.synced=true
		remote:FireClient(player,room.view,room.options,room.version,false,room.id)
		return
	end
	if matchId~=room.id then return end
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
	local action=room.options[index]
	if not action then return end
	if action.kind=="ReturnToLobby" then
		if room.state.phase~="Won" then return end
		sessions[player]=nil
		remote:FireClient(player,nil)
		spawnInLobby(player)
		return
	end
	room.tradeFeedback=nil
	if action.kind=="Restart" then
		room.state=R.new()
	else
		Match.apply(room.state,action)
	end
	publish(player,room,action)
end)

local function setupPlayer(player)
	player.CharacterAdded:Connect(function(character)
		local humanoid=character:WaitForChild("Humanoid")
		humanoid.Died:Connect(function()
			entry.close(player)
			task.delay(Players.RespawnTime,function()
				if player.Character==character then spawnInLobby(player) end
			end)
		end)
	end)
	task.defer(spawnInLobby,player)
end

Players.PlayerAdded:Connect(setupPlayer)
Players.PlayerRemoving:Connect(function(player) sessions[player]=nil end)
remote.Parent=game.ReplicatedStorage
for _,player in Players:GetPlayers() do setupPlayer(player) end
