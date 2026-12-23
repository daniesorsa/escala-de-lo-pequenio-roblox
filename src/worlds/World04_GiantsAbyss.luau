--!strict
-- World04_GiantsAbyss.luau
-- MUNDO 4: "ABISMO DE LOS GIGANTES" (Mundo Subacuático / Oceánico — Rediseño 360° Multi-Profundidad).
-- Caldera submarina abierta de 3,600 x 3,600 studs para nado libre 3D y pilotaje del Batiscafo Ágil:
-- - Estación Bentónica Alfa (0, 0, 145) cerca de la llegada.
-- - Arco de las Manos Dormidas (-355, 0, -165): dos manos colosales formando un arco atravesable de 240 studs.
-- - Jardín Hidrotermal Suroeste (-430, 0, 185): chimeneas basálticas con microburbujas tibias y algas abisales.
-- - Cornisa del Titán Norte (-75, 8, -510): Hábitat Beta frente al rostro pétreo semienterrado.
-- - Terraza Científica Gamma (430, 20.16, -350) al Noreste: meseta elevada con el Vaso de agua clara.
-- Iluminación abisal suave y natural: rayos solares tenues y ojos de vidrio traslúcido (cero brillos Neon).

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AssetConfig = require(Shared:WaitForChild("AssetConfig"))
local Types = require(Shared:WaitForChild("Types"))
local WorldRegistry = require(Shared:WaitForChild("WorldRegistry"))

local Worlds = ReplicatedStorage:WaitForChild("Worlds")
local Builder = require(Worlds:WaitForChild("WorldBuilderUtils"))

local World04_GiantsAbyss = {}

local COLOR_SEABED_DEEP = Color3.fromHex("#0c323d")
local COLOR_SEABED_RIDGE = Color3.fromHex("#114352")
local COLOR_BASALT_DARK = Color3.fromHex("#14262e")
local COLOR_GIANT_STONE = Color3.fromHex("#1e3640")
local COLOR_GIANT_SEAM = Color3.fromHex("#0e1c24")
local COLOR_GIANT_EYE_GLASS = Color3.fromHex("#52bfb8")
local COLOR_SUNBEAM_CYAN = Color3.fromHex("#52c6d4")

local function buildBuriedColossalHead(
	parent: Instance,
	name: string,
	centerCF: CFrame,
	headHeight: number
): Model
	local custom = AssetConfig.resolveCustomModel("MegaStructures", "World04_" .. name)
	if custom ~= nil and custom.PrimaryPart ~= nil then
		custom:PivotTo(centerCF)
		custom.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
		CollectionService:AddTag(custom, Builder.MEGASTRUCTURE_TAG)
		CollectionService:AddTag(custom, Builder.SONAR_SILHOUETTE_TAG)
		custom.Parent = parent
		return custom
	end

	local giant = Instance.new("Model")
	giant.Name = name
	giant.ModelStreamingMode = Enum.ModelStreamingMode.Persistent

	local w = headHeight * 0.56
	local d = headHeight * 0.62

	local skull = Builder.makePart({
		name = "StoneMechCranium",
		size = Vector3.new(w, headHeight, d),
		cframe = centerCF,
		color = COLOR_GIANT_STONE,
		material = Enum.Material.Slate,
		canCollide = false,
		parent = giant,
	})

	Builder.makePart({
		name = "BrowPlate",
		size = Vector3.new(w * 1.08, headHeight * 0.24, d * 1.08),
		cframe = centerCF * CFrame.new(0, headHeight * 0.28, -d * 0.04),
		color = COLOR_GIANT_STONE,
		material = Enum.Material.Slate,
		canCollide = false,
		parent = giant,
	})

	Builder.makePart({
		name = "JawArmorPlate",
		size = Vector3.new(w * 0.86, headHeight * 0.34, d * 0.94),
		cframe = centerCF * CFrame.new(0, -headHeight * 0.28, -d * 0.06),
		color = COLOR_GIANT_STONE,
		material = Enum.Material.Slate,
		canCollide = false,
		parent = giant,
	})

	Builder.makePart({
		name = "DarkVisorRecess",
		size = Vector3.new(w * 0.94, headHeight * 0.14, d * 0.18),
		cframe = centerCF * CFrame.new(0, headHeight * 0.10, -d * 0.46),
		color = COLOR_GIANT_SEAM,
		material = Enum.Material.Metal,
		canCollide = false,
		parent = giant,
	})

	-- Ojos antiguos en vidrio traslúcido tenue (sin Neon estridente)
	for _, side in ipairs({ -1, 1 }) do
		local eye = Builder.makePart({
			name = if side < 0 then "LeftAncientEye" else "RightAncientEye",
			size = Vector3.new(w * 0.20, headHeight * 0.038, 6),
			cframe = centerCF * CFrame.new(side * (w * 0.24), headHeight * 0.10, -d * 0.54),
			color = COLOR_GIANT_EYE_GLASS,
			material = Enum.Material.Glass,
			transparency = 0.34,
			reflectance = 0.14,
			canCollide = false,
			castShadow = false,
			parent = giant,
		})
		eye:SetAttribute("PhaseOffset", if side < 0 then 0.5 else 0.7)
		CollectionService:AddTag(eye, Builder.SLOW_BEACON_TAG)
	end

	for _, side in ipairs({ -1, 1 }) do
		Builder.makePart({
			name = "BuriedPauldron_" .. tostring(side),
			size = Vector3.new(w * 0.85, headHeight * 0.45, d * 0.88),
			cframe = centerCF
				* CFrame.new(side * (w * 0.95), -headHeight * 0.48, d * 0.12)
				* CFrame.Angles(0, 0, math.rad(side * -18)),
			color = COLOR_GIANT_STONE,
			material = Enum.Material.Slate,
			canCollide = false,
			parent = giant,
		})
	end

	giant.PrimaryPart = skull
	CollectionService:AddTag(giant, Builder.MEGASTRUCTURE_TAG)
	CollectionService:AddTag(giant, Builder.SONAR_SILHOUETTE_TAG)
	giant.Parent = parent
	return giant
end

local function buildColossalAbyssHand(parent: Instance, name: string, baseCF: CFrame, scale: number): Model
	local hand = Instance.new("Model")
	hand.Name = name
	hand.ModelStreamingMode = Enum.ModelStreamingMode.Persistent

	local palm = Builder.makePart({
		name = "AncientPalm",
		size = Vector3.new(250 * scale, 290 * scale, 84 * scale),
		cframe = baseCF,
		color = COLOR_GIANT_STONE,
		material = Enum.Material.Slate,
		canCollide = false,
		parent = hand,
	})

	for f = 1, 4 do
		local xOff = (f - 2.5) * 58 * scale
		local curl = math.rad(14 + f * 3)
		local phalanx1 = Builder.makePart({
			name = "FingerProximal_" .. tostring(f),
			size = Vector3.new(44 * scale, 165 * scale, 58 * scale),
			cframe = baseCF * CFrame.new(xOff, 215 * scale, -14 * scale) * CFrame.Angles(curl, 0, 0),
			color = COLOR_GIANT_STONE,
			material = Enum.Material.Slate,
			canCollide = false,
			parent = hand,
		})
		Builder.makePart({
			name = "FingerJoint_" .. tostring(f),
			shape = Enum.PartType.Cylinder,
			size = Vector3.new(48 * scale, 50 * scale, 50 * scale),
			cframe = phalanx1.CFrame * CFrame.new(0, 84 * scale, 0),
			color = COLOR_GIANT_SEAM,
			material = Enum.Material.Metal,
			canCollide = false,
			parent = hand,
		})
		Builder.makePart({
			name = "FingerDistal_" .. tostring(f),
			size = Vector3.new(38 * scale, 148 * scale, 48 * scale),
			cframe = phalanx1.CFrame * CFrame.new(0, 152 * scale, -20 * scale) * CFrame.Angles(curl * 1.1, 0, 0),
			color = COLOR_GIANT_STONE,
			material = Enum.Material.Slate,
			canCollide = false,
			parent = hand,
		})
	end

	Builder.makePart({
		name = "ThumbSegment",
		size = Vector3.new(50 * scale, 168 * scale, 62 * scale),
		cframe = baseCF * CFrame.new(152 * scale, 78 * scale, -28 * scale) * CFrame.Angles(math.rad(18), 0, math.rad(-38)),
		color = COLOR_GIANT_STONE,
		material = Enum.Material.Slate,
		canCollide = false,
		parent = hand,
	})

	hand.PrimaryPart = palm
	CollectionService:AddTag(hand, Builder.MEGASTRUCTURE_TAG)
	CollectionService:AddTag(hand, Builder.SONAR_SILHOUETTE_TAG)
	hand.Parent = parent
	return hand
end

-- Construye hitos submarinos explorables 360° (jardín hidrotermal, arco de manos, boyas y meseta oriental).
local function buildSubmarineLandmarks360(parent: Instance, origin: Vector3): ()
	local landmarks = Instance.new("Folder")
	landmarks.Name = "AbyssLandmarks360"

	-- 1. ESTACIÓN BENTÓNICA ALFA (0, 0, 145) cerca de la llegada
	Builder.buildUnderwaterHabitat(
		landmarks,
		CFrame.new(origin + Vector3.new(0, 0, 145)) * CFrame.Angles(0, math.rad(28), 0)
	)
	Builder.registerLandmarkZone(
		landmarks,
		"W4_EstacionAlfa",
		"Estación Bentónica Alfa",
		"Tras escotillas tibias, cuadernos húmedos miden la calma de las profundidades.",
		origin + Vector3.new(0, 8, 145),
		52
	)

	-- 2. JARDÍN HIDROTERMAL SUROESTE (-430, 0, 185): Chimeneas basálticas con microburbujas y algas gigantes
	local ventGarden = origin + Vector3.new(-430, 0, 185)
	local chimneySpecs = {
		{ off = Vector3.new(-28, 0, -16), h = 64, r = 14 },
		{ off = Vector3.new(22, 0, 18), h = 82, r = 18 },
		{ off = Vector3.new(-4, 0, 32), h = 46, r = 11 },
		{ off = Vector3.new(38, 0, -28), h = 54, r = 13 },
	}
	for idx, ch in ipairs(chimneySpecs) do
		local spire = Builder.makePart({
			name = "HydrothermalChimney_" .. tostring(idx),
			shape = Enum.PartType.Cylinder,
			size = Vector3.new(ch.h, ch.r, ch.r),
			cframe = CFrame.new(ventGarden + ch.off + Vector3.new(0, ch.h * 0.45, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			color = COLOR_BASALT_DARK,
			material = Enum.Material.Basalt,
			parent = landmarks,
		})
		local ventTop = Builder.makePart({
			name = "ChimneyVentCrown_" .. tostring(idx),
			shape = Enum.PartType.Ball,
			size = Vector3.new(ch.r * 0.8, 3, ch.r * 0.8),
			cframe = CFrame.new(ventGarden + ch.off + Vector3.new(0, ch.h * 0.9, 0)),
			color = Color3.fromHex("#705038"),
			material = Enum.Material.Slate,
			parent = landmarks,
		})
		local plume = Instance.new("ParticleEmitter")
		plume.Name = "WarmHydrothermalBubbles"
		plume.Texture = "rbxasset://textures/particles/smoke_main.dds"
		plume.Color = ColorSequence.new(Color3.fromHex("#a6dce3"), Color3.fromHex("#276a78"))
		plume.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 2.2),
			NumberSequenceKeypoint.new(0.6, 5.5),
			NumberSequenceKeypoint.new(1, 9.0),
		})
		plume.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.55),
			NumberSequenceKeypoint.new(0.7, 0.78),
			NumberSequenceKeypoint.new(1, 1),
		})
		plume.Lifetime = NumberRange.new(6, 10)
		plume.Rate = 8
		plume.Speed = NumberRange.new(8, 14)
		plume.EmissionDirection = Enum.NormalId.Top
		plume.SpreadAngle = Vector2.new(10, 10)
		plume.Parent = ventTop
		local _ = spire
	end
	-- Frondas de kelp abisal suavemente curvadas
	for k = 1, 8 do
		local ang = math.rad(k * 45)
		local kPos = ventGarden + Vector3.new(math.cos(ang) * 52, 0, math.sin(ang) * 52)
		local kBase = Builder.makePart({
			name = "KelpAnchor_" .. tostring(k),
			size = Vector3.new(1.2, 1.2, 1.2),
			cframe = CFrame.new(kPos),
			color = COLOR_SEABED_DEEP,
			transparency = 1,
			canCollide = false,
			parent = landmarks,
		})
		local kTip = Builder.makePart({
			name = "KelpTip_" .. tostring(k),
			size = Vector3.new(1.2, 1.2, 1.2),
			cframe = CFrame.new(kPos + Vector3.new(math.sin(k) * 8, 55 + (k % 3) * 14, math.cos(k) * 8)),
			color = COLOR_SEABED_DEEP,
			transparency = 1,
			canCollide = false,
			parent = landmarks,
		})
		local ka0 = Instance.new("Attachment")
		ka0.Parent = kBase
		local ka1 = Instance.new("Attachment")
		ka1.Parent = kTip
		local frond = Instance.new("Beam")
		frond.Attachment0 = ka0
		frond.Attachment1 = ka1
		frond.Color = ColorSequence.new(Color3.fromHex("#185956"), Color3.fromHex("#2c8c7c"))
		frond.Width0 = 3.4
		frond.Width1 = 0.8
		frond.CurveSize0 = 12
		frond.CurveSize1 = -10
		frond.Transparency = NumberSequence.new(0.18)
		frond.LightInfluence = 0.8
		frond.FaceCamera = true
		frond.Segments = 16
		frond.Parent = kBase
	end
	Builder.registerLandmarkZone(
		landmarks,
		"W4_JardinHidrotermal",
		"Chimeneas Hidrotermales",
		"Columnas de calor antiguo suben despacio hacia una superficie invisible.",
		ventGarden + Vector3.new(0, 18, 0),
		85
	)

	-- 3. CORNISA DEL TITÁN NORTE & HÁBITAT BETA (-75, 8, -510)
	local northRidge = origin + Vector3.new(-75, 8, -510)
	Builder.makePart({
		name = "NorthOutpostPlateau",
		shape = Enum.PartType.Cylinder,
		size = Vector3.new(18, 125, 125),
		cframe = CFrame.new(origin + Vector3.new(-75, -1, -510)) * CFrame.Angles(0, 0, math.rad(90)),
		color = COLOR_SEABED_RIDGE,
		material = Enum.Material.Slate,
		parent = landmarks,
	})
	Builder.buildUnderwaterHabitat(
		landmarks,
		CFrame.new(northRidge) * CFrame.Angles(0, math.rad(-18), 0)
	)
	Builder.registerLandmarkZone(
		landmarks,
		"W4_CornisaTitanNorte",
		"Cornisa del Titán Norte",
		"Un rostro de piedra descansa en la bruma desde antes de que hubiera mapas.",
		northRidge + Vector3.new(0, 12, 0),
		78
	)

	-- 4. TERRAZA CIENTÍFICA GAMMA AL NORESTE (430, 20.16, -350): Meseta elevada del Vaso de agua clara
	local gammaBase = origin + Vector3.new(430, 20.16, -350)
	Builder.makePart({
		name = "GammaMesaColumn",
		shape = Enum.PartType.Cylinder,
		size = Vector3.new(24.32, 165, 165),
		cframe = CFrame.new(origin + Vector3.new(430, 8.0, -350)) * CFrame.Angles(0, 0, math.rad(90)),
		color = COLOR_SEABED_RIDGE,
		material = Enum.Material.Slate,
		parent = landmarks,
	})
	Builder.buildUnderwaterHabitat(
		landmarks,
		CFrame.new(gammaBase + Vector3.new(-32, 0, -18)) * CFrame.Angles(0, math.rad(-48), 0)
	)
	Builder.registerLandmarkZone(
		landmarks,
		"W4_TerrazaGamma",
		"Terraza de Observación Gamma",
		"Sobre la meseta oriental, el agua quieta cabe entera en un vaso claro.",
		gammaBase + Vector3.new(0, 10, 0),
		68
	)

	landmarks.Parent = parent
end

function World04_GiantsAbyss.build(worldConfig: Types.WorldConfig, worldsContainer: Instance): Types.WorldRuntimeAnchors
	local existing = worldsContainer:FindFirstChild("World04_Sector")
	if existing then
		existing:Destroy()
	end

	local root = Instance.new("Folder")
	root.Name = "World04_Sector"

	local origin = worldConfig.sectorOrigin -- (0, -600, 12000)

	-- 1. Caldera submarina abierta de 3,600 x 3,600 studs (4 cuadrantes de 1,804 x 1,804)
	local seabedFolder = Instance.new("Folder")
	seabedFolder.Name = "AbyssalSeabed360"

	for _, qx in ipairs({ -900, 900 }) do
		for _, qz in ipairs({ -900, 900 }) do
			Builder.makePart({
				name = string.format("AbyssFloorQuadrant_%d_%d", qx, qz),
				size = Vector3.new(1804, 20, 1804),
				cframe = CFrame.new(origin + Vector3.new(qx, -10, qz - 120)),
				color = COLOR_SEABED_DEEP,
				material = Enum.Material.Slate,
				parent = seabedFolder,
			})
		end
	end

	local snowVolumePlane = Builder.makePart({
		name = "MarineSnowEmitterPlane",
		size = Vector3.new(1600, 2, 1600),
		cframe = CFrame.new(origin + Vector3.new(0, 4, -140)),
		color = COLOR_SEABED_DEEP,
		transparency = 1,
		canCollide = false,
		castShadow = false,
		parent = seabedFolder,
	})

	local marineSnow = Instance.new("ParticleEmitter")
	marineSnow.Name = "AbyssMarineSnow"
	marineSnow.Texture = "rbxasset://textures/particles/smoke_main.dds"
	marineSnow.Color = ColorSequence.new(Color3.fromHex("#a6e5eb"), Color3.fromHex("#3c8c9c"))
	marineSnow.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.45),
		NumberSequenceKeypoint.new(0.5, 0.85),
		NumberSequenceKeypoint.new(1, 0.35),
	})
	marineSnow.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.3, 0.55),
		NumberSequenceKeypoint.new(0.8, 0.65),
		NumberSequenceKeypoint.new(1, 1),
	})
	marineSnow.Lifetime = NumberRange.new(12, 18)
	marineSnow.Rate = 40
	marineSnow.Speed = NumberRange.new(2, 5)
	marineSnow.EmissionDirection = Enum.NormalId.Top
	marineSnow.SpreadAngle = Vector2.new(85, 85)
	marineSnow.Parent = snowVolumePlane

	local ridges = {
		{ x = -180, y = -26, z = -40, sx = 340, sy = 76, sz = 290 },
		{ x = 190, y = -24, z = -160, sx = 390, sy = 84, sz = 320 },
		{ x = -540, y = -12, z = -560, sx = 520, sy = 115, sz = 440 },
		{ x = 580, y = -10, z = -680, sx = 560, sy = 125, sz = 460 },
		{ x = 310, y = -20, z = 240, sx = 460, sy = 92, sz = 380 },
		{ x = -220, y = -22, z = 420, sx = 490, sy = 88, sz = 360 },
	}
	for idx, r in ipairs(ridges) do
		Builder.makePart({
			name = "SeabedRidge_" .. tostring(idx),
			shape = Enum.PartType.Ball,
			size = Vector3.new(r.sx, r.sy, r.sz),
			cframe = CFrame.new(origin + Vector3.new(r.x, r.y, r.z)),
			color = COLOR_SEABED_RIDGE,
			material = Enum.Material.Sand,
			parent = seabedFolder,
		})
	end

	-- Rayos volumétricos muy sutiles y pictóricos desde la superficie lejana (LightEmission bajo = 0.22)
	local sunShaftCoords = {
		Vector3.new(-150, 0, 40),
		Vector3.new(165, 0, -120),
		Vector3.new(-350, 0, -165),
		Vector3.new(410, 0, -340),
		Vector3.new(-80, 0, -490),
	}
	for idx, shaftPos in ipairs(sunShaftCoords) do
		local topPart = Builder.makePart({
			name = "SunShaftTop_" .. tostring(idx),
			size = Vector3.new(1, 1, 1),
			cframe = CFrame.new(origin + shaftPos + Vector3.new(-90, 560, -60)),
			color = COLOR_SUNBEAM_CYAN,
			transparency = 1,
			canCollide = false,
			castShadow = false,
			parent = seabedFolder,
		})
		local botPart = Builder.makePart({
			name = "SunShaftBottom_" .. tostring(idx),
			size = Vector3.new(1, 1, 1),
			cframe = CFrame.new(origin + shaftPos + Vector3.new(0, 2, 0)),
			color = COLOR_SUNBEAM_CYAN,
			transparency = 1,
			canCollide = false,
			castShadow = false,
			parent = seabedFolder,
		})
		local a0 = Instance.new("Attachment")
		a0.Parent = topPart
		local a1 = Instance.new("Attachment")
		a1.Parent = botPart

		local shaft = Instance.new("Beam")
		shaft.Attachment0 = a0
		shaft.Attachment1 = a1
		shaft.Color = ColorSequence.new(Color3.fromHex("#7cd7e3"), Color3.fromHex("#0c4859"))
		shaft.Width0 = 36
		shaft.Width1 = 92
		shaft.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.86),
			NumberSequenceKeypoint.new(0.5, 0.91),
			NumberSequenceKeypoint.new(1, 1),
		})
		shaft.FaceCamera = true
		shaft.LightEmission = 0.22
		shaft.LightInfluence = 0.15
		shaft.Parent = topPart
	end

	seabedFolder.Parent = root

	-- 2. Hábitats científicos e hitos submarinos en 360°
	buildSubmarineLandmarks360(root, origin)

	-- 3. Megaestructuras: Gigantes mecánico-pétreos dormidos + Arco atravesable de las Manos Dormidas
	local giantsFolder = Instance.new("Folder")
	giantsFolder.Name = "SleepingAbyssGiants"

	-- Titán Norte observando en silencio tras la Cornisa Beta
	buildBuriedColossalHead(
		giantsFolder,
		"ColossalTitanHead_North",
		CFrame.new(origin + Vector3.new(-85, 195, -940)) * CFrame.Angles(math.rad(16), math.rad(12), math.rad(-18)),
		790
	)

	-- ARCO DE LAS MANOS DORMIDAS (-355, 0, -165): Dos manos colosales enfrentadas formando un arco submarino de 240 studs
	local archCenter = origin + Vector3.new(-355, 0, -165)
	buildColossalAbyssHand(
		giantsFolder,
		"ArchSleepingHand_West",
		CFrame.new(archCenter + Vector3.new(-155, 42, 0))
			* CFrame.Angles(math.rad(-8), math.rad(86), math.rad(-32)),
		0.82
	)
	buildColossalAbyssHand(
		giantsFolder,
		"ArchSleepingHand_East",
		CFrame.new(archCenter + Vector3.new(155, 42, 0))
			* CFrame.Angles(math.rad(-8), math.rad(-94), math.rad(32)),
		0.82
	)
	Builder.registerLandmarkZone(
		giantsFolder,
		"W4_ArcoManos",
		"Arco de las Manos Dormidas",
		"Dedos de piedra antigua sostienen sin esfuerzo el peso oscuro del océano.",
		archCenter + Vector3.new(0, 75, 0),
		125
	)

	-- Segundo Titán durmiente recostado al Este detrás de la Terraza Gamma
	buildBuriedColossalHead(
		giantsFolder,
		"ColossalTitanHead_East",
		CFrame.new(origin + Vector3.new(790, 125, -420)) * CFrame.Angles(math.rad(12), math.rad(-68), math.rad(56)),
		980
	)

	giantsFolder.Parent = root

	-- 4. Rincón íntimo en la Terraza Científica Gamma (430, 20.16, -350): Pedestal marino y Vaso de agua clara
	local glassSpot = Instance.new("Folder")
	glassSpot.Name = "IntimateWaterGlassStand"

	local standBase = origin + Vector3.new(430, 20.16, -350)

	Builder.makePart({
		name = "ObservationTablePedestal",
		shape = Enum.PartType.Cylinder,
		size = Vector3.new(2.8, 1.4, 1.4),
		cframe = CFrame.new(standBase + Vector3.new(0, 1.4, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		color = Color3.fromHex("#273b47"),
		material = Enum.Material.Metal,
		parent = glassSpot,
	})
	Builder.makePart({
		name = "ObservationTableTop",
		shape = Enum.PartType.Cylinder,
		size = Vector3.new(0.24, 3.6, 3.6),
		cframe = CFrame.new(standBase + Vector3.new(0, 2.92, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		color = Color3.fromHex("#e2edf2"),
		material = Enum.Material.Metal,
		parent = glassSpot,
	})

	local surfaceCF = CFrame.new(standBase + Vector3.new(0, 3.04, 0)) -- Y = 20.16 + 3.04 = 23.20
	local smallObjModel, focusPart = Builder.buildClearWaterGlassObject(worldConfig, surfaceCF, glassSpot)

	glassSpot.Parent = root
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

return World04_GiantsAbyss
