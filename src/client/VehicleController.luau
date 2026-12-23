--!strict
-- VehicleController.luau
-- Sistema completo de invocación diegética [E] (materialización en 0.35s con partículas/luz)
-- y 4 motores físicos reales con Constraints (Hover 4-raycast, Glider aerodinámico,
-- Arctic Moto con derrape sobre sal y Bathyscaphe hidrodinámico 3D).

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

-- Entradas analógicas/digitales de conducción alimentadas por InputContext
local throttleInput = 0 -- -1..+1 (S..W)
local steerInput = 0 -- -1..+1 (A..D, -1 izq, +1 der)
local verticalInput = 0 -- -1..+1 (Ctrl/C..Space)
local boostActive = false

-- Estado cinemático y dinámico suavizado
local headingYaw = 0
local planarVelocity = Vector3.zero
local currentForwardSpeed = 0
local smoothedRollRad = 0
local smoothedPitchRad = 0

local function expLerp(curr: number, target: number, rate: number, dt: number): number
	return curr + (target - curr) * (1 - math.exp(-rate * dt))
end

-- Efecto diegético de materialización luminosa en 0.35s al invocar el vehículo
local function playMaterializationEffect(model: Model, accentColor: Color3): ()
	local chassis = model.PrimaryPart
	if chassis ~= nil then
		local flashPart = Instance.new("Part")
		flashPart.Name = "VehicleMaterializePulse"
		flashPart.Shape = Enum.PartType.Ball
		flashPart.Size = Vector3.new(1.5, 1.5, 1.5)
		flashPart.CFrame = chassis.CFrame
		flashPart.Color = accentColor
		flashPart.Material = Enum.Material.Neon
		flashPart.Transparency = 0.2
		flashPart.Anchored = true
		flashPart.CanCollide = false
		flashPart.CanQuery = false
		flashPart.CastShadow = false
		flashPart.Parent = Workspace

		local tw = TweenService:Create(flashPart, TweenInfo.new(0.35, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
			Size = Vector3.new(12.5, 12.5, 12.5),
			Transparency = 1,
		})
		tw:Play()
		tw.Completed:Connect(function()
			flashPart:Destroy()
		end)
	end

	for _, desc in ipairs(model:GetDescendants()) do
		if desc:IsA("BasePart") and desc.Transparency < 0.95 then
			local finalTrans = desc.Transparency
			desc.Transparency = math.min(0.92, finalTrans + 0.65)
			TweenService:Create(desc, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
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
	planarVelocity = Vector3.zero
	currentForwardSpeed = 0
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
	return mounted and boostActive and math.abs(currentForwardSpeed) > 12
end

function VehicleController.getSpeedRatio(): number
	if not mounted or currentWorldConfig.vehicle.maxSpeed <= 0 then
		return 0
	end
	return math.clamp(math.abs(currentForwardSpeed) / currentWorldConfig.vehicle.boostSpeed, 0, 1)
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
	planarVelocity = Vector3.zero
	currentForwardSpeed = if currentWorldConfig.vehicle.archetype == "Glider" then 24 else 0

	local arch = currentWorldConfig.vehicle.archetype
	if arch == "Hover" or arch == "Moto" then
		lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
		lv.PrimaryTangentAxis = Vector3.xAxis
		lv.SecondaryTangentAxis = Vector3.zAxis
		lv.PlaneVelocity = Vector2.zero
		lv.MaxForce = chassis.AssemblyMass * 420
	else
		lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
		lv.VectorVelocity = Vector3.zero
		lv.MaxForce = chassis.AssemblyMass * 360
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

		if model == nil or model.Parent == nil or chassis == nil or chassis.Parent == nil or vf == nil or lv == nil or ao == nil then
			clearLocalRefs()
			return
		end

		local clampedDt = math.min(dt, 0.05)
		local spec = currentWorldConfig.vehicle
		local mass = chassis.AssemblyMass
		local topSpeed = if boostActive then spec.boostSpeed else spec.maxSpeed

		-- Parámetros de raycast excluyendo personaje, vehículo activo y horizonte cliente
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

		-- Giro suave de rumbo
		headingYaw -= steerInput * spec.turnSpeed * clampedDt
		local headingRot = CFrame.Angles(0, headingYaw, 0)
		local forwardDir = headingRot.LookVector
		local rightDir = headingRot.RightVector

		if spec.archetype == "Hover" then
			-- 1. HOVER / SKIMMER: 4 raycasts en las esquinas con resorte-amortiguador real
			local cornerOffsets = {
				Vector3.new(-1.4, 0, -2.8),
				Vector3.new(1.4, 0, -2.8),
				Vector3.new(-1.4, 0, 2.8),
				Vector3.new(1.4, 0, 2.8),
			}
			local rayRange = spec.hoverHeight * 2.8
			local hitCount = 0
			local sumDist = 0
			local frontDist = spec.hoverHeight
			local rearDist = spec.hoverHeight

			for idx, localCorner in ipairs(cornerOffsets) do
				local worldOrigin = chassis.CFrame:PointToWorldSpace(localCorner)
				local hit = Workspace:Raycast(worldOrigin, Vector3.new(0, -rayRange, 0), rayParams)
				if hit ~= nil then
					local d = (worldOrigin - hit.Position).Magnitude
					hitCount += 1
					sumDist += d
					if idx <= 2 then
						frontDist = (frontDist + d) * 0.5
					else
						rearDist = (rearDist + d) * 0.5
					end
				end
			end

			if hitCount > 0 then
				local avgDist = sumDist / hitCount
				local compression = spec.hoverHeight - avgDist
				local velY = chassis.AssemblyLinearVelocity.Y
				local springAccel = (compression * 72) - (velY * 15)
				local totalUpAccel = Workspace.Gravity + math.clamp(springAccel, -Workspace.Gravity * 0.85, Workspace.Gravity * 2.5)
				vf.Force = Vector3.new(0, mass * totalUpAccel, 0)
			else
				-- En caída libre respeta la gravedad propia del mundo
				vf.Force = Vector3.new(0, mass * Workspace.Gravity * (1 - currentWorldConfig.gravityScale), 0)
			end

			local targetSpeed = throttleInput * topSpeed
			currentForwardSpeed = expLerp(currentForwardSpeed, targetSpeed, if math.abs(throttleInput) > 0.05 then 4.8 else 2.6, clampedDt)
			planarVelocity = planarVelocity:Lerp(forwardDir * currentForwardSpeed, 1 - math.exp(-7.5 * clampedDt))

			lv.MaxForce = mass * 450
			lv.PlaneVelocity = Vector2.new(planarVelocity.X, planarVelocity.Z)

			local slopePitch = math.clamp((rearDist - frontDist) * 0.16, -0.32, 0.32)
			local targetRoll = -steerInput * math.clamp(math.abs(currentForwardSpeed) / spec.maxSpeed, 0.2, 1) * math.rad(21)
			smoothedRollRad = expLerp(smoothedRollRad, targetRoll, 8, clampedDt)
			smoothedPitchRad = expLerp(smoothedPitchRad, slopePitch, 7, clampedDt)
			ao.CFrame = CFrame.new(chassis.Position) * CFrame.fromEulerAnglesYXZ(smoothedPitchRad, headingYaw, smoothedRollRad)

		elseif spec.archetype == "Moto" then
			-- 2. ARCTIC MOTO: Suspensión de 2 ejes + derrape controlado de baja fricción sobre la sal + inclinación pronunciada
			local axleOffsets = { Vector3.new(0, 0, -2.45), Vector3.new(0, 0, 2.35) }
			local rayRange = spec.hoverHeight * 2.8
			local hitCount = 0
			local sumDist = 0

			for _, axle in ipairs(axleOffsets) do
				local worldOrigin = chassis.CFrame:PointToWorldSpace(axle)
				local hit = Workspace:Raycast(worldOrigin, Vector3.new(0, -rayRange, 0), rayParams)
				if hit ~= nil then
					hitCount += 1
					sumDist += (worldOrigin - hit.Position).Magnitude
				end
			end

			if hitCount > 0 then
				local avgDist = sumDist / hitCount
				local compression = spec.hoverHeight - avgDist
				local velY = chassis.AssemblyLinearVelocity.Y
				local springAccel = (compression * 82) - (velY * 16)
				vf.Force = Vector3.new(0, mass * (Workspace.Gravity + math.clamp(springAccel, -Workspace.Gravity * 0.9, Workspace.Gravity * 2.8)), 0)
			else
				vf.Force = Vector3.new(0, mass * Workspace.Gravity * (1 - currentWorldConfig.gravityScale), 0)
			end

			local targetSpeed = throttleInput * topSpeed
			currentForwardSpeed = expLerp(currentForwardSpeed, targetSpeed, if math.abs(throttleInput) > 0.05 then 5.2 else 1.8, clampedDt)

			-- Descomposición longitudinal + derrape lateral de baja fricción sobre el salar
			local lateralSlip = rightDir * planarVelocity:Dot(rightDir)
			local retainedSlip = lateralSlip * math.exp(-2.8 * clampedDt)
			planarVelocity = (forwardDir * currentForwardSpeed) + retainedSlip

			lv.MaxForce = mass * 480
			lv.PlaneVelocity = Vector2.new(planarVelocity.X, planarVelocity.Z)

			local speedNorm = math.clamp(planarVelocity.Magnitude / spec.maxSpeed, 0, 1)
			local targetRoll = -steerInput * speedNorm * math.rad(33)
			smoothedRollRad = expLerp(smoothedRollRad, targetRoll, 9, clampedDt)
			ao.CFrame = CFrame.new(chassis.Position) * CFrame.fromEulerAnglesYXZ(0, headingYaw, smoothedRollRad)

			if activeSprayEmitter ~= nil then
				local driftFactor = math.abs(retainedSlip.Magnitude)
				activeSprayEmitter.Rate = if hitCount > 0 and planarVelocity.Magnitude > 6
					then math.clamp(planarVelocity.Magnitude * 0.45 + driftFactor * 1.4, 8, 48)
					else 0
			end

		elseif spec.archetype == "Glider" then
			-- 3. GLIDERS (W2 Planeador Orbital, W5 Ala Delta Mecánica con Térmicas, W8 Planeador Delta)
			vf.Force = Vector3.new(0, mass * Workspace.Gravity, 0) -- Sustentación total gestionada en VectorVelocity

			local minCruise = if throttleInput < -0.2 then 12 else 28
			local desiredAirspeed = if throttleInput >= 0
				then minCruise + (topSpeed - minCruise) * math.max(throttleInput, if boostActive then 1 else 0.35)
				else minCruise
			currentForwardSpeed = expLerp(currentForwardSpeed, desiredAirspeed, 3.4, clampedDt)

			local liftRatio = math.clamp(currentForwardSpeed / spec.maxSpeed, 0, 1.2)
			local naturalSink = -5.2 * currentWorldConfig.gravityScale * (1.25 - 0.55 * liftRatio)
			local climbRate = naturalSink + (verticalInput * 18)

			if checkInsideThermalColumn(chassis.Position) then
				climbRate += 28
			end

			-- Colchón de efecto suelo para no estrellarse contra las dunas
			local groundHit = Workspace:Raycast(chassis.Position, Vector3.new(0, -(spec.hoverHeight + 2.5), 0), rayParams)
			if groundHit ~= nil then
				local d = (chassis.Position - groundHit.Position).Magnitude
				if d < spec.hoverHeight and climbRate < 0 then
					climbRate = (spec.hoverHeight - d) * 6.5
				end
			end

			local vel3D = (forwardDir * currentForwardSpeed) + Vector3.new(0, climbRate, 0)
			lv.MaxForce = mass * 380
			lv.VectorVelocity = vel3D

			local targetRoll = -steerInput * math.rad(30)
			local targetPitch = math.clamp(climbRate / 38, -0.42, 0.42)
			smoothedRollRad = expLerp(smoothedRollRad, targetRoll, 7, clampedDt)
			smoothedPitchRad = expLerp(smoothedPitchRad, targetPitch, 5.5, clampedDt)
			ao.CFrame = CFrame.new(chassis.Position) * CFrame.fromEulerAnglesYXZ(smoothedPitchRad, headingYaw, smoothedRollRad)

		elseif spec.archetype == "Submarine" then
			-- 4. BATHYSCAPHE (Mundo 4): Empuje omnidireccional 3D + amortiguación hidrodinámica + flotabilidad neutra
			vf.Force = Vector3.new(0, mass * Workspace.Gravity, 0)

			local targetFwd = throttleInput * topSpeed
			currentForwardSpeed = expLerp(currentForwardSpeed, targetFwd, 3.6, clampedDt)
			local verticalVel = expLerp(chassis.AssemblyLinearVelocity.Y, verticalInput * 24, 4.5, clampedDt)

			local targetPitch = math.clamp(verticalVel / 48, -0.34, 0.34) - (throttleInput * 0.05)
			local targetRoll = -steerInput * math.rad(16)
			smoothedPitchRad = expLerp(smoothedPitchRad, targetPitch, 5.5, clampedDt)
			smoothedRollRad = expLerp(smoothedRollRad, targetRoll, 6.5, clampedDt)

			local orientRot = CFrame.fromEulerAnglesYXZ(smoothedPitchRad, headingYaw, smoothedRollRad)
			local swimVel = (orientRot.LookVector * currentForwardSpeed) + Vector3.new(0, verticalVel, 0)

			lv.MaxForce = mass * 420
			lv.VectorVelocity = swimVel
			ao.CFrame = CFrame.new(chassis.Position) * orientRot

			if activeSprayEmitter ~= nil then
				local totalSpeed = swimVel.Magnitude
				activeSprayEmitter.Rate = if totalSpeed > 3 then math.clamp(totalSpeed * 0.55, 6, 36) else 2
			end
		end
	end)
end

return VehicleController
