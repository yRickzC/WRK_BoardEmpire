local Island = require(script.Parent:WaitForChild("Island"))
local Inventory = require(script.Parent:WaitForChild("Inventory"))
local Construction = require(script.Parent:WaitForChild("Construction"))
local Dice = require(script.Parent:WaitForChild("Dice"))
local remote = game.ReplicatedStorage:WaitForChild("Empire")
local player = game:GetService("Players").LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local playDice, destroyDice = Dice.create(Island.worldPoint({x = 0, y = 0}))
local updateConstruction, reprojectConstruction, destroyConstruction, openHarborTrade, discardResource = Construction.create(playerGui, Island.worldPoint, function(version, request)
	remote:FireServer(version, request)
end)
local inventoryGui, updateInventory = Inventory.create(playerGui, discardResource)
local scene
local viewportConnection
local pendingView
local shownState

local function refreshCamera()
	Island.frameCamera()
	if scene then Island.reprojectHarbors(scene) end
	reprojectConstruction()
end

local function bindCamera()
	if viewportConnection then viewportConnection:Disconnect() end
	local camera = workspace.CurrentCamera
	viewportConnection = camera and camera:GetPropertyChangedSignal("ViewportSize"):Connect(refreshCamera)
	refreshCamera()
end

local cameraConnection = workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(bindCamera)
bindCamera()

local function applyView(state, options, version)
	local placedOwnVillage = shownState ~= nil and shownState.phase == "Settle" and shownState.turn == 1
		and state.phase == "Path" and state.turn == 1
	local discarding = state.phase == "Discard" and state.actor == 1 and #options > 0
	updateInventory(state.me.hand, placedOwnVillage and shownState.me.hand or nil, discarding)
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
	if view then
		applyView(view.state, view.options, view.version)
	end
end

local stateConnection = remote.OnClientEvent:Connect(function(state, options, version, rolled)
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
end)

script.Destroying:Connect(function()
	stateConnection:Disconnect()
	inventoryGui:Destroy()
	destroyConstruction()
	destroyDice()
	cameraConnection:Disconnect()
	if viewportConnection then viewportConnection:Disconnect() end
	if scene then Island.destroy(scene) end
end)

remote:FireServer(0)
