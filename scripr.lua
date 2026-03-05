--=============================================
-- ANGE HUB - FULL VERSION
-- ESP OUTLINE + AIMLOCK SETIAP PLAYER DALAM FOV (KE KEPALA)
--=============================================
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local CoreGui = game:GetService("CoreGui")
local StarterGui = game:GetService("StarterGui")
local camera = workspace.CurrentCamera
local player = Players.LocalPlayer

-- ================== SETTINGS ==================
local settings = {
    ESP = {
        Enabled = false,
        BoxColor = Color3.fromRGB(255, 100, 255),  -- Pink/ungu
        OutlineOnly = true,
        BoxThickness = 1.5,
        DistanceEnabled = true,
        DistanceColor = Color3.new(1,1,1),
        SnaplineEnabled = true,
        SnaplinePosition = "Center",
        RainbowEnabled = false
    },
    Aimbot = {
        Enabled = false,
        FOV = 150,
        MaxDistance = 300,
        ShowFOV = true,
        TargetPart = "Head",
        Priority = "Closest"  -- Bisa "Closest" atau "Center"
    }
}

local rainbowSpeed = 0.05
local espDrawings = {}

-- ================== FOV CIRCLE ==================
local fovCircle = Drawing.new("Circle")
fovCircle.Thickness = 2
fovCircle.NumSides = 100
fovCircle.Filled = false
fovCircle.Visible = settings.Aimbot.ShowFOV
fovCircle.Color = Color3.fromRGB(255, 100, 255)

-- ================== FUNGSI CREATE ESP (OUTLINE ONLY) ==================
local function createESP(plr)
    if plr == player then return end
    
    local drawings = {
        Box = Drawing.new("Square"),
        Distance = Drawing.new("Text"),
        Snapline = Drawing.new("Line")
    }
    
    -- Box (OUTLINE ONLY)
    drawings.Box.Thickness = settings.ESP.BoxThickness
    drawings.Box.Filled = false
    drawings.Box.Color = settings.ESP.BoxColor
    drawings.Box.Visible = false
    
    -- Distance
    drawings.Distance.Size = 14
    drawings.Distance.Center = true
    drawings.Distance.Color = settings.ESP.DistanceColor
    drawings.Distance.Visible = false
    
    -- Snapline
    drawings.Snapline.Thickness = 1.5
    drawings.Snapline.Color = settings.ESP.BoxColor
    drawings.Snapline.Visible = false
    
    espDrawings[plr] = drawings
end

-- ================== FUNGSI UPDATE ESP ==================
local function updateESP(plr, drawings)
    if not settings.ESP.Enabled or not plr.Character then
        for _, d in pairs(drawings) do d.Visible = false end
        return
    end
    
    local humanoid = plr.Character:FindFirstChildOfClass("Humanoid")
    local head = plr.Character:FindFirstChild("Head")
    local root = plr.Character:FindFirstChild("HumanoidRootPart")
    
    if not humanoid or humanoid.Health <= 0 or not head or not root then
        for _, d in pairs(drawings) do d.Visible = false end
        return
    end
    
    local headPos, onScreen = camera:WorldToViewportPoint(head.Position)
    local rootPos = camera:WorldToViewportPoint(root.Position)
    
    if not onScreen then
        for _, d in pairs(drawings) do d.Visible = false end
        return
    end
    
    local distance = (head.Position - camera.CFrame.Position).Magnitude
    local scale = 1000 / distance
    local boxHeight = scale * 2.2
    local boxWidth = scale * 1.6
    
    -- UPDATE BOX
    drawings.Box.Size = Vector2.new(boxWidth, boxHeight)
    drawings.Box.Position = Vector2.new(headPos.X - boxWidth/2, headPos.Y - boxHeight/2)
    
    -- Rainbow effect
    if settings.ESP.RainbowEnabled then
        local hue = (tick() * rainbowSpeed) % 1
        drawings.Box.Color = Color3.fromHSV(hue, 1, 1)
        drawings.Snapline.Color = Color3.fromHSV(hue, 1, 1)
    else
        drawings.Box.Color = settings.ESP.BoxColor
        drawings.Snapline.Color = settings.ESP.BoxColor
    end
    
    drawings.Box.Visible = true
    
    -- UPDATE DISTANCE
    if settings.ESP.DistanceEnabled then
        drawings.Distance.Text = math.floor(distance) .. "m"
        drawings.Distance.Position = Vector2.new(headPos.X, headPos.Y + boxHeight/2 + 15)
        drawings.Distance.Visible = true
    else
        drawings.Distance.Visible = false
    end
    
    -- UPDATE SNAPLINE
    if settings.ESP.SnaplineEnabled then
        local targetY
        if settings.ESP.SnaplinePosition == "Bottom" then
            targetY = camera.ViewportSize.Y
        elseif settings.ESP.SnaplinePosition == "Top" then
            targetY = 0
        else
            targetY = camera.ViewportSize.Y / 2
        end
        
        drawings.Snapline.From = Vector2.new(rootPos.X, rootPos.Y)
        drawings.Snapline.To = Vector2.new(camera.ViewportSize.X/2, targetY)
        drawings.Snapline.Visible = true
    else
        drawings.Snapline.Visible = false
    end
end

-- ================== FUNGSI FIND TARGETS DALAM FOV ==================
local function findTargetsInFOV()
    local targets = {}
    local fov = settings.Aimbot.FOV
    local center = Vector2.new(camera.ViewportSize.X / 2, camera.ViewportSize.Y / 2)
    local fovRadius = (fov / 2) * (camera.ViewportSize.Y / 100)
    
    for _, plr in pairs(Players:GetPlayers()) do
        if plr ~= player and plr.Character and plr.Character:FindFirstChild("Head") then
            local head = plr.Character.Head
            local headPos, onScreen = camera:WorldToViewportPoint(head.Position)
            
            if onScreen then
                local screenPos = Vector2.new(headPos.X, headPos.Y)
                local distFromCenter = (screenPos - center).Magnitude
                
                -- CEK APAKAH DALAM FOV
                if distFromCenter <= fovRadius then
                    -- CEK LINE OF SIGHT
                    local direction = (head.Position - camera.CFrame.Position).Unit
                    local ray = Ray.new(camera.CFrame.Position, direction * 500)
                    local hit, _ = workspace:FindPartOnRay(ray, player.Character)
                    
                    -- KALAU KENA PLAYER (bukan tembok)
                    if hit and hit:IsDescendantOf(plr.Character) then
                        table.insert(targets, {
                            player = plr,
                            distance = (camera.CFrame.Position - head.Position).Magnitude,
                            angle = distFromCenter,
                            head = head
                        })
                    end
                end
            end
        end
    end
    
    -- Urutkan berdasarkan prioritas
    if settings.Aimbot.Priority == "Closest" then
        table.sort(targets, function(a, b) return a.distance < b.distance end)
    else -- "Center" - yang paling dekat ke tengah
        table.sort(targets, function(a, b) return a.angle < b.angle end)
    end
    
    return targets
end

-- ================== GUI ==================
local gui = Instance.new("ScreenGui")
gui.Name = "AngeHub"
gui.Parent = CoreGui
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

-- Main Frame
local mainFrame = Instance.new("Frame")
mainFrame.Size = UDim2.new(0, 380, 0, 380)
mainFrame.Position = UDim2.new(0.5, -190, 0.5, -190)
mainFrame.BackgroundColor3 = Color3.fromRGB(15, 15, 15)
mainFrame.BorderSizePixel = 0
mainFrame.Active = true
mainFrame.Draggable = true
mainFrame.Parent = gui

local mainCorner = Instance.new("UICorner")
mainCorner.CornerRadius = UDim.new(0, 15)
mainCorner.Parent = mainFrame

-- Title Bar
local titleBar = Instance.new("Frame")
titleBar.Size = UDim2.new(1, 0, 0, 40)
titleBar.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
titleBar.BorderSizePixel = 0
titleBar.Parent = mainFrame

local titleCorner = Instance.new("UICorner")
titleCorner.CornerRadius = UDim.new(0, 15)
titleCorner.Parent = titleBar

local titleText = Instance.new("TextLabel")
titleText.Size = UDim2.new(1, -80, 1, 0)
titleText.Position = UDim2.new(0, 15, 0, 0)
titleText.BackgroundTransparency = 1
titleText.TextColor3 = Color3.fromRGB(255, 100, 255)
titleText.Text = "ANGE HUB 😈"
titleText.Font = Enum.Font.GothamBold
titleText.TextSize = 20
titleText.TextXAlignment = Enum.TextXAlignment.Left
titleText.Parent = titleBar

local minBtn = Instance.new("TextButton")
minBtn.Size = UDim2.new(0, 30, 0, 30)
minBtn.Position = UDim2.new(1, -70, 0, 5)
minBtn.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
minBtn.TextColor3 = Color3.new(1, 1, 1)
minBtn.Text = "–"
minBtn.Font = Enum.Font.GothamBold
minBtn.TextSize = 20
minBtn.Parent = titleBar

local minCorner = Instance.new("UICorner")
minCorner.CornerRadius = UDim.new(0, 8)
minCorner.Parent = minBtn

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 30, 0, 30)
closeBtn.Position = UDim2.new(1, -35, 0, 5)
closeBtn.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
closeBtn.TextColor3 = Color3.new(1, 1, 1)
closeBtn.Text = "X"
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 18
closeBtn.Parent = titleBar

local closeCorner = Instance.new("UICorner")
closeCorner.CornerRadius = UDim.new(0, 8)
closeCorner.Parent = closeBtn

-- Tabs
local tabsFrame = Instance.new("Frame")
tabsFrame.Size = UDim2.new(1, -20, 0, 45)
tabsFrame.Position = UDim2.new(0, 10, 0, 50)
tabsFrame.BackgroundTransparency = 1
tabsFrame.Parent = mainFrame

local espTab = Instance.new("TextButton")
espTab.Size = UDim2.new(0.5, -5, 1, 0)
espTab.Position = UDim2.new(0, 0, 0, 0)
espTab.BackgroundColor3 = Color3.fromRGB(35, 35, 35)
espTab.TextColor3 = Color3.new(1, 1, 1)
espTab.Text = "⚡ ESP"
espTab.Font = Enum.Font.GothamBold
espTab.TextSize = 15
espTab.Parent = tabsFrame

local espTabCorner = Instance.new("UICorner")
espTabCorner.CornerRadius = UDim.new(0, 8)
espTabCorner.Parent = espTab

local aimTab = Instance.new("TextButton")
aimTab.Size = UDim2.new(0.5, -5, 1, 0)
aimTab.Position = UDim2.new(0.5, 5, 0, 0)
aimTab.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
aimTab.TextColor3 = Color3.new(1, 1, 1)
aimTab.Text = "🎯 AIMBOT"
aimTab.Font = Enum.Font.GothamBold
aimTab.TextSize = 15
aimTab.Parent = tabsFrame

local aimTabCorner = Instance.new("UICorner")
aimTabCorner.CornerRadius = UDim.new(0, 8)
aimTabCorner.Parent = aimTab

-- Content Frame
local contentFrame = Instance.new("Frame")
contentFrame.Size = UDim2.new(1, -20, 1, -110)
contentFrame.Position = UDim2.new(0, 10, 0, 100)
contentFrame.BackgroundTransparency = 1
contentFrame.Parent = mainFrame

-- ESP Content
local espContent = Instance.new("ScrollingFrame")
espContent.Size = UDim2.new(1, 0, 1, 0)
espContent.BackgroundTransparency = 1
espContent.ScrollBarThickness = 5
espContent.ScrollBarImageColor3 = Color3.fromRGB(255, 100, 255)
espContent.CanvasSize = UDim2.new(0, 0, 0, 300)
espContent.Visible = true
espContent.Parent = contentFrame

-- Aimbot Content
local aimContent = Instance.new("ScrollingFrame")
aimContent.Size = UDim2.new(1, 0, 1, 0)
aimContent.BackgroundTransparency = 1
aimContent.ScrollBarThickness = 5
aimContent.ScrollBarImageColor3 = Color3.fromRGB(255, 100, 255)
aimContent.CanvasSize = UDim2.new(0, 0, 0, 350)
aimContent.Visible = false
aimContent.Parent = contentFrame

-- ================== ESP CONTROLS ==================
local espY = 10
local spacing = 45

-- ESP Toggle
local espToggle = Instance.new("TextButton")
espToggle.Size = UDim2.new(0.9, 0, 0, 35)
espToggle.Position = UDim2.new(0.05, 0, 0, espY)
espToggle.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
espToggle.TextColor3 = Color3.new(1, 1, 1)
espToggle.Text = "ESP"
espToggle.Font = Enum.Font.GothamBold
espToggle.TextSize = 15
espToggle.Parent = espContent

local espToggleCorner = Instance.new("UICorner")
espToggleCorner.CornerRadius = UDim.new(0, 8)
espToggleCorner.Parent = espToggle

local espIndicator = Instance.new("Frame")
espIndicator.Size = UDim2.new(0, 20, 0, 20)
espIndicator.Position = UDim2.new(1, -30, 0.5, -10)
espIndicator.BackgroundColor3 = Color3.fromRGB(255, 0, 0)
espIndicator.BorderSizePixel = 0
espIndicator.Parent = espToggle

local espIndicatorCorner = Instance.new("UICorner")
espIndicatorCorner.CornerRadius = UDim.new(0, 5)
espIndicatorCorner.Parent = espIndicator

espY = espY + spacing

-- Box Thickness
local thicknessLabel = Instance.new("TextLabel")
thicknessLabel.Size = UDim2.new(0.4, 0, 0, 25)
thicknessLabel.Position = UDim2.new(0.05, 0, 0, espY)
thicknessLabel.BackgroundTransparency = 1
thicknessLabel.TextColor3 = Color3.new(1, 1, 1)
thicknessLabel.Text = "Thickness:"
thicknessLabel.Font = Enum.Font.Gotham
thicknessLabel.TextSize = 14
thicknessLabel.TextXAlignment = Enum.TextXAlignment.Left
thicknessLabel.Parent = espContent

local thicknessValue = Instance.new("TextLabel")
thicknessValue.Size = UDim2.new(0, 40, 0, 25)
thicknessValue.Position = UDim2.new(0.5, 0, 0, espY)
thicknessValue.BackgroundTransparency = 1
thicknessValue.TextColor3 = Color3.fromRGB(0, 255, 100)
thicknessValue.Text = "1.5"
thicknessValue.Font = Enum.Font.GothamBold
thicknessValue.TextSize = 16
thicknessValue.Parent = espContent

local thicknessMinus = Instance.new("TextButton")
thicknessMinus.Size = UDim2.new(0, 30, 0, 30)
thicknessMinus.Position = UDim2.new(0.7, -15, 0, espY-2)
thicknessMinus.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
thicknessMinus.TextColor3 = Color3.new(1, 1, 1)
thicknessMinus.Text = "-"
thicknessMinus.Font = Enum.Font.GothamBold
thicknessMinus.TextSize = 18
thicknessMinus.Parent = espContent

local thicknessMinusCorner = Instance.new("UICorner")
thicknessMinusCorner.CornerRadius = UDim.new(0, 6)
thicknessMinusCorner.Parent = thicknessMinus

local thicknessPlus = Instance.new("TextButton")
thicknessPlus.Size = UDim2.new(0, 30, 0, 30)
thicknessPlus.Position = UDim2.new(0.85, -15, 0, espY-2)
thicknessPlus.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
thicknessPlus.TextColor3 = Color3.new(1, 1, 1)
thicknessPlus.Text = "+"
thicknessPlus.Font = Enum.Font.GothamBold
thicknessPlus.TextSize = 18
thicknessPlus.Parent = espContent

local thicknessPlusCorner = Instance.new("UICorner")
thicknessPlusCorner.CornerRadius = UDim.new(0, 6)
thicknessPlusCorner.Parent = thicknessPlus

espY = espY + spacing

-- Distance Toggle
local distToggle = Instance.new("TextButton")
distToggle.Size = UDim2.new(0.9, 0, 0, 35)
distToggle.Position = UDim2.new(0.05, 0, 0, espY)
distToggle.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
distToggle.TextColor3 = Color3.new(1, 1, 1)
distToggle.Text = "Distance"
distToggle.Font = Enum.Font.GothamBold
distToggle.TextSize = 15
distToggle.Parent = espContent

local distToggleCorner = Instance.new("UICorner")
distToggleCorner.CornerRadius = UDim.new(0, 8)
distToggleCorner.Parent = distToggle

local distIndicator = Instance.new("Frame")
distIndicator.Size = UDim2.new(0, 20, 0, 20)
distIndicator.Position = UDim2.new(1, -30, 0.5, -10)
distIndicator.BackgroundColor3 = Color3.fromRGB(0, 255, 0)
distIndicator.BorderSizePixel = 0
distIndicator.Parent = distToggle

local distIndicatorCorner = Instance.new("UICorner")
distIndicatorCorner.CornerRadius = UDim.new(0, 5)
distIndicatorCorner.Parent = distIndicator

espY = espY + spacing

-- Snapline Toggle
local snapToggle = Instance.new("TextButton")
snapToggle.Size = UDim2.new(0.9, 0, 0, 35)
snapToggle.Position = UDim2.new(0.05, 0, 0, espY)
snapToggle.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
snapToggle.TextColor3 = Color3.new(1, 1, 1)
snapToggle.Text = "Snapline"
snapToggle.Font = Enum.Font.GothamBold
snapToggle.TextSize = 15
snapToggle.Parent = espContent

local snapToggleCorner = Instance.new("UICorner")
snapToggleCorner.CornerRadius = UDim.new(0, 8)
snapToggleCorner.Parent = snapToggle

local snapIndicator = Instance.new("Frame")
snapIndicator.Size = UDim2.new(0, 20, 0, 20)
snapIndicator.Position = UDim2.new(1, -30, 0.5, -10)
snapIndicator.BackgroundColor3 = Color3.fromRGB(0, 255, 0)
snapIndicator.BorderSizePixel = 0
snapIndicator.Parent = snapToggle

local snapIndicatorCorner = Instance.new("UICorner")
snapIndicatorCorner.CornerRadius = UDim.new(0, 5)
snapIndicatorCorner.Parent = snapIndicator

espY = espY + spacing

-- Snapline Position
local posLabel = Instance.new("TextLabel")
posLabel.Size = UDim2.new(0.4, 0, 0, 25)
posLabel.Position = UDim2.new(0.05, 0, 0, espY)
posLabel.BackgroundTransparency = 1
posLabel.TextColor3 = Color3.new(1, 1, 1)
posLabel.Text = "Position:"
posLabel.Font = Enum.Font.Gotham
posLabel.TextSize = 14
posLabel.TextXAlignment = Enum.TextXAlignment.Left
posLabel.Parent = espContent

local posValue = Instance.new("TextButton")
posValue.Size = UDim2.new(0.4, 0, 0, 30)
posValue.Position = UDim2.new(0.5, 0, 0, espY-2)
posValue.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
posValue.TextColor3 = Color3.new(1, 1, 1)
posValue.Text = "Center"
posValue.Font = Enum.Font.GothamBold
posValue.TextSize = 14
posValue.Parent = espContent

local posValueCorner = Instance.new("UICorner")
posValueCorner.CornerRadius = UDim.new(0, 6)
posValueCorner.Parent = posValue

espY = espY + spacing

-- Rainbow Toggle
local rainbowToggle = Instance.new("TextButton")
rainbowToggle.Size = UDim2.new(0.9, 0, 0, 35)
rainbowToggle.Position = UDim2.new(0.05, 0, 0, espY)
rainbowToggle.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
rainbowToggle.TextColor3 = Color3.new(1, 1, 1)
rainbowToggle.Text = "Rainbow"
rainbowToggle.Font = Enum.Font.GothamBold
rainbowToggle.TextSize = 15
rainbowToggle.Parent = espContent

local rainbowToggleCorner = Instance.new("UICorner")
rainbowToggleCorner.CornerRadius = UDim.new(0, 8)
rainbowToggleCorner.Parent = rainbowToggle

local rainbowIndicator = Instance.new("Frame")
rainbowIndicator.Size = UDim2.new(0, 20, 0, 20)
rainbowIndicator.Position = UDim2.new(1, -30, 0.5, -10)
rainbowIndicator.BackgroundColor3 = Color3.fromRGB(255, 0, 0)
rainbowIndicator.BorderSizePixel = 0
rainbowIndicator.Parent = rainbowToggle

local rainbowIndicatorCorner = Instance.new("UICorner")
rainbowIndicatorCorner.CornerRadius = UDim.new(0, 5)
rainbowIndicatorCorner.Parent = rainbowIndicator

espY = espY + spacing
espContent.CanvasSize = UDim2.new(0, 0, 0, espY + 20)

-- ================== AIMBOT CONTROLS ==================
local aimY = 10

-- Aimbot Toggle
local aimToggle = Instance.new("TextButton")
aimToggle.Size = UDim2.new(0.9, 0, 0, 35)
aimToggle.Position = UDim2.new(0.05, 0, 0, aimY)
aimToggle.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
aimToggle.TextColor3 = Color3.new(1, 1, 1)
aimToggle.Text = "AIMBOT"
aimToggle.Font = Enum.Font.GothamBold
aimToggle.TextSize = 15
aimToggle.Parent = aimContent

local aimToggleCorner = Instance.new("UICorner")
aimToggleCorner.CornerRadius = UDim.new(0, 8)
aimToggleCorner.Parent = aimToggle

local aimIndicator = Instance.new("Frame")
aimIndicator.Size = UDim2.new(0, 20, 0, 20)
aimIndicator.Position = UDim2.new(1, -30, 0.5, -10)
aimIndicator.BackgroundColor3 = Color3.fromRGB(255, 0, 0)
aimIndicator.BorderSizePixel = 0
aimIndicator.Parent = aimToggle

local aimIndicatorCorner = Instance.new("UICorner")
aimIndicatorCorner.CornerRadius = UDim.new(0, 5)
aimIndicatorCorner.Parent = aimIndicator

aimY = aimY + spacing

-- Priority
local priorityLabel = Instance.new("TextLabel")
priorityLabel.Size = UDim2.new(0.4, 0, 0, 25)
priorityLabel.Position = UDim2.new(0.05, 0, 0, aimY)
priorityLabel.BackgroundTransparency = 1
priorityLabel.TextColor3 = Color3.new(1, 1, 1)
priorityLabel.Text = "Priority:"
priorityLabel.Font = Enum.Font.Gotham
priorityLabel.TextSize = 14
priorityLabel.TextXAlignment = Enum.TextXAlignment.Left
priorityLabel.Parent = aimContent

local priorityValue = Instance.new("TextButton")
priorityValue.Size = UDim2.new(0.4, 0, 0, 30)
priorityValue.Position = UDim2.new(0.5, 0, 0, aimY-2)
priorityValue.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
priorityValue.TextColor3 = Color3.new(1, 1, 1)
priorityValue.Text = settings.Aimbot.Priority
priorityValue.Font = Enum.Font.GothamBold
priorityValue.TextSize = 14
priorityValue.Parent = aimContent

local priorityValueCorner = Instance.new("UICorner")
priorityValueCorner.CornerRadius = UDim.new(0, 6)
priorityValueCorner.Parent = priorityValue

aimY = aimY + spacing

-- FOV Toggle
local fovToggle = Instance.new("TextButton")
fovToggle.Size = UDim2.new(0.9, 0, 0, 35)
fovToggle.Position = UDim2.new(0.05, 0, 0, aimY)
fovToggle.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
fovToggle.TextColor3 = Color3.new(1, 1, 1)
fovToggle.Text = "FOV Circle"
fovToggle.Font = Enum.Font.GothamBold
fovToggle.TextSize = 15
fovToggle.Parent = aimContent

local fovToggleCorner = Instance.new("UICorner")
fovToggleCorner.CornerRadius = UDim.new(0, 8)
fovToggleCorner.Parent = fovToggle

local fovIndicator = Instance.new("Frame")
fovIndicator.Size = UDim2.new(0, 20, 0, 20)
fovIndicator.Position = UDim2.new(1, -30, 0.5, -10)
fovIndicator.BackgroundColor3 = Color3.fromRGB(0, 255, 0)
fovIndicator.BorderSizePixel = 0
fovIndicator.Parent = fovToggle

local fovIndicatorCorner = Instance.new("UICorner")
fovIndicatorCorner.CornerRadius = UDim.new(0, 5)
fovIndicatorCorner.Parent = fovIndicator

aimY = aimY + spacing

-- FOV Size
local fovLabel = Instance.new("TextLabel")
fovLabel.Size = UDim2.new(0.4, 0, 0, 25)
fovLabel.Position = UDim2.new(0.05, 0, 0, aimY)
fovLabel.BackgroundTransparency = 1
fovLabel.TextColor3 = Color3.new(1, 1, 1)
fovLabel.Text = "FOV Size:"
fovLabel.Font = Enum.Font.Gotham
fovLabel.TextSize = 14
fovLabel.TextXAlignment = Enum.TextXAlignment.Left
fovLabel.Parent = aimContent

local fovValue = Instance.new("TextLabel")
fovValue.Size = UDim2.new(0, 40, 0, 25)
fovValue.Position = UDim2.new(0.5, 0, 0, aimY)
fovValue.BackgroundTransparency = 1
fovValue.TextColor3 = Color3.fromRGB(0, 255, 100)
fovValue.Text = tostring(settings.Aimbot.FOV)
fovValue.Font = Enum.Font.GothamBold
fovValue.TextSize = 16
fovValue.Parent = aimContent

local fovMinus = Instance.new("TextButton")
fovMinus.Size = UDim2.new(0, 30, 0, 30)
fovMinus.Position = UDim2.new(0.7, -15, 0, aimY-2)
fovMinus.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
fovMinus.TextColor3 = Color3.new(1, 1, 1)
fovMinus.Text = "-"
fovMinus.Font = Enum.Font.GothamBold
fovMinus.TextSize = 18
fovMinus.Parent = aimContent

local fovMinusCorner = Instance.new("UICorner")
fovMinusCorner.CornerRadius = UDim.new(0, 6)
fovMinusCorner.Parent = fovMinus

local fovPlus = Instance.new("TextButton")
fovPlus.Size = UDim2.new(0, 30, 0, 30)
fovPlus.Position = UDim2.new(0.85, -15, 0, aimY-2)
fovPlus.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
fovPlus.TextColor3 = Color3.new(1, 1, 1)
fovPlus.Text = "+"
fovPlus.Font = Enum.Font.GothamBold
fovPlus.TextSize = 18
fovPlus.Parent = aimContent

local fovPlusCorner = Instance.new("UICorner")
fovPlusCorner.CornerRadius = UDim.new(0, 6)
fovPlusCorner.Parent = fovPlus

aimY = aimY + spacing

-- FOV Slider
local fovSlider = Instance.new("Frame")
fovSlider.Size = UDim2.new(0.9, 0, 0, 6)
fovSlider.Position = UDim2.new(0.05, 0, 0, aimY)
fovSlider.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
fovSlider.BorderSizePixel = 0
fovSlider.Parent = aimContent

local fovFill = Instance.new("Frame")
fovFill.Size = UDim2.new(settings.Aimbot.FOV/500, 0, 1, 0)
fovFill.BackgroundColor3 = Color3.fromRGB(255, 100, 255)
fovFill.BorderSizePixel = 0
fovFill.Parent = fovSlider

aimY = aimY + spacing + 10

-- Max Distance
local distLabel = Instance.new("TextLabel")
distLabel.Size = UDim2.new(0.4, 0, 0, 25)
distLabel.Position = UDim2.new(0.05, 0, 0, aimY)
distLabel.BackgroundTransparency = 1
distLabel.TextColor3 = Color3.new(1, 1, 1)
distLabel.Text = "Max Dist:"
distLabel.Font = Enum.Font.Gotham
distLabel.TextSize = 14
distLabel.TextXAlignment = Enum.TextXAlignment.Left
distLabel.Parent = aimContent

local distValue = Instance.new("TextLabel")
distValue.Size = UDim2.new(0, 40, 0, 25)
distValue.Position = UDim2.new(0.5, 0, 0, aimY)
distValue.BackgroundTransparency = 1
distValue.TextColor3 = Color3.fromRGB(0, 255, 100)
distValue.Text = tostring(settings.Aimbot.MaxDistance)
distValue.Font = Enum.Font.GothamBold
distValue.TextSize = 16
distValue.Parent = aimContent

local distMinus = Instance.new("TextButton")
distMinus.Size = UDim2.new(0, 30, 0, 30)
distMinus.Position = UDim2.new(0.7, -15, 0, aimY-2)
distMinus.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
distMinus.TextColor3 = Color3.new(1, 1, 1)
distMinus.Text = "-"
distMinus.Font = Enum.Font.GothamBold
distMinus.TextSize = 18
distMinus.Parent = aimContent

local distMinusCorner = Instance.new("UICorner")
distMinusCorner.CornerRadius = UDim.new(0, 6)
distMinusCorner.Parent = distMinus

local distPlus = Instance.new("TextButton")
distPlus.Size = UDim2.new(0, 30, 0, 30)
distPlus.Position = UDim2.new(0.85, -15, 0, aimY-2)
distPlus.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
distPlus.TextColor3 = Color3.new(1, 1, 1)
distPlus.Text = "+"
distPlus.Font = Enum.Font.GothamBold
distPlus.TextSize = 18
distPlus.Parent = aimContent

local distPlusCorner = Instance.new("UICorner")
distPlusCorner.CornerRadius = UDim.new(0, 6)
distPlusCorner.Parent = distPlus

aimY = aimY + spacing
aimContent.CanvasSize = UDim2.new(0, 0, 0, aimY + 20)

-- ================== TAB SWITCHING ==================
local currentTab = "ESP"

local function switchTab(tab)
    currentTab = tab
    espContent.Visible = (tab == "ESP")
    aimContent.Visible = (tab == "Aimbot")
    
    if tab == "ESP" then
        espTab.BackgroundColor3 = Color3.fromRGB(35, 35, 35)
        aimTab.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
    else
        espTab.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
        aimTab.BackgroundColor3 = Color3.fromRGB(35, 35, 35)
    end
end

espTab.MouseButton1Click:Connect(function() switchTab("ESP") end)
aimTab.MouseButton1Click:Connect(function() switchTab("Aimbot") end)

-- ================== BUTTON FUNCTIONS ==================
espToggle.MouseButton1Click:Connect(function()
    settings.ESP.Enabled = not settings.ESP.Enabled
    TweenService:Create(espIndicator, TweenInfo.new(0.2), {
        BackgroundColor3 = settings.ESP.Enabled and Color3.fromRGB(0, 255, 0) or Color3.fromRGB(255, 0, 0)
    }):Play()
end)

distToggle.MouseButton1Click:Connect(function()
    settings.ESP.DistanceEnabled = not settings.ESP.DistanceEnabled
    TweenService:Create(distIndicator, TweenInfo.new(0.2), {
        BackgroundColor3 = settings.ESP.DistanceEnabled and Color3.fromRGB(0, 255, 0) or Color3.fromRGB(255, 0, 0)
    }):Play()
end)

snapToggle.MouseButton1Click:Connect(function()
    settings.ESP.SnaplineEnabled = not settings.ESP.SnaplineEnabled
    TweenService:Create(snapIndicator, TweenInfo.new(0.2), {
        BackgroundColor3 = settings.ESP.SnaplineEnabled and Color3.fromRGB(0, 255, 0) or Color3.fromRGB(255, 0, 0)
    }):Play()
end)

rainbowToggle.MouseButton1Click:Connect(function()
    settings.ESP.RainbowEnabled = not settings.ESP.RainbowEnabled
    TweenService:Create(rainbowIndicator, TweenInfo.new(0.2), {
        BackgroundColor3 = settings.ESP.RainbowEnabled and Color3.fromRGB(0, 255, 0) or Color3.fromRGB(255, 0, 0)
    }):Play()
end)

aimToggle.MouseButton1Click:Connect(function()
    settings.Aimbot.Enabled = not settings.Aimbot.Enabled
    TweenService:Create(aimIndicator, TweenInfo.new(0.2), {
        BackgroundColor3 = settings.Aimbot.Enabled and Color3.fromRGB(0, 255, 0) or Color3.fromRGB(255, 0, 0)
    }):Play()
end)

fovToggle.MouseButton1Click:Connect(function()
    settings.Aimbot.ShowFOV = not settings.Aimbot.ShowFOV
    fovCircle.Visible = settings.Aimbot.ShowFOV
    TweenService:Create(fovIndicator, TweenInfo.new(0.2), {
        BackgroundColor3 = settings.Aimbot.ShowFOV and Color3.fromRGB(0, 255, 0) or Color3.fromRGB(255, 0, 0)
    }):Play()
end)

-- Priority Cycle
local priorityOptions = {"Closest", "Center"}
local priorityIndex = 1

priorityValue.MouseButton1Click:Connect(function()
    priorityIndex = priorityIndex + 1
    if priorityIndex > #priorityOptions then priorityIndex = 1 end
    settings.Aimbot.Priority = priorityOptions[priorityIndex]
    priorityValue.Text = settings.Aimbot.Priority
end)

-- Snapline Position Cycle
local posOptions = {"Center", "Bottom", "Top"}
local posIndex = 2

posValue.MouseButton1Click:Connect(function()
    posIndex = posIndex + 1
    if posIndex > #posOptions then posIndex = 1 end
    settings.ESP.SnaplinePosition = posOptions[posIndex]
    posValue.Text = settings.ESP.SnaplinePosition
end)

-- Box Thickness Controls
thicknessMinus.MouseButton1Click:Connect(function()
    settings.ESP.BoxThickness = math.max(0.5, settings.ESP.BoxThickness - 0.5)
    thicknessValue.Text = tostring(settings.ESP.BoxThickness)
    for _, drawings in pairs(espDrawings) do
        drawings.Box.Thickness = settings.ESP.BoxThickness
    end
end)

thicknessPlus.MouseButton1Click:Connect(function()
    settings.ESP.BoxThickness = math.min(5, settings.ESP.BoxThickness + 0.5)
    thicknessValue.Text = tostring(settings.ESP.BoxThickness)
    for _, drawings in pairs(espDrawings) do
        drawings.Box.Thickness = settings.ESP.BoxThickness
    end
end)

-- FOV Controls
fovMinus.MouseButton1Click:Connect(function()
    settings.Aimbot.FOV = math.max(20, settings.Aimbot.FOV - 5)
    fovValue.Text = tostring(settings.Aimbot.FOV)
    fovFill.Size = UDim2.new(settings.Aimbot.FOV/500, 0, 1, 0)
end)

fovPlus.MouseButton1Click:Connect(function()
    settings.Aimbot.FOV = math.min(500, settings.Aimbot.FOV + 5)
    fovValue.Text = tostring(settings.Aimbot.FOV)
    fovFill.Size = UDim2.new(settings.Aimbot.FOV/500, 0, 1, 0)
end)

-- FOV Slider Drag
local fovDragging = false
fovSlider.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        fovDragging = true
    end
end)

fovSlider.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        fovDragging = false
    end
end)

fovSlider.InputChanged:Connect(function(input)
    if fovDragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local relX = input.Position.X - fovSlider.AbsolutePosition.X
        local percent = math.clamp(relX / fovSlider.AbsoluteSize.X, 0, 1)
        settings.Aimbot.FOV = math.floor(percent * 480) + 20
        fovValue.Text = tostring(settings.Aimbot.FOV)
        fovFill.Size = UDim2.new(settings.Aimbot.FOV/500, 0, 1, 0)
    end
end)

-- Max Distance Controls
distMinus.MouseButton1Click:Connect(function()
    settings.Aimbot.MaxDistance = math.max(50, settings.Aimbot.MaxDistance - 25)
    distValue.Text = tostring(settings.Aimbot.MaxDistance)
end)

distPlus.MouseButton1Click:Connect(function()
    settings.Aimbot.MaxDistance = math.min(1000, settings.Aimbot.MaxDistance + 25)
    distValue.Text = tostring(settings.Aimbot.MaxDistance)
end)

-- ================== MINIMIZE ==================
local minimized = false
local normalSize = mainFrame.Size
local minimizedSize = UDim2.new(0, 380, 0, 40)

minBtn.MouseButton1Click:Connect(function()
    minimized = not minimized
    if minimized then
        tabsFrame.Visible = false
        contentFrame.Visible = false
        local tween = TweenService:Create(mainFrame, TweenInfo.new(0.3), {Size = minimizedSize})
        tween:Play()
        minBtn.Text = "+"
    else
        local tween = TweenService:Create(mainFrame, TweenInfo.new(0.3), {Size = normalSize})
        tween:Play()
        tween.Completed:Connect(function()
            tabsFrame.Visible = true
            contentFrame.Visible = true
        end)
        minBtn.Text = "–"
    end
end)

closeBtn.MouseButton1Click:Connect(function()
    gui:Destroy()
    if fovCircle then fovCircle:Remove() end
    for _, drawings in pairs(espDrawings) do
        if drawings.Box then drawings.Box:Remove() end
        if drawings.Distance then drawings.Distance:Remove() end
        if drawings.Snapline then drawings.Snapline:Remove() end
    end
end)

-- ================== INITIALIZE ESP ==================
for _, plr in ipairs(Players:GetPlayers()) do
    if plr ~= player then createESP(plr) end
end

Players.PlayerAdded:Connect(function(plr)
    if plr ~= player then
        createESP(plr)
        plr.CharacterAdded:Connect(function()
            if espDrawings[plr] then
                for _, d in pairs(espDrawings[plr]) do
                    pcall(function() d:Remove() end)
                end
                espDrawings[plr] = nil
            end
            createESP(plr)
        end)
    end
end)

Players.PlayerRemoving:Connect(function(plr)
    if espDrawings[plr] then
        for _, d in pairs(espDrawings[plr]) do
            pcall(function() d:Remove() end)
        end
        espDrawings[plr] = nil
    end
end)

-- ================== MAIN LOOP ==================
RunService.RenderStepped:Connect(function()
    -- Update FOV Circle
    if settings.Aimbot.ShowFOV then
        fovCircle.Radius = (settings.Aimbot.FOV / 2) * (camera.ViewportSize.Y / 100)
        fovCircle.Position = Vector2.new(camera.ViewportSize.X / 2, camera.ViewportSize.Y / 2)
    end
    
    -- Update ESP
    for plr, drawings in pairs(espDrawings) do
        updateESP(plr, drawings)
    end
    
    -- AIMLOCK - SETIAP PLAYER DALAM FOV (KE KEPALA)
    if settings.Aimbot.Enabled then
        local targets = findTargetsInFOV()
        
        if #targets > 0 then
            -- Ambil target pertama (sudah diurutkan berdasarkan priority)
            local target = targets[1].player
            local head = targets[1].head
            
            if target and target.Character and head then
                -- Smooth aim (opsional, bisa langsung lookAt)
                camera.CFrame = CFrame.lookAt(camera.CFrame.Position, head.Position)
            end
        end
    end
end)

-- ================== WELCOME ==================
local function showWelcome()
    local welcomeGui = Instance.new("ScreenGui")
    welcomeGui.Name = "AngeHubWelcome"
    welcomeGui.Parent = CoreGui
    
    local welcomeFrame = Instance.new("Frame")
    welcomeFrame.Size = UDim2.new(0, 350, 0, 80)
    welcomeFrame.Position = UDim2.new(0.5, -175, 1, 80)
    welcomeFrame.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    welcomeFrame.BackgroundTransparency = 0.2
    welcomeFrame.BorderSizePixel = 0
    welcomeFrame.Parent = welcomeGui
    
    local welcomeCorner = Instance.new("UICorner")
    welcomeCorner.CornerRadius = UDim.new(0, 15)
    welcomeCorner.Parent = welcomeFrame
    
    local welcomeGradient = Instance.new("UIGradient")
    welcomeGradient.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(30, 0, 30)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 100, 255))
    })
    welcomeGradient.Rotation = 45
    welcomeGradient.Parent = welcomeFrame
    
    local welcomeIcon = Instance.new("ImageLabel")
    welcomeIcon.Size = UDim2.new(0, 50, 0, 50)
    welcomeIcon.Position = UDim2.new(0, 15, 0.5, -25)
    welcomeIcon.BackgroundTransparency = 1
    welcomeIcon.Image = "rbxassetid://131604521"
    welcomeIcon.ImageColor3 = Color3.fromRGB(255, 100, 255)
    welcomeIcon.ImageTransparency = 0.3
    welcomeIcon.Parent = welcomeFrame
    
    local welcomeText = Instance.new("TextLabel")
    welcomeText.Size = UDim2.new(1, -80, 1, 0)
    welcomeText.Position = UDim2.new(0, 75, 0, 0)
    welcomeText.BackgroundTransparency = 1
    welcomeText.TextColor3 = Color3.new(1, 1, 1)
    welcomeText.Text = "ANGE HUB\nAIMLOCK SETIAP PLAYER DALAM FOV! 😈"
    welcomeText.TextSize = 16
    welcomeText.Font = Enum.Font.GothamBold
    welcomeText.TextWrapped = true
    welcomeText.Parent = welcomeFrame
    
    local tweenIn = TweenService:Create(welcomeFrame, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
        {Position = UDim2.new(0.5, -175, 0.85, -40)})
    tweenIn:Play()
    tweenIn.Completed:Wait()
    task.wait(2.5)
    
    local tweenOut = TweenService:Create(welcomeFrame, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
        {Position = UDim2.new(0.5, -175, 1, 80)})
    tweenOut:Play()
    tweenOut.Completed:Wait()
    welcomeGui:Destroy()
end

showWelcome()
warn("✅ ANGE HUB - AIMLOCK SETIAP PLAYER DALAM FOV (KE KEPALA)!")
