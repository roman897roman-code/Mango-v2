--[[
    m@ngo cheats – фінальна версія (без автошота та центральної кнопки)
]]

local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Camera = workspace.CurrentCamera
local Mouse = LocalPlayer:GetMouse()
local VIM = game:GetService("VirtualInputManager")

-- ========== ЗМІННІ СТАНУ ==========
local FlyEnabled = false
local NoclipEnabled = false
local AimbotEnabled = false
local InvisibleEnabled = false
local OutlineESPEnabled = false

local desiredWalkSpeed = 16
local desiredFlySpeed = 50

local flyConnection = nil
local upHeld = false
local downHeld = false
local jumpTimer = nil
local aimbotConnection = nil
local previousCameraType = nil

local noclipCharConn = nil
local speedCharConn = nil
local invisibleCharConn = nil
local aimPartName = "Head"

local selectedPlayer = nil
local playerListVisible = false

-- ========== MMM2 ==========
local MMM2Enabled = false
local espHighlightConnections = {}
local mmm2UpdateLoop = nil

-- ========== СПИСОК ГРАВЦІВ ==========
local playerListWindow = nil
local playerListUpdateLoop = nil

-- ========== КОНТУРИ ==========
local outlineConnections = {}

-- ========== ФУНКЦІЯ ДЛЯ ПОВІДОМЛЕНЬ ==========
local function ShowNotification(text, color)
    local notif = Instance.new("TextLabel")
    notif.Size = UDim2.new(0, 300, 0, 40)
    notif.Position = UDim2.new(0.5, -150, 0.1, 0)
    notif.BackgroundColor3 = Color3.fromRGB(20, 22, 30)
    notif.BackgroundTransparency = 0.3
    notif.BorderSizePixel = 2
    notif.BorderColor3 = color or Color3.fromRGB(0, 255, 100)
    notif.Text = text
    notif.TextColor3 = color or Color3.fromRGB(255, 255, 255)
    notif.TextSize = 18
    notif.TextScaled = true
    notif.Font = Enum.Font.GothamBold
    notif.TextXAlignment = Enum.TextXAlignment.Center
    notif.Parent = screenGui

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 8)
    corner.Parent = notif

    game:GetService("Debris"):AddItem(notif, 2.5)
end

-- ========== ФУНКЦІЇ ВИЗНАЧЕННЯ РОЛІ ==========
local function GetPlayerRole(player)
    if player == LocalPlayer then return "Innocent" end
    if player:FindFirstChild("Murderer") then
        local val = player.Murderer
        if val:IsA("BoolValue") and val.Value == true then return "Murderer" end
        if val:IsA("IntValue") and val.Value > 0 then return "Murderer" end
        if val:IsA("StringValue") and val.Value:lower() == "true" then return "Murderer" end
    end
    if player:FindFirstChild("Sheriff") then
        local val = player.Sheriff
        if val:IsA("BoolValue") and val.Value == true then return "Sheriff" end
        if val:IsA("IntValue") and val.Value > 0 then return "Sheriff" end
        if val:IsA("StringValue") and val.Value:lower() == "true" then return "Sheriff" end
    end
    if player:FindFirstChild("Innocent") then
        local val = player.Innocent
        if val:IsA("BoolValue") and val.Value == true then return "Innocent" end
        if val:IsA("IntValue") and val.Value > 0 then return "Innocent" end
        if val:IsA("StringValue") and val.Value:lower() == "true" then return "Innocent" end
    end
    local roleAttr = player:GetAttribute("Role") or player:GetAttribute("Team")
    if roleAttr then
        local r = string.lower(tostring(roleAttr))
        if r:find("murder") then return "Murderer" end
        if r:find("sheriff") then return "Sheriff" end
        if r:find("innocent") then return "Innocent" end
    end
    local function hasWeapon(container)
        if not container then return nil end
        for _, tool in ipairs(container:GetChildren()) do
            if tool:IsA("Tool") then
                local name = tool.Name:lower()
                if name:find("knife") or name:find("dagger") or name:find("blade") or name:find("scythe") or name:find("murder") then
                    return "Murderer"
                elseif name:find("gun") or name:find("pistol") or name:find("revolver") or name:find("sheriff") then
                    return "Sheriff"
                end
            end
        end
        return nil
    end
    local role = hasWeapon(player.Character) or hasWeapon(player:FindFirstChild("Backpack"))
    if role then return role end
    local ls = player:FindFirstChild("leaderstats")
    if ls then
        local roleVal = ls:FindFirstChild("Role") or ls:FindFirstChild("Team")
        if roleVal then
            local r = tostring(roleVal.Value):lower()
            if r:find("murder") then return "Murderer" end
            if r:find("sheriff") then return "Sheriff" end
            if r:find("innocent") then return "Innocent" end
        end
    end
    return "Innocent"
end

local function GetRoleColor(role)
    if role == "Innocent" then return Color3.fromRGB(0, 255, 0) end
    if role == "Sheriff" then return Color3.fromRGB(0, 150, 255) end
    if role == "Murderer" then return Color3.fromRGB(255, 0, 0) end
    return Color3.fromRGB(255, 255, 255)
end

-- ========== КОНТУРИ ==========
local function ApplyOutline(player)
    if player == LocalPlayer or not OutlineESPEnabled then return end
    local char = player.Character
    if not char or not char.PrimaryPart then return end
    if char:FindFirstChild("Outline_ESP") then return end
    local role = GetPlayerRole(player)
    local color = GetRoleColor(role)
    local highlight = Instance.new("Highlight")
    highlight.Name = "Outline_ESP"
    highlight.FillColor = color
    highlight.FillTransparency = 1
    highlight.OutlineColor = color
    highlight.OutlineTransparency = 0
    highlight.Adornee = char
    highlight.Parent = char
end

local function RemoveOutline(player)
    local char = player.Character
    if char then
        local hl = char:FindFirstChild("Outline_ESP")
        if hl then hl:Destroy() end
    end
end

local function EnableOutlineESP()
    if OutlineESPEnabled then return end
    OutlineESPEnabled = true
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then task.spawn(ApplyOutline, player) end
    end
    local conn = Players.PlayerAdded:Connect(function(player)
        player.CharacterAdded:Connect(function()
            task.wait(0.2)
            if OutlineESPEnabled then ApplyOutline(player) end
        end)
        task.wait(0.3)
        if OutlineESPEnabled then ApplyOutline(player) end
    end)
    table.insert(outlineConnections, conn)
    local updateConn = RunService.Heartbeat:Connect(function()
        if not OutlineESPEnabled then return end
        for _, player in ipairs(Players:GetPlayers()) do
            if player ~= LocalPlayer then
                local char = player.Character
                if char then
                    local hl = char:FindFirstChild("Outline_ESP")
                    if hl then
                        local role = GetPlayerRole(player)
                        hl.FillColor = GetRoleColor(role)
                        hl.OutlineColor = GetRoleColor(role)
                    end
                end
            end
        end
    end)
    table.insert(outlineConnections, updateConn)
    outlineBtn.Text = "[Укл.] Контури"
    outlineBtn.TextColor3 = Color3.fromRGB(0, 255, 100)
    ShowNotification("✅ Контури ввімкнено", Color3.fromRGB(0, 255, 100))
end

local function DisableOutlineESP()
    if not OutlineESPEnabled then return end
    OutlineESPEnabled = false
    for _, player in ipairs(Players:GetPlayers()) do RemoveOutline(player) end
    for _, conn in ipairs(outlineConnections) do conn:Disconnect() end
    outlineConnections = {}
    outlineBtn.Text = "[Вимк.] Контури"
    outlineBtn.TextColor3 = Color3.fromRGB(180, 180, 180)
    ShowNotification("❌ Контури вимкнено", Color3.fromRGB(255, 100, 100))
end

-- ========== ПОЛЬОТ ==========
local function StartFly()
    if FlyEnabled then return end
    local char = LocalPlayer.Character
    if not char then return end
    local root = char:FindFirstChild("HumanoidRootPart")
    local humanoid = char:FindFirstChild("Humanoid")
    if not root or not humanoid then
        ShowNotification("❌ Персонаж не знайдений!", Color3.fromRGB(255, 100, 100))
        return
    end
    FlyEnabled = true
    humanoid.PlatformStand = true
    local bodyVel = Instance.new("BodyVelocity")
    bodyVel.MaxForce = Vector3.new(4000, 4000, 4000)
    bodyVel.Velocity = Vector3.new(0, 0, 0)
    bodyVel.Parent = root
    local jumpConn
    jumpConn = humanoid.Jumping:Connect(function()
        if FlyEnabled then
            upHeld = true
            if jumpTimer then jumpTimer:Disconnect() end
            jumpTimer = game:GetService("Debris"):AddItem(Instance.new("Part"), 0.2)
            task.wait(0.2)
            upHeld = false
        end
    end)
    flyConnection = RunService.Heartbeat:Connect(function()
        if not FlyEnabled then return end
        local moveDir = humanoid.MoveDirection
        local horizontal = Vector3.new(moveDir.X, 0, moveDir.Z) * desiredFlySpeed
        local vertical = 0
        if upHeld then vertical = desiredFlySpeed
        elseif downHeld then vertical = -desiredFlySpeed end
        bodyVel.Velocity = Vector3.new(horizontal.X, vertical, horizontal.Z)
    end)
    flyBtn.Text = "[Укл.] Політ"
    flyBtn.TextColor3 = Color3.fromRGB(0, 255, 100)
    ShowNotification("✈️ Політ ввімкнено", Color3.fromRGB(0, 200, 255))
end

local function StopFly()
    if not FlyEnabled then return end
    FlyEnabled = false
    if flyConnection then flyConnection:Disconnect(); flyConnection = nil end
    local char = LocalPlayer.Character
    if char then
        local root = char:FindFirstChild("HumanoidRootPart")
        local humanoid = char:FindFirstChild("Humanoid")
        if root then local bv = root:FindFirstChild("BodyVelocity"); if bv then bv:Destroy() end end
        if humanoid then humanoid.PlatformStand = false end
    end
    upHeld = false; downHeld = false
    if jumpTimer then jumpTimer:Disconnect() end
    flyBtn.Text = "[Вимк.] Політ"
    flyBtn.TextColor3 = Color3.fromRGB(180, 180, 180)
    ShowNotification("✈️ Політ вимкнено", Color3.fromRGB(255, 150, 150))
end

-- ========== NOCLIP ==========
local function ApplyNoclip(char)
    if not char then return end
    for _, part in ipairs(char:GetDescendants()) do
        if part:IsA("BasePart") then part.CanCollide = false end
    end
end
local function RemoveNoclip(char)
    if not char then return end
    for _, part in ipairs(char:GetDescendants()) do
        if part:IsA("BasePart") then part.CanCollide = true end
    end
end
local function EnableNoclip()
    if NoclipEnabled then return end
    NoclipEnabled = true
    local char = LocalPlayer.Character
    if char then ApplyNoclip(char) end
    noclipCharConn = LocalPlayer.CharacterAdded:Connect(function(newChar)
        task.wait(0.1); if NoclipEnabled then ApplyNoclip(newChar) end
    end)
    noclipBtn.Text = "[Укл.] Noclip"
    noclipBtn.TextColor3 = Color3.fromRGB(0, 255, 100)
    ShowNotification("🚪 Noclip ввімкнено", Color3.fromRGB(0, 255, 200))
end
local function DisableNoclip()
    if not NoclipEnabled then return end
    NoclipEnabled = false
    if noclipCharConn then noclipCharConn:Disconnect(); noclipCharConn = nil end
    local char = LocalPlayer.Character
    if char then RemoveNoclip(char) end
    noclipBtn.Text = "[Вимк.] Noclip"
    noclipBtn.TextColor3 = Color3.fromRGB(180, 180, 180)
    ShowNotification("🚪 Noclip вимкнено", Color3.fromRGB(255, 150, 150))
end

-- ========== НЕВИДИМІСТЬ ==========
local function ApplyInvisible(char)
    if not char then return end
    for _, part in ipairs(char:GetDescendants()) do
        if part:IsA("BasePart") then part.Transparency = 1 end
    end
end
local function RemoveInvisible(char)
    if not char then return end
    for _, part in ipairs(char:GetDescendants()) do
        if part:IsA("BasePart") then part.Transparency = 0 end
    end
end
local function EnableInvisible()
    if InvisibleEnabled then return end
    InvisibleEnabled = true
    local char = LocalPlayer.Character
    if char then ApplyInvisible(char) end
    invisibleCharConn = LocalPlayer.CharacterAdded:Connect(function(newChar)
        task.wait(0.1); if InvisibleEnabled then ApplyInvisible(newChar) end
    end)
    invisibleBtn.Text = "[Укл.] Невидимий"
    invisibleBtn.TextColor3 = Color3.fromRGB(0, 255, 100)
    ShowNotification("👻 Невидимість ввімкнено", Color3.fromRGB(200, 0, 255))
end
local function DisableInvisible()
    if not InvisibleEnabled then return end
    InvisibleEnabled = false
    if invisibleCharConn then invisibleCharConn:Disconnect(); invisibleCharConn = nil end
    local char = LocalPlayer.Character
    if char then RemoveInvisible(char) end
    invisibleBtn.Text = "[Вимк.] Невидимий"
    invisibleBtn.TextColor3 = Color3.fromRGB(180, 180, 180)
    ShowNotification("👻 Невидимість вимкнено", Color3.fromRGB(255, 150, 150))
end

-- ========== AIMBOT ==========
local function GetClosestPlayer()
    local closest, shortestDist = nil, math.huge
    local myPos = Camera.CFrame.Position
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then
            local char = player.Character
            if char and char:FindFirstChild(aimPartName) then
                local targetPart = char[aimPartName]
                if targetPart then
                    local dist = (targetPart.Position - myPos).Magnitude
                    if dist < shortestDist then
                        shortestDist = dist
                        closest = targetPart
                    end
                end
            end
        end
    end
    return closest
end

function EnableAimbot()
    if AimbotEnabled then return end
    AimbotEnabled = true
    previousCameraType = Camera.CameraType
    aimbotBtn.Text = "[Укл.] Aimbot"
    aimbotBtn.TextColor3 = Color3.fromRGB(0, 255, 100)
    aimbotConnection = RunService.Heartbeat:Connect(function()
        if not AimbotEnabled then return end
        local target = GetClosestPlayer()
        if target then
            Camera.CameraType = Enum.CameraType.Scriptable
            Camera.CFrame = CFrame.lookAt(Camera.CFrame.Position, target.Position)
            aimbotBtn.TextColor3 = Color3.fromRGB(255, 255, 0)
        else
            aimbotBtn.TextColor3 = Color3.fromRGB(0, 255, 100)
        end
    end)
    ShowNotification("🎯 Aimbot ввімкнено", Color3.fromRGB(255, 200, 0))
end

function DisableAimbot()
    if not AimbotEnabled then return end
    AimbotEnabled = false
    if aimbotConnection then aimbotConnection:Disconnect(); aimbotConnection = nil end
    if previousCameraType then
        Camera.CameraType = previousCameraType
        previousCameraType = nil
    end
    aimbotBtn.Text = "[Вимк.] Aimbot"
    aimbotBtn.TextColor3 = Color3.fromRGB(180, 180, 180)
    ShowNotification("🎯 Aimbot вимкнено", Color3.fromRGB(255, 150, 150))
end

-- ========== SHOT MURDER (без руху камери) ==========
local function ShotMurderNoCam()
    -- Знайти найближчого Murderer
    local murderer = nil
    local shortestDist = math.huge
    local myPos = Camera.CFrame.Position

    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer and GetPlayerRole(player) == "Murderer" then
            local char = player.Character
            if char and char:FindFirstChild("Head") then
                local head = char.Head
                local dist = (head.Position - myPos).Magnitude
                if dist < shortestDist then
                    shortestDist = dist
                    murderer = head
                end
            end
        end
    end

    if not murderer then
        ShowNotification("❌ Убивцю не знайдено!", Color3.fromRGB(255, 100, 100))
        return
    end

    -- Отримуємо координати голови на екрані
    local screenPos, onScreen = Camera:WorldToViewportPoint(murderer.Position)

    if not onScreen then
        ShowNotification("⚠️ Убивця не в полі зору!", Color3.fromRGB(255, 200, 50))
        return
    end

    -- Координати для кліку
    local clickX = screenPos.X
    local clickY = screenPos.Y

    -- Спроба вистрілити через VIM з координатами
    local success = false
    pcall(function()
        if VIM then
            VIM:SendMouseButtonEvent(clickX, clickY, 0, true, game, 0)
            task.wait(0.05)
            VIM:SendMouseButtonEvent(clickX, clickY, 0, false, game, 0)
            success = true
        end
    end)

    if not success then
        pcall(function()
            if Mouse and Mouse.Button1Click then
                Mouse.Button1Click()
                success = true
            end
        end)
    end

    if not success then
        pcall(function()
            if VIM then
                VIM:SendKeyEvent(true, Enum.KeyCode.Button1, false, game)
                task.wait(0.05)
                VIM:SendKeyEvent(false, Enum.KeyCode.Button1, false, game)
                success = true
            end
        end)
    end

    if success then
        ShowNotification("🔫 Постріл по убивці!", Color3.fromRGB(255, 200, 0))
    else
        ShowNotification("❌ Не вдалося вистрілити.", Color3.fromRGB(255, 100, 100))
    end
end

-- ========== ТЕЛЕПОРТ ДО ВИКИНУТОЇ ЗБРОЇ ==========
local function TeleportToDroppedGun()
    local char = LocalPlayer.Character
    if not char then
        ShowNotification("❌ Персонаж не знайдений!", Color3.fromRGB(255, 100, 100))
        return
    end
    local root = char:FindFirstChild("HumanoidRootPart")
    if not root then
        ShowNotification("❌ Root не знайдений!", Color3.fromRGB(255, 100, 100))
        return
    end

    local weapons = {}
    for _, obj in ipairs(workspace:GetDescendants()) do
        if obj:IsA("Tool") then
            local name = obj.Name:lower()
            if name:find("gun") or name:find("pistol") or name:find("knife") or 
               name:find("blade") or name:find("murder") or name:find("sheriff") or
               name:find("revolver") or name:find("dagger") or name:find("scythe") then
                table.insert(weapons, obj)
            end
        end
    end

    if #weapons == 0 then
        for _, obj in ipairs(workspace:GetDescendants()) do
            if obj:IsA("BasePart") and not obj:IsA("Terrain") then
                local name = obj.Name:lower()
                if name:find("gun") or name:find("pistol") or name:find("knife") or 
                   name:find("blade") or name:find("murder") or name:find("sheriff") then
                    table.insert(weapons, obj)
                end
            end
        end
    end

    if #weapons == 0 then
        ShowNotification("❌ Викинутої зброї не знайдено!", Color3.fromRGB(255, 100, 100))
        return
    end

    local closestWeapon = nil
    local closestDist = math.huge
    local rootPos = root.Position

    for _, weapon in ipairs(weapons) do
        local pos = weapon:IsA("Tool") and weapon:FindFirstChild("Handle") and weapon.Handle.Position or weapon.Position
        if pos then
            local dist = (pos - rootPos).Magnitude
            if dist < closestDist then
                closestDist = dist
                closestWeapon = weapon
            end
        end
    end

    if not closestWeapon then
        ShowNotification("❌ Не вдалося визначити позицію зброї!", Color3.fromRGB(255, 100, 100))
        return
    end

    local originalPos = root.CFrame
    local targetPos = closestWeapon:IsA("Tool") and closestWeapon:FindFirstChild("Handle") and closestWeapon.Handle.Position or closestWeapon.Position
    if not targetPos then
        ShowNotification("❌ Помилка позиції зброї!", Color3.fromRGB(255, 100, 100))
        return
    end

    root.CFrame = CFrame.new(targetPos + Vector3.new(0, 3, 0))
    ShowNotification("📦 Телепорт до зброї!", Color3.fromRGB(0, 200, 255))
    task.wait(0.3)
    root.CFrame = originalPos
    ShowNotification("↩️ Повернення на місце", Color3.fromRGB(200, 200, 0))
end

-- ========== ШВИДКІСТЬ ==========
local function ApplyWalkSpeed(char)
    local humanoid = char and char:FindFirstChild("Humanoid")
    if humanoid then humanoid.WalkSpeed = desiredWalkSpeed end
end
local function SetWalkSpeed(value)
    local num = tonumber(value)
    if num and num > 0 then desiredWalkSpeed = num
    else desiredWalkSpeed = 16; walkSpeedBox.Text = "" end
    local char = LocalPlayer.Character; if char then ApplyWalkSpeed(char) end
    ShowNotification("🏃 Швидкість ходьби: " .. desiredWalkSpeed, Color3.fromRGB(100, 200, 255))
end
local function SetFlySpeed(value)
    local num = tonumber(value)
    if num and num > 0 then desiredFlySpeed = num
    else desiredFlySpeed = 50; flySpeedBox.Text = "" end
    ShowNotification("✈️ Швидкість польоту: " .. desiredFlySpeed, Color3.fromRGB(100, 200, 255))
end
local function ApplyWalkSpeedOnRespawn()
    if speedCharConn then speedCharConn:Disconnect() end
    speedCharConn = LocalPlayer.CharacterAdded:Connect(function(newChar)
        task.wait(0.1); ApplyWalkSpeed(newChar)
    end)
    local char = LocalPlayer.Character; if char then ApplyWalkSpeed(char) end
end

-- ========== ТЕЛЕПОРТ ДО ГРАВЦЯ ==========
local function TeleportToSelected()
    if not selectedPlayer then
        teleportStatus.Text = "❌ Виберіть гравця!"
        teleportStatus.TextColor3 = Color3.fromRGB(255, 200, 50)
        ShowNotification("❌ Виберіть гравця для телепорту", Color3.fromRGB(255, 200, 50))
        return
    end
    local targetChar = selectedPlayer.Character
    local myChar = LocalPlayer.Character
    if targetChar and targetChar:FindFirstChild("HumanoidRootPart") and myChar and myChar:FindFirstChild("HumanoidRootPart") then
        myChar.HumanoidRootPart.CFrame = targetChar.HumanoidRootPart.CFrame + Vector3.new(0, 2, 0)
        teleportStatus.Text = "✅ Телепорт до " .. selectedPlayer.Name
        teleportStatus.TextColor3 = Color3.fromRGB(0, 255, 100)
        ShowNotification("✅ Телепорт до " .. selectedPlayer.Name, Color3.fromRGB(0, 255, 100))
        task.wait(2)
        teleportStatus.Text = ""
    else
        teleportStatus.Text = "❌ Персонаж не знайдений!"
        teleportStatus.TextColor3 = Color3.fromRGB(255, 100, 100)
        ShowNotification("❌ Персонаж не знайдений", Color3.fromRGB(255, 100, 100))
    end
end

-- ========== GUI ДЛЯ ТЕЛЕПОРТУ ==========
local teleportPlayerListFrame = nil
local function UpdateTeleportPlayerList()
    if not teleportPlayerListFrame then return end
    for _, child in ipairs(teleportPlayerListFrame:GetChildren()) do if child:IsA("TextButton") then child:Destroy() end end
    local yPos = 0
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then
            local btn = Instance.new("TextButton")
            btn.Size = UDim2.new(1, 0, 0, 25)
            btn.Position = UDim2.new(0, 0, 0, yPos)
            btn.BackgroundColor3 = Color3.fromRGB(40, 45, 60)
            btn.BackgroundTransparency = 0.2
            btn.BorderSizePixel = 1
            btn.BorderColor3 = Color3.fromRGB(80, 80, 100)
            btn.Text = player.Name
            btn.TextColor3 = Color3.fromRGB(255, 255, 255)
            btn.TextSize = 14
            btn.Font = Enum.Font.Gotham
            btn.Parent = teleportPlayerListFrame
            btn.MouseButton1Click:Connect(function()
                selectedPlayer = player
                targetLabel.Text = "Телепорт до: " .. player.Name
                targetLabel.TextColor3 = Color3.fromRGB(0, 255, 100)
                teleportPlayerListFrame.Visible = false
                playerListVisible = false
                ShowNotification("👤 Вибрано: " .. player.Name, Color3.fromRGB(200, 200, 0))
            end)
            yPos = yPos + 26
        end
    end
    teleportPlayerListFrame.Size = UDim2.new(0, 200, 0, yPos + 10)
end
local function TogglePlayerList()
    playerListVisible = not playerListVisible
    teleportPlayerListFrame.Visible = playerListVisible
    if playerListVisible then UpdateTeleportPlayerList() end
end

-- ========== MMM2 ==========
local mmm2PlayerListFrame = nil
local function ClearPlayerListMMM2()
    if mmm2PlayerListFrame then
        for _, child in ipairs(mmm2PlayerListFrame:GetChildren()) do child:Destroy() end
    end
end
local function UpdatePlayerListMMM2()
    if not mmm2PlayerListFrame or not MMM2Enabled then return end
    ClearPlayerListMMM2()
    local yPos = 0
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then
            local role = GetPlayerRole(player)
            local color = GetRoleColor(role)
            local label = Instance.new("TextLabel")
            label.Size = UDim2.new(1, 0, 0, 20)
            label.Position = UDim2.new(0, 0, 0, yPos)
            label.BackgroundColor3 = color
            label.BackgroundTransparency = 0.7
            label.BorderSizePixel = 0
            label.Text = player.Name .. " (" .. role .. ")"
            label.TextColor3 = Color3.fromRGB(255, 255, 255)
            label.TextSize = 14
            label.TextScaled = true
            label.Font = Enum.Font.Gotham
            label.TextXAlignment = Enum.TextXAlignment.Left
            label.Parent = mmm2PlayerListFrame
            local colorBar = Instance.new("Frame")
            colorBar.Size = UDim2.new(0, 6, 1, 0)
            colorBar.Position = UDim2.new(0, 0, 0, 0)
            colorBar.BackgroundColor3 = color
            colorBar.BorderSizePixel = 0
            colorBar.Parent = label
            yPos = yPos + 22
        end
    end
    mmm2PlayerListFrame.Size = UDim2.new(1, 0, 0, yPos + 10)
end

local function UpdateESPColors()
    if not MMM2Enabled then return end
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then
            local char = player.Character
            if char then
                local hl = char:FindFirstChild("MMM2_ESP")
                if hl then
                    local role = GetPlayerRole(player)
                    hl.FillColor = GetRoleColor(role)
                end
            end
        end
    end
end

local function AddESP(player)
    if player == LocalPlayer or not MMM2Enabled then return end
    local character = player.Character
    if not character or not character.PrimaryPart then return end
    if character:FindFirstChild("MMM2_ESP") then return end
    local role = GetPlayerRole(player)
    local color = GetRoleColor(role)
    local highlight = Instance.new("Highlight")
    highlight.Name = "MMM2_ESP"
    highlight.FillColor = color
    highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
    highlight.FillTransparency = 0.35
    highlight.OutlineTransparency = 0
    highlight.Adornee = character
    highlight.Parent = character
end

local function RemoveESP(player)
    local char = player.Character
    if char then
        local hl = char:FindFirstChild("MMM2_ESP")
        if hl then hl:Destroy() end
    end
end

local function EnableMMM2()
    if MMM2Enabled then return end
    MMM2Enabled = true
    for _, player in ipairs(Players:GetPlayers()) do task.spawn(AddESP, player) end
    local conn1 = Players.PlayerAdded:Connect(function(player)
        player.CharacterAdded:Connect(function()
            task.wait(0.3)
            if MMM2Enabled then AddESP(player) end
        end)
        task.wait(0.3)
        if MMM2Enabled then AddESP(player) end
    end)
    table.insert(espHighlightConnections, conn1)
    local conn2 = Players.PlayerRemoving:Connect(function(player) RemoveESP(player) end)
    table.insert(espHighlightConnections, conn2)
    mmm2UpdateLoop = RunService.Heartbeat:Connect(function()
        UpdateESPColors()
        if MMM2Enabled then UpdatePlayerListMMM2() end
    end)
    mmm2ToggleBtn.Text = "[Укл.] ESP"
    mmm2ToggleBtn.TextColor3 = Color3.fromRGB(0, 255, 100)
    UpdatePlayerListMMM2()
    ShowNotification("🟢 MMM2 ESP ввімкнено", Color3.fromRGB(0, 255, 100))
end

local function DisableMMM2()
    if not MMM2Enabled then return end
    MMM2Enabled = false
    for _, player in ipairs(Players:GetPlayers()) do RemoveESP(player) end
    for _, conn in ipairs(espHighlightConnections) do conn:Disconnect() end
    espHighlightConnections = {}
    if mmm2UpdateLoop then mmm2UpdateLoop:Disconnect(); mmm2UpdateLoop = nil end
    mmm2ToggleBtn.Text = "[Вимк.] ESP"
    mmm2ToggleBtn.TextColor3 = Color3.fromRGB(180, 180, 180)
    ClearPlayerListMMM2()
    ShowNotification("🔴 MMM2 ESP вимкнено", Color3.fromRGB(255, 100, 100))
end

-- ========== КНОПКА СП ==========
local function CreatePlayerListWindow()
    if playerListWindow then
        playerListWindow.Visible = not playerListWindow.Visible
        if playerListWindow.Visible then
            UpdatePlayerListWindow()
            if not playerListUpdateLoop then
                playerListUpdateLoop = RunService.Heartbeat:Connect(function()
                    if playerListWindow and playerListWindow.Visible then UpdatePlayerListWindow() end
                end)
            end
        else
            if playerListUpdateLoop then playerListUpdateLoop:Disconnect(); playerListUpdateLoop = nil end
        end
        return
    end
    playerListWindow = Instance.new("Frame")
    playerListWindow.Size = UDim2.new(0, 300, 0, 400)
    playerListWindow.Position = UDim2.new(0.5, 150, 0.5, -200)
    playerListWindow.BackgroundColor3 = Color3.fromRGB(20, 22, 30)
    playerListWindow.BackgroundTransparency = 0.15
    playerListWindow.BorderSizePixel = 2
    playerListWindow.BorderColor3 = Color3.fromRGB(60, 200, 255)
    playerListWindow.ClipsDescendants = true
    playerListWindow.Visible = true
    playerListWindow.Parent = screenGui
    local corner2 = Instance.new("UICorner")
    corner2.CornerRadius = UDim.new(0, 12)
    corner2.Parent = playerListWindow
    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, 0, 0, 30)
    title.BackgroundColor3 = Color3.fromRGB(30, 35, 50)
    title.BackgroundTransparency = 0.3
    title.BorderSizePixel = 0
    title.Text = "Список гравців (ролі)"
    title.TextColor3 = Color3.fromRGB(200, 220, 255)
    title.TextSize = 18
    title.TextScaled = true
    title.Font = Enum.Font.GothamBold
    title.Parent = playerListWindow
    local closeSP = Instance.new("TextButton")
    closeSP.Size = UDim2.new(0, 30, 0, 30)
    closeSP.Position = UDim2.new(1, -35, 0, 0)
    closeSP.BackgroundColor3 = Color3.fromRGB(80, 40, 40)
    closeSP.BackgroundTransparency = 0.3
    closeSP.BorderSizePixel = 1
    closeSP.BorderColor3 = Color3.fromRGB(255, 80, 80)
    closeSP.Text = "✕"
    closeSP.TextColor3 = Color3.fromRGB(255, 150, 150)
    closeSP.TextSize = 20
    closeSP.Font = Enum.Font.GothamBold
    closeSP.Parent = playerListWindow
    local closeCornerSP = Instance.new("UICorner"); closeCornerSP.CornerRadius = UDim.new(0, 6); closeCornerSP.Parent = closeSP
    closeSP.MouseButton1Click:Connect(function()
        playerListWindow.Visible = false
        if playerListUpdateLoop then playerListUpdateLoop:Disconnect(); playerListUpdateLoop = nil end
    end)
    local listFrame = Instance.new("ScrollingFrame")
    listFrame.Size = UDim2.new(1, -10, 1, -40)
    listFrame.Position = UDim2.new(0, 5, 0, 35)
    listFrame.BackgroundTransparency = 1
    listFrame.BorderSizePixel = 0
    listFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
    listFrame.ScrollBarThickness = 4
    listFrame.Parent = playerListWindow
    playerListWindow.listFrame = listFrame
    UpdatePlayerListWindow()
    playerListUpdateLoop = RunService.Heartbeat:Connect(function()
        if playerListWindow and playerListWindow.Visible then UpdatePlayerListWindow() end
    end)
end

local function UpdatePlayerListWindow()
    if not playerListWindow then return end
    local listFrame = playerListWindow.listFrame
    if not listFrame then return end
    for _, child in ipairs(listFrame:GetChildren()) do child:Destroy() end
    local yPos = 0
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then
            local role = GetPlayerRole(player)
            local color = GetRoleColor(role)
            local label = Instance.new("TextLabel")
            label.Size = UDim2.new(1, 0, 0, 22)
            label.Position = UDim2.new(0, 0, 0, yPos)
            label.BackgroundColor3 = color
            label.BackgroundTransparency = 0.7
            label.BorderSizePixel = 0
            label.Text = player.Name .. " (" .. role .. ")"
            label.TextColor3 = Color3.fromRGB(255, 255, 255)
            label.TextSize = 14
            label.TextScaled = true
            label.Font = Enum.Font.Gotham
            label.TextXAlignment = Enum.TextXAlignment.Left
            label.Parent = listFrame
            local colorBar = Instance.new("Frame")
            colorBar.Size = UDim2.new(0, 6, 1, 0)
            colorBar.Position = UDim2.new(0, 0, 0, 0)
            colorBar.BackgroundColor3 = color
            colorBar.BorderSizePixel = 0
            colorBar.Parent = label
            yPos = yPos + 24
        end
    end
    listFrame.CanvasSize = UDim2.new(0, 0, 0, yPos + 10)
end

-- ========== СТВОРЕННЯ ГОЛОВНОГО GUI ==========
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "MangoCheatsGUI"
screenGui.Parent = LocalPlayer.PlayerGui
screenGui.ResetOnSpawn = false

local mainFrame = Instance.new("Frame")
mainFrame.Size = UDim2.new(0, 350, 0, 620)
mainFrame.Position = UDim2.new(0.1, 0, 0.5, -200)
mainFrame.BackgroundColor3 = Color3.fromRGB(20, 22, 30)
mainFrame.BackgroundTransparency = 0.15
mainFrame.BorderSizePixel = 2
mainFrame.BorderColor3 = Color3.fromRGB(60, 200, 255)
mainFrame.ClipsDescendants = true
mainFrame.Parent = screenGui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 12)
corner.Parent = mainFrame

-- Заголовок
local header = Instance.new("TextLabel")
header.Size = UDim2.new(1, 0, 0, 40)
header.Position = UDim2.new(0, 0, 0, 0)
header.BackgroundColor3 = Color3.fromRGB(30, 35, 50)
header.BackgroundTransparency = 0.3
header.BorderSizePixel = 0
header.Text = "m@ngo cheats"
header.TextColor3 = Color3.fromRGB(120, 220, 255)
header.TextSize = 20
header.TextScaled = true
header.Font = Enum.Font.GothamBold
header.TextXAlignment = Enum.TextXAlignment.Left
header.Parent = mainFrame

-- Кнопки заголовка
local spBtn = Instance.new("TextButton")
spBtn.Size = UDim2.new(0, 40, 0, 30)
spBtn.Position = UDim2.new(1, -105, 0, 5)
spBtn.BackgroundColor3 = Color3.fromRGB(50, 60, 80)
spBtn.BackgroundTransparency = 0.3
spBtn.BorderSizePixel = 1
spBtn.BorderColor3 = Color3.fromRGB(100, 200, 255)
spBtn.Text = "СП"
spBtn.TextColor3 = Color3.fromRGB(200, 220, 255)
spBtn.TextSize = 14
spBtn.TextScaled = true
spBtn.Font = Enum.Font.GothamBold
spBtn.Parent = mainFrame
local spCorner = Instance.new("UICorner"); spCorner.CornerRadius = UDim.new(0, 6); spCorner.Parent = spBtn
spBtn.MouseButton1Click:Connect(CreatePlayerListWindow)

local collapseBtn = Instance.new("TextButton")
collapseBtn.Size = UDim2.new(0, 30, 0, 30)
collapseBtn.Position = UDim2.new(1, -65, 0, 5)
collapseBtn.BackgroundColor3 = Color3.fromRGB(50, 60, 80)
collapseBtn.BackgroundTransparency = 0.3
collapseBtn.BorderSizePixel = 1
collapseBtn.BorderColor3 = Color3.fromRGB(100, 200, 255)
collapseBtn.Text = "−"
collapseBtn.TextColor3 = Color3.fromRGB(200, 220, 255)
collapseBtn.TextSize = 20
collapseBtn.Font = Enum.Font.GothamBold
collapseBtn.Parent = mainFrame
local collapseCorner = Instance.new("UICorner"); collapseCorner.CornerRadius = UDim.new(0, 6); collapseCorner.Parent = collapseBtn

local isCollapsed = false
local fullSize = UDim2.new(0, 350, 0, 620)
local collapsedSize = UDim2.new(0, 350, 0, 40)
collapseBtn.MouseButton1Click:Connect(function()
    isCollapsed = not isCollapsed
    if isCollapsed then
        mainFrame.Size = collapsedSize
        collapseBtn.Text = "+"
        for _, child in ipairs(mainFrame:GetChildren()) do
            if child ~= header and child ~= collapseBtn and child ~= spBtn and child ~= closeBtn then
                child.Visible = false
            end
        end
    else
        mainFrame.Size = fullSize
        collapseBtn.Text = "−"
        for _, child in ipairs(mainFrame:GetChildren()) do
            if child ~= header and child ~= collapseBtn and child ~= spBtn and child ~= closeBtn then
                child.Visible = true
            end
        end
    end
end)

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 30, 0, 30)
closeBtn.Position = UDim2.new(1, -35, 0, 5)
closeBtn.BackgroundColor3 = Color3.fromRGB(80, 40, 40)
closeBtn.BackgroundTransparency = 0.3
closeBtn.BorderSizePixel = 1
closeBtn.BorderColor3 = Color3.fromRGB(255, 80, 80)
closeBtn.Text = "✕"
closeBtn.TextColor3 = Color3.fromRGB(255, 150, 150)
closeBtn.TextSize = 20
closeBtn.Font = Enum.Font.GothamBold
closeBtn.Parent = mainFrame
local closeCorner = Instance.new("UICorner"); closeCorner.CornerRadius = UDim.new(0, 6); closeCorner.Parent = closeBtn

closeBtn.MouseButton1Click:Connect(function()
    if FlyEnabled then StopFly() end
    if NoclipEnabled then DisableNoclip() end
    if AimbotEnabled then DisableAimbot() end
    if InvisibleEnabled then DisableInvisible() end
    if OutlineESPEnabled then DisableOutlineESP() end
    if MMM2Enabled then DisableMMM2() end
    if playerListWindow then playerListWindow:Destroy(); playerListWindow = nil end
    if playerListUpdateLoop then playerListUpdateLoop:Disconnect(); playerListUpdateLoop = nil end
    screenGui:Destroy()
    ShowNotification("❌ m@ngo cheats вимкнено", Color3.fromRGB(255, 80, 80))
end)

-- Ліва панель
local leftPanel = Instance.new("Frame")
leftPanel.Size = UDim2.new(0, 80, 1, -40)
leftPanel.Position = UDim2.new(0, 0, 0, 40)
leftPanel.BackgroundColor3 = Color3.fromRGB(25, 28, 40)
leftPanel.BackgroundTransparency = 0.3
leftPanel.BorderSizePixel = 0
leftPanel.Parent = mainFrame

local mineBtn = Instance.new("TextButton")
mineBtn.Size = UDim2.new(1, -10, 0, 45)
mineBtn.Position = UDim2.new(0, 5, 0, 10)
mineBtn.BackgroundColor3 = Color3.fromRGB(60, 80, 120)
mineBtn.BackgroundTransparency = 0.2
mineBtn.BorderSizePixel = 1
mineBtn.BorderColor3 = Color3.fromRGB(80, 80, 100)
mineBtn.Text = "Mine"
mineBtn.TextColor3 = Color3.fromRGB(200, 220, 255)
mineBtn.TextSize = 16
mineBtn.TextScaled = true
mineBtn.Font = Enum.Font.Gotham
mineBtn.Parent = leftPanel
local mineCorner = Instance.new("UICorner"); mineCorner.CornerRadius = UDim.new(0, 6); mineCorner.Parent = mineBtn

local mmm2TabBtn = Instance.new("TextButton")
mmm2TabBtn.Size = UDim2.new(1, -10, 0, 45)
mmm2TabBtn.Position = UDim2.new(0, 5, 0, 65)
mmm2TabBtn.BackgroundColor3 = Color3.fromRGB(40, 45, 60)
mmm2TabBtn.BackgroundTransparency = 0.2
mmm2TabBtn.BorderSizePixel = 1
mmm2TabBtn.BorderColor3 = Color3.fromRGB(80, 80, 100)
mmm2TabBtn.Text = "MMM2"
mmm2TabBtn.TextColor3 = Color3.fromRGB(180, 180, 180)
mmm2TabBtn.TextSize = 16
mmm2TabBtn.TextScaled = true
mmm2TabBtn.Font = Enum.Font.Gotham
mmm2TabBtn.Parent = leftPanel
local mmm2Corner = Instance.new("UICorner"); mmm2Corner.CornerRadius = UDim.new(0, 6); mmm2Corner.Parent = mmm2TabBtn

local contentContainer = Instance.new("Frame")
contentContainer.Size = UDim2.new(1, -90, 1, -50)
contentContainer.Position = UDim2.new(0, 85, 0, 45)
contentContainer.BackgroundTransparency = 1
contentContainer.Parent = mainFrame

-- ===== ВКЛАДКА "Mine" =====
local mineContent = Instance.new("ScrollingFrame")
mineContent.Size = UDim2.new(1, 0, 1, 0)
mineContent.Position = UDim2.new(0, 0, 0, 0)
mineContent.BackgroundTransparency = 1
mineContent.BorderSizePixel = 0
mineContent.CanvasSize = UDim2.new(0, 0, 0, 530)
mineContent.ScrollBarThickness = 4
mineContent.Parent = contentContainer

local function CreateMineButton(parent, text, yPos)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, -10, 0, 28)
    btn.Position = UDim2.new(0, 5, 0, yPos)
    btn.BackgroundColor3 = Color3.fromRGB(35, 40, 55)
    btn.BackgroundTransparency = 0.4
    btn.BorderSizePixel = 1
    btn.BorderColor3 = Color3.fromRGB(80, 80, 100)
    btn.Text = text
    btn.TextColor3 = Color3.fromRGB(180, 180, 180)
    btn.TextSize = 14
    btn.TextScaled = true
    btn.Font = Enum.Font.Gotham
    btn.TextXAlignment = Enum.TextXAlignment.Left
    btn.Parent = parent
    local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 6); c.Parent = btn
    return btn
end

local flyBtn = CreateMineButton(mineContent, "[Вимк.] Політ", 5)
local noclipBtn = CreateMineButton(mineContent, "[Вимк.] Noclip", 37)
local aimbotBtn = CreateMineButton(mineContent, "[Вимк.] Aimbot", 69)
local invisibleBtn = CreateMineButton(mineContent, "[Вимк.] Невидимий", 101)
local outlineBtn = CreateMineButton(mineContent, "[Вимк.] Контури", 133)

-- Вибір цілі
local aimRow = Instance.new("Frame")
aimRow.Size = UDim2.new(1, -10, 0, 28)
aimRow.Position = UDim2.new(0, 5, 0, 165)
aimRow.BackgroundTransparency = 1
aimRow.Parent = mineContent
local aimLabel = Instance.new("TextLabel"); aimLabel.Size = UDim2.new(0.25, 0, 1, 0); aimLabel.BackgroundTransparency = 1; aimLabel.Text = "Ціль:"; aimLabel.TextColor3 = Color3.fromRGB(200,200,200); aimLabel.TextSize = 14; aimLabel.TextScaled = true; aimLabel.Font = Enum.Font.Gotham; aimLabel.TextXAlignment = Enum.TextXAlignment.Left; aimLabel.Parent = aimRow
local headBtn = Instance.new("TextButton"); headBtn.Size = UDim2.new(0.30, 0, 1, 0); headBtn.Position = UDim2.new(0.30, 0, 0, 0); headBtn.BackgroundColor3 = Color3.fromRGB(60,80,120); headBtn.BackgroundTransparency = 0.2; headBtn.BorderSizePixel = 1; headBtn.BorderColor3 = Color3.fromRGB(80,80,100); headBtn.Text = "Голова"; headBtn.TextColor3 = Color3.fromRGB(0,255,100); headBtn.TextSize = 13; headBtn.TextScaled = true; headBtn.Font = Enum.Font.Gotham; headBtn.Parent = aimRow
local torsoBtn = Instance.new("TextButton"); torsoBtn.Size = UDim2.new(0.30, 0, 1, 0); torsoBtn.Position = UDim2.new(0.65, 0, 0, 0); torsoBtn.BackgroundColor3 = Color3.fromRGB(40,45,60); torsoBtn.BackgroundTransparency = 0.2; torsoBtn.BorderSizePixel = 1; torsoBtn.BorderColor3 = Color3.fromRGB(80,80,100); torsoBtn.Text = "Тіло"; torsoBtn.TextColor3 = Color3.fromRGB(255,255,255); torsoBtn.TextSize = 13; torsoBtn.TextScaled = true; torsoBtn.Font = Enum.Font.Gotham; torsoBtn.Parent = aimRow
local function SetAimPart(partName)
    aimPartName = partName
    headBtn.BackgroundColor3 = Color3.fromRGB(40,45,60); headBtn.TextColor3 = Color3.fromRGB(255,255,255)
    torsoBtn.BackgroundColor3 = Color3.fromRGB(40,45,60); torsoBtn.TextColor3 = Color3.fromRGB(255,255,255)
    if partName == "Head" then headBtn.BackgroundColor3 = Color3.fromRGB(60,80,120); headBtn.TextColor3 = Color3.fromRGB(0,255,100)
    elseif partName == "HumanoidRootPart" then torsoBtn.BackgroundColor3 = Color3.fromRGB(60,80,120); torsoBtn.TextColor3 = Color3.fromRGB(0,255,100) end
end
headBtn.MouseButton1Click:Connect(function() SetAimPart("Head") end)
torsoBtn.MouseButton1Click:Connect(function() SetAimPart("HumanoidRootPart") end)
SetAimPart("Head")

-- Телепорт до гравця
local teleportRow = Instance.new("Frame")
teleportRow.Size = UDim2.new(1, -10, 0, 28)
teleportRow.Position = UDim2.new(0, 5, 0, 197)
teleportRow.BackgroundTransparency = 1
teleportRow.Parent = mineContent
local targetLabel = Instance.new("TextLabel"); targetLabel.Size = UDim2.new(0.50,0,1,0); targetLabel.BackgroundTransparency = 1; targetLabel.Text = "Телепорт: не вибрано"; targetLabel.TextColor3 = Color3.fromRGB(200,200,200); targetLabel.TextSize = 12; targetLabel.TextScaled = true; targetLabel.Font = Enum.Font.Gotham; targetLabel.TextXAlignment = Enum.TextXAlignment.Left; targetLabel.Parent = teleportRow
local selectBtn = Instance.new("TextButton"); selectBtn.Size = UDim2.new(0.20,0,1,0); selectBtn.Position = UDim2.new(0.52,0,0,0); selectBtn.BackgroundColor3 = Color3.fromRGB(50,60,80); selectBtn.BackgroundTransparency = 0.2; selectBtn.BorderSizePixel = 1; selectBtn.BorderColor3 = Color3.fromRGB(80,80,100); selectBtn.Text = "Вибрати"; selectBtn.TextColor3 = Color3.fromRGB(150,220,255); selectBtn.TextSize = 13; selectBtn.TextScaled = true; selectBtn.Font = Enum.Font.GothamBold; selectBtn.Parent = teleportRow
local teleportBtn = Instance.new("TextButton"); teleportBtn.Size = UDim2.new(0.20,0,1,0); teleportBtn.Position = UDim2.new(0.76,0,0,0); teleportBtn.BackgroundColor3 = Color3.fromRGB(80,50,50); teleportBtn.BackgroundTransparency = 0.2; teleportBtn.BorderSizePixel = 1; teleportBtn.BorderColor3 = Color3.fromRGB(200,80,80); teleportBtn.Text = "Тел."; teleportBtn.TextColor3 = Color3.fromRGB(255,150,150); teleportBtn.TextSize = 13; teleportBtn.TextScaled = true; teleportBtn.Font = Enum.Font.GothamBold; teleportBtn.Parent = teleportRow

teleportPlayerListFrame = Instance.new("Frame")
teleportPlayerListFrame.Size = UDim2.new(0, 200, 0, 100)
teleportPlayerListFrame.Position = UDim2.new(0.3, 0, 0.5, 0)
teleportPlayerListFrame.BackgroundColor3 = Color3.fromRGB(20,22,30)
teleportPlayerListFrame.BackgroundTransparency = 0.3
teleportPlayerListFrame.BorderSizePixel = 2
teleportPlayerListFrame.BorderColor3 = Color3.fromRGB(60,200,255)
teleportPlayerListFrame.ClipsDescendants = true
teleportPlayerListFrame.Visible = false
teleportPlayerListFrame.Parent = screenGui
local listCorner = Instance.new("UICorner"); listCorner.CornerRadius = UDim.new(0,8); listCorner.Parent = teleportPlayerListFrame

local teleportStatus = Instance.new("TextLabel")
teleportStatus.Size = UDim2.new(1, -20, 0, 20)
teleportStatus.Position = UDim2.new(0, 5, 0, 229)
teleportStatus.BackgroundTransparency = 1
teleportStatus.Text = ""
teleportStatus.TextColor3 = Color3.fromRGB(200,200,200)
teleportStatus.TextSize = 14
teleportStatus.Font = Enum.Font.Gotham
teleportStatus.TextXAlignment = Enum.TextXAlignment.Center
teleportStatus.Parent = mineContent

-- Швидкість
local function CreateSpeedRow(parent, yPos, labelText, placeholder, setFunction)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, -10, 0, 28)
    row.Position = UDim2.new(0, 5, 0, yPos)
    row.BackgroundTransparency = 1
    row.Parent = parent
    local label = Instance.new("TextLabel"); label.Size = UDim2.new(0.35,0,1,0); label.BackgroundTransparency = 1; label.Text = labelText; label.TextColor3 = Color3.fromRGB(200,200,200); label.TextSize = 14; label.TextScaled = true; label.Font = Enum.Font.Gotham; label.TextXAlignment = Enum.TextXAlignment.Left; label.Parent = row
    local box = Instance.new("TextBox"); box.Size = UDim2.new(0.40,0,1,0); box.Position = UDim2.new(0.35,0,0,0); box.BackgroundColor3 = Color3.fromRGB(40,45,60); box.BackgroundTransparency = 0.2; box.BorderSizePixel = 1; box.BorderColor3 = Color3.fromRGB(80,80,100); box.PlaceholderText = placeholder; box.PlaceholderColor3 = Color3.fromRGB(150,150,150); box.Text = ""; box.TextColor3 = Color3.fromRGB(255,255,255); box.TextSize = 14; box.Font = Enum.Font.Gotham; box.TextXAlignment = Enum.TextXAlignment.Center; box.Parent = row
    local boxCorner = Instance.new("UICorner"); boxCorner.CornerRadius = UDim.new(0,6); boxCorner.Parent = box
    local applyBtn = Instance.new("TextButton"); applyBtn.Size = UDim2.new(0.22,0,1,0); applyBtn.Position = UDim2.new(0.78,0,0,0); applyBtn.BackgroundColor3 = Color3.fromRGB(50,60,80); applyBtn.BackgroundTransparency = 0.2; applyBtn.BorderSizePixel = 1; applyBtn.BorderColor3 = Color3.fromRGB(80,80,100); applyBtn.Text = "Вст."; applyBtn.TextColor3 = Color3.fromRGB(150,220,255); applyBtn.TextSize = 14; applyBtn.TextScaled = true; applyBtn.Font = Enum.Font.GothamBold; applyBtn.Parent = row
    local btnCorner = Instance.new("UICorner"); btnCorner.CornerRadius = UDim.new(0,6); btnCorner.Parent = applyBtn
    applyBtn.MouseButton1Click:Connect(function() setFunction(box.Text); box.Text = "" end)
    box.FocusLost:Connect(function(enter) if enter then setFunction(box.Text); box.Text = "" end end)
    return box
end
local walkSpeedBox = CreateSpeedRow(mineContent, 257, "Ходьба:", "16", SetWalkSpeed)
local flySpeedBox = CreateSpeedRow(mineContent, 289, "Політ:", "50", SetFlySpeed)

-- ===== ВКЛАДКА "MMM2" =====
local mmm2Content = Instance.new("Frame")
mmm2Content.Size = UDim2.new(1, 0, 1, 0)
mmm2Content.Position = UDim2.new(0, 0, 0, 0)
mmm2Content.BackgroundTransparency = 1
mmm2Content.Visible = false
mmm2Content.Parent = contentContainer

local mmm2Title = Instance.new("TextLabel")
mmm2Title.Size = UDim2.new(1, 0, 0, 25)
mmm2Title.Position = UDim2.new(0, 0, 0, 0)
mmm2Title.BackgroundTransparency = 1
mmm2Title.Text = "MMM2 – Ролі гравців"
mmm2Title.TextColor3 = Color3.fromRGB(200, 220, 255)
mmm2Title.TextSize = 16
mmm2Title.TextScaled = true
mmm2Title.Font = Enum.Font.GothamBold
mmm2Title.TextXAlignment = Enum.TextXAlignment.Left
mmm2Title.Parent = mmm2Content

local mmm2ToggleBtn = Instance.new("TextButton")
mmm2ToggleBtn.Size = UDim2.new(0.5, 0, 0, 30)
mmm2ToggleBtn.Position = UDim2.new(0, 0, 0, 28)
mmm2ToggleBtn.BackgroundColor3 = Color3.fromRGB(40, 45, 60)
mmm2ToggleBtn.BackgroundTransparency = 0.2
mmm2ToggleBtn.BorderSizePixel = 1
mmm2ToggleBtn.BorderColor3 = Color3.fromRGB(80, 80, 100)
mmm2ToggleBtn.Text = "[Вимк.] ESP"
mmm2ToggleBtn.TextColor3 = Color3.fromRGB(180, 180, 180)
mmm2ToggleBtn.TextSize = 14
mmm2ToggleBtn.TextScaled = true
mmm2ToggleBtn.Font = Enum.Font.Gotham
mmm2ToggleBtn.Parent = mmm2Content
local togCorner = Instance.new("UICorner"); togCorner.CornerRadius = UDim.new(0, 6); togCorner.Parent = mmm2ToggleBtn

mmm2ToggleBtn.MouseButton1Click:Connect(function()
    if MMM2Enabled then DisableMMM2() else EnableMMM2() end
end)

-- Кнопка Shot Murder
local shotBtnMMM2 = Instance.new("TextButton")
shotBtnMMM2.Size = UDim2.new(0.5, 0, 0, 30)
shotBtnMMM2.Position = UDim2.new(0, 0, 0, 62)
shotBtnMMM2.BackgroundColor3 = Color3.fromRGB(40, 45, 60)
shotBtnMMM2.BackgroundTransparency = 0.2
shotBtnMMM2.BorderSizePixel = 1
shotBtnMMM2.BorderColor3 = Color3.fromRGB(80, 80, 100)
shotBtnMMM2.Text = "🔫 Shot Murder"
shotBtnMMM2.TextColor3 = Color3.fromRGB(255, 200, 100)
shotBtnMMM2.TextSize = 14
shotBtnMMM2.TextScaled = true
shotBtnMMM2.Font = Enum.Font.Gotham
shotBtnMMM2.Parent = mmm2Content
local shotCorner = Instance.new("UICorner"); shotCorner.CornerRadius = UDim.new(0, 6); shotCorner.Parent = shotBtnMMM2
shotBtnMMM2.MouseButton1Click:Connect(ShotMurderNoCam)

-- Кнопка Teleport gun
local mmm2GunBtn = Instance.new("TextButton")
mmm2GunBtn.Size = UDim2.new(0.5, 0, 0, 30)
mmm2GunBtn.Position = UDim2.new(0.5, 0, 0, 62)
mmm2GunBtn.BackgroundColor3 = Color3.fromRGB(40, 45, 60)
mmm2GunBtn.BackgroundTransparency = 0.2
mmm2GunBtn.BorderSizePixel = 1
mmm2GunBtn.BorderColor3 = Color3.fromRGB(80, 80, 100)
mmm2GunBtn.Text = "📦 Teleport gun"
mmm2GunBtn.TextColor3 = Color3.fromRGB(100, 200, 255)
mmm2GunBtn.TextSize = 14
mmm2GunBtn.TextScaled = true
mmm2GunBtn.Font = Enum.Font.Gotham
mmm2GunBtn.Parent = mmm2Content
local gunCorner = Instance.new("UICorner"); gunCorner.CornerRadius = UDim.new(0, 6); gunCorner.Parent = mmm2GunBtn
mmm2GunBtn.MouseButton1Click:Connect(TeleportToDroppedGun)

-- Список гравців
mmm2PlayerListFrame = Instance.new("ScrollingFrame")
mmm2PlayerListFrame.Size = UDim2.new(1, 0, 1, -100)
mmm2PlayerListFrame.Position = UDim2.new(0, 0, 0, 100)
mmm2PlayerListFrame.BackgroundTransparency = 1
mmm2PlayerListFrame.BorderSizePixel = 0
mmm2PlayerListFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
mmm2PlayerListFrame.ScrollBarThickness = 4
mmm2PlayerListFrame.Parent = mmm2Content

-- ========== ОБРОБНИКИ ПЕРЕКЛЮЧЕННЯ ВКЛАДОК ==========
local function SwitchToMine()
    mineContent.Visible = true
    mmm2Content.Visible = false
    mineBtn.BackgroundColor3 = Color3.fromRGB(60, 80, 120)
    mineBtn.TextColor3 = Color3.fromRGB(200, 220, 255)
    mmm2TabBtn.BackgroundColor3 = Color3.fromRGB(40, 45, 60)
    mmm2TabBtn.TextColor3 = Color3.fromRGB(180, 180, 180)
end
local function SwitchToMMM2()
    mineContent.Visible = false
    mmm2Content.Visible = true
    mmm2TabBtn.BackgroundColor3 = Color3.fromRGB(60, 80, 120)
    mmm2TabBtn.TextColor3 = Color3.fromRGB(200, 220, 255)
    mineBtn.BackgroundColor3 = Color3.fromRGB(40, 45, 60)
    mineBtn.TextColor3 = Color3.fromRGB(180, 180, 180)
    if MMM2Enabled then UpdatePlayerListMMM2() end
end

mineBtn.MouseButton1Click:Connect(SwitchToMine)
mmm2TabBtn.MouseButton1Click:Connect(SwitchToMMM2)

-- ========== ОБРОБНИКИ КНОПОК (Mine) ==========
flyBtn.MouseButton1Click:Connect(function() if FlyEnabled then StopFly() else StartFly() end end)
noclipBtn.MouseButton1Click:Connect(function() if NoclipEnabled then DisableNoclip() else EnableNoclip() end end)
aimbotBtn.MouseButton1Click:Connect(function() if AimbotEnabled then DisableAimbot() else EnableAimbot() end end)
invisibleBtn.MouseButton1Click:Connect(function() if InvisibleEnabled then DisableInvisible() else EnableInvisible() end end)
outlineBtn.MouseButton1Click:Connect(function() if OutlineESPEnabled then DisableOutlineESP() else EnableOutlineESP() end end)
selectBtn.MouseButton1Click:Connect(TogglePlayerList)
teleportBtn.MouseButton1Click:Connect(TeleportToSelected)

Players.PlayerAdded:Connect(function() if playerListVisible then UpdateTeleportPlayerList() end end)
Players.PlayerRemoving:Connect(function() if playerListVisible then UpdateTeleportPlayerList() end end)

-- ========== СТРІЛКИ ДЛЯ ПОЛЬОТУ ==========
local buttonUp = Instance.new("TextButton")
buttonUp.Size = UDim2.new(0, 80, 0, 50)
buttonUp.Position = UDim2.new(0.78, 0, 0.73, 0)
buttonUp.AnchorPoint = Vector2.new(0.5, 0.5)
buttonUp.BackgroundColor3 = Color3.fromRGB(25, 30, 45)
buttonUp.BackgroundTransparency = 0.15
buttonUp.BorderSizePixel = 2
buttonUp.BorderColor3 = Color3.fromRGB(60, 200, 255)
buttonUp.Text = "▲"
buttonUp.TextColor3 = Color3.fromRGB(150, 220, 255)
buttonUp.TextSize = 28
buttonUp.TextScaled = true
buttonUp.Font = Enum.Font.GothamBold
buttonUp.Parent = screenGui
local upCorner = Instance.new("UICorner"); upCorner.CornerRadius = UDim.new(0, 10); upCorner.Parent = buttonUp

local buttonDown = Instance.new("TextButton")
buttonDown.Size = UDim2.new(0, 80, 0, 50)
buttonDown.Position = UDim2.new(0.78, 0, 0.84, 0)
buttonDown.AnchorPoint = Vector2.new(0.5, 0.5)
buttonDown.BackgroundColor3 = Color3.fromRGB(25, 30, 45)
buttonDown.BackgroundTransparency = 0.15
buttonDown.BorderSizePixel = 2
buttonDown.BorderColor3 = Color3.fromRGB(60, 200, 255)
buttonDown.Text = "▼"
buttonDown.TextColor3 = Color3.fromRGB(150, 220, 255)
buttonDown.TextSize = 28
buttonDown.TextScaled = true
buttonDown.Font = Enum.Font.GothamBold
buttonDown.Parent = screenGui
local downCorner = Instance.new("UICorner"); downCorner.CornerRadius = UDim.new(0, 10); downCorner.Parent = buttonDown

buttonUp.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch then upHeld = true end
end)
buttonUp.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch then upHeld = false end
end)
buttonDown.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch then downHeld = true end
end)
buttonDown.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch then downHeld = false end
end)

-- ========== ПЕРЕТЯГУВАННЯ ==========
local dragData = { dragging = false, offsetX = 0, offsetY = 0 }
header.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch then
        dragData.dragging = true
        local pos = input.Position
        dragData.offsetX = pos.X - mainFrame.AbsolutePosition.X
        dragData.offsetY = pos.Y - mainFrame.AbsolutePosition.Y
    end
end)
header.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch then
        dragData.dragging = false
    end
end)
UserInputService.InputChanged:Connect(function(input)
    if dragData.dragging and input.UserInputType == Enum.UserInputType.Touch then
        local pos = input.Position
        if pos then
            mainFrame.Position = UDim2.new(0, pos.X - dragData.offsetX, 0, pos.Y - dragData.offsetY)
        end
    end
end)

-- ========== АВТОЗАСТОСУВАННЯ ==========
ApplyWalkSpeedOnRespawn()

print("✅ m@ngo cheats (без автошота та центральної кнопки) активовано!")
print("🔫 Aimbot працює нормально.")
print("📌 У вкладці MMM2: ESP, Shot Murder (без руху камери), Teleport to gun.")
