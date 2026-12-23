--!strict
-- InteractionController.luau
-- Gestiona la proximidad al Objeto Pequeño (<= 14 studs), la secuencia cinematográfica de
-- inspección táctil en 3D con DepthOfField, la tarjeta poética ("Quedarse un poco más" /
-- "Seguir avanzando") y las transiciones suaves entre sectores de mundos.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local Types = require(Shared:WaitForChild("Types"))
local WorldRegistry = require(Shared:WaitForChild("WorldRegistry"))

local Worlds = ReplicatedStorage:WaitForChild("Worlds")
local WorldBuilderUtils = require(Worlds:WaitForChild("WorldBuilderUtils"))

local ClientFolder = script.Parent
local AtmosphereController = require(ClientFolder:WaitForChild("AtmosphereController"))
local AudioController = require(ClientFolder:WaitForChild("AudioController"))
local CameraController = require(ClientFolder:WaitForChild("CameraController"))
local CharacterController = require(ClientFolder:WaitForChild("CharacterController"))
local CompassController = require(ClientFolder:WaitForChild("CompassController"))
local VehicleController = require(ClientFolder:WaitForChild("VehicleController"))

local UiFolder = ClientFolder:WaitForChild("ui")
local DiscoveryModal = require(UiFolder:WaitForChild("DiscoveryModal"))
local HudController = require(UiFolder:WaitForChild("HudController"))

local InteractionController = {}

local PROXIMITY_HINT_DIST = 14.5
local AUTO_FIRST_INSPECT_DIST = 5.8

local currentWorldId = WorldRegistry.FIRST_WORLD_ID
local activeGameplay = false
local isInspecting = false
local isTransitioning = false
local stayedInCurrentWorld = false
local autoInspectedThisVisit = false
local visitedLandmarks: { [string]: boolean } = {}
local landmarkPollAccumulator = 0

local onWorldChangedCallback: ((newWorldId: string) -> ())? = nil

local function findSmallObjectFocusPart(worldId: string): BasePart?
	for _, inst in ipairs(CollectionService:GetTagged(WorldBuilderUtils.SMALL_OBJECT_TAG)) do
		if inst:IsA("Model") and inst:GetAttribute("WorldId") == worldId then
			local focus = inst.PrimaryPart or inst:FindFirstChildWhichIsA("BasePart")
			if focus ~= nil then
				return focus
			end
		end
	end
	return nil
end

function InteractionController.setActiveGameplay(enabled: boolean): ()
	activeGameplay = enabled
	if not enabled then
		HudController.setProximityPrompt(false, nil)
	end
end

function InteractionController.isInspecting(): boolean
	return isInspecting
end

function InteractionController.isTransitioning(): boolean
	return isTransitioning
end

function InteractionController.syncCurrentWorldState(worldId: string, alreadyDiscovered: boolean): ()
	currentWorldId = worldId
	isInspecting = false
	autoInspectedThisVisit = alreadyDiscovered
	stayedInCurrentWorld = alreadyDiscovered
	table.clear(visitedLandmarks)

	local cfg = WorldRegistry.getOrDefault(worldId)
	if alreadyDiscovered and cfg.nextWorldId ~= nil then
		local nextCfg = WorldRegistry.get(cfg.nextWorldId)
		HudController.setAdvanceWorldPromptVisible(true, if nextCfg then nextCfg.title else nil)
	else
		HudController.setAdvanceWorldPromptVisible(false, nil)
	end
end

function InteractionController.travelToWorld(targetWorldId: string): ()
	if isTransitioning then
		return
	end
	local targetCfg = WorldRegistry.get(targetWorldId)
	if targetCfg == nil then
		return
	end

	isTransitioning = true
	isInspecting = false
	DiscoveryModal.hide()
	HudController.setProximityPrompt(false, nil)
	HudController.setAdvanceWorldPromptVisible(false, nil)
	CompassController.hideImmediate()
	AtmosphereController.setInspectionDof(false, nil)
	VehicleController.dismount()
	CharacterController.setMovementLocked(true)

	HudController.playTransitionCurtain(targetCfg.accentColor, function()
		local ok, resultWorldOrMsg, _spawnCF = Remotes.get().RequestWorldTravel:InvokeServer(targetWorldId)
		if ok then
			currentWorldId = resultWorldOrMsg
			stayedInCurrentWorld = false
			autoInspectedThisVisit = false
			table.clear(visitedLandmarks)

			AtmosphereController.applyWorldProfile(currentWorldId, 0.25)
			CharacterController.applyWorldPhysics(currentWorldId)
			VehicleController.setWorld(currentWorldId)
			CompassController.setWorld(currentWorldId)
			CameraController.setWorld(currentWorldId)
			AudioController.setWorld(currentWorldId)
			CameraController.enterGameplay(true)

			if onWorldChangedCallback ~= nil then
				onWorldChangedCallback(currentWorldId)
			end
		else
			CameraController.enterGameplay(false)
			HudController.showSubtleNotice(resultWorldOrMsg)
		end
	end, function()
		isTransitioning = false
		CharacterController.setMovementLocked(false)
		HudController.showWorldChapterCard(currentWorldId)
	end)
end

function InteractionController.beginInspection(): ()
	if not activeGameplay or isInspecting or isTransitioning then
		return
	end
	if CameraController.getMode() ~= "Gameplay" then
		return
	end

	local hrp = CharacterController.getRootPart()
	local focusPart = findSmallObjectFocusPart(currentWorldId)
	if hrp == nil or focusPart == nil then
		return
	end

	local dist = (focusPart.Position - hrp.Position).Magnitude
	if dist > PROXIMITY_HINT_DIST + 2.5 then
		return
	end

	isInspecting = true
	autoInspectedThisVisit = true
	HudController.setProximityPrompt(false, nil)
	HudController.setAdvanceWorldPromptVisible(false, nil)
	CompassController.hideImmediate()
	VehicleController.dismount()
	CharacterController.setMovementLocked(true)

	CameraController.enterInspection(focusPart)
	AtmosphereController.setInspectionDof(true, 3.35)
	AudioController.playSfx("DiscoveryChord")

	-- Registrar descubrimiento persistente en el servidor
	Remotes.get().ReportObjectDiscovered:FireServer(currentWorldId)

	local cfg = WorldRegistry.getOrDefault(currentWorldId)

	DiscoveryModal.show(cfg, function()
		-- Opción 1: "Quedarse un poco más" (Pilar 3: Quedarse sin Castigo)
		isInspecting = false
		stayedInCurrentWorld = true
		AtmosphereController.setInspectionDof(false, nil)
		CameraController.enterGameplay(false)
		CharacterController.setMovementLocked(false)

		if cfg.nextWorldId ~= nil then
			local nextCfg = WorldRegistry.get(cfg.nextWorldId)
			HudController.setAdvanceWorldPromptVisible(true, if nextCfg then nextCfg.title else nil)
		end
	end, function()
		-- Opción 2: "Seguir avanzando"
		isInspecting = false
		AtmosphereController.setInspectionDof(false, nil)
		if cfg.nextWorldId ~= nil then
			InteractionController.travelToWorld(cfg.nextWorldId)
		else
			CameraController.enterGameplay(false)
			CharacterController.setMovementLocked(false)
		end
	end)
end

function InteractionController.tryAdvanceFromStayPrompt(): ()
	if not activeGameplay or isInspecting or isTransitioning or not stayedInCurrentWorld then
		return
	end
	if CameraController.getMode() ~= "Gameplay" then
		return
	end
	local cfg = WorldRegistry.getOrDefault(currentWorldId)
	if cfg.nextWorldId ~= nil then
		InteractionController.travelToWorld(cfg.nextWorldId)
	end
end

function InteractionController.init(
	parentGui: ScreenGui,
	onWorldChanged: (newWorldId: string) -> ()
): ()
	onWorldChangedCallback = onWorldChanged
	DiscoveryModal.mount(parentGui)

	RunService.Heartbeat:Connect(function(dt: number)
		if not activeGameplay or isInspecting or isTransitioning then
			return
		end
		if CameraController.getMode() ~= "Gameplay" then
			HudController.setProximityPrompt(false, nil)
			return
		end

		local hrp = CharacterController.getRootPart()
		if hrp == nil then
			HudController.setProximityPrompt(false, nil)
			return
		end

		landmarkPollAccumulator += dt
		if landmarkPollAccumulator >= 0.35 then
			landmarkPollAccumulator = 0
			for _, marker in ipairs(CollectionService:GetTagged(WorldBuilderUtils.LANDMARK_ZONE_TAG)) do
				if marker:IsA("BasePart") then
					local zoneId = marker:GetAttribute("ZoneId")
					if type(zoneId) == "string" and not visitedLandmarks[zoneId] then
						local radiusAttr = marker:GetAttribute("ZoneRadius")
						local radius = if type(radiusAttr) == "number" then radiusAttr else 36
						if (marker.Position - hrp.Position).Magnitude <= radius then
							visitedLandmarks[zoneId] = true
							local zTitle = marker:GetAttribute("ZoneTitle")
							local zPoem = marker:GetAttribute("ZonePoem")
							if type(zTitle) == "string" and type(zPoem) == "string" then
								HudController.showLandmarkWhisper(zTitle, zPoem)
							end
							break
						end
					end
				end
			end
		end

		local focusPart = findSmallObjectFocusPart(currentWorldId)
		if focusPart == nil then
			HudController.setProximityPrompt(false, nil)
			return
		end

		local cfg = WorldRegistry.getOrDefault(currentWorldId)
		local dist = (focusPart.Position - hrp.Position).Magnitude

		if dist <= AUTO_FIRST_INSPECT_DIST and not autoInspectedThisVisit then
			InteractionController.beginInspection()
		elseif dist <= PROXIMITY_HINT_DIST then
			HudController.setProximityPrompt(true, cfg.objectName)
		else
			HudController.setProximityPrompt(false, nil)
		end
	end)
end

return InteractionController
