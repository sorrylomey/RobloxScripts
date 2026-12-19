--[[
    ROB RUSH HUB v2.0 | Compact
    Clean rebuild — single-file Luau for GitHub raw.

    Usage:
      loadstring(game:HttpGet("https://raw.githubusercontent.com/sorrylomey/RobloxScripts/refs/heads/main/revahub.luau"))()

    Tabs: Combat / Loot & Farm / Movement / Visuals / Settings
    Menu bind: RightShift (rebind in Settings). Collapse turns the menu into the RR logo.
]]

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")

local LP = Players.LocalPlayer

-- ====================== EXECUTOR COMPAT ======================
local ExecName = "unknown"
do
    local ok, n = pcall(function()
        if type(identifyexecutor) == "function" then return identifyexecutor() end
        if type(getexecutorname) == "function" then return getexecutorname() end
        return nil
    end)
    if ok and type(n) == "string" and n ~= "" then ExecName = n end
end

local function pickContainer()
    local cands = {}
    if type(gethui) == "function" then
        local ok, h = pcall(gethui)
        if ok and typeof(h) == "Instance" then cands[#cands + 1] = h end
    end
    local okc, cg = pcall(function() return game:GetService("CoreGui") end)
    if okc and typeof(cg) == "Instance" then cands[#cands + 1] = cg end
    local okp, pg = pcall(function() return LP:WaitForChild("PlayerGui", 5) end)
    if okp and pg then cands[#cands + 1] = pg end
    for _, c in ipairs(cands) do
        local can = pcall(function()
            local probe = Instance.new("Folder")
            probe.Parent = c
            probe:Destroy()
        end)
        if can then return c end
    end
    return LP:WaitForChild("PlayerGui")
end

local PARENT = pickContainer()
local old = PARENT:FindFirstChild("RobRushHub") or PARENT:FindFirstChild("Voidware")
if old then old:Destroy() end

local fs = {
    exists = function(path)
        if type(isfile) == "function" then
            local ok, r = pcall(isfile, path)
            if ok then return r == true end
        end
        if type(readfile) == "function" then
            local ok, d = pcall(readfile, path)
            return ok and type(d) == "string"
        end
        return false
    end,
    read = function(path)
        if type(readfile) ~= "function" then return nil end
        local ok, d = pcall(readfile, path)
        if ok and type(d) == "string" then return d end
        return nil
    end,
    write = function(path, data)
        if type(writefile) ~= "function" then return false end
        return (pcall(writefile, path, data))
    end,
}

-- ====================== CONFIG ======================
local CFG_FILE = "robrushhub.json"
local DEFAULTS = {
    -- combat :: silent aim
    silent = false, autoShoot = false, silentFovLimit = true, silentFovCircle = true,
    silentFov = 140, targetBone = 1, hitChance = 100, targetNpcs = false,
    -- combat :: camera aimbot
    aimbot = false, holdKey = "RightMouse", aimFovLimit = true, aimFovCircle = false,
    aimFov = 160, smoothMode = 5, aimBone = 1,
    -- combat :: weapon mods
    noRecoil = false, noSpread = false, noSway = false, instantEquip = false,
    fireRateBoost = false, fireRateMult = 1.5, punchBoost = false, punchMult = 2,
    -- combat :: target filters
    teamCheck = true, wallCheck = true, aliveCheck = true, ignoreDowned = true, targetCars = true,
    -- loot
    lootAura = false, instaLoot = false, autoHoldE = true, containerAuto = false, fastBatch = true,
    highValueOnly = true, auraMin = 600, auraRadius = 10, includeSafes = true, includeDeathBags = true,
    -- farm
    farm = false, farmMode = 1, navigation = 1, farmSpeed = 16, autoMask = true, autoSell = true,
    keepTools = true, autoDoors = true, fastPrompt = true, avoidPolice = true, policeRadius = 45, farmMin = 0,
    -- movement
    noclip = false, noclipMode = 1, glide = 12, vSpeed = 8, hover = false,
    autoOpenDoors = true, serverGuard = true, noclipKey = "N",
    -- visuals
    esp = false, espBoxes = true, espBoxFill = true, colorRole = true, espHealth = true, espDist = true,
    espNames = true, espThickness = 1.6, espTextSize = 13, espFillAlpha = 0.84,
    espMax = 3000,
    lootEsp = false, top5 = false, includeCargo = true, lootEspMin = 0,
    -- antiaim
    antiaim = false, antiaimMode = 1, antiaimSpeed = 720,
    -- world
    fullbright = false, customTime = false, clock = 14, brightness = 2, noShadows = false, noFog = false,
    fogDensity = 0.15, fogHaze = 0, fogEdit = false, weather = 1, skybox = 1, noDeathBlur = false, noBloom = false,
    noSunRays = false, noDof = false, noColorCorr = false,
    -- settings
    lang = "en", langIdx = 1, scale = 1, menuKey = "RightShift", binds = {},
}

local C = {}
for k, v in pairs(DEFAULTS) do C[k] = v end

if fs.exists(CFG_FILE) then
    local raw = fs.read(CFG_FILE)
    if raw then
        local ok, data = pcall(function() return HttpService:JSONDecode(raw) end)
        if ok and type(data) == "table" then
            for k, v in pairs(DEFAULTS) do
                if type(data[k]) == type(v) then C[k] = data[k] end
            end
        end
    end
end
C.lang = (C.lang == "ru") and "ru" or "en"
C.langIdx = (C.lang == "ru") and 2 or 1
C.scale = math.clamp(tonumber(C.scale) or 1, 0.75, 1.35)

local lastSave = 0
local function save(force)
    local now = os.clock()
    if not force and now - lastSave < 0.4 then return end
    lastSave = now
    local out = {}
    for k, v in pairs(DEFAULTS) do out[k] = C[k] end
    fs.write(CFG_FILE, HttpService:JSONEncode(out))
end

-- ====================== CONFIG PROFILES ======================
local PROFILES_FILE = "robrushhub_configs.json"
local Profiles = {}
do
    local raw = fs.read(PROFILES_FILE)
    if raw then
        local ok, d = pcall(function() return HttpService:JSONDecode(raw) end)
        if ok and type(d) == "table" then Profiles = d end
    end
end
local cfgName = "cfg1"

local function profilesWrite()
    fs.write(PROFILES_FILE, HttpService:JSONEncode(Profiles))
end

local function profileSave(name)
    name = tostring(name or "")
    if name == "" then return false end
    local snap = {}
    for k, v in pairs(DEFAULTS) do
        if k ~= "binds" then snap[k] = C[k] end
    end
    Profiles[name] = snap
    profilesWrite()
    return true
end

local function profileLoad(name)
    name = tostring(name or "")
    local d = Profiles[name]
    if type(d) ~= "table" then return false end
    for k, v in pairs(DEFAULTS) do
        if k ~= "binds" and d[k] ~= nil and type(d[k]) == type(v) then C[k] = d[k] end
    end
    C.lang = (C.lang == "ru") and "ru" or "en"
    C.langIdx = (C.lang == "ru") and 2 or 1
    C.scale = math.clamp(tonumber(C.scale) or 1, 0.75, 1.35)
    save(true)
    return true
end

local function profileDelete(name)
    name = tostring(name or "")
    if Profiles[name] ~= nil then
        Profiles[name] = nil
        profilesWrite()
        return true
    end
    return false
end

-- ====================== OPTIONS ======================
local OPTS = {
    bones = { "Head", "Neck", "Chest", "HumanoidRootPart" },
    smooth = { "1", "2", "3", "4", "5", "6", "7", "8", "9", "10" },
    aamode = { "Spin", "Jitter", "Random" },
    farmMode = { "Loot & Sell (Smart)", "Loot Only", "Sell Only" },
    navigation = { "Smart Pathfind (Legit)", "Direct Glide", "Teleport" },
    noclipMode = { "Phase Glide", "Simple", "Legit" },
    weather = { "Default", "Clear", "Foggy" },
    skybox = { "Default", "Sunset", "Night" },
    lang = { "English", "Русский" },
}

-- ====================== LOCALIZATION ======================
local RU = {
    ["Combat"] = "Бой", ["Loot & Farm"] = "Лут и фарм", ["Movement"] = "Движение",
    ["Visuals"] = "Визуал", ["Settings"] = "Настройки",
    ["SILENT AIM"] = "ТИХИЙ ПРИЦЕЛ", ["CAMERA AIMBOT"] = "АИМБОТ КАМЕРЫ",
    ["WEAPON MODS"] = "МОДЫ ОРУЖИЯ", ["TARGET FILTERS"] = "ФИЛЬТРЫ ЦЕЛЕЙ",
    ["LOOT AURA"] = "АУРА ЛУТА", ["AUTO FARM"] = "АВТО-ФАРМ",
    ["COLLISION & PHASE"] = "КОЛЛИЗИЯ И ФАЗА", ["QUICK VERTICAL MOVE"] = "БЫСТРОЕ ПЕРЕМЕЩЕНИЕ",
    ["PLAYER ESP"] = "ESP ИГРОКОВ", ["VALUABLE LOOT ESP"] = "ESP ЦЕННОГО ЛУТА",
    ["WORLD & LIGHTING"] = "МИР И СВЕТ", ["LANGUAGE"] = "ЯЗЫК", ["MENU"] = "МЕНЮ",
    ["Silent Aim Enabled"] = "Тихое прицеливание", ["Auto Shoot"] = "Авто-выстрел",
    ["Use FOV Limit"] = "Лимит FOV", ["Draw FOV Circle"] = "Рисовать круг FOV",
    ["Silent FOV Radius"] = "Радиус FOV", ["Target Bone"] = "Кость цели",
    ["Hit Chance (%)"] = "Шанс попадания (%)", ["Target NPCs"] = "Целиться в NPC",
    ["Aimbot Enabled"] = "Аимбот", ["Hold Key"] = "Клавиша удержания",
    ["Aimbot FOV Radius"] = "Радиус FOV аимбота", ["Smoothness"] = "Плавность",
    ["Aimbot Bone"] = "Кость аимбота", ["No Recoil"] = "Без отдачи",
    ["No Spread"] = "Без разброса", ["No Sway"] = "Без покачивания",
    ["Instant Equip"] = "Мгновенная экипировка", ["Fire Rate Boost"] = "Ускорение стрельбы",
    ["Fire Rate Mult"] = "Множитель темпа", ["Punch Speed Boost"] = "Скорость удара",
    ["Punch Speed Mult"] = "Множитель удара", ["Team Check"] = "Проверка команды",
    ["Wall Check"] = "Проверка стен", ["Alive Check"] = "Только живые",
    ["Ignore Downed / Arrested"] = "Игнор лежачих / арестованных",
    ["Target Players in Cars"] = "Игроки в машинах",
    ["Auto Loot Aura"] = "Авто-аура лута", ["Insta Loot (0s Items)"] = "Мгновенный лут",
    ["Auto-Hold on Tap [E]"] = "Авто-подбор по [E]", ["Container Auto-Take"] = "Авто-забор контейнеров",
    ["Fast Batch / No Delay"] = "Быстрая пачка без задержки", ["High-Value Only"] = "Только ценное",
    ["Aura Min Value ($)"] = "Мин. цена ауры ($)", ["Aura Radius (studs)"] = "Радиус ауры (стады)",
    ["Include Safes & Crates"] = "Сейфы и ящики", ["Include DeathBags"] = "Сумки с трупов",
    ["Auto Farm Enabled"] = "Авто-фарм", ["Farm Mode"] = "Режим фарма",
    ["Navigation"] = "Навигация", ["Farm Glide Speed"] = "Скорость полёта",
    ["Auto Mask (Criminal)"] = "Авто-маска (преступник)",
    ["Auto Sell When Full"] = "Авто-продажа при заполнении",
    ["Keep Tools & Keys"] = "Не продавать инструменты и ключи",
    ["Auto Open Doors"] = "Авто-открытие дверей", ["Fast Prompt Trigger"] = "Быстрый триггер действий",
    ["Avoid Police Nearby"] = "Избегать полиции рядом",
    ["Police Avoid Radius"] = "Радиус избегания полиции", ["Farm Min Value ($)"] = "Мин. цена фарма ($)",
    ["Noclip [N]"] = "Ноклип [N]", ["Noclip Mode"] = "Режим ноклипа",
    ["Glide Speed (st/s)"] = "Скорость полёта (ст/с)",
    ["Vertical Speed (st/s)"] = "Скорость вертикали (ст/с)",
    ["Mid-Air Hover"] = "Зависание в воздухе",
    ["Auto Open Unlocked Doors"] = "Открывать незапертые двери",
    ["Server Hold Guard"] = "Защита от сброса", ["Noclip Keybind"] = "Клавиша ноклипа",
    ["Surface Up to Floor [H]"] = "Наверх к полу [H]", ["Dive Down (-10 studs)"] = "Вниз (-10 стадов)",
    ["Surface Up"] = "Наверх", ["Dive Down"] = "Вниз",
    ["Player ESP Enabled"] = "ESP игроков", ["2D Boxes"] = "2D рамки",
    ["Names & Role"] = "Имена и роли", ["Health Bars"] = "Полоски здоровья",
    ["Equipped Weapon"] = "Оружие в руках", ["Distance"] = "Дистанция", ["Tracers"] = "Трейсеры",
    ["ESP Max Distance"] = "Макс. дистанция ESP", ["Top Value Item Locator"] = "Поиск топовых предметов",
    ["Show Top 5 Items"] = "Показывать топ-5", ["Include Cargo & Bags"] = "Груз и сумки",
    ["ESP Min Value ($)"] = "Мин. цена ESP ($)", ["Fullbright"] = "Полная яркость",
    ["Custom Time"] = "Своё время", ["Clock Time"] = "Время суток", ["Brightness"] = "Яркость",
    ["Disable Shadows"] = "Убрать тени", ["No Fog / Clear Air"] = "Без тумана",
    ["Fog Density"] = "Плотность тумана", ["Fog Haze"] = "Дымка",
    ["Weather Preset"] = "Пресет погоды", ["Skybox Preset"] = "Пресет неба",
    ["Disable Death Blur"] = "Убрать блюр смерти", ["Disable Bloom"] = "Убрать Bloom",
    ["Disable SunRays"] = "Убрать лучи солнца", ["Disable DepthOfField"] = "Убрать глубину резкости",
    ["Disable ColorCorrection"] = "Убрать цветокоррекцию", ["Language"] = "Язык",
    ["Menu Scale"] = "Размер меню", ["Menu Bind"] = "Бинд меню",
    ["Collapse to Logo"] = "Свернуть в логотип", ["Collapse"] = "Свернуть",
    ["Unload Script"] = "Выгрузить скрипт", ["Unload"] = "Выгрузить",
    ["Status"] = "Статус", ["Idle"] = "Ожидание", ["Ready"] = "Готов", ["Active"] = "Активно",
    ["ESP"] = "ESP", ["Police ESP"] = "ESP полиции", ["Criminal ESP"] = "ESP преступников",
    ["Peaceful ESP"] = "ESP мирных", ["Box"] = "Рамка", ["Box fill"] = "Заливка рамки",
    ["Color Role"] = "Цвет роли", ["Health & Armor"] = "ХП и броня",
    ["Names & Roles"] = "Ники и роли", ["Box Thickness"] = "Толщина рамки",
    ["Text Size"] = "Размер текста", ["Fill Transparency"] = "Прозрачность заливки",
    ["Neck"] = "Шея", ["Chest"] = "Грудь",
    ["ANTI-AIM"] = "АНТИ-АИМ", ["Anti-Aim"] = "Анти-аим", ["AA Mode"] = "Режим AA",
    ["Spin"] = "Спин", ["Jitter"] = "Джиттер", ["Random"] = "Рандом",
    ["AA Speed (°/s)"] = "Скорость AA (°/с)",
    ["Police"] = "Полиция", ["Criminal"] = "Преступник", ["Civilian"] = "Мирный",
    ["CONFIGS"] = "КОНФИГИ", ["Config Name"] = "Имя конфига",
    ["Save Config"] = "Сохранить конфиг", ["Save"] = "Сохранить",
    ["Load Config"] = "Загрузить конфиг", ["Load"] = "Загрузить",
    ["Delete Config"] = "Удалить конфиг", ["Delete"] = "Удалить",
    ["Welcome back"] = "С возвращением", ["Copied"] = "Скопировано",
    ["Aim"] = "Прицел", ["Rage"] = "Рейдж", ["Visuals"] = "Визуал", ["Settings"] = "Настройки",
    ["Head"] = "Голова", ["UpperTorso"] = "Верх тела", ["HumanoidRootPart"] = "Корень",
    ["Loot & Sell (Smart)"] = "Лут и продажа (умная)", ["Loot Only"] = "Только лут",
    ["Sell Only"] = "Только продажа", ["Smart Pathfind (Legit)"] = "Умный путь (легальный)",
    ["Direct Glide"] = "Прямой полёт", ["Teleport"] = "Телепорт", ["Phase Glide"] = "Фаза-полёт",
    ["Simple"] = "Простой", ["Legit"] = "Легит", ["Default"] = "Стандарт", ["Clear"] = "Ясно", ["Foggy"] = "Туманно",
    ["Sunset"] = "Закат", ["Night"] = "Ночь",
}

local function T(s)
    if C.lang == "ru" then return RU[s] or s end
    return s
end

-- ====================== STATE ======================
local unloaded = false
local collapsed = false
local menuShown = true
local captureField = nil
local bindCapture = nil
local toggleRefs = {}
local heldKeys = {}
local captures = {}
local statusSet = {}
local lastStatus = {}
local rootPos, logoPos

local function shortKey(k)
    k = tostring(k or "")
    k = k:gsub("^Enum%.KeyCode%.", "")
    k = k:gsub("RightMouse", "RMB"):gsub("LeftMouse", "LMB"):gsub("MiddleMouse", "MMB")
    k = k:gsub("^Right", "R"):gsub("^Left", "L")
    return k
end

local function fullKey(k)
    k = tostring(k or "")
    k = k:gsub("^Enum%.KeyCode%.", "")
    return k
end

local function keyDown(name)
    name = tostring(name or "")
    if name == "RightMouse" then return UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) end
    if name == "LeftMouse" then return UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) end
    if name == "MiddleMouse" then return UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton3) end
    return heldKeys[name] == true
end

local function inputName(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then return "LeftMouse" end
    if input.UserInputType == Enum.UserInputType.MouseButton2 then return "RightMouse" end
    if input.UserInputType == Enum.UserInputType.MouseButton3 then return "MiddleMouse" end
    if input.KeyCode and input.KeyCode ~= Enum.KeyCode.Unknown then return input.KeyCode.Name end
    return nil
end

local function getChar()
    local ch = LP.Character
    if not ch then return nil end
    return ch, ch:FindFirstChild("HumanoidRootPart"), ch:FindFirstChildOfClass("Humanoid")
end

local function getHRP()
    local ch = LP.Character
    return ch and ch:FindFirstChild("HumanoidRootPart")
end

local function setStatus(id, word)
    if lastStatus[id] == word then return end
    lastStatus[id] = word
    local f = statusSet[id]
    if f then pcall(f, word) end
end

-- ====================== DRAWING / ESP ======================
local canDraw = type(Drawing) == "table" and type(Drawing.new) == "function"
local espPool = {}
local lootTexts = {}
local fovSilentC, fovAimC
if canDraw then
    pcall(function()
        fovSilentC = Drawing.new("Circle")
        fovSilentC.Filled = false
        fovSilentC.Thickness = 1.2
        fovSilentC.Color = Color3.fromRGB(52, 120, 246)
        fovSilentC.Visible = false
        fovAimC = Drawing.new("Circle")
        fovAimC.Filled = false
        fovAimC.Thickness = 1.2
        fovAimC.Color = Color3.fromRGB(255, 255, 255)
        fovAimC.Visible = false
    end)
end

local function newEsp()
    local e = {}
    e.fill = Drawing.new("Square")
    e.fill.Thickness = 0
    e.fill.Filled = true
    e.fill.Transparency = 0.84
    e.fill.Visible = false
    e.box = Drawing.new("Square")
    e.box.Color = Color3.fromRGB(230, 235, 245)
    e.box.Thickness = 1.6
    e.box.Filled = false
    e.box.Visible = false
    e.hpBack = Drawing.new("Square")
    e.hpBack.Color = Color3.fromRGB(0, 0, 0)
    e.hpBack.Thickness = 0
    e.hpBack.Filled = true
    e.hpBack.Transparency = 0.45
    e.hpBack.Visible = false
    e.hpFill = Drawing.new("Square")
    e.hpFill.Color = Color3.fromRGB(80, 255, 120)
    e.hpFill.Thickness = 0
    e.hpFill.Filled = true
    e.hpFill.Transparency = 0.05
    e.hpFill.Visible = false
    e.armBack = Drawing.new("Square")
    e.armBack.Color = Color3.fromRGB(0, 0, 0)
    e.armBack.Thickness = 0
    e.armBack.Filled = true
    e.armBack.Transparency = 0.45
    e.armBack.Visible = false
    e.armFill = Drawing.new("Square")
    e.armFill.Color = Color3.fromRGB(90, 170, 255)
    e.armFill.Thickness = 0
    e.armFill.Filled = true
    e.armFill.Transparency = 0.05
    e.armFill.Visible = false
    e.name = Drawing.new("Text")
    e.name.Size = 13
    e.name.Color = Color3.fromRGB(255, 255, 255)
    e.name.Center = true
    e.name.Outline = true
    e.name.OutlineColor = Color3.fromRGB(0, 0, 0)
    e.name.Visible = false
    e.role = Drawing.new("Text")
    e.role.Size = 11
    e.role.Color = Color3.fromRGB(255, 255, 255)
    e.role.Center = true
    e.role.Outline = true
    e.role.OutlineColor = Color3.fromRGB(0, 0, 0)
    e.role.Visible = false
    e.stats = Drawing.new("Text")
    e.stats.Size = 11
    e.stats.Color = Color3.fromRGB(220, 225, 240)
    e.stats.Center = true
    e.stats.Outline = true
    e.stats.OutlineColor = Color3.fromRGB(0, 0, 0)
    e.stats.Visible = false
    return e
end

local function hideEsp(e)
    e.fill.Visible = false
    e.box.Visible = false
    e.hpBack.Visible = false
    e.hpFill.Visible = false
    e.armBack.Visible = false
    e.armFill.Visible = false
    e.name.Visible = false
    e.role.Visible = false
    e.stats.Visible = false
end

local toolItems = {}
local function scanTools()
    local list = {}
    pcall(function()
        for _, d in ipairs(Workspace:GetDescendants()) do
            if d:IsA("Tool") then
                local part = d:FindFirstChild("Handle") or d:FindFirstChildWhichIsA("BasePart")
                if part then list[#list + 1] = { part = part, name = d.Name } end
            end
        end
    end)
    toolItems = list
end

local function roleOf(p, ch)
    local ok, r = pcall(function()
        return ch:GetAttribute("Role") or ch:GetAttribute("Job") or ch:GetAttribute("Profession")
            or p:GetAttribute("Role") or p:GetAttribute("Job")
            or (p.Team and p.Team.Name) or ""
    end)
    if ok and type(r) == "string" then return r end
    return ""
end

local function roleClass(p, ch)
    local r = string.lower(roleOf(p, ch))
    if string.find(r, "police", 1, true) or string.find(r, "cop", 1, true) or string.find(r, "officer", 1, true) or string.find(r, "шериф", 1, true) then
        return "police"
    end
    if string.find(r, "criminal", 1, true) or string.find(r, "rob", 1, true) or string.find(r, "thief", 1, true) or string.find(r, "gang", 1, true) or string.find(r, "mafia", 1, true) then
        return "criminal"
    end
    return "peaceful"
end

local ROLE_COL = {
    police = Color3.fromRGB(64, 140, 255),
    criminal = Color3.fromRGB(240, 72, 72),
    peaceful = Color3.fromRGB(70, 220, 120),
}

local function roleLabel(cls)
    if cls == "police" then return "Police" end
    if cls == "criminal" then return "Criminal" end
    return "Civilian"
end

local function armorOf(p, ch)
    local v = nil
    pcall(function()
        v = ch:GetAttribute("Armor") or ch:GetAttribute("Armour") or ch:GetAttribute("armor") or ch:GetAttribute("ArmourValue")
        if v == nil then v = p:GetAttribute("Armor") or p:GetAttribute("Armour") end
        if v == nil then
            local nv = ch:FindFirstChild("Armor", true) or ch:FindFirstChild("Armour", true)
            if nv and nv:IsA("ValueBase") then v = nv.Value end
        end
    end)
    if type(v) == "number" then return math.floor(v) end
    return nil
end

local function updateESP()
    if not canDraw then return end
    local cam = Workspace.CurrentCamera
    if not cam then return end
    local vp = cam.ViewportSize
    local cx, cy = vp.X / 2, vp.Y / 2

    -- FOV circles
    if fovSilentC then
        fovSilentC.Visible = C.silent == true and C.silentFovCircle == true
        fovSilentC.Position = Vector2.new(cx, cy)
        fovSilentC.Radius = tonumber(C.silentFov) or 140
    end
    if fovAimC then
        fovAimC.Visible = C.aimbot == true and C.aimFovCircle == true
        fovAimC.Position = Vector2.new(cx, cy)
        fovAimC.Radius = tonumber(C.aimFov) or 160
    end

    local used = 0
    if C.esp then
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LP then
                local ch = p.Character
                local hum = ch and ch:FindFirstChildOfClass("Humanoid")
                local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
                if hum and hrp and hum.Health > 0 then
                    local dist = (hrp.Position - cam.CFrame.Position).Magnitude
                    if dist <= (tonumber(C.espMax) or 3000) then
                        local head = ch:FindFirstChild("Head", true) or hrp
                        local topV, onTop = cam:WorldToViewportPoint(head.Position + Vector3.new(0, 0.5, 0))
                        local botV, onBot = cam:WorldToViewportPoint(hrp.Position - Vector3.new(0, 3.1, 0))
                        if onTop and onBot and topV.Z > 0 and botV.Z > 0 then
                            local y1, y2 = topV.Y, botV.Y
                            if y2 < y1 then y1, y2 = y2, y1 end
                            local h = math.clamp(y2 - y1, 10, 2400)
                            local w = h * 0.62
                            local cxm = (topV.X + botV.X) / 2
                            local bx = cxm - w / 2
                            used = used + 1
                            local e = espPool[used]
                            if not e then e = newEsp(); espPool[used] = e end

                            local cls = roleClass(p, ch)
                            local rc = ROLE_COL[cls]
                            local col = C.colorRole and rc or Color3.fromRGB(230, 235, 245)

                            e.fill.Visible = C.espBoxes == true and C.espBoxFill == true
                            e.fill.Color = col
                            e.fill.Position = Vector2.new(bx, y1)
                            e.fill.Size = Vector2.new(w, h)
                            e.fill.Transparency = 0.84

                            e.box.Visible = C.espBoxes == true
                            e.box.Color = col
                            e.box.Position = Vector2.new(bx, y1)
                            e.box.Size = Vector2.new(w, h)

                            local frac = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
                            e.hpBack.Visible = C.espHealth == true
                            e.hpBack.Position = Vector2.new(bx - 7, y1)
                            e.hpBack.Size = Vector2.new(3, h)
                            e.hpFill.Visible = C.espHealth == true
                            e.hpFill.Position = Vector2.new(bx - 7, y1 + h * (1 - frac))
                            e.hpFill.Size = Vector2.new(3, h * frac)
                            e.hpFill.Color = Color3.fromRGB(math.floor(255 * (1 - frac)), math.floor(255 * frac), 70)

                            local armor = armorOf(p, ch)
                            local afrac = armor and math.clamp(armor / 100, 0, 1) or nil
                            e.armBack.Visible = C.espHealth == true and afrac ~= nil
                            e.armBack.Position = Vector2.new(bx - 12, y1)
                            e.armBack.Size = Vector2.new(3, h)
                            e.armFill.Visible = C.espHealth == true and afrac ~= nil
                            e.armFill.Position = Vector2.new(bx - 12, y1 + h * (1 - (afrac or 0)))
                            e.armFill.Size = Vector2.new(3, h * (afrac or 0))

                            e.name.Visible = true
                            e.name.Color = col
                            e.name.Text = p.DisplayName or p.Name
                            e.name.Position = Vector2.new(cxm, y1 - 36)

                            e.role.Visible = true
                            e.role.Color = rc
                            e.role.Text = T(roleLabel(cls))
                            e.role.Position = Vector2.new(cxm, y1 - 22)

                            local parts = {}
                            if C.espHealth then
                                parts[#parts + 1] = string.format("HP %d", math.floor(hum.Health))
                                if armor ~= nil then parts[#parts + 1] = string.format("ARM %d", armor) end
                            end
                            if C.espDist then
                                parts[#parts + 1] = string.format("%d studs", math.floor(dist))
                            end
                            e.stats.Visible = #parts > 0
                            e.stats.Text = table.concat(parts, " | ")
                            e.stats.Position = Vector2.new(cxm, y2 + 6)
                        end
                    end
                end
            end
        end
    end
    for i = used + 1, #espPool do
        hideEsp(espPool[i])
    end

    -- loot esp (tools on the ground)
    local n = 0
    if C.lootEsp then
        local maxN = (C.top5 and 5) or 12
        local cand = {}
        for _, it in ipairs(toolItems) do
            local part = it.part
            if part and part.Parent then
                local sp, on = cam:WorldToViewportPoint(part.Position)
                if on and sp.Z > 0 then
                    local dist = (part.Position - cam.CFrame.Position).Magnitude
                    if dist <= 400 then
                        cand[#cand + 1] = { x = sp.X, y = sp.Y, d = dist, name = it.name }
                    end
                end
            end
        end
        table.sort(cand, function(a, b) return a.d < b.d end)
        for i = 1, math.min(#cand, maxN) do
            n = n + 1
            local txt = lootTexts[n]
            if not txt then
                txt = Drawing.new("Text")
                txt.Size = 12
                txt.Center = true
                txt.Outline = true
                txt.OutlineColor = Color3.fromRGB(0, 0, 0)
                lootTexts[n] = txt
            end
            txt.Visible = true
            txt.Color = Color3.fromRGB(255, 210, 90)
            txt.Text = cand[i].name .. "  [" .. math.floor(cand[i].d) .. " studs]"
            txt.Position = Vector2.new(cand[i].x, cand[i].y)
        end
    end
    for i = n + 1, #lootTexts do lootTexts[i].Visible = false end
end

-- ====================== TARGETS ======================
local npcChars = {}
local function refreshNpcs()
    local list = {}
    pcall(function()
        for _, m in ipairs(Workspace:GetChildren()) do
            if m:IsA("Model") and m ~= LP.Character and Players:GetPlayerFromCharacter(m) == nil then
                if m:FindFirstChildOfClass("Humanoid") then
                    list[#list + 1] = m
                end
            end
        end
    end)
    npcChars = list
end

local rayParams = RaycastParams.new()
local filterOK = pcall(function() rayParams.FilterType = Enum.RaycastFilterType.Exclude end)
if not filterOK then pcall(function() rayParams.FilterType = Enum.RaycastFilterType.Blacklist end) end

local internalRay = false

local function passFilters(t)
    local hum = t.hum
    if hum.Health <= 0 then return false end
    if C.aliveCheck and hum.Health <= 0 then return false end
    if C.teamCheck and t.plr and LP.Team and t.plr.Team and t.plr.Team == LP.Team then return false end
    if not C.targetCars and hum.SeatPart then return false end
    if C.ignoreDowned then
        local ps = false
        pcall(function() ps = hum.PlatformStand == true end)
        if ps then return false end
    end
    return true
end

local function getTargets()
    local list = {}
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LP and p.Character then
            local ch = p.Character
            local hum = ch:FindFirstChildOfClass("Humanoid")
            if hum then list[#list + 1] = { ch = ch, hum = hum, plr = p } end
        end
    end
    if C.targetNpcs then
        for _, ch in ipairs(npcChars) do
            local hum = ch:FindFirstChildOfClass("Humanoid")
            if hum then list[#list + 1] = { ch = ch, hum = hum, plr = nil } end
        end
    end
    return list
end

local function wallBlocked(from, to, t)
    local lpChar = LP.Character
    rayParams.FilterDescendantsInstances = { t.ch, lpChar }
    internalRay = true
    local ok, res = pcall(function() return Workspace:Raycast(from, to - from, rayParams) end)
    internalRay = false
    return ok and res ~= nil
end

local function findTarget(boneName, fovPx, useFov)
    local cam = Workspace.CurrentCamera
    if not cam then return nil end
    local vp = cam.ViewportSize
    local cx, cy = vp.X / 2, vp.Y / 2
    local best, bd, bpos = nil, math.huge, nil
    for _, t in ipairs(getTargets()) do
        if passFilters(t) then
            local bp = t.ch:FindFirstChild(boneName, true)
            if not bp then bp = t.ch:FindFirstChild("Head", true) end
            if bp and bp:IsA("BasePart") then
                local sp, on = cam:WorldToViewportPoint(bp.Position)
                if on and sp.Z > 0 then
                    local d2 = (Vector2.new(sp.X, sp.Y) - Vector2.new(cx, cy)).Magnitude
                    if (not useFov) or d2 <= fovPx then
                        if d2 < bd then
                            local blocked = false
                            if C.wallCheck then
                                blocked = wallBlocked(cam.CFrame.Position, bp.Position, t)
                            end
                            if not blocked then best, bd, bpos = t, d2, bp.Position end
                        end
                    end
                end
            end
        end
    end
    return best, bpos
end

-- ====================== SILENT AIM HOOK ======================
local silentPos = nil
local hookOK = false
do
    if type(hookmetamethod) == "function" and type(newcclosure) == "function" and type(getnamecallmethod) == "function" then
        hookOK = pcall(function()
            local old
            old = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
                local m = getnamecallmethod()
                if silentPos and not internalRay and (m == "Raycast" or m == "FindPartOnRay" or m == "FindPartOnRayWithIgnoreList" or m == "FindPartOnRayWithWhitelist") then
                    local args = table.pack(...)
                    if m == "Raycast" or m == "FindPartOnRay" then
                        local o, d = args[1], args[2]
                        if typeof(o) == "Vector3" and typeof(d) == "Vector3" then
                            local nd = silentPos - o
                            if nd.Magnitude > 0.1 then
                                args[2] = nd.Unit * d.Magnitude
                                return old(self, table.unpack(args, 1, args.n))
                            end
                        end
                    else
                        local ray = args[1]
                        if typeof(ray) == "Ray" then
                            local nd = silentPos - ray.Origin
                            if nd.Magnitude > 0.1 then
                                args[1] = Ray.new(ray.Origin, nd.Unit * ray.Direction.Magnitude)
                                return old(self, table.unpack(args, 1, args.n))
                            end
                        end
                    end
                end
                return old(self, ...)
            end))
        end)
    end
end

-- ====================== LIGHTING ======================
local origLight = {
    brightness = Lighting.Brightness,
    clock = Lighting.ClockTime,
    ambient = Lighting.Ambient,
    outdoor = Lighting.OutdoorAmbient,
    fogEnd = Lighting.FogEnd,
    fogStart = Lighting.FogStart,
    fogColor = Lighting.FogColor,
    shadows = Lighting.GlobalShadows,
    fx = {},
}
do
    for _, d in ipairs(Lighting:GetChildren()) do
        if d:IsA("BlurEffect") or d:IsA("BloomEffect") or d:IsA("SunRaysEffect") or d:IsA("DepthOfFieldEffect") or d:IsA("ColorCorrectionEffect") then
            origLight.fx[#origLight.fx + 1] = { obj = d, enabled = d.Enabled }
        end
    end
end

local function applyWorld()
    pcall(function()
        if C.fullbright then
            Lighting.Brightness = 2
        elseif tonumber(C.brightness) ~= DEFAULTS.brightness then
            Lighting.Brightness = tonumber(C.brightness) or 2
        else
            Lighting.Brightness = origLight.brightness
        end
        Lighting.ClockTime = C.customTime and (tonumber(C.clock) or 14) or origLight.clock
        Lighting.GlobalShadows = (not C.noShadows) and origLight.shadows
        if C.fullbright then
            Lighting.Ambient = Color3.new(1, 1, 1)
            Lighting.OutdoorAmbient = Color3.new(1, 1, 1)
        else
            Lighting.Ambient = origLight.ambient
            Lighting.OutdoorAmbient = origLight.outdoor
        end

        local fogActive = C.noFog or C.fogEdit or C.weather ~= 1
        if C.noFog then
            Lighting.FogEnd = 100000000
            Lighting.FogStart = 0
        elseif fogActive then
            local density = tonumber(C.fogDensity) or 0.15
            if C.weather == 2 then density = 0.005 elseif C.weather == 3 then density = 0.6 end
            local fe = math.clamp(30 / math.max(density, 0.005), 10, 100000000)
            Lighting.FogEnd = fe
            Lighting.FogStart = fe * 0.3
            Lighting.FogColor = origLight.fogColor:Lerp(Color3.fromRGB(215, 222, 230), math.clamp(tonumber(C.fogHaze) or 0, 0, 1))
        else
            Lighting.FogEnd = origLight.fogEnd
            Lighting.FogStart = origLight.fogStart
            Lighting.FogColor = origLight.fogColor
        end

        if not C.fullbright then
            if C.skybox == 2 then
                Lighting.Ambient = Lighting.Ambient:Lerp(Color3.fromRGB(255, 170, 110), 0.4)
            elseif C.skybox == 3 then
                Lighting.Ambient = Lighting.Ambient:Lerp(Color3.fromRGB(30, 40, 90), 0.6)
            end
        end

        for _, f in ipairs(origLight.fx) do
            local o = f.obj
            if o and o.Parent then
                local dis = (o:IsA("BlurEffect") and C.noDeathBlur)
                    or (o:IsA("BloomEffect") and C.noBloom)
                    or (o:IsA("SunRaysEffect") and C.noSunRays)
                    or (o:IsA("DepthOfFieldEffect") and C.noDof)
                    or (o:IsA("ColorCorrectionEffect") and C.noColorCorr)
                o.Enabled = f.enabled and not dis
            end
        end
    end)
end

-- ====================== PROMPTS / AURA / FARM ======================
local prompts = {}
local lastPromptFire = 0
local auraTargetPos = nil

local function scanPrompts()
    local list = {}
    local ok = pcall(function()
        for _, d in ipairs(Workspace:GetDescendants()) do
            if d:IsA("ProximityPrompt") then
                list[#list + 1] = d
            end
        end
    end)
    if ok then prompts = list end
end

local function promptPos(p)
    local par = p.Parent
    if not par then return nil end
    local part = par:IsA("BasePart") and par or par:FindFirstChildWhichIsA("BasePart", true)
    return part and part.Position or nil
end

local function allowPrompt(p)
    local par = p.Parent
    if not par then return false end
    local ok, res = pcall(function()
        local nm = string.lower(par.Name)
        if not C.includeSafes and (string.find(nm, "safe", 1, true) or string.find(nm, "crate", 1, true) or string.find(nm, "register", 1, true)) then return false end
        if not C.includeDeathBags and (string.find(nm, "bag", 1, true) or string.find(nm, "death", 1, true)) then return false end
        if C.highValueOnly then
            local v = par:GetAttribute("Value") or par:GetAttribute("Price") or par:GetAttribute("Worth")
            if type(v) == "number" and v < (tonumber(C.auraMin) or 0) then return false end
        end
        return true
    end)
    return ok and res == true
end

local function firePrompt(p)
    if not (p and p.Parent and p.Enabled) then return end
    pcall(function()
        if C.instaLoot or C.fastBatch or C.fastPrompt then p.HoldDuration = 0 end
    end)
    local ok = false
    if type(fireproximityprompt) == "function" then
        ok = pcall(fireproximityprompt, p)
    end
    if not ok then
        pcall(function() p:InputHoldBegin() end)
        task.delay(0.08, function()
            pcall(function() p:InputHoldEnd() end)
        end)
    end
end

local function actionSurfaceUp()
    local hrp = getHRP()
    if not hrp then return end
    local params = RaycastParams.new()
    pcall(function() params.FilterType = Enum.RaycastFilterType.Exclude end)
    if params.FilterType == nil or tostring(params.FilterType) == "" then
        pcall(function() params.FilterType = Enum.RaycastFilterType.Blacklist end)
    end
    params.FilterDescendantsInstances = { LP.Character }
    local ok, hit = pcall(function() return Workspace:Raycast(hrp.Position, Vector3.new(0, 600, 0), params) end)
    local newY = hrp.Position.Y + 15
    if ok and hit then newY = hit.Position.Y - 4 end
    hrp.CFrame = hrp.CFrame + Vector3.new(0, newY - hrp.Position.Y, 0)
end

local function actionDiveDown()
    local hrp = getHRP()
    if not hrp then return end
    hrp.CFrame = hrp.CFrame + Vector3.new(0, -10, 0)
end

-- ====================== UI ======================
local COL = {
    bg = Color3.fromRGB(12, 10, 18),
    bar = Color3.fromRGB(15, 12, 22),
    card = Color3.fromRGB(23, 19, 31),
    stroke = Color3.fromRGB(36, 30, 52),
    text = Color3.fromRGB(240, 236, 248),
    muted = Color3.fromRGB(139, 133, 156),
    blue = Color3.fromRGB(139, 92, 246),
    chip = Color3.fromRGB(15, 12, 24),
    off = Color3.fromRGB(42, 37, 54),
    green = Color3.fromRGB(61, 220, 132),
    red = Color3.fromRGB(239, 90, 90),
    grid = Color3.fromRGB(20, 16, 30),
}
local WHITE = Color3.fromRGB(255, 255, 255)

local function N(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props) do o[k] = v end
    if parent then o.Parent = parent end
    return o
end

local function corner(o, r)
    return N("UICorner", { CornerRadius = UDim.new(0, r) }, o)
end

local W, H = 600, 380
local curTab = "visuals"

local root, logoBtn, uiScale, hdrBindText, pagesRef, navRef
local buildConns = {}

local function refreshVis()
    if root then
        root.Visible = (not collapsed) and menuShown
    end
    if logoBtn then
        logoBtn.Visible = collapsed and menuShown
    end
end

local function setCollapsed(v)
    collapsed = v and true or false
    refreshVis()
end

local function unload()
    if unloaded then return end
    unloaded = true
    save(true)
    for _, e in ipairs(espPool) do pcall(hideEsp, e) end
    for _, t in ipairs(lootTexts) do pcall(function() t.Visible = false end) end
    if fovSilentC then pcall(function() fovSilentC.Visible = false end) end
    if fovAimC then pcall(function() fovAimC.Visible = false end) end
    if root then root:Destroy() end
    if logoBtn then logoBtn:Destroy() end
end

local function rebuildUI()
    for _, c in ipairs(buildConns) do pcall(function() c:Disconnect() end) end
    buildConns = {}
    for k in pairs(statusSet) do statusSet[k] = nil end
    for k in pairs(captures) do captures[k] = nil end
    for k in pairs(lastStatus) do lastStatus[k] = nil end
    if root then root:Destroy(); root = nil end
    if logoBtn then logoBtn:Destroy(); logoBtn = nil end
    if not unloaded then
        -- buildUI is defined below as a local forward
    end
    return
end

local function buildUI()
    if root then root:Destroy() end
    if logoBtn then logoBtn:Destroy() end
    for k in pairs(statusSet) do statusSet[k] = nil end
    for k in pairs(captures) do captures[k] = nil end
    for k in pairs(lastStatus) do lastStatus[k] = nil end
    for k in pairs(toggleRefs) do toggleRefs[k] = nil end

    local cam = Workspace.CurrentCamera
    local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
    local pos = rootPos or UDim2.fromOffset(vp.X * 0.55 - W / 2, vp.Y * 0.5 - H / 2)
    rootPos = pos

    root = N("Frame", {
        Name = "RobRushHub",
        Size = UDim2.fromOffset(W, H),
        Position = pos,
        BackgroundColor3 = COL.bg,
        BorderSizePixel = 0,
        ClipsDescendants = true,
    }, PARENT)
    corner(root, 12)
    N("UIStroke", { Color = COL.stroke, Thickness = 1, Transparency = 0.2 }, root)
    uiScale = N("UIScale", { Scale = C.scale }, root)

    pagesRef = {}
    navRef = {}

    -- subtle background grid
    do
        local g = N("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, root)
        for xi = 28, W - 1, 28 do
            N("Frame", { Position = UDim2.fromOffset(xi, 0), Size = UDim2.new(0, 1, 1, 0), BackgroundColor3 = COL.grid, BorderSizePixel = 0 }, g)
        end
        for yi = 28, H - 1, 28 do
            N("Frame", { Position = UDim2.fromOffset(0, yi), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = COL.grid, BorderSizePixel = 0 }, g)
        end
    end
    root.BackgroundTransparency = 0.04

    -- avatar + name (top-left)
    local head = N("Frame", { Position = UDim2.fromOffset(14, 13), Size = UDim2.fromOffset(40, 40), BackgroundColor3 = COL.card, BorderSizePixel = 0 }, root)
    corner(head, 10)
    local headImg = N("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Crop, Image = "" }, head)
    corner(headImg, 10)
    pcall(function()
        local thumb = Players:GetUserThumbnailAsync(LP.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size48x48)
        if thumb then headImg.Image = thumb end
    end)
    local statusDot = N("Frame", { Position = UDim2.fromOffset(33, 44), Size = UDim2.fromOffset(10, 10), BackgroundColor3 = COL.green, BorderSizePixel = 0 }, head)
    corner(statusDot, 5)
    N("TextLabel", {
        Position = UDim2.fromOffset(64, 16), Size = UDim2.fromOffset(96, 12), BackgroundTransparency = 1,
        Font = Enum.Font.Gotham, TextSize = 10, Text = T("Welcome back"), TextColor3 = COL.muted,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, root)
    N("TextLabel", {
        Position = UDim2.fromOffset(64, 29), Size = UDim2.fromOffset(92, 18), BackgroundTransparency = 1,
        Font = Enum.Font.GothamBold, TextSize = 13, Text = LP.DisplayName, TextColor3 = COL.text,
        TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
    }, root)

    -- telegram pill (top-right)
    local tg = N("TextButton", {
        AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 14),
        Size = UDim2.fromOffset(98, 28), BackgroundColor3 = COL.card, BorderSizePixel = 0,
        Text = "", AutoButtonColor = false,
    }, root)
    corner(tg, 14)
    N("UIStroke", { Color = COL.stroke, Thickness = 1, Transparency = 0.2 }, tg)
    local tgDot = N("Frame", { Position = UDim2.fromOffset(12, 11), Size = UDim2.fromOffset(6, 6), BackgroundColor3 = COL.blue, BorderSizePixel = 0 }, tg)
    corner(tgDot, 3)
    local tgLabel = N("TextLabel", {
        Position = UDim2.fromOffset(24, 0), Size = UDim2.new(1, -26, 1, 0), BackgroundTransparency = 1,
        Font = Enum.Font.GothamSemibold, TextSize = 12, Text = "Telegram", TextColor3 = COL.text,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, tg)
    tg.MouseButton1Click:Connect(function()
        pcall(function()
            if type(setclipboard) == "function" then setclipboard("t.me/wzeqq") end
        end)
        tgLabel.Text = T("Copied")
        task.delay(1.2, function()
            pcall(function() tgLabel.Text = "Telegram" end)
        end)
    end)

    -- drag handle over the avatar block
    do
        local draghandle = N("Frame", { Position = UDim2.fromOffset(0, 0), Size = UDim2.fromOffset(158, 66), BackgroundTransparency = 1, Active = true }, root)
        local dragging, off = false, Vector2.new()
        draghandle.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                dragging = true
                off = Vector2.new(input.Position.X, input.Position.Y) - Vector2.new(root.AbsolutePosition.X, root.AbsolutePosition.Y)
            end
        end)
        table.insert(buildConns, UserInputService.InputChanged:Connect(function(input)
            if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
                root.Position = UDim2.fromOffset(input.Position.X - off.X, input.Position.Y - off.Y)
                rootPos = root.Position
            end
        end))
        table.insert(buildConns, UserInputService.InputEnded:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                dragging = false
            end
        end))
    end

    -- ---------- sidebar ----------
    local side = N("Frame", { Position = UDim2.fromOffset(0, 66), Size = UDim2.new(0, 158, 1, -86), BackgroundTransparency = 1 }, root)
    N("TextLabel", {
        Position = UDim2.new(0, 16, 1, -18), Size = UDim2.fromOffset(130, 12), BackgroundTransparency = 1,
        Font = Enum.Font.Gotham, TextSize = 10, Text = "v2.0 | Compact", TextColor3 = COL.muted,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, side)

    local TABS = {
        { id = "visuals", name = "Visuals" },
        { id = "aim", name = "Aim" },
        { id = "rage", name = "Rage" },
        { id = "settings", name = "Settings" },
    }
    local TAB_TITLES = {}
    for i, tb in ipairs(TABS) do
        TAB_TITLES[tb.id] = tb.name
        local item = N("TextButton", {
            Position = UDim2.fromOffset(8, (i - 1) * 38),
            Size = UDim2.fromOffset(142, 32),
            BackgroundColor3 = COL.card,
            BackgroundTransparency = 1,
            Text = "",
            AutoButtonColor = false,
        }, side)
        corner(item, 8)
        local tbar = N("Frame", { Position = UDim2.fromOffset(-8, 8), Size = UDim2.fromOffset(3, 16), BackgroundColor3 = COL.blue, BorderSizePixel = 0, Visible = false }, item)
        corner(tbar, 2)
        local lbl = N("TextLabel", {
            Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -18, 1, 0), BackgroundTransparency = 1,
            Font = Enum.Font.Gotham, TextSize = 13, Text = T(tb.name), TextColor3 = COL.muted,
            TextXAlignment = Enum.TextXAlignment.Left,
        }, item)
        navRef[tb.id] = { item = item, bar = tbar, label = lbl }
    end

    -- ---------- content ----------
    local pageTitle = N("TextLabel", {
        Position = UDim2.fromOffset(172, 17), Size = UDim2.fromOffset(240, 24), BackgroundTransparency = 1,
        Font = Enum.Font.GothamBold, TextSize = 17, Text = "", TextColor3 = COL.text,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, root)
    local content = N("Frame", { Position = UDim2.fromOffset(170, 52), Size = UDim2.new(1, -184, 1, -64), BackgroundTransparency = 1 }, root)

    local orders = {}
    local function order(sc)
        orders[sc] = (orders[sc] or 0) + 1
        return orders[sc]
    end

    local pages = pagesRef

    local function makePage(id)
        local p = N("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false }, content)
        local sc = N("ScrollingFrame", {
            Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0,
            ScrollBarThickness = 3, ScrollBarImageColor3 = COL.blue, ScrollBarImageTransparency = 0.35,
            AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y,
            CanvasSize = UDim2.new(0, 0, 0, 0),
        }, p)
        N("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 5) }, sc)
        pages[id] = p
        return sc
    end

    local function card(sc, h)
        local f = N("Frame", { Size = UDim2.new(1, -8, 0, h), BackgroundColor3 = COL.card, BorderSizePixel = 0, LayoutOrder = order(sc) }, sc)
        corner(f, 6)
        N("UIStroke", { Color = COL.stroke, Thickness = 1, Transparency = 0.25 }, f)
        return f
    end

    local function rowLabel(f, text, rightPad)
        return N("TextLabel", {
            Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -(rightPad or 150), 1, 0), BackgroundTransparency = 1,
            Font = Enum.Font.Gotham, TextSize = 12, Text = text, TextColor3 = COL.text,
            TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
        }, f)
    end

    local function section(sc, key)
        local f = N("Frame", { Size = UDim2.new(1, -8, 0, 22), BackgroundTransparency = 1, LayoutOrder = order(sc) }, sc)
        N("TextLabel", {
            Position = UDim2.fromOffset(3, 6), Size = UDim2.new(1, -6, 0, 14), BackgroundTransparency = 1,
            Font = Enum.Font.GothamBold, TextSize = 10, Text = T(key), TextColor3 = COL.blue,
            TextXAlignment = Enum.TextXAlignment.Left,
        }, f)
        return f
    end

    local function wToggle(sc, key, labelKey, cb)
        local f = card(sc, 34)
        rowLabel(f, T(labelKey), 96)
        local sw = N("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(34, 18), BackgroundColor3 = COL.off, BorderSizePixel = 0 }, f)
        corner(sw, 9)
        local knob = N("Frame", { Size = UDim2.fromOffset(14, 14), Position = UDim2.new(0, 2, 0.5, -7), BackgroundColor3 = WHITE, BorderSizePixel = 0 }, sw)
        corner(knob, 7)
        local on = C[key] == true
        local function paint(anim)
            local ti = TweenInfo.new(anim and 0.12 or 0)
            TweenService:Create(sw, ti, { BackgroundColor3 = on and COL.blue or COL.off }):Play()
            TweenService:Create(knob, ti, { Position = on and UDim2.new(1, -16, 0.5, -7) or UDim2.new(0, 2, 0.5, -7) }):Play()
        end
        paint(false)
        local btn = N("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false }, f)
        btn.MouseButton1Click:Connect(function()
            on = not on
            C[key] = on
            paint(true)
            save()
            if cb then pcall(cb) end
        end)

        -- bind chip: click, press a key -> that key toggles this feature (Backspace clears)
        local chip = N("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -48, 0.5, 0), Size = UDim2.fromOffset(36, 18), BackgroundColor3 = COL.chip, BorderSizePixel = 0, Text = "", AutoButtonColor = false }, f)
        corner(chip, 4)
        N("UIStroke", { Color = COL.stroke, Thickness = 1, Transparency = 0.25 }, chip)
        local clbl = N("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = Enum.Font.GothamSemibold, TextSize = 9, Text = "", TextColor3 = COL.blue, TextXAlignment = Enum.TextXAlignment.Center }, chip)
        local function paintBind()
            local bk = C.binds[key]
            clbl.Text = bk and shortKey(bk) or "-"
            clbl.TextColor3 = bk and COL.blue or COL.muted
        end
        paintBind()
        chip.MouseButton1Click:Connect(function()
            bindCapture = key
            clbl.Text = "..."
        end)

        toggleRefs[key] = {
            sync = function()
                on = C[key] == true
                paint(true)
            end,
            repaintBind = paintBind,
            cb = cb,
        }
        return f
    end

    local function fmtVal(fmt, v)
        if fmt == "%d" then return tostring(math.floor(v + 0.5)) end
        return string.format(fmt, v)
    end

    local function wSlider(sc, key, labelKey, minv, maxv, step, fmt, cb)
        local f = card(sc, 46)
        N("TextLabel", {
            Position = UDim2.fromOffset(10, 7), Size = UDim2.new(1, -80, 0, 14), BackgroundTransparency = 1,
            Font = Enum.Font.Gotham, TextSize = 12, Text = T(labelKey), TextColor3 = COL.text,
            TextXAlignment = Enum.TextXAlignment.Left,
        }, f)
        local val = N("TextLabel", {
            AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 7), Size = UDim2.fromOffset(70, 14), BackgroundTransparency = 1,
            Font = Enum.Font.GothamBold, TextSize = 11, Text = "", TextColor3 = COL.blue,
            TextXAlignment = Enum.TextXAlignment.Right,
        }, f)
        local bbg = N("Frame", { Position = UDim2.fromOffset(10, 29), Size = UDim2.new(1, -22, 0, 4), BackgroundColor3 = Color3.fromRGB(44, 52, 68), BorderSizePixel = 0 }, f)
        corner(bbg, 2)
        local fill = N("Frame", { Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = COL.blue, BorderSizePixel = 0 }, bbg)
        corner(fill, 2)

        local t = math.clamp(tonumber(C[key]) or minv, minv, maxv)
        local function paint()
            local alpha = (maxv > minv) and ((t - minv) / (maxv - minv)) or 0
            fill.Size = UDim2.new(alpha, 0, 1, 0)
            val.Text = fmtVal(fmt, t)
        end
        paint()

        local hit = N("TextButton", { Position = UDim2.fromOffset(4, 20), Size = UDim2.new(1, -8, 0, 22), BackgroundTransparency = 1, Text = "" }, f)
        local dragging = false
        hit.MouseButton1Down:Connect(function() dragging = true end)
        table.insert(buildConns, UserInputService.InputChanged:Connect(function(input)
            if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
                local rel = (input.Position.X - bbg.AbsolutePosition.X) / bbg.AbsoluteSize.X
                rel = math.clamp(rel, 0, 1)
                local v = minv + (maxv - minv) * rel
                if step and step > 0 then v = math.floor(v / step + 0.5) * step end
                t = math.clamp(v, minv, maxv)
                C[key] = t
                paint()
                if cb then pcall(cb) end
                save()
            end
        end))
        table.insert(buildConns, UserInputService.InputEnded:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragging = false end
        end))
        return f
    end

    local function wCycler(sc, key, labelKey, opts, cb)
        local f = card(sc, 34)
        rowLabel(f, T(labelKey), 170)
        local chip = N("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(150, 20), BackgroundColor3 = COL.chip, BorderSizePixel = 0 }, f)
        corner(chip, 5)
        N("UIStroke", { Color = COL.stroke, Thickness = 1, Transparency = 0.25 }, chip)
        local lbl = N("TextLabel", {
            Size = UDim2.new(1, -8, 1, 0), Position = UDim2.fromOffset(4, 0), BackgroundTransparency = 1,
            Font = Enum.Font.GothamSemibold, TextSize = 11, Text = "", TextColor3 = COL.blue,
            TextXAlignment = Enum.TextXAlignment.Right, TextTruncate = Enum.TextTruncate.AtEnd,
        }, chip)
        local idx = math.clamp(math.floor(tonumber(C[key]) or 1), 1, #opts)
        local function paint()
            lbl.Text = T(opts[idx])
        end
        paint()
        local btn = N("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false }, f)
        btn.MouseButton1Click:Connect(function()
            idx = idx % #opts + 1
            C[key] = idx
            paint()
            save()
            if cb then pcall(cb) end
        end)
        return { set = function(i) idx = i; paint() end }
    end

    local function wKeybind(sc, key, labelKey, cb)
        local f = card(sc, 34)
        rowLabel(f, T(labelKey), 130)
        local chip = N("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(110, 20), BackgroundColor3 = COL.chip, BorderSizePixel = 0 }, f)
        corner(chip, 5)
        N("UIStroke", { Color = COL.stroke, Thickness = 1, Transparency = 0.25 }, chip)
        local lbl = N("TextLabel", {
            Size = UDim2.new(1, -8, 1, 0), Position = UDim2.fromOffset(4, 0), BackgroundTransparency = 1,
            Font = Enum.Font.GothamSemibold, TextSize = 11, Text = "", TextColor3 = COL.blue,
            TextXAlignment = Enum.TextXAlignment.Right,
        }, chip)
        local function paint() lbl.Text = fullKey(C[key]) end
        paint()
        captures[key] = function()
            paint()
            if cb then pcall(cb) end
        end
        local btn = N("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false }, f)
        btn.MouseButton1Click:Connect(function()
            captureField = key
            lbl.Text = "..."
        end)
        return f
    end

    local function wButton(sc, labelKey, btnKey, fn, danger)
        local f = card(sc, 34)
        rowLabel(f, T(labelKey), 120)
        local b = N("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(94, 20), BackgroundColor3 = danger and COL.red or COL.blue, BorderSizePixel = 0, Text = "", AutoButtonColor = false }, f)
        corner(b, 5)
        N("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 11, Text = T(btnKey), TextColor3 = WHITE }, b)
        b.MouseButton1Click:Connect(function()
            if fn then pcall(fn) end
        end)
        return f
    end

    local function wStatus(sc, id, word)
        local f = card(sc, 30)
        local d = N("Frame", { Position = UDim2.fromOffset(11, 12), Size = UDim2.fromOffset(6, 6), BackgroundColor3 = COL.green, BorderSizePixel = 0 }, f)
        corner(d, 3)
        local lbl = N("TextLabel", {
            Position = UDim2.fromOffset(23, 0), Size = UDim2.new(1, -30, 1, 0), BackgroundTransparency = 1,
            Font = Enum.Font.GothamSemibold, TextSize = 11, Text = T("Status") .. ": " .. T(word), TextColor3 = COL.blue,
            TextXAlignment = Enum.TextXAlignment.Left,
        }, f)
        statusSet[id] = function(w) lbl.Text = T("Status") .. ": " .. T(w) end
        return f
    end

    local function wInput(sc, labelKey, initial, changed)
        local f = card(sc, 34)
        rowLabel(f, T(labelKey), 130)
        local box = N("TextBox", {
            AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(120, 20),
            BackgroundColor3 = COL.chip, BorderSizePixel = 0, Font = Enum.Font.GothamSemibold, TextSize = 11,
            Text = initial or "", PlaceholderText = "name...", PlaceholderColor3 = COL.muted,
            TextColor3 = COL.blue, TextXAlignment = Enum.TextXAlignment.Center, ClearTextOnFocus = false,
        }, f)
        corner(box, 5)
        N("UIStroke", { Color = COL.stroke, Thickness = 1, Transparency = 0.25 }, box)
        box:GetPropertyChangedSignal("Text"):Connect(function()
            if changed then pcall(changed, box.Text) end
        end)
        return box
    end

    local function doRebuild()
        task.defer(rebuildUI)
    end

    -- ===== VISUALS =====
    local sc = makePage("visuals")
    section(sc, "PLAYER ESP")
    wToggle(sc, "esp", "ESP")
    wToggle(sc, "espBoxes", "Box")
    wToggle(sc, "espBoxFill", "Box fill")
    wToggle(sc, "colorRole", "Color Role")
    wToggle(sc, "espHealth", "Health & Armor")
    wToggle(sc, "espDist", "Distance")
    wSlider(sc, "espMax", "ESP Max Distance", 100, 3000, 10, "%d")
    section(sc, "VALUABLE LOOT ESP")
    wToggle(sc, "lootEsp", "Top Value Item Locator")
    wToggle(sc, "top5", "Show Top 5 Items")
    wToggle(sc, "includeCargo", "Include Cargo & Bags")
    wSlider(sc, "lootEspMin", "ESP Min Value ($)", 0, 100000, 10, "%d")
    section(sc, "WORLD & LIGHTING")
    wToggle(sc, "fullbright", "Fullbright", applyWorld)
    wToggle(sc, "customTime", "Custom Time", applyWorld)
    wSlider(sc, "clock", "Clock Time", 0, 24, 0.5, "%.1f", applyWorld)
    wSlider(sc, "brightness", "Brightness", 0, 4, 0.1, "%.1f", applyWorld)
    wToggle(sc, "noShadows", "Disable Shadows", applyWorld)
    wToggle(sc, "noFog", "No Fog / Clear Air", applyWorld)
    local function fogEdited()
        C.fogEdit = true
        applyWorld()
    end
    wSlider(sc, "fogDensity", "Fog Density", 0, 1, 0.01, "%.2f", fogEdited)
    wSlider(sc, "fogHaze", "Fog Haze", 0, 1, 0.01, "%.2f", fogEdited)
    wCycler(sc, "weather", "Weather Preset", OPTS.weather, applyWorld)
    wCycler(sc, "skybox", "Skybox Preset", OPTS.skybox, applyWorld)
    wToggle(sc, "noDeathBlur", "Disable Death Blur", applyWorld)
    wToggle(sc, "noBloom", "Disable Bloom", applyWorld)
    wToggle(sc, "noSunRays", "Disable SunRays", applyWorld)
    wToggle(sc, "noDof", "Disable DepthOfField", applyWorld)
    wToggle(sc, "noColorCorr", "Disable ColorCorrection", applyWorld)

    -- ===== AIM =====
    sc = makePage("aim")
    section(sc, "SILENT AIM")
    wToggle(sc, "silent", "Silent Aim Enabled")
    wToggle(sc, "autoShoot", "Auto Shoot")
    wToggle(sc, "silentFovLimit", "Use FOV Limit")
    wToggle(sc, "silentFovCircle", "Draw FOV Circle")
    wSlider(sc, "silentFov", "Silent FOV Radius", 20, 400, 1, "%d")
    wCycler(sc, "targetBone", "Target Bone", OPTS.bones)
    wSlider(sc, "hitChance", "Hit Chance (%)", 1, 100, 1, "%d")
    wToggle(sc, "targetNpcs", "Target NPCs")
    section(sc, "CAMERA AIMBOT")
    wToggle(sc, "aimbot", "Aimbot Enabled")
    wKeybind(sc, "holdKey", "Hold Key")
    wToggle(sc, "aimFovLimit", "Use FOV Limit")
    wToggle(sc, "aimFovCircle", "Draw FOV Circle")
    wSlider(sc, "aimFov", "Aimbot FOV Radius", 20, 500, 1, "%d")
    wSlider(sc, "smoothness", "Smoothness", 0.05, 2, 0.01, "%.2f")
    wCycler(sc, "aimBone", "Aimbot Bone", OPTS.bones)
    section(sc, "TARGET FILTERS")
    wToggle(sc, "teamCheck", "Team Check")
    wToggle(sc, "wallCheck", "Wall Check")
    wToggle(sc, "aliveCheck", "Alive Check")
    wToggle(sc, "ignoreDowned", "Ignore Downed / Arrested")
    wToggle(sc, "targetCars", "Target Players in Cars")

    -- ===== RAGE =====
    sc = makePage("rage")
    section(sc, "WEAPON MODS")
    wToggle(sc, "noRecoil", "No Recoil")
    wToggle(sc, "noSpread", "No Spread")
    wToggle(sc, "noSway", "No Sway")
    wToggle(sc, "instantEquip", "Instant Equip")
    wToggle(sc, "fireRateBoost", "Fire Rate Boost")
    wSlider(sc, "fireRateMult", "Fire Rate Mult", 0.5, 5, 0.05, "%.2f")
    wToggle(sc, "punchBoost", "Punch Speed Boost")
    wSlider(sc, "punchMult", "Punch Speed Mult", 0.5, 10, 0.1, "%.1f")
    section(sc, "LOOT AURA")
    wStatus(sc, "loot", "Idle")
    wToggle(sc, "lootAura", "Auto Loot Aura")
    wToggle(sc, "instaLoot", "Insta Loot (0s Items)")
    wToggle(sc, "autoHoldE", "Auto-Hold on Tap [E]")
    wToggle(sc, "containerAuto", "Container Auto-Take")
    wToggle(sc, "fastBatch", "Fast Batch / No Delay")
    wToggle(sc, "highValueOnly", "High-Value Only")
    wSlider(sc, "auraMin", "Aura Min Value ($)", 0, 100000, 10, "%d")
    wSlider(sc, "auraRadius", "Aura Radius (studs)", 1, 60, 1, "%d")
    wToggle(sc, "includeSafes", "Include Safes & Crates")
    wToggle(sc, "includeDeathBags", "Include DeathBags")
    section(sc, "AUTO FARM")
    wStatus(sc, "farm", "Idle")
    wToggle(sc, "farm", "Auto Farm Enabled")
    wCycler(sc, "farmMode", "Farm Mode", OPTS.farmMode)
    wCycler(sc, "navigation", "Navigation", OPTS.navigation)
    wSlider(sc, "farmSpeed", "Farm Glide Speed", 4, 60, 1, "%d")
    wToggle(sc, "autoMask", "Auto Mask (Criminal)")
    wToggle(sc, "autoSell", "Auto Sell When Full")
    wToggle(sc, "keepTools", "Keep Tools & Keys")
    wToggle(sc, "autoDoors", "Auto Open Doors")
    wToggle(sc, "fastPrompt", "Fast Prompt Trigger")
    wToggle(sc, "avoidPolice", "Avoid Police Nearby")
    wSlider(sc, "policeRadius", "Police Avoid Radius", 5, 200, 1, "%d")
    wSlider(sc, "farmMin", "Farm Min Value ($)", 0, 100000, 10, "%d")
    section(sc, "COLLISION & PHASE")
    wStatus(sc, "move", "Ready")
    wToggle(sc, "noclip", "Noclip [N]")
    wCycler(sc, "noclipMode", "Noclip Mode", OPTS.noclipMode)
    wSlider(sc, "glide", "Glide Speed (st/s)", 4, 60, 1, "%d")
    wSlider(sc, "vSpeed", "Vertical Speed (st/s)", 1, 40, 1, "%d")
    wToggle(sc, "hover", "Mid-Air Hover")
    wToggle(sc, "autoOpenDoors", "Auto Open Unlocked Doors")
    wToggle(sc, "serverGuard", "Server Hold Guard")
    wKeybind(sc, "noclipKey", "Noclip Keybind")
    section(sc, "QUICK VERTICAL MOVE")
    wButton(sc, "Surface Up to Floor [H]", "Surface Up", actionSurfaceUp)
    wButton(sc, "Dive Down (-10 studs)", "Dive Down", actionDiveDown)

    -- ===== SETTINGS =====
    sc = makePage("settings")
    section(sc, "LANGUAGE")
    wCycler(sc, "langIdx", "Language", OPTS.lang, function()
        C.lang = (C.langIdx == 2) and "ru" or "en"
        save()
        doRebuild()
    end)
    section(sc, "MENU")
    wSlider(sc, "scale", "Menu Scale", 0.75, 1.35, 0.05, "%.2f", function()
        if uiScale then uiScale.Scale = C.scale end
    end)
    wKeybind(sc, "menuKey", "Menu Bind", function()
        if hdrBindText then hdrBindText.Text = shortKey(C.menuKey) end
    end)
    wButton(sc, "Collapse to Logo", "Collapse", function() setCollapsed(true) end)
    wButton(sc, "Unload Script", "Unload", function() unload() end, true)
    section(sc, "CONFIGS")
    wInput(sc, "Config Name", cfgName, function(v) cfgName = v end)
    wButton(sc, "Save Config", "Save", function() profileSave(cfgName) end)
    wButton(sc, "Load Config", "Load", function()
        if profileLoad(cfgName) then
            applyWorld()
            doRebuild()
        end
    end)
    wButton(sc, "Delete Config", "Delete", function() profileDelete(cfgName) end, true)

    -- ---------- tabs ----------
    local function showTab(id)
        curTab = id
        pageTitle.Text = T(TAB_TITLES[id] or "")
        for pid, p in pairs(pages) do p.Visible = (pid == id) end
        for tid, it in pairs(navRef) do
            local on = (tid == id)
            it.bar.Visible = on
            it.label.TextColor3 = on and COL.text or COL.muted
            it.label.Font = on and Enum.Font.GothamSemibold or Enum.Font.Gotham
            it.item.BackgroundTransparency = on and 0.3 or 1
        end
    end
    for tid, it in pairs(navRef) do
        it.item.MouseButton1Click:Connect(function() showTab(tid) end)
    end
    showTab(curTab)

    -- ---------- collapsed logo ----------
    local lpos = logoPos or UDim2.fromOffset(rootPos.X.Offset + 8, rootPos.Y.Offset + 8)
    logoBtn = N("TextButton", {
        Name = "RobRushLogo",
        Size = UDim2.fromOffset(44, 44),
        Position = lpos,
        BackgroundColor3 = COL.bg,
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
    }, PARENT)
    corner(logoBtn, 12)
    N("UIStroke", { Color = COL.stroke, Thickness = 1, Transparency = 0.1 }, logoBtn)
    local lin = N("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(32, 32), BackgroundTransparency = 1, Image = "", ScaleType = Enum.ScaleType.Crop }, logoBtn)
    corner(lin, 8)
    pcall(function()
        local thumb = Players:GetUserThumbnailAsync(LP.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size48x48)
        if thumb then lin.Image = thumb end
    end)
    local ldot = N("Frame", { Position = UDim2.fromOffset(31, 31), Size = UDim2.fromOffset(10, 10), BackgroundColor3 = COL.green, BorderSizePixel = 0 }, logoBtn)
    corner(ldot, 5)

    do
        local dragging, off, moved = false, Vector2.new(), false
        logoBtn.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                dragging = true
                moved = false
                off = Vector2.new(input.Position.X, input.Position.Y) - Vector2.new(logoBtn.AbsolutePosition.X, logoBtn.AbsolutePosition.Y)
            end
        end)
        table.insert(buildConns, UserInputService.InputChanged:Connect(function(input)
            if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
                local np = UDim2.fromOffset(input.Position.X - off.X, input.Position.Y - off.Y)
                if not moved then
                    local ax, ay = logoBtn.AbsolutePosition.X, logoBtn.AbsolutePosition.Y
                    if math.abs(input.Position.X - off.X - ax) > 4 or math.abs(input.Position.Y - off.Y - ay) > 4 then
                        moved = true
                    end
                end
                logoBtn.Position = np
                logoPos = np
            end
        end))
        table.insert(buildConns, UserInputService.InputEnded:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                if dragging and not moved then
                    setCollapsed(false)
                end
                dragging = false
            end
        end))
    end

    refreshVis()
end

-- fix rebuildUI ordering: rebuildUI needs buildUI; redefine
rebuildUI = function()
    for _, c in ipairs(buildConns) do pcall(function() c:Disconnect() end) end
    buildConns = {}
    buildUI()
end

-- ====================== GLOBAL INPUT ======================
UserInputService.InputBegan:Connect(function(input, gp)
    if input.KeyCode ~= Enum.KeyCode.Unknown then heldKeys[input.KeyCode.Name] = true end
    if bindCapture then
        local k = bindCapture
        if input.KeyCode == Enum.KeyCode.Backspace or input.KeyCode == Enum.KeyCode.Delete then
            C.binds[k] = nil
        else
            local nm = inputName(input)
            if nm then C.binds[k] = nm end
        end
        bindCapture = nil
        save()
        local ref = toggleRefs[k]
        if ref and ref.repaintBind then pcall(ref.repaintBind) end
        return
    end
    if captureField then
        local nm = inputName(input)
        if nm then
            local k = captureField
            C[k] = nm
            captureField = nil
            save()
            local f = captures[k]
            if f then pcall(f) end
        end
        return
    end
    if input.KeyCode ~= Enum.KeyCode.Unknown then
        local focused = nil
        pcall(function() focused = UserInputService:GetFocusedTextBox() end)
        if not focused then
            local kn = input.KeyCode.Name
            for feat, bkey in pairs(C.binds) do
                local ref = toggleRefs[feat]
                if bkey == kn and ref then
                    C[feat] = not (C[feat] == true)
                    save()
                    pcall(ref.sync)
                    if ref.cb then pcall(ref.cb) end
                end
            end
        end
    end
    if not gp and input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode.Name == tostring(C.menuKey) then
        menuShown = not menuShown
        refreshVis()
    end
end)
UserInputService.InputEnded:Connect(function(input)
    if input.KeyCode ~= Enum.KeyCode.Unknown then heldKeys[input.KeyCode.Name] = false end
end)

-- ====================== LOOPS ======================
local lastShot = 0
RunService.RenderStepped:Connect(function()
    if unloaded then return end
    if C.silent then
        local bone = OPTS.bones[math.floor(tonumber(C.targetBone) or 1)] or "Head"
        local t, pos = findTarget(bone, tonumber(C.silentFov) or 140, C.silentFovLimit == true)
        if t and pos then
            local hc = tonumber(C.hitChance) or 100
            if hc < 100 and math.random(1, 100) > hc then pos = nil end
        end
        silentPos = pos
        if C.autoShoot and pos and os.clock() - lastShot > 0.12 then
            lastShot = os.clock()
            if type(mouse1click) == "function" then pcall(mouse1click) end
        end
    else
        silentPos = nil
    end
    if canDraw then pcall(updateESP) end
end)

-- ====================== NO RECOIL / NO SWAY ======================
-- measured from the game: recoil = camera pitch-up (+0.03..0.19 deg/frame, ~+0.8 deg per burst)
-- with a spring recovery (-0.243 deg steps). We cancel the script-driven part at camera priority +1.
local nr = { lastP = nil, lastY = nil, sensP = nil, sensY = nil, guard = false }

local function recoilStep(dt)
    local cam = Workspace.CurrentCamera
    if not cam then return end
    local look = cam.CFrame.LookVector
    local p = math.deg(math.asin(math.clamp(look.Y, -1, 1)))
    local y = math.deg(math.atan2(-look.X, -look.Z))
    if nr.lastP == nil then
        nr.lastP, nr.lastY = p, y
        return
    end
    local dp = p - nr.lastP
    local dy = y - nr.lastY
    if dy > 180 then dy = dy - 360 elseif dy < -180 then dy = dy + 360 end

    local md = Vector2.new(0, 0)
    pcall(function() md = UserInputService:GetMouseDelta() end)

    local ch = LP.Character
    local hasTool = ch ~= nil and ch:FindFirstChildOfClass("Tool") ~= nil
    local firing = UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)

    -- learn mouse sensitivity (deg per pixel) while not shooting
    if not firing then
        if math.abs(md.Y) >= 4 then
            local k = dp / md.Y
            if k < -0.02 and k > -3 then
                nr.sensP = nr.sensP and (nr.sensP * 0.92 + k * 0.08) or k
            end
        end
        if math.abs(md.X) >= 4 then
            local k = dy / md.X
            if k < -0.02 and k > -3 then
                nr.sensY = nr.sensY and (nr.sensY * 0.92 + k * 0.08) or k
            end
        end
    end

    if C.noRecoil or C.noSway then
        if firing then nr.guard = true end
        if nr.guard then
            local sp = nr.sensP or -0.25
            local sy = nr.sensY or -0.25
            local recP = C.noRecoil and (dp - sp * md.Y) or 0
            local recY = C.noSway and (dy - sy * md.X) or 0
            if firing or math.abs(recP) > 0.04 or math.abs(recY) > 0.04 then
                if math.abs(recP) > 0.005 or math.abs(recY) > 0.005 then
                    cam.CFrame = cam.CFrame * CFrame.Angles(-math.rad(recP), -math.rad(recY), 0)
                    p = p - recP
                    y = y - recY
                end
            else
                nr.guard = false
            end
        end
    else
        nr.guard = false
    end

    nr.lastP, nr.lastY = p, y
end

-- camera aimbot + recoil compensation (runs after the game's camera scripts)
pcall(function()
    RunService:BindToRenderStep("RRHUB_AIM", Enum.RenderPriority.Last.Value - 1, function(dt)
        if unloaded then return end
        pcall(recoilStep, dt)
        if not C.aimbot then return end
        if not keyDown(tostring(C.holdKey)) then return end
        local cam = Workspace.CurrentCamera
        if not cam then return end
        local bone = OPTS.bones[math.floor(tonumber(C.aimBone) or 1)] or "Head"
        local t, pos = findTarget(bone, tonumber(C.aimFov) or 160, C.aimFovLimit == true)
        if t and pos then
            local goal = CFrame.lookAt(cam.CFrame.Position, pos)
            local k = 6 / math.clamp(tonumber(C.smoothness) or 0.35, 0.05, 2)
            local alpha = 1 - math.exp(-k * dt)
            cam.CFrame = cam.CFrame:Lerp(goal, alpha)
        end
    end)
end)

local acc = { npc = 0, prompt = 0, world = 0, aura = 0 }
local noclipActive = false
local noclipChar = nil
local noclipSaved = {}
local legitPulse = 0
local legitHold = 0
local legitRayParams = RaycastParams.new()
if not pcall(function() legitRayParams.FilterType = Enum.RaycastFilterType.Exclude end) then
    pcall(function() legitRayParams.FilterType = Enum.RaycastFilterType.Blacklist end)
end

local function disableCollisions(char)
    noclipSaved = {}
    for _, p in ipairs(char:GetDescendants()) do
        if p:IsA("BasePart") then
            local ok, cc = pcall(function() return p.CanCollide end)
            if ok then noclipSaved[p] = cc end
            pcall(function() p.CanCollide = false end)
        end
    end
end

local function restoreCollisions()
    for p, v in pairs(noclipSaved) do
        if p and p.Parent then pcall(function() p.CanCollide = v end) end
    end
    noclipSaved = {}
end

local function finishNoclip(char, hrp, hum)
    restoreCollisions()
    if hrp then
        pcall(function() hrp.AssemblyLinearVelocity = Vector3.zero end)
        local params = RaycastParams.new()
        if not pcall(function() params.FilterType = Enum.RaycastFilterType.Exclude end) then
            pcall(function() params.FilterType = Enum.RaycastFilterType.Blacklist end)
        end
        params.FilterDescendantsInstances = { char }
        local ok, hit = pcall(function() return Workspace:Raycast(hrp.Position, Vector3.new(0, -14, 0), params) end)
        if ok and hit and (hrp.Position.Y - hit.Position.Y) <= 8 then
            hrp.CFrame = hrp.CFrame + Vector3.new(0, hit.Position.Y + 3 - hrp.Position.Y, 0)
        end
    end
    if hum then
        pcall(function() hum:ChangeState(Enum.HumanoidStateType.Freefall) end)
    end
end

RunService.Heartbeat:Connect(function(dt)
    if unloaded then return end
    acc.npc = acc.npc + dt
    acc.prompt = acc.prompt + dt
    acc.world = acc.world + dt
    acc.aura = acc.aura + dt

    if acc.npc >= 0.7 then
        acc.npc = 0
        refreshNpcs()
    end
    if acc.prompt >= 2.0 then
        acc.prompt = 0
        if C.lootAura or C.farm then scanPrompts() end
        if C.lootEsp then scanTools() end
    end
    if acc.world >= 0.8 then
        acc.world = 0
        applyWorld()
        setStatus("loot", C.lootAura and "Active" or "Idle")
        setStatus("farm", C.farm and "Active" or "Idle")
        setStatus("move", (C.noclip or keyDown(tostring(C.noclipKey))) and "Active" or "Ready")
    end

    -- noclip / glide
    local char, hrp, hum = getChar()
    if char and hrp and hum then
        local active = C.noclip == true or keyDown(tostring(C.noclipKey))
        local mode = math.floor(tonumber(C.noclipMode) or 1)
        if noclipChar ~= char then
            if noclipActive then restoreCollisions() end
            noclipActive = false
            noclipChar = char
            legitPulse = 0
            legitHold = 0
        end
        if not active then
            if noclipActive then
                noclipActive = false
                finishNoclip(char, hrp, hum)
            end
            legitPulse = 0
            legitHold = 0
        elseif mode == 3 then
            -- LEGIT: collisions stay on (walking/jumping normal). Collisions drop only while pushing into a wall.
            local md = hum.MoveDirection
            local blocked = false
            if md.Magnitude > 0.1 then
                legitRayParams.FilterDescendantsInstances = { char }
                local ok, hit = pcall(function() return Workspace:Raycast(hrp.Position, md.Unit * 3.2, legitRayParams) end)
                if ok and hit then blocked = true end
            end
            if blocked and legitHold < 0.6 then
                legitPulse = 0.14
            end
            if legitPulse > 0 then
                legitPulse = legitPulse - dt
                legitHold = legitHold + dt
                if not noclipActive then
                    noclipActive = true
                    disableCollisions(char)
                end
                if md.Magnitude > 0.1 then
                    hrp.CFrame = hrp.CFrame + md.Unit * math.min(tonumber(C.glide) or 12, 18) * dt
                end
            else
                legitHold = 0
                if noclipActive then
                    noclipActive = false
                    restoreCollisions()
                end
            end
        elseif mode == 2 then
            -- SIMPLE: level walk through anything (no collisions, no falling)
            if not noclipActive then
                noclipActive = true
                disableCollisions(char)
            end
            local mv = hum.MoveDirection
            local sp = (tonumber(C.glide) or 12) * (0.94 + math.random() * 0.12)
            local v = Vector3.new(mv.X * sp, 0, mv.Z * sp)
            if v.Magnitude > 0.05 then
                hrp.CFrame = hrp.CFrame + v * dt
            end
            pcall(function() hrp.AssemblyLinearVelocity = Vector3.zero end)
        else
            -- PHASE GLIDE: fly through anything (Space up / Ctrl down)
            if not noclipActive then
                noclipActive = true
                disableCollisions(char)
            end
            local mv = hum.MoveDirection
            local up = 0
            if UserInputService:IsKeyDown(Enum.KeyCode.Space) then
                up = 1
            elseif UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then
                up = -1
            end
            local sp = (tonumber(C.glide) or 12) * (0.94 + math.random() * 0.12)
            local vsp = tonumber(C.vSpeed) or 8
            local v = Vector3.new(mv.X * sp, up * vsp, mv.Z * sp)
            if v.Magnitude > 0.05 then
                hrp.CFrame = hrp.CFrame + v * dt
            end
            pcall(function() hrp.AssemblyLinearVelocity = Vector3.zero end)
        end
    end

    -- aura / farm
    if acc.aura >= 0.12 then
        acc.aura = 0
        if (C.lootAura or C.farm) and hrp then
            local maxd = C.farm and 600 or (tonumber(C.auraRadius) or 10)
            local best, bd, bpos = nil, math.huge, nil
            for _, p in ipairs(prompts) do
                if p.Parent and p.Enabled then
                    local pp = promptPos(p)
                    if pp then
                        local d = (pp - hrp.Position).Magnitude
                        if d <= maxd and d < bd and allowPrompt(p) then
                            best, bd, bpos = p, d, pp
                        end
                    end
                end
            end
            auraTargetPos = bpos
            if best and os.clock() - lastPromptFire > 0.15 then
                if (C.lootAura and bd <= (tonumber(C.auraRadius) or 10) + 2) or (C.farm and bd <= 8) then
                    lastPromptFire = os.clock()
                    firePrompt(best)
                end
            end
            if C.farm and bpos and bd > 6 and C.navigation == 3 then
                hrp.CFrame = CFrame.new(bpos + Vector3.new(0, 3, 0)) * (hrp.CFrame - hrp.Position)
            end
        else
            auraTargetPos = nil
        end
    end
    if C.farm and auraTargetPos and hrp and C.navigation ~= 3 then
        local cur = hrp.Position
        local dd = (auraTargetPos - cur).Magnitude
        if dd > 6 then
            local step = math.min(1, (tonumber(C.farmSpeed) or 16) * dt / dd)
            hrp.CFrame = CFrame.new(cur:Lerp(auraTargetPos + Vector3.new(0, 3, 0), step))
        end
    end
end)

-- ====================== AUTO-RELOAD ON PLACE CHANGE ======================
local AUTO = {
    places = { [134478737307892] = true, [106029229464386] = true },
    raw = "https://raw.githubusercontent.com/sorrylomey/RobloxScripts/refs/heads/main/revahub.luau",
    localFile = "revahub.luau",
    autoQueue = true,
}

local function queueSnippet()
    return ([[
task.spawn(function()
    local P = { [134478737307892] = true, [106029229464386] = true }
    for _ = 1, 120 do
        if game.PlaceId ~= 0 and game:IsLoaded() then break end
        task.wait(0.5)
    end
    if not P[game.PlaceId] then return end
    task.wait(1.0)
    local ok, body = pcall(function() return game:HttpGet(%q) end)
    if ok and type(body) == "string" and #body > 200 then
        local f = loadstring(body)
        if f then pcall(f) end
    end
end)
]]):format(AUTO.raw)
end

local function queueCode(code)
    if type(queue_on_teleport) == "function" then
        if pcall(queue_on_teleport, code) then return true end
    end
    local env = type(getgenv) == "function" and getgenv() or _G
    if type(env) == "table" and type(env.queue_on_teleport) == "function" then
        if pcall(env.queue_on_teleport, code) then return true end
    end
    if type(syn) == "table" and type(syn.queue_on_teleport) == "function" then
        if pcall(function() syn.queue_on_teleport(code) end) then return true end
    end
    return false
end

-- ====================== INIT ======================
buildUI()
pcall(applyWorld)
refreshNpcs()
scanPrompts()

local queued = false
if AUTO.autoQueue then
    local ok, res = pcall(queueCode, queueSnippet())
    queued = ok and res == true
end

print(string.format("[revahub] ready | Rob Rush Hub v2.0 | executor=%s | place=%d | queue=%s", ExecName, game.PlaceId, queued and "armed" or "n/a"))
