-- Hamo Hub - Editable Speed & Jump + ESP + Silent Aim

local CoreGui = game:GetService("CoreGui")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local LocalPlayer = Players.LocalPlayer

-- إنشاء الشاشة
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "HamoHub"
ScreenGui.ResetOnSpawn = false

local Frame = Instance.new("Frame")
Frame.Parent = ScreenGui
Frame.BackgroundColor3 = Color3.fromRGB(24, 24, 28)
Frame.BorderSizePixel = 0
Frame.Size = UDim2.new(0, 250, 0, 395)
Frame.Position = UDim2.new(0.1, 0, 0.25, 0)
Frame.Active = true
Frame.Draggable = true

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 10)
corner.Parent = Frame

local Title = Instance.new("TextLabel")
Title.Parent = Frame
Title.Size = UDim2.new(1, 0, 0, 44)
Title.BackgroundColor3 = Color3.fromRGB(16, 16, 20)
Title.BorderSizePixel = 0
Title.Text = "حمو | HAMO"
Title.TextColor3 = Color3.fromRGB(255, 255, 255)
Title.Font = Enum.Font.GothamBold
Title.TextSize = 17

local titleCorner = Instance.new("UICorner")
titleCorner.CornerRadius = UDim.new(0, 10)
titleCorner.Parent = Title

local list = Instance.new("UIListLayout")
list.Parent = Frame
list.Padding = UDim.new(0, 8)
list.HorizontalAlignment = Enum.HorizontalAlignment.Center
list.SortOrder = Enum.SortOrder.LayoutOrder

local pad = Instance.new("UIPadding")
pad.Parent = Frame
pad.PaddingTop = UDim.new(0, 54)

local function makeInput(placeholder, defaultText, order)
    local box = Instance.new("TextBox")
    box.Parent = Frame
    box.LayoutOrder = order
    box.Size = UDim2.new(0.88, 0, 0, 34)
    box.BackgroundColor3 = Color3.fromRGB(32, 32, 38)
    box.BorderSizePixel = 0
    box.PlaceholderText = placeholder
    box.Text = tostring(defaultText)
    box.ClearTextOnFocus = false
    box.TextColor3 = Color3.fromRGB(255, 255, 255)
    box.PlaceholderColor3 = Color3.fromRGB(150, 150, 160)
    box.Font = Enum.Font.Gotham
    box.TextSize = 13

    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, 8)
    c.Parent = box
    return box
end

local function makeButton(text, order, onClick)
    local btn = Instance.new("TextButton")
    btn.Parent = Frame
    btn.LayoutOrder = order
    btn.Size = UDim2.new(0.88, 0, 0, 38)
    btn.BackgroundColor3 = Color3.fromRGB(44, 44, 54)
    btn.BorderSizePixel = 0
    btn.Text = text
    btn.TextColor3 = Color3.fromRGB(240, 240, 245)
    btn.Font = Enum.Font.GothamMedium
    btn.TextSize = 14

    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, 8)
    c.Parent = btn

    btn.MouseButton1Click:Connect(function()
        onClick(btn)
    end)
    return btn
end

-- الحالات
local speedOn = false
local jumpOn = false
local espOn = false
local aimOn = false

-- خانات الإدخال للمستخدم
local speedBox = makeInput("اكتب السرعة هنا (مثال: 100)", "100", 1)
local jumpBox = makeInput("اكتب قوة القفز هنا (مثال: 120)", "120", 3)

local function getNumber(box, fallback)
    local val = tonumber(box.Text)
    if val and val > 0 then
        return val
    end
    return fallback
end

-- أزرار التفعيل
makeButton("تفعيل السرعة: إيقاف", 2, function(btn)
    speedOn = not speedOn
    btn.Text = speedOn and ("تفعيل السرعة: تشغيل (" .. getNumber(speedBox, 100) .. ")") or "تفعيل السرعة: إيقاف"
end)

makeButton("تفعيل القفز: إيقاف", 4, function(btn)
    jumpOn = not jumpOn
    btn.Text = jumpOn and ("تفعيل القفز: تشغيل (" .. getNumber(jumpBox, 120) .. ")") or "تفعيل القفز: إيقاف"
end)

RunService.RenderStepped:Connect(function()
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if hum then
        if speedOn then
            hum.WalkSpeed = getNumber(speedBox, 100)
        end
        if jumpOn then
            hum.UseJumpPower = true
            hum.JumpPower = getNumber(jumpBox, 120)
        end
    end
end)

-- كشف الفواكه واللاعبين (ESP)
local highlights = {}
local function clearESP()
    for _, h in ipairs(highlights) do
        if h and h.Parent then
            h:Destroy()
        end
    end
    table.clear(highlights)
end

makeButton("كشف الأماكن: إيقاف", 5, function(btn)
    espOn = not espOn
    btn.Text = espOn and "كشف الأماكن: تشغيل" or "كشف الأماكن: إيقاف"
    if not espOn then
        clearESP()
    end
end)

RunService.Heartbeat:Connect(function()
    if not espOn then return end
    clearESP()

    for _, obj in ipairs(Workspace:GetDescendants()) do
        if (obj:IsA("Model") or obj:IsA("Tool")) and obj.Name:lower():find("fruit") then
            local h = Instance.new("Highlight")
            h.FillColor = Color3.fromRGB(255, 140, 0)
            h.OutlineColor = Color3.fromRGB(255, 255, 255)
            h.Adornee = obj
            h.Parent = CoreGui
            table.insert(highlights, h)
        end
    end

    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and plr.Character then
            local h = Instance.new("Highlight")
            h.FillColor = Color3.fromRGB(220, 50, 70)
            h.OutlineColor = Color3.fromRGB(255, 255, 255)
            h.Adornee = plr.Character
            h.Parent = CoreGui
            table.insert(highlights, h)
        end
    end
end)

-- توجيه الضربات (Silent Aim)
makeButton("توجيه الضربات: إيقاف", 6, function(btn)
    aimOn = not aimOn
    btn.Text = aimOn and "توجيه الضربات: تشغيل" or "توجيه الضربات: إيقاف"
end)

if hookmetamethod and getnamecallmethod and checkcaller then
    local oldNamecall
    oldNamecall = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
        local method = getnamecallmethod()
        if aimOn and not checkcaller() and (method == "Raycast" or method == "FindPartOnRayWithIgnoreList") then
            local args = { ... }
            local closestRoot
            local bestDist = math.huge
            local myRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")

            if myRoot then
                for _, plr in ipairs(Players:GetPlayers()) do
                    local root = plr ~= LocalPlayer and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
                    if root then
                        local d = (root.Position - myRoot.Position).Magnitude
                        if d < bestDist then
                            bestDist = d
                            closestRoot = root
                        end
                    end
                end
            end

            if closestRoot then
                if method == "Raycast" and typeof(args[1]) == "Vector3" then
                    args[2] = (closestRoot.Position - args[1]).Unit * 1000
                    return oldNamecall(self, unpack(args))
                elseif method == "FindPartOnRayWithIgnoreList" and typeof(args[1]) == "Ray" then
                    local origin = args[1].Origin
                    args[1] = Ray.new(origin, (closestRoot.Position - origin).Unit * 1000)
                    return oldNamecall(self, unpack(args))
                end
            end
        end
        return oldNamecall(self, ...)
    end))
end

-- إظهار الواجهة
local parentTarget = (gethui and gethui()) or CoreGui
ScreenGui.Parent = parentTarget
