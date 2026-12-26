local storage = game:GetService("ReplicatedStorage")
local Board = require(storage:WaitForChild("Shared"))
local Rules = require(storage:WaitForChild("TradeRules"))
local TradePanel = {}

function TradePanel.new(port)
	local cargo = port and Board.edges[port].port or 0
	return {
		destination = port and "Harbor" or "Bank",
		port = port,
		partner = 2,
		give = cargo > 0 and cargo or 1,
		receive = cargo == 2 and 1 or 2,
		offered = 1,
		wanted = 1,
	}
end

function TradePanel.render(parent, state, draft, label, makeIcon, refresh, submit, pending)
	local feedback = draft.sent and state.tradeFeedback
	local waiting = pending or (feedback and feedback.status == "Waiting")
	local cream = Color3.fromHex("f5ebd7")
	local gold = Color3.fromHex("ffcd41")
	local function row()
		local frame = Instance.new("Frame")
		frame.Size = UDim2.new(1, -9, 0, 32)
		frame.BackgroundTransparency = 1
		frame.LayoutOrder = #parent:GetChildren()
		frame.Parent = parent
		return frame
	end
	local function option(frame, text, index, count, action, selected)
		local button = label(frame, text, UDim2.new(1/count, -4, 1, 0), 13, not waiting and action or nil)
		button.Position = UDim2.new((index-1)/count, 2, 0, 0)
		if action then
			button.BackgroundColor3 = selected and gold or cream
			button.BackgroundTransparency = 0
		end
		return button
	end
	local function change(key, value)
		draft[key] = value
		draft.sent = false
		refresh()
	end
	local function destination(frame, kind, caption, index, count, action, selected)
		local button = option(frame, "", index, count, action, selected)
		local icon = makeIcon(button, kind)
		icon.AnchorPoint = Vector2.new(0, 0.5)
		icon.Position = UDim2.new(0, 5, 0.5, 0)
		icon.Size = UDim2.fromOffset(23, 23)
		local title = label(button, caption, UDim2.new(1, -32, 1, 0), 13)
		title.Position = UDim2.fromOffset(30, 0)
	end

	if waiting then
		local partner = Board.names[draft.partner]
		local text = draft.destination == "Player" and ("Aguardando resposta de %s…"):format(partner) or "Confirmando troca…"
		option(row(), text, 1, 1)
		return
	end

	local ports = {}
	for id, edge in ipairs(Board.edges) do
		if edge.port ~= nil and Rules.ownsHarbor(state, 1, id) then table.insert(ports, id) end
	end

	local destinations = row()
	local destinationCount = #ports > 0 and 3 or 2
	option(destinations, "Jogador", 1, destinationCount, function() change("destination", "Player") end, draft.destination == "Player")
	destination(destinations, "Bank", "Banco", 2, destinationCount, function() change("destination", "Bank") end, draft.destination == "Bank")
	if #ports > 0 then
		destination(destinations, "Harbor", "Embarcação", 3, destinationCount, function()
			local port = draft.port or ports[1]
			local initial = TradePanel.new(port)
			draft.port, draft.give, draft.receive = port, initial.give, initial.receive
			change("destination", "Harbor")
		end, draft.destination == "Harbor")
	end

	if draft.destination == "Player" then
		local partners = row()
		for id = 2, #Board.names do
			option(partners, Board.names[id], id-1, #Board.names-1, function()
				change("partner", id)
			end, draft.partner == id)
		end
	elseif draft.destination == "Harbor" then
		local vessels = row()
		for index, id in ipairs(ports) do
			local cargo = Board.edges[id].port
			option(vessels, Board.goods[cargo] or "Genérico", index, #ports, function()
				local initial = TradePanel.new(id)
				draft.give, draft.receive = initial.give, initial.receive
				change("port", id)
			end, draft.port == id)
		end
	end

	local function resourceChoices(title, key, fixed)
		option(row(), title, 1, 1)
		local materials = row()
		for id, name in ipairs(Board.goods) do
			local selectable = not fixed or (key == "give" and fixed == id) or (key == "receive" and fixed ~= id)
			option(materials, name, id, #Board.goods, selectable and function()
				local other = key == "give" and "receive" or "give"
				if draft[other] == id then
					draft[other] = draft[key]
				end
				change(key, id)
			end or nil, draft[key] == id)
		end
	end

	local cargo = draft.destination == "Harbor" and Board.edges[draft.port].port
	local fixed = cargo and cargo > 0 and cargo or nil
	if fixed then draft.give = fixed end
	resourceChoices("Você entrega", "give", fixed)
	resourceChoices("Você recebe", "receive", fixed)

	local function stepper(caption, key, maximum)
		local controls = row()
		option(controls, "−", 1, 3, draft[key] > 1 and function()
			change(key, draft[key]-1)
		end or nil)
		option(controls, caption, 2, 3)
		option(controls, "+", 3, 3, draft[key] < maximum and function()
			change(key, draft[key]+1)
		end or nil)
	end

	local hand = state.me.hand
	local withPlayer = draft.destination == "Player"
	local rate = Rules.rate(state, 1, draft.destination, draft.port, draft.give)
	local maximum = withPlayer and 19 or (rate and math.min(math.floor(hand[draft.give]/rate), state.bank[draft.receive]) or 0)
	draft.offered = math.clamp(draft.offered, 1, math.max(1, hand[draft.give]))
	draft.wanted = math.clamp(draft.wanted, 1, math.max(1, maximum))
	if withPlayer then stepper(("Entrega %d"):format(draft.offered), "offered", hand[draft.give]) end
	if withPlayer then
		stepper(("Recebe %d"):format(draft.wanted), "wanted", maximum)
	else
		stepper(("%d → %d"):format((rate or 0)*draft.wanted, draft.wanted), "wanted", maximum)
	end

	local valid = draft.give ~= draft.receive
		and ((withPlayer and hand[draft.give] >= draft.offered) or (not withPlayer and maximum >= 1))
	local footer = row()
	option(footer, withPlayer and "Enviar proposta" or "Trocar", 1, 1, valid and function()
		draft.sent = true
		submit(draft)
		refresh()
	end or nil, valid)

	if not valid then
		option(row(), "Recursos insuficientes ou troca indisponível", 1, 1)
	end
end

return TradePanel
