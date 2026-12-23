--!strict
-- World03_WhiteArray.luau
-- MUNDO 3: "LA MATRIZ BLANCA" (Brutalismo Industrial Ártico — Rediseño Semi-Abierto 360°).
-- Salar cristalino abierto de 3,600 x 3,600 studs bajo cielo azul petróleo:
-- - 20 antenas parabólicas colosales naranja óxido distribuidas orgánicamente en un campo 360° (no un pasillo).
-- - Puesto de Carretera Sur (caseta + camión utilitario Stålenhag) con líneas de postes que se bifurcan.
-- - Subestación Eléctrica Este (385, 0, -90): pórticos de alta tensión escarchados y trineo de servicio.
-- - Mástil Meteorológico Norte (155, 0, -520): torre celosía rojo/blanco de 115 studs en la ventisca.
-- - Búnker de Telemetría Oeste (-315, 0, 45): losas brutalistas inclinadas emergiendo de la nieve.
-- - Abrigo Cortavientos Noroeste (-490, 2.32, -440): patio de hormigón bajo una tríada de antenas con la Radio.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AssetConfig = require(Shared:WaitForChild("AssetConfig"))
local Types = require(Shared:WaitForChild("Types"))
local WorldRegistry = require(Shared:WaitForChild("WorldRegistry"))

local Worlds = ReplicatedStorage:WaitForChild("Worlds")
local Builder = require(Worlds:WaitForChild("WorldBuilderUtils"))

local World03_WhiteArray = {}

local COLOR_SALT_WHITE = Color3.fromHex("#e6eef2")
local COLOR_SALT_SEAM = Color3.fromHex("#cddbe3")
local COLOR_RUST_ORANGE = Color3.fromHex("#cc5425")
local COLOR_RUST_DARK = Color3.fromHex("#993b17")
local COLOR_BRUTAL_CONCRETE = Color3.fromHex("#6c747a")
local COLOR_CONCRETE_DARK = Color3.fromHex("#4a5257")
local COLOR_AMBER_GLASS = Color3.fromHex("#dba258")
local COLOR_BEACON_RED_GLASS = Color3.fromHex("#c7492c")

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

	local dishCF = rotorCF * CFrame.new(0, 125 * scaleFactor, -18 * scaleFactor) * CFrame.Angles(math.rad(38), 0, 0)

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

	-- Baliza de aviación en vidrio rojo satinado (sin Neon sobreexpuesto)
	local beacon = Builder.makePart({
		name = "ReceiverBeacon",
		shape = Enum.PartType.Ball,
		size = Vector3.new(8, 8, 8),
		cframe = dishCF * CFrame.new(0, 0, -(feedDistance + 22 * scaleFactor)),
		color = COLOR_BEACON_RED_GLASS,
		material = Enum.Material.Glass,
		transparency = 0.22,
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

-- Tiende una línea de postes de madera con cables en catenaria entre una lista de puntos 3D.
local function buildUtilityPoleLine(parent: Instance, lineName: string, points: { Vector3 }): ()
	local lineFolder = Instance.new("Folder")
	lineFolder.Name = lineName

	local prevAttA: Attachment? = nil
	local prevAttB: Attachment? = nil

	for idx, poleBase in ipairs(points) do
		local nextPos = points[math.min(#points, idx + 1)]
		local prevPos = points[math.max(1, idx - 1)]
		local dir = Vector3.new(nextPos.X - prevPos.X, 0, nextPos.Z - prevPos.Z)
		local yawCF = if dir.Magnitude > 0.1
			then CFrame.lookAt(poleBase, poleBase + dir.Unit)
			else CFrame.new(poleBase)

		local pole = Builder.makePart({
			name = "UtilityPole_" .. tostring(idx),
			size = Vector3.new(0.65, 19, 0.65),
			cframe = yawCF * CFrame.new(0, 9.5, 0),
			color = Color3.fromHex("#4a423b"),
			material = Enum.Material.Wood,
			parent = lineFolder,
		})

		local crossArm = Builder.makePart({
			name = "PoleCrossArm_" .. tostring(idx),
			size = Vector3.new(4.8, 0.45, 0.45),
			cframe = yawCF * CFrame.new(0, 17.8, 0),
			color = Color3.fromHex("#3b3530"),
			material = Enum.Material.Wood,
			parent = lineFolder,
		})

		if idx == 1 or idx == #points or idx % 3 == 0 then
			local bulb = Builder.makePart({
				name = "PoleGlassLamp_" .. tostring(idx),
				shape = Enum.PartType.Ball,
				size = Vector3.new(0.68, 0.68, 0.68),
				cframe = yawCF * CFrame.new(1.8, 17.1, 0),
				color = COLOR_AMBER_GLASS,
				material = Enum.Material.Glass,
				transparency = 0.2,
				canCollide = false,
				castShadow = false,
				parent = lineFolder,
			})
			Builder.addPointLight(bulb, COLOR_AMBER_GLASS, 0.62, 22, false)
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
				wire.Width0 = 0.10
				wire.Width1 = 0.10
				wire.CurveSize0 = 4.2
				wire.CurveSize1 = -4.2
				wire.FaceCamera = true
				wire.Segments = 16
				wire.Parent = pole
			end
		end

		prevAttA = attA
		prevAttB = attB
	end

	lineFolder.Parent = parent
end

-- Construye los 5 puestos brutalistas / Simon Stålenhag repartidos 360° por el salar.
local function buildArcticOutposts360(parent: Instance, origin: Vector3): ()
	local outposts = Instance.new("Folder")
	outposts.Name = "StalenhagArcticOutposts360"

	-- 1. PUESTO DE CARRETERA SUR (cerca de spawn en 0, 5, 190)
	Builder.buildHarborCabin(
		outposts,
		CFrame.new(origin + Vector3.new(-24, 0, 156)) * CFrame.Angles(0, math.rad(32), 0),
		Color3.fromHex("#d8e0e5"),
		COLOR_RUST_ORANGE,
		COLOR_AMBER_GLASS
	)
	Builder.buildUtilityTruck(
		outposts,
		CFrame.new(origin + Vector3.new(22, 0, 152)) * CFrame.Angles(0, math.rad(16), 0),
		COLOR_RUST_ORANGE,
		Color3.fromHex("#edf2f5")
	)
	Builder.registerLandmarkZone(
		outposts,
		"W3_PuestoSur",
		"Puesto de Carretera Sur",
		"El motor del camión aún cruje tibio frente a kilómetros de sal intacta.",
		origin + Vector3.new(0, 3, 162),
		46
	)

	-- Bifurcación de líneas de postes hacia el Este, Norte y Oeste (invita a explorar sin imponer ruta única)
	buildUtilityPoleLine(outposts, "PoleLine_EastBranch", {
		origin + Vector3.new(12, 0, 138),
		origin + Vector3.new(115, 0, 65),
		origin + Vector3.new(235, 0, -10),
		origin + Vector3.new(355, 0, -75),
	})
	buildUtilityPoleLine(outposts, "PoleLine_NorthBranch", {
		origin + Vector3.new(6, 0, 138),
		origin + Vector3.new(38, 0, -25),
		origin + Vector3.new(88, 0, -195),
		origin + Vector3.new(128, 0, -355),
		origin + Vector3.new(148, 0, -495),
	})
	buildUtilityPoleLine(outposts, "PoleLine_WestBranch", {
		origin + Vector3.new(-16, 0, 138),
		origin + Vector3.new(-115, 0, 105),
		origin + Vector3.new(-215, 0, 72),
		origin + Vector3.new(-295, 0, 52),
	})

	-- 2. SUBESTACIÓN ELÉCTRICA ESTE (385, 0, -90)
	local subCenter = origin + Vector3.new(385, 0, -90)
	Builder.makePart({
		name = "SubstationConcretePad",
		size = Vector3.new(64, 1.4, 52),
		cframe = CFrame.new(subCenter + Vector3.new(0, 0.7, 0)),
		color = COLOR_CONCRETE_DARK,
		material = Enum.Material.Concrete,
		parent = outposts,
	})
	for idx, tx in ipairs({ -16, 4 }) do
		Builder.makePart({
			name = "TransformerBlock_" .. tostring(idx),
			size = Vector3.new(12, 13, 16),
			cframe = CFrame.new(subCenter + Vector3.new(tx, 7.9, -4)),
			color = COLOR_BRUTAL_CONCRETE,
			material = Enum.Material.Metal,
			parent = outposts,
		})
		for b = -1, 1 do
			Builder.makePart({
				name = "CeramicBushing",
				shape = Enum.PartType.Cylinder,
				size = Vector3.new(5.5, 1.4, 1.4),
				cframe = CFrame.new(subCenter + Vector3.new(tx + b * 3.2, 17.0, -4)) * CFrame.Angles(0, 0, math.rad(90)),
				color = COLOR_RUST_DARK,
				material = Enum.Material.SmoothPlastic,
				parent = outposts,
			})
		end
	end
	-- Pórtico metálico de barras colectoras
	for _, gx in ipairs({ -24, 24 }) do
		Builder.makePart({
			name = "SubstationPortalMast",
			size = Vector3.new(2.2, 28, 2.2),
			cframe = CFrame.new(subCenter + Vector3.new(gx, 14.5, 14)),
			color = COLOR_RUST_ORANGE,
			material = Enum.Material.Metal,
			parent = outposts,
		})
	end
	Builder.makePart({
		name = "SubstationPortalCrossbar",
		size = Vector3.new(52, 2.0, 2.2),
		cframe = CFrame.new(subCenter + Vector3.new(0, 27.5, 14)),
		color = COLOR_RUST_ORANGE,
		material = Enum.Material.Metal,
		parent = outposts,
	})
	Builder.buildWarmLanternPost(outposts, CFrame.new(subCenter + Vector3.new(24, 1.4, -18)), COLOR_CONCRETE_DARK, COLOR_AMBER_GLASS)
	Builder.registerLandmarkZone(
		outposts,
		"W3_SubestacionEste",
		"Subestación del Sector Este",
		"Transformadores cubiertos de escarcha alimentan en silencio la red de escucha.",
		subCenter + Vector3.new(0, 3, 0),
		56
	)

	-- 3. MÁSTIL METEOROLÓGICO ÁRTICO NORTE (155, 0, -520)
	local mastCenter = origin + Vector3.new(155, 0, -520)
	Builder.makePart({
		name = "WeatherMastPlinth",
		size = Vector3.new(18, 2.4, 18),
		cframe = CFrame.new(mastCenter + Vector3.new(0, 1.2, 0)),
		color = COLOR_BRUTAL_CONCRETE,
		material = Enum.Material.Concrete,
		parent = outposts,
	})
	for seg = 1, 6 do
		local segY = 2.4 + (seg - 0.5) * 18
		Builder.makePart({
			name = "WeatherMastSegment_" .. tostring(seg),
			size = Vector3.new(3.2 - seg * 0.28, 18, 3.2 - seg * 0.28),
			cframe = CFrame.new(mastCenter + Vector3.new(0, segY, 0)),
			color = if seg % 2 == 1 then COLOR_RUST_ORANGE else COLOR_SALT_WHITE,
			material = Enum.Material.Metal,
			parent = outposts,
		})
	end
	for _, armY in ipairs({ 42, 78, 108 }) do
		Builder.makePart({
			name = "AnemometerBoom_" .. tostring(armY),
			size = Vector3.new(14, 0.5, 0.5),
			cframe = CFrame.new(mastCenter + Vector3.new(0, armY, 0)) * CFrame.Angles(0, math.rad(armY * 1.4), 0),
			color = COLOR_CONCRETE_DARK,
			material = Enum.Material.Metal,
			parent = outposts,
		})
	end
	Builder.buildHarborCabin(
		outposts,
		CFrame.new(mastCenter + Vector3.new(-18, 0, 16)) * CFrame.Angles(0, math.rad(-35), 0),
		Color3.fromHex("#cfd8de"),
		COLOR_CONCRETE_DARK,
		COLOR_AMBER_GLASS
	)
	Builder.registerLandmarkZone(
		outposts,
		"W3_MastilMeteorologico",
		"Mástil Meteorológico Norte",
		"Anemómetros girando solos donde el viento no encuentra ningún árbol.",
		mastCenter + Vector3.new(0, 4, 0),
		58
	)

	-- 4. BÚNKER DE TELEMETRÍA HUNDIDO OESTE (-315, 0, 45)
	local bunkerCenter = origin + Vector3.new(-315, 0, 45)
	local bunkerCF = CFrame.new(bunkerCenter) * CFrame.Angles(0, math.rad(24), 0)
	Builder.makeWedge({
		name = "BunkerSlopedRoofMain",
		size = Vector3.new(46, 18, 54),
		cframe = bunkerCF * CFrame.new(0, 8.5, 0),
		color = COLOR_BRUTAL_CONCRETE,
		material = Enum.Material.Concrete,
		parent = outposts,
	})
	Builder.makePart({
		name = "BunkerBlastEntranceWall",
		size = Vector3.new(32, 14, 8),
		cframe = bunkerCF * CFrame.new(0, 7, 29),
		color = COLOR_CONCRETE_DARK,
		material = Enum.Material.Concrete,
		parent = outposts,
	})
	local slitWin = Builder.makePart({
		name = "BunkerAmberObservationSlit",
		size = Vector3.new(16, 1.4, 0.5),
		cframe = bunkerCF * CFrame.new(0, 10.2, 33.1),
		color = COLOR_AMBER_GLASS,
		material = Enum.Material.Glass,
		transparency = 0.16,
		canCollide = false,
		castShadow = false,
		parent = outposts,
	})
	Builder.addPointLight(slitWin, COLOR_AMBER_GLASS, 0.65, 22, true)
	Builder.registerLandmarkZone(
		outposts,
		"W3_BunkerOeste",
		"Búnker de Telemetría Oeste",
		"Tras muros inclinados de hormigón, cintas magnéticas guardaban ecos del cielo.",
		bunkerCenter + Vector3.new(0, 4, 0),
		58
	)

	-- 5. PATIO CORTAVIENTOS NOROESTE (-490, 2.32, -440): Abrigo brutalista para la Pequeña Radio
	local courtyardBase = origin + Vector3.new(-490, 0, -440)
	Builder.makePart({
		name = "WindbreakConcreteApron",
		size = Vector3.new(54, 2.32, 54),
		cframe = CFrame.new(courtyardBase + Vector3.new(0, 1.16, 0)),
		color = COLOR_CONCRETE_DARK,
		material = Enum.Material.Concrete,
		parent = outposts,
	})
	-- Rampa ancha y suave hacia el sureste para subir a pie o en Moto Ártica sin tropiezos
	Builder.makePart({
		name = "WindbreakAccessRamp",
		size = Vector3.new(28, 2.4, 26),
		cframe = CFrame.lookAt(
			courtyardBase + Vector3.new(16, 1.16, 36),
			courtyardBase + Vector3.new(8, 2.32, 24)
		) * CFrame.new(0, -1.15, 0),
		color = COLOR_BRUTAL_CONCRETE,
		material = Enum.Material.Concrete,
		parent = outposts,
	})
	-- Tres muros cortavientos brutalistas inclinados protegiendo del viento norte y oeste
	Builder.makePart({
		name = "WindbreakWall_North",
		size = Vector3.new(52, 16, 3.6),
		cframe = CFrame.new(courtyardBase + Vector3.new(0, 9.5, -24.5)) * CFrame.Angles(math.rad(8), 0, 0),
		color = COLOR_BRUTAL_CONCRETE,
		material = Enum.Material.Concrete,
		parent = outposts,
	})
	Builder.makePart({
		name = "WindbreakWall_West",
		size = Vector3.new(3.6, 15, 48),
		cframe = CFrame.new(courtyardBase + Vector3.new(-24.5, 9.0, -1)) * CFrame.Angles(0, 0, math.rad(-8)),
		color = COLOR_BRUTAL_CONCRETE,
		material = Enum.Material.Concrete,
		parent = outposts,
	})
	Builder.makePart({
		name = "WindbreakRustAccentBeam",
		size = Vector3.new(54, 1.6, 4.2),
		cframe = CFrame.new(courtyardBase + Vector3.new(0, 17.5, -25.6)),
		color = COLOR_RUST_ORANGE,
		material = Enum.Material.Metal,
		parent = outposts,
	})
	Builder.buildWarmLanternPost(
		outposts,
		CFrame.new(courtyardBase + Vector3.new(-18, 2.32, -18)),
		COLOR_CONCRETE_DARK,
		COLOR_AMBER_GLASS
	)
	Builder.registerLandmarkZone(
		outposts,
		"W3_AbrigoCortavientos",
		"Abrigo Cortavientos Noroeste",
		"Detrás del hormigón que frena la ventisca, un dial tibio sigue encendido.",
		courtyardBase + Vector3.new(0, 5, 0),
		52
	)

	outposts.Parent = parent
end

function World03_WhiteArray.build(worldConfig: Types.WorldConfig, worldsContainer: Instance): Types.WorldRuntimeAnchors
	local existing = worldsContainer:FindFirstChild("World03_Sector")
	if existing then
		existing:Destroy()
	end

	local root = Instance.new("Folder")
	root.Name = "World03_Sector"

	local origin = worldConfig.sectorOrigin -- (-12000, 0, 0)

	-- 1. Salar blanco cristalino abierto de 3,600 x 3,600 studs (4 cuadrantes de 1,804 x 1,804)
	local saltFolder = Instance.new("Folder")
	saltFolder.Name = "InfiniteSaltFlat360"

	for _, qx in ipairs({ -900, 900 }) do
		for _, qz in ipairs({ -900, 900 }) do
			Builder.makePart({
				name = string.format("CrystallineSaltQuadrant_%d_%d", qx, qz),
				size = Vector3.new(1804, 12, 1804),
				cframe = CFrame.new(origin + Vector3.new(qx, -6, qz - 140)),
				color = COLOR_SALT_WHITE,
				material = Enum.Material.Ice,
				reflectance = 0.06,
				parent = saltFolder,
			})
		end
	end

	for s = -7, 7 do
		Builder.makePart({
			name = "SaltCrustSeam_A_" .. tostring(s),
			size = Vector3.new(2040, 0.08, 0.55),
			cframe = CFrame.new(origin + Vector3.new(0, 0.02, -200 + s * 165)) * CFrame.Angles(0, math.rad(14), 0),
			color = COLOR_SALT_SEAM,
			material = Enum.Material.Snow,
			canCollide = false,
			castShadow = false,
			parent = saltFolder,
		})
	end

	local snowDriftEmitter = Builder.makePart({
		name = "SpindriftEmitterPlane",
		size = Vector3.new(1600, 2, 1600),
		cframe = CFrame.new(origin + Vector3.new(-60, 2, -160)),
		color = COLOR_SALT_WHITE,
		transparency = 1,
		canCollide = false,
		castShadow = false,
		parent = saltFolder,
	})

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
		NumberSequenceKeypoint.new(0.3, 0.78),
		NumberSequenceKeypoint.new(1, 1),
	})
	blizzard.Lifetime = NumberRange.new(7, 11)
	blizzard.Rate = 18
	blizzard.Speed = NumberRange.new(26, 38)
	blizzard.EmissionDirection = Enum.NormalId.Right
	blizzard.SpreadAngle = Vector2.new(18, 6)
	blizzard.Parent = snowDriftEmitter

	saltFolder.Parent = root

	-- 2. Puestos brutalistas y referencias humanas Simon Stålenhag en 360°
	buildArcticOutposts360(root, origin)

	-- 3. Campo radioastronómico abierto de 20 antenas parabólicas gigantescas en 360°
	local arrayFolder = Instance.new("Folder")
	arrayFolder.Name = "WhiteArrayDishes360_20"

	local dishCoords = {
		-- Tríada noroeste custodiando el Abrigo Cortavientos de la Radio
		{ x = -670, z = -610, sc = 1.08, yaw = 26 },
		{ x = -360, z = -690, sc = 1.02, yaw = 18 },
		{ x = -740, z = -310, sc = 0.98, yaw = 34 },
		-- Arco Norte y Noreste
		{ x = -60, z = -760, sc = 1.12, yaw = -12 },
		{ x = 290, z = -740, sc = 1.05, yaw = -22 },
		{ x = 620, z = -580, sc = 0.96, yaw = -28 },
		{ x = 860, z = -920, sc = 1.15, yaw = -18 },
		{ x = -490, z = -1120, sc = 1.16, yaw = 12 },
		{ x = 90, z = -1240, sc = 1.18, yaw = -8 },
		-- Sector Este y Sureste
		{ x = 640, z = -180, sc = 1.04, yaw = -35 },
		{ x = 580, z = 240, sc = 0.95, yaw = -42 },
		{ x = 960, z = 40, sc = 1.10, yaw = -30 },
		{ x = 350, z = 540, sc = 0.94, yaw = -48 },
		-- Sector Oeste y Suroeste
		{ x = -620, z = 90, sc = 1.00, yaw = 38 },
		{ x = -540, z = 460, sc = 0.94, yaw = 45 },
		{ x = -980, z = -80, sc = 1.12, yaw = 28 },
		{ x = -940, z = -820, sc = 1.14, yaw = 22 },
		-- Horizonte Sur lejano (cerrando la inmensidad en 360°)
		{ x = -110, z = 690, sc = 1.02, yaw = 14 },
		{ x = 760, z = 680, sc = 1.08, yaw = -24 },
		{ x = -820, z = 640, sc = 1.06, yaw = 32 },
	}

	for i, dc in ipairs(dishCoords) do
		buildColossalParabolicAntenna(
			arrayFolder,
			i,
			origin + Vector3.new(dc.x, 0, dc.z),
			dc.sc,
			dc.yaw
		)
	end

	arrayFolder.Parent = root

	-- 4. Rincón íntimo en el Abrigo Cortavientos Noroeste (-490, 2.32, -440): Bobina de madera y Pequeña Radio
	local radioSpot = Instance.new("Folder")
	radioSpot.Name = "IntimateRadioStation"

	local spotBase = origin + Vector3.new(-490, 2.32, -440)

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

	local surfaceCF = CFrame.new(spotBase + Vector3.new(0, 2.58, 0)) -- Y = 2.32 + 2.58 = 4.90
	local smallObjModel, focusPart = Builder.buildTabletopRadioObject(worldConfig, surfaceCF, radioSpot)

	radioSpot.Parent = root
	root.Parent = worldsContainer

	local spawnCF = WorldRegistry.getWorldSpawnCFrame(worldConfig.id)

	return {
		worldId = worldConfig.id,
		rootFolder = root,
		spawnCFrame = spawnCF,
		smallObjectModel = smallObjModel,
		smallObjectFocusPart = focusPart,
	}
end

return World03_WhiteArray
