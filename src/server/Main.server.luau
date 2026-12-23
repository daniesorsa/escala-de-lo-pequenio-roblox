--!strict
-- Main.server.luau
-- Punto de arranque ordenado del servidor para ESCALA DE LO PEQUEÑO.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))

local ServerFolder = script.Parent
local WorldBootstrapService = require(ServerFolder:WaitForChild("WorldBootstrapService"))
local ProgressService = require(ServerFolder:WaitForChild("ProgressService"))
local VehicleService = require(ServerFolder:WaitForChild("VehicleService"))
local TravelService = require(ServerFolder:WaitForChild("TravelService"))
local TravelerPresenceService = require(ServerFolder:WaitForChild("TravelerPresenceService"))

-- 1. Inicializar canal de red tipado
Remotes.get()

-- 2. Construir infraestructura base de sectores y Mundo 1 Piloto
WorldBootstrapService.init()

-- 3. Iniciar persistencia DataStore y eventos de descubrimiento
ProgressService.init()

-- 4. Iniciar servicio de vehículos con NetworkOwnership de jugador
VehicleService.init()

-- 5. Iniciar navegación entre mundos y rescate suave de caídas
TravelService.init()

-- 6. Iniciar presencia silenciosa entre viajeros
TravelerPresenceService.init()
