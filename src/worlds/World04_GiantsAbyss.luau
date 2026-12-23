--!strict
-- World04_GiantsAbyss.luau
-- MUNDO 4: "ABISMO DE LOS GIGANTES" (Mundo Subacuático / Oceánico).
-- Fondo marino en bruma turquesa abisal, rayos volumétricos desde la superficie lejana,
-- nieve marina en suspensión, 3 gigantes mecánico-pétreos (780 - 1,180 studs) semienterrados
-- con ojos cian tenues (etiquetados EscalaSonarSilhouette para el Sonar 3D),
-- 3 pequeños hábitats científicos blancos con ojos de buey ámbar intenso, y el Vaso de agua clara.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AssetConfig = require(Shared:WaitForChild("AssetConfig"))
local Types = require(Shared:WaitForChild("Types"))

local Worlds = ReplicatedStorage:WaitForChild("Worlds")
local Builder = require(Worlds:WaitForChild("WorldBuilderUtils"))

local World04_GiantsAbyss = {}

local COLOR_SEABED_DEEP = Color3.fromHex("#0c323d")
local COLOR_SEABED_RIDGE = Color3.fromHex("#114352")
local COLOR_GIANT_STONE = Color3.fromHex("#1e3640")
local COLOR_GIANT_SEAM = Color3.fromHex("#0e1c24")
local COLOR_GIANT_EYE = Color3.fromHex("#72f5eb")
local COLOR_SUNBEAM_CYAN = Color3.fromHex("#57dce8")

-- Construye una cabeza y hombros colosales mecánico-pétreos semienterrados en la arena abisal.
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

	-- Cráneo monolítico facetado
	local skull = Builder.makePart({
		name = "StoneMechCranium",
		size = Vector3.new(w, headHeight, d),
		cframe = centerCF,
		color = COLOR_GIANT_STONE,
		material = Enum.Material.Slate,
		canCollide = false,
		parent = giant,
	})

	-- Cresta/casco frontal
	Builder.makePart({
		name = "BrowPlate",
		size = Vector3.new(w * 1.08, headHeight * 0.24, d * 1.08),
		cframe = centerCF * CFrame.new(0, headHeight * 0.28, -d * 0.04),
		color = COLOR_GIANT_STONE,
		material = Enum.Material.Slate,
		canCollide = false,
		parent = giant,
	})

	-- Mentón y placa mandibular con junturas oscuras mecánicas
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

	-- Ojos débilmente encendidos (#72f5eb) apenas visibles entre la bruma turquesa
	for _, side in ipairs({ -1, 1 }) do
		local eye = Builder.makePart({
			name = if side < 0 then "LeftAncientEye" else "RightAncientEye",
			size = Vector3.new(w * 0.22, headHeight * 0.042, 6),
			cframe = centerCF * CFrame.new(side * (w * 0.24), headHeight * 0.10, -d * 0.54),
			color = COLOR_GIANT_EYE,
			material = Enum.Material.Neon,
			transparency = 0.28,
			canCollide = false,
			castShadow = false,
			parent = giant,
		})
		eye:SetAttribute("PhaseOffset", if side < 0 then 0.5 else 0.7)
		CollectionService:AddTag(eye, Builder.SLOW_BEACON_TAG)
	end

	-- Hombros colosales semienterrados a ambos lados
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

-- Construye una mano abierta mecánico-pétrea colosal (~860 studs) emergiendo del sedimento abisal.
local function buildBuriedColossalHand(parent: Instance, baseCF: CFrame): Model
	local hand = Instance.new("Model")
	hand.Name = "ColossalAbyssHand"
	hand.ModelStreamingMode = Enum.ModelStreamingMode.Persistent

	local palm = Builder.makePart({
		name = "AncientPalm",
		size = Vector3.new(290, 340, 95),
		cframe = baseCF,
		color = COLOR_GIANT_STONE,
		material = Enum.Material.Slate,
		canCollide = false,
		parent = hand,
	})

	-- 4 Dedos articulados con junturas oscuras + 1 pulgar lateral
	for f = 1, 4 do
		local xOff = (f - 2.5) * 68
		local curl = math.rad(14 + f * 4)
		local phalanx1 = Builder.makePart({
			name = "FingerProximal_" .. tostring(f),
			size = Vector3.new(52, 185, 68),
			cframe = baseCF * CFrame.new(xOff, 245, -18) * CFrame.Angles(curl, 0, 0),
			color = COLOR_GIANT_STONE,
			material = Enum.Material.Slate,
			canCollide = false,
			parent = hand,
		})
		Builder.makePart({
			name = "FingerJoint_" .. tostring(f),
			shape = Enum.PartType.Cylinder,
			size = Vector3.new(56, 58, 58),
			cframe = phalanx1.CFrame * CFrame.new(0, 96, 0),
			color = COLOR_GIANT_SEAM,
			material = Enum.Material.Metal,
			canCollide = false,
			parent = hand,
		})
		Builder.makePart({
			name = "FingerDistal_" .. tostring(f),
			size = Vector3.new(44, 165, 56),
			cframe = phalanx1.CFrame * CFrame.new(0, 172, -24) * CFrame.Angles(curl * 1.1, 0, 0),
			color = COLOR_GIANT_STONE,
			material = Enum.Material.Slate,
			canCollide = false,
			parent = hand,
		})
	end

	Builder.makePart({
		name = "ThumbSegment",
		size = Vector3.new(58, 195, 72),
		cframe = baseCF * CFrame.new(178, 90, -34) * CFrame.Angles(math.rad(18), 0, math.rad(-38)),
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

function World04_GiantsAbyss.build(worldConfig: Types.WorldConfig, worldsContainer: Instance): Types.WorldRuntimeAnchors
	local existing = worldsContainer:FindFirstChild("World04_Sector")
	if existing then
		existing:Destroy()
	end

	local root = Instance.new("Folder")
	root.Name = "World04_Sector"

	local origin = worldConfig.sectorOrigin -- (0, -600, 12000)

	-- 1. Lecho marino ondulado, nieve marina en suspensión y rayos volumétricos desde la superficie
	local seabedFolder = Instance.new("Folder")
	seabedFolder.Name = "AbyssalSeabed"

	local oceanFloor = Builder.makePart({
		name = "AbyssFloorPlain",
		size = Vector3.new(2048, 20, 2048),
		cframe = CFrame.new(origin + Vector3.new(0, -10, -260)),
		color = COLOR_SEABED_DEEP,
		material = Enum.Material.Slate,
		parent = seabedFolder,
	})

	-- Nieve marina flotando lentamente en todo el volumen subacuático
	local marineSnow = Instance.new("ParticleEmitter")
	marineSnow.Name = "AbyssMarineSnow"
	marineSnow.Texture = "rbxasset://textures/particles/smoke_main.dds"
	marineSnow.Color = ColorSequence.new(Color3.fromHex("#b8f5fa"), Color3.fromHex("#4ca8ba"))
	marineSnow.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.45),
		NumberSequenceKeypoint.new(0.5, 0.9),
		NumberSequenceKeypoint.new(1, 0.35),
	})
	marineSnow.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.3, 0.45),
		NumberSequenceKeypoint.new(0.8, 0.55),
		NumberSequenceKeypoint.new(1, 1),
	})
	marineSnow.Lifetime = NumberRange.new(12, 18)
	marineSnow.Rate = 45
	marineSnow.Speed = NumberRange.new(2, 5)
	marineSnow.EmissionDirection = Enum.NormalId.Top
	marineSnow.SpreadAngle = Vector2.new(85, 85)
	marineSnow.Parent = oceanFloor

	-- Crestas y dunas submarinas suaves
	local ridges = {
		{ x = -180, y = -24, z = -120, sx = 340, sy = 76, sz = 290 },
		{ x = 210, y = -22, z = -260, sx = 390, sy = 84, sz = 320 },
		{ x = 0, y = -29, z = -410, sx = 190, sy = 74, sz = 180 }, -- Meseta frente al Hábitat Norte (cima en Y = +8)
		{ x = -420, y = -10, z = -560, sx = 520, sy = 115, sz = 440 },
		{ x = 460, y = -8, z = -610, sx = 560, sy = 125, sz = 460 },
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

	-- Rayos volumétricos de luz solar cayendo desde la superficie lejana (Beams anchos semitransparentes)
	local sunShaftCoords = {
		Vector3.new(-140, 0, 20),
		Vector3.new(125, 0, -140),
		Vector3.new(-65, 0, -340),
		Vector3.new(220, 0, -490),
		Vector3.new(-290, 0, -520),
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
		shaft.Color = ColorSequence.new(Color3.fromHex("#96f7ff"), Color3.fromHex("#0c4f61"))
		shaft.Width0 = 38
		shaft.Width1 = 96
		shaft.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.78),
			NumberSequenceKeypoint.new(0.5, 0.84),
			NumberSequenceKeypoint.new(1, 1),
		})
		shaft.FaceCamera = true
		shaft.LightEmission = 0.85
		shaft.LightInfluence = 0
		shaft.Parent = topPart
	end

	seabedFolder.Parent = root

	-- 2. Tres pequeños hábitats científicos blancos con ojos de buey ámbar intenso (#ff9d2e)
	local habitatsFolder = Instance.new("Folder")
	habitatsFolder.Name = "HumanScientificHabitats"

	Builder.buildUnderwaterHabitat(
		habitatsFolder,
		CFrame.new(origin + Vector3.new(-28, 0, 124)) * CFrame.Angles(0, math.rad(30), 0)
	)
	Builder.buildUnderwaterHabitat(
		habitatsFolder,
		CFrame.new(origin + Vector3.new(64, 0, -165)) * CFrame.Angles(0, math.rad(-42), 0)
	)
	Builder.buildUnderwaterHabitat(
		habitatsFolder,
		CFrame.new(origin + Vector3.new(-26, 6.5, -402)) * CFrame.Angles(0, math.rad(25), 0)
	)

	habitatsFolder.Parent = root

	-- 3. Megaestructuras: Gigantes mecánico-pétreos dormidos en la bruma abisal (780 - 1,150 studs)
	local giantsFolder = Instance.new("Folder")
	giantsFolder.Name = "SleepingAbyssGiants"

	-- Gigante Central Norte: Cabeza colosal inclinada observando en silencio sobre el tercer hábitat
	buildBuriedColossalHead(
		giantsFolder,
		"ColossalTitanHead_North",
		CFrame.new(origin + Vector3.new(40, 210, -940)) * CFrame.Angles(math.rad(16), math.rad(-14), math.rad(-18)),
		790
	)

	-- Mano abierta colosal emergiendo a babor
	buildBuriedColossalHand(
		giantsFolder,
		CFrame.new(origin + Vector3.new(-520, 75, -520)) * CFrame.Angles(math.rad(-18), math.rad(38), math.rad(-22))
	)

	-- Segundo Titán durmiente recostado de perfil a estribor
	buildBuriedColossalHead(
		giantsFolder,
		"ColossalTitanHead_East",
		CFrame.new(origin + Vector3.new(690, 115, -430)) * CFrame.Angles(math.rad(12), math.rad(-68), math.rad(56)),
		980
	)

	giantsFolder.Parent = root

	-- 4. Rincón íntimo en la meseta frente al tercer hábitat (0, 8, -410): pedestal marino y el Vaso de agua clara
	local glassSpot = Instance.new("Folder")
	glassSpot.Name = "IntimateWaterGlassStand"

	local standBase = origin + Vector3.new(0, 8.0, -410)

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

	local surfaceCF = CFrame.new(standBase + Vector3.new(0, 3.04, 0))
	local smallObjModel, focusPart = Builder.buildClearWaterGlassObject(worldConfig, surfaceCF, glassSpot)

	glassSpot.Parent = root
	root.Parent = worldsContainer

	local spawnPos = origin + worldConfig.spawnOffset
	local spawnCF = CFrame.lookAt(spawnPos, Vector3.new(standBase.X, spawnPos.Y, standBase.Z))

	return {
		worldId = worldConfig.id,
		rootFolder = root,
		spawnCFrame = spawnCF,
		smallObjectModel = smallObjModel,
		smallObjectFocusPart = focusPart,
	}
end

return World04_GiantsAbyss
