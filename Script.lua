-- hamo👻 // ROOT  نسخة مصلّحة (تشغيل متكرر آمن + إيم بوت موحّد)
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

-- منصة الماء: السطح عند WATER_TOP مع هامش أمان (hysteresis)
local WATER_TOP = -1.8
local WATER_THICK = 4
local WATER_ON_Y = WATER_TOP - 0.5   -- يتفعّل قرب السطح
local WATER_OFF_Y = WATER_TOP - 4.5  -- ينطفي بس لما يغوص فعلاً

local Settings = {
 Lang = "AR",
 SpeedEnabled = false,
 SpeedValue = 100,
 JumpEnabled = false,
 JumpValue = 100,
 WaterWalk = true,
 PlayerESP = false,
 FruitESP = false,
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
 BoatSpeed = 120
}

-- 1) تنظيف أي تشغيل سابق (يمنع تضاعف الكونكشن والهوك ومنصة الماء)

if getgenv then
 local old = getgenv()
 if old.HamoConns then
  for _, c in ipairs(old.HamoConns) do
   pcall(function() c:Disconnect() end)
  end
  old.HamoConns = nil
 end
 if old.HamoState and old.HamoState.restoreAll then
  pcall(old.HamoState.restoreAll)
 end
 old.HamoState = nil
end

local Conns = {}
if getgenv then getgenv().HamoConns = Conns end

local function bind(sig, fn)
 local c = sig:Connect(fn)
 table.insert(Conns, c)
 return c
end

-- 2) حالة مشتركة (الهوك يقرأ منها دايمًا → ما يتضاعف ولا يقفل)

local Shared = (getgenv and getgenv().HamoShared) or {}
if getgenv then getgenv().HamoShared = Shared end
Shared.Settings = Settings

local SavedHum = Shared.SavedHum
if not SavedHum then
 SavedHum = {}
 Shared.SavedHum = SavedHum
end

local currentTargetPart = nil
Shared.getTargetPart = function()
 return currentTargetPart
end

local function getHum(char)
 return char and char:FindFirstChildOfClass("Humanoid")
end

local function snapshotHum(hum)
 if not hum or SavedHum[hum] then return end
 SavedHum[hum] = {
  WalkSpeed = hum.WalkSpeed,
  UseJumpPower = hum.UseJumpPower,
  JumpPower = hum.JumpPower,
  JumpHeight = hum.JumpHeight
 }
end

local function restoreSpeed(hum)
 local d = hum and SavedHum[hum]
 if not d then return end
 pcall(function() hum.WalkSpeed = d.WalkSpeed end)
end

local function restoreJump(hum)
 local d = hum and SavedHum[hum]
 if not d then return end
 pcall(function()
  hum.UseJumpPower = d.UseJumpPower
  hum.JumpPower = d.JumpPower
  hum.JumpHeight = d.JumpHeight
 end)
end

local function restoreAllHum()
 local list = {}
 for hum in pairs(SavedHum) do table.insert(list, hum) end
 for _, hum in ipairs(list) do
  local d = SavedHum[hum]
  if d and hum and hum.Parent then
   pcall(function()
    hum.WalkSpeed = d.WalkSpeed
    hum.UseJumpPower = d.UseJumpPower
    hum.JumpPower = d.JumpPower
    hum.JumpHeight = d.JumpHeight
   end)
  end
  SavedHum[hum] = nil
 end
end

if getgenv then getgenv().HamoState = { restoreAll = restoreAllHum } end

-- نصوص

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
  if dragging and inp == inputRef and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
   local d = Vector2.new(inp.Position.X, inp.Position.Y) - dragStart
   if d.Magnitude > 6 then moved = true end
   obj.Position = UDim2.new(startPos.X.Scale, startPos.Offset + d.X, startPos.Y.Scale, startPos.Offset + d.Y)
   obj.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
  end
 end)
end

-- 3) منصة الماء (تنظيف القديم أولاً + عتبة صحيحة)

for _, p in ipairs(Workspace:GetChildren()) do
 if p:IsA("BasePart") and p.Name == "HamoWaterPlatform" then
  p:Destroy()
 end
end

local waterPart = Instance.new("Part")
waterPart.Name = "HamoWaterPlatform"
waterPart.Anchored = true
waterPart.CanCollide = false
waterPart.CanQuery = false
waterPart.CanTouch = false
waterPart.Transparency = 1
waterPart.Size = Vector3.new(60, WATER_THICK, 60)
waterPart.Position = Vector3.new(0, -500, 0)
waterPart.Parent = Workspace

bind(RunService.Heartbeat, function()
 Camera = Workspace.CurrentCamera
 local char = LocalPlayer.Character
 local root = char and char:FindFirstChild("HumanoidRootPart")
 local on = false
 if Settings.WaterWalk and root then
  local y = root.Position.Y
  if waterPart.CanCollide then
   on = y > WATER_OFF_Y
  else
   on = y > WATER_ON_Y
  end
 end
 if on and root then
  waterPart.CanCollide = true
  waterPart.CFrame = CFrame.new(root.Position.X, WATER_TOP - WATER_THICK * 0.5, root.Position.Z)
 else
  waterPart.CanCollide = false
  waterPart.CFrame = CFrame.new(0, -500, 0)
 end
end)

-- 4) دائرة الإيم بوت (الأب يتغيّر بس لو الهدف اتغيّر)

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

local lastAimPart = nil

local function getClosestPlayerTarget()
 local myRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
 if not myRoot then return nil end
 local best, bestDist = nil, Settings.MaxAimDist
 for _, plr in ipairs(Players:GetPlayers()) do
  if plr ~= LocalPlayer and plr.Character then
   if Settings.TeamCheck and plr.Team == LocalPlayer.Team then
    -- skip
   else
    local hum = plr.Character:FindFirstChildOfClass("Humanoid")
    local part = plr.Character:FindFirstChild(Settings.TargetPart) or plr.Character:FindFirstChild("HumanoidRootPart")
    if hum and hum.Health > 0 and part then
     local d = (myRoot.Position - part.Position).Magnitude
     if d < bestDist then bestDist, best = d, part end
    end
   end
  end
 end
 return best
end

local lastScan = 0
bind(RunService.RenderStepped, function()
 Camera = Workspace.CurrentCamera
 local char = LocalPlayer.Character
 local hum = char and char:FindFirstChildOfClass("Humanoid")

 -- السرعة / القفز + حفظ الأصل
 if hum and hum.Health > 0 then
  if Settings.SpeedEnabled then
   snapshotHum(hum)
   local v = ALLOWED_SPEEDS[Settings.SpeedValue] and Settings.SpeedValue or 100
   if hum.WalkSpeed ~= v then hum.WalkSpeed = v end
  end
  if Settings.JumpEnabled then
   snapshotHum(hum)
   local v = ALLOWED_JUMPS[Settings.JumpValue] and Settings.JumpValue or 100
   if hum.UseJumpPower ~= true then hum.UseJumpPower = true end
   if hum.JumpPower ~= v then hum.JumpPower = v end
  end
 end

 -- مسح الأهداف
 if os.clock() - lastScan > 0.08 then
  lastScan = os.clock()
  if Settings.AimbotEnabled or Settings.FastAttack or Settings.AutoProximity then
   currentTargetPart = getClosestPlayerTarget()
  else
   currentTargetPart = nil
  end
 end

 -- الدائرة: تحديث الأب فقط عند تغيّر الهدف
 local want = (Settings.AimbotEnabled and currentTargetPart and currentTargetPart.Parent) and currentTargetPart or nil
 if want ~= lastAimPart then
  lastAimPart = want
  if want then
   aimCircleGui.Adornee = want
   aimCircleGui.Parent = want
   aimCircleGui.Enabled = true
  else
   aimCircleGui.Enabled = false
   aimCircleGui.Parent = nil
  end
 end
end)

-- 5) Silent Aim  هوك واحد فقط + checkcaller + قائمة أسماء مسموحة

if hookmetamethod and getnamecallmethod and not (getgenv and getgenv().HamoHooked) then
 if getgenv then getgenv().HamoHooked = true end

 local ALLOW = { "attack", "hit", "shoot", "fire", "damage", "bullet", "aim", "swing" }
 local function allowedName(n)
  local low = string.lower(tostring(n))
  for _, k in ipairs(ALLOW) do
   if string.find(low, k, 1, true) then return true end
  end
  return false
 end

 local oldNamecall
 oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
  if checkcaller and checkcaller() then
   return oldNamecall(self, ...)
  end
  local method = getnamecallmethod()
  if method ~= "FireServer" and method ~= "InvokeServer" then
   return oldNamecall(self, ...)
  end

  local SH = getgenv and getgenv().HamoShared
  local S = SH and SH.Settings
  local target = SH and SH.getTargetPart and SH.getTargetPart()
  if not S or not S.AimbotEnabled or not S.SilentAim or not target or not target.Parent then
   return oldNamecall(self, ...)
  end

  local okType, isRemote = pcall(function()
   if typeof(self) ~= "Instance" then return false end
   local cn = self.ClassName
   return cn == "RemoteEvent" or cn == "RemoteFunction"
  end)
  if not okType or not isRemote then
   return oldNamecall(self, ...)
  end
  if not allowedName(self.Name) then
   return oldNamecall(self, ...)
  end

  local args = { ... }
  local cam = Workspace.CurrentCamera
  local tPos = target.Position
  local modified = false
  for i = 1, #args do
   local v = args[i]
   local tv = typeof(v)
   if tv == "CFrame" then
    args[i] = CFrame.new(v.Position, tPos)
    modified = true
   elseif tv == "Vector3" then
    local mag = v.Magnitude
    if mag > 0.5 and mag < 1.5 then
     if cam then
      args[i] = (tPos - cam.CFrame.Position).Unit
      modified = true
     end
    elseif mag > 5 then
     args[i] = tPos
     modified = true
    end
   end
  end

  if modified then
   return oldNamecall(self, table.unpack(args))
  end
  return oldNamecall(self, ...)
 end)
end

-- 6) فاست أتاك (فواكه منفصلة تمامًا عن الأسلحة)

local FRUIT_NAMES = {
 rocket=1,spin=1,chop=1,spring=1,bomb=1,smoke=1,spike=1,flame=1,falcon=1,ice=1,sand=1,dark=1,
 diamond=1,light=1,rubber=1,barrier=1,ghost=1,magma=1,quake=1,buddha=1,love=1,spider=1,sound=1,
 phoenix=1,portal=1,rumble=1,pain=1,blizzard=1,gravity=1,mammoth=1,trex=1,dough=1,shadow=1,
 venom=1,control=1,gas=1,spirit=1,leopard=1,kitsune=1,yeti=1,dragon=1
}

local function isFruitTool(tool)
 if not tool or not tool:IsA("Tool") then return false end
 if tool:GetAttribute("FruitName") ~= nil or tool:GetAttribute("IsFruit") == true then return true end
 local n = string.lower(tool.Name or "")
 if string.find(n, "fruit", 1, true) then return true end
 local clean = n:gsub("[%s%-_]", "")
 return FRUIT_NAMES[clean] ~= nil
end

local function isGunTool(tool)
 if not tool or not tool:IsA("Tool") then return false end
 if isFruitTool(tool) then return false end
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

local function fireGunRemotes(tool, targetPos)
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
 if not tool or isFruitTool(tool) then return end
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

 if isGunTool(tool) then
  local targetPos = (focus and focus.part and focus.part.Position)
   or (Camera and (Camera.CFrame.Position + Camera.CFrame.LookVector * 80))
   or (root.Position + root.CFrame.LookVector * 80)
  fireGunRemotes(tool, targetPos)
  pcall(function() tool:Activate() end)
 else
  if not UserInputService.TouchEnabled and type(mouse1click) == "function" then
   pcall(mouse1click)
  end
  pcall(function() tool:Activate() end)
 end
end

-- 7) سرعة السفينة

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
    if mainPart then
     mainPart.AssemblyLinearVelocity = mainPart.AssemblyLinearVelocity:Lerp(vel, 0.65)
    end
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

bind(RunService.Heartbeat, function()
 local char = LocalPlayer.Character
 local root = char and char:FindFirstChild("HumanoidRootPart")
 local hum = char and char:FindFirstChildOfClass("Humanoid")
 if not char or not root or not hum or hum.Health <= 0 then return end
 pcall(updateBoat, char)
 local tool = char:FindFirstChildOfClass("Tool")
 if not tool or isFruitTool(tool) then return end
 local targets = getTargets(root.Position)
 local shouldFire = (Settings.FastAttack or (Settings.AutoProximity and #targets > 0))
  and (isGunTool(tool) or #targets > 0)
 if shouldFire and (os.clock() - lastAtk >= Settings.AttackDelay) then
  lastAtk = os.clock()
  pcall(doAttack, targets, tool)
 end
end)

-- 8) AntiLag مع إمكانية الرجوع

local antiLagSaved = nil

local function applyAntiLag()
 if Settings.AntiLagUsed then return end
 Settings.AntiLagUsed = true
 antiLagSaved = { parts = {}, decals = {}, effects = {}, shadows = Lighting.GlobalShadows, fog = Lighting.FogEnd, count = 0 }
 Lighting.GlobalShadows, Lighting.FogEnd = false, 9e9
 for _, v in ipairs(Workspace:GetDescendants()) do
  if antiLagSaved.count >= 8000 then break end
  if v:IsA("BasePart") then
   table.insert(antiLagSaved.parts, { v, v.Material, v.Reflectance })
   v.Material, v.Reflectance = Enum.Material.SmoothPlastic, 0
   antiLagSaved.count = antiLagSaved.count + 1
  elseif v:IsA("Decal") or v:IsA("Texture") then
   table.insert(antiLagSaved.decals, { v, v.Transparency })
   v.Transparency = 1
   antiLagSaved.count = antiLagSaved.count + 1
  elseif v:IsA("ParticleEmitter") or v:IsA("Trail") then
   table.insert(antiLagSaved.effects, { v, v.Enabled })
   v.Enabled = false
   antiLagSaved.count = antiLagSaved.count + 1
  end
 end
end

local function undoAntiLag()
 if not Settings.AntiLagUsed then return end
 Settings.AntiLagUsed = false
 local d = antiLagSaved
 if not d then return end
 Lighting.GlobalShadows, Lighting.FogEnd = d.shadows, d.fog
 for _, t in ipairs(d.parts) do pcall(function() if t[1].Parent then t[1].Material, t[1].Reflectance = t[2], t[3] end end) end
 for _, t in ipairs(d.decals) do pcall(function() if t[1].Parent then t[1].Transparency = t[2] end end) end
 for _, t in ipairs(d.effects) do pcall(function() if t[1].Parent then t[1].Enabled = t[2] end end) end
 antiLagSaved = nil
end

-- 9) ESP

local fruitTags, fruitConns = {}, {}

local function clearFruitESP()
 for k, b in pairs(fruitTags) do
  if b and b.Parent then b:Destroy() end
  fruitTags[k] = nil
 end
end

local function setFruitESP(on)
 Settings.FruitESP = on
 for _, c in ipairs(fruitConns) do pcall(function() c:Disconnect() end) end
 table.clear(fruitConns)
 if not on then clearFruitESP(); return end

 local function tag(obj)
  if not (obj:IsA("Tool") or obj:IsA("Model")) then return end
  if obj:FindFirstAncestorOfClass("Backpack") then return end
  if obj.Parent and Players:GetPlayerFromCharacter(obj.Parent) then return end
  local n = tostring(obj:GetAttribute("FruitName") or obj.Name)
  if string.find(string.lower(n), "fruit", 1, true) or obj:GetAttribute("FruitName") then
   local anchor = obj:FindFirstChild("Handle") or obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart")
   if anchor and not fruitTags[obj] then
    local bg = Instance.new("BillboardGui")
    bg.Name = "HamoFruitESP"
    bg.Size = UDim2.new(0, 130, 0, 24)
    bg.StudsOffset = Vector3.new(0, 2, 0)
    bg.AlwaysOnTop = true
    bg.Adornee = anchor
    bg.Parent = obj
    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, 0, 1, 0)
    lbl.BackgroundTransparency = 1
    lbl.TextColor3 = Color3.fromRGB(0, 255, 136)
    lbl.Font = Enum.Font.Code
    lbl.TextSize = 13
    lbl.Text = ">> " .. n
    lbl.Parent = bg
    fruitTags[obj] = bg
   end
  end
 end

 for _, o in ipairs(Workspace:GetDescendants()) do tag(o) end
 local c = Workspace.DescendantAdded:Connect(function(o)
  task.defer(function() if Settings.FruitESP then tag(o) end end)
 end)
 table.insert(fruitConns, c)
 table.insert(Conns, c)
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
     old.Name = "HamoPlrESP"
     old.Size = UDim2.new(0, 160, 0, 26)
     old.StudsOffset = Vector3.new(0, 2.6, 0)
     old.AlwaysOnTop = true
     old.Parent = hrp
     local l = Instance.new("TextLabel")
     l.Name = "L"
     l.Size = UDim2.new(1, 0, 1, 0)
     l.BackgroundTransparency = 1
     l.Font = Enum.Font.Code
     l.TextSize = 12
     l.Parent = old
    end
    local d = myRoot and math.floor((myRoot.Position - hrp.Position).Magnitude) or 0
    old.L.TextColor3 = (plr.Team and string.find(string.lower(plr.Team.Name), "marine", 1, true)) and Color3.fromRGB(0, 225, 255) or Color3.fromRGB(255, 65, 95)
    old.L.Text = string.format("[%s | %dm]", plr.Name, d)
   elseif old then
    old:Destroy()
   end
  end
 end
end

task.spawn(function()
 while task.wait(1.5) do
  if Settings.PlayerESP then pcall(updatePlayerESP) end
 end
end)

-- 10) الواجهة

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
local bootFillCorner = Instance.new("UICorner")
bootFillCorner.CornerRadius = UDim.new(0, 3)
bootFillCorner.Parent = BootFill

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

local ToggleBtn = Instance.new("ImageButton")
ToggleBtn.Size = UDim2.new(0, 72, 0, 72)
ToggleBtn.Position = UDim2.new(0, 12, 0.35, 0)
ToggleBtn.BackgroundColor3 = PAL.Bg
ToggleBtn.Image = ICON_ASSET_ID
ToggleBtn.ScaleType = Enum.ScaleType.Crop
ToggleBtn.Active, ToggleBtn.Draggable, ToggleBtn.Visible = true, true, false
ToggleBtn.Parent = ScreenGui
stroke(ToggleBtn, PAL.Green, 1.6, 8)

local ToggleTag = Instance.new("TextLabel")
ToggleTag.Size = UDim2.new(1, -4, 0, 24)
ToggleTag.Position = UDim2.new(0, 2, 1, -26)
ToggleTag.BackgroundColor3 = PAL.Bg
ToggleTag.BackgroundTransparency = 0.15
ToggleTag.Text = "حمو👻"
ToggleTag.TextColor3 = PAL.Green
ToggleTag.Font = Enum.Font.GothamBold
ToggleTag.TextScaled = true
ToggleTag.Parent = ToggleBtn
local toggleConstraint = Instance.new("UITextSizeConstraint")
toggleConstraint.MaxTextSize = 18
toggleConstraint.MinTextSize = 11
toggleConstraint.Parent = ToggleTag
local toggleTagCorner = Instance.new("UICorner")
toggleTagCorner.CornerRadius = UDim.new(0, 5)
toggleTagCorner.Parent = ToggleTag

local Main = Instance.new("Frame")
Main.Size = UDim2.new(0, 310, 0, 340)
Main.Position = UDim2.new(0.5, -155, 0.5, -170)
Main.BackgroundColor3 = PAL.Bg
Main.ClipsDescendants = true
Main.Visible = false
Main.Active = true
Main.Draggable = true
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

local function makeTab(x, w)
 local b = Instance.new("TextButton")
 b.Size = UDim2.new(w, -3, 1, 0)
 b.Position = UDim2.new(x, 1.5, 0, 0)
 b.Font = Enum.Font.GothamBold
 b.TextSize = 11
 b.Parent = TabBar
 local s = stroke(b, PAL.Dim, 1, 4)
 return b, s
end

local tMain, sMain = makeTab(0, 0.34)
local tAtk, sAtk = makeTab(0.34, 0.33)
local tSea, sSea = makeTab(0.67, 0.33)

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
QuickAim.Size = UDim2.new(0, 84, 0, 44)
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
 local on = Settings.AimbotEnabled
 QuickAim.Visible = on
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

-- PVP
addRow(pMain, "Speed", function() return Settings.SpeedEnabled end, function(v)
 Settings.SpeedEnabled = v
 if v then
  snapshotHum(getHum(LocalPlayer.Character))
 else
  restoreSpeed(getHum(LocalPlayer.Character))
 end
end, SPEED_PRESETS, function(val)
 Settings.SpeedEnabled, Settings.SpeedValue = true, val
 snapshotHum(getHum(LocalPlayer.Character))
end)

addRow(pMain, "Jump", function() return Settings.JumpEnabled end, function(v)
 Settings.JumpEnabled = v
 if v then
  snapshotHum(getHum(LocalPlayer.Character))
 else
  restoreJump(getHum(LocalPlayer.Character))
 end
end, JUMP_PRESETS, function(val)
 Settings.JumpEnabled, Settings.JumpValue = true, val
 snapshotHum(getHum(LocalPlayer.Character))
end)

addRow(pMain, "Aimbot", function() return Settings.AimbotEnabled end, function(v)
 Settings.AimbotEnabled = v
 if not v then currentTargetPart = nil end
 refreshQuick()
end)
addRow(pMain, "PlayerESP", function() return Settings.PlayerESP end, function(v)
 Settings.PlayerESP = v
 updatePlayerESP()
end)
addRow(pMain, "FruitESP", function() return Settings.FruitESP end, setFruitESP)
addRow(pMain, "WaterWalk", function() return Settings.WaterWalk end, function(v)
 Settings.WaterWalk = v
end)
addRow(pMain, "AntiLag", function() return Settings.AntiLagUsed end, function(v)
 if v then applyAntiLag() else undoAntiLag() end
end)

-- ATK
addRow(pAtk, "FastAttack", function() return Settings.FastAttack end, function(v) Settings.FastAttack = v end)
addRow(pAtk, "MultiTarget", function() return Settings.MultiTarget end, function(v) Settings.MultiTarget = v end)
addRow(pAtk, "AutoProximity", function() return Settings.AutoProximity end, function(v) Settings.AutoProximity = v end)
addRow(pAtk, "AutoFace", function() return Settings.AutoFace end, function(v) Settings.AutoFace = v end)

-- SEA
addRow(pSea, "BoatSpeed", function() return Settings.BoatSpeedEnabled end, function(v)
 Settings.BoatSpeedEnabled = v
end, { 120, 250, 450 }, function(val)
 Settings.BoatSpeedEnabled, Settings.BoatSpeed = true, val
end)

local function paintTabs()
 pMain.Visible = Settings.ActiveTab == "PVP"
 pAtk.Visible = Settings.ActiveTab == "ATK"
 pSea.Visible = Settings.ActiveTab == "SEA"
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
  Main.Visible = true
  scale.Scale = 0.85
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
