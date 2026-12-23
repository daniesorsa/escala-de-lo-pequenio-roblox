--!strict
-- TitleScreen.luau
-- Pantalla de título atmosférica y minimalista sobre el tour panorámico en vivo del Mundo 1.

local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared:WaitForChild("Types"))
local WorldRegistry = require(Shared:WaitForChild("WorldRegistry"))

local TitleScreen = {}

local screenGui: ScreenGui? = nil
local containerFrame: Frame? = nil
local startButton: TextButton? = nil
local subtitleWorldHint: TextLabel? = nil
local dismissed = false

local TITLE_FONT = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Light, Enum.FontStyle.Normal)
local SUBTITLE_FONT = Font.new("rbxasset://fonts/families/Merriweather.json", Enum.FontWeight.Regular, Enum.FontStyle.Italic)
local BUTTON_FONT = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Medium, Enum.FontStyle.Normal)

function TitleScreen.mount(playerGui: PlayerGui, onBeginJourney: () -> ()): ()
	local gui = Instance.new("ScreenGui")
	gui.Name = "EscalaTitleScreen"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 30
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = playerGui
	screenGui = gui

	local root = Instance.new("Frame")
	root.Name = "TitleOverlay"
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundColor3 = Color3.fromHex("#12131a")
	root.BackgroundTransparency = 0.62
	root.BorderSizePixel = 0
	root.Parent = gui
	containerFrame = root

	local vignette = Instance.new("UIGradient")
	vignette.Rotation = 90
	vignette.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.35),
		NumberSequenceKeypoint.new(0.45, 0.78),
		NumberSequenceKeypoint.new(1, 0.18),
	})
	vignette.Parent = root

	local contentBox = Instance.new("Frame")
	contentBox.Name = "TypographyBlock"
	contentBox.AnchorPoint = Vector2.new(0, 1)
	contentBox.Position = UDim2.new(0, 72, 1, -76)
	contentBox.Size = UDim2.fromOffset(640, 250)
	contentBox.BackgroundTransparency = 1
	contentBox.Parent = root

	local overline = Instance.new("TextLabel")
	overline.Name = "Overline"
	overline.Position = UDim2.fromOffset(2, 0)
	overline.Size = UDim2.new(1, 0, 0, 20)
	overline.BackgroundTransparency = 1
	overline.FontFace = BUTTON_FONT
	overline.TextSize = 12
	overline.TextXAlignment = Enum.TextXAlignment.Left
	overline.TextColor3 = Color3.fromHex("#f2b880")
	overline.TextTransparency = 0.25
	overline.Text = "UNA EXPLORACIÓN CONTEMPLATIVA EN OCHO MUNDOS"
	overline.Parent = contentBox

	local mainTitle = Instance.new("TextLabel")
	mainTitle.Name = "MainTitle"
	mainTitle.Position = UDim2.fromOffset(0, 26)
	mainTitle.Size = UDim2.new(1, 0, 0, 56)
	mainTitle.BackgroundTransparency = 1
	mainTitle.FontFace = TITLE_FONT
	mainTitle.TextSize = 44
	mainTitle.TextXAlignment = Enum.TextXAlignment.Left
	mainTitle.TextColor3 = Color3.fromHex("#faf0e4")
	mainTitle.Text = "ESCALA DE LO PEQUEÑO"
	mainTitle.Parent = contentBox

	local accentLine = Instance.new("Frame")
	accentLine.Name = "Divider"
	accentLine.Position = UDim2.fromOffset(2, 88)
	accentLine.Size = UDim2.fromOffset(92, 2)
	accentLine.BackgroundColor3 = Color3.fromHex("#e65a3e")
	accentLine.BorderSizePixel = 0
	accentLine.Parent = contentBox

	local subTitle = Instance.new("TextLabel")
	subTitle.Name = "Subtitle"
	subTitle.Position = UDim2.fromOffset(2, 100)
	subTitle.Size = UDim2.new(1, 0, 0, 30)
	subTitle.BackgroundTransparency = 1
	subTitle.FontFace = SUBTITLE_FONT
	subTitle.TextSize = 21
	subTitle.TextXAlignment = Enum.TextXAlignment.Left
	subTitle.TextColor3 = Color3.fromHex("#e8cdb5")
	subTitle.Text = "Lo que trajimos a la mesa"
	subTitle.Parent = contentBox

	local worldHint = Instance.new("TextLabel")
	worldHint.Name = "SavedWorldHint"
	worldHint.Position = UDim2.fromOffset(2, 136)
	worldHint.Size = UDim2.new(1, 0, 0, 20)
	worldHint.BackgroundTransparency = 1
	worldHint.FontFace = BUTTON_FONT
	worldHint.TextSize = 13
	worldHint.TextXAlignment = Enum.TextXAlignment.Left
	worldHint.TextColor3 = Color3.fromHex("#c9b39f")
	worldHint.TextTransparency = 0.25
	worldHint.Text = "Mundo I · Puerto de las Nubes"
	worldHint.Parent = contentBox
	subtitleWorldHint = worldHint

	local btn = Instance.new("TextButton")
	btn.Name = "BeginJourneyButton"
	btn.Position = UDim2.fromOffset(0, 178)
	btn.Size = UDim2.fromOffset(248, 48)
	btn.BackgroundColor3 = Color3.fromHex("#e65a3e")
	btn.BackgroundTransparency = 0.12
	btn.AutoButtonColor = false
	btn.FontFace = BUTTON_FONT
	btn.TextSize = 15
	btn.TextColor3 = Color3.fromHex("#fff8f0")
	btn.Text = "Comenzar el viaje"
	btn.Parent = contentBox
	startButton = btn

	local btnCorner = Instance.new("UICorner")
	btnCorner.CornerRadius = UDim.new(0, 8)
	btnCorner.Parent = btn

	local btnStroke = Instance.new("UIStroke")
	btnStroke.Color = Color3.fromHex("#ffd1b3")
	btnStroke.Thickness = 1
	btnStroke.Transparency = 0.45
	btnStroke.Parent = btn

	btn.MouseEnter:Connect(function()
		TweenService:Create(btn, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			BackgroundTransparency = 0,
			BackgroundColor3 = Color3.fromHex("#f0684d"),
		}):Play()
	end)

	btn.MouseLeave:Connect(function()
		TweenService:Create(btn, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			BackgroundTransparency = 0.12,
			BackgroundColor3 = Color3.fromHex("#e65a3e"),
		}):Play()
	end)

	btn.Activated:Connect(function()
		if dismissed then
			return
		end
		dismissed = true
		TitleScreen.fadeOutAndDestroy(onBeginJourney)
	end)
end

function TitleScreen.updateProgressPreview(progress: Types.ProgressData): ()
	local cfg = WorldRegistry.getOrDefault(progress.currentWorldId)
	if subtitleWorldHint ~= nil then
		subtitleWorldHint.Text = string.format("Mundo %s · %s", cfg.romanNumeral, cfg.title)
	end
	if startButton ~= nil then
		local anyDiscovered = next(progress.discoveredWorlds) ~= nil
		if anyDiscovered or cfg.order > 1 then
			startButton.Text = "Continuar el viaje"
		else
			startButton.Text = "Comenzar el viaje"
		end
	end
end

function TitleScreen.isOpen(): boolean
	return not dismissed
end

function TitleScreen.fadeOutAndDestroy(onComplete: () -> ()): ()
	local gui = screenGui
	local root = containerFrame
	if gui == nil or root == nil then
		onComplete()
		return
	end

	for _, desc in ipairs(root:GetDescendants()) do
		if desc:IsA("TextLabel") or desc:IsA("TextButton") then
			TweenService:Create(desc, TweenInfo.new(0.75, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
				TextTransparency = 1,
				BackgroundTransparency = 1,
			}):Play()
		elseif desc:IsA("Frame") then
			TweenService:Create(desc, TweenInfo.new(0.75, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
				BackgroundTransparency = 1,
			}):Play()
		elseif desc:IsA("UIStroke") then
			TweenService:Create(desc, TweenInfo.new(0.75, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
				Transparency = 1,
			}):Play()
		end
	end

	TweenService:Create(root, TweenInfo.new(0.95, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
		BackgroundTransparency = 1,
	}):Play()

	task.delay(0.85, function()
		if gui.Parent ~= nil then
			gui:Destroy()
		end
		onComplete()
	end)
end

return TitleScreen
