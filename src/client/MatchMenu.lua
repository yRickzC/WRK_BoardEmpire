local MatchMenu = {}

local ink = Color3.fromHex("294357")
local cream = Color3.fromHex("fff7e5")
local teal = Color3.fromHex("337c75")
local muted = Color3.fromHex("8c9da7")
local white = Color3.fromHex("ffffff")

local function round(object, radius)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = object
end

local function iconPart(parent, position, size, color, radius)
	local piece = Instance.new("Frame")
	piece.Position = position
	piece.Size = size
	piece.BackgroundColor3 = color
	piece.BorderSizePixel = 0
	round(piece, radius)
	piece.Parent = parent
end

local function drawIcon(parent, kind, color)
	local icon = Instance.new("Frame")
	icon.AnchorPoint = Vector2.new(0.5, 0)
	icon.Position = UDim2.new(0.5, 0, 0, 10)
	icon.Size = UDim2.fromOffset(46, 46)
	icon.BackgroundTransparency = 1
	icon.Parent = parent

	local function shape(x, y, width, height, tint, radius)
		iconPart(icon, UDim2.fromOffset(x, y), UDim2.fromOffset(width, height), tint, radius)
	end

	if kind == "Random" then
		shape(4, 4, 38, 38, color, 10)
		for _, dot in ipairs({{12, 12}, {28, 12}, {20, 20}, {12, 28}, {28, 28}}) do
			shape(dot[1], dot[2], 6, 6, white, 3)
		end
	elseif kind == "Bot" then
		shape(21, 2, 4, 9, color, 2)
		shape(5, 10, 36, 31, color, 9)
		shape(13, 21, 6, 6, white, 3)
		shape(27, 21, 6, 6, white, 3)
		shape(16, 31, 14, 3, white, 2)
	else
		if kind == "Party" then
			shape(27, 7, 14, 14, muted, 7)
			shape(23, 23, 22, 16, muted, 6)
		end
		shape(kind == "Party" and 8 or 14, 4, 18, 18, color, 9)
		shape(kind == "Party" and 2 or 8, 24, 30, 17, color, 7)
	end
end

local function card(parent, text, kind, color, columns, action)
	local item = Instance.new(action and "TextButton" or "Frame")
	item.Name = kind .. "Card"
	item.Size = UDim2.new(1 / columns, -8, 1, 0)
	item.BackgroundColor3 = cream
	item.BorderSizePixel = 0
	item.LayoutOrder = #parent:GetChildren()
	round(item, 10)
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = color
	stroke.Thickness = 2
	stroke.Parent = item
	if action then
		item.Text = ""
		item.Activated:Connect(action)
	end
	drawIcon(item, kind, color)
	local caption = Instance.new("TextLabel")
	caption.Position = UDim2.fromOffset(4, 57)
	caption.Size = UDim2.new(1, -8, 1, -60)
	caption.Text = text
	caption.TextColor3 = ink
	caption.TextSize = 14
	caption.TextWrapped = true
	caption.TextTruncate = Enum.TextTruncate.AtEnd
	caption.Font = Enum.Font.GothamBold
	caption.BackgroundTransparency = 1
	caption.Parent = item
	item.Parent = parent
end

local function clearContent(container)
	for _, child in container:GetChildren() do
		if child:IsA("GuiObject") then child:Destroy() end
	end
	container.CanvasPosition = Vector2.zero
end

local function row(parent)
	local frame = Instance.new("Frame")
	frame.Size = UDim2.new(1, -6, 0, 105)
	frame.BackgroundTransparency = 1
	frame.LayoutOrder = #parent:GetChildren()
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 8)
	layout.Parent = frame
	frame.Parent = parent
	return frame
end

local function surface(parent, width, height, color)
	local panel = Instance.new("ScrollingFrame")
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromScale(0.94, 0.9)
	panel.BackgroundColor3 = color
	panel.BorderSizePixel = 0
	panel.CanvasSize = UDim2.fromOffset(0, 0)
	panel.AutomaticCanvasSize = Enum.AutomaticSize.Y
	panel.ScrollingDirection = Enum.ScrollingDirection.Y
	panel.ScrollBarThickness = 4
	round(panel, 12)
	local max = Instance.new("UISizeConstraint")
	max.MaxSize = Vector2.new(width, height)
	max.Parent = panel
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 10)
	padding.PaddingRight = UDim.new(0, 10)
	padding.PaddingTop = UDim.new(0, 6)
	padding.PaddingBottom = UDim.new(0, 6)
	padding.Parent = panel
	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, 8)
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = panel
	panel.Parent = parent
	return panel, max
end

function MatchMenu.create(playerGui, send)
	local gui = Instance.new("ScreenGui")
	gui.Name = "BoardEmpireMatchMenu"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 10
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Enabled = false
	gui.Parent = playerGui

	local backgroundGui = Instance.new("ScreenGui")
	backgroundGui.Name = "BoardEmpireMatchBackdrop"
	backgroundGui.ResetOnSpawn = false
	backgroundGui.DisplayOrder = gui.DisplayOrder - 1
	backgroundGui.ScreenInsets = Enum.ScreenInsets.None
	backgroundGui.Enabled = false
	backgroundGui.Parent = playerGui

	local backdrop = Instance.new("Frame")
	backdrop.Size = UDim2.fromScale(1, 1)
	backdrop.BackgroundColor3 = Color3.fromHex("17120f")
	backdrop.BackgroundTransparency = 0.28
	backdrop.BorderSizePixel = 0
	backdrop.Parent = backgroundGui

	local inputLayer = Instance.new("Frame")
	inputLayer.Size = UDim2.fromScale(1, 1)
	inputLayer.BackgroundTransparency = 1
	inputLayer.Active = true
	inputLayer.Parent = gui

	local content, size = surface(inputLayer, 468, 240, ink)
	content.BackgroundTransparency = 1

	local popupTint = Instance.new("Frame")
	popupTint.Size = UDim2.fromScale(1, 1)
	popupTint.BackgroundColor3 = Color3.fromHex("141f28")
	popupTint.BackgroundTransparency = 0.35
	popupTint.BorderSizePixel = 0
	popupTint.Visible = false
	popupTint.Parent = backdrop

	local shade = Instance.new("Frame")
	shade.Size = UDim2.fromScale(1, 1)
	shade.BackgroundTransparency = 1
	shade.BorderSizePixel = 0
	shade.Active = true
	shade.ZIndex = 2
	shade.Visible = false
	shade.Parent = gui
	local popup, popupSize = surface(shade, 330, 222, ink)

	local function entry(parent, text, action, title)
		local item = Instance.new(action and "TextButton" or "TextLabel")
		item.Size = UDim2.new(1, -8, 0, title and 46 or 36)
		item.Font = title and Enum.Font.GothamBold or Enum.Font.GothamMedium
		item.TextSize = title and 23 or 15
		item.TextWrapped = true
		item.Text = text
		item.TextColor3 = action and ink or cream
		item.BackgroundColor3 = cream
		item.BackgroundTransparency = action and 0 or 1
		item.BorderSizePixel = 0
		item.LayoutOrder = #parent:GetChildren()
		if action then
			item.Activated:Connect(action)
			round(item, 8)
		end
		item.Parent = parent
	end

	local party
	local popupView
	local function closePopup()
		popupView = nil
		shade.Visible = false
		popupTint.Visible = false
		clearContent(popup)
	end

	local function renderPopup(view)
		if not party or not party.leader or #party.seats >= 4 then
			closePopup()
			return
		end
		popupView = view
		clearContent(popup)
		shade.Visible = true
		popupTint.Visible = true
		if view == "Slots" then
			popupSize.MaxSize = Vector2.new(330, 222)
			entry(popup, "Preencher vaga", nil, true)
			local choices = row(popup)
			card(choices, "Convidar jogador", "Player", teal, 2, function()
				renderPopup("Players")
				send("Refresh")
			end)
			card(choices, "Adicionar bot", "Bot", ink, 2, function()
				closePopup()
				send("AddBot")
			end)
			entry(popup, "Voltar", closePopup)
		else
			popupSize.MaxSize = Vector2.new(330, math.clamp(104 + #party.candidates * 44, 158, 380))
			entry(popup, "Convidar jogador", nil, true)
			if #party.candidates == 0 then
				entry(popup, "Nenhum jogador disponível neste servidor.")
			end
			for _, candidate in ipairs(party.candidates) do
				entry(popup, candidate.name, function()
					closePopup()
					send("Invite", candidate.id)
				end)
			end
			entry(popup, "Voltar", function() renderPopup("Slots") end)
		end
	end

	local function render(view, data)
		clearContent(content)
		local height = 150
		local hasBot = false
		if view == "Choose" then height = 222 end
		if view == "Party" then
			height = 264
			if data.leader then
				for _, seat in ipairs(data.seats) do
					if seat.bot then
						hasBot = true
						height += 44
						break
					end
				end
				if data.ready then height += 44 end
			end
		end
		size.MaxSize = Vector2.new(view == "Party" and 468 or 318, height)
		entry(content, "Board Empire", nil, true)
		if view == "Choose" then
			local choices = row(content)
			card(choices, "Jogar em party", "Party", teal, 2, function() send("Party") end)
			card(choices, "Jogar com aleatório", "Random", ink, 2, function() send("Random") end)
		elseif view == "Queue" then
			entry(content, "Procurando outro jogador neste servidor…")
		elseif view == "Invite" then
			entry(content, data .. " convidou você para a party.")
			entry(content, "Aceitar convite", function() send("Accept") end)
		elseif view == "Party" then
			party = data
			entry(content, "Party • vitórias fora do ranking")
			local seats = row(content)
			for index = 1, 4 do
				local seat = data.seats[index]
				if seat then
					local caption = seat.name .. (seat.ready and "" or "\nConvidado")
					card(seats, caption, seat.bot and "Bot" or "Player", seat.ready and teal or muted, 4)
				else
					card(seats, data.leader and "+ Vaga" or "Vaga livre", "Player", muted, 4,
						data.leader and function() renderPopup("Slots") end)
				end
			end
			if data.leader and hasBot then
				entry(content, "Remover um bot", function() send("RemoveBot") end)
			end
			if data.leader and data.ready then
				entry(content, "Iniciar partida", function() send("Start") end)
			end
			if popupView then renderPopup(popupView) end
		end
		entry(content, view == "Invite" and "Recusar" or "Fechar", function() send("Close") end)
	end

	local function update(view, data)
		if view == "Close" then
			gui.Enabled = false
			backgroundGui.Enabled = false
			party = nil
			closePopup()
		elseif view == "Notice" then
			if gui.Enabled then entry(shade.Visible and popup or content, data) end
		else
			if view ~= "Party" then
				party = nil
				closePopup()
			end
			render(view, data)
			gui.Enabled = true
			backgroundGui.Enabled = true
		end
	end

	return update, function()
		gui:Destroy()
		backgroundGui:Destroy()
	end
end

return MatchMenu
