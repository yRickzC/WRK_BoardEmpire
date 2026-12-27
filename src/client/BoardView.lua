local Island = require(script.Parent:WaitForChild("Island"))
local Inventory = require(script.Parent:WaitForChild("Inventory"))
local Construction = require(script.Parent:WaitForChild("Construction"))
local Dice = require(script.Parent:WaitForChild("Dice"))

local BoardView = {}

function BoardView.create(playerGui, send)
	local playDice, destroyDice = Dice.create(Island.worldPoint({x = 0, y = 0}))
	local updateConstruction, reprojectConstruction, destroyConstruction, openHarborTrade, discardResource =
		Construction.create(playerGui, Island.worldPoint, send)
	local inventoryGui, updateInventory = Inventory.create(playerGui, discardResource)
	local scene
	local viewportConnection
	local restoreCamera
	local pendingView
	local shownState

	local function refreshCamera()
		Island.frameCamera()
		if scene then Island.reprojectHarbors(scene) end
		reprojectConstruction()
	end

	local function releaseCamera()
		if viewportConnection then viewportConnection:Disconnect() end
		if restoreCamera then restoreCamera() end
		viewportConnection = nil
		restoreCamera = nil
	end

	local function bindCamera()
		releaseCamera()
		local camera = workspace.CurrentCamera
		if not camera then return end
		local mode, fovMode, fov = camera.CameraType, camera.FieldOfViewMode, camera.FieldOfView
		local frame, focus = camera.CFrame, camera.Focus
		restoreCamera = function()
			camera.FieldOfViewMode = fovMode
			camera.FieldOfView = fov
			camera.CFrame = frame
			camera.Focus = focus
			camera.CameraType = mode
		end
		viewportConnection = camera:GetPropertyChangedSignal("ViewportSize"):Connect(refreshCamera)
		refreshCamera()
	end

	local cameraConnection = workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(bindCamera)
	bindCamera()

	local function applyView(state, options, version)
		local placedOwnVillage = shownState ~= nil and shownState.phase == "Settle" and shownState.turn == state.seat
			and state.phase == "Path" and state.turn == state.seat
		local discarding = state.phase == "Discard" and state.actor == state.seat and #options > 0
		updateInventory(state.me.hand, placedOwnVillage and shownState.me.hand or nil, discarding)
		local lost = state.phase == "Won" and state.turn ~= state.seat
		inventoryGui.Enabled = not lost
		shownState = state
		if not scene then
			scene = Island.create(playerGui, openHarborTrade)
			Island.update(scene, state)
			scene.model.Parent = workspace
			Island.reprojectHarbors(scene)
		else
			Island.update(scene, state)
		end
		updateConstruction(state, options, version)
	end

	local function applyPendingView()
		local view = pendingView
		pendingView = nil
		if view then applyView(view.state, view.options, view.version) end
	end

	local function update(state, options, version, rolled)
		if rolled then
			if not scene then applyView(state, {}, version) end
			pendingView = {state = state, options = options, version = version}
			updateConstruction(shownState, {}, version, true)
			playDice(scene.model, state.dice, applyPendingView)
		elseif pendingView then
			pendingView = {state = state, options = options, version = version}
		else
			applyView(state, options, version)
		end
	end

	local function destroy()
		cameraConnection:Disconnect()
		releaseCamera()
		inventoryGui:Destroy()
		destroyConstruction()
		destroyDice()
		if scene then Island.destroy(scene) end
	end

	return update, destroy
end

return BoardView
