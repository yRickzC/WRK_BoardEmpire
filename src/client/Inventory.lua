local ResourceIcons = require(script.Parent:WaitForChild("ResourceIcons"))

local Inventory = {}
local ink = Color3.fromHex("294357")

function Inventory.create(playerGui)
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

	local counts = {}
	for resource, asset in ipairs(ResourceIcons) do
		local slot = Instance.new("Frame")
		slot.Name = "Resource" .. resource
		slot.AnchorPoint = Vector2.new(0.5, 0.5)
		slot.Position = UDim2.fromScale((resource - 0.5) / 5, 0.5)
		slot.Size = UDim2.fromScale(0.19, 0.76)
		slot.BackgroundColor3 = Color3.fromHex("f6e9cf")
		slot.BorderSizePixel = 0
		slot.Parent = card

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
	end

	gui.Parent = playerGui
	return gui, function(hand)
		for resource, label in ipairs(counts) do
			label.Text = tostring(hand[resource] or 0)
		end
		gui.Enabled = true
	end
end

return Inventory
