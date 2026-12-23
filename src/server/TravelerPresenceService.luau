--!strict
-- TravelerPresenceService.luau
-- Presencia multijugador sutil estilo Journey: retransmite el pulso luminoso/armónico [Q]
-- únicamente a otros viajeros cercanos en el mismo sector que no tengan activado el Modo Solitario.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))

local TravelerPresenceService = {}

local pulseCooldownByUserId: { [number]: number } = {}

function TravelerPresenceService.init(): ()
	local remotes = Remotes.get()

	remotes.TravelerPulse.OnServerEvent:Connect(function(sender: Player, worldIdArg: unknown)
		if type(worldIdArg) ~= "string" then
			return
		end

		local now = os.clock()
		local last = pulseCooldownByUserId[sender.UserId] or 0
		if now - last < 0.5 then
			return
		end
		pulseCooldownByUserId[sender.UserId] = now

		if sender:GetAttribute("SoloMode") == true then
			return
		end

		local senderChar = sender.Character
		local senderHrp = if senderChar then senderChar:FindFirstChild("HumanoidRootPart") else nil
		if senderHrp == nil or not senderHrp:IsA("BasePart") then
			return
		end

		local originPos = senderHrp.Position
		local senderWorld = sender:GetAttribute("CurrentWorldId")

		for _, other in ipairs(Players:GetPlayers()) do
			if other ~= sender and other:GetAttribute("SoloMode") ~= true then
				if other:GetAttribute("CurrentWorldId") == senderWorld then
					remotes.TravelerPulse:FireClient(other, sender.UserId, worldIdArg, originPos)
				end
			end
		end
	end)

	Players.PlayerRemoving:Connect(function(player: Player)
		pulseCooldownByUserId[player.UserId] = nil
	end)
end

return TravelerPresenceService
