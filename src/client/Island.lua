local storage=game:GetService("ReplicatedStorage")
local B=require(storage:WaitForChild("Shared"))
local TradeRules=require(storage:WaitForChild("TradeRules"))
local assets=storage:WaitForChild("IslandAssets")
local harborAssets=storage:WaitForChild("HarborAssets")
local HarborBubble=require(script.Parent:WaitForChild("HarborBubble"))
local ResourceIcons=require(script.Parent:WaitForChild("ResourceIcons"))
local rgb=Color3.fromHex
local Island={
	teams={rgb("34e4de"),rgb("ff6854"),rgb("bf91ff"),rgb("f6c35a")},
}
-- Perspectiva longa para manter a escala das peças quase constante.
local scale=10
local origin=Vector3.new(0,150,0)
local orbit=CFrame.Angles(0,math.rad(16),0)*CFrame.Angles(-math.rad(49),0,0)
local cameraDistance=420

function Island.worldPoint(point, height)
	return origin + Vector3.new(point.x, height or 0, point.y) * scale
end

local function harborDirection(edge)
	local tile = B.tiles[edge.tile]
	return Vector2.new(edge.x - tile.x, edge.y - tile.y).Unit
end

local function boardBounds()
	local minX, minY, maxX, maxY = math.huge, math.huge, -math.huge, -math.huge
	local function include(x, y, z, screenLift)
		local p = orbit:VectorToObjectSpace(Vector3.new(x, y, z) * scale)
		local factor = cameraDistance / (cameraDistance - p.Z)
		local viewX, viewY = p.X * factor, (p.Y + (screenLift or 0)) * factor
		minX, maxX = math.min(minX, viewX), math.max(maxX, viewX)
		minY, maxY = math.min(minY, viewY), math.max(maxY, viewY)
	end
	for _, node in B.nodes do
		include(node.x, -0.46, node.y)
		include(node.x, 0.40, node.y)
	end
	for _, edge in B.edges do
		if edge.port == nil then continue end
		local direction = harborDirection(edge)
		local x, z = edge.x + direction.X * 1.03, edge.y + direction.Y * 1.03
		for cornerX = -1, 1, 2 do
			for cornerZ = -1, 1, 2 do
				include(x + cornerX * 0.67, -0.7, z + cornerZ * 0.67)
			end
		end
		include(x, 0.13, z, 4)
	end
	return Vector2.new((minX + maxX) / 2, (minY + maxY) / 2),
		Vector2.new(maxX - minX, maxY - minY)
end

local boardCenter, boardSpan = boardBounds()

function Island.frameCamera()
	local camera=workspace.CurrentCamera
	if not camera then return end
	local viewport=camera.ViewportSize
	if viewport.X<=1 or viewport.Y<=1 then return end
	-- Reserva a largura e a altura dos balões em pixels, além da margem.
	local usableWidth = math.max(viewport.X - 108, viewport.X * 0.58)
	local usableHeight = math.max(viewport.Y - 80, viewport.Y * 0.58)
	local verticalSpan = math.max(boardSpan.Y / usableHeight, boardSpan.X / usableWidth) * viewport.Y
	local frame = CFrame.new(origin) * orbit * CFrame.new(boardCenter.X, boardCenter.Y, 0)
	camera.CameraType=Enum.CameraType.Scriptable
	camera.FieldOfViewMode=Enum.FieldOfViewMode.Vertical
	camera.FieldOfView=math.deg(2*math.atan(verticalSpan/(2*cameraDistance)))
	camera.CFrame=frame*CFrame.new(0,0,cameraDistance)
	camera.Focus=frame
end

local function clone(name, library)
	local model = (library or assets)[name]:Clone()
	return {model = model, pivot = model:GetPivot()}
end

local function place(entry, x, z, angle, height)
	local target = CFrame.new(origin + Vector3.new(x, height or 0, z) * scale)
	entry.model:PivotTo(target * CFrame.Angles(0, angle or 0, 0) * entry.pivot)
end

local function placeHarbor(parent, edge, harborLayer, onTrade)
	local outward = harborDirection(edge)
	local angle = math.atan2(outward.X, outward.Y)
	local dockX = edge.x + outward.X * 0.18
	local dockZ = edge.y + outward.Y * 0.18
	local boatX = edge.x + outward.X * 1.03
	local boatZ = edge.y + outward.Y * 1.03
	local cargoName = "Cargo" .. edge.port

	local dock = clone("Port")
	place(dock, dockX, dockZ, angle, -0.12)
	dock.model.Parent = parent
	local dockCargo = clone(cargoName, harborAssets)
	place(dockCargo, dockX, dockZ, angle, -0.07)
	dockCargo.model.Parent = dock.model

	local boat = clone("Boat", harborAssets)
	place(boat, boatX, boatZ, angle, -0.70)
	boat.model.Parent = parent
	local boatCargo = clone(cargoName, harborAssets)
	boatCargo.model:ScaleTo(0.72)
	boatCargo.pivot = boatCargo.model:GetPivot()
	place(boatCargo, boatX, boatZ, angle, -0.46)
	boatCargo.model.Parent = boat.model

	local deck = boat.model:FindFirstChild("Convés") or boat.model:FindFirstChildWhichIsA("BasePart")
	return HarborBubble.create(deck, edge.port, harborLayer, onTrade)
end

local function showPiece(scene, slots, index, owner, name, x, z, angle)
	local variants = slots[index]
	local active = variants and variants.active
	if active and active.owner == owner and active.name == name then return end
	if active then
		active.model.Parent = scene.hidden
		variants.active = nil
	end
	if owner == 0 then return end
	if not variants then
		variants = {}
		slots[index] = variants
	end
	local entry = variants[name]
	if not entry then
		entry = clone(name)
		entry.name = name
		place(entry, x, z, angle)
		variants[name] = entry
	end
	for _, part in entry.model:GetChildren() do
		if part.Name == "TeamColor" then part.Color = Island.teams[owner] end
	end
	entry.owner = owner
	entry.model.Parent = scene.model
	variants.active = entry
end

function Island.create(playerGui, onHarborTrade)
	local model = Instance.new("Model")
	model.Name = "BoardEmpire"
	local harborLayer = Instance.new("ScreenGui")
	harborLayer.Name = "BoardHarbors"
	harborLayer.ScreenInsets = Enum.ScreenInsets.None
	harborLayer.ResetOnSpawn = false
	harborLayer.Parent = playerGui
	local scene = {
		model = model,
		hidden = Instance.new("Folder"),
		tiles = {},
		available = {{}, {}, {}, {}, {}, {}},
		houses = {},
		roads = {},
		harbors = {},
		harborLayer = harborLayer,
		robber = clone("Robber"),
	}
	local sea = clone("Sea")
	place(sea, 0, 0, 0, 3.18)
	sea.model.Parent = model

	local pawn = scene.robber.model:FindFirstChildWhichIsA("BasePart")
	local badge = Instance.new("BillboardGui")
	badge.Name = "IconeDoLadrao"
	badge.Adornee = pawn
	badge.Size = UDim2.fromOffset(28, 28)
	badge.StudsOffsetWorldSpace = Vector3.new(0, 4.5, 0)
	badge.AlwaysOnTop = true
	badge.LightInfluence = 0
	local icon = Instance.new("ImageLabel")
	icon.BackgroundTransparency = 1
	icon.Size = UDim2.fromScale(1, 1)
	icon.ScaleType = Enum.ScaleType.Fit
	icon.Image = ResourceIcons.Robber
	icon.Parent = badge
	badge.Parent = pawn
	scene.robberBadge = badge

	for index, edge in B.edges do
		if edge.port == nil then continue end
		local harbor = index
		scene.harbors[harbor] = placeHarbor(model, edge, harborLayer, function() onHarborTrade(harbor) end)
	end
	return scene
end

local function showTileNumber(entry, tile, number)
	if entry.number == number then return end
	entry.number = number
	if number == 0 then
		if entry.numberBadge then entry.numberBadge.Enabled = false end
		return
	end
	if not entry.numberBadge then
		local anchor = Instance.new("Attachment")
		anchor.Name = "CentroDoTerreno"
		anchor.Parent = entry.model:FindFirstChild("Superficie")
		anchor.WorldPosition = Island.worldPoint(tile, 0.40)

		local badge = Instance.new("BillboardGui")
		badge.Name = "NumeroDoTerreno"
		badge.Adornee = anchor
		badge.AlwaysOnTop = true
		badge.LightInfluence = 0
		badge.Size = UDim2.fromOffset(29, 29)
		badge.Parent = anchor

		local numberLabel = Instance.new("TextLabel")
		numberLabel.Name = "Valor"
		numberLabel.Size = UDim2.fromScale(1, 1)
		numberLabel.BackgroundColor3 = rgb("fff7e5")
		numberLabel.BorderSizePixel = 0
		numberLabel.Font = Enum.Font.GothamBold
		numberLabel.TextSize = 16
		numberLabel.Parent = badge

		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.5, 0)
		corner.Parent = numberLabel
		local stroke = Instance.new("UIStroke")
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Color = rgb("294357")
		stroke.Thickness = 1.5
		stroke.Parent = numberLabel
		entry.numberBadge = badge
	end
	entry.numberBadge.Valor.Text = tostring(number)
	entry.numberBadge.Valor.TextColor3 = (number == 6 or number == 8) and rgb("bd392c") or rgb("294357")
	entry.numberBadge.Enabled = true
end

function Island.update(scene, state)
	local lost = state.phase == "Won" and state.turn ~= state.seat
	scene.harborLayer.Enabled = not lost
	scene.robberBadge.Enabled = not lost
	local canTrade = state.turn == state.seat and state.phase == "Build" and state.actor == nil
		and (not state.tradeFeedback or state.tradeFeedback.status ~= "Waiting")
	for index, bubble in pairs(scene.harbors) do
		local owned = TradeRules.ownsHarbor(state, state.seat, index)
		bubble.update(owned, owned and canTrade)
	end
	for index, entry in scene.tiles do
		if entry.kind ~= state.land[index] then
			entry.model.Parent = scene.hidden
			table.insert(scene.available[entry.kind], entry)
			scene.tiles[index] = nil
		end
	end
	for index, kind in state.land do
		local tile = B.tiles[index]
		if not scene.tiles[index] then
			local entry = table.remove(scene.available[kind]) or clone("Tile" .. kind)
			entry.kind = kind
			place(entry, tile.x, tile.y, (index % 6) * math.pi / 3)
			entry.model.Parent = scene.model
			scene.tiles[index] = entry
		end
		showTileNumber(scene.tiles[index], tile, lost and 0 or state.numbers[index])
	end
	for index, owner in state.roads do
		local edge = B.edges[index]
		local a, b = B.nodes[edge.a], B.nodes[edge.b]
		local angle = math.atan2(a.y - b.y, b.x - a.x)
		showPiece(scene, scene.roads, index, owner, "Road", edge.x, edge.y, angle)
	end
	for index, owner in state.houses do
		local node = B.nodes[index]
		showPiece(scene, scene.houses, index, math.abs(owner), owner < 0 and "City" or "Village", node.x, node.y)
	end
	if scene.robber.tile ~= state.robber then
		local tile = B.tiles[state.robber]
		place(scene.robber, tile.x, tile.y)
		scene.robber.model.Parent = scene.model
		scene.robber.tile = state.robber
	end
end

function Island.reprojectHarbors(scene)
	local camera = workspace.CurrentCamera
	for _, bubble in pairs(scene.harbors) do bubble.reproject(camera) end
end

function Island.destroy(scene)
	scene.harborLayer:Destroy()
	scene.model:Destroy()
	scene.hidden:Destroy()
end

return Island
