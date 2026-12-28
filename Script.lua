local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")

local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

local MAX_BOAT_SPEED = 500
local SPEED_PRESETS = { 100, 200, 300 }
local ALLOWED_SPEEDS = { [100] = true, [200] = true, [300] = true }
local JUMP_PRESETS = { 100, 200, 300 }
local ALLOWED_JUMPS = { [100] = true, [200] = true, [300] = true }
local ICON_ASSET_ID = "rbxassetid://139651071671894"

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
	MaxAimDist = 250,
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
	BoatSpeed = 140
}

local Texts = {
	EN = {
		Title = "hamo👻 // ROOT", LangBtn = "AR", TabMain = "PVP", TabAttack = "ATK", TabSea = "SEA",
		Speed = "SPEED", Jump = "JUMP", WaterWalk = "WATER WALK", PlayerESP = "PLAYER ESP",
		FruitESP = "FRUIT ESP", AntiLag = "ANTI LAG", Aimbot = "AIMBOT", FastAttack = "FAST ATTACK",
		MultiTarget = "MULTI HIT", AutoProximity = "AUTO PROX", AutoFace = "AUTO FACE", BoatSpeed = "BOAT SPEED",
		QuickAimTitle = "hamo👻 AIM", On = "ON", Off = "OFF"
	},
	AR = {
		Title = "hamo👻 // ROOT", LangBtn = "EN", TabMain = "PVP", TabAttack = "هجوم", TabSea = "بحر",
		Speed = "السرعة", Jump = "القفز", WaterWalk = "مشي الماء", PlayerESP = "كشف اللاعبين",
		FruitESP = "كشف الفواكه", AntiLag = "تقليل اللاج", Aimbot = "ايم بوت", FastAttack = "فاست اتاك",
		MultiTarget = "استهداف متعدد", AutoProximity = "تفعيل قرب", AutoFace = "توجيه تلقائي", BoatSpeed = "سرعة السفينة",
		QuickAimTitle = "hamo👻 AIM", On = "ON", Off = "OFF"
	}
}

local function T(k)
	return (Texts[Settings.Lang] and Texts[Settings.Lang][k]) or Texts.EN[k]
end

local parentGui = (gethui and gethui()) or LocalPlayer:WaitForChild("PlayerGui")
if parentGui:FindFirstChild("HamoHubGui") then
	parentGui.HamoHubGui:Destroy()
end

local function makeDraggable(obj, onClick)
	local dragging, moved, inputRef, startPos, dragStart = false, false, nil, UDim2.new(), Vector2.zero
	obj.InputBegan:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
			dragging, moved, inputRef = true, false, inp
			startPos, dragStart = obj.Position, Vector2.new(inp.Position.X, inp.Position.Y)
			local c
			c = inp.Changed:Connect(function()
				if inp.UserInputState == Enum.UserInputState.End then
					dragging = false
					if c then c:Disconnect() end
					if not moved and onClick then onClick() end
				end
			end)
		end
	end)
	obj.InputChanged:Connect(function(inp)
		if dragging and inp == inputRef and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType.Touch) then
			local d = Vector2.new(inp.Position.X, inp.Position.Y) - dragStart
			if d.Magnitude > 6 then moved = true end
			obj.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end)
end

-- منصة الماء
local waterPart = Instance.new("Part")
waterPart.Name = "HamoWaterPlatform"
waterPart.Anchored, waterPart.CanCollide, waterPart.Transparency = true, true, 1
waterPart.Size = Vector3.new(60, 12, 60)
waterPart.Position = Vector3.new(0, -500, 0)
waterPart.Parent = Workspace

RunService.Heartbeat:Connect(function()
	Camera = Workspace.CurrentCamera
	local root = Settings.WaterWalk and LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
	if root and root.Position.Y > -1.3 then
		waterPart.CanCollide = true
		waterPart.Position = Vector3.new(root.Position.X, -7.8, root.Position.Z)
	else
		waterPart.CanCollide = false
		waterPart.Position = Vector3.new(0, -500, 0)
	end
end)

-- دائرة صغيرة على أقرب لاعب عند تفعيل الإيم بوت
local aimCircleGui = Instance.new("BillboardGui")
aimCircleGui.Name = "HamoAimCircle"
aimCircleGui.Size = UDim2.new(0, 26, 0, 26)
aimCircleGui.AlwaysOnTop = true
aimCircleGui.Enabled = false

local aimCircleFrame = Instance.new("Frame")
aimCircleFrame.Size = UDim2.new(1, 0, 1, 0)
aimCircleFrame.BackgroundTransparency = 1
aimCircleFrame.Parent = aimCircleGui

local aimCircleCorner = Instance.new("UICorner")
aimCircleCorner.CornerRadius = UDim.new(1, 0)
aimCircleCorner.Parent = aimCircleFrame

local aimCircleStroke = Instance.new("UIStroke")
aimCircleStroke.Color = Color3.fromRGB(0, 255, 136)
aimCircleStroke.Thickness = 2
aimCircleStroke.Parent = aimCircleFrame

local currentTargetPart = nil

local function getClosestPlayerTarget()
	local myRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
	if not myRoot then return nil end
	local best, bestDist = nil, Settings.MaxAimDist
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer and plr.Character then
			if Settings.TeamCheck and plr.Team == LocalPlayer.Team then continue end
			local hum = plr.Character:FindFirstChildOfClass("Humanoid")
			local part = plr.Character:FindFirstChild(Settings.TargetPart) or plr.Character:FindFirstChild("HumanoidRootPart")
			if hum and hum.Health > 0 and part then
				local d = (myRoot.Position - part.Position).Magnitude
				if d < bestDist then bestDist, best = d, part end
			end
		end
	end
	return best
end

local lastScan = 0
RunService.RenderStepped:Connect(function()
	Camera = Workspace.CurrentCamera
	local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		if Settings.SpeedEnabled then
			hum.WalkSpeed = ALLOWED_SPEEDS[Settings.SpeedValue] and Settings.SpeedValue or 100
		end
		if Settings.JumpEnabled then
			hum.UseJumpPower = true
			hum.JumpPower = ALLOWED_JUMPS[Settings.JumpValue] and Settings.JumpValue or 100
		end
	end
	if os.clock() - lastScan > 0.08 then
		lastScan = os.clock()
		currentTargetPart = getClosestPlayerTarget()
	end
	if Settings.AimbotShowBox and Settings.AimbotEnabled and currentTargetPart and currentTargetPart.Parent then
		aimCircleGui.Parent = currentTargetPart
		aimCircleGui.Adornee = currentTargetPart
		aimCircleGui.Enabled = true
	else
		aimCircleGui.Enabled = false
		aimCircleGui.Parent = nil
	end
end)

-- Silent Aim (360)
if hookmetamethod and getnamecallmethod then
	local oldNamecall
	oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
		local method = getnamecallmethod()
		if Settings.AimbotShowBox and Settings.AimbotEnabled and Settings.SilentAim and currentTargetPart and currentTargetPart.Parent then
			if method == "FireServer" or method == "InvokeServer" then
				local n = self.Name
				if not (string.find(n, "Analytics", 1, true) or string.find(n, "Ping", 1, true) or n == "Location") then
					local args = { ... }
					local cam = Workspace.CurrentCamera
					local modified = false
					local tPos = currentTargetPart.Position
					for i = 1, #args do
						local v = args[i]
						if typeof(v) == "CFrame" then
							args[i] = CFrame.new(v.Position, tPos)
							modified = true
						elseif typeof(v) == "Vector3" then
							if cam and v.Magnitude > 0.5 and v.Magnitude < 1.5 then
								args[i] = (tPos - cam.CFrame.Position).Unit
								modified = true
							elseif v.Magnitude > 5 then
								args[i] = tPos
								modified = true
							end
						end
					end
					if modified then return oldNamecall(self, table.unpack(args)) end
				end
			end
		end
		return oldNamecall(self, ...)
	end)
end

-- Fast Attack
local FRUIT_NAMES = {
	rocket=1,spin=1,chop=1,spring=1,bomb=1,smoke=1,spike=1,flame=1,falcon=1,ice=1,sand=1,dark=1,
	diamond=1,light=1,rubber=1,barrier=1,ghost=1,magma=1,quake=1,buddha=1,love=1,spider=1,sound=1,
	phoenix=1,portal=1,rumble=1,pain=1,blizzard=1,gravity=1,mammoth=1,trex=1,dough=1,shadow=1,
	venom=1,control=1,gas=1,spirit=1,leopard=1,kitsune=1,yeti=1,dragon=1
}

local function isGunTool(tool)
	if not tool or not tool:IsA("Tool") then return false end
	local n = string.lower(tool.Name or "")
	return string.find(n, "gun", 1, true)
		or string.find(n, "rifle", 1, true)
		or string.find(n, "pistol", 1, true)
		or string.find(n, "bow", 1, true)
		or string.find(n, "musket", 1, true)
		or string.find(n, "flintlock", 1, true)
		or string.find(n, "kabucha", 1, true)
		or string.find(n, "bazaar", 1, true)
		or tool:FindFirstChild("RemoteFunction") ~= nil
end

local function isFruitTool(tool)
	if not tool or not tool:IsA("Tool") or isGunTool(tool) then return false end
	local n = string.lower(tool.Name or "")
	if string.find(n, "fruit", 1, true) or tool:GetAttribute("FruitName") ~= nil or tool:GetAttribute("IsFruit") == true then
		return true
	end
	local clean = n:gsub("[%s%-]", "")
	return FRUIT_NAMES[clean] ~= nil
end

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

local function fireRemotes(tool, targetPos)
	if not tool then return end
	for _, obj in ipairs(tool:GetDescendants()) do
		if obj:IsA("RemoteEvent") then
			pcall(function() obj:FireServer(targetPos) end)
		elseif obj:IsA("RemoteFunction") then
			pcall(function() obj:InvokeServer(targetPos) end)
		end
	end
end

local lastAtk, atkIdx = 0, 0
local function doAttack(targets, tool)
	local root = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
	if not root then return end

	local focus = nil
	if #targets > 0 then
		atkIdx = (atkIdx % #targets) + 1
		focus = Settings.MultiTarget and targets[atkIdx] or targets[1]
	elseif currentTargetPart and currentTargetPart.Parent then
		focus = { model = currentTargetPart.Parent, part = currentTargetPart }
	end

	if Settings.AutoFace and focus and focus.part then
		root.CFrame = CFrame.lookAt(root.Position, Vector3.new(focus.part.Position.X, root.Position.Y, focus.part.Position.Z))
	end

	local net = ReplicatedStorage:FindFirstChild("Modules")
	net = net and net:FindFirstChild("Net")
	if net and #targets > 0 then
		local regAtk = net:FindFirstChild("RE/RegisterAttack")
		local regHit = net:FindFirstChild("RE/RegisterHit")
		if regAtk then pcall(function() regAtk:FireServer(0) end) end
		if regHit then
			local parts = {}
			for _, e in ipairs(targets) do table.insert(parts, { e.model, e.part }) end
			if Settings.MultiTarget then
				for _, e in ipairs(targets) do pcall(function() regHit:FireServer(e.part, parts) end) end
			elseif focus then
				pcall(function() regHit:FireServer(focus.part, { { focus.model, focus.part } }) end)
			end
		end
	end

	if tool then
		if isFruitTool(tool) then
			-- الفاكهة تدمج عبر RegisterAttack/RegisterHit فقط بدون تفعيل ضربات M1 في الهوا
			return
		elseif isGunTool(tool) then
			local targetPos = (focus and focus.part and focus.part.Position)
				or (Camera and (Camera.CFrame.Position + Camera.CFrame.LookVector * 100))
				or (root.Position + root.CFrame.LookVector * 100)
			pcall(function() fireRemotes(tool, targetPos) end)
			pcall(function() tool:Activate() end)
		else
			pcall(function() tool:Activate() end)
		end
	end
end

-- سرعة السفينة
local function findBoat(char)
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local seat = hum and hum.SeatPart
	if seat then return seat, seat:FindFirstAncestorOfClass("Model") end
	if not root then return nil, nil end
	local boats = Workspace:FindFirstChild("Boats")
	if boats then
		for _, m in ipairs(boats:GetChildren()) do
			local s = m:FindFirstChildWhichIsA("VehicleSeat", true) or m:FindFirstChildWhichIsA("Seat", true)
			local p = m.PrimaryPart or s
			if s and p and (p.Position - root.Position).Magnitude <= 40 then return s, m end
		end
	end
	return nil, nil
end

local function updateBoat(char)
	if not Settings.BoatSpeedEnabled then return end
	local seat, boat = findBoat(char)
	if not seat then return end
	local cap = math.clamp(Settings.BoatSpeed, 0, MAX_BOAT_SPEED)
	local thr = (seat:IsA("VehicleSeat") and ((seat.ThrottleFloat ~= 0 and seat.ThrottleFloat) or seat.Throttle)) or 0
	if seat:IsA("VehicleSeat") then seat.MaxSpeed = cap end
	if math.abs(thr) > 0.05 then
		local look = seat.CFrame.LookVector
		local dir = Vector3.new(look.X, 0, look.Z)
		if dir.Magnitude > 0.001 then
			dir = dir.Unit * thr
			local vel = Vector3.new(dir.X * cap, seat.AssemblyLinearVelocity.Y, dir.Z * cap)
			seat.AssemblyLinearVelocity = seat.AssemblyLinearVelocity:Lerp(vel, 0.65)
			if boat then
				local mainPart = boat.PrimaryPart or boat:FindFirstChildWhichIsA("BasePart")
				if mainPart then mainPart.AssemblyLinearVelocity = mainPart.AssemblyLinearVelocity:Lerp(vel, 0.65) end
				for _, d in ipairs(boat:GetDescendants()) do
					if d:IsA("BodyVelocity") then
						d.MaxForce = Vector3.new(1e7, 0, 1e7)
						d.Velocity = Vector3.new(dir.X * cap, 0, dir.Z * cap)
					elseif d:IsA("LinearVelocity") then
						d.MaxForce = 1e7
						d.VectorVelocity = Vector3.new(dir.X * cap, 0, dir.Z * cap)
					end
				end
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
	local shouldFire = (Settings.FastAttack or (Settings.AutoProximity and #targets > 0))
		and (isGunTool(tool) or #targets > 0)
	if shouldFire and (os.clock() - lastAtk >= Settings.AttackDelay) then
		lastAtk = os.clock()
		pcall(doAttack, targets, tool)
	end
end)

-- ESP & AntiLag
local function applyAntiLag()
	if Settings.AntiLagUsed then return end
	Settings.AntiLagUsed = true
	Lighting.GlobalShadows, Lighting.FogEnd = false, 9e9
	for _, v in ipairs(Workspace:GetDescendants()) do
		if v:IsA("BasePart") then v.Material, v.Reflectance = Enum.Material.SmoothPlastic, 0
		elseif v:IsA("Decal") or v:IsA("Texture") then v.Transparency = 1
		elseif v:IsA("ParticleEmitter") or v:IsA("Trail") then v.Enabled = false end
	end
end

local blockedFruitWords = {
	"dealer", "gacha", "shop", "random", "vendor", "npc", "quest", "raid",
	"mastery", "awakening", "title", "boat", "ship", "island", "boss"
}

local function isBlockedFruitText(text)
	local lower = " " .. string.lower(text or "") .. " "
	for _, w in ipairs(blockedFruitWords) do
		if string.find(lower, " " .. w .. " ", 1, true) or string.find(string.lower(text or ""), w, 1, true) then
			return true
		end
	end
	return false
end

local function isInsideNPCOrDealer(obj)
	local cur = obj
	while cur and cur ~= Workspace do
		local n = string.lower(cur.Name or "")
		if n == "npcs" or isBlockedFruitText(n) then
			return true
		end
		if cur:IsA("Model") and cur:FindFirstChildOfClass("Humanoid") and not Players:GetPlayerFromCharacter(cur) then
			return true
		end
		cur = cur.Parent
	end
	return false
end

local fruitTags, fruitConns = {}, {}
local function clearFruitESP()
	for k, b in pairs(fruitTags) do
		if b and b.Parent then b:Destroy() end
		fruitTags[k] = nil
	end
end

local function setFruitESP(on)
	Settings.FruitESP = on
	for _, c in ipairs(fruitConns) do c:Disconnect() end
	table.clear(fruitConns)
	if not on then clearFruitESP(); return end

	local function tag(obj)
		if not (obj:IsA("Tool") or obj:IsA("Model")) then return end
		if obj:FindFirstAncestorOfClass("Backpack") or Players:GetPlayerFromCharacter(obj.Parent) then return end
		if isInsideNPCOrDealer(obj) then return end

		local raw = tostring(obj:GetAttribute("FruitName") or obj.Name or "")
		if isBlockedFruitText(raw) then return end

		local lower = string.lower(raw)
		local isSpawned = string.find(lower, "fruit", 1, true) or obj:GetAttribute("FruitName") ~= nil
		if not isSpawned then return end

		local anchor = obj:FindFirstChild("Handle") or obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart")
		if anchor and not fruitTags[obj] then
			local bg = Instance.new("BillboardGui")
			bg.Name, bg.Size, bg.StudsOffset, bg.AlwaysOnTop, bg.Adornee, bg.Parent = "HamoFruitESP", UDim2.new(0, 140, 0, 24), Vector3.new(0, 2, 0), true, anchor, obj
			local lbl = Instance.new("TextLabel")
			lbl.Size, lbl.BackgroundTransparency, lbl.TextColor3, lbl.Font, lbl.TextSize, lbl.Text, lbl.Parent = UDim2.new(1,0,1,0), 1, Color3.fromRGB(0,255,136), Enum.Font.Code, 13, ">> " .. raw, bg
			fruitTags[obj] = bg
		end
	end

	for _, o in ipairs(Workspace:GetDescendants()) do tag(o) end
	table.insert(fruitConns, Workspace.DescendantAdded:Connect(function(o)
		task.defer(function() if Settings.FruitESP then tag(o) end end)
	end))
	table.insert(fruitConns, Workspace.DescendantRemoving:Connect(function(o)
		local b = fruitTags[o]
		if b then
			if b.Parent then b:Destroy() end
			fruitTags[o] = nil
		end
	end))
end

local function getPlayerTeamColor(plr)
	local teamName = plr.Team and string.lower(plr.Team.Name) or ""
	if string.find(teamName, "marine", 1, true) then
		return Color3.fromRGB(0, 170, 255)
	end
	return Color3.fromRGB(255, 55, 80)
end

local function updatePlayerESP()
	local myRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer and plr.Character then
			local hrp = plr.Character:FindFirstChild("HumanoidRootPart")
			local hum = plr.Character:FindFirstChildOfClass("Humanoid")
			local old = hrp and hrp:FindFirstChild("HamoPlrESP")
			if Settings.PlayerESP and hrp and hum and hum.Health > 0 then
				if not old then
					old = Instance.new("BillboardGui")
					old.Name, old.Size, old.StudsOffset, old.AlwaysOnTop, old.Parent = "HamoPlrESP", UDim2.new(0, 170, 0, 26), Vector3.new(0, 2.6, 0), true, hrp
					local l = Instance.new("TextLabel")
					l.Name, l.Size, l.BackgroundTransparency, l.Font, l.TextSize, l.Parent = "L", UDim2.new(1,0,1,0), 1, Enum.Font.GothamBold, 12, old
				end
				local d = myRoot and math.floor((myRoot.Position - hrp.Position).Magnitude) or 0
				old.L.TextColor3 = getPlayerTeamColor(plr)
				old.L.Text = string.format("[%s | %dm]", plr.Name, d)
			elseif old then
				old:Destroy()
			end
		end
	end
end

task.spawn(function()
	while task.wait(1.5) do
		if Settings.PlayerESP then updatePlayerESP() end
	end
end)

-- واجهة هاكر باسم hamo👻 في وسط الشاشة
local PAL = {
	Bg = Color3.fromRGB(7, 11, 9),
	Card = Color3.fromRGB(13, 20, 16),
	Act = Color3.fromRGB(14, 36, 24),
	Green = Color3.fromRGB(0, 255, 136),
	Dim = Color3.fromRGB(0, 130, 72),
	Cyan = Color3.fromRGB(0, 225, 255),
	Red = Color3.fromRGB(255, 65, 95),
	Txt = Color3.fromRGB(195, 255, 215),
	Muted = Color3.fromRGB(100, 145, 120)
}

local function stroke(inst, col, th, r)
	if r then
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, r)
		c.Parent = inst
	end
	local s = Instance.new("UIStroke")
	s.Color, s.Thickness, s.Transparency, s.Parent = col or PAL.Dim, th or 1.1, 0.25, inst
	return s
end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "HamoHubGui"
ScreenGui.ResetOnSpawn = false
ScreenGui.Parent = parentGui

-- شاشة التحميل: حمو👻
local Boot = Instance.new("Frame")
Boot.Size = UDim2.new(0, 220, 0, 86)
Boot.Position = UDim2.new(0.5, -110, 0.5, -43)
Boot.BackgroundColor3 = PAL.Bg
Boot.ZIndex = 100
Boot.Parent = ScreenGui
stroke(Boot, PAL.Green, 1.8, 6)

local BootTxt = Instance.new("TextLabel")
BootTxt.Size = UDim2.new(1, 0, 0, 30)
BootTxt.Position = UDim2.new(0, 0, 0, 8)
BootTxt.BackgroundTransparency = 1
BootTxt.Text = "حمو👻"
BootTxt.TextColor3 = PAL.Green
BootTxt.Font = Enum.Font.GothamBold
BootTxt.TextSize = 20
BootTxt.ZIndex = 101
BootTxt.Parent = Boot

local BootBg = Instance.new("Frame")
BootBg.Size = UDim2.new(1, -24, 0, 12)
BootBg.Position = UDim2.new(0, 12, 0, 46)
BootBg.BackgroundColor3 = PAL.Card
BootBg.ZIndex = 101
BootBg.Parent = Boot
stroke(BootBg, PAL.Dim, 1, 3)

local BootFill = Instance.new("Frame")
BootFill.Size = UDim2.new(0, 0, 1, 0)
BootFill.BackgroundColor3 = PAL.Green
BootFill.ZIndex = 102
BootFill.Parent = BootBg
Instance.new("UICorner", BootFill).CornerRadius = UDim.new(0, 3)

local BootPct = Instance.new("TextLabel")
BootPct.Size = UDim2.new(1, 0, 0, 16)
BootPct.Position = UDim2.new(0, 0, 0, 62)
BootPct.BackgroundTransparency = 1
BootPct.Text = "0%"
BootPct.TextColor3 = PAL.Cyan
BootPct.Font = Enum.Font.Code
BootPct.TextSize = 11
BootPct.ZIndex = 101
BootPct.Parent = Boot

-- زر فتح صغير وعليه اسم حمو👻 كبير وواضح
local ToggleBtn = Instance.new("ImageButton")
ToggleBtn.Size = UDim2.new(0, 74, 0, 74)
ToggleBtn.Position = UDim2.new(0, 12, 0.35, 0)
ToggleBtn.BackgroundColor3 = PAL.Bg
ToggleBtn.Image = ICON_ASSET_ID
ToggleBtn.ScaleType = Enum.ScaleType.Crop
ToggleBtn.Active, ToggleBtn.Draggable, ToggleBtn.Visible = true, true, false
ToggleBtn.Parent = ScreenGui
stroke(ToggleBtn, PAL.Green, 1.8, 8)

local ToggleTag = Instance.new("TextLabel")
ToggleTag.Size = UDim2.new(1, -4, 0, 28)
ToggleTag.Position = UDim2.new(0, 2, 1, -30)
ToggleTag.BackgroundColor3 = PAL.Bg
ToggleTag.BackgroundTransparency = 0.15
ToggleTag.Text = "حمو👻"
ToggleTag.TextColor3 = PAL.Green
ToggleTag.Font = Enum.Font.GothamBold
ToggleTag.TextScaled = true
ToggleTag.Parent = ToggleBtn
local toggleConstraint = Instance.new("UITextSizeConstraint")
toggleConstraint.MaxTextSize = 20
toggleConstraint.MinTextSize = 12
toggleConstraint.Parent = ToggleTag
Instance.new("UICorner", ToggleTag).CornerRadius = UDim.new(0, 5)

-- القائمة الرئيسية الصغيرة في وسط الشاشة
local Main = Instance.new("Frame")
Main.Size = UDim2.new(0, 310, 0, 340)
Main.Position = UDim2.new(0.5, -155, 0.5, -170)
Main.BackgroundColor3 = PAL.Bg
Main.ClipsDescendants, Main.Visible, Main.Active, Main.Draggable = true, false, true, true
Main.Parent = ScreenGui
stroke(Main, PAL.Green, 1.6, 8)

local scale = Instance.new("UIScale")
scale.Scale = 0.9
scale.Parent = Main

local Header = Instance.new("Frame")
Header.Size = UDim2.new(1, -12, 0, 34)
Header.Position = UDim2.new(0, 6, 0, 6)
Header.BackgroundColor3 = PAL.Card
Header.Parent = Main
stroke(Header, PAL.Dim, 1, 5)

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -62, 1, 0)
Title.Position = UDim2.new(0, 8, 0, 0)
Title.BackgroundTransparency = 1
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Font = Enum.Font.GothamBold
Title.TextSize = 12
Title.TextColor3 = PAL.Green
Title.Parent = Header

local LangBtn = Instance.new("TextButton")
LangBtn.Size = UDim2.new(0, 44, 0, 24)
LangBtn.Position = UDim2.new(1, -50, 0.5, -12)
LangBtn.BackgroundColor3 = PAL.Act
LangBtn.TextColor3 = PAL.Cyan
LangBtn.Font = Enum.Font.Code
LangBtn.TextSize = 11
LangBtn.Parent = Header
stroke(LangBtn, PAL.Cyan, 1, 4)

local TabBar = Instance.new("Frame")
TabBar.Size = UDim2.new(1, -12, 0, 26)
TabBar.Position = UDim2.new(0, 6, 0, 44)
TabBar.BackgroundTransparency = 1
TabBar.Parent = Main

local function makeTab(key, x, w)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(w, -3, 1, 0)
	b.Position = UDim2.new(x, 1.5, 0, 0)
	b.Font = Enum.Font.GothamBold
	b.TextSize = 11
	b.Parent = TabBar
	local s = stroke(b, PAL.Dim, 1, 4)
	return b, s
end

local tMain, sMain = makeTab("TabMain", 0, 0.34)
local tAtk, sAtk   = makeTab("TabAttack", 0.34, 0.33)
local tSea, sSea   = makeTab("TabSea", 0.67, 0.33)

local function makePage()
	local sf = Instance.new("ScrollingFrame")
	sf.Size = UDim2.new(1, -12, 1, -78)
	sf.Position = UDim2.new(0, 6, 0, 74)
	sf.BackgroundTransparency = 1
	sf.ScrollBarThickness = 3
	sf.ScrollBarImageColor3 = PAL.Green
	sf.Parent = Main
	local lay = Instance.new("UIListLayout")
	lay.Padding = UDim.new(0, 6)
	lay.Parent = sf
	lay:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		sf.CanvasSize = UDim2.new(0, 0, 0, lay.AbsoluteContentSize.Y + 8)
	end)
	return sf
end

local pMain, pAtk, pSea = makePage(), makePage(), makePage()

local refreshList = {}
local QuickAim = Instance.new("TextButton")
QuickAim.Size = UDim2.new(0, 88, 0, 44)
QuickAim.Position = UDim2.new(0.83, 0, 0.38, 0)
QuickAim.BackgroundColor3 = PAL.Bg
QuickAim.Text = ""
QuickAim.Visible, QuickAim.ZIndex = false, 30
QuickAim.Parent = ScreenGui
local qStroke = stroke(QuickAim, PAL.Green, 1.4, 6)

local qLbl = Instance.new("TextLabel")
qLbl.Size = UDim2.new(1, 0, 1, 0)
qLbl.BackgroundTransparency = 1
qLbl.Font = Enum.Font.GothamBold
qLbl.TextSize = 11
qLbl.ZIndex = 31
qLbl.Parent = QuickAim

local function refreshQuick()
	QuickAim.Visible = Settings.AimbotShowBox
	local on = Settings.AimbotEnabled
	qLbl.Text = T("QuickAimTitle") .. "\n" .. (on and "[ON]" or "[OFF]")
	qLbl.TextColor3 = on and PAL.Green or PAL.Red
	QuickAim.BackgroundColor3 = on and PAL.Act or Color3.fromRGB(24, 9, 13)
	qStroke.Color = on and PAL.Green or PAL.Red
end

makeDraggable(QuickAim, function()
	Settings.AimbotEnabled = not Settings.AimbotEnabled
	refreshQuick()
	for _, f in ipairs(refreshList) do f() end
end)

local function addRow(parent, key, getter, onToggle, presets, onPreset)
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, -2, 0, 32)
	row.BackgroundColor3 = PAL.Card
	row.Parent = parent
	local rs = stroke(row, PAL.Dim, 1, 5)

	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(1, -64, 1, 0)
	btn.Position = UDim2.new(0, 8, 0, 0)
	btn.BackgroundTransparency = 1
	btn.TextXAlignment = Enum.TextXAlignment.Left
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 11
	btn.Parent = row

	local sw = Instance.new("TextButton")
	sw.Size = UDim2.new(0, 48, 0, 22)
	sw.Position = UDim2.new(1, -54, 0.5, -11)
	sw.Font = Enum.Font.Code
	sw.TextSize = 10
	sw.Parent = row
	local ss = stroke(sw, PAL.Dim, 1, 4)

	local function paint()
		local v = getter()
		btn.Text = "> " .. T(key)
		btn.TextColor3 = v and PAL.Green or PAL.Txt
		row.BackgroundColor3 = v and PAL.Act or PAL.Card
		rs.Color = v and PAL.Green or PAL.Dim
		sw.Text = v and "ON" or "OFF"
		sw.BackgroundColor3 = v and PAL.Green or PAL.Bg
		sw.TextColor3 = v and PAL.Bg or PAL.Muted
		ss.Color = v and PAL.Green or PAL.Dim
	end

	local function flip()
		onToggle(not getter())
		paint()
		for _, f in ipairs(refreshList) do f() end
	end

	btn.MouseButton1Click:Connect(flip)
	sw.MouseButton1Click:Connect(flip)
	paint()
	table.insert(refreshList, paint)

	if presets then
		local pr = Instance.new("Frame")
		pr.Size = UDim2.new(1, -2, 0, 24)
		pr.BackgroundTransparency = 1
		pr.Parent = parent
		local bs = {}
		for i, val in ipairs(presets) do
			local b = Instance.new("TextButton")
			b.Size = UDim2.new(1 / #presets, -4, 1, 0)
			b.Position = UDim2.new((i - 1) / #presets, 2, 0, 0)
			b.Font = Enum.Font.Code
			b.TextSize = 11
			b.Text = tostring(val)
			b.Parent = pr
			local s = stroke(b, PAL.Dim, 1, 4)
			table.insert(bs, { b = b, s = s, v = val })
			b.MouseButton1Click:Connect(function()
				onPreset(val)
				for _, f in ipairs(refreshList) do f() end
			end)
		end
		table.insert(refreshList, function()
			local cur = getter()
			for _, it in ipairs(bs) do
				local act = (cur == it.v)
				it.b.BackgroundColor3 = act and PAL.Act or PAL.Card
				it.b.TextColor3 = act and PAL.Green or PAL.Muted
				it.s.Color = act and PAL.Green or PAL.Dim
			end
		end)
	end
end

-- PVP (سرعة وقفز منفصلين)
addRow(pMain, "Speed", function() return Settings.SpeedEnabled end, function(v)
	Settings.SpeedEnabled = v
	if not v and LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid") then
		LocalPlayer.Character:FindFirstChildOfClass("Humanoid").WalkSpeed = 16
	end
end, SPEED_PRESETS, function(val) Settings.SpeedEnabled, Settings.SpeedValue = true, val end)

addRow(pMain, "Jump", function() return Settings.JumpEnabled end, function(v)
	Settings.JumpEnabled = v
	if not v and LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid") then
		local h = LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
		h.UseJumpPower, h.JumpHeight = false, 7.2
	end
end, JUMP_PRESETS, function(val) Settings.JumpEnabled, Settings.JumpValue = true, val end)

addRow(pMain, "Aimbot", function() return Settings.AimbotShowBox end, function(v)
	Settings.AimbotShowBox, Settings.AimbotEnabled = v, v
	refreshQuick()
end)
addRow(pMain, "PlayerESP", function() return Settings.PlayerESP end, function(v) Settings.PlayerESP = v; updatePlayerESP() end)
addRow(pMain, "FruitESP", function() return Settings.FruitESP end, setFruitESP)
addRow(pMain, "WaterWalk", function() return Settings.WaterWalk end, function(v) Settings.WaterWalk = v end)
addRow(pMain, "AntiLag", function() return Settings.AntiLagUsed end, function(v)
	if v then applyAntiLag() else Settings.AntiLagUsed = false end
end)

-- ATK
addRow(pAtk, "FastAttack", function() return Settings.FastAttack end, function(v) Settings.FastAttack = v end)
addRow(pAtk, "MultiTarget", function() return Settings.MultiTarget end, function(v) Settings.MultiTarget = v end)
addRow(pAtk, "AutoProximity", function() return Settings.AutoProximity end, function(v) Settings.AutoProximity = v end)
addRow(pAtk, "AutoFace", function() return Settings.AutoFace end, function(v) Settings.AutoFace = v end)

-- SEA
addRow(pSea, "BoatSpeed", function() return Settings.BoatSpeedEnabled end, function(v) Settings.BoatSpeedEnabled = v end, { 120, 250, 450 }, function(val)
	Settings.BoatSpeedEnabled, Settings.BoatSpeed = true, val
end)

local function paintTabs()
	pMain.Visible, pAtk.Visible, pSea.Visible = Settings.ActiveTab == "PVP", Settings.ActiveTab == "ATK", Settings.ActiveTab == "SEA"
	for _, it in ipairs({ { tMain, sMain, "PVP", "TabMain" }, { tAtk, sAtk, "ATK", "TabAttack" }, { tSea, sSea, "SEA", "TabSea" } }) do
		local act = Settings.ActiveTab == it[3]
		it[1].Text = act and ("[" .. T(it[4]) .. "]") or T(it[4])
		it[1].BackgroundColor3 = act and PAL.Act or PAL.Card
		it[1].TextColor3 = act and PAL.Green or PAL.Muted
		it[2].Color = act and PAL.Green or PAL.Dim
	end
end

tMain.MouseButton1Click:Connect(function() Settings.ActiveTab = "PVP"; paintTabs() end)
tAtk.MouseButton1Click:Connect(function() Settings.ActiveTab = "ATK"; paintTabs() end)
tSea.MouseButton1Click:Connect(function() Settings.ActiveTab = "SEA"; paintTabs() end)

local function applyLang()
	Title.Text = T("Title")
	LangBtn.Text = T("LangBtn")
	paintTabs()
	refreshQuick()
	for _, f in ipairs(refreshList) do f() end
end

LangBtn.MouseButton1Click:Connect(function()
	Settings.Lang = Settings.Lang == "AR" and "EN" or "AR"
	applyLang()
end)

local menuOpen = false
local function setMenu(v)
	menuOpen = v
	if v then
		Main.Position = UDim2.new(0.5, -155, 0.5, -170)
		Main.Visible, scale.Scale = true, 0.85
		TweenService:Create(scale, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	else
		Main.Visible = false
	end
end

ToggleBtn.MouseButton1Click:Connect(function() setMenu(not menuOpen) end)

applyLang()
task.spawn(function()
	local t0 = os.clock()
	while os.clock() - t0 < 1.2 do
		local p = math.clamp((os.clock() - t0) / 1.2, 0, 1)
		BootFill.Size = UDim2.new(p, 0, 1, 0)
		BootPct.Text = string.format("%d%%", math.floor(p * 100))
		RunService.RenderStepped:Wait()
	end
	Boot:Destroy()
	ToggleBtn.Visible = true
	setMenu(true)
end)
