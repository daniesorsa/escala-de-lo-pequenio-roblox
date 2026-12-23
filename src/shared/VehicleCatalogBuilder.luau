--!strict
-- VehicleCatalogBuilder.luau
-- Construye los modelos 3D multi-pieza estilizados de los vehículos de cada mundo
-- (con gancho limpio a AssetConfig) e instala los Constraints físicos reales
-- (VectorForce, LinearVelocity, AlignOrientation) controlados con NetworkOwnership del jugador.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AssetConfig = require(Shared:WaitForChild("AssetConfig"))
local Types = require(Shared:WaitForChild("Types"))

local VehicleCatalogBuilder = {}

local function addSubPart(
	parentModel: Model,
	chassis: BasePart,
	name: string,
	shape: Enum.PartType,
	size: Vector3,
	offsetCF: CFrame,
	color: Color3,
	material: Enum.Material,
	transparency: number?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = shape
	p.Size = size
	p.Color = color
	p.Material = material
	p.Transparency = transparency or 0
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Anchored = false
	p.CanCollide = false
	p.CanQuery = false
	p.Massless = true
	p.CFrame = chassis.CFrame * offsetCF
	p.Parent = parentModel

	local weld = Instance.new("WeldConstraint")
	weld.Part0 = chassis
	weld.Part1 = p
	weld.Parent = p
	return p
end

local function addDualTrail(
	parentPart: BasePart,
	offsetLeft: Vector3,
	offsetRight: Vector3,
	c1: Color3,
	c2: Color3,
	lifetime: number,
	width: number
): Trail
	local a0 = Instance.new("Attachment")
	a0.Name = "TrailLeft"
	a0.Position = offsetLeft
	a0.Parent = parentPart

	local a1 = Instance.new("Attachment")
	a1.Name = "TrailRight"
	a1.Position = offsetRight
	a1.Parent = parentPart

	local tr = Instance.new("Trail")
	tr.Name = "EngineTrail"
	tr.Attachment0 = a0
	tr.Attachment1 = a1
	tr.Color = ColorSequence.new(c1, c2)
	tr.Lifetime = lifetime
	tr.MinLength = 0.08
	tr.LightEmission = 0.75
	tr.FaceCamera = false
	tr.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.15),
		NumberSequenceKeypoint.new(0.7, 0.55),
		NumberSequenceKeypoint.new(1, 1),
	})
	tr.WidthScale = NumberSequence.new({
		NumberSequenceKeypoint.new(0, width),
		NumberSequenceKeypoint.new(1, 0.15),
	})
	tr.Parent = parentPart
	return tr
end

local function installPhysicsConstraints(chassis: BasePart): ()
	local centerAtt = Instance.new("Attachment")
	centerAtt.Name = "PhysicsCenterAttachment"
	centerAtt.Parent = chassis

	-- 1. VectorForce: suspensión por raycast / sustentación aerodinámica / flotabilidad 3D
	local vf = Instance.new("VectorForce")
	vf.Name = "SuspensionVectorForce"
	vf.Attachment0 = centerAtt
	vf.RelativeTo = Enum.ActuatorRelativeTo.World
	vf.ApplyAtCenterOfMass = true
	vf.Force = Vector3.zero
	vf.Parent = chassis

	-- 2. LinearVelocity: propulsión horizontal (Planar en vehículos de suelo/planeo) o Vector 3D (Submarino)
	local lv = Instance.new("LinearVelocity")
	lv.Name = "DriveLinearVelocity"
	lv.Attachment0 = centerAtt
	lv.RelativeTo = Enum.ActuatorRelativeTo.World
	lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Line
	lv.MaxForce = 0
	lv.Parent = chassis

	-- 3. AlignOrientation: balanceo suave en curvas, cabeceo y estabilidad giroscópica
	local ao = Instance.new("AlignOrientation")
	ao.Name = "AttitudeAlignOrientation"
	ao.Mode = Enum.OrientationAlignmentMode.OneAttachment
	ao.Attachment0 = centerAtt
	ao.MaxTorque = 450000
	ao.Responsiveness = 18
	ao.CFrame = chassis.CFrame
	ao.Parent = chassis
end

function VehicleCatalogBuilder.buildVehicleModel(worldConfig: Types.WorldConfig, spawnCF: CFrame): Model
	local spec = worldConfig.vehicle
	local custom = AssetConfig.resolveCustomModel("Vehicles", spec.id)
	if custom ~= nil and custom.PrimaryPart ~= nil then
		custom:PivotTo(spawnCF)
		local prim = custom.PrimaryPart :: BasePart
		prim.Anchored = false
		installPhysicsConstraints(prim)
		return custom
	end

	local model = Instance.new("Model")
	model.Name = "Vehicle_" .. spec.id

	local chassis = Instance.new("Part")
	chassis.Name = "Chassis"
	chassis.Size = Vector3.new(3.4, 1.3, 7.6)
	chassis.CFrame = spawnCF
	chassis.Color = spec.primaryColor
	chassis.Material = Enum.Material.Metal
	chassis.TopSurface = Enum.SurfaceType.Smooth
	chassis.BottomSurface = Enum.SurfaceType.Smooth
	chassis.Anchored = false
	chassis.CanCollide = true
	chassis.CustomPhysicalProperties = PhysicalProperties.new(1.2, 0.15, 0.05, 1, 1)
	chassis.Parent = model
	model.PrimaryPart = chassis

	-- Punto donde se sienta/acopla el Viajero Silencioso
	local seatAtt = Instance.new("Attachment")
	seatAtt.Name = "PilotSeatAttachment"
	seatAtt.Position = Vector3.new(0, 1.65, 0.35)
	seatAtt.Parent = chassis

	if spec.archetype == "Hover" then
		-- Aeromoto / Aero-Deslizador / Deslizador de Tinta
		addSubPart(model, chassis, "NoseFairing", Enum.PartType.Block, Vector3.new(2.2, 0.85, 3.4), CFrame.new(0, 0.2, -3.6) * CFrame.Angles(math.rad(10), 0, 0), spec.primaryColor, Enum.Material.SmoothPlastic, nil)
		addSubPart(model, chassis, "AccentTrim", Enum.PartType.Block, Vector3.new(2.5, 0.26, 6.8), CFrame.new(0, 0.42, -0.4), spec.accentColor, Enum.Material.SmoothPlastic, nil)
		addSubPart(model, chassis, "Handlebar", Enum.PartType.Cylinder, Vector3.new(2.4, 0.22, 0.22), CFrame.new(0, 1.35, -1.35) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromHex("#d9aa55"), Enum.Material.Metal, nil)

		for _, side in ipairs({ -1, 1 }) do
			local pod = addSubPart(
				model,
				chassis,
				if side < 0 then "LeftThrusterPod" else "RightThrusterPod",
				Enum.PartType.Cylinder,
				Vector3.new(3.6, 1.05, 1.05),
				CFrame.new(side * 1.85, -0.1, 1.4) * CFrame.Angles(0, math.rad(90), 0),
				spec.primaryColor,
				Enum.Material.Metal,
				nil
			)
			addSubPart(
				model,
				chassis,
				"ThrusterGlow_" .. tostring(side),
				Enum.PartType.Cylinder,
				Vector3.new(0.25, 0.82, 0.82),
				CFrame.new(side * 1.85, -0.1, 3.22) * CFrame.Angles(0, math.rad(90), 0),
				spec.accentColor,
				Enum.Material.Neon,
				nil
			)
			addDualTrail(pod, Vector3.new(-1.7, 0, -0.25), Vector3.new(-1.7, 0, 0.25), spec.accentColor, Color3.fromHex("#ffd199"), 0.55, 1.0)
		end

	elseif spec.archetype == "Glider" then
		-- Planeador Orbital (W2) / Ala Delta Mecánica (W5) / Planeador Delta (W8)
		chassis.Size = Vector3.new(2.2, 0.7, 5.8)
		chassis.CanCollide = false
		seatAtt.Position = Vector3.new(0, -1.35, 0.2)

		-- Quilla dorsal central
		addSubPart(model, chassis, "SpineKeel", Enum.PartType.Block, Vector3.new(0.45, 0.45, 7.6), CFrame.new(0, 0.35, 0), spec.accentColor, Enum.Material.Metal, nil)

		-- Alas delta barridas a babor y estribor
		for _, side in ipairs({ -1, 1 }) do
			local wing = addSubPart(
				model,
				chassis,
				if side < 0 then "LeftDeltaWing" else "RightDeltaWing",
				Enum.PartType.Block,
				Vector3.new(7.4, 0.16, 4.4),
				CFrame.new(side * 4.1, 0.3, 0.4) * CFrame.Angles(0, math.rad(side * -18), math.rad(side * 5)),
				spec.primaryColor,
				Enum.Material.Fabric,
				0.06
			)
			addSubPart(
				model,
				chassis,
				"WingLeadingSpar_" .. tostring(side),
				Enum.PartType.Block,
				Vector3.new(7.6, 0.22, 0.35),
				CFrame.new(side * 4.1, 0.34, -1.65) * CFrame.Angles(0, math.rad(side * -18), math.rad(side * 5)),
				spec.accentColor,
				Enum.Material.Metal,
				nil
			)
			addDualTrail(
				wing,
				Vector3.new(side * 3.5, 0, -0.2),
				Vector3.new(side * 3.5, 0, 0.2),
				spec.accentColor,
				spec.primaryColor,
				0.85,
				0.8
			)
		end

		-- Barra de agarre del piloto
		addSubPart(model, chassis, "ControlBar", Enum.PartType.Cylinder, Vector3.new(3.2, 0.18, 0.18), CFrame.new(0, -0.85, -1.1) * CFrame.Angles(0, 0, math.rad(90)), spec.accentColor, Enum.Material.Metal, nil)

	elseif spec.archetype == "Moto" then
		-- Moto Todoterreno Ártica (Mundo 3)
		chassis.Size = Vector3.new(2.2, 1.4, 6.8)
		seatAtt.Position = Vector3.new(0, 1.55, 0.25)

		addSubPart(model, chassis, "FuelTank", Enum.PartType.Block, Vector3.new(1.5, 1.1, 2.5), CFrame.new(0, 0.75, -0.8), spec.accentColor, Enum.Material.Metal, nil)
		addSubPart(model, chassis, "FrontCowling", Enum.PartType.Block, Vector3.new(1.4, 1.3, 1.4), CFrame.new(0, 0.85, -2.5) * CFrame.Angles(math.rad(-14), 0, 0), spec.primaryColor, Enum.Material.Metal, nil)
		addSubPart(model, chassis, "RearCargoRack", Enum.PartType.Block, Vector3.new(1.7, 0.35, 1.8), CFrame.new(0, 0.72, 2.2), Color3.fromHex("#373d45"), Enum.Material.Metal, nil)

		-- Ruedas todoterreno gruesas
		for _, zOff in ipairs({ -2.45, 2.35 }) do
			addSubPart(
				model,
				chassis,
				if zOff < 0 then "FrontTire" else "RearTire",
				Enum.PartType.Cylinder,
				Vector3.new(0.85, 2.35, 2.35),
				CFrame.new(0, -0.55, zOff),
				Color3.fromHex("#1e2126"),
				Enum.Material.Slate,
				nil
			)
		end

		-- Faro frontal cálido potente
		local headlamp = addSubPart(model, chassis, "ArcticHeadlamp", Enum.PartType.Cylinder, Vector3.new(0.25, 0.75, 0.75), CFrame.new(0, 0.95, -3.22) * CFrame.Angles(0, math.rad(90), 0), Color3.fromHex("#ffd58a"), Enum.Material.Neon, nil)
		local spot = Instance.new("SpotLight")
		spot.Color = Color3.fromHex("#ffd58a")
		spot.Brightness = 2.6
		spot.Range = 56
		spot.Angle = 52
		spot.Face = Enum.NormalId.Right
		spot.Shadows = true
		spot.Parent = headlamp

		-- Emisor de nieve/sal en rueda trasera (controlado en velocidad por VehicleController)
		local sprayPart = addSubPart(model, chassis, "SaltSprayAnchor", Enum.PartType.Block, Vector3.new(0.3, 0.3, 0.3), CFrame.new(0, -1.1, 2.8), spec.primaryColor, Enum.Material.SmoothPlastic, 1)
		local spray = Instance.new("ParticleEmitter")
		spray.Name = "WheelSprayEmitter"
		spray.Texture = "rbxasset://textures/particles/smoke_main.dds"
		spray.Color = ColorSequence.new(Color3.fromHex("#ffffff"), Color3.fromHex("#cfe0e8"))
		spray.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.45),
			NumberSequenceKeypoint.new(1, 1.85),
		})
		spray.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.3),
			NumberSequenceKeypoint.new(1, 1),
		})
		spray.Lifetime = NumberRange.new(0.45, 0.85)
		spray.Speed = NumberRange.new(5, 11)
		spray.SpreadAngle = Vector2.new(35, 25)
		spray.Rate = 0
		spray.Parent = sprayPart

	elseif spec.archetype == "Submarine" then
		-- Batiscafo / Deslizador Submarino Ágil (Mundo 4)
		chassis.Size = Vector3.new(4.6, 3.8, 7.2)
		chassis.Transparency = 1
		seatAtt.Position = Vector3.new(0, 0.4, -0.35)

		addSubPart(model, chassis, "PressureHull", Enum.PartType.Ball, Vector3.new(4.8, 4.2, 6.6), CFrame.new(0, 0.15, 0.2), spec.primaryColor, Enum.Material.Metal, nil)
		addSubPart(model, chassis, "ObservationDome", Enum.PartType.Ball, Vector3.new(3.9, 3.5, 3.9), CFrame.new(0, 0.35, -1.9), Color3.fromHex("#9ef7ff"), Enum.Material.Glass, 0.55)
		addSubPart(model, chassis, "DorsalFin", Enum.PartType.Block, Vector3.new(0.45, 1.6, 2.8), CFrame.new(0, 2.2, 1.4), spec.primaryColor, Enum.Material.Metal, nil)

		-- Hélice trasera de latón (animada en RenderStepped por nombre "PropellerRotor")
		addSubPart(model, chassis, "PropellerShroud", Enum.PartType.Cylinder, Vector3.new(0.9, 2.1, 2.1), CFrame.new(0, 0.1, 3.65) * CFrame.Angles(0, math.rad(90), 0), Color3.fromHex("#283845"), Enum.Material.Metal, nil)
		addSubPart(model, chassis, "PropellerRotor", Enum.PartType.Block, Vector3.new(1.75, 0.28, 0.22), CFrame.new(0, 0.1, 3.72), Color3.fromHex("#d9aa55"), Enum.Material.Metal, nil)

		-- Burbujas de propulsión
		local propAnchor = addSubPart(model, chassis, "BubbleExhaust", Enum.PartType.Block, Vector3.new(0.3, 0.3, 0.3), CFrame.new(0, 0.1, 4.0), spec.accentColor, Enum.Material.SmoothPlastic, 1)
		local bubbles = Instance.new("ParticleEmitter")
		bubbles.Name = "WheelSprayEmitter"
		bubbles.Texture = "rbxasset://textures/particles/smoke_main.dds"
		bubbles.Color = ColorSequence.new(Color3.fromHex("#b8fcff"), Color3.fromHex("#4ef7f0"))
		bubbles.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.25),
			NumberSequenceKeypoint.new(1, 0.85),
		})
		bubbles.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.25),
			NumberSequenceKeypoint.new(1, 1),
		})
		bubbles.Lifetime = NumberRange.new(0.7, 1.3)
		bubbles.Speed = NumberRange.new(3, 8)
		bubbles.Acceleration = Vector3.new(0, 7, 0)
		bubbles.Rate = 0
		bubbles.Parent = propAnchor

		-- Foco frontal volumétrico potente (SpotLight + Cono Beam)
		local bowLamp = addSubPart(model, chassis, "AbyssSpotlight", Enum.PartType.Cylinder, Vector3.new(0.3, 0.9, 0.9), CFrame.new(0, -0.75, -3.5) * CFrame.Angles(0, math.rad(90), 0), Color3.fromHex("#fff1c2"), Enum.Material.Neon, nil)
		local spot = Instance.new("SpotLight")
		spot.Color = Color3.fromHex("#ffe6a3")
		spot.Brightness = 3.8
		spot.Range = 60
		spot.Angle = 56
		spot.Face = Enum.NormalId.Right
		spot.Shadows = true
		spot.Parent = bowLamp

		local beamTarget = addSubPart(model, chassis, "SpotlightConeEnd", Enum.PartType.Block, Vector3.new(0.2, 0.2, 0.2), CFrame.new(0, -2.4, -36), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, 1)
		local a0 = Instance.new("Attachment")
		a0.Parent = bowLamp
		local a1 = Instance.new("Attachment")
		a1.Parent = beamTarget

		local lightCone = Instance.new("Beam")
		lightCone.Name = "VolumetricLightCone"
		lightCone.Attachment0 = a0
		lightCone.Attachment1 = a1
		lightCone.Color = ColorSequence.new(Color3.fromHex("#ffe6a8"), Color3.fromHex("#4ef7f0"))
		lightCone.Width0 = 0.85
		lightCone.Width1 = 18.5
		lightCone.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.62),
			NumberSequenceKeypoint.new(0.6, 0.85),
			NumberSequenceKeypoint.new(1, 1),
		})
		lightCone.FaceCamera = true
		lightCone.LightEmission = 0.8
		lightCone.LightInfluence = 0
		lightCone.Parent = bowLamp
	end

	installPhysicsConstraints(chassis)
	return model
end

return VehicleCatalogBuilder
