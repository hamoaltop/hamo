local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")

local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

local Settings = {
	Lang = "EN",
	SpeedEnabled = false,
	SpeedValue = 28,
	JumpEnabled = false,
	JumpValue = 65,
	WaterWalk = true,
	PlayerESP = false,
	FruitESP = false,
	CameraAimbot = false,
	SkillAimbot = false,
	AimSmoothness = 0.55,
	MaxAimDist = 250,
	AntiLagUsed = false,
	FastAttack = false,
	FastAttackDelay = 0.08,
	LongRange = false,
	LongRangeDist = 18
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
		CamAim = "AIM_CAM",
		SkillAim = "AIM_SKILL",
		FastAttack = "FAST_ATTACK",
		LongRange = "LONG_RANGE_M1"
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
		CamAim = "تصويب الكاميرا",
		SkillAim = "تصويب المهارات",
		FastAttack = "ضرب سريع",
		LongRange = "ضرب من بعيد"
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

-- تتبع الإدخال
local isAimingInput = false

UserInputService.InputBegan:Connect(function(input, gp)
	if gp then return end
	if input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch then
		isAimingInput = true
	end
end)

UserInputService.InputEnded:Connect(function(input, gp)
	if gp then return end
	if input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch then
		isAimingInput = false
	end
end)

-- نقطة الجسم
local function getBodyAimPart(character)
	if not character then return nil end
	return character:FindFirstChild("UpperTorso")
		or character:FindFirstChild("Torso")
		or character:FindFirstChild("HumanoidRootPart")
		or character:FindFirstChild("Head")
end

-- أقرب لاعب
local function getClosestPlayerTarget()
	local char = LocalPlayer.Character
	local myRoot = char and char:FindFirstChild("HumanoidRootPart")
	if not myRoot then return nil end

	local closestAimPart = nil
	local shortestDist = math.huge

	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer and plr.Character then
			local tHum = plr.Character:FindFirstChildOfClass("Humanoid")
			local tRoot = plr.Character:FindFirstChild("HumanoidRootPart")
			if tHum and tHum.Health > 0 and tRoot then
				local aimPart = getBodyAimPart(plr.Character)
				if aimPart then
					local dist = (myRoot.Position - aimPart.Position).Magnitude
					if dist < shortestDist then
						shortestDist = dist
						closestAimPart = aimPart
					end
				end
			end
		end
	end
	return closestAimPart
end

-- مؤشر القفل
local lockGui = nil
local currentAimTarget = nil

local function setLockIndicator(targetPart)
	if not targetPart or not targetPart.Parent then
		if lockGui then
			lockGui:Destroy()
			lockGui = nil
		end
		return
	end

	if not lockGui then
		lockGui = Instance.new("BillboardGui")
		lockGui.Name = "HamoSkillLockRing"
		lockGui.Size = UDim2.fromOffset(38, 38)
		lockGui.AlwaysOnTop = true
		lockGui.Parent = parentGui

		local ring = Instance.new("Frame")
		ring.Size = UDim2.fromScale(1, 1)
		ring.BackgroundTransparency = 1
		ring.Parent = lockGui

		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(1, 0)
		corner.Parent = ring

		local stroke = Instance.new("UIStroke")
		stroke.Color = Color3.fromRGB(255, 255, 255)
		stroke.Thickness = 2
		stroke.Parent = ring
	end

	lockGui.Adornee = targetPart
end

-- ===== السرعة + القفز + الإيم =====
local lastTargetScan = 0
local cachedAimPart = nil
local aimLocked = false

RunService.RenderStepped:Connect(function(dt)
	local char = LocalPlayer.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	Camera = Workspace.CurrentCamera

	if hum then
		if Settings.SpeedEnabled then
			hum.WalkSpeed = tonumber(Settings.SpeedValue) or 28
		end
		if Settings.JumpEnabled then
			hum.UseJumpPower = true
			hum.JumpPower = tonumber(Settings.JumpValue) or 65
		end
	end

	if os.clock() - lastTargetScan > 0.1 then
		lastTargetScan = os.clock()
		cachedAimPart = getClosestPlayerTarget()
	end

	local aimPart = cachedAimPart
	if aimPart and not aimPart.Parent then
		cachedAimPart = nil
		aimPart = nil
	end

	if Settings.CameraAimbot and Camera and aimPart then
		local alpha = 1 - math.exp(-0.35 * 8 * dt)
		Camera.CFrame = Camera.CFrame:Lerp(CFrame.new(Camera.CFrame.Position, aimPart.Position), alpha)
	end

	local aiming = false
	if Settings.SkillAimbot and aimPart and aimPart.Parent and hum and Camera then
		local dist = (aimPart.Position - Camera.CFrame.Position).Magnitude
		if dist <= Settings.MaxAimDist then
			currentAimTarget = aimPart
			aiming = true
			setLockIndicator(aimPart)

			local root = char and char:FindFirstChild("HumanoidRootPart")
			if root and not Settings.LongRange then
				hum.AutoRotate = false
				local look = Vector3.new(aimPart.Position.X, root.Position.Y, aimPart.Position.Z)
				if (look - root.Position).Magnitude > 0.05 then
					local targetCF = CFrame.lookAt(root.Position, look)
					local alpha = 1 - math.exp(-18 * dt)
					root.CFrame = root.CFrame:Lerp(targetCF, alpha)
				end
				aimLocked = true
			end
		else
			currentAimTarget = nil
			setLockIndicator(nil)
		end
	else
		setLockIndicator(nil)
		currentAimTarget = nil
	end

	if not aiming and not Settings.LongRange then
		if aimLocked and hum and not hum.AutoRotate then
			hum.AutoRotate = true
		end
		aimLocked = false
	end
end)

-- ===== FAST ATTACK + LONG RANGE M1 =====
local fastAttackRunning = false
local lastFastAttack = 0
local modifiedHandles = {}

local function getEquippedTool()
	local char = LocalPlayer.Character
	return char and char:FindFirstChildOfClass("Tool")
end

local function isMeleeTool(tool)
	if not tool or not tool.Parent then return false end
	local handle = tool:FindFirstChild("Handle")
	if not handle or not handle:IsA("BasePart") then return false end
	local name = string.lower(tool.Name)
	if string.find(name, "fruit", 1, true) then return false end
	return true
end

local function fastAttackLoop()
	if fastAttackRunning then return end
	fastAttackRunning = true
	task.spawn(function()
		while Settings.FastAttack do
			local tool = getEquippedTool()
			if tool and isMeleeTool(tool) then
				local now = os.clock()
				local delaySec = tonumber(Settings.FastAttackDelay) or 0.08
				if now - lastFastAttack >= delaySec then
					lastFastAttack = now
					pcall(function()
						if tool.Parent == LocalPlayer.Character and tool.Activate then
							tool:Activate()
						end
					end)
				end
			end
			task.wait(0.01)
		end
		fastAttackRunning = false
	end)
end

local function startFastAttack()
	if Settings.FastAttack then
		fastAttackLoop()
	end
end

local function restoreAllToolHitboxes()
	for handle, origSize in pairs(modifiedHandles) do
		if handle and handle.Parent then
			pcall(function()
				handle.Size = origSize
			end)
		end
		modifiedHandles[handle] = nil
	end
end

local function applyLongRangeM1(dt)
	if not Settings.LongRange then return end
	local char = LocalPlayer.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not root or not hum then return end

	local target = currentAimTarget
	if not target or not target.Parent then
		if not hum.AutoRotate then
			hum.AutoRotate = true
		end
		return
	end

	local targetPos = target.Position
	local myPos = root.Position
	local flatTarget = Vector3.new(targetPos.X, myPos.Y, targetPos.Z)
	local delta = flatTarget - myPos
	local dist = delta.Magnitude
	local desired = tonumber(Settings.LongRangeDist) or 18
	local newPos = myPos

	if dist > desired + 1 then
		local dir = delta.Unit
		local step = math.min(dist - desired, 20 * dt)
		newPos = myPos + dir * step
	elseif dist < desired - 3 and dist > 0.05 then
		local dir = (-delta).Unit
		local step = math.min(desired - dist, 10 * dt)
		newPos = myPos + dir * step
	end

	hum.AutoRotate = false
	if (flatTarget - newPos).Magnitude > 0.05 then
		root.CFrame = CFrame.lookAt(newPos, flatTarget)
	else
		root.CFrame = CFrame.new(newPos) * root.CFrame.Rotation
	end

	local tool = getEquippedTool()
	if tool and isMeleeTool(tool) then
		local handle = tool:FindFirstChild("Handle")
		if handle and handle:IsA("BasePart") then
			if not modifiedHandles[handle] then
				modifiedHandles[handle] = handle.Size
			end
			handle.Size = Vector3.new(8, 8, 8)
		end
	end
end

RunService.Heartbeat:Connect(function(dt)
	if Settings.LongRange then
		applyLongRangeM1(dt)
	else
		restoreAllToolHitboxes()
	end
end)

LocalPlayer.CharacterAdded:Connect(function()
	table.clear(modifiedHandles)
	cachedAimPart = nil
	currentAimTarget = nil
	aimLocked = false
end)

-- ===== SILENT AIM (احتياطي آمن) =====
do
	local function isNoise(inst)
		local n = inst.Name
		return string.find(n, "Analytics", 1, true)
			or string.find(n, "HumanoidActivity", 1, true)
			or string.find(n, "Ping", 1, true)
			or string.find(n, "Telemetry", 1, true)
			or n == "Location"
	end

	local function isSkillRemote(inst)
		if not inst or not inst:IsA("RemoteEvent") then return false end
		local n = inst.Name
		return string.find(n, "Comm", 1, true)
			or string.find(n, "Skill", 1, true)
			or string.find(n, "Cast", 1, true)
			or string.find(n, "Attack", 1, true)
	end

	if hookmetamethod and getnamecallmethod then
		local okHook, oldNamecall = pcall(function()
			return hookmetamethod(game, "__namecall", function(self, ...)
				local method = getnamecallmethod()

				if method ~= "FireServer" or isNoise(self) or not isSkillRemote(self) then
					return oldNamecall(self, ...)
				end

				if Settings.SkillAimbot and isAimingInput and currentAimTarget and currentAimTarget.Parent then
					local targetPos = currentAimTarget.Position
					local cam = Workspace.CurrentCamera
					if cam then
						local delta = targetPos - cam.CFrame.Position
						if delta.Magnitude > 0.01 then
							local args = { ... }
							local dir = delta.Unit
							local dirFixed = false

							for i = 1, #args do
								local v = args[i]
								local t = typeof(v)
								if t == "CFrame" then
									args[i] = CFrame.new(v.Position, targetPos)
									dirFixed = true
								elseif t == "Vector3" then
									local m = v.Magnitude
									if m > 0.85 and m < 1.15 then
										args[i] = dir
										dirFixed = true
									end
								end
							end

							if dirFixed then
								return oldNamecall(self, table.unpack(args))
							end
						end
					end
				end

				return oldNamecall(self, ...)
			end)
		end)

		if not okHook then
			warn("[HamoHub] تعذر تفعيل hookmetamethod في هذا المنفذ.")
		end
	end
end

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

-- ===== الواجهة =====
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
MainFrame.Size = UDim2.new(0, 344, 0, 430)
MainFrame.Position = UDim2.new(0, 78, 0.20, 0)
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

local ScrollList = Instance.new("ScrollingFrame")
ScrollList.Size = UDim2.new(1, -16, 1, -60)
ScrollList.Position = UDim2.new(0, 8, 0, 54)
ScrollList.BackgroundTransparency = 1
ScrollList.ScrollBarThickness = 4
ScrollList.ScrollBarImageColor3 = Color3.fromRGB(0, 255, 102)
ScrollList.CanvasSize = UDim2.new(0, 0, 0, 520)
ScrollList.Parent = MainFrame

local Layout = Instance.new("UIListLayout")
Layout.Padding = UDim.new(0, 8)
Layout.Parent = ScrollList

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

local refreshUIList = {}

local function createToggleRow(key, defaultVal, initialState, hasInput, onToggle, onInput)
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, -4, 0, 38)
	row.BackgroundTransparency = 1
	row.Parent = ScrollList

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
		local label = getText(key)
		btn.Font = getFont()
		if Settings.Lang == "AR" then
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
		paint()
		onToggle(state)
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
end

local antiLagBtn = Instance.new("TextButton")
antiLagBtn.Size = UDim2.new(1, -4, 0, 38)
antiLagBtn.BackgroundColor3 = Color3.fromRGB(13, 17, 14)
antiLagBtn.TextColor3 = Color3.fromRGB(0, 255, 102)
antiLagBtn.TextSize = 13
antiLagBtn.Parent = ScrollList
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

createToggleRow("Speed", Settings.SpeedValue, Settings.SpeedEnabled, true,
	function(v)
		Settings.SpeedEnabled = v
		if not v then restoreSpeed() end
	end,
	function(n) Settings.SpeedValue = n end)

createToggleRow("Jump", Settings.JumpValue, Settings.JumpEnabled, true,
	function(v)
		Settings.JumpEnabled = v
		if not v then restoreJump() end
	end,
	function(n) Settings.JumpValue = n end)

createToggleRow("PlayerESP", nil, Settings.PlayerESP, false, function(v) Settings.PlayerESP = v; updatePlayerESP() end)
createToggleRow("FruitESP", nil, Settings.FruitESP, false, function(v) setFruitESP(v) end)
createToggleRow("CamAim", nil, Settings.CameraAimbot, false, function(v) Settings.CameraAimbot = v end)
createToggleRow("SkillAim", nil, Settings.SkillAimbot, false, function(v) Settings.SkillAimbot = v end)

createToggleRow("FastAttack", nil, Settings.FastAttack, false,
	function(v)
		Settings.FastAttack = v
		if v then startFastAttack() end
	end)

createToggleRow("LongRange", Settings.LongRangeDist, Settings.LongRange, true,
	function(v)
		Settings.LongRange = v
		if not v then restoreAllToolHitboxes() end
	end,
	function(n) Settings.LongRangeDist = n end)

createToggleRow("WaterWalk", nil, Settings.WaterWalk, false, function(v) Settings.WaterWalk = v end)

local function applyLanguage()
	Title.Font = getFont()
	Title.TextXAlignment = (Settings.Lang == "AR") and Enum.TextXAlignment.Right or Enum.TextXAlignment.Left
	LangBtn.Text = getText("LangBtn")
	paintAntiLag()
	for _, fn in ipairs(refreshUIList) do fn() end
	if Settings.PlayerESP then updatePlayerESP() end
	if Settings.FruitESP then setFruitESP(true) end
end

LangBtn.MouseButton1Click:Connect(function()
	Settings.Lang = (Settings.Lang == "EN") and "AR" or "EN"
	applyLanguage()
end)

applyLanguage()
setMenuVisible(true)
