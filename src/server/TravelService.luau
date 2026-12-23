--!strict
-- TravelService.luau
-- Navegación validada entre sectores de mundos, precarga de Streaming (RequestStreamAroundAsync),
-- colocación limpia al aparecer (respetando Player.Presence) y rescate suave sin castigo al caer al vacío/nubes.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local WorldRegistry = require(Shared:WaitForChild("WorldRegistry"))

local ServerFolder = script.Parent
local ProgressService = require(ServerFolder:WaitForChild("ProgressService"))
local VehicleService = require(ServerFolder:WaitForChild("VehicleService"))
local WorldBootstrapService = require(ServerFolder:WaitForChild("WorldBootstrapService"))

local TravelService = {}

local travelCooldownByUserId: { [number]: number } = {}

local function configureSilentTravelerHumanoid(character: Model): ()
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid ~= nil then
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		humanoid.BreakJointsOnDeath = false
	end
end

local function placeCharacterAtWorld(player: Player, character: Model, worldId: string): CFrame
	VehicleService.dismountPlayer(player)
	local anchors = WorldBootstrapService.ensureWorldBuilt(worldId)
	local spawnCF = anchors.spawnCFrame

	pcall(function()
		player:RequestStreamAroundAsync(spawnCF.Position, 3)
	end)

	local hrp = character:FindFirstChild("HumanoidRootPart")
	if hrp and hrp:IsA("BasePart") then
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
	end

	character:PivotTo(spawnCF)
	configureSilentTravelerHumanoid(character)
	return spawnCF
end

function TravelService.requestWorldTravel(player: Player, targetWorldId: string, bypassUnlockCheck: boolean?): (boolean, string, CFrame)
	local cfg = WorldRegistry.get(targetWorldId)
	if cfg == nil then
		return false, "Mundo desconocido.", WorldRegistry.getWorldSpawnCFrame(WorldRegistry.FIRST_WORLD_ID)
	end

	local now = os.clock()
	local last = travelCooldownByUserId[player.UserId] or 0
	if now - last < 0.65 then
		return false, "Transición en curso.", WorldRegistry.getWorldSpawnCFrame(cfg.id)
	end

	if not bypassUnlockCheck and not ProgressService.isWorldUnlocked(player, cfg.id) then
		return false, "Este mundo aún aguarda más adelante en el viaje.", WorldRegistry.getWorldSpawnCFrame(cfg.id)
	end

	travelCooldownByUserId[player.UserId] = now

	local anchors = WorldBootstrapService.ensureWorldBuilt(cfg.id)
	ProgressService.setCurrentWorld(player, cfg.id)

	local character = player.Character
	if character ~= nil then
		placeCharacterAtWorld(player, character, cfg.id)
	end

	return true, cfg.id, anchors.spawnCFrame
end

local function setupPlayerSession(player: Player): ()
	local progress = ProgressService.loadForPlayer(player)
	WorldBootstrapService.ensureWorldBuilt(progress.currentWorldId)

	local function onCharacterAdded(character: Model): ()
		task.defer(function()
			if character.Parent == nil then
				return
			end
			character:WaitForChild("HumanoidRootPart", 8)
			local currentProgress = ProgressService.getProgress(player)
			placeCharacterAtWorld(player, character, currentProgress.currentWorldId)
		end)
	end

	player.CharacterAdded:Connect(onCharacterAdded)
	if player.Character ~= nil then
		onCharacterAdded(player.Character)
	end
end

function TravelService.init(): ()
	local remotes = Remotes.get()

	remotes.RequestWorldTravel.OnServerInvoke = function(player: Player, worldIdArg: unknown): (boolean, string, CFrame)
		if type(worldIdArg) ~= "string" then
			local fallback = WorldRegistry.getWorldSpawnCFrame(WorldRegistry.FIRST_WORLD_ID)
			return false, "Solicitud inválida.", fallback
		end
		return TravelService.requestWorldTravel(player, worldIdArg, false)
	end

	Players.PlayerAdded:Connect(setupPlayerSession)
	for _, existingPlayer in ipairs(Players:GetPlayers()) do
		task.spawn(setupPlayerSession, existingPlayer)
	end

	Players.PlayerRemoving:Connect(function(player: Player)
		travelCooldownByUserId[player.UserId] = nil
	end)

	-- Recuperación contemplativa sin muerte si un viajero cae muy por debajo de su sector activo (ej. mar de nubes)
	local accum = 0
	RunService.Heartbeat:Connect(function(dt: number)
		accum += dt
		if accum < 0.45 then
			return
		end
		accum = 0

		for _, player in ipairs(Players:GetPlayers()) do
			local character = player.Character
			if character ~= nil then
				local hrp = character:FindFirstChild("HumanoidRootPart")
				if hrp and hrp:IsA("BasePart") then
					local worldIdAttr = player:GetAttribute("CurrentWorldId")
					local worldId = if type(worldIdAttr) == "string" then worldIdAttr else WorldRegistry.FIRST_WORLD_ID
					local cfg = WorldRegistry.getOrDefault(worldId)
					local minSafeY = cfg.sectorOrigin.Y - (if cfg.isUnderwater then 260 else 115)
					if hrp.Position.Y < minSafeY then
						placeCharacterAtWorld(player, character, cfg.id)
					end
				end
			end
		end
	end)
end

return TravelService
