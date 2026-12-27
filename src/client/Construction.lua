local storage = game:GetService("ReplicatedStorage")
local Board = require(storage:WaitForChild("Shared"))
local TradeRules = require(storage:WaitForChild("TradeRules"))
local Icons = require(script.Parent:WaitForChild("ResourceIcons"))
local TradePanel = require(script.Parent:WaitForChild("TradePanel"))
local OfferPanel = require(script.Parent:WaitForChild("OfferPanel"))
local Dice = require(script.Parent:WaitForChild("Dice"))

local ResultEffects = require(script.Parent:WaitForChild("ResultEffects"))

local Construction = {}
local ink = Color3.fromHex("294357")
local cream = Color3.fromHex("fff7e5")
local gold = Color3.fromHex("ffcd41")
local green = Color3.fromHex("4de290")
local red = Color3.fromHex("e95856")
local muted = Color3.fromHex("eee8de")
local paper = Color3.fromHex("fffdf5")
local costTile = Color3.fromHex("f5ebd7")
local missingColor = Color3.fromHex("ac2934")

local art = {
	Hammer = "rbxassetid://91167318858096",
	Village = "rbxassetid://74755605721699",
	City = "rbxassetid://78960550275532",
	Road = "rbxassetid://86025367831492",
	Trade = "rbxassetid://81563857182016",
	Bank = "rbxassetid://101720020575303",
	Harbor = "rbxassetid://95567193037109",
	Knight = "rbxassetid://112848634945107",
	RoadBuilding = "rbxassetid://75365888890719",
	Monopoly = "rbxassetid://94238364319735",
	Victory = "rbxassetid://140322946383394",
}
local silhouettes = {
	Hammer = {
		{.43, .61, .20, .64, "a75a31", 43},
		{.46, .63, .07, .57, "eda050", 43},
		{.62, .32, .58, .26, "29465b", 43},
		{.65, .28, .51, .10, "93c0cd", 43},
	},
	Village = {
		{.50, .64, .60, .44, "f8bc6a", 0},
		{.50, .42, .51, .51, "f46b48", 45},
		{.50, .67, .58, .35, "ffc879", 0},
		{.49, .73, .17, .24, "9f5034", 0},
	},
	City = {
		{.30, .66, .36, .40, "dd8648", 0},
		{.30, .47, .30, .30, "e86242", 45},
		{.65, .58, .48, .55, "ffbf68", 0},
		{.65, .34, .37, .37, "fc784a", 45},
		{.65, .64, .45, .43, "ffc779", 0},
		{.67, .75, .17, .22, "9f5034", 0},
		{.68, .54, .13, .13, "64a6b4", 0},
	},
	Road = {
		{.50, .58, .86, .34, "9d5a37", -27},
		{.50, .48, .86, .34, "dfa367", -27},
		{.37, .55, .15, .07, "fff1c7", -27},
		{.63, .42, .15, .07, "fff1c7", -27},
	},
	Trade = {
		{.48, .29, .65, .15, "058e6d", 0, .5},
		{.74, .22, .30, .15, "058e6d", 43, .5},
		{.74, .36, .30, .15, "058e6d", -43, .5},
		{.52, .71, .65, .15, "e4791c", 0, .5},
		{.26, .64, .30, .15, "e4791c", -43, .5},
		{.26, .78, .30, .15, "e4791c", 43, .5},
	},
	End = {
		{.50, .53, .77, .76, "b5303e", 0, .28},
		{.50, .48, .77, .71, "ef5060", 0, .28},
		{.50, .48, .54, .14, "fff7e5", 45, .5},
		{.50, .48, .54, .14, "fff7e5", -45, .5},
	},
	Player = {
		{.50, .70, .67, .37, "168e77", 0, .39},
		{.50, .66, .51, .24, "55c5a7", 0, .37},
		{.50, .34, .38, .38, "326ba0", 0, .5},
		{.47, .29, .24, .14, "79bcdd", 0, .5},
	},
	Bank = {
		{.50, .40, .46, .46, "376a98", 45, .08},
		{.50, .59, .74, .42, "bce4f4", 0, .12},
		{.50, .40, .79, .12, "5da7d4", 0, .2},
		{.29, .60, .10, .38, "f7fcff", 0, .18},
		{.50, .60, .10, .38, "f7fcff", 0, .18},
		{.71, .60, .10, .38, "f7fcff", 0, .18},
		{.50, .81, .85, .14, "376a98", 0, .17},
	},
	Harbor = {
		{.50, .82, .86, .11, "389bc6", 0, .5},
		{.50, .65, .78, .24, "943c28", 0, .18},
		{.50, .57, .88, .15, "f6813b", 0, .23},
		{.48, .43, .37, .25, "ffe09e", 0, .18},
		{.48, .30, .44, .11, "d85c44", 0, .18},
		{.41, .43, .11, .10, "54afc9", 0, .20},
		{.55, .43, .11, .10, "54afc9", 0, .20},
		{.63, .22, .08, .15, "294357", 0, .17},
	},
	Buy = {
		{.57, .52, .49, .72, "31566a", 12},
		{.44, .49, .47, .72, "bc7527", -12},
		{.44, .47, .40, .63, "ffc84f", -12},
		{.44, .47, .21, .21, "fff1bf", 32},
	},
	Knight = {
		{.50, .51, .66, .70, "31566a", 0, .32},
		{.50, .44, .55, .53, "83bcdb", 0, .30},
		{.50, .51, .49, .14, "24435d", 0, .26},
		{.50, .53, .09, .35, "c2e9f4", 0, .2},
	},
	RoadBuilding = {
		{.51, .37, .77, .23, "ab6236", -24, .20},
		{.51, .33, .77, .17, "eaaa65", -24, .22},
		{.49, .65, .77, .23, "ab6236", -24, .20},
		{.49, .61, .77, .17, "ffd08b", -24, .22},
		{.49, .33, .18, .06, "fff1cf", -24, .4},
		{.47, .61, .18, .06, "fff1cf", -24, .4},
	},
	Plenty = {
		{.43, .62, .10, .57, "a96621", 27, .40},
		{.46, .49, .23, .31, "ee9e24", -27, .42},
		{.62, .45, .21, .32, "ffc542", 55, .42},
		{.62, .26, .21, .33, "ffd96a", 27, .42},
		{.41, .70, .30, .13, "63bf55", 20, .40},
	},
	Monopoly = {
		{.26, .40, .20, .35, "ffbf31", -16, .16},
		{.50, .35, .24, .29, "ffcf46", 45, .18},
		{.74, .40, .20, .35, "ffbf31", 16, .16},
		{.50, .58, .70, .34, "ffbd32", 0, .14},
		{.50, .71, .70, .12, "c27d26", 0, .25},
		{.50, .56, .15, .15, "c14d70", 45, .16},
	},
	Victory = {
		{.22, .33, .23, .25, "b378d5", 0, .30},
		{.78, .33, .23, .25, "b378d5", 0, .30},
		{.50, .40, .52, .50, "8344a7", 0, .30},
		{.50, .32, .52, .32, "cc91ee", 0, .12},
		{.50, .65, .14, .24, "8344a7", 0, .16},
		{.50, .81, .49, .13, "8344a7", 0, .19},
		{.50, .39, .15, .15, "fff0a4", 45, .12},
	},
}
local titles = {Village = "Aldeia", City = "Cidade", Buy = "Carta de desenvolvimento"}
local developmentCards = {"Cavaleiro", "Construção de estradas", "Ano de fartura", "Monopólio", "Ponto de vitória"}
local developmentArt = {"Knight", "RoadBuilding", "Plenty", "Monopoly", "Victory"}

local function round(object, radius)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = object
end

local function outline(object, color, width)
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = color
	stroke.Thickness = width
	stroke.Parent = object
end

local function label(parent, text, size, maxSize, callback)
	local object = Instance.new(callback and "TextButton" or "TextLabel")
	object.Size = size
	object.BackgroundColor3 = cream
	object.BackgroundTransparency = callback and 0 or 1
	object.BorderSizePixel = 0
	object.Font = Enum.Font.GothamBold
	object.Text = text
	object.TextColor3 = ink
	object.TextScaled = true
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = maxSize
	limit.Parent = object
	if callback then
		round(object, 10)
		object.Activated:Connect(callback)
	end
	object.Parent = parent
	return object
end

local function row(parent, size, position, padding)
	local frame = Instance.new("Frame")
	frame.Size = size
	frame.Position = position
	frame.BackgroundTransparency = 1
	frame.Parent = parent
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, padding)
	layout.Parent = frame
	return frame, layout
end

local function clearRow(frame)
	for _, child in frame:GetChildren() do
		if child:IsA("GuiObject") then child:Destroy() end
	end
end

local function borderGradient(parent, x, y, w, h, rotation)
	local edge = Instance.new("Frame")
	edge.Position = UDim2.fromScale(x, y)
	edge.Size = UDim2.fromScale(w, h)
	edge.BackgroundColor3 = gold
	edge.BorderSizePixel = 0
	local fade = Instance.new("UIGradient")
	fade.Rotation = rotation
	fade.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.12),
		NumberSequenceKeypoint.new(0.34, 0.68),
		NumberSequenceKeypoint.new(1, 1),
	})
	fade.Parent = edge
	edge.Parent = parent
end

local function image(parent, asset)
	local icon = Instance.new("ImageLabel")
	icon.BackgroundTransparency = 1
	icon.Image = asset
	icon.ScaleType = Enum.ScaleType.Fit
	icon.Parent = parent
	return icon
end

local function constructionIcon(parent, kind)
	local container = Instance.new("Frame")
	container.BackgroundTransparency = 1
	container.Parent = parent

	local fallback = Instance.new("Frame")
	fallback.Size = UDim2.fromScale(1, 1)
	fallback.BackgroundTransparency = 1
	fallback.Parent = container
	for index, shape in ipairs(silhouettes[kind]) do
		local x, y, width, height, color, angle, radius = table.unpack(shape)
		local part = Instance.new("Frame")
		part.AnchorPoint = Vector2.new(0.5, 0.5)
		part.Position = UDim2.fromScale(x, y)
		part.Size = UDim2.fromScale(width, height)
		part.BackgroundColor3 = Color3.fromHex(color)
		part.BorderSizePixel = 0
		part.Rotation = angle
		part.ZIndex = index
		if radius then
			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(radius, 0)
			corner.Parent = part
		end
		part.Parent = fallback
	end

	if not art[kind] then return container end
	local uploaded = image(container, art[kind])
	uploaded.Size = UDim2.fromScale(1, 1)
	uploaded.ZIndex = 2
	local function showLoadedImage()
		fallback.Visible = not uploaded.IsLoaded
	end
	uploaded:GetPropertyChangedSignal("IsLoaded"):Connect(showLoadedImage)
	showLoadedImage()
	return container
end

local function renderDevelopmentHand(hand, player, actions, play)
	clearRow(hand)
	local kinds = {}
	for index in ipairs(developmentCards) do
		if player.cards[index] + player.fresh[index] > 0 then table.insert(kinds, index) end
	end
	for position, index in ipairs(kinds) do
		local owned, fresh = player.cards[index], player.fresh[index]
		local action = actions[index]
		local fan = position - (#kinds + 1) / 2
		local button = Instance.new("TextButton")
		button.Name = developmentArt[index]
		button.Size = UDim2.new(0.2, -4, 1, 0)
		button.LayoutOrder = position
		button.Text = ""
		button.BackgroundTransparency = 1
		button.AutoButtonColor = false
		button.Selectable = action ~= nil
		button.Parent = hand

		local card = Instance.new("Frame")
		card.Size = UDim2.new(1, -2, 1, -19)
		card.AnchorPoint = Vector2.new(0.5, 1)
		card.BackgroundColor3 = action and paper or muted
		card.BorderSizePixel = 0
		card.Parent = button
		round(card, 9)
		outline(card, ink, 2)
		local stroke = card:FindFirstChildOfClass("UIStroke")

		local icon = constructionIcon(card, developmentArt[index])
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.Position = UDim2.fromScale(0.5, 0.31)
		icon.Size = UDim2.fromScale(0.67, 0.51)
		Instance.new("UIAspectRatioConstraint", icon)

		local title = label(card, developmentCards[index], UDim2.new(1, -6, 0.26, 0), 13)
		title.Position = UDim2.new(0, 3, 0.56, 0)
		title.TextWrapped = true
		local status = index == 5 and "Passiva" or action and "Usar"
			or fresh > 0 and (fresh == 1 and "1 nova" or ("%d novas"):format(fresh)) or "Indisponível"
		local caption = label(card, status, UDim2.new(1, -6, 0.17, 0), 11)
		caption.Position = UDim2.new(0, 3, 0.82, 0)
		local amount = owned + fresh
		if amount > 1 then
			local count = label(card, tostring(amount), UDim2.fromOffset(18, 18), 12)
			count.AnchorPoint = Vector2.new(1, 0)
			count.Position = UDim2.new(1, -2, 0, 2)
			count.BackgroundTransparency = 0
			count.BackgroundColor3 = costTile
			round(count, 6)
		end

		local hovered, focused = false, false
		local function highlight()
			local selected = hovered or focused
			card.Position = UDim2.new(0.5, 0, 1, math.abs(fan) * 2 - (selected and 17 or 4))
			card.Rotation = selected and 0 or fan * 3
			button.ZIndex = selected and 2 or 1
			stroke.Color = selected and gold or ink
		end
		button.MouseEnter:Connect(function() hovered = true highlight() end)
		button.MouseLeave:Connect(function() hovered = false highlight() end)
		button.SelectionGained:Connect(function() focused = true highlight() end)
		button.SelectionLost:Connect(function() focused = false highlight() end)
		if action then button.Activated:Connect(function() play(action) end) end
		highlight()
	end
	return #kinds > 0
end

local function constructionPin(parent)
	local pin = Instance.new("Frame")
	pin.Size = UDim2.fromScale(1, 1)
	pin.BackgroundTransparency = 1
	pin.Parent = parent

	local tail = Instance.new("Frame")
	tail.AnchorPoint = Vector2.new(0.5, 0.5)
	tail.Position = UDim2.fromScale(0.5, 0.79)
	tail.Size = UDim2.fromScale(0.28, 0.28)
	tail.Rotation = 45
	tail.BorderSizePixel = 0
	tail.BackgroundColor3 = ink
	tail.Parent = pin

	local face = Instance.new("Frame")
	face.AnchorPoint = Vector2.new(0.5, 0.5)
	face.Position = UDim2.fromScale(0.5, 0.40)
	face.Size = UDim2.fromScale(0.76, 0.76)
	face.BorderSizePixel = 0
	face.ZIndex = 2
	face.Parent = pin
	round(face, 100)
	outline(face, ink, 1.5)

	local tip = tail:Clone()
	tip.Position = UDim2.fromScale(0.5, 0.75)
	tip.Size = UDim2.fromScale(0.22, 0.22)
	tip.ZIndex = 3
	tip.Parent = pin

	local hammer = constructionIcon(face, "Hammer")
	hammer.AnchorPoint = Vector2.new(0.5, 0.5)
	hammer.Position = UDim2.fromScale(0.49, 0.52)
	hammer.Size = UDim2.fromScale(0.88, 0.88)
	return pin, face, tip
end

function Construction.create(playerGui, worldPoint, send)
	local gui = Instance.new("ScreenGui")
	gui.Name = "BoardConstruction"
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.None
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 1
	gui.Parent = playerGui

	local roadWarning = Instance.new("Sound")
	roadWarning.Name = "MateriaisDeEstradaInsuficientes"
	roadWarning.SoundId = "rbxasset://sounds/volume_slider.ogg"
	roadWarning.Volume = 0.45
	roadWarning.Parent = game:GetService("SoundService")

	local glow = Instance.new("Frame")
	glow.Size = UDim2.fromScale(1, 1)
	glow.BackgroundTransparency = 1
	glow.Visible = false
	glow.Parent = gui
	borderGradient(glow, 0, 0, 1, 0.105, 90)
	borderGradient(glow, 0, 0.895, 1, 0.105, -90)
	borderGradient(glow, 0, 0, 0.07, 1, 0)
	borderGradient(glow, 0.93, 0, 0.07, 1, 180)

	local hitLayer = Instance.new("Frame")
	hitLayer.Size = UDim2.fromScale(1, 1)
	hitLayer.BackgroundTransparency = 1
	hitLayer.ZIndex = 2
	hitLayer.Parent = gui

	local header = Instance.new("Frame")
	header.BackgroundTransparency = 1
	header.AnchorPoint = Vector2.new(0.5, 0)
	header.Position = UDim2.new(0.5, 0, 0, 15)
	header.Size = UDim2.new(1, -28, 0, 108)
	header.ZIndex = 3
	header.Parent = gui
	local headerLimit = Instance.new("UISizeConstraint")
	headerLimit.MaxSize = Vector2.new(400, 108)
	headerLimit.Parent = header
	local heading = label(header, "", UDim2.new(1, 0, 0, 34), 22)
	heading.BackgroundTransparency = 0
	round(heading, 13)
	heading.Visible = false
	local openingStatus = label(header, "", UDim2.new(1, 0, 0, 26), 15)
	openingStatus.Position = UDim2.fromOffset(0, 39)
	openingStatus.BackgroundTransparency = 0
	openingStatus.Visible = false
	round(openingStatus, 9)
	local controls = row(header, UDim2.new(1, 0, 0, 33), UDim2.fromOffset(0, 40), 6)

	local score = Instance.new("Frame")
	score.Name = "Placar"
	score.AnchorPoint = Vector2.new(1, 0)
	score.Position = UDim2.new(1, -16, 0, 15)
	score.Size = UDim2.new(1, -32, 0, 104)
	score.BackgroundTransparency = 1
	score.ZIndex = 3
	score.Visible = false
	score.Parent = gui
	local scoreLimit = Instance.new("UISizeConstraint")
	scoreLimit.Parent = score

	local pointsLabel = label(score, "", UDim2.fromOffset(106, 33), 18)
	pointsLabel.AnchorPoint = Vector2.new(1, 0)
	pointsLabel.Position = UDim2.fromScale(1, 0)
	pointsLabel.BackgroundTransparency = 0
	round(pointsLabel, 11)
	outline(pointsLabel, ink, 2)

	local cardGap, cardWidth = 6, 94
	local playersRow = row(score, UDim2.new(1, 0, 0, 54), UDim2.fromOffset(0, 41), cardGap)
	playersRow.Name = "Jogadores"
	local playerCards = {}

	local function counter(card, position, icon)
		local stat = Instance.new("Frame")
		stat.Position = position
		stat.Size = UDim2.new(0.5, -6, 0, 24)
		stat.BackgroundColor3 = costTile
		stat.BorderSizePixel = 0
		stat.Parent = card
		round(stat, 6)
		icon.Parent = stat
		icon.Size = UDim2.fromOffset(16, 16)
		icon.Position = UDim2.fromOffset(3, 4)
		local value = label(stat, "", UDim2.new(1, -20, 1, 0), 13)
		value.Position = UDim2.fromOffset(19, 0)
		return value
	end

	local function updateScore(state)
		score.Visible = state.phase ~= "Won"
		if not score.Visible then return end
		local points = state.players[state.seat].points
		pointsLabel.Text = points == 1 and "1 ponto" or ("%d pontos"):format(points)
		local count = #state.players
		scoreLimit.MaxSize = Vector2.new(count * cardWidth + (count - 1) * cardGap, 104)

		for seat, player in ipairs(state.players) do
			local entry = playerCards[seat]
			if not entry then
				local card = Instance.new("Frame")
				card.Name = "Jogador" .. seat
				card.LayoutOrder = seat
				card.BackgroundColor3 = cream
				card.BorderSizePixel = 0
				card.Parent = playersRow
				round(card, 10)
				outline(card, ink, 2)

				local nameLabel = label(card, "", UDim2.new(1, -10, 0, 19), 13)
				nameLabel.Position = UDim2.fromOffset(5, 4)
				nameLabel.TextScaled = false
				nameLabel.TextSize = 13
				nameLabel.TextTruncate = Enum.TextTruncate.AtEnd
				entry = {
					card = card,
					name = nameLabel,
					resources = counter(card, UDim2.fromOffset(4, 25), image(card, Icons[0])),
					development = counter(card, UDim2.new(0.5, 2, 0, 25), constructionIcon(card, "Buy")),
				}
				playerCards[seat] = entry
			end
			entry.card.Size = UDim2.new(1 / count, -cardGap * (count - 1) / count, 1, 0)
			entry.name.Text = state.names[seat]
			entry.resources.Text = tostring(player.total)
			entry.development.Text = tostring(player.developmentTotal or 0)
		end
	end

	local turnDock = Instance.new("Frame")
	turnDock.Name = "AcoesDoTurno"
	turnDock.AnchorPoint = Vector2.new(0, 1)
	turnDock.Position = UDim2.new(0, 16, 1, -16)
	turnDock.Size = UDim2.new(1, -32, 0, 62)
	turnDock.BackgroundColor3 = cream
	turnDock.BorderSizePixel = 0
	turnDock.ZIndex = 3
	turnDock.Visible = false
	turnDock.Parent = gui
	round(turnDock, 15)
	outline(turnDock, ink, 2)
	local dockLimit = Instance.new("UISizeConstraint")
	dockLimit.MaxSize = Vector2.new(420, 62)
	dockLimit.Parent = turnDock
	local turnControls = row(turnDock, UDim2.new(1, -12, 1, -12), UDim2.fromOffset(6, 6), 4)

	local developmentHand = row(gui, UDim2.new(1, -28, 0, 112), UDim2.new(0.5, 0, 1, -16), 4)
	developmentHand.Name = "MaoDeDesenvolvimento"
	developmentHand.AnchorPoint = Vector2.new(0.5, 1)
	developmentHand.ZIndex = 5
	developmentHand.Visible = false
	local handLimit = Instance.new("UISizeConstraint")
	handLimit.MaxSize = Vector2.new(420, 112)
	handLimit.Parent = developmentHand

	local rollButton = Instance.new("TextButton")
	rollButton.Name = "LancarDado"
	rollButton.AnchorPoint = Vector2.new(0.5, 0.5)
	rollButton.Position = UDim2.fromScale(0.5, 0.5)
	rollButton.Size = UDim2.fromOffset(166, 166)
	rollButton.BackgroundTransparency = 1
	rollButton.BorderSizePixel = 0
	rollButton.AutoButtonColor = false
	rollButton.Text = ""
	rollButton.ZIndex = 4
	rollButton.Visible = false
	rollButton.Parent = gui
	local spinPreview, stopPreview = Dice.createPreview(rollButton)
	local rollCaption = label(rollButton, "Lançar dado", UDim2.fromOffset(112, 24), 14)
	rollCaption.AnchorPoint = Vector2.new(0.5, 0)
	rollCaption.Position = UDim2.new(0.5, 0, 1, -14)
	rollCaption.BackgroundColor3 = gold
	rollCaption.BackgroundTransparency = 0
	round(rollCaption, 8)

	local cardGui = Instance.new("ScreenGui")
	cardGui.Name = "BoardConstructionCards"
	cardGui.ResetOnSpawn = false
	cardGui.ScreenInsets = Enum.ScreenInsets.None
	cardGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	cardGui.DisplayOrder = gui.DisplayOrder + 1
	cardGui.Enabled = false
	cardGui.Parent = playerGui

	local cardBackdrop = Instance.new("TextButton")
	cardBackdrop.Size = UDim2.fromScale(1, 1)
	cardBackdrop.BackgroundColor3 = ink
	cardBackdrop.BackgroundTransparency = 0.31
	cardBackdrop.BorderSizePixel = 0
	cardBackdrop.Text = ""
	cardBackdrop.AutoButtonColor = false
	cardBackdrop.Selectable = false
	cardBackdrop.Parent = cardGui

	local tradeDestinations = row(cardGui, UDim2.new(1, -24, 0, 108), UDim2.fromScale(0.5, 0.5), 10)
	tradeDestinations.AnchorPoint = Vector2.new(0.5, 0.5)
	tradeDestinations.ZIndex = 2
	tradeDestinations.Visible = false
	local destinationsLimit = Instance.new("UISizeConstraint")
	destinationsLimit.MaxSize = Vector2.new(512, 108)
	destinationsLimit.Parent = tradeDestinations

	local cardPanel = Instance.new("Frame")
	cardPanel.AnchorPoint = Vector2.new(0.5, 0.5)
	cardPanel.Position = UDim2.fromScale(0.5, 0.5)
	cardPanel.Size = UDim2.new(1, -24, 0, 286)
	cardPanel.BackgroundColor3 = cream
	cardPanel.BorderSizePixel = 0
	cardPanel.Active = true
	cardPanel.ZIndex = 2
	cardPanel.Parent = cardGui
	round(cardPanel, 20)
	outline(cardPanel, ink, 2)
	local cardLimit = Instance.new("UISizeConstraint")
	cardLimit.MaxSize = Vector2.new(530, 286)
	cardLimit.Parent = cardPanel
	local panelTitle = label(cardPanel, "Escolher construção", UDim2.new(1, -102, 0, 33), 21)
	panelTitle.Position = UDim2.fromOffset(48, 10)
	local cards = row(cardPanel, UDim2.new(1, -24, 1, -62), UDim2.fromOffset(12, 48), 10)
	local tradeWorkspace = Instance.new("ScrollingFrame")
	tradeWorkspace.Name = "Negociacao"
	tradeWorkspace.AnchorPoint = Vector2.new(0.5, 0.5)
	tradeWorkspace.Position = UDim2.fromScale(0.5, 0.5)
	tradeWorkspace.Size = UDim2.new(1, -24, 0.88, 0)
	tradeWorkspace.BackgroundTransparency = 1
	tradeWorkspace.BorderSizePixel = 0
	tradeWorkspace.CanvasSize = UDim2.fromOffset(0, 0)
	tradeWorkspace.AutomaticCanvasSize = Enum.AutomaticSize.Y
	tradeWorkspace.ScrollingDirection = Enum.ScrollingDirection.Y
	tradeWorkspace.ScrollBarThickness = 5
	tradeWorkspace.ScrollBarImageColor3 = ink
	tradeWorkspace.ZIndex = 2
	tradeWorkspace.Visible = false
	local tradeLayout = Instance.new("UIListLayout")
	tradeLayout.SortOrder = Enum.SortOrder.LayoutOrder
	tradeLayout.Padding = UDim.new(0, 5)
	tradeLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	tradeLayout.Parent = tradeWorkspace
	local workspaceLimit = Instance.new("UISizeConstraint")
	workspaceLimit.MaxSize = Vector2.new(576, 320)
	workspaceLimit.Parent = tradeWorkspace
	tradeWorkspace.Parent = cardGui

	local markers = Instance.new("Folder")
	markers.Name = "PontosDeConstrucao"
	local markerPool = {}
	local state, options, version
	local mode, previousPhase, selected
	local tradeDraft
	local counterDraft
	local buying, buyIndex
	local hasDevelopmentCards = false
	local cardActions = {}
	local discardActions = {}
	local markersUsed = 0
	local renderCards, render, close
	local pending = false
	local diceRolling = false
	local rollIndex

	local function submit(index)
		if pending then return end
		pending = true
		send(version, index)
	end

	local resultOverlay = Instance.new("Frame")
	resultOverlay.Name = "ResultadoDaPartida"
	resultOverlay.Size = UDim2.fromScale(1, 1)
	resultOverlay.BackgroundTransparency = 1
	resultOverlay.ZIndex = 10
	resultOverlay.Visible = false
	resultOverlay.Parent = gui

	local resultPanel = Instance.new("Frame")
	resultPanel.AnchorPoint = Vector2.new(0.5, 0.5)
	resultPanel.Position = UDim2.fromScale(0.5, 0.5)
	resultPanel.Size = UDim2.new(1, -32, 0, 138)
	resultPanel.BackgroundTransparency = 1
	resultPanel.ZIndex = 2
	resultPanel.Parent = resultOverlay
	local resultLimit = Instance.new("UISizeConstraint")
	resultLimit.MaxSize = Vector2.new(380, 138)
	resultLimit.Parent = resultPanel

	local resultTitle = label(resultPanel, "", UDim2.new(1, 0, 0, 68), 40)
	resultTitle.BackgroundTransparency = 0
	round(resultTitle, 17)

	local resultAction, restartAction
	local resultMenu = label(resultPanel, "Voltar ao menu", UDim2.fromOffset(176, 46), 18, function()
		if resultAction then submit(resultAction) end
	end)
	resultMenu.AnchorPoint = Vector2.new(0.5, 0)
	resultMenu.Position = UDim2.new(0.5, 0, 0, 82)
	local resultRestart = label(resultPanel, "Reiniciar", UDim2.fromOffset(126, 46), 18, function()
		if restartAction then submit(restartAction) end
	end)
	resultRestart.AnchorPoint = Vector2.new(0.5, 0)
	resultRestart.Position = UDim2.new(0.5, 0, 0, 136)

	local result, stopResultEffects
	local function renderResult(isFinished)
		local outcome
		if isFinished then outcome = state.turn == state.seat and "Victory" or "Defeat" end
		if result ~= outcome then
			if stopResultEffects then
				stopResultEffects()
				stopResultEffects = nil
			end
			result = outcome
			if outcome then
				stopResultEffects = ResultEffects.start(resultOverlay, outcome == "Victory")
			end
		end
		resultOverlay.Visible = isFinished
		if not isFinished then return end

		local won = outcome == "Victory"
		resultPanel.Position = UDim2.new(0.5, 0, 0.5, won and 35 or -36)
		resultTitle.Text = won and "Você venceu!" or "Você perdeu!"
		resultTitle.TextColor3 = won and ink or Color3.fromHex("282828")
		resultTitle.BackgroundColor3 = won and gold or Color3.fromHex("d7d7d7")
		resultMenu.TextColor3 = resultTitle.TextColor3
		resultMenu.BackgroundColor3 = won and cream or Color3.fromHex("ededed")
		resultMenu.Visible = resultAction ~= nil
		resultMenu.Size = UDim2.new(0.72, 0, 0, 46)
		resultRestart.Size = UDim2.new(0.48, 0, 0, 36)
		resultRestart.Visible = restartAction ~= nil
		resultRestart.TextColor3 = resultTitle.TextColor3
		resultRestart.BackgroundColor3 = resultMenu.BackgroundColor3
	end

	local function discardResource(resource)
		local action = discardActions[resource]
		if action then submit(action) end
	end

	rollButton.Activated:Connect(function()
		if not rollIndex or pending or not rollButton.Active or cardGui.Enabled then return end
		rollButton.Active = false
		spinPreview(function()
			if rollIndex then submit(rollIndex) end
		end)
	end)

	local function makeControl(text, action, active)
		local control = label(turnControls, text, UDim2.new(0.30, 0, 1, 0), 15, action)
		if active then control.BackgroundColor3 = gold end
		return control
	end

	local function makeTurnAction(kind, caption, action, active)
		local button = makeControl("", action, active)
		button.Size = UDim2.new(0.2, -3.2, 1, 0)
		button.BackgroundColor3 = active and gold or costTile
		local icon = constructionIcon(button, kind)
		icon.AnchorPoint = Vector2.new(0.5, 0)
		icon.Position = UDim2.new(0.5, 0, 0, 2)
		icon.Size = UDim2.fromOffset(30, 30)
		local text = label(button, caption, UDim2.new(1, -4, 0, 16), 12)
		text.Position = UDim2.new(0, 2, 1, -17)
		return button
	end

	local function takeMarker(index)
		local entry = markerPool[index]
		if entry then return entry end
		local disk = Instance.new("Part")
		disk.Name = "Ponto"
		disk.Shape = Enum.PartType.Cylinder
		disk.Anchored = true
		disk.CanCollide = false
		disk.CanTouch = false
		disk.CanQuery = false
		disk.CastShadow = false
		disk.Material = Enum.Material.Neon

		local hit = Instance.new("TextButton")
		hit.Name = "SelecionarPonto"
		hit.AnchorPoint = Vector2.new(0.5, 0.5)
		hit.BackgroundTransparency = 1
		hit.AutoButtonColor = false
		hit.Text = ""
		hit.ZIndex = 2
		hit.Visible = false
		hit.Parent = hitLayer
		local pin, face, tip = constructionPin(hit)
		entry = {disk = disk, hit = hit, pin = pin, face = face, tip = tip}
		markerPool[index] = entry
		hit.Activated:Connect(function()
			if pending then return end
			if mode == "Road" then
				if entry.actions.Road then
					submit(entry.actions.Road)
				elseif entry.missingRoadMaterials then
					roadWarning.TimePosition = 0
					roadWarning:Play()
				end
				return
			end
			if mode == "Block" then
				if entry.actions.Block then submit(entry.actions.Block) end
				return
			end
			selected = selected ~= entry.point and entry.point or nil
			renderCards()
		end)
		return entry
	end

	local function reproject()
		local camera = workspace.CurrentCamera
		if not camera then
			for index = 1, markersUsed do markerPool[index].hit.Visible = false end
			return
		end
		header.Position = UDim2.new(0.5, 0, 0, camera.ViewportSize.X < 650 and 55 or 15)
		turnDock.Position = UDim2.new(0, 16, 1, camera.ViewportSize.X < 820 and -88 or -16)
		local width, height = camera.ViewportSize.X, camera.ViewportSize.Y
		local headerTop = width < 650 and 55 or 15
		local cardsTop = 41
		local scoreWidth = math.min(width - 32, scoreLimit.MaxSize.X)
		local headerWidth = math.min(width - 28, 400)
		if heading.Visible and scoreWidth + 16 > (width - headerWidth) / 2 then
			local headerHeight = openingStatus.Visible and 69 or 37
			if state and state.phase == "Opening" and openingStatus.Visible then headerHeight += 32 end
			cardsTop = math.max(cardsTop, headerTop + headerHeight - 15 + 4)
		end
		playersRow.Position = UDim2.fromOffset(0, cardsTop)
		local handBottom = width < 820 and -158 or width < 1300 and -88 or -16
		developmentHand.Position = UDim2.new(0.5, 0, 1, handBottom)
		developmentHand.Size = UDim2.new(1, -28, 0, height < 480 and 94 or 112)
		for index = 1, markersUsed do
			local entry = markerPool[index]
			local point, visible = camera:WorldToViewportPoint(entry.hitPosition)
			entry.hit.Position = UDim2.fromOffset(point.X, point.Y)
			local right = camera:WorldToViewportPoint(entry.hitPosition + camera.CFrame.RightVector * 2.5)
			local projectedSize = math.abs(right.X - point.X)
			local size = entry.pin.Visible and math.clamp(projectedSize * 1.45, 24, 36) or math.clamp(projectedSize, 20, 32)
			entry.hit.Size = UDim2.fromOffset(size, size)
			entry.hit.Visible = visible
		end
	end

	local actionByPoint = {}
	local function exitTrade()
		tradeDraft = nil
		render()
	end

	local tradeUi = {
		label = label,
		image = image,
		outline = outline,
		round = round,
		row = row,
		icon = constructionIcon,
	}

	renderCards = function()
		clearRow(cards)
		clearRow(tradeDestinations)
		clearRow(tradeWorkspace)
		local trading = tradeDraft ~= nil
		local incoming = state.incomingOffer
		local choosingDestination = trading and incoming == nil and (tradeDraft.destination == nil
			or (tradeDraft.port ~= nil and not TradeRules.ownsHarbor(state, state.seat, tradeDraft.port)))
		local negotiating = incoming ~= nil or trading
		if negotiating then
			heading.Text = "Modo Negociação"
			heading.Visible = true
		end
		cardGui.Enabled = incoming ~= nil or selected ~= nil or trading or buying == true
		hitLayer.Visible = not cardGui.Enabled
		developmentHand.Visible = hasDevelopmentCards and not cardGui.Enabled
		cardBackdrop.BackgroundTransparency = negotiating and 0.68 or 0.31
		cardPanel.Visible = not negotiating
		tradeDestinations.Visible = choosingDestination
		tradeWorkspace.Visible = negotiating and not choosingDestination
		if choosingDestination then
			tradeWorkspace.CanvasPosition = Vector2.zero
			TradePanel.renderDestinations(tradeDestinations, state, tradeDraft, tradeUi, renderCards, exitTrade)
			return
		end

		if incoming then
			if not counterDraft then
				counterDraft = OfferPanel.new(incoming.action)
				tradeWorkspace.CanvasPosition = Vector2.zero
			end
			OfferPanel.render(tradeWorkspace, incoming, state.names, state.me.hand, counterDraft, tradeUi, renderCards, submit, pending)
			return
		end
		if trading then
			TradePanel.render(tradeWorkspace, state, tradeDraft, tradeUi, renderCards, submit, exitTrade, pending)
			return
		end
		close.Visible = true
		panelTitle.Text = buying and "Comprar carta" or "Escolher construção"
		if not selected and not buying then return end
		local atPoint = actionByPoint[selected] or {}
		local setup = state.phase == "Settle"
		local choices = buying and {"Buy"} or setup and {"Village"} or {"Village", "City"}
		local single = #choices == 1
		cardPanel.Size = UDim2.new(1, -24, 0, 286)
		cardLimit.MaxSize = Vector2.new(single and 300 or 530, 286)
		for _, kind in choices do
			local option = buying and buyIndex or atPoint[kind]
			local card = Instance.new("Frame")
			card.Size = UDim2.new(single and 1 or 0.5, single and 0 or -5, 1, 0)
			card.Active = true
			card.BackgroundColor3 = option and paper or muted
			card.BorderSizePixel = 0
			round(card, 14)
			outline(card, option and gold or costTile, 1.5)
			card.Parent = cards

			local title = label(card, titles[kind], UDim2.new(1, 0, 0, 25), 19)
			title.Position = UDim2.fromOffset(0, 6)
			local previewTile = Instance.new("Frame")
			previewTile.AnchorPoint = Vector2.new(0.5, 0)
			previewTile.Position = UDim2.new(0.5, 0, 0, 34)
			previewTile.Size = UDim2.fromOffset(80, 80)
			previewTile.BackgroundColor3 = kind == "City" and Color3.fromHex("d8efe8") or Color3.fromHex("ffe6ab")
			previewTile.BorderSizePixel = 0
			previewTile.Parent = card
			round(previewTile, 40)
			local preview = constructionIcon(previewTile, kind)
			preview.AnchorPoint = Vector2.new(0.5, 0)
			preview.Position = UDim2.new(0.5, 0, 0, 4)
			preview.Size = UDim2.fromOffset(72, 72)

			local costs = row(card, UDim2.new(1, -12, 0, 51), UDim2.fromOffset(6, 123), 4)
			if setup then
				local free = label(costs, "Sem custo", UDim2.fromOffset(116, 28), 14)
				free.BackgroundTransparency = 0
				free.BackgroundColor3 = Color3.fromHex("d8efe8")
				round(free, 9)
			else
				for resource, needed in ipairs(Board.cost[kind]) do
					if needed == 0 then continue end
					local owned = state.me.hand[resource] or 0
					local cell = Instance.new("Frame")
					cell.Size = UDim2.new(0.25, -3, 1, 0)
					cell.BackgroundColor3 = owned < needed and Color3.fromHex("ffded7") or costTile
					cell.BorderSizePixel = 0
					cell.Parent = costs
					round(cell, 8)
					local item = image(cell, Icons[resource])
					item.Size = UDim2.new(1, 0, 0, 24)
					local quantity = label(cell, ("%d/%d"):format(owned, needed), UDim2.new(1, 0, 0, 16), 14)
					quantity.Position = UDim2.fromOffset(0, 24)
					if owned < needed then
						quantity.TextColor3 = missingColor
						local missing = label(cell, ("−%d"):format(needed - owned), UDim2.new(1, 0, 0, 10), 10)
						missing.Position = UDim2.fromOffset(0, 40)
						missing.TextColor3 = quantity.TextColor3
					end
				end
			end

			local confirm = label(card, option and (buying and "Comprar" or "Construir") or "Indisponível", UDim2.new(1, -16, 0, 34), 16,
				option and function() submit(option) end or nil)
			confirm.Position = UDim2.new(0, 8, 1, -42)
			confirm.BackgroundTransparency = 0
			confirm.BackgroundColor3 = option and gold or Color3.fromHex("ded5c7")
			if not option then round(confirm, 10) end
		end
	end
	local function closeCards()
		if pending or state.incomingOffer or tradeDraft then return end
		selected = nil
		buying = false
		renderCards()
	end
	local function openTrade(port)
		if pending or cardGui.Enabled or not state or state.phase ~= "Build" or state.turn ~= state.seat or state.actor ~= nil then return end
		if port and not TradeRules.ownsHarbor(state, state.seat, port) then return end
		tradeDraft = TradePanel.new(port, state.seat)
		mode = nil
		tradeWorkspace.CanvasPosition = Vector2.zero
		render()
	end
	cardBackdrop.Activated:Connect(closeCards)
	close = label(cardPanel, "×", UDim2.fromOffset(31, 31), 23, closeCards)
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, -10, 0, 10)
	close.BackgroundColor3 = costTile

	local function toggleBuildMode(nextMode)
		if mode == nextMode then
			mode = nil
		else
			mode = nextMode
		end
		selected = nil
		render()
	end

	render = function()
		local names = state.names
		clearRow(controls)
		clearRow(turnControls)
		actionByPoint = {}
		buyIndex = nil
		cardActions = {}
		discardActions = {}
		local mandatoryControls = {}
		local done, roll, openingRoll
		resultAction, restartAction = nil, nil
		for index, action in ipairs(options) do
			local kind = action.kind
			local onMap = (mode == "Building" and (kind == "Village" or kind == "City"))
				or (mode == "Road" and kind == "Road") or (mode == "Block" and kind == "Block")
			if onMap then
				local atPoint = actionByPoint[action.a] or {}
				atPoint[kind] = index
				actionByPoint[action.a] = atPoint
			elseif kind == "End" then
				done = index
			elseif kind == "Roll" then
				roll = index
			elseif kind == "OpeningRoll" then
				openingRoll = index
			elseif kind == "Buy" then
				buyIndex = index
			elseif kind == "Card" then
				cardActions[action.a] = index
			elseif kind == "Discard" then
				discardActions[action.a] = index
			elseif kind == "ReturnToLobby" then
				resultAction = index
			elseif kind == "Restart" then
				restartAction = index
			elseif kind == "Steal" or kind == "Skip" or kind == "Gift" or kind == "Monopoly" then
				local caption = kind == "Steal" and names[action.a]
					or (kind == "Gift" or kind == "Monopoly") and Board.goods[action.a] or "Continuar"
				local actionIndex = index
				table.insert(mandatoryControls, makeControl(caption, function() submit(actionIndex) end))
			end
		end
		if #mandatoryControls > 3 then
			for _, control in mandatoryControls do
				control.Size = UDim2.new(1 / #mandatoryControls, -6, 1, 0)
			end
		end
		local finished = state.phase == "Won"
		renderResult(finished)
		updateScore(state)
		local function openPurchase()
			buying = true
			renderCards()
		end
		rollIndex = openingRoll or roll
		rollButton.Visible = rollIndex ~= nil
		rollButton.Active = rollButton.Visible
		rollButton.Selectable = rollButton.Visible
		rollCaption.Text = openingRoll and "Lançar dado" or "Lançar dados"
		if not rollIndex then stopPreview() end
		if done then
			makeTurnAction("City", "Construir cidade", function() toggleBuildMode("Building") end, mode == "Building")
			makeTurnAction("Road", "Construir estrada", function() toggleBuildMode("Road") end, mode == "Road")
			makeTurnAction("Trade", "Negociar", function() openTrade() end)
			makeTurnAction("Buy", "Comprar carta", openPurchase)
			makeTurnAction("End", "Encerrar turno", function() submit(done) end)
		end
		turnDock.Visible = done ~= nil or #mandatoryControls > 0
		hasDevelopmentCards = not finished and renderDevelopmentHand(developmentHand, state.me, cardActions, submit)
		glow.Visible = mode == "Building" or mode == "Road"
		if state.phase == "Opening" then
			local opening = state.opening
			heading.Text = opening.round == 1 and "Quem começa?" or "Desempate"
			local results = {}
			for index, player in ipairs(opening.contenders) do
				local score = opening.results[player]
				results[index] = names[player] .. " " .. (score > 0 and tostring(score) or "–")
			end
			openingStatus.Text = table.concat(results, "  ·  ")
			openingStatus.Visible = true
			controls.Position = UDim2.fromOffset(0, 70)
			heading.Visible = true
			if not openingRoll then
				local message = diceRolling and ("%s lançou"):format(names[state.turn]) or ("Vez de %s"):format(names[state.turn])
				if state.turn == state.seat then message = diceRolling and "Você lançou" or "Sua vez" end
				local status = label(controls, message, UDim2.fromScale(0.64, 1), 15)
				status.BackgroundTransparency = 0
				round(status, 10)
			end
		elseif finished then
			heading.Visible = false
			openingStatus.Visible = false
		elseif next(discardActions) then
			local remaining = state.discards[state.seat]
			heading.Text = remaining == 1 and "Descarte 1 recurso" or ("Descarte %d recursos"):format(remaining)
			heading.Visible = true
			openingStatus.Text = "Arraste para fora do inventário"
			openingStatus.Visible = true
			controls.Position = UDim2.fromOffset(0, 70)
		else
			local showWinner = state.starter ~= nil and state.setup == 1
			heading.Text = mode == "Building" and "Modo Construção / Prédio"
				or mode == "Road" and "Modo Construção / Estrada"
				or mode == "Block" and "Escolha onde mover o ladrão" or "Construção inicial"
			heading.Visible = mode ~= nil or showWinner
			openingStatus.Visible = showWinner
			if showWinner then
				openingStatus.Text = ("%s começa com %d"):format(names[state.starter], state.opening.results[state.starter])
			end
			controls.Position = UDim2.fromOffset(0, showWinner and 70 or 40)
		end
		local points = mode == "Building" and Board.nodes or mode == "Road" and Board.edges or mode == "Block" and Board.tiles
		local usedBefore = markersUsed
		markersUsed = 0
		if points then
			for index, point in ipairs(points) do
				local actions = actionByPoint[index] or {}
				local valid = next(actions) ~= nil
				if mode == "Block" and not valid then continue end
				markersUsed = markersUsed + 1
				local entry = takeMarker(markersUsed)
				entry.point, entry.actions = index, actions
				entry.missingRoadMaterials = mode == "Road" and state.roadsMissingMaterials ~= nil
					and table.find(state.roadsMissingMaterials, index) ~= nil
				local upgrade = actions.City ~= nil
				local height = 0.045
				if mode == "Building" and not upgrade then
					local owner = state.houses[index]
					if owner < 0 then height = 0.96 elseif owner > 0 then height = 0.51 end
				end
				entry.disk.Color = upgrade and gold or valid and green or red
				local diameter = upgrade and 6.0 or valid and mode ~= "Block" and 1.35 or valid and 2.6 or 1.7
				entry.disk.Size = Vector3.new(0.12, diameter, diameter)
				entry.disk.CFrame = CFrame.new(worldPoint(point, height)) * CFrame.Angles(0, 0, math.pi / 2)
				entry.disk.Parent = markers
				entry.hitPosition = worldPoint(point, upgrade and 0.56 or height)
				entry.pin.Visible = valid and mode ~= "Block"
				entry.hit.AnchorPoint = Vector2.new(0.5, entry.pin.Visible and 0.99 or 0.5)
				local pinColor = upgrade and Color3.fromHex("ffe6ab") or cream
				entry.face.BackgroundColor3 = pinColor
				entry.tip.BackgroundColor3 = pinColor
				entry.hit.Selectable = valid or entry.missingRoadMaterials
			end
		end
		for index = markersUsed + 1, usedBefore do
			local entry = markerPool[index]
			entry.disk.Parent = nil
			entry.hit.Visible = false
		end
		markers.Parent = markersUsed > 0 and workspace or nil
		renderCards()
		reproject()
	end

	local function update(nextState, nextOptions, nextVersion, isRolling)
		state, options, version = nextState, nextOptions, nextVersion
		if not state.incomingOffer then counterDraft = nil end
		diceRolling = isRolling == true
		pending = false
		selected = nil
		buying = false
		if state.phase ~= "Build" or state.turn ~= state.seat then tradeDraft = nil end
		if #options == 0 then
			mode = nil
		elseif state.phase == "Settle" then
			mode = "Building"
		elseif state.phase == "Path" or state.phase == "Free" then
			mode = "Road"
		elseif state.phase == "Block" then
			mode = "Block"
		elseif state.phase ~= "Build" or previousPhase ~= "Build" then
			mode = nil
		end
		previousPhase = state.phase
		render()
	end

	local function destroy()
		if stopResultEffects then stopResultEffects() end
		stopPreview()
		for _, entry in markerPool do entry.disk:Destroy() end
		markers:Destroy()
		roadWarning:Destroy()
		cardGui:Destroy()
		gui:Destroy()
	end

	return update, reproject, destroy, openTrade, discardResource
end

return Construction
