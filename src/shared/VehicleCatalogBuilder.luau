--!strict
-- VehicleCatalogBuilder.luau
-- Construye los modelos 3D multi-pieza estilizados de los vehículos con cabina cerrada
-- (el viajero desaparece limpiamente dentro del vehículo, cero fusión de avatares R15),
-- materiales PBR naturales sin brillos Neon artificiales y chasis físico esférico sin fricción
-- que jamás se atasca en rampas, dunas o bordes.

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

local function addSubtleTrail(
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
	tr.MinLength = 0.1
	tr.LightEmission = 0.18
	tr.LightInfluence = 0.65
	tr.FaceCamera = false
	tr.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.42),
		NumberSequenceKeypoint.new(0.65, 0.72),
		NumberSequenceKeypoint.new(1, 1),
	})
	tr.WidthScale = NumberSequence.new({
		NumberSequenceKeypoint.new(0, width),
		NumberSequenceKeypoint.new(1, 0.12),
	})
	tr.Parent = parentPart
	return tr
end

local function installPhysicsConstraints(chassis: BasePart): ()
	local centerAtt = Instance.new("Attachment")
	centerAtt.Name = "PhysicsCenterAttachment"
	centerAtt.Parent = chassis

	local vf = Instance.new("VectorForce")
	vf.Name = "SuspensionVectorForce"
	vf.Attachment0 = centerAtt
	vf.RelativeTo = Enum.ActuatorRelativeTo.World
	vf.ApplyAtCenterOfMass = true
	vf.Force = Vector3.zero
	vf.Parent = chassis

	local lv = Instance.new("LinearVelocity")
	lv.Name = "DriveLinearVelocity"
	lv.Attachment0 = centerAtt
	lv.RelativeTo = Enum.ActuatorRelativeTo.World
	lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Line
	lv.MaxForce = 0
	lv.Parent = chassis

	local ao = Instance.new("AlignOrientation")
	ao.Name = "AttitudeAlignOrientation"
	ao.Mode = Enum.OrientationAlignmentMode.OneAttachment
	ao.Attachment0 = centerAtt
	ao.MaxTorque = 850000
	ao.Responsiveness = 26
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

	-- Núcleo físico esférico invisible con cero fricción y cero rebote: desliza sobre cualquier desnivel sin trabarse.
	local chassis = Instance.new("Part")
	chassis.Name = "Chassis"
	chassis.Shape = Enum.PartType.Ball
	chassis.Size = Vector3.new(3.0, 3.0, 3.0)
	chassis.CFrame = spawnCF
	chassis.Color = spec.primaryColor
	chassis.Material = Enum.Material.SmoothPlastic
	chassis.Transparency = 1
	chassis.TopSurface = Enum.SurfaceType.Smooth
	chassis.BottomSurface = Enum.SurfaceType.Smooth
	chassis.Anchored = false
	chassis.CanCollide = (spec.archetype ~= "Glider")
	chassis.CustomPhysicalProperties = PhysicalProperties.new(1.4, 0.01, 0.0, 100, 100)
	chassis.Parent = model
	model.PrimaryPart = chassis

	local seatAtt = Instance.new("Attachment")
	seatAtt.Name = "PilotSeatAttachment"
	seatAtt.Position = Vector3.new(0, 0, 0)
	seatAtt.Parent = chassis

	if spec.archetype == "Hover" then
		-- Aeromoto cerrada estilo Sable: carenado aerodinámico + cúpula oscura donde viaja el piloto
		addSubPart(model, chassis, "MainHullBody", Enum.PartType.Block, Vector3.new(2.8, 1.05, 7.6), CFrame.new(0, 0, 0), spec.primaryColor, Enum.Material.Metal, nil)
		addSubPart(model, chassis, "NoseProtrusion", Enum.PartType.Block, Vector3.new(1.9, 0.72, 3.6), CFrame.new(0, 0.08, -4.2) * CFrame.Angles(math.rad(7), 0, 0), spec.primaryColor, Enum.Material.Metal, nil)
		addSubPart(model, chassis, "AccentStripe", Enum.PartType.Block, Vector3.new(2.1, 0.22, 8.2), CFrame.new(0, 0.48, -0.8), spec.accentColor, Enum.Material.SmoothPlastic, nil)
		addSubPart(model, chassis, "TintedCanopy", Enum.PartType.Ball, Vector3.new(2.05, 1.35, 4.2), CFrame.new(0, 0.68, -0.2), Color3.fromHex("#18202b"), Enum.Material.Glass, 0.18)

		-- Aletas delanteras estilo speeder
		for _, side in ipairs({ -1, 1 }) do
			addSubPart(
				model,
				chassis,
				"FrontVane_" .. tostring(side),
				Enum.PartType.Block,
				Vector3.new(0.18, 0.55, 2.8),
				CFrame.new(side * 1.15, 0.05, -4.4) * CFrame.Angles(0, math.rad(side * -6), math.rad(side * 14)),
				spec.accentColor,
				Enum.Material.Metal,
				nil
			)

			local pod = addSubPart(
				model,
				chassis,
				if side < 0 then "LeftThrusterPod" else "RightThrusterPod",
				Enum.PartType.Cylinder,
				Vector3.new(3.8, 1.05, 1.05),
				CFrame.new(side * 1.75, -0.05, 1.6) * CFrame.Angles(0, math.rad(90), 0),
				spec.primaryColor,
				Enum.Material.Metal,
				nil
			)
			addSubPart(
				model,
				chassis,
				"ThrusterLens_" .. tostring(side),
				Enum.PartType.Cylinder,
				Vector3.new(0.22, 0.78, 0.78),
				CFrame.new(side * 1.75, -0.05, 3.52) * CFrame.Angles(0, math.rad(90), 0),
				spec.accentColor,
				Enum.Material.Glass,
				0.15
			)
			addSubtleTrail(pod, Vector3.new(-1.8, 0, -0.22), Vector3.new(-1.8, 0, 0.22), spec.accentColor, Color3.fromHex("#deb892"), 0.45, 0.75)
		end

	elseif spec.archetype == "Glider" then
		-- Planeador Orbital / Ala Delta con fuselaje aerodinámico central y cabina de cristal ámbar
		addSubPart(model, chassis, "AeroFuselage", Enum.PartType.Ball, Vector3.new(2.1, 1.5, 7.8), CFrame.new(0, 0.1, 0), spec.primaryColor, Enum.Material.Metal, nil)
		addSubPart(model, chassis, "GliderCanopy", Enum.PartType.Ball, Vector3.new(1.65, 1.15, 3.6), CFrame.new(0, 0.55, -0.9), Color3.fromHex("#262220"), Enum.Material.Glass, 0.20)
		addSubPart(model, chassis, "SpineKeel", Enum.PartType.Block, Vector3.new(0.32, 0.65, 8.2), CFrame.new(0, 0.45, 0.2), spec.accentColor, Enum.Material.Metal, nil)

		for _, side in ipairs({ -1, 1 }) do
			local wing = addSubPart(
				model,
				chassis,
				if side < 0 then "LeftDeltaWing" else "RightDeltaWing",
				Enum.PartType.Block,
				Vector3.new(8.2, 0.16, 4.4),
				CFrame.new(side * 4.5, 0.28, 0.4) * CFrame.Angles(0, math.rad(side * -18), math.rad(side * 4)),
				spec.primaryColor,
				Enum.Material.SmoothPlastic,
				nil
			)
			addSubPart(
				model,
				chassis,
				"WingGoldLeading_" .. tostring(side),
				Enum.PartType.Block,
				Vector3.new(8.3, 0.22, 0.36),
				CFrame.new(side * 4.5, 0.32, -1.65) * CFrame.Angles(0, math.rad(side * -18), math.rad(side * 4)),
				spec.accentColor,
				Enum.Material.Metal,
				nil
			)
			addSubtleTrail(wing, Vector3.new(side * 3.9, 0, -0.18), Vector3.new(side * 3.9, 0, 0.18), spec.accentColor, spec.primaryColor, 0.7, 0.55)
		end

	elseif spec.archetype == "Moto" then
		-- Moto Ártica carenada con parabrisas térmico oscuro (sin avatar incrustado)
		addSubPart(model, chassis, "MotoFrame", Enum.PartType.Block, Vector3.new(1.75, 1.35, 6.6), CFrame.new(0, 0.05, 0), spec.primaryColor, Enum.Material.Metal, nil)
		addSubPart(model, chassis, "RustTankFairing", Enum.PartType.Block, Vector3.new(1.9, 1.15, 3.2), CFrame.new(0, 0.55, -0.7), spec.accentColor, Enum.Material.Metal, nil)
		addSubPart(model, chassis, "EnclosedCanopy", Enum.PartType.Ball, Vector3.new(1.72, 1.45, 3.8), CFrame.new(0, 0.92, -0.3), Color3.fromHex("#1d262e"), Enum.Material.Glass, 0.18)
		addSubPart(model, chassis, "RearCargoPack", Enum.PartType.Block, Vector3.new(2.0, 0.85, 1.9), CFrame.new(0, 0.65, 2.2), Color3.fromHex("#373f47"), Enum.Material.Metal, nil)

		for _, zOff in ipairs({ -2.55, 2.45 }) do
			addSubPart(
				model,
				chassis,
				if zOff < 0 then "FrontTire" else "RearTire",
				Enum.PartType.Cylinder,
				Vector3.new(0.95, 2.45, 2.45),
				CFrame.new(0, -0.42, zOff),
				Color3.fromHex("#1d2024"),
				Enum.Material.Slate,
				nil
			)
		end

		local headlamp = addSubPart(model, chassis, "ArcticHeadlamp", Enum.PartType.Cylinder, Vector3.new(0.22, 0.72, 0.72), CFrame.new(0, 0.62, -3.35) * CFrame.Angles(0, math.rad(90), 0), Color3.fromHex("#e6c78e"), Enum.Material.Glass, 0.15)
		local spot = Instance.new("SpotLight")
		spot.Color = Color3.fromHex("#ebd09e")
		spot.Brightness = 1.15
		spot.Range = 46
		spot.Angle = 46
		spot.Face = Enum.NormalId.Right
		spot.Shadows = true
		spot.Parent = headlamp

		local sprayPart = addSubPart(model, chassis, "SaltSprayAnchor", Enum.PartType.Block, Vector3.new(0.3, 0.3, 0.3), CFrame.new(0, -1.2, 2.9), spec.primaryColor, Enum.Material.SmoothPlastic, 1)
		local spray = Instance.new("ParticleEmitter")
		spray.Name = "WheelSprayEmitter"
		spray.Texture = "rbxasset://textures/particles/smoke_main.dds"
		spray.Color = ColorSequence.new(Color3.fromHex("#e8eff2"), Color3.fromHex("#c5d6e0"))
		spray.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.4),
			NumberSequenceKeypoint.new(1, 1.65),
		})
		spray.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.45),
			NumberSequenceKeypoint.new(1, 1),
		})
		spray.Lifetime = NumberRange.new(0.4, 0.75)
		spray.Speed = NumberRange.new(4, 9)
		spray.SpreadAngle = Vector2.new(30, 20)
		spray.Rate = 0
		spray.Parent = sprayPart

	elseif spec.archetype == "Submarine" then
		-- Batiscafo Submarino Esférico Limpio
		addSubPart(model, chassis, "PressureHull", Enum.PartType.Ball, Vector3.new(4.8, 4.2, 6.6), CFrame.new(0, 0.1, 0.2), spec.primaryColor, Enum.Material.Metal, nil)
		addSubPart(model, chassis, "ObservationDome", Enum.PartType.Ball, Vector3.new(3.8, 3.4, 3.8), CFrame.new(0, 0.25, -1.85), Color3.fromHex("#184e59"), Enum.Material.Glass, 0.28)
		addSubPart(model, chassis, "DorsalFin", Enum.PartType.Block, Vector3.new(0.42, 1.5, 2.8), CFrame.new(0, 2.1, 1.3), spec.primaryColor, Enum.Material.Metal, nil)

		addSubPart(model, chassis, "PropellerShroud", Enum.PartType.Cylinder, Vector3.new(0.9, 2.0, 2.0), CFrame.new(0, 0.05, 3.6) * CFrame.Angles(0, math.rad(90), 0), Color3.fromHex("#253642"), Enum.Material.Metal, nil)
		addSubPart(model, chassis, "PropellerRotor", Enum.PartType.Block, Vector3.new(1.7, 0.26, 0.22), CFrame.new(0, 0.05, 3.68), Color3.fromHex("#c99d4e"), Enum.Material.Metal, nil)

		local propAnchor = addSubPart(model, chassis, "BubbleExhaust", Enum.PartType.Block, Vector3.new(0.3, 0.3, 0.3), CFrame.new(0, 0.05, 3.95), spec.accentColor, Enum.Material.SmoothPlastic, 1)
		local bubbles = Instance.new("ParticleEmitter")
		bubbles.Name = "WheelSprayEmitter"
		bubbles.Texture = "rbxasset://textures/particles/smoke_main.dds"
		bubbles.Color = ColorSequence.new(Color3.fromHex("#a6e8ed"), Color3.fromHex("#3ca8b0"))
		bubbles.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.22),
			NumberSequenceKeypoint.new(1, 0.72),
		})
		bubbles.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.45),
			NumberSequenceKeypoint.new(1, 1),
		})
		bubbles.Lifetime = NumberRange.new(0.6, 1.2)
		bubbles.Speed = NumberRange.new(2, 6)
		bubbles.Acceleration = Vector3.new(0, 6, 0)
		bubbles.Rate = 0
		bubbles.Parent = propAnchor

		local bowLamp = addSubPart(model, chassis, "AbyssSpotlight", Enum.PartType.Cylinder, Vector3.new(0.28, 0.85, 0.85), CFrame.new(0, -0.75, -3.45) * CFrame.Angles(0, math.rad(90), 0), Color3.fromHex("#e8cf9b"), Enum.Material.Glass, 0.18)
		local spot = Instance.new("SpotLight")
		spot.Color = Color3.fromHex("#ebd29d")
		spot.Brightness = 1.45
		spot.Range = 54
		spot.Angle = 50
		spot.Face = Enum.NormalId.Right
		spot.Shadows = true
		spot.Parent = bowLamp

		local beamTarget = addSubPart(model, chassis, "SpotlightConeEnd", Enum.PartType.Block, Vector3.new(0.2, 0.2, 0.2), CFrame.new(0, -2.1, -34), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, 1)
		local a0 = Instance.new("Attachment")
		a0.Parent = bowLamp
		local a1 = Instance.new("Attachment")
		a1.Parent = beamTarget

		local lightCone = Instance.new("Beam")
		lightCone.Name = "VolumetricLightCone"
		lightCone.Attachment0 = a0
		lightCone.Attachment1 = a1
		lightCone.Color = ColorSequence.new(Color3.fromHex("#e0c896"), Color3.fromHex("#1b6270"))
		lightCone.Width0 = 0.8
		lightCone.Width1 = 15.5
		lightCone.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.78),
			NumberSequenceKeypoint.new(0.65, 0.92),
			NumberSequenceKeypoint.new(1, 1),
		})
		lightCone.FaceCamera = true
		lightCone.LightEmission = 0.22
		lightCone.LightInfluence = 0.2
		lightCone.Parent = bowLamp
	end

	installPhysicsConstraints(chassis)
	return model
end

return VehicleCatalogBuilder
