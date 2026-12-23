--!strict
-- VehicleController.luau
-- Interfaz tipada de invocación diegética [E] de vehículos por mundo.
-- Nota de Hoja de Ruta: En Fase 1 expone el estado limpio y prepara los puntos de anclaje;
-- en Fase 2 se despliegan los 4 motores físicos completos con Constraints (Hover, Glider, Moto, Submarine).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared:WaitForChild("Types"))
local WorldRegistry = require(Shared:WaitForChild("WorldRegistry"))

local VehicleController = {}

local currentWorldConfig: Types.WorldConfig = WorldRegistry.getOrDefault(WorldRegistry.FIRST_WORLD_ID)
local mounted = false

function VehicleController.setWorld(worldId: string): ()
	if mounted then
		VehicleController.dismount()
	end
	currentWorldConfig = WorldRegistry.getOrDefault(worldId)
end

function VehicleController.isMounted(): boolean
	return mounted
end

function VehicleController.dismount(): ()
	mounted = false
end

-- En Fase 1 informa limpiamente que la física de vehículos entra en Fase 2 sin romper la inmersión.
function VehicleController.toggleMount(): (boolean, string)
	if currentWorldConfig.vehicle.archetype == "None" then
		return false, ""
	end
	return false, currentWorldConfig.vehicle.displayName .. " (Físicas de vehículo programadas en Fase 2)"
end

function VehicleController.init(): ()
	currentWorldConfig = WorldRegistry.getOrDefault(WorldRegistry.FIRST_WORLD_ID)
end

return VehicleController
