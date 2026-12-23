--!strict
-- CompassWidgets.luau
-- Instrumentos diegéticos de orientación en el HUD inferior.
-- En Fase 1 implementa al máximo detalle el Horizonte Artificial Analógico (Mundo 1)
-- y soporta ocultación total para Margen de Tinta (Mundo 7) y Epílogo, más vista base para Fases 2-3.

local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared:WaitForChild("Types"))

local CompassWidgets = {}

local rootFrame: Frame? = nil
local dialFrame: Frame? = nil
local horizonBar: Frame? = nil
local needleContainer: Frame? = nil
local needleShaft: Frame? = nil
local alignHaloStroke: UIStroke? = nil
local distanceLabel: TextLabel? = nil
local instrumentTitleLabel: TextLabel? = nil

local currentKind: Types.CompassKind = "ArtificialHorizon"
local visibleState = false

local SERIF_FONT = Font.new("rbxasset://fonts/families/Merriweather.json", Enum.FontWeight.Regular, Enum.FontStyle.Italic)
local SANS_FONT = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Medium, Enum.FontStyle.Normal)

function CompassWidgets.mount(parentGui: ScreenGui): ()
	local container = Instance.new("Frame")
	container.Name = "DiegeticCompassRoot"
	container.AnchorPoint = Vector2.new(0.5, 1)
	container.Position = UDim2.new(0.5, 0, 1, -24)
	container.Size = UDim2.fromOffset(172, 182)
	container.BackgroundTransparency = 1
	container.Visible = false
	container.Parent = parentGui
	rootFrame = container

	-- Bisel circular analógico de cabina (Mundo 1: Horizonte Artificial)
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

	-- Marcas cardinales sutiles dentro del dial
	for i = 0, 11 do
		local tickHolder = Instance.new("Frame")
		tickHolder.Name = "Tick_" .. tostring(i)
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

	-- Línea de horizonte inclinable (responde a pitch y roll de la cámara)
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

	-- Retícula central fija de aeronave
	local centerDot = Instance.new("Frame")
	centerDot.Name = "CenterPivot"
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

	-- Contenedor rotatorio de la aguja direccional hacia el Objeto Pequeño
	local nContainer = Instance.new("Frame")
	nContainer.Name = "NeedleRotationHolder"
	nContainer.AnchorPoint = Vector2.new(0.5, 0.5)
	nContainer.Position = UDim2.fromScale(0.5, 0.5)
	nContainer.Size = UDim2.fromScale(1, 1)
	nContainer.BackgroundTransparency = 1
	nContainer.ZIndex = 3
	nContainer.Parent = dial
	needleContainer = nContainer

	local shaft = Instance.new("Frame")
	shaft.Name = "NeedleForward"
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
	counterTail.Name = "NeedleCounterweight"
	counterTail.AnchorPoint = Vector2.new(0.5, 0)
	counterTail.Position = UDim2.fromScale(0.5, 0.5)
	counterTail.Size = UDim2.fromOffset(2, 18)
	counterTail.BackgroundColor3 = Color3.fromHex("#7d8796")
	counterTail.BackgroundTransparency = 0.35
	counterTail.BorderSizePixel = 0
	counterTail.Parent = nContainer

	-- Etiquetas minimalistas bajo el dial
	local titleLbl = Instance.new("TextLabel")
	titleLbl.Name = "InstrumentLabel"
	titleLbl.AnchorPoint = Vector2.new(0.5, 0)
	titleLbl.Position = UDim2.new(0.5, 0, 1, -34)
	titleLbl.Size = UDim2.fromOffset(200, 16)
	titleLbl.BackgroundTransparency = 1
	titleLbl.FontFace = SERIF_FONT
	titleLbl.TextSize = 12
	titleLbl.TextColor3 = Color3.fromHex("#ebd6c3")
	titleLbl.TextTransparency = 0.25
	titleLbl.Text = "Horizonte Artificial"
	titleLbl.Parent = container
	instrumentTitleLabel = titleLbl

	local distLbl = Instance.new("TextLabel")
	distLbl.Name = "SignalHintLabel"
	distLbl.AnchorPoint = Vector2.new(0.5, 0)
	distLbl.Position = UDim2.new(0.5, 0, 1, -17)
	distLbl.Size = UDim2.fromOffset(200, 14)
	distLbl.BackgroundTransparency = 1
	distLbl.FontFace = SANS_FONT
	distLbl.TextSize = 11
	distLbl.TextColor3 = Color3.fromHex("#f2b880")
	distLbl.TextTransparency = 0.35
	distLbl.Text = ""
	distLbl.Parent = container
	distanceLabel = distLbl
end

function CompassWidgets.setCompassKind(kind: Types.CompassKind): ()
	currentKind = kind
	if instrumentTitleLabel ~= nil then
		if kind == "ArtificialHorizon" then
			instrumentTitleLabel.Text = "Horizonte Artificial"
		elseif kind == "StellarOscilloscope" then
			instrumentTitleLabel.Text = "Osciloscopio Estelar"
		elseif kind == "RustRadar" then
			instrumentTitleLabel.Text = "Arco de Radar"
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

	-- Mundo 7 (Margen de Tinta) y Mundo 9 (Epílogo) jamás muestran HUD tecnológico de brújula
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

	-- Horizonte Artificial Analógico: inclina barra de horizonte y rota aguja con vibración cálida al alinearse
	if horizonBar ~= nil then
		local pitchPixels = math.clamp(math.deg(state.pitchRad) * 0.65, -28, 28)
		horizonBar.Position = UDim2.new(0.5, 0, 0.5, math.floor(pitchPixels))
		horizonBar.Rotation = math.clamp(-math.deg(state.rollRad), -40, 40)
	end

	if needleContainer ~= nil and needleShaft ~= nil and alignHaloStroke ~= nil then
		local now = os.clock()
		-- Pequeña vibración analógica de cabina cuando la aguja sintoniza el rumbo del objeto
		local flutter = if state.alignment > 0.65
			then math.sin(now * 34) * (1.4 * state.alignment)
			else math.sin(now * 3.2) * 0.8

		needleContainer.Rotation = math.deg(state.relativeBearingRad) + flutter

		local warmColor = Color3.fromHex("#e65a3e"):Lerp(Color3.fromHex("#ffd17a"), state.alignment)
		needleShaft.BackgroundColor3 = warmColor
		alignHaloStroke.Color = Color3.fromHex("#9c6549"):Lerp(Color3.fromHex("#ffbe6b"), state.alignment)
		alignHaloStroke.Thickness = 2.0 + (state.alignment * 1.4) + (state.pulseAlpha * 1.2)
	end

	if distanceLabel ~= nil then
		if state.distanceStuds <= 18 then
			distanceLabel.Text = "Presencia muy cercana"
		elseif state.alignment >= 0.78 then
			distanceLabel.Text = string.format("Rumbo fijado · %d m", math.max(1, math.floor(state.distanceStuds * 0.28)))
		else
			distanceLabel.Text = string.format("Eco a %d m", math.max(1, math.floor(state.distanceStuds * 0.28)))
		end
	end

	if dialFrame ~= nil and state.pulseAlpha > 0.92 then
		TweenService:Create(dialFrame, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Size = UDim2.fromOffset(128, 128),
		}):Play()
		task.delay(0.28, function()
			if dialFrame ~= nil then
				TweenService:Create(dialFrame, TweenInfo.new(0.35, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
					Size = UDim2.fromOffset(124, 124),
				}):Play()
			end
		end)
	end
end

return CompassWidgets
