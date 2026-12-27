local ResourceIcons = require(script.Parent:WaitForChild("ResourceIcons"))
local HarborBubble = {}

local cream = Color3.fromHex("fff7e5")
local outline = Color3.fromHex("294357")
local function block(parent, x, y, w, h, hex, angle, round)
	local frame = Instance.new("Frame")
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(x, y)
	frame.Size = UDim2.fromScale(w, h)
	frame.BackgroundColor3 = Color3.fromHex(hex)
	frame.BorderSizePixel = 0
	frame.Rotation = angle or 0
	frame.ZIndex = parent.ZIndex + 1
	if round then
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(round, 0)
		corner.Parent = frame
	end
	frame.Parent = parent
	return frame
end

-- Mantém o ícone visível enquanto a imagem carrega e desenha o caixote do porto genérico.
local icons = {
	[0] = {{.52,.56,.62,.60,"a66a3a",0,.12},{.52,.56,.14,.60,"edbb78",0},{.52,.48,.62,.12,"edbb78",0}},
	[1] = {{.42,.37,.66,.22,"8c502c",-22,.4},{.57,.59,.66,.23,"ad6838",-22,.4},{.79,.5,.22,.22,"ebbd7d",0,.5}},
	[2] = {{.53,.66,.76,.25,"ad4836",0,.12},{.48,.38,.49,.23,"e57450",0,.12},{.55,.64,.05,.25,"f29a6c",0}},
	[3] = {{.42,.53,.59,.57,"c6b69a",0,.5},{.57,.41,.49,.49,"ffffff",0,.5},{.64,.62,.36,.33,"f2dec0",0,.5}},
	[4] = {{.49,.56,.11,.73,"b97727",24,.2},{.40,.42,.22,.38,"e7a639",-25,.45},{.65,.26,.21,.35,"f7c95e",44,.45},{.60,.52,.22,.34,"f3c052",49,.45}},
	[5] = {{.38,.59,.44,.39,"4e6388",25,.12},{.63,.65,.39,.34,"647899",-26,.15},{.56,.36,.43,.40,"9aafcf",-21,.12}},
}

function HarborBubble.create(parent, cargo, layer, onTrade)
	local anchor = Instance.new("Attachment")
	anchor.Name = "Pensamento"
	anchor.Position = Vector3.new(0, 3.0, 0)
	anchor.Parent = parent

	local canvas = Instance.new("Frame")
	canvas.Name = "BalaoDeTroca"
	canvas.AnchorPoint = Vector2.new(0.5, 0.5)
	canvas.Size = UDim2.fromOffset(84, 56)
	canvas.BackgroundTransparency = 1
	canvas.Visible = false
	canvas.Parent = layer

	local cloud = block(canvas, .5, .36, .96, .64, "fff7e5", 0, .42)
	local fillParts = {cloud}
	local border = Instance.new("UIStroke")
	border.Color = outline
	border.Thickness = 2
	border.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	border.Parent = cloud

	for index, size in {10, 6} do
		local dot = block(canvas, .46 - index*.055, .68 + index*.116, size/84, size/56, "fff7e5", 0, .5)
		local dotStroke = border:Clone()
		dotStroke.Thickness = 1.5
		dotStroke.Parent = dot
		table.insert(fillParts, dot)
	end

	local rate = Instance.new("TextLabel")
	rate.BackgroundTransparency = 1
	rate.Size = UDim2.fromScale(.53, 1)
	rate.Position = UDim2.fromScale(.04, 0)
	rate.Text = cargo == 0 and "3×" or "2×"
	rate.TextColor3 = outline
	rate.Font = Enum.Font.GothamBlack
	rate.TextScaled = true
	rate.ZIndex = cloud.ZIndex + 1
	rate.Parent = cloud

	local icon = block(cloud, .74, .5, .37, .82, "fff7e5")
	icon.BackgroundColor3 = cream
	table.insert(fillParts, icon)
	local fallback = Instance.new("Frame")
	fallback.BackgroundTransparency = 1
	fallback.Size = UDim2.fromScale(1, 1)
	fallback.ZIndex = icon.ZIndex
	fallback.Parent = icon
	for _, shape in icons[cargo] do
		block(fallback, table.unpack(shape))
	end

	local asset = ResourceIcons[cargo]
	if asset then
		local image = Instance.new("ImageLabel")
		image.BackgroundTransparency = 1
		image.Size = UDim2.fromScale(1, 1)
		image.ScaleType = Enum.ScaleType.Fit
		image.ZIndex = icon.ZIndex + 2
		image:GetPropertyChangedSignal("IsLoaded"):Connect(function()
			fallback.Visible = not image.IsLoaded
		end)
		image.Image = asset
		image.Parent = icon
		fallback.Visible = not image.IsLoaded
	end

	local hit = Instance.new("TextButton")
	hit.Size = UDim2.fromScale(1, 1)
	hit.BackgroundTransparency = 1
	hit.Text = ""
	hit.ZIndex = 10
	hit.Visible = false
	hit.Selectable = false
	hit.AutoButtonColor = false
	hit.Parent = cloud
	hit.Activated:Connect(onTrade)
	return {
		update = function(owned, enabled)
			local color = owned and Color3.fromHex("a4eb9e") or cream
			for _, part in ipairs(fillParts) do part.BackgroundColor3 = color end
			hit.Visible = enabled
			hit.Active = enabled
			hit.Selectable = enabled
		end,
		reproject = function(camera)
			if not camera then
				canvas.Visible = false
				return
			end
			local position, onScreen = camera:WorldToViewportPoint(anchor.WorldPosition + camera.CFrame.UpVector * 4)
			canvas.Position = UDim2.fromOffset(position.X, position.Y)
			canvas.Visible = onScreen
		end,
	}
end

return HarborBubble
