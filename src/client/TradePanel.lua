local ResourceDrag = require(script.Parent:WaitForChild("ResourceDrag"))
local storage = game:GetService("ReplicatedStorage")
local Board = require(storage:WaitForChild("Shared"))
local Rules = require(storage:WaitForChild("TradeRules"))
local Icons = require(script.Parent:WaitForChild("ResourceIcons"))
local TradePanel = {}

local ink = Color3.fromHex("294357")
local slotFill = Color3.fromHex("3d5b69")
local cream = Color3.fromHex("f5ebd7")
local gold = Color3.fromHex("ffcd41")
local muted = Color3.fromHex("cbc0ac")
local red = Color3.fromHex("a42d39")

local function clearSlots(draft)
	draft.give = table.create(#Board.goods, 0)
	draft.receive = table.create(#Board.goods, 0)
end

local function reset(draft, destination, port)
	draft.destination = destination
	draft.port = port
	clearSlots(draft)
	draft.sent = false
end

function TradePanel.new(port, seat)
	local draft = {partner = seat == 1 and 2 or 1}
	reset(draft, port and "Harbor" or nil, port)
	return draft
end

local function ownsPorts(state)
	local ports = {}
	for id, edge in ipairs(Board.edges) do
		if edge.port ~= nil and Rules.ownsHarbor(state, state.seat, id) then table.insert(ports, id) end
	end
	return ports
end

function TradePanel.renderDestinations(parent, state, draft, ui, refresh, exit)
	local function selectDestination(destination, port)
		reset(draft, destination, port)
		refresh()
	end

	local entries = {
		{"Banco", "Bank", function() selectDestination("Bank") end},
		{"Jogador", "Player", function() selectDestination("Player") end},
	}
	local port = ownsPorts(state)[1]
	if port then
		table.insert(entries, {"Barco", "Harbor", function() selectDestination("Harbor", port) end})
	end
	table.insert(entries, {"Sair", "End", exit})

	for index, entry in ipairs(entries) do
		local card = ui.label(parent, "", UDim2.new(0.25, -8, 1, 0), 18, entry[3])
		card.LayoutOrder = index
		ui.outline(card, ink, 2)

		local icon = ui.icon(card, entry[2])
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.Position = UDim2.new(0.5, 0, 0, 40)
		icon.Size = UDim2.fromScale(0.72, 0.54)
		local aspect = Instance.new("UIAspectRatioConstraint")
		aspect.Parent = icon

		local title = ui.label(card, entry[1], UDim2.new(1, -8, 0, 25), 18)
		title.Position = UDim2.new(0, 4, 1, -34)
	end
end

local function slot(parent, ui, resource, amount, interactive, dim)
	local square = Instance.new(interactive and "TextButton" or "Frame")
	square.Size = UDim2.new(0.2, -4, 0, 40)
	square.BackgroundColor3 = dim and muted or slotFill
	square.BorderSizePixel = 0
	if interactive then
		square.Text = ""
		square.AutoButtonColor = false
	end
	square.Parent = parent
	ui.round(square, 6)
	ui.outline(square, ink, 1)
	if resource then
		local icon = ui.image(square, Icons[resource])
		icon.Size = UDim2.fromScale(0.78, 0.78)
		icon.Position = UDim2.fromScale(0.11, 0.04)
	else
		ui.label(square, "+", UDim2.fromScale(1, 1), 19).TextColor3 = cream
	end
	if amount ~= nil then
		local count = ui.label(square, tostring(amount), UDim2.new(1, -4, 0, 15), 14)
		count.Position = UDim2.new(0, 2, 1, -16)
		count.TextXAlignment = Enum.TextXAlignment.Right
		count.TextColor3 = Color3.new(1, 1, 1)
		count.TextStrokeColor3 = ink
		count.TextStrokeTransparency = 0
		count.ZIndex = 2
	end
	return square
end

function TradePanel.total(amounts)
	local total = 0
	for _, amount in ipairs(amounts) do total += amount end
	return total
end

function TradePanel.renderBundles(view, scroller, y, ui, values, hand, refresh, canAdd)
	local editing = canAdd ~= nil
	local height = editing and 155 or 91
	local panels = ui.row(view, UDim2.new(1, 0, 0, height), UDim2.fromOffset(0, y), 12)
	local attachDrag = editing and ResourceDrag.bind(view, scroller.Parent, scroller)
	local targets = {}

	for _, side in ipairs({"give", "receive"}) do
		local give = side == "give"
		local amounts = values[side]
		local panel = Instance.new("Frame")
		panel.Size = UDim2.new(0.5, -6, 1, 0)
		panel.BackgroundColor3 = cream
		panel.BorderSizePixel = 0
		panel.Parent = panels
		ui.round(panel, 15)
		ui.outline(panel, ink, 2)
		ui.label(panel, give and "Você oferece" or "Você recebe", UDim2.new(1, 0, 0, 26), 16)
		local slots = ui.row(panel, UDim2.new(1, -10, 0, 42), UDim2.fromOffset(5, 27), 4)
		targets[side] = slots
		local count = TradePanel.total(amounts)
		if not editing and count == 0 then
			ui.label(slots, "Sem itens", UDim2.fromScale(1, 1), 14)
		end
		for resource, amount in ipairs(amounts) do
			if not editing and amount == 0 then continue end
			local square = slot(slots, ui, amount > 0 and resource or nil, amount > 0 and amount or nil, editing and amount > 0)
			square.LayoutOrder = resource
			if editing and amount > 0 then
				local minus = ui.label(square, "−", UDim2.fromOffset(14, 13), 12)
				minus.TextColor3 = cream
				minus.ZIndex = 2
				attachDrag(square, Icons[resource], function(point)
					if not ResourceDrag.contains(targets.give, point) and not ResourceDrag.contains(targets.receive, point) then
						amounts[resource] = 0
						refresh()
					end
				end, function()
					amounts[resource] -= 1
					refresh()
				end)
			end
		end
		if not editing then continue end

		local caption = ui.label(panel, give and "Seu inventário" or "Recursos para pedir", UDim2.new(1, 0, 0, 21), 13)
		caption.Position = UDim2.fromOffset(0, 76)
		local choices = ui.row(panel, UDim2.new(1, -10, 0, 42), UDim2.fromOffset(5, 101), 4)
		for resource in ipairs(Board.goods) do
			local canPlace = canAdd(side, resource)
			local choice = slot(choices, ui, resource, give and hand[resource] or nil, canPlace, not canPlace)
			choice.LayoutOrder = resource
			if canPlace then
				local function add()
					amounts[resource] += 1
					refresh()
				end
				attachDrag(choice, Icons[resource], function(point)
					if ResourceDrag.contains(slots, point) and ResourceDrag.contains(scroller, point) then add() end
				end, add)
			end
		end
	end
end

function TradePanel.render(parent, state, draft, ui, refresh, submit, close, pending)
	local feedback = draft.sent and state.tradeFeedback
	local waiting = pending or (feedback and feedback.status == "Waiting")
	if not pending and feedback and feedback.status == "Accepted" then clearSlots(draft) end

	local view = Instance.new("Frame")
	view.Size = UDim2.new(1, -8, 0, waiting and 42 or 322)
	view.BackgroundTransparency = 1
	view.Parent = parent

	local function line(y, height, gap)
		return ui.row(view, UDim2.new(1, 0, 0, height), UDim2.fromOffset(0, y), gap or 6)
	end

	local function button(container, text, size, callback, selected)
		local control = ui.label(container, text, size, 14, callback)
		control.BackgroundTransparency = 0
		control.BackgroundColor3 = selected and gold or callback and cream or muted
		if not callback then ui.round(control, 10) end
		return control
	end

	local function selectDestination(destination, port)
		reset(draft, destination, port)
		parent.CanvasPosition = Vector2.zero
		refresh()
	end

	local withPlayer = draft.destination == "Player"
	local cargo = draft.port and Board.edges[draft.port].port
	local fixed = cargo and cargo > 0 and cargo or nil
	local rate = not withPlayer and Rules.rate(state, 1, draft.destination, draft.port, fixed)
	local title = withPlayer and "Negociar com jogador" or draft.port and "Barco" or "Banco"
	if rate then title ..= (" • %d por 1"):format(rate) end
	if waiting then
		title = withPlayer and ("Aguardando %s…"):format(state.names[draft.partner]) or "Confirmando troca…"
	elseif feedback then
		title = ({Accepted = "Troca concluída", Declined = "Proposta recusada", Unavailable = "Troca indisponível"})[feedback.status] or title
	end
	button(line(0, 36), title, UDim2.fromScale(1, 1)).BackgroundColor3 = cream
	if waiting then return end

	local destinations = line(45, 31)
	local panesY = 45
	local ports = draft.port and ownsPorts(state) or {}
	if withPlayer then
		panesY = 84
		for id, name in ipairs(state.names) do
			if id == state.seat then continue end
			button(destinations, name, UDim2.new(1 / (#state.names - 1), -4, 1, 0), function()
				draft.partner = id
				draft.sent = false
				refresh()
			end, draft.partner == id)
		end
	elseif #ports > 1 then
		panesY = 84
		local choices = Instance.new("ScrollingFrame")
		choices.Size = UDim2.fromScale(1, 1)
		choices.BackgroundTransparency = 1
		choices.BorderSizePixel = 0
		choices.CanvasSize = UDim2.fromOffset(0, 0)
		choices.AutomaticCanvasSize = Enum.AutomaticSize.X
		choices.ScrollingDirection = Enum.ScrollingDirection.X
		choices.ScrollBarThickness = 3
		choices.Parent = destinations
		local flow = Instance.new("UIListLayout")
		flow.FillDirection = Enum.FillDirection.Horizontal
		flow.Padding = UDim.new(0, 4)
		flow.SortOrder = Enum.SortOrder.LayoutOrder
		flow.Parent = choices
		for index, port in ipairs(ports) do
			local good = Board.goods[Board.edges[port].port] or "Genérico"
			local choice = button(choices, good, UDim2.fromOffset(86, 26), function()
				selectDestination("Harbor", port)
			end, draft.port == port)
			choice.LayoutOrder = index
		end
	end

	local hand = state.me.hand
	local function edited()
		draft.sent = false
		refresh()
	end
	local function canAdd(side, resource)
		if side == "give" then
			return draft.give[resource] < hand[resource] and (not fixed or resource == fixed)
		end
		return draft.receive[resource] < 2^53 - 1
	end
	TradePanel.renderBundles(view, parent, panesY, ui, draft, hand, edited, canAdd)

	local offered = TradePanel.total(draft.give)
	local wanted = TradePanel.total(draft.receive)
	local hasItems = offered > 0 or wanted > 0
	local request = {destination = draft.destination, port = draft.port, partner = draft.partner, give = draft.give, receive = draft.receive}
	local errorText
	if not Rules.fits(hand, draft.give) then
		errorText = "Recursos insuficientes para esta oferta"
	elseif not withPlayer and hasItems then
		local credit = Rules.maritimeCredit(state, state.seat, draft.destination, draft.port, draft.give)
		if credit == nil then
			errorText = draft.destination == "Bank" and ("Use %d recursos por item. Pode misturar."):format(rate)
				or ("Ofereça grupos de %d do mesmo recurso"):format(rate)
		elseif credit ~= wanted or wanted == 0 then
			errorText = credit > 0 and ("Sua oferta compra %d"):format(credit) or ("Ofereça %d por recurso pedido"):format(rate)
		elseif draft.destination == "Harbor" then
			for resource, amount in ipairs(draft.give) do
				if amount > 0 and draft.receive[resource] > 0 then
					errorText = "Escolha recursos diferentes para pagar e receber"
					break
				end
			end
		end
	end

	local footerY = panesY + 165
	local footer = line(footerY, 35)
	button(footer, "Fechar", UDim2.new(0.32, -3, 1, 0), close)
	local ready = hasItems and not errorText
	button(footer, withPlayer and "Enviar proposta" or "Trocar", UDim2.new(0.68, -3, 1, 0), ready and function()
		draft.sent = true
		submit(request)
		refresh()
	end or nil, ready)
	view.Size = UDim2.new(1, -8, 0, footerY + (errorText and 65 or 39))
	if errorText then
		local message = button(line(footerY + 41, 22), errorText, UDim2.fromScale(1, 1))
		message.TextColor3 = red
		message.BackgroundColor3 = cream
	end
end

return TradePanel
