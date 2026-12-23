--!strict
-- VehicleService.luau
-- Instancia y desmonta el vehículo del mundo activo en el servidor con NetworkOwnership del jugador.
-- Al montar, oculta y vuelve sin masa/colisión el cuerpo del personaje para evitar cualquier fusión
-- visual o asimetría física con el vehículo, restaurándolo intacto al desmontar.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local VehicleCatalogBuilder = require(Shared:WaitForChild("VehicleCatalogBuilder"))
local WorldRegistry = require(Shared:WaitForChild("WorldRegistry"))

type SavedPartState = {
	transparency: number,
	canCollide: boolean,
	massless: boolean,
}

local VehicleService = {}

local activeVehicleByUserId: { [number]: Model } = {}
local activeWeldByUserId: { [number]: WeldConstraint } = {}
local savedCharStateByUserId: { [number]: { [Instance]: SavedPartState } } = {}
local vehiclesFolder: Folder? = nil

local function getVehiclesContainer(): Folder
	if vehiclesFolder ~= nil and vehiclesFolder.Parent ~= nil then
		return vehiclesFolder
	end
	local existing = Workspace:FindFirstChild("EscalaActiveVehicles")
	if existing and existing:IsA("Folder") then
		vehiclesFolder = existing
		return existing
	end
	local created = Instance.new("Folder")
	created.Name = "EscalaActiveVehicles"
	created.Parent = Workspace
	vehiclesFolder = created
	return created
end

local function hideCharacterForVehicle(userId: number, character: Model): ()
	local saved: { [Instance]: SavedPartState } = {}
	for _, desc in ipairs(character:GetDescendants()) do
		if desc:IsA("BasePart") then
			saved[desc] = {
				transparency = desc.Transparency,
				canCollide = desc.CanCollide,
				massless = desc.Massless,
			}
			desc.Transparency = 1
			desc.CanCollide = false
			if desc.Name ~= "HumanoidRootPart" then
				desc.Massless = true
			end
		elseif desc:IsA("Decal") then
			saved[desc] = {
				transparency = desc.Transparency,
				canCollide = false,
				massless = true,
			}
			desc.Transparency = 1
		end
	end
	savedCharStateByUserId[userId] = saved
end

local function restoreCharacterFromVehicle(userId: number, character: Model?): ()
	local saved = savedCharStateByUserId[userId]
	savedCharStateByUserId[userId] = nil
	if saved == nil or character == nil then
		return
	end

	for inst, st in pairs(saved) do
		if inst.Parent ~= nil then
			if inst:IsA("BasePart") then
				inst.Transparency = st.transparency
				inst.CanCollide = st.canCollide
				inst.Massless = st.massless
			elseif inst:IsA("Decal") then
				inst.Transparency = st.transparency
			end
		end
	end
end

function VehicleService.dismountPlayer(player: Player): ()
	local userId = player.UserId
	local prevChassisCF: CFrame? = nil

	local model = activeVehicleByUserId[userId]
	if model ~= nil and model.PrimaryPart ~= nil then
		prevChassisCF = model.PrimaryPart.CFrame
	end

	local weld = activeWeldByUserId[userId]
	if weld ~= nil then
		activeWeldByUserId[userId] = nil
		if weld.Parent ~= nil then
			weld:Destroy()
		end
	end

	if model ~= nil then
		activeVehicleByUserId[userId] = nil
		if model.Parent ~= nil then
			model:Destroy()
		end
	end

	local char = player.Character
	restoreCharacterFromVehicle(userId, char)

	if char ~= nil then
		local hum = char:FindFirstChildOfClass("Humanoid")
		if hum ~= nil then
			hum.PlatformStand = false
		end
		local hrp = char:FindFirstChild("HumanoidRootPart")
		if hrp and hrp:IsA("BasePart") then
			hrp.AssemblyLinearVelocity = Vector3.zero
			hrp.AssemblyAngularVelocity = Vector3.zero
			local refCF = prevChassisCF or hrp.CFrame
			local pos = refCF.Position + Vector3.new(0, 2.6, 0)
			local look = refCF.LookVector
			local flatLook = Vector3.new(look.X, 0, look.Z)
			if flatLook.Magnitude > 0.01 then
				char:PivotTo(CFrame.lookAt(pos, pos + flatLook.Unit))
			end
		end
	end
end

function VehicleService.mountPlayer(player: Player, worldId: string): (boolean, Model?, string)
	local cfg = WorldRegistry.getOrDefault(worldId)
	if cfg.vehicle.archetype == "None" then
		return false, nil, ""
	end

	local char = player.Character
	local hrp = if char then char:FindFirstChild("HumanoidRootPart") else nil
	local hum = if char then char:FindFirstChildOfClass("Humanoid") else nil
	if char == nil or hrp == nil or not hrp:IsA("BasePart") or hum == nil then
		return false, nil, "Viajero no disponible."
	end

	if not cfg.vehicle.canDeployInAir and not cfg.isUnderwater then
		local rayParams = RaycastParams.new()
		rayParams.FilterType = Enum.RaycastFilterType.Exclude
		rayParams.FilterDescendantsInstances = { char, getVehiclesContainer() }
		local hit = Workspace:Raycast(hrp.Position, Vector3.new(0, -18, 0), rayParams)
		if hit == nil then
			return false, nil, "Acerca los pies a una superficie para invocar " .. cfg.vehicle.displayName
		end
	end

	VehicleService.dismountPlayer(player)

	local forward = hrp.CFrame.LookVector
	local flatForward = Vector3.new(forward.X, 0, forward.Z)
	if flatForward.Magnitude < 0.01 then
		flatForward = Vector3.new(0, 0, -1)
	else
		flatForward = flatForward.Unit
	end

	local spawnOffsetY = if cfg.vehicle.archetype == "Glider" then 1.4 else 0.9
	local spawnPos = hrp.Position + Vector3.new(0, spawnOffsetY, 0)
	local spawnCF = CFrame.lookAt(spawnPos, spawnPos + flatForward)

	local vehicleModel = VehicleCatalogBuilder.buildVehicleModel(cfg, spawnCF)
	vehicleModel:SetAttribute("OwnerUserId", player.UserId)
	vehicleModel:SetAttribute("WorldId", cfg.id)
	vehicleModel.Parent = getVehiclesContainer()

	local chassis = vehicleModel.PrimaryPart
	if chassis == nil then
		vehicleModel:Destroy()
		return false, nil, "Error de ensamblaje."
	end

	-- Ocultar por completo el personaje para que desaparezca limpiamente dentro de la cabina
	hideCharacterForVehicle(player.UserId, char)
	hum.PlatformStand = true
	hrp.AssemblyLinearVelocity = Vector3.zero
	hrp.AssemblyAngularVelocity = Vector3.zero
	char:PivotTo(chassis.CFrame)

	local pilotWeld = Instance.new("WeldConstraint")
	pilotWeld.Name = "PilotChassisWeld"
	pilotWeld.Part0 = chassis
	pilotWeld.Part1 = hrp
	pilotWeld.Parent = chassis

	pcall(function()
		chassis:SetNetworkOwner(player)
	end)

	activeVehicleByUserId[player.UserId] = vehicleModel
	activeWeldByUserId[player.UserId] = pilotWeld

	return true, vehicleModel, cfg.vehicle.displayName
end

function VehicleService.init(): ()
	getVehiclesContainer()
	local remotes = Remotes.get()

	remotes.RequestToggleVehicle.OnServerInvoke = function(player: Player, actionArg: unknown): (boolean, Model?, string)
		if actionArg == "dismount" or activeVehicleByUserId[player.UserId] ~= nil then
			VehicleService.dismountPlayer(player)
			return false, nil, ""
		end

		local worldIdAttr = player:GetAttribute("CurrentWorldId")
		local worldId = if type(worldIdAttr) == "string" then worldIdAttr else WorldRegistry.FIRST_WORLD_ID
		return VehicleService.mountPlayer(player, worldId)
	end

	Players.PlayerRemoving:Connect(function(player: Player)
		VehicleService.dismountPlayer(player)
	end)
end

return VehicleService
