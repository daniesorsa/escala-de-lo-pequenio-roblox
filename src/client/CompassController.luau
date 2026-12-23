--!strict
-- CompassController.luau
-- Orquesta las brújulas contextuales [Q]:
-- - Anillo armónico luminoso 3D estilo Journey compartido entre viajeros cercanos.
-- - Mundo 3 (RustRadar): Pulso acústico/visual direccional cuya cadencia acelera de 1.50s a 0.24s.
-- - Mundo 4 (BathymetricSonar): Domo/onda expansiva cian 3D (#4ef7f0) que delinea las siluetas
--   de los gigantes abisales al alcanzarlos y devuelve un ping luminoso cálido (#ffd070) desde el vaso.
-- - Mundo 7 (InkPerspective): 5 trazos curvos de tinta negra 3D sin HUD tecnológico.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CompassMath = require(Shared:WaitForChild("CompassMath"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local WorldRegistry = require(Shared:WaitForChild("WorldRegistry"))

local Worlds = ReplicatedStorage:WaitForChild("Worlds")
local WorldBuilderUtils = require(Worlds:WaitForChild("WorldBuilderUtils"))

local ClientFolder = script.Parent
local AudioController = require(ClientFolder:WaitForChild("AudioController"))
local CharacterController = require(ClientFolder:WaitForChild("CharacterController"))
local CompassWidgets = require(ClientFolder:WaitForChild("ui"):WaitForChild("CompassWidgets"))

local CompassController = {}

local currentWorldId = WorldRegistry.FIRST_WORLD_ID
local activeUntilClock = 0
local pulseAlpha = 0
local enabledForGameplay = false
local nextRadarPingClock = 0

local function findSmallObjectPosition(worldId: string): Vector3
	for _, inst in ipairs(CollectionService:GetTagged(WorldBuilderUtils.SMALL_OBJECT_TAG)) do
		if inst:IsA("Model") and inst:GetAttribute("WorldId") == worldId then
			local focus = inst.PrimaryPart or inst:FindFirstChildWhichIsA("BasePart")
			if focus ~= nil then
				return focus.Position
			end
		end
	end
	return WorldRegistry.getSmallObjectPosition(worldId)
end

local function spawnHarmonicRing3D(originPos: Vector3, ringColor: Color3, maxDiameter: number, durationSec: number?): ()
	local dur = durationSec or 1.25
	local ring = Instance.new("Part")
	ring.Name = "TravelerHarmonicPulse"
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.14, 2.2, 2.2)
	ring.CFrame = CFrame.new(originPos) * CFrame.Angles(0, 0, math.rad(90))
	ring.Color = ringColor
	ring.Material = Enum.Material.Glass
	ring.Transparency = 0.52
	ring.Reflectance = 0.12
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CanTouch = false
	ring.CastShadow = false
	ring.Parent = Workspace

	local tw = TweenService:Create(ring, TweenInfo.new(dur, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.12, maxDiameter, maxDiameter),
		Transparency = 1,
	})
	tw:Play()
	tw.Completed:Connect(function()
		ring:Destroy()
	end)
end

-- Mundo 4: Lanza la onda expansiva 3D del Sonar Batimétrico (#4ef7f0), ilumina brevemente las
-- siluetas de los gigantes al cruzarlos y despierta el ping cálido (#ffd070) en el vaso de agua.
local function launchBathymetricSonarWave3D(originPos: Vector3, targetPos: Vector3): ()
	local maxRadius = 1150
	local waveDuration = 2.6

	local dome = Instance.new("Part")
	dome.Name = "AbyssBathymetricSonarDome"
	dome.Shape = Enum.PartType.Ball
	dome.Size = Vector3.new(4, 4, 4)
	dome.CFrame = CFrame.new(originPos)
	dome.Color = Color3.fromHex("#46c7c2")
	dome.Material = Enum.Material.ForceField
	dome.Transparency = 0.58
	dome.Anchored = true
	dome.CanCollide = false
	dome.CanQuery = false
	dome.CanTouch = false
	dome.CastShadow = false
	dome.Parent = Workspace

	-- Registrar gigantes abisales para iluminar su contorno en el instante exacto en que la onda los alcanza
	local triggeredSilhouettes: { [Instance]: boolean } = {}
	local echoTriggered = false
	local startTime = os.clock()

	local waveConn: RBXScriptConnection? = nil
	waveConn = RunService.RenderStepped:Connect(function()
		local elapsed = os.clock() - startTime
		if elapsed >= waveDuration then
			if waveConn ~= nil then
				waveConn:Disconnect()
			end
			if dome.Parent ~= nil then
				dome:Destroy()
			end
			return
		end

		local radius = CompassMath.computeSonarRadius(elapsed, maxRadius, waveDuration)
		dome.Size = Vector3.new(radius * 2, radius * 2, radius * 2)
		dome.Transparency = 0.56 + (elapsed / waveDuration) * 0.44

		for _, giant in ipairs(CollectionService:GetTagged(WorldBuilderUtils.SONAR_SILHOUETTE_TAG)) do
			if not triggeredSilhouettes[giant] and giant:IsA("Model") and giant.PrimaryPart ~= nil then
				local d = (giant.PrimaryPart.Position - originPos).Magnitude
				if radius >= (d - 160) then
					triggeredSilhouettes[giant] = true
					local hl = Instance.new("Highlight")
					hl.Name = "SonarGiantOutline"
					hl.Adornee = giant
					hl.FillColor = Color3.fromHex("#38b5b0")
					hl.FillTransparency = 0.96
					hl.OutlineColor = Color3.fromHex("#5dd9d4")
					hl.OutlineTransparency = 0.36
					hl.Parent = giant

					local fade = TweenService:Create(hl, TweenInfo.new(1.75, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
						FillTransparency = 1,
						OutlineTransparency = 1,
					})
					fade:Play()
					fade.Completed:Connect(function()
						hl:Destroy()
					end)
				end
			end
		end

		local targetDist = (targetPos - originPos).Magnitude
		if not echoTriggered and radius >= targetDist then
			echoTriggered = true
			AudioController.playSfx("SonarEchoWarm")

			-- Ping luminoso cálido (#ffd070) respondiendo desde el Vaso de Agua Clara en la penumbra
			local pingOrb = Instance.new("Part")
			pingOrb.Name = "SonarWarmObjectEcho"
			pingOrb.Shape = Enum.PartType.Ball
			pingOrb.Size = Vector3.new(2.2, 2.2, 2.2)
			pingOrb.CFrame = CFrame.new(targetPos + Vector3.new(0, 1.2, 0))
			pingOrb.Color = Color3.fromHex("#e0b663")
			pingOrb.Material = Enum.Material.Glass
			pingOrb.Transparency = 0.38
			pingOrb.Anchored = true
			pingOrb.CanCollide = false
			pingOrb.CanQuery = false
			pingOrb.CastShadow = false
			pingOrb.Parent = Workspace

			local tw = TweenService:Create(pingOrb, TweenInfo.new(2.2, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
				Size = Vector3.new(28, 28, 28),
				Transparency = 1,
			})
			tw:Play()
			tw.Completed:Connect(function()
				pingOrb:Destroy()
			end)
		end
	end)
end

-- Mundo 3: Pequeño destello direccional hacia la radio sincronizado con la cadencia acelerada del radar
local function spawnDirectionalRustBlip3D(originPos: Vector3, targetPos: Vector3): ()
	local delta = Vector3.new(targetPos.X - originPos.X, 0, targetPos.Z - originPos.Z)
	if delta.Magnitude < 0.5 then
		return
	end
	local blipPos = originPos + delta.Unit * 5.2 + Vector3.new(0, 0.35, 0)
	local blip = Instance.new("Part")
	blip.Name = "RustRadarDirectionalPing"
	blip.Shape = Enum.PartType.Ball
	blip.Size = Vector3.new(0.65, 0.65, 0.65)
	blip.CFrame = CFrame.new(blipPos)
	blip.Color = Color3.fromHex("#d45d31")
	blip.Material = Enum.Material.Glass
	blip.Transparency = 0.36
	blip.Anchored = true
	blip.CanCollide = false
	blip.CanQuery = false
	blip.CastShadow = false
	blip.Parent = Workspace

	local tw = TweenService:Create(blip, TweenInfo.new(0.38, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(2.6, 2.6, 2.6),
		Transparency = 1,
	})
	tw:Play()
	tw.Completed:Connect(function()
		blip:Destroy()
	end)
end

-- En el Mundo 7 (Margen de Tinta), [Q] traza 5 líneas curvas de perspectiva en tinta 3D sin ningún HUD.
local function spawnInkPerspectiveLines3D(fromPos: Vector3, toPos: Vector3): ()
	local holder = Instance.new("Folder")
	holder.Name = "InkPerspectiveStrokes"
	holder.Parent = Workspace

	local dir = (toPos - fromPos)
	local reachDist = math.min(dir.Magnitude, 85)
	local targetPreview = if dir.Magnitude > 0.1 then fromPos + dir.Unit * reachDist else toPos

	local startPart = Instance.new("Part")
	startPart.Size = Vector3.new(0.2, 0.2, 0.2)
	startPart.Transparency = 1
	startPart.Anchored = true
	startPart.CanCollide = false
	startPart.CanQuery = false
	startPart.CFrame = CFrame.new(fromPos)
	startPart.Parent = holder

	local endPart = startPart:Clone()
	endPart.CFrame = CFrame.new(targetPreview)
	endPart.Parent = holder

	for i = 1, 5 do
		local spreadX = (i - 3) * 2.4
		local spreadY = math.sin(i * 1.3) * 1.6

		local a0 = Instance.new("Attachment")
		a0.Position = Vector3.new(spreadX, spreadY, 0)
		a0.Parent = startPart

		local a1 = Instance.new("Attachment")
		a1.Position = Vector3.new(spreadX * 0.12, spreadY * 0.12, 0)
		a1.Parent = endPart

		local beam = Instance.new("Beam")
		beam.Attachment0 = a0
		beam.Attachment1 = a1
		beam.Color = ColorSequence.new(Color3.fromHex("#141210"))
		beam.Width0 = 0.22
		beam.Width1 = 0.06
		beam.CurveSize0 = spreadX * 1.8
		beam.CurveSize1 = -spreadY * 1.5
		beam.FaceCamera = true
		beam.LightInfluence = 0
		beam.Segments = 24
		beam.Transparency = NumberSequence.new(0.15)
		beam.Parent = holder
	end

	task.delay(2.2, function()
		if holder.Parent ~= nil then
			holder:Destroy()
		end
	end)
end

function CompassController.setWorld(worldId: string): ()
	currentWorldId = worldId
	local cfg = WorldRegistry.getOrDefault(worldId)
	CompassWidgets.setCompassKind(cfg.compassKind)
	activeUntilClock = 0
	pulseAlpha = 0
	nextRadarPingClock = 0
	CompassWidgets.setVisible(false)
end

function CompassController.setEnabled(enabled: boolean): ()
	enabledForGameplay = enabled
	if not enabled then
		CompassController.hideImmediate()
	end
end

function CompassController.hideImmediate(): ()
	activeUntilClock = 0
	pulseAlpha = 0
	CompassWidgets.setVisible(false)
end

function CompassController.triggerPulse(): ()
	if not enabledForGameplay then
		return
	end

	local cfg = WorldRegistry.getOrDefault(currentWorldId)
	local hrp = CharacterController.getRootPart()
	local originPos = if hrp ~= nil then (hrp.Position - Vector3.new(0, 2.5, 0)) else cfg.sectorOrigin
	local targetPos = findSmallObjectPosition(currentWorldId)

	pulseAlpha = 1.0
	AudioController.playSfx("CompassHarmonicPulse")

	if cfg.compassKind == "BathymetricSonar" then
		launchBathymetricSonarWave3D(originPos + Vector3.new(0, 2.5, 0), targetPos)
	else
		spawnHarmonicRing3D(originPos, cfg.accentColor, 28, 1.25)
	end

	Remotes.get().TravelerPulse:FireServer(currentWorldId)

	if cfg.compassKind == "None" then
		return
	end

	if cfg.compassKind == "InkPerspective" then
		spawnInkPerspectiveLines3D(originPos + Vector3.new(0, 2.6, 0), targetPos)
		return
	end

	activeUntilClock = os.clock() + 11.0
	nextRadarPingClock = os.clock()
	CompassWidgets.setVisible(true)
end

function CompassController.init(parentGui: ScreenGui): ()
	CompassWidgets.mount(parentGui)
	CompassController.setWorld(WorldRegistry.FIRST_WORLD_ID)

	Remotes.get().TravelerPulse.OnClientEvent:Connect(function(_senderId: unknown, worldIdArg: unknown, posArg: unknown)
		if type(worldIdArg) == "string" and worldIdArg == currentWorldId and typeof(posArg) == "Vector3" then
			local cfg = WorldRegistry.getOrDefault(currentWorldId)
			spawnHarmonicRing3D(posArg - Vector3.new(0, 2.4, 0), cfg.accentColor, 32, 1.3)
		end
	end)

	RunService.RenderStepped:Connect(function(dt: number)
		if not enabledForGameplay then
			return
		end

		local now = os.clock()
		local isActive = now < activeUntilClock
		if not isActive then
			CompassWidgets.setVisible(false)
			return
		end

		pulseAlpha = math.max(0, pulseAlpha - dt * 1.4)

		local cam = Workspace.CurrentCamera
		local hrp = CharacterController.getRootPart()
		if cam == nil then
			return
		end

		local observerPos = if hrp ~= nil then hrp.Position else cam.CFrame.Position
		local targetPos = findSmallObjectPosition(currentWorldId)
		local state = CompassMath.computeState(observerPos, cam.CFrame, targetPos, true, pulseAlpha)

		-- Cadencia acústica acelerada (1.50s -> 0.24s) en Mundo 3 (La Matriz Blanca)
		local cfg = WorldRegistry.getOrDefault(currentWorldId)
		if cfg.compassKind == "RustRadar" and now >= nextRadarPingClock then
			nextRadarPingClock = now + state.radarCadenceSec
			CompassWidgets.notifyRadarCadenceTick()
			AudioController.playSfx("RadarPingRust", 0.92 + (1 - math.clamp(state.distanceStuds / 800, 0, 1)) * 0.35)
			spawnDirectionalRustBlip3D(observerPos, targetPos)
		end

		CompassWidgets.render(state)
	end)
end

return CompassController
