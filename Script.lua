-- HAMO Hub (Fixed)
if not game:IsLoaded() then
	game.Loaded:Wait()
end

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")

local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

local vim = nil
pcall(function()
	vim = game:GetService("VirtualInputManager")
end)

local MAX_BOAT_SPEED = 500
local SPEED_PRESETS = {100, 200, 300}
local ALLOWED_SPEEDS = {[100] = true, [200] = true, [300] = true}
local JUMP_PRESETS = {100, 200, 300}
local ALLOWED_JUMPS = {[100] = true, [200] = true, [300] = true}

local ICON_ASSET_ID = "rbxassetid://0"
local BG_MAP_ASSET_ID = "rbxassetid://0"

local Settings = {
	Lang = "AR",
	SpeedEnabled = false,
	SpeedValue = 100,
	JumpEnabled = false,
	JumpValue = 100,
	WaterWalk = true,
	PlayerESP = false,
	FruitESP = false,
	AimbotShowBox = false,
	AimbotEnabled = false,
	MaxAimDist = 300,
	AntiLagUsed = false,
	ActiveTab = "PVP",

	SilentAim = true,
	TeamCheck = false,
	TargetPart = "Head",

	FastAttack = false,
	AutoProximity = true,
	MultiTarget = true,
	AutoFace = false,
	AttackDelay = 0.06,
	AttackRange = 75,
	MaxTargets = 12,

	BoatSpeedEnabled = false,
	BoatSpeed = 120
}

local Texts = {
	EN = {
		Title = "HAMO",
		LangBtn = "AR",
		AntiLag = "> EXEC: ANTI_LAG",
		AntiLagDone = "[OK] ANTI_LAG_ACTIVE",
		WaterWalk = "WATER_WALK",
		Speed = "SPEED",
		Jump = "JUMP",
		PlayerESP = "ESP_PLAYERS",
		FruitESP = "ESP_FRUITS",
		Aimbot = "AIMBOT",
		TabMain = "PVP",
		TabAttack = "FAST ATK",
		TabSea = "THE SEA",
		FastAttack = "FAST_ATTACK",
		MultiTarget = "MULTI_TARGET",
		AutoProximity = "AUTO_PROX",
		AutoFace = "AUTO_FACE",
		BoatSpeed = "BOAT_SPEED",
		QuickAimTitle = "AIMBOT",
		On = "ON",
		Off = "OFF"
	},
	AR = {
		Title = "HAMO",
		LangBtn = "EN",
		AntiLag = "⚡ تقليل اللاج",
		AntiLagDone = "✓ تم تقليل اللاج",
		WaterWalk = "الوقوف على الماء",
		Speed = "السرعة",
		Jump = "القفز",
		PlayerESP = "كشف اللاعبين",
		FruitESP = "كشف الفواكه",
		Aimbot = "ايم بوت",
		TabMain = "PVP",
		TabAttack = "فاست اتاك",
		TabSea = "البحر",
		FastAttack = "هجوم سريع",
		MultiTarget = "استهداف متعدد",
		AutoProximity = "تفعيل عند القرب",
		AutoFace = "توجيه للـ NPC",
		BoatSpeed = "سرعة القارب",
		QuickAimTitle = "ايم بوت",
		On = "مفعّل",
		Off = "مقفول"
	}
}

local function getText(key)
	local dict = Texts[Settings.Lang] or Texts.EN
	return dict[key] or Texts.EN[key] or key
end

local function getFont()
	return (Settings.Lang == "AR") and Enum.Font.GothamBold or Enum.Font.Code
end

-- حماية من تكرار التشغيل
local parentGui = (gethui and gethui()) or LocalPlayer:WaitForChild("PlayerGui")
if parentGui:FindFirstChild("HamoHubGui") then
	parentGui.HamoHubGui:Destroy()
end

-- ==================== Water Walk ====================
local WATER_SURFACE_Y = -1.8
local WATER_THICKNESS = 12
local WATER_SIZE = 60

local waterPart = Instance.new("Part")
waterPart.Name = "HamoWaterPlatform"
waterPart.Anchored = true
waterPart.CanCollide = true
waterPart.Transparency = 1
waterPart.Size = Vector3.new(WATER_SIZE, WATER_THICKNESS, WATER_SIZE)
waterPart.Position = Vector3.new(0, -500, 0)
waterPart.Parent = Workspace

RunService.Heartbeat:Connect(function()
	if not Settings.WaterWalk then
		waterPart.CanCollide = false
		waterPart.Position = Vector3.new(0, -500, 0)
		return
	end

	local char = LocalPlayer.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then
		waterPart.CanCollide = false
		waterPart.Position = Vector3.new(0, -500, 0)
		return
	end

	if root.Position.Y > WATER_SURFACE_Y + 0.5 then
		waterPart.CanCollide = true
		waterPart.Position = Vector3.new(root.Position.X, WATER_SURFACE_Y - (WATER_THICKNESS / 2), root.Position.Z)
	else
		waterPart.CanCollide = false
		waterPart.Position = Vector3.new(0, -500, 0)
	end
end)

-- ==================== Silent Aim ====================
local currentTargetPart = nil

local function isAimActive()
	return Settings.AimbotShowBox and Settings.AimbotEnabled and Settings.SilentAim
end

local function getClosestPlayerTarget()
	local char = LocalPlayer.Character
	local myRoot = char and char:FindFirstChild("HumanoidRootPart")
	if not myRoot then return nil end

	local closestPart = nil
	local shortestDist = Settings.MaxAimDist

	for _, plr in ipairs(Players:GetPlayers()) do
		if plr \~= LocalPlayer and plr.Character then
			if Settings.TeamCheck and plr.Team and LocalPlayer.Team and plr.Team == LocalPlayer.Team then
				-- skip
			else
				local hum = plr.Character:FindFirstChildOfClass("Humanoid")
				local part = plr.Character:FindFirstChild(Settings.TargetPart)
					or plr.Character:FindFirstChild("HumanoidRootPart")
					or plr.Character:FindFirstChild("Head")
				if hum and hum.Health > 0 and part then
					local dist = (myRoot.Position - part.Position).Magnitude
					if dist < shortestDist then
						shortestDist = dist
						closestPart = part
					end
				end
			end
		end
	end
	return closestPart
end

local lastTargetScan = 0
RunService.RenderStepped:Connect(function()
	local char = LocalPlayer.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")

	if hum then
		if Settings.SpeedEnabled then
			hum.WalkSpeed = ALLOWED_SPEEDS[Settings.SpeedValue] and Settings.SpeedValue or 100
		end
		if Settings.JumpEnabled then
			hum.UseJumpPower = true
			hum.JumpPower = ALLOWED_JUMPS[Settings.JumpValue] and Settings.JumpValue or 100
		end
	end

	if os.clock() - lastTargetScan > 0.05 then
		lastTargetScan = os.clock()
		currentTargetPart = getClosestPlayerTarget()
	end

	if currentTargetPart and not currentTargetPart.Parent then
		currentTargetPart = nil
	end
end)

-- Silent Aim Hook
pcall(function()
	if hookmetamethod and getnamecallmethod then
		local oldNamecall
		oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
			local method = getnamecallmethod()

			if isAimActive() and currentTargetPart and currentTargetPart.Parent then
				local targetPos = currentTargetPart.Position
				local cam = Workspace.CurrentCamera

				if (method == "FireServer" or method == "InvokeServer") then
					local name = tostring(self.Name)
					if not (string.find(name, "Analytics") or string.find(name, "Ping") or string.find(name, "Telemetry") or name == "Location") then
						local args = {...}
						local modified = false

						for i = 1, #args do
							local v = args[i]
							local t = typeof(v)

							if t == "CFrame" then
								args[i] = CFrame.new(v.Position, targetPos)
								modified = true
							elseif t == "Vector3" then
								if v.Magnitude > 0.1 and v.Magnitude < 2.5 and cam then
									args[i] = (targetPos - cam.CFrame.Position).Unit
									modified = true
								elseif v.Magnitude > 3 then
									args[i] = targetPos
									modified = true
								end
							end
						end

						if modified then
							return oldNamecall(self, table.unpack(args))
						end
					end
				end
			end

			return oldNamecall(self, ...)
		end)
	end
end)

-- ==================== Fast Attack ====================
local lastAttack = 0
local targetIndex = 0

local function getTargets(origin)
	local out = {}
	local enemies = Workspace:FindFirstChild("Enemies")
	if not enemies then return out end

	for _, m in ipairs(enemies:GetChildren()) do
		local hum = m:FindFirstChildOfClass("Humanoid")
		local hrp = m:FindFirstChild("HumanoidRootPart")
		if hum and hrp and hum.Health > 0 then
			local d = (hrp.Position - origin).Magnitude
			if d <= Settings.AttackRange then
				table.insert(out, {model = m, part = hrp, dist = d})
			end
		end
	end

	table.sort(out, function(a, b) return a.dist < b.dist end)

	if #out > Settings.MaxTargets then
		local t = {}
		for i = 1, Settings.MaxTargets do
			t[i] = out[i]
		end
		return t
	end
	return out
end

local function clickTool(tool)
	pcall(function()
		if type(mouse1click) == "function" then
			mouse1click()
		end
		if vim then
			local vp = Camera and Camera.ViewportSize or Vector2.new(800, 600)
			vim:SendMouseButtonEvent(vp.X * 0.5, vp.Y * 0.5, 0, true, game, 1)
			vim:SendMouseButtonEvent(vp.X * 0.5, vp.Y * 0.5, 0, false, game, 1)
		end
		if tool then
			tool:Activate()
		end
	end)
end

local function doAttack(targets, tool)
	local char = LocalPlayer.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root or #targets == 0 then return end

	targetIndex = (targetIndex % #targets) + 1
	local focus = Settings.MultiTarget and targets[targetIndex] or targets[1]

	if Settings.AutoFace and focus and focus.part then
		local look = Vector3.new(focus.part.Position.X, root.Position.Y, focus.part.Position.Z)
		root.CFrame = CFrame.lookAt(root.Position, look)
	end

	-- محاولة إيجاد الـ Remotes بطرق مختلفة
	pcall(function()
		local net = ReplicatedStorage:FindFirstChild("Modules")
		net = net and net:FindFirstChild("Net")

		if net then
			local regAtk = net:FindFirstChild("RE/RegisterAttack") or net:FindFirstChild("RegisterAttack")
			local regHit = net:FindFirstChild("RE/RegisterHit") or net:FindFirstChild("RegisterHit")

			if regAtk then
				regAtk:FireServer(0)
			end
			if regHit and focus then
				local parts = {}
				for _, e in ipairs(targets) do
					table.insert(parts, {e.model, e.part})
				end
				if Settings.MultiTarget then
					for _, e in ipairs(targets) do
						regHit:FireServer(e.part, parts)
					end
				else
					regHit:FireServer(focus.part, {{focus.model, focus.part}})
				end
			end
		end
	end)

	clickTool(tool)
end

-- ==================== Boat ====================
local function findBoat(character)
	local hum = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local seat = hum and hum.SeatPart

	if seat and (seat:IsA("VehicleSeat") or seat:IsA("Seat")) then
		return seat, seat:FindFirstAncestorOfClass("Model")
	end

	if not root then return nil, nil end

	local boatsFolder = Workspace:FindFirstChild("Boats")
	if boatsFolder then
		for _, m in ipairs(boatsFolder:GetChildren()) do
			local s = m:FindFirstChildWhichIsA("VehicleSeat", true) or m:FindFirstChildWhichIsA("Seat", true)
			local p = m.PrimaryPart or s
			if s and p and (p.Position - root.Position).Magnitude <= 30 then
				return s, m
			end
		end
	end
	return nil, nil
end

local function updateBoat(character)
	if not Settings.BoatSpeedEnabled then return end
	local seat, boat = findBoat(character)
	if not seat then return end

	local cap = math.clamp(Settings.BoatSpeed, 0, MAX_BOAT_SPEED)
	if seat:IsA("VehicleSeat") then
		seat.MaxSpeed = cap
		local thr = (seat.ThrottleFloat \~= 0 and seat.ThrottleFloat) or seat.Throttle
		if math.abs(thr) > 0.05 then
			local look = seat.CFrame.LookVector
			local dir = Vector3.new(look.X, 0, look.Z)
			if dir.Magnitude > 0.001 then
				dir = dir.Unit * thr
				local targetVel = Vector3.new(dir.X * cap, seat.AssemblyLinearVelocity.Y, dir.Z * cap)
				seat.AssemblyLinearVelocity = seat.AssemblyLinearVelocity:Lerp(targetVel, 0.35)
			end
		end
	end
end

RunService.Heartbeat:Connect(function()
	local char = LocalPlayer.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not char or not root or not hum or hum.Health <= 0 then return end

	pcall(updateBoat, char)

	local tool = char:FindFirstChildOfClass("Tool")
	if not tool then return end

	local targets = getTargets(root.Position)
	if not ((Settings.FastAttack or Settings.AutoProximity) and #targets > 0) then return end

	local now = os.clock()
	if now - lastAttack >= Settings.AttackDelay then
		lastAttack = now
		pcall(doAttack, targets, tool)
	end
end)

-- ==================== Anti Lag ====================
local function applyAntiLag()
	if Settings.AntiLagUsed then return end
	Settings.AntiLagUsed = true

	pcall(function()
		Lighting.GlobalShadows = false
		Lighting.FogEnd = 9e9

		for _, v in ipairs(Workspace:GetDescendants()) do
			if v:IsA("BasePart") then
				v.Material = Enum.Material.SmoothPlastic
				v.Reflectance = 0
			elseif v:IsA("Decal") or v:IsA("Texture") then
				v.Transparency = 1
			elseif v:IsA("ParticleEmitter") or v:IsA("Trail") then
				v.Enabled = false
			end
		end
	end)
end

-- ==================== ESP ====================
local function getBodyAimPart(character)
	if not character then return nil end
	return character:FindFirstChild("UpperTorso")
		or character:FindFirstChild("Torso")
		or character:FindFirstChild("HumanoidRootPart")
		or character:FindFirstChild("Head")
end

local function getDistance(targetPos)
	local root = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
	if not root or not targetPos then return 0 end
	return math.floor((root.Position - targetPos).Magnitude)
end

local function getTeamColor(plr)
	local teamName = plr.Team and string.lower(plr.Team.Name) or ""
	if string.find(teamName, "marine", 1, true) then
		return Color3.fromRGB(56, 218, 255)
	end
	return Color3.fromRGB(255, 42, 85)
end

local function clearPlayerESP()
	for _, plr in ipairs(Players:GetPlayers()) do
		local body = plr.Character and getBodyAimPart(plr.Character)
		if body and body:FindFirstChild("HamoPlayerESP") then
			body.HamoPlayerESP:Destroy()
		end
	end
end

local function updatePlayerESP()
	if not Settings.PlayerESP then
		clearPlayerESP()
		return
	end

	for _, plr in ipairs(Players:GetPlayers()) do
		if plr \~= LocalPlayer and plr.Character then
			local body = getBodyAimPart(plr.Character)
			local hum = plr.Character:FindFirstChildOfClass("Humanoid")

			if body and hum and hum.Health > 0 then
				local bill = body:FindFirstChild("HamoPlayerESP")
				if not bill then
					bill = Instance.new("BillboardGui")
					bill.Name = "HamoPlayerESP"
					bill.Adornee = body
					bill.Size = UDim2.new(0, 220, 0, 40)
					bill.StudsOffset = Vector3.new(0, 2.7, 0)
					bill.AlwaysOnTop = true
					bill.Parent = body

					local lbl = Instance.new("TextLabel")
					lbl.Name = "Label"
					lbl.Size = UDim2.new(1, 0, 1, 0)
					lbl.BackgroundTransparency = 1
					lbl.TextStrokeTransparency = 0.2
					lbl.TextSize = 13
					lbl.Parent = bill
				end

				local lbl = bill:FindFirstChild("Label")
				if lbl then
					lbl.Font = getFont()
					lbl.TextColor3 = getTeamColor(plr)
					local dist = getDistance(body.Position)
					lbl.Text = (Settings.Lang == "AR")
						and string.format("%s [%dم]", plr.Name, dist)
						or string.format(">[ %s | %dm ]", plr.Name, dist)
				end
			end
		end
	end
end

-- Fruit ESP (مبسط)
local fruitTags = {}

local function clearFruitESP()
	for _, bill in pairs(fruitTags) do
		if bill and bill.Parent then bill:Destroy() end
	end
	table.clear(fruitTags)
end

local function setFruitESP(enabled)
	Settings.FruitESP = enabled
	if not enabled then
		clearFruitESP()
	end
end

task.spawn(function()
	while task.wait(1.5) do
		if Settings.PlayerESP then
			pcall(updatePlayerESP)
		end
	end
end)

-- ==================== UI ====================
local PALETTE = {
	VoidBg     = Color3.fromRGB(10, 14, 20),
	CardBg     = Color3.fromRGB(16, 24, 32),
	CardActive = Color3.fromRGB(20, 36, 48),
	HeaderBg   = Color3.fromRGB(14, 20, 28),
	Gold       = Color3.fromRGB(198, 156, 86),
	GoldBright = Color3.fromRGB(238, 204, 132),
	Cyan       = Color3.fromRGB(56, 218, 255),
	CyanDim    = Color3.fromRGB(26, 96, 124),
	TextMain   = Color3.fromRGB(230, 240, 248),
	TextMuted  = Color3.fromRGB(140, 160, 175),
}

local function addGoldFrame(inst, thickness, cornerRadius, transparency)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, cornerRadius or 8)
	corner.Parent = inst

	local stroke = Instance.new("UIStroke")
	stroke.Color = PALETTE.Gold
	stroke.Thickness = thickness or 1.5
	stroke.Transparency = transparency or 0.15
	stroke.Parent = inst
	return stroke
end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "HamoHubGui"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = parentGui

-- Toggle Icon
local ToggleSquare = Instance.new("ImageButton")
ToggleSquare.Name = "HamoToggleIcon"
ToggleSquare.Size = UDim2.new(0, 62, 0, 62)
ToggleSquare.Position = UDim2.new(0, 14, 0.34, 0)
ToggleSquare.BackgroundColor3 = PALETTE.VoidBg
ToggleSquare.Image = ICON_ASSET_ID
ToggleSquare.ScaleType = Enum.ScaleType.Crop
ToggleSquare.Active = true
ToggleSquare.Draggable = true
ToggleSquare.Parent = ScreenGui
addGoldFrame(ToggleSquare, 2, 10, 0.05)

local ToggleFallbackLabel = Instance.new("TextLabel")
ToggleFallbackLabel.Size = UDim2.new(1, -6, 0, 18)
ToggleFallbackLabel.Position = UDim2.new(0, 3, 1, -20)
ToggleFallbackLabel.BackgroundColor3 = Color3.fromRGB(8, 12, 16)
ToggleFallbackLabel.BackgroundTransparency = 0.2
ToggleFallbackLabel.TextColor3 = PALETTE.GoldBright
ToggleFallbackLabel.Font = Enum.Font.GothamBold
ToggleFallbackLabel.TextSize = 11
ToggleFallbackLabel.Text = "hamo👻"
ToggleFallbackLabel.Parent = ToggleSquare
Instance.new("UICorner", ToggleFallbackLabel).CornerRadius = UDim.new(0, 5)

-- Main Frame
local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.Size = UDim2.new(0, 360, 0, 440)
MainFrame.Position = UDim2.new(0, 90, 0.12, 0)
MainFrame.BackgroundColor3 = PALETTE.VoidBg
MainFrame.BorderSizePixel = 0
MainFrame.ClipsDescendants = true
MainFrame.Visible = true
MainFrame.Active = true
MainFrame.Draggable = true
MainFrame.Parent = ScreenGui
addGoldFrame(MainFrame, 2.2, 12, 0.08)

local mainScale = Instance.new("UIScale")
mainScale.Scale = 1
mainScale.Parent = MainFrame

-- Header
local Header = Instance.new("Frame")
Header.Size = UDim2.new(1, -20, 0, 46)
Header.Position = UDim2.new(0, 10, 0, 8)
Header.BackgroundColor3 = PALETTE.HeaderBg
Header.ZIndex = 2
Header.Parent = MainFrame
addGoldFrame(Header, 1.6, 9, 0.12)

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -78, 1, 0)
Title.Position = UDim2.new(0, 14, 0, 0)
Title.BackgroundTransparency = 1
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.TextColor3 = PALETTE.GoldBright
Title.Font = Enum.Font.GothamBlack
Title.TextSize = 16
Title.Text = "HAMO"
Title.ZIndex = 3
Title.Parent = Header

local LangBtn = Instance.new("TextButton")
LangBtn.Size = UDim2.new(0, 56, 0, 30)
LangBtn.Position = UDim2.new(1, -66, 0.5, -15)
LangBtn.BackgroundColor3 = PALETTE.CyanDim
LangBtn.TextColor3 = PALETTE.Cyan
LangBtn.Font = Enum.Font.GothamBold
LangBtn.TextSize = 12
LangBtn.Text = "EN"
LangBtn.ZIndex = 3
LangBtn.Parent = Header
addGoldFrame(LangBtn, 1.2, 7, 0.25)

-- Tabs
local TabBar = Instance.new("Frame")
TabBar.Size = UDim2.new(1, -20, 0, 34)
TabBar.Position = UDim2.new(0, 10, 0, 60)
TabBar.BackgroundTransparency = 1
TabBar.ZIndex = 2
TabBar.Parent = MainFrame

local function makeTabBtn(text, xScale, widthScale)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(widthScale, -4, 1, 0)
	b.Position = UDim2.new(xScale, 2, 0, 0)
	b.BackgroundColor3 = PALETTE.CardBg
	b.TextColor3 = PALETTE.TextMuted
	b.Font = Enum.Font.GothamBold
	b.TextSize = 11
	b.Text = text
	b.ZIndex = 3
	b.Parent = TabBar
	local st = addGoldFrame(b, 1.2, 8, 0.45)
	return b, st
end

local tabMainBtn, tabMainStroke = makeTabBtn("PVP", 0, 0.34)
local tabAtkBtn, tabAtkStroke = makeTabBtn("فاست اتاك", 0.34, 0.33)
local tabSeaBtn, tabSeaStroke = makeTabBtn("البحر", 0.67, 0.33)

local function makePage()
	local sf = Instance.new("ScrollingFrame")
	sf.Size = UDim2.new(1, -20, 1, -108)
	sf.Position = UDim2.new(0, 10, 0, 100)
	sf.BackgroundTransparency = 1
	sf.ScrollBarThickness = 3
	sf.ScrollBarImageColor3 = PALETTE.Cyan
	sf.CanvasSize = UDim2.new(0, 0, 0, 0)
	sf.Visible = false
	sf.ZIndex = 2
	sf.Parent = MainFrame

	local lay = Instance.new("UIListLayout")
	lay.Padding = UDim.new(0, 7)
	lay.Parent = sf

	lay:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		sf.CanvasSize = UDim2.new(0, 0, 0, lay.AbsoluteContentSize.Y + 14)
	end)
	return sf
end

local mainPage = makePage()
local attackPage = makePage()
local seaPage = makePage()
mainPage.Visible = true

local function refreshTabs()
	mainPage.Visible = (Settings.ActiveTab == "PVP")
	attackPage.Visible = (Settings.ActiveTab == "FAST_ATK")
	seaPage.Visible = (Settings.ActiveTab == "THE_SEA")

	local function paint(btn, st, active)
		btn.BackgroundColor3 = active and PALETTE.CardActive or PALETTE.CardBg
		btn.TextColor3 = active and PALETTE.Cyan or PALETTE.TextMuted
		st.Color = active and PALETTE.Cyan or PALETTE.Gold
		st.Transparency = active and 0.12 or 0.55
	end

	paint(tabMainBtn, tabMainStroke, Settings.ActiveTab == "PVP")
	paint(tabAtkBtn, tabAtkStroke, Settings.ActiveTab == "FAST_ATK")
	paint(tabSeaBtn, tabSeaStroke, Settings.ActiveTab == "THE_SEA")
end

tabMainBtn.MouseButton1Click:Connect(function()
	Settings.ActiveTab = "PVP"
	refreshTabs()
end)
tabAtkBtn.MouseButton1Click:Connect(function()
	Settings.ActiveTab = "FAST_ATK"
	refreshTabs()
end)
tabSeaBtn.MouseButton1Click:Connect(function()
	Settings.ActiveTab = "THE_SEA"
	refreshTabs()
end)

-- Quick Aim Box
local QuickCamBox = Instance.new("TextButton")
QuickCamBox.Size = UDim2.new(0, 92, 0, 54)
QuickCamBox.Position = UDim2.new(0.84, 0, 0.36, 0)
QuickCamBox.BackgroundColor3 = PALETTE.VoidBg
QuickCamBox.Text = ""
QuickCamBox.AutoButtonColor = false
QuickCamBox.Visible = false
QuickCamBox.ZIndex = 30
QuickCamBox.Parent = ScreenGui
local qcs = addGoldFrame(QuickCamBox, 1.5, 8, 0.12)

local qTitle = Instance.new("TextLabel")
qTitle.Size = UDim2.new(1, -8, 0, 18)
qTitle.Position = UDim2.new(0, 4, 0, 5)
qTitle.BackgroundTransparency = 1
qTitle.TextColor3 = PALETTE.GoldBright
qTitle.TextSize = 11
qTitle.Text = "ايم بوت"
qTitle.ZIndex = 31
qTitle.Parent = QuickCamBox

local qState = Instance.new("TextLabel")
qState.Size = UDim2.new(1, -8, 0, 18)
qState.Position = UDim2.new(0, 4, 0, 26)
qState.BackgroundTransparency = 1
qState.Font = Enum.Font.GothamBold
qState.TextSize = 12
qState.ZIndex = 31
qState.Parent = QuickCamBox

local function refreshQuickCamBox()
	QuickCamBox.Visible = Settings.AimbotShowBox
	local on = Settings.AimbotEnabled
	qState.Text = on and "مفعّل" or "مقفول"
	qState.TextColor3 = on and PALETTE.Cyan or Color3.fromRGB(255, 75, 105)
	QuickCamBox.BackgroundColor3 = on and PALETTE.CardActive or Color3.fromRGB(26, 12, 16)
	qcs.Color = on and PALETTE.Cyan or Color3.fromRGB(255, 75, 105)
end

QuickCamBox.MouseButton1Click:Connect(function()
	Settings.AimbotEnabled = not Settings.AimbotEnabled
	refreshQuickCamBox()
end)

-- Toggle Menu
local isMenuOpen = true

ToggleSquare.MouseButton1Click:Connect(function()
	isMenuOpen = not isMenuOpen
	MainFrame.Visible = isMenuOpen
end)

-- ==================== UI Helpers ====================
local function createToggleRow(parent, key, initialState, onToggle)
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, -4, 0, 40)
	row.BackgroundColor3 = PALETTE.CardBg
	row.ZIndex = 3
	row.Parent = parent
	addGoldFrame(row, 1.2, 8, 0.22)

	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(1, -72, 1, 0)
	btn.Position = UDim2.new(0, 12, 0, 0)
	btn.BackgroundTransparency = 1
	btn.TextXAlignment = Enum.TextXAlignment.Left
	btn.TextColor3 = PALETTE.TextMain
	btn.TextSize = 13
	btn.Font = Enum.Font.GothamBold
	btn.Text = getText(key)
	btn.ZIndex = 4
	btn.Parent = row

	local pill = Instance.new("TextButton")
	pill.Size = UDim2.new(0, 52, 0, 24)
	pill.Position = UDim2.new(1, -62, 0.5, -12)
	pill.Text = ""
	pill.AutoButtonColor = false
	pill.ZIndex = 4
	pill.Parent = row
	addGoldFrame(pill, 1.1, 999, 0.25)

	local knob = Instance.new("Frame")
	knob.Size = UDim2.new(0, 18, 0, 18)
	knob.Position = UDim2.new(0, 3, 0.5, -9)
	knob.BackgroundColor3 = PALETTE.TextMain
	knob.ZIndex = 5
	knob.Parent = pill
	Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

	local state = initialState

	local function paint(v)
		state = v
		pill.BackgroundColor3 = v and PALETTE.Cyan or Color3.fromRGB(28, 36, 44)
		knob.Position = v and UDim2.new(1, -21, 0.5, -9) or UDim2.new(0, 3, 0.5, -9)
		btn.TextColor3 = v and PALETTE.Cyan or PALETTE.TextMain
		row.BackgroundColor3 = v and PALETTE.CardActive or PALETTE.CardBg
	end

	paint(state)

	local function toggle()
		state = not state
		paint(state)
		if onToggle then onToggle(state) end
	end

	btn.MouseButton1Click:Connect(toggle)
	pill.MouseButton1Click:Connect(toggle)

	return paint
end

-- ===== PVP Page =====
createToggleRow(mainPage, "Speed", Settings.SpeedEnabled, function(v)
	Settings.SpeedEnabled = v
	if not v then
		local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
		if hum then hum.WalkSpeed = 16 end
	end
end)

createToggleRow(mainPage, "Jump", Settings.JumpEnabled, function(v)
	Settings.JumpEnabled = v
	if not v then
		local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.UseJumpPower = false
			hum.JumpHeight = 7.2
		end
	end
end)

createToggleRow(mainPage, "PlayerESP", Settings.PlayerESP, function(v)
	Settings.PlayerESP = v
	updatePlayerESP()
end)

createToggleRow(mainPage, "FruitESP", Settings.FruitESP, function(v)
	setFruitESP(v)
end)

createToggleRow(mainPage, "WaterWalk", Settings.WaterWalk, function(v)
	Settings.WaterWalk = v
end)

createToggleRow(mainPage, "AntiLag", Settings.AntiLagUsed, function(v)
	if v then applyAntiLag() end
end)

createToggleRow(mainPage, "Aimbot", Settings.AimbotShowBox, function(v)
	Settings.AimbotShowBox = v
	Settings.AimbotEnabled = v
	refreshQuickCamBox()
end)

-- ===== Fast Attack Page =====
createToggleRow(attackPage, "FastAttack", Settings.FastAttack, function(v)
	Settings.FastAttack = v
end)

createToggleRow(attackPage, "MultiTarget", Settings.MultiTarget, function(v)
	Settings.MultiTarget = v
end)

createToggleRow(attackPage, "AutoProximity", Settings.AutoProximity, function(v)
	Settings.AutoProximity = v
end)

createToggleRow(attackPage, "AutoFace", Settings.AutoFace, function(v)
	Settings.AutoFace = v
end)

-- ===== Sea Page =====
createToggleRow(seaPage, "BoatSpeed", Settings.BoatSpeedEnabled, function(v)
	Settings.BoatSpeedEnabled = v
end)

-- Language
LangBtn.MouseButton1Click:Connect(function()
	Settings.Lang = (Settings.Lang == "AR") and "EN" or "AR"
	LangBtn.Text = (Settings.Lang == "AR") and "EN" or "AR"
	-- يمكن تحديث النصوص لاحقًا
end)

print("✅ HAMO Hub Loaded Successfully")
