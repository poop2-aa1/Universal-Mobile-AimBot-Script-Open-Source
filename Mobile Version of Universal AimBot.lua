-- Secret Service Protection (FIXED: NO ESP THROUGH WALLS)
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
local Camera = workspace.CurrentCamera

-- Protection Configuration
local ProtectionSettings = {
    Enabled = true,
    FOV = 80,
    Smoothness = 0.15,
    HardAim = false,
    TargetPart = "Head",
    WallCheck = true,
    ShowFOV = true,
    ShowHealthBars = true,
}

local GuiOpen = false
local HealthBarStorage = {}

----------------------------------------------------------------
-- UI CONSTRUCTION
----------------------------------------------------------------

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "SecretServiceUI"
ScreenGui.ResetOnSpawn = false
-- Keep the ScreenGui in viewport space: GUI offsets then use the same pixels
-- as Camera:WorldToViewportPoint, so the FOV circle, the aim origin and the
-- target search all line up on every device (including top-bar insets).
ScreenGui.IgnoreGuiInset = false
ScreenGui.Parent = PlayerGui

local OpenButton = Instance.new("TextButton")
OpenButton.Name = "OpenButton"
OpenButton.AnchorPoint = Vector2.new(1, 1)
OpenButton.Size = UDim2.new(0, 140, 0, 50)
OpenButton.Position = UDim2.new(1, -20, 1, -20)
OpenButton.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
OpenButton.TextColor3 = Color3.fromRGB(255, 255, 255)
OpenButton.Text = "Open Menu"
OpenButton.Font = Enum.Font.GothamBold
OpenButton.TextSize = 14
OpenButton.ZIndex = 10
OpenButton.Parent = ScreenGui
Instance.new("UICorner", OpenButton).CornerRadius = UDim.new(0, 8)

local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.Size = UDim2.new(0, 320, 0, 420)
MainFrame.Position = UDim2.new(0.5, -160, 0.5, -210)
MainFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
MainFrame.Visible = false
MainFrame.Parent = ScreenGui
Instance.new("UICorner", MainFrame).CornerRadius = UDim.new(0, 10)

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -40, 0, 40)
Title.Position = UDim2.new(0, 15, 0, 0)
Title.BackgroundTransparency = 1
Title.Text = "Secret Service Protection"
Title.TextColor3 = Color3.fromRGB(255, 255, 255)
Title.TextSize = 16
Title.Font = Enum.Font.GothamBold
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Parent = MainFrame

local CloseButton = Instance.new("TextButton")
CloseButton.Size = UDim2.new(0, 30, 0, 30)
CloseButton.Position = UDim2.new(1, -35, 0, 5)
CloseButton.BackgroundColor3 = Color3.fromRGB(170, 50, 50)
CloseButton.Text = "X"
CloseButton.TextColor3 = Color3.fromRGB(255, 255, 255)
CloseButton.Parent = MainFrame
Instance.new("UICorner", CloseButton).CornerRadius = UDim.new(0, 6)

local Scroll = Instance.new("ScrollingFrame")
Scroll.Size = UDim2.new(1, -20, 1, -60)
Scroll.Position = UDim2.new(0, 10, 0, 45)
Scroll.BackgroundTransparency = 1
Scroll.BorderSizePixel = 0
Scroll.ScrollBarThickness = 2
Scroll.CanvasSize = UDim2.new(0, 0, 0, 500)
Scroll.Parent = MainFrame

local UIList = Instance.new("UIListLayout")
UIList.Padding = UDim.new(0, 8)
UIList.Parent = Scroll

----------------------------------------------------------------
-- UI HELPERS
----------------------------------------------------------------

local function CreateToggle(name, default, callback)
    local Frame = Instance.new("Frame")
    Frame.Size = UDim2.new(1, -10, 0, 35)
    Frame.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
    Frame.Parent = Scroll
    Instance.new("UICorner", Frame).CornerRadius = UDim.new(0, 6)

    local Btn = Instance.new("TextButton")
    Btn.Size = UDim2.new(0, 40, 0, 20)
    Btn.Position = UDim2.new(1, -45, 0.5, -10)
    Btn.BackgroundColor3 = default and Color3.fromRGB(0, 170, 255) or Color3.fromRGB(60, 60, 60)
    Btn.Text = ""
    Btn.Parent = Frame
    Instance.new("UICorner", Btn).CornerRadius = UDim.new(0, 10)

    local Label = Instance.new("TextLabel")
    Label.Size = UDim2.new(1, -50, 1, 0)
    Label.Position = UDim2.new(0, 10, 0, 0)
    Label.BackgroundTransparency = 1
    Label.Text = name
    Label.TextColor3 = Color3.fromRGB(200, 200, 200)
    Label.Font = Enum.Font.Gotham
    Label.TextXAlignment = Enum.TextXAlignment.Left
    Label.Parent = Frame

    Btn.Activated:Connect(function()
        local newState = Btn.BackgroundColor3 == Color3.fromRGB(60, 60, 60)
        Btn.BackgroundColor3 = newState and Color3.fromRGB(0, 170, 255) or Color3.fromRGB(60, 60, 60)
        callback(newState)
    end)
end

local function CreateSlider(name, min, max, default, callback)
    local Frame = Instance.new("Frame")
    Frame.Size = UDim2.new(1, -10, 0, 50)
    Frame.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
    Frame.Parent = Scroll
    Instance.new("UICorner", Frame).CornerRadius = UDim.new(0, 6)

    local Label = Instance.new("TextLabel")
    Label.Size = UDim2.new(1, -10, 0, 25)
    Label.Position = UDim2.new(0, 10, 0, 0)
    Label.BackgroundTransparency = 1
    Label.Text = name .. ": " .. default
    Label.TextColor3 = Color3.fromRGB(200, 200, 200)
    Label.Font = Enum.Font.Gotham
    Label.TextXAlignment = Enum.TextXAlignment.Left
    Label.Parent = Frame

    local SliderBack = Instance.new("Frame")
    SliderBack.Size = UDim2.new(1, -20, 0, 4)
    SliderBack.Position = UDim2.new(0, 10, 0.7, 0)
    SliderBack.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
    SliderBack.Parent = Frame

    local SliderMain = Instance.new("Frame")
    SliderMain.Size = UDim2.new((default - min)/(max - min), 0, 1, 0)
    SliderMain.BackgroundColor3 = Color3.fromRGB(0, 170, 255)
    SliderMain.BorderSizePixel = 0
    SliderMain.Parent = SliderBack

    local dragging = false
    local function update(inputX)
        local sliderPos = SliderBack.AbsolutePosition.X
        local sliderWidth = SliderBack.AbsoluteSize.X
        if sliderWidth <= 0 then return end
        local pos = math.clamp((inputX - sliderPos) / sliderWidth, 0, 1)
        SliderMain.Size = UDim2.new(pos, 0, 1, 0)
        local value = min + (max - min) * pos
        if max > 1 then value = math.floor(value) else value = math.floor(value * 100) / 100 end
        Label.Text = name .. ": " .. value
        callback(value)
    end

    -- Touch drags carry their own position; mouse drags use the cursor.
    local function inputXOf(input)
        if input.UserInputType == Enum.UserInputType.Touch then
            return input.Position.X
        end
        return UserInputService:GetMouseLocation().X
    end

    local function isDragInput(input)
        return input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch
    end

    SliderBack.InputBegan:Connect(function(input)
        if isDragInput(input) then
            dragging = true
            update(inputXOf(input))
        end
    end)
    UserInputService.InputEnded:Connect(function(input)
        if isDragInput(input) then dragging = false end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            update(inputXOf(input))
        end
    end)
end

local InfoLabel = Instance.new("TextLabel")
InfoLabel.Size = UDim2.new(1, -10, 0, 30)
InfoLabel.BackgroundColor3 = Color3.fromRGB(15, 15, 15)
InfoLabel.Text = "Target: None"
InfoLabel.TextColor3 = Color3.fromRGB(0, 255, 150)
InfoLabel.Parent = Scroll
Instance.new("UICorner", InfoLabel)

----------------------------------------------------------------
-- CORE UTILITIES
----------------------------------------------------------------

local GAMEPAD_INPUT_TYPES = {
    [Enum.UserInputType.Gamepad1] = true,
    [Enum.UserInputType.Gamepad2] = true,
    [Enum.UserInputType.Gamepad3] = true,
    [Enum.UserInputType.Gamepad4] = true,
    [Enum.UserInputType.Gamepad5] = true,
    [Enum.UserInputType.Gamepad6] = true,
    [Enum.UserInputType.Gamepad7] = true,
    [Enum.UserInputType.Gamepad8] = true,
}

local function isGamepadInput(inputType)
    return GAMEPAD_INPUT_TYPES[inputType] == true
end

-- Free-mouse games (MouseBehavior Default) aim with the cursor. Touch screens,
-- controllers and mouse-locked FPS cameras (Urban Reload locks the cursor to
-- the center) have no meaningful cursor, so they aim from the crosshair.
local function usesCursorAim()
    if not UserInputService.MouseEnabled then return false end
    local lastInput = UserInputService:GetLastInputType()
    if lastInput == Enum.UserInputType.Touch or isGamepadInput(lastInput) then
        return false
    end
    if UserInputService.MouseBehavior ~= Enum.MouseBehavior.Default then
        return false
    end
    return true
end

-- The crosshair is the point the camera looks at, projected into viewport
-- pixels. Projecting it (instead of assuming ViewportSize / 2) keeps the aim
-- origin, the FOV circle and WorldToViewportPoint target positions in the
-- same coordinate space on every device, including top-bar insets.
local function getCrosshairOrigin()
    local camPos = Camera.CFrame.Position
    local lookPoint = camPos + Camera.CFrame.LookVector * 1000
    local projected = Camera:WorldToViewportPoint(lookPoint)
    return Vector2.new(projected.X, projected.Y)
end

local function getCursorRayDirection()
    local mouse = LocalPlayer:GetMouse()
    local unitRay = mouse and mouse.UnitRay
    local dir = unitRay and unitRay.Direction
    if dir and dir.Magnitude > 0.000001 then
        return dir
    end
    return nil
end

-- Cursor position in viewport pixels. The legacy Mouse ray maps the cursor
-- through the camera with the GUI inset handled, so projecting a far point
-- along it gives a position comparable with WorldToViewportPoint.
local function getCursorOrigin()
    local dir = getCursorRayDirection()
    if dir then
        local farPoint = Camera.CFrame.Position + dir * 1000
        local projected, onScreen = Camera:WorldToViewportPoint(farPoint)
        if projected.Z > 0 and onScreen then
            return Vector2.new(projected.X, projected.Y)
        end
    end
    return UserInputService:GetMouseLocation()
end

-- Where the player is aiming from: the crosshair for touch, controller and
-- locked-mouse input; the cursor only for a free mouse.
local function getAimOrigin()
    if usesCursorAim() then
        return getCursorOrigin()
    end
    return getCrosshairOrigin()
end

local function getAliveCharacter(player)
    local char = player.Character
    if not char or not char.Parent then return nil end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if hum and hum.Health <= 0 then return nil end
    return char
end

-- Some FPS games (e.g. Urban Reload) use custom rigs/hitboxes, so fall back
-- through the common part names until something aimable is found.
local function resolveAimPart(character)
    local names = { ProtectionSettings.TargetPart, "Head", "UpperTorso", "Torso", "HumanoidRootPart" }
    for _, name in ipairs(names) do
        if type(name) == "string" and name ~= "" then
            local part = character:FindFirstChild(name, true)
            if part and part:IsA("BasePart") then
                return part
            end
        end
    end
    for _, descendant in ipairs(character:GetDescendants()) do
        if descendant:IsA("BasePart") then
            return descendant
        end
    end
    return nil
end

-- Collidable first-person geometry (guns, scopes, hands) sits within a couple
-- of studs of the camera and changes name from game to game.
local POINT_BLANK_DISTANCE = 2.5

local function isVisible(part, targetCharacter)
    local char = LocalPlayer.Character
    local ignore = {}
    if char then table.insert(ignore, char) end
    if targetCharacter then table.insert(ignore, targetCharacter) end
    if part.Parent then table.insert(ignore, part.Parent) end
    if Camera then table.insert(ignore, Camera) end
    -- First-person viewmodels that some FPS games keep outside the character
    for _, name in ipairs({"Viewmodel", "ViewModel", "viewmodel", "View Model"}) do
        local viewmodel = Workspace:FindFirstChild(name)
        if viewmodel then table.insert(ignore, viewmodel) end
    end

    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = ignore
    params.IgnoreWater = true
    params.RespectCanCollide = true

    local origin = Camera.CFrame.Position
    for _ = 1, 3 do
        local result = Workspace:Raycast(origin, part.Position - origin, params)
        if result == nil then return true end
        local hit = result.Instance
        if not hit then return true end
        if char and hit:IsDescendantOf(char) then return true end
        if targetCharacter and hit:IsDescendantOf(targetCharacter) then return true end
        if part.Parent and hit:IsDescendantOf(part.Parent) then return true end
        -- Not character geometry: if it is within arm's reach of the camera it
        -- is the player's own weapon/scope, so ignore it and re-cast.
        local hitPos = result.Position
        local distance = result.Distance or (hitPos and (hitPos - origin).Magnitude) or math.huge
        if distance >= POINT_BLANK_DISTANCE then return false end
        table.insert(ignore, hit)
        params.FilterDescendantsInstances = ignore
    end
    return false
end

local function CreateHealthBar(player)
    local billboard = Instance.new("BillboardGui")
    billboard.Name = "ESP_Bar_" .. player.Name
    billboard.Size = UDim2.new(4, 0, 0.5, 0)
    billboard.StudsOffset = Vector3.new(0, 2.5, 0)
    billboard.AlwaysOnTop = true
    billboard.Enabled = false

    local background = Instance.new("Frame", billboard)
    background.Size = UDim2.new(1, 0, 1, 0)
    background.BackgroundColor3 = Color3.fromRGB(0,0,0)
    background.BorderSizePixel = 0
    Instance.new("UICorner", background)

    local fill = Instance.new("Frame", background)
    fill.Name = "Fill"
    fill.Size = UDim2.new(1, 0, 1, 0)
    fill.BackgroundColor3 = Color3.fromRGB(0, 255, 0)
    fill.BorderSizePixel = 0
    Instance.new("UICorner", fill)

    billboard.Parent = ScreenGui
    return billboard
end

----------------------------------------------------------------
-- INITIALIZE UI CONTROLS
----------------------------------------------------------------

CreateToggle("Enable Protection", ProtectionSettings.Enabled, function(v) ProtectionSettings.Enabled = v end)
CreateSlider("FOV Radius", 0, 600, ProtectionSettings.FOV, function(v) ProtectionSettings.FOV = v end)
CreateSlider("Smoothness", 0, 1, ProtectionSettings.Smoothness, function(v) ProtectionSettings.Smoothness = v end)
CreateToggle("Hard Aim", ProtectionSettings.HardAim, function(v) ProtectionSettings.HardAim = v end)
CreateToggle("Wall Check", ProtectionSettings.WallCheck, function(v) ProtectionSettings.WallCheck = v end)
CreateToggle("Show FOV Circle", ProtectionSettings.ShowFOV, function(v) ProtectionSettings.ShowFOV = v end)
CreateToggle("Show Health Bars", ProtectionSettings.ShowHealthBars, function(v) ProtectionSettings.ShowHealthBars = v end)

local FOVCircle = Instance.new("Frame")
FOVCircle.AnchorPoint = Vector2.new(0.5, 0.5)
FOVCircle.BackgroundTransparency = 1
FOVCircle.Position = UDim2.new(0.5, 0, 0.5, 0)
FOVCircle.Size = UDim2.new(0, ProtectionSettings.FOV * 2, 0, ProtectionSettings.FOV * 2)
FOVCircle.Parent = ScreenGui
local Stroke = Instance.new("UIStroke", FOVCircle)
Stroke.Color = Color3.fromRGB(0, 170, 255)
Instance.new("UICorner", FOVCircle).CornerRadius = UDim.new(1, 0)

OpenButton.Activated:Connect(function()
    GuiOpen = not GuiOpen
    MainFrame.Visible = GuiOpen
    OpenButton.Text = GuiOpen and "Close Menu" or "Open Menu"
end)

CloseButton.Activated:Connect(function()
    GuiOpen = false
    MainFrame.Visible = false
    OpenButton.Text = "Open Menu"
end)

----------------------------------------------------------------
-- MAIN LOOP
----------------------------------------------------------------

local CameraLockConnection = nil
local ApplyingAim = false
local AimState = { Active = false, CFrame = nil }

local function setCameraCFrame(cf)
    if not Camera then return end
    ApplyingAim = true
    Camera.CFrame = cf
    ApplyingAim = false
end

local function bindCameraLock(cam)
    if CameraLockConnection then
        CameraLockConnection:Disconnect()
        CameraLockConnection = nil
    end
    if not cam then return end
    -- Many FPS games (like Urban Reload) rewrite the camera every frame.
    -- Re-apply our aim whenever their camera update changes it.
    CameraLockConnection = cam:GetPropertyChangedSignal("CFrame"):Connect(function()
        if ApplyingAim then return end
        if not (AimState.Active and AimState.CFrame) then return end
        -- Writing the same CFrame again would re-fire this signal; skip it.
        if cam.CFrame == AimState.CFrame then return end
        setCameraCFrame(AimState.CFrame)
    end)
end

Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
    Camera = Workspace.CurrentCamera
    bindCameraLock(Camera)
end)
bindCameraLock(Camera)

-- Some FPS cameras rewrite Camera.CFrame in RenderStepped every frame. This
-- handler was connected after the game's camera script, so it runs after it
-- and puts the aim back before the frame is drawn.
RunService.RenderStepped:Connect(function()
    if not (AimState.Active and AimState.CFrame) then return end
    if not Camera then return end
    if Camera.CFrame == AimState.CFrame then return end
    setCameraCFrame(AimState.CFrame)
end)

-- The camera CFrame that points at the target. With a free mouse the rotation
-- is chosen so the target ends up under the cursor (the aim origin); otherwise
-- the camera center (the crosshair) looks at the target.
local function buildAimCFrame(targetPos)
    local camPos = Camera.CFrame.Position
    local toTarget = targetPos - camPos
    local dist = toTarget.Magnitude
    if dist < 0.001 then return nil end
    local targetDir = toTarget / dist
    if usesCursorAim() then
        local rayDir = getCursorRayDirection()
        if rayDir then
            -- Shortest-arc rotation that turns the cursor ray onto the target.
            local dot = rayDir.X * targetDir.X + rayDir.Y * targetDir.Y + rayDir.Z * targetDir.Z
            local cx = rayDir.Y * targetDir.Z - rayDir.Z * targetDir.Y
            local cy = rayDir.Z * targetDir.X - rayDir.X * targetDir.Z
            local cz = rayDir.X * targetDir.Y - rayDir.Y * targetDir.X
            local sinv = math.sqrt(cx * cx + cy * cy + cz * cz)
            if sinv < 0.000001 then
                return CFrame.new(camPos, camPos + targetDir)
            end
            local kx, ky, kz = cx / sinv, cy / sinv, cz / sinv
            local cosv = dot
            local function rotate(v)
                local proj = kx * v.X + ky * v.Y + kz * v.Z
                local ax = ky * v.Z - kz * v.Y
                local ay = kz * v.X - kx * v.Z
                local az = kx * v.Y - ky * v.X
                return Vector3.new(
                    v.X * cosv + ax * sinv + kx * proj * (1 - cosv),
                    v.Y * cosv + ay * sinv + ky * proj * (1 - cosv),
                    v.Z * cosv + az * sinv + kz * proj * (1 - cosv))
            end
            local newLook = rotate(Camera.CFrame.LookVector)
            if newLook.Magnitude > 0.000001 then
                return CFrame.new(camPos, camPos + newLook)
            end
        end
    end
    return CFrame.new(camPos, targetPos)
end

local function applyAim(targetCF, dt)
    local applied
    if ProtectionSettings.HardAim then
        applied = targetCF
    else
        local smoothness = math.clamp(ProtectionSettings.Smoothness, 0, 0.99)
        -- Frame-rate independent smoothing
        local alpha = 1 - (1 - smoothness) ^ (math.max(dt, 0) * 60)
        applied = Camera.CFrame:Lerp(targetCF, alpha)
    end
    AimState.CFrame = applied
    AimState.Active = true
    setCameraCFrame(applied)
end

local function update(dt)
    if not Camera then
        Camera = Workspace.CurrentCamera
        if Camera then bindCameraLock(Camera) end
        if not Camera then return end
    end

    local aimOrigin = getAimOrigin()

    -- 1. FOV Circle Update
    if ProtectionSettings.Enabled and ProtectionSettings.ShowFOV then
        FOVCircle.Visible = true
        FOVCircle.Size = UDim2.new(0, ProtectionSettings.FOV * 2, 0, ProtectionSettings.FOV * 2)
        -- aimOrigin is already in viewport pixels: the crosshair for touch,
        -- controller and locked mouse, or the cursor for a free mouse.
        FOVCircle.Position = UDim2.new(0, aimOrigin.X, 0, aimOrigin.Y)
    else
        FOVCircle.Visible = false
    end

    -- 2. Aimbot Logic
    AimState.Active = false
    if ProtectionSettings.Enabled then
        local maxDist = ProtectionSettings.FOV
        local target = nil
        local targetPart = nil
        for _, p in pairs(Players:GetPlayers()) do
            if p ~= LocalPlayer then
                local char = getAliveCharacter(p)
                if char then
                    local part = resolveAimPart(char)
                    if part then
                        local screenPos, onScreen = Camera:WorldToViewportPoint(part.Position)
                        if onScreen and screenPos.Z > 0 then
                            local dist = (Vector2.new(screenPos.X, screenPos.Y) - aimOrigin).Magnitude
                            if dist <= maxDist then
                                if (not ProtectionSettings.WallCheck) or isVisible(part, char) then
                                    maxDist = dist
                                    target = p
                                    targetPart = part
                                end
                            end
                        end
                    end
                end
            end
        end

        if target and targetPart and (targetPart.Position - Camera.CFrame.Position).Magnitude > 0.05 then
            local targetCF = buildAimCFrame(targetPart.Position)
            if targetCF then
                applyAim(targetCF, dt)
                InfoLabel.Text = "Target: " .. target.Name
            else
                AimState.CFrame = nil
                InfoLabel.Text = "Target: None"
            end
        else
            AimState.CFrame = nil
            InfoLabel.Text = "Target: None"
        end
    else
        AimState.CFrame = nil
        InfoLabel.Text = "Target: None"
    end

    -- 3. Health Bars (With Wall Check)
    for _, player in pairs(Players:GetPlayers()) do
        pcall(function()
            local char = player.Character
            local bar = HealthBarStorage[player.Name]
            if player ~= LocalPlayer and char and char.Parent then
                local head = resolveAimPart(char)
                local hum = char:FindFirstChildOfClass("Humanoid")
                if head and hum then
                    if not bar then
                        bar = CreateHealthBar(player)
                        HealthBarStorage[player.Name] = bar
                    end
                    -- Only show when the player is alive and NOT behind a wall
                    if ProtectionSettings.ShowHealthBars and hum.Health > 0 and isVisible(head, char) then
                        bar.Enabled = true
                        bar.Adornee = head
                        local maxHealth = hum.MaxHealth
                        if not maxHealth or maxHealth <= 0 then maxHealth = 100 end
                        local hp = math.clamp(hum.Health / maxHealth, 0, 1)
                        bar.Frame.Fill.Size = UDim2.new(hp, 0, 1, 0)
                        bar.Frame.Fill.BackgroundColor3 = Color3.fromHSV(hp * 0.3, 1, 1)
                    else
                        bar.Enabled = false
                    end
                elseif bar then
                    bar.Enabled = false
                    bar:Destroy()
                    HealthBarStorage[player.Name] = nil
                end
            elseif bar then
                bar:Destroy()
                HealthBarStorage[player.Name] = nil
            end
        end)
    end
end

-- Camera updates at priority 200; "Last" (2000) runs after the default camera
-- and after most custom game cameras, so aim is applied before rendering.
RunService:BindToRenderStep("SecretServiceProtection", Enum.RenderPriority.Last.Value, update)

-- Cleanup on leave
Players.PlayerRemoving:Connect(function(player)
    if HealthBarStorage[player.Name] then
        HealthBarStorage[player.Name]:Destroy()
        HealthBarStorage[player.Name] = nil
    end
end)
