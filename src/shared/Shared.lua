local Board = {
	names = {"Você", "Iara", "Bento"},
	goods = {"Madeira", "Argila", "Lã", "Cereal", "Minério"},
	cost = {
		Road = {1,1,0,0,0}, Village = {1,1,1,1,0},
		City = {0,0,0,2,3}, Buy = {0,0,1,1,1},
	},
	tiles = {}, nodes = {}, edges = {},
}

-- Coordenadas axiais. Cada vértice e cada caminho têm um único identificador.
local corners, roads = {}, {}
for r = -2, 2 do
	for q = math.max(-2,-2-r), math.min(2,2-r) do
		local tile = {x = math.sqrt(3)*(q+r/2), y = 1.5*r, nodes = {}}
		table.insert(Board.tiles, tile)
		for k = 1,6 do
			local angle = math.rad(60*k-90)
			local x,y = tile.x+math.cos(angle), tile.y+math.sin(angle)
			-- A chave inteira unifica vértices cujo arredondamento resulta em -0.
			local key = string.format("%d/%d", math.round(x*100), math.round(y*100))
			if not corners[key] then
				table.insert(Board.nodes, {x=x,y=y,edges={},tiles={}})
				corners[key] = #Board.nodes
			end
			local id = corners[key]
			table.insert(tile.nodes,id)
			table.insert(Board.nodes[id].tiles,#Board.tiles)
		end
		for i,a in tile.nodes do
			local b = tile.nodes[i%6+1]
			local key = math.min(a,b)*100+math.max(a,b)
			if not roads[key] then
				local u,v = Board.nodes[a],Board.nodes[b]
				local edge = {a=a,b=b,x=(u.x+v.x)/2,y=(u.y+v.y)/2,coast=true,tile=#Board.tiles}
				table.insert(Board.edges,edge)
				roads[key] = edge
				table.insert(u.edges,#Board.edges)
				table.insert(v.edges,#Board.edges)
			else
				roads[key].coast = false
			end
		end
	end
end

local coast = {}
for _,e in Board.edges do
	if e.coast then table.insert(coast,e) end
end
table.sort(coast,function(a,b) return math.atan2(a.y,a.x)<math.atan2(b.y,b.x) end)
for i,port in {1,0,2,0,3,0,4,0,5} do
	local e = coast[1+math.floor((i-1)*#coast/9)]
	e.port = port
	Board.nodes[e.a].port = port
	Board.nodes[e.b].port = port
end
return Board
