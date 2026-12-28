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
local SPEED_PRESETS = { 100, 200, 300 }
local ALLOWED_SPEEDS = { [100] = true, [200] = true, [300] = true }
local JUMP_PRESETS = { 100, 200, 300 }
local ALLOWED_JUMPS = { [100] = true, [200] = true, [300] = true }

local ICON_ASSET_ID = "rbxassetid://0" -- ضع Asset ID للأيقونة المرفوعة هنا
local BG_MAP_ASSET_ID = "rbxassetid://0" -- اختياري: Asset ID لخلفية الخريطة

local Settings = {
	Lang = "EN",
	SpeedEnabled = false,
	SpeedValue = 100,
	JumpEnabled = false,
	JumpValue = 100,
	WaterWalk = true,
	PlayerESP = false,
	FruitESP = false,
	AimbotShowBox = false,
	AimbotEnabled = false,
	MaxAimDist = 350,
	AntiLagUsed = false,
	ActiveTab = "PVP",

	-- Gun Silent Aim (360)
	SilentAim = true,
	TeamCheck = false,
	Smoothness = 0.25,
	TargetPart = "Head", -- "Head" أو "HumanoidRootPart"

	-- Fast Attack (بدون فواكه)
	FastAttack = false,
	AutoProximity = true,
	MultiTarget = true,
	AutoFace = false,
	AttackDelay = 0.06,
	AttackRange = 75,
	MaxTargets = 12,

	-- The Sea
	BoatSpeedEnabled = false,
	BoatSpeed = 120
}

local Texts = {
	EN = {
		Title = "HAMO HUB",
		Sub = "PRO EDITION",
		LangBtn = "AR",
		AntiLag = "> EXEC: ANTI_LAG",
		AntiLagDone = "[OK] ANTI_LAG_ACTIVE",
		WaterWalk = "WATER_WALK",
		Speed = "SPEED",
		Jump = "JUMP",
		PlayerESP = "ESP_PLAYERS",
		FruitESP = "ESP_FRUITS",
		Aimbot = "GUN_SILENT_AIM",
		TabMain = "PVP",
		TabAttack = "FAST ATK",
		TabSea = "THE SEA",
		FastAttack = "FAST_ATTACK",
		MultiTarget = "MULTI_TARGET",
		AutoProximity = "AUTO_PROX",
		AutoFace = "AUTO_FACE_NPC",
		BoatSpeed = "BOAT_SPEED",
		QuickAimTitle = "AIMBOT",
		On = "ON",
		Off = "OFF"
	},
	AR = {
		Title = "HAMO HUB",
		Sub = "نسخة احترافية",
		LangBtn = "EN",
		AntiLag = "⚡ تقليل اللاج",
		AntiLagDone = "✓ تم تقليل اللاج",
		WaterWalk = "الوقوف على الماء",
		Speed = "السرعة",
		Jump = "القفز",
		PlayerESP = "كشف اللاعبين",
		FruitESP = "كشف الفواكه",
		Aimbot = "ايم بوت المسدس",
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
local function makeDraggable(guiObject, onClick, onDragState)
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
				if input.UserInputState == Enum.UserInputState.End and dragInput == input then
					dragging = false
					dragInput = nil
					if onDragState then onDragState(false) end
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
				if onDragState then onDragState(true) end
			end
			local vp = (Camera and Camera.ViewportSize) or Vector2.new(1280, 720)
			local sz = guiObject.AbsoluteSize
			local x = math.clamp(startPos.X.Offset + delta.X, 6, math.max(6, vp.X - sz.X - 6))
			local y = math.clamp(startPos.Y.Offset + delta.Y, 6, math.max(6, vp.Y - sz.Y - 6))
			guiObject.Position = UDim2.new(startPos.X.Scale, x, startPos.Y.Scale, y)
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

-- دالة اختيار نقطة الجسم الصحيحة
local function getBodyAimPart(character)
	if not character then return nil end
	return character:FindFirstChild("UpperTorso")
		or character:FindFirstChild("Torso")
		or character:FindFirstChild("HumanoidRootPart")
		or character:FindFirstChild("Head")
end

-- فحص إذا كانت الأداة فاكهة (لتعطيل الفاست أتاك عليها)
local function isFruitTool(tool)
	if not tool or not tool:IsA("Tool") then return false end
	if tool:GetAttribute("FruitName") ~= nil or tool:GetAttribute("IsFruit") == true then
		return true
	end
	local lower = string.lower(tool.Name)
	if string.find(lower, "fruit", 1, true) then
		return true
	end
	local fruitNames = {
		"bomb", "spike", "chop", "spring", "kil", "spin", "bird", "smoke", "flame",
		"ice", "sand", "dark", "diamond", "light", "rubber", "barrier", "magma",
		"quake", "buddha", "love", "spider", "sound", "phoenix", "portal", "rumble",
		"pain", "blizzard", "gravity", "mammoth", "trex", "dough", "shadow", "venom",
		"control", "gas", "spirit", "leopard", "kitsune", "yeti", "dragon"
	}
	for _, fname in ipairs(fruitNames) do
		if string.find(lower, fname, 1, true) and not string.find(lower, "talon", 1, true) and not string.find(lower, "storm", 1, true) then
			return true
		end
	end
	return false
end

-- ===== إيم بوت المسدس (Silent Aim 360 + Raycast Hook) =====
local currentTargetPart = nil

local function isGunAimActive()
	return Settings.SilentAim and (Settings.AimbotEnabled or Settings.AimbotShowBox)
end

local function getClosestPlayerTarget()
	local char = LocalPlayer.Character
	local myRoot = char and char:FindFirstChild("HumanoidRootPart")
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
				or plr.Character:FindFirstChild("Head")
				or plr.Character:FindFirstChild("HumanoidRootPart")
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

-- ===== السرعة + القفز + تحديث هدف المسدس =====
local lastTargetScan = 0

RunService.RenderStepped:Connect(function()
	local char = LocalPlayer.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	Camera = Workspace.CurrentCamera

	if hum then
		if Settings.SpeedEnabled then
			local spd = ALLOWED_SPEEDS[Settings.SpeedValue] and Settings.SpeedValue or 100
			hum.WalkSpeed = spd
		end
		if Settings.JumpEnabled then
			local jmp = ALLOWED_JUMPS[Settings.JumpValue] and Settings.JumpValue or 100
			hum.UseJumpPower = true
			hum.JumpPower = jmp
		end
	end

	if os.clock() - lastTargetScan > 0.06 then
		lastTargetScan = os.clock()
		currentTargetPart = getClosestPlayerTarget()
	end

	if currentTargetPart and not currentTargetPart.Parent then
		currentTargetPart = nil
	end
end)

-- توجيه طلقات المسدس (Raycast + Remote Namecall Hook)
do
	local function isNoiseRemote(self)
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

			if isGunAimActive() and currentTargetPart and currentTargetPart.Parent then
				local targetPos = currentTargetPart.Position

				if self == Workspace then
					if method == "Raycast" then
						local args = { ... }
						if typeof(args[1]) == "Vector3" and typeof(args[2]) == "Vector3" then
							local dir = (targetPos - args[1])
							if dir.Magnitude > 0.1 then
								args[2] = dir.Unit * math.max(args[2].Magnitude, dir.Magnitude + 15)
								return oldNamecall(self, table.unpack(args))
							end
						end
					elseif method == "FindPartOnRay" or method == "FindPartOnRayWithIgnoreList" or method == "FindPartOnRayWithWhitelist" then
						local args = { ... }
						local ray = args[1]
						if typeof(ray) == "Ray" then
							local dir = (targetPos - ray.Origin)
							if dir.Magnitude > 0.1 then
								args[1] = Ray.new(ray.Origin, dir.Unit * math.max(ray.Direction.Magnitude, dir.Magnitude + 15))
								return oldNamecall(self, table.unpack(args))
							end
						end
					end
				end

				if (method == "FireServer" or method == "InvokeServer") and not isNoiseRemote(self) then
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

-- ===== FAST ATTACK (بدون فواكه) + THE SEA =====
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
	if not tool or isFruitTool(tool) then return end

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
		return Color3.fromRGB(56, 218, 255)
	end
	return Color3.fromRGB(255, 42, 85)
end

-- ESP اللاعبين (بدون حد 350 متر)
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
					bill.MaxDistance = math.huge
					bill.Parent = body

					local lbl = Instance.new("TextLabel")
					lbl.Name = "Label"
					lbl.Size = UDim2.new(1, 0, 1, 0)
					lbl.BackgroundTransparency = 1
					lbl.TextStrokeTransparency = 0.2
					lbl.TextSize = 13
					lbl.Parent = bill
				else
					bill.MaxDistance = math.huge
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
		lbl.TextColor3 = Color3.fromRGB(56, 218, 255)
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

-- ===== الواجهة الاحترافية =====
local PALETTE = {
	VoidBg     = Color3.fromRGB(9, 15, 22),
	CardBg     = Color3.fromRGB(15, 24, 34),
	CardActive = Color3.fromRGB(16, 38, 54),
	HeaderBg   = Color3.fromRGB(12, 20, 30),
	Gold       = Color3.fromRGB(204, 162, 88),
	GoldBright = Color3.fromRGB(246, 214, 144),
	Cyan       = Color3.fromRGB(56, 218, 255),
	CyanDim    = Color3.fromRGB(24, 92, 122),
	TextMain   = Color3.fromRGB(232, 242, 248),
	TextMuted  = Color3.fromRGB(142, 168, 184),
}

local function addGoldFrame(inst, thickness, cornerRadius, transparency)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, cornerRadius or 8)
	corner.Parent = inst

	local stroke = Instance.new("UIStroke")
	stroke.Color = PALETTE.Gold
	stroke.Thickness = thickness or 1.6
	stroke.Transparency = transparency or 0.15
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = inst

	local grad = Instance.new("UIGradient")
	grad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, PALETTE.GoldBright),
		ColorSequenceKeypoint.new(0.5, PALETTE.Gold),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(116, 82, 38)),
	})
	grad.Rotation = 90
	grad.Parent = stroke
	return stroke
end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "HamoHubGui"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = parentGui

-- أيقونة hamo👻 المتحركة (سحب سلس + نبض خفيف)
local ToggleSquare = Instance.new("ImageButton")
ToggleSquare.Name = "HamoToggleIcon"
ToggleSquare.Size = UDim2.new(0, 74, 0, 74)
ToggleSquare.Position = UDim2.new(0, 14, 0.34, 0)
ToggleSquare.BackgroundColor3 = PALETTE.VoidBg
ToggleSquare.Image = ICON_ASSET_ID
ToggleSquare.ScaleType = Enum.ScaleType.Crop
ToggleSquare.AutoButtonColor = false
ToggleSquare.Active = true
ToggleSquare.Parent = ScreenGui
addGoldFrame(ToggleSquare, 2.2, 14, 0.04)

local iconScale = Instance.new("UIScale")
iconScale.Scale = 1
iconScale.Parent = ToggleSquare

local iconGrad = Instance.new("UIGradient")
iconGrad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(20, 38, 54)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(9, 15, 22)),
})
iconGrad.Rotation = 135
iconGrad.Parent = ToggleSquare

local ToggleFallbackLabel = Instance.new("TextLabel")
ToggleFallbackLabel.Size = UDim2.new(1, -6, 1, -6)
ToggleFallbackLabel.Position = UDim2.new(0, 3, 0, 3)
ToggleFallbackLabel.BackgroundTransparency = 1
ToggleFallbackLabel.TextColor3 = PALETTE.GoldBright
ToggleFallbackLabel.TextStrokeColor3 = Color3.fromRGB(6, 10, 16)
ToggleFallbackLabel.TextStrokeTransparency = 0.2
ToggleFallbackLabel.Font = Enum.Font.GothamBlack
ToggleFallbackLabel.TextSize = 14
ToggleFallbackLabel.Text = "hamo👻"
ToggleFallbackLabel.Active = false
ToggleFallbackLabel.Parent = ToggleSquare

local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.Size = UDim2.new(0, 376, 0, 456)
MainFrame.Position = UDim2.new(0, 98, 0.14, 0)
MainFrame.BackgroundColor3 = PALETTE.VoidBg
MainFrame.BorderSizePixel = 0
MainFrame.ClipsDescendants = true
MainFrame.Visible = false
MainFrame.Active = true
MainFrame.Draggable = true
MainFrame.Parent = ScreenGui
addGoldFrame(MainFrame, 2.2, 14, 0.06)

local BgMap = Instance.new("ImageLabel")
BgMap.Size = UDim2.new(1, 0, 1, 0)
BgMap.BackgroundTransparency = 1
BgMap.Image = BG_MAP_ASSET_ID
BgMap.ImageTransparency = 0.72
BgMap.ScaleType = Enum.ScaleType.Crop
BgMap.ZIndex = 0
BgMap.Parent = MainFrame

local mainScale = Instance.new("UIScale")
mainScale.Scale = 0.85
mainScale.Parent = MainFrame

local Header = Instance.new("Frame")
Header.Size = UDim2.new(1, -20, 0, 52)
Header.Position = UDim2.new(0, 10, 0, 8)
Header.BackgroundColor3 = PALETTE.HeaderBg
Header.ZIndex = 2
Header.Parent = MainFrame
addGoldFrame(Header, 1.8, 10, 0.1)

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -86, 0, 26)
Title.Position = UDim2.new(0, 12, 0, 4)
Title.BackgroundTransparency = 1
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.TextColor3 = PALETTE.GoldBright
Title.Font = Enum.Font.GothamBlack
Title.TextSize = 16
Title.Text = getText("Title")
Title.ZIndex = 3
Title.Parent = Header

local SubTitle = Instance.new("TextLabel")
SubTitle.Size = UDim2.new(1, -86, 0, 16)
SubTitle.Position = UDim2.new(0, 12, 0, 28)
SubTitle.BackgroundTransparency = 1
SubTitle.TextXAlignment = Enum.TextXAlignment.Left
SubTitle.TextColor3 = PALETTE.Cyan
SubTitle.Font = Enum.Font.Code
SubTitle.TextSize = 10
SubTitle.Text = getText("Sub")
SubTitle.ZIndex = 3
SubTitle.Parent = Header

local LangBtn = Instance.new("TextButton")
LangBtn.Size = UDim2.new(0, 58, 0, 32)
LangBtn.Position = UDim2.new(1, -68, 0.5, -16)
LangBtn.BackgroundColor3 = PALETTE.CyanDim
LangBtn.TextColor3 = PALETTE.Cyan
LangBtn.Font = Enum.Font.GothamBold
LangBtn.TextSize = 12
LangBtn.Text = getText("LangBtn")
LangBtn.ZIndex = 3
LangBtn.Parent = Header
addGoldFrame(LangBtn, 1.2, 8, 0.25)

-- شريط التبويبات
local TabBar = Instance.new("Frame")
TabBar.Size = UDim2.new(1, -20, 0, 34)
TabBar.Position = UDim2.new(0, 10, 0, 66)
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

local tabMainBtn, tabMainStroke = makeTabBtn(getText("TabMain"), 0, 0.34)
local tabAtkBtn, tabAtkStroke   = makeTabBtn(getText("TabAttack"), 0.34, 0.33)
local tabSeaBtn, tabSeaStroke   = makeTabBtn(getText("TabSea"), 0.67, 0.33)

local function makePage()
	local sf = Instance.new("ScrollingFrame")
	sf.Size = UDim2.new(1, -20, 1, -114)
	sf.Position = UDim2.new(0, 10, 0, 106)
	sf.BackgroundTransparency = 1
	sf.ScrollBarThickness = 4
	sf.ScrollBarImageColor3 = PALETTE.Cyan
	sf.CanvasSize = UDim2.new(0, 0, 0, 0)
	sf.ZIndex = 2
	sf.Parent = MainFrame

	local lay = Instance.new("UIListLayout")
	lay.Padding = UDim.new(0, 8)
	lay.Parent = sf

	lay:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		sf.CanvasSize = UDim2.new(0, 0, 0, lay.AbsoluteContentSize.Y + 12)
	end)
	return sf
end

local mainPage = makePage()
local attackPage = makePage()
local seaPage = makePage()

local function refreshTabs()
	mainPage.Visible = (Settings.ActiveTab == "PVP")
	attackPage.Visible = (Settings.ActiveTab == "FAST_ATK")
	seaPage.Visible = (Settings.ActiveTab == "THE_SEA")

	local function paintTab(btn, st, active)
		btn.Font = getFont()
		btn.BackgroundColor3 = active and PALETTE.CardActive or PALETTE.CardBg
		btn.TextColor3 = active and PALETTE.Cyan or PALETTE.TextMuted
		st.Color = active and PALETTE.Cyan or PALETTE.Gold
		st.Transparency = active and 0.15 or 0.55
	end

	tabMainBtn.Text = getText("TabMain")
	tabAtkBtn.Text = getText("TabAttack")
	tabSeaBtn.Text = getText("TabSea")

	paintTab(tabMainBtn, tabMainStroke, Settings.ActiveTab == "PVP")
	paintTab(tabAtkBtn, tabAtkStroke, Settings.ActiveTab == "FAST_ATK")
	paintTab(tabSeaBtn, tabSeaStroke, Settings.ActiveTab == "THE_SEA")
end

tabMainBtn.MouseButton1Click:Connect(function() Settings.ActiveTab = "PVP"; refreshTabs() end)
tabAtkBtn.MouseButton1Click:Connect(function() Settings.ActiveTab = "FAST_ATK"; refreshTabs() end)
tabSeaBtn.MouseButton1Click:Connect(function() Settings.ActiveTab = "THE_SEA"; refreshTabs() end)

-- مربع تشغيل/قفل صغير قابل للسحب للإيم بوت
local QuickCamBox = Instance.new("TextButton")
QuickCamBox.Name = "HamoQuickAimBox"
QuickCamBox.Size = UDim2.new(0, 102, 0, 60)
QuickCamBox.Position = UDim2.new(0.84, 0, 0.36, 0)
QuickCamBox.BackgroundColor3 = PALETTE.VoidBg
QuickCamBox.Text = ""
QuickCamBox.AutoButtonColor = false
QuickCamBox.Visible = false
QuickCamBox.ZIndex = 30
QuickCamBox.Parent = ScreenGui
local qcs = addGoldFrame(QuickCamBox, 1.6, 10, 0.15)

local qTitle = Instance.new("TextLabel")
qTitle.Size = UDim2.new(1, -8, 0, 20)
qTitle.Position = UDim2.new(0, 4, 0, 6)
qTitle.BackgroundTransparency = 1
qTitle.TextColor3 = PALETTE.GoldBright
qTitle.TextSize = 11
qTitle.ZIndex = 31
qTitle.Parent = QuickCamBox

local qState = Instance.new("TextLabel")
qState.Size = UDim2.new(1, -8, 0, 20)
qState.Position = UDim2.new(0, 4, 0, 30)
qState.BackgroundTransparency = 1
qState.Font = Enum.Font.GothamBold
qState.TextSize = 11
qState.ZIndex = 31
qState.Parent = QuickCamBox

local function refreshQuickCamBox()
	QuickCamBox.Visible = Settings.AimbotShowBox
	qTitle.Font = getFont()
	qTitle.Text = getText("QuickAimTitle")
	local on = Settings.AimbotEnabled
	qState.Text = on and getText("On") or getText("Off")
	qState.TextColor3 = on and PALETTE.Cyan or Color3.fromRGB(255, 75, 105)
	QuickCamBox.BackgroundColor3 = on and PALETTE.CardActive or Color3.fromRGB(26, 12, 16)
	qcs.Color = on and PALETTE.Cyan or Color3.fromRGB(255, 75, 105)
end

local refreshUIList = {}
local syncCamUI = nil

makeDraggable(QuickCamBox, function()
	Settings.AimbotEnabled = not Settings.AimbotEnabled
	refreshQuickCamBox()
	if syncCamUI then syncCamUI() end
end)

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

		TweenService:Create(mainScale, TweenInfo.new(0.26, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		TweenService:Create(MainFrame, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 0 }):Play()
		task.delay(0.28, function()
			animBusy = false
		end)
	else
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

local iconDragging = false
local pulseTween = TweenService:Create(
	iconScale,
	TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
	{ Scale = 1.06 }
)
pulseTween:Play()

makeDraggable(ToggleSquare, function()
	TweenService:Create(iconScale, TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 0.9 }):Play()
	task.delay(0.08, function()
		TweenService:Create(iconScale, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end)
	setMenuVisible(not isMenuOpen)
end, function(isDragging)
	if isDragging == iconDragging then return end
	iconDragging = isDragging
	if isDragging then
		pulseTween:Pause()
		TweenService:Create(iconScale, TweenInfo.new(0.1, Enum.EasingStyle.Quad), { Scale = 1.08 }):Play()
	else
		TweenService:Create(iconScale, TweenInfo.new(0.15, Enum.EasingStyle.Quad), { Scale = 1 }):Play()
		task.delay(0.2, function()
			if not iconDragging then pulseTween:Play() end
		end)
	end
end)

local function createPillSwitch(parent, initialState, onToggle)
	local pill = Instance.new("TextButton")
	pill.Size = UDim2.new(0, 56, 0, 24)
	pill.Position = UDim2.new(1, -66, 0.5, -12)
	pill.Text = ""
	pill.AutoButtonColor = false
	pill.ZIndex = 4
	pill.Parent = parent
	addGoldFrame(pill, 1.2, 999, 0.25)

	local knob = Instance.new("Frame")
	knob.Size = UDim2.new(0, 18, 0, 18)
	knob.Position = UDim2.new(0, 3, 0.5, -9)
	knob.BackgroundColor3 = PALETTE.TextMain
	knob.ZIndex = 5
	knob.Parent = pill
	Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

	local state = initialState or false
	local function paintPill(v)
		state = v
		pill.BackgroundColor3 = v and PALETTE.Cyan or Color3.fromRGB(28, 36, 44)
		local targetPos = v and UDim2.new(1, -21, 0.5, -9) or UDim2.new(0, 3, 0.5, -9)
		TweenService:Create(knob, TweenInfo.new(0.14, Enum.EasingStyle.Quad), { Position = targetPos }):Play()
	end
	paintPill(state)

	pill.MouseButton1Click:Connect(function()
		state = not state
		paintPill(state)
		if onToggle then onToggle(state) end
	end)
	return paintPill
end

local function createToggleRow(parent, key, defaultVal, initialState, hasInput, onToggle, onInput, getter, customTextFn)
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, -4, 0, 42)
	row.BackgroundColor3 = PALETTE.CardBg
	row.ZIndex = 3
	row.Parent = parent
	addGoldFrame(row, 1.3, 9, 0.25)

	local inputOffset = hasInput and -142 or -76
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(1, inputOffset, 1, 0)
	btn.Position = UDim2.new(0, 12, 0, 0)
	btn.BackgroundTransparency = 1
	btn.TextXAlignment = Enum.TextXAlignment.Left
	btn.TextColor3 = PALETTE.TextMain
	btn.TextSize = 12
	btn.ZIndex = 4
	btn.Parent = row

	local box = nil
	if hasInput then
		box = Instance.new("TextBox")
		box.Size = UDim2.new(0, 58, 0, 24)
		box.Position = UDim2.new(1, -132, 0.5, -12)
		box.BackgroundColor3 = PALETTE.VoidBg
		box.TextColor3 = PALETTE.Cyan
		box.TextSize = 12
		box.Text = tostring(defaultVal)
		box.ClearTextOnFocus = false
		box.ZIndex = 4
		box.Parent = row
		addGoldFrame(box, 1, 6, 0.45)

		box.FocusLost:Connect(function()
			local num = tonumber(box.Text)
			if num and onInput then onInput(num) end
		end)
	end

	local state = initialState or false
	local paintPill = createPillSwitch(row, state, function(v)
		state = v
		onToggle(v)
		for _, fn in ipairs(refreshUIList) do fn() end
	end)

	local function paint()
		if getter then state = getter() end
		local label = getText(key)
		btn.Font = getFont()
		btn.Text = customTextFn and customTextFn(label, state) or label
		btn.TextColor3 = state and PALETTE.Cyan or PALETTE.TextMain
		row.BackgroundColor3 = state and PALETTE.CardActive or PALETTE.CardBg
		paintPill(state)
		if box then box.Font = getFont() end
	end

	btn.MouseButton1Click:Connect(function()
		state = not state
		onToggle(state)
		paint()
	end)

	paint()
	table.insert(refreshUIList, paint)
	return paint, box
end

local function createPresetRow(parent, presets, getter, onSelect)
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, -4, 0, 30)
	row.BackgroundTransparency = 1
	row.ZIndex = 3
	row.Parent = parent

	local buttons = {}
	local count = #presets
	local gap = 6
	local totalGap = gap * (count - 1)

	for i, val in ipairs(presets) do
		local b = Instance.new("TextButton")
		b.Size = UDim2.new(1 / count, -totalGap / count, 1, 0)
		b.Position = UDim2.new((i - 1) / count, (i - 1) * (gap / count), 0, 0)
		b.BackgroundColor3 = PALETTE.CardBg
		b.TextColor3 = PALETTE.TextMuted
		b.Font = Enum.Font.Code
		b.TextSize = 12
		b.Text = tostring(val)
		b.ZIndex = 4
		b.Parent = row
		local st = addGoldFrame(b, 1, 7, 0.45)

		table.insert(buttons, { btn = b, stroke = st, value = val })

		b.MouseButton1Click:Connect(function()
			onSelect(val)
		end)
	end

	local function paintPresets()
		local cur = getter()
		for _, item in ipairs(buttons) do
			local active = (cur == item.value)
			item.btn.BackgroundColor3 = active and PALETTE.CardActive or PALETTE.CardBg
			item.btn.TextColor3 = active and PALETTE.Cyan or PALETTE.TextMuted
			item.stroke.Color = active and PALETTE.Cyan or PALETTE.Gold
			item.stroke.Transparency = active and 0.15 or 0.55
		end
	end

	paintPresets()
	table.insert(refreshUIList, paintPresets)
	return paintPresets
end

local function makeStepper(parent, labelText, onMinus, onPlus)
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, -4, 0, 36)
	row.BackgroundColor3 = PALETTE.CardBg
	row.ZIndex = 3
	row.Parent = parent
	addGoldFrame(row, 1.1, 8, 0.35)

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, -96, 1, 0)
	lbl.Position = UDim2.new(0, 12, 0, 0)
	lbl.BackgroundTransparency = 1
	lbl.Text = labelText
	lbl.TextColor3 = PALETTE.TextMain
	lbl.Font = Enum.Font.Code
	lbl.TextSize = 12
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.ZIndex = 4
	lbl.Parent = row

	local function smallBtn(txt, xOff)
		local b = Instance.new("TextButton")
		b.Size = UDim2.new(0, 36, 0, 26)
		b.Position = UDim2.new(1, xOff, 0.5, -13)
		b.BackgroundColor3 = PALETTE.CyanDim
		b.TextColor3 = PALETTE.Cyan
		b.Font = Enum.Font.GothamBold
		b.TextSize = 15
		b.Text = txt
		b.ZIndex = 4
		b.Parent = row
		addGoldFrame(b, 1, 6, 0.35)
		return b
	end

	local minus = smallBtn("-", -82)
	local plus = smallBtn("+", -42)
	minus.MouseButton1Click:Connect(onMinus)
	plus.MouseButton1Click:Connect(onPlus)
	return lbl
end

-- ===== صفحة PVP =====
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

local paintSpeedRow, speedBox
local paintJumpRow, jumpBox
local paintSpeedPresets, paintJumpPresets

local function syncMoveValues(val)
	Settings.SpeedValue = val
	Settings.JumpValue = val
	if speedBox then speedBox.Text = tostring(val) end
	if jumpBox then jumpBox.Text = tostring(val) end
	if paintSpeedRow then paintSpeedRow() end
	if paintJumpRow then paintJumpRow() end
	if paintSpeedPresets then paintSpeedPresets() end
	if paintJumpPresets then paintJumpPresets() end
end

paintSpeedRow, speedBox = createToggleRow(mainPage, "Speed", Settings.SpeedValue, Settings.SpeedEnabled, true,
	function(v)
		Settings.SpeedEnabled = v
		if not v then restoreSpeed() end
	end,
	function(n)
		if ALLOWED_SPEEDS[n] then
			syncMoveValues(n)
		elseif speedBox then
			speedBox.Text = tostring(Settings.SpeedValue)
		end
	end)

paintSpeedPresets = createPresetRow(mainPage, SPEED_PRESETS,
	function() return Settings.SpeedValue end,
	function(val)
		Settings.SpeedEnabled = true
		syncMoveValues(val)
	end)

paintJumpRow, jumpBox = createToggleRow(mainPage, "Jump", Settings.JumpValue, Settings.JumpEnabled, true,
	function(v)
		Settings.JumpEnabled = v
		if not v then restoreJump() end
	end,
	function(n)
		if ALLOWED_JUMPS[n] then
			syncMoveValues(n)
		elseif jumpBox then
			jumpBox.Text = tostring(Settings.JumpValue)
		end
	end)

paintJumpPresets = createPresetRow(mainPage, JUMP_PRESETS,
	function() return Settings.JumpValue end,
	function(val)
		Settings.JumpEnabled = true
		syncMoveValues(val)
	end)

createToggleRow(mainPage, "PlayerESP", nil, Settings.PlayerESP, false, function(v) Settings.PlayerESP = v; updatePlayerESP() end)
createToggleRow(mainPage, "FruitESP", nil, Settings.FruitESP, false, function(v) setFruitESP(v) end)
createToggleRow(mainPage, "WaterWalk", nil, Settings.WaterWalk, false, function(v) Settings.WaterWalk = v end)

createToggleRow(mainPage, "AntiLag", nil, Settings.AntiLagUsed, false, function(v)
	if v then
		applyAntiLag()
	else
		Settings.AntiLagUsed = false
	end
end, nil, function() return Settings.AntiLagUsed end, function(label, state)
	return state and getText("AntiLagDone") or label
end)

local paintAimHubRow = createToggleRow(mainPage, "Aimbot", nil, Settings.AimbotShowBox, false, function(v)
	Settings.AimbotShowBox = v
	Settings.AimbotEnabled = v
	refreshQuickCamBox()
end, nil, function() return Settings.AimbotShowBox end)

syncCamUI = function()
	paintAimHubRow()
	refreshQuickCamBox()
	for _, fn in ipairs(refreshUIList) do fn() end
end

-- ===== صفحة فاست اتاك (بدون فواكه) =====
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

-- ===== صفحة البحر =====
createToggleRow(seaPage, "BoatSpeed", nil, Settings.BoatSpeedEnabled, false, function(v) Settings.BoatSpeedEnabled = v end)

local meterCard = Instance.new("Frame")
meterCard.Size = UDim2.new(1, -4, 0, 74)
meterCard.BackgroundColor3 = PALETTE.CardBg
meterCard.ZIndex = 3
meterCard.Parent = seaPage
addGoldFrame(meterCard, 1.3, 8, 0.25)

local speedMeterLabel = Instance.new("TextLabel")
speedMeterLabel.Size = UDim2.new(1, -82, 0, 22)
speedMeterLabel.Position = UDim2.new(0, 8, 0, 6)
speedMeterLabel.BackgroundTransparency = 1
speedMeterLabel.Text = string.format("Boat Speed: %d / %d", Settings.BoatSpeed, MAX_BOAT_SPEED)
speedMeterLabel.TextColor3 = PALETTE.TextMain
speedMeterLabel.Font = Enum.Font.Code
speedMeterLabel.TextSize = 12
speedMeterLabel.TextXAlignment = Enum.TextXAlignment.Left
speedMeterLabel.ZIndex = 4
speedMeterLabel.Parent = meterCard

local boatSpeedInput = Instance.new("TextBox")
boatSpeedInput.Size = UDim2.new(0, 64, 0, 22)
boatSpeedInput.Position = UDim2.new(1, -72, 0, 6)
boatSpeedInput.BackgroundColor3 = PALETTE.VoidBg
boatSpeedInput.TextColor3 = PALETTE.Cyan
boatSpeedInput.Font = Enum.Font.Code
boatSpeedInput.TextSize = 12
boatSpeedInput.Text = tostring(Settings.BoatSpeed)
boatSpeedInput.ClearTextOnFocus = false
boatSpeedInput.ZIndex = 4
boatSpeedInput.Parent = meterCard
addGoldFrame(boatSpeedInput, 1, 6, 0.35)

local sliderHitbox = Instance.new("TextButton")
sliderHitbox.Size = UDim2.new(1, -16, 0, 30)
sliderHitbox.Position = UDim2.new(0, 8, 0, 34)
sliderHitbox.BackgroundTransparency = 1
sliderHitbox.Text = ""
sliderHitbox.AutoButtonColor = false
sliderHitbox.ZIndex = 4
sliderHitbox.Parent = meterCard

local meterBg = Instance.new("Frame")
meterBg.Size = UDim2.new(1, 0, 0, 12)
meterBg.Position = UDim2.new(0, 0, 0.5, -6)
meterBg.BackgroundColor3 = Color3.fromRGB(28, 36, 44)
meterBg.ZIndex = 4
meterBg.Parent = sliderHitbox
Instance.new("UICorner", meterBg).CornerRadius = UDim.new(1, 0)

local meterFill = Instance.new("Frame")
meterFill.Size = UDim2.new(Settings.BoatSpeed / MAX_BOAT_SPEED, 0, 1, 0)
meterFill.BackgroundColor3 = PALETTE.Cyan
meterFill.ZIndex = 5
meterFill.Parent = meterBg
Instance.new("UICorner", meterFill).CornerRadius = UDim.new(1, 0)

local sliderKnob = Instance.new("Frame")
sliderKnob.Size = UDim2.new(0, 18, 0, 22)
sliderKnob.AnchorPoint = Vector2.new(0.5, 0.5)
sliderKnob.Position = UDim2.new(Settings.BoatSpeed / MAX_BOAT_SPEED, 0, 0.5, 0)
sliderKnob.BackgroundColor3 = PALETTE.GoldBright
sliderKnob.ZIndex = 6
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

local function applyLanguage()
	Title.Font = getFont()
	Title.Text = getText("Title")
	SubTitle.Text = getText("Sub")
	Title.TextXAlignment = (Settings.Lang == "AR") and Enum.TextXAlignment.Right or Enum.TextXAlignment.Left
	SubTitle.TextXAlignment = (Settings.Lang == "AR") and Enum.TextXAlignment.Right or Enum.TextXAlignment.Left
	LangBtn.Text = getText("LangBtn")
	refreshTabs()
	for _, fn in ipairs(refreshUIList) do fn() end
	refreshQuickCamBox()
	if Settings.PlayerESP then updatePlayerESP() end
end

LangBtn.MouseButton1Click:Connect(function()
	Settings.Lang = (Settings.Lang == "EN") and "AR" or "EN"
	applyLanguage()
end)

applyLanguage()
setMenuVisible(true)
