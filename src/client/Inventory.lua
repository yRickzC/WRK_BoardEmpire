local ResourceIcons = require(script.Parent:WaitForChild("ResourceIcons"))
local ResourceDrag = require(script.Parent:WaitForChild("ResourceDrag"))

local Inventory = {}
local ink = Color3.fromHex("294357")

function Inventory.create(playerGui, discardResource)
	local gui = Instance.new("ScreenGui")
	gui.Name = "BoardInventory"
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	gui.Enabled = false

	local card = Instance.new("Frame")
	card.Name = "Inventory"
	card.AnchorPoint = Vector2.new(1, 1)
	card.Position = UDim2.new(1, -16, 1, -16)
	card.Size = UDim2.new(1, -32, 0, 58)
	card.BackgroundColor3 = Color3.fromHex("fff7e5")
	card.BorderSizePixel = 0
	card.Parent = gui

	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(355, 58)
	limit.Parent = card

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 16)
	corner.Parent = card

	local outline = Instance.new("UIStroke")
	outline.Color = ink
	outline.Thickness = 2
	outline.Parent = card

	local slots, counts, gains = {}, {}, {}
	local attachDrag, cancelDrag = ResourceDrag.bind(card, gui)
	for resource, asset in ipairs(ResourceIcons) do
		local slot = Instance.new("TextButton")
		slot.Name = "Resource" .. resource
		slot.AnchorPoint = Vector2.new(0.5, 0.5)
		slot.Position = UDim2.fromScale((resource - 0.5) / 5, 0.5)
		slot.Size = UDim2.fromScale(0.19, 0.76)
		slot.BackgroundColor3 = Color3.fromHex("f6e9cf")
		slot.BorderSizePixel = 0
		slot.Text = ""
		slot.AutoButtonColor = false
		slot.Active = false
		slot.Selectable = false
		slot.Parent = card
		slots[resource] = slot
		attachDrag(slot, asset, function(point)
			if slot.Active and not ResourceDrag.contains(card, point) then discardResource(resource) end
		end)
		slot.Activated:Connect(function(input)
			if slot.Active and input and (input.UserInputType == Enum.UserInputType.Keyboard
				or input.KeyCode == Enum.KeyCode.ButtonA) then
				discardResource(resource)
			end
		end)

		local slotCorner = Instance.new("UICorner")
		slotCorner.CornerRadius = UDim.new(0, 10)
		slotCorner.Parent = slot

		local icon = Instance.new("ImageLabel")
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.Position = UDim2.fromScale(0.30, 0.5)
		icon.Size = UDim2.fromScale(0.57, 0.95)
		icon.BackgroundTransparency = 1
		icon.Image = asset
		icon.ScaleType = Enum.ScaleType.Fit
		icon.Parent = slot

		local count = Instance.new("TextLabel")
		count.Position = UDim2.fromScale(0.58, 0)
		count.Size = UDim2.fromScale(0.39, 1)
		count.BackgroundTransparency = 1
		count.TextColor3 = ink
		count.Font = Enum.Font.GothamBlack
		count.Text = "0"
		count.TextScaled = true
		count.Parent = slot

		local textLimit = Instance.new("UITextSizeConstraint")
		textLimit.MaxTextSize = 23
		textLimit.Parent = count
		counts[resource] = count

		local gain = Instance.new("TextLabel")
		gain.AnchorPoint = Vector2.new(0.5, 1)
		gain.Position = UDim2.new(0.5, 0, 0, -6)
		gain.Size = UDim2.fromOffset(34, 22)
		gain.BackgroundColor3 = Color3.fromHex("a4eb9e")
		gain.TextColor3 = ink
		gain.Font = Enum.Font.GothamBlack
		gain.TextSize = 15
		gain.Visible = false
		gain.Parent = slot

		local gainCorner = Instance.new("UICorner")
		gainCorner.CornerRadius = UDim.new(0, 8)
		gainCorner.Parent = gain
		gains[resource] = gain
	end

	gui.Parent = playerGui
	local gainVersion = 0
	return gui, function(hand, beforePlacement, discarding)
		cancelDrag()
		for resource, label in ipairs(counts) do
			local amount = hand[resource] or 0
			label.Text = tostring(amount)
			local canDiscard = discarding and amount > 0 or false
			slots[resource].Active = canDiscard
			slots[resource].Selectable = canDiscard
		end
		outline.Color = discarding and Color3.fromHex("c84b48") or ink
		gui.DisplayOrder = discarding and 3 or 0
		gui.Enabled = true
		if beforePlacement then
			gainVersion += 1
			local version = gainVersion
			for resource, badge in ipairs(gains) do
				local amount = hand[resource] - beforePlacement[resource]
				badge.Visible = amount > 0
				if amount > 0 then badge.Text = ("+%d"):format(amount) end
			end
			task.delay(2.5, function()
				if version ~= gainVersion or gui.Parent == nil then return end
				for _, badge in ipairs(gains) do badge.Visible = false end
			end)
		end
	end
end

return Inventory
