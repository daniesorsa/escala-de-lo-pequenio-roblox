--!strict
-- CharacterController.luau
-- El "Viajero Silencioso": atuendo minimalista contemplativo, bufanda física animada por cadena
-- elástica + Trail de alta resolución, gravedad independiente por mundo vía VectorForce local,
-- coyote time / jump buffer, pisadas contextuales y ocultamiento limpio en Modo Solitario.
-- Cumple 100% con Avatar Joint Upgrade (no modifica Motor6D.C0/C1 en rigs con AnimationConstraint).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CleanupStack = require(Shared:WaitForChild("CleanupStack"))
local Types = require(Shared:WaitForChild("Types"))
local WorldRegistry = require(Shared:WaitForChild("WorldRegistry"))

local CharacterController = {}

local localPlayer = Players.LocalPlayer
local charCleanup = CleanupStack.new()

local currentWorldConfig: Types.WorldConfig = WorldRegistry.getOrDefault(WorldRegistry.FIRST_WORLD_ID)
local isSprinting = false
local movementLocked = false
local vehicleMounted = false
local characterHiddenForPhoto = false
local soloModeEnabled = false
local verticalSwimInput = 0 -- -1..+1 (Ctrl/C .. Space) para flotabilidad subacuática 3D en Mundo 4
local underwaterSwimVelocity: LinearVelocity? = nil
local lowFrictionVelXZ = Vector3.zero

local BASE_WALK_SPEED = 15.5
local SPRINT_WALK_SPEED = 23.5
local COYOTE_TIME_SEC = 0.12
local JUMP_BUFFER_SEC = 0.12

local lastGroundedClock = 0
local lastJumpRequestClock = -10
local savedOriginalTransparencies: { [BasePart | Decal]: number } = {}

-- Nodos de simulación de la bufanda física (cadena de resorte suave en espacio mundo)
local scarfNodes: { Vector3 } = {}
local scarfVelocities: { Vector3 } = {}
local scarfSegmentParts: { Part } = {}
local SCARF_NODE_COUNT = 6
local SCARF_SEG_LENGTH = 0.85

local gravityForce: VectorForce? = nil
local footstepEmitter: ParticleEmitter? = nil
local stepAccumDist = 0
local lastStepPos: Vector3? = nil

local function styleFootstepEmitter(emitter: ParticleEmitter, style: Types.FootstepStyle): ()
	if style == "Metal" then
		emitter.Color = ColorSequence.new(Color3.fromHex("#f2c49b"), Color3.fromHex("#8f786b"))
		emitter.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.25),
			NumberSequenceKeypoint.new(1, 0.75),
		})
	elseif style == "Sand" then
		emitter.Color = ColorSequence.new(Color3.fromHex("#d49662"), Color3.fromHex("#8f5d38"))
		emitter.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.45),
			NumberSequenceKeypoint.new(1, 1.35),
		})
	elseif style == "Salt" then
		emitter.Color = ColorSequence.new(Color3.fromHex("#ffffff"), Color3.fromHex("#cfe0e8"))
		emitter.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.35),
			NumberSequenceKeypoint.new(1, 1.15),
		})
	elseif style == "Bubbles" then
		emitter.Color = ColorSequence.new(Color3.fromHex("#9cfaff"), Color3.fromHex("#4ec2d4"))
		emitter.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.22),
			NumberSequenceKeypoint.new(1, 0.55),
		})
	elseif style == "Ink" then
		emitter.Color = ColorSequence.new(Color3.fromHex("#1a1816"))
		emitter.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.28),
			NumberSequenceKeypoint.new(1, 0.8),
		})
	else
		emitter.Color = ColorSequence.new(Color3.fromHex("#f5dca6"), Color3.fromHex("#c9a36b"))
		emitter.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.3),
			NumberSequenceKeypoint.new(1, 0.9),
		})
	end
end

local function updateWalkSpeed(humanoid: Humanoid?): ()
	if humanoid == nil then
		return
	end
	if movementLocked then
		humanoid.WalkSpeed = 0
		humanoid.JumpPower = 0
		humanoid.UseJumpPower = true
	else
		humanoid.WalkSpeed = if isSprinting then SPRINT_WALK_SPEED else BASE_WALK_SPEED
		humanoid.UseJumpPower = true
		humanoid.JumpPower = 50
	end
end

local function updateGravityForce(character: Model?): ()
	if character == nil or gravityForce == nil then
		return
	end
	if vehicleMounted then
		gravityForce.Force = Vector3.zero
		return
	end
	local hrp = character:FindFirstChild("HumanoidRootPart")
	if hrp == nil or not hrp:IsA("BasePart") then
		return
	end

	local mass = hrp.AssemblyMass
	if currentWorldConfig.isUnderwater then
		-- En el Abismo (Mundo 4), neutralizamos casi toda la gravedad para flotabilidad subacuática libre 3D
		gravityForce.Force = Vector3.new(0, mass * Workspace.Gravity * 0.94, 0)
	else
		local upwardCounterForce = mass * Workspace.Gravity * (1 - currentWorldConfig.gravityScale)
		gravityForce.Force = Vector3.new(0, upwardCounterForce, 0)
	end
end

-- Viste al personaje con el manto/cuello y sombrero cónico minimalista del Viajero Silencioso + bufanda física
local function attachSilentTravelerAttire(character: Model): ()
	local hrp = character:WaitForChild("HumanoidRootPart", 8)
	local humanoid = character:WaitForChild("Humanoid", 8)
	if hrp == nil or not hrp:IsA("BasePart") or humanoid == nil or not humanoid:IsA("Humanoid") then
		return
	end

	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff

	local upperTorso = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
	local head = character:FindFirstChild("Head")

	local attireFolder = charCleanup:addInstance(Instance.new("Folder"))
	attireFolder.Name = "SilentTravelerAttire"
	attireFolder.Parent = character

	-- 1. VectorForce de gravedad local por mundo en HumanoidRootPart
	local rootAtt = charCleanup:addInstance(Instance.new("Attachment"))
	rootAtt.Name = "EscalaGravityAttachment"
	rootAtt.Parent = hrp

	local vf = charCleanup:addInstance(Instance.new("VectorForce"))
	vf.Name = "EscalaWorldGravityForce"
	vf.Attachment0 = rootAtt
	vf.RelativeTo = Enum.ActuatorRelativeTo.World
	vf.ApplyAtCenterOfMass = true
	vf.Parent = hrp
	gravityForce = vf

	local swimLv = charCleanup:addInstance(Instance.new("LinearVelocity"))
	swimLv.Name = "EscalaUnderwaterSwimVelocity"
	swimLv.Attachment0 = rootAtt
	swimLv.RelativeTo = Enum.ActuatorRelativeTo.World
	swimLv.VelocityConstraintMode = Enum.VelocityConstraintMode.Line
	swimLv.LineDirection = Vector3.yAxis
	swimLv.LineVelocity = 0
	swimLv.MaxForce = 0
	swimLv.Parent = hrp
	underwaterSwimVelocity = swimLv

	updateGravityForce(character)

	-- 2. Emisor de partículas sutiles en pisadas
	local footAtt = charCleanup:addInstance(Instance.new("Attachment"))
	footAtt.Name = "EscalaFootstepAttachment"
	footAtt.Position = Vector3.new(0, -2.7, 0)
	footAtt.Parent = hrp

	local emitter = charCleanup:addInstance(Instance.new("ParticleEmitter"))
	emitter.Name = "FootstepDust"
	emitter.Texture = "rbxasset://textures/particles/smoke_main.dds"
	emitter.Rate = 0
	emitter.Lifetime = NumberRange.new(0.45, 0.85)
	emitter.Speed = NumberRange.new(1.5, 3.8)
	emitter.SpreadAngle = Vector2.new(65, 65)
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.35),
		NumberSequenceKeypoint.new(1, 1),
	})
	styleFootstepEmitter(emitter, currentWorldConfig.footstepStyle)
	emitter.Parent = footAtt
	footstepEmitter = emitter

	-- 3. Esclavina / poncho estilizado alrededor de los hombros (soldado con WeldConstraint sin tocar joints del avatar)
	if upperTorso and upperTorso:IsA("BasePart") then
		local mantle = charCleanup:addInstance(Instance.new("Part"))
		mantle.Name = "TravelerMantle"
		mantle.Shape = Enum.PartType.Cylinder
		mantle.Size = Vector3.new(0.75, 2.55, 2.15)
		mantle.Color = Color3.fromHex("#c95238")
		mantle.Material = Enum.Material.Fabric
		mantle.CanCollide = false
		mantle.CanQuery = false
		mantle.Massless = true
		mantle.CFrame = upperTorso.CFrame * CFrame.new(0, 0.62, 0.05) * CFrame.Angles(0, 0, math.rad(90))
		mantle.Parent = attireFolder

		local weld = Instance.new("WeldConstraint")
		weld.Part0 = upperTorso
		weld.Part1 = mantle
		weld.Parent = mantle
	end

	-- 4. Sombrero cónico minimalista de viajero
	if head and head:IsA("BasePart") then
		local brim = charCleanup:addInstance(Instance.new("Part"))
		brim.Name = "TravelerBrim"
		brim.Shape = Enum.PartType.Cylinder
		brim.Size = Vector3.new(0.14, 2.75, 2.75)
		brim.Color = Color3.fromHex("#262933")
		brim.Material = Enum.Material.Fabric
		brim.CanCollide = false
		brim.CanQuery = false
		brim.Massless = true
		brim.CFrame = head.CFrame * CFrame.new(0, 0.94, 0) * CFrame.Angles(math.rad(-5), 0, math.rad(90))
		brim.Parent = attireFolder

		local weld = Instance.new("WeldConstraint")
		weld.Part0 = head
		weld.Part1 = brim
		weld.Parent = brim

		local crown = charCleanup:addInstance(Instance.new("Part"))
		crown.Name = "TravelerCrown"
		crown.Shape = Enum.PartType.Cylinder
		crown.Size = Vector3.new(0.42, 1.48, 1.48)
		crown.Color = Color3.fromHex("#2f3340")
		crown.Material = Enum.Material.Fabric
		crown.CanCollide = false
		crown.CanQuery = false
		crown.Massless = true
		crown.CFrame = head.CFrame * CFrame.new(0, 1.18, 0) * CFrame.Angles(math.rad(-5), 0, math.rad(90))
		crown.Parent = attireFolder

		local crownWeld = Instance.new("WeldConstraint")
		crownWeld.Part0 = head
		crownWeld.Part1 = crown
		crownWeld.Parent = crown
	end

	-- 5. Bufanda Física Animada (cadena de nodos elásticos + Trail fluido)
	table.clear(scarfNodes)
	table.clear(scarfVelocities)
	table.clear(scarfSegmentParts)

	local scarfContainer = charCleanup:addInstance(Instance.new("Folder"))
	scarfContainer.Name = "PhysicalScarfRig"
	scarfContainer.Parent = Workspace

	local anchorOrigin = hrp.Position + Vector3.new(0, 1.35, 0)
	for i = 1, SCARF_NODE_COUNT do
		local initPos = anchorOrigin + Vector3.new(0, 0, i * SCARF_SEG_LENGTH)
		table.insert(scarfNodes, initPos)
		table.insert(scarfVelocities, Vector3.zero)

		local seg = charCleanup:addInstance(Instance.new("Part"))
		seg.Name = "ScarfSegment_" .. tostring(i)
		seg.Size = Vector3.new(0.68 - (i * 0.06), 0.10, SCARF_SEG_LENGTH + 0.12)
		seg.Color = if i % 2 == 0 then Color3.fromHex("#e65a3e") else Color3.fromHex("#cf4a32")
		seg.Material = Enum.Material.Fabric
		seg.Anchored = true
		seg.CanCollide = false
		seg.CanQuery = false
		seg.CanTouch = false
		seg.CastShadow = false
		seg.CFrame = CFrame.new(initPos)
		seg.Parent = scarfContainer
		table.insert(scarfSegmentParts, seg)
	end

	-- Trail sedoso adicional anclado al último eslabón de la bufanda
	local tipPart = scarfSegmentParts[SCARF_NODE_COUNT]
	local tailA0 = Instance.new("Attachment")
	tailA0.Position = Vector3.new(-0.22, 0, 0)
	tailA0.Parent = tipPart
	local tailA1 = Instance.new("Attachment")
	tailA1.Position = Vector3.new(0.22, 0, 0)
	tailA1.Parent = tipPart

	local scarfTrail = Instance.new("Trail")
	scarfTrail.Attachment0 = tailA0
	scarfTrail.Attachment1 = tailA1
	scarfTrail.Lifetime = 0.38
	scarfTrail.MinLength = 0.05
	scarfTrail.FaceCamera = false
	scarfTrail.LightInfluence = 0.85
	scarfTrail.Color = ColorSequence.new(Color3.fromHex("#e65a3e"), Color3.fromHex("#f2b880"))
	scarfTrail.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.15),
		NumberSequenceKeypoint.new(1, 1),
	})
	scarfTrail.WidthScale = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(1, 0.3),
	})
	scarfTrail.Parent = tipPart

	updateWalkSpeed(humanoid)
end

local function applyOtherPlayersVisibility(): ()
	for _, other in ipairs(Players:GetPlayers()) do
		if other ~= localPlayer and other.Character ~= nil then
			for _, desc in ipairs(other.Character:GetDescendants()) do
				if desc:IsA("BasePart") or desc:IsA("Decal") then
					if desc.Name ~= "HumanoidRootPart" then
						desc.LocalTransparencyModifier = if soloModeEnabled then 1 else 0
					end
				end
			end
		end
	end
end

function CharacterController.applyWorldPhysics(worldId: string): ()
	currentWorldConfig = WorldRegistry.getOrDefault(worldId)
	updateGravityForce(localPlayer.Character)
	if footstepEmitter ~= nil then
		styleFootstepEmitter(footstepEmitter, currentWorldConfig.footstepStyle)
	end
end

function CharacterController.setSprinting(sprinting: boolean): ()
	isSprinting = sprinting
	local char = localPlayer.Character
	local hum = if char then char:FindFirstChildOfClass("Humanoid") else nil
	updateWalkSpeed(hum)
end

function CharacterController.isSprinting(): boolean
	return isSprinting
end

function CharacterController.setMovementLocked(locked: boolean): ()
	movementLocked = locked
	local char = localPlayer.Character
	local hum = if char then char:FindFirstChildOfClass("Humanoid") else nil
	updateWalkSpeed(hum)
end

function CharacterController.setCharacterHiddenForPhoto(hidden: boolean): ()
	if characterHiddenForPhoto == hidden then
		return
	end
	characterHiddenForPhoto = hidden

	local char = localPlayer.Character
	if char ~= nil then
		for _, desc in ipairs(char:GetDescendants()) do
			if (desc:IsA("BasePart") or desc:IsA("Decal")) and desc.Name ~= "HumanoidRootPart" then
				if hidden then
					savedOriginalTransparencies[desc] = desc.LocalTransparencyModifier
					desc.LocalTransparencyModifier = 1
				else
					desc.LocalTransparencyModifier = savedOriginalTransparencies[desc] or 0
				end
			end
		end
	end
	if not hidden then
		table.clear(savedOriginalTransparencies)
	end

	for _, seg in ipairs(scarfSegmentParts) do
		seg.LocalTransparencyModifier = if hidden then 1 else 0
	end
end

function CharacterController.setSoloMode(solo: boolean): ()
	soloModeEnabled = solo
	applyOtherPlayersVisibility()
end

function CharacterController.requestBufferedJump(): ()
	if movementLocked or vehicleMounted then
		return
	end
	lastJumpRequestClock = os.clock()
end

function CharacterController.setVehicleMounted(isMounted: boolean): ()
	vehicleMounted = isMounted
	updateGravityForce(localPlayer.Character)
	if underwaterSwimVelocity ~= nil and isMounted then
		underwaterSwimVelocity.MaxForce = 0
	end

	-- Ocultar también en cliente el atuendo y la bufanda del viajero mientras pilota el vehículo cerrado
	local char = localPlayer.Character
	if char ~= nil then
		for _, desc in ipairs(char:GetDescendants()) do
			if (desc:IsA("BasePart") or desc:IsA("Decal")) and desc.Name ~= "HumanoidRootPart" then
				desc.LocalTransparencyModifier = if (isMounted or characterHiddenForPhoto) then 1 else 0
			end
		end
	end
	for _, seg in ipairs(scarfSegmentParts) do
		seg.LocalTransparencyModifier = if (isMounted or characterHiddenForPhoto) then 1 else 0
	end
end

function CharacterController.setVerticalSwimInput(val: number): ()
	verticalSwimInput = math.clamp(val, -1, 1)
end

function CharacterController.getRootPart(): BasePart?
	local char = localPlayer.Character
	if char == nil then
		return nil
	end
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if hrp and hrp:IsA("BasePart") then
		return hrp
	end
	return nil
end

function CharacterController.init(): ()
	local function onCharacterAdded(character: Model): ()
		charCleanup:cleanup()
		gravityForce = nil
		footstepEmitter = nil
		lastStepPos = nil
		stepAccumDist = 0
		task.spawn(function()
			attachSilentTravelerAttire(character)
		end)
	end

	localPlayer.CharacterAdded:Connect(onCharacterAdded)
	if localPlayer.Character ~= nil then
		onCharacterAdded(localPlayer.Character)
	end

	RunService.RenderStepped:Connect(function(dt: number)
		local clampedDt = math.min(dt, 0.05)
		local char = localPlayer.Character
		if char == nil then
			return
		end

		local hrp = char:FindFirstChild("HumanoidRootPart")
		local hum = char:FindFirstChildOfClass("Humanoid")
		if hrp == nil or not hrp:IsA("BasePart") or hum == nil then
			return
		end

		-- Actualizar fuerza de gravedad local por si cambió la masa ensamblada
		updateGravityForce(char)

		-- Flotabilidad subacuática 3D sin ahogamiento (Mundo 4) e inercia suave en sal/hielo (Mundo 3)
		if underwaterSwimVelocity ~= nil then
			if currentWorldConfig.isUnderwater and not vehicleMounted and not movementLocked then
				underwaterSwimVelocity.MaxForce = hrp.AssemblyMass * 140
				local targetSwimY = if math.abs(verticalSwimInput) > 0.05 then (verticalSwimInput * 17) else -1.1
				underwaterSwimVelocity.LineVelocity = underwaterSwimVelocity.LineVelocity
					+ (targetSwimY - underwaterSwimVelocity.LineVelocity) * (1 - math.exp(-6 * clampedDt))
			else
				underwaterSwimVelocity.MaxForce = 0
			end
		end

		if currentWorldConfig.lowFrictionSurface and not vehicleMounted and not movementLocked and hum.FloorMaterial ~= Enum.Material.Air then
			local moveDir = hum.MoveDirection
			local desiredXZ = Vector3.new(moveDir.X, 0, moveDir.Z) * hum.WalkSpeed
			lowFrictionVelXZ = lowFrictionVelXZ:Lerp(desiredXZ, 1 - math.exp(-3.4 * clampedDt))
			if moveDir.Magnitude < 0.05 and lowFrictionVelXZ.Magnitude > 0.4 then
				hrp.AssemblyLinearVelocity = Vector3.new(lowFrictionVelXZ.X, hrp.AssemblyLinearVelocity.Y, lowFrictionVelXZ.Z)
			end
		else
			lowFrictionVelXZ = Vector3.zero
		end

		-- Coyote Time + Jump Buffer suave
		local now = os.clock()
		if hum.FloorMaterial ~= Enum.Material.Air then
			lastGroundedClock = now
		end
		if (now - lastJumpRequestClock) <= JUMP_BUFFER_SEC and (now - lastGroundedClock) <= COYOTE_TIME_SEC then
			lastJumpRequestClock = -10
			lastGroundedClock = -10
			hum:ChangeState(Enum.HumanoidStateType.Jumping)
		end

		-- Pisadas contextuales según distancia recorrida sobre suelo
		if footstepEmitter ~= nil and hum.FloorMaterial ~= Enum.Material.Air then
			local curPos = hrp.Position
			if lastStepPos ~= nil then
				local horiz = Vector3.new(curPos.X - lastStepPos.X, 0, curPos.Z - lastStepPos.Z).Magnitude
				stepAccumDist += horiz
				if stepAccumDist >= 4.4 then
					stepAccumDist = 0
					footstepEmitter:Emit(3)
				end
			end
			lastStepPos = curPos
		else
			lastStepPos = hrp.Position
		end

		-- Simulación física de la bufanda en el viento (cadena de nodos con brisa suave constante)
		if #scarfNodes == SCARF_NODE_COUNT then
			local upper = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso") or hrp
			local anchorCF = (upper :: BasePart).CFrame
			local neckPos = anchorCF.Position + anchorCF.UpVector * 0.72 - anchorCF.LookVector * 0.52
			scarfNodes[1] = neckPos
			scarfVelocities[1] = Vector3.zero

			local windTime = now * 1.9
			local breeze = (-anchorCF.LookVector * 5.5)
				+ Vector3.new(math.sin(windTime) * 2.6, 0.8 + math.cos(windTime * 1.3) * 0.9, math.cos(windTime * 0.8) * 2.2)

			for i = 2, SCARF_NODE_COUNT do
				local prev = scarfNodes[i - 1]
				local curr = scarfNodes[i]
				local vel = scarfVelocities[i]

				local gravityDrop = Vector3.new(0, -14 * currentWorldConfig.gravityScale, 0)
				vel = (vel + (breeze + gravityDrop) * clampedDt) * math.exp(-5.5 * clampedDt)
				local predicted = curr + vel * clampedDt

				local delta = predicted - prev
				local dist = delta.Magnitude
				local constrained = if dist > 0.001
					then prev + (delta / dist) * SCARF_SEG_LENGTH
					else prev - anchorCF.LookVector * SCARF_SEG_LENGTH

				scarfVelocities[i] = (constrained - curr) / math.max(clampedDt, 0.001)
				scarfNodes[i] = constrained
			end

			for i = 1, SCARF_NODE_COUNT do
				local pA = if i == 1 then neckPos else scarfNodes[i - 1]
				local pB = scarfNodes[i]
				local mid = (pA + pB) * 0.5
				local segPart = scarfSegmentParts[i]
				if segPart ~= nil and segPart.Parent ~= nil then
					if (pB - pA).Magnitude > 0.005 then
						segPart.CFrame = CFrame.lookAt(mid, pB)
					else
						segPart.CFrame = CFrame.new(mid)
					end
				end
			end
		end
	end)

	-- Refresco periódico ligero de visibilidad en Modo Solitario
	task.spawn(function()
		while true do
			task.wait(1.5)
			if soloModeEnabled then
				applyOtherPlayersVisibility()
			end
		end
	end)
end

return CharacterController
