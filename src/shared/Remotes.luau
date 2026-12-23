--!strict
-- Remotes.luau
-- Fábrica y acceso tipado a RemoteEvents y RemoteFunctions compartidos Cliente-Servidor.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local FOLDER_NAME = "EscalaRemotes"

export type RemoteBundle = {
	folder: Folder,
	RequestWorldTravel: RemoteFunction,
	RequestToggleVehicle: RemoteFunction,
	GetProgress: RemoteFunction,
	ReportObjectDiscovered: RemoteEvent,
	ProgressUpdated: RemoteEvent,
	SetSoloMode: RemoteEvent,
	TravelerPulse: RemoteEvent,
}

local cachedBundle: RemoteBundle? = nil

local function ensureRemoteFunction(parent: Instance, name: string): RemoteFunction
	if RunService:IsServer() then
		local existing = parent:FindFirstChild(name)
		if existing and existing:IsA("RemoteFunction") then
			return existing
		end
		local rf = Instance.new("RemoteFunction")
		rf.Name = name
		rf.Parent = parent
		return rf
	else
		return parent:WaitForChild(name) :: RemoteFunction
	end
end

local function ensureRemoteEvent(parent: Instance, name: string): RemoteEvent
	if RunService:IsServer() then
		local existing = parent:FindFirstChild(name)
		if existing and existing:IsA("RemoteEvent") then
			return existing
		end
		local re = Instance.new("RemoteEvent")
		re.Name = name
		re.Parent = parent
		return re
	else
		return parent:WaitForChild(name) :: RemoteEvent
	end
end

local Remotes = {}

function Remotes.get(): RemoteBundle
	if cachedBundle ~= nil then
		return cachedBundle
	end

	local folder: Folder
	if RunService:IsServer() then
		local existing = ReplicatedStorage:FindFirstChild(FOLDER_NAME)
		if existing and existing:IsA("Folder") then
			folder = existing
		else
			local created = Instance.new("Folder")
			created.Name = FOLDER_NAME
			created.Parent = ReplicatedStorage
			folder = created
		end
	else
		folder = ReplicatedStorage:WaitForChild(FOLDER_NAME) :: Folder
	end

	local bundle: RemoteBundle = {
		folder = folder,
		RequestWorldTravel = ensureRemoteFunction(folder, "RequestWorldTravel"),
		RequestToggleVehicle = ensureRemoteFunction(folder, "RequestToggleVehicle"),
		GetProgress = ensureRemoteFunction(folder, "GetProgress"),
		ReportObjectDiscovered = ensureRemoteEvent(folder, "ReportObjectDiscovered"),
		ProgressUpdated = ensureRemoteEvent(folder, "ProgressUpdated"),
		SetSoloMode = ensureRemoteEvent(folder, "SetSoloMode"),
		TravelerPulse = ensureRemoteEvent(folder, "TravelerPulse"),
	}

	cachedBundle = bundle
	return bundle
end

return Remotes
