local storage = game:GetService("ReplicatedStorage")
local Board = require(storage:WaitForChild("Shared"))
local Rules = require(storage:WaitForChild("TradeRules"))
local TradePanel = require(script.Parent:WaitForChild("TradePanel"))
local OfferPanel = {}

local cream = Color3.fromHex("f5ebd7")
local gold = Color3.fromHex("ffcd41")
local green = Color3.fromHex("a4eb9e")
local muted = Color3.fromHex("cbc0ac")

function OfferPanel.new(action)
	return {give = table.clone(action.receive), receive = table.clone(action.give)}
end

function OfferPanel.render(parent, incoming, hand, draft, ui, refresh, submit, pending)
	local waiting = pending or incoming.status == "Waiting"
	local accepted = incoming.status == "Accepted"
	local original = OfferPanel.new(incoming.action)
	local values = draft.editing and draft or original
	local editing = draft.editing and not waiting and not accepted
	local footerY = editing and 209 or 145

	local view = Instance.new("Frame")
	view.Size = UDim2.new(1, -8, 0, footerY + 42)
	view.BackgroundTransparency = 1
	view.Parent = parent

	local header = ui.label(view, "", UDim2.new(1, 0, 0, 36), 17)
	header.BackgroundTransparency = 0
	header.BackgroundColor3 = cream
	ui.round(header, 10)
	header.Text = accepted and "Contraproposta aceita"
		or waiting and ("Aguardando %s…"):format(Board.names[incoming.from])
		or incoming.status == "Declined" and "Contraproposta recusada"
		or Board.names[incoming.from] .. " quer negociar"

	local function canAdd(side, resource)
		if side == "give" then return draft.give[resource] < hand[resource] end
		return draft.receive[resource] < 2^53 - 1
	end
	TradePanel.renderBundles(view, parent, 44, ui, values, hand, refresh, editing and canAdd or nil)
	if waiting or accepted then return end

	local function send(response)
		submit(response)
		refresh()
	end
	local entries
	if not editing then
		entries = {
			{"Recusar", cream, function() send({kind = "AnswerOffer", accept = false}) end},
			{"Contraproposta", gold, function()
				draft.editing = true
				refresh()
			end},
			{"Aceitar", green, Rules.fits(hand, original.give) and function()
				send({kind = "AnswerOffer", accept = true})
			end or nil},
		}
	else
		local changed = false
		for resource in ipairs(Board.goods) do
			if draft.give[resource] ~= original.give[resource] or draft.receive[resource] ~= original.receive[resource] then
				changed = true
				break
			end
		end
		local hasItems = TradePanel.total(draft.give) > 0 or TradePanel.total(draft.receive) > 0
		local canSend = changed and hasItems and Rules.fits(hand, draft.give)
		entries = {
			{"Voltar à oferta", cream, function()
				draft.editing = false
				refresh()
			end},
			{"Enviar contraproposta", gold, canSend and function()
				send({kind = "CounterOffer", give = draft.give, receive = draft.receive})
			end or nil},
		}
	end

	local controls = ui.row(view, UDim2.new(1, 0, 0, 36), UDim2.fromOffset(0, footerY), 8)
	for index, entry in ipairs(entries) do
		local control = ui.label(controls, entry[1], UDim2.new(1 / #entries, -6, 1, 0), 14, entry[3])
		control.LayoutOrder = index
		control.BackgroundTransparency = 0
		control.BackgroundColor3 = entry[3] and entry[2] or muted
		if not entry[3] then ui.round(control, 10) end
	end
end

return OfferPanel
