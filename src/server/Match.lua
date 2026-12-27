local B=require(game.ReplicatedStorage.Shared)
local R=require(script.Parent.Rules)
local Match={}
local nextPhase={
	Opening={Settle=true},
	Settle={Path=true}, Path={Settle=true,Roll=true}, Roll={Build=true,Discard=true,Block=true},
	Discard={Block=true}, Block={Steal=true,Build=true,Roll=true}, Steal={Build=true,Roll=true},
	Build={Roll=true,Block=true,Free=true,Gift=true,Monopoly=true},
	Free={Build=true}, Gift={Build=true}, Monopoly={Build=true}, Won={},
}

local function change(s,to)
	if s.phase==to then return end
	assert(nextPhase[s.phase][to] or (to=="Won" and s.players[s.turn].points>=10))
	s.phase=to
end

local function count(list,value)
	local n=0
	for _,v in list do if v==value then n = n + 1 end end
	return n
end

function Match.options(s, roadsMissingMaterials, isBot)
	if s.phase=="Opening" then return {{kind="OpeningRoll"}} end
	local out={}
	local function add(kind,a,b,partner)
		table.insert(out,{kind=kind,a=a,b=b,partner=partner})
	end
	local id=s.turn
	local p=s.players[id]
	local phase=s.phase
	local function afford(kind)
		for k,n in B.cost[kind] do if p.hand[k]<n then return false end end
		return true
	end
	if phase=="Settle" or (phase=="Build" and afford("Village") and count(s.houses,id)<5) then
		for i in B.nodes do
			if R.open(s,i) and (phase=="Settle" or R.link(s,i)) then add("Village",i) end
		end
	end
	local freeRoad = phase=="Path" or phase=="Free"
	local canPayRoad = phase=="Build" and afford("Road")
	if freeRoad or (phase=="Build" and (canPayRoad or roadsMissingMaterials)) then
		if count(s.roads,id)<15 then
			for i,e in B.edges do
				if phase=="Path" and e.a~=s.origin and e.b~=s.origin then continue end
				if s.roads[i]==0 and (R.link(s,e.a) or R.link(s,e.b)) then
					if freeRoad or canPayRoad then
						add("Road", i)
					else
						table.insert(roadsMissingMaterials, i)
					end
				end
			end
		end
		if phase=="Free" and #out==0 then add("Skip") end
	end
	if phase=="Roll" or phase=="Build" then
		if not s.played then
			for k=1,4 do
				if p.cards[k]>0 and (phase=="Build" or k==1) then add("Card",k) end
			end
		end
	end
	if phase=="Roll" then add("Roll")
	elseif phase=="Build" then
		if afford("City") and count(s.houses,-id)<4 then
			for i,h in s.houses do if h==id then add("City",i) end end
		end
		if afford("Buy") then add("Buy") end
		if isBot or (s.solo and id~=1) then
			for k,n in p.hand do
				if n>=R.rate(s,k) then
					for j in ipairs(B.goods) do if j~=k then add("Trade",k,j) end end
				end
			end
		end
		add("End")
	elseif phase=="Discard" then
		for k,n in s.players[s.actor].hand do if n>0 then add("Discard",k) end end
	elseif phase=="Block" then
		for i in B.tiles do if i~=s.robber then add("Block",i) end end
	elseif phase=="Steal" then
		local seen={}
		for _,v in B.tiles[s.robber].nodes do
			local other=math.abs(s.houses[v])
			if other~=0 and other~=id and not seen[other] and R.total(s.players[other].hand)>0 then
				seen[other]=true
				add("Steal",other)
			end
		end
	elseif phase=="Gift" or phase=="Monopoly" then
		for k in ipairs(B.goods) do add(phase,k) end
	elseif phase=="Won" then
		if s.solo then add("Restart") end
		add("ReturnToLobby")
	end
	return out
end

local function rollOpening(s)
	local opening = s.opening
	local result = math.random(1, 6)
	s.dice = {result}
	opening.results[s.turn] = result
	opening.index += 1

	local nextPlayer = opening.contenders[opening.index]
	if nextPlayer then
		s.turn = nextPlayer
		return
	end

	local highest = 0
	local leaders = {}
	for _, player in ipairs(opening.contenders) do
		local score = opening.results[player]
		if score > highest then
			highest = score
			table.clear(leaders)
		end
		if score == highest then table.insert(leaders, player) end
	end

	s.turn = leaders[1]
	if #leaders > 1 then
		opening.contenders = leaders
		opening.index = 1
		opening.round += 1
		for _, player in ipairs(leaders) do opening.results[player] = 0 end
	else
		s.starter = s.turn
		change(s, "Settle")
	end
end

local function discardNext(s)
	for id,n in s.discards do
		if n>0 then s.actor=id change(s,"Discard") return end
	end
	s.actor=nil
	change(s,"Block")
end

local verbs={Village="fundou aldeia",Road="abriu estrada",City="ergueu cidade",Buy="comprou carta",
	Trade="negociou no porto",Swap="fez uma troca",Steal="roubou uma carta",Block="moveu o ladrão",
	Card="usou carta",Monopoly="usou monopólio",Gift="recebeu recurso"}

function Match.apply(s,action)
	local kind,a,b=action.kind,action.a,action.b
	if kind=="OpeningRoll" then
		rollOpening(s)
		return
	end
	local id=s.turn
	local p=s.players[id]
	local phase=s.phase
	local verb=verbs[kind]
	if phase=="Build" and B.cost[kind] then
		for k,n in B.cost[kind] do R.give(s,id,k,-n) end
	end
	if kind=="Village" then
		s.houses[a]=id
		if phase=="Settle" then
			s.origin=a
			if s.setup>#s.players then
				for _,t in B.nodes[a].tiles do
					local k=s.land[t]
					if k~=6 then R.give(s,id,k,1) end
				end
			end
			change(s,"Path")
		end
	elseif kind=="Road" then
		s.roads[a]=id
		if phase=="Path" then
			s.setup = s.setup + 1
			local size = #s.players
			if s.setup > 2 * size then
				s.turn = s.starter
				change(s, "Roll")
			else
				local offset = math.min(s.setup - 1, 2 * size - s.setup)
				s.turn = (s.starter - 1 + offset) % size + 1
				change(s, "Settle")
			end
		elseif phase=="Free" then
			s.left = s.left - 1
			if s.left==0 then change(s,"Build") end
		end
	elseif kind=="City" then s.houses[a]=-id
	elseif kind=="Roll" then
		s.dice={math.random(6),math.random(6)}
		local roll=s.dice[1]+s.dice[2]
		verb="tirou "..roll
		if roll==7 then
			s.resume="Build"
			s.discards={}
			for i,r in s.players do
				local n=R.total(r.hand)
				s.discards[i]=n>7 and math.floor(n/2) or 0
			end
			discardNext(s)
		else
			R.harvest(s,roll)
			change(s,"Build")
		end
	elseif kind=="Discard" then
		R.give(s,s.actor,a,-1)
		s.discards[s.actor] = s.discards[s.actor] - 1
		discardNext(s)
	elseif kind=="Block" then
		s.robber=a
		change(s,"Steal")
		if #Match.options(s)==0 then change(s,s.resume) end
	elseif kind=="Steal" then
		local hand=s.players[a].hand
		local n=math.random(R.total(hand))
		for k,m in hand do
			n = n - m
			if n<=0 then hand[k] = hand[k] - 1 p.hand[k] = p.hand[k] + 1 break end
		end
	elseif kind=="Buy" then
		local k=R.drawDevelopmentCard()
		p.fresh[k] = p.fresh[k] + 1
	elseif kind=="Card" then
		p.cards[a] = p.cards[a] - 1
		s.played=true
		s.resume=phase
		s.left=2
		if a==1 then p.knights = p.knights + 1 end
		change(s,({"Block","Free","Gift","Monopoly"})[a])
	elseif kind=="Gift" then
		R.give(s,id,a,1)
		s.left = s.left - 1
		if s.left==0 then change(s,"Build") end
	elseif kind=="Monopoly" then
		for i,r in s.players do
			if i~=id then p.hand[a] = p.hand[a] + r.hand[a] r.hand[a]=0 end
		end
		change(s,"Build")
	elseif kind=="Skip" then change(s,"Build")
	elseif kind=="Trade" then
		if action.give then
			for resource, amount in ipairs(action.give) do
				R.give(s,id,resource,action.receive[resource]-amount)
			end
		else
			R.give(s,id,a,-R.rate(s,a))
			R.give(s,id,b,1)
		end
	elseif kind=="Swap" then
		local rival=s.players[action.partner].hand
		for resource, amount in ipairs(action.give) do
			local change = action.receive[resource]-amount
			p.hand[resource] += change
			rival[resource] -= change
		end
	elseif kind=="End" then
		for k,n in p.fresh do p.cards[k] = p.cards[k] + n p.fresh[k]=0 end
		s.played=false
		s.turn=id%#s.players+1
		change(s,"Roll")
	end
	if kind=="Steal" then change(s,s.resume) end
	if verb then
		table.insert(s.log,1,s.names[id].." • "..verb)
		s.log[4]=nil
	end
	R.score(s,kind=="Road" or kind=="Village")
	if s.players[s.turn].points>=10 then change(s,"Won") end
end
return Match
