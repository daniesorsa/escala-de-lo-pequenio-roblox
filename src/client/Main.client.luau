--!strict
-- Main.client.luau
-- Bootstrap ordenado del cliente para ESCALA DE LO PEQUEÑO.
-- Configura el Input Action System moderno de Roblox (InputContext / InputAction / InputBinding)
-- y enlaza atmósfera, viajero silencioso, cámara cinematográfica, brújula diegética, UI y persistencia.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local Types = require(Shared:WaitForChild("Types"))
local WorldRegistry = require(Shared:WaitForChild("WorldRegistry"))

local ClientFolder = script.Parent
local AtmosphereController = require(ClientFolder:WaitForChild("AtmosphereController"))
local AudioController = require(ClientFolder:WaitForChild("AudioController"))
local CameraController = require(ClientFolder:WaitForChild("CameraController"))
local CharacterController = require(ClientFolder:WaitForChild("CharacterController"))
local CompassController = require(ClientFolder:WaitForChild("CompassController"))
local InteractionController = require(ClientFolder:WaitForChild("InteractionController"))
local VehicleController = require(ClientFolder:WaitForChild("VehicleController"))

local UiFolder = ClientFolder:WaitForChild("ui")
local DiscoveryModal = require(UiFolder:WaitForChild("DiscoveryModal"))
local HudController = require(UiFolder:WaitForChild("HudController"))
local TitleScreen = require(UiFolder:WaitForChild("TitleScreen"))
local WorldAtlasModal = require(UiFolder:WaitForChild("WorldAtlasModal"))

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui") :: PlayerGui
local remotes = Remotes.get()

local currentProgress: Types.ProgressData = {
	currentWorldId = WorldRegistry.FIRST_WORLD_ID,
	discoveredWorlds = {},
	epilogueUnlocked = false,
	soloMode = false,
}

local journeyStarted = false

-- Construcción limpia de InputContexts en ReplicatedStorage.Inputs (Input Action System 2026)
local inputsFolder: Folder
do
	local existing = ReplicatedStorage:FindFirstChild("Inputs")
	if existing and existing:IsA("Folder") then
		inputsFolder = existing
	else
		local created = Instance.new("Folder")
		created.Name = "Inputs"
		created.Parent = ReplicatedStorage
		inputsFolder = created
	end
end

local function makeBoolAction(
	context: InputContext,
	name: string,
	keyboardKey: Enum.KeyCode,
	altKeyboardKey: Enum.KeyCode?,
	gamepadKey: Enum.KeyCode?
): InputAction
	local existing = context:FindFirstChild(name)
	if existing and existing:IsA("InputAction") then
		existing:Destroy()
	end

	local action = Instance.new("InputAction")
	action.Name = name
	action.Type = Enum.InputActionType.Bool
	action.Parent = context

	local kb = Instance.new("InputBinding")
	kb.Name = "KeyboardBinding"
	kb.KeyCode = keyboardKey
	kb.Parent = action

	if altKeyboardKey ~= nil then
		local kbAlt = Instance.new("InputBinding")
		kbAlt.Name = "KeyboardAltBinding"
		kbAlt.KeyCode = altKeyboardKey
		kbAlt.Parent = action
	end

	if gamepadKey ~= nil then
		local gp = Instance.new("InputBinding")
		gp.Name = "GamepadBinding"
		gp.KeyCode = gamepadKey
		gp.Parent = action
	end

	return action
end

local playContext = Instance.new("InputContext")
playContext.Name = "EscalaPlayContext"
playContext.Priority = 1500
playContext.Sink = false
playContext.Enabled = false
playContext.Parent = inputsFolder

local photoContext = Instance.new("InputContext")
photoContext.Name = "EscalaPhotoContext"
photoContext.Priority = 2600
photoContext.Sink = true
photoContext.Enabled = false
photoContext.Parent = inputsFolder

local actCompass = makeBoolAction(playContext, "CompassPulse", Enum.KeyCode.Q, nil, Enum.KeyCode.ButtonX)
local actInspect = makeBoolAction(playContext, "InspectObject", Enum.KeyCode.F, nil, Enum.KeyCode.ButtonY)
local actVehicle = makeBoolAction(playContext, "ToggleVehicle", Enum.KeyCode.E, nil, Enum.KeyCode.ButtonB)
local actViewMode = makeBoolAction(playContext, "ToggleViewMode", Enum.KeyCode.V, nil, Enum.KeyCode.ButtonR3)
local actAdvance = makeBoolAction(playContext, "AdvanceWorld", Enum.KeyCode.Return, nil, Enum.KeyCode.DPadRight)
local actHelp = makeBoolAction(playContext, "ToggleHelp", Enum.KeyCode.H, nil, nil)
local actMute = makeBoolAction(playContext, "ToggleMute", Enum.KeyCode.M, nil, nil)
local actEnterPhoto = makeBoolAction(playContext, "EnterPhotoMode", Enum.KeyCode.P, Enum.KeyCode.F8, nil)
local actSprint = makeBoolAction(playContext, "CharacterSprint", Enum.KeyCode.LeftShift, nil, Enum.KeyCode.ButtonL3)
local actJumpBuffer = makeBoolAction(playContext, "JumpBuffer", Enum.KeyCode.Space, nil, Enum.KeyCode.ButtonA)

-- Ejes continuos de conducción de vehículos / flotabilidad 3D (sin bloquear controles de movimiento a pie)
local drive2DAction = Instance.new("InputAction")
drive2DAction.Name = "VehicleDrive2D"
drive2DAction.Type = Enum.InputActionType.Direction2D
drive2DAction.Parent = playContext

local drive2DKb = Instance.new("InputBinding")
drive2DKb.Name = "KeyboardDrive2D"
drive2DKb.Up = Enum.KeyCode.W
drive2DKb.Down = Enum.KeyCode.S
drive2DKb.Left = Enum.KeyCode.A
drive2DKb.Right = Enum.KeyCode.D
drive2DKb.Parent = drive2DAction

local drive2DGp = Instance.new("InputBinding")
drive2DGp.Name = "GamepadDrive2D"
drive2DGp.KeyCode = Enum.KeyCode.Thumbstick1
drive2DGp.Parent = drive2DAction

local vertical1DAction = Instance.new("InputAction")
vertical1DAction.Name = "VerticalElevation1D"
vertical1DAction.Type = Enum.InputActionType.Direction1D
vertical1DAction.Parent = playContext

local vertKbPrimary = Instance.new("InputBinding")
vertKbPrimary.Name = "KeyboardVerticalPrimary"
vertKbPrimary.Up = Enum.KeyCode.Space
vertKbPrimary.Down = Enum.KeyCode.LeftControl
vertKbPrimary.Parent = vertical1DAction

local vertKbAlt = Instance.new("InputBinding")
vertKbAlt.Name = "KeyboardVerticalAlt"
vertKbAlt.Up = Enum.KeyCode.Space
vertKbAlt.Down = Enum.KeyCode.C
vertKbAlt.Parent = vertical1DAction

local actExitPhoto = makeBoolAction(photoContext, "ExitPhotoMode", Enum.KeyCode.P, Enum.KeyCode.F8, Enum.KeyCode.ButtonB)

local photoFlyAction = Instance.new("InputAction")
photoFlyAction.Name = "PhotoFly3D"
photoFlyAction.Type = Enum.InputActionType.Direction3D
photoFlyAction.Parent = photoContext

local photoFlyKb = Instance.new("InputBinding")
photoFlyKb.Name = "Keyboard3DBinding"
photoFlyKb.Forward = Enum.KeyCode.W
photoFlyKb.Backward = Enum.KeyCode.S
photoFlyKb.Left = Enum.KeyCode.A
photoFlyKb.Right = Enum.KeyCode.D
photoFlyKb.Up = Enum.KeyCode.E
photoFlyKb.Down = Enum.KeyCode.Q
photoFlyKb.Parent = photoFlyAction

-- Funciones de alternancia de Modo Fotografía
local function togglePhotoMode(): ()
	if not journeyStarted or InteractionController.isInspecting() or InteractionController.isTransitioning() then
		return
	end
	if DiscoveryModal.isOpen() or WorldAtlasModal.isOpen() then
		return
	end

	if CameraController.getMode() == "PhotoMode" then
		photoContext.Enabled = false
		playContext.Enabled = true
		CameraController.setPhotoMoveVector(Vector3.zero)
		CameraController.exitPhotoMode()
		AtmosphereController.setPhotoModeDof(false, 18, 20)
		CharacterController.setCharacterHiddenForPhoto(false)
		CharacterController.setMovementLocked(false)
		CompassController.setEnabled(true)
		HudController.setPhotoModeActive(false)
	else
		playContext.Enabled = false
		photoContext.Enabled = true
		CompassController.hideImmediate()
		CompassController.setEnabled(false)
		CharacterController.setMovementLocked(true)
		CameraController.enterPhotoMode()
		HudController.setPhotoModeActive(true)
	end
end

-- 1. Inicializar controladores base
AtmosphereController.init()
AudioController.init()
CharacterController.init()
VehicleController.init()
CameraController.init(
	CharacterController.isSprinting,
	AtmosphereController.getClientHorizonFolder,
	VehicleController.isMounted,
	VehicleController.isBoosting,
	VehicleController.getHeadingYaw,
	VehicleController.getHorizontalSpeed
)

-- Bloquear movimiento del personaje mientras corre el Tour de Cámara de la Pantalla de Título
CharacterController.setMovementLocked(true)

-- 2. Montar HUD principal y modales contemplativos
local hudGui = HudController.mount(playerGui, {
	onCompassClick = function()
		if journeyStarted and not InteractionController.isInspecting() then
			CompassController.triggerPulse()
		end
	end,
	onVehicleClick = function()
		if journeyStarted and not InteractionController.isInspecting() and CameraController.getMode() == "Gameplay" then
			local _mounted, msg = VehicleController.toggleMount()
			if string.len(msg) > 0 then
				HudController.showSubtleNotice(msg)
			end
		end
	end,
	onViewClick = function()
		if journeyStarted and CameraController.getMode() == "Gameplay" then
			local isFp = CameraController.toggleFirstPerson()
			HudController.showSubtleNotice(if isFp then "Vista: Primera persona" else "Vista: Tercera persona")
		end
	end,
	onPhotoModeClick = function()
		togglePhotoMode()
	end,
	onMuteClick = function()
		local muted = AudioController.toggleMute()
		HudController.setMutedState(muted)
	end,
	onAtlasClick = function()
		if journeyStarted and not InteractionController.isInspecting() and CameraController.getMode() == "Gameplay" then
			WorldAtlasModal.toggle()
		end
	end,
	onAdvanceWorldClick = function()
		InteractionController.tryAdvanceFromStayPrompt()
	end,
	onInspectPromptClick = function()
		InteractionController.beginInspection()
	end,
	onPhotoParamChanged = function(fovDeg: number, rollDeg: number, dofEnabled: boolean, dofDist: number, hideChar: boolean)
		CameraController.setPhotoParameters(fovDeg, rollDeg)
		AtmosphereController.setPhotoModeDof(dofEnabled, dofDist, math.max(5, dofDist * 0.45))
		CharacterController.setCharacterHiddenForPhoto(hideChar)
	end,
})

CompassController.init(hudGui)

WorldAtlasModal.mount(hudGui, function(selectedWorldId: string)
	InteractionController.travelToWorld(selectedWorldId)
end, function(soloEnabled: boolean)
	CharacterController.setSoloMode(soloEnabled)
	remotes.SetSoloMode:FireServer(soloEnabled)
	HudController.showSubtleNotice(
		if soloEnabled then "Modo Solitario activado" else "Presencia compartida: Viajeros Silenciosos"
	)
end)

InteractionController.init(hudGui, function(newWorldId: string)
	currentProgress.currentWorldId = newWorldId
	local alreadyDiscovered = currentProgress.discoveredWorlds[newWorldId] == true
	InteractionController.syncCurrentWorldState(newWorldId, alreadyDiscovered)
end)

-- 3. Conectar señales del servidor (progreso guardado)
remotes.ProgressUpdated.OnClientEvent:Connect(function(updatedArg: unknown)
	if type(updatedArg) ~= "table" then
		return
	end
	local updated = updatedArg :: Types.ProgressData
	currentProgress = updated
	CharacterController.setSoloMode(updated.soloMode)
	WorldAtlasModal.updateProgress(updated)
	if TitleScreen.isOpen() then
		TitleScreen.updateProgressPreview(updated)
	end
end)

task.spawn(function()
	local ok, fetched = pcall(function()
		return remotes.GetProgress:InvokeServer()
	end)
	if ok and type(fetched) == "table" then
		currentProgress = fetched :: Types.ProgressData
		CharacterController.setSoloMode(currentProgress.soloMode)
		WorldAtlasModal.updateProgress(currentProgress)

		local startWorld = currentProgress.currentWorldId
		AtmosphereController.applyWorldProfile(startWorld, 0)
		CharacterController.applyWorldPhysics(startWorld)
		VehicleController.setWorld(startWorld)
		CompassController.setWorld(startWorld)
		AudioController.setWorld(startWorld)

		if TitleScreen.isOpen() then
			CameraController.startTitleTour(startWorld)
			TitleScreen.updateProgressPreview(currentProgress)
		end
	end
end)

-- 4. Pantalla de Título con Tour de Cámara sobre el Mundo 1 (o mundo guardado)
CameraController.startTitleTour(WorldRegistry.FIRST_WORLD_ID)

TitleScreen.mount(playerGui, function()
	journeyStarted = true
	local activeWorld = currentProgress.currentWorldId
	local alreadyDiscovered = currentProgress.discoveredWorlds[activeWorld] == true

	AtmosphereController.applyWorldProfile(activeWorld, 0.8)
	CharacterController.applyWorldPhysics(activeWorld)
	CompassController.setWorld(activeWorld)
	CompassController.setEnabled(true)
	AudioController.setWorld(activeWorld)

	CameraController.enterGameplay(true)
	CharacterController.setMovementLocked(false)
	HudController.setGameplayHudEnabled(true)
	InteractionController.syncCurrentWorldState(activeWorld, alreadyDiscovered)
	InteractionController.setActiveGameplay(true)
	playContext.Enabled = true

	HudController.showWorldChapterCard(activeWorld)
end)

-- 5. Conectar eventos del Input Action System
actCompass.Pressed:Connect(function()
	if journeyStarted and not InteractionController.isInspecting() and not WorldAtlasModal.isOpen() then
		CompassController.triggerPulse()
	end
end)

actInspect.Pressed:Connect(function()
	if journeyStarted and not WorldAtlasModal.isOpen() then
		InteractionController.beginInspection()
	end
end)

actVehicle.Pressed:Connect(function()
	if journeyStarted and not InteractionController.isInspecting() and CameraController.getMode() == "Gameplay" then
		local _mounted, msg = VehicleController.toggleMount()
		if string.len(msg) > 0 then
			HudController.showSubtleNotice(msg)
		end
	end
end)

actViewMode.Pressed:Connect(function()
	if journeyStarted and CameraController.getMode() == "Gameplay" and not WorldAtlasModal.isOpen() then
		local isFp = CameraController.toggleFirstPerson()
		HudController.showSubtleNotice(if isFp then "Vista: Primera persona" else "Vista: Tercera persona")
	end
end)

actAdvance.Pressed:Connect(function()
	if journeyStarted and not WorldAtlasModal.isOpen() then
		InteractionController.tryAdvanceFromStayPrompt()
	end
end)

actHelp.Pressed:Connect(function()
	HudController.toggleHelp()
end)

actMute.Pressed:Connect(function()
	local muted = AudioController.toggleMute()
	HudController.setMutedState(muted)
end)

actEnterPhoto.Pressed:Connect(function()
	togglePhotoMode()
end)

actExitPhoto.Pressed:Connect(function()
	if CameraController.getMode() == "PhotoMode" then
		togglePhotoMode()
	end
end)

actSprint.Pressed:Connect(function()
	CharacterController.setSprinting(true)
end)

actSprint.Released:Connect(function()
	CharacterController.setSprinting(false)
end)

actJumpBuffer.Pressed:Connect(function()
	CharacterController.requestBufferedJump()
end)

RunService.RenderStepped:Connect(function()
	if playContext.Enabled then
		local driveVec = drive2DAction:GetState()
		local vertVal = vertical1DAction:GetState()
		local throttle = if typeof(driveVec) == "Vector2" then driveVec.Y else 0
		local steer = if typeof(driveVec) == "Vector2" then driveVec.X else 0
		local vert = if type(vertVal) == "number" then vertVal else 0
		VehicleController.setDriveInputs(throttle, steer, vert, CharacterController.isSprinting())
		CharacterController.setVerticalSwimInput(vert)
	else
		VehicleController.setDriveInputs(0, 0, 0, false)
		CharacterController.setVerticalSwimInput(0)
	end

	if photoContext.Enabled and CameraController.getMode() == "PhotoMode" then
		local vec = photoFlyAction:GetState()
		if typeof(vec) == "Vector3" then
			CameraController.setPhotoMoveVector(vec)
		end
	end
end)
