-- 加载 WindUI 库（请确保网络畅通）
local WindUI = loadstring(game:HttpGet("https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"))()

-- 创建主窗口
local Window = WindUI:CreateWindow({
    Title = "辅助工具",
    Icon = "crosshair",
    Author = "自瞄 · 绘制 · 飞行",
    Folder = "AimAssist",
    Size = UDim2.fromOffset(480, 400),
    Theme = "Dark",
    SideBarWidth = 160,
})

-- ==================== 全局变量 ====================
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Camera = workspace.CurrentCamera
local LocalPlayer = Players.LocalPlayer
local Character = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
local Humanoid = Character:WaitForChild("Humanoid")
local RootPart = Character:WaitForChild("HumanoidRootPart")

-- 功能开关
local aimbotEnabled = false
local espEnabled = false
local flyEnabled = false

-- 飞行速度
local FLY_SPEED = 50

-- 存储绘制的对象
local espObjects = {}

-- ==================== 自瞄核心 ====================
-- 获取最近的敌人
local function getClosestEnemy()
    local closest, minDist = nil, math.huge
    local playerPos = RootPart.Position
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer and player.Character and player.Character:FindFirstChild("HumanoidRootPart") then
            local enemyPos = player.Character.HumanoidRootPart.Position
            local dist = (enemyPos - playerPos).Magnitude
            if dist < minDist then
                minDist = dist
                closest = player
            end
        end
    end
    return closest
end

-- 自瞄更新（每帧执行）
RunService.Heartbeat:Connect(function()
    if not aimbotEnabled then return end
    local target = getClosestEnemy()
    if target and target.Character and target.Character:FindFirstChild("Head") then
        local headPos = target.Character.Head.Position
        -- 将相机视角对准目标头部
        local newCF = CFrame.new(Camera.CFrame.Position, headPos)
        Camera.CFrame = newCF
    end
end)

-- ==================== ESP 绘制 ====================
local function createESP()
    -- 清除旧的绘制
    for _, obj in ipairs(espObjects) do
        obj:Remove()
    end
    espObjects = {}

    if not espEnabled then return end

    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer and player.Character and player.Character:FindFirstChild("HumanoidRootPart") then
            local root = player.Character.HumanoidRootPart
            local head = player.Character:FindFirstChild("Head")
            if root and head then
                -- 方框
                local box = Drawing.new("Box")
                box.Thickness = 2
                box.Color = Color3.fromRGB(255, 50, 50)
                box.Transparency = 0.8
                box.Filled = false

                -- 血条背景
                local healthBg = Drawing.new("Box")
                healthBg.Thickness = 1
                healthBg.Color = Color3.fromRGB(0, 0, 0)
                healthBg.Transparency = 0.5
                healthBg.Filled = true

                -- 血条
                local healthBar = Drawing.new("Box")
                healthBar.Thickness = 0
                healthBar.Color = Color3.fromRGB(0, 255, 0)
                healthBar.Transparency = 0.7
                healthBar.Filled = true

                -- 名字文本
                local nameTag = Drawing.new("Text")
                nameTag.Color = Color3.fromRGB(255, 255, 255)
                nameTag.Size = 14
                nameTag.Center = true
                nameTag.Outline = true
                nameTag.OutlineColor = Color3.fromRGB(0, 0, 0)

                espObjects[#espObjects+1] = box
                espObjects[#espObjects+1] = healthBg
                espObjects[#espObjects+1] = healthBar
                espObjects[#espObjects+1] = nameTag

                -- 更新绘制位置（通过绑定到渲染循环）
                local connection
                connection = RunService.RenderStepped:Connect(function()
                    if not espEnabled or not player.Character or not player.Character:FindFirstChild("HumanoidRootPart") then
                        -- 如果玩家消失或关闭ESP，移除并断开连接
                        for _, obj in ipairs({box, healthBg, healthBar, nameTag}) do
                            obj:Remove()
                        end
                        connection:Disconnect()
                        return
                    end
                    local pos, onScreen = Camera:WorldToScreenPoint(root.Position)
                    if not onScreen then
                        box.Visible = false
                        healthBg.Visible = false
                        healthBar.Visible = false
                        nameTag.Visible = false
                        return
                    end
                    box.Visible = true
                    healthBg.Visible = true
                    healthBar.Visible = true
                    nameTag.Visible = true

                    -- 计算方框大小（根据距离）
                    local dist = (root.Position - Camera.CFrame.Position).Magnitude
                    local scale = math.clamp(200 / dist, 1, 10)
                    local width = 2.5 * scale
                    local height = 5 * scale

                    -- 头部位置用于高度参考
                    local headPos, _ = Camera:WorldToScreenPoint(head.Position)
                    local footPos, _ = Camera:WorldToScreenPoint(root.Position - Vector3.new(0, 3, 0))
                    local topY = headPos.Y
                    local bottomY = footPos.Y
                    local centerX = pos.X

                    -- 方框
                    box.Size = Vector2.new(width * 2, bottomY - topY)
                    box.Position = Vector2.new(centerX - width, topY)

                    -- 血条背景和血条（在方框下方）
                    local health = player.Character.Humanoid.Health
                    local maxHealth = player.Character.Humanoid.MaxHealth
                    local healthPercent = math.clamp(health / maxHealth, 0, 1)
                    local barWidth = width * 2
                    local barHeight = 4
                    local barX = centerX - barWidth / 2
                    local barY = bottomY + 2

                    healthBg.Size = Vector2.new(barWidth, barHeight)
                    healthBg.Position = Vector2.new(barX, barY)

                    healthBar.Size = Vector2.new(barWidth * healthPercent, barHeight)
                    healthBar.Position = Vector2.new(barX, barY)
                    healthBar.Color = Color3.fromRGB(255 * (1 - healthPercent), 255 * healthPercent, 0)

                    -- 名字
                    nameTag.Position = Vector2.new(centerX, topY - 20)
                    nameTag.Text = player.Name
                end)

                -- 将连接存储以便清理（可选）
                table.insert(espObjects, connection)
            end
        end
    end
end

-- 监听ESP开关
local espToggle
local function refreshESP()
    if espToggle then
        if espEnabled then
            createESP()
        else
            -- 清除所有绘制
            for _, obj in ipairs(espObjects) do
                if obj.Remove then obj:Remove() end
            end
            espObjects = {}
        end
    end
end

-- ==================== 飞行核心 ====================
local flyBodyVelocity = nil
local flyGyro = nil

local function startFly()
    if not Character or not Humanoid or not RootPart then return end
    -- 禁用重力
    Humanoid.PlatformStand = true
    -- 创建控制速度的BodyVelocity
    flyBodyVelocity = Instance.new("BodyVelocity")
    flyBodyVelocity.MaxForce = Vector3.new(1, 1, 1) * 1e6
    flyBodyVelocity.Velocity = Vector3.new(0, 0, 0)
    flyBodyVelocity.Parent = RootPart

    -- 创建陀螺仪保持姿态
    flyGyro = Instance.new("BodyGyro")
    flyGyro.MaxTorque = Vector3.new(1, 1, 1) * 1e6
    flyGyro.CFrame = RootPart.CFrame
    flyGyro.Parent = RootPart

    -- 监听WASD和上下箭头（通过UserInputService）
    local moveVector = Vector3.new(0, 0, 0)
    local function onInput(input, processed)
        if processed then return end
        if input.UserInputType == Enum.UserInputType.Keyboard then
            local key = input.KeyCode
            if key == Enum.KeyCode.W then moveVector = moveVector + Vector3.new(0, 0, -1) end
            if key == Enum.KeyCode.S then moveVector = moveVector + Vector3.new(0, 0, 1) end
            if key == Enum.KeyCode.A then moveVector = moveVector + Vector3.new(-1, 0, 0) end
            if key == Enum.KeyCode.D then moveVector = moveVector + Vector3.new(1, 0, 0) end
            -- 上下控制键（也可用按钮触发，此处同时支持键盘）
            if key == Enum.KeyCode.Space then moveVector = moveVector + Vector3.new(0, 1, 0) end
            if key == Enum.KeyCode.LeftShift then moveVector = moveVector + Vector3.new(0, -1, 0) end
        end
    end
    local function onInputEnded(input)
        if input.UserInputType == Enum.UserInputType.Keyboard then
            local key = input.KeyCode
            if key == Enum.KeyCode.W then moveVector = moveVector - Vector3.new(0, 0, -1) end
            if key == Enum.KeyCode.S then moveVector = moveVector - Vector3.new(0, 0, 1) end
            if key == Enum.KeyCode.A then moveVector = moveVector - Vector3.new(-1, 0, 0) end
            if key == Enum.KeyCode.D then moveVector = moveVector - Vector3.new(1, 0, 0) end
            if key == Enum.KeyCode.Space then moveVector = moveVector - Vector3.new(0, 1, 0) end
            if key == Enum.KeyCode.LeftShift then moveVector = moveVector - Vector3.new(0, -1, 0) end
        end
    end

    UserInputService.InputBegan:Connect(onInput)
    UserInputService.InputEnded:Connect(onInputEnded)

    -- 每帧更新速度
    local flyConnection = RunService.Heartbeat:Connect(function(delta)
        if not flyEnabled then
            flyConnection:Disconnect()
            return
        end
        if not RootPart or not flyBodyVelocity then return end
        -- 计算方向（相对相机）
        local forward = Camera.CFrame.LookVector * Vector3.new(1, 0, 1)
        local right = Camera.CFrame.RightVector * Vector3.new(1, 0, 1)
        local up = Vector3.new(0, 1, 0)

        local moveDir = (forward * moveVector.Z + right * moveVector.X + up * moveVector.Y).Unit
        if moveDir.Magnitude > 0 then
            flyBodyVelocity.Velocity = moveDir * FLY_SPEED
        else
            flyBodyVelocity.Velocity = Vector3.new(0, 0, 0)
        end
        -- 更新陀螺仪
        flyGyro.CFrame = Camera.CFrame
    end)
end

local function stopFly()
    if Humanoid then Humanoid.PlatformStand = false end
    if flyBodyVelocity then flyBodyVelocity:Destroy() end
    if flyGyro then flyGyro:Destroy() end
    flyBodyVelocity = nil
    flyGyro = nil
end

-- ==================== WindUI 界面构建 ====================

-- 标签页：自瞄
local AimTab = Window:Tab({ Title = "自瞄", Icon = "target" })
AimTab:Toggle({
    Title = "启用自瞄",
    Desc = "自动锁定最近的敌人",
    Value = false,
    Callback = function(state)
        aimbotEnabled = state
    end
})

-- 标签页：绘制
local EspTab = Window:Tab({ Title = "绘制", Icon = "eye" })
espToggle = EspTab:Toggle({
    Title = "启用ESP",
    Desc = "显示敌人位置、血量与名称",
    Value = false,
    Callback = function(state)
        espEnabled = state
        refreshESP()
    end
})

-- 标签页：飞行
local FlyTab = Window:Tab({ Title = "飞行", Icon = "plane" })
FlyTab:Toggle({
    Title = "启用飞行",
    Desc = "自由飞行，WASD移动，空格上升，Shift下降",
    Value = false,
    Callback = function(state)
        flyEnabled = state
        if state then
            startFly()
        else
            stopFly()
        end
    end
})

-- 添加上升和下降按钮（方便移动端或额外控制）
FlyTab:Section({ Title = "高度控制" })
FlyTab:Button({
    Title = "上升",
    Icon = "chevron-up",
    Callback = function()
        if flyEnabled and RootPart then
            RootPart.Position = RootPart.Position + Vector3.new(0, 10, 0)
        end
    end
})
FlyTab:Button({
    Title = "下降",
    Icon = "chevron-down",
    Callback = function()
        if flyEnabled and RootPart then
            RootPart.Position = RootPart.Position - Vector3.new(0, 10, 0)
        end
    end
})

-- 设置飞行速度滑块
FlyTab:Slider({
    Title = "飞行速度",
    Value = { Min = 10, Max = 200, Default = 50 },
    Callback = function(value)
        FLY_SPEED = value
    end
})

-- 窗口打开快捷键（可选）
Window:SetToggleKey(Enum.KeyCode.Insert)

-- ==================== 初始化 ====================
-- 确保角色存在
LocalPlayer.CharacterAdded:Connect(function(newChar)
    Character = newChar
    Humanoid = newChar:WaitForChild("Humanoid")
    RootPart = newChar:WaitForChild("HumanoidRootPart")
    -- 如果飞行开启，重新启动
    if flyEnabled then
        stopFly()
        startFly()
    end
end)

-- 清理绘制连接
local function cleanESPConnections()
    for _, obj in ipairs(espObjects) do
        if obj and obj.Disconnect then obj:Disconnect() end
        if obj and obj.Remove then obj:Remove() end
    end
    espObjects = {}
end

-- 窗口关闭时清理
Window:OnClose(function()
    cleanESPConnections()
    stopFly()
end)

print("脚本已加载！按 Insert 键打开界面。")