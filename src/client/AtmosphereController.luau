--!strict
-- AtmosphereController.luau
-- Gestiona Lighting (Future), Atmosphere, Sky, Terrain.Clouds, PostFX (Bloom, ColorCorrection,
-- SunRays, DepthOfField), el Client Parallax Horizon Rig anti-recorte de streaming y la deriva
-- determinista de los transatlánticos colosales del Mundo 1.

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared:WaitForChild("Types"))
local WorldRegistry = require(Shared:WaitForChild("WorldRegistry"))

local Worlds = ReplicatedStorage:WaitForChild("Worlds")
local WorldBuilderUtils = require(Worlds:WaitForChild("WorldBuilderUtils"))

local AtmosphereController = {}

local atmosphereInst: Atmosphere
local skyInst: Sky
local bloomInst: BloomEffect
local colorCorrectionInst: ColorCorrectionEffect
local sunRaysInst: SunRaysEffect
local dofInst: DepthOfFieldEffect
local cloudsInst: Clouds

local currentWorldId = WorldRegistry.FIRST_WORLD_ID
local horizonFolder: Folder? = nil
local horizonItems: { { part: BasePart, relativeOffset: Vector3 } } = {}

local inspectionDofActive = false
local photoDofActive = false
local inspectionFocusDist = 3.8
local photoFocusDist = 18.0
local photoInFocusRadius = 20.0

local function ensureLightingChildren(): ()
	local foundAtmo = Lighting:FindFirstChildOfClass("Atmosphere")
	if foundAtmo ~= nil then
		atmosphereInst = foundAtmo
	else
		atmosphereInst = Instance.new("Atmosphere")
		atmosphereInst.Name = "EscalaAtmosphere"
		atmosphereInst.Parent = Lighting
	end

	local foundSky = Lighting:FindFirstChildOfClass("Sky")
	if foundSky ~= nil then
		skyInst = foundSky
	else
		skyInst = Instance.new("Sky")
		skyInst.Name = "EscalaSky"
		skyInst.CelestialBodiesShown = true
		skyInst.Parent = Lighting
	end

	local foundBloom = Lighting:FindFirstChild("EscalaBloom")
	if foundBloom and foundBloom:IsA("BloomEffect") then
		bloomInst = foundBloom
	else
		bloomInst = Instance.new("BloomEffect")
		bloomInst.Name = "EscalaBloom"
		bloomInst.Parent = Lighting
	end

	local foundCC = Lighting:FindFirstChild("EscalaColorCorrection")
	if foundCC and foundCC:IsA("ColorCorrectionEffect") then
		colorCorrectionInst = foundCC
	else
		colorCorrectionInst = Instance.new("ColorCorrectionEffect")
		colorCorrectionInst.Name = "EscalaColorCorrection"
		colorCorrectionInst.Parent = Lighting
	end

	local foundSun = Lighting:FindFirstChild("EscalaSunRays")
	if foundSun and foundSun:IsA("SunRaysEffect") then
		sunRaysInst = foundSun
	else
		sunRaysInst = Instance.new("SunRaysEffect")
		sunRaysInst.Name = "EscalaSunRays"
		sunRaysInst.Parent = Lighting
	end

	local foundDof = Lighting:FindFirstChild("EscalaDepthOfField")
	if foundDof and foundDof:IsA("DepthOfFieldEffect") then
		dofInst = foundDof
	else
		dofInst = Instance.new("DepthOfFieldEffect")
		dofInst.Name = "EscalaDepthOfField"
		dofInst.Enabled = false
		dofInst.FarIntensity = 0
		dofInst.NearIntensity = 0
		dofInst.FocusDistance = 12
		dofInst.InFocusRadius = 15
		dofInst.Parent = Lighting
	end

	local terrain = Workspace.Terrain
	local foundClouds = terrain:FindFirstChildOfClass("Clouds")
	if foundClouds ~= nil then
		cloudsInst = foundClouds
	else
		cloudsInst = Instance.new("Clouds")
		cloudsInst.Name = "EscalaClouds"
		cloudsInst.Parent = terrain
	end
end

local function refreshDepthOfField(): ()
	if inspectionDofActive then
		dofInst.Enabled = true
		TweenService:Create(dofInst, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			FocusDistance = inspectionFocusDist,
			InFocusRadius = 2.6,
			FarIntensity = 0.85,
			NearIntensity = 0.15,
		}):Play()
	elseif photoDofActive then
		dofInst.Enabled = true
		dofInst.FocusDistance = photoFocusDist
		dofInst.InFocusRadius = photoInFocusRadius
		dofInst.FarIntensity = 0.65
		dofInst.NearIntensity = 0.2
	else
		local tw = TweenService:Create(dofInst, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			FarIntensity = 0,
			NearIntensity = 0,
		})
		tw:Play()
		task.delay(0.46, function()
			if not inspectionDofActive and not photoDofActive then
				dofInst.Enabled = false
			end
		end)
	end
end

-- Construye el Client Parallax Horizon Rig: siluetas lejanas en el cliente que acompañan el 96%
-- de la traslación de la cámara para que nunca desaparezcan por el radio de StreamingEnabled.
local function rebuildClientHorizonRig(worldConfig: Types.WorldConfig): ()
	if horizonFolder ~= nil then
		horizonFolder:Destroy()
		horizonFolder = nil
	end
	table.clear(horizonItems)

	local folder = Instance.new("Folder")
	folder.Name = "ClientHorizon"
	folder.Parent = Workspace
	horizonFolder = folder

	local function addHorizonPart(name: string, size: Vector3, offset: Vector3, yawDeg: number, color: Color3, material: Enum.Material, transparency: number): BasePart
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.Color = color
		p.Material = material
		p.Transparency = transparency
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.CFrame = CFrame.new(worldConfig.sectorOrigin + offset) * CFrame.Angles(0, math.rad(yawDeg), 0)
		p.Parent = folder
		table.insert(horizonItems, {
			part = p,
			relativeOffset = offset,
		})
		return p
	end

	if worldConfig.id == "World01" then
		-- Siluetas de transatlánticos lejanos y agujas portuarias en el horizonte de nubes
		addHorizonPart("DistantLinerSilhouette_West", Vector3.new(95, 85, 760), Vector3.new(-1650, 210, -1450), 35, Color3.fromHex("#3a2426"), Enum.Material.SmoothPlastic, 0.25)
		addHorizonPart("DistantLinerSilhouette_North", Vector3.new(110, 96, 890), Vector3.new(920, 310, -1950), -62, Color3.fromHex("#472a2a"), Enum.Material.SmoothPlastic, 0.32)
		addHorizonPart("FarHarborSpire_1", Vector3.new(64, 1500, 64), Vector3.new(-1350, -80, -1780), 12, Color3.fromHex("#422829"), Enum.Material.SmoothPlastic, 0.28)
		addHorizonPart("FarHarborSpire_2", Vector3.new(72, 1650, 72), Vector3.new(1520, -60, -1620), -18, Color3.fromHex("#422829"), Enum.Material.SmoothPlastic, 0.30)
	elseif worldConfig.id == "World02" then
		-- Planeta anillado colosal dominando el cielo crepuscular estrellado
		local planet = addHorizonPart("ColossalHorizonPlanet", Vector3.new(1280, 1280, 1280), Vector3.new(-720, 820, -2150), 0, Color3.fromHex("#9c6544"), Enum.Material.SmoothPlastic, 0.08)
		planet.Shape = Enum.PartType.Ball

		local ringOuter = addHorizonPart("PlanetaryRingOuter", Vector3.new(18, 2040, 2040), Vector3.new(-720, 820, -2150), 0, Color3.fromHex("#c49747"), Enum.Material.SmoothPlastic, 0.52)
		ringOuter.Shape = Enum.PartType.Cylinder
		ringOuter.CFrame = CFrame.new(worldConfig.sectorOrigin + Vector3.new(-720, 820, -2150)) * CFrame.Angles(math.rad(24), math.rad(-18), math.rad(68))

		local ringInner = addHorizonPart("PlanetaryRingInner", Vector3.new(22, 1620, 1620), Vector3.new(-720, 820, -2150), 0, Color3.fromHex("#ebe6dc"), Enum.Material.SmoothPlastic, 0.45)
		ringInner.Shape = Enum.PartType.Cylinder
		ringInner.CFrame = ringOuter.CFrame

	elseif worldConfig.id == "World03" then
		-- Continuación infinita de la hilera de antenas parabólicas en la niebla azul petróleo
		for k = 1, 6 do
			local side = if k % 2 == 0 then 1 else -1
			addHorizonPart(
				"FarArraySilhouette_" .. tostring(k),
				Vector3.new(340, 560, 120),
				Vector3.new(side * (380 + k * 50), 260, -2200 - k * 320),
				side * -18,
				Color3.fromHex("#59504d"),
				Enum.Material.SmoothPlastic,
				0.35 + k * 0.06
			)
		end

	elseif worldConfig.id == "World04" then
		-- Siluetas ciclopeas lejanas en la penumbra abisal
		addHorizonPart("FarAbyssMonolith_West", Vector3.new(420, 1200, 380), Vector3.new(-1450, 280, -1650), 22, Color3.fromHex("#062630"), Enum.Material.SmoothPlastic, 0.25)
		addHorizonPart("FarAbyssMonolith_East", Vector3.new(480, 1350, 420), Vector3.new(1520, 310, -1820), -28, Color3.fromHex("#062630"), Enum.Material.SmoothPlastic, 0.28)
	end
end

function AtmosphereController.applyWorldProfile(worldId: string, durationSec: number?): ()
	ensureLightingChildren()
	currentWorldId = worldId

	local cfg = WorldRegistry.getOrDefault(worldId)
	local p = cfg.atmosphere
	local dur = if durationSec ~= nil then durationSec else 0.9

	Lighting.GlobalShadows = p.globalShadows
	skyInst.StarCount = p.starCount
	cloudsInst.Enabled = p.cloudsEnabled

	if dur <= 0.02 then
		Lighting.ClockTime = p.clockTime
		Lighting.Brightness = p.brightness
		Lighting.Ambient = p.ambient
		Lighting.OutdoorAmbient = p.outdoorAmbient
		Lighting.ColorShift_Top = p.colorShiftTop

		atmosphereInst.Density = p.atmosphereDensity
		atmosphereInst.Offset = p.atmosphereOffset
		atmosphereInst.Color = p.atmosphereColor
		atmosphereInst.Decay = p.atmosphereDecay
		atmosphereInst.Glare = p.atmosphereGlare
		atmosphereInst.Haze = p.atmosphereHaze

		cloudsInst.Cover = p.cloudsCover
		cloudsInst.Density = p.cloudsDensity
		cloudsInst.Color = p.cloudsColor

		bloomInst.Intensity = p.bloomIntensity
		bloomInst.Size = p.bloomSize
		bloomInst.Threshold = p.bloomThreshold

		colorCorrectionInst.Saturation = p.saturation
		colorCorrectionInst.Contrast = p.contrast
		colorCorrectionInst.TintColor = p.tintColor

		sunRaysInst.Intensity = p.sunRaysIntensity
	else
		local info = TweenInfo.new(dur, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
		TweenService:Create(Lighting, info, {
			ClockTime = p.clockTime,
			Brightness = p.brightness,
			Ambient = p.ambient,
			OutdoorAmbient = p.outdoorAmbient,
			ColorShift_Top = p.colorShiftTop,
		}):Play()

		TweenService:Create(atmosphereInst, info, {
			Density = p.atmosphereDensity,
			Offset = p.atmosphereOffset,
			Color = p.atmosphereColor,
			Decay = p.atmosphereDecay,
			Glare = p.atmosphereGlare,
			Haze = p.atmosphereHaze,
		}):Play()

		TweenService:Create(cloudsInst, info, {
			Cover = p.cloudsCover,
			Density = p.cloudsDensity,
			Color = p.cloudsColor,
		}):Play()

		TweenService:Create(bloomInst, info, {
			Intensity = p.bloomIntensity,
			Size = p.bloomSize,
			Threshold = p.bloomThreshold,
		}):Play()

		TweenService:Create(colorCorrectionInst, info, {
			Saturation = p.saturation,
			Contrast = p.contrast,
			TintColor = p.tintColor,
		}):Play()

		TweenService:Create(sunRaysInst, info, {
			Intensity = p.sunRaysIntensity,
		}):Play()
	end

	rebuildClientHorizonRig(cfg)
end

function AtmosphereController.setInspectionDof(enabled: boolean, distanceStuds: number?): ()
	ensureLightingChildren()
	inspectionDofActive = enabled
	if distanceStuds ~= nil then
		inspectionFocusDist = math.clamp(distanceStuds, 1.5, 20)
	end
	refreshDepthOfField()
end

function AtmosphereController.setPhotoModeDof(enabled: boolean, focusDistance: number, inFocusRadius: number): ()
	ensureLightingChildren()
	photoDofActive = enabled
	photoFocusDist = math.clamp(focusDistance, 2, 120)
	photoInFocusRadius = math.clamp(inFocusRadius, 3, 80)
	refreshDepthOfField()
end

function AtmosphereController.getClientHorizonFolder(): Folder?
	return horizonFolder
end

function AtmosphereController.init(): ()
	ensureLightingChildren()
	Lighting.EnvironmentDiffuseScale = 0.50
	Lighting.EnvironmentSpecularScale = 0.42
	AtmosphereController.applyWorldProfile(WorldRegistry.FIRST_WORLD_ID, 0)

	RunService.RenderStepped:Connect(function()
		local cam = Workspace.CurrentCamera
		if cam == nil then
			return
		end

		local cfg = WorldRegistry.getOrDefault(currentWorldId)
		local camOffsetFromSector = cam.CFrame.Position - cfg.sectorOrigin
		-- Factor de paralaje 0.94: las siluetas del horizonte parecen estar a decenas de kilómetros
		local parallaxAnchor = cfg.sectorOrigin + (camOffsetFromSector * 0.94)

		for _, item in ipairs(horizonItems) do
			if item.part.Parent ~= nil then
				local rotOnly = item.part.CFrame.Rotation
				item.part.CFrame = CFrame.new(parallaxAnchor + item.relativeOffset) * rotOnly
			end
		end

		-- Animación determinista y sedosa a 60/120 FPS de los 3 transatlánticos aéreos colosales
		local serverNow = Workspace:GetServerTimeNow()
		for _, inst in ipairs(CollectionService:GetTagged(WorldBuilderUtils.DRIFTING_AIRSHIP_TAG)) do
			if inst:IsA("Model") and inst.PrimaryPart ~= nil then
				local baseCF = inst:GetAttribute("BaseCFrame")
				local speed = inst:GetAttribute("DriftSpeed")
				local span = inst:GetAttribute("DriftSpan")
				local phase = inst:GetAttribute("PhaseOffset")
				if typeof(baseCF) == "CFrame" and type(speed) == "number" and type(span) == "number" then
					local p0 = if type(phase) == "number" then phase else 0
					local t = serverNow * speed + p0
					local forwardSlide = math.sin(t) * span
					local gentleHeave = math.cos(t * 1.7) * 9
					local subtleRoll = math.sin(t * 1.3) * math.rad(1.1)
					inst:PivotTo(baseCF * CFrame.new(0, gentleHeave, forwardSlide) * CFrame.Angles(0, 0, subtleRoll))
				end
			end
		end

		-- Giro casi imperceptible de las 18 antenas parabólicas gigantes (Mundo 3)
		for _, inst in ipairs(CollectionService:GetTagged(WorldBuilderUtils.ROTATING_DISH_TAG)) do
			if inst:IsA("Model") and inst.PrimaryPart ~= nil then
				local baseCF = inst:GetAttribute("BaseCFrame")
				local rotSpeed = inst:GetAttribute("RotationSpeed")
				local phase = inst:GetAttribute("PhaseOffset")
				if typeof(baseCF) == "CFrame" and type(rotSpeed) == "number" then
					local p0 = if type(phase) == "number" then phase else 0
					local sweepAngle = math.sin(serverNow * rotSpeed + p0) * math.rad(22)
					inst:PivotTo(baseCF * CFrame.Angles(0, sweepAngle, 0))
				end
			end
		end

		-- Parpadeo muy lento de balizas de proa (Mundo 2), receptores (Mundo 3) y ojos abisales (Mundo 4)
		for _, inst in ipairs(CollectionService:GetTagged(WorldBuilderUtils.SLOW_BEACON_TAG)) do
			if inst:IsA("BasePart") then
				local phase = inst:GetAttribute("PhaseOffset")
				local p0 = if type(phase) == "number" then phase else 0
				local wave = 0.5 + 0.5 * math.sin(serverNow * 0.95 + p0)
				inst.Transparency = 0.12 + (1 - wave) * 0.62
			end
		end

		-- Rotación de la hélice trasera del Batiscafo si está activo en el Mundo 4
		local activeVehicles = Workspace:FindFirstChild("EscalaActiveVehicles")
		if activeVehicles ~= nil then
			for _, vModel in ipairs(activeVehicles:GetChildren()) do
				local rotor = vModel:FindFirstChild("PropellerRotor")
				local chassis = vModel:FindFirstChild("Chassis")
				if rotor and rotor:IsA("BasePart") and chassis and chassis:IsA("BasePart") then
					local speed = chassis.AssemblyLinearVelocity.Magnitude
					if speed > 1.5 then
						rotor.CFrame = rotor.CFrame * CFrame.Angles(0, 0, math.min(0.45, speed * 0.015))
					end
				end
			end
		end
	end)
end

return AtmosphereController
