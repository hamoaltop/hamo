local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")

local LocalPlayer = Players.LocalPlayer
local Mouse = LocalPlayer:GetMouse()
local Camera = Workspace.CurrentCamera

local Settings = {
    Lang = "EN", -- "EN" or "AR"
    SpeedEnabled = false,
    SpeedValue = 28,
    JumpEnabled = false,
    JumpValue = 65,
    PlayerESP = false,
    FruitESP = false,
    CameraAimbot = false,
    SkillAimbot = false,
    AntiLagUsed = false
}

local Texts = {
    EN = {
        Title = "ROOT@HAMO_HUB:~# WATER_ON",
        LangBtn = "AR",
        AntiLag = "> EXEC: ANTI_LAG",
        AntiLagDone = "[OK] ANTI_LAG_ACTIVE",
        Speed = "SPEED",
        Jump = "JUMP",
        PlayerESP = "ESP_PLAYERS",
        FruitESP = "ESP_FRUITS",
        CamAim = "AIM_CAM",
        SkillAim = "AIM_SKILL"
    },
    AR = {
        Title = "HAMO HUB • تحكم التيرمينال",
        LangBtn = "EN",
        AntiLag = "⚡ تقليل اللاج",
        AntiLagDone = "✓ تم تقليل اللاج",
        Speed = "السرعة",
        Jump = "القفز",
        PlayerESP = "كشف اللاعبين",
        FruitESP = "كشف الفواكه",
        CamAim = "تصويب الكاميرا",
        SkillAim = "تصويب المهارات"
    }
}

local function getText(key)
    local dict = Texts[Settings.Lang] or Texts.EN
    return dict[key] or Texts.EN[key]
end

local function getFont()
    return (Settings.Lang == "AR") and Enum.Font.GothamBold or Enum.Font.Code
end

-- 1) الوقوف الدائم على الماية
local waterPart = Instance.new("Part")
waterPart.Name = "HamoWaterPlatform"
waterPart.Anchored = true
waterPart.CanCollide = true
waterPart.Transparency = 1
waterPart.Size = Vector3.new(55, 1, 55)
waterPart.Parent = Workspace

RunService.Heartbeat:Connect(function()
    Camera = Workspace.CurrentCamera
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

-- أقرب لاعب حيّ
local function getClosestPlayerTarget()
    local char = LocalPlayer.Character
    local myRoot = char and char:FindFirstChild("HumanoidRootPart")
    if not myRoot then return nil, nil end

    local closestHead, closestRoot = nil, nil
    local shortestDist = math.huge

    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and plr.Character then
            local tHum = plr.Character:FindFirstChildOfClass("Humanoid")
            local tHead = plr.Character:FindFirstChild("Head")
            local tRoot = plr.Character:FindFirstChild("HumanoidRootPart")
            if tHum and tHum.Health > 0 and tRoot then
                local dist = (myRoot.Position - tRoot.Position).Magnitude
                if dist < shortestDist then
                    shortestDist = dist
                    closestHead = tHead or tRoot
                    closestRoot = tRoot
                end
            end
        end
    end
    return closestHead, closestRoot
end

-- السرعة + القفز + إيمبوت الكاميرا + إيمبوت المهارات (بدون لف الجسم)
RunService.RenderStepped:Connect(function()
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    Camera = Workspace.CurrentCamera

    if hum then
        if Settings.SpeedEnabled then hum.WalkSpeed = tonumber(Settings.SpeedValue) or 28 end
        if Settings.JumpEnabled then
            hum.UseJumpPower = true
            hum.JumpPower = tonumber(Settings.JumpValue) or 65
        end
        if not hum.AutoRotate then hum.AutoRotate = true end
    end

    local targetHead, targetRoot = getClosestPlayerTarget()

    if Settings.CameraAimbot and Camera and targetHead then
        Camera.CFrame = Camera.CFrame:Lerp(CFrame.new(Camera.CFrame.Position, targetHead.Position), 0.35)
    end

    if Settings.SkillAimbot and Mouse and (targetHead or targetRoot) then
        local aimPos = (targetHead and targetHead.Position) or targetRoot.Position
        pcall(function()
            Mouse.Hit = CFrame.new(aimPos)
            if Camera then
                local origin = Camera.CFrame.Position
                Mouse.UnitRay = Ray.new(origin, (aimPos - origin).Unit * 1000)
            end
        end)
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
    if string.find(teamName, "marine") then return Color3.fromRGB(0, 229, 255) end
    return Color3.fromRGB(255, 42, 85)
end

-- ESP اللاعبين
local function clearPlayerESP()
    for _, plr in ipairs(Players:GetPlayers()) do
        local head = plr.Character and plr.Character:FindFirstChild("Head")
        if head and head:FindFirstChild("HamoPlayerESP") then head.HamoPlayerESP:Destroy() end
    end
end

local function updatePlayerESP()
    if not Settings.PlayerESP then clearPlayerESP() return end
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and plr.Character then
            local head = plr.Character:FindFirstChild("Head")
            local root = plr.Character:FindFirstChild("HumanoidRootPart")
            local hum = plr.Character:FindFirstChildOfClass("Humanoid")
            if head and root and hum and hum.Health > 0 then
                local bill = head:FindFirstChild("HamoPlayerESP")
                if not bill then
                    bill = Instance.new("BillboardGui")
                    bill.Name = "HamoPlayerESP"
                    bill.Adornee = head
                    bill.Size = UDim2.new(0, 220, 0, 40)
                    bill.StudsOffset = Vector3.new(0, 2.7, 0)
                    bill.AlwaysOnTop = true
                    bill.Parent = head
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
                    if Settings.Lang == "AR" then
                        lbl.Text = string.format("%s [%dم]", plr.Name, getDistance(root.Position))
                    else
                        lbl.Text = string.format(">[ %s | %dm ]", plr.Name, getDistance(root.Position))
                    end
                end
            elseif head and head:FindFirstChild("HamoPlayerESP") then
                head.HamoPlayerESP:Destroy()
            end
        end
    end
end

-- ESP الفواكه المرسوبة فقط (بدون شوب / راندوم / NPCs - الاسم فقط)
local blockedWords = {
    "dealer", "gacha", "shop", "random", "vendor", "npc", "quest", "raid",
    "mastery", "awakening", "title", "boat", "ship", "island", "boss",
    "arena", "door", "tree", "rock", "water", "ocean", "spawn", "mesh", "cylinder"
}

local function hasBlockedWord(text)
    local lower = string.lower(text or "")
    for _, w in ipairs(blockedWords) do
        if string.find(lower, w, 1, true) then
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
    if isInsideNPCOrShop(obj) then return nil end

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

    local validContainers = {}

    for _, obj in ipairs(Workspace:GetDescendants()) do
        local container, anchor, cleanName = getSpawnedFruitEntry(obj)
        if container and anchor and cleanName then
            validContainers[container] = true

            local bill = container:FindFirstChild("HamoFruitESP")
            if not bill then
                bill = Instance.new("BillboardGui")
                bill.Name = "HamoFruitESP"
                bill.Adornee = anchor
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
            else
                bill.Adornee = anchor
            end

            local lbl = bill:FindFirstChild("Label")
            if lbl then
                lbl.Font = getFont()
                lbl.Text = cleanName
            end
        end
    end

    for _, obj in ipairs(Workspace:GetDescendants()) do
        if obj.Name == "HamoFruitESP" and not validContainers[obj.Parent] then
            obj:Destroy()
        end
    end
end

task.spawn(function()
    while task.wait(0.8) do
        if Settings.PlayerESP then updatePlayerESP() end
        if Settings.FruitESP then updateFruitESP() end
    end
end)

Players.PlayerRemoving:Connect(function(plr)
    local head = plr.Character and plr.Character:FindFirstChild("Head")
    if head and head:FindFirstChild("HamoPlayerESP") then head.HamoPlayerESP:Destroy() end
end)

-- الواجهة + أنيميشن أنمي على هاكر
local parentGui = (gethui and gethui()) or LocalPlayer:WaitForChild("PlayerGui")
if parentGui:FindFirstChild("HamoHubGui") then parentGui.HamoHubGui:Destroy() end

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
local ts = Instance.new("UIStroke") ts.Color = Color3.fromRGB(0, 229, 255) ts.Thickness = 1.5 ts.Parent = ToggleSquare

local MainFrame = Instance.new("Frame")
MainFrame.Size = UDim2.new(0, 344, 0, 326)
MainFrame.Position = UDim2.new(0, 78, 0.22, 0)
MainFrame.BackgroundColor3 = Color3.fromRGB(8, 11, 9)
MainFrame.BorderSizePixel = 0
MainFrame.ClipsDescendants = true
MainFrame.Visible = false
MainFrame.Active = true
MainFrame.Draggable = true
MainFrame.Parent = ScreenGui
Instance.new("UICorner", MainFrame).CornerRadius = UDim.new(0, 10)
local fs = Instance.new("UIStroke") fs.Color = Color3.fromRGB(0, 255, 102) fs.Thickness = 1.6 fs.Transparency = 0.2 fs.Parent = MainFrame

local mainScale = Instance.new("UIScale")
mainScale.Scale = 0.82
mainScale.Parent = MainFrame

-- خط مسح هاكر (Scanline) وقت الفتح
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
local ls = Instance.new("UIStroke") ls.Color = Color3.fromRGB(0, 229, 255) ls.Thickness = 1.2 ls.Parent = LangBtn

local ScrollList = Instance.new("ScrollingFrame")
ScrollList.Size = UDim2.new(1, -16, 1, -60)
ScrollList.Position = UDim2.new(0, 8, 0, 54)
ScrollList.BackgroundTransparency = 1
ScrollList.ScrollBarThickness = 4
ScrollList.ScrollBarImageColor3 = Color3.fromRGB(0, 255, 102)
ScrollList.CanvasSize = UDim2.new(0, 0, 0, 365)
ScrollList.Parent = MainFrame

local Layout = Instance.new("UIListLayout")
Layout.Padding = UDim.new(0, 8)
Layout.Parent = ScrollList

-- أنيميشن الكتابة التدريجية للعنوان
local typeToken = 0
local function typeTitle(fullText)
    typeToken += 1
    local myToken = typeToken
    Title.Text = ""
    task.spawn(function()
        for i = 1, #fullText do
            if typeToken ~= myToken then return end
            Title.Text = string.sub(fullText, 1, i) .. "_"
            task.wait(0.015)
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

        TweenService:Create(mainScale, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
        TweenService:Create(MainFrame, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {BackgroundTransparency = 0}):Play()
        TweenService:Create(fs, TweenInfo.new(0.25, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {Color = Color3.fromRGB(0, 229, 255)}):Play()
        task.delay(0.22, function()
            TweenService:Create(fs, TweenInfo.new(0.35, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {Color = Color3.fromRGB(0, 255, 102)}):Play()
        end)

        local scanTween = TweenService:Create(scanLine, TweenInfo.new(0.32, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            Position = UDim2.new(0, 0, 1, 0),
            BackgroundTransparency = 1
        })
        scanTween:Play()
        typeTitle(getText("Title"))

        task.delay(0.3, function()
            animBusy = false
        end)
    else
        typeToken += 1
        TweenService:Create(mainScale, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.In), {Scale = 0.82}):Play()
        local fade = TweenService:Create(MainFrame, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {BackgroundTransparency = 0.9})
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
    TweenService:Create(ToggleSquare, TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Size = UDim2.new(0, 48, 0, 48)}):Play()
    task.delay(0.08, function()
        TweenService:Create(ToggleSquare, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Size = UDim2.new(0, 54, 0, 54)}):Play()
    end)
    setMenuVisible(not isMenuOpen)
end)

local refreshUIList = {}

local function createToggleRow(key, defaultVal, hasInput, onToggle, onInput)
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
    local bs = Instance.new("UIStroke") bs.Color = Color3.fromRGB(0, 255, 102) bs.Thickness = 1 bs.Transparency = 0.5 bs.Parent = btn

    local state = false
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
        local bx = Instance.new("UIStroke") bx.Color = Color3.fromRGB(0, 229, 255) bx.Thickness = 1 bx.Transparency = 0.6 bx.Parent = box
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
local as = Instance.new("UIStroke") as.Color = Color3.fromRGB(0, 255, 102) as.Thickness = 1 as.Parent = antiLagBtn

local function paintAntiLag()
    antiLagBtn.Font = getFont()
    antiLagBtn.Text = Settings.AntiLagUsed and getText("AntiLagDone") or getText("AntiLag")
    antiLagBtn.BackgroundColor3 = Settings.AntiLagUsed and Color3.fromRGB(15, 35, 22) or Color3.fromRGB(13, 17, 14)
end

antiLagBtn.MouseButton1Click:Connect(function()
    applyAntiLag()
    paintAntiLag()
end)

createToggleRow("Speed", Settings.SpeedValue, true, function(v) Settings.SpeedEnabled = v end, function(n) Settings.SpeedValue = n end)
createToggleRow("Jump", Settings.JumpValue, true, function(v) Settings.JumpEnabled = v end, function(n) Settings.JumpValue = n end)
createToggleRow("PlayerESP", false, false, function(v) Settings.PlayerESP = v updatePlayerESP() end)
createToggleRow("FruitESP", false, false, function(v) Settings.FruitESP = v updateFruitESP() end)
createToggleRow("CamAim", false, false, function(v) Settings.CameraAimbot = v end)
createToggleRow("SkillAim", false, false, function(v) Settings.SkillAimbot = v end)

local function applyLanguage()
    Title.Font = getFont()
    Title.Text = getText("Title")
    Title.TextXAlignment = (Settings.Lang == "AR") and Enum.TextXAlignment.Right or Enum.TextXAlignment.Left
    LangBtn.Text = getText("LangBtn")
    paintAntiLag()
    for _, fn in ipairs(refreshUIList) do fn() end
    if Settings.PlayerESP then updatePlayerESP() end
    if Settings.FruitESP then updateFruitESP() end
end

LangBtn.MouseButton1Click:Connect(function()
    Settings.Lang = (Settings.Lang == "EN") and "AR" or "EN"
    applyLanguage()
end)

applyLanguage()

-- فتح أولي بأنيميشن أنمي + هاكر
setMenuVisible(true)
