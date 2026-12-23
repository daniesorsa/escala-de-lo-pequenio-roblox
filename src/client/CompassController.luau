--!strict
-- CompassController.luau
-- Orquesta las brújulas contextuales [Q], el pulso armónico luminoso 3D estilo Journey
-- y las líneas de perspectiva en tinta 3D (Mundo 7).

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

local function spawnHarmonicRing3D(originPos: Vector3, ringColor: Color3, maxDiameter: number): ()
	local ring = Instance.new("Part")
	ring.Name = "TravelerHarmonicPulse"
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.14, 2.2, 2.2)
	ring.CFrame = CFrame.new(originPos) * CFrame.Angles(0, 0, math.rad(90))
	ring.Color = ringColor
	ring.Material = Enum.Material.Neon
	ring.Transparency = 0.22
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CanTouch = false
	ring.CastShadow = false
	ring.Parent = Workspace

	local tw = TweenService:Create(ring, TweenInfo.new(1.25, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.08, maxDiameter, maxDiameter),
		Transparency = 1,
	})
	tw:Play()
	tw.Completed:Connect(function()
		ring:Destroy()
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

	pulseAlpha = 1.0
	AudioController.playSfx("CompassHarmonicPulse")

	-- Anillo luminoso 3D estilo Journey + notificación al servidor para viajeros cercanos
	spawnHarmonicRing3D(originPos, cfg.accentColor, if cfg.compassKind == "BathymetricSonar" then 160 else 28)
	Remotes.get().TravelerPulse:FireServer(currentWorldId)

	if cfg.compassKind == "None" then
		return
	end

	if cfg.compassKind == "InkPerspective" then
		local targetPos = findSmallObjectPosition(currentWorldId)
		spawnInkPerspectiveLines3D(originPos + Vector3.new(0, 2.6, 0), targetPos)
		return
	end

	activeUntilClock = os.clock() + 10.0
	CompassWidgets.setVisible(true)
end

function CompassController.init(parentGui: ScreenGui): ()
	CompassWidgets.mount(parentGui)
	CompassController.setWorld(WorldRegistry.FIRST_WORLD_ID)

	-- Recibir saludos silenciosos [Q] de otros viajeros en el mismo mundo
	Remotes.get().TravelerPulse.OnClientEvent:Connect(function(_senderId: unknown, worldIdArg: unknown, posArg: unknown)
		if type(worldIdArg) == "string" and worldIdArg == currentWorldId and typeof(posArg) == "Vector3" then
			local cfg = WorldRegistry.getOrDefault(currentWorldId)
			spawnHarmonicRing3D(posArg - Vector3.new(0, 2.4, 0), cfg.accentColor, 32)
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
		CompassWidgets.render(state)
	end)
end

return CompassController
