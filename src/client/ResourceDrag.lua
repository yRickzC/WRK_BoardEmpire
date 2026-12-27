local UserInputService = game:GetService("UserInputService")
local ResourceDrag = {}

local function positionOf(input)
	return Vector2.new(input.Position.X, input.Position.Y)
end

function ResourceDrag.contains(gui, point)
	local start = gui.AbsolutePosition
	local finish = start + gui.AbsoluteSize
	return point.X >= start.X and point.X <= finish.X and point.Y >= start.Y and point.Y <= finish.Y
end

function ResourceDrag.bind(owner, previewParent, scroller)
	local cancelDrag
	local function cancel()
		if cancelDrag then cancelDrag() end
	end
	owner.Destroying:Connect(cancel)

	return function(button, asset, drop, tap)
		local function isPointer(input)
			return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
		end

		if tap then
			button.Activated:Connect(function(input)
				if input and not isPointer(input) then tap() end
			end)
		end

		button.InputBegan:Connect(function(input)
			if cancelDrag or not button.Active or not isPointer(input) then return end
			local start = positionOf(input)
			local isTouch = input.UserInputType == Enum.UserInputType.Touch
			local wasScrolling = scroller and scroller.ScrollingEnabled
			if scroller then scroller.ScrollingEnabled = false end
			local connections = {}
			local ghost
			local function cleanup()
				for _, connection in ipairs(connections) do connection:Disconnect() end
				if ghost then ghost:Destroy() end
				if scroller then scroller.ScrollingEnabled = wasScrolling end
				cancelDrag = nil
			end
			cancelDrag = cleanup

			local function move(point)
				if not ghost then
					if (point - start).Magnitude < 6 then return end
					ghost = Instance.new("ImageLabel")
					ghost.BackgroundTransparency = 1
					ghost.Image = asset
					ghost.ScaleType = Enum.ScaleType.Fit
					ghost.AnchorPoint = Vector2.new(0.5, 0.5)
					ghost.Size = UDim2.fromOffset(42, 42)
					ghost.ZIndex = 30
					ghost.Parent = previewParent
				end
				-- The pointer and AbsolutePosition share an origin, but Position is relative to the ScreenGui.
				local offset = point - previewParent.AbsolutePosition
				ghost.Position = UDim2.fromOffset(offset.X, offset.Y)
			end

			table.insert(connections, UserInputService.InputChanged:Connect(function(changed)
				if (isTouch and changed == input) or (not isTouch and changed.UserInputType == Enum.UserInputType.MouseMovement) then
					move(positionOf(changed))
				end
			end))
			table.insert(connections, UserInputService.InputEnded:Connect(function(ended)
				if ended ~= input and (isTouch or ended.UserInputType ~= Enum.UserInputType.MouseButton1) then return end
				local point = positionOf(ended)
				local dragged = ghost ~= nil or (point - start).Magnitude >= 6
				cleanup()
				if ended.UserInputState == Enum.UserInputState.Cancel then return end
				if dragged then
					drop(point)
				elseif tap and ResourceDrag.contains(button, point) then
					tap()
				end
			end))
			table.insert(connections, UserInputService.WindowFocusReleased:Connect(cleanup))
		end)
	end, cancel
end

return ResourceDrag
