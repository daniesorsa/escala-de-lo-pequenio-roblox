--!strict
-- DiscoveryModal.luau
-- Tarjeta poética minimalista durante la inspección táctil en 3D del Objeto Pequeño.
-- Cumple el Pilar 3 ("Quedarse sin Castigo"): ofrece exactamente las opciones
-- "Quedarse un poco más" y "Seguir avanzando".

local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared:WaitForChild("Types"))

local DiscoveryModal = {}

local cardFrame: Frame? = nil
local worldHeaderLabel: TextLabel? = nil
local objectTitleLabel: TextLabel? = nil
local quoteBodyLabel: TextLabel? = nil
local stayButton: TextButton? = nil
local advanceButton: TextButton? = nil
local cardStroke: UIStroke? = nil

local isOpen = false
local onStayCallback: (() -> ())? = nil
local onAdvanceCallback: (() -> ())? = nil

local SANS_FONT = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Medium, Enum.FontStyle.Normal)
local TITLE_FONT = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.SemiBold, Enum.FontStyle.Normal)
local POETIC_FONT = Font.new("rbxasset://fonts/families/Merriweather.json", Enum.FontWeight.Regular, Enum.FontStyle.Italic)

function DiscoveryModal.mount(parentGui: ScreenGui): ()
	local card = Instance.new("Frame")
	card.Name = "PoeticDiscoveryCard"
	card.AnchorPoint = Vector2.new(1, 0.5)
	card.Position = UDim2.new(1, -28, 0.5, 0)
	card.Size = UDim2.fromOffset(386, 304)
	card.BackgroundColor3 = Color3.fromHex("#161922")
	card.BackgroundTransparency = 0.12
	card.Visible = false
	card.ZIndex = 15
	card.Parent = parentGui
	cardFrame = card

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = card

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromHex("#e65a3e")
	stroke.Thickness = 1.4
	stroke.Transparency = 0.35
	stroke.Parent = card
	cardStroke = stroke

	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 26)
	pad.PaddingBottom = UDim.new(0, 24)
	pad.PaddingLeft = UDim.new(0, 28)
	pad.PaddingRight = UDim.new(0, 28)
	pad.Parent = card

	local header = Instance.new("TextLabel")
	header.Name = "WorldHeader"
	header.Size = UDim2.new(1, 0, 0, 18)
	header.BackgroundTransparency = 1
	header.FontFace = SANS_FONT
	header.TextSize = 11
	header.TextXAlignment = Enum.TextXAlignment.Left
	header.TextColor3 = Color3.fromHex("#f2b880")
	header.Text = "MUNDO I · PUERTO DE LAS NUBES"
	header.ZIndex = 16
	header.Parent = card
	worldHeaderLabel = header

	local objTitle = Instance.new("TextLabel")
	objTitle.Name = "ObjectTitle"
	objTitle.Position = UDim2.fromOffset(0, 24)
	objTitle.Size = UDim2.new(1, 0, 0, 30)
	objTitle.BackgroundTransparency = 1
	objTitle.FontFace = TITLE_FONT
	objTitle.TextSize = 21
	objTitle.TextXAlignment = Enum.TextXAlignment.Left
	objTitle.TextColor3 = Color3.fromHex("#faf2e8")
	objTitle.Text = "Frasco de especias"
	objTitle.ZIndex = 16
	objTitle.Parent = card
	objectTitleLabel = objTitle

	local rule = Instance.new("Frame")
	rule.Name = "ThinRule"
	rule.Position = UDim2.fromOffset(0, 62)
	rule.Size = UDim2.new(1, 0, 0, 1)
	rule.BackgroundColor3 = Color3.fromHex("#f2b880")
	rule.BackgroundTransparency = 0.72
	rule.BorderSizePixel = 0
	rule.ZIndex = 16
	rule.Parent = card

	local quote = Instance.new("TextLabel")
	quote.Name = "PoeticQuote"
	quote.Position = UDim2.fromOffset(0, 78)
	quote.Size = UDim2.new(1, 0, 0, 118)
	quote.BackgroundTransparency = 1
	quote.FontFace = POETIC_FONT
	quote.TextSize = 17
	quote.LineHeight = 1.32
	quote.TextWrapped = true
	quote.TextXAlignment = Enum.TextXAlignment.Left
	quote.TextYAlignment = Enum.TextYAlignment.Top
	quote.TextColor3 = Color3.fromHex("#efe0cf")
	quote.Text = ""
	quote.ZIndex = 16
	quote.Parent = card
	quoteBodyLabel = quote

	local orbitHint = Instance.new("TextLabel")
	orbitHint.Name = "OrbitHint"
	orbitHint.Position = UDim2.fromOffset(0, 198)
	orbitHint.Size = UDim2.new(1, 0, 0, 16)
	orbitHint.BackgroundTransparency = 1
	orbitHint.FontFace = SANS_FONT
	orbitHint.TextSize = 11
	orbitHint.TextXAlignment = Enum.TextXAlignment.Left
	orbitHint.TextColor3 = Color3.fromHex("#a69b92")
	orbitHint.Text = "Mantén clic derecho para girar alrededor del objeto"
	orbitHint.ZIndex = 16
	orbitHint.Parent = card

	local btnRow = Instance.new("Frame")
	btnRow.Name = "ActionButtonsRow"
	btnRow.AnchorPoint = Vector2.new(0, 1)
	btnRow.Position = UDim2.fromScale(0, 1)
	btnRow.Size = UDim2.new(1, 0, 0, 42)
	btnRow.BackgroundTransparency = 1
	btnRow.ZIndex = 16
	btnRow.Parent = card

	local stayBtn = Instance.new("TextButton")
	stayBtn.Name = "StayButton"
	stayBtn.Size = UDim2.new(0.48, 0, 1, 0)
	stayBtn.BackgroundColor3 = Color3.fromHex("#252a36")
	stayBtn.BackgroundTransparency = 0.15
	stayBtn.FontFace = SANS_FONT
	stayBtn.TextSize = 13
	stayBtn.TextColor3 = Color3.fromHex("#ebe2d8")
	stayBtn.Text = "Quedarse un poco más"
	stayBtn.ZIndex = 17
	stayBtn.Parent = btnRow
	stayButton = stayBtn

	local stayCorner = Instance.new("UICorner")
	stayCorner.CornerRadius = UDim.new(0, 8)
	stayCorner.Parent = stayBtn

	local stayStroke = Instance.new("UIStroke")
	stayStroke.Color = Color3.fromHex("#8c8279")
	stayStroke.Thickness = 1
	stayStroke.Transparency = 0.45
	stayStroke.Parent = stayBtn

	local advBtn = Instance.new("TextButton")
	advBtn.Name = "AdvanceButton"
	advBtn.AnchorPoint = Vector2.new(1, 0)
	advBtn.Position = UDim2.fromScale(1, 0)
	advBtn.Size = UDim2.new(0.48, 0, 1, 0)
	advBtn.BackgroundColor3 = Color3.fromHex("#e65a3e")
	advBtn.BackgroundTransparency = 0.08
	advBtn.FontFace = SANS_FONT
	advBtn.TextSize = 13
	advBtn.TextColor3 = Color3.fromHex("#fff9f2")
	advBtn.Text = "Seguir avanzando"
	advBtn.ZIndex = 17
	advBtn.Parent = btnRow
	advanceButton = advBtn

	local advCorner = Instance.new("UICorner")
	advCorner.CornerRadius = UDim.new(0, 8)
	advCorner.Parent = advBtn

	stayBtn.Activated:Connect(function()
		if not isOpen then
			return
		end
		local cb = onStayCallback
		DiscoveryModal.hide()
		if cb ~= nil then
			cb()
		end
	end)

	advBtn.Activated:Connect(function()
		if not isOpen then
			return
		end
		local cb = onAdvanceCallback
		DiscoveryModal.hide()
		if cb ~= nil then
			cb()
		end
	end)
end

function DiscoveryModal.show(
	worldConfig: Types.WorldConfig,
	onStay: () -> (),
	onAdvance: () -> ()
): ()
	if cardFrame == nil then
		return
	end

	onStayCallback = onStay
	onAdvanceCallback = onAdvance
	isOpen = true

	if worldHeaderLabel ~= nil then
		worldHeaderLabel.Text = string.format("MUNDO %s · %s", worldConfig.romanNumeral, string.upper(worldConfig.title))
	end
	if objectTitleLabel ~= nil then
		objectTitleLabel.Text = worldConfig.objectName
	end
	if quoteBodyLabel ~= nil then
		quoteBodyLabel.Text = string.format("“%s”", worldConfig.poeticReflection)
	end
	if cardStroke ~= nil then
		cardStroke.Color = worldConfig.accentColor
	end
	if advanceButton ~= nil then
		advanceButton.BackgroundColor3 = worldConfig.accentColor
		if worldConfig.nextWorldId == nil then
			advanceButton.Visible = false
			if stayButton ~= nil then
				stayButton.Size = UDim2.fromScale(1, 1)
				stayButton.Text = "Seguir contemplando el horizonte"
			end
		else
			advanceButton.Visible = true
			if stayButton ~= nil then
				stayButton.Size = UDim2.new(0.48, 0, 1, 0)
				stayButton.Text = "Quedarse un poco más"
			end
		end
	end

	cardFrame.Position = UDim2.new(1, -14, 0.5, 14)
	cardFrame.Visible = true
	TweenService:Create(cardFrame, TweenInfo.new(0.45, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
		Position = UDim2.new(1, -28, 0.5, 0),
	}):Play()
end

function DiscoveryModal.hide(): ()
	isOpen = false
	if cardFrame ~= nil then
		cardFrame.Visible = false
	end
end

function DiscoveryModal.isOpen(): boolean
	return isOpen
end

return DiscoveryModal
