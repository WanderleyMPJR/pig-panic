-- TRAIN YOUR MINI-ME EXPANSAO V0.2 | COMMAND BAR, SOMENTE MODO EDICAO
-- Antes de executar, crie uma copia de teste. Substitui scripts existentes com esses nomes.
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local SP = game:GetService("StarterPlayer")
local folder = RS:FindFirstChild("MiniMeShared")
if folder then folder:Destroy() end
folder = Instance.new("Folder")
folder.Name = "MiniMeShared"
folder.Parent = RS
local function writeSource(parent, class, name, source)
    local old = parent:FindFirstChild(name)
    if old then old:Destroy() end
    local o = Instance.new(class)
    o.Name = name
    o.Source = source
    o.Parent = parent
end

writeSource(folder, "ModuleScript", "Config", [========[
--!strict
-- Train Your Mini-Me | Configuracao compartilhada do Expansao v0.2
local Config = {}
Config.DATASTORE = "TYMM_PlayerData_v1"
Config.MAX_MINIS = 3
Config.MAX_LEVEL = 50
Config.TRAIN_COOLDOWN = 3.5
Config.AUTOSAVE_INTERVAL = 180
Config.TRAIN_DISTANCE = 17
Config.ARENA_DISTANCE = 24
Config.TRAIN_XP = 12
Config.TRAIN_COINS = 5
Config.SLOT_PRICES = { [2] = 250, [3] = 750 }
Config.CHANGE_CLASS_PRICE = 75
Config.DAILY_LOGIN_REWARD = 30
Config.QUEST_ORDER = { "Train3", "Level3", "PvEWin", "Unlock2" }
Config.QUESTS = {
    Train3 = { label = "Complete 3 treinos", reward = 30 },
    Level3 = { label = "Evolua um Mini-Me ate N3", reward = 50 },
    PvEWin = { label = "Venca um robo na Arena PvE", reward = 75 },
    Unlock2 = { label = "Crie seu segundo Mini-Me", reward = 100 },
}
Config.VIP_PASS_ID = 0 -- Substituir pelo ID do seu Game Pass; 0 desativa a loja.
Config.CLASS_ORDER = { "Warrior", "Ninja", "Mage", "Tank", "Scientist" }
Config.CLASSES = {
    Warrior   = { label = "Guerreiro",  color = Color3.fromRGB(255, 112, 82),  damage = 1.16, dodge = 0.04, hp = 1.00, heal = 0 },
    Ninja     = { label = "Ninja",     color = Color3.fromRGB(88, 210, 146),  damage = 1.07, dodge = 0.19, hp = 0.93, heal = 0 },
    Mage      = { label = "Mago",      color = Color3.fromRGB(155, 117, 255), damage = 1.05, dodge = 0.03, hp = 0.92, heal = 0 },
    Tank      = { label = "Tanque",    color = Color3.fromRGB(86, 169, 255),  damage = 0.88, dodge = 0.02, hp = 1.35, heal = 0 },
    Scientist = { label = "Cientista", color = Color3.fromRGB(255, 207, 89),  damage = 1.07, dodge = 0.07, hp = 1.00, heal = 0.11 },
}
Config.TRAININGS = {
    Strength = { label = "FORÇA",        position = Vector3.new(-54, 2, 25), color = Color3.fromRGB(255, 112, 82) },
    Speed = { label = "VELOCIDADE",     position = Vector3.new(-24, 2, 25), color = Color3.fromRGB(65, 225, 160) },
    Intelligence = { label = "INTELIGÊNCIA", position = Vector3.new(6, 2, 25), color = Color3.fromRGB(157, 125, 255) },
    Defense = { label = "DEFESA",       position = Vector3.new(36, 2, 25), color = Color3.fromRGB(75, 181, 255) },
}
Config.ARENA_PVE_POS = Vector3.new(42, 2, -44)
Config.ARENA_PVP_POS = Vector3.new(68, 2, -44)
Config.LAB_POS = Vector3.new(-52, 2, -44)
function Config.XPRequired(level: number): number
    return 30 + 18 * math.max(1, level)
end
return Config

]========])

writeSource(SSS, "Script", "MiniMeServer", [========[
--!strict
-- Train Your Mini-Me: servidor autoritativo, treinamento, clones e arena MVP.
-- Expansao v0.2: missões iniciais, recompensa diaria opcional, relatorio de batalha e autosave.
-- Combate segue SIMULADO. Nao ha animacoes de combate nem controle manual.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")
local MarketplaceService = game:GetService("MarketplaceService")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local shared = ReplicatedStorage:WaitForChild("MiniMeShared")
local Config = require(shared:WaitForChild("Config"))
local store = DataStoreService:GetDataStore(Config.DATASTORE)
local remotes = Instance.new("Folder")
remotes.Name = "MiniMeRemotes"
remotes.Parent = ReplicatedStorage
local actionRemote = Instance.new("RemoteEvent")
actionRemote.Name = "Action"
actionRemote.Parent = remotes
local updateRemote = Instance.new("RemoteEvent")
updateRemote.Name = "Update"
updateRemote.Parent = remotes
local worldFolder = Instance.new("Folder")
worldFolder.Name = "MiniMeWorld"
worldFolder.Parent = workspace
local followerFolder = Instance.new("Folder")
followerFolder.Name = "MiniMeFollowers"
followerFolder.Parent = workspace
local templates = Instance.new("Folder")
templates.Name = "MiniMeTemplates"
templates.Parent = ServerStorage

local profiles: {[Player]: any} = {}
local canSave: {[Player]: boolean} = {}
local followers: {[Player]: {Model}} = {}
local avatarTemplates: {[Player]: Model} = {}
local cooldowns: {[Player]: {[string]: number}} = {}
local busy: {[Player]: boolean} = {}
local pvpQueue: {Player} = {}
local vipOwned: {[Player]: boolean} = {}

local function part(name: string, size: Vector3, pos: Vector3, color: Color3, material: Enum.Material?): Part
    local p = Instance.new("Part")
    p.Name = name
    p.Anchored = true
    p.Size = size
    p.Position = pos
    p.Material = material or Enum.Material.SmoothPlastic
    p.Color = color
    p.TopSurface = Enum.SurfaceType.Smooth
    p.BottomSurface = Enum.SurfaceType.Smooth
    p.Parent = worldFolder
    return p
end
local function sign(p: BasePart, text: string)
    local gui = Instance.new("BillboardGui")
    gui.Size = UDim2.fromOffset(250, 58)
    gui.StudsOffsetWorldSpace = Vector3.new(0, 5, 0)
    gui.AlwaysOnTop = true
    gui.MaxDistance = 65
    gui.Parent = p
    local label = Instance.new("TextLabel")
    label.Size = UDim2.fromScale(1, 1)
    label.BackgroundColor3 = Color3.fromRGB(17, 24, 45)
    label.BackgroundTransparency = 0.12
    label.TextColor3 = Color3.new(1, 1, 1)
    label.TextScaled = true
    label.Font = Enum.Font.GothamBold
    label.Text = text
    label.Parent = gui
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 11)
    corner.Parent = label
end
local function prompt(p: BasePart, action: string, object: string, callback: (Player) -> ())
    local pr = Instance.new("ProximityPrompt")
    pr.ActionText = action
    pr.ObjectText = object
    pr.HoldDuration = 0.15
    pr.MaxActivationDistance = 12
    pr.RequiresLineOfSight = false
    pr.Parent = p
    pr.Triggered:Connect(callback)
end

local function defaultMini(): any
    return { Class = "Warrior", Level = 1, XP = 0, Strength = 5, Speed = 5, Intelligence = 5, Defense = 5 }
end
local function defaultProfile(): any
    return { Version = 2, Coins = 100, Wins = 0, Slots = 1, Active = 1, Minis = { defaultMini() }, Trains = 0, PvEWins = 0, QuestClaimed = {}, DailyClaimedDay = "" }
end
local function sanitNum(value: any, low: number, high: number, fallback: number): number
    if typeof(value) ~= "number" or value ~= value then return fallback end
    return math.floor(math.clamp(value, low, high))
end
local function sanitize(raw: any): any
    local d = defaultProfile()
    if typeof(raw) ~= "table" then return d end
    d.Coins = sanitNum(raw.Coins, 0, 1000000000, 100)
    d.Wins = sanitNum(raw.Wins, 0, 100000000, 0)
    d.Trains = sanitNum(raw.Trains, 0, 100000000, 0)
    d.PvEWins = sanitNum(raw.PvEWins, 0, 100000000, 0)
    if typeof(raw.DailyClaimedDay) == "string" and #raw.DailyClaimedDay == 10 then
        d.DailyClaimedDay = raw.DailyClaimedDay
    end
    if typeof(raw.QuestClaimed) == "table" then
        for _, questId in ipairs(Config.QUEST_ORDER) do
            if raw.QuestClaimed[questId] == true then d.QuestClaimed[questId] = true end
        end
    end
    d.Slots = sanitNum(raw.Slots, 1, Config.MAX_MINIS, 1)
    d.Minis = {}
    if typeof(raw.Minis) == "table" then
        for i = 1, math.min(#raw.Minis, d.Slots) do
            local old = raw.Minis[i]
            local m = defaultMini()
            if typeof(old) == "table" then
                if Config.CLASSES[old.Class] then m.Class = old.Class end
                m.Level = sanitNum(old.Level, 1, Config.MAX_LEVEL, 1)
                m.XP = sanitNum(old.XP, 0, Config.XPRequired(m.Level)-1, 0)
                for _, key in ipairs({"Strength", "Speed", "Intelligence", "Defense"}) do
                    m[key] = sanitNum(old[key], 1, 200, 5)
                end
            end
            table.insert(d.Minis, m)
        end
    end
    if #d.Minis == 0 then table.insert(d.Minis, defaultMini()) end
    d.Active = sanitNum(raw.Active, 1, #d.Minis, 1)
    return d
end
local function getMini(player: Player): any
    local d = profiles[player]
    return d and d.Minis[d.Active]
end
local function questStatus(d: any): any
    local maxLevel = 1
    for _, m in ipairs(d.Minis) do maxLevel = math.max(maxLevel, m.Level) end
    return {
        Train3 = { progress = math.min(d.Trains, 3), target = 3 },
        Level3 = { progress = math.min(maxLevel, 3), target = 3 },
        PvEWin = { progress = math.min(d.PvEWins, 1), target = 1 },
        Unlock2 = { progress = math.min(d.Slots, 2), target = 2 },
    }
end
local function grantCompletedQuests(d: any): {string}
    local status = questStatus(d)
    local granted: {string} = {}
    for _, questId in ipairs(Config.QUEST_ORDER) do
        local item = status[questId]
        if item.progress >= item.target and d.QuestClaimed[questId] ~= true then
            d.QuestClaimed[questId] = true
            d.Coins += Config.QUESTS[questId].reward
            table.insert(granted, Config.QUESTS[questId].label .. " (+" .. tostring(Config.QUESTS[questId].reward) .. " moedas)")
        end
    end
    return granted
end
local function questSuffix(grants: {string}): string
    if #grants == 0 then return "" end
    return " | MISSAO: " .. table.concat(grants, ", ")
end
local function todayUtc(): string
    return os.date("!%Y-%m-%d")
end
local function makePublicState(player: Player): any
    local d = profiles[player]
    if not d then return nil end
    return { Coins = d.Coins, Wins = d.Wins, Slots = d.Slots,
        Active = d.Active, Minis = d.Minis, VIP = vipOwned[player] == true,
        SaveEnabled = canSave[player] == true, InArena = busy[player] == true,
        QuestStatus = questStatus(d), QuestClaimed = d.QuestClaimed,
        DailyAvailable = d.DailyClaimedDay ~= todayUtc() }
end
local function push(player: Player, message: string?)
    if player.Parent ~= Players or not profiles[player] then return end
    local state = makePublicState(player)
    updateRemote:FireClient(player, "State", state, message)
    local leaderstats = player:FindFirstChild("leaderstats")
    if leaderstats then
        local coins = leaderstats:FindFirstChild("Coins")
        local wins = leaderstats:FindFirstChild("Wins")
        if coins and coins:IsA("IntValue") then coins.Value = profiles[player].Coins end
        if wins and wins:IsA("IntValue") then wins.Value = profiles[player].Wins end
    end
end
local function throttled(player: Player, key: string, seconds: number): boolean
    local map = cooldowns[player]
    if not map then return true end
    local now = os.clock()
    if (map[key] or 0) > now then return true end
    map[key] = now + seconds
    return false
end
local function within(player: Player, point: Vector3, radius: number): boolean
    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    return root ~= nil and root:IsA("BasePart") and (root.Position - point).Magnitude <= radius
end
local function gainXP(mini: any, amount: number): number
    local levels = 0
    if mini.Level >= Config.MAX_LEVEL then return 0 end
    mini.XP += amount
    while mini.Level < Config.MAX_LEVEL and mini.XP >= Config.XPRequired(mini.Level) do
        mini.XP -= Config.XPRequired(mini.Level)
        mini.Level += 1
        levels += 1
    end
    if mini.Level >= Config.MAX_LEVEL then mini.XP = 0 end
    return levels
end

local function makeAvatarTemplate(player: Player): Model?
    local ok, model = pcall(function()
        local desc = Players:GetHumanoidDescriptionFromUserIdAsync(player.UserId)
        return Players:CreateHumanoidModelFromDescriptionAsync(desc, Enum.HumanoidRigType.R15)
    end)
    if not ok or not model then
        warn("Falha ao carregar aparencia do Mini-Me de", player.Name, model)
        local okDefault, modelDefault = pcall(function()
            return Players:CreateHumanoidModelFromDescriptionAsync(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
        end)
        if not okDefault then return nil end
        model = modelDefault
    end
    model.Name = tostring(player.UserId) .. "_Template"
    model.Archivable = true
    for _, node in ipairs(model:GetDescendants()) do
        if node:IsA("Script") or node:IsA("LocalScript") then node:Destroy() end
        if node:IsA("BasePart") then
            node.CanCollide = false
            node.CanTouch = false
            node.Massless = true
        end
    end
    model.Parent = templates
    return model
end
local function updateFollowerLabel(model: Model, mini: any, i: number)
    local root = model:FindFirstChild("HumanoidRootPart")
    if not root or not root:IsA("BasePart") then return end
    local label = root:FindFirstChild("NameTag")
    if not label then
        local gui = Instance.new("BillboardGui")
        gui.Name = "NameTag"
        gui.Size = UDim2.fromOffset(190, 43)
        gui.StudsOffsetWorldSpace = Vector3.new(0, 3.2, 0)
        gui.AlwaysOnTop = true
        gui.MaxDistance = 55
        gui.Parent = root
        local textLabel = Instance.new("TextLabel")
        textLabel.Name = "Caption"
        textLabel.Size = UDim2.fromScale(1, 1)
        textLabel.BackgroundTransparency = 0.25
        textLabel.BackgroundColor3 = Color3.fromRGB(18, 22, 38)
        textLabel.Font = Enum.Font.GothamBold
        textLabel.TextScaled = true
        textLabel.Parent = gui
        label = gui
    end
    local caption = label:FindFirstChild("Caption")
    if caption and caption:IsA("TextLabel") then
        caption.Text = "Mini " .. tostring(i) .. " | " .. Config.CLASSES[mini.Class].label .. " N" .. tostring(mini.Level)
        caption.TextColor3 = Config.CLASSES[mini.Class].color
    end
end
local function spawnFollowers(player: Player)
    if not profiles[player] then return end
    if followers[player] then
        for _, old in ipairs(followers[player]) do old:Destroy() end
    end
    followers[player] = {}
    local base = avatarTemplates[player]
    if not base then return end
    for i, mini in ipairs(profiles[player].Minis) do
        local model = base:Clone()
        model.Name = "Mini_" .. player.UserId .. "_" .. tostring(i)
        local humanoid = model:FindFirstChildOfClass("Humanoid")
        if humanoid then
            humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
            humanoid.WalkSpeed = 0
            humanoid.JumpPower = 0
        end
        local root = model:FindFirstChild("HumanoidRootPart")
        if root and root:IsA("BasePart") then root.Anchored = true end
        model:ScaleTo(0.52)
        updateFollowerLabel(model, mini, i)
        model.Parent = followerFolder
        local character = player.Character
        local charRoot = character and character:FindFirstChild("HumanoidRootPart")
        local pos = (charRoot and charRoot:IsA("BasePart")) and charRoot.CFrame or CFrame.new(0, 6, 0)
        model:PivotTo(pos * CFrame.new((i - 2) * 2.8, 1, 4))
        table.insert(followers[player], model)
    end
end
local function refreshLabels(player: Player)
    local d = profiles[player]
    if not d then return end
    for i, model in ipairs(followers[player] or {}) do
        if d.Minis[i] then updateFollowerLabel(model, d.Minis[i], i) end
    end
end

local function train(player: Player, attribute: string)
    local t = Config.TRAININGS[attribute]
    local d = profiles[player]
    if not t or not d or busy[player] then return end
    if not within(player, t.position, Config.TRAIN_DISTANCE) then return end
    if throttled(player, "Train", Config.TRAIN_COOLDOWN) then return end
    local mini = getMini(player)
    mini[attribute] = math.min(200, mini[attribute] + 1)
    local levels = gainXP(mini, Config.TRAIN_XP)
    d.Coins += Config.TRAIN_COINS
    d.Trains += 1
    local grants = grantCompletedQuests(d)
    refreshLabels(player)
    push(player, "+1 " .. t.label .. " · +12 XP · +5 moedas" .. (levels > 0 and " · SUBIU DE NÍVEL!" or "") .. questSuffix(grants))
end
local function unlockSlot(player: Player)
    local d = profiles[player]
    if not d or busy[player] or throttled(player, "Slot", 1) then return end
    if d.Slots >= Config.MAX_MINIS then push(player, "Você já tem o máximo de 3 Mini-Mes."); return end
    local nextSlot = d.Slots + 1
    local price = Config.SLOT_PRICES[nextSlot]
    if d.Coins < price then push(player, "Precisa de " .. price .. " moedas para o próximo Mini-Me."); return end
    d.Coins -= price
    d.Slots = nextSlot
    table.insert(d.Minis, defaultMini())
    local grants = grantCompletedQuests(d)
    spawnFollowers(player)
    push(player, "Novo Mini-Me criado! Você pode treiná-lo e escolher sua classe." .. questSuffix(grants))
end
local function selectMini(player: Player, index: number)
    local d = profiles[player]
    if not d or busy[player] or typeof(index) ~= "number" or index % 1 ~= 0 then return end
    if index < 1 or index > #d.Minis then return end
    d.Active = index
    push(player, "Mini-Me " .. index .. " selecionado.")
end
local function changeClass(player: Player, class: string)
    local d = profiles[player]
    if not d or busy[player] or typeof(class) ~= "string" or not Config.CLASSES[class] then return end
    if throttled(player, "Class", 1) then return end
    local mini = getMini(player)
    if mini.Class == class then return end
    local price = mini.Level >= 5 and Config.CHANGE_CLASS_PRICE or 0
    if d.Coins < price then push(player, "Não há moedas suficientes para trocar de classe."); return end
    d.Coins -= price
    mini.Class = class
    refreshLabels(player)
    push(player, "Classe alterada para " .. Config.CLASSES[class].label .. (price > 0 and " (-75 moedas)." or " (grátis até o nível 4)."))
end
local function fighter(mini: any): any
    local c = Config.CLASSES[mini.Class]
    local lv = mini.Level
    return {
        hp = math.floor((65 + mini.Defense * 3 + lv * 5) * c.hp),
        attack = (8 + mini.Strength * 0.90 + mini.Intelligence * (mini.Class == "Mage" and 0.86 or 0.32) + lv * 1.6) * c.damage,
        dodge = math.min(0.45, c.dodge + mini.Speed * 0.0016),
        mitigation = math.min(0.36, mini.Defense * 0.0018),
        heal = c.heal,
    }
end
local function duel(left: any, right: any): (boolean, {any})
    local a, b = fighter(left), fighter(right)
    local log: {any} = {}
    local aMax, bMax = a.hp, b.hp
    -- Golpes simultaneos: o jogador do lado esquerdo nao ganha prioridade artificial.
    for roundNumber = 1, 12 do
        local damageToB = 0
        local damageToA = 0
        if math.random() >= b.dodge then
            damageToB = math.max(1, math.floor(a.attack * (0.78 + math.random() * 0.42) * (1 - b.mitigation)))
        end
        if math.random() >= a.dodge then
            damageToA = math.max(1, math.floor(b.attack * (0.78 + math.random() * 0.42) * (1 - a.mitigation)))
        end
        b.hp -= damageToB
        a.hp -= damageToA
        table.insert(log, { Round = roundNumber, MyDamage = damageToB, EnemyDamage = damageToA,
            MyHP = math.max(0, math.floor(a.hp)), EnemyHP = math.max(0, math.floor(b.hp)) })
        if a.hp <= 0 or b.hp <= 0 then
            if a.hp <= 0 and b.hp <= 0 then
                return (a.hp / aMax) > (b.hp / bMax), log
            end
            return b.hp <= 0, log
        end
        if a.heal > 0 then a.hp = math.min(aMax, a.hp + math.floor(a.attack * a.heal * 0.65)) end
        if b.heal > 0 then b.hp = math.min(bMax, b.hp + math.floor(b.attack * b.heal * 0.65)) end
    end
    return (a.hp / aMax) > (b.hp / bMax), log
end
local function sendBattleLog(player: Player, report: {any}, win: boolean, enemyName: string, invert: boolean)
    if player.Parent ~= Players then return end
    local recaps: {string} = {}
    for _, turn in ipairs(report) do
        local dealt = invert and turn.EnemyDamage or turn.MyDamage
        local received = invert and turn.MyDamage or turn.EnemyDamage
        table.insert(recaps, "R" .. tostring(turn.Round) .. ": causou " .. tostring(dealt) .. " | recebeu " .. tostring(received))
    end
    updateRemote:FireClient(player, "Battle", {
        Victory = win, Enemy = enemyName, Turns = #report, Recap = table.concat(recaps, "\n")
    })
end
local function award(player: Player, victory: boolean, pvp: boolean)
    local d = profiles[player]
    if not d then return end
    d.Coins += victory and (pvp and 60 or 35) or (pvp and 15 or 10)
    if victory then d.Wins += 1 end
    local mini = getMini(player)
    local levels = gainXP(mini, victory and 35 or 15)
    if victory and not pvp then d.PvEWins += 1 end
    local grants = grantCompletedQuests(d)
    refreshLabels(player)
    push(player, (victory and "VITÓRIA!" or "DERROTA!") .. " " .. (victory and (pvp and "+60" or "+35") or (pvp and "+15" or "+10")) .. " moedas, XP de arena." .. (levels > 0 and " Subiu de nível!" or "") .. questSuffix(grants))
end
local function beginPvE(player: Player)
    if busy[player] or not profiles[player] then return end
    if not within(player, Config.ARENA_PVE_POS, Config.ARENA_DISTANCE) then push(player, "Vá até a Arena PvE."); return end
    if throttled(player, "PvE", 12) then return end
    busy[player] = true
    push(player, "Arena PvE iniciada! Seu Mini-Me enfrentará o robô de treino.")
    task.delay(2, function()
        if player.Parent ~= Players or not profiles[player] then return end
        local mini = getMini(player)
        local bot = defaultMini()
        bot.Class = ({"Warrior", "Ninja", "Mage", "Tank", "Scientist"})[math.random(1, 5)]
        bot.Level = math.max(1, mini.Level - 1 + math.random(0, 2))
        for _, stat in ipairs({"Strength", "Speed", "Intelligence", "Defense"}) do
            bot[stat] = math.max(3, mini[stat] - 3 + math.random(0, 5))
        end
        local victory, report = duel(mini, bot)
        busy[player] = false
        award(player, victory, false)
        sendBattleLog(player, report, victory, "Robo de treino", false)
    end)
end
local function queuePvP(player: Player)
    if busy[player] or not profiles[player] then return end
    if not within(player, Config.ARENA_PVP_POS, Config.ARENA_DISTANCE) then push(player, "Vá até a Arena PvP."); return end
    if throttled(player, "PvP", 2) then return end
    for _, queued in ipairs(pvpQueue) do
        if queued == player then
            push(player, "Você já está na fila. Aguarde outro jogador.")
            return
        end
    end
    local opponent: Player? = nil
    for i = #pvpQueue, 1, -1 do
        local other = pvpQueue[i]
        if other.Parent ~= Players or not profiles[other] or busy[other] then
            table.remove(pvpQueue, i)
        elseif other ~= player and math.abs(getMini(other).Level - getMini(player).Level) <= 8 then
            opponent = other
            table.remove(pvpQueue, i)
            break
        end
    end
    if opponent == nil then
        table.insert(pvpQueue, player)
        push(player, "Na fila PvP! Outro jogador precisa entrar na mesma arena.")
        return
    end
    local rival = opponent :: Player
    busy[player] = true
    busy[rival] = true
    push(player, "Duelo PvP contra " .. rival.DisplayName .. "!")
    push(rival, "Duelo PvP contra " .. player.DisplayName .. "!")
    task.delay(3, function()
        if player.Parent == Players and rival.Parent == Players and profiles[player] and profiles[rival] then
            local firstWins, report = duel(getMini(player), getMini(rival))
            busy[player] = false
            busy[rival] = false
            award(player, firstWins, true)
            award(rival, not firstWins, true)
            sendBattleLog(player, report, firstWins, rival.DisplayName, false)
            sendBattleLog(rival, report, not firstWins, player.DisplayName, true)
        else
            if profiles[player] then busy[player] = false; push(player, "Oponente saiu da arena. Partida cancelada.") end
            if profiles[rival] then busy[rival] = false; push(rival, "Oponente saiu da arena. Partida cancelada.") end
        end
    end)
end

local function claimDaily(player: Player)
    local d = profiles[player]
    if not d or busy[player] or throttled(player, "Daily", 1) then return end
    local day = todayUtc()
    if d.DailyClaimedDay == day then
        push(player, "Sua recompensa de hoje ja foi recebida. Volte quando quiser!")
        return
    end
    d.DailyClaimedDay = day
    d.Coins += Config.DAILY_LOGIN_REWARD
    push(player, "Recompensa diaria: +" .. tostring(Config.DAILY_LOGIN_REWARD) .. " moedas. Sem sequencia obrigatoria!")
end
-- Mundo criado automaticamente ao abrir Play em qualquer Baseplate.
part("Base", Vector3.new(215, 1, 160), Vector3.new(0, -0.5, 0), Color3.fromRGB(28, 38, 65))
part("Praça Central", Vector3.new(38, 0.35, 29), Vector3.new(0, 0.1, -11), Color3.fromRGB(60, 84, 139), Enum.Material.SmoothPlastic)
local spawn = Instance.new("SpawnLocation")
spawn.Name = "MiniMeSpawn"
spawn.Size = Vector3.new(14, 1, 14)
spawn.Position = Vector3.new(0, 1, -10)
spawn.Anchored = true
spawn.Neutral = true
spawn.Material = Enum.Material.Neon
spawn.Color = Color3.fromRGB(108, 172, 255)
spawn.Parent = worldFolder
sign(spawn, "TRAIN YOUR MINI-ME!\nTREINE • CRIE • LUTE")
for stat, t in pairs(Config.TRAININGS) do
    local station = part("Treino " .. stat, Vector3.new(13, 1, 13), t.position, t.color, Enum.Material.Neon)
    sign(station, "TREINAR " .. t.label .. "\n+1 STATUS | +12 XP | +5 $")
    prompt(station, "Treinar", t.label, function(player) train(player, stat) end)
end
local lab = part("Laboratorio de clones", Vector3.new(15, 1, 14), Config.LAB_POS, Color3.fromRGB(246, 190, 91), Enum.Material.Neon)
sign(lab, "LABORATÓRIO\nCRIAR NOVOS MINI-MES")
prompt(lab, "Criar clone", "Laboratório", unlockSlot)
local pve = part("Arena PvE", Vector3.new(18, 1, 16), Config.ARENA_PVE_POS, Color3.fromRGB(255, 119, 130), Enum.Material.Neon)
sign(pve, "ARENA PvE\nMINI-ME vs ROBÔ")
prompt(pve, "Lutar contra robô", "Arena PvE", beginPvE)
local pvp = part("Arena PvP", Vector3.new(18, 1, 16), Config.ARENA_PVP_POS, Color3.fromRGB(168, 122, 249), Enum.Material.Neon)
sign(pvp, "ARENA PvP\nDESAFIE OUTRO JOGADOR")
prompt(pvp, "Entrar na fila", "Arena PvP", queuePvP)

local function save(player: Player)
    if not canSave[player] or not profiles[player] then return end
    local snapshot = sanitize(profiles[player])
    local key = "player_" .. tostring(player.UserId)
    local success, err = pcall(function()
        store:UpdateAsync(key, function(_old) return snapshot end)
    end)
    if not success then warn("Falha salvando Mini-Me:", player.UserId, err) end
end
local function checkVip(player: Player)
    if Config.VIP_PASS_ID <= 0 then return end
    local ok, owned = pcall(function()
        return MarketplaceService:UserOwnsGamePassAsync(player.UserId, Config.VIP_PASS_ID)
    end)
    if ok and owned then vipOwned[player] = true; push(player, "Passe VIP ativado: efeito cosmético habilitado!") end
end
Players.PlayerAdded:Connect(function(player)
    cooldowns[player] = {}
    local leaderstats = Instance.new("Folder")
    leaderstats.Name = "leaderstats"
    leaderstats.Parent = player
    for _, name in ipairs({"Coins", "Wins"}) do
        local val = Instance.new("IntValue")
        val.Name = name
        val.Parent = leaderstats
    end
    local ok, data = pcall(function()
        return store:GetAsync("player_" .. tostring(player.UserId))
    end)
    canSave[player] = ok
    if not ok then warn("DataStore indisponível: progresso temporário de", player.Name) end
    profiles[player] = sanitize(ok and data or nil)
    push(player, ok and "Bem-vindo! Vá a uma estação e pressione E para treinar." or "Modo de teste: salvamento indisponível nesta sessão.")
    task.spawn(function()
        if player.Parent ~= Players then return end
        avatarTemplates[player] = makeAvatarTemplate(player)
        if player.Parent == Players and profiles[player] then spawnFollowers(player) end
    end)
    task.spawn(function() checkVip(player) end)
end)
Players.PlayerRemoving:Connect(function(player)
    for i = #pvpQueue, 1, -1 do if pvpQueue[i] == player then table.remove(pvpQueue, i) end end
    save(player)
    if followers[player] then for _, f in ipairs(followers[player]) do f:Destroy() end end
    if avatarTemplates[player] then avatarTemplates[player]:Destroy() end
    profiles[player] = nil
    followers[player] = nil
    avatarTemplates[player] = nil
    cooldowns[player] = nil
    busy[player] = nil
    canSave[player] = nil
    vipOwned[player] = nil
end)
game:BindToClose(function()
    local pending = 0
    for _, player in ipairs(Players:GetPlayers()) do
        pending += 1
        task.spawn(function() save(player); pending -= 1 end)
    end
    local start = os.clock()
    while pending > 0 and os.clock() - start < 25 do task.wait(0.1) end
end)
-- Follow em passos discretos para nao abusar da rede/CPU.
local tickAccumulator = 0
RunService.Heartbeat:Connect(function(dt)
    tickAccumulator += dt
    if tickAccumulator < 0.12 then return end
    tickAccumulator = 0
    for player, models in pairs(followers) do
        local char = player.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        if root and root:IsA("BasePart") then
            for i, model in ipairs(models) do
                if model.Parent then
                    local destination = root.CFrame * CFrame.new((i - 2) * 2.6, 0.65, 3.7 + (i % 2))
                    model:PivotTo(model:GetPivot():Lerp(destination, 0.28))
                    if vipOwned[player] and not model:FindFirstChild("VIP_Glow") then
                        local hl = Instance.new("Highlight")
                        hl.Name = "VIP_Glow"
                        hl.OutlineColor = Color3.fromRGB(255, 216, 92)
                        hl.FillTransparency = 0.85
                        hl.Parent = model
                    end
                end
            end
        end
    end
end)
actionRemote.OnServerEvent:Connect(function(player, action: any, value: any)
    if typeof(action) ~= "string" or #action > 24 or not profiles[player] then return end
    if throttled(player, "Request", 0.12) then return end
    if action == "RequestState" then push(player)
    elseif action == "SelectMini" then selectMini(player, value)
    elseif action == "ChangeClass" then changeClass(player, value)
    elseif action == "UnlockSlot" then
        if within(player, Config.LAB_POS, Config.TRAIN_DISTANCE) then unlockSlot(player)
        else push(player, "Vá até o laboratório de clones.") end
    elseif action == "DailyReward" then claimDaily(player)
    elseif action == "PvE" then beginPvE(player)
    elseif action == "PvP" then queuePvP(player)
    elseif action == "Train" and typeof(value) == "string" then train(player, value)
    end
end)
-- Persistencia periodica: ainda exige session locking e tratamento de conflitos antes de monetizar.
task.spawn(function()
    while true do
        task.wait(Config.AUTOSAVE_INTERVAL)
        for _, player in ipairs(Players:GetPlayers()) do
            if profiles[player] and canSave[player] then
                task.spawn(function() save(player) end)
            end
        end
    end
end)
MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
    if purchased and passId == Config.VIP_PASS_ID and Config.VIP_PASS_ID > 0 then
        task.spawn(function() checkVip(player) end)
    end
end)

]========])

writeSource(SP:WaitForChild("StarterPlayerScripts"), "LocalScript", "MiniMeClient", [========[
--!strict
-- HUD responsivo criado por script: nenhum plugin de UI e necessario.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")
local player = Players.LocalPlayer
local config = require(ReplicatedStorage:WaitForChild("MiniMeShared"):WaitForChild("Config"))
local remotes = ReplicatedStorage:WaitForChild("MiniMeRemotes")
local actionRemote = remotes:WaitForChild("Action")
local updateRemote = remotes:WaitForChild("Update")

local gui = Instance.new("ScreenGui")
gui.Name = "MiniMeHUD"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")

local main = Instance.new("Frame")
main.Size = UDim2.fromOffset(370, 650)
main.Position = UDim2.fromOffset(15, 20)
main.BackgroundColor3 = Color3.fromRGB(20, 27, 47)
main.BorderSizePixel = 0
main.Parent = gui
local scale = Instance.new("UIScale")
scale.Parent = main
local function resize()
    local camera = workspace.CurrentCamera
    if camera then
        local size = camera.ViewportSize
        scale.Scale = math.clamp(math.min(size.X/1000, size.Y/780), 0.52, 1)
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
scroll.Size = UDim2.new(1, 0, 1, -56)
scroll.ScrollBarThickness = 5
scroll.ScrollBarImageColor3 = Color3.fromRGB(134, 154, 222)
scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
scroll.Parent = main
local content = Instance.new("UIListLayout")
content.SortOrder = Enum.SortOrder.LayoutOrder
content.Padding = UDim.new(0, 7)
content.Parent = scroll

local function addText(text: string, height: number, color: Color3?): TextLabel
    local l = label(text, height, nil, color)
    l.TextSize = 15
    l.Parent = scroll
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
    b.BackgroundColor3 = background
    b.Size = UDim2.new(1, -5, 0, 39)
    b.AutoButtonColor = true
    b.Parent = scroll
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, 10)
    c.Parent = b
    b.Activated:Connect(callback)
    return b
end
local info = addText("Carregando seu Mini-Me...", 66)
info.TextSize = 15
local stat = addText("", 53, Color3.fromRGB(190, 207, 240))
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

title("TREINAMENTO")
addText("Fique perto da estação correspondente no mapa. Cada treino: +1 atributo, +12 XP e +5 moedas.", 54)
for _, data in ipairs({{"Strength", "Treinar FORÇA"}, {"Speed", "Treinar VELOCIDADE"}, {"Intelligence", "Treinar INTELIGÊNCIA"}, {"Defense", "Treinar DEFESA"}}) do
    local key = data[1]
    button(data[2], config.TRAININGS[key].color, function() actionRemote:FireServer("Train", key) end)
end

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

title("MISSOES DE INICIANTE")
local questLabels: {[string]: TextLabel} = {}
for _, questId in ipairs(config.QUEST_ORDER) do
    local labelQuest = addText("Missao em carregamento...", 34, Color3.fromRGB(193, 214, 247))
    questLabels[questId] = labelQuest
end
local dailyButton = button("Receber presente diario", Color3.fromRGB(58, 135, 127), function()
    actionRemote:FireServer("DailyReward")
end)
addText("Presente diario fixo, sem exigir sequencia de dias.", 34, Color3.fromRGB(180, 193, 221))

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

title("LOJA")
local vipButton = button("VIP cosmético", Color3.fromRGB(175, 129, 38), function()
    if config.VIP_PASS_ID > 0 then
        MarketplaceService:PromptGamePassPurchase(player, config.VIP_PASS_ID)
    end
end)
vipButton.Visible = config.VIP_PASS_ID > 0
addText("MVP: sem caixas pagas, sem compra de poder e sem vantagens competitivas por Robux.", 50, Color3.fromRGB(180, 193, 221))

local expanded = true
toggle.Activated:Connect(function()
    expanded = not expanded
    scroll.Visible = expanded
    main.Size = expanded and UDim2.fromOffset(370, 650) or UDim2.fromOffset(370, 68)
    toggle.Text = expanded and "−" or "+"
end)

updateRemote.OnClientEvent:Connect(function(action: string, state: any, notification: string?)
    if action == "Battle" and typeof(state) == "table" then
        battleLog.Text = (state.Victory and "VITORIA" or "DERROTA") .. " vs " .. tostring(state.Enemy) ..
            " (" .. tostring(state.Turns) .. " rodadas)\n" .. tostring(state.Recap)
        battleLog.Size = UDim2.new(1, 0, 0, 60 + math.min(12, state.Turns or 0) * 18)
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
    stat.Text = string.format("💪 FOR %d    ⚡ VEL %d\n🧠 INT %d    🛡 DEF %d",
        active.Strength, active.Speed, active.Intelligence, active.Defense)
    for i, b in ipairs(cloneButtons) do
        local mini = state.Minis[i]
        if mini then
            b.Visible = true
            b.Text = (i == state.Active and "● " or "○ ") .. "Mini " .. i .. " — " .. config.CLASSES[mini.Class].label .. " N" .. mini.Level
        else
            b.Visible = false
        end
    end
    newMini.Visible = state.Slots < config.MAX_MINIS
    if newMini.Visible then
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
    if typeof(notification) == "string" and #notification > 0 then message.Text = notification end
    if not state.SaveEnabled then
        message.Text = "⚠️ SALVAMENTO OFFLINE: progresso desta sessão não será guardado. Publique o jogo e habilite API Services para testar."
    end
end)
actionRemote:FireServer("RequestState")

]========])

print("Train Your Mini-Me v0.2 instalado; pressione Play para testar.")
