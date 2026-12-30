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
-- Studio local uses temporary profiles; never touch production data in Studio.
local store: GlobalDataStore? = nil
if not RunService:IsStudio() then
    local ok, result = pcall(function()
        return DataStoreService:GetDataStore(Config.DATASTORE)
    end)
    if ok then store = result else warn("Mini-Me: DataStore indisponível:", result) end
end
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
    gui.Size = UDim2.fromOffset(190, 48)
    gui.StudsOffsetWorldSpace = Vector3.new(0, 5, 0)
    gui.AlwaysOnTop = false
    gui.MaxDistance = 38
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
    return { Version = 2, Rebirths = 0, Coins = 100, Wins = 0, Slots = 1, Active = 1, Minis = { defaultMini() }, Trains = 0, PvEWins = 0, QuestClaimed = {}, DailyClaimedDay = "" }
end
local function sanitNum(value: any, low: number, high: number, fallback: number): number
    if typeof(value) ~= "number" or value ~= value then return fallback end
    return math.floor(math.clamp(value, low, high))
end
local function sanitize(raw: any): any
    local d = defaultProfile()
    if typeof(raw) ~= "table" then return d end
    d.Rebirths = sanitNum(raw.Rebirths, 0, 100000, 0)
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
        local rebirths = leaderstats:FindFirstChild("Rebirths")
        if rebirths and rebirths:IsA("IntValue") then rebirths.Value = profiles[player].Rebirths end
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
-- Drive the R15 skeleton explicitly; anchored followers do not rely on humanoid physics.
local miniRigs = setmetatable({}, {__mode="k"})
local function rigFor(model: Model)
    local cached=miniRigs[model]
    if cached then return cached end
    local joints={}
    local root=model:FindFirstChild("HumanoidRootPart")
    local reached={[root]=true}
    local pending={}
    for _,node in ipairs(model:GetDescendants()) do
        if node:IsA("Motor6D") and node.Part0 and node.Part1 then table.insert(pending,node) end
    end
    for _=1,#pending do
        local changed=false
        for i=#pending,1,-1 do
            local j=pending[i]
            if reached[j.Part0] then
                table.insert(joints,{joint=j,base=j.C0})
                reached[j.Part1]=true
                table.remove(pending,i)
                changed=true
            end
        end
        if not changed then break end
    end
    cached={joints=joints,phase=0}
    miniRigs[model]=cached
    return cached
end
local function applyRig(model: Model, angles: any)
    for _,entry in ipairs(rigFor(model).joints) do
        local j=entry.joint
        if j.Part0 and j.Part1 then
            local rotation=angles[j] or CFrame.identity
            j.Transform=CFrame.identity
            j.C0=entry.base*rotation
            j.Part1.CFrame=j.Part0.CFrame*j.C0*j.C1:Inverse()
        end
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
        if humanoid then humanoid.EvaluateStateMachine=false; humanoid.AutoRotate=false end
        local rig=rigFor(model)
        for _,entry in ipairs(rig.joints) do entry.joint.Part1.Anchored=true end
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

local trainingPose: {[Player]: any} = {}
local occupiedEquipment: {[string]: Player} = {}
local treadmillBelts: {[string]: {BasePart}} = {}
local punchingBags: {[string]: {part: BasePart, origin: CFrame}} = {}
local function clearTraining(player: Player, pose: any)
    if trainingPose[player] ~= pose then return end
    trainingPose[player]=nil
    occupiedEquipment[pose.key]=nil
    busy[player]=nil
    if pose.weights then pose.weights:Destroy() end
    local bag=punchingBags[pose.key]
    if bag then bag.part.CFrame=bag.origin end
    for _,joint in ipairs(pose.joints) do
        local base=joint:GetAttribute("TrainBase")
        if typeof(base)=="CFrame" then joint.C0=base; joint:SetAttribute("TrainBase",nil) end
    end
    for _,stripe in ipairs(treadmillBelts[pose.key] or {}) do
        local origin=stripe:GetAttribute("BeltOrigin")
        if typeof(origin)=="Vector3" then stripe.Position=origin end
    end
end
local function attachWeights(model: Model, index: number): Folder
    local folder=Instance.new("Folder")
    folder.Name="TrainingWeights"
    folder.Parent=model
    for _,name in ipairs({"LeftHand","RightHand"}) do
        local hand=model:FindFirstChild(name,true)
        if hand and hand:IsA("BasePart") then
            for _,offset in ipairs({-0.38,0,0.38}) do
                local p=Instance.new("Part")
                p.Name="TrainingDumbbell"
                p.Shape=Enum.PartType.Cylinder
                local diameter=0.42+index*0.055
                p.Size=offset==0 and Vector3.new(0.65,0.12,0.12) or Vector3.new(0.19,diameter,diameter)
                p.Color=offset==0 and Color3.fromRGB(150,160,170) or Color3.fromRGB(35,40,48)
                p.Material=Enum.Material.Metal
                p.CanCollide=false
                p.CanTouch=false
                p.CanQuery=false
                p.Massless=true
                p.CFrame=hand.CFrame*CFrame.new(offset, -hand.Size.Y*0.35, -hand.Size.Z*0.45)
                p.Parent=folder
                local weld=Instance.new("WeldConstraint")
                weld.Part0=hand
                weld.Part1=p
                weld.Parent=p
            end
        end
    end
    return folder
end
local function train(player: Player, attribute: string, tierIndex: number?)
    local t = Config.TRAININGS[attribute]
    local d = profiles[player]
    local index = tierIndex or 1
    local tier = Config.TRAIN_TIERS[index]
    if not t or not d or not tier or busy[player] then return end
    local position = Config.EquipmentPosition(attribute,index)
    if not within(player, position, Config.TRAIN_DISTANCE) then return end
    if d.Rebirths < tier.rebirths then
        push(player,"Bloqueado: precisa de "..tier.rebirths.." renascimentos.")
        return
    end
    if throttled(player, "Train", Config.TRAIN_COOLDOWN) then return end
    local key=attribute..":"..index
    if occupiedEquipment[key] then push(player,"Equipamento ocupado."); return end
    local model=(followers[player] or {})[d.Active]
    if not model or not model.Parent then return end
    occupiedEquipment[key]=player
    busy[player]=true
    local pose={model=model,position=position,attribute=attribute,start=os.clock(),key=key,index=index,active=d.Active,weights=attribute=="Strength" and attachWeights(model,index) or nil}
    pose.joints={}
    for _,joint in ipairs(model:GetDescendants()) do
        if joint:IsA("Motor6D") then
            joint:SetAttribute("TrainBase",joint.C0)
            table.insert(pose.joints,joint)
        end
    end
    trainingPose[player]=pose
    push(player,"Treinando "..t.label.." por 5 segundos...")
    task.delay(5,function()
    if trainingPose[player]~=pose then return end
    clearTraining(player,pose)
    if profiles[player]~=d or player.Parent~=Players or not model.Parent or d.Active~=pose.active then return end
    if not within(player,position,Config.TRAIN_DISTANCE) then push(player,"Treino cancelado: voce se afastou."); return end
    local mini = getMini(player)
    local before=mini[attribute]
    mini[attribute] = math.min(200, before + tier.stat)
    local xp=math.floor(Config.TRAIN_XP*tier.xp)
    local levels = gainXP(mini, xp)
    d.Coins += Config.TRAIN_COINS
    d.Trains += 1
    local grants = grantCompletedQuests(d)
    refreshLabels(player)
    push(player, "+"..(mini[attribute]-before).." "..t.label.." · +"..xp.." XP (base) · +5 moedas"..(levels>0 and " · SUBIU DE NÍVEL!" or "")..questSuffix(grants))
    end)
end
local function rebirth(player:Player)
    local d=profiles[player]
    if not d or busy[player] or throttled(player,"Rebirth",1) then return end
    local mini=getMini(player)
    if mini.Level<Config.MAX_LEVEL then push(player,"Renascimento exige nivel "..Config.MAX_LEVEL); return end
    d.Rebirths+=1
    mini.Level=1
    mini.XP=0
    for _,key in ipairs({"Strength","Speed","Intelligence","Defense"}) do mini[key]=5 end
    refreshLabels(player)
    push(player,"Renascimento concluido! Total: "..d.Rebirths)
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
local FOREST=Vector3.new(0,0,650)
-- Separate stadium zone, away from the plaza, park and forest.
local PVP_STADIUM=Vector3.new(460,0,0)
local function forestTravel(player: Player, destination: Vector3)
    if busy[player] or not profiles[player] then return end
    local char=player.Character
    local hum=char and char:FindFirstChildOfClass("Humanoid")
    if not char or not hum or hum.Health<=0 then return end
    char:PivotTo(CFrame.new(destination))
    for i,model in ipairs(followers[player] or {}) do
        if model.Parent then model:PivotTo(CFrame.new(destination+Vector3.new((i-2)*2.6,0,4))) end
    end
end
-- Shift PvE away from the future PvP build zone, keeping its teleport interaction aligned.
local PVE_GATE_POS=Vector3.new(Config.ARENA_PVE_POS.X-15,0,Config.ARENA_PVE_POS.Z+4)
-- PvP gateway sits beside the existing PvE gateway; the PvE position remains untouched.
local PVP_GATE_POS=PVE_GATE_POS+Vector3.new(19,0,0)
local function beginPvE(player: Player)
    if within(player,PVE_GATE_POS,Config.ARENA_DISTANCE) then
        forestTravel(player,FOREST+Vector3.new(0,4,-88))
    else push(player,"Va ate o portal PvE.") end
end
local function queuePvP(player: Player)
    if busy[player] or not profiles[player] then return end
    if not within(player, PVP_STADIUM+Vector3.new(0,1,-44), 19) then push(player, "Entre no ginásio e use o terminal de duelos."); return end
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
-- The default Roblox Studio Baseplate and our generated Base were coplanar.
-- Their overlapping surfaces cause map-wide z-fighting (gray/green flashing).
-- Remove ONLY the unmodified starter Baseplate; never touch authored plaza,
-- roads, parks, buildings, PvP or any other custom floor.
local starterBaseplate=workspace:FindFirstChild("Baseplate")
if starterBaseplate and starterBaseplate:IsA("BasePart")
    and starterBaseplate.Anchored
    and starterBaseplate.Size.X>=250 and starterBaseplate.Size.Z>=250
    and math.abs(starterBaseplate.Position.X)<2 and math.abs(starterBaseplate.Position.Z)<2 then
    starterBaseplate:Destroy()
end
-- Exactly one continuous grass base under all existing authored surfaces.
part("Base", Vector3.new(275, 1, 250), Vector3.new(0, -0.5, 0), Color3.fromRGB(90,139,77), Enum.Material.Grass)
-- Campus foundation: preserve all existing interaction coordinates.
local Lighting = game:GetService("Lighting")
Lighting.ClockTime = 15.5
Lighting.Brightness = 2.2
Lighting.GlobalShadows = true
Lighting.ShadowSoftness = 0.35
Lighting.OutdoorAmbient = Color3.fromRGB(112,123,139)
Lighting.Ambient = Color3.fromRGB(94,101,115)
Lighting.EnvironmentDiffuseScale = 0.65
Lighting.EnvironmentSpecularScale = 0.8
local function plazaEffect(className: string,name: string)
    local old = Lighting:FindFirstChild(name)
    if old then old:Destroy() end
    local effect = Instance.new(className)
    effect.Name = name
    effect.Parent = Lighting
    return effect
end
local grading = plazaEffect("ColorCorrectionEffect","MiniMeColorGrade") :: ColorCorrectionEffect
grading.Contrast = 0.06
grading.Saturation = 0.04
grading.TintColor = Color3.fromRGB(255,249,239)
local bloom = plazaEffect("BloomEffect","MiniMeSoftBloom") :: BloomEffect
bloom.Intensity = 0.12
bloom.Size = 20
bloom.Threshold = 2
local rays = plazaEffect("SunRaysEffect","MiniMeSunRays") :: SunRaysEffect
rays.Intensity = 0.035
rays.Spread = 0.7
local asphalt = Color3.fromRGB(48, 55, 72)
local concrete = Color3.fromRGB(104, 117, 140)
local cyan = Color3.fromRGB(75, 220, 255)
local function ground(name: string, x: number, z: number, w: number, d: number, color: Color3)
    part(name, Vector3.new(w, 0.12, d), Vector3.new(x, 0.06, z), color, Enum.Material.Concrete)
end
ground("Avenida central", 0, 0, 18, 240, asphalt)
ground("Avenida transversal", 0, 0, 260, 12, asphalt)
part("Gramado distrito laboratorio",Vector3.new(42,0.14,36),Vector3.new(-52,0.09,-85),Color3.fromRGB(90,139,77),Enum.Material.Grass)
-- The former gray PvE pad is removed; the old site is a flat grass lawn.
part("Gramado antiga plataforma PvE",Vector3.new(24,0.14,36),Vector3.new(42,0.09,-85),Color3.fromRGB(90,139,77),Enum.Material.Grass)
part("Gramado futuro distrito PvP",Vector3.new(24,0.14,36),Vector3.new(68,0.09,-85),Color3.fromRGB(90,139,77),Enum.Material.Grass)
local function portal(name: string, x: number, z: number, width: number, accent: Color3)
    for _, side in ipairs({-1, 1}) do
        part(name .. " coluna", Vector3.new(1.5, 8, 1.5), Vector3.new(x + side * width/2, 4, z), concrete, Enum.Material.Metal)
    end
    part(name .. " arco", Vector3.new(width+1.5, 1, 1.5), Vector3.new(x, 8, z), accent, Enum.Material.Metal)
end
portal("Laboratorio", -52, -66, 20, Color3.fromRGB(246,190,91))
-- Legacy arena architecture removed.
-- Legacy arena architecture removed.
-- Legacy placeholder shops removed; future shops will use a separate district.

-- Invisible collision perimeter, extending above normal jump height.
local function boundary(name, size, position)
    local wall = part(name, size, position, concrete, Enum.Material.SmoothPlastic)
    wall.Transparency = 1
    wall.CanCollide = true
    wall.CanTouch = false
    wall.CanQuery = true
    wall.CastShadow = false
end
for _, x in ipairs({-132, 132}) do
    boundary("Barreira invisivel lateral", Vector3.new(2, 200, 242), Vector3.new(x, 95, 0))
end
for _, z in ipairs({-120, 120}) do
    boundary("Barreira invisivel frontal", Vector3.new(266, 200, 2), Vector3.new(0, 95, z))
end

-- Grand plaza: 80 x 80 studs, central spawn and usable park furniture.
local stone = Color3.fromRGB(211, 207, 193)
local darkStone = Color3.fromRGB(59, 72, 83)
local gold = Color3.fromRGB(185, 151, 87)
local wood = Color3.fromRGB(135, 91, 54)
local function plazaPiece(name: string, size: Vector3, pos: Vector3, color: Color3, material: Enum.Material?): Part
    local p = part(name, size, pos, color, material)
    p.CanCollide = false
    p.CanTouch = false
    p.CanQuery = false
    return p
end
local function disc(name: string, x: number, z: number, diameter: number, height: number, y: number, color: Color3, material: Enum.Material): Part
    local p = part(name, Vector3.new(height,diameter,diameter), Vector3.new(x,y,z), color, material)
    p.Shape = Enum.PartType.Cylinder
    p.Orientation = Vector3.new(0,0,90)
    return p
end
part("Praca fundacao", Vector3.new(80,0.3,80), Vector3.new(0,0.15,0), darkStone, Enum.Material.Slate)
for ix=-5,5 do
    for iz=-5,5 do
        plazaPiece("Pavimento", Vector3.new(7.12,0.1,7.12), Vector3.new(ix*7.2,0.35,iz*7.2), (ix+iz)%2==0 and stone or Color3.fromRGB(192,190,181), Enum.Material.Concrete)
    end
end
disc("Spawn base circular",0,0,22,0.35,0.48,darkStone,Enum.Material.Marble)
disc("Spawn aro dourado",0,0,20,0.16,0.73,gold,Enum.Material.Metal)
local emblem = disc("Spawn medalhao",0,0,18,0.16,0.89,Color3.fromRGB(36,76,99),Enum.Material.Marble)
local emblemGui = Instance.new("SurfaceGui")
emblemGui.Face = Enum.NormalId.Right
emblemGui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
emblemGui.PixelsPerStud = 30
emblemGui.Parent = emblem
local emblemText = Instance.new("TextLabel")
emblemText.Size = UDim2.fromScale(1,1)
emblemText.BackgroundTransparency = 1
emblemText.Text = "TYM\nTRAIN YOUR MINI-ME"
emblemText.TextColor3 = Color3.fromRGB(244,219,154)
emblemText.TextScaled = true
emblemText.Font = Enum.Font.GothamBold
emblemText.Parent = emblemGui
local spawn = Instance.new("SpawnLocation")
spawn.Name = "MiniMeSpawn"
spawn.Size = Vector3.new(8,0.2,8)
spawn.Position = Vector3.new(0,1.15,0)
spawn.Anchored = true
spawn.Neutral = true
spawn.Transparency = 1
spawn.CanCollide = false
spawn.Duration = 0
spawn.Parent = worldFolder
local decal = spawn:FindFirstChildOfClass("Decal")
if decal then decal:Destroy() end
-- Architectural fountain: open basin, layered stone and animated curved jets.
local fx,fz = 0,-25
local fountainStone = Color3.fromRGB(225,220,205)
disc("Fonte fundacao",fx,fz,19,0.3,0.55,darkStone,Enum.Material.Slate)
disc("Fonte degrau",fx,fz,18,0.3,0.85,fountainStone,Enum.Material.Marble)
disc("Fonte fundo",fx,fz,16,0.25,1.1,Color3.fromRGB(44,112,135),Enum.Material.SmoothPlastic)
local water = disc("Fonte agua",fx,fz,15.5,0.08,1.55,Color3.fromRGB(73,174,196),Enum.Material.Glass)
water.Transparency = 0.28
water.CanCollide = false
local function fountainRing(name: string,radius: number,y: number,height: number,depth: number,color: Color3,mat: Enum.Material)
    for i=0,47 do
        local angle = i*math.pi*2/48
        local p = part(name,Vector3.new(2*radius*math.tan(math.pi/48)+0.04,height,depth),Vector3.new(fx+math.sin(angle)*radius,y,fz+math.cos(angle)*radius),color,mat)
        p.Orientation = Vector3.new(0,math.deg(angle),0)
    end
end
fountainRing("Fonte parede",8,1.5,1.15,0.85,fountainStone,Enum.Material.Marble)
fountainRing("Fonte acabamento",8,2.12,0.25,1.15,stone,Enum.Material.Marble)
fountainRing("Fonte filete",8,1.95,0.12,1.18,gold,Enum.Material.Metal)
disc("Fonte pedestal base",fx,fz,4.8,0.5,1.8,fountainStone,Enum.Material.Marble)
disc("Fonte coluna",fx,fz,2.2,3.2,3.5,stone,Enum.Material.Marble)
disc("Fonte capitel",fx,fz,3.5,0.4,5.1,gold,Enum.Material.Metal)
disc("Fonte taca",fx,fz,5.8,0.55,5.55,fountainStone,Enum.Material.Marble)
local upperWater = disc("Fonte agua superior",fx,fz,5.2,0.1,5.88,Color3.fromRGB(112,204,220),Enum.Material.Glass)
upperWater.Transparency = 0.3
upperWater.CanCollide = false
local function fountainAttachment(pos: Vector3): Attachment
    local p = plazaPiece("Fonte emissor",Vector3.new(0.1,0.1,0.1),pos,stone)
    p.Transparency = 1
    local att = Instance.new("Attachment")
    att.Parent = p
    return att
end
local function stream(from: Vector3,to: Vector3,curve: number)
    local a = fountainAttachment(from)
    local b = fountainAttachment(to)
    local direction = (to-from).Unit
    a.WorldCFrame = CFrame.lookAt(from,from+Vector3.new(direction.X,1,direction.Z))*CFrame.Angles(0,math.pi/2,0)
    b.WorldCFrame = CFrame.lookAt(to,to+direction)*CFrame.Angles(0,math.pi/2,0)
    local beam = Instance.new("Beam")
    beam.Attachment0 = a
    beam.Attachment1 = b
    beam.CurveSize0 = curve
    beam.CurveSize1 = curve*0.4
    beam.Width0 = 0.19
    beam.Width1 = 0.12
    beam.Segments = 20
    beam.FaceCamera = true
    beam.Color = ColorSequence.new(Color3.fromRGB(186,232,244))
    beam.Transparency = NumberSequence.new(0.28)
    beam.Parent = a
    local splash = Instance.new("ParticleEmitter")
    splash.Texture = "rbxasset://textures/particles/sparkles_main.dds"
    splash.Rate = 12
    splash.Lifetime = NumberRange.new(0.25,0.55)
    splash.Speed = NumberRange.new(1,3)
    splash.SpreadAngle = Vector2.new(55,55)
    splash.Acceleration = Vector3.new(0,-10,0)
    splash.Size = NumberSequence.new({NumberSequenceKeypoint.new(0,0.18),NumberSequenceKeypoint.new(1,0)})
    splash.Color = ColorSequence.new(Color3.fromRGB(207,242,250))
    splash.Parent = b
end
for i=0,7 do
    local angle = i*math.pi/4
    local dx,dz = math.cos(angle),math.sin(angle)
    stream(Vector3.new(fx+dx*2.5,5.9,fz+dz*2.5),Vector3.new(fx+dx*5.8,1.65,fz+dz*5.8),3)
end
local topJet = fountainAttachment(Vector3.new(fx,6,fz))
local spray = Instance.new("ParticleEmitter")
spray.Texture = "rbxasset://textures/particles/sparkles_main.dds"
spray.Rate = 65
spray.Lifetime = NumberRange.new(0.8,1.1)
spray.Speed = NumberRange.new(8,10)
spray.Acceleration = Vector3.new(0,-20,0)
spray.SpreadAngle = Vector2.new(12,12)
spray.Size = NumberSequence.new(0.14)
spray.Color = ColorSequence.new(Color3.fromRGB(192,232,244))
spray.Parent = topJet
-- Full size benches: two actual Roblox Seats per bench.
local function bench(x: number,z: number,angle: number)
    local cf = CFrame.new(x,0.4,z)*CFrame.Angles(0,angle,0)
    local function piece(name: string,size: Vector3,offset: Vector3,color: Color3,mat: Enum.Material)
        local p = part(name,size,(cf*CFrame.new(offset)).Position,color,mat)
        p.CFrame = cf*CFrame.new(offset)
        return p
    end
    for _, dx in ipairs({-3.8,3.8}) do
        piece("Banco pe",Vector3.new(0.6,1.7,2.7),Vector3.new(dx,0.85,0),darkStone,Enum.Material.Metal)
        piece("Banco braco",Vector3.new(0.5,0.45,3),Vector3.new(dx,3,0),darkStone,Enum.Material.Metal)
    end
    for i=0,4 do
        piece("Banco ripas",Vector3.new(8.8,0.35,0.54),Vector3.new(0,1.7,-1.2+i*0.6),wood,Enum.Material.WoodPlanks)
    end
    for _,dx in ipairs({-3.8,3.8}) do
        piece("Banco suporte encosto",Vector3.new(0.35,2.3,0.35),Vector3.new(dx,2.7,1.4),darkStone,Enum.Material.Metal)
        piece("Banco acabamento braco",Vector3.new(0.65,0.18,2.8),Vector3.new(dx,3.3,0),wood,Enum.Material.WoodPlanks)
    end
    for i=0,2 do
        piece("Banco encosto",Vector3.new(8.8,0.55,0.35),Vector3.new(0,2.35+i*0.62,1.4),wood,Enum.Material.WoodPlanks)
    end
    for _, dx in ipairs({-2,2}) do
        local seat = Instance.new("Seat")
        seat.Name = "Assento funcional"
        seat.Size = Vector3.new(3.6,0.35,2.5)
        seat.CFrame = cf*CFrame.new(dx,2,0)
        seat.Anchored = true
        seat.Transparency = 1
        seat.Parent = worldFolder
    end
end
for _, side in ipairs({-1,1}) do
    for _, z in ipairs({-15,15}) do
        bench(side*23,z,side*math.pi/2)
    end
end
-- Layered stylized park vegetation, deterministic for every server.
local rng = Random.new(381)
local function limb(name: string,a: Vector3,b: Vector3,width: number,color: Color3)
    local p = plazaPiece(name,Vector3.new((b-a).Magnitude,width,width),(a+b)/2,color,Enum.Material.Wood)
    p.Shape = Enum.PartType.Cylinder
    p.CFrame = CFrame.lookAt((a+b)/2,b)*CFrame.Angles(0,math.pi/2,0)
end
local function tree(x: number,z: number,scale: number)
    local base = Vector3.new(x,1,z)
    local function at(dx,dy,dz) return base+Vector3.new(dx,dy,dz)*scale end
    limb("Tronco inferior",at(0,0,0),at(0.3,6,0),2.4*scale,Color3.fromRGB(105,75,48))
    limb("Tronco superior",at(0.3,5.5,0),at(-0.4,13,0.3),1.55*scale,wood)
    for i=0,6 do
        local angle=i*math.pi*2/7
        local dx,dz=math.cos(angle),math.sin(angle)
        limb("Raiz",at(dx*2.1,0.15,dz*2.1),at(0,1.4,0),0.65*scale,wood)
        local tip=at(dx*4.2,12+rng:NextNumber(-1,2),dz*4.2)
        limb("Galho principal",at(0,7+i%3,0),tip,0.85*scale,wood)
        for j=1,3 do
            local p=tip+Vector3.new(rng:NextNumber(-2.2,2.2),rng:NextNumber(0,3),rng:NextNumber(-2.2,2.2))*scale
            limb("Galho fino",tip,p,0.28*scale,wood)
            local leaf=plazaPiece("Folhagem",Vector3.new(6.5,4.8,6)*scale,p,Color3.fromRGB(45+j*12,105+i*6+j*5,55+j*7),Enum.Material.Grass)
            leaf.Shape=Enum.PartType.Ball
            leaf.Orientation=Vector3.new(rng:NextNumber(-18,18),rng:NextNumber(0,180),rng:NextNumber(-18,18))
        end
    end
    for i=1,5 do
        local leaf=plazaPiece("Copa alta",Vector3.new(7,5,7)*scale,at(rng:NextNumber(-3,3),15+rng:NextNumber(0,3),rng:NextNumber(-3,3)),Color3.fromRGB(72+i*5,133+i*6,67+i*4),Enum.Material.Grass)
        leaf.Shape=Enum.PartType.Ball
    end
end
for _,x in ipairs({-30,30}) do
    for _,z in ipairs({-30,30}) do
        part("Jardim borda",Vector3.new(17,0.5,17),Vector3.new(x,0.55,z),stone,Enum.Material.Marble)
        part("Jardim gramado",Vector3.new(16,0.2,16),Vector3.new(x,0.9,z),Color3.fromRGB(79,132,76),Enum.Material.Grass)
        tree(x,z,1.05)
    end
end
-- Paved promenades and planted outer lawns, leaving the four entrances open.
for _,side in ipairs({-1,1}) do
    for _,z in ipairs({-12,12}) do
        plazaPiece("Gramado lateral",Vector3.new(9,0.16,17),Vector3.new(side*34,0.47,z),Color3.fromRGB(76,125,70),Enum.Material.Grass)
    end
    for i=0,11 do
        local offset=12+i*2.25
        for _,zsign in ipairs({-1,1}) do
            plazaPiece("Mosaico caminho",Vector3.new(1.2,0.05,2.1),Vector3.new(side*6,0.43,zsign*offset),darkStone,Enum.Material.Slate)
        end
    end
end
-- Anime RPG landscape: continuous voxel terrain, not primitive spheres.
-- Only write outside the playable rectangle, never clear existing terrain.
local terrain = workspace.Terrain
local rockRng = Random.new(891)
local function terrainHeight(x:number,z:number):number
    local distance=math.max(math.abs(x)-132,math.abs(z)-120)
    local ramp=math.clamp((distance-24)/85,0,1)
    local broad=math.noise(x/175,z/175,13)
    local detail=math.noise(x/53,z/53,29)
    local ridge=1-math.abs(math.noise(x/100,z/100,41)*2)
    return math.max(0,ramp*(95+105*broad+32*detail+65*ridge)+math.max(0,distance-120)*0.22)
end
local function buildTerrainChunk(x0:number,z0:number)
    local resolution=4
    local region=Region3.new(Vector3.new(x0,-16,z0),Vector3.new(x0+64,256,z0+64)):ExpandToGrid(resolution)
    local materials,occupancy=terrain:ReadVoxels(region,resolution)
    for ix=1,#materials do
        local x=x0+(ix-0.5)*resolution
        for iz=1,#materials[ix][1] do
            local z=z0+(iz-0.5)*resolution
            if (math.abs(x)>156 or math.abs(z)>144) and not (math.abs(x-460)<125 and math.abs(z)<125) then
                local h=terrainHeight(x,z)
                local slope=math.max(math.abs(terrainHeight(x+8,z)-h),math.abs(terrainHeight(x,z+8)-h))
                for iy=1,#materials[ix] do
                    local bottom=-16+(iy-1)*resolution
                    local fill=math.clamp((h-bottom)/resolution,0,1)
                    if fill>0 and occupancy[ix][iy][iz]<fill then
                        local depth=h-bottom
                        materials[ix][iy][iz]=(depth<9 and slope<8) and Enum.Material.Grass or Enum.Material.Rock
                        occupancy[ix][iy][iz]=fill
                    end
                end
            end
        end
    end
    terrain:WriteVoxels(region,resolution,materials,occupancy)
end
-- Chunked generation keeps startup work bounded and yields between batches.
task.spawn(function()
    local ok,err=pcall(function()
        for x=-512,448,64 do
            for z=-512,448,64 do
                if x+64>156 or x< -156 or z+64>144 or z< -144 then
                    buildTerrainChunk(x,z)
                    task.wait()
                end
            end
        end
    end)
    if not ok then warn("Mini-Me: paisagem terrain:",err) end
end)
-- Low planted strips inside the perimeter, away from shops and interaction pads.
for _,side in ipairs({-1,1}) do
    for _,z in ipairs({-100,-50,0,50,100}) do
        local x=side*124
        local lawn=plazaPiece("Gramado periferico",Vector3.new(10,0.22,35),Vector3.new(x,0.2,z),Color3.fromRGB(91,139,76),Enum.Material.Grass)
        for j=1,5 do
            local shrub=plazaPiece("Arbusto periferico",Vector3.new(3.5,2.2,3.5),Vector3.new(x+rockRng:NextNumber(-2,2),1.1,z-14+j*5),Color3.fromRGB(55+j*5,105+j*5,53+j*3),Enum.Material.Grass)
            shrub.Shape=Enum.PartType.Ball
        end
    end
end
-- Two park wings: grass, water gardens, bridges and winding paths.
for _,side in ipairs({-1,1}) do
    local x=side*89
    local z=0
    part("Parque gramado",Vector3.new(72,0.28,84),Vector3.new(x,0.15,z),Color3.fromRGB(90,139,77),Enum.Material.Grass)
    -- Raised pond basin avoids cutting through the original baseplate.
    local pond=disc("Lago margem",x,z,34,0.65,0.55,Color3.fromRGB(158,155,135),Enum.Material.Slate)
    local pondWater=disc("Lago agua",x,z,30,0.12,0.94,Color3.fromRGB(53,145,166),Enum.Material.Glass)
    pondWater.Transparency=0.22
    pondWater.CanCollide=false
    for i=0,23 do
        local angle=i*math.pi/12
        local px,pz=x+math.cos(angle)*16,z+math.sin(angle)*16
        local rock=plazaPiece("Pedra margem",Vector3.new(rng:NextNumber(2,3.5),rng:NextNumber(0.7,1.4),2.5),Vector3.new(px,0.9,pz),Color3.fromRGB(130+i%3*12,135+i%3*10,128+i%3*8),Enum.Material.Rock)
        rock.Shape=Enum.PartType.Ball
    end
    -- Walkable bridge with a shallow arch and railings.
    for i=-8,8 do
        local y=1.1+1.35*math.cos(i*math.pi/18)
        part("Ponte tabua",Vector3.new(2.05,0.32,5),Vector3.new(x+i*2,y,z),wood,Enum.Material.WoodPlanks)
        for _,edge in ipairs({-1,1}) do
            if i%2==0 then
                part("Ponte poste",Vector3.new(0.28,2,0.28),Vector3.new(x+i*2,y+1,z+edge*2.4),darkStone,Enum.Material.Metal)
            end
            if i<8 then
                local nextY=1.1+1.35*math.cos((i+1)*math.pi/18)
                local p=part("Ponte corrimao",Vector3.new(2.1,0.25,0.3),Vector3.new(x+i*2+1,(y+nextY)/2+1.9,z+edge*2.4),wood,Enum.Material.Wood)
                p.Orientation=Vector3.new(0,0,math.deg(math.atan2(nextY-y,2)))
            end
        end
    end
    for i=0,24 do
        local angle=i*math.pi*2/25
        local px,pz=x+math.cos(angle)*24,z+math.sin(angle)*28
        local p=plazaPiece("Trilha curva",Vector3.new(6.8,0.12,5.8),Vector3.new(px,0.38,pz),stone,Enum.Material.Cobblestone)
        p.Orientation=Vector3.new(0,-math.deg(angle),0)
    end
    for i=0,5 do
        local angle=(i+0.5)*math.pi/3
        tree(x+math.cos(angle)*29,z+math.sin(angle)*34,0.7+rng:NextNumber(0,0.35))
    end
    for i=1,30 do
        local angle=rng:NextNumber(0,math.pi*2)
        local radius=rng:NextNumber(19,21)
        local p=plazaPiece("Vegetacao lago",Vector3.new(1.4,0.9,1.4),Vector3.new(x+math.cos(angle)*radius,0.75,z+math.sin(angle)*radius),Color3.fromRGB(61,112+i%4*9,64),Enum.Material.Grass)
        p.Shape=Enum.PartType.Ball
    end
end
-- Fine plaza details: inset border, warm park lanterns, shrubs and flower petals.
for _, side in ipairs({-1,1}) do
    plazaPiece("Praca moldura",Vector3.new(78,0.09,0.65),Vector3.new(0,0.45,side*39),gold,Enum.Material.Metal)
    plazaPiece("Praca moldura",Vector3.new(0.65,0.09,78),Vector3.new(side*39,0.45,0),gold,Enum.Material.Metal)
    for _, z in ipairs({-15,15}) do
        local x = side*32
        disc("Poste base",x,z,2.2,0.45,0.65,darkStone,Enum.Material.Metal)
        disc("Poste coluna",x,z,0.45,7,4.2,darkStone,Enum.Material.Metal)
        disc("Poste detalhe",x,z,0.85,0.22,6.9,gold,Enum.Material.Metal)
        local lamp = plazaPiece("Lanterna vidro",Vector3.new(1.25,1.6,1.25),Vector3.new(x,8,z),Color3.fromRGB(255,226,170),Enum.Material.Glass)
        lamp.Transparency = 0.18
        for _, dx in ipairs({-0.65,0.65}) do
            for _, dz in ipairs({-0.65,0.65}) do
                plazaPiece("Lanterna moldura",Vector3.new(0.12,1.7,0.12),Vector3.new(x+dx,8,z+dz),darkStone,Enum.Material.Metal)
            end
        end
        disc("Lanterna teto",x,z,1.9,0.35,8.95,darkStone,Enum.Material.Metal)
        local light = Instance.new("PointLight")
        light.Color = Color3.fromRGB(255,224,175)
        light.Brightness = 0.7
        light.Range = 11
        light.Shadows = true
        light.Parent = lamp
    end
end
for _, x in ipairs({-30,30}) do
    for _, z in ipairs({-30,30}) do
        for i=0,7 do
            local angle = i*math.pi/4
            local bx,bz = x+math.cos(angle)*4.3,z+math.sin(angle)*4.3
            local shrub = plazaPiece("Arbusto",Vector3.new(2.5,1.6,2.5),Vector3.new(bx,1.65,bz),Color3.fromRGB(56,116,68),Enum.Material.SmoothPlastic)
            shrub.Shape = Enum.PartType.Ball
        end
        for i=0,11 do
            local angle = i*math.pi/6
            local px,pz = x+math.cos(angle)*5.8,z+math.sin(angle)*5.8
            plazaPiece("Flor haste",Vector3.new(0.12,0.75,0.12),Vector3.new(px,1.35,pz),Color3.fromRGB(53,112,55))
            for j=0,4 do
                local petalAngle = j*math.pi*2/5
                local petal = plazaPiece("Flor petala",Vector3.new(0.38,0.2,0.38),Vector3.new(px+math.cos(petalAngle)*0.3,1.85,pz+math.sin(petalAngle)*0.3),i%2==0 and Color3.fromRGB(239,151,180) or Color3.fromRGB(255,222,128),Enum.Material.SmoothPlastic)
                petal.Shape = Enum.PartType.Ball
            end
        end
    end
end
for stat, t in pairs(Config.TRAININGS) do
    -- Basic training remains available via the menu and tier-one equipment.
end
for stat,t in pairs(Config.TRAININGS) do
    for index,tier in ipairs(Config.TRAIN_TIERS) do
        local pos=Config.EquipmentPosition(stat,index)
        local anchor=part("Treino "..stat.." "..tier.label,Vector3.new(2,0.2,2),Vector3.new(pos.X,1,pos.Z-3),t.color,Enum.Material.Metal)
        anchor.Transparency=1
        anchor.CanCollide=false
        local name=Config.EQUIPMENT_NAMES[stat][index]
        prompt(anchor,"Treinar "..tier.label,name.." | "..tier.rebirths.." R | XP x"..tier.xp,function(player) train(player,stat,index) end)
    end
end
local lab = part("Laboratorio de clones", Vector3.new(15, 1, 14), Config.LAB_POS, Color3.fromRGB(246, 190, 91), Enum.Material.SmoothPlastic)
sign(lab, "LABORATÓRIO\nCRIAR NOVOS MINI-MES")
prompt(lab, "Criar clone", "Laboratório", unlockSlot)
-- Match the green lawn used by the lakeside park, at the portal's NEW location.
part("Gramado entrada PvE",Vector3.new(19,0.16,18),Vector3.new(PVE_GATE_POS.X,0.11,PVE_GATE_POS.Z),Color3.fromRGB(90,139,77),Enum.Material.Grass)
local pve = part("Interacao Portal PvE", Vector3.new(9, 0.3, 7), PVE_GATE_POS+Vector3.new(0,0.22,0), Color3.fromRGB(75, 113, 95), Enum.Material.Slate)
pve.Transparency=1; pve.CanCollide=false; pve.CanTouch=false
prompt(pve, "Entrar no bosque", "PORTAL PvE", beginPvE)
-- City gateway is travel only; tournament matchmaking happens inside the stadium.
local pvp=part("Portal para Ginasio PvP",Vector3.new(8,0.25,6),PVP_GATE_POS+Vector3.new(0,0.22,0),Color3.fromRGB(90,139,77),Enum.Material.Grass)
pvp.Transparency=1; pvp.CanCollide=false; pvp.CanTouch=false
prompt(pvp,"Viajar ao ginásio","PORTAL PvP",function(player)
    if within(player,PVP_GATE_POS,Config.ARENA_DISTANCE) then
        forestTravel(player,PVP_STADIUM+Vector3.new(0,5,-44))
    end
end)

-- Phase 03.2: static architecture around the original interaction anchors.
-- Decorative geometry is non-collidable so it cannot block prompts or movement.
local shell = Color3.fromRGB(35, 47, 70)
local trim = Color3.fromRGB(120, 139, 165)
local function decor(name: string, size: Vector3, pos: Vector3, color: Color3, material: Enum.Material?): Part
    local p = part(name, size, pos, color, material)
    p.CanCollide = false
    p.CanTouch = false
    p.CanQuery = false
    return p
end
local function pavilion(name: string, center: Vector3, w: number, depth: number, accent: Color3)
    local x, z = center.X, center.Z
    for _, dx in ipairs({-1, 1}) do
        for _, dz in ipairs({-1, 1}) do
            decor(name .. " pilar", Vector3.new(1.2, 9, 1.2), Vector3.new(x+dx*w/2, 4.5, z+dz*depth/2), shell, Enum.Material.Metal)
        end
        decor(name .. " viga lateral", Vector3.new(1, 1, depth+1), Vector3.new(x+dx*w/2, 9, z), accent, Enum.Material.Metal)
    end
    for _, dz in ipairs({-1, 1}) do
        decor(name .. " viga", Vector3.new(w+1, 1, 1), Vector3.new(x, 9, z+dz*depth/2), accent, Enum.Material.Metal)
    end
    decor(name .. " cobertura", Vector3.new(w+2, 0.7, depth+2), Vector3.new(x, 10, z), shell, Enum.Material.Metal)
    decor(name .. " parede traseira",Vector3.new(w,8,0.7),Vector3.new(x,4.5,z+depth/2),trim,Enum.Material.Concrete)
    for _,side in ipairs({-1,1}) do
        local glass = decor(name .. " janela lateral",Vector3.new(0.4,5,depth-5),Vector3.new(x+side*w/2,5,z),Color3.fromRGB(113,167,187),Enum.Material.Glass)
        glass.Transparency=0.55
        decor(name .. " rodape",Vector3.new(0.8,2,depth),Vector3.new(x+side*w/2,1,z),shell,Enum.Material.Concrete)
    end
end
-- Phase 03.3A: unified academy, open central circulation and four training bays.
local ivory=Color3.fromRGB(231,229,218)
local navy=Color3.fromRGB(39,54,73)
local brass=Color3.fromRGB(190,155,83)
local glassBlue=Color3.fromRGB(139,193,207)
local function gymPart(name:string,size:Vector3,pos:Vector3,color:Color3,material:Enum.Material):Part
    return part("Academia "..name,size,pos,color,material)
end
local function gymLabel(parent:Part,face:Enum.NormalId,label:string,color:Color3)
    local gui=Instance.new("SurfaceGui")
    gui.Face=face
    gui.SizingMode=Enum.SurfaceGuiSizingMode.PixelsPerStud
    gui.PixelsPerStud=35
    gui.Parent=parent
    local text=Instance.new("TextLabel")
    text.Size=UDim2.fromScale(1,1)
    text.BackgroundTransparency=1
    text.Text=label
    text.TextColor3=color
    text.TextScaled=true
    text.Font=Enum.Font.GothamBold
    text.Parent=gui
end
gymPart("fundacao",Vector3.new(216,0.5,62),Vector3.new(0,0.25,78),ivory,Enum.Material.Marble)
gymPart("parede posterior",Vector3.new(216,15,1),Vector3.new(0,8,108.5),ivory,Enum.Material.Concrete)
for _,x in ipairs({-107.5,107.5}) do
    gymPart("lateral inferior",Vector3.new(1,3,61),Vector3.new(x,2,78),navy,Enum.Material.Concrete)
    local window=gymPart("lateral vidro",Vector3.new(0.6,11,61),Vector3.new(x,9,78),glassBlue,Enum.Material.Glass)
    window.Transparency=0.48
end
for _,x in ipairs({-107,-52,52,107}) do
    for _,z in ipairs({48,108}) do
        gymPart("coluna",Vector3.new(2,16,2),Vector3.new(x,8.5,z),ivory,Enum.Material.Concrete)
        gymPart("capitel",Vector3.new(3,0.6,3),Vector3.new(x,16,z),brass,Enum.Material.Metal)
    end
end
gymPart("cobertura",Vector3.new(220,0.8,64),Vector3.new(0,17,78),navy,Enum.Material.Metal)
gymPart("cornija frontal",Vector3.new(220,1,1),Vector3.new(0,16.5,46.5),brass,Enum.Material.Metal)
local fascia=gymPart("letreiro",Vector3.new(54,4,0.6),Vector3.new(0,14,47),navy,Enum.Material.Metal)
gymLabel(fascia,Enum.NormalId.Front,"ACADEMIA",brass)
local steel=Color3.fromRGB(143,153,164)
local rubber=Color3.fromRGB(36,39,45)
local red=Color3.fromRGB(155,55,53)
for stat,t in pairs(Config.TRAININGS) do
    local x=t.position.X
    gymPart("piso setor "..stat,Vector3.new(48,0.15,49),Vector3.new(x,0.58,78),navy,Enum.Material.SmoothPlastic)
    local board=gymPart("painel "..stat,Vector3.new(40,3,0.4),Vector3.new(x,12,108),navy,Enum.Material.Metal)
    gymLabel(board,Enum.NormalId.Front,string.upper(t.label),t.color)
    for _,dx in ipairs({-17,17}) do
        local lamp=decor("Academia luminaria",Vector3.new(0.5,0.2,48),Vector3.new(x+dx,16.4,78),ivory)
        local light=Instance.new("SurfaceLight")
        light.Face=Enum.NormalId.Bottom
        light.Brightness=1.2
        light.Range=25
        light.Parent=lamp
    end
    for index,tier in ipairs(Config.TRAIN_TIERS) do
        local pos=Config.EquipmentPosition(stat,index)
        local px,pz=pos.X,pos.Z
        local function eq(name:string,dx:number,y:number,dz:number,w:number,h:number,d:number,color:Color3):Part
            return decor("Equipamento "..stat.." "..index.." "..name,Vector3.new(w,h,d),Vector3.new(px+dx,y,pz+dz),color,Enum.Material.Metal)
        end
        local panel=eq("placa",0,5.5,5,11,2,0.3,navy)
        gymLabel(panel,Enum.NormalId.Front,Config.EQUIPMENT_NAMES[stat][index].." | "..tier.rebirths.." R",t.color)
        if stat=="Speed" then
            eq("base",0,1.1,0,5,0.8,8,steel)
            eq("correia",0,1.58,0,4,0.18,7,rubber)
            local stripes: {BasePart}={}
            treadmillBelts[stat..":"..index]=stripes
            for i=0,7 do
                local stripe=eq("faixa",0,1.69,-3.15+i*0.9,3.8,0.04,0.08,steel)
                stripe:SetAttribute("BeltOrigin",stripe.Position)
                table.insert(stripes,stripe)
            end
            for _,dx in ipairs({-2.2,2.2}) do
                eq("suporte",dx,3,3.5,0.4,3.5,0.4,steel)
                eq("apoio",dx,4.5,1.5,0.4,0.4,4,steel)
            end
            local console=eq("console",0,4.7,3.5,4,1.2,0.4,navy)
            gymLabel(console,Enum.NormalId.Front,"RUN  /  "..tier.label,t.color)
        elseif stat=="Strength" then
            eq("rack",0,1.3,3.5,8,1.2,2,steel)
            for _,dx in ipairs({-2,2}) do
                local bar=eq("halter",dx,2.2,3.5,2,0.2,0.2,steel)
                bar.Shape=Enum.PartType.Cylinder
                for _,side in ipairs({-1,1}) do
                    local weight=eq("peso",dx+side*0.8,2.2,3.5,0.45,1+index*0.12,1+index*0.12,rubber)
                    weight.Shape=Enum.PartType.Cylinder
                end
            end
            if index>1 then
                eq("banco base",0,1.1,0,3,0.8,5,steel)
                eq("banco",0,2,0,2.6,0.5,5,red)
            end
        elseif stat=="Defense" then
            local bag=eq("saco",0,4,2,4.8,2.5,2.5,red)
            bag.Shape=Enum.PartType.Cylinder
            bag.Orientation=Vector3.new(0,0,90)
            punchingBags[stat..":"..index]={part=bag,origin=bag.CFrame}
            eq("suporte",0,7,2,0.3,3,0.3,steel)
        else
            eq("mesa",0,1.9,2,7,0.25,3,steel)
            for _,dx in ipairs({-3,3}) do eq("perna mesa",dx,1.25,2,0.35,1.3,2.5,navy) end
            eq("teclado",0,2.08,0.85,1.7,0.12,0.65,rubber)
            for row=0,2 do for col=0,7 do
                eq("tecla",-0.7+col*0.2,2.16,0.65+row*0.19,0.14,0.04,0.13,steel)
            end end
            eq("cadeira base",0,0.85,-0.8,1.6,0.25,1.6,steel)
            eq("cadeira haste",0,1.05,-0.8,0.35,0.5,0.35,steel)
            eq("cadeira assento",0,1.35,-0.8,1.5,0.2,1.4,navy)
            eq("cadeira encosto",0,1.95,-1.45,1.5,1.1,0.2,navy)
            local monitor=eq("monitor",0,2.85,3,3,1.5,0.3,navy)
            gymLabel(monitor,Enum.NormalId.Front,"SIMULADOR "..tier.label,t.color)
        end
    end
end
-- Entrance stays open across all bays; no doors obstruct training prompts.
local function arenaShell(name: string, center: Vector3, accent: Color3)
    pavilion(name, center, 22, 28, accent)
    for _, side in ipairs({-1, 1}) do
        for tier = 1, 3 do
            decor(name .. " arquibancada", Vector3.new(2, tier*0.8, 20), Vector3.new(center.X+side*(8+tier), tier*0.4, center.Z), shell, Enum.Material.Metal)
        end
    end
    for _, dz in ipairs({-1, 1}) do
        decor(name .. " faixa", Vector3.new(16, 0.12, 0.6), Vector3.new(center.X, 0.24, center.Z+dz*12), accent, Enum.Material.Metal)
    end
end
-- Prototype of a dedicated red-versus-blue Mini-Me tournament stadium.
-- Spatially isolated so later expansion cannot overwrite the city.
do
    local red=Color3.fromRGB(218,67,75)
    local blue=Color3.fromRGB(55,125,235)
    local charcoal=Color3.fromRGB(34,43,58)
    local light=Color3.fromRGB(228,234,238)
    local gold=Color3.fromRGB(237,190,80)
    local function piece(name,size,offset,color,material)
        return part(name,size,PVP_STADIUM+offset,color,material or Enum.Material.SmoothPlastic)
    end
    -- Entire site is 180x180 studs, with solid floor and invisible perimeter.
    piece("Ginasio PvP terreno reservado",Vector3.new(180,2,180),Vector3.new(0,-1,0),Color3.fromRGB(90,139,77),Enum.Material.Grass)
    for _,side in ipairs({-1,1}) do
        local wall=piece("Ginasio limite lateral",Vector3.new(2,90,180),Vector3.new(side*89,44,0),charcoal)
        wall.Transparency=1; wall.CanCollide=true; wall.CanTouch=false
        local endWall=piece("Ginasio limite frontal",Vector3.new(180,90,2),Vector3.new(0,44,side*89),charcoal)
        endWall.Transparency=1; endWall.CanCollide=true; endWall.CanTouch=false
    end
    -- Circular enclosed stadium: 64 radial segments and a continuous circular roof.
    local centerZ=4
    -- Flat thin foundation, rather than a massive rotated cylinder.
    -- Terrain generator creates mountains outside the city, including x=460.
    -- Remove those voxels inside the isolated stadium, preventing the huge
    -- rock wall that traps players and hides the courts.
    workspace.Terrain:FillBlock(CFrame.new(PVP_STADIUM+Vector3.new(0,85,0)),Vector3.new(244,180,244),Enum.Material.Air)
    local stadiumFloor=piece("Estadio piso interno",Vector3.new(152,0.3,152),Vector3.new(0,0.15,centerZ),charcoal,Enum.Material.Concrete)
    local roof=piece("Estadio cobertura circular fechada",Vector3.new(1.8,178,178),Vector3.new(0,35,centerZ),Color3.fromRGB(35,48,72),Enum.Material.Metal)
    roof.Shape=Enum.PartType.Cylinder; roof.Orientation=Vector3.new(0,0,90)
    roof.CanCollide=false
    -- Angled rings make a continuous bowl with spectator tiers.
    local spectatorColors={Color3.fromRGB(67,94,145),Color3.fromRGB(169,70,81),Color3.fromRGB(94,108,130)}
    local fanSpawnPoints: {Vector3} = {}
    local function ringPart(name,radius,angle,y,width,height,depth,color,material)
        local angleRad=math.rad(angle)
        local x=math.sin(angleRad)*radius
        local z=centerZ+math.cos(angleRad)*radius
        local p=piece(name,Vector3.new(width,height,depth),Vector3.new(x,y,z),color,material)
        p.CFrame=CFrame.new(PVP_STADIUM+Vector3.new(x,y,z))*CFrame.Angles(0,angleRad,0)
        return p
    end
    for segment=0,63 do
        local angle=segment*360/64
        -- Keep the south entrance clear below the overhead arch.
        local south=math.abs(((angle+180)%360)-180)<11 and math.cos(math.rad(angle))<0
        for tier=1,4 do
            local radius=66+(tier-1)*4.5
            local height=2+tier*2.7
            local stand=ringPart("Estadio arquibancada circular",radius,angle,height/2,6.35,height,4.35,Color3.fromRGB(69,79,99),Enum.Material.Concrete)
            stand.CanCollide=false -- decorative stone tiers must never trap players
            local seat=ringPart("Estadio assento circular",radius,angle,height+0.25,6.1,0.35,4.1,spectatorColors[(tier+segment)%3+1],Enum.Material.SmoothPlastic)
            seat.CanCollide=false -- inaccessible stands are protected by the inner barrier
        end
        if not south then
            local facade=ringPart("Estadio parede circular",86,angle,18,9,34,2,Color3.fromRGB(55,72,98),Enum.Material.Concrete)
            facade.CanCollide=true -- outside players cannot walk through the stadium
        end
        ringPart("Estadio aro iluminado",85,angle,31,6.6,0.55,0.8,segment%2==0 and blue or red,Enum.Material.Neon)
        -- Populate every tier with real Roblox R15 avatar rigs, no primitive mannequins.
        -- One avatar per seat segment, 4 tiers x 64 segments = 256 fixed supporters.
        for tier=1,4 do
            local rad=math.rad(angle)
            local radius=66+(tier-1)*4.5
            local seatHeight=2+tier*2.7
            table.insert(fanSpawnPoints,PVP_STADIUM+Vector3.new(math.sin(rad)*radius,seatHeight+1.15,centerZ+math.cos(rad)*radius))
        end
    end
    -- Stone spectator tiers have no collision. Only this single invisible ring
    -- blocks entry, so walking into the boundary cannot enclose the character.
    -- One continuous inner barrier: visitors remain in the public concourse.
    -- Outer facade stays solid, but no second invisible trapping corridor.
    for segment=0,95 do
        local angle=segment*360/96
        local wall=ringPart("Arquibancada limite interno invisivel",58.5,angle,14,6.05,28,1.6,charcoal)
        wall.Transparency=1; wall.CanCollide=true; wall.CanTouch=false
        wall.CanQuery=false; wall.CastShadow=false
    end
    -- Create R15 supporter templates before parenting to Workspace.
    -- This prevents temporary heads/parts appearing at the map spawn.
    task.spawn(function()
        local wardrobe={
            {top=blue,bottom=Color3.fromRGB(31,45,75)},
            {top=red,bottom=Color3.fromRGB(44,43,64)},
            {top=Color3.fromRGB(234,194,71),bottom=Color3.fromRGB(55,65,83)},
            {top=Color3.fromRGB(62,171,116),bottom=Color3.fromRGB(35,47,64)},
            {top=Color3.fromRGB(178,99,203),bottom=Color3.fromRGB(49,52,71)},
            {top=Color3.fromRGB(240,130,60),bottom=Color3.fromRGB(55,56,71)}
        }
        local templates: {Model}={}
        for i,style in ipairs(wardrobe) do
            local desc=Instance.new("HumanoidDescription")
            desc.HeadColor=Color3.fromRGB(220,172,130)
            desc.LeftArmColor=desc.HeadColor; desc.RightArmColor=desc.HeadColor
            desc.LeftLegColor=style.bottom; desc.RightLegColor=style.bottom
            desc.TorsoColor=style.top
            local ok,rig=pcall(function()
                return Players:CreateHumanoidModelFromDescriptionAsync(desc,Enum.HumanoidRigType.R15)
            end)
            desc:Destroy()
            if ok and rig then
                rig.Archivable=true
                for _,item in ipairs(rig:GetDescendants()) do
                    if item:IsA("BasePart") then
                        item.Anchored=true; item.CanCollide=false; item.CanTouch=false; item.CanQuery=false
                    elseif item:IsA("Humanoid") then
                        item.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None
                    elseif item:IsA("Script") or item:IsA("LocalScript") then
                        item:Destroy()
                    end
                end
                rig.Parent=nil
                table.insert(templates,rig)
            else
                warn("Ginasio: nao foi possivel criar modelo R15 de torcedor",i)
            end
        end
        if #templates==0 then warn("Ginasio: nenhum torcedor R15 foi gerado") return end
        local crowd=Instance.new("Folder")
        crowd.Name="Torcedores Roblox - arquibancadas"
        crowd.Parent=worldFolder
        for index,pos in ipairs(fanSpawnPoints) do
            local fan=templates[(index-1)%#templates+1]:Clone()
            fan.Name="Torcedor fixo "..index
            -- Rig pivot is at its feet; align directly above the circular seat.
            local relative=pos-PVP_STADIUM
            local lookAt=PVP_STADIUM+Vector3.new(0,pos.Y-PVP_STADIUM.Y,centerZ)
            fan:PivotTo(CFrame.lookAt(pos,lookAt))
            -- Cosmetic hat and snack props, fixed to avatar head/hand.
            local head=fan:FindFirstChild("Head")
            if head and head:IsA("BasePart") and index%3==0 then
                local cap=Instance.new("Part")
                cap.Name="Bone de torcedor"; cap.Size=Vector3.new(1.1,0.23,1.1)
                cap.Color=index%2==0 and blue or red
                cap.Anchored=true; cap.CanCollide=false; cap.CanTouch=false; cap.CanQuery=false
                cap.CFrame=head.CFrame*CFrame.new(0,0.55,0); cap.Parent=fan
                local brim=cap:Clone(); brim.Name="Aba do bone"
                brim.Size=Vector3.new(1.1,0.12,0.55)
                brim.CFrame=head.CFrame*CFrame.new(0,0.52,-0.65); brim.Parent=fan
            end
            local hand=fan:FindFirstChild("RightHand")
            if hand and hand:IsA("BasePart") and index%5==0 then
                local snack=Instance.new("Part")
                snack.Name="Pipoca de torcedor"; snack.Size=Vector3.new(0.55,0.75,0.55)
                snack.Color=Color3.fromRGB(242,213,108)
                snack.Material=Enum.Material.SmoothPlastic
                snack.Anchored=true; snack.CanCollide=false; snack.CanTouch=false; snack.CanQuery=false
                snack.CFrame=hand.CFrame*CFrame.new(0,-0.25,-0.25); snack.Parent=fan
            end
            fan.Parent=crowd -- only parent after full positioning and accessories
            if index%24==0 then task.wait() end
        end
        for _,template in ipairs(templates) do template:Destroy() end
    end)
    -- Front portal remains reachable; circular facade spans above it.
    -- Removed obsolete yellow arch intersecting the crowd.
    for _,x in ipairs({-34,34}) do
        for _,z in ipairs({-30,39}) do
            local lamp=piece("Estadio luz interna",Vector3.new(18,0.4,14),Vector3.new(x,33.6,z),Color3.fromRGB(213,233,255),Enum.Material.Neon)
            lamp.CanCollide=false
            local surface=Instance.new("SurfaceLight"); surface.Face=Enum.NormalId.Bottom; surface.Brightness=2.5; surface.Range=45; surface.Parent=lamp
        end
    end
    local courtPositions={
        Vector3.new(-32,0,-29),Vector3.new(32,0,-29),
        Vector3.new(-32,0,36),Vector3.new(32,0,36)
    }
    for i,center in ipairs(courtPositions) do
        local cx,cz=center.X,center.Z
        piece("Arena "..i.." piso",Vector3.new(53,0.3,49),Vector3.new(cx,1.05,cz),Color3.fromRGB(217,226,233))
        piece("Arena "..i.." azul",Vector3.new(24,0.06,40),Vector3.new(cx-12.5,1.25,cz),Color3.fromRGB(173,208,255))
        piece("Arena "..i.." vermelho",Vector3.new(24,0.06,40),Vector3.new(cx+12.5,1.25,cz),Color3.fromRGB(255,185,188))
        piece("Arena "..i.." linha central",Vector3.new(0.3,0.08,42),Vector3.new(cx,1.33,cz),charcoal,Enum.Material.Metal)
        piece("Arena "..i.." limite norte",Vector3.new(50,0.08,0.3),Vector3.new(cx,1.34,cz+21),gold,Enum.Material.Metal)
        piece("Arena "..i.." limite sul",Vector3.new(50,0.08,0.3),Vector3.new(cx,1.34,cz-21),gold,Enum.Material.Metal)
        for _,side in ipairs({-1,1}) do
            local c=side==-1 and blue or red
            piece("Arena "..i.." base Mini-Me",Vector3.new(5,0.2,6),Vector3.new(cx+side*17,1.4,cz),c,Enum.Material.SmoothPlastic)
            -- Low spectator benches outside the court, leaving the walkways open.
            piece("Arena "..i.." banco espectadores",Vector3.new(3,1.2,36),Vector3.new(cx+side*27,1.6,cz),Color3.fromRGB(80,96,119),Enum.Material.Metal)
        end
        -- Invisible solid perimeter: spectators cannot enter any court.
        -- Access for fighters will be server-controlled when live combat is implemented.
        for _,edge in ipairs({-1,1}) do
            local northSouth=piece("Arena "..i.." barreira invisivel norte sul",Vector3.new(54,13,1),Vector3.new(cx,7,cz+edge*24.5),charcoal)
            northSouth.Transparency=1; northSouth.CanCollide=true; northSouth.CanTouch=false; northSouth.CastShadow=false
            local eastWest=piece("Arena "..i.." barreira invisivel leste oeste",Vector3.new(1,13,50),Vector3.new(cx+edge*26.5,7,cz),charcoal)
            eastWest.Transparency=1; eastWest.CanCollide=true; eastWest.CanTouch=false; eastWest.CastShadow=false
        end
        local marker=piece("Arena "..i.." identificacao",Vector3.new(7,0.3,3),Vector3.new(cx,1.1,cz-23),gold,Enum.Material.Metal)
        sign(marker,"ARENA "..i.."\\nBATALHA LIVRE")
    end
    -- One shared normal-PvP queue for now. Per-court allocation comes with live battles.
    local queueAnchor=piece("Ginasio terminal duelos",Vector3.new(7,2,4),Vector3.new(0,1,-44),gold,Enum.Material.Metal)
    sign(queueAnchor,"BATALHAS LIVRES\\nENTRAR NA FILA")
    prompt(queueAnchor,"Procurar adversário","Batalha PvP",queuePvP)
    -- Two wall-mounted boards in front of the north spectator stands.
    -- Show global Top 100 in ten readable pages, rotating every eight seconds.
    local rankingBoards={}
    local function makeRankingBoard(title,x,z,accent)
        -- One hanging TV above each pair of battle courts, centered over the playing area.
        -- The displays are no longer over the spectator stands or attached to a wall.
        local screenCenter=Vector3.new(x,23.5,z)
        local backing=piece(title.." tela TV suspensa sobre arenas",Vector3.new(22,14,0.9),screenCenter,Color3.fromRGB(16,25,46),Enum.Material.Metal)
        backing.CFrame=CFrame.new(PVP_STADIUM+screenCenter)
        backing.CanCollide=false; backing.CanTouch=false; backing.CastShadow=true
        -- Ceiling plate and two short hangers connect to the top edge of each monitor.
        local mount=piece(title.." suporte teto",Vector3.new(5.5,0.7,3.2),Vector3.new(x,35.0,z),Color3.fromRGB(35,43,62),Enum.Material.Metal)
        mount.CanCollide=false; mount.CanTouch=false
        for _,offset in ipairs({-7,7}) do
            local rod=piece(title.." haste suspensao",Vector3.new(0.65,4.5,0.65),Vector3.new(x+offset,32.75,z),accent,Enum.Material.Metal)
            rod.CanCollide=false; rod.CanTouch=false
            local collar=piece(title.." fixacao monitor",Vector3.new(1.15,0.55,1.15),Vector3.new(x+offset,30.65,z),accent,Enum.Material.Metal)
            collar.CanCollide=false; collar.CanTouch=false
        end
        local screen=Instance.new("SurfaceGui")
        screen.Name="Ranking Top 100"; screen.Face=Enum.NormalId.Front
        screen.CanvasSize=Vector2.new(760,620); screen.LightInfluence=0
        screen.Parent=backing
        local frame=Instance.new("Frame"); frame.Size=UDim2.fromScale(1,1)
        frame.BackgroundColor3=Color3.fromRGB(13,21,41); frame.Parent=screen
        local outline=Instance.new("UIStroke"); outline.Color=accent; outline.Thickness=7; outline.Parent=frame
        local heading=Instance.new("TextLabel"); heading.Size=UDim2.new(1,0,0,74)
        heading.BackgroundTransparency=1; heading.Text=title
        heading.TextColor3=accent; heading.TextSize=36; heading.Font=Enum.Font.GothamBold; heading.Parent=frame
        local body=Instance.new("TextLabel"); body.Position=UDim2.fromOffset(24,82)
        body.Size=UDim2.new(1,-48,1,-150); body.BackgroundTransparency=1
        body.TextColor3=Color3.fromRGB(239,245,255); body.Font=Enum.Font.Code
        body.TextSize=30; body.TextXAlignment=Enum.TextXAlignment.Left
        body.TextYAlignment=Enum.TextYAlignment.Top; body.TextWrapped=false
        body.Text="Carregando classificacao..."; body.Parent=frame
        local footer=Instance.new("TextLabel"); footer.Position=UDim2.new(0,0,1,-57)
        footer.Size=UDim2.new(1,0,0,52); footer.BackgroundTransparency=1
        footer.TextColor3=Color3.fromRGB(170,189,214); footer.Font=Enum.Font.Gotham
        footer.TextSize=25; footer.Text="TOP 100  •  PAGINA 1/10"; footer.Parent=frame
        return {body=body,footer=footer}
    end
    -- Each screen is centered above one column of two courts (arenas 1+3 and 2+4).
    rankingBoards.wins=makeRankingBoard("MAIS VITORIAS",-32,3.5,gold)
    rankingBoards.level=makeRankingBoard("MAIS FORTES",32,3.5,blue)
    local winsOrdered=nil
    local levelOrdered=nil
    if not RunService:IsStudio() then
        local ok1,result1=pcall(function() return DataStoreService:GetOrderedDataStore("MiniMeGlobalWinsV1") end)
        if ok1 then winsOrdered=result1 end
        local ok2,result2=pcall(function() return DataStoreService:GetOrderedDataStore("MiniMeGlobalLevelV1") end)
        if ok2 then levelOrdered=result2 end
    end
    local nameCache={}
    local function rankedName(userId)
        if nameCache[userId] then return nameCache[userId] end
        local ok,name=pcall(function() return Players:GetNameFromUserIdAsync(userId) end)
        nameCache[userId]=ok and name or ("Jogador "..tostring(userId))
        return nameCache[userId]
    end
    local function topHundred(ordered,metric)
        local entries={}
        if ordered then
            local ok,pages=pcall(function() return ordered:GetSortedAsync(false,100) end)
            if ok then
                for _,entry in ipairs(pages:GetCurrentPage()) do
                    local userId=tonumber(entry.key)
                    if userId then
                        table.insert(entries,{name=rankedName(userId),value=entry.value})
                    end
                end
            end
        else
            -- Studio: show only actual current-session profiles, never fake players.
            for player,profile in pairs(profiles) do
                local level=1
                for _,mini in ipairs(profile.Minis) do level=math.max(level,mini.Level) end
                table.insert(entries,{name=player.DisplayName,value=metric=="wins" and profile.Wins or level})
            end
            table.sort(entries,function(a,b) return a.value>b.value end)
        end
        return entries
    end
    task.spawn(function()
        local winEntries,levelEntries={},{}
        local refresh=0
        local page=0
        while rankingBoards.wins.body.Parent and rankingBoards.level.body.Parent do
            if os.clock()>=refresh then
                winEntries=topHundred(winsOrdered,"wins")
                levelEntries=topHundred(levelOrdered,"level")
                refresh=os.clock()+120
            end
            for _,pair in ipairs({{rankingBoards.wins,winEntries,"vitorias"},{rankingBoards.level,levelEntries,"nivel"}}) do
                local board,entries,unit=pair[1],pair[2],pair[3]
                local lines={}
                for i=page*10+1,math.min((page+1)*10,#entries) do
                    local entry=entries[i]
                    local name=string.sub(entry.name,1,16)
                    table.insert(lines,string.format("%3d. %-16s %d %s",i,name,entry.value,unit))
                end
                board.body.Text=#lines>0 and table.concat(lines,"\\n") or "Nenhum jogador classificado nesta pagina."
                board.footer.Text=string.format("TOP 100  |  PAGINA %d/10  |  ATUALIZA 2 MIN",page+1)
            end
            page=(page+1)%10
            task.wait(8)
        end
    end)
    -- Removed yellow tournament columns intersecting supporters.
    local returnAnchor=piece("Ginasio portal de retorno",Vector3.new(8,0.3,6),Vector3.new(0,0.35,53),blue,Enum.Material.Neon)
    returnAnchor.Transparency=0.45; returnAnchor.CanCollide=false
    sign(returnAnchor,"VOLTAR À CIDADE")
    for _,side in ipairs({-1,1}) do
        piece("Retorno cidade pilar",Vector3.new(1.3,7,1.3),Vector3.new(side*4.8,3.5,54),blue,Enum.Material.Metal)
    end
    piece("Retorno cidade arco",Vector3.new(11,1,1.5),Vector3.new(0,7.4,54),gold,Enum.Material.Metal)
    local returnGlow=piece("Retorno cidade luz",Vector3.new(8,5,0.25),Vector3.new(0,3,54),blue,Enum.Material.Neon)
    returnGlow.Transparency=0.65; returnGlow.CanCollide=false; returnGlow.CanTouch=false
    prompt(returnAnchor,"Voltar à cidade","Portal de saída",function(player)
        if within(player,returnAnchor.Position,12) then
            forestTravel(player,PVP_GATE_POS+Vector3.new(0,4,-9))
        end
    end)

end
-- Independent PvE woodland, not a numbered progression world.
local function woodlandGate(center: Vector3)
    -- Grounded ancient-stone PvE gateway, distinct from the PvP arena.
    local stone=Color3.fromRGB(82,89,85)
    local dark=Color3.fromRGB(48,58,55)
    local moss=Color3.fromRGB(61,108,64)
    local glowColor=Color3.fromRGB(68,230,165)
    local function block(name,size,offset,color,material)
        return part(name,size,center+offset,color,material or Enum.Material.Slate)
    end
    -- No raised gray slab under the gate: grass stays visible through the entrance.
block("Portal PvE fundacao no solo",Vector3.new(13,0.16,8),Vector3.new(0,0.08,0),Color3.fromRGB(90,139,77),Enum.Material.Grass)
    for _,side in ipairs({-1,1}) do
        block("Portal PvE escadaria lateral",Vector3.new(2.2,0.8,6),Vector3.new(side*5.3,0.4,0),stone)
        for level=1,4 do
            block("Portal PvE pedras da coluna",Vector3.new(2.2-level*0.08,1.65,2.25),Vector3.new(side*4.2,0.9+(level-1)*1.62,0),level%2==0 and dark or stone)
        end
        block("Portal PvE capitel",Vector3.new(2.9,0.85,2.8),Vector3.new(side*4.2,7.2,0),stone)
        block("Portal PvE musgo da coluna",Vector3.new(1.65,0.16,1.8),Vector3.new(side*4.2,5.85,-0.2),moss,Enum.Material.Grass)
        for k=1,3 do
            block("Portal PvE runa",Vector3.new(0.22,0.46,0.13),Vector3.new(side*4.2,1.7+k*1.25,-1.19),glowColor,Enum.Material.Neon)
        end
        block("Portal PvE braseiro",Vector3.new(1.1,1.4,1.1),Vector3.new(side*6.2,1.2,-2.7),stone)
        local fire=block("Portal PvE luz magica",Vector3.new(0.7,0.8,0.7),Vector3.new(side*6.2,2.25,-2.7),glowColor,Enum.Material.Neon)
        fire.CanCollide=false
        local light=Instance.new("PointLight")
        light.Color=glowColor; light.Range=13; light.Brightness=1.6; light.Parent=fire
    end
    block("Portal PvE lintel antigo",Vector3.new(11,1.6,2.8),Vector3.new(0,8.1,0),stone)
    block("Portal PvE coroamento",Vector3.new(12.4,0.45,3.1),Vector3.new(0,9.1,0),dark)
    -- Floating lettering above the arch, not a physical signboard.
    local titleAnchor=block("Texto flutuante PvE",Vector3.new(0.2,0.2,0.2),Vector3.new(0,10.5,0),dark)
    titleAnchor.Transparency=1; titleAnchor.CanCollide=false; titleAnchor.CanTouch=false; titleAnchor.CanQuery=false
    local billboard=Instance.new("BillboardGui")
    billboard.Name="Titulo Area PvE"; billboard.Size=UDim2.fromOffset(170,38)
    billboard.StudsOffsetWorldSpace=Vector3.new(0,0,0)
    billboard.AlwaysOnTop=false; billboard.MaxDistance=65; billboard.Parent=titleAnchor
    local floatingText=Instance.new("TextLabel")
    floatingText.Size=UDim2.fromScale(1,1); floatingText.BackgroundTransparency=1
    floatingText.Text="ÁREA PVE"; floatingText.TextColor3=Color3.fromRGB(155,255,206)
    floatingText.TextStrokeColor3=Color3.fromRGB(17,43,35)
    floatingText.TextStrokeTransparency=0; floatingText.TextScaled=true
    floatingText.Font=Enum.Font.GothamBlack; floatingText.Parent=billboard
    local energy=block("Portal PvE passagem luminosa",Vector3.new(6.1,6.4,0.25),Vector3.new(0,3.9,0),glowColor,Enum.Material.Neon)
    energy.Transparency=0.55; energy.CanCollide=false; energy.CanTouch=false; energy.CanQuery=false
    local surface=Instance.new("SurfaceGui")
    surface.Face=Enum.NormalId.Front; surface.AlwaysOnTop=true
    surface.PixelsPerStud=65; surface.Parent=energy
    local label=Instance.new("TextLabel")
    label.Size=UDim2.fromScale(1,1); label.BackgroundTransparency=1
    label.Text="AREA PvE\\nBOSQUE DOS MONSTROS"
    label.TextColor3=Color3.fromRGB(240,255,233); label.TextStrokeTransparency=0.15
    label.TextScaled=true; label.Font=Enum.Font.GothamBlack; label.Parent=surface
    -- Keep the entrance as uninterrupted grass: no flashing/neon ground strips.
end
woodlandGate(PVE_GATE_POS)
-- Optional PvP decoration must never interrupt world initialization.
task.defer(function()
    local ok, err = pcall(function()
    -- Main-city PvP gateway: modeled after the approved reference image.
    -- The existing PvE gateway and its position/interaction remain untouched.
    local gate=PVP_GATE_POS
    local stone=Color3.fromRGB(17,29,55)
    local stoneMid=Color3.fromRGB(28,45,78)
    local blueMetal=Color3.fromRGB(12,48,112)
    local neon=Color3.fromRGB(20,105,255)
    local ice=Color3.fromRGB(92,190,255)
    local gold=Color3.fromRGB(204,157,70)
    local silver=Color3.fromRGB(174,190,216)
    local function pvpTrim(name,size,offset,color,material)
        local obj=part(name,size,gate+offset,color,material or Enum.Material.Metal)
        obj.CanCollide=false; obj.CanTouch=false; obj.CanQuery=false
        return obj
    end
    -- Monumental stepped base, broad front stairs and the illuminated approach path.
    local foundation=part("PvP Gate | fundacao monumental",Vector3.new(19,0.65,12),gate+Vector3.new(0,0.32,1.5),stone,Enum.Material.Metal)
    foundation.CanCollide=true
    pvpTrim("PvP Gate | piso superior",Vector3.new(17.4,0.22,10.6),Vector3.new(0,0.75,1.4),stoneMid)
    for step=1,3 do
        local stair=part("PvP Gate | escadaria frontal",Vector3.new(13.5-step*0.7,0.32,1.45),gate+Vector3.new(0,0.28+step*0.22,-5.6-step*1.22),step==2 and blueMetal or stone,Enum.Material.Metal)
        stair.CanCollide=true
        pvpTrim("PvP Gate | faixa dourada degrau",Vector3.new(12.8-step*0.7,0.07,0.12),Vector3.new(0,0.47+step*0.22,-4.95-step*1.22),gold)
    end
    -- Thick, layered side towers: broad plinths, stacked masonry, trim and crowns.
    for _,side in ipairs({-1,1}) do
        pvpTrim("PvP Gate | soco torre",Vector3.new(4.1,1.0,3.8),Vector3.new(side*5.7,1.25,0),stoneMid)
        pvpTrim("PvP Gate | moldura base torre",Vector3.new(3.65,0.24,3.55),Vector3.new(side*5.7,1.85,-0.05),gold)
        pvpTrim("PvP Gate | bloco inferior torre",Vector3.new(3.25,2.3,3.15),Vector3.new(side*5.7,3.05,0),stone)
        pvpTrim("PvP Gate | bloco superior torre",Vector3.new(2.85,3.5,2.85),Vector3.new(side*5.7,5.85,0),stoneMid)
        pvpTrim("PvP Gate | painel frontal torre",Vector3.new(2.25,4.0,0.18),Vector3.new(side*5.7,5.65,-1.48),blueMetal)
        pvpTrim("PvP Gate | filete neon torre",Vector3.new(0.14,4.6,0.12),Vector3.new(side*4.42,5.65,-1.6),neon,Enum.Material.Neon)
        pvpTrim("PvP Gate | capitel torre",Vector3.new(4.0,0.9,3.6),Vector3.new(side*5.7,8.1,0),stone)
        pvpTrim("PvP Gate | friso ouro capitel",Vector3.new(4.15,0.16,3.72),Vector3.new(side*5.7,8.62,0),gold)
        -- Crystal obelisks on independent plinths, like the reference.
        pvpTrim("PvP Gate | pedestal cristal",Vector3.new(1.8,0.75,1.8),Vector3.new(side*8.0,1.15,-0.1),stoneMid)
        local crystal=pvpTrim("PvP Gate | cristal azul",Vector3.new(1.05,2.15,1.05),Vector3.new(side*8.0,2.55,-0.1),ice,Enum.Material.Neon)
        crystal.CFrame=CFrame.new(crystal.Position)*CFrame.Angles(0,0,math.rad(45))
        local crystalLight=Instance.new("PointLight"); crystalLight.Color=ice; crystalLight.Range=18; crystalLight.Brightness=2.4; crystalLight.Parent=crystal
        -- Warm lanterns mounted on the inner faces of the towers.
        pvpTrim("PvP Gate | suporte lampiao",Vector3.new(1.2,0.28,0.4),Vector3.new(side*4.0,7.0,-1.75),gold)
        local lantern=pvpTrim("PvP Gate | lampiao dourado",Vector3.new(0.85,1.15,0.7),Vector3.new(side*4.0,6.35,-1.82),Color3.fromRGB(255,177,67),Enum.Material.Neon)
        local lanternLight=Instance.new("PointLight"); lanternLight.Color=Color3.fromRGB(255,170,72); lanternLight.Range=13; lanternLight.Brightness=1.5; lanternLight.Parent=lantern
        -- Long navy tournament banners with gold edging and crossed-sword crests.
        local banner=pvpTrim("PvP Gate | bandeira lateral",Vector3.new(2.05,3.6,0.18),Vector3.new(side*7.15,5.65,-1.9),blueMetal,Enum.Material.Fabric)
        pvpTrim("PvP Gate | borda bandeira",Vector3.new(0.22,3.75,0.12),Vector3.new(side*7.28,5.65,-2.02),gold)
        pvpTrim("PvP Gate | brasao bandeira",Vector3.new(0.24,0.9,0.9),Vector3.new(side*7.3,5.8,-2.12),gold,Enum.Material.Neon)
        pvpTrim("PvP Gate | franja bandeira",Vector3.new(2.1,0.22,0.24),Vector3.new(side*7.15,3.78,-1.9),gold)
        -- Tiny crossed blades on each banner, in front of the shield medallion.
        for _,bladeSide in ipairs({-1,1}) do
            local blade=pvpTrim("PvP Gate | mini espada bandeira",Vector3.new(0.12,0.95,0.12),Vector3.new(side*7.3+bladeSide*0.16,5.8,-2.25),silver)
            blade.CFrame=CFrame.new(blade.Position)*CFrame.Angles(0,0,math.rad(bladeSide*35))
        end
    end
    -- Heavy upper lintel and layered crown, forming a complete rectangular portal frame.
    pvpTrim("PvP Gate | lintel principal",Vector3.new(13.5,2.0,3.8),Vector3.new(0,9.25,0),stone)
    pvpTrim("PvP Gate | moldura lintel frontal",Vector3.new(12.6,1.3,0.35),Vector3.new(0,9.25,-1.98),blueMetal)
    pvpTrim("PvP Gate | friso superior ouro",Vector3.new(13.8,0.2,3.9),Vector3.new(0,10.35,0),gold)
    pvpTrim("PvP Gate | linha neon lintel",Vector3.new(11.8,0.16,0.16),Vector3.new(0,8.48,-2.2),neon,Enum.Material.Neon)
    -- Large, upright rectangular energy aperture with a bright circular vortex inside.
    local aperture=pvpTrim("PvP Gate | portal azul abertura",Vector3.new(7.9,7.3,0.24),Vector3.new(0,4.65,-1.25),Color3.fromRGB(4,34,105),Enum.Material.Neon)
    aperture.Transparency=0.18
    local apertureLight=Instance.new("PointLight"); apertureLight.Color=Color3.fromRGB(20,105,255); apertureLight.Range=26; apertureLight.Brightness=3.5; apertureLight.Parent=aperture
    local vortex=pvpTrim("PvP Gate | nucleo vortice",Vector3.new(0.32,6.9,6.9),Vector3.new(0,4.65,-1.48),Color3.fromRGB(7,68,195),Enum.Material.ForceField)
    vortex.Shape=Enum.PartType.Cylinder
    vortex.CFrame=CFrame.new(vortex.Position)*CFrame.Angles(0,math.rad(90),0)
    vortex.Transparency=0.13
    local vortexLight=Instance.new("PointLight"); vortexLight.Color=ice; vortexLight.Range=24; vortexLight.Brightness=3.2; vortexLight.Parent=vortex
    -- Concentric segmented rings create a thick luminous vortex rim, not a lone thin ring.
    for ring=1,3 do
        local radius=3.15+(ring-1)*0.42
        local count=32
        for n=0,count-1 do
            local angle=(2*math.pi*n)/count
            local pos=gate+Vector3.new(math.cos(angle)*radius,4.65+math.sin(angle)*radius,-1.72-ring*0.045)
            local tangent=Vector3.new(-math.sin(angle),math.cos(angle),0)
            local radial=Vector3.new(math.cos(angle),math.sin(angle),0)
            local segment=pvpTrim("PvP Gate | segmento aro vortice",Vector3.new(0.9,ring==2 and 0.24 or 0.16,0.2),pos,ring==2 and ice or neon,Enum.Material.Neon)
            segment.CFrame=CFrame.fromMatrix(segment.Position,tangent,radial,Vector3.new(0,0,-1))
            segment.Transparency=ring==1 and 0.12 or 0.25
        end
    end
    -- Slanted luminous streaks across the portal suggest swirling energy.
    for n=1,7 do
        local streak=pvpTrim("PvP Gate | rastro de energia",Vector3.new(0.08,2.2,0.06),Vector3.new((n-4)*0.72,4.65,-1.88),ice,Enum.Material.Neon)
        streak.CFrame=CFrame.new(streak.Position)*CFrame.Angles(0,0,math.rad((n%2==0) and 28 or -28))
        streak.Transparency=0.48
    end
    -- Large title plaque in front of the lintel, with a readable 3D surface.
    local plaque=pvpTrim("PvP Gate | placa ARENA PvP",Vector3.new(10.2,1.45,0.48),Vector3.new(0,9.3,-2.45),stoneMid)
    local plaqueEdge=pvpTrim("PvP Gate | moldura dourada placa",Vector3.new(10.55,1.72,0.2),Vector3.new(0,9.3,-2.32),gold)
    plaqueEdge.Transparency=0.12
    local titleAnchor=part("PvP Gate | texto ARENA PvP",Vector3.new(0.2,0.2,0.2),gate+Vector3.new(0,9.3,-2.75),stone)
    titleAnchor.Transparency=1; titleAnchor.CanCollide=false; titleAnchor.CanTouch=false; titleAnchor.CanQuery=false
    local titleGui=Instance.new("BillboardGui"); titleGui.Name="Titulo ARENA PvP"; titleGui.Size=UDim2.fromOffset(430,70); titleGui.AlwaysOnTop=false; titleGui.MaxDistance=180; titleGui.Parent=titleAnchor
    local titleText=Instance.new("TextLabel"); titleText.Size=UDim2.fromScale(1,1); titleText.BackgroundTransparency=1; titleText.Text="ARENA PvP"; titleText.TextColor3=Color3.fromRGB(245,245,250); titleText.TextStrokeColor3=stone; titleText.TextStrokeTransparency=0.15; titleText.TextScaled=true; titleText.Font=Enum.Font.GothamBlack; titleText.Parent=titleGui
    -- Crossed full-size swords and crowned shield crest above the plaque.
    pvpTrim("PvP Gate | escudo brasao",Vector3.new(2.1,1.9,0.65),Vector3.new(0,11.45,-2.15),blueMetal)
    pvpTrim("PvP Gate | coroa brasao",Vector3.new(1.6,0.48,0.6),Vector3.new(0,12.75,-2.18),gold)
    for _,side in ipairs({-1,1}) do
        local blade=pvpTrim("PvP Gate | espada cruzada lamina",Vector3.new(0.42,4.5,0.3),Vector3.new(side*0.72,12.2,-2.48),silver)
        blade.CFrame=CFrame.new(blade.Position)*CFrame.Angles(0,0,-math.rad(side*43))
        local guard=pvpTrim("PvP Gate | espada cruzada guarda",Vector3.new(1.55,0.22,0.34),Vector3.new(side*0.72,10.65,-2.48),gold)
        guard.CFrame=CFrame.new(guard.Position)*CFrame.Angles(0,0,-math.rad(side*43))
        local grip=pvpTrim("PvP Gate | espada cruzada cabo",Vector3.new(0.34,1.0,0.3),Vector3.new(side*0.72,9.85,-2.48),Color3.fromRGB(75,45,30),Enum.Material.Wood)
        grip.CFrame=CFrame.new(grip.Position)*CFrame.Angles(0,0,-math.rad(side*43))
        local pommel=pvpTrim("PvP Gate | espada cruzada pomo",Vector3.new(0.48,0.48,0.38),Vector3.new(side*0.72,9.3,-2.48),gold)
        pommel.Shape=Enum.PartType.Ball
    end
    -- Front path, tiled approach and continuous blue/gold guide lines from the city.
    local path=part("PvP Gate | caminho frontal iluminado",Vector3.new(10.5,0.18,13),gate+Vector3.new(0,0.09,-11.7),Color3.fromRGB(24,34,55),Enum.Material.Slate)
    path.CanCollide=true
    for _,side in ipairs({-1,1}) do
        pvpTrim("PvP Gate | guia azul caminho",Vector3.new(0.16,0.07,12.2),Vector3.new(side*4.45,0.2,-11.7),neon,Enum.Material.Neon)
        pvpTrim("PvP Gate | guia ouro caminho",Vector3.new(0.08,0.06,12.2),Vector3.new(side*4.05,0.2,-11.7),gold,Enum.Material.Neon)
    end
    for n=1,5 do
        pvpTrim("PvP Gate | luz transversal caminho",Vector3.new(8.3,0.06,0.12),Vector3.new(0,0.21,-6.5-n*2.0),n%2==0 and gold or ice,Enum.Material.Neon)
    end
    -- Soft blue fill lights illuminate the whole entrance and the path.
    local fill=part("PvP Gate | luz ambiente azul",Vector3.new(0.3,0.3,0.3),gate+Vector3.new(0,5,1),neon,Enum.Material.Neon)
    fill.Transparency=1; fill.CanCollide=false; fill.CanTouch=false
    local fillLight=Instance.new("PointLight"); fillLight.Color=Color3.fromRGB(35,105,255); fillLight.Range=32; fillLight.Brightness=2.2; fillLight.Parent=fill

    end)
    if not ok then warn("PvP decoration: " .. tostring(err)) end
end)

-- Raised opaque ground prevents the original baseplate from showing through.
part("Bosque solo",Vector3.new(220,4,220),FOREST+Vector3.new(0,-1.65,0),Color3.fromRGB(67,105,49),Enum.Material.Grass)
for _,side in ipairs({-1,1}) do
    boundary("Bosque limite",Vector3.new(2,100,220),FOREST+Vector3.new(side*110,49,0))
    boundary("Bosque limite",Vector3.new(220,100,2),FOREST+Vector3.new(0,49,side*110))
    part("Encosta florestal",Vector3.new(12,38,232),FOREST+Vector3.new(side*115,18,0),Color3.fromRGB(42,66,39),Enum.Material.Slate)
    part("Encosta florestal",Vector3.new(232,38,12),FOREST+Vector3.new(0,18,side*115),Color3.fromRGB(42,66,39),Enum.Material.Slate)
end
local forestRng=Random.new(701)
for i=-5,5 do
    decor("Trilha bosque",Vector3.new(13,0.15,20),FOREST+Vector3.new(0,0.43,i*18),Color3.fromRGB(153,128,89),Enum.Material.Ground)
end
for _,z in ipairs({-48,12,65}) do
    decor("Clareira trilha",Vector3.new(100,0.12,9),FOREST+Vector3.new(0,0.43,z),Color3.fromRGB(153,128,89),Enum.Material.Ground)
end
local function woodlandTree(x,z,scale)
    local h=forestRng:NextNumber(25,36)*scale
    local w=2.2*scale
    part("Pinheiro tronco",Vector3.new(w,h*0.8,w),FOREST+Vector3.new(x,h*0.4,z),Color3.fromRGB(83,59,39),Enum.Material.Wood)
    -- Four tapered crowns built from wedge pairs, forming a stylized conifer.
    for j=1,4 do
        local radius=(8.5-j*1.35)*scale
        local tierH=h*0.29
        local y=h*(0.29+j*0.14)
        local color=Color3.fromRGB(25+j*7,65+j*9,39+j*5)
        for k=0,3 do
            local wedge=Instance.new("WedgePart")
            wedge.Name="Pinheiro folhagem"
            wedge.Anchored=true; wedge.CanCollide=false; wedge.CanTouch=false; wedge.CanQuery=false
            wedge.Size=Vector3.new(radius*1.42,tierH,radius)
            wedge.Color=color; wedge.Material=Enum.Material.Grass
            local angle=k*math.pi/2
            wedge.CFrame=CFrame.new(FOREST+Vector3.new(x,y,z))*CFrame.Angles(0,angle,0)*CFrame.new(0,0,-radius/2)
            wedge.Parent=worldFolder
        end
    end
end
for i=-100,100,10 do
    for _,side in ipairs({-1,1}) do
        woodlandTree(side*101,i,1)
        woodlandTree(i,side*101,1)
        if i%20==0 then
            woodlandTree(side*110,i+4,1.25)
            woodlandTree(i+4,side*110,1.25)
        end
    end
end
for i=1,36 do
    local x=forestRng:NextNumber(62,89)*(i%2==0 and 1 or -1)
    woodlandTree(x,forestRng:NextNumber(-85,85),0.85)
end
for i=1,90 do
    local x=forestRng:NextNumber(55,96)*(i%2==0 and 1 or -1)
    local z=forestRng:NextNumber(-92,92)
    local bush=decor("Arbusto",Vector3.new(4,2.5,4),FOREST+Vector3.new(x,1.5,z),Color3.fromRGB(43,96,44),Enum.Material.Grass)
    bush.Shape=Enum.PartType.Ball
    if i%4==0 then
        local rock=part("Rocha musgosa",Vector3.new(5,2,4),FOREST+Vector3.new(x,1.3,z+4),Color3.fromRGB(92,106,87),Enum.Material.Rock)
        rock.Shape=Enum.PartType.Ball
    end
end
-- Raised lake basin with a continuous opaque water surface.
local lakeCenter=FOREST+Vector3.new(-35,0,82)
local function lakeDisc(name,diameter,depth,y,color,material)
    local p=part(name,Vector3.new(0.6,diameter,depth),lakeCenter+Vector3.new(0,y,0),color,material)
    p.Shape=Enum.PartType.Cylinder; p.Orientation=Vector3.new(0,0,90)
    return p
end
lakeDisc("Margem arenosa",60,39,0.5,Color3.fromRGB(166,151,103),Enum.Material.Sand)
local water=lakeDisc("Agua lago",53,33,0.83,Color3.fromRGB(38,121,141),Enum.Material.SmoothPlastic)
water.Reflectance=0.12
for i=1,24 do
    local angle=i*math.pi*2/24
    local pos=lakeCenter+Vector3.new(math.cos(angle)*29,1,math.sin(angle)*18)
    local rock=decor("Margem lago",Vector3.new(3.5,1.6,3),pos,Color3.fromRGB(104,115,100),Enum.Material.Rock)
    rock.Shape=Enum.PartType.Ball
    if i%3==0 then
        for j=1,3 do
            local reed=decor("Junco",Vector3.new(0.18,2+j*0.3,0.18),pos+Vector3.new(j*0.35,1,0),Color3.fromRGB(72,113,46),Enum.Material.Grass)
            reed.Orientation=Vector3.new(0,0,j*5-10)
        end
    end
end
for i=1,12 do
    local x=forestRng:NextNumber(-18,18)
    local z=forestRng:NextNumber(-9,9)
    local lily=decor("Vitoria regia",Vector3.new(0.12,2.1,2.1),lakeCenter+Vector3.new(x,1.18,z),Color3.fromRGB(70,141,67),Enum.Material.Grass)
    lily.Shape=Enum.PartType.Cylinder; lily.Orientation=Vector3.new(0,0,90)
end
for i=1,28 do
    local x=forestRng:NextNumber(17,52)*(i%2==0 and 1 or -1)
    local z=forestRng:NextNumber(-78,55)
    local pos=FOREST+Vector3.new(x,0.4,z)
    decor("Cogumelo haste",Vector3.new(0.25,0.8,0.25),pos+Vector3.new(0,0.4,0),Color3.fromRGB(220,204,168))
    local cap=decor("Cogumelo copa",Vector3.new(1.1,0.45,1.1),pos+Vector3.new(0,0.9,0),Color3.fromRGB(184,86,53))
    cap.Shape=Enum.PartType.Ball
end
for _,z in ipairs({-70,-20,35,70}) do
    for _,side in ipairs({-1,1}) do
        local pos=FOREST+Vector3.new(side*9,0.4,z)
        part("Poste madeira",Vector3.new(0.45,4,0.45),pos+Vector3.new(0,2,0),Color3.fromRGB(86,61,39),Enum.Material.Wood)
        local lamp=decor("Lanterna bosque",Vector3.new(0.85,0.85,0.85),pos+Vector3.new(0,4.1,0),Color3.fromRGB(255,194,100),Enum.Material.Neon)
        local light=Instance.new("PointLight"); light.Color=lamp.Color; light.Range=22; light.Brightness=1.8; light.Parent=lamp
    end
end
-- Additional warm pools of light around the lake and forest entrance.
for _,offset in ipairs({Vector3.new(-63,0,82),Vector3.new(-8,0,82),Vector3.new(-35,0,62),Vector3.new(-35,0,101),Vector3.new(-6,0,-87),Vector3.new(6,0,-87)}) do
    local pos=FOREST+offset
    part("Poste noturno",Vector3.new(0.5,5,0.5),pos+Vector3.new(0,2.8,0),Color3.fromRGB(82,59,39),Enum.Material.Wood)
    local lamp=decor("Luz noturna",Vector3.new(1,1,1),pos+Vector3.new(0,5.5,0),Color3.fromRGB(255,197,105),Enum.Material.Neon)
    local light=Instance.new("PointLight")
    light.Color=lamp.Color; light.Range=23; light.Brightness=2; light.Shadows=true; light.Parent=lamp
end
-- Invisible soft fill over future NPC clearings; no visible lamp props.
for _,z in ipairs({-48,12,65}) do
    for _,x in ipairs({-32,32}) do
        local anchor=decor("Luz ambiente clareira",Vector3.new(0.2,0.2,0.2),FOREST+Vector3.new(x,10,z),Color3.new(1,1,1))
        anchor.Transparency=1
        anchor.CastShadow=false
        local fill=Instance.new("PointLight")
        fill.Color=Color3.fromRGB(255,218,166)
        fill.Range=36
        fill.Brightness=1.5
        fill.Shadows=false
        fill.Parent=anchor
    end
end
local back=part("Retorno cidade",Vector3.new(10,0.5,8),FOREST+Vector3.new(0,0.25,-95),Color3.fromRGB(75,113,95),Enum.Material.Slate)
woodlandGate(FOREST+Vector3.new(0,0.5,-98))
sign(back,"VOLTAR A CIDADE")
prompt(back,"Voltar","Cidade principal",function(player)
    if within(player,back.Position,12) then forestTravel(player,PVE_GATE_POS+Vector3.new(0,4,-10)) end
end)
-- Reusable server-owned territorial NPC controller.
local forestTargets: {[BasePart]: {inside: (Vector3)->boolean, hit: (Player)->()}} = {}
do
    local function spawnTerritory(center: Vector3, radius: number, count: number, spec: any)
        local rng = Random.new()
        local folder = Instance.new("Folder")
        folder.Name = spec.Name .. " Territory"
        folder.Parent = worldFolder
        local function inside(pos: Vector3): boolean
            local delta = pos - center
            return Vector3.new(delta.X, 0, delta.Z).Magnitude <= radius and math.abs(delta.Y) < 10
        end
        local function spawnOne(index: number)
            local angle = -math.pi/2 + (index-1) * math.pi * 2 / count
            local formationRadius = radius*(spec.Name == "Shadow Wolf" and 0.78 or 0.65)
            local home = center + Vector3.new(math.cos(angle)*formationRadius, 0, math.sin(angle)*formationRadius)
            local body = Instance.new("Part")
            body.Name = spec.Name
            -- Invisible combat root; the visible creature is a continuous-looking jelly dome.
            body.Size = Vector3.new(4.2, 2.4, 3.8)
            body.Transparency = 1
            body.Anchored = true
            body.CanCollide = false
            body.CanTouch = false
            body.Position = home
            body.Parent = folder
            local function detail(name: string, shape: Enum.PartType, color: Color3, transparency: number): Part
                local p = Instance.new("Part")
                p.Name = name
                p.Shape = shape
                p.Color = color
                p.Transparency = transparency
                p.Material = Enum.Material.SmoothPlastic
                p.Anchored = true
                p.CanCollide = false
                p.CanTouch = false
                p.CanQuery = false
                p.Parent = body
                return p
            end
            local shieldRaised=true
            local swingCount=0
            local skeletonAttack="horizontal"
            local skeletonAttackStart=-100
            local skeletonFacing=Vector3.new(0,0,1)
            local skeletonPosition=home
            local skeletonEffects: (string,Vector3,Vector3)->() = function() end
            local golemAttack="slam"
            local golemAttackStart=-100
            local golemEffects: (Vector3)->() = function() end
            local orcAttack="horizontal"
            local orcAttackStart=-100
            local orcEnraged=false
            local orcEffects: (Vector3,boolean)->() = function() end
            local render: (Vector3,Vector3,number,boolean,boolean,number)->()
            if spec.Name == "Goblin" then
                local skin = Color3.fromRGB(111,163,65)
                local leather = Color3.fromRGB(91,55,33)
                local dark = Color3.fromRGB(49,35,24)
                local bone = Color3.fromRGB(242,225,173)
                local function piece(name,shape,size,color)
                    local p = detail(name,shape,color,0)
                    p.Size = size
                    return p
                end
                local ball, block, cylinder = Enum.PartType.Ball, Enum.PartType.Block, Enum.PartType.Cylinder
                local function wedge(name,size,color)
                    local p = Instance.new("WedgePart")
                    p.Name=name; p.Size=size; p.Color=color; p.Material=Enum.Material.SmoothPlastic
                    p.Anchored=true; p.CanCollide=false; p.CanTouch=false; p.CanQuery=false; p.Parent=body
                    return p
                end
                local torso = piece("Tunica de couro",ball,Vector3.new(2.05,1.65,1.35),leather)
                local hips = piece("Quadril",ball,Vector3.new(1.35,0.75,1),dark)
                local belt = piece("Cinto",block,Vector3.new(1.45,0.22,1.05),dark)
                local buckle = piece("Fivela",block,Vector3.new(0.28,0.25,0.1),Color3.fromRGB(190,145,70))
                local head = piece("Cabeca",ball,Vector3.new(2.05,1.65,1.55),skin)
                local jaw = piece("Mandibula",ball,Vector3.new(1.65,0.78,1.22),skin)
                local nose = piece("Nariz",ball,Vector3.new(0.55,0.56,0.95),skin)
                local mouth = piece("Boca",ball,Vector3.new(0.78,0.17,0.13),dark)
                local eyes, brows, ears, teeth, arms, hands, legs, boots, pads = {},{},{},{},{},{},{},{},{}
                local pupils, innerEars, forearms, cuffs, studs = {},{},{},{},{}
                local strap = piece("Faixa diagonal",block,Vector3.new(0.27,1.65,0.12),dark)
                local noseTip = piece("Ponta do nariz",ball,Vector3.new(0.43,0.44,0.52),skin)
                local chest = piece("Peitoral",block,Vector3.new(1.35,0.65,0.16),Color3.fromRGB(113,76,43))
                for i=1,2 do
                    eyes[i] = piece("Olho ambar",ball,Vector3.new(0.35,0.19,0.12),Color3.fromRGB(240,181,53))
                    brows[i] = piece("Sobrancelha",ball,Vector3.new(0.48,0.16,0.17),Color3.fromRGB(54,88,35))
                    ears[i] = wedge("Orelha pontuda",Vector3.new(0.35,0.72,1.65),skin)
                    innerEars[i] = wedge("Interior orelha",Vector3.new(0.08,0.43,1.12),Color3.fromRGB(143,119,65))
                    pupils[i] = piece("Pupila",ball,Vector3.new(0.12,0.17,0.08),dark)
                    forearms[i] = piece("Antebraco",ball,Vector3.new(0.76,0.93,0.74),skin)
                    cuffs[i] = piece("Bracelete",cylinder,Vector3.new(0.25,0.8,0.8),dark)
                    studs[i] = piece("Rebite",ball,Vector3.new(0.2,0.2,0.2),Color3.fromRGB(163,157,139))
                    teeth[i] = wedge("Presa",Vector3.new(0.19,0.39,0.22),bone)
                    arms[i] = piece("Braco",ball,Vector3.new(0.82,1.52,0.78),skin)
                    hands[i] = piece("Mao",ball,Vector3.new(0.85,0.72,0.75),skin)
                    legs[i] = piece("Perna",ball,Vector3.new(0.76,1.12,0.8),skin)
                    boots[i] = piece("Bota",ball,Vector3.new(0.73,0.55,1.02),dark)
                    pads[i] = piece("Ombreira",ball,Vector3.new(0.85,0.55,0.85),leather)
                end
                local club = piece("Cabo do porrete",cylinder,Vector3.new(1.9,0.29,0.29),dark)
                club.Material = Enum.Material.Wood
                local clubHead = piece("Porrete",ball,Vector3.new(0.94,1.35,0.94),leather)
                clubHead.Material = Enum.Material.Wood
                render = function(position,facing,now,moving,chasing,nextAttack)
                    local stride = moving and math.sin(now*(chasing and 13 or 7)+index)*0.65 or 0
                    local elapsed = 2-(nextAttack-now)
                    local function ease(t) t=math.clamp(t,0,1); return t*t*(3-2*t) end
                    local swing = 0
                    if elapsed >= 0 and elapsed < 0.42 then
                        swing = -1.65*ease(elapsed/0.42)
                    elseif elapsed >= 0.42 and elapsed < 0.62 then
                        swing = -1.65+2.85*ease((elapsed-0.42)/0.20)
                    elseif elapsed >= 0.62 and elapsed < 1.15 then
                        swing = 1.2*(1-ease((elapsed-0.62)/0.53))
                    end
                    local lean = -0.17+swing*0.14
                    local p = Vector3.new(position.X,2.48+math.abs(stride)*0.13,position.Z)
                    body.Size = Vector3.new(3.2,4.6,2.5)
                    body.CFrame = CFrame.lookAt(p,p+facing)
                    local cf = body.CFrame*CFrame.Angles(lean,-swing*0.17,0)
                    torso.CFrame = cf*CFrame.new(0,0.15,0)
                    hips.CFrame = cf*CFrame.new(0,-0.75,0)
                    belt.CFrame = cf*CFrame.new(0,-0.55,0)
                    buckle.CFrame = cf*CFrame.new(0,-0.55,-0.55)
                    head.CFrame = cf*CFrame.new(0,1.29,-0.38)
                    chest.CFrame = cf*CFrame.new(0,0.33,-0.65)
                    strap.CFrame = cf*CFrame.new(0,0.12,-0.77)*CFrame.Angles(0,0,-0.48)
                    jaw.CFrame = cf*CFrame.new(0,0.88,-0.65)
                    nose.CFrame = cf*CFrame.new(0,1.28,-1.15)*CFrame.Angles(-0.35,0,0)
                    noseTip.CFrame = cf*CFrame.new(0,1.06,-1.52)
                    mouth.CFrame = cf*CFrame.new(0,0.88,-1.23)
                    for i=1,2 do
                        local side = i==1 and -1 or 1
                        eyes[i].CFrame = cf*CFrame.new(side*0.49,1.49,-1.06)
                        pupils[i].CFrame = cf*CFrame.new(side*0.49,1.49,-1.14)
                        brows[i].CFrame = cf*CFrame.new(side*0.49,1.64,-1.08)*CFrame.Angles(0,0,side*0.45)
                        local earFrame = cf*CFrame.new(side*1.42,1.57,-0.27)*CFrame.Angles(0,side*math.pi/2,0)*CFrame.Angles(-0.28,0,0)
                        ears[i].CFrame = earFrame
                        innerEars[i].CFrame = earFrame*CFrame.new(-side*0.19,0,0)
                        teeth[i].CFrame = cf*CFrame.new(side*0.48,1.02,-1.25)*CFrame.Angles(0,0,-side*0.12)
                        local arm = cf*CFrame.new(side*1.12,0.65,-0.08)*CFrame.Angles(side*stride-(i==2 and swing or swing*0.18),0,side*0.15)
                        arms[i].CFrame = arm*CFrame.new(0,-0.55,0)
                        hands[i].CFrame = arm*CFrame.new(0,-1.52,-0.08)
                        forearms[i].CFrame = arm*CFrame.new(0,-1.12,0)
                        cuffs[i].CFrame = arm*CFrame.new(0,-1.35,0)*CFrame.Angles(0,0,math.pi/2)
                        studs[i].CFrame = arm*CFrame.new(side*0.38,-1.35,0)
                        pads[i].CFrame = arm
                        local leg = cf*CFrame.new(side*0.43,-0.85,0)*CFrame.Angles(-side*stride,0,0)
                        legs[i].CFrame = leg*CFrame.new(0,-0.62,0)
                        boots[i].CFrame = leg*CFrame.new(0,-1.2,-0.15)
                        if i==2 then
                            local grip = hands[i].CFrame*CFrame.Angles(-0.65,0,0)
                            club.CFrame = grip*CFrame.new(0,0,-0.7)*CFrame.Angles(0,math.pi/2,0)
                            clubHead.CFrame = grip*CFrame.new(0,0,-1.65)*CFrame.Angles(math.pi/2,0,0)
                        end
                    end
                end
            elseif spec.Name == "Stone Golem" then
                -- Angular stone slabs and wedges only: no spheres or cylinders.
                local stone=Color3.fromRGB(91,96,103)
                local slate=Color3.fromRGB(59,66,75)
                local lightStone=Color3.fromRGB(125,129,133)
                local moss=Color3.fromRGB(53,98,55)
                local mossLight=Color3.fromRGB(91,139,65)
                local violet=Color3.fromRGB(178,78,255)
                local chunks={}
                local function chunk(name,size,color,offset,material)
                    local p=detail(name,Enum.PartType.Block,color,0)
                    p.Size=size; p.Material=material or Enum.Material.Slate
                    table.insert(chunks,{p,offset})
                    return p
                end
                local function facet(name,size,color,offset)
                    local p=Instance.new("WedgePart")
                    p.Name=name; p.Size=size; p.Color=color; p.Material=Enum.Material.Slate
                    p.Anchored=true; p.CanCollide=false; p.CanTouch=false; p.CanQuery=false; p.Parent=body
                    table.insert(chunks,{p,offset})
                    return p
                end
                -- Overlapping irregular rock facets create a natural, broken-stone silhouette.
                -- Avoid a robot-like stack of rectangular blocks.
                local function boulder(name,center,size,seed)
                    local rngRock=Random.new(seed)
                    local core=chunk(name.." nucleo",size*0.79,stone,CFrame.new(center))
                    core.Transparency=0
                    for face=1,7 do
                        local angle=face*math.pi*2/7+rngRock:NextNumber(-0.22,0.22)
                        local dx=math.cos(angle)*size.X*0.34
                        local dz=math.sin(angle)*size.Z*0.33
                        local y=rngRock:NextNumber(-0.22,0.22)*size.Y
                        local color=({stone,slate,lightStone})[(face+seed)%3+1]
                        facet(name.." lasca "..face,
                            Vector3.new(size.X*rngRock:NextNumber(0.38,0.57),size.Y*rngRock:NextNumber(0.65,0.93),size.Z*rngRock:NextNumber(0.35,0.53)),
                            color,CFrame.new(center+Vector3.new(dx,y,dz))*CFrame.Angles(rngRock:NextNumber(-0.2,0.2),angle,rngRock:NextNumber(-0.27,0.27)))
                    end
                end
                boulder("Torax de granito",Vector3.new(0,0.7,0),Vector3.new(4.1,2.65,2.65),101)
                boulder("Quadril de rocha",Vector3.new(0,-1.05,0.15),Vector3.new(2.95,1.55,2.05),102)
                boulder("Cabeca irregular",Vector3.new(0,2.76,-0.35),Vector3.new(2.12,1.54,1.65),103)
                facet("Queixo de granito",Vector3.new(1.75,0.58,1.05),slate,CFrame.new(0,2.17,-0.53)*CFrame.Angles(0,math.pi,0))
                for n=1,2 do
                    local side=n==1 and -1 or 1
                    chunk("Olho violeta luminoso",Vector3.new(0.33,0.28,0.12),violet,CFrame.new(side*0.55,2.92,-1.18),Enum.Material.Neon)
                    facet("Sobrancelha de pedra",Vector3.new(0.78,0.28,0.35),slate,CFrame.new(side*0.55,3.13,-1.12)*CFrame.Angles(0,side*0.16,0))
                    boulder("Ombro rochoso "..n,Vector3.new(side*2.45,1.12,0),Vector3.new(1.9,1.48,1.87),110+n)
                    boulder("Braco "..n,Vector3.new(side*2.56,-0.02,-0.06),Vector3.new(1.4,1.75,1.48),120+n)
                    boulder("Antebraco "..n,Vector3.new(side*2.62,-1.28,-0.15),Vector3.new(1.66,1.74,1.65),130+n)
                    boulder("Punho de pedregulhos "..n,Vector3.new(side*2.62,-2.19,-0.2),Vector3.new(1.83,0.92,1.76),140+n)
                    boulder("Coxa "..n,Vector3.new(side*1.03,-1.85,0.1),Vector3.new(1.44,1.7,1.62),150+n)
                    boulder("Canela "..n,Vector3.new(side*1.04,-3.06,-0.12),Vector3.new(1.34,1.42,1.51),160+n)
                    boulder("Pe irregular "..n,Vector3.new(side*1.04,-3.83,-0.4),Vector3.new(1.58,0.68,2.04),170+n)
                    for k=1,4 do
                        local off=Vector3.new(side*(2.25+k*0.1),1.79+(k%2)*0.12,-0.38+k*0.19)
                        facet("Musgo irregular ombro",Vector3.new(0.48,0.12,0.54),k%2==0 and mossLight or moss,CFrame.new(off)*CFrame.Angles(0,k*0.52,0))
                    end
                    for k=1,3 do
                        facet("Musgo aderido ao braco",Vector3.new(0.5,0.12,0.4),moss,CFrame.new(side*2.7,-0.66-k*0.2,-0.65)*CFrame.Angles(0,k*0.35,0))
                    end
                end
                for n=1,7 do
                    local x=-1.65+(n-1)*0.54
                    facet("Fissura profunda",Vector3.new(0.14,0.74,0.12),slate,CFrame.new(x,0.9,-1.33)*CFrame.Angles(0,0,(n%2==0 and 1 or -1)*0.35))
                    if n%2==0 then
                        chunk("Cristal violeta na fissura",Vector3.new(0.09,0.45,0.08),violet,CFrame.new(x,0.7,-1.42),Enum.Material.Neon)
                    end
                end
                for n=1,6 do
                    local x=-1.4+(n-1)*0.55
                    facet("Placa de musgo nas costas",Vector3.new(0.58,0.14,0.56),n%2==0 and moss or mossLight,CFrame.new(x,1.67,0.85)*CFrame.Angles(0,n*0.27,0))
                end
                golemEffects=function(at)
                    local anchor=Instance.new("Part")
                    anchor.Name="Impacto do Golem"; anchor.Anchored=true; anchor.Transparency=1
                    anchor.CanCollide=false; anchor.CanTouch=false; anchor.CanQuery=false
                    anchor.Size=Vector3.new(0.2,0.2,0.2); anchor.Position=at; anchor.Parent=folder
                    local particles=Instance.new("ParticleEmitter")
                    particles.Rate=0; particles.Speed=NumberRange.new(6,16)
                    particles.Lifetime=NumberRange.new(0.3,0.7)
                    particles.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,0.65),NumberSequenceKeypoint.new(1,0)})
                    particles.Color=ColorSequence.new(stone,slate)
                    particles.Parent=anchor; particles:Emit(24)
                    task.delay(1,function() anchor:Destroy() end)
                end
                render=function(position,facing,now,moving,chasing,nextAttack)
                    local cf=CFrame.lookAt(Vector3.new(position.X,4.3,position.Z),Vector3.new(position.X,4.3,position.Z)+facing)
                    local age=now-golemAttackStart
                    local swing=0
                    if age>=0 and age<0.4 then swing=-0.5*age/0.4
                    elseif age>=0.4 and age<0.95 then swing=-0.5+1.8*(age-0.4)/0.55
                    elseif age>=0.95 and age<1.35 then swing=1.3*(1-(age-0.95)/0.4) end
                    local walk=moving and math.sin(now*4.2+index)*0.18 or 0
                    body.CFrame=cf; body.Size=Vector3.new(6.8,8.5,3.8)
                    for _,entry in ipairs(chunks) do
                        local part=entry[1]
                        local offset=entry[2]
                        local x=offset.Position.X
                        local y=offset.Position.Y
                        if math.abs(x)>1.8 and y<1.8 and y>-2.8 then
                            local side=x<0 and -1 or 1
                            local pivot=cf*CFrame.new(side*2.45,1.45,0)
                            part.CFrame=pivot*CFrame.Angles(side==1 and swing or -0.08,0,0)*CFrame.new(-side*2.45,-1.45,0)*offset
                        elseif math.abs(x)>0.6 and y< -1.7 then
                            local side=x<0 and -1 or 1
                            part.CFrame=cf*CFrame.new(side*1.02,-1.5,0)*CFrame.Angles(walk*side,0,0)*CFrame.new(-side*1.02,1.5,0)*offset
                        else
                            part.CFrame=cf*offset
                        end
                    end
                end
            elseif spec.Name == "Orc" then
                local green=Color3.fromRGB(61,108,49)
                local lightGreen=Color3.fromRGB(94,145,64)
                local darkGreen=Color3.fromRGB(34,71,38)
                local iron=Color3.fromRGB(86,83,79)
                local steel=Color3.fromRGB(165,165,156)
                local leather=Color3.fromRGB(72,43,29)
                local ivory=Color3.fromRGB(232,216,174)
                local function part(name,shape,size,color,material)
                    local p=detail(name,shape,color,0)
                    p.Size=size
                    p.Material=material or Enum.Material.SmoothPlastic
                    return p
                end
                local function wedge(name,size,color)
                    local p=Instance.new("WedgePart")
                    p.Name=name; p.Size=size; p.Color=color; p.Material=Enum.Material.Metal
                    p.Anchored=true; p.CanCollide=false; p.CanTouch=false; p.CanQuery=false; p.Parent=body
                    return p
                end
                local bodyScars={}
                -- Hard-surface sculpt: every silhouette is angular, never a sphere or cylinder.
                local sculpt={}
                local function sculptPart(name,size,color,offset,material)
                    local p=wedge(name,size,color)
                    p.Material=material or Enum.Material.SmoothPlastic
                    table.insert(sculpt,{p,offset})
                    return p
                end
                local scars={}
                local torso=part("Torso musculoso angular",Enum.PartType.Block,Vector3.new(2.48,2.18,1.48),green)
                local chest=part("Base do peitoral",Enum.PartType.Block,Vector3.new(2.35,0.9,1.22),green)
                local belly=part("Abdomen angular",Enum.PartType.Block,Vector3.new(1.65,1.25,1.26),green)
                local neck=part("Pescoco",Enum.PartType.Block,Vector3.new(0.6,0.85,0.85),darkGreen)
                local head=part("Cranio angular",Enum.PartType.Block,Vector3.new(1.62,1.3,1.26),green)
                local jaw=part("Mandibula forte",Enum.PartType.Block,Vector3.new(1.48,0.53,1.14),lightGreen)
                local brow=part("Sobrancelha pesada",Enum.PartType.Block,Vector3.new(1.5,0.28,0.35),darkGreen)
                local nose=part("Nariz",Enum.PartType.Block,Vector3.new(0.65,0.47,0.52),green)
                local armor=part("Peitoral de ferro",Enum.PartType.Block,Vector3.new(2.3,0.65,0.26),iron,Enum.Material.Metal)
                local belt=part("Cinto",Enum.PartType.Block,Vector3.new(2.05,0.31,1.36),leather,Enum.Material.Fabric)
                local buckle=part("Fivela",Enum.PartType.Block,Vector3.new(0.39,0.32,0.1),steel,Enum.Material.Metal)
                local eyes,tusks,arms,forearms,hands,shoulders,legs,boots,bracers={}, {}, {}, {}, {}, {}, {}, {}, {}
                for n=1,2 do
                    eyes[n]=part("Olho",Enum.PartType.Block,Vector3.new(0.3,0.23,0.14),Color3.fromRGB(228,175,64))
                    tusks[n]=wedge("Presa",Vector3.new(0.32,0.57,0.26),ivory)
                    arms[n]=part("Braco musculoso",Enum.PartType.Block,Vector3.new(1.05,1.58,1.05),green)
                    forearms[n]=part("Antebraco",Enum.PartType.Block,Vector3.new(1.02,1.23,0.99),green)
                    hands[n]=part("Punho",Enum.PartType.Block,Vector3.new(0.72,0.72,0.76),lightGreen)
                    shoulders[n]=part("Ombreira pesada",Enum.PartType.Block,Vector3.new(1.23,0.75,1.2),iron,Enum.Material.Metal)
                    legs[n]=part("Coxa",Enum.PartType.Block,Vector3.new(1.05,1.65,1.06),darkGreen)
                    boots[n]=part("Bota de guerra",Enum.PartType.Block,Vector3.new(0.87,0.65,1.25),leather,Enum.Material.Fabric)
                    bracers[n]=part("Bracelete",Enum.PartType.Block,Vector3.new(0.42,1.1,1.1),iron,Enum.Material.Metal)
                end
                local scar=part("Cicatriz",Enum.PartType.Block,Vector3.new(0.12,0.62,0.04),Color3.fromRGB(123,70,59))
                local jawPlate=part("Protetor mandibular",Enum.PartType.Block,Vector3.new(1.42,0.24,0.78),iron,Enum.Material.Metal)
                local noseRing=part("Argola nasal",Enum.PartType.Block,Vector3.new(0.12,0.26,0.26),steel,Enum.Material.Metal)
                local helmet=part("Elmo de guerra angular",Enum.PartType.Block,Vector3.new(1.72,0.34,1.38),iron,Enum.Material.Metal)
                local helmetRidge=part("Crista do elmo",Enum.PartType.Block,Vector3.new(0.23,0.43,1.4),steel,Enum.Material.Metal)
                local shoulderSpikes={}
                for n=1,2 do
                    shoulderSpikes[n]=wedge("Espinho da ombreira",Vector3.new(0.4,0.78,0.46),steel)
                end
                for n=1,3 do
                    bodyScars[n]=part("Cicatriz de batalha",Enum.PartType.Block,Vector3.new(0.07,0.48,0.045),Color3.fromRGB(130,79,62))
                end
                local axeHandle=part("Cabo do machado",Enum.PartType.Block,Vector3.new(3.5,0.22,0.22),leather,Enum.Material.Wood)
                local axeSocket=part("Encaixe metalico",Enum.PartType.Block,Vector3.new(0.48,0.48,0.49),iron,Enum.Material.Metal)
                local axeHead=wedge("Lamina afiada do machado",Vector3.new(1.45,1.75,0.42),steel)
                local axeEdge=wedge("Gume do machado",Vector3.new(0.34,1.73,0.44),Color3.fromRGB(203,200,187))
                local axeBack=wedge("Contrapeso do machado",Vector3.new(0.7,1.1,0.4),iron)
                local axeRune=part("Runa do machado",Enum.PartType.Block,Vector3.new(0.23,0.23,0.08),Color3.fromRGB(100,206,139),Enum.Material.Neon)
                -- Sculpted anatomy: trapezius, deltoids, separated pectorals, six-pack,
                -- obliques, cheekbones and jaw facets, all using angular wedge surfaces.
                for side=-1,1,2 do
                    sculptPart("Trapezio definido",Vector3.new(0.85,0.74,0.82),darkGreen,CFrame.new(side*0.9,1.12,0.02)*CFrame.Angles(0,side*0.3,side*0.28))
                    sculptPart("Peitoral esculpido",Vector3.new(1.14,0.74,0.48),lightGreen,CFrame.new(side*0.66,0.69,-0.92)*CFrame.Angles(0,side*0.18,0))
                    sculptPart("Obliquo",Vector3.new(0.47,1.0,0.43),darkGreen,CFrame.new(side*0.89,-0.3,-0.65)*CFrame.Angles(0,side*0.28,side*0.16))
                    sculptPart("Maxilar facetado",Vector3.new(0.64,0.61,0.6),green,CFrame.new(side*0.61,1.62,-0.56)*CFrame.Angles(0,side*0.3,0))
                    sculptPart("Macas do rosto",Vector3.new(0.68,0.38,0.39),lightGreen,CFrame.new(side*0.59,2.04,-0.78))
                    sculptPart("Testa angular",Vector3.new(0.72,0.45,0.41),darkGreen,CFrame.new(side*0.49,2.36,-0.64))
                    sculptPart("Tendao do pescoco",Vector3.new(0.24,0.67,0.35),lightGreen,CFrame.new(side*0.4,1.33,-0.43)*CFrame.Angles(0,0,side*0.18))
                    for row=1,3 do
                        sculptPart("Abdominal definido",Vector3.new(0.61,0.29,0.22),lightGreen,CFrame.new(side*0.36,0.23-(row-1)*0.35,-0.79))
                    end
                end
                for n=1,4 do
                    sculptPart("Placa de armadura",Vector3.new(0.38,0.3,0.18),iron,CFrame.new(-0.72+(n-1)*0.48,0.96,-1.02),Enum.Material.Metal)
                end
                local effectFolder=Instance.new("Folder")
                effectFolder.Name="Orc Effects"
                effectFolder.Parent=folder
                orcEffects=function(at,isRage)
                    if not body.Parent then return end
                    local anchor=Instance.new("Part")
                    anchor.Name=isRage and "Furia" or "Impacto do machado"
                    anchor.Anchored=true; anchor.Transparency=1; anchor.CanCollide=false; anchor.CanTouch=false; anchor.CanQuery=false
                    anchor.Size=Vector3.new(0.2,0.2,0.2); anchor.Position=at; anchor.Parent=effectFolder
                    local emitter=Instance.new("ParticleEmitter")
                    emitter.Texture="rbxasset://textures/particles/sparkles_main.dds"
                    emitter.Rate=0; emitter.Lifetime=NumberRange.new(0.2,0.55)
                    emitter.Speed=NumberRange.new(5,12); emitter.SpreadAngle=Vector2.new(90,90)
                    emitter.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,0.6),NumberSequenceKeypoint.new(1,0)})
                    emitter.Color=ColorSequence.new(isRage and Color3.fromRGB(245,70,42) or Color3.fromRGB(179,150,99))
                    emitter.Parent=anchor; emitter:Emit(isRage and 28 or 16)
                    task.delay(1,function() anchor:Destroy() end)
                end
                render=function(position,facing,now,moving,chasing,nextAttack)
                    local age=now-orcAttackStart
                    -- Wind up behind the shoulder, then chop FORWARD toward -Z.
                    -- Contact is around age 0.72s, matching the server hit frame.
                    local swing=0
                    if age>=0 and age<0.25 then
                        swing=-0.55*math.sin(age/0.25*math.pi/2)
                    elseif age>=0.25 and age<0.72 then
                        local t=(age-0.25)/0.47
                        swing=-0.55+2.35*(t*t*(3-2*t))
                    elseif age>=0.72 and age<1.08 then
                        local t=(age-0.72)/0.36
                        swing=1.8*(1-t*t*(3-2*t))
                    end
                    local strike=math.max(0,swing/1.8)
                    local walk=moving and math.sin(now*(orcEnraged and 10 or 7)+index)*0.5 or 0
                    local cf=CFrame.lookAt(Vector3.new(position.X,3.25,position.Z),Vector3.new(position.X,3.25,position.Z)+facing)
                    body.CFrame=cf
                    body.Size=Vector3.new(3.6,6.5,3)
                    torso.CFrame=cf*CFrame.new(0,0.35,0)
                    for _,piece in ipairs(sculpt) do piece[1].CFrame=cf*piece[2] end
                    chest.CFrame=cf*CFrame.new(0,0.67,-0.12)
                    belly.CFrame=cf*CFrame.new(0,-0.35,0.05)
                    neck.CFrame=cf*CFrame.new(0,1.38,0)*CFrame.Angles(0,0,math.pi/2)
                    head.CFrame=cf*CFrame.new(0,1.95,-0.14)
                    jaw.CFrame=cf*CFrame.new(0,1.5,-0.34)
                    brow.CFrame=cf*CFrame.new(0,2.18,-0.75)
                    nose.CFrame=cf*CFrame.new(0,1.87,-0.87)
                    jawPlate.CFrame=cf*CFrame.new(0,1.37,-0.46)
                    noseRing.CFrame=cf*CFrame.new(0,1.68,-1.10)*CFrame.Angles(0,0,math.pi/2)
                    helmet.CFrame=cf*CFrame.new(0,2.54,-0.08)
                    helmetRidge.CFrame=cf*CFrame.new(0,2.78,-0.07)
                    for n=1,3 do bodyScars[n].CFrame=cf*CFrame.new(-0.55+(n-1)*0.33,0.5-(n-1)*0.2,-0.92)*CFrame.Angles(0,0,0.55) end
                    armor.CFrame=cf*CFrame.new(0,0.86,-0.77)
                    belt.CFrame=cf*CFrame.new(0,-0.75,0)
                    buckle.CFrame=cf*CFrame.new(0,-0.75,-0.72)
                    scar.CFrame=cf*CFrame.new(-0.55,1.9,-0.87)*CFrame.Angles(0,0,0.45)
                    for n=1,2 do
                        local side=n==1 and -1 or 1
                        eyes[n].CFrame=cf*CFrame.new(side*0.46,2.08,-0.86)
                        tusks[n].CFrame=cf*CFrame.new(side*0.55,1.48,-0.96)*CFrame.Angles(0,0,side*0.15)
                        local arm=cf*CFrame.new(side*1.7,0.65,0)*CFrame.Angles(n==2 and swing or -0.22,0,side*0.16)
                        shoulders[n].CFrame=arm*CFrame.new(0,0.1,0)
                        shoulderSpikes[n].CFrame=arm*CFrame.new(0,0.65,0)*CFrame.Angles(0,0,side*0.25)
                        arms[n].CFrame=arm*CFrame.new(0,-0.63,0)
                        forearms[n].CFrame=arm*CFrame.new(0,-1.45,-0.1)
                        bracers[n].CFrame=arm*CFrame.new(0,-1.43,-0.1)*CFrame.Angles(0,0,math.pi/2)
                        hands[n].CFrame=arm*CFrame.new(0,-2.04,-0.14)
                        local leg=cf*CFrame.new(side*0.68,-1.03,0)*CFrame.Angles(walk*(n==1 and 1 or -1),0,0)
                        legs[n].CFrame=leg*CFrame.new(0,-0.53,0)
                        boots[n].CFrame=leg*CFrame.new(0,-1.52,-0.2)
                        if n==2 then
                            -- The axe follows the hand without a second rotation that flips it backward.
                            local weapon=arm*CFrame.new(0,-2.15,-0.2)
                            axeHandle.CFrame=weapon*CFrame.new(0,-0.55,0)*CFrame.Angles(0,0,math.pi/2)
                            axeSocket.CFrame=weapon*CFrame.new(0,-2.05,0)
                            axeHead.CFrame=weapon*CFrame.new(-0.65,-2.05,0)*CFrame.Angles(0,math.pi/2,0)
                            axeEdge.CFrame=weapon*CFrame.new(-1.18,-2.05,0)*CFrame.Angles(0,math.pi/2,0)
                            axeBack.CFrame=weapon*CFrame.new(0.52,-2.05,0)*CFrame.Angles(0,-math.pi/2,0)
                            axeRune.CFrame=weapon*CFrame.new(-0.54,-2.05,-0.27)
                        end
                    end
                    if orcEnraged then
                        eyes[1].Color=Color3.fromRGB(255,71,42)
                        eyes[2].Color=Color3.fromRGB(255,71,42)
                    end
                end
            elseif spec.Name == "Skeleton Warrior" then
                local bone=Color3.fromRGB(213,204,173)
                local shadow=Color3.fromRGB(37,36,42)
                local iron=Color3.fromRGB(85,79,74)
                local rust=Color3.fromRGB(125,70,48)
                local function part(name,shape,size,color)
                    local p=detail(name,shape,color,0)
                    p.Size=size
                    return p
                end
                local function wedge(name,size,color)
                    local p=Instance.new("WedgePart")
                    p.Name=name; p.Size=size; p.Color=color; p.Material=Enum.Material.Metal
                    p.Anchored=true; p.CanCollide=false; p.CanTouch=false; p.CanQuery=false; p.Parent=body
                    return p
                end
                local skull=part("Cranio arredondado",Enum.PartType.Ball,Vector3.new(1.13,1.03,0.96),bone)
                local jaw=part("Mandibula curva",Enum.PartType.Ball,Vector3.new(0.82,0.26,0.68),bone)
                local nose=part("Cavidade nasal",Enum.PartType.Ball,Vector3.new(0.17,0.22,0.06),shadow)
                local sockets,glow,teeth={}, {}, {}
                for n=1,2 do
                    sockets[n]=part("Orbita ocular",Enum.PartType.Block,Vector3.new(0.31,0.32,0.09),shadow)
                    glow[n]=part("Brilho azul",Enum.PartType.Ball,Vector3.new(0.11,0.13,0.07),Color3.fromRGB(89,202,255))
                    glow[n].Material=Enum.Material.Neon
                end
                for n=1,6 do teeth[n]=part("Dente",Enum.PartType.Block,Vector3.new(0.09,0.14,0.1),bone) end
                local spine={}
                for n=1,6 do spine[n]=part("Vertebra",Enum.PartType.Block,Vector3.new(0.36,0.24,0.36),bone) end
                local ribs={}
                for n=1,5 do
                    ribs[n]={}
                    for side=1,2 do
                        ribs[n][side]=part("Costela",Enum.PartType.Block,Vector3.new(0.75,0.11,0.16),bone)
                    end
                end
                local pelvis=part("Bacia",Enum.PartType.Block,Vector3.new(1.22,0.48,0.75),bone)
                local breast=part("Peitoral enferrujado",Enum.PartType.Block,Vector3.new(1.55,0.87,0.30),iron)
                local breastCrack=wedge("Armadura quebrada",Vector3.new(0.46,0.63,0.24),rust)
                local belt=part("Cintura de couro",Enum.PartType.Block,Vector3.new(1.2,0.22,0.75),shadow)
                local limbs,forearms,shins,feet,shoulders,hands={},{},{},{},{},{}
                for n=1,2 do
                    limbs[n]=part("Umero",Enum.PartType.Cylinder,Vector3.new(1.05,0.2,0.2),bone)
                    forearms[n]=part("Antebraco",Enum.PartType.Cylinder,Vector3.new(0.93,0.17,0.17),bone)
                    shins[n]=part("Tibia",Enum.PartType.Cylinder,Vector3.new(1.3,0.23,0.23),bone)
                    feet[n]=part("Bota velha",Enum.PartType.Block,Vector3.new(0.48,0.35,0.84),iron)
                    shoulders[n]=wedge("Ombreira enferrujada",Vector3.new(0.75,0.42,0.74),rust)
                    hands[n]=part("Mao ossea",Enum.PartType.Block,Vector3.new(0.33,0.36,0.3),bone)
                end
                local swordParts,shieldParts={},{}
                local function equip(group,name,shape,size,color,offset,material)
                    local p=part(name,shape,size,color)
                    p.Material=material or Enum.Material.Metal
                    table.insert(group,{p,offset})
                    return p
                end
                local B,C=Enum.PartType.Block,Enum.PartType.Cylinder
                local steel=Color3.fromRGB(151,153,151)
                local edge=Color3.fromRGB(192,190,179)
                local wood=Color3.fromRGB(72,45,29)
                local function sword(name,shape,size,color,offset,material)
                    return equip(swordParts,name,shape,size,color,offset,material)
                end
                local function disc(name,diameter,depth,color,z,material)
                    return equip(shieldParts,name,C,Vector3.new(depth,diameter,diameter),color,CFrame.new(0,0,z)*CFrame.Angles(0,math.pi/2,0),material)
                end
                disc("Aro circular de ferro",2.46,0.27,iron,0)
                disc("Madeira circular",2.22,0.16,wood,-0.12,Enum.Material.Wood)
                disc("Reforco central",0.68,0.24,iron,-0.24)
                disc("Centro convexo",0.44,0.28,steel,-0.32)
                for n=1,12 do
                    local a=n*math.pi/6
                    equip(shieldParts,"Rebite",Enum.PartType.Ball,Vector3.new(0.095,0.095,0.075),steel,CFrame.new(math.cos(a)*1.12,math.sin(a)*1.12,-0.165))
                end
                for n=-2,2 do
                    local x=n*0.33
                    local length=2*math.sqrt(1.08^2-x*x)
                    equip(shieldParts,"Junta de madeira",B,Vector3.new(0.018,length,0.012),Color3.fromRGB(38,25,20),CFrame.new(x,0,-0.206),Enum.Material.Wood)
                end
                for n=1,4 do
                    local a=n*1.7
                    equip(shieldParts,"Marca de batalha",B,Vector3.new(0.23,0.025,0.013),rust,CFrame.new(math.cos(a)*0.82,math.sin(a)*0.82,-0.216)*CFrame.Angles(0,0,a+0.4))
                end
                for n=1,8 do
                    local a=n*math.pi/4
                    equip(shieldParts,"Placa ornamental",B,Vector3.new(0.26,0.095,0.035),Color3.fromRGB(162,127,75),CFrame.new(math.cos(a)*0.77,math.sin(a)*0.77,-0.218)*CFrame.Angles(0,0,a+math.pi/2))
                end
                for n=1,4 do
                    local a=n*math.pi/2
                    equip(shieldParts,"Emblema estrela",B,Vector3.new(0.08,0.54,0.04),Color3.fromRGB(176,137,75),CFrame.new(0,0,-0.475)*CFrame.Angles(0,0,a))
                end
                equip(shieldParts,"Alca traseira",B,Vector3.new(0.48,0.16,0.19),shadow,CFrame.new(0,0,0.19),Enum.Material.Fabric)
                sword("Cabo de couro",C,Vector3.new(0.52,0.18,0.18),shadow,CFrame.Angles(0,0,math.pi/2),Enum.Material.Fabric)
                for n=1,6 do
                    sword("Enrolamento do cabo",C,Vector3.new(0.035,0.2,0.2),wood,CFrame.new(0,(n-3.5)*0.075,0)*CFrame.Angles(0,0,math.pi/2),Enum.Material.Fabric)
                end
                sword("Pomo",Enum.PartType.Ball,Vector3.new(0.25,0.22,0.25),iron,CFrame.new(0,0.35,0))
                sword("Guarda transversal",B,Vector3.new(0.96,0.15,0.22),iron,CFrame.new(0,-0.34,0))
                for side=-1,1,2 do
                    sword("Extremidade da guarda",Enum.PartType.Ball,Vector3.new(0.18,0.18,0.21),rust,CFrame.new(side*0.49,-0.34,0))
                end
                -- Blade has a central ridge, two tapered cutting bevels and a pointed tip.
                sword("Alma da lamina",B,Vector3.new(0.25,1.74,0.10),steel,CFrame.new(0,-1.30,0))
                for side=-1,1,2 do
                    local bevel=wedge("Gume afiado",Vector3.new(0.11,1.74,0.18),edge)
                    table.insert(swordParts,{bevel,CFrame.new(side*0.17,-1.30,0)*CFrame.Angles(0,side*math.pi/2,0)})
                    local tip=wedge("Ponta triangular",Vector3.new(0.14,0.42,0.25),edge)
                    table.insert(swordParts,{tip,CFrame.new(side*0.085,-2.36,0)*CFrame.Angles(0,side*math.pi/2,math.pi)})
                end
                sword("Nervura central",B,Vector3.new(0.055,1.60,0.025),Color3.fromRGB(204,202,189),CFrame.new(0,-1.25,-0.065))
                for n=1,3 do
                    sword("Ferrugem",B,Vector3.new(0.07,0.15,0.012),rust,CFrame.new((n%2==0 and -1 or 1)*0.11,-0.65-n*0.42,-0.069)*CFrame.Angles(0,0,0.25*n))
                end
                local function poseEquipment(group,cf)
                    for _,item in ipairs(group) do item[1].CFrame=cf*item[2] end
                end
                local effectFolder=Instance.new("Folder")
                effectFolder.Name="Skeleton Warrior Effects"
                effectFolder.Parent=folder
                local function burst(kind,at,dir)
                    if not body.Parent then return end
                    local anchor=Instance.new("Part")
                    anchor.Name=kind
                    anchor.Anchored=true; anchor.CanCollide=false; anchor.CanTouch=false; anchor.CanQuery=false
                    anchor.Transparency=1; anchor.Size=Vector3.new(0.3,0.3,0.3); anchor.Position=at; anchor.Parent=effectFolder
                    local att=Instance.new("Attachment"); att.Parent=anchor
                    local emitter=Instance.new("ParticleEmitter")
                    emitter.Name=kind
                    emitter.Texture="rbxasset://textures/particles/sparkles_main.dds"
                    emitter.Color=ColorSequence.new(kind=="block" and Color3.fromRGB(255,184,74) or Color3.fromRGB(91,184,255))
                    emitter.LightEmission=0.65
                    emitter.Lifetime=NumberRange.new(0.18,0.48)
                    emitter.Speed=NumberRange.new(4,11)
                    emitter.SpreadAngle=Vector2.new(70,70)
                    emitter.Rate=0
                    emitter.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,0.45),NumberSequenceKeypoint.new(1,0)})
                    emitter.Parent=att; emitter:Emit(kind=="block" and 13 or 20)
                    task.delay(1.1,function() anchor:Destroy() end)
                end
                skeletonEffects=burst
                local function boneBetween(p,a,b)
                    local delta=b-a
                    p.CFrame=CFrame.lookAt((a+b)/2,b)*CFrame.Angles(math.pi/2,0,0)
                    p.Size=Vector3.new(delta.Magnitude,p.Size.Y,p.Size.Z)
                end
                render=function(position,facing,now,moving,chasing,nextAttack)
                    local remaining=nextAttack-now
                    local phase=2-remaining
                    local attackAge=now-skeletonAttackStart
                    local strike=attackAge>=0.28 and attackAge<0.86 and math.sin((attackAge-0.28)/0.58*math.pi) or 0
                    local vertical=skeletonAttack=="vertical"
                    local guard=attackAge>0.95 or attackAge<0
                    shieldRaised=guard
                    skeletonFacing=facing
                    skeletonPosition=position
                    local walk=moving and math.sin(now*(chasing and 8 or 4)+index)*0.45 or 0
                    local cf=CFrame.lookAt(Vector3.new(position.X,3.1+math.abs(walk)*0.05,position.Z),Vector3.new(position.X,3.1,position.Z)+facing)
                    body.CFrame=cf
                    body.Size=Vector3.new(2.2,5.6,2.2)
                    skull.CFrame=cf*CFrame.new(0,1.45,-0.05)*CFrame.Angles(0,math.sin(now*1.2)*0.04,0)
                    jaw.CFrame=cf*CFrame.new(0,0.96,-0.26)*CFrame.Angles(strike*0.2,0,0)
                    nose.CFrame=cf*CFrame.new(0,1.34,-0.5)
                    for n=1,2 do
                        local side=n==1 and -1 or 1
                        sockets[n].CFrame=cf*CFrame.new(side*0.27,1.55,-0.485)
                        glow[n].CFrame=sockets[n].CFrame*CFrame.new(0,0,-0.055)
                        local swingAngle=skeletonAttack=="thrust" and -0.9 or (vertical and -strike*2.2 or -strike*0.85)
                        local arm=cf*CFrame.new(side*0.92,0.34,0)*CFrame.Angles(side*0.13+(n==2 and swingAngle or (guard and -0.55 or -0.2)),0,n==1 and -0.35 or 0.35)
                        shoulders[n].CFrame=arm*CFrame.new(0,0.3,0)
                        limbs[n].CFrame=arm*CFrame.new(0,-0.34,0)*CFrame.Angles(0,0,math.pi/2)
                        forearms[n].CFrame=arm*CFrame.new(0,-1.1,-0.16)*CFrame.Angles(0,0,math.pi/2)
                        hands[n].CFrame=arm*CFrame.new(0,-1.58,-0.22)
                        local leg=cf*CFrame.new(side*0.42,-0.82,0)*CFrame.Angles(walk*(n==1 and 1 or -1),0,0)
                        shins[n].CFrame=leg*CFrame.new(0,-0.68,0)*CFrame.Angles(0,0,math.pi/2)
                        feet[n].CFrame=leg*CFrame.new(0,-1.43,-0.22)
                        if n==1 then
                            local sc=arm*CFrame.new(0,-1.1,-0.64)*CFrame.Angles(0,guard and 0.18 or -0.55,0)
                            poseEquipment(shieldParts,sc)
                        else
                            local blade=arm*CFrame.new(0,-1.6,-0.2-(skeletonAttack=="thrust" and strike*1.2 or 0))*CFrame.Angles(vertical and -strike*0.35 or (skeletonAttack=="horizontal" and strike*0.9 or 0),skeletonAttack=="horizontal" and strike*1.5 or 0,math.pi/2)
                            -- The sharpened edge faces the swing direction instead of striking flat-on.
                            poseEquipment(swordParts,blade)
                        end
                    end
                    for n=1,6 do
                        teeth[n].CFrame=cf*CFrame.new((n-3.5)*0.11,1.04,-0.6)
                        spine[n].CFrame=cf*CFrame.new(0,0.75-(n-1)*0.34,0.15)
                    end
                    for n=1,5 do
                        local y=0.68-(n-1)*0.22
                        for side=1,2 do
                            local sign=side==1 and -1 or 1
                            ribs[n][side].CFrame=cf*CFrame.new(sign*0.45,y,0.05)*CFrame.Angles(0,sign*0.2,sign*(0.22+n*0.06))
                        end
                    end
                    pelvis.CFrame=cf*CFrame.new(0,-0.75,0)
                    breast.CFrame=cf*CFrame.new(0,0.45,-0.33)
                    breastCrack.CFrame=cf*CFrame.new(0.58,0.53,-0.53)
                    belt.CFrame=cf*CFrame.new(0,-0.6,0)
                end
            elseif spec.Name == "Shadow Wolf" then
                -- Closed faceted anatomical surfaces, built from cross sections.
                -- Each triangle is represented by two thin right wedges; no sphere meshes.
                local dark=Color3.fromRGB(35,33,43)
                local grey=Color3.fromRGB(66,62,75)
                local groups={}
                local function triangle(group,a,b,c,color)
                    local ab,ac,bc=b-a,c-a,c-b
                    if ab:Dot(ab)>ac:Dot(ac) and ab:Dot(ab)>bc:Dot(bc) then c,a=a,c
                    elseif ac:Dot(ac)>bc:Dot(bc) then a,b=b,a end
                    ab,ac,bc=b-a,c-a,c-b
                    local normal=ac:Cross(ab)
                    if normal.Magnitude<0.0001 or bc.Magnitude<0.0001 then return end
                    local right=normal.Unit
                    local back=bc.Unit
                    local up=bc:Cross(right).Unit
                    local h=math.abs(ab:Dot(up))
                    local function wedge(length,center,x,y,z)
                        if length<0.005 or h<0.005 then return end
                        local w=Instance.new("WedgePart")
                        w.Name="WolfFacet"; w.Size=Vector3.new(0.025,h,length)
                        w.Color=color; w.Material=Enum.Material.SmoothPlastic
                        w.Anchored=true; w.CanCollide=false; w.CanTouch=false; w.CanQuery=false
                        w.Parent=body
                        table.insert(group,{w,CFrame.fromMatrix(center,x,y,z)})
                    end
                    wedge(math.abs(ab:Dot(back)),(a+b)/2,right,up,back)
                    wedge(math.abs(ac:Dot(back)),(a+c)/2,-right,up,-back)
                end
                local function surface(name,rings,color)
                    local group={}; groups[name]=group
                    local vertices={}
                    for k,r in ipairs(rings) do
                        local ring={}
                        for n=0,7 do
                            local angle=n*math.pi/4
                            ring[n+1]=Vector3.new(math.cos(angle)*r[3],r[2]+math.sin(angle)*r[4],r[1])*1.5
                        end
                        vertices[k]=ring
                    end
                    for k=1,#vertices-1 do
                        for n=1,8 do
                            local m=n%8+1
                            local a,b,c,d=vertices[k][n],vertices[k][m],vertices[k+1][m],vertices[k+1][n]
                            local shade=color:Lerp(grey,(n==2 or n==3) and 0.24 or 0.05)
                            triangle(group,a,b,c,shade); triangle(group,a,c,d,shade)
                        end
                    end
                    for _,k in ipairs({1,#vertices}) do
                        local r=rings[k]
                        local center=Vector3.new(0,r[2],r[1])*1.5
                        for n=1,8 do triangle(group,center,vertices[k][n],vertices[k][n%8+1],color) end
                    end
                end
                local function pose(name,cf)
                    for _,item in ipairs(groups[name]) do item[1].CFrame=cf*item[2] end
                end
                -- Forward is negative Z: shoulders high, abdomen tucked, narrow hips.
                surface("trunk",{{-1.75,0.18,0.43,0.52},{-1.15,0.05,0.79,0.96},{-0.35,0.02,0.65,0.72},{0.55,0.19,0.43,0.45},{1.22,0.04,0.61,0.65},{1.65,0.05,0.29,0.35}},dark)
                surface("neck",{{-1.15,0.62,0.38,0.43},{-0.6,0.4,0.53,0.62},{0,0.05,0.71,0.8}},dark)
                -- Long tapered canine muzzle is continuous with the skull, not a separate snout.
                surface("head",{{-1.05,-0.12,0.23,0.22},{-0.85,-0.07,0.28,0.28},{-0.62,0.08,0.39,0.39},{-0.35,0.19,0.54,0.48},{0.02,0.22,0.65,0.53},{0.38,0.13,0.63,0.48},{0.68,0.02,0.39,0.34}},dark)
                surface("brow",{{-0.64,0.25,0.35,0.12},{-0.36,0.38,0.56,0.18},{0.03,0.45,0.57,0.17}},dark)
                surface("nose",{{-1.16,-0.08,0.17,0.13},{-1.05,-0.08,0.24,0.19},{-0.96,-0.08,0.23,0.17}},Color3.fromRGB(10,10,14))
                for n=1,2 do
                    local side=n==1 and -1 or 1
                    local cheek={}; groups["cheek"..n]=cheek
                    local function v(x,y,z) return Vector3.new(side*x,y,z)*1.5 end
                    local a,b,c,d,e=v(0.38,-0.04,-0.48),v(0.64,0.25,0.05),v(0.74,-0.18,0.46),v(0.40,-0.48,0.26),v(0.39,0.02,0.68)
                    triangle(cheek,a,b,c,grey); triangle(cheek,a,c,d,grey); triangle(cheek,b,e,c,dark); triangle(cheek,c,e,d,dark)
                end
                surface("jaw",{{-1.00,0,0.19,0.10},{-0.79,-0.03,0.26,0.14},{-0.43,-0.02,0.38,0.16},{0.12,0.08,0.43,0.18}},grey)
                surface("tail",{{0,0,0.27,0.29},{0.65,-0.24,0.31,0.33},{1.3,-0.62,0.24,0.25},{1.95,-0.95,0.035,0.04}},dark)
                local eyes,ears={},{}
                local irises,pupils,glints={},{},{}
                for n=1,2 do
                    local side=n==1 and -1 or 1
                    local ear={}; groups["ear"..n]=ear
                    local a=Vector3.new(side*0.25,0.56,0.13)*1.5
                    local b=Vector3.new(side*0.57,0.48,0.05)*1.5
                    local c=Vector3.new(side*0.43,0.96,0.19)*1.5
                    local d=Vector3.new(side*0.42,0.49,0.42)*1.5
                    triangle(ear,a,b,c,grey); triangle(ear,b,d,c,dark); triangle(ear,d,a,c,dark); triangle(ear,a,d,b,dark)
                    eyes[n]=detail("Olho",Enum.PartType.Ball,Color3.fromRGB(21,17,26),0)
                    eyes[n].Size=Vector3.new(0.16,0.23,0.36)
                    irises[n]=detail("Iris violeta",Enum.PartType.Ball,Color3.fromRGB(144,69,195),0)
                    irises[n].Size=Vector3.new(0.075,0.18,0.18)
                    pupils[n]=detail("Pupila",Enum.PartType.Ball,Color3.fromRGB(7,5,10),0)
                    pupils[n].Size=Vector3.new(0.045,0.105,0.105)
                    glints[n]=detail("Reflexo",Enum.PartType.Ball,Color3.fromRGB(235,216,255),0)
                    glints[n].Size=Vector3.new(0.025,0.04,0.04)
                end
                
                for n=1,4 do
                    local front=n<=2
                    surface("upper"..n,{{-0.32,0,0.25,0.28},{0.15,0,0.28,0.29}},dark)
                    -- Vertical limb geometry is oriented by the joint frames below.
                    surface("shin"..n,{{-0.42,0,0.13,0.15},{0.42,0,0.17,0.17}},grey)
                    surface("paw"..n,{{-0.29,0,0.19,0.13},{0.17,0,0.16,0.12}},dark)
                end
                local aura=Instance.new("ParticleEmitter")
                aura.Color=ColorSequence.new(Color3.fromRGB(104,48,170),Color3.fromRGB(35,22,57))
                aura.Rate=5; aura.Lifetime=NumberRange.new(0.5,1); aura.Speed=NumberRange.new(0.3,0.8)
                aura.Size=NumberSequence.new(0.3,0); aura.Transparency=NumberSequence.new(0.55,1)
                aura.Parent=body
                render=function(position,facing,now,moving,chasing,nextAttack)
                    local t=2-(nextAttack-now)
                    local prep=t>=0 and t<0.35 and math.sin(t/0.35*math.pi/2) or 0
                    local leap=t>=0.35 and t<0.85 and math.sin((t-0.35)/0.5*math.pi) or 0
                    local p=Vector3.new(position.X,2.95+math.sin(now*2+index)*0.04-prep*0.25+leap*0.85,position.Z)
                    body.Size=Vector3.new(3,4.5,6.9)
                    body.CFrame=CFrame.lookAt(p,p+facing)
                    local cf=body.CFrame*CFrame.Angles(-prep*0.13+leap*0.12,0,0)
                    pose("trunk",cf)
                    pose("neck",cf*CFrame.new(0,0.25,-1.8))
                    local face=cf*CFrame.new(0,1.12,-3.25)
                    pose("head",face); pose("brow",face); pose("nose",face)
                    pose("jaw",face*CFrame.new(0,-0.43,0)*CFrame.Angles(-leap*0.28,0,0))
                    for n=1,2 do
                        local side=n==1 and -1 or 1
                        pose("ear"..n,face); pose("cheek"..n,face)
                        local eye=face*CFrame.new(side*0.76,0.37,-0.60)*CFrame.Angles(0,side*0.65,side*0.16)
                        eyes[n].CFrame=eye
                        irises[n].CFrame=eye*CFrame.new(side*0.075,0,-0.025)
                        pupils[n].CFrame=eye*CFrame.new(side*0.113,0,-0.025)
                        glints[n].CFrame=eye*CFrame.new(side*0.137,0.045,-0.05)
                    end
                    pose("tail",cf*CFrame.new(0,0.35,2.35)*CFrame.Angles(0,math.sin(now*3)*0.18,0))
                    for n=1,4 do
                        local side=n%2==0 and 1 or -1
                        local front=n<=2
                        local phase=(n==1 or n==4) and 0 or math.pi
                        local stride=moving and math.sin(now*(chasing and 15 or 8)+phase)*0.45 or 0
                        local hip=cf*CFrame.new(side*0.78,-0.65,front and -1.65 or 1.72)*CFrame.Angles(stride+leap*(front and -0.5 or 0.5),0,0)
                        pose("upper"..n,hip*CFrame.new(0,-0.46,front and 0.08 or -0.22)*CFrame.Angles(math.pi/2+(front and -0.12 or 0.45),0,0))
                        local knee=hip*CFrame.new(0,-0.91,front and 0.13 or -0.35)*CFrame.Angles(front and -0.08 or -0.55,0,0)
                        pose("shin"..n,knee*CFrame.new(0,-0.63,0)*CFrame.Angles(math.pi/2,0,0))
                        pose("paw"..n,knee*CFrame.new(0,-1.23,-0.13))
                    end
                end
            else
            -- Overlapping thin elliptical cross-sections create a flat-bottomed,
            -- tapering organic dome rather than a flattened ball.
            local layers = {}
            local rings = 28
            for j = 1, rings do
                local t = (j-0.5)/rings
                local shade = Color3.fromRGB(43,156,65):Lerp(Color3.fromRGB(155,248,115),t)
                layers[j] = detail("Gel",Enum.PartType.Cylinder,shade,0.08)
            end
            local face = detail("Rosto",Enum.PartType.Block,Color3.new(1,1,1),1)
            local faceGui = Instance.new("SurfaceGui")
            faceGui.Face = Enum.NormalId.Front
            faceGui.CanvasSize = Vector2.new(320,180)
            faceGui.LightInfluence = 0.35
            faceGui.Parent = face
            local function mark(x: number,y: number,w: number,h: number,color: Color3,rotation: number)
                local frame = Instance.new("Frame")
                frame.BorderSizePixel = 0
                frame.BackgroundColor3 = color
                frame.Position = UDim2.fromScale(x,y)
                frame.Size = UDim2.fromScale(w,h)
                frame.Rotation = rotation
                frame.Parent = faceGui
                local corner = Instance.new("UICorner")
                corner.CornerRadius = UDim.new(1,0)
                corner.Parent = frame
                return frame
            end
            local ink = Color3.fromRGB(17,53,29)
            mark(0.22,0.19,0.13,0.30,ink,12)
            mark(0.65,0.19,0.13,0.30,ink,-12)
            mark(0.42,0.58,0.16,0.12,ink,0)
            mark(0.25,0.22,0.035,0.065,Color3.fromRGB(224,255,215),0)
            mark(0.68,0.22,0.035,0.065,Color3.fromRGB(224,255,215),0)
            local shine = detail("Reflexo",Enum.PartType.Ball,Color3.fromRGB(222,255,198),0.38)
                render = function(position,facing,now,moving,chasing,nextAttack)
                    local pulse = math.sin(now*7 + index)
                    local height = 2.35 + pulse*0.38
                    body.Size = Vector3.new(4.2-pulse*0.35,height,3.8-pulse*0.3)
                    local p = Vector3.new(position.X,0.35+height/2+math.max(0,pulse)*0.28,position.Z)
                    body.CFrame = CFrame.lookAt(p,p+facing)
                    for j, layer in ipairs(layers) do
                        local t = (j-0.5)/rings
                        local width = math.max(0.07, (1-t^2)^0.68 * (1+0.09*math.sin(t*math.pi*2)))
                        local wobble = 0.12*math.sin(t*4+now*3+index)*t
                        layer.Size = Vector3.new(height/rings*1.08,body.Size.X*width,body.Size.Z*width)
                        layer.CFrame = body.CFrame*CFrame.new(wobble,(t-0.5)*height,0)*CFrame.Angles(0,0,math.pi/2)
                    end
                    face.Size = Vector3.new(body.Size.X*0.67,height*0.62,0.03)
                    face.CFrame = body.CFrame*CFrame.new(0,-height*0.14,-body.Size.Z*0.49)
                    shine.Size = Vector3.new(0.75,0.12,0.42)
                    shine.CFrame = body.CFrame*CFrame.new(-0.58,height*0.34,-body.Size.Z*0.25)*CFrame.Angles(0,0,-0.25)
                end
            end
            render(home,Vector3.new(0,0,1),os.clock(),false,false,0)
            local hp = spec.Health
            local gui = Instance.new("BillboardGui")
            gui.Size = UDim2.fromOffset(110, 38)
            gui.StudsOffset = Vector3.new(0, 2.5, 0)
            gui.MaxDistance = 45
            gui.AlwaysOnTop = true
            gui.Parent = body
            local label = Instance.new("TextLabel")
            label.Size = UDim2.fromScale(1, 0.65)
            label.BackgroundTransparency = 1
            label.TextColor3 = Color3.new(1,1,1)
            label.TextStrokeTransparency = 0.3
            label.TextScaled = true
            label.Parent = gui
            local bar = Instance.new("Frame")
            bar.Position = UDim2.fromScale(0, 0.7)
            bar.Size = UDim2.fromScale(1, 0.2)
            bar.BackgroundColor3 = Color3.fromRGB(65,30,30)
            bar.Parent = gui
            local fill = Instance.new("Frame")
            fill.BackgroundColor3 = Color3.fromRGB(90,230,85)
            fill.BorderSizePixel = 0
            fill.Parent = bar
            local function healthUI()
                label.Text = spec.Name .. " Lv." .. tostring(spec.Level or 1) .. " | " .. hp .. "/" .. spec.Health
                fill.Size = UDim2.fromScale(hp/spec.Health, 1)
            end
            healthUI()
            local alive = true
            local lastHitBy: {[Player]: number} = {}
            forestTargets[body] = {inside = inside, hit = function(player: Player)
                local d = profiles[player]
                if not alive or not d then return end
                local damage=20
                if spec.Name == "Skeleton Warrior" then
                    local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
                    local frontal=false
                    if root and root:IsA("BasePart") then
                        local offset=Vector3.new(root.Position.X-skeletonPosition.X,0,root.Position.Z-skeletonPosition.Z)
                        frontal=offset.Magnitude>0.01 and skeletonFacing:Dot(offset.Unit)>0.35
                    end
                    if shieldRaised and frontal then
                        damage=math.floor(damage*0.5)
                        skeletonEffects("block",skeletonPosition+Vector3.new(0,3,0)-skeletonFacing*0.8,skeletonFacing)
                    end
                end
                local nowHit=os.clock()
                local previous=lastHitBy[player] or -100
                local combo=nowHit-previous<1.15
                lastHitBy[player]=nowHit
                if combo then damage+=5 end
                hp = math.max(0,hp-damage)
                updateRemote:FireClient(player,"ForestHit",{Damage=damage,Combo=combo,Enemy=spec.Name,Defeated=hp==0})
                if spec.Name=="Orc" and not orcEnraged and hp>0 and hp<=spec.Health*0.3 then
                    orcEnraged=true
                    orcEffects(body.Position+Vector3.new(0,2,0),true)
                end
                healthUI()
                if hp == 0 then
                    alive = false
                    forestTargets[body] = nil
                    if spec.Name == "Skeleton Warrior" then
                        for _, bonePart in ipairs(body:GetChildren()) do
                            if bonePart:IsA("BasePart") then
                                bonePart.Anchored=false
                                bonePart.CanCollide=true
                                bonePart.AssemblyLinearVelocity=Vector3.new(rng:NextNumber(-8,8),rng:NextNumber(4,12),rng:NextNumber(-8,8))
                            end
                        end
                        task.delay(2,function() if body.Parent then body:Destroy() end end)
                    else
                        body:Destroy()
                    end
                    d.Coins += spec.Coins
                    gainXP(getMini(player),spec.XP)
                    refreshLabels(player)
                    push(player,spec.Name .. " derrotado! +" .. spec.Coins .. " moedas, +" .. spec.XP .. " XP")
                    task.delay(spec.Respawn,function() if folder.Parent then spawnOne(index) end end)
                end
            end}
            task.spawn(function()
                local position = home
                local goal = home
                local nextWander = 0
                local nextAttack = 0
                local impactAt = 0
                local impactVictim: Humanoid? = nil
                local chasing = false
                local facing = Vector3.new(0,0,1)
                while alive and body.Parent do
                    local dt = task.wait(spec.Speed and 1/30 or 0.1)
                    if not alive or not body.Parent then break end
                    local now = os.clock()
                    local target: BasePart? = nil
                    local victim: Humanoid? = nil
                    local nearest = 15
                    for _, player in ipairs(Players:GetPlayers()) do
                        local char = player.Character
                        local root = char and char:FindFirstChild("HumanoidRootPart")
                        local hum = char and char:FindFirstChildOfClass("Humanoid")
                        if root and root:IsA("BasePart") and hum and hum.Health > 0 and inside(root.Position) then
                            local distance = (root.Position-position).Magnitude
                            if distance < nearest then nearest = distance; target = root; victim = hum end
                        end
                    end
                    if target then
                        chasing = true
                        goal = Vector3.new(target.Position.X,center.Y,target.Position.Z)
                        if nearest <= 4 then
                            goal = position
                            if victim and now >= nextAttack then
                                nextAttack = now+(spec.Name=="Stone Golem" and 2.8 or spec.Name=="Orc" and (orcEnraged and 1.4 or 2.1) or 2)
                                if spec.Name=="Stone Golem" then
                                    golemAttack=({"slam","smash","sweep"})[(math.floor(now*10)+index)%3+1]
                                    golemAttackStart=now
                                end
                                if spec.Name=="Orc" then
                                    orcAttack=({"horizontal","crush","charge"})[(math.floor(now*10)+index)%3+1]
                                    orcAttackStart=now
                                end
                                if spec.Name == "Skeleton Warrior" then
                                    swingCount += 1
                                    local moves={"horizontal","vertical","thrust","bash","spin","counter"}
                                    skeletonAttack=moves[(swingCount-1)%#moves+1]
                                    skeletonAttackStart=now
                                    if skeletonAttack=="bash" then skeletonEffects("block",position+Vector3.new(0,3,0),facing) end
                                end
                                if spec.Speed then
                                    impactAt = now+(spec.Name=="Stone Golem" and 0.95 or spec.Name == "Skeleton Warrior" and 0.66 or spec.Name=="Orc" and 0.72 or 0.62)
                                    impactVictim = victim
                                else
                                    victim:TakeDamage(spec.Damage)
                                end
                            end
                        end
                    elseif chasing then
                        chasing = false
                        goal = home
                        hp = spec.Health
                        healthUI()
                        nextWander = now+4
                    elseif now >= nextWander then
                        local a = rng:NextNumber(0,math.pi*2)
                        local distance = rng:NextNumber(0,0.7)
                        goal = home+Vector3.new(math.cos(a)*distance,0,math.sin(a)*distance)
                        nextWander = now+4
                    end
                    if impactVictim and now >= impactAt then
                        local root = impactVictim.Parent and impactVictim.Parent:FindFirstChild("HumanoidRootPart")
                        if root and root:IsA("BasePart") and impactVictim.Health > 0 and inside(root.Position) and (root.Position-position).Magnitude <= 5 then
                            if spec.Name=="Stone Golem" then
                                local amount=({slam=65,smash=80,sweep=55})[golemAttack] or 65
                                impactVictim:TakeDamage(amount)
                                golemEffects(root.Position)
                                if golemAttack=="smash" or golemAttack=="sweep" then
                                    local away=Vector3.new(root.Position.X-position.X,0,root.Position.Z-position.Z)
                                    if away.Magnitude>0.1 then root.AssemblyLinearVelocity=away.Unit*20+Vector3.new(0,10,0) end
                                end
                            elseif spec.Name=="Orc" then
                                local amount=({horizontal=40,crush=55,charge=35})[orcAttack] or 40
                                if orcEnraged then amount=math.floor(amount*1.2+0.5) end
                                impactVictim:TakeDamage(amount)
                                orcEffects(root.Position+Vector3.new(0,1,0),false)
                                if orcAttack=="charge" then
                                    local away=Vector3.new(root.Position.X-position.X,0,root.Position.Z-position.Z)
                                    if away.Magnitude>0.1 then root.AssemblyLinearVelocity=away.Unit*25+Vector3.new(0,8,0) end
                                end
                            elseif spec.Name=="Skeleton Warrior" then
                                local damages={horizontal=30,vertical=40,thrust=35,bash=15,spin=45,counter=35}
                                local amount=damages[skeletonAttack] or spec.Damage
                                local offset=Vector3.new(root.Position.X-position.X,0,root.Position.Z-position.Z)
                                local frontal=offset.Magnitude>0.01 and facing:Dot(offset.Unit)>-0.15
                                if frontal or skeletonAttack=="spin" then
                                    impactVictim:TakeDamage(amount)
                                    skeletonEffects(skeletonAttack=="bash" and "block" or "slash",root.Position+Vector3.new(0,2,0),facing)
                                    if skeletonAttack=="bash" and offset.Magnitude>0.1 then
                                        root.AssemblyLinearVelocity=offset.Unit*22+Vector3.new(0,7,0)
                                    end
                                end
                                if skeletonAttack=="spin" then
                                    for _,other in ipairs(Players:GetPlayers()) do
                                        local ch=other.Character
                                        local otherRoot=ch and ch:FindFirstChild("HumanoidRootPart")
                                        local otherHum=ch and ch:FindFirstChildOfClass("Humanoid")
                                        if otherRoot and otherRoot~=root and otherRoot:IsA("BasePart") and otherHum and otherHum.Health>0 and inside(otherRoot.Position) and (otherRoot.Position-position).Magnitude<=5 then
                                            otherHum:TakeDamage(amount)
                                        end
                                    end
                                end
                            else
                                impactVictim:TakeDamage(spec.Damage)
                            end
                        end
                        impactVictim = nil
                    end
                    if spec.Speed and now < nextAttack-(spec.Name == "Skeleton Warrior" and 0.9 or 0.85) then
                        if target then
                            local aim = Vector3.new(target.Position.X,position.Y,target.Position.Z)-position
                            if aim.Magnitude > 0.05 then facing = aim.Unit end
                        end
                        goal = position
                        if spec.Name=="Orc" and orcAttack=="charge" and target and now>=nextAttack-1.75 and now<nextAttack-1.4 then
                            local aim=Vector3.new(target.Position.X,position.Y,target.Position.Z)-position
                            if aim.Magnitude>1.7 then goal=position+aim.Unit*math.min(aim.Magnitude-1.7,4) end
                        end
                        if spec.Name == "Shadow Wolf" and target and now >= nextAttack-1.65 and now < nextAttack-1.38 then
                            local aim = Vector3.new(target.Position.X,position.Y,target.Position.Z)-position
                            if aim.Magnitude > 1.5 then goal=position+aim.Unit*math.min(aim.Magnitude-1.5,3) end
                        end
                    end
                    local delta = goal-position
                    if delta.Magnitude > 0.05 then
                        facing = delta.Unit
                        position += delta.Unit*math.min(delta.Magnitude,dt*(spec.Speed and (chasing and spec.Speed*(spec.Name=="Orc" and orcEnraged and 1.2 or 1) or 3) or 5))
                    end
                    local offset = position-center
                    if offset.Magnitude > radius then position = center+offset.Unit*radius end
                    render(position,facing,now,delta.Magnitude > 0.05,chasing,nextAttack)

                end
            end)
        end
        for i=1,count do spawnOne(i) end
    end
    spawnTerritory(FOREST+Vector3.new(-39,1.7,-74),19,5,{
        Name="Slime", Color=Color3.fromRGB(91,230,85), Health=100,
        Damage=5, XP=15, Coins=10, Respawn=10,
    })
    spawnTerritory(FOREST+Vector3.new(39,1.7,-74),19,5,{
        Name="Goblin", Level=5, Color=Color3.fromRGB(100,154,62), Health=200,
        Damage=12, XP=35, Coins=25, Respawn=15, Speed=8,
    })
    spawnTerritory(FOREST+Vector3.new(-39,1.7,-18),19,5,{
        Name="Shadow Wolf", Level=10, Health=350, Damage=20,
        XP=65, Coins=45, Respawn=20, Speed=12,
    })
    spawnTerritory(FOREST+Vector3.new(39,1.7,-18),19,5,{
        Name="Skeleton Warrior", Level=15, Health=550, Damage=30,
        XP=100, Coins=70, Respawn=25, Speed=7,
    })
    spawnTerritory(FOREST+Vector3.new(-39,1.7,38),19,5,{
        Name="Orc", Level=25, Health=900, Damage=40,
        XP=160, Coins=110, Respawn=30, Speed=6,
    })
    spawnTerritory(FOREST+Vector3.new(39,1.7,38),19,5,{
        Name="Stone Golem", Level=40, Health=1500, Damage=65,
        XP=260, Coins=180, Respawn=40, Speed=4,
    })
end
-- All six woodland NPC clearings populated.

-- Legacy arena architecture removed.
pavilion("Centro de clonagem", Config.LAB_POS, 30, 26, cyan)
for _, side in ipairs({-1, 1}) do
    local pos = Config.LAB_POS + Vector3.new(side*11, 0, 5)
    decor("Capsula base", Vector3.new(5, 1, 5), Vector3.new(pos.X, 0.5, pos.Z), shell, Enum.Material.Metal)
    local glass = decor("Capsula vidro", Vector3.new(4, 6, 4), Vector3.new(pos.X, 4, pos.Z), cyan, Enum.Material.Glass)
    glass.Transparency = 0.55
    decor("Capsula topo", Vector3.new(5, 0.8, 5), Vector3.new(pos.X, 7.3, pos.Z), cyan, Enum.Material.Neon)
end

local function save(player: Player)
    local activeStore = store
    if not activeStore or not canSave[player] or not profiles[player] then return end
    local snapshot = sanitize(profiles[player])
    local key = "player_" .. tostring(player.UserId)
    local success, err = pcall(function()
        activeStore:UpdateAsync(key, function(_old) return snapshot end)
    end)
    if not success then warn("Falha salvando Mini-Me:", player.UserId, err) end
    -- Persist only real player values to global rankings, never test-session data.
    if success then
        local level=1
        for _,mini in ipairs(snapshot.Minis) do level=math.max(level,mini.Level) end
        local okWins,winsRank=pcall(function() return DataStoreService:GetOrderedDataStore("MiniMeGlobalWinsV1") end)
        local okLevel,levelRank=pcall(function() return DataStoreService:GetOrderedDataStore("MiniMeGlobalLevelV1") end)
        if okWins then pcall(function() winsRank:SetAsync(tostring(player.UserId),snapshot.Wins) end) end
        if okLevel then pcall(function() levelRank:SetAsync(tostring(player.UserId),level) end) end
    end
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
    for _, name in ipairs({"Coins", "Wins", "Rebirths"}) do
        local val = Instance.new("IntValue")
        val.Name = name
        val.Parent = leaderstats
    end
    local activeStore = store
    local ok, data = false, nil
    if activeStore then
        ok, data = pcall(function()
            return activeStore:GetAsync("player_" .. tostring(player.UserId))
        end)
    end
    if player.Parent ~= Players then return end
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
    if trainingPose[player] then clearTraining(player,trainingPose[player]) end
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
    for player,pose in pairs(trainingPose) do
        local humanoid=player.Character and player.Character:FindFirstChildOfClass("Humanoid")
        if not pose.model.Parent or not humanoid or humanoid.Health<=0 or not within(player,pose.position,Config.TRAIN_DISTANCE) then
            clearTraining(player,pose)
            if profiles[player] then push(player,"Treino cancelado.") end
        else
            local bag=punchingBags[pose.key]
            if bag then
                local swing=0.14*math.abs(math.sin((os.clock()-pose.start)*(8+pose.index*0.5)))^3
                local top=CFrame.new(bag.origin.Position+Vector3.new(0,2.4,0))
                bag.part.CFrame=top*CFrame.Angles(-swing,0,0)*top:Inverse()*bag.origin
            end
            for i,stripe in ipairs(treadmillBelts[pose.key] or {}) do
                stripe.Position=Vector3.new(pose.position.X,1.69,pose.position.Z-3.5+((i-1)*0.875-(os.clock()-pose.start)*(3+pose.index))%7)
            end
        end
    end
    tickAccumulator += dt
    if tickAccumulator < 0.033 then return end
    local step=tickAccumulator
    tickAccumulator = 0
    for player, models in pairs(followers) do
        local char = player.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        if root and root:IsA("BasePart") then
            for i, model in ipairs(models) do
                if model.Parent then
                    local pose=trainingPose[player]
                    local destination = root.CFrame * CFrame.new((i - 2) * 2.6, 0.65, 3.7 + (i % 2))
                    local rig=rigFor(model)
                    local angles={}
                    if pose and pose.model==model then
                        local elapsed=os.clock()-pose.start
                        local phase=elapsed*(8+pose.index*0.5)
                        local y,z=2.1,pose.position.Z
                        local bob=0
                        if pose.attribute=="Speed" then y=3.1; bob=0.12*math.abs(math.sin(phase))
                        elseif pose.attribute=="Strength" then z-=2.8; bob=0.06*math.sin(elapsed*4)
                        elseif pose.attribute=="Defense" then z-=0.05; bob=0.05*math.sin(phase)
                        else y=1.55; z-=0.8 end
                        destination=CFrame.new(pose.position.X,y+bob,z)*CFrame.Angles(0,math.pi,0)
                        for _,joint in ipairs(pose.joints) do
                            local n=joint.Name
                            local left=string.sub(n,1,4)=="Left"
                            local side=left and 1 or -1
                            local wave=math.sin(phase)*side
                            local angle,yaw,roll=0,0,0
                            if pose.attribute=="Speed" then
                                if string.find(n,"Hip") then angle=0.8*wave
                                elseif string.find(n,"Knee") then angle=0.15+0.9*math.max(0,-wave)
                                elseif string.find(n,"Shoulder") then angle=-0.65*wave
                                elseif string.find(n,"Elbow") then angle=-0.85-0.2*wave
                                elseif n=="Waist" then angle=0.12 end
                            elseif pose.attribute=="Strength" then
                                local curl=(1-math.cos(elapsed*4))*0.5
                                if string.find(n,"Elbow") then angle=-0.15-1.65*curl
                                elseif string.find(n,"Shoulder") then angle=-0.12-0.18*curl
                                elseif string.find(n,"Wrist") then angle=0.1*curl end
                            elseif pose.attribute=="Defense" then
                                local punch=math.max(0,wave)^3
                                if string.find(n,"Shoulder") then angle=-0.65-0.85*punch; yaw=side*0.12
                                elseif string.find(n,"Elbow") then angle=-1.35*(1-punch)
                                elseif n=="Waist" then yaw=0.18*math.sin(phase)
                                elseif string.find(n,"Knee") then angle=0.18 end
                            else
                                if string.find(n,"Hip") then angle=-math.pi/2
                                elseif string.find(n,"Knee") then angle=math.pi/2
                                elseif string.find(n,"Shoulder") then angle=-0.65
                                elseif string.find(n,"Elbow") then angle=-0.75+0.30*wave
                                elseif string.find(n,"Wrist") then angle=0.38*wave
                                elseif n=="Waist" then angle=0.08 end
                            end
                            angles[joint]=CFrame.Angles(angle,yaw,roll)
                        end
                    else
                        local delta=destination.Position-model:GetPivot().Position
                        local horizontal=Vector3.new(delta.X,0,delta.Z)
                        local moving=horizontal.Magnitude>0.25
                        local blend=math.clamp(horizontal.Magnitude/2,0,1)
                        rig.phase+=step*(moving and (7+blend*5) or 2)
                        if moving then
                            destination=CFrame.lookAt(destination.Position,destination.Position+horizontal.Unit)
                            destination+=Vector3.new(0,0.10*math.abs(math.sin(rig.phase))*blend,0)
                        end
                        for _,entry in ipairs(rig.joints) do
                            local j=entry.joint
                            local n=j.Name
                            local side=string.sub(n,1,4)=="Left" and 1 or -1
                            local wave=math.sin(rig.phase)*side
                            local angle=0
                            if moving then
                                if string.find(n,"Hip") then angle=0.65*wave*blend
                                elseif string.find(n,"Knee") then angle=0.7*math.max(0,-wave)*blend
                                elseif string.find(n,"Shoulder") then angle=-0.55*wave*blend
                                elseif string.find(n,"Elbow") then angle=-0.25*blend end
                            elseif n=="Waist" then angle=0.025*math.sin(rig.phase)
                            elseif string.find(n,"Shoulder") then angle=0.035*wave end
                            angles[j]=CFrame.Angles(angle,0,0)
                        end
                    end
                    model:PivotTo(model:GetPivot():Lerp(destination,1-math.exp(-step*12)))
                    applyRig(model,angles)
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
    elseif action == "Rebirth" then rebirth(player)
    elseif action == "DailyReward" then claimDaily(player)
    elseif action == "PvE" then beginPvE(player)
    elseif action == "PvP" then queuePvP(player)
    elseif action == "ForestAttack" then
        local char = player.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if not root or not root:IsA("BasePart") or not hum or hum.Health <= 0 then return end
        local closest: BasePart? = nil
        local best = 7
        for body, target in pairs(forestTargets) do
            local delta = body.Position-root.Position
            if target.inside(root.Position) and delta.Magnitude < best and root.CFrame.LookVector:Dot(delta.Unit) > 0.15 then
                closest = body
                best = delta.Magnitude
            end
        end
        if closest and not throttled(player,"ForestAttack",0.65) then
            local target = forestTargets[closest]
            if target then target.hit(player) end
        end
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
