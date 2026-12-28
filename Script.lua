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
local SPEED_PRESETS = { 100, 300, 500 }
local JUMP_PRESETS = { 100, 300, 500 }

local Settings = {
	Lang = "EN",
	SpeedEnabled = false,
	SpeedValue = 100,
	JumpEnabled = false,
	JumpValue = 100,
	WaterWalk = true,
	PlayerESP = false,
	FruitESP = false,
	MaxAimDist = 250,
	AntiLagUsed = false,
	ActiveTab = "MAIN",

	-- نظام Aimbot + Silent Aim (من ZEZ)
	AimMenuEnabled = false,
	SilentAim = true,
	CamAimbot = false,
	TeamCheck = false,
	Smoothness = 0.25,
	TargetPart = "Head", -- "Head" أو "HumanoidRootPart"
	AimQuickEnabled = true,

	-- Fast Attack (من ZEZ)
	FastAttack = false,
	AutoProximity = true,
	MultiTarget = true,
	AutoFace = false,
	AttackDelay = 0.06,
	AttackRange = 75,
	MaxTargets = 12,

	-- The Sea (من ZEZ - حد أقصى 500)
	BoatSpeedEnabled = false,
	BoatSpeed = 120
}

local Texts = {
	EN = {
		Title = "ROOT@HAMO_HUB:~# WATER_ON",
		LangBtn = "AR",
		AntiLag = "> EXEC: ANTI_LAG",
		AntiLagDone = "[OK] ANTI_LAG_ACTIVE",
		WaterWalk = "WATER_WALK",
		Speed = "SPEED",
		Jump = "JUMP",
		PlayerESP = "ESP_PLAYERS",
		FruitESP = "ESP_FRUITS",
		AimHub = "ZEZ_AIM_HUB",
		SilentAim = "SILENT_360",
		CamLock = "CAM_LOCK",
		TeamCheck = "TEAM_CHECK",
		TargetPart = "TARGET_PART",
		TabMain = "MAIN",
		TabAttack = "FAST_ATK",
		TabSea = "THE_SEA",
		FastAttack = "FAST_ATTACK",
		MultiTarget = "MULTI_TARGET",
		AutoProximity = "AUTO_PROX",
		AutoFace = "AUTO_FACE_NPC",
		BoatSpeed = "BOAT_SPEED",
		QuickAimTitle = "DRAGON/EYE",
		On = "ON",
		Off = "OFF"
	},
	AR = {
		Title = "HAMO HUB • تحكم التيرمينال",
		LangBtn = "EN",
		AntiLag = "⚡ تقليل اللاج",
		AntiLagDone = "✓ تم تقليل اللاج",
		WaterWalk = "الوقوف على الماء",
		Speed = "السرعة",
		Jump = "القفز",
		PlayerESP = "كشف اللاعبين",
		FruitESP = "كشف الفواكه",
		AimHub = "قائمة الإيم (ZEZ)",
		SilentAim = "سايلنت 360",
		CamLock = "قفل الكاميرا",
		TeamCheck = "فحص الفريق",
		TargetPart = "نقطة الهدف",
		TabMain = "الرئيسية",
		TabAttack = "فاست أتاك",
		TabSea = "البحر",
		FastAttack = "هجوم سريع",
		MultiTarget = "استهداف متعدد",
		AutoProximity = "تفعيل عند القرب",
		AutoFace = "توجيه للـ NPC",
		BoatSpeed = "سرعة القارب",
		QuickAimTitle = "عين ناروتو",
		On = "مفعّل",
		Off = "مقفول"
	}
}

local function getText(key)
	local dict = Texts[Settings.Lang] or Texts.EN
	return dict[key] or Texts.EN[key]
end

local function getFont()
	return (Settings.Lang == "AR") and Enum.Font.GothamBold or Enum.Font.Code
end

local parentGui = (gethui and gethui()) or LocalPlayer:WaitForChild("PlayerGui")
if parentGui:FindFirstChild("HamoHubGui") then
	parentGui.HamoHubGui:Destroy()
end

-- سحب مرن يدعم الماوس واللمس مع تمييز النقرة عن السحب
local function makeDraggable(guiObject, onClick)
	local dragging = false
	local dragInput = nil
	local dragStart = Vector2.zero
	local startPos = UDim2.new()
	local moved = false

	guiObject.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			moved = false
			dragStart = Vector2.new(input.Position.X, input.Position.Y)
			startPos = guiObject.Position
			dragInput = input

			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
					if not moved and onClick then
						onClick()
					end
				end
			end)
		end
	end)

	guiObject.InputChanged:Connect(function(input)
		if input == dragInput and (input.UserInputType == Enum.UserInputType.MouseMovement
			or input.UserInputType == Enum.UserInputType.Touch) then
			if not dragging then return end
			local delta = Vector2.new(input.Position.X, input.Position.Y) - dragStart
			if delta.Magnitude > 6 then
				moved = true
			end
			guiObject.Position = UDim2.new(
				startPos.X.Scale,
				startPos.X.Offset + delta.X,
				startPos.Y.Scale,
				startPos.Y.Offset + delta.Y
			)
		end
	end)
end

-- ===== 1) منصة الماء =====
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
	Camera = Workspace.CurrentCamera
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
		waterPart.Position = Vector3.new(
			root.Position.X,
			WATER_SURFACE_Y - (WATER_THICKNESS / 2),
			root.Position.Z
		)
	else
		waterPart.CanCollide = false
		waterPart.Position = Vector3.new(0, -500, 0)
	end
end)

-- دالة اختيار نقطة الجسم الصحيحة (مركز الجسم مش الرأس)
local function getBodyAimPart(character)
	if not character then return nil end
	return character:FindFirstChild("UpperTorso")
		or character:FindFirstChild("Torso")
		or character:FindFirstChild("HumanoidRootPart")
		or character:FindFirstChild("Head")
end

-- أقرب لاعب حيّ (360 درجة بدون اشتراط يكون قدام الكاميرا)
local currentTargetPart = nil

local function getClosestTarget()
	local myChar = LocalPlayer.Character
	local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
	if not myRoot then return nil end

	local closestPart = nil
	local shortestDist = Settings.MaxAimDist

	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer and plr.Character then
			if Settings.TeamCheck and plr.Team == LocalPlayer.Team then
				continue
			end
			local hum = plr.Character:FindFirstChildOfClass("Humanoid")
			local part = plr.Character:FindFirstChild(Settings.TargetPart)
				or getBodyAimPart(plr.Character)
			if hum and hum.Health > 0 and part then
				local dist = (myRoot.Position - part.Position).Magnitude
				if dist < shortestDist then
					shortestDist = dist
					closestPart = part
				end
			end
		end
	end

	return closestPart
end

-- ===== السرعة + القفز + نظام Aimbot (من ZEZ) =====
local lastTargetScan = 0

RunService.RenderStepped:Connect(function(dt)
	local char = LocalPlayer.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	Camera = Workspace.CurrentCamera

	if hum then
		if Settings.SpeedEnabled then
			hum.WalkSpeed = tonumber(Settings.SpeedValue) or 100
		end
		if Settings.JumpEnabled then
			hum.UseJumpPower = true
			hum.JumpPower = tonumber(Settings.JumpValue) or 100
		end
	end

	if os.clock() - lastTargetScan > 0.08 then
		lastTargetScan = os.clock()
		currentTargetPart = getClosestTarget()
	end

	if Settings.AimMenuEnabled and Settings.AimQuickEnabled and Settings.CamAimbot
		and Camera and currentTargetPart and currentTargetPart.Parent then
		local targetCF = CFrame.new(Camera.CFrame.Position, currentTargetPart.Position)
		local alpha = math.clamp(Settings.Smoothness * (dt * 60), 0, 1)
		Camera.CFrame = Camera.CFrame:Lerp(targetCF, alpha)
	end
end)

-- توجيه الرمي/الريموتات للهدف (Silent Aim 360 من ZEZ)
do
	local function isNoise(self)
		local n = self.Name
		return string.find(n, "Analytics", 1, true)
			or string.find(n, "HumanoidActivity", 1, true)
			or string.find(n, "Ping", 1, true)
			or string.find(n, "Telemetry", 1, true)
			or n == "Location"
	end

	if hookmetamethod and getnamecallmethod then
		local oldNamecall
		oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
			local method = getnamecallmethod()

			if Settings.AimMenuEnabled and Settings.AimQuickEnabled and Settings.SilentAim
				and currentTargetPart and currentTargetPart.Parent then
				local targetPos = currentTargetPart.Position

				if (method == "FireServer" or method == "InvokeServer") and not isNoise(self) then
					local args = { ... }
					local cam = Workspace.CurrentCamera
					local modified = false

					for i = 1, #args do
						local v = args[i]
						local t = typeof(v)
						if t == "CFrame" then
							args[i] = CFrame.new(v.Position, targetPos)
							modified = true
						elseif t == "Vector3" then
							if cam and v.Magnitude > 0.5 and v.Magnitude < 1.5 then
								args[i] = (targetPos - cam.CFrame.Position).Unit
								modified = true
							elseif v.Magnitude > 5 then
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

			return oldNamecall(self, ...)
		end)
	end
end

-- ===== FAST ATTACK + THE SEA (من ZEZ) =====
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
				table.insert(out, { model = m, part = hrp, dist = d })
			end
		end
	end
	table.sort(out, function(a, b) return a.dist < b.dist end)
	if #out > Settings.MaxTargets then
		local t = {}
		for i = 1, Settings.MaxTargets do t[i] = out[i] end
		return t
	end
	return out
end

local function clickTool(tool)
	if not UserInputService.TouchEnabled then
		if type(mouse1click) == "function" then pcall(mouse1click) end
		if vim then
			pcall(function()
				local vp = (Camera and Camera.ViewportSize) or Vector2.new(800, 600)
				vim:SendMouseButtonEvent(vp.X * 0.5, vp.Y * 0.5, 0, true, game, 1)
				vim:SendMouseButtonEvent(vp.X * 0.5, vp.Y * 0.5, 0, false, game, 1)
			end)
		end
	end
	if tool then pcall(function() tool:Activate() end) end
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

	local net = ReplicatedStorage:FindFirstChild("Modules")
	net = net and net:FindFirstChild("Net")
	if net then
		local regAtk = net:FindFirstChild("RE/RegisterAttack")
		local regHit = net:FindFirstChild("RE/RegisterHit")
		if regAtk then pcall(function() regAtk:FireServer(0) end) end
		if regHit then
			local parts = {}
			for _, e in ipairs(targets) do table.insert(parts, { e.model, e.part }) end
			if Settings.MultiTarget then
				for _, e in ipairs(targets) do
					pcall(function() regHit:FireServer(e.part, parts) end)
				end
			else
				pcall(function() regHit:FireServer(focus.part, { { focus.model, focus.part } }) end)
			end
		end
	end

	clickTool(tool)
end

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
		local thr = (seat.ThrottleFloat ~= 0 and seat.ThrottleFloat) or seat.Throttle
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
	if boat then
		for _, d in ipairs(boat:GetDescendants()) do
			if d:IsA("BodyVelocity") then
				d.MaxForce = Vector3.new(1e5, 0, 1e5)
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

-- تقليل اللاج
local function applyAntiLag()
	if Settings.AntiLagUsed then return end
	Settings.AntiLagUsed = true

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
end

local function getDistance(targetPos)
	local root = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
	if not root or not targetPos then return 0 end
	return math.floor((root.Position - targetPos).Magnitude)
end

local function getTeamColor(plr)
	local teamName = plr.Team and string.lower(plr.Team.Name) or ""
	if string.find(teamName, "marine", 1, true) then
		return Color3.fromRGB(0, 229, 255)
	end
	return Color3.fromRGB(255, 42, 85)
end

-- ESP اللاعبين
local function clearPlayerESP()
	for _, plr in ipairs(Players:GetPlayers()) do
		local body = plr.Character and getBodyAimPart(plr.Character)
		local existing = body and body:FindFirstChild("HamoPlayerESP")
		if existing then existing:Destroy() end
	end
end

local function updatePlayerESP()
	if not Settings.PlayerESP then
		clearPlayerESP()
		return
	end

	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer and plr.Character then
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
			elseif body and body:FindFirstChild("HamoPlayerESP") then
				body.HamoPlayerESP:Destroy()
			end
		end
	end
end

-- ESP الفواكه
local blockedWords = {
	"dealer", "gacha", "shop", "random", "vendor", "npc", "quest", "raid",
	"mastery", "awakening", "title", "boat", "ship", "island", "boss",
	"arena", "door", "tree", "rock", "water", "ocean", "spawn", "mesh", "cylinder"
}

local function hasBlockedWord(text)
	local lower = " " .. string.lower(text or "") .. " "
	for _, w in ipairs(blockedWords) do
		if string.find(lower, " " .. w .. " ", 1, true) then
			return true
		end
	end
	return false
end

local function isInsideNPCOrShop(obj)
	local cur = obj
	while cur and cur ~= Workspace do
		local n = string.lower(cur.Name)
		if n == "npcs" or hasBlockedWord(n) then
			return true
		end
		if cur:IsA("Model") and cur:FindFirstChildOfClass("Humanoid") and not Players:GetPlayerFromCharacter(cur) then
			return true
		end
		cur = cur.Parent
	end
	return false
end

local function cleanFruitName(rawName)
	local name = tostring(rawName or "")
	name = name:gsub("%s*[Ff][Rr][Uu][Ii][Tt]%s*", " ")
	name = name:gsub("^%s+", ""):gsub("%s+$", "")
	return name
end

local function getSpawnedFruitEntry(obj)
	if not obj or not obj.Parent or isInsideNPCOrShop(obj) then return nil end

	local cur = obj
	while cur and cur ~= Workspace do
		if cur:IsA("Backpack") or Players:GetPlayerFromCharacter(cur) then
			return nil
		end
		cur = cur.Parent
	end

	if obj:IsA("Tool") then
		local handle = obj:FindFirstChild("Handle")
		if handle and handle:IsA("BasePart") and string.find(string.lower(obj.Name), "fruit", 1, true) then
			local clean = cleanFruitName(obj.Name)
			if clean ~= "" and not hasBlockedWord(clean) then
				return obj, handle, clean
			end
		end
	elseif obj:IsA("Model") then
		local raw = tostring(obj:GetAttribute("FruitName") or obj.Name)
		if string.find(string.lower(raw), "fruit", 1, true) or obj:GetAttribute("FruitName") ~= nil then
			if obj:FindFirstChildOfClass("Humanoid") then return nil end
			local anchor = obj.PrimaryPart or obj:FindFirstChild("Handle") or obj:FindFirstChildWhichIsA("BasePart")
			local clean = cleanFruitName(raw)
			if anchor and clean ~= "" and not hasBlockedWord(clean) then
				return obj, anchor, clean
			end
		end
	end

	return nil
end

local fruitTags = {}
local fruitConns = {}

local function clearFruitESP()
	for container, bill in pairs(fruitTags) do
		if bill and bill.Parent then bill:Destroy() end
		fruitTags[container] = nil
	end
end

local function attachFruitTag(container, anchor, cleanName)
	local bill = fruitTags[container]
	if not bill or not bill.Parent then
		bill = Instance.new("BillboardGui")
		bill.Name = "HamoFruitESP"
		bill.Size = UDim2.new(0, 160, 0, 30)
		bill.StudsOffset = Vector3.new(0, 2.3, 0)
		bill.AlwaysOnTop = true
		bill.Parent = container

		local lbl = Instance.new("TextLabel")
		lbl.Name = "Label"
		lbl.Size = UDim2.new(1, 0, 1, 0)
		lbl.BackgroundTransparency = 1
		lbl.TextColor3 = Color3.fromRGB(0, 255, 102)
		lbl.TextStrokeTransparency = 0.2
		lbl.TextSize = 15
		lbl.Parent = bill

		fruitTags[container] = bill
	end

	bill.Adornee = anchor
	local lbl = bill:FindFirstChild("Label")
	if lbl then
		lbl.Font = getFont()
		lbl.Text = cleanName
	end
end

local function initialFruitScan()
	if not Settings.FruitESP then return end
	local alive = {}
	for _, obj in ipairs(Workspace:GetDescendants()) do
		if obj:IsA("Tool") or obj:IsA("Model") then
			local container, anchor, cleanName = getSpawnedFruitEntry(obj)
			if container and anchor and cleanName then
				alive[container] = true
				attachFruitTag(container, anchor, cleanName)
			end
		end
	end
	for container, bill in pairs(fruitTags) do
		if not alive[container] then
			if bill and bill.Parent then bill:Destroy() end
			fruitTags[container] = nil
		end
	end
end

local function setFruitESP(enabled)
	Settings.FruitESP = enabled
	for _, conn in ipairs(fruitConns) do
		conn:Disconnect()
	end
	table.clear(fruitConns)

	if not enabled then
		clearFruitESP()
		return
	end

	table.insert(fruitConns, Workspace.DescendantAdded:Connect(function(obj)
		if obj:IsA("Tool") or obj:IsA("Model") then
			task.defer(function()
				if not Settings.FruitESP then return end
				local container, anchor, cleanName = getSpawnedFruitEntry(obj)
				if container and anchor and cleanName then
					attachFruitTag(container, anchor, cleanName)
				end
			end)
		end
	end))

	table.insert(fruitConns, Workspace.DescendantRemoving:Connect(function(obj)
		local bill = fruitTags[obj]
		if bill then
			if bill.Parent then bill:Destroy() end
			fruitTags[obj] = nil
		end
	end))

	task.spawn(initialFruitScan)
end

task.spawn(function()
	while task.wait(1.5) do
		if Settings.PlayerESP then updatePlayerESP() end
	end
end)

Players.PlayerRemoving:Connect(function(plr)
	local body = plr.Character and getBodyAimPart(plr.Character)
	if body and body:FindFirstChild("HamoPlayerESP") then
		body.HamoPlayerESP:Destroy()
	end
end)

-- ===== الواجهة (نفس الشكل الأصلي) =====
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "HamoHubGui"
ScreenGui.ResetOnSpawn = false
ScreenGui.Parent = parentGui

local ToggleSquare = Instance.new("TextButton")
ToggleSquare.Size = UDim2.new(0, 54, 0, 54)
ToggleSquare.Position = UDim2.new(0, 14, 0.38, 0)
ToggleSquare.BackgroundColor3 = Color3.fromRGB(8, 10, 8)
ToggleSquare.TextColor3 = Color3.fromRGB(0, 255, 102)
ToggleSquare.Font = Enum.Font.Code
ToggleSquare.TextSize = 12
ToggleSquare.Text = ">_HAMO"
ToggleSquare.Active = true
ToggleSquare.Draggable = true
ToggleSquare.Parent = ScreenGui
Instance.new("UICorner", ToggleSquare).CornerRadius = UDim.new(0, 8)

local ts = Instance.new("UIStroke")
ts.Color = Color3.fromRGB(0, 229, 255)
ts.Thickness = 1.5
ts.Parent = ToggleSquare

local MainFrame = Instance.new("Frame")
MainFrame.Size = UDim2.new(0, 344, 0, 412)
MainFrame.Position = UDim2.new(0, 78, 0.18, 0)
MainFrame.BackgroundColor3 = Color3.fromRGB(8, 11, 9)
MainFrame.BorderSizePixel = 0
MainFrame.ClipsDescendants = true
MainFrame.Visible = false
MainFrame.Active = true
MainFrame.Draggable = true
MainFrame.Parent = ScreenGui
Instance.new("UICorner", MainFrame).CornerRadius = UDim.new(0, 10)

local fs = Instance.new("UIStroke")
fs.Color = Color3.fromRGB(0, 255, 102)
fs.Thickness = 1.6
fs.Transparency = 0.2
fs.Parent = MainFrame

local mainScale = Instance.new("UIScale")
mainScale.Scale = 0.82
mainScale.Parent = MainFrame

local scanLine = Instance.new("Frame")
scanLine.Size = UDim2.new(1, 0, 0, 3)
scanLine.Position = UDim2.new(0, 0, 0, 0)
scanLine.BackgroundColor3 = Color3.fromRGB(0, 229, 255)
scanLine.BorderSizePixel = 0
scanLine.BackgroundTransparency = 1
scanLine.ZIndex = 20
scanLine.Parent = MainFrame

local Header = Instance.new("Frame")
Header.Size = UDim2.new(1, -16, 0, 42)
Header.Position = UDim2.new(0, 8, 0, 6)
Header.BackgroundColor3 = Color3.fromRGB(12, 16, 13)
Header.Parent = MainFrame
Instance.new("UICorner", Header).CornerRadius = UDim.new(0, 8)

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -74, 1, 0)
Title.Position = UDim2.new(0, 10, 0, 0)
Title.BackgroundTransparency = 1
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.TextColor3 = Color3.fromRGB(0, 255, 102)
Title.TextSize = 13
Title.Text = getText("Title")
Title.Parent = Header

local LangBtn = Instance.new("TextButton")
LangBtn.Size = UDim2.new(0, 56, 0, 30)
LangBtn.Position = UDim2.new(1, -64, 0.5, -15)
LangBtn.BackgroundColor3 = Color3.fromRGB(10, 24, 28)
LangBtn.TextColor3 = Color3.fromRGB(0, 229, 255)
LangBtn.Font = Enum.Font.GothamBold
LangBtn.TextSize = 12
LangBtn.Text = getText("LangBtn")
LangBtn.Parent = Header
Instance.new("UICorner", LangBtn).CornerRadius = UDim.new(0, 7)

local ls = Instance.new("UIStroke")
ls.Color = Color3.fromRGB(0, 229, 255)
ls.Thickness = 1.2
ls.Parent = LangBtn

-- شريط التبويبات
local TabBar = Instance.new("Frame")
TabBar.Size = UDim2.new(1, -16, 0, 30)
TabBar.Position = UDim2.new(0, 8, 0, 52)
TabBar.BackgroundTransparency = 1
TabBar.Parent = MainFrame

local function makeTabBtn(text, xScale, widthScale)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(widthScale, -4, 1, 0)
	b.Position = UDim2.new(xScale, 2, 0, 0)
	b.BackgroundColor3 = Color3.fromRGB(13, 17, 14)
	b.TextColor3 = Color3.fromRGB(180, 210, 190)
	b.Font = Enum.Font.GothamBold
	b.TextSize = 11
	b.Text = text
	b.Parent = TabBar
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 7)

	local st = Instance.new("UIStroke")
	st.Color = Color3.fromRGB(0, 255, 102)
	st.Thickness = 1
	st.Transparency = 0.65
	st.Parent = b
	return b, st
end

local tabMainBtn, tabMainStroke = makeTabBtn(getText("TabMain"), 0, 0.34)
local tabAtkBtn, tabAtkStroke   = makeTabBtn(getText("TabAttack"), 0.34, 0.33)
local tabSeaBtn, tabSeaStroke   = makeTabBtn(getText("TabSea"), 0.67, 0.33)

local function makePage()
	local sf = Instance.new("ScrollingFrame")
	sf.Size = UDim2.new(1, -16, 1, -94)
	sf.Position = UDim2.new(0, 8, 0, 88)
	sf.BackgroundTransparency = 1
	sf.ScrollBarThickness = 4
	sf.ScrollBarImageColor3 = Color3.fromRGB(0, 255, 102)
	sf.CanvasSize = UDim2.new(0, 0, 0, 0)
	sf.Parent = MainFrame

	local lay = Instance.new("UIListLayout")
	lay.Padding = UDim.new(0, 8)
	lay.Parent = sf

	lay:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		sf.CanvasSize = UDim2.new(0, 0, 0, lay.AbsoluteContentSize.Y + 10)
	end)
	return sf
end

local mainPage = makePage()
local attackPage = makePage()
local seaPage = makePage()

local function refreshTabs()
	mainPage.Visible = (Settings.ActiveTab == "MAIN")
	attackPage.Visible = (Settings.ActiveTab == "FAST_ATK")
	seaPage.Visible = (Settings.ActiveTab == "THE_SEA")

	local function paintTab(btn, st, active)
		btn.Font = getFont()
		btn.BackgroundColor3 = active and Color3.fromRGB(15, 30, 20) or Color3.fromRGB(13, 17, 14)
		btn.TextColor3 = active and Color3.fromRGB(0, 255, 102) or Color3.fromRGB(170, 205, 180)
		st.Transparency = active and 0.25 or 0.7
	end

	tabMainBtn.Text = getText("TabMain")
	tabAtkBtn.Text = getText("TabAttack")
	tabSeaBtn.Text = getText("TabSea")

	paintTab(tabMainBtn, tabMainStroke, Settings.ActiveTab == "MAIN")
	paintTab(tabAtkBtn, tabAtkStroke, Settings.ActiveTab == "FAST_ATK")
	paintTab(tabSeaBtn, tabSeaStroke, Settings.ActiveTab == "THE_SEA")
end

tabMainBtn.MouseButton1Click:Connect(function() Settings.ActiveTab = "MAIN"; refreshTabs() end)
tabAtkBtn.MouseButton1Click:Connect(function() Settings.ActiveTab = "FAST_ATK"; refreshTabs() end)
tabSeaBtn.MouseButton1Click:Connect(function() Settings.ActiveTab = "THE_SEA"; refreshTabs() end)

-- ===== مربع الإيم الصغير القابل للسحب + أنيميشن عين التنين المقفولة / عيون ناروتو =====
local QuickAimBox = Instance.new("TextButton")
QuickAimBox.Name = "HamoQuickAimBox"
QuickAimBox.Size = UDim2.new(0, 102, 0, 74)
QuickAimBox.Position = UDim2.new(0.83, 0, 0.34, 0)
QuickAimBox.BackgroundColor3 = Color3.fromRGB(8, 11, 9)
QuickAimBox.Text = ""
QuickAimBox.AutoButtonColor = false
QuickAimBox.Visible = false
QuickAimBox.ZIndex = 30
QuickAimBox.Parent = ScreenGui
Instance.new("UICorner", QuickAimBox).CornerRadius = UDim.new(0, 10)

local qas = Instance.new("UIStroke")
qas.Color = Color3.fromRGB(0, 255, 102)
qas.Thickness = 1.6
qas.Parent = QuickAimBox

local eyeViewport = Instance.new("Frame")
eyeViewport.Size = UDim2.new(1, -12, 0, 38)
eyeViewport.Position = UDim2.new(0, 6, 0, 6)
eyeViewport.BackgroundColor3 = Color3.fromRGB(12, 16, 13)
eyeViewport.ClipsDescendants = true
eyeViewport.ZIndex = 31
eyeViewport.Parent = QuickAimBox
Instance.new("UICorner", eyeViewport).CornerRadius = UDim.new(0, 7)

-- جفن / شكل العين
local eyeOuter = Instance.new("Frame")
eyeOuter.AnchorPoint = Vector2.new(0.5, 0.5)
eyeOuter.Position = UDim2.new(0.5, 0, 0.5, 0)
eyeOuter.Size = UDim2.new(0.86, 0, 0.22, 0)
eyeOuter.BackgroundColor3 = Color3.fromRGB(255, 45, 65)
eyeOuter.ZIndex = 32
eyeOuter.Parent = eyeViewport
Instance.new("UICorner", eyeOuter).CornerRadius = UDim.new(1, 0)

local eyeStroke = Instance.new("UIStroke")
eyeStroke.Color = Color3.fromRGB(255, 120, 135)
eyeStroke.Thickness = 1.4
eyeStroke.Parent = eyeOuter

-- قزحية العين (تظهر عند الفتح)
local eyeIris = Instance.new("Frame")
eyeIris.AnchorPoint = Vector2.new(0.5, 0.5)
eyeIris.Position = UDim2.new(0.5, 0, 0.5, 0)
eyeIris.Size = UDim2.new(0, 24, 0, 24)
eyeIris.BackgroundColor3 = Color3.fromRGB(215, 20, 42)
eyeIris.Visible = false
eyeIris.ZIndex = 33
eyeIris.Parent = eyeOuter
Instance.new("UICorner", eyeIris).CornerRadius = UDim.new(1, 0)

local irisStroke = Instance.new("UIStroke")
irisStroke.Color = Color3.fromRGB(15, 15, 18)
irisStroke.Thickness = 1.8
irisStroke.Parent = eyeIris

-- نقاط التوموي / حلقات الرينغان
local tomo1 = Instance.new("Frame")
tomo1.AnchorPoint = Vector2.new(0.5, 0.5)
tomo1.Position = UDim2.new(0.5, 0, 0.18, 0)
tomo1.Size = UDim2.new(0, 5, 0, 5)
tomo1.BackgroundColor3 = Color3.fromRGB(12, 12, 14)
tomo1.ZIndex = 34
tomo1.Parent = eyeIris
Instance.new("UICorner", tomo1).CornerRadius = UDim.new(1, 0)

local tomo2 = Instance.new("Frame")
tomo2.AnchorPoint = Vector2.new(0.5, 0.5)
tomo2.Position = UDim2.new(0.82, 0, 0.72, 0)
tomo2.Size = UDim2.new(0, 5, 0, 5)
tomo2.BackgroundColor3 = Color3.fromRGB(12, 12, 14)
tomo2.ZIndex = 34
tomo2.Parent = eyeIris
Instance.new("UICorner", tomo2).CornerRadius = UDim.new(1, 0)

local tomo3 = Instance.new("Frame")
tomo3.AnchorPoint = Vector2.new(0.5, 0.5)
tomo3.Position = UDim2.new(0.18, 0, 0.72, 0)
tomo3.Size = UDim2.new(0, 5, 0, 5)
tomo3.BackgroundColor3 = Color3.fromRGB(12, 12, 14)
tomo3.ZIndex = 34
tomo3.Parent = eyeIris
Instance.new("UICorner", tomo3).CornerRadius = UDim.new(1, 0)

local pupil = Instance.new("Frame")
pupil.AnchorPoint = Vector2.new(0.5, 0.5)
pupil.Position = UDim2.new(0.5, 0, 0.5, 0)
pupil.Size = UDim2.new(0, 8, 0, 8)
pupil.BackgroundColor3 = Color3.fromRGB(12, 12, 14)
pupil.ZIndex = 35
pupil.Parent = eyeIris
Instance.new("UICorner", pupil).CornerRadius = UDim.new(1, 0)

local qEyeLabel = Instance.new("TextLabel")
qEyeLabel.Size = UDim2.new(1, -8, 0, 22)
qEyeLabel.Position = UDim2.new(0, 4, 0, 47)
qEyeLabel.BackgroundTransparency = 1
qEyeLabel.Font = Enum.Font.GothamBold
qEyeLabel.TextSize = 10
qEyeLabel.ZIndex = 31
qEyeLabel.Parent = QuickAimBox

local NARUTO_EYES = {
	{ name = "SHARINGAN",  iris = Color3.fromRGB(220, 24, 42),  outer = Color3.fromRGB(245, 235, 235), ring = Color3.fromRGB(255, 45, 65),  pupil = Color3.fromRGB(12, 12, 14),  tomoe = true },
	{ name = "MANGEKYOU",  iris = Color3.fromRGB(185, 10, 28),  outer = Color3.fromRGB(255, 140, 145), ring = Color3.fromRGB(255, 20, 40),  pupil = Color3.fromRGB(8, 8, 10),    tomoe = true },
	{ name = "RINNEGAN",   iris = Color3.fromRGB(158, 118, 225), outer = Color3.fromRGB(218, 205, 245), ring = Color3.fromRGB(175, 120, 255), pupil = Color3.fromRGB(35, 22, 65),  tomoe = false },
	{ name = "SAGE_EYE",   iris = Color3.fromRGB(255, 198, 35),  outer = Color3.fromRGB(255, 246, 205), ring = Color3.fromRGB(255, 165, 20),  pupil = Color3.fromRGB(235, 95, 10),  tomoe = false }
}

local eyeAnimToken = 0
local eyeSpinConn = nil
local currentEyeIdx = 1

local function stopEyeSpin()
	if eyeSpinConn then
		eyeSpinConn:Disconnect()
		eyeSpinConn = nil
	end
end

local function animateDragonClosedEye()
	eyeAnimToken += 1
	stopEyeSpin()

	qEyeLabel.Text = "DRAGON EYE • OFF"
	qEyeLabel.TextColor3 = Color3.fromRGB(255, 95, 110)
	qas.Color = Color3.fromRGB(180, 45, 60)
	QuickAimBox.BackgroundColor3 = Color3.fromRGB(16, 10, 12)

	eyeIris.Visible = false
	TweenService:Create(eyeOuter, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = UDim2.new(0.84, 0, 0.14, 0),
		BackgroundColor3 = Color3.fromRGB(120, 25, 38)
	}):Play()
	eyeStroke.Color = Color3.fromRGB(220, 55, 75)
end

local function animateNarutoOpenEye()
	eyeAnimToken += 1
	local myToken = eyeAnimToken
	stopEyeSpin()

	currentEyeIdx = (currentEyeIdx % #NARUTO_EYES) + 1
	local eyeData = NARUTO_EYES[currentEyeIdx]

	qEyeLabel.Text = eyeData.name
	qEyeLabel.TextColor3 = eyeData.ring
	qas.Color = eyeData.ring
	QuickAimBox.BackgroundColor3 = Color3.fromRGB(10, 14, 18)

	eyeOuter.BackgroundColor3 = eyeData.outer
	eyeStroke.Color = eyeData.ring
	eyeIris.BackgroundColor3 = eyeData.iris
	pupil.BackgroundColor3 = eyeData.pupil
	tomo1.Visible = eyeData.tomoe
	tomo2.Visible = eyeData.tomoe
	tomo3.Visible = eyeData.tomoe

	-- فتح الجفن
	local openTween = TweenService:Create(eyeOuter, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Size = UDim2.new(0.90, 0, 0.88, 0)
	})
	openTween:Play()

	task.delay(0.11, function()
		if eyeAnimToken ~= myToken then return end
		eyeIris.Visible = true
		eyeIris.Size = UDim2.new(0, 4, 0, 4)
		TweenService:Create(eyeIris, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Size = UDim2.new(0, 28, 0, 28)
		}):Play()
	end)

	-- دوران خفيف للعين المفعلة
	eyeSpinConn = RunService.RenderStepped:Connect(function(dt)
		if eyeAnimToken ~= myToken or not QuickAimBox.Visible then return end
		eyeIris.Rotation = (eyeIris.Rotation + dt * 95) % 360
	end)
end

local function refreshQuickAimBox()
	QuickAimBox.Visible = Settings.AimMenuEnabled
	if not Settings.AimMenuEnabled then
		stopEyeSpin()
		return
	end
	if Settings.AimQuickEnabled then
		animateNarutoOpenEye()
	else
		animateDragonClosedEye()
	end
end

local refreshUIList = {}
local syncAimUI = nil

makeDraggable(QuickAimBox, function()
	Settings.AimQuickEnabled = not Settings.AimQuickEnabled
	refreshQuickAimBox()
	if syncAimUI then syncAimUI() end
end)

local typeToken = 0
local function typeTitle(fullText)
	typeToken += 1
	local myToken = typeToken
	Title.Text = ""
	task.spawn(function()
		for i = 1, #fullText do
			if typeToken ~= myToken then return end
			Title.Text = string.sub(fullText, 1, i) .. "_"
			task.wait(0.012)
		end
		if typeToken == myToken then
			Title.Text = fullText
		end
	end)
end

local isMenuOpen = false
local animBusy = false

local function setMenuVisible(open)
	if animBusy or isMenuOpen == open then return end
	animBusy = true
	isMenuOpen = open

	if open then
		MainFrame.Visible = true
		MainFrame.BackgroundTransparency = 0.75
		mainScale.Scale = 0.78
		scanLine.Position = UDim2.new(0, 0, 0, 0)
		scanLine.BackgroundTransparency = 0.1

		TweenService:Create(mainScale, TweenInfo.new(0.26, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		TweenService:Create(MainFrame, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 0 }):Play()
		TweenService:Create(fs, TweenInfo.new(0.22, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { Color = Color3.fromRGB(0, 229, 255) }):Play()
		task.delay(0.22, function()
			TweenService:Create(fs, TweenInfo.new(0.32, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { Color = Color3.fromRGB(0, 255, 102) }):Play()
		end)

		TweenService:Create(scanLine, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = UDim2.new(0, 0, 1, 0),
			BackgroundTransparency = 1
		}):Play()
		typeTitle(getText("Title"))

		task.delay(0.28, function()
			animBusy = false
		end)
	else
		typeToken += 1
		TweenService:Create(mainScale, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Scale = 0.82 }):Play()
		local fade = TweenService:Create(MainFrame, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { BackgroundTransparency = 0.9 })
		fade:Play()
		fade.Completed:Connect(function()
			if not isMenuOpen then
				MainFrame.Visible = false
			end
			animBusy = false
		end)
	end
end

ToggleSquare.MouseButton1Click:Connect(function()
	TweenService:Create(ToggleSquare, TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.new(0, 48, 0, 48) }):Play()
	task.delay(0.08, function()
		TweenService:Create(ToggleSquare, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = UDim2.new(0, 54, 0, 54) }):Play()
	end)
	setMenuVisible(not isMenuOpen)
end)

local function createToggleRow(parent, key, defaultVal, initialState, hasInput, onToggle, onInput, getter, customTextFn)
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, -4, 0, 38)
	row.BackgroundTransparency = 1
	row.Parent = parent

	local btn = Instance.new("TextButton")
	btn.Size = hasInput and UDim2.new(0.66, -4, 1, 0) or UDim2.new(1, 0, 1, 0)
	btn.BackgroundColor3 = Color3.fromRGB(13, 17, 14)
	btn.TextColor3 = Color3.fromRGB(200, 255, 215)
	btn.TextSize = 13
	btn.Parent = row
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)

	local bs = Instance.new("UIStroke")
	bs.Color = Color3.fromRGB(0, 255, 102)
	bs.Thickness = 1
	bs.Transparency = 0.5
	bs.Parent = btn

	local state = initialState or false
	local box = nil

	local function paint()
		if getter then state = getter() end
		local label = getText(key)
		btn.Font = getFont()
		if customTextFn then
			btn.Text = customTextFn(label, state)
		elseif Settings.Lang == "AR" then
			btn.Text = label .. (state and "  •  مفعّل" or "  •  مقفول")
		else
			btn.Text = (state and "[#] " or "[ ] ") .. label
		end
		btn.TextColor3 = state and Color3.fromRGB(0, 255, 102) or Color3.fromRGB(200, 255, 215)
		btn.BackgroundColor3 = state and Color3.fromRGB(15, 30, 20) or Color3.fromRGB(13, 17, 14)
		if box then box.Font = getFont() end
	end

	btn.MouseButton1Click:Connect(function()
		state = not state
		onToggle(state)
		paint()
	end)

	if hasInput then
		box = Instance.new("TextBox")
		box.Size = UDim2.new(0.34, -4, 1, 0)
		box.Position = UDim2.new(0.66, 4, 0, 0)
		box.BackgroundColor3 = Color3.fromRGB(10, 14, 11)
		box.TextColor3 = Color3.fromRGB(0, 229, 255)
		box.TextSize = 13
		box.Text = tostring(defaultVal)
		box.ClearTextOnFocus = false
		box.Parent = row
		Instance.new("UICorner", box).CornerRadius = UDim.new(0, 8)

		local bx = Instance.new("UIStroke")
		bx.Color = Color3.fromRGB(0, 229, 255)
		bx.Thickness = 1
		bx.Transparency = 0.6
		bx.Parent = box

		box.FocusLost:Connect(function()
			local num = tonumber(box.Text)
			if num then onInput(num) end
		end)
	end

	paint()
	table.insert(refreshUIList, paint)
	return paint, box
end

local function createPresetRow(parent, presets, getter, onSelect)
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, -4, 0, 30)
	row.BackgroundTransparency = 1
	row.Parent = parent

	local buttons = {}
	local count = #presets
	local gap = 6
	local totalGap = gap * (count - 1)

	for i, val in ipairs(presets) do
		local b = Instance.new("TextButton")
		b.Size = UDim2.new(1 / count, -totalGap / count, 1, 0)
		b.Position = UDim2.new((i - 1) / count, (i - 1) * (gap / count), 0, 0)
		b.BackgroundColor3 = Color3.fromRGB(12, 16, 13)
		b.TextColor3 = Color3.fromRGB(185, 220, 200)
		b.Font = Enum.Font.Code
		b.TextSize = 12
		b.Text = tostring(val)
		b.Parent = row
		Instance.new("UICorner", b).CornerRadius = UDim.new(0, 7)

		local st = Instance.new("UIStroke")
		st.Color = Color3.fromRGB(0, 229, 255)
		st.Thickness = 1
		st.Transparency = 0.65
		st.Parent = b

		table.insert(buttons, { btn = b, stroke = st, value = val })

		b.MouseButton1Click:Connect(function()
			onSelect(val)
		end)
	end

	local function paintPresets()
		local cur = getter()
		for _, item in ipairs(buttons) do
			local active = (cur == item.value)
			item.btn.BackgroundColor3 = active and Color3.fromRGB(15, 35, 26) or Color3.fromRGB(12, 16, 13)
			item.btn.TextColor3 = active and Color3.fromRGB(0, 255, 102) or Color3.fromRGB(185, 220, 200)
			item.stroke.Color = active and Color3.fromRGB(0, 255, 102) or Color3.fromRGB(0, 229, 255)
			item.stroke.Transparency = active and 0.2 or 0.65
		end
	end

	paintPresets()
	table.insert(refreshUIList, paintPresets)
	return paintPresets
end

local function makeStepper(parent, labelText, onMinus, onPlus)
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, -4, 0, 34)
	row.BackgroundColor3 = Color3.fromRGB(12, 16, 13)
	row.Parent = parent
	Instance.new("UICorner", row).CornerRadius = UDim.new(0, 8)

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, -96, 1, 0)
	lbl.Position = UDim2.new(0, 10, 0, 0)
	lbl.BackgroundTransparency = 1
	lbl.Text = labelText
	lbl.TextColor3 = Color3.fromRGB(200, 255, 215)
	lbl.Font = Enum.Font.Code
	lbl.TextSize = 12
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Parent = row

	local function smallBtn(txt, xOff)
		local b = Instance.new("TextButton")
		b.Size = UDim2.new(0, 36, 0, 26)
		b.Position = UDim2.new(1, xOff, 0.5, -13)
		b.BackgroundColor3 = Color3.fromRGB(18, 26, 20)
		b.TextColor3 = Color3.fromRGB(0, 229, 255)
		b.Font = Enum.Font.GothamBold
		b.TextSize = 15
		b.Text = txt
		b.Parent = row
		Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
		return b
	end

	local minus = smallBtn("-", -82)
	local plus = smallBtn("+", -42)
	minus.MouseButton1Click:Connect(onMinus)
	plus.MouseButton1Click:Connect(onPlus)
	return lbl
end

-- ===== صفحة MAIN =====
local antiLagBtn = Instance.new("TextButton")
antiLagBtn.Size = UDim2.new(1, -4, 0, 38)
antiLagBtn.BackgroundColor3 = Color3.fromRGB(13, 17, 14)
antiLagBtn.TextColor3 = Color3.fromRGB(0, 255, 102)
antiLagBtn.TextSize = 13
antiLagBtn.Parent = mainPage
Instance.new("UICorner", antiLagBtn).CornerRadius = UDim.new(0, 8)

local as = Instance.new("UIStroke")
as.Color = Color3.fromRGB(0, 255, 102)
as.Thickness = 1
as.Parent = antiLagBtn

local function paintAntiLag()
	antiLagBtn.Font = getFont()
	antiLagBtn.Text = Settings.AntiLagUsed and getText("AntiLagDone") or getText("AntiLag")
	antiLagBtn.BackgroundColor3 = Settings.AntiLagUsed and Color3.fromRGB(15, 35, 22) or Color3.fromRGB(13, 17, 14)
end

antiLagBtn.MouseButton1Click:Connect(function()
	applyAntiLag()
	paintAntiLag()
end)

local function restoreSpeed()
	local char = LocalPlayer.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum then hum.WalkSpeed = 16 end
end

local function restoreJump()
	local char = LocalPlayer.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.UseJumpPower = false
		hum.JumpHeight = 7.2
	end
end

local paintSpeedRow, speedBox = createToggleRow(mainPage, "Speed", Settings.SpeedValue, Settings.SpeedEnabled, true,
	function(v)
		Settings.SpeedEnabled = v
		if not v then restoreSpeed() end
	end,
	function(n) Settings.SpeedValue = n end)

local paintSpeedPresets = createPresetRow(mainPage, SPEED_PRESETS,
	function() return Settings.SpeedValue end,
	function(val)
		Settings.SpeedValue = val
		Settings.SpeedEnabled = true
		if speedBox then speedBox.Text = tostring(val) end
		paintSpeedRow()
		paintSpeedPresets()
	end)

local paintJumpRow, jumpBox = createToggleRow(mainPage, "Jump", Settings.JumpValue, Settings.JumpEnabled, true,
	function(v)
		Settings.JumpEnabled = v
		if not v then restoreJump() end
	end,
	function(n) Settings.JumpValue = n end)

local paintJumpPresets = createPresetRow(mainPage, JUMP_PRESETS,
	function() return Settings.JumpValue end,
	function(val)
		Settings.JumpValue = val
		Settings.JumpEnabled = true
		if jumpBox then jumpBox.Text = tostring(val) end
		paintJumpRow()
		paintJumpPresets()
	end)

createToggleRow(mainPage, "PlayerESP", nil, Settings.PlayerESP, false, function(v) Settings.PlayerESP = v; updatePlayerESP() end)
createToggleRow(mainPage, "FruitESP", nil, Settings.FruitESP, false, function(v) setFruitESP(v) end)

-- عناصر ZEZ Aimbot / Silent Aim داخل MAIN
local paintAimHubRow = createToggleRow(mainPage, "AimHub", nil, Settings.AimMenuEnabled, false, function(v)
	Settings.AimMenuEnabled = v
	if v then Settings.AimQuickEnabled = true end
	refreshQuickAimBox()
end, nil, function() return Settings.AimMenuEnabled end)

createToggleRow(mainPage, "SilentAim", nil, Settings.SilentAim, false, function(v) Settings.SilentAim = v end, nil, function() return Settings.SilentAim end)
createToggleRow(mainPage, "CamLock", nil, Settings.CamAimbot, false, function(v) Settings.CamAimbot = v end, nil, function() return Settings.CamAimbot end)
createToggleRow(mainPage, "TeamCheck", nil, Settings.TeamCheck, false, function(v) Settings.TeamCheck = v end, nil, function() return Settings.TeamCheck end)

createToggleRow(mainPage, "TargetPart", nil, false, false, function()
	Settings.TargetPart = (Settings.TargetPart == "Head") and "HumanoidRootPart" or "Head"
end, nil, function() return Settings.TargetPart == "HumanoidRootPart" end, function(label)
	local p = (Settings.TargetPart == "Head") and "Head" or "Body"
	return label .. ": " .. p
end)

local distLbl
distLbl = makeStepper(mainPage, "Max Dist: " .. Settings.MaxAimDist,
	function()
		Settings.MaxAimDist = math.max(50, Settings.MaxAimDist - 50)
		distLbl.Text = "Max Dist: " .. Settings.MaxAimDist
	end,
	function()
		Settings.MaxAimDist = math.min(1000, Settings.MaxAimDist + 50)
		distLbl.Text = "Max Dist: " .. Settings.MaxAimDist
	end)

local smoothLbl
smoothLbl = makeStepper(mainPage, string.format("Smooth: %.2f", Settings.Smoothness),
	function()
		Settings.Smoothness = math.max(0.05, tonumber(string.format("%.2f", Settings.Smoothness - 0.05)))
		smoothLbl.Text = string.format("Smooth: %.2f", Settings.Smoothness)
	end,
	function()
		Settings.Smoothness = math.min(1.00, tonumber(string.format("%.2f", Settings.Smoothness + 0.05)))
		smoothLbl.Text = string.format("Smooth: %.2f", Settings.Smoothness)
	end)

syncAimUI = function()
	paintAimHubRow()
	refreshQuickAimBox()
end

-- ===== صفحة FAST ATTACK =====
createToggleRow(attackPage, "FastAttack", nil, Settings.FastAttack, false, function(v) Settings.FastAttack = v end)
createToggleRow(attackPage, "MultiTarget", nil, Settings.MultiTarget, false, function(v) Settings.MultiTarget = v end)
createToggleRow(attackPage, "AutoProximity", nil, Settings.AutoProximity, false, function(v) Settings.AutoProximity = v end)
createToggleRow(attackPage, "AutoFace", nil, Settings.AutoFace, false, function(v) Settings.AutoFace = v end)

local delayLbl
delayLbl = makeStepper(attackPage, string.format("Delay: %.2fs", Settings.AttackDelay),
	function()
		Settings.AttackDelay = math.max(0.02, tonumber(string.format("%.2f", Settings.AttackDelay - 0.02)))
		delayLbl.Text = string.format("Delay: %.2fs", Settings.AttackDelay)
	end,
	function()
		Settings.AttackDelay = math.min(0.50, tonumber(string.format("%.2f", Settings.AttackDelay + 0.02)))
		delayLbl.Text = string.format("Delay: %.2fs", Settings.AttackDelay)
	end)

local rangeLbl
rangeLbl = makeStepper(attackPage, string.format("Range: %d", Settings.AttackRange),
	function()
		Settings.AttackRange = math.max(10, Settings.AttackRange - 10)
		rangeLbl.Text = string.format("Range: %d", Settings.AttackRange)
	end,
	function()
		Settings.AttackRange = math.min(300, Settings.AttackRange + 10)
		rangeLbl.Text = string.format("Range: %d", Settings.AttackRange)
	end)

-- ===== صفحة THE SEA (سلايدر + إدخال يدوي لحد 500 + WaterWalk) =====
local meterCard = Instance.new("Frame")
meterCard.Size = UDim2.new(1, -4, 0, 74)
meterCard.BackgroundColor3 = Color3.fromRGB(13, 17, 14)
meterCard.Parent = seaPage
Instance.new("UICorner", meterCard).CornerRadius = UDim.new(0, 8)

local mStroke = Instance.new("UIStroke")
mStroke.Color = Color3.fromRGB(0, 255, 102)
mStroke.Thickness = 1
mStroke.Transparency = 0.5
mStroke.Parent = meterCard

local speedMeterLabel = Instance.new("TextLabel")
speedMeterLabel.Size = UDim2.new(1, -82, 0, 22)
speedMeterLabel.Position = UDim2.new(0, 8, 0, 6)
speedMeterLabel.BackgroundTransparency = 1
speedMeterLabel.Text = string.format("Boat Speed: %d / %d", Settings.BoatSpeed, MAX_BOAT_SPEED)
speedMeterLabel.TextColor3 = Color3.fromRGB(200, 255, 215)
speedMeterLabel.Font = Enum.Font.Code
speedMeterLabel.TextSize = 12
speedMeterLabel.TextXAlignment = Enum.TextXAlignment.Left
speedMeterLabel.Parent = meterCard

local boatSpeedInput = Instance.new("TextBox")
boatSpeedInput.Size = UDim2.new(0, 64, 0, 22)
boatSpeedInput.Position = UDim2.new(1, -72, 0, 6)
boatSpeedInput.BackgroundColor3 = Color3.fromRGB(10, 14, 11)
boatSpeedInput.TextColor3 = Color3.fromRGB(0, 229, 255)
boatSpeedInput.Font = Enum.Font.Code
boatSpeedInput.TextSize = 12
boatSpeedInput.Text = tostring(Settings.BoatSpeed)
boatSpeedInput.ClearTextOnFocus = false
boatSpeedInput.Parent = meterCard
Instance.new("UICorner", boatSpeedInput).CornerRadius = UDim.new(0, 6)

local sliderHitbox = Instance.new("TextButton")
sliderHitbox.Size = UDim2.new(1, -16, 0, 30)
sliderHitbox.Position = UDim2.new(0, 8, 0, 34)
sliderHitbox.BackgroundTransparency = 1
sliderHitbox.Text = ""
sliderHitbox.AutoButtonColor = false
sliderHitbox.Parent = meterCard

local meterBg = Instance.new("Frame")
meterBg.Size = UDim2.new(1, 0, 0, 12)
meterBg.Position = UDim2.new(0, 0, 0.5, -6)
meterBg.BackgroundColor3 = Color3.fromRGB(28, 36, 30)
meterBg.Parent = sliderHitbox
Instance.new("UICorner", meterBg).CornerRadius = UDim.new(1, 0)

local meterFill = Instance.new("Frame")
meterFill.Size = UDim2.new(Settings.BoatSpeed / MAX_BOAT_SPEED, 0, 1, 0)
meterFill.BackgroundColor3 = Color3.fromRGB(0, 255, 102)
meterFill.Parent = meterBg
Instance.new("UICorner", meterFill).CornerRadius = UDim.new(1, 0)

local sliderKnob = Instance.new("Frame")
sliderKnob.Size = UDim2.new(0, 18, 0, 22)
sliderKnob.AnchorPoint = Vector2.new(0.5, 0.5)
sliderKnob.Position = UDim2.new(Settings.BoatSpeed / MAX_BOAT_SPEED, 0, 0.5, 0)
sliderKnob.BackgroundColor3 = Color3.fromRGB(0, 229, 255)
sliderKnob.Parent = meterBg
Instance.new("UICorner", sliderKnob).CornerRadius = UDim.new(0, 5)

local function setBoatSpeedValue(val)
	local clamped = math.clamp(math.floor(val + 0.5), 0, MAX_BOAT_SPEED)
	Settings.BoatSpeed = clamped
	local fr = clamped / MAX_BOAT_SPEED
	meterFill.Size = UDim2.new(fr, 0, 1, 0)
	sliderKnob.Position = UDim2.new(fr, 0, 0.5, 0)
	speedMeterLabel.Text = string.format("Boat Speed: %d / %d", clamped, MAX_BOAT_SPEED)
	boatSpeedInput.Text = tostring(clamped)
end

local function setBoatSpeedFromRatio(ratio)
	local r = math.clamp(ratio, 0, 1)
	setBoatSpeedValue(r * MAX_BOAT_SPEED)
end

boatSpeedInput.FocusLost:Connect(function()
	local num = tonumber(boatSpeedInput.Text)
	if num then
		setBoatSpeedValue(num)
	else
		boatSpeedInput.Text = tostring(Settings.BoatSpeed)
	end
end)

local slidingSpeed = false
local function updateSliderFromX(posX)
	local absPos = meterBg.AbsolutePosition.X
	local absSize = meterBg.AbsoluteSize.X
	if absSize <= 0 then return end
	setBoatSpeedFromRatio((posX - absPos) / absSize)
end

sliderHitbox.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		slidingSpeed = true
		updateSliderFromX(input.Position.X)
	end
end)

UserInputService.InputChanged:Connect(function(input)
	if slidingSpeed and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
		updateSliderFromX(input.Position.X)
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		slidingSpeed = false
	end
end)

createToggleRow(seaPage, "BoatSpeed", nil, Settings.BoatSpeedEnabled, false, function(v) Settings.BoatSpeedEnabled = v end)
createToggleRow(seaPage, "WaterWalk", nil, Settings.WaterWalk, false, function(v) Settings.WaterWalk = v end)

local function applyLanguage()
	Title.Font = getFont()
	Title.TextXAlignment = (Settings.Lang == "AR") and Enum.TextXAlignment.Right or Enum.TextXAlignment.Left
	LangBtn.Text = getText("LangBtn")
	refreshTabs()
	paintAntiLag()
	for _, fn in ipairs(refreshUIList) do fn() end
	refreshQuickAimBox()
	if Settings.PlayerESP then updatePlayerESP() end
end

LangBtn.MouseButton1Click:Connect(function()
	Settings.Lang = (Settings.Lang == "EN") and "AR" or "EN"
	applyLanguage()
end)

applyLanguage()
setMenuVisible(true)
