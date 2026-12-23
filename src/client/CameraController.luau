--!strict
-- CameraController.luau
-- Cámara cinematográfica inteligente con 4 modos sin costuras:
-- 1) TitleTour: paneo orbital lento sobre el Mundo 1 durante la pantalla de título.
-- 2) Gameplay: 3ra persona suave + 1ra persona [V], amortiguación exponencial independiente de FPS,
--    raycast anticolisión y amplificación de megalofobia (contrapicado + apertura de FOV al mirar colosos).
-- 3) Inspection: primer plano táctil en 0.85s sobre el Objeto Pequeño con órbita suave de ratón.
-- 4) PhotoMode: cámara libre en esfera de 40 studs, control de FOV (35°-95°), Roll e interfaz limpia.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local WorldRegistry = require(Shared:WaitForChild("WorldRegistry"))

export type CameraMode = "TitleTour" | "Gameplay" | "Inspection" | "PhotoMode"

local CameraController = {}

local localPlayer = Players.LocalPlayer
local mode: CameraMode = "TitleTour"
local firstPerson = false
local currentWorldId = WorldRegistry.FIRST_WORLD_ID

-- Estado angular y zoom de Gameplay
local yawRad = 0
local pitchRad = math.rad(-8)
local zoomDist = 13.5
local currentCamCFrame = CFrame.new(0, 310, 120)
local currentFov = 70

-- Estado de Inspección 3D
local inspectFocusPart: BasePart? = nil
local inspectOrbitYaw = 0
local inspectOrbitPitch = math.rad(-16)

-- Estado de Modo Fotografía
local photoPos = Vector3.zero
local photoOriginAnchor = Vector3.zero
local photoYaw = 0
local photoPitch = 0
local photoRollDeg = 0
local photoFov = 68
local photoMoveInput = Vector3.zero -- X = strafe, Y = vertical, Z = forward/back

local isVehicleMountedFn: (() -> boolean)? = nil
local isVehicleBoostingFn: (() -> boolean)? = nil
local getVehicleHeadingFn: (() -> number)? = nil
local getVehicleSpeedFn: (() -> number)? = nil

local rightMouseHeld = false
local tourTime = 0

local function expAlpha(speed: number, dt: number): number
	return 1 - math.exp(-speed * dt)
end

function CameraController.setWorld(worldId: string): ()
	currentWorldId = worldId
end

function CameraController.startTitleTour(worldId: string): ()
	currentWorldId = worldId
	mode = "TitleTour"
	UserInputService.MouseBehavior = Enum.MouseBehavior.Default
end

function CameraController.enterGameplay(snapToCharacter: boolean?): ()
	mode = "Gameplay"
	inspectFocusPart = nil
	UserInputService.MouseBehavior = if firstPerson then Enum.MouseBehavior.LockCenter else Enum.MouseBehavior.Default

	local char = localPlayer.Character
	local hrp = if char then char:FindFirstChild("HumanoidRootPart") else nil
	if snapToCharacter and hrp and hrp:IsA("BasePart") then
		local look = hrp.CFrame.LookVector
		yawRad = math.atan2(-look.X, -look.Z)
		pitchRad = math.rad(-6)
		local anchor = hrp.Position + Vector3.new(0, 2.2, 0)
		local rot = CFrame.fromEulerAnglesYXZ(pitchRad, yawRad, 0)
		currentCamCFrame = CFrame.new(anchor) * rot * CFrame.new(0, 0, zoomDist)
	end
end

function CameraController.toggleFirstPerson(): boolean
	if mode ~= "Gameplay" then
		return firstPerson
	end
	firstPerson = not firstPerson
	UserInputService.MouseBehavior = if firstPerson then Enum.MouseBehavior.LockCenter else Enum.MouseBehavior.Default
	return firstPerson
end

function CameraController.enterInspection(focusPart: BasePart): ()
	inspectFocusPart = focusPart
	mode = "Inspection"
	UserInputService.MouseBehavior = Enum.MouseBehavior.Default

	local toCam = currentCamCFrame.Position - focusPart.Position
	if toCam.Magnitude > 0.05 then
		inspectOrbitYaw = math.atan2(toCam.X, toCam.Z)
	else
		inspectOrbitYaw = 0
	end
	inspectOrbitPitch = math.rad(-18)
end

function CameraController.enterPhotoMode(): ()
	local char = localPlayer.Character
	local hrp = if char then char:FindFirstChild("HumanoidRootPart") else nil
	photoOriginAnchor = if hrp and hrp:IsA("BasePart") then hrp.Position else currentCamCFrame.Position
	photoPos = currentCamCFrame.Position
	photoYaw = yawRad
	photoPitch = pitchRad
	photoRollDeg = 0
	photoFov = math.clamp(currentFov, 35, 95)
	mode = "PhotoMode"
	UserInputService.MouseBehavior = Enum.MouseBehavior.Default
end

function CameraController.exitPhotoMode(): ()
	photoRollDeg = 0
	CameraController.enterGameplay(false)
end

function CameraController.getMode(): CameraMode
	return mode
end

function CameraController.setPhotoParameters(fovDeg: number, rollDeg: number): ()
	photoFov = math.clamp(fovDeg, 35, 95)
	photoRollDeg = math.clamp(rollDeg, -25, 25)
end

function CameraController.getPhotoParameters(): (number, number)
	return photoFov, photoRollDeg
end

function CameraController.setPhotoMoveVector(moveVec: Vector3): ()
	photoMoveInput = moveVec
end

function CameraController.init(
	isSprintingFn: () -> boolean,
	getClientHorizonFolderFn: () -> Folder?,
	mountedQueryFn: (() -> boolean)?,
	boostingQueryFn: (() -> boolean)?,
	vehicleHeadingQueryFn: (() -> number)?,
	vehicleSpeedQueryFn: (() -> number)?
): ()
	isVehicleMountedFn = mountedQueryFn
	isVehicleBoostingFn = boostingQueryFn
	getVehicleHeadingFn = vehicleHeadingQueryFn
	getVehicleSpeedFn = vehicleSpeedQueryFn
	-- Entrada de ratón y rueda para rotación suave y zoom en Gameplay / Inspección / Modo Foto
	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		if gameProcessed then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton2 then
			rightMouseHeld = true
			if mode == "Gameplay" or mode == "PhotoMode" or mode == "Inspection" then
				UserInputService.MouseBehavior = Enum.MouseBehavior.LockCurrentPosition
			end
		end
	end)

	UserInputService.InputEnded:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton2 then
			rightMouseHeld = false
			if mode == "Gameplay" and firstPerson then
				UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
			else
				UserInputService.MouseBehavior = Enum.MouseBehavior.Default
			end
		end
	end)

	UserInputService.InputChanged:Connect(function(input: InputObject, gameProcessed: boolean)
		if input.UserInputType == Enum.UserInputType.MouseMovement then
			local delta = input.Delta
			local sensitivity = 0.0034

			if mode == "Gameplay" and (rightMouseHeld or firstPerson) then
				yawRad -= delta.X * sensitivity
				pitchRad = math.clamp(pitchRad - delta.Y * sensitivity, math.rad(-75), math.rad(78))
			elseif mode == "Inspection" and rightMouseHeld then
				inspectOrbitYaw -= delta.X * sensitivity * 1.15
				inspectOrbitPitch = math.clamp(inspectOrbitPitch - delta.Y * sensitivity, math.rad(-55), math.rad(5))
			elseif mode == "PhotoMode" and rightMouseHeld then
				photoYaw -= delta.X * sensitivity
				photoPitch = math.clamp(photoPitch - delta.Y * sensitivity, math.rad(-82), math.rad(82))
			end
		elseif input.UserInputType == Enum.UserInputType.MouseWheel and not gameProcessed then
			if mode == "Gameplay" and not firstPerson then
				zoomDist = math.clamp(zoomDist - input.Position.Z * 1.8, 5.5, 28)
			end
		end
	end)

	RunService:BindToRenderStep("EscalaCinematicCamera", Enum.RenderPriority.Camera.Value + 5, function(dt: number)
		local cam = Workspace.CurrentCamera
		if cam == nil then
			return
		end
		cam.CameraType = Enum.CameraType.Scriptable

		local clampedDt = math.min(dt, 0.05)

		if mode == "TitleTour" then
			tourTime += clampedDt
			local cfg = WorldRegistry.getOrDefault(currentWorldId)
			local basePos = cfg.sectorOrigin + cfg.tourCameraStartOffset
			local lookTarget = cfg.sectorOrigin + cfg.tourCameraLookOffset

			local sway = Vector3.new(
				math.sin(tourTime * 0.14) * 34,
				math.cos(tourTime * 0.19) * 8,
				math.cos(tourTime * 0.11) * 26
			)
			local desiredCF = CFrame.lookAt(basePos + sway, lookTarget + Vector3.new(math.sin(tourTime * 0.1) * 40, 0, 0))
			currentCamCFrame = currentCamCFrame:Lerp(desiredCF, expAlpha(3.2, clampedDt))
			currentFov = currentFov + (66 - currentFov) * expAlpha(4, clampedDt)

			cam.CFrame = currentCamCFrame
			cam.FieldOfView = currentFov
			return
		end

		if mode == "Inspection" and inspectFocusPart ~= nil and inspectFocusPart.Parent ~= nil then
			tourTime += clampedDt
			local targetPos = inspectFocusPart.Position + Vector3.new(0, 0.18, 0)
			local gentleAutoDrift = math.sin(tourTime * 0.35) * 0.08
			local orbitRot = CFrame.fromEulerAnglesYXZ(inspectOrbitPitch, inspectOrbitYaw + gentleAutoDrift, 0)
			-- Desplazamiento lateral para encuadrar el objeto nítido a la izquierda de la tarjeta poética
			local camPos = (CFrame.new(targetPos) * orbitRot * CFrame.new(1.05, 0.18, 3.35)).Position
			local desiredCF = CFrame.lookAt(camPos, targetPos + orbitRot.RightVector * 0.92)

			currentCamCFrame = currentCamCFrame:Lerp(desiredCF, expAlpha(5.2, clampedDt))
			currentFov = currentFov + (48 - currentFov) * expAlpha(5.2, clampedDt)

			cam.CFrame = currentCamCFrame
			cam.FieldOfView = currentFov
			return
		end

		if mode == "PhotoMode" then
			local rot = CFrame.fromEulerAnglesYXZ(photoPitch, photoYaw, math.rad(photoRollDeg))
			local moveSpeed = 24
			local worldDelta = (rot.RightVector * photoMoveInput.X)
				+ (Vector3.yAxis * photoMoveInput.Y)
				+ (rot.LookVector * (-photoMoveInput.Z))

			if worldDelta.Magnitude > 0.001 then
				photoPos += worldDelta * moveSpeed * clampedDt
			end

			-- Limitar a un radio de 40 studs alrededor del viajero
			local offset = photoPos - photoOriginAnchor
			if offset.Magnitude > 40 then
				photoPos = photoOriginAnchor + offset.Unit * 40
			end

			local desiredCF = CFrame.new(photoPos) * rot
			currentCamCFrame = currentCamCFrame:Lerp(desiredCF, expAlpha(12, clampedDt))
			currentFov = currentFov + (photoFov - currentFov) * expAlpha(10, clampedDt)

			cam.CFrame = currentCamCFrame
			cam.FieldOfView = currentFov
			return
		end

		-- MODO GAMEPLAY (3ra persona suave / 1ra persona + Amplificación de Megalofobia)
		local char = localPlayer.Character
		local hrp = if char then char:FindFirstChild("HumanoidRootPart") else nil
		if hrp == nil or not hrp:IsA("BasePart") then
			return
		end

		-- Amplificación de megalofobia cuando el jugador inclina la mirada hacia el cielo (> 22°)
		local upwardPitchDeg = math.deg(pitchRad)
		local megalophobiaFactor = math.clamp((upwardPitchDeg - 22) / 36, 0, 1)

		local inVehicle = if isVehicleMountedFn ~= nil then isVehicleMountedFn() else false
		local boostingVehicle = if isVehicleBoostingFn ~= nil then isVehicleBoostingFn() else false

		-- Seguimiento suave de cola cuando conduces con A/D sin mantener clic derecho presionado
		if inVehicle and not rightMouseHeld and getVehicleHeadingFn ~= nil and getVehicleSpeedFn ~= nil then
			local vSpeed = getVehicleSpeedFn()
			if vSpeed > 6 then
				local vYaw = getVehicleHeadingFn()
				local diff = math.atan2(math.sin(vYaw - yawRad), math.cos(vYaw - yawRad))
				yawRad += diff * expAlpha(1.85, clampedDt)
			end
		end

		local baseFov = if boostingVehicle
			then 84
			elseif inVehicle then 76
			elseif isSprintingFn() then 79
			else 70
		local targetFov = math.min(90, baseFov + (megalophobiaFactor * 6.5))

		local rot = CFrame.fromEulerAnglesYXZ(pitchRad, yawRad, 0)

		if firstPerson then
			local head = char:FindFirstChild("Head")
			local eyePos = if head and head:IsA("BasePart")
				then head.Position + Vector3.new(0, 0.25, 0)
				else hrp.Position + Vector3.new(0, 1.6, 0)
			local desiredCF = CFrame.new(eyePos) * rot
			currentCamCFrame = currentCamCFrame:Lerp(desiredCF, expAlpha(24, clampedDt))
		else
			local shoulderHeight = (if inVehicle then 3.1 else 2.35) - (megalophobiaFactor * 0.65)
			local anchorPos = hrp.Position + Vector3.new(0, shoulderHeight, 0) + (rot.RightVector * (if inVehicle then 0 else 1.15))
			local vehicleBackoff = if boostingVehicle then 6.5 elseif inVehicle then 4.5 else 0
			local effectiveDist = zoomDist + vehicleBackoff + (if isSprintingFn() then 1.4 else 0) + (megalophobiaFactor * 1.8)
			local idealCamPos = (CFrame.new(anchorPos) * rot * CFrame.new(0, 0, effectiveDist)).Position

			local rayParams = RaycastParams.new()
			rayParams.FilterType = Enum.RaycastFilterType.Exclude
			local excludeList: { Instance } = { char }
			local activeVehicles = Workspace:FindFirstChild("EscalaActiveVehicles")
			if activeVehicles ~= nil then
				table.insert(excludeList, activeVehicles)
			end
			local horizonFolder = getClientHorizonFolderFn()
			if horizonFolder ~= nil then
				table.insert(excludeList, horizonFolder)
			end
			rayParams.FilterDescendantsInstances = excludeList
			rayParams.IgnoreWater = true

			local rayDir = idealCamPos - anchorPos
			local hit = Workspace:Raycast(anchorPos, rayDir, rayParams)
			local safeCamPos = idealCamPos
			if hit ~= nil then
				local safeDist = math.max(1.2, (hit.Position - anchorPos).Magnitude - 0.55)
				safeCamPos = anchorPos + rayDir.Unit * safeDist
			end

			local desiredCF = CFrame.new(safeCamPos) * rot
			currentCamCFrame = currentCamCFrame:Lerp(desiredCF, expAlpha(14, clampedDt))
		end

		currentFov = currentFov + (targetFov - currentFov) * expAlpha(6.5, clampedDt)
		cam.CFrame = currentCamCFrame
		cam.FieldOfView = currentFov
	end)
end

return CameraController
