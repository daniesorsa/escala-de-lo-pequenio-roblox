--!strict
-- World01_CloudPort.luau
-- MUNDO 1: "PUERTO DE LAS NUBES" (Retro-futurismo Metropolitano — Rediseño No Lineal 360°).
-- Archipiélago portuario aéreo de rutas ramificadas e interconectadas en bucle:
-- - Rotonda Central de Amarre (amplia plaza abierta ideal para maniobrar la Aeromoto).
-- - Rama Este/Noreste: Muelle de Carga Este -> Dique Seco de Barlovento -> Puente alto hacia el Norte.
-- - Rama Norte: Paseo de las Nubes -> Mirador de los Trasatlánticos (vista escénica pura).
-- - Rama Suroeste: Pasarelas Bajas de Niebla rozando el mar de nubes con molinos y sirenas de bruma.
-- - Rama Oeste/Noroeste: Isla de Suministros Oeste -> Terraza del Faro de Sotavento (Frasco de especias).
-- Iluminación PBR natural: cero brillos Neon artificiales en transatlánticos, balizas o faroles.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AssetConfig = require(Shared:WaitForChild("AssetConfig"))
local Types = require(Shared:WaitForChild("Types"))
local WorldRegistry = require(Shared:WaitForChild("WorldRegistry"))

local Worlds = ReplicatedStorage:WaitForChild("Worlds")
local Builder = require(Worlds:WaitForChild("WorldBuilderUtils"))

local World01_CloudPort = {}

local COLOR_DECK_DARK = Color3.fromHex("#2b303a")
local COLOR_DECK_PLATE = Color3.fromHex("#3b424f")
local COLOR_GIRDER = Color3.fromHex("#1f232b")
local COLOR_RAIL_CORAL = Color3.fromHex("#d9583d")
local COLOR_AMBER_GLASS = Color3.fromHex("#dba05c")
local COLOR_BEACON_GLASS = Color3.fromHex("#cc5137")
local COLOR_HULL_BLACK = Color3.fromHex("#1c1d24")
local COLOR_KEEL_RUST = Color3.fromHex("#9e2929")
local COLOR_SUPER_CREAM = Color3.fromHex("#ebe0c7")
local COLOR_CLOUD_WARM = Color3.fromHex("#edbda0")
local COLOR_CLOUD_DEEP = Color3.fromHex("#c27b61")

-- Construye un transatlántico aéreo colosal (900 - 1,900 studs) con iluminación natural cálida sin Neon sobreexpuesto.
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

	Builder.makePart({
		name = "RustKeel",
		size = Vector3.new(beamWidth * 0.84, hullHeight * 0.42, midLength + bowLength * 0.7 + sternLength * 0.6),
		cframe = baseCFrame * CFrame.new(0, -hullHeight * 0.64, -bowLength * 0.1),
		color = COLOR_KEEL_RUST,
		material = Enum.Material.Metal,
		canCollide = false,
		parent = liner,
	})

	Builder.makePart({
		name = "SternSection",
		size = Vector3.new(beamWidth * 0.82, hullHeight * 0.85, sternLength),
		cframe = baseCFrame * CFrame.new(0, 0, midLength * 0.5 + sternLength * 0.5),
		color = COLOR_HULL_BLACK,
		material = Enum.Material.Metal,
		canCollide = false,
		parent = liner,
	})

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

	-- Tiras de ojos de buey cálidos en vidrio ámbar satinado (sin Neon brillante)
	for _, side in ipairs({ -1, 1 }) do
		for row = 1, 3 do
			local yOffset = (row - 2) * (hullHeight * 0.26)
			local xOffset = side * (beamWidth * 0.504)
			Builder.makePart({
				name = string.format("HullPortholeStrip_%d_%d", side, row),
				size = Vector3.new(0.8, hullHeight * 0.04, midLength * 0.80),
				cframe = baseCFrame * CFrame.new(xOffset, yOffset, 0),
				color = COLOR_AMBER_GLASS,
				material = Enum.Material.Glass,
				transparency = 0.18,
				reflectance = 0.08,
				canCollide = false,
				castShadow = false,
				parent = liner,
			})
		end

		Builder.makePart({
			name = "DeckPortholeStrip_" .. tostring(side),
			size = Vector3.new(0.8, deck1Height * 0.14, midLength * 0.66),
			cframe = baseCFrame * CFrame.new(side * (beamWidth * 0.394), hullHeight * 0.5 + deck1Height * 0.55, -midLength * 0.02),
			color = COLOR_AMBER_GLASS,
			material = Enum.Material.Glass,
			transparency = 0.18,
			reflectance = 0.08,
			canCollide = false,
			castShadow = false,
			parent = liner,
		})
	end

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
			NumberSequenceKeypoint.new(0, 0.52),
			NumberSequenceKeypoint.new(0.7, 0.78),
			NumberSequenceKeypoint.new(1, 1),
		})
		steam.Lifetime = NumberRange.new(8, 13)
		steam.Rate = 6
		steam.Speed = NumberRange.new(12, 20)
		steam.SpreadAngle = Vector2.new(12, 12)
		steam.Acceleration = Vector3.new(0, 2, 8)
		steam.Parent = cap
	end

	for _, zFactor in ipairs({ -(midLength * 0.5 + bowLength * 0.85), (midLength * 0.5 + sternLength * 0.85) }) do
		Builder.makePart({
			name = "NavBeacon",
			shape = Enum.PartType.Ball,
			size = Vector3.new(7, 7, 7),
			cframe = baseCFrame * CFrame.new(0, hullHeight * 0.4, zFactor),
			color = COLOR_BEACON_GLASS,
			material = Enum.Material.Glass,
			transparency = 0.22,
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

	Builder.makePart({
		name = "MooringBoom",
		size = Vector3.new(26, 22, 260),
		cframe = baseCF * CFrame.new(0, 520, -95),
		color = COLOR_RAIL_CORAL,
		material = Enum.Material.Metal,
		canCollide = false,
		parent = tower,
	})

	Builder.makePart({
		name = "AviationBeacon",
		shape = Enum.PartType.Ball,
		size = Vector3.new(12, 12, 12),
		cframe = baseCF * CFrame.new(0, 610, 0),
		color = COLOR_BEACON_GLASS,
		material = Enum.Material.Glass,
		transparency = 0.2,
		canCollide = false,
		castShadow = false,
		parent = tower,
	})

	tower.PrimaryPart = core
	CollectionService:AddTag(tower, Builder.MEGASTRUCTURE_TAG)
	tower.Parent = parent
	return tower
end

local function buildCloudOceanUnderneath(parent: Instance, origin: Vector3): Model
	local clouds = Instance.new("Model")
	clouds.Name = "VolumetricCloudSea"
	clouds.ModelStreamingMode = Enum.ModelStreamingMode.Persistent

	local anchorFloor: BasePart? = nil
	for _, qx in ipairs({ -900, 900 }) do
		for _, qz in ipairs({ -900, 900 }) do
			local sheet = Builder.makePart({
				name = string.format("CloudHorizonSheet_%d_%d", qx, qz),
				size = Vector3.new(1850, 24, 1850),
				cframe = CFrame.new(origin + Vector3.new(qx, -175, qz - 80)),
				color = COLOR_CLOUD_DEEP,
				material = Enum.Material.SmoothPlastic,
				transparency = 0.08,
				canCollide = false,
				castShadow = false,
				parent = clouds,
			})
			if anchorFloor == nil then
				anchorFloor = sheet
			end
		end
	end

	local centerMistAnchor = Builder.makePart({
		name = "CloudMistEmitterPlane",
		size = Vector3.new(1400, 4, 1400),
		cframe = CFrame.new(origin + Vector3.new(-40, -145, -110)),
		color = COLOR_CLOUD_DEEP,
		transparency = 1,
		canCollide = false,
		castShadow = false,
		parent = clouds,
	})

	local mist = Instance.new("ParticleEmitter")
	mist.Name = "SunsetCloudDrift"
	mist.Texture = "rbxasset://textures/particles/smoke_main.dds"
	mist.Color = ColorSequence.new(COLOR_CLOUD_WARM, COLOR_CLOUD_DEEP)
	mist.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 52),
		NumberSequenceKeypoint.new(0.5, 88),
		NumberSequenceKeypoint.new(1, 68),
	})
	mist.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.3, 0.58),
		NumberSequenceKeypoint.new(0.75, 0.64),
		NumberSequenceKeypoint.new(1, 1),
	})
	mist.Lifetime = NumberRange.new(14, 20)
	mist.Rate = 18
	mist.Speed = NumberRange.new(8, 15)
	mist.EmissionDirection = Enum.NormalId.Top
	mist.SpreadAngle = Vector2.new(75, 75)
	mist.Parent = centerMistAnchor

	local cloudRings = {
		{ x = -280, y = -85, z = 190, sx = 520, sy = 58, sz = 420 },
		{ x = 330, y = -105, z = -180, sx = 560, sy = 62, sz = 440 },
		{ x = -90, y = -120, z = -540, sx = 780, sy = 75, sz = 520 },
		{ x = 460, y = -112, z = 180, sx = 520, sy = 58, sz = 410 },
		{ x = -520, y = -98, z = -260, sx = 610, sy = 66, sz = 480 },
		{ x = 60, y = -130, z = 390, sx = 720, sy = 68, sz = 410 },
		{ x = -430, y = -115, z = -590, sx = 580, sy = 64, sz = 430 },
		{ x = 590, y = -122, z = -470, sx = 640, sy = 70, sz = 460 },
	}

	for idx, bank in ipairs(cloudRings) do
		Builder.makePart({
			name = "CloudBank_" .. tostring(idx),
			shape = Enum.PartType.Ball,
			size = Vector3.new(bank.sx, bank.sy, bank.sz),
			cframe = CFrame.new(origin + Vector3.new(bank.x, bank.y, bank.z)),
			color = if idx % 2 == 0 then COLOR_CLOUD_WARM else COLOR_CLOUD_DEEP,
			material = Enum.Material.SmoothPlastic,
			transparency = 0.24,
			canCollide = false,
			castShadow = false,
			parent = clouds,
		})
	end

	clouds.PrimaryPart = anchorFloor
	clouds.Parent = parent
	return clouds
end

-- Construye una isla/plataforma metálica amplia en cualquier cota para exploración libre en 360°.
local function buildSkyIslandPlatform(
	parent: Instance,
	name: string,
	centerTopPos: Vector3,
	sizeX: number,
	sizeZ: number,
	lanternCorners: boolean
): Model
	local plat = Instance.new("Model")
	plat.Name = name

	Builder.makePart({
		name = "PlatformDeck",
		size = Vector3.new(sizeX, 2.6, sizeZ),
		cframe = CFrame.new(centerTopPos + Vector3.new(0, -1.3, 0)),
		color = COLOR_DECK_DARK,
		material = Enum.Material.Metal,
		parent = plat,
	})

	Builder.makePart({
		name = "PlatformTreadCenter",
		size = Vector3.new(sizeX - 10, 0.14, sizeZ - 10),
		cframe = CFrame.new(centerTopPos + Vector3.new(0, 0.05, 0)),
		color = COLOR_DECK_PLATE,
		material = Enum.Material.DiamondPlate,
		parent = plat,
	})

	-- Marco estructural inferior y pilotes profundos hacia las nubes
	Builder.makePart({
		name = "UnderStructureFrame",
		size = Vector3.new(sizeX - 6, 4.2, sizeZ - 6),
		cframe = CFrame.new(centerTopPos + Vector3.new(0, -4.5, 0)),
		color = COLOR_GIRDER,
		material = Enum.Material.Metal,
		parent = plat,
	})

	local px = sizeX * 0.36
	local pz = sizeZ * 0.36
	for _, sx in ipairs({ -1, 1 }) do
		for _, sz in ipairs({ -1, 1 }) do
			Builder.makePart({
				name = "DeepCloudPylon",
				size = Vector3.new(4.8, 175, 4.8),
				cframe = CFrame.new(centerTopPos + Vector3.new(sx * px, -92, sz * pz)),
				color = COLOR_GIRDER,
				material = Enum.Material.Metal,
				canCollide = false,
				parent = plat,
			})

			if lanternCorners then
				Builder.buildWarmLanternPost(
					plat,
					CFrame.new(centerTopPos + Vector3.new(sx * (sizeX * 0.5 - 3.5), 0, sz * (sizeZ * 0.5 - 3.5)))
						* CFrame.Angles(0, math.rad(if sx < 0 then -45 else 45), 0),
					COLOR_GIRDER,
					COLOR_AMBER_GLASS
				)
			end
		end
	end

	plat.Parent = parent
	return plat
end

-- Construye un puente o rampa aérea orientada libremente en 3D entre dos plataformas cualesquiera.
local function buildOrientedSkyBridge(
	parent: Instance,
	name: string,
	startTopPos: Vector3,
	endTopPos: Vector3,
	width: number,
	lanternCount: number
): Model
	local bridge = Instance.new("Model")
	bridge.Name = name

	local delta = endTopPos - startTopPos
	local len = delta.Magnitude
	local mid = (startTopPos + endTopPos) * 0.5
	local cf = CFrame.lookAt(mid, endTopPos)
	local rightVec = cf.RightVector

	Builder.makePart({
		name = "BridgeDeck",
		size = Vector3.new(width, 2.2, len + 2.0),
		cframe = cf * CFrame.new(0, -1.1, 0),
		color = COLOR_DECK_DARK,
		material = Enum.Material.Metal,
		parent = bridge,
	})

	Builder.makePart({
		name = "BridgeTread",
		size = Vector3.new(math.max(10, width * 0.62), 0.14, len + 1.2),
		cframe = cf * CFrame.new(0, 0.05, 0),
		color = COLOR_DECK_PLATE,
		material = Enum.Material.DiamondPlate,
		parent = bridge,
	})

	local strutCount = math.max(2, math.floor(len / 48))
	for i = 1, strutCount - 1 do
		local alpha = i / strutCount
		local p = startTopPos:Lerp(endTopPos, alpha)
		Builder.makePart({
			name = "BridgeUnderGirder_" .. tostring(i),
			size = Vector3.new(width + 2.5, 3.0, 2.6),
			cframe = CFrame.lookAt(p, endTopPos) * CFrame.new(0, -3.4, 0),
			color = COLOR_GIRDER,
			material = Enum.Material.Metal,
			parent = bridge,
		})
		if i % 2 == 1 then
			Builder.makePart({
				name = "BridgeDeepPylon_" .. tostring(i),
				size = Vector3.new(3.6, 165, 3.6),
				cframe = CFrame.new(p + Vector3.new(0, -86, 0)),
				color = COLOR_GIRDER,
				material = Enum.Material.Metal,
				canCollide = false,
				parent = bridge,
			})
		end
	end

	local halfW = width * 0.5 - 0.7
	Builder.buildRailingRun(bridge, startTopPos - rightVec * halfW, endTopPos - rightVec * halfW, COLOR_RAIL_CORAL, 14)
	Builder.buildRailingRun(bridge, startTopPos + rightVec * halfW, endTopPos + rightVec * halfW, COLOR_RAIL_CORAL, 14)

	if lanternCount > 0 then
		for i = 1, lanternCount do
			local alpha = i / (lanternCount + 1)
			local p = startTopPos:Lerp(endTopPos, alpha)
			Builder.buildWarmLanternPost(
				bridge,
				CFrame.new(p - rightVec * (halfW - 1.1)),
				COLOR_GIRDER,
				COLOR_AMBER_GLASS
			)
			Builder.buildWarmLanternPost(
				bridge,
				CFrame.new(p + rightVec * (halfW - 1.1)),
				COLOR_GIRDER,
				COLOR_AMBER_GLASS
			)
		end
	end

	bridge.Parent = parent
	return bridge
end

local function buildPennantMast(parent: Instance, basePos: Vector3, yawDeg: number): ()
	local cf = CFrame.new(basePos) * CFrame.Angles(0, math.rad(yawDeg), 0)
	local mast = Builder.makePart({
		name = "PennantMast",
		size = Vector3.new(0.28, 12.5, 0.28),
		cframe = cf * CFrame.new(0, 6.25, 0),
		color = COLOR_DECK_PLATE,
		material = Enum.Material.Metal,
		parent = parent,
	})
	local tip = Builder.makePart({
		name = "PennantTail",
		size = Vector3.new(0.2, 0.2, 0.2),
		cframe = cf * CFrame.new(5.8, 11.1, -1.4),
		color = COLOR_RAIL_CORAL,
		transparency = 1,
		canCollide = false,
		castShadow = false,
		parent = parent,
	})
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, 5.6, 0)
	a0.Parent = mast
	local a1 = Instance.new("Attachment")
	a1.Parent = tip

	local beam = Instance.new("Beam")
	beam.Attachment0 = a0
	beam.Attachment1 = a1
	beam.Color = ColorSequence.new(COLOR_RAIL_CORAL, COLOR_SUPER_CREAM)
	beam.Width0 = 1.6
	beam.Width1 = 0.25
	beam.CurveSize0 = 1.8
	beam.CurveSize1 = -1.2
	beam.FaceCamera = false
	beam.LightInfluence = 0.75
	beam.Segments = 14
	beam.Parent = mast
end

-- Construye viñetas narrativas a escala humana repartidas por las 6 islas del archipiélago aéreo.
local function buildArchipelagoLandmarksAndProps(parent: Instance, origin: Vector3): ()
	local props = Instance.new("Folder")
	props.Name = "ArchipelagoVignettes"

	-- A. ROTONDA CENTRAL DE AMARRE (0, 0, 20): Caseta del capitán, cajas y bancos de espera
	Builder.buildHarborCabin(
		props,
		CFrame.new(origin + Vector3.new(-44, 0, 56)) * CFrame.Angles(0, math.rad(34), 0),
		Color3.fromHex("#373f4d"),
		COLOR_RAIL_CORAL,
		COLOR_AMBER_GLASS
	)
	local hubCrates = {
		{ p = Vector3.new(-30, 1.6, 52), s = Vector3.new(3.4, 3.2, 3.4), y = 14, c = "#875c3b" },
		{ p = Vector3.new(-26.4, 1.3, 53.2), s = Vector3.new(2.6, 2.6, 2.6), y = -18, c = "#6e4b31" },
		{ p = Vector3.new(46, 1.8, 48), s = Vector3.new(4.2, 3.6, 3.2), y = -22, c = "#3b4c5e" },
		{ p = Vector3.new(49.5, 1.4, 51), s = Vector3.new(2.8, 2.8, 2.8), y = 15, c = "#7a5337" },
	}
	for i, c in ipairs(hubCrates) do
		Builder.makePart({
			name = "RotondaCrate_" .. tostring(i),
			size = c.s,
			cframe = CFrame.new(origin + c.p) * CFrame.Angles(0, math.rad(c.y), 0),
			color = Color3.fromHex(c.c),
			material = Enum.Material.WoodPlanks,
			parent = props,
		})
	end
	buildPennantMast(props, origin + Vector3.new(56, 0, -34), 12)
	buildPennantMast(props, origin + Vector3.new(-56, 0, -34), -18)

	Builder.registerLandmarkZone(
		props,
		"W1_RotondaCentral",
		"Rotonda Central de Amarre",
		"Cuatro rutas parten sobre la bruma; ningún reloj apura la salida.",
		origin + Vector3.new(0, 3, 20),
		42
	)

	-- B. MUELLE DE CARGA ESTE (220, 6, 10) & DIQUE SECO DE BARLOVENTO (340, 12, -185)
	-- Pórtico grúa industrial (44 studs) y contenedores en el Muelle Este
	local gantryCenter = origin + Vector3.new(226, 6, 12)
	for _, gz in ipairs({ -16, 16 }) do
		Builder.makePart({
			name = "EastGantryLeg",
			size = Vector3.new(3.2, 34, 3.2),
			cframe = CFrame.new(gantryCenter + Vector3.new(0, 17, gz)),
			color = COLOR_RAIL_CORAL,
			material = Enum.Material.Metal,
			parent = props,
		})
	end
	Builder.makePart({
		name = "EastGantryBeam",
		size = Vector3.new(4.2, 3.6, 40),
		cframe = CFrame.new(gantryCenter + Vector3.new(0, 34.5, 0)),
		color = COLOR_GIRDER,
		material = Enum.Material.Metal,
		parent = props,
	})
	Builder.makePart({
		name = "CargoContainer_A",
		size = Vector3.new(10, 9.5, 22),
		cframe = CFrame.new(gantryCenter + Vector3.new(-14, 4.75, -4)) * CFrame.Angles(0, math.rad(8), 0),
		color = Color3.fromHex("#3b5266"),
		material = Enum.Material.CorrodedMetal,
		parent = props,
	})
	Builder.makePart({
		name = "CargoContainer_B",
		size = Vector3.new(10, 9.5, 22),
		cframe = CFrame.new(gantryCenter + Vector3.new(15, 4.75, 6)) * CFrame.Angles(0, math.rad(-12), 0),
		color = Color3.fromHex("#8c4a38"),
		material = Enum.Material.Metal,
		parent = props,
	})

	-- Brazos de amarre en voladizo en el Dique Seco de Barlovento (340, 12, -185)
	local drydockCenter = origin + Vector3.new(340, 12, -185)
	for _, dz in ipairs({ -24, 24 }) do
		Builder.makePart({
			name = "DrydockMooringArm",
			size = Vector3.new(46, 3.2, 4.0),
			cframe = CFrame.new(drydockCenter + Vector3.new(48, 8, dz)) * CFrame.Angles(0, 0, math.rad(10)),
			color = COLOR_RAIL_CORAL,
			material = Enum.Material.Metal,
			parent = props,
		})
	end
	Builder.buildHarborCabin(
		props,
		CFrame.new(drydockCenter + Vector3.new(-28, 0, 26)) * CFrame.Angles(0, math.rad(-55), 0),
		Color3.fromHex("#3d4552"),
		Color3.fromHex("#b84b35"),
		COLOR_AMBER_GLASS
	)
	Builder.registerLandmarkZone(
		props,
		"W1_DiqueBarlovento",
		"Dique Seco de Barlovento",
		"Grúas dormidas frente al paso lento de los cascos de hierro.",
		drydockCenter + Vector3.new(0, 3, 0),
		54
	)

	-- C. MIRADOR DE LOS TRASATLÁNTICOS (45, 14, -335): Binoculares de latón y bancos frente al coloso norte
	local northVista = origin + Vector3.new(45, 14, -335)
	for _, bx in ipairs({ -18, 0, 18 }) do
		-- Pequeños bancos de madera y metal mirando hacia la flota (-Z)
		Builder.makePart({
			name = "VistaBenchSeat",
			size = Vector3.new(7.5, 0.4, 2.2),
			cframe = CFrame.new(northVista + Vector3.new(bx, 1.8, -18)),
			color = Color3.fromHex("#6e4c36"),
			material = Enum.Material.Wood,
			parent = props,
		})
		Builder.makePart({
			name = "VistaBinocularStand",
			shape = Enum.PartType.Cylinder,
			size = Vector3.new(4.2, 0.35, 0.35),
			cframe = CFrame.new(northVista + Vector3.new(bx, 2.1, -34)) * CFrame.Angles(0, 0, math.rad(90)),
			color = Color3.fromHex("#c79b52"),
			material = Enum.Material.Metal,
			parent = props,
		})
		Builder.makePart({
			name = "VistaBinocularHead",
			size = Vector3.new(0.9, 0.45, 1.3),
			cframe = CFrame.new(northVista + Vector3.new(bx, 4.3, -34.2)) * CFrame.Angles(math.rad(8), 0, 0),
			color = Color3.fromHex("#d4a85c"),
			material = Enum.Material.Metal,
			parent = props,
		})
	end
	buildPennantMast(props, northVista + Vector3.new(-38, 0, -32), 0)
	buildPennantMast(props, northVista + Vector3.new(38, 0, -32), 0)

	Builder.registerLandmarkZone(
		props,
		"W1_MiradorTrasatlanticos",
		"Mirador de los Trasatlánticos",
		"Los gigantes cruzan sin prisa sobre un mar que nadie puede anclar.",
		northVista + Vector3.new(0, 3, 0),
		52
	)

	-- D. PASARELAS BAJAS DE NIEBLA (-195, -14, 175): Sirenas acústicas de niebla y molinos de viento
	local lowMistCenter = origin + Vector3.new(-195, -14, 175)
	for idx, wx in ipairs({ -28, 24 }) do
		local mastBase = lowMistCenter + Vector3.new(wx, 0, 26)
		Builder.makePart({
			name = "FogTurbineMast_" .. tostring(idx),
			size = Vector3.new(1.4, 28, 1.4),
			cframe = CFrame.new(mastBase + Vector3.new(0, 14, 0)),
			color = COLOR_GIRDER,
			material = Enum.Material.Metal,
			parent = props,
		})
		for b = 0, 2 do
			local ang = math.rad(b * 120 + idx * 25)
			Builder.makePart({
				name = "FogTurbineBlade",
				size = Vector3.new(1.1, 13, 0.25),
				cframe = CFrame.new(mastBase + Vector3.new(0, 27, 1.1))
					* CFrame.Angles(0, 0, ang)
					* CFrame.new(0, 6.5, 0),
				color = COLOR_SUPER_CREAM,
				material = Enum.Material.SmoothPlastic,
				canCollide = false,
				parent = props,
			})
		end
	end
	-- Trompetas de niebla orientadas al abismo sur
	for _, fx in ipairs({ -8, 8 }) do
		Builder.makePart({
			name = "BrassFoghornCone",
			shape = Enum.PartType.Cylinder,
			size = Vector3.new(9.5, 3.6, 3.6),
			cframe = CFrame.new(lowMistCenter + Vector3.new(fx, 4.5, 42)) * CFrame.Angles(math.rad(-10), math.rad(90), 0),
			color = Color3.fromHex("#b88946"),
			material = Enum.Material.Metal,
			parent = props,
		})
	end
	Builder.registerLandmarkZone(
		props,
		"W1_PasarelasNiebla",
		"Pasarelas Bajas de Niebla",
		"Aquí abajo las nubes rozan el acero como espuma tibia.",
		lowMistCenter + Vector3.new(0, 3, 0),
		54
	)

	-- E. ISLA DE SUMINISTROS OESTE (-235, 12, -75)
	local westDepot = origin + Vector3.new(-235, 12, -75)
	Builder.buildHarborCabin(
		props,
		CFrame.new(westDepot + Vector3.new(-26, 0, -18)) * CFrame.Angles(0, math.rad(65), 0),
		Color3.fromHex("#404854"),
		COLOR_RAIL_CORAL,
		COLOR_AMBER_GLASS
	)
	for b = 1, 5 do
		Builder.makePart({
			name = "SupplyBarrel_" .. tostring(b),
			shape = Enum.PartType.Cylinder,
			size = Vector3.new(3.4, 2.3, 2.3),
			cframe = CFrame.new(westDepot + Vector3.new(-10 + (b % 3) * 2.8, 1.7, -22 + math.floor(b / 3) * 2.9))
				* CFrame.Angles(0, 0, math.rad(90)),
			color = if b % 2 == 0 then COLOR_RAIL_CORAL else Color3.fromHex("#4c5c6e"),
			material = Enum.Material.Metal,
			parent = props,
		})
	end
	Builder.registerLandmarkZone(
		props,
		"W1_IslaSuministros",
		"Isla de Suministros Oeste",
		"Cajas marcadas con puertos lejanos esperan el próximo viento.",
		westDepot + Vector3.new(0, 3, 0),
		52
	)

	-- F. TERRAZA DEL FARO DE SOTAVENTO (-385, 24, -310): Torre de faro cálido de vidrio ámbar (38 studs)
	local lighthouseBase = origin + Vector3.new(-412, 24, -328)
	Builder.makePart({
		name = "HarborLighthouseTower",
		shape = Enum.PartType.Cylinder,
		size = Vector3.new(28, 11.5, 11.5),
		cframe = CFrame.new(lighthouseBase + Vector3.new(0, 14, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		color = COLOR_SUPER_CREAM,
		material = Enum.Material.Concrete,
		parent = props,
	})
	Builder.makePart({
		name = "LighthouseRedBand",
		shape = Enum.PartType.Cylinder,
		size = Vector3.new(6.5, 11.8, 11.8),
		cframe = CFrame.new(lighthouseBase + Vector3.new(0, 19, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		color = COLOR_RAIL_CORAL,
		material = Enum.Material.Metal,
		parent = props,
	})
	local lanternRoom = Builder.makePart({
		name = "LighthouseGlassLantern",
		shape = Enum.PartType.Cylinder,
		size = Vector3.new(6.5, 8.6, 8.6),
		cframe = CFrame.new(lighthouseBase + Vector3.new(0, 31.2, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		color = COLOR_AMBER_GLASS,
		material = Enum.Material.Glass,
		transparency = 0.22,
		canCollide = false,
		castShadow = false,
		parent = props,
	})
	Builder.addPointLight(lanternRoom, COLOR_AMBER_GLASS, 1.15, 36, true)
	Builder.makePart({
		name = "LighthouseDomeCap",
		shape = Enum.PartType.Ball,
		size = Vector3.new(9.6, 5.5, 9.6),
		cframe = CFrame.new(lighthouseBase + Vector3.new(0, 35.2, 0)),
		color = COLOR_DECK_DARK,
		material = Enum.Material.Metal,
		parent = props,
	})

	Builder.registerLandmarkZone(
		props,
		"W1_FaroSotavento",
		"Terraza del Faro de Sotavento",
		"En el borde más tranquilo del puerto, una mesa mira hacia las nubes.",
		origin + Vector3.new(-385, 27, -310),
		48
	)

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

	-- 1. Océano de nubes volumétrico amplio (3,700 x 3,700 studs) bajo todo el archipiélago
	buildCloudOceanUnderneath(root, origin)

	-- 2. Archipiélago aéreo no lineal de 7 plataformas amplias + 8 puentes interconectados en bucle
	local walkways = Instance.new("Folder")
	walkways.Name = "ArchipelagoSkyWalks"

	local rotondaCenter = origin + Vector3.new(0, 0, 20)
	local eastCargoCenter = origin + Vector3.new(220, 6, 10)
	local drydockCenter = origin + Vector3.new(340, 12, -185)
	local northPromenadeCenter = origin + Vector3.new(20, 8, -165)
	local linerVistaCenter = origin + Vector3.new(45, 14, -335)
	local lowMistCenter = origin + Vector3.new(-195, -14, 175)
	local westDepotCenter = origin + Vector3.new(-235, 12, -75)
	local lighthouseTerraceCenter = origin + Vector3.new(-385, 24, -310)

	buildSkyIslandPlatform(walkways, "Isle01_RotondaCentral", rotondaCenter, 140, 140, true)
	buildSkyIslandPlatform(walkways, "Isle02_MuelleCargaEste", eastCargoCenter, 110, 96, true)
	buildSkyIslandPlatform(walkways, "Isle03_DiqueBarlovento", drydockCenter, 120, 110, true)
	buildSkyIslandPlatform(walkways, "Isle04_PaseoDeLasNubes", northPromenadeCenter, 92, 92, true)
	buildSkyIslandPlatform(walkways, "Isle05_MiradorTrasatlanticos", linerVistaCenter, 112, 100, true)
	buildSkyIslandPlatform(walkways, "Isle06_PasarelasBajasNiebla", lowMistCenter, 114, 104, true)
	buildSkyIslandPlatform(walkways, "Isle07_IslaSuministrosOeste", westDepotCenter, 114, 108, true)
	buildSkyIslandPlatform(walkways, "Isle08_TerrazaFaroSotavento", lighthouseTerraceCenter, 98, 98, true)

	-- Barandillas en bordes exteriores escénicos (dejando francos los accesos de puentes)
	Builder.buildRailingRun(walkways, linerVistaCenter + Vector3.new(-54, 0, -49), linerVistaCenter + Vector3.new(54, 0, -49), COLOR_RAIL_CORAL, 12)
	Builder.buildRailingRun(walkways, lighthouseTerraceCenter + Vector3.new(-47, 0, -48), lighthouseTerraceCenter + Vector3.new(47, 0, -48), COLOR_RAIL_CORAL, 12)
	Builder.buildRailingRun(walkways, lighthouseTerraceCenter + Vector3.new(-48, 0, -47), lighthouseTerraceCenter + Vector3.new(-48, 0, 47), COLOR_RAIL_CORAL, 12)
	Builder.buildRailingRun(walkways, lowMistCenter + Vector3.new(-55, 0, 51), lowMistCenter + Vector3.new(55, 0, 51), COLOR_RAIL_CORAL, 12)
	Builder.buildRailingRun(walkways, drydockCenter + Vector3.new(59, 0, -53), drydockCenter + Vector3.new(59, 0, 53), COLOR_RAIL_CORAL, 12)

	-- Puentes anchos (28 - 34 studs) aptos para pilotar la Aeromoto con fluidez y enlazar rutas en bucle
	-- 1) Rotonda -> Muelle Este
	buildOrientedSkyBridge(walkways, "Bridge_Rotonda_To_EastCargo", origin + Vector3.new(68, 0, 16), origin + Vector3.new(166, 6, 12), 32, 2)
	-- 2) Muelle Este -> Dique Seco Noreste
	buildOrientedSkyBridge(walkways, "Bridge_EastCargo_To_Drydock", origin + Vector3.new(248, 6, -36), origin + Vector3.new(312, 12, -132), 30, 2)
	-- 3) Bucle Noreste: Dique Seco -> Mirador de los Trasatlánticos
	buildOrientedSkyBridge(walkways, "Bridge_Drydock_To_NorthVista", origin + Vector3.new(282, 12, -214), origin + Vector3.new(99, 14, -316), 28, 3)
	-- 4) Rotonda -> Paseo de las Nubes (Norte)
	buildOrientedSkyBridge(walkways, "Bridge_Rotonda_To_Promenade", origin + Vector3.new(10, 0, -48), origin + Vector3.new(16, 8, -120), 34, 2)
	-- 5) Paseo de las Nubes -> Mirador de los Trasatlánticos
	buildOrientedSkyBridge(walkways, "Bridge_Promenade_To_NorthVista", origin + Vector3.new(26, 8, -209), origin + Vector3.new(38, 14, -286), 32, 2)
	-- 6) Rotonda -> Pasarelas Bajas de Niebla (Suroeste)
	buildOrientedSkyBridge(walkways, "Bridge_Rotonda_To_LowMist", origin + Vector3.new(-48, 0, 88), origin + Vector3.new(-146, -14, 146), 30, 2)
	-- 7) Bucle Suroeste: Pasarelas Bajas de Niebla -> Isla de Suministros Oeste
	buildOrientedSkyBridge(walkways, "Bridge_LowMist_To_WestDepot", origin + Vector3.new(-208, -14, 124), origin + Vector3.new(-228, 12, -22), 28, 3)
	-- 8) Rotonda -> Isla de Suministros Oeste (ruta directa oeste)
	buildOrientedSkyBridge(walkways, "Bridge_Rotonda_To_WestDepot", origin + Vector3.new(-68, 0, -4), origin + Vector3.new(-180, 12, -56), 32, 2)
	-- 9) Enlace transversal Norte-Oeste: Paseo de las Nubes -> Isla de Suministros Oeste
	buildOrientedSkyBridge(walkways, "Bridge_Promenade_To_WestDepot", origin + Vector3.new(-24, 8, -152), origin + Vector3.new(-180, 12, -92), 28, 2)
	-- 10) Puente ascendente final hacia el Noroeste: Isla de Suministros -> Terraza del Faro de Sotavento
	buildOrientedSkyBridge(walkways, "Bridge_WestDepot_To_Lighthouse", origin + Vector3.new(-268, 12, -128), origin + Vector3.new(-354, 24, -262), 30, 3)

	walkways.Parent = root

	-- 3. Viñetas a escala humana y zonas con susurros poéticos
	buildArchipelagoLandmarksAndProps(root, origin)

	-- 4. Megaestructuras (Torres ciclópeas de amarre + 3 Transatlánticos Aéreos Gigantes)
	local megas = Instance.new("Folder")
	megas.Name = "Megastructures"

	buildCyclopeanMooringTower(megas, "MooringPylon_NorthEast", origin + Vector3.new(560, -40, -560), -25)
	buildCyclopeanMooringTower(megas, "MooringPylon_NorthWest", origin + Vector3.new(-690, -50, -680), 22)
	buildCyclopeanMooringTower(megas, "MooringPylon_SouthEast", origin + Vector3.new(720, -70, 240), -65)
	buildCyclopeanMooringTower(megas, "MooringPylon_FarWest", origin + Vector3.new(-920, -85, -120), 40)

	buildColossalSkyLiner(
		megas,
		1,
		CFrame.new(origin + Vector3.new(120, 145, -880)) * CFrame.Angles(0, math.rad(78), 0),
		1450,
		0.030,
		220
	)

	buildColossalSkyLiner(
		megas,
		2,
		CFrame.new(origin + Vector3.new(1080, 225, -260)) * CFrame.Angles(0, math.rad(14), 0),
		1850,
		0.022,
		260
	)

	buildColossalSkyLiner(
		megas,
		3,
		CFrame.new(origin + Vector3.new(-1040, 285, -490)) * CFrame.Angles(0, math.rad(-22), 0),
		1150,
		0.026,
		190
	)

	megas.Parent = root

	-- 5. Rincón Íntimo en la Terraza del Faro de Sotavento (-385, 24, -310): Mesa de madera y Frasco de Especias
	local tableFolder = Instance.new("Folder")
	tableFolder.Name = "IntimateTableSpot"

	local tableBasePos = lighthouseTerraceCenter -- origin + (-385, 24, -310)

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

	local sideLamp = Builder.makePart({
		name = "TableBrassLantern",
		shape = Enum.PartType.Cylinder,
		size = Vector3.new(0.85, 0.46, 0.46),
		cframe = CFrame.new(tableBasePos + Vector3.new(-1.15, 3.02, -0.35)) * CFrame.Angles(0, 0, math.rad(90)),
		color = COLOR_AMBER_GLASS,
		material = Enum.Material.Glass,
		transparency = 0.22,
		canCollide = false,
		castShadow = false,
		parent = tableFolder,
	})
	Builder.addPointLight(sideLamp, COLOR_AMBER_GLASS, 0.62, 13, true)

	local tableSurfaceCF = CFrame.new(tableBasePos + Vector3.new(0, 2.60, 0))
	local smallObjModel, focusPart = Builder.buildSpiceJarObject(worldConfig, tableSurfaceCF, tableFolder)

	tableFolder.Parent = root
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

return World01_CloudPort
