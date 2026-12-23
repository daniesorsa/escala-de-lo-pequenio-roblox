--!strict
-- VehicleController.luau
-- Manejo fluido, responsivo y natural inspirado en Sable y Outer Wilds:
-- - Dirección guiada por cámara (WASD relativo a hacia dónde miras): pulsar W avanza hacia tu mirada
--   girando e inclinándose con suavidad orgánica; A/D trazan curvas amplias sin brusquedad.
-- - Vuelo/buceo 3D guiado por cabeceo de cámara en Planeadores (W2/W5/W8) y Batiscafo (W4), más Space/Ctrl.
-- - Suspensión esférica anti-atascos sin rebotes bruscos ni fusión de personaje.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local Types = require(Shared:WaitForChild("Types"))
local WorldRegistry = require(Shared:WaitForChild("WorldRegistry"))

local Worlds = ReplicatedStorage:WaitForChild("Worlds")
local WorldBuilderUtils = require(Worlds:WaitForChild("WorldBuilderUtils"))

local ClientFolder = script.Parent
local CharacterController = require(ClientFolder:WaitForChild("CharacterController"))

local VehicleController = {}

local localPlayer = Players.LocalPlayer
local currentWorldConfig: Types.WorldConfig = WorldRegistry.getOrDefault(WorldRegistry.FIRST_WORLD_ID)

local activeModel: Model? = nil
local activeChassis: BasePart? = nil
local activeVectorForce: VectorForce? = nil
local activeLinearVel: LinearVelocity? = nil
local activeAlignOrient: AlignOrientation? = nil
local activeSprayEmitter: ParticleEmitter? = nil

local mounted = false
local busyToggling = false

local throttleInput = 0 -- -1..+1 (S..W)
local steerInput = 0 -- -1..+1 (A..D)
local verticalInput = 0 -- -1..+1 (Ctrl/C..Space)
local boostActive = false

local headingYaw = 0
local currentVelXZ = Vector3.zero
local currentVel3D = Vector3.zero
local smoothedRollRad = 0
local smoothedPitchRad = 0

local function expLerp(curr: number, target: number, rate: number, dt: number): number
	return curr + (target - curr) * (1 - math.exp(-rate * dt))
end

local function shortestAngleDelta(fromRad: number, toRad: number): number
	return math.atan2(math.sin(toRad - fromRad), math.cos(toRad - fromRad))
end

local function playMaterializationEffect(model: Model, accentColor: Color3): ()
	local chassis = model.PrimaryPart
	if chassis ~= nil then
		local flashPart = Instance.new("Part")
		flashPart.Name = "VehicleMaterializePulse"
		flashPart.Shape = Enum.PartType.Ball
		flashPart.Size = Vector3.new(2, 2, 2)
		flashPart.CFrame = chassis.CFrame
		flashPart.Color = accentColor
		flashPart.Material = Enum.Material.Glass
		flashPart.Transparency = 0.45
		flashPart.Anchored = true
		flashPart.CanCollide = false
		flashPart.CanQuery = false
		flashPart.CastShadow = false
		flashPart.Parent = Workspace

		local tw = TweenService:Create(flashPart, TweenInfo.new(0.35, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
			Size = Vector3.new(10.5, 10.5, 10.5),
			Transparency = 1,
		})
		tw:Play()
		tw.Completed:Connect(function()
			flashPart:Destroy()
		end)
	end

	for _, desc in ipairs(model:GetDescendants()) do
		if desc:IsA("BasePart") and desc.Name ~= "Chassis" and desc.Transparency < 0.92 then
			local finalTrans = desc.Transparency
			desc.Transparency = math.min(0.95, finalTrans + 0.6)
			TweenService:Create(desc, TweenInfo.new(0.32, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Transparency = finalTrans,
			}):Play()
		end
	end
end

local function checkInsideThermalColumn(pos: Vector3): boolean
	if not currentWorldConfig.hasThermals then
		return false
	end
	for _, inst in ipairs(CollectionService:GetTagged(WorldBuilderUtils.THERMAL_COLUMN_TAG)) do
		if inst:IsA("BasePart") then
			local localPos = inst.CFrame:PointToObjectSpace(pos)
			local half = inst.Size * 0.5
			if math.abs(localPos.X) <= half.X and math.abs(localPos.Y) <= half.Y and math.abs(localPos.Z) <= half.Z then
				return true
			end
		end
	end
	return false
end

local function clearLocalRefs(): ()
	activeModel = nil
	activeChassis = nil
	activeVectorForce = nil
	activeLinearVel = nil
	activeAlignOrient = nil
	activeSprayEmitter = nil
	mounted = false
	currentVelXZ = Vector3.zero
	currentVel3D = Vector3.zero
	smoothedRollRad = 0
	smoothedPitchRad = 0
	CharacterController.setVehicleMounted(false)
end

function VehicleController.setDriveInputs(throttle: number, steer: number, vertical: number, boost: boolean): ()
	throttleInput = math.clamp(throttle, -1, 1)
	steerInput = math.clamp(steer, -1, 1)
	verticalInput = math.clamp(vertical, -1, 1)
	boostActive = boost
end

function VehicleController.isMounted(): boolean
	return mounted
end

function VehicleController.isBoosting(): boolean
	local speed = if currentWorldConfig.vehicle.archetype == "Hover" or currentWorldConfig.vehicle.archetype == "Moto"
		then currentVelXZ.Magnitude
		else currentVel3D.Magnitude
	return mounted and boostActive and speed > 14
end

function VehicleController.getHeadingYaw(): number
	return headingYaw
end

function VehicleController.getHorizontalSpeed(): number
	if not mounted then
		return 0
	end
	if currentWorldConfig.vehicle.archetype == "Hover" or currentWorldConfig.vehicle.archetype == "Moto" then
		return currentVelXZ.Magnitude
	end
	return Vector3.new(currentVel3D.X, 0, currentVel3D.Z).Magnitude
end

function VehicleController.setWorld(worldId: string): ()
	if mounted then
		VehicleController.dismount()
	end
	currentWorldConfig = WorldRegistry.getOrDefault(worldId)
end

function VehicleController.dismount(): ()
	if not mounted and activeModel == nil then
		return
	end
	clearLocalRefs()
	task.spawn(function()
		pcall(function()
			Remotes.get().RequestToggleVehicle:InvokeServer("dismount")
		end)
	end)
end

function VehicleController.toggleMount(): (boolean, string)
	if busyToggling then
		return mounted, ""
	end
	if currentWorldConfig.vehicle.archetype == "None" then
		return false, ""
	end

	busyToggling = true
	if mounted then
		clearLocalRefs()
		pcall(function()
			Remotes.get().RequestToggleVehicle:InvokeServer("dismount")
		end)
		busyToggling = false
		return false, "A pie"
	end

	local ok, mountedFlag, vehicleModel, msg = pcall(function()
		return Remotes.get().RequestToggleVehicle:InvokeServer("toggle")
	end)

	if not ok or not mountedFlag or vehicleModel == nil or not vehicleModel:IsA("Model") then
		busyToggling = false
		return false, if type(msg) == "string" then msg else ""
	end

	local chassis = vehicleModel.PrimaryPart or vehicleModel:WaitForChild("Chassis", 3)
	if chassis == nil or not chassis:IsA("BasePart") then
		busyToggling = false
		return false, ""
	end

	local vf = chassis:WaitForChild("SuspensionVectorForce", 3)
	local lv = chassis:WaitForChild("DriveLinearVelocity", 3)
	local ao = chassis:WaitForChild("AttitudeAlignOrientation", 3)

	if vf == nil or not vf:IsA("VectorForce") or lv == nil or not lv:IsA("LinearVelocity") or ao == nil or not ao:IsA("AlignOrientation") then
		busyToggling = false
		return false, ""
	end

	activeModel = vehicleModel
	activeChassis = chassis
	activeVectorForce = vf
	activeLinearVel = lv
	activeAlignOrient = ao
	activeSprayEmitter = vehicleModel:FindFirstChild("WheelSprayEmitter", true) :: ParticleEmitter?

	local look = chassis.CFrame.LookVector
	headingYaw = math.atan2(-look.X, -look.Z)
	currentVelXZ = Vector3.zero
	currentVel3D = if currentWorldConfig.vehicle.archetype == "Glider" then (look * 22) else Vector3.zero

	local arch = currentWorldConfig.vehicle.archetype
	if arch == "Hover" or arch == "Moto" then
		lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
		lv.PrimaryTangentAxis = Vector3.xAxis
		lv.SecondaryTangentAxis = Vector3.zAxis
		lv.PlaneVelocity = Vector2.zero
		lv.MaxForce = chassis.AssemblyMass * 560
	else
		lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
		lv.VectorVelocity = currentVel3D
		lv.MaxForce = chassis.AssemblyMass * 480
	end

	mounted = true
	CharacterController.setVehicleMounted(true)
	playMaterializationEffect(vehicleModel, currentWorldConfig.vehicle.accentColor)

	busyToggling = false
	return true, currentWorldConfig.vehicle.displayName .. " · [E] Desmontar"
end

function VehicleController.init(): ()
	currentWorldConfig = WorldRegistry.getOrDefault(WorldRegistry.FIRST_WORLD_ID)

	RunService.Heartbeat:Connect(function(dt: number)
		if not mounted then
			return
		end

		local model = activeModel
		local chassis = activeChassis
		local vf = activeVectorForce
		local lv = activeLinearVel
		local ao = activeAlignOrient
		local cam = Workspace.CurrentCamera

		if model == nil or model.Parent == nil or chassis == nil or chassis.Parent == nil or vf == nil or lv == nil or ao == nil or cam == nil then
			clearLocalRefs()
			return
		end

		local clampedDt = math.min(dt, 0.05)
		local spec = currentWorldConfig.vehicle
		local mass = chassis.AssemblyMass
		local topSpeed = if boostActive then spec.boostSpeed else spec.maxSpeed

		local rayParams = RaycastParams.new()
		rayParams.FilterType = Enum.RaycastFilterType.Exclude
		local filterList: { Instance } = { model }
		if localPlayer.Character ~= nil then
			table.insert(filterList, localPlayer.Character)
		end
		local clientHorizon = Workspace:FindFirstChild("ClientHorizon")
		if clientHorizon ~= nil then
			table.insert(filterList, clientHorizon)
		end
		rayParams.FilterDescendantsInstances = filterList
		rayParams.IgnoreWater = true

		-- Vectores de cámara proyectados al plano horizontal para conducción natural estilo Sable
		local camLook = cam.CFrame.LookVector
		local flatCamFwd = Vector3.new(camLook.X, 0, camLook.Z)
		if flatCamFwd.Magnitude < 0.01 then
			flatCamFwd = Vector3.new(0, 0, -1)
		else
			flatCamFwd = flatCamFwd.Unit
		end
		local flatCamRight = Vector3.new(-flatCamFwd.Z, 0, flatCamFwd.X)

		-- Vector de intención 2D en espacio mundo a partir de WASD + Cámara
		local inputMag = math.clamp(Vector2.new(steerInput, throttleInput).Magnitude, 0, 1)
		local wishWorldDir = (flatCamFwd * throttleInput) + (flatCamRight * steerInput)
		local yawDelta = 0

		if wishWorldDir.Magnitude > 0.08 then
			local unitWish = wishWorldDir.Unit
			local desiredYaw = math.atan2(-unitWish.X, -unitWish.Z)
			yawDelta = shortestAngleDelta(headingYaw, desiredYaw)
			local maxStep = spec.turnSpeed * clampedDt * 1.45
			headingYaw += math.clamp(yawDelta, -maxStep, maxStep)
		end

		local headingRot = CFrame.Angles(0, headingYaw, 0)
		local vehicleFwd = headingRot.LookVector
		local vehicleRight = headingRot.RightVector

		if spec.archetype == "Hover" or spec.archetype == "Moto" then
			-- 1. HOVER & ARCTIC MOTO: Suspensión suave con 5 puntos de muestreo y seguimiento orgánico
			local sampleOffsets = {
				Vector3.zero,
				Vector3.new(-1.2, 0, -2.5),
				Vector3.new(1.2, 0, -2.5),
				Vector3.new(-1.2, 0, 2.5),
				Vector3.new(1.2, 0, 2.5),
			}
			local rayRange = spec.hoverHeight * 2.6
			local hitCount = 0
			local sumDist = 0
			local frontDist = spec.hoverHeight
			local rearDist = spec.hoverHeight

			for idx, localSample in ipairs(sampleOffsets) do
				local worldOrigin = (CFrame.new(chassis.Position) * headingRot):PointToWorldSpace(localSample)
				local hit = Workspace:Raycast(worldOrigin, Vector3.new(0, -rayRange, 0), rayParams)
				if hit ~= nil then
					local d = (worldOrigin - hit.Position).Magnitude
					hitCount += 1
					sumDist += d
					if idx == 2 or idx == 3 then
						frontDist = (frontDist + d) * 0.5
					elseif idx == 4 or idx == 5 then
						rearDist = (rearDist + d) * 0.5
					end
				end
			end

			if hitCount > 0 then
				local avgDist = sumDist / hitCount
				local compression = spec.hoverHeight - avgDist
				local velY = chassis.AssemblyLinearVelocity.Y
				local springAccel = (compression * 64) - (velY * 16)
				local totalUpAccel = Workspace.Gravity + math.clamp(springAccel, -Workspace.Gravity * 0.75, Workspace.Gravity * 2.4)
				vf.Force = Vector3.new(0, mass * totalUpAccel, 0)
			else
				vf.Force = Vector3.new(0, mass * Workspace.Gravity * (1 - currentWorldConfig.gravityScale), 0)
			end

			local targetVel = if inputMag > 0.06 then (vehicleFwd * (topSpeed * inputMag)) else Vector3.zero

			if spec.archetype == "Moto" then
				-- En el salar ártico: tracción longitudinal firme + derrape lateral sedoso y controlable
				local fwdSpeed = expLerp(currentVelXZ:Dot(vehicleFwd), targetVel:Dot(vehicleFwd), if inputMag > 0.06 then 5.8 else 3.2, clampedDt)
				local latSlip = currentVelXZ:Dot(vehicleRight) * math.exp(-3.4 * clampedDt)
				currentVelXZ = (vehicleFwd * fwdSpeed) + (vehicleRight * latSlip)
			else
				-- En Aeromoto: respuesta ágil y fluida sin patinaje excesivo
				local accelRate = if inputMag > 0.06 then 6.8 else 4.2
				currentVelXZ = currentVelXZ:Lerp(targetVel, 1 - math.exp(-accelRate * clampedDt))
			end

			lv.MaxForce = mass * 560
			lv.PlaneVelocity = Vector2.new(currentVelXZ.X, currentVelXZ.Z)

			local speedNorm = math.clamp(currentVelXZ.Magnitude / spec.maxSpeed, 0, 1)
			local maxBankDeg = if spec.archetype == "Moto" then 30 else 22
			local targetRoll = math.clamp(yawDelta * 0.9, -1, 1) * speedNorm * math.rad(maxBankDeg)
			local slopePitch = math.clamp((rearDist - frontDist) * 0.14, -0.28, 0.28)

			smoothedRollRad = expLerp(smoothedRollRad, targetRoll, 9, clampedDt)
			smoothedPitchRad = expLerp(smoothedPitchRad, slopePitch, 7.5, clampedDt)
			ao.CFrame = CFrame.new(chassis.Position) * CFrame.fromEulerAnglesYXZ(smoothedPitchRad, headingYaw, smoothedRollRad)

			if activeSprayEmitter ~= nil then
				activeSprayEmitter.Rate = if hitCount > 0 and currentVelXZ.Magnitude > 8
					then math.clamp(currentVelXZ.Magnitude * 0.42, 6, 34)
					else 0
			end

		elseif spec.archetype == "Glider" then
			-- 2. GLIDER: Planeo intuitivo hacia la dirección y elevación de la cámara + freno suave al soltar
			vf.Force = Vector3.new(0, mass * Workspace.Gravity, 0)

			local targetAirspeed = if inputMag > 0.06
				then (24 + (topSpeed - 24) * inputMag)
				else 16 -- Planeo contemplativo lento si sueltas controles en el aire

			local horizSpeed = Vector3.new(currentVel3D.X, 0, currentVel3D.Z).Magnitude
			local nextHorizSpeed = expLerp(horizSpeed, targetAirspeed, 4.2, clampedDt)

			-- Cabeceo natural guiado por la mirada vertical al avanzar + botones explícitos Space / Ctrl
			local camPitchLift = if throttleInput > 0.1 then (camLook.Y * 26) else 0
			local naturalSink = -3.4 * currentWorldConfig.gravityScale
			local desiredClimb = naturalSink + camPitchLift + (verticalInput * 20)

			if checkInsideThermalColumn(chassis.Position) then
				desiredClimb += 28
			end

			-- Efecto suelo protector sobre dunas y terrazas
			local groundHit = Workspace:Raycast(chassis.Position, Vector3.new(0, -(spec.hoverHeight + 3.0), 0), rayParams)
			if groundHit ~= nil then
				local d = (chassis.Position - groundHit.Position).Magnitude
				if d < spec.hoverHeight and desiredClimb < 0 then
					desiredClimb = (spec.hoverHeight - d) * 7.0
					if inputMag < 0.06 then
						-- Si suelta controles cerca del suelo, aterriza/frena suavemente en estacionario
						nextHorizSpeed = expLerp(nextHorizSpeed, 0, 5.0, clampedDt)
					end
				end
			end

			local desiredVel3D = (vehicleFwd * nextHorizSpeed) + Vector3.new(0, desiredClimb, 0)
			currentVel3D = currentVel3D:Lerp(desiredVel3D, 1 - math.exp(-5.5 * clampedDt))

			lv.MaxForce = mass * 480
			lv.VectorVelocity = currentVel3D

			local targetRoll = math.clamp(yawDelta * 0.95, -1, 1) * math.rad(28)
			local targetPitch = math.clamp(currentVel3D.Y / 42, -0.40, 0.40)
			smoothedRollRad = expLerp(smoothedRollRad, targetRoll, 7.5, clampedDt)
			smoothedPitchRad = expLerp(smoothedPitchRad, targetPitch, 6.0, clampedDt)
			ao.CFrame = CFrame.new(chassis.Position) * CFrame.fromEulerAnglesYXZ(smoothedPitchRad, headingYaw, smoothedRollRad)

		elseif spec.archetype == "Submarine" then
			-- 3. BATHYSCAPHE: Buceo 3D hacia donde apuntas con la cámara + flotación estacionaria estable al parar
			vf.Force = Vector3.new(0, mass * Workspace.Gravity, 0)

			local desiredVel = Vector3.zero
			if inputMag > 0.06 then
				-- Si pulsas W en el abismo, nadas en la dirección 3D completa de la cámara
				local swimDir3D = (cam.CFrame.LookVector * throttleInput) + (flatCamRight * steerInput)
				if swimDir3D.Magnitude > 0.05 then
					desiredVel = swimDir3D.Unit * (topSpeed * inputMag)
				end
			end
			desiredVel += Vector3.new(0, verticalInput * 24, 0)

			local dampingRate = if desiredVel.Magnitude > 0.5 then 5.2 else 4.0
			currentVel3D = currentVel3D:Lerp(desiredVel, 1 - math.exp(-dampingRate * clampedDt))

			lv.MaxForce = mass * 520
			lv.VectorVelocity = currentVel3D

			local targetPitch = math.clamp(currentVel3D.Y / 52, -0.35, 0.35)
			local targetRoll = math.clamp(yawDelta * 0.7, -1, 1) * math.rad(14)
			smoothedPitchRad = expLerp(smoothedPitchRad, targetPitch, 6.0, clampedDt)
			smoothedRollRad = expLerp(smoothedRollRad, targetRoll, 7.0, clampedDt)
			ao.CFrame = CFrame.new(chassis.Position) * CFrame.fromEulerAnglesYXZ(smoothedPitchRad, headingYaw, smoothedRollRad)

			if activeSprayEmitter ~= nil then
				local totalSpeed = currentVel3D.Magnitude
				activeSprayEmitter.Rate = if totalSpeed > 3 then math.clamp(totalSpeed * 0.45, 5, 28) else 1
			end
		end
	end)
end

return VehicleController
