-- ============================================================================
-- WEIRD STRICT DAD HUB | loader.lua
-- Jogo: pai estranho e rigoroso [NATAL] (BlueLoop Studios)
-- Suporte: Mobile, Tablet e PC | made by giselecorreglian
-- ============================================================================

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")

local LocalPlayer = Players.LocalPlayer
if not LocalPlayer then
	return
end

local PlayerGui = LocalPlayer:FindFirstChildOfClass("PlayerGui") or LocalPlayer:WaitForChild("PlayerGui", 15)
if not PlayerGui then
	return
end

local SPLASH_NAME = "StrictDad_Splash"
local ICON_ASSET_ID = "rbxassetid://12434169015"
local AUTHOR = "giselecorreglian"
local HUB_URL = "" -- Opcional: coloca aqui o URL raw do hub.lua se quiseres carregar remotamente
local LOCAL_HUB_FILE = "WeirdStrictDadHub/hub.lua"

for _, name in ipairs({ SPLASH_NAME, "StrictDad_Main", "StrictDad_Mini", "StrictDad_Toasts" }) do
	local old = PlayerGui:FindFirstChild(name)
	if old then
		pcall(function() old:Destroy() end)
	end
end

local function detectDevice()
	local touch = UserInputService.TouchEnabled
	local keyboard = UserInputService.KeyboardEnabled
	local cam = workspace.CurrentCamera
	local viewport = cam and cam.ViewportSize or Vector2.new(1280, 720)

	if touch and not keyboard then
		if math.min(viewport.X, viewport.Y) < 600 then
			return "Mobile"
		end
		return "Tablet"
	end
	return "PC"
end

local device = detectDevice()

-- Splash screen
local splashGui = Instance.new("ScreenGui")
splashGui.Name = SPLASH_NAME
splashGui.ResetOnSpawn = false
splashGui.IgnoreGuiInset = true
splashGui.DisplayOrder = 200
splashGui.Parent = PlayerGui

local backdrop = Instance.new("Frame", splashGui)
backdrop.Size = UDim2.fromScale(1, 1)
backdrop.BackgroundColor3 = Color3.fromRGB(10, 14, 19)
backdrop.BackgroundTransparency = 0.25
backdrop.BorderSizePixel = 0

local card = Instance.new("Frame", splashGui)
card.Size = UDim2.fromOffset(340, 172)
card.Position = UDim2.new(0.5, -170, 0.5, -86)
card.BackgroundColor3 = Color3.fromRGB(18, 24, 31)
card.BorderSizePixel = 0
Instance.new("UICorner", card).CornerRadius = UDim.new(0, 16)

local stroke = Instance.new("UIStroke", card)
stroke.Color = Color3.fromRGB(45, 212, 191)
stroke.Thickness = 1.8

local icon = Instance.new("ImageLabel", card)
icon.Size = UDim2.fromOffset(64, 64)
icon.Position = UDim2.new(0.5, -32, 0, 18)
icon.Image = ICON_ASSET_ID
icon.ScaleType = Enum.ScaleType.Crop
icon.BackgroundColor3 = Color3.fromRGB(28, 37, 48)
Instance.new("UICorner", icon).CornerRadius = UDim.new(1, 0)

local titleLbl = Instance.new("TextLabel", card)
titleLbl.Size = UDim2.new(1, -24, 0, 24)
titleLbl.Position = UDim2.fromOffset(12, 90)
titleLbl.BackgroundTransparency = 1
titleLbl.Text = "WEIRD STRICT DAD HUB"
titleLbl.TextColor3 = Color3.fromRGB(241, 245, 249)
titleLbl.Font = Enum.Font.GothamBold
titleLbl.TextSize = 16

local subLbl = Instance.new("TextLabel", card)
subLbl.Size = UDim2.new(1, -24, 0, 20)
subLbl.Position = UDim2.fromOffset(12, 114)
subLbl.BackgroundTransparency = 1
subLbl.Text = "made by " .. AUTHOR .. "  •  " .. device
subLbl.TextColor3 = Color3.fromRGB(45, 212, 191)
subLbl.Font = Enum.Font.GothamSemibold
subLbl.TextSize = 12

local statusLbl = Instance.new("TextLabel", card)
statusLbl.Size = UDim2.new(1, -24, 0, 18)
statusLbl.Position = UDim2.fromOffset(12, 140)
statusLbl.BackgroundTransparency = 1
statusLbl.Text = "A iniciar módulos..."
statusLbl.TextColor3 = Color3.fromRGB(148, 163, 184)
statusLbl.Font = Enum.Font.Gotham
statusLbl.TextSize = 11

pcall(function()
	local snd = Instance.new("Sound")
	snd.SoundId = "rbxassetid://4590662766"
	snd.Volume = 0.45
	snd.PlaybackSpeed = 1.05
	snd.Parent = SoundService
	snd:Play()
	task.delay(1.5, function()
		pcall(function() snd:Destroy() end)
	end)
end)

local payload = {
	iconAssetId = ICON_ASSET_ID,
	device = device,
	author = AUTHOR,
}

local function loadHubChunk()
	-- 1) Tenta ficheiro local no executor, se existir
	if type(isfile) == "function" and type(loadfile) == "function" and isfile(LOCAL_HUB_FILE) then
		local ok, chunk = pcall(loadfile, LOCAL_HUB_FILE)
		if ok and type(chunk) == "function" then
			return chunk
		end
	end

	-- 2) Tenta URL remoto, se configurado
	if HUB_URL ~= "" and type(game.HttpGet) == "function" then
		local okSrc, src = pcall(function()
			return game:HttpGet(HUB_URL)
		end)
		if okSrc and type(src) == "string" and src ~= "" then
			local okChunk, chunk = pcall(loadstring, src)
			if okChunk and type(chunk) == "function" then
				return chunk
			end
		end
	end

	-- 3) Tenta global injetado manualmente (ex.: _G.StrictDadHubSource)
	if type(_G.StrictDadHubSource) == "string" and _G.StrictDadHubSource ~= "" then
		local okChunk, chunk = pcall(loadstring, _G.StrictDadHubSource)
		if okChunk and type(chunk) == "function" then
			return chunk
		end
	end

	return nil
end

task.spawn(function()
	task.wait(0.75)
	local chunk = loadHubChunk()

	if type(chunk) == "function" then
		statusLbl.Text = "A abrir hub..."
		local okRun, err = pcall(chunk, payload)
		if not okRun then
			statusLbl.Text = "Erro no hub.lua"
			warn("[StrictDad Loader] Falha ao executar hub.lua: " .. tostring(err))
			task.wait(1.6)
		end
	else
		statusLbl.Text = "Coloca hub.lua em " .. LOCAL_HUB_FILE .. " ou define HUB_URL"
		task.wait(2.2)
	end

	local tween = TweenService:Create(backdrop, TweenInfo.new(0.25), { BackgroundTransparency = 1 })
	tween:Play()
	task.wait(0.26)
	pcall(function() splashGui:Destroy() end)
end)
