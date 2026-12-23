--!strict
-- ProgressService.luau
-- Persistencia robusta con DataStoreService (claves User_{UserId} compatibles con RTBF,
-- reintentos con backoff exponencial y fallback limpio en memoria para pruebas locales en Studio).

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local Types = require(Shared:WaitForChild("Types"))
local WorldRegistry = require(Shared:WaitForChild("WorldRegistry"))

local STORE_NAME = "EscalaDeLoPequeno_v1"
local MAX_RETRIES = 3

local ProgressService = {}

local sessionCache: { [number]: Types.ProgressData } = {}
local dirtyFlags: { [number]: boolean } = {}
local dataStore: GlobalDataStore? = nil
local storeOfflineWarned = false

local function makeDefaultProgress(): Types.ProgressData
	return {
		currentWorldId = WorldRegistry.FIRST_WORLD_ID,
		discoveredWorlds = {},
		epilogueUnlocked = false,
		soloMode = false,
	}
end

local function cloneProgress(src: Types.ProgressData): Types.ProgressData
	local discoveredCopy: { [string]: boolean } = {}
	for k, v in pairs(src.discoveredWorlds) do
		if v == true then
			discoveredCopy[k] = true
		end
	end
	return {
		currentWorldId = src.currentWorldId,
		discoveredWorlds = discoveredCopy,
		epilogueUnlocked = src.epilogueUnlocked,
		soloMode = src.soloMode,
	}
end

local function sanitizeLoadedData(raw: unknown): Types.ProgressData
	local clean = makeDefaultProgress()
	if type(raw) ~= "table" then
		return clean
	end

	local tbl = raw :: { [string]: unknown }
	local rawWorldId = tbl.currentWorldId
	if type(rawWorldId) == "string" and WorldRegistry.get(rawWorldId) ~= nil then
		clean.currentWorldId = rawWorldId
	end

	local rawDiscovered = tbl.discoveredWorlds
	if type(rawDiscovered) == "table" then
		for k, v in pairs(rawDiscovered :: { [unknown]: unknown }) do
			if type(k) == "string" and v == true and WorldRegistry.get(k) ~= nil then
				clean.discoveredWorlds[k] = true
			end
		end
	end

	if type(tbl.epilogueUnlocked) == "boolean" then
		clean.epilogueUnlocked = tbl.epilogueUnlocked
	end

	if type(tbl.soloMode) == "boolean" then
		clean.soloMode = tbl.soloMode
	end

	-- Verifica si los 8 mundos principales fueron descubiertos para asegurar desbloqueo del Epílogo
	local allEight = true
	for i = 1, 8 do
		local wId = string.format("World%02d", i)
		if not clean.discoveredWorlds[wId] then
			allEight = false
			break
		end
	end
	if allEight then
		clean.epilogueUnlocked = true
	end

	return clean
end

local function getStore(): GlobalDataStore?
	if dataStore ~= nil then
		return dataStore
	end
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(STORE_NAME)
	end)
	if ok and result ~= nil then
		dataStore = result
		return result
	end
	if not storeOfflineWarned then
		storeOfflineWarned = true
		warn("[ProgressService] Studio API Services no disponible; usando persistencia en memoria para esta sesión.")
	end
	return nil
end

local function keyForUserId(userId: number): string
	return "User_" .. tostring(userId)
end

local function syncAttributesAndNotify(player: Player, data: Types.ProgressData): ()
	player:SetAttribute("CurrentWorldId", data.currentWorldId)
	player:SetAttribute("SoloMode", data.soloMode)
	player:SetAttribute("EpilogueUnlocked", data.epilogueUnlocked)
	Remotes.get().ProgressUpdated:FireClient(player, cloneProgress(data))
end

function ProgressService.loadForPlayer(player: Player): Types.ProgressData
	local userId = player.UserId
	if sessionCache[userId] ~= nil then
		return cloneProgress(sessionCache[userId])
	end

	local store = getStore()
	local loaded: unknown = nil

	if store ~= nil and userId > 0 then
		local key = keyForUserId(userId)
		for attempt = 1, MAX_RETRIES do
			local ok, res = pcall(function()
				return store:GetAsync(key)
			end)
			if ok then
				loaded = res
				break
			else
				if attempt == MAX_RETRIES then
					if not storeOfflineWarned then
						storeOfflineWarned = true
						warn("[ProgressService] Fallback a sesión en memoria (DataStore offline en Studio).")
					end
				else
					task.wait(0.4 * (2 ^ (attempt - 1)))
				end
			end
		end
	end

	local sanitized = sanitizeLoadedData(loaded)
	sessionCache[userId] = sanitized
	dirtyFlags[userId] = false
	syncAttributesAndNotify(player, sanitized)
	return cloneProgress(sanitized)
end

function ProgressService.saveForPlayer(player: Player, force: boolean?): boolean
	local userId = player.UserId
	local data = sessionCache[userId]
	if data == nil then
		return false
	end
	if not force and not dirtyFlags[userId] then
		return true
	end

	local store = getStore()
	if store == nil or userId <= 0 then
		dirtyFlags[userId] = false
		return false
	end

	local payload = cloneProgress(data)
	local key = keyForUserId(userId)

	for attempt = 1, MAX_RETRIES do
		local ok, err = pcall(function()
			store:SetAsync(key, payload, { userId })
		end)
		if ok then
			dirtyFlags[userId] = false
			return true
		else
			if attempt == MAX_RETRIES then
				if not RunService:IsStudio() then
					warn("[ProgressService] Error al guardar progreso:", err)
				end
			else
				task.wait(0.4 * (2 ^ (attempt - 1)))
			end
		end
	end

	return false
end

function ProgressService.getProgress(player: Player): Types.ProgressData
	local cached = sessionCache[player.UserId]
	if cached == nil then
		return ProgressService.loadForPlayer(player)
	end
	return cloneProgress(cached)
end

function ProgressService.setCurrentWorld(player: Player, worldId: string): Types.ProgressData
	if WorldRegistry.get(worldId) == nil then
		return ProgressService.getProgress(player)
	end
	local userId = player.UserId
	local data = sessionCache[userId]
	if data == nil then
		ProgressService.loadForPlayer(player)
		data = sessionCache[userId]
	end
	if data ~= nil and data.currentWorldId ~= worldId then
		data.currentWorldId = worldId
		dirtyFlags[userId] = true
		syncAttributesAndNotify(player, data)
	end
	return ProgressService.getProgress(player)
end

function ProgressService.markWorldDiscovered(player: Player, worldId: string): Types.ProgressData
	local cfg = WorldRegistry.get(worldId)
	if cfg == nil then
		return ProgressService.getProgress(player)
	end

	local userId = player.UserId
	local data = sessionCache[userId]
	if data == nil then
		ProgressService.loadForPlayer(player)
		data = sessionCache[userId]
	end

	if data ~= nil then
		local changed = false
		if not data.discoveredWorlds[worldId] then
			data.discoveredWorlds[worldId] = true
			changed = true
		end

		if worldId == "World08" then
			if not data.epilogueUnlocked then
				data.epilogueUnlocked = true
				changed = true
			end
		else
			local allEight = true
			for i = 1, 8 do
				if not data.discoveredWorlds[string.format("World%02d", i)] then
					allEight = false
					break
				end
			end
			if allEight and not data.epilogueUnlocked then
				data.epilogueUnlocked = true
				changed = true
			end
		end

		if changed then
			dirtyFlags[userId] = true
			syncAttributesAndNotify(player, data)
			task.spawn(function()
				ProgressService.saveForPlayer(player, true)
			end)
		end
	end

	return ProgressService.getProgress(player)
end

function ProgressService.setSoloMode(player: Player, soloMode: boolean): Types.ProgressData
	local userId = player.UserId
	local data = sessionCache[userId]
	if data == nil then
		ProgressService.loadForPlayer(player)
		data = sessionCache[userId]
	end
	if data ~= nil and data.soloMode ~= soloMode then
		data.soloMode = soloMode
		dirtyFlags[userId] = true
		syncAttributesAndNotify(player, data)
	end
	return ProgressService.getProgress(player)
end

function ProgressService.isWorldUnlocked(player: Player, targetWorldId: string): boolean
	local cfg = WorldRegistry.get(targetWorldId)
	if cfg == nil then
		return false
	end
	if cfg.order == 1 then
		return true
	end

	local data = ProgressService.getProgress(player)
	if data.currentWorldId == targetWorldId or data.discoveredWorlds[targetWorldId] == true then
		return true
	end

	-- Se desbloquea el siguiente mundo inmediatamente al haber descubierto el mundo anterior
	local prevWorldId = string.format("World%02d", cfg.order - 1)
	if data.discoveredWorlds[prevWorldId] == true then
		return true
	end

	if targetWorldId == WorldRegistry.EPILOGUE_WORLD_ID and data.epilogueUnlocked then
		return true
	end

	return false
end

function ProgressService.init(): ()
	local remotes = Remotes.get()

	remotes.GetProgress.OnServerInvoke = function(player: Player): Types.ProgressData
		return ProgressService.getProgress(player)
	end

	remotes.ReportObjectDiscovered.OnServerEvent:Connect(function(player: Player, worldIdArg: unknown)
		if type(worldIdArg) ~= "string" then
			return
		end
		-- Verificar proximidad razonable o mundo actual para evitar reportes accidentales
		local current = ProgressService.getProgress(player).currentWorldId
		if current == worldIdArg or worldIdArg == WorldRegistry.EPILOGUE_WORLD_ID then
			ProgressService.markWorldDiscovered(player, worldIdArg)
		end
	end)

	remotes.SetSoloMode.OnServerEvent:Connect(function(player: Player, soloArg: unknown)
		if type(soloArg) ~= "boolean" then
			return
		end
		ProgressService.setSoloMode(player, soloArg)
	end)

	Players.PlayerRemoving:Connect(function(player: Player)
		ProgressService.saveForPlayer(player, false)
		sessionCache[player.UserId] = nil
		dirtyFlags[player.UserId] = nil
	end)

	game:BindToClose(function()
		for _, player in ipairs(Players:GetPlayers()) do
			ProgressService.saveForPlayer(player, false)
		end
	end)
end

return ProgressService
