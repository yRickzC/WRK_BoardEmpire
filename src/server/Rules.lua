local B = require(game.ReplicatedStorage.Shared)
local Rules = {}

local developmentPool = {}
for kind, weight in {14, 2, 2, 2, 5} do
	for _ = 1, weight do
		table.insert(developmentPool, kind)
	end
end

function Rules.drawDevelopmentCard()
	return developmentPool[math.random(#developmentPool)]
end

local function shuffled(list)
	for i=#list,2,-1 do
		local j = math.random(i)
		list[i],list[j] = list[j],list[i]
	end
	return list
end

local function hotTokensSeparated(numbers)
	for _, node in ipairs(B.nodes) do
		local hot = false
		for _, tile in ipairs(node.tiles) do
			local number = numbers[tile]
			if number == 6 or number == 8 then
				if hot then return false end
				hot = true
			end
		end
	end
	return true
end

local function shuffledNumbers(desert)
	local tokens = {2, 3, 3, 4, 4, 5, 5, 6, 6, 8, 8, 9, 9, 10, 10, 11, 11, 12}
	repeat
		shuffled(tokens)
		table.insert(tokens, desert, 0)
		if hotTokensSeparated(tokens) then return tokens end
		table.remove(tokens, desert)
	until false
end

function Rules.new(names)
	local solo = names == nil
	names = names or B.names
	local s = {
		phase="Opening", turn=1, setup=1, houses=table.create(54,0), roads=table.create(72,0), names=names, solo=solo,
		opening={contenders={}, results=table.create(#names,0), round=1, index=1},
		players={}, army=0, route=0, robber=10, dice={0,0},
		land=shuffled({1,1,1,1,2,2,2,3,3,3,3,4,4,4,4,5,5,5}),
		log={"Funde duas aldeias. Vença com 10 pontos."},
	}
	table.insert(s.land,10,6)
	s.numbers = shuffledNumbers(s.robber)
	for i=1,#names do
		s.opening.contenders[i]=i
		s.players[i]={hand=table.create(#B.goods,0), cards=table.create(5,0), fresh=table.create(5,0),
			knights=0,length=0,points=0}
	end
	return s
end

function Rules.total(hand)
	local n=0
	for _,v in hand do n = n + v end
	return n
end

function Rules.give(s,id,k,n)
	s.players[id].hand[k] = s.players[id].hand[k] + n
end

function Rules.harvest(s,roll)
	for k=1,5 do
		local due=table.create(#s.players,0)
		for t,tile in B.tiles do
			if s.land[t]==k and s.numbers[t]==roll and s.robber~=t then
				for _,v in tile.nodes do
					local h=s.houses[v]
					if h~=0 then due[math.abs(h)] = due[math.abs(h)] + (h<0 and 2 or 1) end
				end
			end
		end
		for id,n in due do
			Rules.give(s,id,k,n)
		end
	end
end

local function longest(s,id)
	local used={}
	local function walk(v,depth)
		local best=depth
		local owner=math.abs(s.houses[v])
		if depth>0 and owner~=0 and owner~=id then return best end
		for _,i in B.nodes[v].edges do
			if s.roads[i]==id and not used[i] then
				used[i]=true
				local e=B.edges[i]
				best=math.max(best,walk(e.a+e.b-v,depth+1))
				used[i]=nil
			end
		end
		return best
	end
	local best=0
	for i in B.nodes do best=math.max(best,walk(i,0)) end
	return best
end

local function title(s,field,min,holder)
	local best,winner=min-1,0
	for id,p in s.players do
		local value=p[field]
		if value>best then
			best,winner=value,id
		elseif value==best and winner~=holder then
			winner=id==holder and holder or 0
		end
	end
	return best>=min and winner or 0
end

function Rules.score(s,rebuild)
	if rebuild then
		for id,p in s.players do p.length=longest(s,id) end
		s.route=title(s,"length",5,s.route)
	end
	s.army=title(s,"knights",3,s.army)
	for id,p in s.players do
		p.points=p.cards[5]+p.fresh[5]
		if s.route==id then p.points = p.points + 2 end
		if s.army==id then p.points = p.points + 2 end
		for _,h in s.houses do
			if h==id then p.points = p.points + 1 elseif h==-id then p.points = p.points + 2 end
		end
	end
end

function Rules.open(s,v)
	if s.houses[v]~=0 then return false end
	for _,i in B.nodes[v].edges do
		local e=B.edges[i]
		if s.houses[e.a+e.b-v]~=0 then return false end
	end
	return true
end

function Rules.link(s,v)
	if s.houses[v]~=0 then return math.abs(s.houses[v])==s.turn end
	for _,i in B.nodes[v].edges do
		if s.roads[i]==s.turn then return true end
	end
	return false
end

function Rules.rate(s,k)
	local rate=4
	for v,h in s.houses do
		if math.abs(h)==s.turn then
			local port=B.nodes[v].port
			if port==k then return 2 elseif port==0 then rate=3 end
		end
	end
	return rate
end
return Rules
