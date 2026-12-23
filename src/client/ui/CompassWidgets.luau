--!strict
-- CompassWidgets.luau
-- Instrumentos diegéticos de orientación en el HUD inferior:
-- - Mundo 1 (ArtificialHorizon): Dial analógico de cabina con barra pitch/roll y aguja coral.
-- - Mundo 2 (StellarOscilloscope): Visor horizontal con onda dorada ruidosa -> sinusoide pura al alinearse.
-- - Mundo 3 (RustRadar): Arco brutalista naranja óxido con barrido azimutal y destello de cadencia.
-- - Mundo 4 (BathymetricSonar): Pantalla polar abisal cian con anillo expansivo y eco dorado (#ffd070).
-- - Mundo 7 / 9 (InkPerspective / None): Cero HUD tecnológico.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared:WaitForChild("Types"))

local CompassWidgets = {}

local rootFrame: Frame? = nil

-- 1) Horizonte Artificial (Mundo 1 + fallback circular para M5/M6/M8 hasta Fase 3)
local dialFrame: Frame? = nil
local horizonBar: Frame? = nil
local needleContainer: Frame? = nil
local needleShaft: Frame? = nil
local alignHaloStroke: UIStroke? = nil

-- 2) Osciloscopio de Radiación Estelar (Mundo 2)
local oscFrame: Frame? = nil
local oscStroke: UIStroke? = nil
local oscSamples: { Frame } = {}
local OSC_SAMPLE_COUNT = 32

-- 3) Arco de Radar Naranja Óxido (Mundo 3)
local radarFrame: Frame? = nil
local radarStroke: UIStroke? = nil
local radarBlip: Frame? = nil
local radarSweepArm: Frame? = nil
local radarPulseBar: Frame? = nil

-- 4) Sonar Batimétrico Polar (Mundo 4)
local sonarFrame: Frame? = nil
local sonarPingRing: Frame? = nil
local sonarEchoDot: Frame? = nil

local distanceLabel: TextLabel? = nil
local instrumentTitleLabel: TextLabel? = nil

local currentKind: Types.CompassKind = "ArtificialHorizon"
local visibleState = false
local radarFlashAlpha = 0

local SERIF_FONT = Font.new("rbxasset://fonts/families/Merriweather.json", Enum.FontWeight.Regular, Enum.FontStyle.Italic)
local SANS_FONT = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Medium, Enum.FontStyle.Normal)

local function syncSubPanelsVisibility(): ()
	local showDial = currentKind == "ArtificialHorizon"
		or currentKind == "BrassWeathervane"
		or currentKind == "AeroGlassWidget"
		or currentKind == "BioQuantumDial"

	if dialFrame ~= nil then
		dialFrame.Visible = showDial
	end
	if oscFrame ~= nil then
		oscFrame.Visible = (currentKind == "StellarOscilloscope")
	end
	if radarFrame ~= nil then
		radarFrame.Visible = (currentKind == "RustRadar")
	end
	if sonarFrame ~= nil then
		sonarFrame.Visible = (currentKind == "BathymetricSonar")
	end
end

function CompassWidgets.mount(parentGui: ScreenGui): ()
	local container = Instance.new("Frame")
	container.Name = "DiegeticCompassRoot"
	container.AnchorPoint = Vector2.new(0.5, 1)
	container.Position = UDim2.new(0.5, 0, 1, -24)
	container.Size = UDim2.fromOffset(270, 184)
	container.BackgroundTransparency = 1
	container.Visible = false
	container.Parent = parentGui
	rootFrame = container

	-- =========================================================================
	-- A. HORIZONTE ARTIFICIAL ANALÓGICO (Mundo 1)
	-- =========================================================================
	local dial = Instance.new("Frame")
	dial.Name = "ArtificialHorizonDial"
	dial.AnchorPoint = Vector2.new(0.5, 0.5)
	dial.Position = UDim2.fromScale(0.5, 0.39)
	dial.Size = UDim2.fromOffset(124, 124)
	dial.BackgroundColor3 = Color3.fromHex("#171c26")
	dial.BackgroundTransparency = 0.14
	dial.ClipsDescendants = true
	dial.Parent = container
	dialFrame = dial

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = dial

	local bezelStroke = Instance.new("UIStroke")
	bezelStroke.Color = Color3.fromHex("#c97b53")
	bezelStroke.Thickness = 2.2
	bezelStroke.Transparency = 0.15
	bezelStroke.Parent = dial
	alignHaloStroke = bezelStroke

	for i = 0, 11 do
		local tickHolder = Instance.new("Frame")
		tickHolder.AnchorPoint = Vector2.new(0.5, 0.5)
		tickHolder.Position = UDim2.fromScale(0.5, 0.5)
		tickHolder.Size = UDim2.fromScale(1, 1)
		tickHolder.BackgroundTransparency = 1
		tickHolder.Rotation = i * 30
		tickHolder.Parent = dial

		local mark = Instance.new("Frame")
		mark.AnchorPoint = Vector2.new(0.5, 0)
		mark.Position = UDim2.new(0.5, 0, 0, 5)
		mark.Size = if i % 3 == 0 then UDim2.fromOffset(2, 9) else UDim2.fromOffset(1, 5)
		mark.BackgroundColor3 = Color3.fromHex("#e8cfb8")
		mark.BackgroundTransparency = if i % 3 == 0 then 0.25 else 0.55
		mark.BorderSizePixel = 0
		mark.Parent = tickHolder
	end

	local hBar = Instance.new("Frame")
	hBar.Name = "HorizonPitchRollBar"
	hBar.AnchorPoint = Vector2.new(0.5, 0.5)
	hBar.Position = UDim2.fromScale(0.5, 0.5)
	hBar.Size = UDim2.fromOffset(88, 1.5)
	hBar.BackgroundColor3 = Color3.fromHex("#d99a6c")
	hBar.BackgroundTransparency = 0.38
	hBar.BorderSizePixel = 0
	hBar.Parent = dial
	horizonBar = hBar

	local centerDot = Instance.new("Frame")
	centerDot.AnchorPoint = Vector2.new(0.5, 0.5)
	centerDot.Position = UDim2.fromScale(0.5, 0.5)
	centerDot.Size = UDim2.fromOffset(8, 8)
	centerDot.BackgroundColor3 = Color3.fromHex("#f2dfc7")
	centerDot.BorderSizePixel = 0
	centerDot.ZIndex = 4
	centerDot.Parent = dial
	local dotCorner = Instance.new("UICorner")
	dotCorner.CornerRadius = UDim.new(1, 0)
	dotCorner.Parent = centerDot

	local nContainer = Instance.new("Frame")
	nContainer.AnchorPoint = Vector2.new(0.5, 0.5)
	nContainer.Position = UDim2.fromScale(0.5, 0.5)
	nContainer.Size = UDim2.fromScale(1, 1)
	nContainer.BackgroundTransparency = 1
	nContainer.ZIndex = 3
	nContainer.Parent = dial
	needleContainer = nContainer

	local shaft = Instance.new("Frame")
	shaft.AnchorPoint = Vector2.new(0.5, 1)
	shaft.Position = UDim2.fromScale(0.5, 0.5)
	shaft.Size = UDim2.fromOffset(3, 44)
	shaft.BackgroundColor3 = Color3.fromHex("#e65a3e")
	shaft.BorderSizePixel = 0
	shaft.Parent = nContainer
	needleShaft = shaft
	local shaftCorner = Instance.new("UICorner")
	shaftCorner.CornerRadius = UDim.new(1, 0)
	shaftCorner.Parent = shaft

	local counterTail = Instance.new("Frame")
	counterTail.AnchorPoint = Vector2.new(0.5, 0)
	counterTail.Position = UDim2.fromScale(0.5, 0.5)
	counterTail.Size = UDim2.fromOffset(2, 18)
	counterTail.BackgroundColor3 = Color3.fromHex("#7d8796")
	counterTail.BackgroundTransparency = 0.35
	counterTail.BorderSizePixel = 0
	counterTail.Parent = nContainer

	-- =========================================================================
	-- B. OSCILOSCOPIO DE RADIACIÓN ESTELAR (Mundo 2)
	-- =========================================================================
	local osc = Instance.new("Frame")
	osc.Name = "StellarOscilloscopeVisor"
	osc.AnchorPoint = Vector2.new(0.5, 0.5)
	osc.Position = UDim2.fromScale(0.5, 0.48)
	osc.Size = UDim2.fromOffset(246, 76)
	osc.BackgroundColor3 = Color3.fromHex("#131018")
	osc.BackgroundTransparency = 0.14
	osc.Visible = false
	osc.Parent = container
	oscFrame = osc

	local oscCorner = Instance.new("UICorner")
	oscCorner.CornerRadius = UDim.new(0, 10)
	oscCorner.Parent = osc

	local oStroke = Instance.new("UIStroke")
	oStroke.Color = Color3.fromHex("#d9a745")
	oStroke.Thickness = 1.6
	oStroke.Transparency = 0.28
	oStroke.Parent = osc
	oscStroke = oStroke

	local centerGridLine = Instance.new("Frame")
	centerGridLine.AnchorPoint = Vector2.new(0.5, 0.5)
	centerGridLine.Position = UDim2.fromScale(0.5, 0.5)
	centerGridLine.Size = UDim2.new(1, -20, 0, 1)
	centerGridLine.BackgroundColor3 = Color3.fromHex("#8c6d32")
	centerGridLine.BackgroundTransparency = 0.68
	centerGridLine.BorderSizePixel = 0
	centerGridLine.Parent = osc

	table.clear(oscSamples)
	for i = 1, OSC_SAMPLE_COUNT do
		local xAlpha = (i - 0.5) / OSC_SAMPLE_COUNT
		local dot = Instance.new("Frame")
		dot.Name = "WaveDot_" .. tostring(i)
		dot.AnchorPoint = Vector2.new(0.5, 0.5)
		dot.Position = UDim2.new(0.06 + xAlpha * 0.88, 0, 0.5, 0)
		dot.Size = UDim2.fromOffset(4, 8)
		dot.BackgroundColor3 = Color3.fromHex("#d9a745")
		dot.BorderSizePixel = 0
		dot.Parent = osc
		local dc = Instance.new("UICorner")
		dc.CornerRadius = UDim.new(1, 0)
		dc.Parent = dot
		table.insert(oscSamples, dot)
	end

	-- =========================================================================
	-- C. ARCO DE RADAR NARANJA ÓXIDO (Mundo 3)
	-- =========================================================================
	local rad = Instance.new("Frame")
	rad.Name = "RustRadarArcVisor"
	rad.AnchorPoint = Vector2.new(0.5, 0.5)
	rad.Position = UDim2.fromScale(0.5, 0.45)
	rad.Size = UDim2.fromOffset(214, 92)
	rad.BackgroundColor3 = Color3.fromHex("#121e26")
	rad.BackgroundTransparency = 0.14
	rad.ClipsDescendants = true
	rad.Visible = false
	rad.Parent = container
	radarFrame = rad

	local radCorner = Instance.new("UICorner")
	radCorner.CornerRadius = UDim.new(0, 12)
	radCorner.Parent = rad

	local rStroke = Instance.new("UIStroke")
	rStroke.Color = Color3.fromHex("#d15524")
	rStroke.Thickness = 1.8
	rStroke.Transparency = 0.25
	rStroke.Parent = rad
	radarStroke = rStroke

	-- Escala graduada azimutal (-90° a +90°)
	for t = -4, 4 do
		local tick = Instance.new("Frame")
		tick.AnchorPoint = Vector2.new(0.5, 0)
		tick.Position = UDim2.new(0.5 + t * 0.1, 0, 0, 10)
		tick.Size = if t == 0 then UDim2.fromOffset(2, 14) else UDim2.fromOffset(1, 8)
		tick.BackgroundColor3 = if t == 0 then Color3.fromHex("#ff8b5e") else Color3.fromHex("#7ea2b3")
		tick.BackgroundTransparency = 0.3
		tick.BorderSizePixel = 0
		tick.Parent = rad
	end

	local rArm = Instance.new("Frame")
	rArm.Name = "RadarSectorSweep"
	rArm.AnchorPoint = Vector2.new(0.5, 1)
	rArm.Position = UDim2.new(0.5, 0, 1, -10)
	rArm.Size = UDim2.fromOffset(3, 56)
	rArm.BackgroundColor3 = Color3.fromHex("#d15524")
	rArm.BorderSizePixel = 0
	rArm.Parent = rad
	radarSweepArm = rArm

	local rBlip = Instance.new("Frame")
	rBlip.Name = "RadarAzimuthBlip"
	rBlip.AnchorPoint = Vector2.new(0.5, 0.5)
	rBlip.Position = UDim2.fromScale(0.5, 0.35)
	rBlip.Size = UDim2.fromOffset(10, 10)
	rBlip.BackgroundColor3 = Color3.fromHex("#ffb36b")
	rBlip.BorderSizePixel = 0
	rBlip.Parent = rad
	radarBlip = rBlip
	local rbc = Instance.new("UICorner")
	rbc.CornerRadius = UDim.new(1, 0)
	rbc.Parent = rBlip

	local rPulse = Instance.new("Frame")
	rPulse.Name = "AcousticCadenceBar"
	rPulse.AnchorPoint = Vector2.new(0.5, 1)
	rPulse.Position = UDim2.new(0.5, 0, 1, -6)
	rPulse.Size = UDim2.new(0.84, 0, 0, 3)
	rPulse.BackgroundColor3 = Color3.fromHex("#ff7b47")
	rPulse.BackgroundTransparency = 0.8
	rPulse.BorderSizePixel = 0
	rPulse.Parent = rad
	radarPulseBar = rPulse

	-- =========================================================================
	-- D. SONAR BATIMÉTRICO POLAR (Mundo 4)
	-- =========================================================================
	local son = Instance.new("Frame")
	son.Name = "BathymetricSonarScope"
	son.AnchorPoint = Vector2.new(0.5, 0.5)
	son.Position = UDim2.fromScale(0.5, 0.39)
	son.Size = UDim2.fromOffset(124, 124)
	son.BackgroundColor3 = Color3.fromHex("#041d26")
	son.BackgroundTransparency = 0.14
	son.ClipsDescendants = true
	son.Visible = false
	son.Parent = container
	sonarFrame = son

	local sonCorner = Instance.new("UICorner")
	sonCorner.CornerRadius = UDim.new(1, 0)
	sonCorner.Parent = son

	local sonStroke = Instance.new("UIStroke")
	sonStroke.Color = Color3.fromHex("#4ef7f0")
	sonStroke.Thickness = 2.0
	sonStroke.Transparency = 0.22
	sonStroke.Parent = son

	-- Anillo expansivo cian en el alcance polar
	local pRing = Instance.new("Frame")
	pRing.Name = "ExpandingWaveRing"
	pRing.AnchorPoint = Vector2.new(0.5, 0.5)
	pRing.Position = UDim2.fromScale(0.5, 0.5)
	pRing.Size = UDim2.fromOffset(20, 20)
	pRing.BackgroundTransparency = 1
	pRing.Parent = son
	sonarPingRing = pRing
	local prCorner = Instance.new("UICorner")
	prCorner.CornerRadius = UDim.new(1, 0)
	prCorner.Parent = pRing
	local prStroke = Instance.new("UIStroke")
	prStroke.Color = Color3.fromHex("#4ef7f0")
	prStroke.Thickness = 1.5
	prStroke.Transparency = 0.35
	prStroke.Parent = pRing

	-- Eco luminoso cálido (#ffd070) del Vaso de Agua Clara
	local echoDot = Instance.new("Frame")
	echoDot.Name = "WarmObjectEchoBlip"
	echoDot.AnchorPoint = Vector2.new(0.5, 0.5)
	echoDot.Position = UDim2.fromScale(0.5, 0.25)
	echoDot.Size = UDim2.fromOffset(10, 10)
	echoDot.BackgroundColor3 = Color3.fromHex("#ffd070")
	echoDot.BorderSizePixel = 0
	echoDot.Parent = son
	sonarEchoDot = echoDot
	local edc = Instance.new("UICorner")
	edc.CornerRadius = UDim.new(1, 0)
	edc.Parent = echoDot

	-- Etiquetas inferiores compartidas
	local titleLbl = Instance.new("TextLabel")
	titleLbl.Name = "InstrumentLabel"
	titleLbl.AnchorPoint = Vector2.new(0.5, 0)
	titleLbl.Position = UDim2.new(0.5, 0, 1, -34)
	titleLbl.Size = UDim2.fromOffset(240, 16)
	titleLbl.BackgroundTransparency = 1
	titleLbl.FontFace = SERIF_FONT
	titleLbl.TextSize = 12
	titleLbl.TextColor3 = Color3.fromHex("#ebd6c3")
	titleLbl.TextStrokeColor3 = Color3.fromHex("#0e131c")
	titleLbl.TextStrokeTransparency = 0.35
	titleLbl.TextTransparency = 0.15
	titleLbl.Text = "Horizonte Artificial"
	titleLbl.Parent = container
	instrumentTitleLabel = titleLbl

	local distLbl = Instance.new("TextLabel")
	distLbl.Name = "SignalHintLabel"
	distLbl.AnchorPoint = Vector2.new(0.5, 0)
	distLbl.Position = UDim2.new(0.5, 0, 1, -17)
	distLbl.Size = UDim2.fromOffset(240, 14)
	distLbl.BackgroundTransparency = 1
	distLbl.FontFace = SANS_FONT
	distLbl.TextSize = 11
	distLbl.TextColor3 = Color3.fromHex("#f2b880")
	distLbl.TextStrokeColor3 = Color3.fromHex("#0e131c")
	distLbl.TextStrokeTransparency = 0.35
	distLbl.TextTransparency = 0.18
	distLbl.Text = ""
	distLbl.Parent = container
	distanceLabel = distLbl

	syncSubPanelsVisibility()
end

function CompassWidgets.notifyRadarCadenceTick(): ()
	radarFlashAlpha = 1.0
end

function CompassWidgets.setCompassKind(kind: Types.CompassKind): ()
	currentKind = kind
	if instrumentTitleLabel ~= nil then
		if kind == "ArtificialHorizon" then
			instrumentTitleLabel.Text = "Horizonte Artificial"
		elseif kind == "StellarOscilloscope" then
			instrumentTitleLabel.Text = "Osciloscopio de Radiación Estelar"
		elseif kind == "RustRadar" then
			instrumentTitleLabel.Text = "Arco de Radar Direccional"
		elseif kind == "BathymetricSonar" then
			instrumentTitleLabel.Text = "Sonar Batimétrico"
		elseif kind == "BrassWeathervane" then
			instrumentTitleLabel.Text = "Veleta de Latón"
		elseif kind == "AeroGlassWidget" then
			instrumentTitleLabel.Text = "Aero Signal"
		elseif kind == "BioQuantumDial" then
			instrumentTitleLabel.Text = "Dial Bio-Cuántico"
		else
			instrumentTitleLabel.Text = ""
		end
	end

	syncSubPanelsVisibility()

	if (kind == "InkPerspective" or kind == "None") and rootFrame ~= nil then
		rootFrame.Visible = false
		visibleState = false
	end
end

function CompassWidgets.setVisible(visible: boolean): ()
	if rootFrame == nil then
		return
	end
	if currentKind == "InkPerspective" or currentKind == "None" then
		rootFrame.Visible = false
		visibleState = false
		return
	end
	visibleState = visible
	syncSubPanelsVisibility()
	rootFrame.Visible = visible
end

function CompassWidgets.render(state: Types.CompassState): ()
	if rootFrame == nil or not visibleState then
		return
	end
	if currentKind == "InkPerspective" or currentKind == "None" then
		rootFrame.Visible = false
		return
	end

	local now = os.clock()
	radarFlashAlpha = math.max(0, radarFlashAlpha - 0.045)

	if currentKind == "StellarOscilloscope" then
		-- Osciloscopio (Mundo 2): onda ruidosa que cristaliza en una sinusoide pura dorada al alinearse
		local stab = state.signalStability
		local noiseFactor = 1 - stab
		local waveColor = Color3.fromHex("#9e7535"):Lerp(Color3.fromHex("#ffe28a"), stab)

		if oscStroke ~= nil then
			oscStroke.Color = waveColor
			oscStroke.Thickness = 1.4 + stab * 1.3
		end

		for i, dot in ipairs(oscSamples) do
			local pureSine = math.sin(now * 5.2 + i * 0.42) * (10 + stab * 12)
			local chaoticNoise = (math.sin(now * 31 + i * 4.1) + math.cos(now * 47 - i * 2.7)) * 12 * noiseFactor
			local yPx = math.clamp(pureSine + chaoticNoise, -27, 27)
			dot.Position = UDim2.new(dot.Position.X.Scale, 0, 0.5, math.floor(yPx))
			dot.Size = UDim2.fromOffset(4, math.max(4, math.floor(6 + math.abs(yPx) * 0.35)))
			dot.BackgroundColor3 = waveColor
		end

	elseif currentKind == "RustRadar" then
		-- Arco de Radar Naranja Óxido (Mundo 3) + destello acústico acelerado
		local clampedDeg = math.clamp(math.deg(state.relativeBearingRad), -72, 72)
		if radarSweepArm ~= nil then
			radarSweepArm.Rotation = clampedDeg * 0.78
		end
		if radarBlip ~= nil then
			local xScale = 0.5 + (clampedDeg / 165)
			local yArc = 0.30 + math.abs(clampedDeg / 72) * 0.24
			radarBlip.Position = UDim2.fromScale(xScale, yArc)
			local blipSize = math.floor(9 + radarFlashAlpha * 6)
			radarBlip.Size = UDim2.fromOffset(blipSize, blipSize)
		end
		if radarPulseBar ~= nil then
			radarPulseBar.BackgroundTransparency = 0.85 - (radarFlashAlpha * 0.75)
		end
		if radarStroke ~= nil then
			radarStroke.Thickness = 1.6 + radarFlashAlpha * 1.6
		end

	elseif currentKind == "BathymetricSonar" then
		-- Sonar Batimétrico Polar (Mundo 4): anillo cian + ping cálido dorado (#ffd070)
		if sonarPingRing ~= nil then
			local ringCycle = (now * 0.75) % 1
			local diam = math.floor(16 + ringCycle * 102)
			sonarPingRing.Size = UDim2.fromOffset(diam, diam)
			local strk = sonarPingRing:FindFirstChildOfClass("UIStroke")
			if strk ~= nil then
				strk.Transparency = 0.15 + ringCycle * 0.82
			end
		end
		if sonarEchoDot ~= nil then
			local normR = math.clamp(state.distanceStuds / 620, 0.08, 0.42)
			local bx = 0.5 + math.sin(state.relativeBearingRad) * normR
			local by = 0.5 - math.cos(state.relativeBearingRad) * normR
			sonarEchoDot.Position = UDim2.fromScale(bx, by)
			local pulseSize = math.floor(9 + math.sin(now * 6) * 2 + state.pulseAlpha * 4)
			sonarEchoDot.Size = UDim2.fromOffset(pulseSize, pulseSize)
		end

	else
		-- Horizonte Artificial Analógico (Mundo 1 + fallback circular)
		if horizonBar ~= nil then
			local pitchPixels = math.clamp(math.deg(state.pitchRad) * 0.65, -28, 28)
			horizonBar.Position = UDim2.new(0.5, 0, 0.5, math.floor(pitchPixels))
			horizonBar.Rotation = math.clamp(-math.deg(state.rollRad), -40, 40)
		end

		if needleContainer ~= nil and needleShaft ~= nil and alignHaloStroke ~= nil then
			local flutter = if state.alignment > 0.65
				then math.sin(now * 34) * (1.4 * state.alignment)
				else math.sin(now * 3.2) * 0.8

			needleContainer.Rotation = math.deg(state.relativeBearingRad) + flutter

			local warmColor = Color3.fromHex("#e65a3e"):Lerp(Color3.fromHex("#ffd17a"), state.alignment)
			needleShaft.BackgroundColor3 = warmColor
			alignHaloStroke.Color = Color3.fromHex("#9c6549"):Lerp(Color3.fromHex("#ffbe6b"), state.alignment)
			alignHaloStroke.Thickness = 2.0 + (state.alignment * 1.4) + (state.pulseAlpha * 1.2)
		end
	end

	-- Lectura textual minimalista bajo el instrumento
	if distanceLabel ~= nil then
		local meters = math.max(1, math.floor(state.distanceStuds * 0.28))
		if state.distanceStuds <= 18 then
			distanceLabel.Text = "Presencia muy cercana"
		elseif currentKind == "StellarOscilloscope" then
			local dirHint = if math.abs(state.relativeBearingRad) < 0.22
				then "Armónico puro"
				elseif state.relativeBearingRad > 0 then "Deriva a estribor →"
				else "← Deriva a babor"
			distanceLabel.Text = string.format("%s · %d m", dirHint, meters)
		elseif currentKind == "RustRadar" then
			distanceLabel.Text = string.format("Cadencia %.2fs · %d m", state.radarCadenceSec, meters)
		elseif currentKind == "BathymetricSonar" then
			distanceLabel.Text = string.format("Eco cálido a %d m", meters)
		elseif state.alignment >= 0.78 then
			distanceLabel.Text = string.format("Rumbo fijado · %d m", meters)
		else
			distanceLabel.Text = string.format("Eco a %d m", meters)
		end
	end
end

return CompassWidgets
