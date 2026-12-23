--!strict
-- WorldBootstrapService.luau
-- Gestiona la creación limpia de sectores espaciales (cuadrícula 3x3 cada 12,000 studs) en Workspace.EscalaWorlds.
-- Respeta sectores pre-importados en Workspace si existen, o ejecuta los constructores procedurales de ReplicatedStorage.Worlds.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared:WaitForChild("Types"))
local WorldRegistry = require(Shared:WaitForChild("WorldRegistry"))

local Worlds = ReplicatedStorage:WaitForChild("Worlds")
local WorldBuilderUtils = require(Worlds:WaitForChild("WorldBuilderUtils"))
local World01_CloudPort = require(Worlds:WaitForChild("World01_CloudPort"))
local World02_CosmicYard = require(Worlds:WaitForChild("World02_CosmicYard"))
local World03_WhiteArray = require(Worlds:WaitForChild("World03_WhiteArray"))
local World04_GiantsAbyss = require(Worlds:WaitForChild("World04_GiantsAbyss"))

export type WorldBuilderFn = (worldConfig: Types.WorldConfig, worldsContainer: Instance) -> Types.WorldRuntimeAnchors

local WorldBootstrapService = {}

local anchorsByWorldId: { [string]: Types.WorldRuntimeAnchors } = {}
local worldsContainer: Folder? = nil

-- Tabla tipada de constructores dedicados por mundo (Mundos 1-4 activos en Fase 2; Mundos 5-9 en Fases 3-4).
local DEDICATED_BUILDERS: { [string]: WorldBuilderFn } = {
	World01 = World01_CloudPort.build,
	World02 = World02_CosmicYard.build,
	World03 = World03_WhiteArray.build,
	World04 = World04_GiantsAbyss.build,
}

local function getWorldsContainer(): Folder
	if worldsContainer ~= nil and worldsContainer.Parent ~= nil then
		return worldsContainer
	end
	local existing = Workspace:FindFirstChild("EscalaWorlds")
	if existing and existing:IsA("Folder") then
		worldsContainer = existing
		return existing
	end
	local created = Instance.new("Folder")
	created.Name = "EscalaWorlds"
	created.Parent = Workspace
	worldsContainer = created
	return created
end

-- Limpia elementos por defecto de una plantilla vacía de Roblox Studio (Baseplate, SpawnLocation, pruebas previas)
-- para que el océano de nubes y los sectores espaciales luzcan puros.
local function clearDefaultTemplateClutter(): ()
	local clutterNames = { "Baseplate", "SpawnLocation", "EscalaDeLoPequenio" }
	for _, name in ipairs(clutterNames) do
		local item = Workspace:FindFirstChild(name)
		if item ~= nil then
			item:Destroy()
		end
	end
end

-- Si el desarrollador colocó manualmente un Folder "<WorldId>_Sector" en Workspace.EscalaWorlds, lo respeta.
local function tryAdoptPreImportedSector(worldConfig: Types.WorldConfig, container: Folder): Types.WorldRuntimeAnchors?
	local sectorName = worldConfig.id .. "_Sector"
	local existing = container:FindFirstChild(sectorName)
	if existing == nil or not existing:IsA("Folder") then
		return nil
	end

	local foundModel: Model? = nil
	local foundFocus: BasePart? = nil

	for _, inst in ipairs(existing:GetDescendants()) do
		if inst:IsA("Model") and CollectionService:HasTag(inst, WorldBuilderUtils.SMALL_OBJECT_TAG) then
			foundModel = inst
			foundFocus = inst.PrimaryPart or inst:FindFirstChildWhichIsA("BasePart")
			break
		end
	end

	if foundModel == nil or foundFocus == nil then
		return nil
	end

	return {
		worldId = worldConfig.id,
		rootFolder = existing,
		spawnCFrame = WorldRegistry.getWorldSpawnCFrame(worldConfig.id),
		smallObjectModel = foundModel,
		smallObjectFocusPart = foundFocus,
	}
end

function WorldBootstrapService.registerBuilder(worldId: string, builderFn: WorldBuilderFn): ()
	DEDICATED_BUILDERS[worldId] = builderFn
end

function WorldBootstrapService.ensureWorldBuilt(worldId: string): Types.WorldRuntimeAnchors
	local cached = anchorsByWorldId[worldId]
	if cached ~= nil and cached.rootFolder.Parent ~= nil then
		return cached
	end

	local cfg = WorldRegistry.getOrDefault(worldId)
	local container = getWorldsContainer()

	local adopted = tryAdoptPreImportedSector(cfg, container)
	if adopted ~= nil then
		anchorsByWorldId[cfg.id] = adopted
		return adopted
	end

	local builder = DEDICATED_BUILDERS[cfg.id]
	local built: Types.WorldRuntimeAnchors
	if builder ~= nil then
		built = builder(cfg, container)
	else
		built = WorldBuilderUtils.buildPreviewSectorAnchor(cfg, container)
	end

	anchorsByWorldId[cfg.id] = built
	return built
end

function WorldBootstrapService.init(): ()
	clearDefaultTemplateClutter()
	getWorldsContainer()
	-- Construir el Mundo 1 Piloto de inmediato al iniciar el servidor
	WorldBootstrapService.ensureWorldBuilt(WorldRegistry.FIRST_WORLD_ID)
end

return WorldBootstrapService
