--!strict
-- WorldAtlasModal.luau
-- Selector contemplativo de mundos desbloqueados y preferencia de presencia multijugador
-- (Viajeros Silenciosos compartidos vs. Modo Solitario).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared:WaitForChild("Types"))
local WorldRegistry = require(Shared:WaitForChild("WorldRegistry"))

local WorldAtlasModal = {}

local panelFrame: Frame? = nil
local listContainer: ScrollingFrame? = nil
local soloToggleButton: TextButton? = nil
local isOpen = false

local latestProgress: Types.ProgressData = {
	currentWorldId = WorldRegistry.FIRST_WORLD_ID,
	discoveredWorlds = {},
	epilogueUnlocked = false,
	soloMode = false,
}

local onSelectWorldFn: ((worldId: string) -> ())? = nil
local onToggleSoloFn: ((solo: boolean) -> ())? = nil

local SANS_FONT = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Medium, Enum.FontStyle.Normal)
local SERIF_FONT = Font.new("rbxasset://fonts/families/Merriweather.json", Enum.FontWeight.Regular, Enum.FontStyle.Italic)

local function isUnlockedInProgress(cfg: Types.WorldConfig, prog: Types.ProgressData): boolean
	if cfg.order == 1 then
		return true
	end
	if prog.currentWorldId == cfg.id or prog.discoveredWorlds[cfg.id] == true then
		return true
	end
	local prevId = string.format("World%02d", cfg.order - 1)
	if prog.discoveredWorlds[prevId] == true then
		return true
	end
	if cfg.id == WorldRegistry.EPILOGUE_WORLD_ID and prog.epilogueUnlocked then
		return true
	end
	return false
end

local function rebuildEntries(): ()
	if listContainer == nil then
		return
	end
	for _, child in ipairs(listContainer:GetChildren()) do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end

	for _, cfg in ipairs(WorldRegistry.getAllOrdered()) do
		local unlocked = isUnlockedInProgress(cfg, latestProgress)
		local discovered = latestProgress.discoveredWorlds[cfg.id] == true
		local isCurrent = latestProgress.currentWorldId == cfg.id

		local row = Instance.new("TextButton")
		row.Name = "AtlasRow_" .. cfg.id
		row.Size = UDim2.new(1, -8, 0, 54)
		row.LayoutOrder = cfg.order
		row.AutoButtonColor = unlocked
		row.BackgroundColor3 = if isCurrent
			then Color3.fromHex("#2c2529")
			elseif unlocked then Color3.fromHex("#1e222d")
			else Color3.fromHex("#151820")
		row.BackgroundTransparency = if unlocked then 0.12 else 0.45
		row.Text = ""
		row.ZIndex = 22
		row.Parent = listContainer

		local rowCorner = Instance.new("UICorner")
		rowCorner.CornerRadius = UDim.new(0, 8)
		rowCorner.Parent = row

		local stroke = Instance.new("UIStroke")
		stroke.Color = if isCurrent then cfg.accentColor else Color3.fromHex("#4a4f5e")
		stroke.Thickness = if isCurrent then 1.4 else 1
		stroke.Transparency = if unlocked then 0.35 else 0.75
		stroke.Parent = row

		local title = Instance.new("TextLabel")
		title.Position = UDim2.fromOffset(14, 7)
		title.Size = UDim2.new(1, -120, 0, 20)
		title.BackgroundTransparency = 1
		title.FontFace = SANS_FONT
		title.TextSize = 14
		title.TextXAlignment = Enum.TextXAlignment.Left
		title.TextColor3 = if unlocked then Color3.fromHex("#f5ece2") else Color3.fromHex("#6f7482")
		title.Text = string.format("%s · %s", cfg.romanNumeral, cfg.title)
		title.ZIndex = 23
		title.Parent = row

		local sub = Instance.new("TextLabel")
		sub.Position = UDim2.fromOffset(14, 28)
		sub.Size = UDim2.new(1, -120, 0, 18)
		sub.BackgroundTransparency = 1
		sub.FontFace = SERIF_FONT
		sub.TextSize = 12
		sub.TextXAlignment = Enum.TextXAlignment.Left
		sub.TextColor3 = if discovered then Color3.fromHex("#e8be94") else Color3.fromHex("#808594")
		sub.Text = if discovered then cfg.objectName else (if unlocked then "Aún por descubrir" else "Horizonte cerrado")
		sub.ZIndex = 23
		sub.Parent = row

		local badge = Instance.new("TextLabel")
		badge.AnchorPoint = Vector2.new(1, 0.5)
		badge.Position = UDim2.new(1, -14, 0.5, 0)
		badge.Size = UDim2.fromOffset(92, 22)
		badge.BackgroundTransparency = 1
		badge.FontFace = SANS_FONT
		badge.TextSize = 11
		badge.TextXAlignment = Enum.TextXAlignment.Right
		badge.TextColor3 = if isCurrent then cfg.accentColor else Color3.fromHex("#b8b0a6")
		badge.Text = if isCurrent then "Aquí ahora" elseif unlocked then "Viajar →" else "—"
		badge.ZIndex = 23
		badge.Parent = row

		if unlocked and not isCurrent then
			row.Activated:Connect(function()
				WorldAtlasModal.setOpen(false)
				if onSelectWorldFn ~= nil then
					onSelectWorldFn(cfg.id)
				end
			end)
		end
	end

	if soloToggleButton ~= nil then
		soloToggleButton.Text = if latestProgress.soloMode
			then "Presencia: Modo Solitario (otros viajeros ocultos)"
			else "Presencia: Viajeros Silenciosos (compartido)"
	end
end

function WorldAtlasModal.mount(
	parentGui: ScreenGui,
	onSelectWorld: (worldId: string) -> (),
	onToggleSolo: (solo: boolean) -> ()
): ()
	onSelectWorldFn = onSelectWorld
	onToggleSoloFn = onToggleSolo

	local panel = Instance.new("Frame")
	panel.Name = "WorldAtlasModal"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromOffset(520, 470)
	panel.BackgroundColor3 = Color3.fromHex("#141720")
	panel.BackgroundTransparency = 0.08
	panel.Visible = false
	panel.ZIndex = 21
	panel.Parent = parentGui
	panelFrame = panel

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = panel

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromHex("#c98c63")
	stroke.Thickness = 1.2
	stroke.Transparency = 0.35
	stroke.Parent = panel

	local header = Instance.new("TextLabel")
	header.Position = UDim2.fromOffset(24, 18)
	header.Size = UDim2.new(1, -90, 0, 26)
	header.BackgroundTransparency = 1
	header.FontFace = SANS_FONT
	header.TextSize = 17
	header.TextXAlignment = Enum.TextXAlignment.Left
	header.TextColor3 = Color3.fromHex("#faf0e4")
	header.Text = "Atlas de los Mundos"
	header.ZIndex = 22
	header.Parent = panel

	local closeBtn = Instance.new("TextButton")
	closeBtn.AnchorPoint = Vector2.new(1, 0)
	closeBtn.Position = UDim2.new(1, -18, 0, 16)
	closeBtn.Size = UDim2.fromOffset(68, 28)
	closeBtn.BackgroundColor3 = Color3.fromHex("#252a36")
	closeBtn.FontFace = SANS_FONT
	closeBtn.TextSize = 12
	closeBtn.TextColor3 = Color3.fromHex("#e6ddd3")
	closeBtn.Text = "Cerrar"
	closeBtn.ZIndex = 22
	closeBtn.Parent = panel
	local closeCorner = Instance.new("UICorner")
	closeCorner.CornerRadius = UDim.new(0, 6)
	closeCorner.Parent = closeBtn

	closeBtn.Activated:Connect(function()
		WorldAtlasModal.setOpen(false)
	end)

	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "WorldsList"
	scroll.Position = UDim2.fromOffset(22, 56)
	scroll.Size = UDim2.new(1, -44, 1, -118)
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 4
	scroll.ScrollBarImageColor3 = Color3.fromHex("#c98c63")
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.CanvasSize = UDim2.fromOffset(0, 0)
	scroll.ZIndex = 22
	scroll.Parent = panel
	listContainer = scroll

	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = scroll

	local soloBtn = Instance.new("TextButton")
	soloBtn.Name = "SoloModeToggle"
	soloBtn.AnchorPoint = Vector2.new(0.5, 1)
	soloBtn.Position = UDim2.new(0.5, 0, 1, -16)
	soloBtn.Size = UDim2.new(1, -44, 0, 36)
	soloBtn.BackgroundColor3 = Color3.fromHex("#222733")
	soloBtn.FontFace = SANS_FONT
	soloBtn.TextSize = 12
	soloBtn.TextColor3 = Color3.fromHex("#ebd8c5")
	soloBtn.Text = "Presencia: Viajeros Silenciosos (compartido)"
	soloBtn.ZIndex = 22
	soloBtn.Parent = panel
	soloToggleButton = soloBtn
	local soloCorner = Instance.new("UICorner")
	soloCorner.CornerRadius = UDim.new(0, 8)
	soloCorner.Parent = soloBtn

	soloBtn.Activated:Connect(function()
		local nextSolo = not latestProgress.soloMode
		latestProgress.soloMode = nextSolo
		rebuildEntries()
		if onToggleSoloFn ~= nil then
			onToggleSoloFn(nextSolo)
		end
	end)
end

function WorldAtlasModal.updateProgress(progress: Types.ProgressData): ()
	latestProgress = progress
	if isOpen then
		rebuildEntries()
	end
end

function WorldAtlasModal.setOpen(open: boolean): ()
	isOpen = open
	if panelFrame ~= nil then
		if open then
			rebuildEntries()
		end
		panelFrame.Visible = open
	end
end

function WorldAtlasModal.toggle(): boolean
	WorldAtlasModal.setOpen(not isOpen)
	return isOpen
end

function WorldAtlasModal.isOpen(): boolean
	return isOpen
end

return WorldAtlasModal
