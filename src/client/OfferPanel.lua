local storage = game:GetService("ReplicatedStorage")
local Board = require(storage:WaitForChild("Shared"))
local Icons = require(script.Parent:WaitForChild("ResourceIcons"))
local OfferPanel = {}

local ink = Color3.fromHex("294357")
local slotFill = Color3.fromHex("3d5b69")
local cream = Color3.fromHex("f5ebd7")
local gold = Color3.fromHex("ffcd41")
local green = Color3.fromHex("a4eb9e")
local pale = Color3.fromHex("fff7e5")

function OfferPanel.new(action)
	return {receive = action.a, wanted = action.offered, give = action.b, offered = action.wanted}
end

function OfferPanel.render(parent, incoming, hand, draft, ui, refresh, submit, pending)
	local waiting = pending or incoming.status == "Waiting"
	local accepted = incoming.status == "Accepted"
	local editing = draft.side ~= nil
	local values = editing and draft or OfferPanel.new(incoming.action)

	local layout = Instance.new("Frame")
	layout.Size = UDim2.new(1, -8, 0, editing and 280 or 167)
	layout.BackgroundTransparency = 1
	layout.Parent = parent

	local function bar(y, height, gap)
		return ui.row(layout, UDim2.new(1, 0, 0, height), UDim2.fromOffset(0, y), gap)
	end

	local function slot(container, resource, amount, size, onClick, selected)
		local square = ui.label(container, "", UDim2.fromOffset(size, size), 15, onClick)
		square.BackgroundTransparency = 0
		square.BackgroundColor3 = slotFill
		ui.outline(square, selected and gold or ink, selected and 2 or 1.5)
		local icon = ui.image(square, Icons[resource])
		icon.Size = UDim2.fromScale(0.77, 0.77)
		icon.Position = UDim2.fromScale(0.115, 0.07)
		if amount ~= nil then
			local count = ui.label(square, tostring(amount), UDim2.new(1, -8, 0, 18), 16)
			count.AnchorPoint = Vector2.new(0, 1)
			count.Position = UDim2.new(0, 4, 1, -2)
			count.TextXAlignment = Enum.TextXAlignment.Right
			count.TextColor3 = Color3.new(1, 1, 1)
			count.TextStrokeColor3 = ink
			count.TextStrokeTransparency = 0
			count.ZIndex = 2
		end
		if not onClick then ui.round(square, 5) end
		return square
	end

	local resources = bar(0, 108, 8)
	local function showGoods(caption, side, resource, amount)
		local panel = Instance.new("Frame")
		panel.Size = UDim2.new(0.5, -4, 1, 0)
		panel.BackgroundTransparency = 1
		panel.Parent = resources
		ui.label(panel, caption, UDim2.new(1, 0, 0, 23), 14)
		local square = slot(panel, resource, amount, 61, not waiting and not accepted and function()
			draft.side = side
			refresh()
		end or nil, draft.side == side)
		square.AnchorPoint = Vector2.new(0.5, 0)
		square.Position = UDim2.new(0.5, 0, 0, 24)
		local name = ui.label(panel, Board.goods[resource], UDim2.new(1, 0, 0, 20), 13)
		name.Position = UDim2.fromOffset(0, 87)
	end

	showGoods("Você recebe", "receive", values.receive, values.wanted)
	showGoods("Você entrega", "give", values.give, values.offered)

	local function buttons(y, entries)
		local row = bar(y, 38, 6)
		for _, entry in ipairs(entries) do
			local button = ui.label(row, entry[1], UDim2.new(1/#entries, -4, 1, 0), 14, entry[3])
			button.BackgroundColor3 = entry[2]
			button.BackgroundTransparency = 0
			if not entry[3] then ui.round(button, 8) end
		end
	end
	local function send(response)
		submit(response)
		refresh()
	end

	if waiting or accepted then
		local text = accepted and "Contraproposta aceita"
			or editing and ("Aguardando %s…"):format(Board.names[incoming.from]) or "Confirmando resposta…"
		ui.label(layout, text, UDim2.new(1, 0, 0, 35), 16).Position = UDim2.fromOffset(0, 117)
		return
	end

	if not editing then
		buttons(120, {
			{"Recusar", cream, function() send({kind = "AnswerOffer", accept = false}) end},
			{"Contraproposta", gold, function()
				draft.side = "give"
				refresh()
			end},
			{"Aceitar", green, function() send({kind = "AnswerOffer", accept = true}) end},
		})
		return
	end

	local side = draft.side
	local giving = side == "give"
	local other = giving and draft.receive or draft.give
	local quantityKey = giving and "offered" or "wanted"
	local pickerTitle = giving and "Seu inventário" or "O que você quer receber"
	ui.label(layout, pickerTitle, UDim2.new(1, 0, 0, 23), 14).Position = UDim2.fromOffset(0, 110)
	local picker = bar(136, 45, 6)
	for resource in ipairs(Board.goods) do
		local available = giving and hand[resource] or nil
		local selectable = resource ~= other and (not giving or available > 0)
		slot(picker, resource, available, 42, selectable and function()
			draft[side] = resource
			if giving then draft.offered = math.min(draft.offered, hand[resource]) end
			refresh()
		end or nil, values[side] == resource)
	end

	local maximum = giving and hand[draft.give] or 19
	buttons(188, {
		{"−", cream, draft[quantityKey] > 1 and function()
			draft[quantityKey] -= 1
			refresh()
		end or nil},
		{("Quantidade %d"):format(draft[quantityKey]), pale},
		{"+", cream, draft[quantityKey] < maximum and function()
			draft[quantityKey] += 1
			refresh()
		end or nil},
	})

	local original = incoming.action
	local changed = draft.give ~= original.b or draft.receive ~= original.a
		or draft.wanted ~= original.offered or draft.offered ~= original.wanted
	local canSend = changed and draft.give ~= draft.receive and hand[draft.give] >= draft.offered
	buttons(234, {
		{"Voltar à oferta", cream, function()
			draft.side = nil
			refresh()
		end},
		{"Enviar contraproposta", canSend and gold or cream, canSend and function()
			send({
				kind = "CounterOffer",
				give = draft.give,
				receive = draft.receive,
				offered = draft.offered,
				wanted = draft.wanted,
			})
		end or nil},
	})
end

return OfferPanel
