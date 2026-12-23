--!strict
-- World03_WhiteArray.luau
-- MUNDO 3: "LA MATRIZ BLANCA" (Brutalismo Industrial Ártico).
-- Salar infinito bajo cielo azul petróleo, contraste Simon Stålenhag inmediato al nacer
-- (caseta diminuta con ventana ámbar, línea de postes con cables tensados y camión utilitario
-- naranja/blanco con faros encendidos), una hilera interminable de 18 antenas parabólicas
-- gigantes naranja óxido (680-820 studs) girando casi imperceptiblemente, y la Pequeña radio de sobremesa.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AssetConfig = require(Shared:WaitForChild("AssetConfig"))
local Types = require(Shared:WaitForChild("Types"))

local Worlds = ReplicatedStorage:WaitForChild("Worlds")
local Builder = require(Worlds:WaitForChild("WorldBuilderUtils"))

local World03_WhiteArray = {}

local COLOR_SALT_WHITE = Color3.fromHex("#e6eef2")
local COLOR_SALT_SEAM = Color3.fromHex("#cddbe3")
local COLOR_RUST_ORANGE = Color3.fromHex("#d15524")
local COLOR_RUST_DARK = Color3.fromHex("#9e3c16")
local COLOR_BRUTAL_CONCRETE = Color3.fromHex("#6c747a")
local COLOR_CONCRETE_DARK = Color3.fromHex("#4a5257")
local COLOR_AMBER_WINDOW = Color3.fromHex("#ffb65c")

-- Construye una antena parabólica colosal (680 - 820 studs) sobre pedestal brutalista de hormigón.
local function buildColossalParabolicAntenna(
	parent: Instance,
	index: number,
	basePos: Vector3,
	scaleFactor: number,
	initialYawDeg: number
): Model
	local baseCF = CFrame.new(basePos)
	local custom = AssetConfig.resolveCustomModel("MegaStructures", "World03_RustDish")
	if custom ~= nil and custom.PrimaryPart ~= nil then
		custom:PivotTo(baseCF * CFrame.Angles(0, math.rad(initialYawDeg), 0))
		custom.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
		CollectionService:AddTag(custom, Builder.MEGASTRUCTURE_TAG)
		custom.Parent = parent
		return custom
	end

	local antenna = Instance.new("Model")
	antenna.Name = string.format("ColossalRadioAntenna_%02d", index)
	antenna.ModelStreamingMode = Enum.ModelStreamingMode.Persistent

	local pedH = 260 * scaleFactor
	local dishDiam = 440 * scaleFactor

	-- Pedestal brutalista de hormigón (fijo en la sal)
	Builder.makePart({
		name = "BrutalistPlinth",
		size = Vector3.new(135 * scaleFactor, 36 * scaleFactor, 135 * scaleFactor),
		cframe = baseCF * CFrame.new(0, 18 * scaleFactor, 0),
		color = COLOR_CONCRETE_DARK,
		material = Enum.Material.Concrete,
		parent = antenna,
	})

	Builder.makePart({
		name = "ConcreteTowerCore",
		size = Vector3.new(86 * scaleFactor, pedH, 86 * scaleFactor),
		cframe = baseCF * CFrame.new(0, 36 * scaleFactor + pedH * 0.5, 0),
		color = COLOR_BRUTAL_CONCRETE,
		material = Enum.Material.Concrete,
		parent = antenna,
	})

	-- Contrafuertes inclinados brutalistas
	for i = 0, 3 do
		local ang = math.rad(i * 90)
		Builder.makeWedge({
			name = "ConcreteButtress_" .. tostring(i),
			size = Vector3.new(32 * scaleFactor, pedH * 0.72, 46 * scaleFactor),
			cframe = baseCF
				* CFrame.Angles(0, ang, 0)
				* CFrame.new(0, 36 * scaleFactor + pedH * 0.36, 62 * scaleFactor),
			color = COLOR_BRUTAL_CONCRETE,
			material = Enum.Material.Concrete,
			parent = antenna,
		})
	end

	-- Conjunto giratorio superior (Yugo + Plato naranja óxido + Trípode receptor focal)
	local rotorModel = Instance.new("Model")
	rotorModel.Name = "DishRotorAssembly"
	local pivotPos = basePos + Vector3.new(0, 36 * scaleFactor + pedH + 22 * scaleFactor, 0)
	local rotorCF = CFrame.new(pivotPos) * CFrame.Angles(0, math.rad(initialYawDeg), 0)

	local yokeHub = Builder.makePart({
		name = "AzimuthYokeHub",
		size = Vector3.new(96 * scaleFactor, 44 * scaleFactor, 76 * scaleFactor),
		cframe = rotorCF,
		color = COLOR_CONCRETE_DARK,
		material = Enum.Material.Metal,
		canCollide = false,
		parent = rotorModel,
	})

	-- Plato parabólico inclinado hacia el cielo ártico (52 grados de elevación)
	local dishCF = rotorCF * CFrame.new(0, 125 * scaleFactor, -18 * scaleFactor) * CFrame.Angles(math.rad(38), 0, 0)

	-- Disco principal naranja óxido
	Builder.makePart({
		name = "ParabolicDishMain",
		shape = Enum.PartType.Cylinder,
		size = Vector3.new(26 * scaleFactor, dishDiam, dishDiam),
		cframe = dishCF * CFrame.Angles(0, math.rad(90), 0),
		color = COLOR_RUST_ORANGE,
		material = Enum.Material.Metal,
		canCollide = false,
		parent = rotorModel,
	})

	-- Anillo concéntrico interior para dar sensación de concavidad parabólica
	Builder.makePart({
		name = "ParabolicDishInnerBowl",
		shape = Enum.PartType.Cylinder,
		size = Vector3.new(32 * scaleFactor, dishDiam * 0.68, dishDiam * 0.68),
		cframe = dishCF * CFrame.new(0, 0, 6 * scaleFactor) * CFrame.Angles(0, math.rad(90), 0),
		color = COLOR_RUST_DARK,
		material = Enum.Material.Metal,
		canCollide = false,
		parent = rotorModel,
	})

	-- Costillas radiales traseras de acero
	for r = 0, 3 do
		Builder.makePart({
			name = "DishRearTruss_" .. tostring(r),
			size = Vector3.new(dishDiam * 0.92, 14 * scaleFactor, 18 * scaleFactor),
			cframe = dishCF * CFrame.new(0, 0, 22 * scaleFactor) * CFrame.Angles(0, 0, math.rad(r * 45)),
			color = COLOR_CONCRETE_DARK,
			material = Enum.Material.Metal,
			canCollide = false,
			parent = rotorModel,
		})
	end

	-- Receptor focal suspendido frente al plato sobre 3 mástiles finos
	local feedDistance = 165 * scaleFactor
	local feedPod = Builder.makePart({
		name = "FocalReceiverPod",
		shape = Enum.PartType.Cylinder,
		size = Vector3.new(38 * scaleFactor, 26 * scaleFactor, 26 * scaleFactor),
		cframe = dishCF * CFrame.new(0, 0, -feedDistance) * CFrame.Angles(0, math.rad(90), 0),
		color = COLOR_SALT_WHITE,
		material = Enum.Material.Metal,
		canCollide = false,
		parent = rotorModel,
	})

	for leg = 0, 2 do
		local legAng = math.rad(leg * 120 + 30)
		local rimLocal = Vector3.new(math.cos(legAng) * dishDiam * 0.36, math.sin(legAng) * dishDiam * 0.36, -8 * scaleFactor)
		local rimWorld = dishCF:PointToWorldSpace(rimLocal)
		local feedWorld = feedPod.Position
		local mid = (rimWorld + feedWorld) * 0.5
		local strutLen = (feedWorld - rimWorld).Magnitude

		Builder.makePart({
			name = "FocalStrut_" .. tostring(leg),
			size = Vector3.new(5.5 * scaleFactor, 5.5 * scaleFactor, strutLen),
			cframe = CFrame.lookAt(mid, feedWorld),
			color = COLOR_RUST_DARK,
			material = Enum.Material.Metal,
			canCollide = false,
			parent = rotorModel,
		})
	end

	-- Baliza roja de aviación en la punta del receptor focal
	local beacon = Builder.makePart({
		name = "ReceiverBeacon",
		shape = Enum.PartType.Ball,
		size = Vector3.new(9, 9, 9),
		cframe = dishCF * CFrame.new(0, 0, -(feedDistance + 22 * scaleFactor)),
		color = Color3.fromHex("#ff4b2b"),
		material = Enum.Material.Neon,
		canCollide = false,
		castShadow = false,
		parent = rotorModel,
	})
	beacon:SetAttribute("PhaseOffset", index * 0.9)
	CollectionService:AddTag(beacon, Builder.SLOW_BEACON_TAG)

	rotorModel.PrimaryPart = yokeHub
	rotorModel:SetAttribute("BaseCFrame", rotorCF)
	rotorModel:SetAttribute("RotationSpeed", 0.012 + (index % 3) * 0.003)
	rotorModel:SetAttribute("PhaseOffset", index * 1.1)
	CollectionService:AddTag(rotorModel, Builder.ROTATING_DISH_TAG)
	rotorModel.Parent = antenna

	antenna.PrimaryPart = yokeHub
	CollectionService:AddTag(antenna, Builder.MEGASTRUCTURE_TAG)
	antenna.Parent = parent
	return antenna
end

-- Construye la escena inmediata a escala humana tipo Simon Stålenhag junto al punto de aparición.
local function buildStalenhagSpawnOutpost(parent: Instance, origin: Vector3): ()
	local outpost = Instance.new("Folder")
	outpost.Name = "StalenhagHumanOutpost"

	-- 1. Caseta diminuta con ventana ámbar encendida junto al spawn (0, 0, 160)
	Builder.buildHarborCabin(
		outpost,
		CFrame.new(origin + Vector3.new(-22, 0, 148)) * CFrame.Angles(0, math.rad(32), 0),
		Color3.fromHex("#d8e0e5"),
		COLOR_RUST_ORANGE,
		COLOR_AMBER_WINDOW
	)

	-- 2. Pequeño camión utilitario naranja/blanco estacionado con faros encendidos
	Builder.buildUtilityTruck(
		outpost,
		CFrame.new(origin + Vector3.new(19, 0, 144)) * CFrame.Angles(0, math.rad(18), 0),
		COLOR_RUST_ORANGE,
		Color3.fromHex("#edf2f5")
	)

	-- 3. Hilera de 9 postes utilitarios con cables tensados en catenaria conduciendo hacia el norte
	local prevAttA: Attachment? = nil
	local prevAttB: Attachment? = nil
	for i = 0, 8 do
		local zPos = 152 - (i * 82)
		local poleBase = origin + Vector3.new(-28 + math.sin(i * 0.4) * 3, 0, zPos)

		local pole = Builder.makePart({
			name = "UtilityPole_" .. tostring(i),
			size = Vector3.new(0.65, 19, 0.65),
			cframe = CFrame.new(poleBase + Vector3.new(0, 9.5, 0)),
			color = Color3.fromHex("#4a423b"),
			material = Enum.Material.Wood,
			parent = outpost,
		})

		local crossArm = Builder.makePart({
			name = "PoleCrossArm_" .. tostring(i),
			size = Vector3.new(4.8, 0.45, 0.45),
			cframe = CFrame.new(poleBase + Vector3.new(0, 17.8, 0)),
			color = Color3.fromHex("#3b3530"),
			material = Enum.Material.Wood,
			parent = outpost,
		})

		if i == 0 or i == 4 or i == 8 then
			local bulb = Builder.makePart({
				name = "PoleLamp_" .. tostring(i),
				shape = Enum.PartType.Ball,
				size = Vector3.new(0.7, 0.7, 0.7),
				cframe = CFrame.new(poleBase + Vector3.new(1.8, 17.1, 0)),
				color = COLOR_AMBER_WINDOW,
				material = Enum.Material.Neon,
				canCollide = false,
				parent = outpost,
			})
			Builder.addPointLight(bulb, COLOR_AMBER_WINDOW, 1.35, 26, false)
		end

		local attA = Instance.new("Attachment")
		attA.Position = Vector3.new(-2.1, 0, 0)
		attA.Orientation = Vector3.new(-90, 0, 0)
		attA.Parent = crossArm

		local attB = Instance.new("Attachment")
		attB.Position = Vector3.new(2.1, 0, 0)
		attB.Orientation = Vector3.new(-90, 0, 0)
		attB.Parent = crossArm

		if prevAttA ~= nil and prevAttB ~= nil then
			for _, pair in ipairs({ { prevAttA, attA }, { prevAttB, attB } }) do
				local wire = Instance.new("Beam")
				wire.Attachment0 = pair[1]
				wire.Attachment1 = pair[2]
				wire.Color = ColorSequence.new(Color3.fromHex("#1f2326"))
				wire.Width0 = 0.11
				wire.Width1 = 0.11
				wire.CurveSize0 = 4.5
				wire.CurveSize1 = -4.5
				wire.FaceCamera = true
				wire.Segments = 18
				wire.Parent = pole
			end
		end

		prevAttA = attA
		prevAttB = attB
	end

	outpost.Parent = parent
end

function World03_WhiteArray.build(worldConfig: Types.WorldConfig, worldsContainer: Instance): Types.WorldRuntimeAnchors
	local existing = worldsContainer:FindFirstChild("World03_Sector")
	if existing then
		existing:Destroy()
	end

	local root = Instance.new("Folder")
	root.Name = "World03_Sector"

	local origin = worldConfig.sectorOrigin -- (-12000, 0, 0)

	-- 1. Salar blanco cristalino infinito + ventisca fina horizontal
	local saltFolder = Instance.new("Folder")
	saltFolder.Name = "InfiniteSaltFlat"

	local saltSheet = Builder.makePart({
		name = "CrystallineSaltPlain",
		size = Vector3.new(2048, 12, 2048),
		cframe = CFrame.new(origin + Vector3.new(0, -6, -340)),
		color = COLOR_SALT_WHITE,
		material = Enum.Material.Ice,
		reflectance = 0.08,
		parent = saltFolder,
	})

	-- Vetas poligonales sutiles de sal cristalina en la superficie
	for s = -5, 5 do
		Builder.makePart({
			name = "SaltCrustSeam_Z_" .. tostring(s),
			size = Vector3.new(1600, 0.08, 0.55),
			cframe = CFrame.new(origin + Vector3.new(0, 0.02, -320 + s * 130)) * CFrame.Angles(0, math.rad(14), 0),
			color = COLOR_SALT_SEAM,
			material = Enum.Material.Snow,
			canCollide = false,
			castShadow = false,
			parent = saltFolder,
		})
	end

	local blizzard = Instance.new("ParticleEmitter")
	blizzard.Name = "ArcticSaltSpindrift"
	blizzard.Texture = "rbxasset://textures/particles/smoke_main.dds"
	blizzard.Color = ColorSequence.new(Color3.fromHex("#ffffff"), Color3.fromHex("#d5e3eb"))
	blizzard.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 12),
		NumberSequenceKeypoint.new(0.5, 22),
		NumberSequenceKeypoint.new(1, 16),
	})
	blizzard.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.3, 0.76),
		NumberSequenceKeypoint.new(1, 1),
	})
	blizzard.Lifetime = NumberRange.new(7, 11)
	blizzard.Rate = 18
	blizzard.Speed = NumberRange.new(26, 38)
	blizzard.EmissionDirection = Enum.NormalId.Right
	blizzard.SpreadAngle = Vector2.new(18, 6)
	blizzard.Parent = saltSheet

	saltFolder.Parent = root

	-- 2. Contraste humano Simon Stålenhag junto al inicio (caseta, postes, camión utilitario)
	buildStalenhagSpawnOutpost(root, origin)

	-- 3. Hilera interminable de 18 antenas parabólicas gigantescas naranja óxido perdiéndose en la niebla
	local arrayFolder = Instance.new("Folder")
	arrayFolder.Name = "WhiteArrayDishes_18"

	for i = 1, 18 do
		local sideSign = if i % 2 == 1 then -1 else 1
		local lateralDist = if i <= 10 then (285 + (i % 3) * 45) else (340 + (i % 4) * 55)
		local zPos = 180 - (i * 195)
		local scale = 0.92 + ((i % 4) * 0.08)
		local yaw = -24 + (i % 5) * 9

		buildColossalParabolicAntenna(
			arrayFolder,
			i,
			origin + Vector3.new(sideSign * lateralDist, 0, zPos),
			scale,
			yaw
		)
	end

	arrayFolder.Parent = root

	-- 4. Rincón íntimo en el salar (28, 0, -520): bobina de madera como mesa, silla plegable y la Pequeña Radio
	local radioSpot = Instance.new("Folder")
	radioSpot.Name = "IntimateRadioStation"

	local spotBase = origin + Vector3.new(28, 0, -520)

	-- Bobina industrial de madera usada como mesa improvisada en el salar
	Builder.makePart({
		name = "CableSpoolBottom",
		shape = Enum.PartType.Cylinder,
		size = Vector3.new(0.24, 3.8, 3.8),
		cframe = CFrame.new(spotBase + Vector3.new(0, 0.12, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		color = Color3.fromHex("#664c38"),
		material = Enum.Material.WoodPlanks,
		parent = radioSpot,
	})
	Builder.makePart({
		name = "CableSpoolCore",
		shape = Enum.PartType.Cylinder,
		size = Vector3.new(2.2, 1.85, 1.85),
		cframe = CFrame.new(spotBase + Vector3.new(0, 1.25, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		color = Color3.fromHex("#4f3b2b"),
		material = Enum.Material.WoodPlanks,
		parent = radioSpot,
	})
	Builder.makePart({
		name = "CableSpoolTop",
		shape = Enum.PartType.Cylinder,
		size = Vector3.new(0.26, 3.8, 3.8),
		cframe = CFrame.new(spotBase + Vector3.new(0, 2.45, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		color = Color3.fromHex("#70543e"),
		material = Enum.Material.WoodPlanks,
		parent = radioSpot,
	})

	local surfaceCF = CFrame.new(spotBase + Vector3.new(0, 2.58, 0))
	local smallObjModel, focusPart = Builder.buildTabletopRadioObject(worldConfig, surfaceCF, radioSpot)

	radioSpot.Parent = root
	root.Parent = worldsContainer

	local spawnPos = origin + worldConfig.spawnOffset
	local spawnCF = CFrame.lookAt(spawnPos, Vector3.new(spotBase.X, spawnPos.Y, spotBase.Z))

	return {
		worldId = worldConfig.id,
		rootFolder = root,
		spawnCFrame = spawnCF,
		smallObjectModel = smallObjModel,
		smallObjectFocusPart = focusPart,
	}
end

return World03_WhiteArray
