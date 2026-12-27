local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")

local ResultEffects = {}
local colors = {
	Color3.fromHex("ffce42"),
	Color3.fromHex("36e6d2"),
	Color3.fromHex("ff6281"),
	Color3.fromHex("ad7aff"),
	Color3.fromHex("a1ec54"),
}

function ResultEffects.start(layer, won)
	if not won then
		local grayscale = Instance.new("ColorCorrectionEffect")
		grayscale.Name = "BoardDefeat"
		grayscale.Saturation = -1
		grayscale.Parent = Lighting
		return function() grayscale:Destroy() end
	end

	local effects = Instance.new("Frame")
	effects.Name = "Celebracao"
	effects.Size = UDim2.fromScale(1, 1)
	effects.BackgroundTransparency = 1
	effects.ClipsDescendants = true
	effects.Parent = layer

	local random = Random.new()
	local confetti = {}
	for i = 1, 60 do
		local piece = Instance.new("Frame")
		piece.AnchorPoint = Vector2.new(0.5, 0.5)
		piece.Position = UDim2.fromScale(0, -0.1)
		piece.Size = UDim2.fromOffset(random:NextInteger(5, 10), random:NextInteger(8, 15))
		piece.BackgroundColor3 = colors[(i - 1) % #colors + 1]
		piece.BorderSizePixel = 0
		piece.Parent = effects
		confetti[i] = {
			view = piece,
			x = random:NextNumber(),
			drift = random:NextNumber(-0.22, 0.22),
			delay = random:NextNumber(0, 1.1),
			duration = random:NextNumber(2.2, 4.1),
			spin = random:NextNumber(-480, 480),
		}
	end

	local sparkles = {}
	for _, corner in {Vector2.new(0, 0), Vector2.new(1, 0), Vector2.new(0, 1), Vector2.new(1, 1)} do
		for i = 1, 5 do
			local x = random:NextNumber(0.027, 0.157)
			local y = random:NextNumber(0.055, 0.195)
			local sparkle = Instance.new("TextLabel")
			sparkle.AnchorPoint = Vector2.new(0.5, 0.5)
			sparkle.Position = UDim2.fromScale(corner.X == 0 and x or 1 - x, corner.Y == 0 and y or 1 - y)
			sparkle.Size = UDim2.fromOffset(42, 42)
			sparkle.BackgroundTransparency = 1
			sparkle.Text = utf8.char(0x2726)
			sparkle.Font = Enum.Font.GothamBold
			sparkle.TextColor3 = i % 2 == 0 and colors[1] or Color3.fromHex("fff7da")
			sparkle.TextSize = 22
			sparkle.Parent = effects
			table.insert(sparkles, {view = sparkle, phase = random:NextNumber(0, 2 * math.pi)})
		end
	end

	local elapsed = 0
	local connection = RunService.RenderStepped:Connect(function(dt)
		elapsed += dt
		for i = #confetti, 1, -1 do
			local piece = confetti[i]
			local t = (elapsed - piece.delay) / piece.duration
			if t >= 1 then
				piece.view:Destroy()
				table.remove(confetti, i)
			elseif t >= 0 then
				local sway = math.sin(t * 12 + i) * 0.018
				piece.view.Position = UDim2.fromScale(piece.x + t * piece.drift + sway, -0.08 + 1.16 * t)
				piece.view.Rotation = t * piece.spin
			end
		end
		for _, sparkle in ipairs(sparkles) do
			local pulse = 0.5 + 0.5 * math.sin(elapsed * 3.1 + sparkle.phase)
			sparkle.view.TextTransparency = 0.89 - 0.79 * pulse
			sparkle.view.TextSize = 14 + 20 * pulse
		end
	end)

	return function()
		connection:Disconnect()
		effects:Destroy()
	end
end

return ResultEffects
