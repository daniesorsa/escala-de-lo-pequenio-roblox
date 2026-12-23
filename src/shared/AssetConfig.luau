--!strict
-- AssetConfig.luau
-- Ganchos limpios (SoundIds, MeshIds, TextureIds y modelos en CustomAssets) para sustituir
-- geometría procedural o pistas de audio por assets de Blender / Creator Store sin tocar la lógica.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local RunService = game:GetService("RunService")

local AssetConfig = {}

-- Stems musicales sincronizados (76 BPM, Re menor / Fa mayor: Dm9 -> Bbmaj7 -> Fmaj7 -> Csus4/C).
-- Reemplazar "" con "rbxassetid://<ID>" cuando se suban los stems definitivos a Roblox.
AssetConfig.MusicStems = {
	Layer1 = "", -- Mundo 1: Pads cálidos de sintetizador retro
	Layer2 = "", -- Mundo 2: Drones espaciales profundos y destellos cristalinos
	Layer3 = "", -- Mundo 3: Viento ártico filtrado y pulsos metálicos
	Layer4 = "", -- Mundo 4: Sub-bajos oceánicos cálidos y resonancias líquidas
	Layer5 = "", -- Mundo 5: Arpegio orgánico tipo arpa y relojería lejana
	Layer6 = "", -- Mundo 6: Teclado FM cristalino (Rhodes / campanas acuosas Y2K)
	Layer7 = "", -- Mundo 7: Piano minimalista limpio y roce de grafito
	Layer8 = "", -- Mundo 8: Cuerdas cálidas y coro sintetizado etéreo
} :: { [string]: string }

-- Audio espacial 3D de megaestructuras y SFX diegéticos (con guardas seguras si están vacíos).
AssetConfig.AudioSfx = {
	CompassHarmonicPulse = "", -- Nota suave en Re menor al pulsar [Q]
	DiscoveryChord = "", -- Acorde contemplativo al inspeccionar el objeto pequeño
	AirshipHornDeep = "", -- Zumbido grave lejano de transatlánticos (Mundo 1)
	RadarPingRust = "", -- Pulso metálico direccional (Mundo 3)
	SonarEchoWarm = "", -- Eco submarino cálido (Mundo 4)
	BrassWindTurbine = "", -- Giro de turbinas eólicas de latón (Mundo 5)
	AeroGlassChime = "", -- Chime cristalino Frutiger Aero (Mundo 6)
	InkBrushStroke = "", -- Trazo suave sobre papel (Mundo 7)
} :: { [string]: string }

-- Texturas tileables opcionales para materiales estilizados (ej. achurado de grafito en Mundo 7).
AssetConfig.Textures = {
	SaltHexPattern = "",
	UnderwaterCaustics = "",
	InkCrossHatching = "",
	FamilyPhotoPortrait = "",
	HandwrittenRecipe = "",
} :: { [string]: string }

-- Nombres clave de modelos opcionales en ServerStorage.CustomAssets o ReplicatedStorage.CustomAssets.
-- Estructura esperada si se importan de Blender: CustomAssets/<Category>/<Key> (Model con PrimaryPart).
function AssetConfig.resolveCustomModel(category: string, key: string): Model?
	local containers: { Instance } = {}

	local repCustom = ReplicatedStorage:FindFirstChild("CustomAssets")
	if repCustom then
		table.insert(containers, repCustom)
	end

	if RunService:IsServer() then
		local srvCustom = ServerStorage:FindFirstChild("CustomAssets")
		if srvCustom then
			table.insert(containers, srvCustom)
		end
	end

	for _, root in ipairs(containers) do
		local catFolder = root:FindFirstChild(category)
		if catFolder then
			local found = catFolder:FindFirstChild(key)
			if found and found:IsA("Model") then
				return found:Clone()
			end
		end
	end

	return nil
end

return AssetConfig
