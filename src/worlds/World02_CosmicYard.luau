--!strict
-- World02_CosmicYard.luau
-- MUNDO 2: "EL VARADERO CÓSMICO" (Space Opera Desértica).
-- Llanura ocre con dunas suaves, campamento humano de reconocimiento con luces de trabajo,
-- una nave interestelar blanca y dorada de ~3,650 studs encallada en diagonal sobre la arena
-- con costillas estructurales, toberas gigantes y balizas lentas, y la Cuchara de metal desgastada.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AssetConfig = require(Shared:WaitForChild("AssetConfig"))
local Types = require(Shared:WaitForChild("Types"))

local Worlds = ReplicatedStorage:WaitForChild("Worlds")
local Builder = require(Worlds:WaitForChild("WorldBuilderUtils"))

local World02_CosmicYard = {}

local COLOR_OCHRE_SAND = Color3.fromHex("#a86b42")
local COLOR_DUNE_DEEP = Color3.fromHex("#8a5332")
local COLOR_ROCK_MESA = Color3.fromHex("#5c3a28")
local COLOR_SHIP_IVORY = Color3.fromHex("#ebe6dc")
local COLOR_SHIP_SHADOW = Color3.fromHex("#bfb7a8")
local COLOR_SHIP_GOLD = Color3.fromHex("#d9a745")
local COLOR_DARK_FRAME = Color3.fromHex("#28262b")
local COLOR_WARM_LAMP = Color3.fromHex("#ffd18a")

-- Construye la nave interestelar colosal de ~3,650 studs ensamblada en 3 secciones (superando el tope 2048 por Part).
local function buildStrandedInterstellarShip(parent: Instance, origin: Vector3): Model
	local shipCF = CFrame.new(origin + Vector3.new(260, 175, -1040))
		* CFrame.Angles(math.rad(-7), math.rad(54), math.rad(13))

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

	-- 3 Secciones longitudinales que suman 3,650 studs de eslora total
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

	-- Proa cincelada monumental
	Builder.makeWedge({
		name = "StarshipChiselProw",
		size = Vector3.new(250, 180, 520),
		cframe = shipCF * CFrame.new(0, 16, -2030) * CFrame.Angles(0, 0, math.rad(180)),
		color = COLOR_SHIP_GOLD,
		material = Enum.Material.Metal,
		canCollide = false,
		parent = ship,
	})

	-- Franjas longitudinales doradas de insignia imperial/científica
	for _, side in ipairs({ -1, 1 }) do
		Builder.makePart({
			name = "GoldTrimBand_Mid_" .. tostring(side),
			size = Vector3.new(14, 34, 1850),
			cframe = shipCF * CFrame.new(side * 173, 28, 200),
			color = COLOR_SHIP_GOLD,
			material = Enum.Material.Metal,
			reflectance = 0.22,
			canCollide = false,
			parent = ship,
		})
		Builder.makePart({
			name = "GoldTrimBand_Fwd_" .. tostring(side),
			size = Vector3.new(12, 28, 1250),
			cframe = shipCF * CFrame.new(side * 136, 30, -1180),
			color = COLOR_SHIP_GOLD,
			material = Enum.Material.Metal,
			reflectance = 0.22,
			canCollide = false,
			parent = ship,
		})
	end

	-- 14 Costillas estructurales gigantes expuestas a lo largo del casco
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

	-- Superestructura puente de mando y aleta dorsal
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
		reflectance = 0.25,
		canCollide = false,
		parent = ship,
	})

	-- 3 Toberas doradas titánicas en la popa (195 studs de diámetro cada una)
	for idx, xOff in ipairs({ -130, 0, 130 }) do
		local yOff = if idx == 2 then 34 else -24
		Builder.makePart({
			name = "GoldenThrusterBell_" .. tostring(idx),
			shape = Enum.PartType.Cylinder,
			size = Vector3.new(230, 195, 195),
			cframe = shipCF * CFrame.new(xOff, yOff, 1910) * CFrame.Angles(0, math.rad(90), 0),
			color = COLOR_SHIP_GOLD,
			material = Enum.Material.Metal,
			reflectance = 0.28,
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

	-- Balizas luminosas titilando muy lentamente en proa y puente (animadas en cliente por EscalaSlowBeacon)
	local beaconOffsets = {
		Vector3.new(0, 95, -2220),
		Vector3.new(0, 265, -620),
		Vector3.new(-198, 128, 1400),
	}
	for bIdx, bOff in ipairs(beaconOffsets) do
		local beacon = Builder.makePart({
			name = "StarshipSlowBeacon_" .. tostring(bIdx),
			shape = Enum.PartType.Ball,
			size = Vector3.new(18, 18, 18),
			cframe = shipCF * CFrame.new(bOff),
			color = Color3.fromHex("#ffbf5e"),
			material = Enum.Material.Neon,
			canCollide = false,
			castShadow = false,
			parent = ship,
		})
		beacon:SetAttribute("PhaseOffset", bIdx * 2.1)
		CollectionService:AddTag(beacon, Builder.SLOW_BEACON_TAG)
	end

	ship.PrimaryPart = midSpine
	CollectionService:AddTag(ship, Builder.MEGASTRUCTURE_TAG)
	ship.Parent = parent
	return ship
end

local function buildReconBasecamp(parent: Instance, origin: Vector3): ()
	local camp = Instance.new("Folder")
	camp.Name = "HumanReconCamp"

	local campCenter = origin + Vector3.new(26, 0, 148)

	-- Plataforma metálica modular del campamento
	Builder.makePart({
		name = "CampDeck",
		size = Vector3.new(22, 0.7, 18),
		cframe = CFrame.new(campCenter + Vector3.new(0, 0.35, 0)) * CFrame.Angles(0, math.rad(-18), 0),
		color = Color3.fromHex("#32353d"),
		material = Enum.Material.Metal,
		parent = camp,
	})

	-- Tienda/módulo presurizado de reconocimiento a escala humana
	Builder.buildHarborCabin(
		camp,
		CFrame.new(campCenter + Vector3.new(3, 0.6, 1)) * CFrame.Angles(0, math.rad(-24), 0),
		Color3.fromHex("#cfc7b8"),
		COLOR_SHIP_GOLD,
		COLOR_WARM_LAMP
	)

	-- Antena parabólica pequeña de campo (14 studs vs la nave de 3,650 studs)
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

	-- Cajas metálicas de expedición y focos de trabajo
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

	-- Trípode con foco de trabajo apuntando hacia la llanura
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
		color = COLOR_WARM_LAMP,
		material = Enum.Material.Neon,
		canCollide = false,
		parent = camp,
	})
	Builder.addSpotLight(lampHead, COLOR_WARM_LAMP, 2.8, 52, 54, Enum.NormalId.Front)

	camp.Parent = parent
end

function World02_CosmicYard.build(worldConfig: Types.WorldConfig, worldsContainer: Instance): Types.WorldRuntimeAnchors
	local existing = worldsContainer:FindFirstChild("World02_Sector")
	if existing then
		existing:Destroy()
	end

	local root = Instance.new("Folder")
	root.Name = "World02_Sector"

	local origin = worldConfig.sectorOrigin -- (12000, 0, 0)

	-- 1. Llanura árida ocre y dunas suaves esculpidas
	local terrainGroup = Instance.new("Folder")
	terrainGroup.Name = "OchreDesertDunes"

	local desertFloor = Builder.makePart({
		name = "OchreDesertPlain",
		size = Vector3.new(2048, 16, 2048),
		cframe = CFrame.new(origin + Vector3.new(0, -8, -280)),
		color = COLOR_OCHRE_SAND,
		material = Enum.Material.Sand,
		parent = terrainGroup,
	})

	-- Polvo mineral arrastrado suavemente por el viento desértico
	local dust = Instance.new("ParticleEmitter")
	dust.Name = "MineralWindDust"
	dust.Texture = "rbxasset://textures/particles/smoke_main.dds"
	dust.Color = ColorSequence.new(Color3.fromHex("#d99a6c"), COLOR_OCHRE_SAND)
	dust.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 18),
		NumberSequenceKeypoint.new(0.5, 34),
		NumberSequenceKeypoint.new(1, 24),
	})
	dust.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.35, 0.78),
		NumberSequenceKeypoint.new(1, 1),
	})
	dust.Lifetime = NumberRange.new(9, 14)
	dust.Rate = 14
	dust.Speed = NumberRange.new(18, 28)
	dust.EmissionDirection = Enum.NormalId.Left
	dust.SpreadAngle = Vector2.new(25, 10)
	dust.Parent = desertFloor

	-- Dunas suaves transitables a pie o planeando en baja gravedad (0.35x)
	local dunes = {
		{ x = -120, y = -28, z = -110, sx = 320, sy = 74, sz = 240, col = COLOR_OCHRE_SAND },
		{ x = 160, y = -32, z = -220, sx = 380, sy = 82, sz = 290, col = COLOR_DUNE_DEEP },
		{ x = -35, y = -31, z = -460, sx = 240, sy = 80, sz = 210, col = COLOR_OCHRE_SAND }, -- Cresta del mirador de la cuchara (cima en Y = +9)
		{ x = -360, y = -20, z = -580, sx = 540, sy = 96, sz = 410, col = COLOR_DUNE_DEEP },
		{ x = 390, y = -18, z = -640, sx = 580, sy = 110, sz = 440, col = COLOR_OCHRE_SAND },
		{ x = -640, y = 45, z = -980, sx = 420, sy = 190, sz = 360, col = COLOR_ROCK_MESA },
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

	-- Balizas discretas de ruta en el desierto entre el campamento y la cresta de la cuchara
	for step = 1, 4 do
		local t = step / 5
		local markerPos = (origin + Vector3.new(0, 0, 140)):Lerp(origin + Vector3.new(-35, 6, -440), t)
		local pole = Builder.makePart({
			name = "TrailMarker_" .. tostring(step),
			size = Vector3.new(0.28, 6.5, 0.28),
			cframe = CFrame.new(markerPos + Vector3.new(0, 3.2, 0)),
			color = COLOR_SHIP_GOLD,
			material = Enum.Material.Metal,
			parent = terrainGroup,
		})
		local tip = Builder.makePart({
			name = "TrailMarkerTip_" .. tostring(step),
			shape = Enum.PartType.Ball,
			size = Vector3.new(0.5, 0.5, 0.5),
			cframe = pole.CFrame * CFrame.new(0, 3.4, 0),
			color = COLOR_WARM_LAMP,
			material = Enum.Material.Neon,
			canCollide = false,
			parent = terrainGroup,
		})
		Builder.addPointLight(tip, COLOR_WARM_LAMP, 1.1, 18, false)
	end

	terrainGroup.Parent = root

	-- 2. Campamento humano de reconocimiento junto al inicio
	buildReconBasecamp(root, origin)

	-- 3. Nave interestelar blanca y dorada de 3,650 studs encallada en el horizonte
	buildStrandedInterstellarShip(root, origin)

	-- 4. Rincón íntimo en la cresta de duna (-35, 9, -460): caja de expedición como mesa y la Cuchara desgastada
	local tableSpot = Instance.new("Folder")
	tableSpot.Name = "IntimateSpoonOverlook"

	local crestBase = origin + Vector3.new(-35, 8.9, -460)
	Builder.makePart({
		name = "WeatheredFieldTable",
		size = Vector3.new(3.6, 2.4, 2.6),
		cframe = CFrame.new(crestBase + Vector3.new(0, 1.2, 0)) * CFrame.Angles(0, math.rad(16), 0),
		color = Color3.fromHex("#594739"),
		material = Enum.Material.Wood,
		parent = tableSpot,
	})

	local campLantern = Builder.makePart({
		name = "FieldGlassLantern",
		shape = Enum.PartType.Cylinder,
		size = Vector3.new(0.75, 0.44, 0.44),
		cframe = CFrame.new(crestBase + Vector3.new(-1.1, 2.78, -0.3)) * CFrame.Angles(0, 0, math.rad(90)),
		color = COLOR_WARM_LAMP,
		material = Enum.Material.Glass,
		transparency = 0.2,
		canCollide = false,
		parent = tableSpot,
	})
	Builder.addPointLight(campLantern, COLOR_WARM_LAMP, 0.85, 16, true)

	local surfaceCF = CFrame.new(crestBase + Vector3.new(0.2, 2.41, 0.05))
	local smallObjModel, focusPart = Builder.buildWornSpoonObject(worldConfig, surfaceCF, tableSpot)

	tableSpot.Parent = root
	root.Parent = worldsContainer

	local spawnPos = origin + worldConfig.spawnOffset
	local spawnCF = CFrame.lookAt(spawnPos, Vector3.new(crestBase.X, spawnPos.Y, crestBase.Z))

	return {
		worldId = worldConfig.id,
		rootFolder = root,
		spawnCFrame = spawnCF,
		smallObjectModel = smallObjModel,
		smallObjectFocusPart = focusPart,
	}
end

return World02_CosmicYard
