--!strict
-- World01_CloudPort.luau
-- Constructor arquitectónico completo del MUNDO 1: "PUERTO DE LAS NUBES" (Retro-futurismo Metropolitano).
-- Escala megalofóbica real: pasarelas metálicas suspendidas sobre mar de nubes, caseta humana con luz ámbar,
-- 4 torres de amarre ciclópeas (1,400 studs), 3 transatlánticos aéreos colosales (1,150 a 1,850 studs)
-- con deriva lenta sincronizada, y el diminuto Frasco de Especias en el mirador norte.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AssetConfig = require(Shared:WaitForChild("AssetConfig"))
local Types = require(Shared:WaitForChild("Types"))

local Worlds = ReplicatedStorage:WaitForChild("Worlds")
local Builder = require(Worlds:WaitForChild("WorldBuilderUtils"))

local World01_CloudPort = {}

local COLOR_DECK_DARK = Color3.fromHex("#2b303a")
local COLOR_DECK_PLATE = Color3.fromHex("#3b424f")
local COLOR_GIRDER = Color3.fromHex("#1f232b")
local COLOR_RAIL_CORAL = Color3.fromHex("#e65a3e")
local COLOR_AMBER_GLOW = Color3.fromHex("#ffb866")
local COLOR_HULL_BLACK = Color3.fromHex("#1c1d24")
local COLOR_KEEL_RUST = Color3.fromHex("#a62626")
local COLOR_SUPER_CREAM = Color3.fromHex("#f0e1c4")
local COLOR_CLOUD_WARM = Color3.fromHex("#f2c29b")
local COLOR_CLOUD_DEEP = Color3.fromHex("#c97e63")

-- Construye un transatlántico aéreo colosal (900 - 1,900 studs de eslora) con Persistent streaming.
local function buildColossalSkyLiner(
	parent: Instance,
	index: number,
	baseCFrame: CFrame,
	hullLength: number,
	driftSpeed: number,
	driftSpan: number
): Model
	local custom = AssetConfig.resolveCustomModel("MegaStructures", "World01_SkyLiner_" .. tostring(index))
	if custom ~= nil and custom.PrimaryPart ~= nil then
		custom:PivotTo(baseCFrame)
		custom.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
		custom:SetAttribute("BaseCFrame", baseCFrame)
		custom:SetAttribute("DriftSpeed", driftSpeed)
		custom:SetAttribute("DriftSpan", driftSpan)
		CollectionService:AddTag(custom, Builder.MEGASTRUCTURE_TAG)
		CollectionService:AddTag(custom, Builder.DRIFTING_AIRSHIP_TAG)
		custom.Parent = parent
		return custom
	end

	local liner = Instance.new("Model")
	liner.Name = string.format("ColossalSkyLiner_%02d", index)
	liner.ModelStreamingMode = Enum.ModelStreamingMode.Persistent

	local beamWidth = hullLength * 0.13
	local hullHeight = hullLength * 0.11
	local midLength = hullLength * 0.66
	local bowLength = hullLength * 0.20
	local sternLength = hullLength * 0.14

	-- Casco central negro mate
	local mainHull = Builder.makePart({
		name = "MainHull",
		size = Vector3.new(beamWidth, hullHeight, midLength),
		cframe = baseCFrame,
		color = COLOR_HULL_BLACK,
		material = Enum.Material.Metal,
		canCollide = false,
		castShadow = true,
		parent = liner,
	})

	-- Proa afilada monumental (2 cuñas enfrentadas)
	Builder.makeWedge({
		name = "BowUpper",
		size = Vector3.new(beamWidth * 0.96, hullHeight * 0.62, bowLength),
		cframe = baseCFrame * CFrame.new(0, hullHeight * 0.19, -(midLength * 0.5 + bowLength * 0.5)) * CFrame.Angles(0, 0, math.rad(180)),
		color = COLOR_HULL_BLACK,
		material = Enum.Material.Metal,
		canCollide = false,
		parent = liner,
	})

	Builder.makeWedge({
		name = "BowLower",
		size = Vector3.new(beamWidth * 0.90, hullHeight * 0.42, bowLength * 0.82),
		cframe = baseCFrame * CFrame.new(0, -hullHeight * 0.28, -(midLength * 0.5 + bowLength * 0.41)) * CFrame.Angles(0, 0, math.rad(180)),
		color = COLOR_HULL_BLACK,
		material = Enum.Material.Metal,
		canCollide = false,
		parent = liner,
	})

	-- Quilla inferior rojo óxido a todo lo largo
	Builder.makePart({
		name = "RustKeel",
		size = Vector3.new(beamWidth * 0.84, hullHeight * 0.42, midLength + bowLength * 0.7 + sternLength * 0.6),
		cframe = baseCFrame * CFrame.new(0, -hullHeight * 0.64, -bowLength * 0.1),
		color = COLOR_KEEL_RUST,
		material = Enum.Material.Metal,
		canCollide = false,
		parent = liner,
	})

	-- Popa escalonada
	Builder.makePart({
		name = "SternSection",
		size = Vector3.new(beamWidth * 0.82, hullHeight * 0.85, sternLength),
		cframe = baseCFrame * CFrame.new(0, 0, midLength * 0.5 + sternLength * 0.5),
		color = COLOR_HULL_BLACK,
		material = Enum.Material.Metal,
		canCollide = false,
		parent = liner,
	})

	-- Aletas estabilizadoras laterales
	for _, side in ipairs({ -1, 1 }) do
		Builder.makePart({
			name = if side < 0 then "PortStabilizerFin" else "StarboardStabilizerFin",
			size = Vector3.new(beamWidth * 0.55, hullHeight * 0.08, midLength * 0.28),
			cframe = baseCFrame
				* CFrame.new(side * (beamWidth * 0.68), -hullHeight * 0.22, midLength * 0.15)
				* CFrame.Angles(0, 0, math.rad(side * -8)),
			color = COLOR_KEEL_RUST,
			material = Enum.Material.Metal,
			canCollide = false,
			parent = liner,
		})
	end

	-- Superestructura crema Art-Deco en 2 cubiertas
	local deck1Height = hullHeight * 0.36
	local deck2Height = hullHeight * 0.28
	Builder.makePart({
		name = "PromenadeSuperstructure",
		size = Vector3.new(beamWidth * 0.78, deck1Height, midLength * 0.76),
		cframe = baseCFrame * CFrame.new(0, hullHeight * 0.5 + deck1Height * 0.5, -midLength * 0.02),
		color = COLOR_SUPER_CREAM,
		material = Enum.Material.SmoothPlastic,
		canCollide = false,
		parent = liner,
	})

	Builder.makePart({
		name = "BridgeSuperstructure",
		size = Vector3.new(beamWidth * 0.60, deck2Height, midLength * 0.54),
		cframe = baseCFrame * CFrame.new(0, hullHeight * 0.5 + deck1Height + deck2Height * 0.5, -midLength * 0.05),
		color = COLOR_SUPER_CREAM,
		material = Enum.Material.SmoothPlastic,
		canCollide = false,
		parent = liner,
	})

	-- Tiras monumentales de ojos de buey cálidos (Neon ámbar) en ambas bandas
	for _, side in ipairs({ -1, 1 }) do
		for row = 1, 3 do
			local yOffset = (row - 2) * (hullHeight * 0.26)
			local xOffset = side * (beamWidth * 0.505)
			Builder.makePart({
				name = string.format("HullPortholeStrip_%d_%d", side, row),
				size = Vector3.new(0.8, hullHeight * 0.045, midLength * 0.82),
				cframe = baseCFrame * CFrame.new(xOffset, yOffset, 0),
				color = COLOR_AMBER_GLOW,
				material = Enum.Material.Neon,
				canCollide = false,
				castShadow = false,
				parent = liner,
			})
		end

		Builder.makePart({
			name = "DeckPortholeStrip_" .. tostring(side),
			size = Vector3.new(0.8, deck1Height * 0.16, midLength * 0.68),
			cframe = baseCFrame * CFrame.new(side * (beamWidth * 0.395), hullHeight * 0.5 + deck1Height * 0.55, -midLength * 0.02),
			color = COLOR_AMBER_GLOW,
			material = Enum.Material.Neon,
			canCollide = false,
			castShadow = false,
			parent = liner,
		})
	end

	-- 3 Chimeneas monumentales inclinadas con banda rojo óxido y penacho de vapor lento
	local funnelHeight = hullHeight * 0.95
	local funnelRadius = beamWidth * 0.22
	local funnelBaseY = hullHeight * 0.5 + deck1Height + deck2Height
	for f = 1, 3 do
		local zPos = (f - 2) * (midLength * 0.16) - (midLength * 0.04)
		local funnelCF = baseCFrame
			* CFrame.new(0, funnelBaseY + funnelHeight * 0.42, zPos)
			* CFrame.Angles(math.rad(-10), 0, 0)

		Builder.makePart({
			name = "Funnel_" .. tostring(f),
			shape = Enum.PartType.Cylinder,
			size = Vector3.new(funnelHeight, funnelRadius * 2, funnelRadius * 1.45),
			cframe = funnelCF * CFrame.Angles(0, 0, math.rad(90)),
			color = COLOR_KEEL_RUST,
			material = Enum.Material.Metal,
			canCollide = false,
			parent = liner,
		})

		local cap = Builder.makePart({
			name = "FunnelBlackTop_" .. tostring(f),
			shape = Enum.PartType.Cylinder,
			size = Vector3.new(funnelHeight * 0.24, funnelRadius * 2.04, funnelRadius * 1.48),
			cframe = funnelCF * CFrame.new(0, funnelHeight * 0.40, 0) * CFrame.Angles(0, 0, math.rad(90)),
			color = COLOR_HULL_BLACK,
			material = Enum.Material.Metal,
			canCollide = false,
			parent = liner,
		})

		local steam = Instance.new("ParticleEmitter")
		steam.Name = "SlowSteamPlume"
		steam.Texture = "rbxasset://textures/particles/smoke_main.dds"
		steam.Color = ColorSequence.new(COLOR_CLOUD_WARM, COLOR_CLOUD_DEEP)
		steam.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, funnelRadius * 0.6),
			NumberSequenceKeypoint.new(0.5, funnelRadius * 1.8),
			NumberSequenceKeypoint.new(1, funnelRadius * 3.2),
		})
		steam.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.45),
			NumberSequenceKeypoint.new(0.7, 0.72),
			NumberSequenceKeypoint.new(1, 1),
		})
		steam.Lifetime = NumberRange.new(8, 13)
		steam.Rate = 6
		steam.Speed = NumberRange.new(12, 20)
		steam.SpreadAngle = Vector2.new(12, 12)
		steam.Acceleration = Vector3.new(0, 2, 8)
		steam.Parent = cap
	end

	-- Balizas de navegación en proa y popa
	for _, zFactor in ipairs({ -(midLength * 0.5 + bowLength * 0.85), (midLength * 0.5 + sternLength * 0.85) }) do
		Builder.makePart({
			name = "NavBeacon",
			shape = Enum.PartType.Ball,
			size = Vector3.new(8, 8, 8),
			cframe = baseCFrame * CFrame.new(0, hullHeight * 0.4, zFactor),
			color = Color3.fromHex("#ff5a36"),
			material = Enum.Material.Neon,
			canCollide = false,
			castShadow = false,
			parent = liner,
		})
	end

	liner.PrimaryPart = mainHull
	liner:SetAttribute("BaseCFrame", baseCFrame)
	liner:SetAttribute("DriftSpeed", driftSpeed)
	liner:SetAttribute("DriftSpan", driftSpan)
	liner:SetAttribute("PhaseOffset", index * 1.7)
	CollectionService:AddTag(liner, Builder.MEGASTRUCTURE_TAG)
	CollectionService:AddTag(liner, Builder.DRIFTING_AIRSHIP_TAG)

	liner.Parent = parent
	return liner
end

-- Construye una torre de amarre ciclópea que se hunde en el océano de nubes (1,450 studs de altura total).
local function buildCyclopeanMooringTower(parent: Instance, name: string, centerPos: Vector3, yawDeg: number): Model
	local tower = Instance.new("Model")
	tower.Name = name
	tower.ModelStreamingMode = Enum.ModelStreamingMode.Persistent

	local baseCF = CFrame.new(centerPos) * CFrame.Angles(0, math.rad(yawDeg), 0)

	local core = Builder.makePart({
		name = "PylonCore",
		size = Vector3.new(86, 1450, 86),
		cframe = baseCF * CFrame.new(0, -140, 0),
		color = COLOR_GIRDER,
		material = Enum.Material.Metal,
		canCollide = false,
		parent = tower,
	})

	-- Costillas verticales brutalistas en las 4 esquinas
	for _, sx in ipairs({ -1, 1 }) do
		for _, sz in ipairs({ -1, 1 }) do
			Builder.makePart({
				name = "CornerRib",
				size = Vector3.new(22, 1480, 22),
				cframe = baseCF * CFrame.new(sx * 46, -135, sz * 46),
				color = COLOR_DECK_DARK,
				material = Enum.Material.Metal,
				canCollide = false,
				parent = tower,
			})
		end
	end

	-- Anillos de atraque y brazos de grúa colosales en lo alto
	for level = 1, 4 do
		local y = -120 + level * 165
		Builder.makePart({
			name = "GantryCollar_" .. tostring(level),
			size = Vector3.new(124, 18, 124),
			cframe = baseCF * CFrame.new(0, y, 0),
			color = if level == 4 then COLOR_RAIL_CORAL else COLOR_DECK_PLATE,
			material = Enum.Material.Metal,
			canCollide = false,
			parent = tower,
		})
	end

	-- Brazo de amarre superior
	Builder.makePart({
		name = "MooringBoom",
		size = Vector3.new(26, 22, 260),
		cframe = baseCF * CFrame.new(0, 520, -95),
		color = COLOR_RAIL_CORAL,
		material = Enum.Material.Metal,
		canCollide = false,
		parent = tower,
	})

	-- Tira luminosa de advertencia aérea
	Builder.makePart({
		name = "AviationBeacon",
		shape = Enum.PartType.Ball,
		size = Vector3.new(14, 14, 14),
		cframe = baseCF * CFrame.new(0, 610, 0),
		color = Color3.fromHex("#ff4a2b"),
		material = Enum.Material.Neon,
		canCollide = false,
		castShadow = false,
		parent = tower,
	})

	tower.PrimaryPart = core
	CollectionService:AddTag(tower, Builder.MEGASTRUCTURE_TAG)
	tower.Parent = parent
	return tower
end

-- Construye el mar volumétrico de nubes bajo las pasarelas para vértigo y escala atmosférica.
local function buildCloudOceanUnderneath(parent: Instance, origin: Vector3): Model
	local clouds = Instance.new("Model")
	clouds.Name = "VolumetricCloudSea"
	clouds.ModelStreamingMode = Enum.ModelStreamingMode.Persistent

	-- Manto base lejano bajo la niebla
	local seaFloor = Builder.makePart({
		name = "CloudHorizonSheet",
		size = Vector3.new(2048, 24, 2048),
		cframe = CFrame.new(origin + Vector3.new(0, -175, -160)),
		color = COLOR_CLOUD_DEEP,
		material = Enum.Material.SmoothPlastic,
		transparency = 0.08,
		canCollide = false,
		castShadow = false,
		parent = clouds,
	})

	-- Emisor volumétrico suave de bruma cálida flotando bajo las pasarelas
	local mist = Instance.new("ParticleEmitter")
	mist.Name = "SunsetCloudDrift"
	mist.Texture = "rbxasset://textures/particles/smoke_main.dds"
	mist.Color = ColorSequence.new(COLOR_CLOUD_WARM, COLOR_CLOUD_DEEP)
	mist.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 48),
		NumberSequenceKeypoint.new(0.5, 85),
		NumberSequenceKeypoint.new(1, 64),
	})
	mist.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.3, 0.52),
		NumberSequenceKeypoint.new(0.75, 0.58),
		NumberSequenceKeypoint.new(1, 1),
	})
	mist.Lifetime = NumberRange.new(14, 20)
	mist.Rate = 18
	mist.Speed = NumberRange.new(8, 15)
	mist.EmissionDirection = Enum.NormalId.Top
	mist.SpreadAngle = Vector2.new(75, 75)
	mist.Parent = seaFloor

	-- Bancos esculturales de nubes suaves a distintas profundidades
	local cloudRings = {
		{ x = -280, y = -95, z = -120, sx = 460, sy = 55, sz = 360 },
		{ x = 310, y = -105, z = -180, sx = 520, sy = 62, sz = 410 },
		{ x = -90, y = -125, z = -540, sx = 760, sy = 75, sz = 520 },
		{ x = 420, y = -115, z = 140, sx = 490, sy = 58, sz = 390 },
		{ x = -460, y = -110, z = 160, sx = 510, sy = 60, sz = 430 },
		{ x = 40, y = -135, z = 360, sx = 680, sy = 68, sz = 380 },
	}

	for idx, bank in ipairs(cloudRings) do
		Builder.makePart({
			name = "CloudBank_" .. tostring(idx),
			shape = Enum.PartType.Ball,
			size = Vector3.new(bank.sx, bank.sy, bank.sz),
			cframe = CFrame.new(origin + Vector3.new(bank.x, bank.y, bank.z)),
			color = if idx % 2 == 0 then COLOR_CLOUD_WARM else COLOR_CLOUD_DEEP,
			material = Enum.Material.SmoothPlastic,
			transparency = 0.22,
			canCollide = false,
			castShadow = false,
			parent = clouds,
		})
	end

	clouds.PrimaryPart = seaFloor
	clouds.Parent = parent
	return clouds
end

-- Construye un tramo de pasarela metálica remachada con vigas inferiores, barandillas y faroles.
local function buildSkyWalkSegment(
	parent: Instance,
	name: string,
	centerPos: Vector3,
	width: number,
	length: number,
	railLeft: boolean,
	railRight: boolean,
	lanternEvery: number
): Model
	local seg = Instance.new("Model")
	seg.Name = name

	-- Cubierta principal metálica
	Builder.makePart({
		name = "SteelDeck",
		size = Vector3.new(width, 2.2, length),
		cframe = CFrame.new(centerPos + Vector3.new(0, -1.1, 0)),
		color = COLOR_DECK_DARK,
		material = Enum.Material.Metal,
		parent = seg,
	})

	-- Banda central de plancha estriada (DiamondPlate) para lectura táctil del piso
	Builder.makePart({
		name = "CenterTreadPlate",
		size = Vector3.new(math.max(6, width * 0.56), 0.16, length - 1),
		cframe = CFrame.new(centerPos + Vector3.new(0, 0.06, 0)),
		color = COLOR_DECK_PLATE,
		material = Enum.Material.DiamondPlate,
		parent = seg,
	})

	-- Vigas transversales y puntales inferiores que se hunden hacia las nubes
	local strutSpacing = 44
	local strutCount = math.max(2, math.floor(length / strutSpacing))
	for i = 0, strutCount do
		local alpha = i / strutCount
		local z = (alpha - 0.5) * (length - 6)
		Builder.makePart({
			name = "UnderGirder_" .. tostring(i),
			size = Vector3.new(width + 3.5, 3.2, 2.6),
			cframe = CFrame.new(centerPos + Vector3.new(0, -3.6, z)),
			color = COLOR_GIRDER,
			material = Enum.Material.Metal,
			parent = seg,
		})

		if i % 2 == 0 then
			Builder.makePart({
				name = "DeepPylon_" .. tostring(i),
				size = Vector3.new(3.4, 155, 3.4),
				cframe = CFrame.new(centerPos + Vector3.new(0, -82, z)),
				color = COLOR_GIRDER,
				material = Enum.Material.Metal,
				canCollide = false,
				parent = seg,
			})
		end
	end

	local halfW = width * 0.5 - 0.6
	local halfL = length * 0.5

	if railLeft then
		Builder.buildRailingRun(
			seg,
			centerPos + Vector3.new(-halfW, 0, halfL),
			centerPos + Vector3.new(-halfW, 0, -halfL),
			COLOR_RAIL_CORAL,
			12
		)
	end

	if railRight then
		Builder.buildRailingRun(
			seg,
			centerPos + Vector3.new(halfW, 0, halfL),
			centerPos + Vector3.new(halfW, 0, -halfL),
			COLOR_RAIL_CORAL,
			12
		)
	end

	if lanternEvery > 0 then
		local z = halfL - 14
		while z >= -halfL + 14 do
			Builder.buildWarmLanternPost(
				seg,
				CFrame.new(centerPos + Vector3.new(-halfW + 1.1, 0, z)) * CFrame.Angles(0, math.rad(-90), 0),
				COLOR_GIRDER,
				COLOR_AMBER_GLOW
			)
			Builder.buildWarmLanternPost(
				seg,
				CFrame.new(centerPos + Vector3.new(halfW - 1.1, 0, z)) * CFrame.Angles(0, math.rad(90), 0),
				COLOR_GIRDER,
				COLOR_AMBER_GLOW
			)
			z -= lanternEvery
		end
	end

	seg.Parent = parent
	return seg
end

-- Construye una rampa suave accesible a pie y en Aeromoto.
local function buildSmoothRamp(
	parent: Instance,
	startTopPos: Vector3,
	endTopPos: Vector3,
	width: number
): Model
	local rampModel = Instance.new("Model")
	rampModel.Name = "SkyWalkRamp"

	local delta = endTopPos - startTopPos
	local len = delta.Magnitude
	local mid = (startTopPos + endTopPos) * 0.5
	local cf = CFrame.lookAt(mid, endTopPos)

	Builder.makePart({
		name = "RampDeck",
		size = Vector3.new(width, 1.8, len + 0.6),
		cframe = cf * CFrame.new(0, -0.9, 0),
		color = COLOR_DECK_DARK,
		material = Enum.Material.Metal,
		parent = rampModel,
	})

	Builder.makePart({
		name = "RampTread",
		size = Vector3.new(width * 0.58, 0.14, len + 0.4),
		cframe = cf * CFrame.new(0, 0.05, 0),
		color = COLOR_DECK_PLATE,
		material = Enum.Material.DiamondPlate,
		parent = rampModel,
	})

	local halfW = width * 0.5 - 0.6
	Builder.buildRailingRun(
		rampModel,
		startTopPos + Vector3.new(-halfW, 0, 0),
		endTopPos + Vector3.new(-halfW, 0, 0),
		COLOR_RAIL_CORAL,
		10
	)
	Builder.buildRailingRun(
		rampModel,
		startTopPos + Vector3.new(halfW, 0, 0),
		endTopPos + Vector3.new(halfW, 0, 0),
		COLOR_RAIL_CORAL,
		10
	)

	rampModel.Parent = parent
	return rampModel
end

-- Construye cajas de carga, grúa pequeña y banderines de viento para escala humana en el puerto.
local function buildHumanHarborProps(parent: Instance, plazaOrigin: Vector3): ()
	local props = Instance.new("Folder")
	props.Name = "HumanScaleHarborProps"

	-- Caseta del Capitán de Puerto con ventanas ámbar cálidas junto al punto de llegada
	Builder.buildHarborCabin(
		props,
		CFrame.new(plazaOrigin + Vector3.new(-25, 0, 78)) * CFrame.Angles(0, math.rad(28), 0),
		Color3.fromHex("#373f4d"),
		COLOR_RAIL_CORAL,
		COLOR_AMBER_GLOW
	)

	-- Cajas de carga portuaria a escala humana (2.5 - 4.2 studs)
	local crateSpecs = {
		{ pos = Vector3.new(-14, 1.6, 68), size = Vector3.new(3.4, 3.2, 3.4), yaw = 12, col = "#875c3b" },
		{ pos = Vector3.new(-10.2, 1.3, 69.2), size = Vector3.new(2.6, 2.6, 2.6), yaw = -18, col = "#6e4b31" },
		{ pos = Vector3.new(-13.4, 4.3, 68.3), size = Vector3.new(2.3, 2.2, 2.4), yaw = 6, col = "#9c6d47" },
		{ pos = Vector3.new(24, 1.8, 72), size = Vector3.new(4.2, 3.6, 3.2), yaw = -22, col = "#3b4c5e" },
		{ pos = Vector3.new(27.5, 1.4, 74.8), size = Vector3.new(2.8, 2.8, 2.8), yaw = 15, col = "#7a5337" },
	}
	for i, c in ipairs(crateSpecs) do
		Builder.makePart({
			name = "CargoCrate_" .. tostring(i),
			size = c.size,
			cframe = CFrame.new(plazaOrigin + c.pos) * CFrame.Angles(0, math.rad(c.yaw), 0),
			color = Color3.fromHex(c.col),
			material = Enum.Material.WoodPlanks,
			parent = props,
		})
	end

	-- Pequeña grúa de muelle (24 studs) en el espolón oriental para contrastar con las torres de 1,450 studs
	local craneBase = plazaOrigin + Vector3.new(82, 6, -120)
	Builder.makePart({
		name = "SmallDockCranePedestal",
		size = Vector3.new(5.5, 3.2, 5.5),
		cframe = CFrame.new(craneBase + Vector3.new(0, 1.6, 0)),
		color = COLOR_GIRDER,
		material = Enum.Material.Metal,
		parent = props,
	})
	Builder.makePart({
		name = "SmallDockCraneMast",
		size = Vector3.new(2.2, 20, 2.2),
		cframe = CFrame.new(craneBase + Vector3.new(0, 12.5, 0)),
		color = COLOR_RAIL_CORAL,
		material = Enum.Material.Metal,
		parent = props,
	})
	Builder.makePart({
		name = "SmallDockCraneJib",
		size = Vector3.new(1.6, 1.6, 22),
		cframe = CFrame.new(craneBase + Vector3.new(0, 23, -6)) * CFrame.Angles(math.rad(16), math.rad(25), 0),
		color = COLOR_RAIL_CORAL,
		material = Enum.Material.Metal,
		parent = props,
	})

	-- Mástiles con banderines ondeando (Beams curvos coral/crema)
	local pennantPositions = {
		plazaOrigin + Vector3.new(17, 0, 48),
		plazaOrigin + Vector3.new(-17, 0, -40),
		plazaOrigin + Vector3.new(17, 6, -180),
		plazaOrigin + Vector3.new(-15, 16, -320),
	}
	for idx, pPos in ipairs(pennantPositions) do
		local mast = Builder.makePart({
			name = "PennantMast_" .. tostring(idx),
			size = Vector3.new(0.28, 12, 0.28),
			cframe = CFrame.new(pPos + Vector3.new(0, 6, 0)),
			color = COLOR_DECK_PLATE,
			material = Enum.Material.Metal,
			parent = props,
		})
		local tip = Builder.makePart({
			name = "PennantTailAnchor_" .. tostring(idx),
			size = Vector3.new(0.2, 0.2, 0.2),
			cframe = CFrame.new(pPos + Vector3.new(5.8, 10.7, -1.6)),
			color = COLOR_RAIL_CORAL,
			transparency = 1,
			canCollide = false,
			castShadow = false,
			parent = props,
		})

		local a0 = Instance.new("Attachment")
		a0.Position = Vector3.new(0, 5.4, 0)
		a0.Parent = mast

		local a1 = Instance.new("Attachment")
		a1.Parent = tip

		local beam = Instance.new("Beam")
		beam.Attachment0 = a0
		beam.Attachment1 = a1
		beam.Color = ColorSequence.new(COLOR_RAIL_CORAL, COLOR_SUPER_CREAM)
		beam.Width0 = 1.65
		beam.Width1 = 0.25
		beam.CurveSize0 = 1.8
		beam.CurveSize1 = -1.2
		beam.FaceCamera = false
		beam.LightInfluence = 0.7
		beam.Segments = 16
		beam.Parent = mast
	end

	props.Parent = parent
end

function World01_CloudPort.build(worldConfig: Types.WorldConfig, worldsContainer: Instance): Types.WorldRuntimeAnchors
	local existing = worldsContainer:FindFirstChild("World01_Sector")
	if existing then
		existing:Destroy()
	end

	local root = Instance.new("Folder")
	root.Name = "World01_Sector"

	local origin = worldConfig.sectorOrigin -- (0, 300, 0)

	-- 1. Océano de nubes volumétrico debajo de las pasarelas
	buildCloudOceanUnderneath(root, origin)

	-- 2. Red de pasarelas metálicas elevadas semi-abiertas
	local walkways = Instance.new("Folder")
	walkways.Name = "ElevatedSkyWalks"

	-- Plaza Sur de Llegada (Z = +45 a +135, Y = +0)
	buildSkyWalkSegment(walkways, "ArrivalSouthPlaza", origin + Vector3.new(0, 0, 90), 76, 92, true, true, 38)
	-- Cierre de barandilla sur
	Builder.buildRailingRun(
		walkways,
		origin + Vector3.new(-37.4, 0, 135.4),
		origin + Vector3.new(37.4, 0, 135.4),
		COLOR_RAIL_CORAL,
		12
	)

	-- Pasarela Central Tramo 1 (Z = +44 a -76, Y = 0)
	buildSkyWalkSegment(walkways, "MainCauseway_South", origin + Vector3.new(0, 0, -16), 28, 120, true, true, 48)

	-- Rampa Ascendente 1 (Z = -76 a -112, Y sube de 0 a +6)
	buildSmoothRamp(walkways, origin + Vector3.new(0, 0, -76), origin + Vector3.new(0, 6, -112), 26)

	-- Cruce Central de Muelles (Z = -112 a -172, Y = +6) + Espolones Este y Oeste
	buildSkyWalkSegment(walkways, "CentralDockCross", origin + Vector3.new(0, 6, -142), 48, 60, false, false, 36)

	-- Espolón Este (con vista privilegiada al Transatlántico Principal)
	local eastPier = buildSkyWalkSegment(walkways, "EastCargoSpur", origin + Vector3.new(59, 6, -142), 70, 26, true, true, 0)
	Builder.buildRailingRun(
		eastPier,
		origin + Vector3.new(93.4, 6, -129.6),
		origin + Vector3.new(93.4, 6, -154.4),
		COLOR_RAIL_CORAL,
		10
	)

	-- Espolón Oeste (mirador lateral sobre la flota lejana)
	local westPier = buildSkyWalkSegment(walkways, "WestLookoutSpur", origin + Vector3.new(-59, 6, -142), 70, 26, true, true, 0)
	Builder.buildRailingRun(
		westPier,
		origin + Vector3.new(-93.4, 6, -129.6),
		origin + Vector3.new(-93.4, 6, -154.4),
		COLOR_RAIL_CORAL,
		10
	)

	-- Pasarela Central Tramo 2 (Z = -172 a -272, Y = +6)
	buildSkyWalkSegment(walkways, "MainCauseway_North", origin + Vector3.new(0, 6, -222), 24, 100, true, true, 46)

	-- Rampa Ascendente 2 hacia el Mirador Norte (Z = -272 a -314, Y sube de +6 a +16)
	buildSmoothRamp(walkways, origin + Vector3.new(0, 6, -272), origin + Vector3.new(0, 16, -314), 22)

	-- Mirador Norte del Horizonte (Z = -314 a -364, Y = +16) donde reposa el Frasco de Especias
	buildSkyWalkSegment(walkways, "NorthObservationDeck", origin + Vector3.new(0, 16, -339), 38, 50, true, true, 32)
	Builder.buildRailingRun(
		walkways,
		origin + Vector3.new(-18.4, 16, -363.4),
		origin + Vector3.new(18.4, 16, -363.4),
		COLOR_RAIL_CORAL,
		9
	)

	walkways.Parent = root

	-- 3. Referencias a escala humana (caseta ámbar, cajas, grúa de muelle, banderines)
	buildHumanHarborProps(root, origin)

	-- 4. Megaestructuras (Torres ciclópeas de amarre + 3 Transatlánticos Aéreos Gigantes)
	local megas = Instance.new("Folder")
	megas.Name = "Megastructures"

	buildCyclopeanMooringTower(megas, "MooringPylon_NorthEast", origin + Vector3.new(470, -40, -560), -25)
	buildCyclopeanMooringTower(megas, "MooringPylon_NorthWest", origin + Vector3.new(-520, -50, -640), 22)
	buildCyclopeanMooringTower(megas, "MooringPylon_SouthEast", origin + Vector3.new(690, -70, 190), -65)
	buildCyclopeanMooringTower(megas, "MooringPylon_FarWest", origin + Vector3.new(-880, -85, -140), 40)

	-- Transatlántico Heroico 1 (1,450 studs de eslora) cruzando majestuosamente frente al Mirador Norte
	buildColossalSkyLiner(
		megas,
		1,
		CFrame.new(origin + Vector3.new(180, 145, -860)) * CFrame.Angles(0, math.rad(78), 0),
		1450,
		0.032,
		210
	)

	-- Transatlántico 2 (1,850 studs de eslora) a estribor, imponente entre la bruma naranja
	buildColossalSkyLiner(
		megas,
		2,
		CFrame.new(origin + Vector3.new(1080, 230, -290)) * CFrame.Angles(0, math.rad(14), 0),
		1850,
		0.024,
		260
	)

	-- Transatlántico 3 (1,150 studs de eslora) a babor, navegando alto sobre el banco de nubes
	buildColossalSkyLiner(
		megas,
		3,
		CFrame.new(origin + Vector3.new(-960, 295, -510)) * CFrame.Angles(0, math.rad(-22), 0),
		1150,
		0.028,
		185
	)

	megas.Parent = root

	-- 5. Rincón Íntimo en el Mirador Norte: Mesa de madera desgastada, silla sencilla y Frasco de Especias
	local tableFolder = Instance.new("Folder")
	tableFolder.Name = "IntimateTableSpot"

	local tableBasePos = origin + Vector3.new(0, 16, -340)

	-- Pequeña mesa de madera cálida (~2.6 studs de alto) frente al abismo de transatlánticos
	Builder.makePart({
		name = "TableTop",
		size = Vector3.new(3.8, 0.22, 2.8),
		cframe = CFrame.new(tableBasePos + Vector3.new(0, 2.49, 0)),
		color = Color3.fromHex("#6b4a33"),
		material = Enum.Material.Wood,
		parent = tableFolder,
	})
	for _, lx in ipairs({ -1.55, 1.55 }) do
		for _, lz in ipairs({ -1.05, 1.05 }) do
			Builder.makePart({
				name = "TableLeg",
				size = Vector3.new(0.22, 2.4, 0.22),
				cframe = CFrame.new(tableBasePos + Vector3.new(lx, 1.2, lz)),
				color = Color3.fromHex("#4f3624"),
				material = Enum.Material.Wood,
				parent = tableFolder,
			})
		end
	end

	-- Un farolito de puerto apoyado a un lado de la mesa para bañar el salero con luz ámbar
	local sideLamp = Builder.makePart({
		name = "TableBrassLantern",
		shape = Enum.PartType.Cylinder,
		size = Vector3.new(0.85, 0.46, 0.46),
		cframe = CFrame.new(tableBasePos + Vector3.new(-1.15, 3.02, -0.35)) * CFrame.Angles(0, 0, math.rad(90)),
		color = Color3.fromHex("#ffbe6b"),
		material = Enum.Material.Glass,
		transparency = 0.18,
		canCollide = false,
		castShadow = false,
		parent = tableFolder,
	})
	Builder.addPointLight(sideLamp, COLOR_AMBER_GLOW, 0.78, 14, true)

	local tableSurfaceCF = CFrame.new(tableBasePos + Vector3.new(0.25, 2.60, 0.05))
	local smallObjModel, focusPart = Builder.buildSpiceJarObject(worldConfig, tableSurfaceCF, tableFolder)

	tableFolder.Parent = root
	root.Parent = worldsContainer

	local spawnPos = origin + worldConfig.spawnOffset
	local spawnCF = CFrame.lookAt(spawnPos, Vector3.new(tableBasePos.X, spawnPos.Y, tableBasePos.Z))

	return {
		worldId = worldConfig.id,
		rootFolder = root,
		spawnCFrame = spawnCF,
		smallObjectModel = smallObjModel,
		smallObjectFocusPart = focusPart,
	}
end

return World01_CloudPort
