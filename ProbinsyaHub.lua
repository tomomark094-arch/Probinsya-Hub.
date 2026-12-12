--========================================
--          PROBINSYA HUB  v2
--   LocalScript -> place inside a ScreenGui
--   RightShift = show / hide menu
--========================================

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local ProximityPromptService = game:GetService("ProximityPromptService")

local player = Players.LocalPlayer
local gui = script.Parent
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

--========================================
-- CONFIG / STATE
--========================================

local C = {
	Bg     = Color3.fromRGB(20, 15, 32),
	Panel  = Color3.fromRGB(35, 26, 52),
	Raised = Color3.fromRGB(50, 38, 72),
	Accent = Color3.fromRGB(155, 89, 255),
	Text   = Color3.fromRGB(255, 255, 255),
	Sub    = Color3.fromRGB(165, 150, 190),
	Off    = Color3.fromRGB(75, 65, 95),
}

local CATEGORIES = { "Wood", "Stone", "Iron", "Other" }
local CATEGORY_COLOR = {
	Wood  = Color3.fromRGB(166, 106, 60),
	Stone = Color3.fromRGB(150, 150, 160),
	Iron  = Color3.fromRGB(205, 210, 220),
	Other = C.Accent,
}

local MAX_ESP = 30          -- Roblox only renders ~31 Highlights at once
local REFRESH_RATE = 0.2    -- seconds between scans

local State = {
	Finder = true,
	Distance = 500,
	Filters = { Wood = true, Stone = true, Iron = true, Other = true },
	Speed = false,
	SpeedValue = 30,
	Instant = false,
}

local ResourcesFolder = workspace:FindFirstChild("Resources")

--========================================
-- UI HELPERS
--========================================

local Left, Right = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
local order = 0

local function New(class, props, parent)
	local obj = Instance.new(class)
	for k, v in pairs(props) do obj[k] = v end
	obj.Parent = parent
	return obj
end

local function Round(obj, radius)
	New("UICorner", { CornerRadius = UDim.new(0, radius) }, obj)
end

local function Label(props, parent)
	props.BackgroundTransparency = 1
	props.Font = props.Font or Enum.Font.Gotham
	props.TextColor3 = props.TextColor3 or C.Text
	props.TextSize = props.TextSize or 13
	return New("TextLabel", props, parent)
end

local function Switch(parent, text, default, callback)
	order += 1
	local state = default
	local row = New("TextButton", {
		Size = UDim2.new(1, 0, 0, 38), BackgroundColor3 = C.Panel,
		Text = "", AutoButtonColor = false, LayoutOrder = order,
	}, parent)
	Round(row, 8)
	Label({ Text = text, Size = UDim2.new(1, -70, 1, 0), Position = UDim2.fromOffset(12, 0), TextXAlignment = Left }, row)

	local track = New("Frame", {
		Size = UDim2.fromOffset(40, 20), Position = UDim2.new(1, -52, 0.5, -10),
		BackgroundColor3 = C.Off, BorderSizePixel = 0,
	}, row)
	Round(track, 10)
	local knob = New("Frame", {
		Size = UDim2.fromOffset(14, 14), Position = UDim2.fromOffset(3, 3),
		BackgroundColor3 = C.Text, BorderSizePixel = 0,
	}, track)
	Round(knob, 7)

	local function render(animate)
		local info = TweenInfo.new(animate and 0.15 or 0)
		TweenService:Create(track, info, { BackgroundColor3 = state and C.Accent or C.Off }):Play()
		TweenService:Create(knob, info, { Position = UDim2.fromOffset(state and 23 or 3, 3) }):Play()
	end
	render(false)

	local function set(value)
		state = value
		render(true)
		callback(state)
	end
	row.MouseButton1Click:Connect(function() set(not state) end)
	return row, set
end

local function Slider(parent, title, min, max, default, callback)
	order += 1
	local frame = New("Frame", { Size = UDim2.new(1, 0, 0, 54), BackgroundColor3 = C.Panel, LayoutOrder = order }, parent)
	Round(frame, 8)
	Label({ Text = title, Size = UDim2.new(0.5, 0, 0, 18), Position = UDim2.fromOffset(12, 7), TextXAlignment = Left }, frame)
	local valueLabel = Label({
		Size = UDim2.new(0.5, -12, 0, 18), Position = UDim2.new(0.5, 0, 0, 7),
		TextXAlignment = Right, Font = Enum.Font.GothamBold, TextColor3 = C.Accent,
	}, frame)

	local bar = New("Frame", {
		Size = UDim2.new(1, -24, 0, 6), Position = UDim2.fromOffset(12, 36),
		BackgroundColor3 = C.Off, BorderSizePixel = 0,
	}, frame)
	Round(bar, 3)
	local fill = New("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.Accent, BorderSizePixel = 0 }, bar)
	Round(fill, 3)
	local hit = New("TextButton", {
		Size = UDim2.new(1, -24, 0, 24), Position = UDim2.fromOffset(12, 27),
		BackgroundTransparency = 1, Text = "",
	}, frame)

	local function set(value, silent)
		value = math.clamp(math.floor(value + 0.5), min, max)
		fill.Size = UDim2.fromScale((value - min) / (max - min), 1)
		valueLabel.Text = tostring(value)
		if not silent then callback(value) end
	end
	set(default, true)

	local dragging = false
	local function fromInput(input)
		local alpha = math.clamp((input.Position.X - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
		set(min + (max - min) * alpha)
	end
	hit.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			fromInput(input)
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			fromInput(input)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)
	return set
end

--========================================
-- WINDOW
--========================================

local WIDTH, HEIGHT, HEADER_H = 340, 420, 42

local Main = New("Frame", {
	Name = "Main", Size = UDim2.fromOffset(WIDTH, HEIGHT),
	Position = UDim2.new(0.5, -WIDTH / 2, 0.5, -HEIGHT / 2),
	BackgroundColor3 = C.Bg, BorderSizePixel = 0, ClipsDescendants = true,
}, gui)
Round(Main, 12)
New("UIStroke", { Color = C.Accent, Thickness = 1.5 }, Main)

local Header = New("Frame", { Size = UDim2.new(1, 0, 0, HEADER_H), BackgroundTransparency = 1 }, Main)
Label({
	Text = "PROBINSYA HUB", Size = UDim2.new(1, -90, 1, 0), Position = UDim2.fromOffset(14, 0),
	Font = Enum.Font.GothamBold, TextSize = 15, TextXAlignment = Left,
}, Header)
New("Frame", { Size = UDim2.new(1, 0, 0, 1), Position = UDim2.new(0, 0, 1, -1), BackgroundColor3 = C.Panel, BorderSizePixel = 0 }, Header)

local function HeaderButton(text, offsetX)
	local b = New("TextButton", {
		Size = UDim2.fromOffset(26, 26), Position = UDim2.new(1, offsetX, 0.5, -13),
		BackgroundColor3 = C.Panel, Text = text, TextColor3 = C.Text,
		Font = Enum.Font.GothamBold, TextSize = 16, AutoButtonColor = true,
	}, Header)
	Round(b, 6)
	return b
end
local MinButton = HeaderButton("–", -66)
local CloseButton = HeaderButton("×", -36)

local Body = New("Frame", { Size = UDim2.new(1, 0, 1, -HEADER_H), Position = UDim2.fromOffset(0, HEADER_H), BackgroundTransparency = 1 }, Main)

-- Tabs
local TabBar = New("Frame", { Size = UDim2.new(1, -24, 0, 30), Position = UDim2.fromOffset(12, 6), BackgroundTransparency = 1 }, Body)
New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, TabBar)

local PageHolder = New("Frame", { Size = UDim2.new(1, -24, 1, -56), Position = UDim2.fromOffset(12, 44), BackgroundTransparency = 1 }, Body)

local Pages, TabButtons = {}, {}

local function SelectTab(name)
	for n, page in pairs(Pages) do page.Visible = (n == name) end
	for n, button in pairs(TabButtons) do
		local active = (n == name)
		button.BackgroundColor3 = active and C.Accent or C.Panel
		button.TextColor3 = active and C.Text or C.Sub
	end
end

local function CreateTab(name, layoutOrder, useList)
	local button = New("TextButton", {
		Size = UDim2.new(1 / 3, -4, 1, 0), BackgroundColor3 = C.Panel, Text = name:upper(),
		TextColor3 = C.Sub, Font = Enum.Font.GothamBold, TextSize = 12,
		AutoButtonColor = false, LayoutOrder = layoutOrder,
	}, TabBar)
	Round(button, 8)

	local page = New("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false }, PageHolder)
	if useList then
		New("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, page)
	end

	Pages[name], TabButtons[name] = page, button
	button.MouseButton1Click:Connect(function() SelectTab(name) end)
	return page
end

local FinderPage = CreateTab("Finder", 1, false)
local PlayerPage = CreateTab("Player", 2, true)
local MiscPage   = CreateTab("Misc", 3, true)

--========================================
-- FINDER TAB
--========================================

local Tracked = {}      -- [resource] = { hl, bb, tag, entry, dist, last }
local Chips = {}
local Refresh           -- forward declaration

local _, setFinder = Switch(FinderPage, "Item finder", State.Finder, function(v)
	State.Finder = v
	Refresh()
end)
_.Position = UDim2.fromOffset(0, 0)

-- distance row
local DistRow = New("Frame", { Size = UDim2.new(1, 0, 0, 34), Position = UDim2.fromOffset(0, 46), BackgroundColor3 = C.Panel }, FinderPage)
Round(DistRow, 8)
Label({ Text = "Detection range (studs)", Size = UDim2.new(1, -100, 1, 0), Position = UDim2.fromOffset(12, 0), TextXAlignment = Left }, DistRow)
local DistBox = New("TextBox", {
	Size = UDim2.fromOffset(76, 24), Position = UDim2.new(1, -88, 0.5, -12),
	BackgroundColor3 = C.Raised, Text = tostring(State.Distance), TextColor3 = C.Text,
	Font = Enum.Font.GothamBold, TextSize = 13, ClearTextOnFocus = false,
}, DistRow)
Round(DistBox, 6)
DistBox.FocusLost:Connect(function()
	local value = tonumber(DistBox.Text)
	if value then State.Distance = math.clamp(math.floor(value), 10, 5000) end
	DistBox.Text = tostring(State.Distance)
	Refresh()
end)

-- category chips
local ChipRow = New("Frame", { Size = UDim2.new(1, 0, 0, 30), Position = UDim2.fromOffset(0, 88), BackgroundTransparency = 1 }, FinderPage)
New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, ChipRow)

for i, cat in ipairs(CATEGORIES) do
	local chip = New("TextButton", {
		Size = UDim2.new(0.25, -5, 1, 0), BackgroundColor3 = C.Accent, Text = cat,
		TextColor3 = C.Text, Font = Enum.Font.GothamBold, TextSize = 12,
		AutoButtonColor = false, LayoutOrder = i,
	}, ChipRow)
	Round(chip, 8)
	Chips[cat] = chip
	chip.MouseButton1Click:Connect(function()
		State.Filters[cat] = not State.Filters[cat]
		Refresh()
	end)
end

-- list
local ListTitle = Label({
	Text = "NEARBY", Size = UDim2.new(1, 0, 0, 20), Position = UDim2.fromOffset(0, 126),
	Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = C.Accent, TextXAlignment = Left,
}, FinderPage)

local List = New("ScrollingFrame", {
	Size = UDim2.new(1, 0, 1, -150), Position = UDim2.fromOffset(0, 148),
	BackgroundColor3 = C.Panel, BorderSizePixel = 0, ScrollBarThickness = 3,
	CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
}, FinderPage)
Round(List, 8)
New("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, List)
New("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4) }, List)

--========================================
-- FINDER LOGIC
--========================================

local function Categorize(name)
	name = name:lower()
	if name:find("wood") then return "Wood" end
	if name:find("stone") then return "Stone" end
	if name:find("iron") then return "Iron" end
	return "Other"
end

local function GetPosition(resource)
	if resource:IsA("BasePart") then
		return resource.Position
	elseif resource:IsA("Model") then
		return resource:GetPivot().Position
	end
	return nil
end

local function GetAdornee(resource)
	if resource:IsA("BasePart") then return resource end
	if resource:IsA("Model") then
		return resource.PrimaryPart or resource:FindFirstChildWhichIsA("BasePart", true)
	end
	return nil
end

local function GetRoot()
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart")
end

local function Track(resource, category)
	local color = CATEGORY_COLOR[category]
	local rec = {}

	rec.hl = New("Highlight", {
		Name = "HubHighlight", FillColor = color, OutlineColor = color,
		FillTransparency = 0.7, DepthMode = Enum.HighlightDepthMode.AlwaysOnTop, Adornee = resource,
	}, gui)

	local adornee = GetAdornee(resource)
	if adornee then
		rec.bb = New("BillboardGui", {
			Name = "HubLabel", Adornee = adornee, Size = UDim2.fromOffset(120, 34),
			StudsOffset = Vector3.new(0, 3, 0), AlwaysOnTop = true,
		}, gui)
		rec.tag = Label({
			Size = UDim2.fromScale(1, 1), BackgroundTransparency = 0.2, BackgroundColor3 = C.Bg,
			Font = Enum.Font.GothamBold, TextSize = 12, TextWrapped = true,
		}, rec.bb)
		Round(rec.tag, 6)
		New("UIStroke", { Color = color, Thickness = 1 }, rec.tag)
	end

	order += 1
	rec.entry = New("Frame", { Size = UDim2.new(1, -6, 0, 26), BackgroundColor3 = C.Raised, BorderSizePixel = 0 }, List)
	Round(rec.entry, 6)
	local dot = New("Frame", { Size = UDim2.fromOffset(8, 8), Position = UDim2.new(0, 8, 0.5, -4), BackgroundColor3 = color, BorderSizePixel = 0 }, rec.entry)
	Round(dot, 4)
	Label({
		Text = resource.Name, Size = UDim2.new(1, -96, 1, 0), Position = UDim2.fromOffset(22, 0),
		TextXAlignment = Left, TextTruncate = Enum.TextTruncate.AtEnd, TextSize = 12,
	}, rec.entry)
	rec.dist = Label({
		Size = UDim2.fromOffset(64, 26), Position = UDim2.new(1, -70, 0, 0),
		TextXAlignment = Right, TextColor3 = C.Sub, TextSize = 12,
	}, rec.entry)

	Tracked[resource] = rec
	return rec
end

local function Untrack(resource)
	local rec = Tracked[resource]
	if not rec then return end
	rec.hl:Destroy()
	if rec.bb then rec.bb:Destroy() end
	rec.entry:Destroy()
	Tracked[resource] = nil
end

local function UpdateChips(counts)
	for _, cat in ipairs(CATEGORIES) do
		local chip, enabled = Chips[cat], State.Filters[cat]
		chip.Text = (enabled and State.Finder) and (cat .. " " .. counts[cat]) or cat
		chip.BackgroundColor3 = enabled and C.Accent or C.Panel
		chip.TextColor3 = enabled and C.Text or C.Sub
	end
end

function Refresh()
	if not ResourcesFolder or not ResourcesFolder.Parent then
		ResourcesFolder = workspace:FindFirstChild("Resources")
	end
	if not ResourcesFolder then
		ListTitle.Text = "RESOURCES FOLDER NOT FOUND"
		for resource in pairs(Tracked) do Untrack(resource) end
		return
	end

	local root = GetRoot()
	if not root then return end

	local counts = { Wood = 0, Stone = 0, Iron = 0, Other = 0 }
	local found = {}

	if State.Finder then
		local origin = root.Position
		for _, resource in ipairs(ResourcesFolder:GetChildren()) do
			local position = GetPosition(resource)
			if position then
				local category = Categorize(resource.Name)
				local distance = (origin - position).Magnitude
				if State.Filters[category] and distance <= State.Distance then
					counts[category] += 1
					found[#found + 1] = { resource = resource, distance = distance, category = category }
				end
			end
		end
		table.sort(found, function(a, b) return a.distance < b.distance end)
	end

	local keep = {}
	for i = 1, math.min(#found, MAX_ESP) do
		local f = found[i]
		local rec = Tracked[f.resource] or Track(f.resource, f.category)
		keep[f.resource] = true

		local d = math.floor(f.distance)
		if rec.last ~= d then
			rec.last = d
			rec.dist.Text = d .. " studs"
			rec.entry.LayoutOrder = d
			if rec.tag then rec.tag.Text = f.resource.Name .. "\n" .. d .. " studs" end
		end
	end

	for resource in pairs(Tracked) do
		if not keep[resource] then Untrack(resource) end
	end

	ListTitle.Text = "NEARBY (" .. #found .. ")" .. (#found > MAX_ESP and ("  •  showing closest " .. MAX_ESP) or "")
	UpdateChips(counts)
end

task.spawn(function()
	while gui.Parent do
		local ok, err = pcall(Refresh)
		if not ok then warn("[Probinsya Hub] " .. tostring(err)) end
		task.wait(REFRESH_RATE)
	end
end)

--========================================
-- PLAYER TAB (SPEED)
--========================================

local Humanoid, DefaultSpeed, SpeedConnection = nil, 16, nil

local function ApplySpeed()
	if Humanoid and Humanoid.Parent then
		Humanoid.WalkSpeed = State.Speed and State.SpeedValue or DefaultSpeed
	end
end

local function HookCharacter(character)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if not humanoid then return end

	Humanoid = humanoid
	DefaultSpeed = humanoid.WalkSpeed
	if SpeedConnection then SpeedConnection:Disconnect() end

	-- re-apply if the game resets WalkSpeed while speed is enabled
	SpeedConnection = humanoid:GetPropertyChangedSignal("WalkSpeed"):Connect(function()
		if State.Speed and humanoid.WalkSpeed ~= State.SpeedValue then
			humanoid.WalkSpeed = State.SpeedValue
		end
	end)
	ApplySpeed()
end

local _, setSpeedEnabled = Switch(PlayerPage, "Speed boost", State.Speed, function(v)
	State.Speed = v
	ApplySpeed()
end)

local setSpeedSlider = Slider(PlayerPage, "Walk speed", 16, 100, State.SpeedValue, function(v)
	State.SpeedValue = v
	ApplySpeed()
end)

order += 1
local ResetButton = New("TextButton", {
	Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = C.Panel, Text = "RESET SPEED",
	TextColor3 = C.Text, Font = Enum.Font.GothamBold, TextSize = 12, LayoutOrder = order,
}, PlayerPage)
Round(ResetButton, 8)
ResetButton.MouseButton1Click:Connect(function()
	setSpeedSlider(30)
	setSpeedEnabled(false)
end)

player.CharacterAdded:Connect(HookCharacter)
if player.Character then task.spawn(HookCharacter, player.Character) end

--========================================
-- MISC TAB (INSTANT PROMPTS)
--========================================

local OriginalHold = setmetatable({}, { __mode = "k" })

local function SetPrompt(prompt, instant)
	if instant then
		if OriginalHold[prompt] == nil then OriginalHold[prompt] = prompt.HoldDuration end
		prompt.HoldDuration = 0
	elseif OriginalHold[prompt] ~= nil then
		prompt.HoldDuration = OriginalHold[prompt]
		OriginalHold[prompt] = nil
	end
end

Switch(MiscPage, "Instant prompts", State.Instant, function(v)
	State.Instant = v
	if v then
		for _, object in ipairs(workspace:GetDescendants()) do
			if object:IsA("ProximityPrompt") then SetPrompt(object, true) end
		end
	else
		for prompt in pairs(OriginalHold) do SetPrompt(prompt, false) end
	end
end)

-- covers prompts that load in after the toggle was switched on
ProximityPromptService.PromptShown:Connect(function(prompt)
	if State.Instant then SetPrompt(prompt, true) end
end)

order += 1
Label({
	Text = "RightShift  -  show / hide menu", Size = UDim2.new(1, 0, 0, 24),
	TextColor3 = C.Sub, TextSize = 12, LayoutOrder = order,
}, MiscPage)

--========================================
-- WINDOW BEHAVIOUR
--========================================

local minimized = false
MinButton.MouseButton1Click:Connect(function()
	minimized = not minimized
	Body.Visible = not minimized
	MinButton.Text = minimized and "+" or "–"
	TweenService:Create(Main, TweenInfo.new(0.15), {
		Size = UDim2.fromOffset(WIDTH, minimized and HEADER_H or HEIGHT),
	}):Play()
end)

CloseButton.MouseButton1Click:Connect(function() Main.Visible = false end)

UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and input.KeyCode == Enum.KeyCode.RightShift then
		Main.Visible = not Main.Visible
	end
end)

-- drag
local dragging, dragStart, startPosition = false, nil, nil

Header.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragging, dragStart, startPosition = true, input.Position, Main.Position
	end
end)

UserInputService.InputChanged:Connect(function(input)
	if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
		local delta = input.Position - dragStart
		Main.Position = UDim2.new(
			startPosition.X.Scale, startPosition.X.Offset + delta.X,
			startPosition.Y.Scale, startPosition.Y.Offset + delta.Y
		)
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragging = false
	end
end)

SelectTab("Finder")
print("PROBINSYA HUB v2 loaded")
