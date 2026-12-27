local RunService = game:GetService("RunService")

local template = script.Parent:WaitForChild("DiceModel")
local Dice = {}

local faceUp = {
	CFrame.identity,
	CFrame.Angles(0, 0, math.pi / 2),
	CFrame.Angles(-math.pi / 2, 0, 0),
	CFrame.Angles(math.pi / 2, 0, 0),
	CFrame.Angles(0, 0, -math.pi / 2),
	CFrame.Angles(math.pi, 0, 0),
}

local fallTime = 0.55
local firstBounce = 0.26
local secondBounce = 0.17
local duration = fallTime + firstBounce + secondBounce
local resultHold = 0.70
local halfSide = template.PrimaryPart.Size.X / 2
local previewPose = CFrame.Angles(math.rad(15), math.rad(-28), math.rad(-12))

function Dice.createPreview(parent)
	local viewport = Instance.new("ViewportFrame")
	viewport.Size = UDim2.fromScale(0.88, 0.88)
	viewport.AnchorPoint = Vector2.new(0.5, 0.5)
	viewport.Position = UDim2.fromScale(0.5, 0.49)
	viewport.BackgroundTransparency = 1
	viewport.Ambient = Color3.fromHex("d4dce0")
	viewport.LightColor = Color3.fromHex("fff4cf")
	viewport.LightDirection = Vector3.new(-1, -1, -1)
	viewport.Parent = parent

	local camera = Instance.new("Camera")
	camera.CFrame = CFrame.lookAt(Vector3.new(0, 2, 18), Vector3.zero)
	camera.FieldOfView = 34
	camera.Parent = viewport
	viewport.CurrentCamera = camera

	local die = template:Clone()
	die:PivotTo(previewPose)
	die.Parent = viewport
	local playback

	local function stop()
		if playback then
			playback:Disconnect()
			playback = nil
			die:PivotTo(previewPose)
		end
	end

	local function spin(finished)
		if playback then return end
		local elapsed = 0
		playback = RunService.PreRender:Connect(function(deltaTime)
			elapsed += deltaTime
			local progress = math.clamp(elapsed / 0.3, 0, 1)
			local angle = progress * math.pi * 2
			die:PivotTo(previewPose * CFrame.Angles(math.sin(angle) * 0.6, angle, 0))
			if progress == 1 then
				stop()
				finished()
			end
		end)
	end

	return spin, stop
end

local function heightAboveGround(time)
	if time < fallTime then
		local progress = time / fallTime
		return 31 * (1 - progress ^ 2)
	end
	time = time - fallTime
	if time < firstBounce then
		local progress = time / firstBounce
		return 3.8 * 4 * progress * (1 - progress)
	end
	local progress = math.clamp((time - firstBounce) / secondBounce, 0, 1)
	return 1.15 * 4 * progress * (1 - progress)
end

local function pose(track, elapsed)
	local time = math.clamp(elapsed - track.delay, 0, duration)
	local remaining = 1 - time / duration
	local spin = track.rotation * remaining ^ 1.4
	local rotation = track.landing * CFrame.Angles(spin.X, spin.Y, spin.Z)
	-- A altura do canto mais baixo varia conforme o dado gira.
	local floorOffset = halfSide * (math.abs(rotation.RightVector.Y)
		+ math.abs(rotation.UpVector.Y) + math.abs(rotation.LookVector.Y))
	local center = track.target + track.travel * remaining ^ 2
	center = center + Vector3.yAxis * (floorOffset + heightAboveGround(time))
	track.model:PivotTo(CFrame.new(center) * rotation)
end

function Dice.create(ground)
	local first = template:Clone()
	first.Name = "DadoMarfim"
	local second = template:Clone()
	second.Name = "DadoAmarelo"
	second.PrimaryPart.Color = Color3.fromHex("ffcc5b")

	local tracks = {
		{
			model = first,
			target = ground + Vector3.new(-5.6, 0, 4.8),
			travel = Vector3.new(-3.2, 0, -4.4),
			delay = 0,
			rotation = Vector3.new(math.pi * 3.8, math.pi * 1.5, math.pi * 1.9),
			yaw = math.rad(-12),
		},
		{
			model = second,
			target = ground + Vector3.new(5.7, 0, -2.8),
			travel = Vector3.new(3.1, 0, -4.5),
			delay = 0.08,
			rotation = Vector3.new(-math.pi * 3.2, -math.pi * 1.7, math.pi * 2.2),
			yaw = math.rad(15),
		},
	}
	local playback
	local hideTask

	local function clear()
		if playback then
			playback:Disconnect()
			playback = nil
		end
		if hideTask then
			task.cancel(hideTask)
			hideTask = nil
		end
		for _, track in ipairs(tracks) do
			track.model.Parent = nil
		end
	end

	local function play(parent, values, onSettled)
		clear()
		for index, value in ipairs(values) do
			local track = tracks[index]
			track.landing = CFrame.Angles(0, track.yaw, 0) * faceUp[value]
			pose(track, 0)
			track.model.Parent = parent
		end

		local elapsed = 0
		local dieCount = #values
		local settleAt = duration + tracks[dieCount].delay
		playback = RunService.PreRender:Connect(function(deltaTime)
			elapsed += deltaTime
			for index = 1, dieCount do
				pose(tracks[index], elapsed)
			end
			if elapsed >= settleAt then
				playback:Disconnect()
				playback = nil
				hideTask = task.delay(resultHold, function()
					hideTask = nil
					clear()
				end)
				onSettled()
			end
		end)
	end

	local function destroy()
		clear()
		first:Destroy()
		second:Destroy()
	end

	return play, destroy
end

return Dice
