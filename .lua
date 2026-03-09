print("Exp FarmLoaded")

local function missing(t, f, fallback)
    if type(f) == t then return f end
    return fallback
end

cloneref = missing("function", cloneref, function(...) return ... end)
writefile = missing("function", writefile)
readfile = missing("function", readfile)
isfile = missing("function", isfile, readfile and function(file)
    local success, result = pcall(function()
        return readfile(file)
    end)
    return success and result ~= nil and result ~= ""
end)
makefolder = missing("function", makefolder)

if not game:IsLoaded() then game.Loaded:Wait() end

Services = setmetatable({}, {
    __index = function(self, name)
        local success, cache = pcall(function()
            return cloneref(game:GetService(name))
        end)
        if success then
            rawset(self, name, cache)
            return cache
        else
            error("Invalid Roblox Service: " .. tostring(name))
        end
    end
})

local Players = Services.Players
local ReplicatedStorage = Services.ReplicatedStorage
local TeleportService = Services.TeleportService
local RunService = Services.RunService
local TweenService = Services.TweenService
local HttpService = Services.HttpService
local UserInputService = Services.UserInputService

local plr = Players.LocalPlayer
local myUserId = plr.UserId

PlaceId, JobId = game.PlaceId, game.JobId

local SCRIPT_URL = "https://pastebin.com/raw/Pkzkzphj"

queueteleport = missing("function", queue_on_teleport or (syn and syn.queue_on_teleport) or (fluxus and fluxus.queue_on_teleport))

if queueteleport then
    queueteleport('loadstring(game:HttpGet("' .. SCRIPT_URL .. '", true))()')
end


local packets = require(ReplicatedStorage.Modules.Packets)

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "ExpFarmGUI"
screenGui.ResetOnSpawn = false
screenGui.Parent = plr:WaitForChild("PlayerGui")

local mainFrame = Instance.new("Frame")
mainFrame.Name = "MainFrame"
mainFrame.Size = UDim2.new(0, 190, 0, 315)
mainFrame.Position = UDim2.new(0, 10, 0.5, -157)
mainFrame.BackgroundColor3 = Color3.fromRGB(25, 25, 35)
mainFrame.BorderSizePixel = 0
mainFrame.Active = true -- Для перетаскивания
mainFrame.Draggable = true -- Встроенная функция перетаскивания Roblox
mainFrame.Parent = screenGui

local mainCorner = Instance.new("UICorner")
mainCorner.CornerRadius = UDim.new(0, 8)
mainCorner.Parent = mainFrame

local mainBorder = Instance.new("UIStroke")
mainBorder.Color = Color3.fromRGB(150, 100, 255)
mainBorder.Thickness = 1.5
mainBorder.Transparency = 0
mainBorder.Parent = mainFrame

local title = Instance.new("TextLabel")
title.Name = "Title"
title.Size = UDim2.new(1, 0, 0, 28)
title.Position = UDim2.new(0, 0, 0, 0)
title.BackgroundTransparency = 1
title.Text = "AmethystHub · ExpFarm"
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.TextSize = 13
title.Font = Enum.Font.GothamBold
title.Parent = mainFrame

-- Добавляем кнопку для сброса позиции (опционально)
local resetButton = Instance.new("TextButton")
resetButton.Name = "ResetPosition"
resetButton.Size = UDim2.new(0, 16, 0, 16)
resetButton.Position = UDim2.new(1, -22, 0, 6)
resetButton.BackgroundColor3 = Color3.fromRGB(150, 100, 255)
resetButton.Text = "↻"
resetButton.TextColor3 = Color3.fromRGB(255, 255, 255)
resetButton.TextSize = 12
resetButton.Font = Enum.Font.GothamBold
resetButton.BorderSizePixel = 0
resetButton.Parent = mainFrame

local resetCorner = Instance.new("UICorner")
resetCorner.CornerRadius = UDim.new(1, 0)
resetCorner.Parent = resetButton

resetButton.MouseButton1Click:Connect(function()
    mainFrame.Position = UDim2.new(0, 10, 0.5, -157)
end)

-- Функция для сохранения позиции GUI
local CONFIG_FILE = "ExpFarmConfig.json"

local function saveGuiPosition()
    if writefile then
        local pos = mainFrame.Position
        config.guiPosition = {
            X = {Scale = pos.X.Scale, Offset = pos.X.Offset},
            Y = {Scale = pos.Y.Scale, Offset = pos.Y.Offset}
        }
        saveConfig(config)
    end
end

-- Загрузка сохраненной позиции
local function loadGuiPosition()
    if config.guiPosition then
        mainFrame.Position = UDim2.new(
            config.guiPosition.X.Scale, 
            config.guiPosition.X.Offset,
            config.guiPosition.Y.Scale, 
            config.guiPosition.Y.Offset
        )
    end
end

-- Отслеживание перемещения для сохранения позиции
local dragConn
mainFrame.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        if dragConn then
            dragConn:Disconnect()
        end
        dragConn = RunService.Heartbeat:Connect(function()
            saveGuiPosition()
        end)
    end
end)

mainFrame.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        if dragConn then
            dragConn:Disconnect()
            dragConn = nil
        end
        saveGuiPosition()
    end
end)

-- Альтернативный метод перетаскивания (более плавный)
local dragging = false
local dragInput
local dragStart
local startPos

local function updateDrag(input)
    if not dragging then return end
    
    local delta = input.Position - dragStart
    local newPos = UDim2.new(
        startPos.X.Scale,
        startPos.X.Offset + delta.X,
        startPos.Y.Scale,
        startPos.Y.Offset + delta.Y
    )
    
    -- Ограничиваем позицию, чтобы GUI не уходил за экран
    local viewportSize = workspace.CurrentCamera.ViewportSize
    local maxX = viewportSize.X - mainFrame.AbsoluteSize.X
    local maxY = viewportSize.Y - mainFrame.AbsoluteSize.Y
    
    newPos = UDim2.new(
        0,
        math.clamp(newPos.X.Offset, 0, maxX),
        0,
        math.clamp(newPos.Y.Offset, 0, maxY)
    )
    
    mainFrame.Position = newPos
end

mainFrame.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPos = mainFrame.Position
        
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                dragging = false
                saveGuiPosition()
            end
        end)
    end
end)

mainFrame.InputChanged:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
        dragInput = input
    end
end)

UserInputService.InputChanged:Connect(function(input)
    if input == dragInput and dragging then
        updateDrag(input)
    end
end)

-- Остальная часть вашего скрипта (без изменений)
local statsContainer = Instance.new("Frame")
statsContainer.Name = "StatsContainer"
statsContainer.Size = UDim2.new(1, -12, 0, 150)
statsContainer.Position = UDim2.new(0, 6, 0, 35)
statsContainer.BackgroundTransparency = 1
statsContainer.Parent = mainFrame

local statsLayout = Instance.new("UIListLayout")
statsLayout.Padding = UDim.new(0, 5)
statsLayout.SortOrder = Enum.SortOrder.LayoutOrder
statsLayout.Parent = statsContainer

local logsContainer = Instance.new("Frame")
logsContainer.Name = "LogsContainer"
logsContainer.Size = UDim2.new(1, -12, 0, 135)
logsContainer.Position = UDim2.new(0, 6, 1, -140)
logsContainer.BackgroundColor3 = Color3.fromRGB(20, 20, 28)
logsContainer.BorderSizePixel = 0
logsContainer.Parent = mainFrame

local logsCorner = Instance.new("UICorner")
logsCorner.CornerRadius = UDim.new(0, 8)
logsCorner.Parent = logsContainer

local logsBorder = Instance.new("UIStroke")
logsBorder.Color = Color3.fromRGB(100, 50, 200)
logsBorder.Thickness = 1.5
logsBorder.Transparency = 0
logsBorder.Parent = logsContainer

local logsTitle = Instance.new("TextLabel")
logsTitle.Name = "LogsTitle"
logsTitle.Size = UDim2.new(1, 0, 0, 20)
logsTitle.Position = UDim2.new(0, 0, 0, 0)
logsTitle.BackgroundTransparency = 1
logsTitle.Text = "LOGS"
logsTitle.TextColor3 = Color3.fromRGB(200, 200, 200)
logsTitle.TextSize = 10
logsTitle.Font = Enum.Font.GothamBold
logsTitle.TextXAlignment = Enum.TextXAlignment.Left
logsTitle.Parent = logsContainer

local logsTitlePadding = Instance.new("UIPadding")
logsTitlePadding.PaddingLeft = UDim.new(0, 6)
logsTitlePadding.PaddingTop = UDim.new(0, 4)
logsTitlePadding.Parent = logsTitle

local scrollFrame = Instance.new("ScrollingFrame")
scrollFrame.Name = "ScrollFrame"
scrollFrame.Size = UDim2.new(1, -6, 1, -24)
scrollFrame.Position = UDim2.new(0, 3, 0, 20)
scrollFrame.BackgroundTransparency = 1
scrollFrame.BorderSizePixel = 0
scrollFrame.ScrollBarThickness = 3
scrollFrame.ScrollBarImageColor3 = Color3.fromRGB(150, 100, 255)
scrollFrame.Parent = logsContainer

local listLayout = Instance.new("UIListLayout")
listLayout.Padding = UDim.new(0, 2)
listLayout.SortOrder = Enum.SortOrder.LayoutOrder
listLayout.Parent = scrollFrame

local padding = Instance.new("UIPadding")
padding.PaddingTop = UDim.new(0, 3)
padding.PaddingLeft = UDim.new(0, 3)
padding.PaddingRight = UDim.new(0, 3)
padding.PaddingBottom = UDim.new(0, 3)
padding.Parent = scrollFrame

local function createStatModule(name, iconAssetId, value, status, layoutOrder, hasProgressBar)
    hasProgressBar = hasProgressBar or false
    local module = Instance.new("Frame")
    module.Name = name .. "Module"
    module.Size = UDim2.new(1, 0, 0, hasProgressBar and 50 or 38)
    module.BackgroundColor3 = Color3.fromRGB(30, 30, 42)
    module.BorderSizePixel = 0
    module.LayoutOrder = layoutOrder
    module.Parent = statsContainer
    
    local moduleCorner = Instance.new("UICorner")
    moduleCorner.CornerRadius = UDim.new(0, 6)
    moduleCorner.Parent = module
    
    local moduleBorder = Instance.new("UIStroke")
    moduleBorder.Color = Color3.fromRGB(100, 50, 200)
    moduleBorder.Thickness = 1
    moduleBorder.Transparency = 0
    moduleBorder.Parent = module
    
    local iconLabel = Instance.new("ImageLabel")
    iconLabel.Name = "Icon"
    iconLabel.Size = UDim2.new(0, 32, 0, 32)
    iconLabel.Position = UDim2.new(0, 6, 0.5, -16)
    iconLabel.BackgroundTransparency = 1
    iconLabel.BorderSizePixel = 0
    iconLabel.ScaleType = Enum.ScaleType.Fit
    iconLabel.Image = iconAssetId
    iconLabel.Parent = module
    
    local label = Instance.new("TextLabel")
    label.Name = "Label"
    label.Size = UDim2.new(0, 90, 0, 9)
    label.Position = UDim2.new(0, 44, 0, 5)
    label.BackgroundTransparency = 1
    label.Text = name
    label.TextColor3 = Color3.fromRGB(180, 180, 180)
    label.TextSize = 8
    label.Font = Enum.Font.GothamBold
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.Parent = module
    
    local valueLabel = Instance.new("TextLabel")
    valueLabel.Name = "Value"
    valueLabel.Size = UDim2.new(0, 100, 0, 14)
    valueLabel.Position = UDim2.new(0, 44, 0, 14)
    valueLabel.BackgroundTransparency = 1
    valueLabel.Text = tostring(value)
    valueLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
    valueLabel.TextSize = 11
    valueLabel.Font = Enum.Font.Gotham
    valueLabel.TextXAlignment = Enum.TextXAlignment.Left
    valueLabel.Parent = module
    
    if hasProgressBar then
        local progressBarContainer = Instance.new("Frame")
        progressBarContainer.Name = "ProgressBarContainer"
        progressBarContainer.Size = UDim2.new(1, -12, 0, 6)
        progressBarContainer.Position = UDim2.new(0, 6, 1, -9)
        progressBarContainer.BackgroundTransparency = 1
        progressBarContainer.Parent = module
        
        local progressLayout = Instance.new("UIListLayout")
        progressLayout.FillDirection = Enum.FillDirection.Horizontal
        progressLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
        progressLayout.VerticalAlignment = Enum.VerticalAlignment.Center
        progressLayout.Padding = UDim.new(0, 1)
        progressLayout.SortOrder = Enum.SortOrder.LayoutOrder
        progressLayout.Parent = progressBarContainer
        
        for i = 1, 20 do
            local segment = Instance.new("Frame")
            segment.Name = "Segment" .. i
            segment.Size = UDim2.new(1/20, -1, 0, 4)
            segment.BackgroundColor3 = Color3.fromRGB(20, 20, 30)
            segment.BorderSizePixel = 0
            segment.LayoutOrder = i
            segment.Parent = progressBarContainer
            
            local segmentCorner = Instance.new("UICorner")
            segmentCorner.CornerRadius = UDim.new(0, 2)
            segmentCorner.Parent = segment
        end
    end
    
    if status ~= nil then
        local statusIndicator = Instance.new("Frame")
        statusIndicator.Name = "StatusIndicator"
        statusIndicator.Size = UDim2.new(0, 8, 0, 8)
        statusIndicator.Position = UDim2.new(1, -14, 0.5, -4)
        statusIndicator.BackgroundColor3 = status and Color3.fromRGB(0, 255, 0) or Color3.fromRGB(255, 100, 100)
        statusIndicator.BorderSizePixel = 0
        statusIndicator.Parent = module
        
        local statusCorner = Instance.new("UICorner")
        statusCorner.CornerRadius = UDim.new(1, 0)
        statusCorner.Parent = statusIndicator
    end
    
    return module
end

local function loadConfig()
    local defaultConfig = {
        autoMojo = false
    }
    
    if isfile and readfile and isfile(CONFIG_FILE) then
        local success, config = pcall(function()
            return HttpService:JSONDecode(readfile(CONFIG_FILE))
        end)
        if success and config then
            return config
        end
    end
    return defaultConfig
end

local function saveConfig(config)
    if writefile then
        local success, json = pcall(function()
            return HttpService:JSONEncode(config)
        end)
        if success and json then
            pcall(function()
                writefile(CONFIG_FILE, json)
            end)
        end
    end
end

local config = loadConfig()

local levelModule = createStatModule("LEVEL", "rbxassetid://8587689304", "Lvl 0", nil, 1, true)
local coinsModule = createStatModule("COINS", "rbxassetid://367621668", "0", true, 2, false)
local mojosModule = createStatModule("MOJOS", "rbxassetid://80993270685237", "0", nil, 3, false)

local mojosValueLabel = mojosModule:FindFirstChild("Value")
if mojosValueLabel then
    mojosValueLabel.Size = UDim2.new(0, 55, 0, 14)
end

local autoMojoToggle = nil
local autoMojoRunning = false
local farmLoopRunning = false
local function createAutoMojoToggle(module)
    local autoMojoLabel = Instance.new("TextLabel")
    autoMojoLabel.Name = "AutoMojoLabel"
    autoMojoLabel.Size = UDim2.new(0, 40, 0, 12)
    autoMojoLabel.Position = UDim2.new(0, 103, 0, 14)
    autoMojoLabel.BackgroundTransparency = 1
    autoMojoLabel.Text = "AutoMojo"
    autoMojoLabel.TextColor3 = Color3.fromRGB(180, 180, 180)
    autoMojoLabel.TextSize = 8
    autoMojoLabel.Font = Enum.Font.GothamBold
    autoMojoLabel.TextXAlignment = Enum.TextXAlignment.Left
    autoMojoLabel.Parent = module
    
    local toggleBackground = Instance.new("Frame")
    toggleBackground.Name = "ToggleBackground"
    toggleBackground.Size = UDim2.new(0, 28, 0, 18)
    toggleBackground.Position = UDim2.new(0, 145, 0.5, -9)
    toggleBackground.BackgroundColor3 = config.autoMojo and Color3.fromRGB(76, 175, 80) or Color3.fromRGB(30, 30, 42)
    toggleBackground.BorderSizePixel = 0
    toggleBackground.ZIndex = 2
    toggleBackground.Parent = module
    
    local toggleCorner = Instance.new("UICorner")
    toggleCorner.CornerRadius = UDim.new(1, 0)
    toggleCorner.Parent = toggleBackground
    
    local toggleBorder = Instance.new("UIStroke")
    toggleBorder.Color = Color3.fromRGB(100, 50, 200)
    toggleBorder.Thickness = 1
    toggleBorder.Transparency = 0
    toggleBorder.Parent = toggleBackground
    
    local toggleCircle = Instance.new("Frame")
    toggleCircle.Name = "ToggleCircle"
    toggleCircle.Size = UDim2.new(0, 14, 0, 14)
    toggleCircle.Position = config.autoMojo and UDim2.new(1, -16, 0.5, -7) or UDim2.new(0, 2, 0.5, -7)
    toggleCircle.BackgroundColor3 = config.autoMojo and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(120, 120, 120)
    toggleCircle.BorderSizePixel = 0
    toggleCircle.ZIndex = 3
    toggleCircle.Parent = toggleBackground
    
    local circleCorner = Instance.new("UICorner")
    circleCorner.CornerRadius = UDim.new(1, 0)
    circleCorner.Parent = toggleCircle
    
    local toggleButton = Instance.new("TextButton")
    toggleButton.Name = "ToggleButton"
    toggleButton.Size = UDim2.new(1, 0, 1, 0)
    toggleButton.Position = UDim2.new(0, 0, 0, 0)
    toggleButton.BackgroundTransparency = 1
    toggleButton.Text = ""
    toggleButton.ZIndex = 4
    toggleButton.Parent = toggleBackground
    
    toggleButton.MouseButton1Click:Connect(function()
        config.autoMojo = not config.autoMojo
        
        local targetPosition = config.autoMojo and UDim2.new(1, -16, 0.5, -7) or UDim2.new(0, 2, 0.5, -7)
        local targetBackgroundColor = config.autoMojo and Color3.fromRGB(76, 175, 80) or Color3.fromRGB(30, 30, 42)
        local targetCircleColor = config.autoMojo and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(120, 120, 120)
        
        local tweenInfo = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
        
        local positionTween = TweenService:Create(toggleCircle, tweenInfo, {Position = targetPosition})
        local backgroundTween = TweenService:Create(toggleBackground, tweenInfo, {BackgroundColor3 = targetBackgroundColor})
        local circleTween = TweenService:Create(toggleCircle, tweenInfo, {BackgroundColor3 = targetCircleColor})
        
        positionTween:Play()
        backgroundTween:Play()
        circleTween:Play()
        
        saveConfig(config)
        addLog("AutoMojo: " .. (config.autoMojo and "ENABLED" or "DISABLED"), config.autoMojo and Color3.fromRGB(0, 255, 0) or Color3.fromRGB(255, 100, 100))
    end)
    
    autoMojoToggle = toggleButton
    return toggleButton
end

createAutoMojoToggle(mojosModule)

local function updateStat(moduleName, value, status, progress)
    local module = statsContainer:FindFirstChild(moduleName .. "Module")
    if module then
        local valueLabel = module:FindFirstChild("Value")
        if valueLabel then
            valueLabel.Text = tostring(value)
        end
        
        if status ~= nil then
            local statusIndicator = module:FindFirstChild("StatusIndicator")
            if statusIndicator then
                statusIndicator.BackgroundColor3 = status and Color3.fromRGB(0, 255, 0) or Color3.fromRGB(255, 100, 100)
            end
        end
        
        if progress ~= nil then
            local progressBarContainer = module:FindFirstChild("ProgressBarContainer")
            if progressBarContainer then
                local segmentCount = 20
                progress = math.clamp(progress, 0, 1)
                local filledSegments = math.floor(progress * segmentCount + 0.5)
                filledSegments = math.min(segmentCount, math.max(0, filledSegments))
                
                for i = 1, segmentCount do
                    local segment = progressBarContainer:FindFirstChild("Segment" .. i)
                    if segment then
                        if i <= filledSegments then
                            segment.BackgroundColor3 = Color3.fromRGB(150, 100, 255)
                        else
                            segment.BackgroundColor3 = Color3.fromRGB(20, 20, 30)
                        end
                    end
                end
            end
        end
    end
end

local lastUpdatableLog = nil

local function addLog(message, color, updatable)
    color = color or Color3.fromRGB(200, 200, 200)
    updatable = updatable or false
    
    if updatable and lastUpdatableLog and lastUpdatableLog.Parent then
        lastUpdatableLog.Text = "[" .. os.date("%H:%M:%S") .. "] " .. message
        lastUpdatableLog.TextColor3 = color
        
        local textSize = game:GetService("TextService"):GetTextSize(
            lastUpdatableLog.Text,
            lastUpdatableLog.TextSize,
            lastUpdatableLog.Font,
            Vector2.new(scrollFrame.AbsoluteSize.X - 12, math.huge)
        )
        lastUpdatableLog.Size = UDim2.new(1, -6, 0, math.max(15, textSize.Y + 2))
        
        scrollFrame.CanvasSize = UDim2.new(0, 0, 0, listLayout.AbsoluteContentSize.Y + 10)
        scrollFrame.CanvasPosition = Vector2.new(0, scrollFrame.AbsoluteCanvasSize.Y)
        
        return
    end
    
    local logLabel = Instance.new("TextLabel")
    logLabel.Size = UDim2.new(1, -6, 0, 15)
    logLabel.BackgroundTransparency = 1
    logLabel.Text = "[" .. os.date("%H:%M:%S") .. "] " .. message
    logLabel.TextColor3 = color
    logLabel.TextSize = 9
    logLabel.Font = Enum.Font.Gotham
    logLabel.TextXAlignment = Enum.TextXAlignment.Left
    logLabel.TextWrapped = true
    logLabel.Parent = scrollFrame
    
    if updatable then
        lastUpdatableLog = logLabel
    end
    
    local textSize = game:GetService("TextService"):GetTextSize(
        logLabel.Text,
        logLabel.TextSize,
        logLabel.Font,
        Vector2.new(scrollFrame.AbsoluteSize.X - 12, math.huge)
    )
    logLabel.Size = UDim2.new(1, -6, 0, math.max(15, textSize.Y + 2))
    
    scrollFrame.CanvasSize = UDim2.new(0, 0, 0, listLayout.AbsoluteContentSize.Y + 10)
    
    task.wait(0.1)
    scrollFrame.CanvasPosition = Vector2.new(0, scrollFrame.AbsoluteCanvasSize.Y)
    
    print("[ExpFarm] " .. message)
end

local function clearUpdatableLog()
    lastUpdatableLog = nil
end

listLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
    scrollFrame.CanvasSize = UDim2.new(0, 0, 0, listLayout.AbsoluteContentSize.Y + 10)
end)
local function getPlayerLevel()
    local success, result = pcall(function()
        local topbar = plr.PlayerGui:FindFirstChild("Topbar")
        if topbar then
            local topbarInner = topbar:FindFirstChild("Topbar")
            if topbarInner then
                local right = topbarInner:FindFirstChild("Right")
                if right then
                    local level = right:FindFirstChild("Level")
                    if level then
                        local levelText = level:FindFirstChild("Level")
                        if levelText then
                            local levelStr = levelText.Text
                            local levelNum = levelStr:match("%d+")
                            return levelNum and tonumber(levelNum) or 0
                        end
                    end
                end
            end
        end
        return 0
    end)
    return success and result or 0
end

local function getPlayerCoins()
    local success, result = pcall(function()
        local mainGui = plr.PlayerGui:FindFirstChild("MainGui")
        if mainGui then
            local leftPanel = mainGui:FindFirstChild("LeftPanel")
            if leftPanel then
                local shop = leftPanel:FindFirstChild("Shop")
                if shop then
                    local coinsText = shop:FindFirstChild("CoinsText")
                    if coinsText then
                        local coinText = coinsText.Text:gsub(",", ""):gsub("%s+", "")
                        local value = tonumber(coinText)
                        return value or 0
                    end
                end
            end
        end
        return 0
    end)
    return success and result or 0
end

local function getPlayerMojos()
    local success, result = pcall(function()
        local topbar = plr.PlayerGui:FindFirstChild("Topbar")
        if topbar then
            local topbarInner = topbar:FindFirstChild("Topbar")
            if topbarInner then
                local left = topbarInner:FindFirstChild("Left")
                if left then
                    local mojo = left:FindFirstChild("Mojo")
                    if mojo then
                        local label = mojo:FindFirstChild("Label")
                        if label then
                            local mojoText = label.Text
                            local mojoNum = mojoText:gsub(",", ""):gsub("%s+", ""):match("%d+")
                            return mojoNum and tonumber(mojoNum) or 0
                        end
                    end
                end
            end
        end
        return 0
    end)
    return success and result or 0
end

local function getLevelProgress()
    local success, progress = pcall(function()
        local topbar = plr.PlayerGui:FindFirstChild("Topbar")
        if topbar then
            local topbarInner = topbar:FindFirstChild("Topbar")
            if topbarInner then
                local right = topbarInner:FindFirstChild("Right")
                if right then
                    local level = right:FindFirstChild("Level")
                    if level then
                        for _, child in ipairs(level:GetDescendants()) do
                            if child:IsA("Frame") or child:IsA("ImageLabel") then
                                local sizeX = child.Size.X
                                if sizeX.Scale > 0.01 and sizeX.Scale <= 1 then
                                    local parentName = (child.Parent and child.Parent.Name:lower()) or ""
                                    local childName = child.Name:lower()
                                    if parentName:find("progress") or parentName:find("bar") or parentName:find("fill") or 
                                       childName:find("progress") or childName:find("bar") or childName:find("fill") then
                                        return math.clamp(sizeX.Scale, 0, 1)
                                    end
                                end
                            end
                        end
                        
                        local progressBar = level:FindFirstChild("ProgressBar") or level:FindFirstChild("Slider") or 
                                          level:FindFirstChild("Progress") or level:FindFirstChild("Bar") or
                                          level:FindFirstChild("Fill")
                        if progressBar then
                            for _, fill in ipairs(progressBar:GetDescendants()) do
                                if fill:IsA("Frame") or fill:IsA("ImageLabel") then
                                    local fillSize = fill.Size.X
                                    if fillSize.Scale > 0.01 and fillSize.Scale <= 1 then
                                        return math.clamp(fillSize.Scale, 0, 1)
                                    end
                                end
                            end
                            
                            local fill = progressBar:FindFirstChild("Fill") or progressBar:FindFirstChild("Bar") or 
                                        progressBar:FindFirstChildOfClass("Frame")
                            if fill then
                                local fillSize = fill.Size.X
                                if fillSize.Scale > 0.01 then
                                    return math.clamp(fillSize.Scale, 0, 1)
                                end
                            end
                        end
                    end
                end
            end
        end
        return 0
    end)
    return success and progress or 0
end

local function rejoinServer()
    addLog("Rejoining server...", Color3.fromRGB(200, 200, 200))
    TeleportService = Services.TeleportService
    PlaceId, JobId = game.PlaceId, game.JobId
    Players = Services.Players
    Players.LocalPlayer:Kick("\nRejoining...")
    wait()
    TeleportService:Teleport(PlaceId, Players.LocalPlayer)
end

local function executeAutoMojo()
    if autoMojoRunning then
        return
    end
    autoMojoRunning = true
    farmLoopRunning = false
    
    addLog("AutoMojo: Level 100 reached! Starting rebirth process...", Color3.fromRGB(0, 255, 255))
    
    task.spawn(function()
        if packets.Rebirth and packets.Rebirth.send then
            packets.Rebirth.send()
            addLog("AutoMojo: Rebirth executed", Color3.fromRGB(0, 255, 0))
            task.wait(2)
        else
            addLog("AutoMojo: ERROR: Rebirth packet not found!", Color3.fromRGB(255, 0, 0))
            autoMojoRunning = false
            return
        end
        
        local rs = ReplicatedStorage
        if rs:FindFirstChild("Events") then
            local spawnEvent = rs.Events:FindFirstChild("SpawnFirst")
            if spawnEvent then
                spawnEvent:InvokeServer(false)
                task.spawn(function()
                    local character = plr.Character or plr.CharacterAdded:Wait()
                    task.wait(0.3)
                    
                    local camera = workspace.CurrentCamera
                    if camera then
                        local humanoid = character:FindFirstChildOfClass("Humanoid")
                        local rootPart = character:FindFirstChild("HumanoidRootPart")
                        
                        if humanoid and rootPart then
                            camera.CameraType = Enum.CameraType.Custom
                            camera.FieldOfView = 70
                            camera.CameraSubject = humanoid
                            camera.CFrame = rootPart.CFrame * CFrame.new(0, 2, 10) * CFrame.Angles(math.rad(-10), 0, 0)
                            
                            task.wait(0.2)
                            camera.CameraSubject = nil
                            task.wait(0.05)
                            camera.CameraSubject = humanoid
                            
                            if plr.Character then
                                plr.Character:FindFirstChildOfClass("Humanoid").CameraOffset = Vector3.new(0, 0, 0)
                            end
                        end
                    end
                    
                    task.wait(0.2)
                    local playerGui = plr:FindFirstChild("PlayerGui")
                    if playerGui then
                        for _, gui in ipairs(playerGui:GetChildren()) do
                            if gui:IsA("ScreenGui") then
                                local name = gui.Name:lower()
                                if name:find("spawn") or name:find("select") or (name:find("menu") and (name:find("select") or name:find("spawn"))) then
                                    gui.Enabled = false
                                end
                            end
                        end
                        
                        local mainGui = playerGui:FindFirstChild("MainGui")
                        if mainGui then
                            if mainGui:IsA("ScreenGui") then
                                mainGui.Enabled = true
                            elseif mainGui:IsA("Folder") or mainGui:IsA("Frame") then
                                local parent = mainGui.Parent
                                if parent and parent:IsA("ScreenGui") then
                                    parent.Enabled = true
                                end
                            end
                        end
                    end
                    
                    task.wait(0.1)
                    if character:FindFirstChild("HumanoidRootPart") then
                        local humanoid = character:FindFirstChildOfClass("Humanoid")
                        if humanoid then
                            camera.CameraSubject = nil
                            task.wait(0.05)
                            camera.CameraSubject = humanoid
                            if plr.Character:FindFirstChildOfClass("Humanoid") then
                                plr.Character:FindFirstChildOfClass("Humanoid").CameraOffset = Vector3.new(0, 0, 0)
                            end
                        end
                    end
                end)
                addLog("AutoMojo: Spawned in world", Color3.fromRGB(0, 255, 0))
                task.wait(2)
                
                local character = plr.Character
                if not character then
                    character = plr.CharacterAdded:Wait()
                end
                character:WaitForChild("HumanoidRootPart")
                task.wait(1)
                
                local coins = getPlayerCoins()
                addLog("AutoMojo: Checking coins... Current: " .. tostring(coins), Color3.fromRGB(200, 200, 200))
                
                if coins < 234 then
                    addLog("AutoMojo: ERROR: Not enough coins! Required: 234, Current: " .. tostring(coins), Color3.fromRGB(255, 0, 0))
                    task.wait(1)
                    plr:Kick("not enough coins to buy ingredients")
                    autoMojoRunning = false
                    return
                end
                
                addLog("AutoMojo: Coins check passed! Purchasing ingredients...", Color3.fromRGB(0, 255, 0))
                
                if packets.PurchaseFromShop and packets.PurchaseFromShop.send then
                    addLog("AutoMojo: Purchasing 12 gold...", Color3.fromRGB(200, 200, 200))
                    for i = 1, 12 do
                        packets.PurchaseFromShop.send(597)
                        task.wait(0.1)
                    end
                    task.wait(0.1)
                    addLog("AutoMojo: Purchased 12 gold", Color3.fromRGB(0, 255, 0))
                    
                    addLog("AutoMojo: Purchasing 3 crystal chunks...", Color3.fromRGB(200, 200, 200))
                    for i = 1, 3 do
                        packets.PurchaseFromShop.send(436)
                        task.wait(0.1)
                    end
                    task.wait(0.1)
                    addLog("AutoMojo: Purchased 3 crystal chunks", Color3.fromRGB(0, 255, 0))
                else
                    addLog("AutoMojo: ERROR: PurchaseFromShop packet not found!", Color3.fromRGB(255, 0, 0))
                end
                
                task.wait(0.3)
                
                addLog("AutoMojo: Crafting God Axe...", Color3.fromRGB(200, 200, 200))
                if packets.CraftItem and packets.CraftItem.send then
                    packets.CraftItem.send(454)
                    task.wait(0.1)
                    addLog("AutoMojo: God Axe crafted", Color3.fromRGB(0, 255, 0))
                else
                    addLog("AutoMojo: ERROR: CraftItem packet not found!", Color3.fromRGB(255, 0, 0))
                end
                
                task.wait(1)
                addLog("AutoMojo: Rejoining server...", Color3.fromRGB(200, 200, 200))
                rejoinServer()
            else
                addLog("AutoMojo: ERROR: SpawnFirst event not found!", Color3.fromRGB(255, 0, 0))
                autoMojoRunning = false
            end
        else
            addLog("AutoMojo: ERROR: Events not found!", Color3.fromRGB(255, 0, 0))
            autoMojoRunning = false
        end
    end)
end

local function updateGameStats()
    task.spawn(function()
        while true do
            local level = getPlayerLevel()
            if level > 0 then
                local bars = math.floor((level - 1) / 5) + 1
                local progress = bars / 20
                if progress < 0.05 then
                    progress = 0.05
                end
                updateStat("LEVEL", "Lvl " .. level, nil, progress)
                
                if config.autoMojo and level >= 100 and not autoMojoRunning then
                    executeAutoMojo()
                end
            else
                updateStat("LEVEL", "Lvl 0", nil, 0)
            end
            
            local coins = getPlayerCoins()
            local coinsFormatted
            if coins >= 1000000 then
                coinsFormatted = string.format("%.1fM", coins / 1000000)
            elseif coins >= 1000 then
                coinsFormatted = string.format("%.1fK", coins / 1000)
            else
                coinsFormatted = tostring(coins)
            end
            updateStat("COINS", coinsFormatted, coins >= 0)
            
            local mojos = getPlayerMojos()
            updateStat("MOJOS", tostring(mojos), mojos >= 0)
            
            task.wait(0.2)
        end
    end)
end

addLog("Script initialized", Color3.fromRGB(0, 255, 0))
if config.autoMojo then
    addLog("AutoMojo: ENABLED (loaded from config)", Color3.fromRGB(0, 255, 0))
else
    addLog("AutoMojo: DISABLED (default)", Color3.fromRGB(200, 200, 200))
end

-- Загружаем сохраненную позицию GUI
loadGuiPosition()

local spawnCooldown = 130
local lastSpawnTime = tick()
local joinTime = tick()

if plr.Character then
    lastSpawnTime = tick()
end

plr.CharacterAdded:Connect(function()
    lastSpawnTime = tick()
end)

local function findBeds()
    local beds = {}
    if workspace:FindFirstChild("Deployables") then
        for _, deployable in ipairs(workspace.Deployables:GetChildren()) do
            if deployable:IsA("Model") and (deployable.Name:find("Bed") or deployable.Name:find("bed")) then
                table.insert(beds, deployable)
            end
        end
    end
    return beds
end

local function checkMyBed()
    local myBeds = {}
    
    for _, obj in pairs(workspace.Deployables:GetDescendants()) do
        if obj.Name:find("Bed") then
            local owner = obj:GetAttribute("owner")
            if owner and owner == myUserId then
                local pos = obj.PrimaryPart and obj.PrimaryPart.Position or (obj:FindFirstChildWhichIsA("BasePart") and obj:FindFirstChildWhichIsA("BasePart").Position)
                table.insert(myBeds, {
                    Bed = obj,
                    Position = pos or Vector3.new(0,0,0),
                    Path = obj:GetFullName(),
                    EntityID = obj:GetAttribute("EntityID")
                })
            end
        end
    end
    
    return myBeds
end

local function findAncientTree()
    local trees = {}
    
    if workspace:FindFirstChild("Resources") then
        for _, resource in ipairs(workspace.Resources:GetChildren()) do
            if resource:IsA("Model") then
                local name = resource.Name:lower()
                if name:find("ancient") and name:find("tree") then
                    local entityID = resource:GetAttribute("EntityID")
                    local primaryPart = resource.PrimaryPart or resource:FindFirstChildWhichIsA("BasePart")
                    if entityID and primaryPart then
                        table.insert(trees, {
                            Model = resource,
                            Position = primaryPart.Position,
                            EntityID = entityID
                        })
                    end
                end
            end
        end
    end
    
    for _, obj in ipairs(workspace:GetChildren()) do
        if obj:IsA("Model") then
            local name = obj.Name:lower()
            if name:find("ancient") and name:find("tree") then
                local entityID = obj:GetAttribute("EntityID")
                local primaryPart = obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart")
                if entityID and primaryPart then
                    table.insert(trees, {
                        Model = obj,
                        Position = primaryPart.Position,
                        EntityID = entityID
                    })
                end
            end
        end
    end
    
    if #trees > 0 and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") then
        local rootPart = plr.Character.HumanoidRootPart
        table.sort(trees, function(a, b)
            return (a.Position - rootPart.Position).Magnitude < (b.Position - rootPart.Position).Magnitude
        end)
    end
    
    return trees
end

local function moveToPosition(targetPosition, distanceThreshold)
    distanceThreshold = distanceThreshold or 5
    local character = plr.Character
    if not character then return false end
    
    local humanoid = character:FindFirstChild("Humanoid")
    local rootPart = character:FindFirstChild("HumanoidRootPart")
    if not humanoid or not rootPart then return false end
    
    local distance = (rootPart.Position - targetPosition).Magnitude
    if distance <= distanceThreshold then
        return true
    end
    
    humanoid:MoveTo(targetPosition)
    
    local startTime = tick()
    while tick() - startTime < 30 do
        if not humanoid or not rootPart then break end
        
        distance = (rootPart.Position - targetPosition).Magnitude
        if distance <= distanceThreshold then
            return true
        end
        
        humanoid:MoveTo(targetPosition)
        task.wait(0.1)
    end
    
    return distance <= distanceThreshold
end

local function breakTree(entityID)
    if packets.SwingTool and packets.SwingTool.send then
        packets.SwingTool.send({entityID})
        return true
    end
    return false
end

local collectedEssenceIDs = {}

local function collectEssence()
    local collected = 0
    
    if workspace:FindFirstChild("Items") then
        for _, item in ipairs(workspace.Items:GetChildren()) do
            if item:IsA("BasePart") or item:IsA("MeshPart") then
                local itemName = item.Name:lower()
                if itemName:find("essence") then
                    local entityID = item:GetAttribute("EntityID")
                    if entityID and not collectedEssenceIDs[entityID] then
                        if packets.Pickup and packets.Pickup.send then
                            packets.Pickup.send(entityID)
                            collectedEssenceIDs[entityID] = true
                            collected = collected + 1
                        end
                    end
                end
            end
        end
    end
    
    return collected
end

local function spawnOnBed()
    local currentTime = tick()
    local timeSinceJoin = currentTime - joinTime
    local timeSinceSpawn = currentTime - lastSpawnTime
    local remainingFromJoin = math.max(0, spawnCooldown - timeSinceJoin)
    local remainingFromSpawn = math.max(0, spawnCooldown - timeSinceSpawn)
    local remainingTime = math.max(remainingFromJoin, remainingFromSpawn)
    
    if remainingTime > 0 then
        addLog("Cooldown: " .. math.ceil(remainingTime) .. " seconds remaining", Color3.fromRGB(255, 165, 0))
        return false
    end
    
    local beds = findBeds()
    if #beds == 0 then
        addLog("No beds found in the world. Place a bed first!", Color3.fromRGB(255, 0, 0))
        return false
    end
    
    local rs = game:GetService("ReplicatedStorage")
    if rs:FindFirstChild("Events") then
        local spawnEvent = rs.Events:FindFirstChild("SpawnFirst")
        if spawnEvent then
            lastSpawnTime = tick()
            spawnEvent:InvokeServer(true)
            
            task.spawn(function()
                local character = plr.Character or plr.CharacterAdded:Wait()
                task.wait(0.3)
                
                local camera = workspace.CurrentCamera
                if camera then
                    local humanoid = character:FindFirstChildOfClass("Humanoid")
                    local rootPart = character:FindFirstChild("HumanoidRootPart")
                    
                    if humanoid and rootPart then
                        camera.CameraType = Enum.CameraType.Custom
                        camera.FieldOfView = 70
                        camera.CameraSubject = humanoid
                        camera.CFrame = rootPart.CFrame * CFrame.new(0, 2, 10) * CFrame.Angles(math.rad(-10), 0, 0)
                        
                        task.wait(0.2)
                        camera.CameraSubject = nil
                        task.wait(0.05)
                        camera.CameraSubject = humanoid
                        
                        if plr.Character then
                            plr.Character:FindFirstChildOfClass("Humanoid").CameraOffset = Vector3.new(0, 0, 0)
                        end
                    end
                end
                
                task.wait(0.2)
                local playerGui = plr:FindFirstChild("PlayerGui")
                if playerGui then
                    for _, gui in ipairs(playerGui:GetChildren()) do
                        if gui:IsA("ScreenGui") then
                            local name = gui.Name:lower()
                            if name:find("spawn") or name:find("select") or (name:find("menu") and (name:find("select") or name:find("spawn"))) then
                                gui.Enabled = false
                            end
                        end
                    end
                    
                    local mainGui = playerGui:FindFirstChild("MainGui")
                    if mainGui then
                        if mainGui:IsA("ScreenGui") then
                            mainGui.Enabled = true
                        elseif mainGui:IsA("Folder") or mainGui:IsA("Frame") then
                            local parent = mainGui.Parent
                            if parent and parent:IsA("ScreenGui") then
                                parent.Enabled = true
                            end
                        end
                    end
                end
                
                task.wait(0.1)
                if character:FindFirstChild("HumanoidRootPart") then
                    local humanoid = character:FindFirstChildOfClass("Humanoid")
                    if humanoid then
                        camera.CameraSubject = nil
                        task.wait(0.05)
                        camera.CameraSubject = humanoid
                        if plr.Character:FindFirstChildOfClass("Humanoid") then
                            plr.Character:FindFirstChildOfClass("Humanoid").CameraOffset = Vector3.new(0, 0, 0)
                        end
                    end
                end
            end)
            
            addLog("Bed spawn requested!", Color3.fromRGB(0, 255, 0))
            return true
        end
    end
    return false
end

local function farmLoop()
    if farmLoopRunning then
        addLog("Farm loop already running!", Color3.fromRGB(255, 165, 0))
        return
    end
    farmLoopRunning = true
    
    addLog("Starting farm cycle...", Color3.fromRGB(0, 255, 255))
    -- Abort immediately if AutoMojo conditions are met at cycle start
    if config.autoMojo and (autoMojoRunning or getPlayerLevel() >= 100) then
        addLog("Level 100 detected. Switching to AutoMojo...", Color3.fromRGB(0, 255, 255))
        if not autoMojoRunning then
            executeAutoMojo()
        end
        farmLoopRunning = false
        return
    end
    
    addLog("Checking for bed...", Color3.fromRGB(200, 200, 200))
    local beds = checkMyBed()
    if #beds == 0 then
        addLog("ERROR: No bed found! UserId: " .. tostring(myUserId), Color3.fromRGB(255, 0, 0))
        addLog("Waiting 10 seconds before retry...", Color3.fromRGB(255, 165, 0))
        farmLoopRunning = false
        task.wait(10)
        return farmLoop()
    end
    addLog("Bed found!", Color3.fromRGB(0, 255, 0))
    
    addLog("Waiting 130 seconds...", Color3.fromRGB(200, 200, 200))
    clearUpdatableLog()
    local waitStartTime = tick()
    while tick() - waitStartTime < 130 do
        local elapsed = math.floor(tick() - waitStartTime)
        local remaining = 130 - elapsed
        
        addLog("Waiting: " .. remaining .. "s remaining", Color3.fromRGB(150, 150, 150), true)
        -- If we hit level 100 during the wait, switch to AutoMojo immediately
        if config.autoMojo and (autoMojoRunning or getPlayerLevel() >= 100) then
            clearUpdatableLog()
            addLog("Level 100 reached during wait. Switching to AutoMojo...", Color3.fromRGB(0, 255, 255))
            if not autoMojoRunning then
                executeAutoMojo()
            end
            farmLoopRunning = false
            return
        end
        
        task.wait(1)
    end
    clearUpdatableLog()
    addLog("Wait complete!", Color3.fromRGB(0, 255, 0))
    
    addLog("Spawning on bed...", Color3.fromRGB(200, 200, 200))
    if spawnOnBed() then
        addLog("Spawned on bed successfully", Color3.fromRGB(0, 255, 0))
    else
        addLog("Failed to spawn on bed", Color3.fromRGB(255, 0, 0))
        task.wait(2)
    end
    
    local character = plr.Character
    if not character then
        character = plr.CharacterAdded:Wait()
    end
    character:WaitForChild("HumanoidRootPart")
    character:WaitForChild("Humanoid")
    task.wait(1)
    
    addLog("Выбрать слот 2", Color3.fromRGB(200, 200, 200))
    if packets.EquipTool and packets.EquipTool.send then
        packets.EquipTool.send(2)
        addLog("Slot 2 selected", Color3.fromRGB(0, 255, 0))
        task.wait(0.5)
    else
        addLog("Failed to select slot 2", Color3.fromRGB(255, 0, 0))
    end
    
    addLog("Searching for Ancient Tree...", Color3.fromRGB(200, 200, 200))
    local trees = findAncientTree()
    if #trees == 0 then
        addLog("ERROR: No Ancient Tree found!", Color3.fromRGB(255, 0, 0))
        addLog("Rejoining server...", Color3.fromRGB(255, 165, 0))
        task.wait(2)
        rejoinServer()
        return
    end
    
    local targetTree = trees[1]
    
    addLog("Moving to Ancient Tree...", Color3.fromRGB(200, 200, 200))
    if moveToPosition(targetTree.Position, 10) then
        addLog("Reached Ancient Tree", Color3.fromRGB(0, 255, 0))
    else
        addLog("Failed to reach Ancient Tree", Color3.fromRGB(255, 0, 0))
        addLog("Rejoining server...", Color3.fromRGB(255, 165, 0))
        task.wait(2)
        rejoinServer()
        return
    end
    
    addLog("Breaking Ancient Tree...", Color3.fromRGB(200, 200, 200))
    clearUpdatableLog()
    local breakStartTime = tick()
    local breakTimeout = 420
    local treeBroken = false
    local lastLogUpdate = 0
    
    while tick() - breakStartTime < breakTimeout do
        local treeExists = false
        if workspace:FindFirstChild("Resources") then
            for _, resource in ipairs(workspace.Resources:GetChildren()) do
                if resource:IsA("Model") and resource:GetAttribute("EntityID") == targetTree.EntityID then
                    treeExists = true
                    break
                end
            end
        end
        
        if not treeExists then
            clearUpdatableLog()
            addLog("Tree destroyed!", Color3.fromRGB(0, 255, 0))
            treeBroken = true
            break
        end
        
        breakTree(targetTree.EntityID)
        
        local currentTime = tick()
        if currentTime - lastLogUpdate >= 1 then
            local elapsed = math.floor(currentTime - breakStartTime)
            addLog("Breaking tree... " .. elapsed .. "s", Color3.fromRGB(200, 200, 200), true)
            lastLogUpdate = currentTime
        end
        
        task.wait(0.1)
    end
    
    clearUpdatableLog()
    if not treeBroken then
        addLog("Tree breaking timeout after " .. breakTimeout .. " seconds", Color3.fromRGB(255, 165, 0))
    end
    
    addLog("Collecting Essence...", Color3.fromRGB(200, 200, 200))
    task.wait(0.5)
    
    collectedEssenceIDs = {}
    local totalCollected = 0
    local collectEndTime = tick() + 2
    
    while tick() < collectEndTime do
        local collected = collectEssence()
        totalCollected = totalCollected + collected
        task.wait(0.01)
    end
    
    addLog("Essence collection complete", Color3.fromRGB(0, 255, 0))
    
    -- If AutoMojo is active or level 100 reached by now, do not rejoin here.
    if config.autoMojo and (autoMojoRunning or getPlayerLevel() >= 100) then
        addLog("AutoMojo in progress. Skipping farm rejoin.", Color3.fromRGB(0, 255, 255))
        farmLoopRunning = false
        return
    end
    
    addLog("Cycle complete! Rejoining server...", Color3.fromRGB(200, 200, 200))
    task.wait(2)
    
    farmLoopRunning = false
    rejoinServer()
    
    addLog("Rejoin initiated. Script will auto-restart after rejoin.", Color3.fromRGB(0, 255, 255))
end


task.spawn(function()
    task.wait(2)
    updateGameStats()
end)

task.spawn(function()
    task.wait(3)
    farmLoop()
end)

RunService.Heartbeat:Connect(function()
    if scrollFrame then
        scrollFrame.CanvasSize = UDim2.new(0, 0, 0, listLayout.AbsoluteContentSize.Y + 10)
    end
end)
