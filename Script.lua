local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")

local LocalPlayer = Players.LocalPlayer

-- إعدادات الحالة
local Settings = {
    SpeedEnabled = false,
    SpeedValue = 28,
    JumpEnabled = false,
    JumpValue = 65,
    PlayerESP = false,
    FruitESP = false,
    AntiLagUsed = false
}

-- 1) الوقوف على الماية إجبارياً (دائم ولا يتوقف)
local waterPart = Instance.new("Part")
waterPart.Name = "HamoWaterPlatform"
waterPart.Anchored = true
waterPart.CanCollide = true
waterPart.Transparency = 1
waterPart.Size = Vector3.new(45, 1, 45)
waterPart.Parent = Workspace

RunService.Heartbeat:Connect(function()
    local char = LocalPlayer.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if root then
        local waterY = -1.8
        if root.Position.Y < 8 and root.Position.Y > -20 then
            waterPart.Position = Vector3.new(root.Position.X, waterY, root.Position.Z)
        else
            waterPart.Position = Vector3.new(0, -500, 0)
        end
    end
end)

-- تطبيق السرعة والقفز باستمرار عند التفعيل
RunService.RenderStepped:Connect(function()
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if hum then
        if Settings.SpeedEnabled then
            hum.WalkSpeed = tonumber(Settings.SpeedValue) or 28
        end
        if Settings.JumpEnabled then
            hum.UseJumpPower = true
            hum.JumpPower = tonumber(Settings.JumpValue) or 65
        end
    end
end)

-- 2) دالة تقليل اللاج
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

-- دوال مساعدة لجلب المسافة والاسم الحقيقي للفاكهة
local function getDistance(targetPos)
    local char = LocalPlayer.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if not root or not targetPos then return 0 end
    return math.floor((root.Position - targetPos).Magnitude)
end

local function getFruitName(obj)
    local rawName = obj.Name
    if obj:IsA("Tool") and obj.ToolTip ~= "" then
        rawName = obj.ToolTip
    end
    local attrName = obj:GetAttribute("FruitName") or obj:GetAttribute("ItemName")
    if type(attrName) == "string" and attrName ~= "" then
        rawName = attrName
    end
    return rawName
end

local function getFruitAnchor(obj)
    if obj:IsA("BasePart") then return obj end
    if obj:IsA("Model") then
        return obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart", true)
    end
    if obj:IsA("Tool") then
        return obj:FindFirstChild("Handle") or obj:FindFirstChildWhichIsA("BasePart", true)
    end
    return nil
end

-- 3) ESP اللاعبين (الاسم + المسافة)
local function clearPlayerESP()
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr.Character and plr.Character:FindFirstChild("HamoPlayerESP") then
            plr.Character.HamoPlayerESP:Destroy()
        end
    end
end

local function updatePlayerESP()
    if not Settings.PlayerESP then
        clearPlayerESP()
        return
    end

    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and plr.Character then
            local head = plr.Character:FindFirstChild("Head")
            local root = plr.Character:FindFirstChild("HumanoidRootPart")
            if head and root then
                local bill = head:FindFirstChild("HamoPlayerESP")
                if not bill then
                    bill = Instance.new("BillboardGui")
                    bill.Name = "HamoPlayerESP"
                    bill.Adornee = head
                    bill.Size = UDim2.new(0, 180, 0, 38)
                    bill.StudsOffset = Vector3.new(0, 2.6, 0)
                    bill.AlwaysOnTop = true
                    bill.Parent = head

                    local lbl = Instance.new("TextLabel")
                    lbl.Name = "Label"
                    lbl.Size = UDim2.new(1, 0, 1, 0)
                    lbl.BackgroundTransparency = 1
                    lbl.TextColor3 = Color3.fromRGB(255, 90, 90)
                    lbl.TextStrokeTransparency = 0.2
                    lbl.Font = Enum.Font.GothamBold
                    lbl.TextSize = 13
                    lbl.Parent = bill
                end

                local lbl = bill:FindFirstChild("Label")
                if lbl then
                    local dist = getDistance(root.Position)
                    lbl.Text = string.format("%s [%dm]", plr.Name, dist)
                end
            end
        end
    end
end

-- 4) ESP الفواكه (اسم الفاكهة + المسافة)
local function clearFruitESP()
    for _, obj in ipairs(Workspace:GetDescendants()) do
        if obj.Name == "HamoFruitESP" then
            obj:Destroy()
        end
    end
end

local function updateFruitESP()
    if not Settings.FruitESP then
        clearFruitESP()
        return
    end

    local activeAnchors = {}

    for _, obj in ipairs(Workspace:GetDescendants()) do
        local isFruit = false
        if obj:IsA("Tool") and string.find(string.lower(obj.Name), "fruit") then
            isFruit = true
        elseif (obj:IsA("Model") or obj:IsA("BasePart")) and string.find(string.lower(obj.Name), "fruit") and not obj:IsDescendantOf(Workspace) == false then
            if not Players:GetPlayerFromCharacter(obj.Parent) and not Players:GetPlayerFromCharacter(obj) then
                isFruit = true
            end
        end

        if isFruit then
            local anchor = getFruitAnchor(obj)
            if anchor then
                activeAnchors[anchor] = true
                local bill = anchor:FindFirstChild("HamoFruitESP")
                if not bill then
                    bill = Instance.new("BillboardGui")
                    bill.Name = "HamoFruitESP"
                    bill.Adornee = anchor
                    bill.Size = UDim2.new(0, 200, 0, 38)
                    bill.StudsOffset = Vector3.new(0, 2.2, 0)
                    bill.AlwaysOnTop = true
                    bill.Parent = anchor

                    local lbl = Instance.new("TextLabel")
                    lbl.Name = "Label"
                    lbl.Size = UDim2.new(1, 0, 1, 0)
                    lbl.BackgroundTransparency = 1
                    lbl.TextColor3 = Color3.fromRGB(90, 255, 140)
                    lbl.TextStrokeTransparency = 0.2
                    lbl.Font = Enum.Font.GothamBold
                    lbl.TextSize = 13
                    lbl.Parent = bill
                end

                local lbl = bill:FindFirstChild("Label")
                if lbl then
                    local dist = getDistance(anchor.Position)
                    local fruitName = getFruitName(obj)
                    lbl.Text = string.format("🍎 %s [%dm]", fruitName, dist)
                end
            end
        end
    end

    for _, obj in ipairs(Workspace:GetDescendants()) do
        if obj.Name == "HamoFruitESP" and not activeAnchors[obj.Parent] then
            obj:Destroy()
        end
    end
end

-- تحديث المسافات والأسماء بشكل مستمر
task.spawn(function()
    while task.wait(0.6) do
        if Settings.PlayerESP then
            updatePlayerESP()
        end
        if Settings.FruitESP then
            updateFruitESP()
        end
    end
end)

Players.PlayerRemoving:Connect(function(plr)
    if plr.Character and plr.Character:FindFirstChild("Head") then
        local esp = plr.Character.Head:FindFirstChild("HamoPlayerESP")
        if esp then esp:Destroy() end
    end
end)

-- 5) الواجهة (مربع صغير جانبي + قائمة متوسطة مرتبة)
local parentGui = (gethui and gethui()) or LocalPlayer:WaitForChild("PlayerGui")
if parentGui:FindFirstChild("HamoHubGui") then
    parentGui.HamoHubGui:Destroy()
end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "HamoHubGui"
ScreenGui.ResetOnSpawn = false
ScreenGui.Parent = parentGui

local ToggleSquare = Instance.new("TextButton")
ToggleSquare.Size = UDim2.new(0, 48, 0, 48)
ToggleSquare.Position = UDim2.new(0, 14, 0.4, 0)
ToggleSquare.BackgroundColor3 = Color3.fromRGB(28, 30, 38)
ToggleSquare.TextColor3 = Color3.fromRGB(255, 255, 255)
ToggleSquare.Font = Enum.Font.GothamBold
ToggleSquare.TextSize = 13
ToggleSquare.Text = "HAMO"
ToggleSquare.Active = true
ToggleSquare.Draggable = true
ToggleSquare.Parent = ScreenGui
Instance.new("UICorner", ToggleSquare).CornerRadius = UDim.new(0, 10)

local MainFrame = Instance.new("Frame")
MainFrame.Size = UDim2.new(0, 320, 0, 250)
MainFrame.Position = UDim2.new(0, 74, 0.28, 0)
MainFrame.BackgroundColor3 = Color3.fromRGB(20, 22, 28)
MainFrame.BorderSizePixel = 0
MainFrame.Visible = true
MainFrame.Active = true
MainFrame.Draggable = true
MainFrame.Parent = ScreenGui
Instance.new("UICorner", MainFrame).CornerRadius = UDim.new(0, 12)

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -16, 0, 34)
Title.Position = UDim2.new(0, 8, 0, 6)
Title.BackgroundTransparency = 1
Title.TextColor3 = Color3.fromRGB(255, 255, 255)
Title.Font = Enum.Font.GothamBold
Title.TextSize = 15
Title.Text = "Hamo Hub | Water Lock ON"
Title.Parent = MainFrame

local List = Instance.new("Frame")
List.Size = UDim2.new(1, -16, 1, -48)
List.Position = UDim2.new(0, 8, 0, 42)
List.BackgroundTransparency = 1
List.Parent = MainFrame

local Layout = Instance.new("UIListLayout")
Layout.Padding = UDim.new(0, 8)
Layout.Parent = List

ToggleSquare.MouseButton1Click:Connect(function()
    MainFrame.Visible = not MainFrame.Visible
end)

local function createToggleRow(labelText, defaultVal, hasInput, onToggle, onInput)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 34)
    row.BackgroundTransparency = 1
    row.Parent = List

    local btn = Instance.new("TextButton")
    btn.Size = hasInput and UDim2.new(0.64, -4, 1, 0) or UDim2.new(1, 0, 1, 0)
    btn.BackgroundColor3 = Color3.fromRGB(40, 44, 56)
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.Font = Enum.Font.GothamSemibold
    btn.TextSize = 13
    btn.Text = labelText .. ": OFF"
    btn.Parent = row
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)

    local state = false
    btn.MouseButton1Click:Connect(function()
        state = not state
        btn.Text = labelText .. (state and ": ON" or ": OFF")
        btn.BackgroundColor3 = state and Color3.fromRGB(38, 130, 85) or Color3.fromRGB(40, 44, 56)
        onToggle(state)
    end)

    if hasInput then
        local box = Instance.new("TextBox")
        box.Size = UDim2.new(0.36, -4, 1, 0)
        box.Position = UDim2.new(0.64, 4, 0, 0)
        box.BackgroundColor3 = Color3.fromRGB(32, 35, 44)
        box.TextColor3 = Color3.fromRGB(255, 255, 255)
        box.Font = Enum.Font.Gotham
        box.TextSize = 13
        box.Text = tostring(defaultVal)
        box.ClearTextOnFocus = false
        box.Parent = row
        Instance.new("UICorner", box).CornerRadius = UDim.new(0, 8)

        box.FocusLost:Connect(function()
            local num = tonumber(box.Text)
            if num then onInput(num) end
        end)
    end
end

local antiLagBtn = Instance.new("TextButton")
antiLagBtn.Size = UDim2.new(1, 0, 0, 34)
antiLagBtn.BackgroundColor3 = Color3.fromRGB(58, 75, 130)
antiLagBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
antiLagBtn.Font = Enum.Font.GothamBold
antiLagBtn.TextSize = 13
antiLagBtn.Text = "تقليل اللاج (FPS Boost)"
antiLagBtn.Parent = List
Instance.new("UICorner", antiLagBtn).CornerRadius = UDim.new(0, 8)

antiLagBtn.MouseButton1Click:Connect(function()
    applyAntiLag()
    antiLagBtn.Text = "تم تقليل اللاج ✓"
    antiLagBtn.BackgroundColor3 = Color3.fromRGB(38, 130, 85)
end)

createToggleRow("السرعة", Settings.SpeedValue, true, function(v)
    Settings.SpeedEnabled = v
end, function(num)
    Settings.SpeedValue = num
end)

createToggleRow("القفز", Settings.JumpValue, true, function(v)
    Settings.JumpEnabled = v
end, function(num)
    Settings.JumpValue = num
end)

createToggleRow("ESP اللاعبين", false, false, function(v)
    Settings.PlayerESP = v
    updatePlayerESP()
end)

createToggleRow("ESP الفواكه", false, false, function(v)
    Settings.FruitESP = v
    updateFruitESP()
end)
