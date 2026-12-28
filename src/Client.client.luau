--!strict
-- HUD responsivo criado por script: nenhum plugin de UI e necessario.
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")
local player = Players.LocalPlayer
local config = require(ReplicatedStorage:WaitForChild("MiniMeShared"):WaitForChild("Config"))
local remotes = ReplicatedStorage:WaitForChild("MiniMeRemotes")
local actionRemote = remotes:WaitForChild("Action")
local updateRemote = remotes:WaitForChild("Update")
local UserInputService = game:GetService("UserInputService")
local TweenService=game:GetService("TweenService")
local attackFeedback=Instance.new("ScreenGui")
attackFeedback.Name="ForestCombatFeedback"
attackFeedback.ResetOnSpawn=false
attackFeedback.IgnoreGuiInset=true
attackFeedback.Parent=player:WaitForChild("PlayerGui")
local hitLabel=Instance.new("TextLabel")
hitLabel.Name="HitIndicator"
hitLabel.AnchorPoint=Vector2.new(0.5,0.5)
hitLabel.Position=UDim2.fromScale(0.5,0.41)
hitLabel.Size=UDim2.fromOffset(260,70)
hitLabel.BackgroundTransparency=1
hitLabel.Font=Enum.Font.GothamBlack
hitLabel.TextScaled=true
hitLabel.TextStrokeTransparency=0.25
hitLabel.Visible=false
hitLabel.Parent=attackFeedback
local hitVersion=0
local function showHit(data)
    hitVersion+=1
    local version=hitVersion
    hitLabel.Text=(data.Combo and "COMBO! " or "ACERTO! ")..tostring(data.Damage)
    hitLabel.TextColor3=data.Defeated and Color3.fromRGB(255,218,98) or (data.Combo and Color3.fromRGB(109,233,255) or Color3.fromRGB(255,255,255))
    hitLabel.TextTransparency=0
    hitLabel.Position=UDim2.fromScale(0.5,0.43)
    hitLabel.Visible=true
    TweenService:Create(hitLabel,TweenInfo.new(0.32,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Position=UDim2.fromScale(0.5,0.36)}):Play()
    task.delay(0.48,function() if hitVersion==version then hitLabel.Visible=false end end)
end
UserInputService.InputBegan:Connect(function(input, processed)
    if processed or UserInputService:GetFocusedTextBox() then return end
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.ButtonR2 then
        (actionRemote :: RemoteEvent):FireServer("ForestAttack")
    end
end)

local gui = Instance.new("ScreenGui")
gui.Name = "MiniMeHUD"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")

local main = Instance.new("Frame")
main.Size = UDim2.fromOffset(340, 590)
main.Position = UDim2.fromOffset(12, 12)
main.BackgroundColor3 = Color3.fromRGB(12, 18, 34)
main.BorderSizePixel = 0
main.Parent = gui
local scale = Instance.new("UIScale")
scale.Parent = main
local function resize()
    local camera = workspace.CurrentCamera
    if camera then
        local size = camera.ViewportSize
        scale.Scale = math.clamp(math.min(size.X/1050, (size.Y-90)/590), 0.35, 1)
    end
end
resize()
if workspace.CurrentCamera then workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(resize) end
local mainCorner = Instance.new("UICorner")
mainCorner.CornerRadius = UDim.new(0, 17)
mainCorner.Parent = main
local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(90, 116, 190)
stroke.Thickness = 2
stroke.Transparency = 0.27
stroke.Parent = main
local padding = Instance.new("UIPadding")
padding.PaddingTop = UDim.new(0, 13)
padding.PaddingBottom = UDim.new(0, 12)
padding.PaddingLeft = UDim.new(0, 13)
padding.PaddingRight = UDim.new(0, 13)
padding.Parent = main

local vertical = Instance.new("UIListLayout")
vertical.FillDirection = Enum.FillDirection.Vertical
vertical.SortOrder = Enum.SortOrder.LayoutOrder
vertical.Padding = UDim.new(0, 7)
vertical.Parent = main

local function label(text: string, height: number, weight: Enum.Font?, color: Color3?): TextLabel
    local l = Instance.new("TextLabel")
    l.Text = text
    l.Size = UDim2.new(1, 0, 0, height)
    l.BackgroundTransparency = 1
    l.TextColor3 = color or Color3.fromRGB(237, 241, 255)
    l.Font = weight or Enum.Font.Gotham
    l.TextSize = 17
    l.TextXAlignment = Enum.TextXAlignment.Left
    l.TextWrapped = true
    return l
end
local header = Instance.new("Frame")
header.Size = UDim2.new(1, 0, 0, 42)
header.BackgroundTransparency = 1
header.LayoutOrder = 1
header.Parent = main
local heading = label("👶 TRAIN YOUR MINI-ME", 40, Enum.Font.GothamBlack)
heading.TextSize = 21
heading.Size = UDim2.new(1, -60, 1, 0)
heading.Parent = header
local toggle = Instance.new("TextButton")
toggle.Text = "−"
toggle.Font = Enum.Font.GothamBold
toggle.TextSize = 28
toggle.Size = UDim2.fromOffset(45, 37)
toggle.Position = UDim2.new(1, -45, 0, 0)
toggle.BackgroundColor3 = Color3.fromRGB(71, 94, 157)
toggle.TextColor3 = Color3.new(1, 1, 1)
toggle.Parent = header
local togCorner = Instance.new("UICorner")
togCorner.CornerRadius = UDim.new(0, 10)
togCorner.Parent = toggle

local scroll = Instance.new("ScrollingFrame")
scroll.Name = "Content"
scroll.BackgroundTransparency = 1
scroll.Size = UDim2.new(1, 0, 1, -145)
scroll.ScrollBarThickness = 5
scroll.ScrollBarImageColor3 = Color3.fromRGB(134, 154, 222)
scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
scroll.LayoutOrder = 3
scroll.Parent = main
local content = Instance.new("UIListLayout")
content.SortOrder = Enum.SortOrder.LayoutOrder
content.Padding = UDim.new(0, 7)
content.Parent = scroll

local nav = Instance.new("Frame")
nav.Size = UDim2.new(1, 0, 0, 82)
nav.BackgroundTransparency = 1
nav.LayoutOrder = 2
nav.Parent = main
local navGrid = Instance.new("UIGridLayout")
navGrid.CellSize = UDim2.new(1/3, -4, 0, 38)
navGrid.CellPadding = UDim2.fromOffset(4, 4)
navGrid.SortOrder = Enum.SortOrder.LayoutOrder
navGrid.Parent = nav
local currentPage = "Perfil"
local buildingPage = "Perfil"
local pages: {[GuiObject]: string} = {}
local allowed: {[GuiObject]: boolean} = {}
local tabs: {[string]: TextButton} = {}
local function refreshPages()
    for item, page in pairs(pages) do
        item.Visible = allowed[item] ~= false and page == currentPage
    end
    for name, tab in pairs(tabs) do
        tab.BackgroundColor3 = name == currentPage and Color3.fromRGB(37, 105, 151) or Color3.fromRGB(31, 42, 69)
    end
end
for i, name in ipairs({"Perfil", "Treino", "Classes", "Missões", "Arena", "Loja"}) do
    local tab = Instance.new("TextButton")
    tab.Text = name
    tab.LayoutOrder = i
    tab.Font = Enum.Font.GothamBold
    tab.TextSize = 15
    tab.TextColor3 = Color3.fromRGB(237, 241, 255)
    tab.BorderSizePixel = 0
    tab.Parent = nav
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 8)
    corner.Parent = tab
    tabs[name] = tab
    tab.Activated:Connect(function()
        currentPage = name
        scroll.CanvasPosition = Vector2.zero
        refreshPages()
    end)
end
local order = 0
local function append(item: GuiObject)
    order += 1
    item.LayoutOrder = order
    pages[item] = buildingPage
    item.Parent = scroll
end

local function addText(text: string, height: number, color: Color3?): TextLabel
    local l = label(text, height, nil, color)
    l.TextSize = 15
    append(l)
    return l
end
local function title(text: string): TextLabel
    local l = addText(text, 28, Color3.fromRGB(171, 197, 255))
    l.Font = Enum.Font.GothamBold
    l.TextSize = 17
    return l
end
local function button(text: string, background: Color3, callback: () -> ()): TextButton
    local b = Instance.new("TextButton")
    b.Text = text
    b.TextWrapped = true
    b.Font = Enum.Font.GothamBold
    b.TextSize = 15
    b.TextColor3 = Color3.new(1, 1, 1)
    b.BackgroundColor3 = background:Lerp(Color3.fromRGB(15, 22, 40), 0.48)
    b.BorderSizePixel = 0
    local edge = Instance.new("UIStroke")
    edge.Color = background:Lerp(Color3.new(1, 1, 1), 0.25)
    edge.Transparency = 0.35
    edge.Parent = b
    b.Size = UDim2.new(1, -5, 0, 39)
    b.AutoButtonColor = true
    append(b)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, 10)
    c.Parent = b
    b.Activated:Connect(callback)
    return b
end
local info = addText("Carregando seu Mini-Me...", 66)
info.TextSize = 15
local xpTrack = Instance.new("Frame")
xpTrack.Size = UDim2.new(1, -5, 0, 12)
xpTrack.BackgroundColor3 = Color3.fromRGB(38, 48, 76)
xpTrack.BorderSizePixel = 0
xpTrack.ClipsDescendants = true
append(xpTrack)
local trackCorner = Instance.new("UICorner")
trackCorner.CornerRadius = UDim.new(1, 0)
trackCorner.Parent = xpTrack
local xpFill = Instance.new("Frame")
xpFill.Size = UDim2.fromScale(0, 1)
xpFill.BackgroundColor3 = Color3.fromRGB(64, 215, 255)
xpFill.BorderSizePixel = 0
xpFill.Parent = xpTrack
local fillCorner = Instance.new("UICorner")
fillCorner.CornerRadius = UDim.new(1, 0)
fillCorner.Parent = xpFill
local stat = addText("", 53, Color3.fromRGB(190, 207, 240))
local saveStatus = addText("", 32, Color3.fromRGB(255, 215, 132))
local message = addText("Pressione E nas estações de treino ou use os botões estando perto.", 55, Color3.fromRGB(255, 215, 132))
message.Font = Enum.Font.GothamBold

title("SEUS MINI-MES")
local cloneButtons: {TextButton} = {}
for i = 1, 3 do
    local n = i
    local b = button("Selecionar Mini-Me " .. i, Color3.fromRGB(60, 79, 120), function()
        actionRemote:FireServer("SelectMini", n)
    end)
    table.insert(cloneButtons, b)
end
local newMini = button("+ Criar outro Mini-Me (laboratório)", Color3.fromRGB(187, 130, 45), function()
    actionRemote:FireServer("UnlockSlot")
end)

buildingPage = "Treino"
addText("Renascimento: nivel 50 do Mini-Me ativo. Reinicia nivel e atributos desse Mini-Me; conserva moedas e clones.", 68)
local rebirthArmed=false
local rebirthButton: TextButton
rebirthButton=button("Renascimento — nivel 50", Color3.fromRGB(175,129,38), function()
    if not rebirthArmed then rebirthArmed=true; rebirthButton.Text="Confirmar reinicio do Mini-Me"; return end
    rebirthArmed=false; rebirthButton.Text="Renascimento — nivel 50"; actionRemote:FireServer("Rebirth")
end)
addText("Equipamentos avancados: use E na academia. Requisitos: 0 / 1 / 3 / 5 / 10 / 20 renascimentos.", 58)
title("TREINAMENTO")
addText("Fique perto da estação correspondente no mapa. Cada treino: +1 atributo, +12 XP e +5 moedas.", 54)
for _, data in ipairs({{"Strength", "Treinar FORÇA"}, {"Speed", "Treinar VELOCIDADE"}, {"Intelligence", "Treinar INTELIGÊNCIA"}, {"Defense", "Treinar DEFESA"}}) do
    local key = data[1]
    button(data[2], config.TRAININGS[key].color, function() actionRemote:FireServer("Train", key) end)
end

buildingPage = "Classes"
title("CLASSES (grátis até N4)")
local classButtons: {[string]: TextButton} = {}
for _, key in ipairs(config.CLASS_ORDER) do
    local className = key
    local class = config.CLASSES[key]
    local b = button(class.label, class.color, function()
        actionRemote:FireServer("ChangeClass", className)
    end)
    classButtons[key] = b
end
addText("A partir do nível 5, cada troca de classe custa 75 moedas.", 42, Color3.fromRGB(180, 193, 221))

buildingPage = "Missões"
title("MISSÕES DE INICIANTE")
local questLabels: {[string]: TextLabel} = {}
for _, questId in ipairs(config.QUEST_ORDER) do
    local labelQuest = addText("Missao em carregamento...", 34, Color3.fromRGB(193, 214, 247))
    questLabels[questId] = labelQuest
end
local dailyButton = button("Receber presente diario", Color3.fromRGB(58, 135, 127), function()
    actionRemote:FireServer("DailyReward")
end)
addText("Presente diario fixo, sem exigir sequencia de dias.", 34, Color3.fromRGB(180, 193, 221))

buildingPage = "Arena"
title("ARENAS")
addText("Para lutar, vá até uma das arenas marcadas no mapa.", 36)
button("⚔️ Arena PvE — contra robô", Color3.fromRGB(201, 88, 104), function()
    actionRemote:FireServer("PvE")
end)
button("🏆 Arena PvP — fila do servidor", Color3.fromRGB(125, 92, 207), function()
    actionRemote:FireServer("PvP")
end)

title("ULTIMA BATALHA")
local battleLog = addText("Lute numa arena para ver o resumo das rodadas.", 170, Color3.fromRGB(198, 211, 245))
battleLog.TextSize = 13

buildingPage = "Loja"
title("LOJA")
local vipButton = button("VIP cosmético", Color3.fromRGB(175, 129, 38), function()
    if config.VIP_PASS_ID > 0 then
        MarketplaceService:PromptGamePassPurchase(player, config.VIP_PASS_ID)
    end
end)
allowed[vipButton] = config.VIP_PASS_ID > 0
addText("MVP: sem caixas pagas, sem compra de poder e sem vantagens competitivas por Robux.", 50, Color3.fromRGB(180, 193, 221))

refreshPages()
local toast = label("", 52, Enum.Font.GothamBold)
toast.Name = "Notification"
toast.AnchorPoint = Vector2.new(0.5, 0)
toast.Position = UDim2.new(0.5, 0, 0, 8)
toast.Size = UDim2.new(0.48, 0, 0, 52)
toast.BackgroundTransparency = 0.08
toast.BackgroundColor3 = Color3.fromRGB(20, 35, 61)
toast.TextXAlignment = Enum.TextXAlignment.Center
toast.TextSize = 15
toast.ZIndex = 10
toast.Visible = false
toast.Parent = gui
local toastCorner = Instance.new("UICorner")
toastCorner.CornerRadius = UDim.new(0, 12)
toastCorner.Parent = toast
local toastVersion = 0
local function notify(text: string)
    toastVersion += 1
    local version = toastVersion
    toast.Text = text
    toast.Visible = true
    task.delay(4, function()
        if version == toastVersion then toast.Visible = false end
    end)
end
local xpTween: Tween? = nil
local expanded = true
toggle.Activated:Connect(function()
    expanded = not expanded
    nav.Visible = expanded
    scroll.Visible = expanded
    main.Size = expanded and UDim2.fromOffset(340, 590) or UDim2.fromOffset(340, 68)
    toggle.Text = expanded and "−" or "+"
end)

updateRemote.OnClientEvent:Connect(function(action: string, state: any, notification: string?)
    if action=="ForestHit" and typeof(state)=="table" then
        showHit(state)
        return
    end
    if action == "Battle" and typeof(state) == "table" then
        battleLog.Text = (state.Victory and "VITORIA" or "DERROTA") .. " vs " .. tostring(state.Enemy) ..
            " (" .. tostring(state.Turns) .. " rodadas)\n" .. tostring(state.Recap)
        battleLog.Size = UDim2.new(1, 0, 0, 60 + math.min(12, state.Turns or 0) * 18)
        notify((state.Victory and "VITÓRIA" or "DERROTA") .. " — " .. tostring(state.Enemy))
        return
    end
    if action ~= "State" or typeof(state) ~= "table" then return end
    local active = state.Minis[state.Active]
    if not active then return end
    local class = config.CLASSES[active.Class]
    local nextXp = config.XPRequired(active.Level)
    info.Text = string.format("🪙 %d moedas   🏆 %d vitórias   👶 %d/%d Mini-Mes\nAtivo: #%d %s · Nível %d (%d/%d XP)",
        state.Coins, state.Wins, #state.Minis, config.MAX_MINIS,
        state.Active, class and class.label or active.Class, active.Level, active.XP, nextXp)
    if xpTween then xpTween:Cancel() end
    xpTween = TweenService:Create(xpFill, TweenInfo.new(0.25), {Size = UDim2.fromScale(math.clamp(active.XP / math.max(1, nextXp), 0, 1), 1)})
    xpTween:Play()
    stat.Text = string.format("💪 FOR %d    ⚡ VEL %d\n🧠 INT %d    🛡 DEF %d",
        active.Strength, active.Speed, active.Intelligence, active.Defense)
    for i, b in ipairs(cloneButtons) do
        local mini = state.Minis[i]
        if mini then
            allowed[b] = true
            b.Text = (i == state.Active and "● " or "○ ") .. "Mini " .. i .. " — " .. config.CLASSES[mini.Class].label .. " N" .. mini.Level
        else
            allowed[b] = false
        end
    end
    allowed[newMini] = state.Slots < config.MAX_MINIS
    if allowed[newMini] then
        newMini.Text = "+ Criar Mini-Me por " .. tostring(config.SLOT_PRICES[state.Slots + 1]) .. " moedas (no laboratório)"
    end
    for key, b in pairs(classButtons) do
        b.Text = config.CLASSES[key].label .. (key == active.Class and " ✓" or "")
    end
    for _, questId in ipairs(config.QUEST_ORDER) do
        local infoQuest = state.QuestStatus and state.QuestStatus[questId]
        local done = state.QuestClaimed and state.QuestClaimed[questId]
        if infoQuest then
            questLabels[questId].Text = (done and "CONCLUIDO: " or "OBJETIVO: ") .. config.QUESTS[questId].label ..
                " (" .. tostring(infoQuest.progress) .. "/" .. tostring(infoQuest.target) .. ")" ..
                (done and " ✓" or "  +" .. tostring(config.QUESTS[questId].reward) .. " moedas")
        end
    end
    dailyButton.Text = state.DailyAvailable and "Receber +30 moedas de hoje" or "Presente diario recebido"
    dailyButton.Active = state.DailyAvailable
    vipButton.Text = state.VIP and "VIP ativo: brilho dourado" or "Comprar VIP cosmético (preço no Roblox)"
    vipButton.Active = not state.VIP
    if typeof(notification) == "string" and #notification > 0 then
        message.Text = notification
        notify(notification)
    end
    refreshPages()
    saveStatus.Text = state.SaveEnabled and "Salvamento ativo" or "Modo de teste • progresso temporário"
    saveStatus.TextColor3 = state.SaveEnabled and Color3.fromRGB(100, 225, 170) or Color3.fromRGB(255, 215, 132)
end)
actionRemote:FireServer("RequestState")


-- Per-player woodland lighting: never change the server's global time.
task.spawn(function()
    local lighting=game:GetService("Lighting")
    local player=game:GetService("Players").LocalPlayer
    local tweenService=game:GetService("TweenService")
    local inside=false
    local saved=nil
    local activeTween=nil
    local effect=Instance.new("ColorCorrectionEffect")
    effect.Name="WoodlandNightLocal"
    effect.Enabled=false
    effect.Parent=lighting
    while true do
        local character=player.Character
        local root=character and character:FindFirstChild("HumanoidRootPart")
        local p=root and root.Position
        local inForest=p~=nil and math.abs(p.X)<=111 and math.abs(p.Z-650)<=111 and p.Y>=-5 and p.Y<=110
        if inForest~=inside then
            inside=inForest
            if activeTween then activeTween:Cancel() end
            if inside then
                saved={ClockTime=lighting.ClockTime,Brightness=lighting.Brightness,Ambient=lighting.Ambient,OutdoorAmbient=lighting.OutdoorAmbient,ExposureCompensation=lighting.ExposureCompensation,FogColor=lighting.FogColor,FogStart=lighting.FogStart,FogEnd=lighting.FogEnd}
                lighting.ClockTime=22
                effect.TintColor=Color3.fromRGB(190,211,255)
                effect.Contrast=0.08
                effect.Saturation=-0.12
                effect.Enabled=true
                activeTween=tweenService:Create(lighting,TweenInfo.new(0.5),{Brightness=1.6,Ambient=Color3.fromRGB(85,94,116),OutdoorAmbient=Color3.fromRGB(95,108,138),ExposureCompensation=0,FogColor=Color3.fromRGB(26,39,60),FogStart=65,FogEnd=170})
                activeTween:Play()
            elseif saved then
                for key,value in pairs(saved) do lighting[key]=value end
                effect.Enabled=false
                saved=nil
            end
        end
        task.wait(0.15)
    end
end)
