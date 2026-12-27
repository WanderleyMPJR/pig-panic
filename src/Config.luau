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
    Strength = { label = "FORÇA",        position = Vector3.new(-78, 2, 78), color = Color3.fromRGB(255, 112, 82) },
    Speed = { label = "VELOCIDADE",     position = Vector3.new(-26, 2, 78), color = Color3.fromRGB(65, 225, 160) },
    Intelligence = { label = "INTELIGÊNCIA", position = Vector3.new(26, 2, 78), color = Color3.fromRGB(157, 125, 255) },
    Defense = { label = "DEFESA",       position = Vector3.new(78, 2, 78), color = Color3.fromRGB(75, 181, 255) },
}
Config.TRAIN_TIERS = {
    {label="Iniciante", rebirths=0, xp=1, stat=1},
    {label="Bronze", rebirths=1, xp=1.5, stat=2},
    {label="Prata", rebirths=3, xp=2, stat=3},
    {label="Ouro", rebirths=5, xp=3, stat=5},
    {label="Diamante", rebirths=10, xp=5, stat=8},
    {label="Lendario", rebirths=20, xp=10, stat=15},
}
Config.EQUIPMENT_NAMES = {
    Strength={"Halteres","Supino","Leg press","Pesos gigantes","Pesos gravitacionais","Maquina gravitacional"},
    Speed={"Esteira basica","Esteira avancada","Pista de corrida","Esteira turbo","Camara supersonica","Simulador hiperveloz"},
    Defense={"Saco de pancada","Boneco","Robo de treino","Robo de combate","Campo de impacto","Camara de resistencia"},
    Intelligence={"Computador","Simulador","Supercomputador","Holograma","Camara neural","Nucleo quantico"},
}
function Config.EquipmentPosition(attribute:string,tier:number):Vector3
    local t=Config.TRAININGS[attribute]
    return t.position+Vector3.new(((tier-1)%3-1)*15,0, tier<=3 and -12 or 12)
end
Config.ARENA_PVE_POS = Vector3.new(42, 2, -85)
Config.ARENA_PVP_POS = Vector3.new(68, 2, -85)
Config.LAB_POS = Vector3.new(-52, 2, -85)
function Config.XPRequired(level: number): number
    return 30 + 18 * math.max(1, level)
end
return Config
