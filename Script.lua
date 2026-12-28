-- HAMO Hub | Stable Version
repeat task.wait() until game:IsLoaded()

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

-- حماية من التكرار
local parentGui = LocalPlayer:WaitForChild("PlayerGui")
if parentGui:FindFirstChild("HamoHubGui") then
	parentGui.HamoHubGui:Destroy()
end

local Settings = {
	SpeedEnabled = false,
	SpeedValue = 100,
	JumpEnabled = false,
	JumpValue = 100,
	WaterWalk = true,
	PlayerESP = false,
	AimbotEnabled = false,
	FastAttack = false,
	AutoProximity = true,
	BoatSpeedEnabled = false,
	BoatSpeed = 120,
	ActiveTab = "PVP"
}

-- ===== Water Walk =====
local waterPart = Instance.new("Part")
waterPart.Name = "HamoWater"
waterPart.Anchored = true
waterPart.CanCollide = false
waterPart.Transparency = 1
waterPart.Size = Vector3.new(60, 12, 60)
waterPart.Position = Vector3.new(0, -500, 0)
waterPart.Parent = Workspace

RunService.Heartbeat:Connect(function()
	if not Settings.WaterWalk then
		waterPart.CanCollide = false
		return
	end
	local root = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
	if root and root.Position.Y > -1.3 then
		waterPart.CanCollide = true
		waterPart.Position = Vector3.new(root.Position.X, -7.8, root.Position.Z)
	else
		waterPart.CanCollide = false
	end
end)

-- ===== Speed & Jump =====
RunService.RenderStepped:Connect(function()
	local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
	if not hum then return end

	if Settings.SpeedEnabled then
		hum.WalkSpeed = Settings.SpeedValue
	end
	if Settings.JumpEnabled then
		hum.UseJumpPower = true
		hum.JumpPower = Settings.JumpValue
	end
end)

-- ===== Fast Attack (بسيط) =====
local lastAttack = 0
RunService.Heartbeat:Connect(function()
	if not (Settings.FastAttack or Settings.AutoProximity) then return end

	local char = LocalPlayer.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local tool = char and char:FindFirstChildOfClass("Tool")
	if not root or not tool then return end

	local enemies = Workspace:FindFirstChild("Enemies")
	if not enemies then return end

	local now = os.clock()
	if now - lastAttack < 0.06 then return end

	for _, mob in ipairs(enemies:GetChildren()) do
		local hum = mob:FindFirstChildOfClass("Humanoid")
		local hrp = mob:FindFirstChild("HumanoidRootPart")
		if hum and hrp and hum.Health > 0 then
			if (hrp.Position - root.Position).Magnitude <= 75 then
				lastAttack = now
				pcall(function()
					tool:Activate()
					local net = ReplicatedStorage:FindFirstChild("Modules")
					net = net and net:FindFirstChild("Net")
					if net then
						local regAtk = net:FindFirstChild("RE/RegisterAttack")
						local regHit = net:FindFirstChild("RE/RegisterHit")
						if regAtk then regAtk:FireServer(0) end
						if regHit then regHit:FireServer(hrp, {{mob, hrp}}) end
					end
				end)
				break
			end
		end
	end
end)

-- ===== UI =====
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "HamoHubGui"
ScreenGui.ResetOnSpawn = false
ScreenGui.Parent = parentGui

-- أيقونة
local Toggle = Instance.new("TextButton")
Toggle.Size = UDim2.new(0, 60, 0, 60)
Toggle.Position = UDim2.new(0, 15, 0.35, 0)
Toggle.BackgroundColor3 = Color3.fromRGB(15, 20, 28)
Toggle.Text = "hamo👻"
Toggle.TextColor3 = Color3.fromRGB(238, 204, 132)
Toggle.Font = Enum.Font.GothamBold
Toggle.TextSize = 13
Toggle.Parent = ScreenGui
Instance.new("UICorner", Toggle).CornerRadius = UDim.new(0, 10)

local stroke = Instance.new("UIStroke", Toggle)
stroke.Color = Color3.fromRGB(198, 156, 86)
stroke.Thickness = 2

-- القائمة الرئيسية
local Main = Instance.new("Frame")
Main.Size = UDim2.new(0, 340, 0, 420)
Main.Position = UDim2.new(0, 90, 0.15, 0)
Main.BackgroundColor3 = Color3.fromRGB(12, 16, 22)
Main.BorderSizePixel = 0
Main.Active = true
Main.Draggable = true
Main.Parent = ScreenGui
Instance.new("UICorner", Main).CornerRadius = UDim.new(0, 12)

local mainStroke = Instance.new("UIStroke", Main)
mainStroke.Color = Color3.fromRGB(198, 156, 86)
mainStroke.Thickness = 2

-- عنوان
local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -20, 0, 45)
Title.Position = UDim2.new(0, 10, 0, 8)
Title.BackgroundColor3 = Color3.fromRGB(18, 24, 32)
Title.Text = "HAMO"
Title.TextColor3 = Color3.fromRGB(238, 204, 132)
Title.Font = Enum.Font.GothamBlack
Title.TextSize = 18
Title.Parent = Main
Instance.new("UICorner", Title).CornerRadius = UDim.new(0, 8)

-- دالة صنع زر
local function makeToggle(parent, text, yPos, callback)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(1, -20, 0, 38)
	btn.Position = UDim2.new(0, 10, 0, yPos)
	btn.BackgroundColor3 = Color3.fromRGB(20, 28, 38)
	btn.Text = text .. "  [OFF]"
	btn.TextColor3 = Color3.fromRGB(200, 210, 220)
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 14
	btn.TextXAlignment = Enum.TextXAlignment.Left
	btn.Parent = parent
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)

	local state = false
	btn.MouseButton1Click:Connect(function()
		state = not state
		btn.Text = text .. (state and "  [ON]" or "  [OFF]")
		btn.TextColor3 = state and Color3.fromRGB(56, 218, 255) or Color3.fromRGB(200, 210, 220)
		btn.BackgroundColor3 = state and Color3.fromRGB(25, 40, 55) or Color3.fromRGB(20, 28, 38)
		if callback then callback(state) end
	end)
	return btn
end

-- الأزرار
makeToggle(Main, "السرعة (Speed)", 60, function(v)
	Settings.SpeedEnabled = v
	if not v then
		local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
		if hum then hum.WalkSpeed = 16 end
	end
end)

makeToggle(Main, "القفز (Jump)", 105, function(v)
	Settings.JumpEnabled = v
end)

makeToggle(Main, "الوقوف على الماء", 150, function(v)
	Settings.WaterWalk = v
end)

makeToggle(Main, "فاست أتاك", 195, function(v)
	Settings.FastAttack = v
end)

makeToggle(Main, "ايم بوت (Aimbot)", 240, function(v)
	Settings.AimbotEnabled = v
end)

makeToggle(Main, "سرعة القارب", 285, function(v)
	Settings.BoatSpeedEnabled = v
end)

makeToggle(Main, "تقليل اللاج", 330, function(v)
	if v then
		pcall(function()
			Lighting.GlobalShadows = false
			Lighting.FogEnd = 9e9
		end)
	end
end)

-- إظهار/إخفاء القائمة
local open = true
Toggle.MouseButton1Click:Connect(function()
	open = not open
	Main.Visible = open
end)

print("HAMO Hub loaded successfully")
