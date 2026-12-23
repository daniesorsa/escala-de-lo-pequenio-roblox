--!strict
-- AudioController.luau
-- Sistema de audio atmosférico y sincronización de los 8 stems musicales por TimePosition
-- (76 BPM, Re menor / Fa mayor). Incluye SoundGroups limpios y guardas seguras cuando
-- los SoundIds de AssetConfig aún no han sido asignados (cero errores en consola).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AssetConfig = require(Shared:WaitForChild("AssetConfig"))
local WorldRegistry = require(Shared:WaitForChild("WorldRegistry"))

local AudioController = {}

local masterGroup: SoundGroup
local stemsGroup: SoundGroup
local ambienceGroup: SoundGroup
local spatialMegaGroup: SoundGroup
local sfxGroup: SoundGroup

local stemSounds: { [number]: Sound } = {}
local isMuted = false
local activeWorldId = WorldRegistry.FIRST_WORLD_ID

local STEM_TARGET_VOLUME = 0.72
local EPILOGUE_LAYER_VOLUME = 0.44
local DRIFT_TOLERANCE_SEC = 0.04

local function isValidAssetId(soundId: string): boolean
	return string.len(soundId) > 0 and string.find(soundId, "rbxassetid://", 1, true) ~= nil
end

local function ensureSoundGroups(): ()
	local existingMaster = SoundService:FindFirstChild("EscalaMasterGroup")
	if existingMaster and existingMaster:IsA("SoundGroup") then
		masterGroup = existingMaster
	else
		masterGroup = Instance.new("SoundGroup")
		masterGroup.Name = "EscalaMasterGroup"
		masterGroup.Volume = 1
		masterGroup.Parent = SoundService
	end

	local function makeSubGroup(name: string, vol: number): SoundGroup
		local found = masterGroup:FindFirstChild(name)
		if found and found:IsA("SoundGroup") then
			return found
		end
		local sg = Instance.new("SoundGroup")
		sg.Name = name
		sg.Volume = vol
		sg.Parent = masterGroup
		return sg
	end

	stemsGroup = makeSubGroup("MusicStems", 1)
	ambienceGroup = makeSubGroup("Ambience", 0.85)
	spatialMegaGroup = makeSubGroup("SpatialMega", 0.9)
	sfxGroup = makeSubGroup("SFX", 0.9)

	for i = 1, 8 do
		local key = "Layer" .. tostring(i)
		local soundId = AssetConfig.MusicStems[key] or ""
		local existing = stemsGroup:FindFirstChild(key)
		local snd: Sound
		if existing and existing:IsA("Sound") then
			snd = existing
		else
			snd = Instance.new("Sound")
			snd.Name = key
			snd.Looped = true
			snd.Volume = 0
			snd.SoundGroup = stemsGroup
			snd.Parent = stemsGroup
		end

		if isValidAssetId(soundId) then
			snd.SoundId = soundId
			if not snd.IsPlaying then
				pcall(function()
					snd:Play()
				end)
			end
		end
		stemSounds[i] = snd
	end
end

function AudioController.setWorld(worldId: string): ()
	ensureSoundGroups()
	activeWorldId = worldId
	local cfg = WorldRegistry.getOrDefault(worldId)
	local targetStem = cfg.musicStemIndex
	local tweenInfo = TweenInfo.new(1.4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)

	for i = 1, 8 do
		local snd = stemSounds[i]
		if snd ~= nil then
			local goalVolume = 0
			if targetStem == 0 then
				-- Epílogo: las 8 capas suenan juntas en armonía
				goalVolume = EPILOGUE_LAYER_VOLUME
			elseif i == targetStem then
				goalVolume = STEM_TARGET_VOLUME
			end
			TweenService:Create(snd, tweenInfo, { Volume = goalVolume }):Play()
		end
	end
end

function AudioController.playSfx(sfxKey: string, pitchMultiplier: number?): ()
	ensureSoundGroups()
	local soundId = AssetConfig.AudioSfx[sfxKey] or ""
	if not isValidAssetId(soundId) then
		return
	end

	local s = Instance.new("Sound")
	s.Name = "OneShot_" .. sfxKey
	s.SoundId = soundId
	s.Volume = 0.65
	s.PlaybackSpeed = pitchMultiplier or 1.0
	s.SoundGroup = sfxGroup
	s.Parent = sfxGroup
	pcall(function()
		s:Play()
	end)
	s.Ended:Connect(function()
		s:Destroy()
	end)
end

function AudioController.toggleMute(): boolean
	ensureSoundGroups()
	isMuted = not isMuted
	local goal = if isMuted then 0 else 1
	TweenService:Create(masterGroup, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Volume = goal,
	}):Play()
	return isMuted
end

function AudioController.isMuted(): boolean
	return isMuted
end

function AudioController.getActiveWorldId(): string
	return activeWorldId
end

function AudioController.init(): ()
	ensureSoundGroups()
	AudioController.setWorld(WorldRegistry.FIRST_WORLD_ID)

	-- Reloj maestro: cada 4s corrige cualquier deriva > 0.04s entre los 8 stems en reproducción
	task.spawn(function()
		while true do
			task.wait(4.0)
			local masterSound: Sound? = nil
			for i = 1, 8 do
				local s = stemSounds[i]
				if s ~= nil and s.IsLoaded and s.IsPlaying and s.TimeLength > 0 then
					masterSound = s
					break
				end
			end

			if masterSound ~= nil then
				local refPos = masterSound.TimePosition
				for i = 1, 8 do
					local s = stemSounds[i]
					if s ~= nil and s ~= masterSound and s.IsLoaded and s.IsPlaying and s.TimeLength > 0 then
						if math.abs(s.TimePosition - refPos) > DRIFT_TOLERANCE_SEC then
							s.TimePosition = refPos
						end
					end
				end
			end
		end
	end)
end

return AudioController
