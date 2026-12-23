--!strict
-- WorldBuilderUtils.luau
-- Constructores geométricos estilizados/PBR, referencias a escala humana, iluminación cálida
-- y ensamblaje de objetos pequeños cotidianos con ganchos a AssetConfig.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AssetConfig = require(Shared:WaitForChild("AssetConfig"))
local Types = require(Shared:WaitForChild("Types"))

export type PartSpec = {
	name: string?,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	material: Enum.Material?,
	transparency: number?,
	reflectance: number?,
	canCollide: boolean?,
	castShadow: boolean?,
	shape: Enum.PartType?,
	parent: Instance,
}

local WorldBuilderUtils = {}

WorldBuilderUtils.SMALL_OBJECT_TAG = "EscalaSmallObject"
WorldBuilderUtils.MEGASTRUCTURE_TAG = "EscalaMegastructure"
WorldBuilderUtils.DRIFTING_AIRSHIP_TAG = "EscalaDriftingAirship"
WorldBuilderUtils.THERMAL_COLUMN_TAG = "EscalaThermalColumn"

function WorldBuilderUtils.makePart(spec: PartSpec): Part
	local p = Instance.new("Part")
	p.Name = spec.name or "Part"
	if spec.shape ~= nil then
		p.Shape = spec.shape
	end
	p.Size = spec.size
	p.CFrame = spec.cframe
	p.Color = spec.color
	p.Material = spec.material or Enum.Material.SmoothPlastic
	p.Transparency = spec.transparency or 0
	p.Reflectance = spec.reflectance or 0
	p.Anchored = true
	p.CanCollide = if spec.canCollide ~= nil then spec.canCollide else true
	p.CastShadow = if spec.castShadow ~= nil then spec.castShadow else true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = spec.parent
	return p
end

function WorldBuilderUtils.makeWedge(spec: PartSpec): WedgePart
	local w = Instance.new("WedgePart")
	w.Name = spec.name or "Wedge"
	w.Size = spec.size
	w.CFrame = spec.cframe
	w.Color = spec.color
	w.Material = spec.material or Enum.Material.SmoothPlastic
	w.Transparency = spec.transparency or 0
	w.Reflectance = spec.reflectance or 0
	w.Anchored = true
	w.CanCollide = if spec.canCollide ~= nil then spec.canCollide else true
	w.CastShadow = if spec.castShadow ~= nil then spec.castShadow else true
	w.TopSurface = Enum.SurfaceType.Smooth
	w.BottomSurface = Enum.SurfaceType.Smooth
	w.Parent = spec.parent
	return w
end

function WorldBuilderUtils.addPointLight(
	parent: Instance,
	color: Color3,
	brightness: number,
	range: number,
	shadows: boolean?
): PointLight
	local light = Instance.new("PointLight")
	light.Color = color
	light.Brightness = brightness
	light.Range = range
	light.Shadows = if shadows ~= nil then shadows else true
	light.Parent = parent
	return light
end

function WorldBuilderUtils.addSpotLight(
	parent: Instance,
	color: Color3,
	brightness: number,
	range: number,
	angle: number,
	face: Enum.NormalId?
): SpotLight
	local light = Instance.new("SpotLight")
	light.Color = color
	light.Brightness = brightness
	light.Range = range
	light.Angle = angle
	light.Face = face or Enum.NormalId.Front
	light.Shadows = true
	light.Parent = parent
	return light
end

-- Crea un farol humano cálido (~7.5 studs de altura) para dar referencia inmediata de escala.
function WorldBuilderUtils.buildWarmLanternPost(
	parent: Instance,
	baseCFrame: CFrame,
	postColor: Color3,
	glowColor: Color3
): Model
	local lantern = Instance.new("Model")
	lantern.Name = "WarmLanternPost"

	WorldBuilderUtils.makePart({
		name = "Base",
		size = Vector3.new(1.2, 0.5, 1.2),
		cframe = baseCFrame * CFrame.new(0, 0.25, 0),
		color = postColor,
		material = Enum.Material.Metal,
		parent = lantern,
	})

	WorldBuilderUtils.makePart({
		name = "Pole",
		size = Vector3.new(0.35, 6.4, 0.35),
		cframe = baseCFrame * CFrame.new(0, 3.7, 0),
		color = postColor,
		material = Enum.Material.Metal,
		parent = lantern,
	})

	WorldBuilderUtils.makePart({
		name = "Arm",
		size = Vector3.new(0.28, 0.28, 1.4),
		cframe = baseCFrame * CFrame.new(0, 6.8, -0.45),
		color = postColor,
		material = Enum.Material.Metal,
		parent = lantern,
	})

	local bulb = WorldBuilderUtils.makePart({
		name = "Bulb",
		size = Vector3.new(0.65, 0.85, 0.65),
		cframe = baseCFrame * CFrame.new(0, 6.3, -0.95),
		color = glowColor,
		material = Enum.Material.Neon,
		canCollide = false,
		castShadow = false,
		parent = lantern,
	})

	WorldBuilderUtils.addPointLight(bulb, glowColor, 1.85, 28, true)

	lantern.Parent = parent
	return lantern
end

-- Construye barandillas metálicas a escala humana (~3.4 studs de alto) a lo largo de un segmento.
function WorldBuilderUtils.buildRailingRun(
	parent: Instance,
	startPos: Vector3,
	endPos: Vector3,
	railColor: Color3,
	postSpacing: number
): Model
	local group = Instance.new("Model")
	group.Name = "SafetyRailing"

	local delta = endPos - startPos
	local length = delta.Magnitude
	if length < 0.5 then
		group.Parent = parent
		return group
	end

	local mid = (startPos + endPos) * 0.5
	local orient = CFrame.lookAt(mid, endPos)

	-- Pasamanos superior e intermedio
	WorldBuilderUtils.makePart({
		name = "TopBar",
		size = Vector3.new(0.22, 0.22, length),
		cframe = orient * CFrame.new(0, 3.3, 0),
		color = railColor,
		material = Enum.Material.Metal,
		parent = group,
	})

	WorldBuilderUtils.makePart({
		name = "MidBar",
		size = Vector3.new(0.16, 0.16, length),
		cframe = orient * CFrame.new(0, 1.85, 0),
		color = railColor,
		material = Enum.Material.Metal,
		canCollide = false,
		parent = group,
	})

	local count = math.max(2, math.floor(length / math.max(4, postSpacing)) + 1)
	for i = 0, count - 1 do
		local alpha = if count == 1 then 0 else i / (count - 1)
		local p = startPos:Lerp(endPos, alpha)
		WorldBuilderUtils.makePart({
			name = "Post",
			size = Vector3.new(0.26, 3.4, 0.26),
			cframe = CFrame.new(p + Vector3.new(0, 1.7, 0)),
			color = railColor,
			material = Enum.Material.Metal,
			canCollide = false,
			parent = group,
		})
	end

	group.Parent = parent
	return group
end

-- Construye una caseta humana cálida (~16 x 11 x 13 studs) con ventanas ámbar iluminadas.
function WorldBuilderUtils.buildHarborCabin(
	parent: Instance,
	cabinCFrame: CFrame,
	wallColor: Color3,
	roofColor: Color3,
	windowGlowColor: Color3
): Model
	local cabin = Instance.new("Model")
	cabin.Name = "HumanScaleCabin"

	WorldBuilderUtils.makePart({
		name = "Foundation",
		size = Vector3.new(16, 0.8, 13),
		cframe = cabinCFrame * CFrame.new(0, 0.4, 0),
		color = Color3.fromHex("#2a2d36"),
		material = Enum.Material.Concrete,
		parent = cabin,
	})

	WorldBuilderUtils.makePart({
		name = "CabinBody",
		size = Vector3.new(14.5, 9.2, 11.5),
		cframe = cabinCFrame * CFrame.new(0, 5.4, 0),
		color = wallColor,
		material = Enum.Material.Metal,
		parent = cabin,
	})

	WorldBuilderUtils.makePart({
		name = "RoofOverhang",
		size = Vector3.new(16.6, 0.9, 13.6),
		cframe = cabinCFrame * CFrame.new(0, 10.3, 0) * CFrame.Angles(math.rad(4), 0, 0),
		color = roofColor,
		material = Enum.Material.Metal,
		parent = cabin,
	})

	-- Ventanas ámbar encendidas (frontal y lateral)
	local frontWin = WorldBuilderUtils.makePart({
		name = "FrontAmberWindow",
		size = Vector3.new(5.6, 3.1, 0.35),
		cframe = cabinCFrame * CFrame.new(-2.2, 5.8, -5.7),
		color = windowGlowColor,
		material = Enum.Material.Neon,
		canCollide = false,
		castShadow = false,
		parent = cabin,
	})
	WorldBuilderUtils.addPointLight(frontWin, windowGlowColor, 1.6, 26, true)

	WorldBuilderUtils.makePart({
		name = "WindowMullionV",
		size = Vector3.new(0.2, 3.2, 0.45),
		cframe = cabinCFrame * CFrame.new(-2.2, 5.8, -5.72),
		color = roofColor,
		material = Enum.Material.Metal,
		canCollide = false,
		parent = cabin,
	})

	WorldBuilderUtils.makePart({
		name = "SideAmberWindow",
		size = Vector3.new(0.35, 2.8, 4.4),
		cframe = cabinCFrame * CFrame.new(7.2, 5.8, 0),
		color = windowGlowColor,
		material = Enum.Material.Neon,
		canCollide = false,
		castShadow = false,
		parent = cabin,
	})

	-- Puerta a escala humana (~7 studs)
	WorldBuilderUtils.makePart({
		name = "Door",
		size = Vector3.new(3.4, 7.0, 0.35),
		cframe = cabinCFrame * CFrame.new(4.0, 4.3, -5.7),
		color = roofColor,
		material = Enum.Material.Metal,
		parent = cabin,
	})

	-- Antena de techo
	WorldBuilderUtils.makePart({
		name = "RadioMast",
		size = Vector3.new(0.25, 9.5, 0.25),
		cframe = cabinCFrame * CFrame.new(-5.2, 15.2, 3.2),
		color = Color3.fromHex("#8b939c"),
		material = Enum.Material.Metal,
		canCollide = false,
		parent = cabin,
	})

	local mastBeacon = WorldBuilderUtils.makePart({
		name = "MastBeacon",
		size = Vector3.new(0.45, 0.45, 0.45),
		shape = Enum.PartType.Ball,
		cframe = cabinCFrame * CFrame.new(-5.2, 20.1, 3.2),
		color = Color3.fromHex("#ff5938"),
		material = Enum.Material.Neon,
		canCollide = false,
		castShadow = false,
		parent = cabin,
	})
	WorldBuilderUtils.addPointLight(mastBeacon, Color3.fromHex("#ff5938"), 1.1, 14, false)

	cabin.Parent = parent
	return cabin
end

-- Registra y envuelve el Objeto Pequeño de un mundo con su mesa/pedestal íntimo y atributos de inspección.
function WorldBuilderUtils.registerSmallObjectModel(
	worldConfig: Types.WorldConfig,
	objectModel: Model,
	focusPart: BasePart,
	parent: Instance
): Model
	objectModel.Name = "SmallObject_" .. worldConfig.id
	objectModel.PrimaryPart = focusPart
	objectModel.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	objectModel:SetAttribute("WorldId", worldConfig.id)
	objectModel:SetAttribute("ObjectName", worldConfig.objectName)
	objectModel:SetAttribute("PoeticReflection", worldConfig.poeticReflection)
	CollectionService:AddTag(objectModel, WorldBuilderUtils.SMALL_OBJECT_TAG)
	objectModel.Parent = parent
	return objectModel
end

-- Construye el Frasco de Especias / Salero de Mesa (Mundo 1) en 3D detallado (o carga CustomAsset).
function WorldBuilderUtils.buildSpiceJarObject(worldConfig: Types.WorldConfig, tableSurfaceCFrame: CFrame, parent: Instance): (Model, BasePart)
	local custom = AssetConfig.resolveCustomModel("SmallObjects", "World01_SpiceJar")
	if custom ~= nil and custom.PrimaryPart ~= nil then
		custom:PivotTo(tableSurfaceCFrame)
		local focus = custom.PrimaryPart :: BasePart
		WorldBuilderUtils.registerSmallObjectModel(worldConfig, custom, focus, parent)
		return custom, focus
	end

	local model = Instance.new("Model")

	-- Mantelito tejido crema bajo el salero
	WorldBuilderUtils.makePart({
		name = "LinenCoaster",
		size = Vector3.new(1.55, 0.05, 1.35),
		cframe = tableSurfaceCFrame * CFrame.new(0, 0.025, 0) * CFrame.Angles(0, math.rad(14), 0),
		color = Color3.fromHex("#efe3ce"),
		material = Enum.Material.Fabric,
		canCollide = false,
		parent = model,
	})

	-- Cuerpo cilíndrico de vidrio (Nota: Cylinder en Roblox tiene su eje a lo largo de X)
	local glassBody = WorldBuilderUtils.makePart({
		name = "GlassJar",
		shape = Enum.PartType.Cylinder,
		size = Vector3.new(1.05, 0.68, 0.68),
		cframe = tableSurfaceCFrame * CFrame.new(0, 0.56, 0) * CFrame.Angles(0, 0, math.rad(90)),
		color = Color3.fromHex("#e9f4f7"),
		material = Enum.Material.Glass,
		transparency = 0.42,
		reflectance = 0.22,
		canCollide = false,
		parent = model,
	})

	-- Contenido interior de especias/sal rosada-terracota
	local spiceCore = WorldBuilderUtils.makePart({
		name = "SpiceFill",
		shape = Enum.PartType.Cylinder,
		size = Vector3.new(0.74, 0.56, 0.56),
		cframe = tableSurfaceCFrame * CFrame.new(0, 0.43, 0) * CFrame.Angles(0, 0, math.rad(90)),
		color = Color3.fromHex("#c95b3c"),
		material = Enum.Material.Sand,
		canCollide = false,
		parent = model,
	})

	-- Etiqueta pequeña de papel crema en el frente
	WorldBuilderUtils.makePart({
		name = "PaperLabel",
		size = Vector3.new(0.42, 0.34, 0.04),
		cframe = tableSurfaceCFrame * CFrame.new(0, 0.52, 0.33),
		color = Color3.fromHex("#f7ebd2"),
		material = Enum.Material.SmoothPlastic,
		canCollide = false,
		parent = model,
	})

	-- Tapa perforada de latón metálico
	WorldBuilderUtils.makePart({
		name = "BrassCap",
		shape = Enum.PartType.Cylinder,
		size = Vector3.new(0.22, 0.72, 0.72),
		cframe = tableSurfaceCFrame * CFrame.new(0, 1.14, 0) * CFrame.Angles(0, 0, math.rad(90)),
		color = Color3.fromHex("#d9aa55"),
		material = Enum.Material.Metal,
		reflectance = 0.3,
		canCollide = false,
		parent = model,
	})

	-- Pequeños granos de especia derramados sobre el mantelito
	for i = 1, 5 do
		local angle = i * 1.15
		local r = 0.46 + (i % 2) * 0.12
		WorldBuilderUtils.makePart({
			name = "SpiceGrain_" .. tostring(i),
			size = Vector3.new(0.06, 0.04, 0.06),
			cframe = tableSurfaceCFrame * CFrame.new(math.cos(angle) * r, 0.06, math.sin(angle) * r),
			color = Color3.fromHex("#d46746"),
			material = Enum.Material.Sand,
			canCollide = false,
			castShadow = false,
			parent = model,
		})
	end

	-- Luz íntima sutil para destacar el cristal en el primer plano con DepthOfField
	WorldBuilderUtils.addPointLight(glassBody, Color3.fromHex("#ffd699"), 0.85, 9, false)

	WorldBuilderUtils.registerSmallObjectModel(worldConfig, model, spiceCore, parent)
	return model, spiceCore
end

-- Construye una plataforma y objeto semilla limpio para mundos de fases futuras (Fases 2-4)
-- garantizando que "Seguir avanzando" funcione sin errores desde el Día 1.
function WorldBuilderUtils.buildPreviewSectorAnchor(worldConfig: Types.WorldConfig, parent: Instance): Types.WorldRuntimeAnchors
	local root = Instance.new("Folder")
	root.Name = worldConfig.id .. "_Sector"

	local origin = worldConfig.sectorOrigin
	local spawnPos = origin + worldConfig.spawnOffset
	local objPos = origin + worldConfig.objectOffset

	local dir = Vector3.new(objPos.X - spawnPos.X, 0, objPos.Z - spawnPos.Z)
	local dist = math.max(120, dir.Magnitude + 40)
	local mid = (Vector3.new(spawnPos.X, origin.Y, spawnPos.Z) + Vector3.new(objPos.X, origin.Y, objPos.Z)) * 0.5
	local walkwayCF = if dir.Magnitude > 0.1
		then CFrame.lookAt(mid, mid + dir.Unit)
		else CFrame.new(mid)

	WorldBuilderUtils.makePart({
		name = "SectorDeck",
		size = Vector3.new(44, 3, dist),
		cframe = walkwayCF * CFrame.new(0, 0, 0),
		color = Color3.fromHex("#2c323d"),
		material = Enum.Material.Metal,
		parent = root,
	})

	local pedestalTop = Vector3.new(objPos.X, origin.Y + 4.2, objPos.Z)
	WorldBuilderUtils.makePart({
		name = "PreviewTable",
		size = Vector3.new(4.2, 2.7, 4.2),
		cframe = CFrame.new(pedestalTop - Vector3.new(0, 1.35, 0)),
		color = Color3.fromHex("#5c4433"),
		material = Enum.Material.Wood,
		parent = root,
	})

	local objModel = Instance.new("Model")
	local token = WorldBuilderUtils.makePart({
		name = "SmallObjectCore",
		size = Vector3.new(0.9, 0.9, 0.9),
		cframe = CFrame.new(pedestalTop + Vector3.new(0, 0.45, 0)),
		color = worldConfig.accentColor,
		material = Enum.Material.SmoothPlastic,
		parent = objModel,
	})
	WorldBuilderUtils.addPointLight(token, worldConfig.accentColor, 1.2, 12, false)
	WorldBuilderUtils.registerSmallObjectModel(worldConfig, objModel, token, root)

	root.Parent = parent

	local lookTarget = Vector3.new(pedestalTop.X, spawnPos.Y, pedestalTop.Z)
	local spawnCF = if (lookTarget - spawnPos).Magnitude > 0.1
		then CFrame.lookAt(Vector3.new(spawnPos.X, origin.Y + 5, spawnPos.Z), lookTarget)
		else CFrame.new(Vector3.new(spawnPos.X, origin.Y + 5, spawnPos.Z))

	return {
		worldId = worldConfig.id,
		rootFolder = root,
		spawnCFrame = spawnCF,
		smallObjectModel = objModel,
		smallObjectFocusPart = token,
	}
end

return WorldBuilderUtils
