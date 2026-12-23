--!strict
-- World02_CosmicYard.luau
-- MUNDO 2: "EL VARADERO CÓSMICO" (Space Opera Desértica — Rediseño Semi-Abierto 360°).
-- Cuenca desértica ocre de 3,600 x 3,600 studs para perderse libremente a pie (0.35x) o en Planeador Orbital:
-- - Campamento Base Sur cerca de la llegada (mirando inicialmente al noroeste hacia el coloso encallado).
-- - Túnel de Costillas Caídas (-250, 0, -240): cuadernas gigantes atravesables en vuelo.
-- - Cráter del Propulsor Sur (-540, 0, 95): tobera dorada de 155 studs hundida en la arena al suroeste.
-- - Valle de las Cápsulas y Velas Solares (240, 0, 130): cápsulas orbitales olvidadas al sureste.
-- - Arcos de Arenisca Roja (330, 0, -145): formaciones rocosas naturales enmarcando el planeta anillado.
-- - Refugio del Ala Quebrada (540, 16, -390) al noreste: abrigo bajo un ala dorada caída con la Cuchara desgastada.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AssetConfig = require(Shared:WaitForChild("AssetConfig"))
local Types = require(Shared:WaitForChild("Types"))
local WorldRegistry = require(Shared:WaitForChild("WorldRegistry"))

local Worlds = ReplicatedStorage:WaitForChild("Worlds")
local Builder = require(Worlds:WaitForChild("WorldBuilderUtils"))

local World02_CosmicYard = {}

local COLOR_OCHRE_SAND = Color3.fromHex("#a86b42")
local COLOR_DUNE_DEEP = Color3.fromHex("#8a5332")
local COLOR_ROCK_MESA = Color3.fromHex("#5c3a28")
local COLOR_SANDSTONE_ARCH = Color3.fromHex("#75462e")
local COLOR_SHIP_IVORY = Color3.fromHex("#e8e2d8")
local COLOR_SHIP_SHADOW = Color3.fromHex("#bcb4a6")
local COLOR_SHIP_GOLD = Color3.fromHex("#cf9e42")
local COLOR_DARK_FRAME = Color3.fromHex("#28262b")
local COLOR_WARM_GLASS = Color3.fromHex("#dba85c")

local function buildStrandedInterstellarShip(parent: Instance, origin: Vector3): Model
	local shipCF = CFrame.new(origin + Vector3.new(-160, 180, -1160))
		* CFrame.Angles(math.rad(-7), math.rad(46), math.rad(13))

	local custom = AssetConfig.resolveCustomModel("MegaStructures", "World02_StrandedStarship")
	if custom ~= nil and custom.PrimaryPart ~= nil then
		custom:PivotTo(shipCF)
		custom.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
		CollectionService:AddTag(custom, Builder.MEGASTRUCTURE_TAG)
		custom.Parent = parent
		return custom
	end

	local ship = Instance.new("Model")
	ship.Name = "ColossalStrandedStarship_3650"
	ship.ModelStreamingMode = Enum.ModelStreamingMode.Persistent

	local aftSpine = Builder.makePart({
		name = "AftEngineHull_1200",
		size = Vector3.new(390, 260, 1200),
		cframe = shipCF * CFrame.new(0, 0, 1220),
		color = COLOR_SHIP_IVORY,
		material = Enum.Material.Metal,
		canCollide = false,
		parent = ship,
	})

	local midSpine = Builder.makePart({
		name = "MidRibbedHull_1300",
		size = Vector3.new(340, 235, 1300),
		cframe = shipCF * CFrame.new(0, 8, 0),
		color = COLOR_SHIP_IVORY,
		material = Enum.Material.Metal,
		canCollide = false,
		parent = ship,
	})

	Builder.makePart({
		name = "ForwardProwHull_1150",
		size = Vector3.new(265, 190, 1150),
		cframe = shipCF * CFrame.new(0, 14, -1200),
		color = COLOR_SHIP_IVORY,
		material = Enum.Material.Metal,
		canCollide = false,
		parent = ship,
	})

	Builder.makeWedge({
		name = "StarshipChiselProw",
		size = Vector3.new(250, 180, 520),
		cframe = shipCF * CFrame.new(0, 16, -2030) * CFrame.Angles(0, 0, math.rad(180)),
		color = COLOR_SHIP_GOLD,
		material = Enum.Material.Metal,
		canCollide = false,
		parent = ship,
	})

	for _, side in ipairs({ -1, 1 }) do
		Builder.makePart({
			name = "GoldTrimBand_Mid_" .. tostring(side),
			size = Vector3.new(14, 34, 1850),
			cframe = shipCF * CFrame.new(side * 173, 28, 200),
			color = COLOR_SHIP_GOLD,
			material = Enum.Material.Metal,
			reflectance = 0.16,
			canCollide = false,
			parent = ship,
		})
		Builder.makePart({
			name = "GoldTrimBand_Fwd_" .. tostring(side),
			size = Vector3.new(12, 28, 1250),
			cframe = shipCF * CFrame.new(side * 136, 30, -1180),
			color = COLOR_SHIP_GOLD,
			material = Enum.Material.Metal,
			reflectance = 0.16,
			canCollide = false,
			parent = ship,
		})
	end

	for i = 1, 14 do
		local zPos = -1550 + (i - 1) * 245
		local widthAtZ = if zPos < -620 then 292 elseif zPos > 640 then 418 else 368
		local heightAtZ = if zPos < -620 then 222 elseif zPos > 640 then 290 else 264

		Builder.makePart({
			name = string.format("StructuralRib_%02d", i),
			size = Vector3.new(widthAtZ, heightAtZ, 28),
			cframe = shipCF * CFrame.new(0, 8, zPos),
			color = if i % 3 == 0 then COLOR_SHIP_GOLD else COLOR_SHIP_SHADOW,
			material = Enum.Material.Metal,
			canCollide = false,
			parent = ship,
		})
	end

	Builder.makePart({
		name = "CommandCitadel",
		size = Vector3.new(170, 145, 640),
		cframe = shipCF * CFrame.new(0, 185, -340),
		color = COLOR_SHIP_IVORY,
		material = Enum.Material.Metal,
		canCollide = false,
		parent = ship,
	})

	Builder.makeWedge({
		name = "DorsalSolarFin",
		size = Vector3.new(26, 230, 780),
		cframe = shipCF * CFrame.new(0, 260, 420),
		color = COLOR_SHIP_GOLD,
		material = Enum.Material.Metal,
		reflectance = 0.18,
		canCollide = false,
		parent = ship,
	})

	for idx, xOff in ipairs({ -130, 0, 130 }) do
		local yOff = if idx == 2 then 34 else -24
		Builder.makePart({
			name = "GoldenThrusterBell_" .. tostring(idx),
			shape = Enum.PartType.Cylinder,
			size = Vector3.new(230, 195, 195),
			cframe = shipCF * CFrame.new(xOff, yOff, 1910) * CFrame.Angles(0, math.rad(90), 0),
			color = COLOR_SHIP_GOLD,
			material = Enum.Material.Metal,
			reflectance = 0.18,
			canCollide = false,
			parent = ship,
		})

		Builder.makePart({
			name = "ThrusterCoreDark_" .. tostring(idx),
			shape = Enum.PartType.Cylinder,
			size = Vector3.new(40, 155, 155),
			cframe = shipCF * CFrame.new(xOff, yOff, 2015) * CFrame.Angles(0, math.rad(90), 0),
			color = COLOR_DARK_FRAME,
			material = Enum.Material.Metal,
			canCollide = false,
			parent = ship,
		})
	end

	-- Balizas de vidrio ámbar suave (sin Neon deslumbrante)
	local beaconOffsets = {
		Vector3.new(0, 95, -2220),
		Vector3.new(0, 265, -620),
		Vector3.new(-198, 128, 1400),
	}
	for bIdx, bOff in ipairs(beaconOffsets) do
		local beacon = Builder.makePart({
			name = "StarshipSlowBeacon_" .. tostring(bIdx),
			shape = Enum.PartType.Ball,
			size = Vector3.new(14, 14, 14),
			cframe = shipCF * CFrame.new(bOff),
			color = COLOR_WARM_GLASS,
			material = Enum.Material.Glass,
			transparency = 0.2,
			canCollide = false,
			castShadow = false,
			parent = ship,
		})
		beacon:SetAttribute("PhaseOffset", bIdx * 2.1)
		CollectionService:AddTag(beacon, Builder.SLOW_BEACON_TAG)
	end

	ship.PrimaryPart = aftSpine or midSpine
	CollectionService:AddTag(ship, Builder.MEGASTRUCTURE_TAG)
	ship.Parent = parent
	return ship
end

local function buildReconBasecamp(parent: Instance, origin: Vector3): ()
	local camp = Instance.new("Folder")
	camp.Name = "HumanReconCamp"

	local campCenter = origin + Vector3.new(-12, 0, 185)

	Builder.makePart({
		name = "CampDeck",
		size = Vector3.new(22, 0.7, 18),
		cframe = CFrame.new(campCenter + Vector3.new(0, 0.35, 0)) * CFrame.Angles(0, math.rad(-18), 0),
		color = Color3.fromHex("#32353d"),
		material = Enum.Material.Metal,
		parent = camp,
	})

	Builder.buildHarborCabin(
		camp,
		CFrame.new(campCenter + Vector3.new(3, 0.6, 1)) * CFrame.Angles(0, math.rad(-24), 0),
		Color3.fromHex("#cfc7b8"),
		COLOR_SHIP_GOLD,
		COLOR_WARM_GLASS
	)

	local mastPos = campCenter + Vector3.new(-11, 0, -9)
	Builder.makePart({
		name = "CampDishMast",
		size = Vector3.new(0.45, 13, 0.45),
		cframe = CFrame.new(mastPos + Vector3.new(0, 6.5, 0)),
		color = Color3.fromHex("#7e848c"),
		material = Enum.Material.Metal,
		parent = camp,
	})
	Builder.makePart({
		name = "CampMiniDish",
		shape = Enum.PartType.Cylinder,
		size = Vector3.new(0.5, 4.4, 4.4),
		cframe = CFrame.new(mastPos + Vector3.new(0, 12.6, -0.4)) * CFrame.Angles(math.rad(-26), math.rad(20), math.rad(90)),
		color = COLOR_SHIP_IVORY,
		material = Enum.Material.Metal,
		parent = camp,
	})

	local caseOffsets = {
		{ p = Vector3.new(-7, 1.3, 5), s = Vector3.new(3.4, 2.0, 2.4), y = 14 },
		{ p = Vector3.new(-5.8, 3.1, 5.1), s = Vector3.new(2.6, 1.5, 2.0), y = -8 },
		{ p = Vector3.new(-14, 1.1, 3), s = Vector3.new(3.8, 2.2, 2.8), y = 32 },
	}
	for idx, cs in ipairs(caseOffsets) do
		Builder.makePart({
			name = "SurveyCase_" .. tostring(idx),
			size = cs.s,
			cframe = CFrame.new(campCenter + cs.p) * CFrame.Angles(0, math.rad(cs.y), 0),
			color = if idx == 2 then COLOR_SHIP_GOLD else Color3.fromHex("#474d57"),
			material = Enum.Material.Metal,
			parent = camp,
		})
	end

	local tripodPos = campCenter + Vector3.new(-15, 0, -16)
	Builder.makePart({
		name = "WorkLightPole",
		size = Vector3.new(0.3, 8.2, 0.3),
		cframe = CFrame.new(tripodPos + Vector3.new(0, 4.1, 0)),
		color = COLOR_DARK_FRAME,
		material = Enum.Material.Metal,
		parent = camp,
	})
	local lampHead = Builder.makePart({
		name = "WorkLightHead",
		size = Vector3.new(1.3, 0.8, 0.7),
		cframe = CFrame.new(tripodPos + Vector3.new(0, 8.3, 0)) * CFrame.Angles(math.rad(-14), math.rad(22), 0),
		color = COLOR_WARM_GLASS,
		material = Enum.Material.Glass,
		transparency = 0.16,
		canCollide = false,
		castShadow = false,
		parent = camp,
	})
	Builder.addSpotLight(lampHead, COLOR_WARM_GLASS, 1.1, 44, 48, Enum.NormalId.Front)

	Builder.registerLandmarkZone(
		camp,
		"W2_CampamentoBase",
		"Campamento de Reconocimiento Sur",
		"Antenas de campo apuntan hacia un casco más grande que una ciudad.",
		campCenter + Vector3.new(0, 3, 0),
		45
	)

	camp.Parent = parent
end

-- Construye los grandes hitos explorables repartidos 360° por el desierto ocre.
local function buildOpenDesertLandmarks(parent: Instance, origin: Vector3): ()
	local landmarks = Instance.new("Folder")
	landmarks.Name = "CosmicYardLandmarks360"

	-- 1. TÚNEL DE COSTILLAS CAÍDAS (-250, 0, -240): 5 arcos colosales atravesables en Planeador Orbital
	local ribsOrigin = origin + Vector3.new(-250, 0, -240)
	local ribsAxisCF = CFrame.new(ribsOrigin) * CFrame.Angles(0, math.rad(28), 0)
	for i = 1, 5 do
		local zStep = (i - 3) * 68
		local archCF = ribsAxisCF * CFrame.new(0, 0, zStep) * CFrame.Angles(0, 0, math.rad((i - 3) * 3))
		local col = if i % 2 == 0 then COLOR_SHIP_GOLD else COLOR_SHIP_IVORY

		-- Pilares izquierdo y derecho del arco
		for _, side in ipairs({ -1, 1 }) do
			Builder.makePart({
				name = string.format("FallenRibPillar_%d_%d", i, side),
				size = Vector3.new(16, 118, 22),
				cframe = archCF * CFrame.new(side * 78, 52, 0) * CFrame.Angles(0, 0, math.rad(side * 16)),
				color = col,
				material = Enum.Material.Metal,
				parent = landmarks,
			})
		end
		-- Dintel curvo superior dejando un hueco limpio de ~130x100 studs para volar por dentro
		Builder.makePart({
			name = "FallenRibCrown_" .. tostring(i),
			size = Vector3.new(146, 18, 24),
			cframe = archCF * CFrame.new(0, 112, 0),
			color = col,
			material = Enum.Material.Metal,
			parent = landmarks,
		})
	end
	Builder.registerLandmarkZone(
		landmarks,
		"W2_CostillasCaidas",
		"Costillas del Casco Antiguo",
		"El viento del desierto silba entre cuadernas que alguna vez cruzaron nebulosas.",
		ribsOrigin + Vector3.new(0, 12, 0),
		95
	)

	-- 2. CRÁTER DEL PROPULSOR SUR (-540, 0, 95): Tobera dorada titánica desprendida al suroeste
	local craterCenter = origin + Vector3.new(-540, 0, 95)
	for r = 0, 7 do
		local ang = math.rad(r * 45)
		Builder.makePart({
			name = "CraterSandRim_" .. tostring(r),
			shape = Enum.PartType.Ball,
			size = Vector3.new(150, 34, 95),
			cframe = CFrame.new(craterCenter + Vector3.new(math.cos(ang) * 110, -4, math.sin(ang) * 110))
				* CFrame.Angles(0, -ang, 0),
			color = COLOR_DUNE_DEEP,
			material = Enum.Material.Sand,
			parent = landmarks,
		})
	end
	local fallenBellCF = CFrame.new(craterCenter + Vector3.new(0, 36, 0))
		* CFrame.Angles(math.rad(28), math.rad(-35), math.rad(64))
	Builder.makePart({
		name = "FallenGoldenThrusterBell",
		shape = Enum.PartType.Cylinder,
		size = Vector3.new(175, 148, 148),
		cframe = fallenBellCF,
		color = COLOR_SHIP_GOLD,
		material = Enum.Material.Metal,
		reflectance = 0.16,
		parent = landmarks,
	})
	Builder.makePart({
		name = "FallenThrusterInnerChamber",
		shape = Enum.PartType.Cylinder,
		size = Vector3.new(180, 118, 118),
		cframe = fallenBellCF * CFrame.new(6, 0, 0),
		color = COLOR_DARK_FRAME,
		material = Enum.Material.Metal,
		parent = landmarks,
	})
	Builder.buildWarmLanternPost(
		landmarks,
		CFrame.new(craterCenter + Vector3.new(78, 8, 54)),
		COLOR_DARK_FRAME,
		COLOR_WARM_GLASS
	)
	Builder.registerLandmarkZone(
		landmarks,
		"W2_CraterPropulsor",
		"Cráter del Propulsor Sur",
		"Una tobera capaz de empujar ciudades ahora guarda sombra y arena fría.",
		craterCenter + Vector3.new(0, 16, 0),
		105
	)

	-- 3. VALLE DE LAS CÁPSULAS Y VELAS SOLARES (240, 0, 130) al Este/Sureste
	local podValley = origin + Vector3.new(240, 0, 130)
	local podSpecs = {
		{ off = Vector3.new(-36, 4.5, -18), tilt = CFrame.Angles(math.rad(18), math.rad(25), math.rad(-14)) },
		{ off = Vector3.new(28, 3.8, 24), tilt = CFrame.Angles(math.rad(-22), math.rad(-40), math.rad(12)) },
		{ off = Vector3.new(8, 4.2, -46), tilt = CFrame.Angles(math.rad(10), math.rad(70), math.rad(24)) },
	}
	for idx, ps in ipairs(podSpecs) do
		local pCF = CFrame.new(podValley + ps.off) * ps.tilt
		Builder.makePart({
			name = "OrbitalLifePod_" .. tostring(idx),
			shape = Enum.PartType.Ball,
			size = Vector3.new(14, 14, 14),
			cframe = pCF,
			color = COLOR_SHIP_IVORY,
			material = Enum.Material.Metal,
			parent = landmarks,
		})
		Builder.makePart({
			name = "PodGoldCollar_" .. tostring(idx),
			shape = Enum.PartType.Cylinder,
			size = Vector3.new(2.2, 14.4, 14.4),
			cframe = pCF * CFrame.Angles(0, 0, math.rad(90)),
			color = COLOR_SHIP_GOLD,
			material = Enum.Material.Metal,
			parent = landmarks,
		})
		Builder.makePart({
			name = "PodViewport_" .. tostring(idx),
			shape = Enum.PartType.Ball,
			size = Vector3.new(4.2, 4.2, 4.2),
			cframe = pCF * CFrame.new(0, 3.2, -5.4),
			color = COLOR_WARM_GLASS,
			material = Enum.Material.Glass,
			transparency = 0.25,
			parent = landmarks,
		})
	end
	-- Mástil de vela solar desgarrada ondeando suavemente
	local sailMast = Builder.makePart({
		name = "TornSolarSailMast",
		size = Vector3.new(1.4, 46, 1.4),
		cframe = CFrame.new(podValley + Vector3.new(-4, 21, 6)) * CFrame.Angles(math.rad(12), 0, math.rad(-10)),
		color = COLOR_SHIP_GOLD,
		material = Enum.Material.Metal,
		parent = landmarks,
	})
	local sailAnchor = Builder.makePart({
		name = "SolarSailTip",
		size = Vector3.new(0.4, 0.4, 0.4),
		cframe = CFrame.new(podValley + Vector3.new(24, 34, -8)),
		color = COLOR_SHIP_GOLD,
		transparency = 1,
		canCollide = false,
		castShadow = false,
		parent = landmarks,
	})
	local sa0 = Instance.new("Attachment")
	sa0.Position = Vector3.new(0, 18, 0)
	sa0.Parent = sailMast
	local sa1 = Instance.new("Attachment")
	sa1.Parent = sailAnchor
	local sailBeam = Instance.new("Beam")
	sailBeam.Attachment0 = sa0
	sailBeam.Attachment1 = sa1
	sailBeam.Color = ColorSequence.new(COLOR_SHIP_GOLD, Color3.fromHex("#f2dfb3"))
	sailBeam.Width0 = 16
	sailBeam.Width1 = 5
	sailBeam.CurveSize0 = 8
	sailBeam.CurveSize1 = -6
	sailBeam.Transparency = NumberSequence.new(0.28)
	sailBeam.LightInfluence = 0.85
	sailBeam.FaceCamera = false
	sailBeam.Segments = 18
	sailBeam.Parent = sailMast

	Builder.registerLandmarkZone(
		landmarks,
		"W2_ValleCapsulas",
		"Valle de las Cápsulas",
		"Pequeños botes salvavidas descansan intactos bajo un cielo extranjero.",
		podValley + Vector3.new(0, 6, 0),
		78
	)

	-- 4. ARCOS DE ARENISCA ROJA (330, 0, -145): Arcos naturales que enmarcan el planeta anillado
	local archCenter = origin + Vector3.new(330, 0, -145)
	local naturalArchCF = CFrame.new(archCenter) * CFrame.Angles(0, math.rad(-32), 0)
	for _, side in ipairs({ -1, 1 }) do
		Builder.makePart({
			name = "SandstoneButtress_" .. tostring(side),
			size = Vector3.new(44, 138, 52),
			cframe = naturalArchCF * CFrame.new(side * 68, 62, 0) * CFrame.Angles(0, 0, math.rad(side * 12)),
			color = COLOR_SANDSTONE_ARCH,
			material = Enum.Material.Sandstone,
			parent = landmarks,
		})
	end
	Builder.makePart({
		name = "SandstoneNaturalSpan",
		size = Vector3.new(165, 28, 46),
		cframe = naturalArchCF * CFrame.new(0, 126, 0),
		color = COLOR_ROCK_MESA,
		material = Enum.Material.Sandstone,
		parent = landmarks,
	})
	Builder.registerLandmarkZone(
		landmarks,
		"W2_ArcosArenisca",
		"Arcos de Arenisca Roja",
		"La roca tallada por milenios enmarca el planeta anillado en silencio.",
		archCenter + Vector3.new(0, 14, 0),
		88
	)

	-- 5. REFUGIO DEL ALA QUEBRADA (540, 16, -390) al Noreste: Terraza de arena protegida por un ala dorada caída
	local sanctuaryBase = origin + Vector3.new(540, 16, -390)

	-- Duna suave de acceso + meseta superior firme en Y = 16.0
	Builder.makePart({
		name = "SanctuaryDuneMound",
		shape = Enum.PartType.Cylinder,
		size = Vector3.new(18, 175, 175),
		cframe = CFrame.new(origin + Vector3.new(540, 7, -390)) * CFrame.Angles(0, 0, math.rad(90)),
		color = COLOR_OCHRE_SAND,
		material = Enum.Material.Sand,
		parent = landmarks,
	})
	-- Rampa natural de arena suave desde el suroeste para subir caminando o deslizando
	Builder.makePart({
		name = "SanctuarySandRamp",
		size = Vector3.new(48, 8, 125),
		cframe = CFrame.lookAt(
			origin + Vector3.new(492, 8, -338),
			origin + Vector3.new(532, 16, -382)
		) * CFrame.new(0, -3.5, 0),
		color = COLOR_OCHRE_SAND,
		material = Enum.Material.Sand,
		parent = landmarks,
	})

	-- Fragmento monumental de ala solar dorada inclinada formando un dosel protector sobre la mesa
	local wingCF = CFrame.new(sanctuaryBase + Vector3.new(26, 36, -24))
		* CFrame.Angles(math.rad(-26), math.rad(-35), math.rad(32))
	Builder.makeWedge({
		name = "BrokenGoldenWingCanopy",
		size = Vector3.new(14, 135, 220),
		cframe = wingCF,
		color = COLOR_SHIP_GOLD,
		material = Enum.Material.Metal,
		reflectance = 0.16,
		parent = landmarks,
	})
	Builder.makePart({
		name = "BrokenWingIvorySpar",
		size = Vector3.new(18, 22, 215),
		cframe = wingCF * CFrame.new(0, -56, 0),
		color = COLOR_SHIP_IVORY,
		material = Enum.Material.Metal,
		parent = landmarks,
	})

	Builder.registerLandmarkZone(
		landmarks,
		"W2_RefugioAlaQuebrada",
		"Refugio del Ala Quebrada",
		"Bajo un fragmento dorado de la nave, alguien dispuso un rincón en calma.",
		sanctuaryBase + Vector3.new(0, 4, 0),
		60
	)

	landmarks.Parent = parent
end

function World02_CosmicYard.build(worldConfig: Types.WorldConfig, worldsContainer: Instance): Types.WorldRuntimeAnchors
	local existing = worldsContainer:FindFirstChild("World02_Sector")
	if existing then
		existing:Destroy()
	end

	local root = Instance.new("Folder")
	root.Name = "World02_Sector"

	local origin = worldConfig.sectorOrigin -- (12000, 0, 0)

	-- 1. Cuenca desértica ocre abierta de 3,600 x 3,600 studs (4 cuadrantes de 1,800 x 1,800)
	local terrainGroup = Instance.new("Folder")
	terrainGroup.Name = "OchreDesertBasin360"

	for _, qx in ipairs({ -900, 900 }) do
		for _, qz in ipairs({ -900, 900 }) do
			Builder.makePart({
				name = string.format("OchreDesertQuadrant_%d_%d", qx, qz),
				size = Vector3.new(1804, 16, 1804),
				cframe = CFrame.new(origin + Vector3.new(qx, -8, qz - 120)),
				color = COLOR_OCHRE_SAND,
				material = Enum.Material.Sand,
				parent = terrainGroup,
			})
		end
	end

	local dustEmitterPlane = Builder.makePart({
		name = "DesertDustPlane",
		size = Vector3.new(1600, 2, 1600),
		cframe = CFrame.new(origin + Vector3.new(40, 2, -120)),
		color = COLOR_OCHRE_SAND,
		transparency = 1,
		canCollide = false,
		castShadow = false,
		parent = terrainGroup,
	})

	local dust = Instance.new("ParticleEmitter")
	dust.Name = "MineralWindDust"
	dust.Texture = "rbxasset://textures/particles/smoke_main.dds"
	dust.Color = ColorSequence.new(Color3.fromHex("#d4976a"), COLOR_OCHRE_SAND)
	dust.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 18),
		NumberSequenceKeypoint.new(0.5, 34),
		NumberSequenceKeypoint.new(1, 24),
	})
	dust.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.35, 0.80),
		NumberSequenceKeypoint.new(1, 1),
	})
	dust.Lifetime = NumberRange.new(9, 14)
	dust.Rate = 14
	dust.Speed = NumberRange.new(18, 28)
	dust.EmissionDirection = Enum.NormalId.Left
	dust.SpreadAngle = Vector2.new(25, 10)
	dust.Parent = dustEmitterPlane

	-- Dunas suaves orgánicas distribuidas 360° alrededor de la cuenca
	local dunes = {
		{ x = -140, y = -30, z = -40, sx = 320, sy = 74, sz = 240, col = COLOR_OCHRE_SAND },
		{ x = 145, y = -32, z = -210, sx = 380, sy = 82, sz = 290, col = COLOR_DUNE_DEEP },
		{ x = -430, y = -22, z = -540, sx = 520, sy = 96, sz = 410, col = COLOR_DUNE_DEEP },
		{ x = 210, y = -20, z = -680, sx = 560, sy = 104, sz = 420, col = COLOR_OCHRE_SAND },
		{ x = -780, y = 48, z = -880, sx = 460, sy = 195, sz = 380, col = COLOR_ROCK_MESA },
		{ x = 860, y = 52, z = -760, sx = 480, sy = 210, sz = 390, col = COLOR_ROCK_MESA },
		{ x = -340, y = -26, z = 360, sx = 440, sy = 84, sz = 340, col = COLOR_DUNE_DEEP },
		{ x = 480, y = -24, z = 340, sx = 460, sy = 88, sz = 360, col = COLOR_OCHRE_SAND },
	}
	for idx, d in ipairs(dunes) do
		Builder.makePart({
			name = "SandDune_" .. tostring(idx),
			shape = Enum.PartType.Ball,
			size = Vector3.new(d.sx, d.sy, d.sz),
			cframe = CFrame.new(origin + Vector3.new(d.x, d.y, d.z)),
			color = d.col,
			material = if d.col == COLOR_ROCK_MESA then Enum.Material.Sandstone else Enum.Material.Sand,
			parent = terrainGroup,
		})
	end

	terrainGroup.Parent = root

	-- 2. Campamento humano de reconocimiento Sur + Hitos 360° por todo el desierto
	buildReconBasecamp(root, origin)
	buildOpenDesertLandmarks(root, origin)

	-- 3. Nave interestelar blanca y dorada de 3,650 studs encallada al Noroeste
	buildStrandedInterstellarShip(root, origin)

	-- 4. Rincón íntimo en el Refugio del Ala Quebrada (540, 16, -390): Mesa de campo y la Cuchara desgastada
	local tableSpot = Instance.new("Folder")
	tableSpot.Name = "IntimateSpoonOverlook"

	local crestBase = origin + Vector3.new(540, 16.0, -390)
	Builder.makePart({
		name = "WeatheredFieldTable",
		size = Vector3.new(3.6, 2.4, 2.6),
		cframe = CFrame.new(crestBase + Vector3.new(0, 1.2, 0)) * CFrame.Angles(0, math.rad(-22), 0),
		color = Color3.fromHex("#594739"),
		material = Enum.Material.Wood,
		parent = tableSpot,
	})

	local campLantern = Builder.makePart({
		name = "FieldGlassLantern",
		shape = Enum.PartType.Cylinder,
		size = Vector3.new(0.75, 0.44, 0.44),
		cframe = CFrame.new(crestBase + Vector3.new(-1.1, 2.78, -0.3)) * CFrame.Angles(0, 0, math.rad(90)),
		color = COLOR_WARM_GLASS,
		material = Enum.Material.Glass,
		transparency = 0.22,
		canCollide = false,
		castShadow = false,
		parent = tableSpot,
	})
	Builder.addPointLight(campLantern, COLOR_WARM_GLASS, 0.65, 14, true)

	local surfaceCF = CFrame.new(crestBase + Vector3.new(0, 2.40, 0))
	local smallObjModel, focusPart = Builder.buildWornSpoonObject(worldConfig, surfaceCF, tableSpot)

	tableSpot.Parent = root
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

return World02_CosmicYard
