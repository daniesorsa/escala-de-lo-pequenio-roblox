--!strict
-- HudController.luau
-- HUD contemplativo, silencioso y adaptable por mundo:
-- - Cartela poética de llegada al mundo (desaparece sola tras unos segundos).
-- - Pista diegética de proximidad al Objeto Pequeño ([F]).
-- - Indicador discreto "[Enter] Avanzar al siguiente mundo" (sólo tras elegir "Quedarse un poco más").
-- - Barra superior mínima ([Q] Brújula, [V] Vista, [P] Modo Foto, [M] Audio, [H] Ayuda, Atlas).
-- - Controles limpios de Modo Fotografía y cortina de transición atmosférica (< 1.2s).

local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared:WaitForChild("Types"))
local WorldRegistry = require(Shared:WaitForChild("WorldRegistry"))

export type HudCallbacks = {
	onCompassClick: () -> (),
	onVehicleClick: () -> (),
	onViewClick: () -> (),
	onPhotoModeClick: () -> (),
	onMuteClick: () -> (),
	onAtlasClick: () -> (),
	onAdvanceWorldClick: () -> (),
	onInspectPromptClick: () -> (),
	onPhotoParamChanged: (fovDeg: number, rollDeg: number, dofEnabled: boolean, dofDist: number, hideChar: boolean) -> (),
}

local HudController = {}

local mainGui: ScreenGui? = nil
local topBarFrame: Frame? = nil
local chapterFrame: Frame? = nil
local chapterTitleLabel: TextLabel? = nil
local chapterEpigraphLabel: TextLabel? = nil
local proximityPill: TextButton? = nil
local advanceWorldPill: TextButton? = nil
local toastLabel: TextLabel? = nil
local helpPanel: Frame? = nil
local photoPanel: Frame? = nil
local photoSummaryLabel: TextLabel? = nil
local transitionCurtain: Frame? = nil
local muteBtnRef: TextButton? = nil
local landmarkFrame: Frame? = nil
local landmarkTitleLabel: TextLabel? = nil
local landmarkPoemLabel: TextLabel? = nil

local helpVisible = false
local gameplayHudEnabled = false
local inPhotoMode = false
local advanceReadyVisible = false
local chapterToken = 0
local toastToken = 0
local landmarkToken = 0

-- Parámetros vivos de Modo Fotografía
local pFov = 68
local pRoll = 0
local pDofOn = false
local pDofDist = 18
local pHideChar = false
local callbacksRef: HudCallbacks? = nil

local SANS_FONT = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Medium, Enum.FontStyle.Normal)
local LIGHT_FONT = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Light, Enum.FontStyle.Normal)
local SERIF_FONT = Font.new("rbxasset://fonts/families/Merriweather.json", Enum.FontWeight.Regular, Enum.FontStyle.Italic)

local function disableNoisyDefaultCoreUi(): ()
	pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
	end)
end

local function makeMicroButton(parent: Instance, btnName: string, text: string, order: number, width: number, onClick: () -> ()): TextButton
	local btn = Instance.new("TextButton")
	btn.Name = btnName
	btn.LayoutOrder = order
	btn.Size = UDim2.fromOffset(width, 28)
	btn.BackgroundColor3 = Color3.fromHex("#171a24")
	btn.BackgroundTransparency = 0.35
	btn.FontFace = SANS_FONT
	btn.TextSize = 11
	btn.TextColor3 = Color3.fromHex("#ebe0d4")
	btn.TextTransparency = 0.12
	btn.Text = text
	btn.Parent = parent

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 6)
	corner.Parent = btn

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromHex("#c99d79")
	stroke.Thickness = 1
	stroke.Transparency = 0.68
	stroke.Parent = btn

	btn.Activated:Connect(onClick)
	return btn
end

local function refreshPhotoModeReadout(): ()
	if photoSummaryLabel ~= nil then
		photoSummaryLabel.Text = string.format(
			"FOV %d°  ·  Inclinación %+d°  ·  Enfoque %s  ·  Viajero %s",
			pFov,
			pRoll,
			if pDofOn then (tostring(pDofDist) .. "m") else "Libre",
			if pHideChar then "Oculto" else "Visible"
		)
	end
	if callbacksRef ~= nil then
		callbacksRef.onPhotoParamChanged(pFov, pRoll, pDofOn, pDofDist, pHideChar)
	end
end

function HudController.mount(playerGui: PlayerGui, callbacks: HudCallbacks): ScreenGui
	disableNoisyDefaultCoreUi()
	callbacksRef = callbacks

	local gui = Instance.new("ScreenGui")
	gui.Name = "EscalaContemplativeHud"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 10
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = playerGui
	mainGui = gui

	-- 1. Cortina de transición atmosférica suave (< 1.2s)
	local curtain = Instance.new("Frame")
	curtain.Name = "TransitionCurtain"
	curtain.Size = UDim2.fromScale(1, 1)
	curtain.BackgroundColor3 = Color3.fromHex("#12131c")
	curtain.BackgroundTransparency = 1
	curtain.BorderSizePixel = 0
	curtain.Active = false
	curtain.ZIndex = 40
	curtain.Parent = gui
	transitionCurtain = curtain

	-- 2. Barra superior derecha ultradiscreta
	local topBar = Instance.new("Frame")
	topBar.Name = "MicroControlsBar"
	topBar.AnchorPoint = Vector2.new(1, 0)
	topBar.Position = UDim2.new(1, -22, 0, 18)
	topBar.Size = UDim2.fromOffset(520, 32)
	topBar.BackgroundTransparency = 1
	topBar.Visible = false
	topBar.Parent = gui
	topBarFrame = topBar

	local topLayout = Instance.new("UIListLayout")
	topLayout.FillDirection = Enum.FillDirection.Horizontal
	topLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
	topLayout.Padding = UDim.new(0, 6)
	topLayout.SortOrder = Enum.SortOrder.LayoutOrder
	topLayout.Parent = topBar

	makeMicroButton(topBar, "CompassBtn", "[Q] Brújula", 1, 82, callbacks.onCompassClick)
	makeMicroButton(topBar, "VehicleBtn", "[E] Vehículo", 2, 86, callbacks.onVehicleClick)
	makeMicroButton(topBar, "ViewBtn", "[V] Vista", 3, 70, callbacks.onViewClick)
	makeMicroButton(topBar, "PhotoBtn", "[P] Foto", 4, 68, callbacks.onPhotoModeClick)
	muteBtnRef = makeMicroButton(topBar, "AudioBtn", "[M] Audio", 5, 76, callbacks.onMuteClick)
	makeMicroButton(topBar, "AtlasBtn", "Atlas", 6, 56, callbacks.onAtlasClick)
	makeMicroButton(topBar, "HelpBtn", "[H] Ayuda", 7, 74, function()
		HudController.toggleHelp()
	end)

	-- 3. Cartela cinematográfica de llegada a un mundo
	local chap = Instance.new("Frame")
	chap.Name = "WorldArrivalCard"
	chap.AnchorPoint = Vector2.new(0.5, 0)
	chap.Position = UDim2.new(0.5, 0, 0, 74)
	chap.Size = UDim2.fromOffset(660, 88)
	chap.BackgroundTransparency = 1
	chap.Visible = false
	chap.Parent = gui
	chapterFrame = chap

	local cTitle = Instance.new("TextLabel")
	cTitle.Size = UDim2.new(1, 0, 0, 34)
	cTitle.BackgroundTransparency = 1
	cTitle.FontFace = LIGHT_FONT
	cTitle.TextSize = 26
	cTitle.TextColor3 = Color3.fromHex("#faf0e4")
	cTitle.TextTransparency = 1
	cTitle.Text = ""
	cTitle.Parent = chap
	chapterTitleLabel = cTitle

	local cEpi = Instance.new("TextLabel")
	cEpi.Position = UDim2.fromOffset(0, 38)
	cEpi.Size = UDim2.new(1, 0, 0, 42)
	cEpi.BackgroundTransparency = 1
	cEpi.FontFace = SERIF_FONT
	cEpi.TextSize = 15
	cEpi.TextWrapped = true
	cEpi.TextColor3 = Color3.fromHex("#ebd0b7")
	cEpi.TextTransparency = 1
	cEpi.Text = ""
	cEpi.Parent = chap
	chapterEpigraphLabel = cEpi

	-- 4. Pista diegética de proximidad al Objeto Pequeño (<= 14 studs)
	local prox = Instance.new("TextButton")
	prox.Name = "SmallObjectProximityPill"
	prox.AnchorPoint = Vector2.new(0.5, 1)
	prox.Position = UDim2.new(0.5, 0, 1, -196)
	prox.Size = UDim2.fromOffset(330, 38)
	prox.BackgroundColor3 = Color3.fromHex("#171a24")
	prox.BackgroundTransparency = 0.2
	prox.FontFace = SANS_FONT
	prox.TextSize = 13
	prox.TextColor3 = Color3.fromHex("#faf0e4")
	prox.Text = "[F] Observar de cerca"
	prox.Visible = false
	prox.Parent = gui
	proximityPill = prox

	local proxCorner = Instance.new("UICorner")
	proxCorner.CornerRadius = UDim.new(1, 0)
	proxCorner.Parent = prox

	local proxStroke = Instance.new("UIStroke")
	proxStroke.Color = Color3.fromHex("#f2b880")
	proxStroke.Thickness = 1.2
	proxStroke.Transparency = 0.35
	proxStroke.Parent = prox

	prox.Activated:Connect(callbacks.onInspectPromptClick)

	-- 5. Indicador discreto de Pilar 3: "[Enter] Avanzar al siguiente mundo"
	local adv = Instance.new("TextButton")
	adv.Name = "StayAndAdvancePill"
	adv.AnchorPoint = Vector2.new(1, 1)
	adv.Position = UDim2.new(1, -26, 1, -26)
	adv.Size = UDim2.fromOffset(276, 38)
	adv.BackgroundColor3 = Color3.fromHex("#1b1f2b")
	adv.BackgroundTransparency = 0.22
	adv.FontFace = SANS_FONT
	adv.TextSize = 12
	adv.TextColor3 = Color3.fromHex("#f5e8da")
	adv.Text = "[Enter] Avanzar al siguiente mundo →"
	adv.Visible = false
	adv.Parent = gui
	advanceWorldPill = adv

	local advCorner = Instance.new("UICorner")
	advCorner.CornerRadius = UDim.new(0, 8)
	advCorner.Parent = adv

	local advStroke = Instance.new("UIStroke")
	advStroke.Color = Color3.fromHex("#e65a3e")
	advStroke.Thickness = 1.2
	advStroke.Transparency = 0.35
	advStroke.Parent = adv

	adv.Activated:Connect(callbacks.onAdvanceWorldClick)

	-- 6. Aviso sutil efímero (toast no intrusivo debajo de la barra superior)
	local toast = Instance.new("TextLabel")
	toast.Name = "SubtleNotice"
	toast.AnchorPoint = Vector2.new(0.5, 0)
	toast.Position = UDim2.new(0.5, 0, 0, 56)
	toast.Size = UDim2.fromOffset(480, 24)
	toast.BackgroundTransparency = 1
	toast.FontFace = SERIF_FONT
	toast.TextSize = 13
	toast.TextColor3 = Color3.fromHex("#ebd4be")
	toast.TextStrokeColor3 = Color3.fromHex("#0d1017")
	toast.TextStrokeTransparency = 0.45
	toast.TextTransparency = 1
	toast.Text = ""
	toast.Parent = gui
	toastLabel = toast

	-- 6b. Susurro poético de lugar descubierto (abajo a la izquierda, silencioso y no intrusivo)
	local lmFrame = Instance.new("Frame")
	lmFrame.Name = "LandmarkWhisperFrame"
	lmFrame.AnchorPoint = Vector2.new(0, 1)
	lmFrame.Position = UDim2.new(0, 30, 1, -28)
	lmFrame.Size = UDim2.fromOffset(430, 54)
	lmFrame.BackgroundTransparency = 1
	lmFrame.Visible = false
	lmFrame.Parent = gui
	landmarkFrame = lmFrame

	local lmTitle = Instance.new("TextLabel")
	lmTitle.Name = "LandmarkTitle"
	lmTitle.Size = UDim2.new(1, 0, 0, 20)
	lmTitle.BackgroundTransparency = 1
	lmTitle.FontFace = LIGHT_FONT
	lmTitle.TextSize = 14
	lmTitle.TextXAlignment = Enum.TextXAlignment.Left
	lmTitle.TextColor3 = Color3.fromHex("#f2e6d8")
	lmTitle.TextStrokeColor3 = Color3.fromHex("#0d1017")
	lmTitle.TextStrokeTransparency = 0.55
	lmTitle.TextTransparency = 1
	lmTitle.Text = ""
	lmTitle.Parent = lmFrame
	landmarkTitleLabel = lmTitle

	local lmPoem = Instance.new("TextLabel")
	lmPoem.Name = "LandmarkPoem"
	lmPoem.Position = UDim2.fromOffset(0, 22)
	lmPoem.Size = UDim2.new(1, 0, 0, 30)
	lmPoem.BackgroundTransparency = 1
	lmPoem.FontFace = SERIF_FONT
	lmPoem.TextSize = 12
	lmPoem.TextWrapped = true
	lmPoem.TextXAlignment = Enum.TextXAlignment.Left
	lmPoem.TextYAlignment = Enum.TextYAlignment.Top
	lmPoem.TextColor3 = Color3.fromHex("#dbc2a7")
	lmPoem.TextStrokeColor3 = Color3.fromHex("#0d1017")
	lmPoem.TextStrokeTransparency = 0.62
	lmPoem.TextTransparency = 1
	lmPoem.Text = ""
	lmPoem.Parent = lmFrame
	landmarkPoemLabel = lmPoem

	-- 7. Tarjeta discreta de Ayuda [H]
	local help = Instance.new("Frame")
	help.Name = "ControlsHelpCard"
	help.AnchorPoint = Vector2.new(1, 0)
	help.Position = UDim2.new(1, -22, 0, 58)
	help.Size = UDim2.fromOffset(322, 238)
	help.BackgroundColor3 = Color3.fromHex("#151822")
	help.BackgroundTransparency = 0.14
	help.Visible = false
	help.Parent = gui
	helpPanel = help

	local helpCorner = Instance.new("UICorner")
	helpCorner.CornerRadius = UDim.new(0, 10)
	helpCorner.Parent = help

	local helpStroke = Instance.new("UIStroke")
	helpStroke.Color = Color3.fromHex("#b88969")
	helpStroke.Thickness = 1
	helpStroke.Transparency = 0.45
	helpStroke.Parent = help

	local helpText = Instance.new("TextLabel")
	helpText.Position = UDim2.fromOffset(16, 14)
	helpText.Size = UDim2.new(1, -32, 1, -28)
	helpText.BackgroundTransparency = 1
	helpText.FontFace = SANS_FONT
	helpText.TextSize = 12
	helpText.LineHeight = 1.38
	helpText.TextXAlignment = Enum.TextXAlignment.Left
	helpText.TextYAlignment = Enum.TextYAlignment.Top
	helpText.TextColor3 = Color3.fromHex("#ebe0d4")
	helpText.Text = table.concat({
		"CONTROLES DEL VIAJERO",
		"WASD / Espacio · Caminar, saltar o ascender",
		"Ctrl / C · Descender (Abismo / Planeo)",
		"Shift Izq. · Paso ligero / Turbo en vehículo",
		"[E] · Invocar o desmontar vehículo del mundo",
		"[Q] · Sintonizar brújula / Pulso armónico",
		"[F] · Observar objeto pequeño de cerca",
		"[V] · Alternar 3ra / 1ra persona",
		"[P] · Modo Fotografía libre",
		"[Enter] · Partir al siguiente mundo",
	}, "\n")
	helpText.Parent = help

	-- 8. Barra inferior minimalista de Modo Fotografía
	local pBar = Instance.new("Frame")
	pBar.Name = "PhotoModeStudioBar"
	pBar.AnchorPoint = Vector2.new(0.5, 1)
	pBar.Position = UDim2.new(0.5, 0, 1, -22)
	pBar.Size = UDim2.fromOffset(740, 68)
	pBar.BackgroundColor3 = Color3.fromHex("#141720")
	pBar.BackgroundTransparency = 0.18
	pBar.Visible = false
	pBar.ZIndex = 25
	pBar.Parent = gui
	photoPanel = pBar

	local pCorner = Instance.new("UICorner")
	pCorner.CornerRadius = UDim.new(0, 10)
	pCorner.Parent = pBar

	local pStroke = Instance.new("UIStroke")
	pStroke.Color = Color3.fromHex("#e0a97b")
	pStroke.Thickness = 1
	pStroke.Transparency = 0.45
	pStroke.Parent = pBar

	local pInfo = Instance.new("TextLabel")
	pInfo.Position = UDim2.fromOffset(18, 8)
	pInfo.Size = UDim2.new(1, -36, 0, 18)
	pInfo.BackgroundTransparency = 1
	pInfo.FontFace = SANS_FONT
	pInfo.TextSize = 11
	pInfo.TextXAlignment = Enum.TextXAlignment.Left
	pInfo.TextColor3 = Color3.fromHex("#f0d7be")
	pInfo.Text = ""
	pInfo.ZIndex = 26
	pInfo.Parent = pBar
	photoSummaryLabel = pInfo

	local pControls = Instance.new("Frame")
	pControls.Position = UDim2.fromOffset(14, 32)
	pControls.Size = UDim2.new(1, -28, 0, 28)
	pControls.BackgroundTransparency = 1
	pControls.ZIndex = 26
	pControls.Parent = pBar

	local pLayout = Instance.new("UIListLayout")
	pLayout.FillDirection = Enum.FillDirection.Horizontal
	pLayout.Padding = UDim.new(0, 6)
	pLayout.SortOrder = Enum.SortOrder.LayoutOrder
	pLayout.Parent = pControls

	makeMicroButton(pControls, "FovMinusBtn", "FOV -", 1, 58, function()
		pFov = math.clamp(pFov - 6, 35, 95)
		refreshPhotoModeReadout()
	end)
	makeMicroButton(pControls, "FovPlusBtn", "FOV +", 2, 58, function()
		pFov = math.clamp(pFov + 6, 35, 95)
		refreshPhotoModeReadout()
	end)
	makeMicroButton(pControls, "DofToggleBtn", "Desenfoque", 3, 92, function()
		pDofOn = not pDofOn
		refreshPhotoModeReadout()
	end)
	makeMicroButton(pControls, "FocusDistBtn", "Foco +/-", 4, 74, function()
		pDofOn = true
		pDofDist = if pDofDist >= 42 then 8 else pDofDist + 8
		refreshPhotoModeReadout()
	end)
	makeMicroButton(pControls, "RollBtn", "Inclinar", 5, 72, function()
		pRoll = if pRoll >= 18 then -18 else pRoll + 6
		refreshPhotoModeReadout()
	end)
	makeMicroButton(pControls, "ResetPhotoBtn", "Restablecer", 6, 90, function()
		pFov = 68
		pRoll = 0
		pDofOn = false
		refreshPhotoModeReadout()
	end)
	makeMicroButton(pControls, "HideTravelerBtn", "Viajero", 7, 74, function()
		pHideChar = not pHideChar
		refreshPhotoModeReadout()
	end)
	makeMicroButton(pControls, "ExitPhotoBtn", "[P] Salir", 8, 78, callbacks.onPhotoModeClick)

	return gui
end

function HudController.setGameplayHudEnabled(enabled: boolean): ()
	gameplayHudEnabled = enabled
	if topBarFrame ~= nil then
		topBarFrame.Visible = enabled and not inPhotoMode
	end
	if advanceWorldPill ~= nil then
		advanceWorldPill.Visible = enabled and advanceReadyVisible and not inPhotoMode
	end
end

function HudController.showWorldChapterCard(worldId: string): ()
	if chapterFrame == nil or chapterTitleLabel == nil or chapterEpigraphLabel == nil then
		return
	end
	local cfg = WorldRegistry.getOrDefault(worldId)
	chapterToken += 1
	local myToken = chapterToken

	chapterTitleLabel.Text = string.format("%s · %s", cfg.romanNumeral, string.upper(cfg.title))
	chapterEpigraphLabel.Text = cfg.epigraph
	chapterTitleLabel.TextTransparency = 1
	chapterEpigraphLabel.TextTransparency = 1
	chapterFrame.Visible = true

	local fadeIn = TweenInfo.new(0.95, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
	TweenService:Create(chapterTitleLabel, fadeIn, { TextTransparency = 0.05 }):Play()
	TweenService:Create(chapterEpigraphLabel, fadeIn, { TextTransparency = 0.18 }):Play()

	task.delay(4.6, function()
		if chapterToken ~= myToken or chapterTitleLabel == nil or chapterEpigraphLabel == nil or chapterFrame == nil then
			return
		end
		local fadeOut = TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
		TweenService:Create(chapterTitleLabel, fadeOut, { TextTransparency = 1 }):Play()
		TweenService:Create(chapterEpigraphLabel, fadeOut, { TextTransparency = 1 }):Play()
		task.delay(1.15, function()
			if chapterToken == myToken and chapterFrame ~= nil then
				chapterFrame.Visible = false
			end
		end)
	end)
end

function HudController.setProximityPrompt(visible: boolean, objectName: string?): ()
	if proximityPill == nil then
		return
	end
	if visible and gameplayHudEnabled and not inPhotoMode then
		proximityPill.Text = string.format("[F] Observar de cerca · %s", objectName or "Objeto")
		proximityPill.Visible = true
	else
		proximityPill.Visible = false
	end
end

function HudController.setAdvanceWorldPromptVisible(visible: boolean, nextWorldTitle: string?): ()
	advanceReadyVisible = visible
	if advanceWorldPill == nil then
		return
	end
	if nextWorldTitle ~= nil and string.len(nextWorldTitle) > 0 then
		advanceWorldPill.Text = string.format("[Enter] Avanzar a %s →", nextWorldTitle)
	else
		advanceWorldPill.Text = "[Enter] Avanzar al siguiente mundo →"
	end
	advanceWorldPill.Visible = visible and gameplayHudEnabled and not inPhotoMode
end

function HudController.setPhotoModeActive(active: boolean): ()
	inPhotoMode = active
	if topBarFrame ~= nil then
		topBarFrame.Visible = gameplayHudEnabled and not active
	end
	if proximityPill ~= nil and active then
		proximityPill.Visible = false
	end
	if advanceWorldPill ~= nil then
		advanceWorldPill.Visible = gameplayHudEnabled and advanceReadyVisible and not active
	end
	if helpPanel ~= nil and active then
		helpVisible = false
		helpPanel.Visible = false
	end
	if landmarkFrame ~= nil and active then
		landmarkFrame.Visible = false
	end
	if photoPanel ~= nil then
		photoPanel.Visible = active
		if active then
			pFov = 68
			pRoll = 0
			pDofOn = false
			pHideChar = false
			refreshPhotoModeReadout()
		end
	end
end

function HudController.setMutedState(muted: boolean): ()
	if muteBtnRef ~= nil then
		muteBtnRef.Text = if muted then "[M] Silencio" else "[M] Audio"
	end
end

function HudController.toggleHelp(): boolean
	if inPhotoMode or not gameplayHudEnabled then
		return false
	end
	helpVisible = not helpVisible
	if helpPanel ~= nil then
		helpPanel.Visible = helpVisible
	end
	return helpVisible
end

function HudController.showSubtleNotice(message: string): ()
	if toastLabel == nil or string.len(message) == 0 then
		return
	end
	toastToken += 1
	local myToken = toastToken
	toastLabel.Text = message
	TweenService:Create(toastLabel, TweenInfo.new(0.35, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
		TextTransparency = 0.15,
	}):Play()

	task.delay(2.6, function()
		if toastToken == myToken and toastLabel ~= nil then
			TweenService:Create(toastLabel, TweenInfo.new(0.55, Enum.EasingStyle.Sine, Enum.EasingDirection.In), {
				TextTransparency = 1,
			}):Play()
		end
	end)
end

function HudController.showLandmarkWhisper(zoneTitle: string, zonePoem: string): ()
	if not gameplayHudEnabled or inPhotoMode then
		return
	end
	if landmarkFrame == nil or landmarkTitleLabel == nil or landmarkPoemLabel == nil then
		return
	end
	landmarkToken += 1
	local myToken = landmarkToken

	landmarkTitleLabel.Text = "·  " .. zoneTitle
	landmarkPoemLabel.Text = zonePoem
	landmarkTitleLabel.TextTransparency = 1
	landmarkPoemLabel.TextTransparency = 1
	landmarkFrame.Visible = true

	local fadeIn = TweenInfo.new(0.75, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
	TweenService:Create(landmarkTitleLabel, fadeIn, { TextTransparency = 0.12 }):Play()
	TweenService:Create(landmarkPoemLabel, fadeIn, { TextTransparency = 0.24 }):Play()

	task.delay(4.3, function()
		if landmarkToken ~= myToken or landmarkTitleLabel == nil or landmarkPoemLabel == nil or landmarkFrame == nil then
			return
		end
		local fadeOut = TweenInfo.new(0.95, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
		TweenService:Create(landmarkTitleLabel, fadeOut, { TextTransparency = 1 }):Play()
		TweenService:Create(landmarkPoemLabel, fadeOut, { TextTransparency = 1 }):Play()
		task.delay(1.0, function()
			if landmarkToken == myToken and landmarkFrame ~= nil then
				landmarkFrame.Visible = false
			end
		end)
	end)
end

-- Ejecuta una cortina atmosférica suave (< 1.2s en total) para cambiar de sector sin cortes bruscos.
function HudController.playTransitionCurtain(tintColor: Color3, midAction: () -> (), onDone: () -> ()): ()
	if transitionCurtain == nil then
		midAction()
		onDone()
		return
	end

	transitionCurtain.BackgroundColor3 = Color3.fromHex("#10121a"):Lerp(tintColor, 0.22)
	TweenService:Create(transitionCurtain, TweenInfo.new(0.52, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
		BackgroundTransparency = 0,
	}):Play()

	task.delay(0.55, function()
		midAction()
		if transitionCurtain ~= nil then
			TweenService:Create(transitionCurtain, TweenInfo.new(0.58, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
				BackgroundTransparency = 1,
			}):Play()
		end
		task.delay(0.60, onDone)
	end)
end

function HudController.getScreenGui(): ScreenGui?
	return mainGui
end

return HudController
