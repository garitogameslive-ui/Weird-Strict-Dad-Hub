-- ============================================================================
-- WEIRD STRICT DAD HUB | hub.lua
-- Jogo: pai estranho e rigoroso [NATAL] (BlueLoop Studios)
-- Suporte: Mobile, Tablet e PC | made by giselecorreglian
-- ============================================================================

local args = ...
args = type(args) == "table" and args or {}

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local HttpService = game:GetService("HttpService")
local TeleportService = game:GetService("TeleportService")
local SoundService = game:GetService("SoundService")
local Workspace = workspace

local LocalPlayer = Players.LocalPlayer
if not LocalPlayer then return end

local PlayerGui = LocalPlayer:FindFirstChildOfClass("PlayerGui") or LocalPlayer:WaitForChild("PlayerGui", 15)
if not PlayerGui then return end

local HUB_NAME = "StrictDad_Main"
local MINI_NAME = "StrictDad_Mini"
local TOAST_NAME = "StrictDad_Toasts"
local CONFIG_FOLDER = "WeirdStrictDadHub"
local CONFIG_FILE = CONFIG_FOLDER .. "/config_v1.json"

local ICON_ASSET_ID = (type(args.iconAssetId) == "string" and args.iconAssetId ~= "")
	and args.iconAssetId
	or "rbxassetid://12434169015"
local DEVICE = tostring(args.device or "PC")
local AUTHOR = tostring(args.author or "giselecorreglian")

for _, name in ipairs({ HUB_NAME, MINI_NAME, TOAST_NAME }) do
	local old = PlayerGui:FindFirstChild(name)
	if old then pcall(function() old:Destroy() end) end
end

-- ============================================================================
-- CONFIGURAÇÃO & JSON
-- ============================================================================
local Config = {
	Defaults = {
		-- Sobrevivência & Rotina
		AutoEatFood = false,
		AutoDrinkWater = false,
		AutoCookNoodles = false,
		AutoSleep = false,
		AutoLoot = false,
		AutoCollectCash = false,
		-- Carro & Casa
		AutoRefuel = false,
		AutoVehicleTask = false,
		AutoDoors = false,
		AutoChores = false,
		-- ESP & Alertas
		DadAlert = true,
		ESPDad = true,
		ESPFood = false,
		ESPWater = false,
		ESPNoodles = false,
		ESPFuel = false,
		ESPCar = false,
		ESPKeys = false,
		ESPExit = false,
		ESPMaxDistance = 260,
		ScanDelay = 0.7,
		-- Player & Visual
		WalkSpeedEnabled = false,
		WalkSpeed = 24,
		JumpPowerEnabled = false,
		JumpPower = 55,
		FOVEnabled = false,
		FOV = 85,
		Fullbright = false,
		RemoveFog = false,
		Noclip = false,
		-- Sistema
		SoundAlert = true,
		UiScale = (DEVICE == "Mobile") and 0.86 or (DEVICE == "Tablet" and 0.94 or 1.0),
		UiTransparency = 0.04,
	},
	Values = {},
}
for k, v in pairs(Config.Defaults) do Config.Values[k] = v end

function Config.Load()
	pcall(function()
		if type(isfile) == "function" and type(readfile) == "function" and isfile(CONFIG_FILE) then
			local decoded = HttpService:JSONDecode(readfile(CONFIG_FILE))
			if type(decoded) == "table" then
				for k, def in pairs(Config.Defaults) do
					if decoded[k] ~= nil and type(decoded[k]) == type(def) then
						Config.Values[k] = decoded[k]
					end
				end
			end
		end
	end)
end

function Config.Save()
	pcall(function()
		if type(writefile) == "function" then
			if type(makefolder) == "function" and type(isfolder) == "function" and not isfolder(CONFIG_FOLDER) then
				makefolder(CONFIG_FOLDER)
			end
			writefile(CONFIG_FILE, HttpService:JSONEncode(Config.Values))
		end
	end)
end

function Config.Reset()
	for k, v in pairs(Config.Defaults) do Config.Values[k] = v end
	Config.Save()
end
Config.Load()

-- ============================================================================
-- ESTADO & UTILITÁRIOS
-- ============================================================================
local State = {
	Destroyed = false,
	Connections = {},
	ESPObjects = {},
	LastDadAlert = 0,
	PromptsFired = 0,
	DadCount = 0,
	FuelCount = 0,
	FoodCount = 0,
	OriginalLighting = {
		Brightness = Lighting.Brightness,
		Ambient = Lighting.Ambient,
		OutdoorAmbient = Lighting.OutdoorAmbient,
		FogStart = Lighting.FogStart,
		FogEnd = Lighting.FogEnd,
		GlobalShadows = Lighting.GlobalShadows,
		ClockTime = Lighting.ClockTime,
	},
}

local function track(c) if c then table.insert(State.Connections, c) end; return c end

local function getChar()
	local c = LocalPlayer.Character
	if not c then return nil, nil, nil end
	return c, c:FindFirstChildOfClass("Humanoid"), c:FindFirstChild("HumanoidRootPart")
end

local function getPos(inst)
	if not inst or not inst.Parent then return nil end
	if inst:IsA("BasePart") then return inst.Position end
	if inst:IsA("Model") then
		if inst.PrimaryPart then return inst.PrimaryPart.Position end
		local p = inst:FindFirstChildWhichIsA("BasePart", true)
		if p then return p.Position end
	end
	return nil
end

local function getDist(pos)
	local _, _, root = getChar()
	if not root or not pos then return math.huge end
	return (pos - root.Position).Magnitude
end

local function hasAny(name, list)
	local s = name:lower()
	for _, kw in ipairs(list) do
		if s:find(kw, 1, true) then return true end
	end
	return false
end

local function firePrompt(p)
	if not p or not p:IsA("ProximityPrompt") or not p.Enabled then return end
	if type(fireproximityprompt) == "function" then
		pcall(function() fireproximityprompt(p, 0) end)
		pcall(function() fireproximityprompt(p) end)
		State.PromptsFired += 1
	end
end

-- ============================================================================
-- TOASTS & SOM
-- ============================================================================
local Toast = {}
local toastGui = Instance.new("ScreenGui")
toastGui.Name = TOAST_NAME; toastGui.ResetOnSpawn = false; toastGui.IgnoreGuiInset = true; toastGui.DisplayOrder = 150; toastGui.Parent = PlayerGui
local toastHolder = Instance.new("Frame", toastGui)
toastHolder.Size = UDim2.fromOffset(315, 220); toastHolder.Position = UDim2.new(1, -329, 0, 14); toastHolder.BackgroundTransparency = 1
local toastLayout = Instance.new("UIListLayout", toastHolder)
toastLayout.SortOrder = Enum.SortOrder.LayoutOrder; toastLayout.Padding = UDim.new(0, 6)

local function beep(pitch)
	if not Config.Values.SoundAlert then return end
	pcall(function()
		local s = Instance.new("Sound")
		s.SoundId = "rbxassetid://4590662766"; s.Volume = 0.65; s.PlaybackSpeed = pitch or 1.1; s.Parent = SoundService
		s:Play(); task.delay(1.8, function() pcall(function() s:Destroy() end) end)
	end)
end

function Toast.Push(title, msg, color, pitch)
	color = color or Color3.fromRGB(45, 212, 191)
	beep(pitch)
	local card = Instance.new("Frame", toastHolder)
	card.Size = UDim2.new(1, 0, 0, 54); card.BackgroundColor3 = Color3.fromRGB(18, 24, 32); card.BackgroundTransparency = 0.08; card.BorderSizePixel = 0
	Instance.new("UICorner", card).CornerRadius = UDim.new(0, 9)
	local st = Instance.new("UIStroke", card); st.Color = color; st.Thickness = 1.4
	local t = Instance.new("TextLabel", card)
	t.Size = UDim2.new(1, -16, 0, 18); t.Position = UDim2.fromOffset(8, 5); t.BackgroundTransparency = 1
	t.Text = title; t.TextColor3 = color; t.Font = Enum.Font.GothamBold; t.TextSize = 12; t.TextXAlignment = Enum.TextXAlignment.Left
	local m = Instance.new("TextLabel", card)
	m.Size = UDim2.new(1, -16, 0, 26); m.Position = UDim2.fromOffset(8, 22); m.BackgroundTransparency = 1
	m.Text = msg; m.TextColor3 = Color3.fromRGB(241, 245, 249); m.Font = Enum.Font.Gotham; m.TextSize = 11; m.TextWrapped = true; m.TextXAlignment = Enum.TextXAlignment.Left
	task.delay(3.5, function() if card and card.Parent then pcall(function() card:Destroy() end) end end)
end

-- ============================================================================
-- ESP
-- ============================================================================
local ESP = {}
function ESP.Remove(inst)
	local e = State.ESPObjects[inst]
	if not e then return end
	if e.hl then pcall(function() e.hl:Destroy() end) end
	if e.bb then pcall(function() e.bb:Destroy() end) end
	State.ESPObjects[inst] = nil
end

function ESP.ClearAll()
	local keys = {}
	for k in pairs(State.ESPObjects) do table.insert(keys, k) end
	for _, k in ipairs(keys) do ESP.Remove(k) end
end

function ESP.Add(inst, cat, label, color)
	if not inst or not inst.Parent then return end
	if State.ESPObjects[inst] then
		local e = State.ESPObjects[inst]
		local d = getDist(getPos(inst))
		if e.lbl and d < math.huge then e.lbl.Text = string.format("%s [%dm]", label, math.floor(d)) end
		return
	end
	local adornee = inst:IsA("BasePart") and inst or inst:FindFirstChildWhichIsA("BasePart", true)
	if not adornee then return end

	local hl = Instance.new("Highlight")
	hl.Name = "WSD_HL"; hl.Adornee = inst; hl.FillColor = color; hl.FillTransparency = 0.62; hl.OutlineColor = color; hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop; hl.Parent = inst

	local bb = Instance.new("BillboardGui")
	bb.Name = "WSD_BB"; bb.Adornee = adornee; bb.Size = UDim2.fromOffset(170, 26); bb.StudsOffset = Vector3.new(0, 2.3, 0); bb.AlwaysOnTop = true; bb.Parent = adornee
	local lbl = Instance.new("TextLabel", bb)
	lbl.Size = UDim2.fromScale(1, 1); lbl.BackgroundTransparency = 1; lbl.Text = label; lbl.TextColor3 = color; lbl.TextStrokeTransparency = 0.2; lbl.Font = Enum.Font.GothamBold; lbl.TextSize = 11

	State.ESPObjects[inst] = { hl = hl, bb = bb, lbl = lbl, cat = cat }
end

function ESP.Prune()
	local maxD = tonumber(Config.Values.ESPMaxDistance) or 260
	local del = {}
	for inst in pairs(State.ESPObjects) do
		if not inst or not inst.Parent then
			table.insert(del, inst)
		else
			local pos = getPos(inst)
			if pos and getDist(pos) > maxD then table.insert(del, inst) end
		end
	end
	for _, inst in ipairs(del) do ESP.Remove(inst) end
end

-- ============================================================================
-- VISUAL & TP
-- ============================================================================
local Visual = {}
function Visual.ApplyLighting()
	if Config.Values.Fullbright then
		Lighting.Brightness = 2.6; Lighting.Ambient = Color3.fromRGB(220, 220, 220); Lighting.OutdoorAmbient = Color3.fromRGB(220, 220, 220); Lighting.GlobalShadows = false; Lighting.ClockTime = 14
	else
		Lighting.Brightness = State.OriginalLighting.Brightness; Lighting.Ambient = State.OriginalLighting.Ambient; Lighting.OutdoorAmbient = State.OriginalLighting.OutdoorAmbient; Lighting.GlobalShadows = State.OriginalLighting.GlobalShadows; Lighting.ClockTime = State.OriginalLighting.ClockTime
	end
	if Config.Values.RemoveFog then
		Lighting.FogStart = 0; Lighting.FogEnd = 100000
	else
		Lighting.FogStart = State.OriginalLighting.FogStart; Lighting.FogEnd = State.OriginalLighting.FogEnd
	end
end

function Visual.ApplyPlayer()
	local _, hum = getChar()
	if hum then
		if Config.Values.WalkSpeedEnabled then pcall(function() hum.WalkSpeed = math.clamp(tonumber(Config.Values.WalkSpeed) or 24, 12, 60) end) end
		if Config.Values.JumpPowerEnabled then pcall(function() hum.UseJumpPower = true; hum.JumpPower = math.clamp(tonumber(Config.Values.JumpPower) or 55, 25, 120) end) end
	end
	local cam = Workspace.CurrentCamera
	if cam and Config.Values.FOVEnabled then pcall(function() cam.FieldOfView = math.clamp(tonumber(Config.Values.FOV) or 85, 50, 120) end) end
end

local KW = {
	dad = { "dad", "father", "pai", "strict", "enemy", "monster" },
	food = { "food", "pizza", "burger", "meal", "snack", "plate", "fridge" },
	water = { "water", "drink", "soda", "cup", "bottle", "sink" },
	noodles = { "noodle", "miojo", "ramen", "pot", "stove", "boil", "cook" },
	sleep = { "bed", "sleep", "nap", "rest", "pillow" },
	fuel = { "fuel", "gas", "gasoline", "jerrycan", "pump", "combust" },
	car = { "car", "vehicle", "garage", "van", "drive", "engine" },
	key = { "key", "card", "lock", "master", "fuse" },
	door = { "door", "gate", "lock", "open" },
	chore = { "trash", "clean", "mop", "sweep", "dish", "laundry", "task" },
	cash = { "cash", "money", "coin", "bill", "note" },
	exit = { "exit", "escape", "frontdoor", "road" },
}

local function tpTo(list, label)
	local _, _, root = getChar()
	if not root then return end
	local best, bestPos, bestD = nil, nil, math.huge
	for _, d in ipairs(Workspace:GetDescendants()) do
		if hasAny(d.Name, list) then
			local pos = getPos(d)
			if pos then
				local dist = getDist(pos)
				if dist < bestD then bestD = dist; bestPos = pos; best = d end
			end
		end
	end
	if bestPos then
		root.CFrame = CFrame.new(bestPos + Vector3.new(0, 4, 0))
		Toast.Push("Teleporte", "Movido para " .. tostring(label or best.Name), Color3.fromRGB(45, 212, 191), 1.0)
	else
		Toast.Push("Teleporte", "Local não encontrado.", Color3.fromRGB(249, 115, 22), 0.9)
	end
end

-- ============================================================================
-- SCANNER
-- ============================================================================
local Scanner = {}
function Scanner.Tick()
	State.DadCount, State.FuelCount, State.FoodCount = 0, 0, 0
	for _, desc in ipairs(Workspace:GetDescendants()) do
		local n = desc.Name

		if desc:IsA("ProximityPrompt") then
			local dist = getDist(getPos(desc.Parent))
			if dist < 26 then
				if Config.Values.AutoEatFood and hasAny(n, KW.food) then firePrompt(desc) end
				if Config.Values.AutoDrinkWater and hasAny(n, KW.water) then firePrompt(desc) end
				if Config.Values.AutoCookNoodles and hasAny(n, KW.noodles) then firePrompt(desc) end
				if Config.Values.AutoSleep and hasAny(n, KW.sleep) then firePrompt(desc) end
				if Config.Values.AutoRefuel and hasAny(n, KW.fuel) then firePrompt(desc) end
				if Config.Values.AutoVehicleTask and hasAny(n, KW.car) then firePrompt(desc) end
				if Config.Values.AutoDoors and hasAny(n, KW.door) then firePrompt(desc) end
				if Config.Values.AutoChores and hasAny(n, KW.chore) then firePrompt(desc) end
				if Config.Values.AutoCollectCash and hasAny(n, KW.cash) then firePrompt(desc) end
				if Config.Values.AutoLoot and hasAny(n, KW.key) then firePrompt(desc) end
			end
		end

		if desc:IsA("Model") or desc:IsA("BasePart") then
			if hasAny(n, KW.dad) and desc ~= LocalPlayer.Character then
				State.DadCount += 1
				if Config.Values.ESPDad then ESP.Add(desc, "dad", "PAI / PERIGO", Color3.fromRGB(239, 68, 68)) end
				if Config.Values.DadAlert and (os.clock() - State.LastDadAlert) > 6 then
					State.LastDadAlert = os.clock()
					Toast.Push("ALERTA DO PAI", n .. " detectado perto!", Color3.fromRGB(239, 68, 68), 1.35)
				end
			elseif hasAny(n, KW.fuel) then
				State.FuelCount += 1
				if Config.Values.ESPFuel then ESP.Add(desc, "fuel", "Combustível", Color3.fromRGB(250, 204, 21)) end
			elseif hasAny(n, KW.food) then
				State.FoodCount += 1
				if Config.Values.ESPFood then ESP.Add(desc, "food", "Comida", Color3.fromRGB(34, 197, 94)) end
			elseif Config.Values.ESPWater and hasAny(n, KW.water) then
				ESP.Add(desc, "water", "Água", Color3.fromRGB(56, 189, 248))
			elseif Config.Values.ESPNoodles and hasAny(n, KW.noodles) then
				ESP.Add(desc, "noodles", "Miojo/Fogão", Color3.fromRGB(251, 146, 60))
			elseif Config.Values.ESPCar and hasAny(n, KW.car) then
				ESP.Add(desc, "car", "Carro/Garagem", Color3.fromRGB(168, 85, 247))
			elseif Config.Values.ESPKeys and hasAny(n, KW.key) then
				ESP.Add(desc, "key", "Chave", Color3.fromRGB(244, 114, 182))
			elseif Config.Values.ESPExit and hasAny(n, KW.exit) then
				ESP.Add(desc, "exit", "Saída", Color3.fromRGB(226, 232, 240))
			end
		end
	end
end

-- ============================================================================
-- UI
-- ============================================================================
local Theme = {
	Bg = Color3.fromRGB(15, 19, 24), Top = Color3.fromRGB(22, 30, 38), Side = Color3.fromRGB(18, 24, 31),
	Card = Color3.fromRGB(28, 37, 48), Teal = Color3.fromRGB(45, 212, 191), Purple = Color3.fromRGB(168, 85, 247),
	Text = Color3.fromRGB(241, 245, 249), Danger = Color3.fromRGB(220, 38, 38),
}

local gui = Instance.new("ScreenGui")
gui.Name = HUB_NAME; gui.ResetOnSpawn = false; gui.IgnoreGuiInset = true; gui.DisplayOrder = 100; gui.Parent = PlayerGui
local uiScale = Instance.new("UIScale", gui); uiScale.Scale = tonumber(Config.Values.UiScale) or 1

local main = Instance.new("Frame", gui)
main.Size = UDim2.fromOffset(670, 445); main.Position = UDim2.new(0.5, -335, 0.5, -222.5)
main.BackgroundColor3 = Theme.Bg; main.BackgroundTransparency = tonumber(Config.Values.UiTransparency) or 0.04; main.BorderSizePixel = 0
main.Active = true; main.Draggable = true
Instance.new("UICorner", main).CornerRadius = UDim.new(0, 14)
local st = Instance.new("UIStroke", main); st.Color = Theme.Teal; st.Thickness = 1.6

local top = Instance.new("Frame", main); top.Size = UDim2.new(1, 0, 0, 46); top.BackgroundColor3 = Theme.Top; top.BorderSizePixel = 0
Instance.new("UICorner", top).CornerRadius = UDim.new(0, 14)
local logo = Instance.new("ImageLabel", top); logo.Size = UDim2.fromOffset(30, 30); logo.Position = UDim2.fromOffset(10, 8)
logo.Image = ICON_ASSET_ID; logo.ScaleType = Enum.ScaleType.Crop; logo.BackgroundColor3 = Theme.Card
Instance.new("UICorner", logo).CornerRadius = UDim.new(1, 0)

local title = Instance.new("TextLabel", top); title.Size = UDim2.new(1, -160, 1, 0); title.Position = UDim2.fromOffset(48, 0); title.BackgroundTransparency = 1
title.Text = "STRICT DAD HUB  |  " .. DEVICE .. "  •  made by " .. AUTHOR
title.TextColor3 = Theme.Text; title.Font = Enum.Font.GothamBold; title.TextSize = 12; title.TextXAlignment = Enum.TextXAlignment.Left

local minBtn = Instance.new("TextButton", top); minBtn.Size = UDim2.fromOffset(30, 30); minBtn.Position = UDim2.new(1, -72, 0.5, -15)
minBtn.BackgroundColor3 = Theme.Purple; minBtn.Text = "-"; minBtn.TextColor3 = Color3.new(1,1,1); minBtn.Font = Enum.Font.GothamBold
Instance.new("UICorner", minBtn).CornerRadius = UDim.new(0, 8)
local closeBtn = Instance.new("TextButton", top); closeBtn.Size = UDim2.fromOffset(30, 30); closeBtn.Position = UDim2.new(1, -38, 0.5, -15)
closeBtn.BackgroundColor3 = Theme.Danger; closeBtn.Text = "X"; closeBtn.TextColor3 = Color3.new(1,1,1); closeBtn.Font = Enum.Font.GothamBold; closeBtn.TextSize = 12
Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 8)

local miniBtn = Instance.new("ImageButton", gui); miniBtn.Name = MINI_NAME; miniBtn.Size = UDim2.fromOffset(56, 56); miniBtn.Position = UDim2.new(0, 16, 1, -74)
miniBtn.Image = ICON_ASSET_ID; miniBtn.ScaleType = Enum.ScaleType.Crop; miniBtn.BackgroundColor3 = Theme.Top; miniBtn.Active = true; miniBtn.Draggable = true; miniBtn.Visible = false
Instance.new("UICorner", miniBtn).CornerRadius = UDim.new(1, 0)
local miniStroke = Instance.new("UIStroke", miniBtn); miniStroke.Color = Theme.Teal; miniStroke.Thickness = 2

local statusBar = Instance.new("Frame", main); statusBar.Size = UDim2.new(1, -20, 0, 28); statusBar.Position = UDim2.new(0, 10, 1, -34); statusBar.BackgroundColor3 = Theme.Side; statusBar.BorderSizePixel = 0
Instance.new("UICorner", statusBar).CornerRadius = UDim.new(0, 7)
local statusLbl = Instance.new("TextLabel", statusBar); statusLbl.Size = UDim2.new(1, -16, 1, 0); statusLbl.Position = UDim2.fromOffset(8, 0); statusLbl.BackgroundTransparency = 1
statusLbl.Text = "Pai: 0 | Comida: 0 | Combustível: 0 | Prompts: 0"; statusLbl.TextColor3 = Theme.Teal; statusLbl.Font = Enum.Font.GothamSemibold; statusLbl.TextSize = 11; statusLbl.TextXAlignment = Enum.TextXAlignment.Left

local side = Instance.new("ScrollingFrame", main); side.Size = UDim2.fromOffset(172, 348); side.Position = UDim2.fromOffset(10, 56); side.BackgroundColor3 = Theme.Side; side.BorderSizePixel = 0
side.ScrollBarThickness = 2; side.AutomaticCanvasSize = Enum.AutomaticSize.Y; side.CanvasSize = UDim2.new(0,0,0,0)
Instance.new("UICorner", side).CornerRadius = UDim.new(0, 10)
local sLayout = Instance.new("UIListLayout", side); sLayout.Padding = UDim.new(0, 6)
local sPad = Instance.new("UIPadding", side); sPad.PaddingTop = UDim.new(0, 8); sPad.PaddingLeft = UDim.new(0, 8); sPad.PaddingRight = UDim.new(0, 8); sPad.PaddingBottom = UDim.new(0, 8)

local body = Instance.new("Frame", main); body.Size = UDim2.new(1, -200, 0, 348); body.Position = UDim2.fromOffset(190, 56); body.BackgroundColor3 = Theme.Side; body.BorderSizePixel = 0
Instance.new("UICorner", body).CornerRadius = UDim.new(0, 10)

local pages, tabs = {}, {}
local function openTab(name)
	for k, p in pairs(pages) do p.Visible = (k == name) end
	for k, b in pairs(tabs) do
		local active = (k == name)
		b.BackgroundColor3 = active and Theme.Teal or Theme.Card; b.TextColor3 = active and Theme.Bg or Theme.Text
	end
end

local function makeTab(name)
	local b = Instance.new("TextButton", side); b.Size = UDim2.new(1, 0, 0, 34); b.BackgroundColor3 = Theme.Card; b.Text = name; b.TextColor3 = Theme.Text; b.Font = Enum.Font.GothamBold; b.TextSize = 11; b.BorderSizePixel = 0
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 8); tabs[name] = b
	local p = Instance.new("ScrollingFrame", body); p.Size = UDim2.new(1, -14, 1, -14); p.Position = UDim2.fromOffset(7, 7); p.BackgroundTransparency = 1; p.ScrollBarThickness = 4; p.AutomaticCanvasSize = Enum.AutomaticSize.Y; p.CanvasSize = UDim2.new(0,0,0,0); p.Visible = false
	local l = Instance.new("UIListLayout", p); l.Padding = UDim.new(0, 6); pages[name] = p
	b.MouseButton1Click:Connect(function() openTab(name) end)
	return p
end

local function addHeader(page, text)
	local l = Instance.new("TextLabel", page); l.Size = UDim2.new(1, -6, 0, 22); l.BackgroundTransparency = 1; l.Text = "  " .. string.upper(text)
	l.TextColor3 = Theme.Teal; l.Font = Enum.Font.GothamBold; l.TextSize = 11; l.TextXAlignment = Enum.TextXAlignment.Left
end

local function addToggle(page, label, key, onChanged)
	local row = Instance.new("Frame", page); row.Size = UDim2.new(1, -6, 0, 38); row.BackgroundColor3 = Theme.Card; row.BorderSizePixel = 0
	Instance.new("UICorner", row).CornerRadius = UDim.new(0, 8)
	local lbl = Instance.new("TextLabel", row); lbl.Size = UDim2.new(1, -96, 1, 0); lbl.Position = UDim2.fromOffset(12, 0); lbl.BackgroundTransparency = 1; lbl.Text = label; lbl.TextColor3 = Theme.Text; lbl.Font = Enum.Font.GothamSemibold; lbl.TextSize = 12; lbl.TextXAlignment = Enum.TextXAlignment.Left
	local btn = Instance.new("TextButton", row); btn.Size = UDim2.fromOffset(66, 26); btn.Position = UDim2.new(1, -76, 0.5, -13); btn.Font = Enum.Font.GothamBold; btn.TextSize = 11
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 7)
	local function paint()
		local on = Config.Values[key] == true
		btn.Text = on and "ON" or "OFF"; btn.BackgroundColor3 = on and Theme.Teal or Color3.fromRGB(51, 65, 85); btn.TextColor3 = on and Theme.Bg or Theme.Text
	end
	paint()
	btn.MouseButton1Click:Connect(function() Config.Values[key] = not Config.Values[key]; paint(); Config.Save(); if onChanged then pcall(onChanged, Config.Values[key]) end end)
end

local function addNumber(page, label, key, minV, maxV, step, onChanged)
	local row = Instance.new("Frame", page); row.Size = UDim2.new(1, -6, 0, 38); row.BackgroundColor3 = Theme.Card; row.BorderSizePixel = 0
	Instance.new("UICorner", row).CornerRadius = UDim.new(0, 8)
	local lbl = Instance.new("TextLabel", row); lbl.Size = UDim2.new(1, -168, 1, 0); lbl.Position = UDim2.fromOffset(12, 0); lbl.BackgroundTransparency = 1; lbl.Text = label; lbl.TextColor3 = Theme.Text; lbl.Font = Enum.Font.GothamSemibold; lbl.TextSize = 12; lbl.TextXAlignment = Enum.TextXAlignment.Left
	local m = Instance.new("TextButton", row); m.Size = UDim2.fromOffset(32, 26); m.Position = UDim2.new(1, -152, 0.5, -13); m.BackgroundColor3 = Color3.fromRGB(51, 65, 85); m.Text = "-"; m.TextColor3 = Color3.new(1,1,1); m.Font = Enum.Font.GothamBold
	Instance.new("UICorner", m).CornerRadius = UDim.new(0, 6)
	local vLbl = Instance.new("TextLabel", row); vLbl.Size = UDim2.fromOffset(66, 26); vLbl.Position = UDim2.new(1, -114, 0.5, -13); vLbl.BackgroundColor3 = Theme.Bg; vLbl.Text = tostring(Config.Values[key]); vLbl.TextColor3 = Theme.Teal; vLbl.Font = Enum.Font.GothamBold; vLbl.TextSize = 12
	Instance.new("UICorner", vLbl).CornerRadius = UDim.new(0, 6)
	local p = Instance.new("TextButton", row); p.Size = UDim2.fromOffset(32, 26); p.Position = UDim2.new(1, -42, 0.5, -13); p.BackgroundColor3 = Theme.Purple; p.Text = "+"; p.TextColor3 = Color3.new(1,1,1); p.Font = Enum.Font.GothamBold
	Instance.new("UICorner", p).CornerRadius = UDim.new(0, 6)
	local function apply(d)
		local nv = math.clamp(math.floor(((tonumber(Config.Values[key]) or minV) + d) * 100 + 0.5) / 100, minV, maxV)
		Config.Values[key] = nv; vLbl.Text = tostring(nv); Config.Save(); if onChanged then pcall(onChanged, nv) end
	end
	m.MouseButton1Click:Connect(function() apply(-step) end)
	p.MouseButton1Click:Connect(function() apply(step) end)
end

local function addAction(page, label, btnText, cb)
	local row = Instance.new("Frame", page); row.Size = UDim2.new(1, -6, 0, 38); row.BackgroundColor3 = Theme.Card; row.BorderSizePixel = 0
	Instance.new("UICorner", row).CornerRadius = UDim.new(0, 8)
	local lbl = Instance.new("TextLabel", row); lbl.Size = UDim2.new(1, -124, 1, 0); lbl.Position = UDim2.fromOffset(12, 0); lbl.BackgroundTransparency = 1; lbl.Text = label; lbl.TextColor3 = Theme.Text; lbl.Font = Enum.Font.GothamSemibold; lbl.TextSize = 12; lbl.TextXAlignment = Enum.TextXAlignment.Left
	local btn = Instance.new("TextButton", row); btn.Size = UDim2.fromOffset(104, 26); btn.Position = UDim2.new(1, -114, 0.5, -13); btn.BackgroundColor3 = Theme.Purple; btn.Text = btnText; btn.TextColor3 = Color3.new(1,1,1); btn.Font = Enum.Font.GothamBold; btn.TextSize = 11
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 7)
	btn.MouseButton1Click:Connect(function() pcall(cb, btn) end)
end

local pCasa = makeTab("Casa & Comida")
local pCarro = makeTab("Carro & Tasks")
local pESP = makeTab("Visuals ESP")
local pTP = makeTab("Teleportes")
local pPlayer = makeTab("Player")
local pConf = makeTab("Settings")

addHeader(pCasa, "Sobrevivência & Cozinha")
addToggle(pCasa, "Auto Comer Comida", "AutoEatFood")
addToggle(pCasa, "Auto Beber Água", "AutoDrinkWater")
addToggle(pCasa, "Auto Fazer Miojo / Fogão", "AutoCookNoodles")
addToggle(pCasa, "Auto Dormir (Energia)", "AutoSleep")
addToggle(pCasa, "Auto Pegar Itens / Chaves", "AutoLoot")
addToggle(pCasa, "Auto Coletar Dinheiro", "AutoCollectCash")

addHeader(pCarro, "Combustível, Carro & Casa")
addToggle(pCarro, "Auto Combustível / Abastecer", "AutoRefuel")
addToggle(pCarro, "Auto Interagir Carro/Garagem", "AutoVehicleTask")
addToggle(pCarro, "Auto Portas / Portões", "AutoDoors")
addToggle(pCarro, "Auto Tarefas / Limpeza", "AutoChores")

addHeader(pESP, "ESP Radar & Alertas")
addToggle(pESP, "Alerta Sonoro do Pai", "DadAlert")
addToggle(pESP, "ESP Pai / Perigo", "ESPDad")
addToggle(pESP, "ESP Comida", "ESPFood")
addToggle(pESP, "ESP Água", "ESPWater")
addToggle(pESP, "ESP Miojo / Fogão", "ESPNoodles")
addToggle(pESP, "ESP Combustível", "ESPFuel")
addToggle(pESP, "ESP Carro / Garagem", "ESPCar")
addToggle(pESP, "ESP Chaves", "ESPKeys")
addToggle(pESP, "ESP Saída", "ESPExit")
addNumber(pESP, "Distância Máxima ESP", "ESPMaxDistance", 80, 500, 20)

addHeader(pTP, "Teleportes Rápidos")
addAction(pTP, "Cozinha / Miojo", "TP", function() tpTo(KW.noodles, "Cozinha") end)
addAction(pTP, "Quarto / Cama", "TP", function() tpTo(KW.sleep, "Quarto") end)
addAction(pTP, "Garagem / Carro", "TP", function() tpTo(KW.car, "Garagem") end)
addAction(pTP, "Posto / Combustível", "TP", function() tpTo(KW.fuel, "Combustível") end)
addAction(pTP, "Saída", "TP", function() tpTo(KW.exit, "Saída") end)

addHeader(pPlayer, "Velocidade & Visual")
addToggle(pPlayer, "WalkSpeed Customizado", "WalkSpeedEnabled", function() Visual.ApplyPlayer() end)
addNumber(pPlayer, "Valor WalkSpeed", "WalkSpeed", 12, 60, 2, function() Visual.ApplyPlayer() end)
addToggle(pPlayer, "JumpPower Customizado", "JumpPowerEnabled", function() Visual.ApplyPlayer() end)
addNumber(pPlayer, "Valor JumpPower", "JumpPower", 25, 120, 5, function() Visual.ApplyPlayer() end)
addToggle(pPlayer, "FOV Customizado", "FOVEnabled", function() Visual.ApplyPlayer() end)
addNumber(pPlayer, "Valor FOV", "FOV", 50, 120, 5, function() Visual.ApplyPlayer() end)
addToggle(pPlayer, "Fullbright", "Fullbright", function() Visual.ApplyLighting() end)
addToggle(pPlayer, "Remover Neblina", "RemoveFog", function() Visual.ApplyLighting() end)
addToggle(pPlayer, "Noclip", "Noclip")

addHeader(pConf, "Sistema")
addToggle(pConf, "Alertas Sonoros", "SoundAlert")
addNumber(pConf, "Escala UI", "UiScale", 0.7, 1.15, 0.05, function(v) uiScale.Scale = v end)
addAction(pConf, "Limpar ESPs", "Limpar", function() ESP.ClearAll() end)
addAction(pConf, "Salvar Config", "Salvar", function() Config.Save() end)
addAction(pConf, "Restaurar Padrões", "Reset", function() Config.Reset(); uiScale.Scale = Config.Values.UiScale; Visual.ApplyLighting(); Visual.ApplyPlayer() end)
addAction(pConf, "Reentrar", "Rejoin", function() pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer) end) end)

minBtn.MouseButton1Click:Connect(function() main.Visible = false; miniBtn.Visible = true end)
miniBtn.MouseButton1Click:Connect(function() main.Visible = true; miniBtn.Visible = false end)
closeBtn.MouseButton1Click:Connect(function()
	State.Destroyed = true; ESP.ClearAll()
	for _, c in ipairs(State.Connections) do pcall(function() c:Disconnect() end) end
	pcall(function() gui:Destroy() end); pcall(function() toastGui:Destroy() end)
end)

track(UserInputService.InputBegan:Connect(function(inp, gp)
	if not gp and inp.KeyCode == Enum.KeyCode.F8 then main.Visible = not main.Visible; miniBtn.Visible = not main.Visible end
end))

track(RunService.Stepped:Connect(function()
	if State.Destroyed then return end
	local c = LocalPlayer.Character
	if c then
		if Config.Values.Noclip then
			for _, p in ipairs(c:GetDescendants()) do if p:IsA("BasePart") then p.CanCollide = false end end
		end
		if Config.Values.WalkSpeedEnabled or Config.Values.JumpPowerEnabled or Config.Values.FOVEnabled then Visual.ApplyPlayer() end
	end
end))

task.spawn(function()
	while not State.Destroyed do
		pcall(Scanner.Tick); pcall(ESP.Prune); pcall(Visual.ApplyLighting)
		statusLbl.Text = string.format("Pai: %d | Comida: %d | Combustível: %d | Prompts: %d", State.DadCount, State.FoodCount, State.FuelCount, State.PromptsFired)
		task.wait(math.clamp(tonumber(Config.Values.ScanDelay) or 0.7, 0.3, 2.5))
	end
end)

openTab("Casa & Comida")
Toast.Push("Strict Dad Hub", "Carregado para pai estranho e rigoroso • " .. DEVICE, Theme.Teal, 1.0)
