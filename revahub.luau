--[[
    IDCheats v1.0.0 — RobRush
    Single-file Luau for GitHub raw. Author: IDCheats | t.me/alldcheats

    Usage:
      loadstring(game:HttpGet("https://raw.githubusercontent.com/sorrylomey/RobloxScripts/refs/heads/main/revahub.luau"))()

    Tabs: Visuals / Aim / Rage / Settings
    Menu bind: RightShift (rebind in Settings). Collapse turns the menu into the IDCheats logo.
]]

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")

local LP = Players.LocalPlayer

-- branding / version (bump VERSION every update)
local BRAND = "IDCheats"
local VERSION = "1.0.0"
local TG_LINK = "t.me/alldcheats"
local GAME_NAME = "RobRush"

-- cross-reload cleanup (teleport/autoexec rerun leaves old Drawing objects otherwise)
local G = (type(getgenv) == "function" and getgenv()) or _G

local function regDraw(o)
    if type(G.__RRHUB_DRAW) ~= "table" then G.__RRHUB_DRAW = {} end
    G.__RRHUB_DRAW[#G.__RRHUB_DRAW + 1] = o
    return o
end

local function killOldInstance()
    if type(G.__RRHUB_KILL) == "function" then pcall(G.__RRHUB_KILL) end
    G.__RRHUB_KILL = nil
    if type(G.__RRHUB_DRAW) == "table" then
        for _, o in ipairs(G.__RRHUB_DRAW) do
            pcall(function() o.Visible = false end)
            pcall(function() o:Remove() end)
        end
    end
    G.__RRHUB_DRAW = {}
end

killOldInstance()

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
local oldFov = PARENT:FindFirstChild("RobRushFov")
if oldFov then oldFov:Destroy() end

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
    silentFov = 140, targetBone = 1, hitChance = 100, targetNpcs = false, pixelAim = true,
    silentFovColor = 1, aimFovColor = 2,
    rageSilent = false,
    -- combat :: camera aimbot
    aimbot = false, holdKey = "RightMouse", aimFovLimit = true, aimFovCircle = false,
    aimFov = 160, smoothMode = 5, aimBone = 1, aimDist = 600, wallShoot = true,
    predict = true, bulletSpeed = 500, targetVehicles = false, aimPixelAim = true,
    -- combat :: weapon mods
    noRecoil = false, noSpread = false, noSway = false, instantEquip = false, instantReload = false,
    fireRateBoost = false, fireRateMult = 1.5, punchBoost = false, punchMult = 2, noAimSlow = true,
    -- combat :: target filters
    teamCheck = true, wallCheck = true, aliveCheck = true, ignoreDowned = true, targetCars = true,
    -- loot
    lootAura = false, instaLoot = false, fastBatch = true, fastPrompt = true,
    containerLoot = true, lootRarCommon = true, lootRarEpic = true, lootRarLegend = true,
    auraRadius = 10,
    -- movement
    noclip = false, noclipKey = "None",
    noclipBoostKey = "LeftShift", boostMult = 1.3,
    noclipCar = false, noclipCarKey = "None", carSpeed = 40, carMouseLock = true, carAutoSpeed = true,
    antiFall = true, stopCar = true,
    bhop = false, bhopBoost = 1.15, autoStrafe = false, autoStrafePower = 12, wsEnable = false, walkspeed = 16, maxSpeed = 26,
    -- visuals
    esp = false, espBoxes = true, espBoxFill = true, colorRole = true, espHealth = true, espDist = true,
    espNames = true, espThickness = 1.6, espTextSize = 13, espFillAlpha = 0.88,
    espMax = 3000,
    -- antiaim
    antiaim = false, antiaimMode = 1, antiaimSpeed = 720, aaShowSpin = true,
    -- world
    fullbright = false, customTime = false, clock = 14, brightness = 2, noShadows = false, noFog = false,
    fogDensity = 0.15, fogHaze = 0, fogEdit = false, skycolor = 1, noDeathBlur = false, noBloom = false,
    noSunRays = false, noDof = false, noColorCorr = false,
    -- settings
    lang = "en", langIdx = 1, scale = 1, menuKey = "RightShift", binds = {},
    theme = 1, fpsOpt = false, fpsOptMode = 1,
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
if C.noclipKey == "N" then C.noclipKey = "None" end
if C.noclipCarKey == "B" then C.noclipCarKey = "None" end
-- bone list is Head / Neck / Chest only now: old configs with the 4th option (HumanoidRootPart) fall back to Head
if (tonumber(C.targetBone) or 1) > 3 or (tonumber(C.targetBone) or 1) < 1 then C.targetBone = 1 end
if (tonumber(C.aimBone) or 1) > 3 or (tonumber(C.aimBone) or 1) < 1 then C.aimBone = 1 end

-- Instant Reload: the reload lasts ~2.4s while the character attribute "RRReloading" is true.
-- While reloading, task.wait / task.delay / wait calls from the game are shortened to ~0.03s,
-- so the reload routine finishes right away (ammo transfer included).
do
    local function fastArg(t)
        if C.instantReload == true and type(t) == "number" and t > 0.2 then
            local ch = LP.Character
            if ch then
                local rel = false
                pcall(function() rel = ch:GetAttribute("RRReloading") == true end)
                if rel then return 0.03 end
            end
        end
        return t
    end
    pcall(function()
        local origWait = task.wait
        task.wait = function(t)
            return origWait(fastArg(t))
        end
    end)
    pcall(function()
        local origDelay = task.delay
        task.delay = function(t, f, ...)
            return origDelay(fastArg(t), f, ...)
        end
    end)
    pcall(function()
        local env = type(getfenv) == "function" and getfenv() or _G
        local origW = env.wait
        if type(origW) == "function" then
            env.wait = function(t)
                return origW(fastArg(t))
            end
        end
    end)
end

-- throttled save with a delayed flush: the last change is never lost even if no further save() comes
local lastSave = 0
local savePending = false
local function saveNow()
    lastSave = os.clock()
    savePending = false
    local out = {}
    for k, v in pairs(DEFAULTS) do out[k] = C[k] end
    fs.write(CFG_FILE, HttpService:JSONEncode(out))
end
local function save(force)
    if force then
        saveNow()
        return
    end
    if os.clock() - lastSave >= 0.4 then
        saveNow()
        return
    end
    if not savePending then
        savePending = true
        task.delay(0.45, function()
            if savePending then saveNow() end
        end)
    end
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
    local ok, data = pcall(function() return HttpService:JSONEncode(Profiles) end)
    if ok and type(data) == "string" then
        fs.write(PROFILES_FILE, data)
    else
        print("[IDCheats] profiles encode error: " .. tostring(data))
    end
end

local function profileSave(name)
    name = tostring(name or ""):match("^%s*(.-)%s*$") or ""
    if name == "" then name = "cfg1" end
    local snap = {}
    for k, v in pairs(DEFAULTS) do
        local val = C[k]
        if k ~= "binds" and type(val) ~= "table" then snap[k] = val end
    end
    Profiles[name] = snap
    profilesWrite()
    cfgName = name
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
    bones = { "Head", "Neck", "Chest" },
    smooth = { "1", "2", "3", "4", "5", "6", "7", "8", "9", "10" },
    aamode = { "Spin", "Jitter", "Random" },
    optmode = { "Light", "Medium", "Strong" },
    skycolor = { "Default", "Blue", "Sunset", "Crimson", "Violet", "Emerald", "Night", "Gold" },
    fovcolor = { "Blue", "White", "Pink", "Purple", "Cyan", "Green", "Red", "Gold", "Orange" },
    theme = { "Violet", "Blue", "Cyan", "Emerald", "Pink", "Crimson", "Amber", "Mono" },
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
    ["INTERFACE"] = "ИНТЕРФЕЙС", ["Menu Color"] = "Цвет интерфейса", ["Search"] = "Поиск",
    ["Sky Color"] = "Цвет неба", ["Blue"] = "Синий", ["Crimson"] = "Алый", ["Violet"] = "Фиолетовый",
    ["Emerald"] = "Изумрудный", ["Gold"] = "Золото", ["Cyan"] = "Бирюзовый", ["Pink"] = "Розовый",
    ["Amber"] = "Янтарный", ["Mono"] = "Монохром",
    ["LOOT ESP"] = "ЛУТ ESP", ["Show Common"] = "Обычные", ["Show Epic"] = "Эпик", ["Show Legendary"] = "Легендарные",
    ["Common"] = "Обычный", ["Epic"] = "Эпик", ["Legendary"] = "Легендарный",
    ["Silent Smoothness"] = "Плавность Silent", ["FOV Color"] = "Цвет FOV",
    ["Silent FOV Color"] = "Цвет FOV silent", ["Aimbot FOV Color"] = "Цвет FOV аимбота",
    ["White"] = "Белый", ["Purple"] = "Фиолетовый", ["Green"] = "Зелёный", ["Red"] = "Красный", ["Orange"] = "Оранжевый",
    ["Silent Aim Enabled"] = "Тихое прицеливание", ["Auto Shoot"] = "Авто-выстрел",
    ["Use FOV Limit"] = "Лимит FOV", ["Draw FOV Circle"] = "Рисовать круг FOV",
    ["Silent FOV Radius"] = "Радиус FOV", ["Target Bone"] = "Кость цели",
    ["Hit Chance (%)"] = "Шанс попадания (%)", ["Target NPCs"] = "Целиться в NPC",
    ["Pixel Aim"] = "Пиксельный аим", ["No Slow on Aim"] = "Без замедления при прицеле",
    ["Trigger Bot"] = "Триггер-бот", ["Rage Silent"] = "Рейдж-сайлент",
    ["Target Vehicles"] = "Целиться в машины", ["Aim Prediction"] = "Предикт аима",
    ["Bullet Speed"] = "Скорость пули", ["Lock Mouse in Car"] = "Курсор в машине (лок)",
    ["Bhop"] = "Бхоп (авто-прыжок)", ["Bhop Boost"] = "Буст бхопа", ["Walk Speed"] = "Скорость бега",
    ["Auto Strafe"] = "Авто-стрейф", ["Auto Strafe Power"] = "Сила авто-стрейфа",
    ["Max Speed"] = "Макс. скорость", ["Max Speed (server cap)"] = "Макс. скорость сервера",
    ["Max Speed is the server ceiling. Safe to use: 22-28"] = "Макс. скорость — лимит сервера. Безопасно: 22–28",
    ["Hold LShift: max Bhop Boost + Auto Strafe (capped by Max Speed)"] = "Держи LShift: макс. буст бхопа + макс. авто-стрейф (в пределах макс. скорости)",
    ["Reset Settings"] = "Сбросить настройки", ["Reset"] = "Сброс",
    ["Safe car speed: up to ~55 (higher = ban risk)"] = "Безопасная скорость авто: до ~55 (выше — риск бана)",
    ["Auto: Car Max Speed"] = "Авто: макс. скорость машины",
    ["Uses the car's own top speed (learned while driving + car data)"] = "Родная макс. скорость машины (запоминается при обычной езде + данные машины)",
    ["Aimbot Enabled"] = "Аимбот", ["Hold Key"] = "Клавиша удержания",
    ["Aimbot FOV Radius"] = "Радиус FOV аимбота", ["Smoothness"] = "Плавность",
    ["Aimbot Bone"] = "Кость аимбота", ["No Recoil"] = "Без отдачи",
    ["No Spread"] = "Без разброса", ["No Sway"] = "Без покачивания",
    ["Instant Equip"] = "Мгновенная экипировка", ["Instant Reload"] = "Моментальная перезарядка",
    ["Speed"] = "Скорость", ["Fire Rate Boost"] = "Ускорение стрельбы",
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
    ["Noclip (Legit)"] = "Ноклип (легит)", ["Noclip Car"] = "Ноклип на машине",
    ["Car Noclip Key"] = "Клавиша ноклипа авто", ["Car Speed"] = "Скорость машины",
    ["Draw Aimbot FOV"] = "Круг FOV аимбота",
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
    ["Show My Spin"] = "Показывать мой спин",
    ["Shoot Through Walls"] = "Стрельба сквозь стены", ["Aim Max Distance"] = "Макс. дистанция аима",
    ["Spin"] = "Спин", ["Jitter"] = "Джиттер", ["Random"] = "Рандом",
    ["AA Speed (°/s)"] = "Скорость AA (°/с)",
    ["Police"] = "Полиция", ["Criminal"] = "Преступник", ["Civilian"] = "Мирный",
    ["Container Loot"] = "Лут из контейнеров",
    ["Auto Sell"] = "Авто-продажа", ["SELL ALL"] = "ПРОДАТЬ ВСЁ",
    ["Anti Fall Animation"] = "Без анимации падения", ["Stop Car on Player"] = "Машины встают об игрока",
    ["CONFIGS"] = "КОНФИГИ", ["Config Name"] = "Имя конфига",
    ["PERFORMANCE"] = "ПРОИЗВОДИТЕЛЬНОСТЬ", ["FPS Optimizer"] = "Оптимизатор FPS",
    ["Optimizer Mode"] = "Режим оптимизации", ["Light"] = "Лёгкий", ["Medium"] = "Средний", ["Strong"] = "Максимальный",
    ["Save Config"] = "Сохранить конфиг", ["Save"] = "Сохранить",
    ["Load Config"] = "Загрузить конфиг", ["Load"] = "Загрузить",
    ["Delete Config"] = "Удалить конфиг", ["Delete"] = "Удалить",
    ["Welcome back"] = "С возвращением", ["Copied"] = "Скопировано",
    ["Aim"] = "Прицел", ["Rage"] = "Рейдж", ["Visuals"] = "Визуал", ["Settings"] = "Настройки",
    ["Head"] = "Голова", ["UpperTorso"] = "Верх тела", ["HumanoidRootPart"] = "Корень",
    ["Loot & Sell (Smart)"] = "Лут и продажа (умная)", ["Loot Only"] = "Только лут",
    ["Sell Only"] = "Только продажа", ["Smart Pathfind (Legit)"] = "Умный путь (легальный)",
    ["Direct Glide"] = "Прямой полёт", ["Teleport"] = "Телепорт", ["Phase Glide"] = "Фаза-полёт",
    ["Simple"] = "Простой", ["Legit"] = "Легит",
    ["Boost Key"] = "Клавиша ускорения", ["Boost Mult"] = "Множитель ускорения", ["Default"] = "Стандарт", ["Clear"] = "Ясно", ["Foggy"] = "Туманно",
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

-- the game takes shots from the character attribute "RRShotInput" (seen in the recon log):
-- set true -> its gun script fires a shot; we clear it shortly after
local function forceShot()
    local ch = LP.Character
    if not ch then return end
    pcall(function() ch:SetAttribute("RRShotInput", true) end)
    task.delay(0.05, function()
        pcall(function()
            if ch and ch.Parent then ch:SetAttribute("RRShotInput", nil) end
        end)
    end)
end

local VIM = nil
pcall(function() VIM = game:GetService("VirtualInputManager") end)

-- click point that is not covered by our own menu / logo (VIM clicks at the center were landing on the UI and
-- randomly flipping toggles while the menu sat in the middle of the screen)
local function safeClickPoint()
    local cam = Workspace.CurrentCamera
    local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
    local function covered(x, y)
        local list = { G.__RRHUB_UIROOT, G.__RRHUB_LOGO }
        for _, obj in ipairs(list) do
            if obj then
                local ok, inside = pcall(function()
                    if not obj.Visible then return false end
                    local ap, sz = obj.AbsolutePosition, obj.AbsoluteSize
                    return x >= ap.X and x <= ap.X + sz.X and y >= ap.Y and y <= ap.Y + sz.Y
                end)
                if ok and inside then return true end
            end
        end
        return false
    end
    local px, py = vp.X / 2, vp.Y / 2
    if not covered(px, py) then return px, py end
    local cands = {
        { 8, vp.Y - 8 }, { vp.X - 8, vp.Y - 8 }, { vp.X / 2, vp.Y - 8 },
        { 8, vp.Y / 2 }, { vp.X - 8, vp.Y / 2 }, { vp.X / 2, vp.Y / 4 },
    }
    for _, c in ipairs(cands) do
        if not covered(c[1], c[2]) then return c[1], c[2] end
    end
    return px, py
end

-- real mouse click: the gun listens to mouse input; for guns the right button is held together with left
-- (the game fires while aiming), withAim=false is a plain LMB click (fists / punches — no aim slow)
local function clickShot(withAim)
    local menuOpen = false
    pcall(function() menuOpen = LP:GetAttribute("RRMenuOpen") == true end)
    if menuOpen then return end
    local cx, cy = safeClickPoint()
    if VIM then
        pcall(function()
            if withAim ~= false then VIM:SendMouseButtonEvent(cx, cy, 1, true, game, 0) end
            VIM:SendMouseButtonEvent(cx, cy, 0, true, game, 0)
            VIM:SendMouseButtonEvent(cx, cy, 0, false, game, 0)
            if withAim ~= false then VIM:SendMouseButtonEvent(cx, cy, 1, false, game, 0) end
        end)
    end
    if type(mouse1click) == "function" then
        pcall(function()
            if withAim ~= false and type(mouse2press) == "function" then pcall(mouse2press) end
            pcall(mouse1click)
            if withAim ~= false then
                task.delay(0.03, function()
                    pcall(function() if type(mouse2release) == "function" then pcall(mouse2release) end end)
                end)
            end
        end)
    end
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
local clootPool = {}
local clootUntil = 0
local clootSig = ""

local function newEsp()
    local e = {}
    e.fill = regDraw(Drawing.new("Square"))
    e.fill.Thickness = 0
    e.fill.Filled = true
    e.fill.Transparency = 0.84
    e.fill.Visible = false
    e.box = regDraw(Drawing.new("Square"))
    e.box.Color = Color3.fromRGB(230, 235, 245)
    e.box.Thickness = 1.6
    e.box.Filled = false
    e.box.Visible = false
    e.hpBack = regDraw(Drawing.new("Square"))
    e.hpBack.Color = Color3.fromRGB(0, 0, 0)
    e.hpBack.Thickness = 0
    e.hpBack.Filled = true
    e.hpBack.Transparency = 0.45
    e.hpBack.Visible = false
    e.hpFill = regDraw(Drawing.new("Square"))
    e.hpFill.Color = Color3.fromRGB(80, 255, 120)
    e.hpFill.Thickness = 0
    e.hpFill.Filled = true
    e.hpFill.Transparency = 0.05
    e.hpFill.Visible = false
    e.armBack = regDraw(Drawing.new("Square"))
    e.armBack.Color = Color3.fromRGB(0, 0, 0)
    e.armBack.Thickness = 0
    e.armBack.Filled = true
    e.armBack.Transparency = 0.45
    e.armBack.Visible = false
    e.armFill = regDraw(Drawing.new("Square"))
    e.armFill.Color = Color3.fromRGB(90, 170, 255)
    e.armFill.Thickness = 0
    e.armFill.Filled = true
    e.armFill.Transparency = 0.05
    e.armFill.Visible = false
    e.name = regDraw(Drawing.new("Text"))
    e.name.Size = 13
    e.name.Color = Color3.fromRGB(255, 255, 255)
    e.name.Center = true
    e.name.Outline = true
    e.name.OutlineColor = Color3.fromRGB(0, 0, 0)
    e.name.Visible = false
    e.role = regDraw(Drawing.new("Text"))
    e.role.Size = 11
    e.role.Color = Color3.fromRGB(255, 255, 255)
    e.role.Center = true
    e.role.Outline = true
    e.role.OutlineColor = Color3.fromRGB(0, 0, 0)
    e.role.Visible = false
    e.stats = regDraw(Drawing.new("Text"))
    e.stats.Size = 11
    e.stats.Color = Color3.fromRGB(220, 225, 240)
    e.stats.Center = true
    e.stats.Outline = true
    e.stats.OutlineColor = Color3.fromRGB(0, 0, 0)
    e.stats.Visible = false
    e.hpText = regDraw(Drawing.new("Text"))
    e.hpText.Size = 11
    e.hpText.Color = Color3.fromRGB(120, 255, 140)
    e.hpText.Center = false
    e.hpText.Outline = true
    e.hpText.OutlineColor = Color3.fromRGB(0, 0, 0)
    e.hpText.Visible = false
    e.armText = regDraw(Drawing.new("Text"))
    e.armText.Size = 11
    e.armText.Color = Color3.fromRGB(120, 190, 255)
    e.armText.Center = false
    e.armText.Outline = true
    e.armText.OutlineColor = Color3.fromRGB(0, 0, 0)
    e.armText.Visible = false
    e.weapon = regDraw(Drawing.new("Text"))
    e.weapon.Size = 11
    e.weapon.Color = Color3.fromRGB(255, 255, 255)
    e.weapon.Center = true
    e.weapon.Outline = true
    e.weapon.OutlineColor = Color3.fromRGB(0, 0, 0)
    e.weapon.Visible = false
    e.wBox = regDraw(Drawing.new("Square"))
    e.wBox.Color = Color3.fromRGB(255, 200, 70)
    e.wBox.Thickness = 1
    e.wBox.Filled = false
    e.wBox.Visible = false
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
    e.hpText.Visible = false
    e.armText.Visible = false
    e.weapon.Visible = false
    e.wBox.Visible = false
end

-- ====================== LOOT ESP (CONTAINERS) ======================
-- the game writes searched container contents into LSStore..LSStore7 attributes of LocalPlayer (id*count)
-- the game has no price/rarity attributes -> rarity is a heuristic with 3 tiers: Common / Epic / Legendary
local ITEM_NAMES = {
    kl545_m1 = "KL-545 Mk1", kl545_m2 = "KL-545 Mk2",
    starh_m1 = "StarH Mk1", starh_m2 = "StarH Mk2",
    cb45_m1 = "CB-45 Mk1", cb45_m2 = "CB-45 Mk2",
    dp9_m1 = "DP-9 Mk1", dp9_m2 = "DP-9 Mk2",
    armor_plate_1 = "Armor Plate", afak_1 = "AFAK",
    vest1_m1 = "Vest 1", vest2_m1 = "Vest 2", vest3_m1 = "Vest 3",
    backpack_1 = "Backpack 1", backpack_2 = "Backpack 2", backpack_3 = "Backpack 3",
    belt_1 = "Belt 1", belt_2 = "Belt 2", belt_3 = "Belt 3",
    mini_drill_1 = "Mini Drill",
    action_camera_1_cumulative_p36 = "Action Camera",
    weaponparts_box_1 = "Weapon Parts Box", weapon_cleaning_1 = "Weapon Cleaning",
    gas_grenade_1 = "Gas Grenade", smoke_grenade_1 = "Smoke Grenade", frag_grenade_1 = "Frag Grenade",
    lockpick_1 = "Lockpick", police_badge_1 = "Police Badge",
    mp_ammo_1 = "MP Ammo", rifle_ammo_1 = "Rifle Ammo", pistol_ammo_1 = "Pistol Ammo", shotgun_ammo_1 = "Shotgun Ammo",
    cash_1 = "Cash",
}
local prettyCache = {}
local function prettyItem(id)
    if type(id) ~= "string" or id == "" then return "" end
    local c = prettyCache[id]
    if c then return c end
    local n = ITEM_NAMES[id]
    if not n then
        if id:find("action_camera", 1, true) then
            n = "Action Camera"
        elseif id:find("mini_drill", 1, true) then
            n = "Mini Drill"
        else
            n = id
            n = string.gsub(n, "_m(%d+)$", " Mk%1")
            n = string.gsub(n, "_p%d+$", "")
            n = string.gsub(n, "_(%d+)$", " %1")
            n = string.gsub(n, "_", " ")
            n = string.gsub(n, "(%a)([%w']*)", function(a, b) return string.upper(a) .. b end)
        end
    end
    prettyCache[id] = n
    return n
end

-- weapon rarity from the game's Weapons tab (gold = Legendary, purple = Epic, green = Common);
-- ids not listed fall back to Common (green) until tuned
local WEAPON_RARITY = {
    kl545_m1 = "common", kl545_m2 = "common",
    cb45_m1 = "common", cb45_m2 = "common",
    dp9_m1 = "common", dp9_m2 = "common",
    starh_m1 = "common",
}
local function weaponRarity(id)
    local k = string.lower(tostring(id or ""))
    return WEAPON_RARITY[k] or "common"
end

local LOOT_LEGEND = { "vest3", "backpack_3", "mini_drill", "action_camera", "gold", "diamond" }
local LOOT_EPIC = { "vest2", "backpack_2", "belt_3", "belt_2", "grenade", "armor_plate", "lockpick", "drill", "camera", "radio", "jammer", "medkit", "police_badge" }

local function lootRarity(id)
    local l = string.lower(tostring(id))
    if l:find("ammo", 1, true) or l:find("cash", 1, true) or l:find("afak", 1, true) then return "common" end
    -- guns (kl545_m1, starh_m1, cb45_m2, dp9_m2...) take their rarity from the Weapons tab table
    if string.match(l, "_m%d+$") and not l:find("vest", 1, true) then
        return weaponRarity(l)
    end
    for _, kw in ipairs(LOOT_LEGEND) do
        if l:find(kw, 1, true) then return "legendary" end
    end
    for _, kw in ipairs(LOOT_EPIC) do
        if l:find(kw, 1, true) then return "epic" end
    end
    return "common"
end

local LOOT_RCOL = {
    common = Color3.fromRGB(95, 225, 120),   -- green
    epic = Color3.fromRGB(180, 110, 255),    -- purple
    legendary = Color3.fromRGB(255, 200, 70), -- gold
}
local LOOT_RNAME = { common = "Common", epic = "Epic", legendary = "Legendary" }

local function lootRarEnabled(r)
    if r == "legendary" then return C.lootRarLegend ~= false end
    if r == "epic" then return C.lootRarEpic ~= false end
    return C.lootRarCommon ~= false
end

local function clootShow(entries, total)
    if not canDraw then
        local out = {}
        for _, e in ipairs(entries) do out[#out + 1] = e.text .. " [" .. LOOT_RNAME[e.rarity] .. "]" end
        print("[loot] " .. tostring(total) .. " items: " .. table.concat(out, ", "))
        return
    end
    local lines = { { text = "LOOT ESP (" .. tostring(total) .. " items)", col = Color3.fromRGB(255, 200, 70) } }
    for i = 1, math.min(#entries, 18) do
        local e = entries[i]
        lines[#lines + 1] = { text = "  " .. e.text .. "  [" .. T(LOOT_RNAME[e.rarity]) .. "]", col = LOOT_RCOL[e.rarity] or LOOT_RCOL.common }
    end
    if #entries > 18 then lines[#lines + 1] = { text = "  ... +" .. (#entries - 18), col = Color3.fromRGB(235, 240, 255) } end
    for i, ln in ipairs(lines) do
        local t = clootPool[i]
        if not t then
            t = regDraw(Drawing.new("Text"))
            t.Size = 13
            t.Center = false
            t.Outline = true
            t.OutlineColor = Color3.fromRGB(0, 0, 0)
            clootPool[i] = t
        end
        t.Visible = true
        t.Color = ln.col
        t.Text = ln.text
        t.Position = Vector2.new(18, 150 + (i - 1) * 15)
    end
    for i = #lines + 1, #clootPool do pcall(function() clootPool[i].Visible = false end) end
    clootUntil = os.clock() + 8
end

local function checkContainerLoot()
    local parts = {}
    pcall(function()
        for _, k in ipairs({ "LSStore", "LSStore2", "LSStore3", "LSStore4", "LSStore5", "LSStore6", "LSStore7" }) do
            local v = LP:GetAttribute(k)
            if type(v) == "string" and v ~= "" then
                parts[#parts + 1] = v
            end
        end
    end)
    local joined = table.concat(parts, ",")
    local sig = joined .. "|" .. tostring(C.lootRarCommon) .. tostring(C.lootRarEpic) .. tostring(C.lootRarLegend)
    if sig == clootSig or joined == "" then return end
    clootSig = sig
    local entries = {}
    local total = 0
    for tok in string.gmatch(joined, "[^,]+") do
        local id, cnt = string.match(tok, "^([^%*]+)%*(%d+)$")
        if not id then id = tok; cnt = "1" end
        local n = tonumber(cnt) or 1
        local rar = lootRarity(id)
        if lootRarEnabled(rar) then
            total = total + n
            entries[#entries + 1] = { text = prettyItem(id) .. ((n > 1) and (" x" .. n) or ""), rarity = rar }
        end
    end
    if #entries > 0 then clootShow(entries, total) end
end

local CollectionService = game:GetService("CollectionService")

local function roleOf(p, ch)
    local parts = {}
    local function addAttrs(inst)
        local ok, attrs = pcall(function() return inst:GetAttributes() end)
        if ok and type(attrs) == "table" then
            for k, v in pairs(attrs) do
                local t = type(v)
                if t == "boolean" then
                    if v then parts[#parts + 1] = tostring(k) end
                elseif t == "string" or t == "number" then
                    parts[#parts + 1] = tostring(k) .. " " .. tostring(v)
                end
            end
        end
    end
    pcall(function() addAttrs(ch) end)
    pcall(function() addAttrs(p) end)
    pcall(function()
        for _, tag in ipairs(CollectionService:GetTags(ch)) do parts[#parts + 1] = tostring(tag) end
        for _, tag in ipairs(CollectionService:GetTags(p)) do parts[#parts + 1] = tostring(tag) end
    end)
    pcall(function() if p.Team then parts[#parts + 1] = p.Team.Name end end)
    pcall(function()
        for _, d in ipairs(ch:GetChildren()) do
            if d:IsA("StringValue") then
                parts[#parts + 1] = d.Name .. " " .. tostring(d.Value)
            elseif d:IsA("BoolValue") and d.Value then
                parts[#parts + 1] = d.Name
            end
        end
    end)
    return table.concat(parts, " ")
end

local roleClassCache = setmetatable({}, { __mode = "k" })
local function roleClass(p, ch)
    local now = os.clock()
    local cached = roleClassCache[p]
    if cached and (now - cached[1]) < 0.3 then return cached[2] end
    local result = nil
    local rr = nil
    pcall(function() rr = p:GetAttribute("RRRole") end)
    if type(rr) == "string" then
        local l = string.lower(rr)
        if l:find("police", 1, true) or l:find("cop", 1, true) or l:find("officer", 1, true) then
            result = "police"
        elseif l:find("criminal", 1, true) or l:find("crim", 1, true) then
            result = "criminal"
        end
    end
    if result == nil then
        result = "peaceful"
        local r = string.lower(roleOf(p, ch))
        r = r:gsub("scope", ""):gsub("teleport", "")
        if r:find("police", 1, true) or r:find("cop", 1, true) or r:find("officer", 1, true) or r:find("sheriff", 1, true) or r:find("полиц", 1, true) or r:find("шериф", 1, true) then
            result = "police"
        elseif r:find("criminal", 1, true) or r:find("crim", 1, true) or r:find("robber", 1, true) or r:find("robbing", 1, true) or r:find("thief", 1, true) or r:find("gang", 1, true) or r:find("mafia", 1, true) or r:find("wanted", 1, true) or r:find("bandit", 1, true) or r:find("outlaw", 1, true) or r:find("преступ", 1, true) or r:find("криминал", 1, true) or r:find("бандит", 1, true) then
            result = "criminal"
        end
    end
    roleClassCache[p] = { now, result }
    return result
end

local ROLE_COL = {
    police = Color3.fromRGB(64, 140, 255),
    criminal = Color3.fromRGB(240, 72, 72),
    peaceful = Color3.fromRGB(70, 220, 120),
}

-- role string for the per-frame checks (anti-aim / anti-fall): cached 0.25s instead of rebuilding it every frame
local roleFastStr, roleFastAt = "", 0
local function roleOfFast(p, ch)
    local now = os.clock()
    if roleFastStr == "" or now - roleFastAt > 0.25 then
        roleFastAt = now
        roleFastStr = roleOf(p, ch)
    end
    return roleFastStr
end

local function roleLabel(cls)
    if cls == "police" then return "Police" end
    if cls == "criminal" then return "Criminal" end
    return "Civilian"
end

local weaponCache = setmetatable({}, { __mode = "k" })
local function weaponOfRaw(p, ch)
    local name = ""
    pcall(function()
        local tool = ch:FindFirstChildOfClass("Tool")
        if not tool then tool = ch:FindFirstChildWhichIsA("Tool", true) end
        if tool then name = tool.Name end
    end)
    if name ~= "" then return name end
    pcall(function()
        for _, inst in ipairs({ ch, p }) do
            local attrs = inst:GetAttributes()
            if attrs then
                for k, v in pairs(attrs) do
                    local lk = string.lower(tostring(k))
                    if type(v) == "string" and v ~= "" and (lk:find("weapon", 1, true) or lk:find("gun", 1, true) or lk:find("equip", 1, true) or lk:find("tool", 1, true) or lk:find("held", 1, true) or lk:find("item", 1, true)) then
                        name = v
                        return
                    end
                end
            end
        end
    end)
    if name ~= "" then return name end
    pcall(function()
        for _, d in ipairs(ch:GetChildren()) do
            if d:IsA("StringValue") then
                local ln = string.lower(d.Name)
                if d.Value ~= "" and (ln:find("weapon", 1, true) or ln:find("gun", 1, true) or ln:find("equip", 1, true) or ln:find("tool", 1, true) or ln:find("held", 1, true) or ln:find("item", 1, true)) then
                    name = d.Value
                    return
                end
            end
        end
    end)
    return name
end

-- cached 0.3s per player: weaponOf reads GetAttributes of the character + player every ESP frame otherwise
local function weaponOf(p, ch)
    local now = os.clock()
    local c = weaponCache[p]
    if c and c.ch == ch and now - c.t < 0.3 then return c.v end
    local v = weaponOfRaw(p, ch)
    weaponCache[p] = { ch = ch, t = now, v = v }
    return v
end

local function armorOf(p, ch)
    local v, mx = nil, nil
    pcall(function()
        v = ch:GetAttribute("RRArmor") or ch:GetAttribute("Armor") or ch:GetAttribute("Armour") or ch:GetAttribute("armor") or ch:GetAttribute("ArmourValue")
        mx = ch:GetAttribute("RRArmorMax") or ch:GetAttribute("ArmorMax") or ch:GetAttribute("ArmourMax")
        if v == nil then v = p:GetAttribute("RRArmor") or p:GetAttribute("Armor") or p:GetAttribute("Armour") end
        if mx == nil then mx = p:GetAttribute("RRArmorMax") or p:GetAttribute("ArmorMax") end
        if v == nil then
            local nv = ch:FindFirstChild("Armor", true) or ch:FindFirstChild("Armour", true)
            if nv and nv:IsA("ValueBase") then v = nv.Value end
        end
    end)
    if type(v) == "number" then
        local maxv = tonumber(mx) or 100
        if maxv <= 0 then maxv = 100 end
        return math.floor(v), maxv
    end
    return nil, nil
end

local function updateESP()
    if not canDraw then return end
    local cam = Workspace.CurrentCamera
    if not cam then return end
    local vp = cam.ViewportSize
    local cx, cy = vp.X / 2, vp.Y / 2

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

                            local ts = math.clamp(math.floor(tonumber(C.espTextSize) or 13), 8, 22)

                            e.fill.Visible = C.espBoxes == true and C.espBoxFill == true
                            e.fill.Color = col
                            e.fill.Position = Vector2.new(bx, y1)
                            e.fill.Size = Vector2.new(w, h)
                            e.fill.Transparency = math.clamp(tonumber(C.espFillAlpha) or 0.84, 0.3, 0.99)

                            e.box.Visible = C.espBoxes == true
                            e.box.Color = col
                            e.box.Thickness = math.clamp(tonumber(C.espThickness) or 1.6, 0.5, 5)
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

                            local armor, armorMax = armorOf(p, ch)
                            local afrac = (armor and armorMax) and math.clamp(armor / armorMax, 0, 1) or nil
                            e.armBack.Visible = C.espHealth == true and afrac ~= nil
                            e.armBack.Position = Vector2.new(bx - 12, y1)
                            e.armBack.Size = Vector2.new(3, h)
                            e.armFill.Visible = C.espHealth == true and afrac ~= nil
                            e.armFill.Position = Vector2.new(bx - 12, y1 + h * (1 - (afrac or 0)))
                            e.armFill.Size = Vector2.new(3, h * (afrac or 0))

                            -- HP / ARM text beside the bars (near the head)
                            e.hpText.Visible = C.espHealth == true
                            e.hpText.Size = math.max(ts - 2, 8)
                            e.hpText.Text = string.format("HP %d", math.floor(hum.Health))
                            e.hpText.Color = Color3.fromRGB(math.floor(255 * (1 - frac)), math.floor(255 * frac), 90)
                            e.hpText.Position = Vector2.new(bx - 36, y1 - 4)

                            e.armText.Visible = C.espHealth == true and armor ~= nil
                            e.armText.Size = math.max(ts - 2, 8)
                            e.armText.Text = string.format("ARM %d", armor or 0)
                            e.armText.Color = Color3.fromRGB(120, 190, 255)
                            e.armText.Position = Vector2.new(bx - 46, y1 + 8)

                            -- weapon name (Tool / attribute / StringValue)
                            local wtxt = weaponOf(p, ch)

                            e.name.Visible = C.espNames == true
                            e.name.Color = col
                            e.name.Size = ts
                            e.name.Text = p.DisplayName or p.Name
                            e.name.Position = Vector2.new(cxm, y1 - (ts + 22))

                            e.role.Visible = C.espNames == true
                            e.role.Color = rc
                            e.role.Size = math.max(ts - 2, 8)
                            e.role.Text = T(roleLabel(cls))
                            e.role.Position = Vector2.new(cxm, y1 - (ts + 8))

                            e.stats.Visible = C.espDist == true
                            e.stats.Size = math.max(ts - 2, 8)
                            e.stats.Text = string.format("dist: %d", math.floor(dist))
                            e.stats.Position = Vector2.new(cxm, y2 + 6)

                            -- weapon under the player: plain weapon id (e.g. kl545_m1) in a neutral outline box
                            local wn = (wtxt ~= "" and string.lower(wtxt) ~= "fists") and wtxt or ""
                            local wshow = C.espNames == true and wn ~= ""
                            e.weapon.Visible = wshow
                            e.wBox.Visible = wshow
                            if wshow then
                                local ws = math.max(ts - 2, 8)
                                local wy = y2 + 6 + ws + 6
                                e.weapon.Size = ws
                                e.weapon.Color = Color3.fromRGB(240, 242, 255)
                                e.weapon.Text = wn
                                e.weapon.Position = Vector2.new(cxm, wy)
                                local tw = #wn * ws * 0.58
                                pcall(function()
                                    local b = e.weapon.TextBounds
                                    if typeof(b) == "Vector2" and b.X > 0 then tw = b.X end
                                end)
                                local bw, bh = tw + 10, ws + 6
                                e.wBox.Size = Vector2.new(bw, bh)
                                e.wBox.Position = Vector2.new(cxm - bw / 2, wy - 3)
                                e.wBox.Color = Color3.fromRGB(225, 230, 245)
                            end
                        end
                    end
                end
            end
        end
    end
    for i = used + 1, #espPool do
        hideEsp(espPool[i])
    end

    if clootUntil > 0 and os.clock() > clootUntil then
        clootUntil = 0
        for _, t in ipairs(clootPool) do pcall(function() t.Visible = false end) end
    end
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

-- vehicle targets for the aimbot (models with a VehicleSeat/Seat)
local vehicleList = {}
local vehiclePartsCache = setmetatable({}, { __mode = "k" })
local function refreshVehicles()
    local list = {}
    pcall(function()
        for _, m in ipairs(Workspace:GetChildren()) do
            if m:IsA("Model") and m ~= LP.Character and Players:GetPlayerFromCharacter(m) == nil then
                local seat = m:FindFirstChildWhichIsA("VehicleSeat", true) or m:FindFirstChildWhichIsA("Seat", true)
                if seat then
                    local part = m.PrimaryPart
                    if not part then pcall(function() part = seat.AssemblyRootPart end) end
                    if not part then part = seat end
                    -- collidable parts are cached per model (no GetDescendants on every car every 0.7s)
                    local parts = vehiclePartsCache[m]
                    if not parts then
                        parts = {}
                        for _, d in ipairs(m:GetDescendants()) do
                            if d:IsA("BasePart") then
                                local okc, cc = pcall(function() return d.CanCollide end)
                                if okc and cc then parts[#parts + 1] = d end
                            end
                        end
                        vehiclePartsCache[m] = parts
                    end
                    list[#list + 1] = { model = m, part = part, parts = parts }
                end
            end
        end
    end)
    vehicleList = list
end

local function passFilters(t)
    if t.isCar then return true end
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

-- target list buffer: entries are reused per player / npc / car (no boxes allocated every call,
-- called twice per frame: silent and aimbot)
local targetBuf = {}
local playerTargetCache = setmetatable({}, { __mode = "k" })
local npcTargetCache = setmetatable({}, { __mode = "k" })
local carTargetCache = setmetatable({}, { __mode = "k" })

local function getTargets()
    local list = targetBuf
    for i = #list, 1, -1 do list[i] = nil end
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LP and p.Character then
            local ch = p.Character
            local hum = ch:FindFirstChildOfClass("Humanoid")
            if hum then
                local e = playerTargetCache[p]
                if not e then e = { plr = p }; playerTargetCache[p] = e end
                e.ch = ch
                e.hum = hum
                e.plr = p
                list[#list + 1] = e
            end
        end
    end
    if C.targetNpcs then
        for _, ch in ipairs(npcChars) do
            local hum = ch:FindFirstChildOfClass("Humanoid")
            if hum then
                local e = npcTargetCache[ch]
                if not e then e = { plr = nil }; npcTargetCache[ch] = e end
                e.ch = ch
                e.hum = hum
                list[#list + 1] = e
            end
        end
    end
    if C.targetVehicles then
        for _, v in ipairs(vehicleList) do
            if v.part and v.part.Parent then
                local e = carTargetCache[v.model]
                if not e then e = { isCar = true }; carTargetCache[v.model] = e end
                e.model = v.model
                e.part = v.part
                list[#list + 1] = e
            end
        end
    end
    return list
end

local function wallBlocked(from, to, t)
    local lpChar = LP.Character
    if t.ch then
        rayParams.FilterDescendantsInstances = { t.ch, lpChar }
    else
        rayParams.FilterDescendantsInstances = { t.model, lpChar }
    end
    internalRay = true
    local ok, res = pcall(function() return Workspace:Raycast(from, to - from, rayParams) end)
    internalRay = false
    return ok and res ~= nil
end

-- bones: Head, Neck (just under the head), Chest (UpperTorso), HumanoidRootPart
local function bonePos(ch, boneName)
    if boneName == "Neck" then
        local head = ch:FindFirstChild("Head", true)
        local up = ch:FindFirstChild("UpperTorso", true) or ch:FindFirstChild("Torso", true)
        if head and up then
            return head.Position:Lerp(up.Position, 0.22)
        end
        return head and head.Position or nil
    elseif boneName == "Chest" then
        local up = ch:FindFirstChild("UpperTorso", true) or ch:FindFirstChild("Torso", true)
        if up then return up.Position end
    end
    local p = ch:FindFirstChild(boneName, true) or ch:FindFirstChild("Head", true) or ch:FindFirstChild("HumanoidRootPart")
    return p and p.Position or nil
end

local function findTarget(boneName, fovPx, useFov)
    local cam = Workspace.CurrentCamera
    if not cam then return nil end
    local vp = cam.ViewportSize
    local cx, cy = vp.X / 2, vp.Y / 2
    local best, bd, bestPos = nil, math.huge, nil
    local maxDist = tonumber(C.aimDist) or 600
    local doPredict = C.predict == true
    local bspeed = math.max(tonumber(C.bulletSpeed) or 500, 100)
    for _, t in ipairs(getTargets()) do
        if passFilters(t) then
            local tp, vel
            if t.isCar then
                tp = t.part.Position
                vel = Vector3.zero
                pcall(function() vel = t.part.AssemblyLinearVelocity end)
            else
                tp = bonePos(t.ch, boneName)
                if tp then
                    local hrp = t.ch:FindFirstChild("HumanoidRootPart")
                    if hrp then pcall(function() vel = hrp.AssemblyLinearVelocity end) end
                end
            end
            if tp then
                local dist = (tp - cam.CFrame.Position).Magnitude
                if dist <= maxDist then
                    if doPredict and vel and vel.Magnitude > 1 then
                        local ft = math.min(dist / bspeed, 0.6)
                        tp = tp + vel * ft
                    end
                    local sp, on = cam:WorldToViewportPoint(tp)
                    if on and sp.Z > 0 then
                        local d2 = (Vector2.new(sp.X, sp.Y) - Vector2.new(cx, cy)).Magnitude
                        if (not useFov) or d2 <= fovPx then
                            if d2 < bd then
                                local blocked = false
                                if C.wallCheck and not C.wallShoot then
                                    blocked = wallBlocked(cam.CFrame.Position, tp, t)
                                end
                                if not blocked then best, bd, bestPos = t, d2, tp end
                            end
                        end
                    end
                end
            end
        end
    end
    return best, bestPos
end

-- Auto Shoot v2 / Rage targeting: ignores the FOV circle. Picks the target closest to the crosshair on screen;
-- if nobody is on screen, falls back to the closest target by 3D distance within Aim Max Distance.
local function findAutoTarget(boneName)
    local cam = Workspace.CurrentCamera
    if not cam then return nil end
    local vp = cam.ViewportSize
    local cx, cy = vp.X / 2, vp.Y / 2
    local maxDist = tonumber(C.aimDist) or 600
    local doPredict = C.predict == true
    local bspeed = math.max(tonumber(C.bulletSpeed) or 500, 100)
    local bestOn, bdOn, posOn = nil, math.huge, nil
    local bestNear, bdist, posNear = nil, math.huge, nil
    for _, t in ipairs(getTargets()) do
        if passFilters(t) then
            local tp, vel
            if t.isCar then
                tp = t.part.Position
                vel = Vector3.zero
                pcall(function() vel = t.part.AssemblyLinearVelocity end)
            else
                tp = bonePos(t.ch, boneName)
                if tp then
                    local hrp = t.ch:FindFirstChild("HumanoidRootPart")
                    if hrp then pcall(function() vel = hrp.AssemblyLinearVelocity end) end
                end
            end
            if tp then
                local dist = (tp - cam.CFrame.Position).Magnitude
                if dist <= maxDist then
                    if doPredict and vel and vel.Magnitude > 1 then
                        local ft = math.min(dist / bspeed, 0.6)
                        tp = tp + vel * ft
                    end
                    local blocked = false
                    if C.wallCheck and not C.wallShoot then
                        blocked = wallBlocked(cam.CFrame.Position, tp, t)
                    end
                    if not blocked then
                        local sp, on = cam:WorldToViewportPoint(tp)
                        if on and sp.Z > 0 then
                            local d2 = (Vector2.new(sp.X, sp.Y) - Vector2.new(cx, cy)).Magnitude
                            if d2 < bdOn then bestOn, bdOn, posOn = t, d2, tp end
                        end
                        if dist < bdist then bestNear, bdist, posNear = t, dist, tp end
                    end
                end
            end
        end
    end
    if bestOn then return bestOn, posOn end
    return bestNear, posNear
end

-- pixel aim: sample the target's whole on-screen box (all parts: head, arm sticking out of cover, leg...)
-- and pick the visible pixel nearest to the crosshair
local pixelParams = RaycastParams.new()
if not pcall(function() pixelParams.FilterType = Enum.RaycastFilterType.Exclude end) then
    pcall(function() pixelParams.FilterType = Enum.RaycastFilterType.Blacklist end)
end

local function pixelAimPoint(cam, ch, fallback)
    local vp = cam.ViewportSize
    local center = Vector2.new(vp.X / 2, vp.Y / 2)
    local x1, y1, x2, y2 = nil, nil, nil, nil
    pcall(function()
        local cf, size = ch:GetBoundingBox()
        local hs = size * 0.5
        local loX, loY, hiX, hiY = math.huge, math.huge, -math.huge, -math.huge
        local any = false
        for _, sx in ipairs({ -1, 1 }) do
            for _, sy in ipairs({ -1, 1 }) do
                for _, sz in ipairs({ -1, 1 }) do
                    local wp = cf:PointToWorldSpace(Vector3.new(hs.X * sx, hs.Y * sy, hs.Z * sz))
                    local sp = cam:WorldToViewportPoint(wp)
                    if sp.Z > 0 then
                        any = true
                        if sp.X < loX then loX = sp.X end
                        if sp.X > hiX then hiX = sp.X end
                        if sp.Y < loY then loY = sp.Y end
                        if sp.Y > hiY then hiY = sp.Y end
                    end
                end
            end
        end
        if any then
            x1, y1, x2, y2 = loX - 3, loY - 3, hiX + 3, hiY + 3
        end
    end)
    if not x1 then
        local head = ch:FindFirstChild("Head", true)
        local hrp = ch:FindFirstChild("HumanoidRootPart")
        if not (head and hrp) then return fallback end
        local okT, topV = pcall(function() return cam:WorldToViewportPoint(head.Position + Vector3.new(0, 0.6, 0)) end)
        local okB, botV = pcall(function() return cam:WorldToViewportPoint(hrp.Position - Vector3.new(0, 3.0, 0)) end)
        if not (okT and okB and topV.Z > 0 and botV.Z > 0) then return fallback end
        local cxm = (topV.X + botV.X) / 2
        local hh = math.clamp(math.abs(botV.Y - topV.Y), 6, 2200)
        x1, x2 = cxm - hh * 0.25, cxm + hh * 0.25
        y1, y2 = math.min(topV.Y, botV.Y), math.max(topV.Y, botV.Y)
    end
    local w = math.clamp(x2 - x1, 4, 900)
    local h = math.clamp(y2 - y1, 8, 1400)
    local bx = (x1 + x2) / 2 - w / 2
    local by = (y1 + y2) / 2 - h / 2
    local cols = math.clamp(math.ceil(w / 22), 3, 14)
    local rows = math.clamp(math.ceil(h / 22), 3, 20)
    pixelParams.FilterDescendantsInstances = LP.Character and { LP.Character } or {}
    local bestHit, bestHitD = nil, math.huge
    local bestAir, bestAirD = nil, math.huge
    local fallbackDist = (fallback - cam.CFrame.Position).Magnitude
    internalRay = true
    for r = 0, rows - 1 do
        for c = 0, cols - 1 do
            local px = bx + w * (c + 0.5) / cols
            local py = by + h * (r + 0.5) / rows
            local okRay, ray = pcall(function() return cam:ViewportPointToRay(px, py) end)
            if okRay and ray and ray.Direction.Magnitude > 0.001 then
                local dir = ray.Direction.Unit
                local okc, hit = pcall(function() return Workspace:Raycast(ray.Origin, dir * (fallbackDist + 6), pixelParams) end)
                if okc then
                    local d2 = (Vector2.new(px, py) - center).Magnitude
                    if hit and hit.Instance and hit.Instance:IsDescendantOf(ch) then
                        if d2 < bestHitD then bestHitD = d2; bestHit = hit.Position end
                    elseif hit == nil then
                        if d2 < bestAirD then bestAirD = d2; bestAir = ray.Origin + dir * fallbackDist end
                    end
                end
            end
        end
    end
    internalRay = false
    return bestHit or bestAir or fallback
end

-- ====================== SILENT AIM HOOK ======================
local silentPos = nil
local silentChar = nil
local lastShotInput = 0
local fakeParams = nil
local hookOK = false
do
    if type(hookmetamethod) == "function" and type(newcclosure) == "function" and type(getnamecallmethod) == "function" then
        hookOK = pcall(function()
            local old
            old = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
                local m = getnamecallmethod()
                -- early time-window check: no table.pack / arg parsing for the 99% of raycasts that are not shots
                if (silentPos or C.noSpread == true) and not internalRay and (os.clock() - lastShotInput) < 0.3 and (m == "Raycast" or m == "FindPartOnRay" or m == "FindPartOnRayWithIgnoreList" or m == "FindPartOnRayWithWhitelist") then
                    local cam = Workspace.CurrentCamera
                    local look = cam and cam.CFrame.LookVector or Vector3.new(0, 0, -1)
                    local camPos = cam and cam.CFrame.Position or Vector3.new(0, 0, 0)
                    local args = table.pack(...)
                    local isRaycast = (m == "Raycast")
                    local origin, dirv
                    if isRaycast then
                        origin, dirv = args[1], args[2]
                    else
                        local ray = args[1]
                        if typeof(ray) == "Ray" then origin, dirv = ray.Origin, ray.Direction end
                    end
                    if typeof(origin) == "Vector3" and typeof(dirv) == "Vector3" and dirv.Magnitude > 0.1 then
                        local dirU = dirv.Unit
                        -- only steal real bullet rays: fired while shooting, long, from near the player, along the camera look
                        local isShot = (os.clock() - lastShotInput) < 0.3 and dirv.Magnitude >= 20 and dirU:Dot(look) >= 0.88 and (origin - camPos).Magnitude < 45
                        if isShot then
                            if not silentPos then
                                -- No Spread: aim exactly at the point the camera crosshair rests on (no cone, no self-hit)
                                if C.noSpread then
                                    local aimPoint = nil
                                    internalRay = true
                                    pcall(function()
                                        pixelParams.FilterDescendantsInstances = LP.Character and { LP.Character } or {}
                                        local res = Workspace:Raycast(camPos, look * 2000, pixelParams)
                                        if res then aimPoint = res.Position end
                                    end)
                                    internalRay = false
                                    if aimPoint == nil then aimPoint = camPos + look * 2000 end
                                    local nd2 = aimPoint - origin
                                    if nd2.Magnitude > 0.1 then
                                        nd2 = nd2.Unit * dirv.Magnitude
                                        if isRaycast then
                                            args[2] = nd2
                                        else
                                            args[1] = Ray.new(origin, nd2)
                                        end
                                        return old(self, table.unpack(args, 1, args.n))
                                    end
                                end
                                return old(self, ...)
                            end
                            -- wallbang: fabricate a hit on the target part, ignoring walls between you and the target
                            if C.wallShoot and m == "Raycast" and silentChar and silentChar.Parent then
                                local toCam = origin - silentPos
                                if toCam.Magnitude > 0.1 then
                                    local u = toCam.Unit
                                    if not fakeParams then
                                        fakeParams = RaycastParams.new()
                                        if not pcall(function() fakeParams.FilterType = Enum.RaycastFilterType.Exclude end) then
                                            pcall(function() fakeParams.FilterType = Enum.RaycastFilterType.Blacklist end)
                                        end
                                    end
                                    fakeParams.FilterDescendantsInstances = LP.Character and { LP.Character } or {}
                                    internalRay = true
                                    local hitRes = nil
                                    for _, back in ipairs({ 1.6, 2.6, 0.8, 3.6 }) do
                                        local startP = silentPos + u * back
                                        local okr, res = pcall(function() return Workspace:Raycast(startP, -u * (back + 0.8), fakeParams) end)
                                        if okr and res and res.Instance and res.Instance:IsDescendantOf(silentChar) then
                                            hitRes = res
                                            break
                                        end
                                    end
                                    internalRay = false
                                    if hitRes then
                                        return hitRes
                                    end
                                end
                            end
                            local nd = silentPos - origin
                            if nd.Magnitude > 0.1 then
                                if isRaycast then
                                    args[2] = nd.Unit * dirv.Magnitude
                                else
                                    args[1] = Ray.new(origin, nd.Unit * dirv.Magnitude)
                                end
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

-- sky color presets ("Default" = index 1 → untouched)
local SKY_COLORS = {
    Color3.fromRGB(150, 180, 255), -- Blue
    Color3.fromRGB(255, 160, 100), -- Sunset
    Color3.fromRGB(255, 90, 100),  -- Crimson
    Color3.fromRGB(170, 120, 255), -- Violet
    Color3.fromRGB(100, 225, 170), -- Emerald
    Color3.fromRGB(40, 55, 120),   -- Night
    Color3.fromRGB(255, 205, 100), -- Gold
}
local skyAtm, skyAtmOrig, skyAtmOwned = nil, nil, false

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

        local fogActive = C.noFog or C.fogEdit
        if C.noFog then
            Lighting.FogEnd = 100000000
            Lighting.FogStart = 0
        elseif fogActive then
            local density = tonumber(C.fogDensity) or 0.15
            local fe = math.clamp(30 / math.max(density, 0.005), 10, 100000000)
            Lighting.FogEnd = fe
            Lighting.FogStart = fe * 0.3
            Lighting.FogColor = origLight.fogColor:Lerp(Color3.fromRGB(215, 222, 230), math.clamp(tonumber(C.fogHaze) or 0, 0, 1))
        else
            Lighting.FogEnd = origLight.fogEnd
            Lighting.FogStart = origLight.fogStart
            Lighting.FogColor = origLight.fogColor
        end

        -- sky color: tints the sky through an Atmosphere (created on demand, restored on Default)
        pcall(function()
            if not skyAtm or not skyAtm.Parent then
                skyAtm = Lighting:FindFirstChildOfClass("Atmosphere")
                if skyAtm then
                    skyAtmOwned = false
                    skyAtmOrig = { Color = skyAtm.Color, Density = skyAtm.Density, Haze = skyAtm.Haze, Glare = skyAtm.Glare, Offset = skyAtm.Offset, Decay = skyAtm.Decay }
                end
            end
            local scIdx = math.clamp(math.floor(tonumber(C.skycolor) or 1), 1, #OPTS.skycolor)
            local scCol = (scIdx > 1) and SKY_COLORS[scIdx - 1] or nil
            if scCol then
                if not skyAtm or not skyAtm.Parent then
                    local a = Instance.new("Atmosphere")
                    a.Parent = Lighting
                    skyAtm = a
                    skyAtmOwned = true
                    skyAtmOrig = { Color = a.Color, Density = a.Density, Haze = a.Haze, Glare = a.Glare, Offset = a.Offset, Decay = a.Decay }
                end
                if skyAtm and skyAtm.Parent then
                    skyAtm.Color = scCol
                    skyAtm.Density = 0.32
                    skyAtm.Haze = 1.0
                    skyAtm.Glare = 0.1
                    skyAtm.Offset = 0.1
                    skyAtm.Decay = 0.45
                end
            elseif skyAtm and skyAtm.Parent then
                if skyAtmOwned then
                    skyAtm:Destroy()
                    skyAtm = nil
                    skyAtmOrig = nil
                elseif skyAtmOrig then
                    skyAtm.Color = skyAtmOrig.Color
                    skyAtm.Density = skyAtmOrig.Density
                    skyAtm.Haze = skyAtmOrig.Haze
                    skyAtm.Glare = skyAtmOrig.Glare
                    skyAtm.Offset = skyAtmOrig.Offset
                    skyAtm.Decay = skyAtmOrig.Decay
                end
            end
        end)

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

-- ====================== FPS OPTIMIZER ======================
-- Light: particle/beam/trail/smoke/fire off + lamp shadows off
-- Medium: + decals/textures hidden and part materials flattened
-- Strong: + all lights off
local opt = {
    fx = {}, tex = {}, mat = {}, lights = {},
    active = false, mode = 0,
    done = setmetatable({}, { __mode = "k" }),
}

local function optRestore()
    for _, it in ipairs(opt.fx) do
        if it.obj and it.obj.Parent then pcall(function() it.obj.Enabled = it.v end) end
    end
    for _, it in ipairs(opt.tex) do
        if it.obj and it.obj.Parent then pcall(function() it.obj.Transparency = it.v end) end
    end
    for _, it in ipairs(opt.mat) do
        if it.obj and it.obj.Parent then pcall(function() it.obj.Material = it.v end) end
    end
    for _, it in ipairs(opt.lights) do
        if it.obj and it.obj.Parent then
            pcall(function() it.obj.Enabled = it.en end)
            pcall(function() it.obj.Shadows = it.sh end)
        end
    end
    opt.fx, opt.tex, opt.mat, opt.lights = {}, {}, {}, {}
    opt.done = setmetatable({}, { __mode = "k" })
    opt.active = false
    opt.mode = 0
end

local function applyOptimizer()
    local mode = C.fpsOpt and math.floor(tonumber(C.fpsOptMode) or 1) or 0
    if mode < 1 then
        if opt.active then optRestore() end
        return
    end
    if opt.active and opt.mode ~= mode then optRestore() end
    opt.active = true
    opt.mode = mode
    local lpChar = LP.Character
    pcall(function()
        for _, d in ipairs(Workspace:GetDescendants()) do
            if not opt.done[d] then
                local skip = lpChar ~= nil and d:IsDescendantOf(lpChar)
                if not skip then
                    local cn = d.ClassName
                    if cn == "ParticleEmitter" or cn == "Beam" or cn == "Trail" or cn == "Smoke" or cn == "Fire" or cn == "Sparkles" then
                        if d.Enabled then
                            opt.done[d] = true
                            opt.fx[#opt.fx + 1] = { obj = d, v = d.Enabled }
                            pcall(function() d.Enabled = false end)
                        end
                    elseif cn == "Light" or cn == "PointLight" or cn == "SpotLight" or cn == "SurfaceLight" then
                        local en, sh = d.Enabled, d.Shadows
                        local killEn = (mode >= 3) and en
                        if en or sh then
                            opt.done[d] = true
                            opt.lights[#opt.lights + 1] = { obj = d, en = en, sh = sh }
                            if sh then pcall(function() d.Shadows = false end) end
                            if killEn then pcall(function() d.Enabled = false end) end
                        end
                    elseif mode >= 2 and (cn == "Decal" or cn == "Texture") then
                        if d.Transparency < 1 then
                            opt.done[d] = true
                            opt.tex[#opt.tex + 1] = { obj = d, v = d.Transparency }
                            pcall(function() d.Transparency = 1 end)
                        end
                    elseif mode >= 2 and d:IsA("BasePart") then
                        local m = d.Material
                        if m ~= Enum.Material.SmoothPlastic and m ~= Enum.Material.Plastic and m ~= Enum.Material.Neon then
                            opt.done[d] = true
                            opt.mat[#opt.mat + 1] = { obj = d, v = m }
                            pcall(function() d.Material = Enum.Material.SmoothPlastic end)
                        end
                    end
                end
            end
        end
    end)
end

-- ====================== PROMPTS / AURA / FARM ======================
local prompts = {}
local promptSet = {}
local lastPromptFire = 0
local auraTargetPos = nil

local function zeroPrompt(p)
    if C.fastPrompt or C.instaLoot or C.fastBatch then
        pcall(function()
            if p and p.Parent and p.HoldDuration > 0 then p.HoldDuration = 0 end
        end)
    end
end

local function addPrompt(p)
    if not promptSet[p] then
        promptSet[p] = true
        prompts[#prompts + 1] = p
    end
    zeroPrompt(p)
end

-- full Workspace scan happens only once at start; after that the list is maintained by
-- Workspace.DescendantAdded / DescendantRemoving (no more GetDescendants() every 1.2s)
local function scanPromptsFull()
    local list, set = {}, {}
    pcall(function()
        for _, d in ipairs(Workspace:GetDescendants()) do
            if d:IsA("ProximityPrompt") and not set[d] then
                set[d] = true
                list[#list + 1] = d
            end
        end
    end)
    if #list > 0 then
        prompts = list
        promptSet = set
    end
    for _, p in ipairs(prompts) do zeroPrompt(p) end
end

-- light pass: prune dead prompts + keep HoldDuration at 0 for every known prompt
local function scanPrompts()
    local list, set = {}, {}
    for _, p in ipairs(prompts) do
        if p.Parent then
            list[#list + 1] = p
            set[p] = true
        end
    end
    prompts = list
    promptSet = set
    for _, p in ipairs(list) do zeroPrompt(p) end
end

pcall(function()
    Workspace.DescendantAdded:Connect(function(d)
        if unloaded then return end
        if d:IsA("ProximityPrompt") then addPrompt(d) end
    end)
    Workspace.DescendantRemoving:Connect(function(d)
        if promptSet[d] then promptSet[d] = nil end
    end)
end)

local function promptPos(p)
    local par = p.Parent
    if not par then return nil end
    local part = par:IsA("BasePart") and par or par:FindFirstChildWhichIsA("BasePart", true)
    return part and part.Position or nil
end

local function allowPrompt(p)
    return p ~= nil and p.Parent ~= nil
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

-- E press -> instantly fire the nearest prompt (no holding E)
local function triggerNearPrompt(radius)
    local hrp = getHRP()
    if not hrp then return false end
    local best, bd = nil, math.huge
    for _, p in ipairs(prompts) do
        if p.Parent and p.Enabled then
            local pp = promptPos(p)
            if pp then
                local d = (pp - hrp.Position).Magnitude
                if d <= radius and d < bd then
                    best, bd = p, d
                end
            end
        end
    end
    if best then
        pcall(function() best.HoldDuration = 0 end)
        firePrompt(best)
        return true
    end
    return false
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
local WHITE = Color3.fromRGB(255, 255, 255)
local COL = {
    bg = Color3.fromRGB(30, 30, 84), bg2 = Color3.fromRGB(19, 21, 58), bar = Color3.fromRGB(19, 21, 58),
    side = Color3.fromRGB(100, 74, 220), side2 = Color3.fromRGB(56, 98, 230),
    card = Color3.fromRGB(46, 46, 116), stroke = Color3.fromRGB(86, 86, 170),
    chip = Color3.fromRGB(36, 36, 96), off = Color3.fromRGB(74, 76, 140),
    text = Color3.fromRGB(240, 242, 255), muted = Color3.fromRGB(170, 176, 225),
    blue = Color3.fromRGB(164, 152, 255), green = Color3.fromRGB(70, 225, 140),
    red = Color3.fromRGB(255, 100, 110), grid = Color3.fromRGB(46, 46, 116),
}

-- interface color presets (Settings -> Menu Color)
local THEMES = {
    { bg = Color3.fromRGB(30, 30, 84), bg2 = Color3.fromRGB(19, 21, 58), side = Color3.fromRGB(100, 74, 220), side2 = Color3.fromRGB(56, 98, 230), accent = Color3.fromRGB(164, 152, 255) },
    { bg = Color3.fromRGB(16, 30, 70), bg2 = Color3.fromRGB(10, 18, 46), side = Color3.fromRGB(38, 100, 210), side2 = Color3.fromRGB(30, 64, 176), accent = Color3.fromRGB(96, 168, 255) },
    { bg = Color3.fromRGB(12, 40, 54), bg2 = Color3.fromRGB(8, 24, 36), side = Color3.fromRGB(24, 128, 156), side2 = Color3.fromRGB(20, 86, 138), accent = Color3.fromRGB(86, 220, 238) },
    { bg = Color3.fromRGB(16, 44, 36), bg2 = Color3.fromRGB(10, 26, 22), side = Color3.fromRGB(32, 138, 100), side2 = Color3.fromRGB(24, 92, 84), accent = Color3.fromRGB(86, 230, 156) },
    { bg = Color3.fromRGB(48, 22, 56), bg2 = Color3.fromRGB(30, 14, 38), side = Color3.fromRGB(156, 62, 188), side2 = Color3.fromRGB(108, 52, 156), accent = Color3.fromRGB(255, 138, 224) },
    { bg = Color3.fromRGB(54, 20, 32), bg2 = Color3.fromRGB(34, 12, 20), side = Color3.fromRGB(176, 52, 74), side2 = Color3.fromRGB(116, 38, 68), accent = Color3.fromRGB(255, 116, 128) },
    { bg = Color3.fromRGB(52, 34, 18), bg2 = Color3.fromRGB(34, 20, 10), side = Color3.fromRGB(198, 116, 32), side2 = Color3.fromRGB(136, 74, 30), accent = Color3.fromRGB(255, 188, 86) },
    { bg = Color3.fromRGB(24, 24, 32), bg2 = Color3.fromRGB(15, 15, 21), side = Color3.fromRGB(74, 78, 96), side2 = Color3.fromRGB(46, 48, 62), accent = Color3.fromRGB(214, 220, 240) },
}

local function applyTheme()
    local th = THEMES[math.clamp(math.floor(tonumber(C.theme) or 1), 1, #THEMES)]
    COL.bg = th.bg
    COL.bg2 = th.bg2
    COL.bar = th.bg2
    COL.side = th.side
    COL.side2 = th.side2
    COL.card = th.bg:Lerp(WHITE, 0.09)
    COL.stroke = th.bg:Lerp(WHITE, 0.26)
    COL.chip = th.bg:Lerp(th.side, 0.32)
    COL.off = th.bg:Lerp(WHITE, 0.22)
    COL.text = Color3.fromRGB(240, 242, 255)
    COL.muted = th.bg:Lerp(WHITE, 0.55)
    COL.blue = th.accent
    COL.green = Color3.fromRGB(70, 225, 140)
    COL.red = Color3.fromRGB(255, 100, 110)
    COL.grid = COL.card
end

local function N(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props) do o[k] = v end
    if parent then o.Parent = parent end
    return o
end

local function corner(o, r)
    return N("UICorner", { CornerRadius = UDim.new(0, r) }, o)
end

-- FOV circles: pure GUI rings (no Drawing API -> can't duplicate or leak between places / rebuilds)
local FOV_COLORS = {
    Color3.fromRGB(52, 120, 246),  -- Blue
    Color3.fromRGB(255, 255, 255), -- White
    Color3.fromRGB(255, 130, 220), -- Pink
    Color3.fromRGB(165, 110, 255), -- Purple
    Color3.fromRGB(80, 220, 240),  -- Cyan
    Color3.fromRGB(90, 230, 140),  -- Green
    Color3.fromRGB(255, 95, 95),   -- Red
    Color3.fromRGB(255, 200, 80),  -- Gold
    Color3.fromRGB(255, 150, 70),  -- Orange
}
local fovLayer, fovRingSilent, fovStrokeS, fovRingAim, fovStrokeA
do
    local prev = PARENT:FindFirstChild("RobRushFov")
    if prev then prev:Destroy() end
    fovLayer = N("Frame", { Name = "RobRushFov", Size = UDim2.fromOffset(1, 1), BackgroundTransparency = 1, ClipsDescendants = false }, PARENT)
    local function ring()
        local f = N("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(0, 0), Size = UDim2.fromOffset(0, 0),
            BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false, Active = false,
        }, fovLayer)
        N("UICorner", { CornerRadius = UDim.new(1, 0) }, f)
        local st = N("UIStroke", { Color = Color3.fromRGB(255, 255, 255), Thickness = 1.5, Transparency = 0.1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, f)
        return f, st
    end
    fovRingSilent, fovStrokeS = ring()
    fovRingAim, fovStrokeA = ring()
end

local function updateFov()
    if not fovLayer or not fovLayer.Parent then return end
    local cam = Workspace.CurrentCamera
    if not cam then return end
    local vp = cam.ViewportSize
    fovLayer.Size = UDim2.fromOffset(vp.X, vp.Y)
    local ox, oy = 0, 0
    pcall(function()
        local ap = fovLayer.AbsolutePosition
        ox, oy = ap.X, ap.Y
    end)
    local cx, cy = vp.X / 2 - ox, vp.Y / 2 - oy
    -- exact crosshair position (point straight ahead of the camera) in the layer's GUI space
    pcall(function()
        local sp = cam:WorldToScreenPoint(cam.CFrame.Position + cam.CFrame.LookVector * 50)
        if sp and sp.Z > 0 then
            cx = sp.X - ox
            cy = sp.Y - oy
        end
    end)
    local function pickColor(v, fallback)
        local i = math.clamp(math.floor(tonumber(v) or fallback), 1, #FOV_COLORS)
        return FOV_COLORS[i] or FOV_COLORS[fallback] or FOV_COLORS[1]
    end
    if fovRingSilent then
        local on = C.silent == true and C.silentFovCircle == true
        fovRingSilent.Visible = on
        if on then
            local r = math.clamp(tonumber(C.silentFov) or 140, 5, 2000)
            fovRingSilent.Size = UDim2.fromOffset(r * 2, r * 2)
            fovRingSilent.Position = UDim2.fromOffset(cx, cy)
            fovStrokeS.Color = pickColor(C.silentFovColor, 1)
        end
    end
    if fovRingAim then
        local on = C.aimbot == true and C.aimFovCircle == true
        fovRingAim.Visible = on
        if on then
            local r = math.clamp(tonumber(C.aimFov) or 160, 5, 2000)
            fovRingAim.Size = UDim2.fromOffset(r * 2, r * 2)
            fovRingAim.Position = UDim2.fromOffset(cx, cy)
            fovStrokeA.Color = pickColor(C.aimFovColor, 2)
        end
    end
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
    if fovLayer then pcall(function() fovLayer:Destroy() end); fovLayer = nil end
    if root then root:Destroy() end
    if logoBtn then logoBtn:Destroy() end
    G.__RRHUB_UIROOT = nil
    G.__RRHUB_LOGO = nil
end

local function rebuildUI()
    for _, c in ipairs(buildConns) do pcall(function() c:Disconnect() end) end
    buildConns = {}
    for k in pairs(statusSet) do statusSet[k] = nil end
    for k in pairs(captures) do captures[k] = nil end
    for k in pairs(lastStatus) do lastStatus[k] = nil end
    if root then root:Destroy(); root = nil end
    if logoBtn then logoBtn:Destroy(); logoBtn = nil end
    return
end

local function buildUI()
    if root then root:Destroy() end
    if logoBtn then logoBtn:Destroy() end
    for k in pairs(statusSet) do statusSet[k] = nil end
    for k in pairs(captures) do captures[k] = nil end
    for k in pairs(lastStatus) do lastStatus[k] = nil end
    for k in pairs(toggleRefs) do toggleRefs[k] = nil end
    applyTheme()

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
    corner(root, 14)
    G.__RRHUB_UIROOT = root
    N("UIStroke", { Color = COL.stroke, Thickness = 1, Transparency = 0.3 }, root)
    N("UIGradient", { Rotation = 30, Color = ColorSequence.new(COL.bg2, COL.bg) }, root)
    uiScale = N("UIScale", { Scale = C.scale }, root)

    pagesRef = {}
    navRef = {}
    local rowIndex = {}
    local pageOfSc = {}
    local searchText = ""
    local applyFilter = nil
    local activeGroup = nil
    local fmeta = {}

    local SIDE = 160

    -- ---------- sidebar (violet -> blue gradient like the reference) ----------
    local sideBg = N("Frame", { Size = UDim2.fromOffset(SIDE, H), BackgroundColor3 = COL.side, BorderSizePixel = 0 }, root)
    N("UIGradient", { Rotation = 65, Color = ColorSequence.new(COL.side, COL.side2) }, sideBg)

    -- drag handle over the brand block
    do
        local draghandle = N("Frame", { Position = UDim2.fromOffset(0, 0), Size = UDim2.fromOffset(SIDE, 54), BackgroundTransparency = 1, Active = true }, sideBg)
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

    -- brand: ID tile + IDCheats + RobRush + telegram link (click copies)
    local brand = N("Frame", { Position = UDim2.fromOffset(12, 9), Size = UDim2.fromOffset(32, 32), BackgroundColor3 = COL.bg, BackgroundTransparency = 0.25, BorderSizePixel = 0 }, sideBg)
    corner(brand, 9)
    N("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextSize = 13, Text = "ID", TextColor3 = WHITE }, brand)
    N("TextLabel", {
        Position = UDim2.fromOffset(52, 6), Size = UDim2.fromOffset(104, 15), BackgroundTransparency = 1,
        Font = Enum.Font.GothamBold, TextSize = 14, Text = BRAND, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left,
    }, sideBg)
    N("TextLabel", {
        Position = UDim2.fromOffset(52, 21), Size = UDim2.fromOffset(104, 12), BackgroundTransparency = 1,
        Font = Enum.Font.Gotham, TextSize = 9, Text = GAME_NAME, TextColor3 = COL.text, TextXAlignment = Enum.TextXAlignment.Left,
    }, sideBg)
    local tgLink = N("TextButton", {
        Position = UDim2.fromOffset(52, 33), Size = UDim2.fromOffset(104, 13), BackgroundTransparency = 1,
        Text = TG_LINK, Font = Enum.Font.Gotham, TextSize = 9, TextColor3 = COL.text, TextXAlignment = Enum.TextXAlignment.Left, AutoButtonColor = false,
    }, sideBg)
    tgLink.MouseButton1Click:Connect(function()
        pcall(function() if type(setclipboard) == "function" then setclipboard(TG_LINK) end end)
        tgLink.Text = T("Copied")
        task.delay(1.2, function() pcall(function() tgLink.Text = TG_LINK end) end)
    end)

    -- search
    local searchBox = N("TextBox", {
        Position = UDim2.fromOffset(10, 54), Size = UDim2.fromOffset(SIDE - 20, 26),
        BackgroundColor3 = COL.bg, BackgroundTransparency = 0.68, BorderSizePixel = 0,
        Font = Enum.Font.Gotham, TextSize = 11, Text = "", PlaceholderText = T("Search"), PlaceholderColor3 = COL.muted,
        TextColor3 = COL.text, TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false,
    }, sideBg)
    corner(searchBox, 7)
    N("UIPadding", { PaddingLeft = UDim.new(0, 10) }, searchBox)
    searchBox:GetPropertyChangedSignal("Text"):Connect(function()
        searchText = string.lower(searchBox.Text)
        if applyFilter then pcall(applyFilter, curTab) end
    end)

    -- tabs
    local TABS = {
        { id = "visuals", name = "Visuals", ic = "V" },
        { id = "aim", name = "Aim", ic = "A" },
        { id = "rage", name = "Rage", ic = "R" },
        { id = "settings", name = "Settings", ic = "S" },
    }
    local TAB_TITLES = {}
    for i, tb in ipairs(TABS) do
        TAB_TITLES[tb.id] = tb.name
        local item = N("TextButton", {
            Position = UDim2.fromOffset(8, 90 + (i - 1) * 34), Size = UDim2.fromOffset(SIDE - 16, 30),
            BackgroundColor3 = COL.bg, BackgroundTransparency = 1, BorderSizePixel = 0, Text = "", AutoButtonColor = false,
        }, sideBg)
        corner(item, 8)
        local icon = N("Frame", { Position = UDim2.fromOffset(6, 6), Size = UDim2.fromOffset(18, 18), BackgroundColor3 = COL.bg, BackgroundTransparency = 0.25, BorderSizePixel = 0 }, item)
        corner(icon, 5)
        N("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextSize = 10, Text = tb.ic, TextColor3 = COL.text }, icon)
        local lbl = N("TextLabel", {
            Position = UDim2.fromOffset(32, 0), Size = UDim2.new(1, -38, 1, 0), BackgroundTransparency = 1,
            Font = Enum.Font.GothamSemibold, TextSize = 12, Text = T(tb.name), TextColor3 = COL.text, TextXAlignment = Enum.TextXAlignment.Left,
        }, item)
        navRef[tb.id] = { item = item, icon = icon, label = lbl }
    end

    -- profile (sidebar bottom) + quick language chip
    local av = N("Frame", { Position = UDim2.fromOffset(10, H - 46), Size = UDim2.fromOffset(28, 28), BackgroundColor3 = COL.bg, BackgroundTransparency = 0.25, BorderSizePixel = 0 }, sideBg)
    corner(av, 8)
    local avImg = N("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Crop, Image = "" }, av)
    corner(avImg, 8)
    pcall(function()
        local thumb = Players:GetUserThumbnailAsync(LP.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size48x48)
        if thumb then avImg.Image = thumb end
    end)
    local pdot = N("Frame", { Position = UDim2.fromOffset(30, H - 28), Size = UDim2.fromOffset(8, 8), BackgroundColor3 = COL.green, BorderSizePixel = 0 }, sideBg)
    corner(pdot, 4)
    N("TextLabel", {
        Position = UDim2.fromOffset(44, H - 44), Size = UDim2.fromOffset(78, 14), BackgroundTransparency = 1,
        Font = Enum.Font.GothamBold, TextSize = 11, Text = LP.DisplayName, TextColor3 = COL.text,
        TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
    }, sideBg)
    N("TextLabel", {
        Position = UDim2.fromOffset(44, H - 30), Size = UDim2.fromOffset(78, 12), BackgroundTransparency = 1,
        Font = Enum.Font.Gotham, TextSize = 9, Text = "@" .. LP.Name, TextColor3 = COL.muted,
        TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
    }, sideBg)
    local langBtn = N("TextButton", {
        Position = UDim2.fromOffset(SIDE - 38, H - 38), Size = UDim2.fromOffset(30, 18),
        BackgroundColor3 = COL.bg, BackgroundTransparency = 0.25, BorderSizePixel = 0, Text = "", AutoButtonColor = false,
    }, sideBg)
    corner(langBtn, 5)
    N("TextLabel", {
        Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 9,
        Text = (C.lang == "ru") and "RU" or "EN", TextColor3 = COL.text,
    }, langBtn)
    langBtn.MouseButton1Click:Connect(function()
        C.lang = (C.lang == "ru") and "en" or "ru"
        C.langIdx = (C.lang == "ru") and 2 or 1
        save()
        task.defer(function() pcall(rebuildUI) end)
    end)

    -- ---------- top bar: page title + window buttons ----------
    local pageTitle = N("TextLabel", {
        Position = UDim2.fromOffset(SIDE + 16, 15), Size = UDim2.fromOffset(220, 24), BackgroundTransparency = 1,
        Font = Enum.Font.GothamBold, TextSize = 18, Text = "", TextColor3 = COL.text, TextXAlignment = Enum.TextXAlignment.Left,
    }, root)
    -- version badge (top-right, left of the window buttons)
    N("TextLabel", {
        AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -76, 0, 19), Size = UDim2.fromOffset(90, 14), BackgroundTransparency = 1,
        Font = Enum.Font.GothamSemibold, TextSize = 10, Text = "v" .. VERSION .. "  |  " .. BRAND, TextColor3 = COL.muted,
        TextXAlignment = Enum.TextXAlignment.Right,
    }, root)
    local function winBtn(posX, glyph, fn, danger)
        local b = N("TextButton", {
            AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, posX, 0, 12), Size = UDim2.fromOffset(26, 26),
            BackgroundColor3 = COL.card, BorderSizePixel = 0, Text = glyph, Font = Enum.Font.GothamBold, TextSize = 15,
            TextColor3 = danger and COL.red or COL.text, AutoButtonColor = false,
        }, root)
        corner(b, 8)
        b.MouseButton1Click:Connect(function() if fn then pcall(fn) end end)
        return b
    end
    winBtn(-12, "x", function() unload() end, true)
    winBtn(-42, "-", function() setCollapsed(true) end, false)

    local content = N("Frame", { Position = UDim2.fromOffset(SIDE + 6, 48), Size = UDim2.new(1, -(SIDE + 14), 1, -58), BackgroundTransparency = 1 }, root)

    local orders = {}
    local function order(sc)
        orders[sc] = (orders[sc] or 0) + 1
        return orders[sc]
    end

    local pages = pagesRef

    local function regRow(sc, f, label, isSection)
        local pid = pageOfSc[sc]
        if not pid then return end
        local list = rowIndex[pid]
        if not list then list = {}; rowIndex[pid] = list end
        list[#list + 1] = { frame = f, text = string.lower(tostring(label or "")), section = isSection == true, group = activeGroup }
    end

    applyFilter = function(pid)
        local q = searchText
        for _, e in ipairs(rowIndex[pid] or {}) do
            local vis = true
            if q == "" then
                vis = true
            elseif e.section then
                vis = false
            else
                vis = e.text:find(q, 1, true) ~= nil
            end
            -- settings inside a collapsed feature group stay hidden (unless the search query finds them)
            if vis and q == "" and e.group and not e.group.expanded then vis = false end
            e.frame.Visible = vis
        end
    end

    local function makePage(id)
        local p = N("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false }, content)
        local sc = N("ScrollingFrame", {
            Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0,
            ScrollBarThickness = 3, ScrollBarImageColor3 = COL.blue, ScrollBarImageTransparency = 0.35,
            AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y,
            CanvasSize = UDim2.new(0, 0, 0, 0),
        }, p)
        N("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 4) }, sc)
        N("UIPadding", { PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 8) }, sc)
        pageOfSc[sc] = id
        pages[id] = p
        return sc
    end

    local function card(sc, h)
        local f = N("Frame", { Size = UDim2.new(1, -10, 0, h), BackgroundColor3 = COL.card, BorderSizePixel = 0, LayoutOrder = order(sc) }, sc)
        corner(f, 8)
        N("UIStroke", { Color = COL.stroke, Thickness = 1, Transparency = 0.6 }, f)
        if activeGroup then activeGroup.rows[#activeGroup.rows + 1] = f end
        return f
    end

    local function rowLabel(f, text, rightPad)
        return N("TextLabel", {
            Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -(rightPad or 150), 1, 0), BackgroundTransparency = 1,
            Font = Enum.Font.Gotham, TextSize = 12, Text = text, TextColor3 = COL.text,
            TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
        }, f)
    end

    local function section(sc, key)
        local f = N("Frame", { Size = UDim2.new(1, -10, 0, 24), BackgroundTransparency = 1, LayoutOrder = order(sc) }, sc)
        local dot = N("Frame", { Position = UDim2.fromOffset(2, 10), Size = UDim2.fromOffset(4, 4), BackgroundColor3 = COL.blue, BorderSizePixel = 0 }, f)
        corner(dot, 2)
        N("TextLabel", {
            Position = UDim2.fromOffset(12, 5), Size = UDim2.new(1, -14, 0, 14), BackgroundTransparency = 1,
            Font = Enum.Font.GothamBold, TextSize = 10, Text = T(key), TextColor3 = COL.blue,
            TextXAlignment = Enum.TextXAlignment.Left,
        }, f)
        regRow(sc, f, "", true)
        return f
    end

    -- collapsible feature groups: right-click a feature row (or click its arrow) to unfold its settings under it
    local groups = {}
    local function setGroupOpen(g, open)
        g.expanded = open and true or false
        if g.arrow then
            pcall(function()
                g.arrow.Text = g.expanded and "▼" or "▲"
                g.arrow.TextColor3 = g.expanded and COL.blue or COL.muted
            end)
        end
        if applyFilter then pcall(applyFilter, curTab) end
    end
    local function openGroup(f, key)
        if not f then activeGroup = nil; return nil end
        local meta = fmeta[f]
        if not meta then meta = {}; fmeta[f] = meta end
        local noBind = meta.noBind == true
        local pad = (noBind and 56 or 100) + 16
        if meta.label then pcall(function() meta.label.Size = UDim2.new(1, -pad, 1, 0) end) end
        local arrow = N("TextButton", {
            AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -(noBind and 56 or 100), 0.5, 0), Size = UDim2.fromOffset(16, 20),
            BackgroundTransparency = 1, Text = "▲", Font = Enum.Font.GothamBold, TextSize = 10, TextColor3 = COL.muted,
            AutoButtonColor = false,
        }, f)
        local g = { parent = f, arrow = arrow, rows = {}, expanded = false, key = key }
        groups[#groups + 1] = g
        meta.group = g
        local function flip() setGroupOpen(g, not g.expanded) end
        arrow.MouseButton1Click:Connect(flip)
        arrow.MouseButton2Click:Connect(flip)
        if meta.btn then meta.btn.MouseButton2Click:Connect(flip) end
        if meta.chip then meta.chip.MouseButton2Click:Connect(flip) end
        activeGroup = g
        return g
    end
    local function closeGroup()
        activeGroup = nil
    end

    local function wToggle(sc, key, labelKey, cb, noBind)
        local f = card(sc, 36)
        local lbl = rowLabel(f, T(labelKey), noBind and 56 or 100)
        fmeta[f] = { label = lbl, noBind = noBind }
        local sw = N("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(36, 18), BackgroundColor3 = COL.off, BorderSizePixel = 0 }, f)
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
        if fmeta[f] then fmeta[f].btn = btn end
        btn.MouseButton1Click:Connect(function()
            on = not on
            C[key] = on
            paint(true)
            save()
            if cb then pcall(cb) end
        end)

        local ref = {
            sync = function()
                on = C[key] == true
                paint(true)
            end,
            cb = cb,
        }

        if not noBind then
            -- bind chip: click, press a key -> that key toggles this feature (Backspace clears)
            local chip = N("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -56, 0.5, 0), Size = UDim2.fromOffset(36, 18), BackgroundColor3 = COL.chip, BorderSizePixel = 0, Text = "", AutoButtonColor = false }, f)
            corner(chip, 5)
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
            if fmeta[f] then fmeta[f].chip = chip end
            ref.repaintBind = paintBind
        else
            C.binds[key] = nil
        end
        toggleRefs[key] = ref
        regRow(sc, f, T(labelKey))
        return f
    end

    local function fmtVal(fmt, v)
        if fmt == "%d" then return tostring(math.floor(v + 0.5)) end
        return string.format(fmt, v)
    end

    local function wSlider(sc, key, labelKey, minv, maxv, step, fmt, cb)
        local f = card(sc, 36)
        N("TextLabel", {
            Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -160, 1, 0), BackgroundTransparency = 1,
            Font = Enum.Font.Gotham, TextSize = 12, Text = T(labelKey), TextColor3 = COL.text,
            TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
        }, f)
        local val = N("TextLabel", {
            AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(42, 14), BackgroundTransparency = 1,
            Font = Enum.Font.GothamBold, TextSize = 11, Text = "", TextColor3 = COL.blue,
            TextXAlignment = Enum.TextXAlignment.Right,
        }, f)
        local bbg = N("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -56, 0.5, 0), Size = UDim2.fromOffset(82, 4), BackgroundColor3 = COL.bg, BackgroundTransparency = 0.2, BorderSizePixel = 0 }, f)
        corner(bbg, 2)
        local fill = N("Frame", { Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = COL.blue, BorderSizePixel = 0 }, bbg)
        corner(fill, 2)
        local knob = N("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 0, 0.5, 0), Size = UDim2.fromOffset(10, 10), BackgroundColor3 = WHITE, BorderSizePixel = 0 }, bbg)
        corner(knob, 5)

        local t = math.clamp(tonumber(C[key]) or minv, minv, maxv)
        local function paint()
            local alpha = (maxv > minv) and ((t - minv) / (maxv - minv)) or 0
            fill.Size = UDim2.new(alpha, 0, 1, 0)
            knob.Position = UDim2.new(alpha, 0, 0.5, 0)
            val.Text = fmtVal(fmt, t)
        end
        paint()

        local function setFrom(x)
            local rel = (x - bbg.AbsolutePosition.X) / math.max(bbg.AbsoluteSize.X, 1)
            rel = math.clamp(rel, 0, 1)
            local v = minv + (maxv - minv) * rel
            if step and step > 0 then v = math.floor(v / step + 0.5) * step end
            t = math.clamp(v, minv, maxv)
            C[key] = t
            paint()
            if cb then pcall(cb) end
            save()
        end

        local hit = N("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -50, 0.5, 0), Size = UDim2.fromOffset(106, 28), BackgroundTransparency = 1, Text = "" }, f)
        local dragging = false
        hit.MouseButton1Down:Connect(function(x)
            dragging = true
            if type(x) == "number" then setFrom(x) end
        end)
        table.insert(buildConns, UserInputService.InputChanged:Connect(function(input)
            if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
                setFrom(input.Position.X)
            end
        end))
        table.insert(buildConns, UserInputService.InputEnded:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragging = false end
        end))
        regRow(sc, f, T(labelKey))
        return f
    end

    local function wCycler(sc, key, labelKey, opts, cb)
        local f = card(sc, 36)
        rowLabel(f, T(labelKey), 176)
        local chip = N("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(150, 22), BackgroundColor3 = COL.chip, BorderSizePixel = 0 }, f)
        corner(chip, 6)
        local lbl = N("TextLabel", {
            Size = UDim2.new(1, -12, 1, 0), Position = UDim2.fromOffset(6, 0), BackgroundTransparency = 1,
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
        regRow(sc, f, T(labelKey))
        return { set = function(i) idx = i; paint() end }
    end

    local function wKeybind(sc, key, labelKey, cb)
        local f = card(sc, 36)
        rowLabel(f, T(labelKey), 136)
        local chip = N("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(110, 22), BackgroundColor3 = COL.chip, BorderSizePixel = 0 }, f)
        corner(chip, 6)
        local lbl = N("TextLabel", {
            Size = UDim2.new(1, -10, 1, 0), Position = UDim2.fromOffset(5, 0), BackgroundTransparency = 1,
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
        regRow(sc, f, T(labelKey))
        return f
    end

    local function wButton(sc, labelKey, btnKey, fn, danger)
        local f = card(sc, 36)
        rowLabel(f, T(labelKey), 120)
        local b = N("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(94, 22), BackgroundColor3 = danger and COL.red or COL.blue, BorderSizePixel = 0, Text = "", AutoButtonColor = false }, f)
        corner(b, 6)
        N("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 11, Text = T(btnKey), TextColor3 = danger and WHITE or COL.bg }, b)
        b.MouseButton1Click:Connect(function()
            if fn then
                local okB, errB = pcall(fn)
                if not okB then print("[IDCheats] button error: " .. tostring(errB)) end
            end
        end)
        regRow(sc, f, T(labelKey))
        return f
    end

    local function wStatus(sc, id, word)
        local f = card(sc, 32)
        local d = N("Frame", { Position = UDim2.fromOffset(12, 13), Size = UDim2.fromOffset(6, 6), BackgroundColor3 = COL.green, BorderSizePixel = 0 }, f)
        corner(d, 3)
        local lbl = N("TextLabel", {
            Position = UDim2.fromOffset(24, 0), Size = UDim2.new(1, -34, 1, 0), BackgroundTransparency = 1,
            Font = Enum.Font.GothamSemibold, TextSize = 11, Text = T("Status") .. ": " .. T(word), TextColor3 = COL.blue,
            TextXAlignment = Enum.TextXAlignment.Left,
        }, f)
        statusSet[id] = function(w) lbl.Text = T("Status") .. ": " .. T(w) end
        return f
    end

    local function wInput(sc, labelKey, initial, changed)
        local f = card(sc, 36)
        rowLabel(f, T(labelKey), 136)
        local box = N("TextBox", {
            AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(120, 22),
            BackgroundColor3 = COL.chip, BorderSizePixel = 0, Font = Enum.Font.GothamSemibold, TextSize = 11,
            Text = initial or "", PlaceholderText = "name...", PlaceholderColor3 = COL.muted,
            TextColor3 = COL.blue, TextXAlignment = Enum.TextXAlignment.Center, ClearTextOnFocus = false,
        }, f)
        corner(box, 6)
        box:GetPropertyChangedSignal("Text"):Connect(function()
            if changed then pcall(changed, box.Text) end
        end)
        regRow(sc, f, T(labelKey))
        return box
    end

    local function wNote(sc, textKey)
        local f = N("Frame", { Size = UDim2.new(1, -14, 0, 18), BackgroundTransparency = 1, LayoutOrder = order(sc) }, sc)
        N("TextLabel", {
            Position = UDim2.fromOffset(6, 0), Size = UDim2.new(1, -8, 1, 0), BackgroundTransparency = 1,
            Font = Enum.Font.Gotham, TextSize = 10, Text = T(textKey), TextColor3 = COL.muted,
            TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
        }, f)
        if activeGroup then activeGroup.rows[#activeGroup.rows + 1] = f end
        regRow(sc, f, T(textKey))
        return f
    end

    local function doRebuild()
        task.defer(rebuildUI)
    end

    local function resetSettings()
        for k, v in pairs(DEFAULTS) do
            if type(v) == "table" then
                C[k] = {}
            else
                C[k] = v
            end
        end
        save(true)
        pcall(applyWorld)
        pcall(applyOptimizer)
        doRebuild()
    end

    -- ===== VISUALS =====
    local sc = makePage("visuals")
    section(sc, "PLAYER ESP")
    local fEsp = wToggle(sc, "esp", "ESP", nil, true)
    openGroup(fEsp, "esp")
    wToggle(sc, "espBoxes", "Box", nil, true)
    wSlider(sc, "espThickness", "Box Thickness", 0.5, 4, 0.5, "%.1f")
    wToggle(sc, "espBoxFill", "Box fill", nil, true)
    wSlider(sc, "espFillAlpha", "Fill Transparency", 0.3, 0.99, 0.01, "%.2f")
    wToggle(sc, "colorRole", "Color Role", nil, true)
    wToggle(sc, "espNames", "Names & Roles", nil, true)
    wSlider(sc, "espTextSize", "Text Size", 9, 18, 1, "%d")
    wToggle(sc, "espHealth", "Health & Armor", nil, true)
    wToggle(sc, "espDist", "Distance", nil, true)
    wSlider(sc, "espMax", "ESP Max Distance", 100, 3000, 10, "%d")
    closeGroup()
    section(sc, "LOOT ESP")
    local fLootEsp = wToggle(sc, "containerLoot", "Container Loot", nil, true)
    openGroup(fLootEsp, "containerLoot")
    wToggle(sc, "lootRarCommon", "Show Common", nil, true)
    wToggle(sc, "lootRarEpic", "Show Epic", nil, true)
    wToggle(sc, "lootRarLegend", "Show Legendary", nil, true)
    closeGroup()
    section(sc, "WORLD & LIGHTING")
    wToggle(sc, "fullbright", "Fullbright", applyWorld, true)
    local fTime = wToggle(sc, "customTime", "Custom Time", applyWorld, true)
    openGroup(fTime, "customTime")
    wSlider(sc, "clock", "Clock Time", 0, 24, 0.5, "%.1f", applyWorld)
    closeGroup()
    wSlider(sc, "brightness", "Brightness", 0, 4, 0.1, "%.1f", applyWorld)
    wToggle(sc, "noShadows", "Disable Shadows", applyWorld, true)
    local function fogEdited()
        C.fogEdit = true
        applyWorld()
    end
    wSlider(sc, "fogDensity", "Fog Density", 0, 1, 0.01, "%.2f", fogEdited)
    wSlider(sc, "fogHaze", "Fog Haze", 0, 1, 0.01, "%.2f", fogEdited)
    wToggle(sc, "noFog", "No Fog / Clear Air", applyWorld, true)
    wCycler(sc, "skycolor", "Sky Color", OPTS.skycolor, applyWorld)
    wToggle(sc, "noDeathBlur", "Disable Death Blur", applyWorld, true)
    wToggle(sc, "noBloom", "Disable Bloom", applyWorld, true)
    wToggle(sc, "noSunRays", "Disable SunRays", applyWorld, true)
    wToggle(sc, "noDof", "Disable DepthOfField", applyWorld, true)
    wToggle(sc, "noColorCorr", "Disable ColorCorrection", applyWorld, true)

    -- ===== AIM =====
    sc = makePage("aim")
    section(sc, "SILENT AIM")
    local fSilent = wToggle(sc, "silent", "Silent Aim Enabled")
    openGroup(fSilent, "silent")
    wToggle(sc, "autoShoot", "Auto Shoot", nil, true)
    wToggle(sc, "pixelAim", "Pixel Aim", nil, true)
    wCycler(sc, "targetBone", "Target Bone", OPTS.bones)
    wSlider(sc, "hitChance", "Hit Chance (%)", 1, 100, 1, "%d")
    wToggle(sc, "silentFovLimit", "Use FOV Limit", nil, true)
    wToggle(sc, "silentFovCircle", "Draw FOV Circle", nil, true)
    wSlider(sc, "silentFov", "Silent FOV Radius", 20, 400, 1, "%d")
    wCycler(sc, "silentFovColor", "Silent FOV Color", OPTS.fovcolor)
    wToggle(sc, "rageSilent", "Rage Silent", nil, true)
    wToggle(sc, "wallShoot", "Shoot Through Walls", nil, true)
    wSlider(sc, "aimDist", "Aim Max Distance", 50, 1500, 25, "%d")
    closeGroup()
    section(sc, "CAMERA AIMBOT")
    local fAim = wToggle(sc, "aimbot", "Aimbot Enabled")
    openGroup(fAim, "aimbot")
    wKeybind(sc, "holdKey", "Hold Key")
    wCycler(sc, "smoothMode", "Smoothness", OPTS.smooth)
    wCycler(sc, "aimBone", "Aimbot Bone", OPTS.bones)
    wToggle(sc, "aimPixelAim", "Pixel Aim", nil, true)
    wToggle(sc, "predict", "Aim Prediction", nil, true)
    wSlider(sc, "bulletSpeed", "Bullet Speed", 150, 1500, 25, "%d")
    wToggle(sc, "aimFovLimit", "Use FOV Limit", nil, true)
    wToggle(sc, "aimFovCircle", "Draw Aimbot FOV", nil, true)
    wSlider(sc, "aimFov", "Aimbot FOV Radius", 20, 500, 1, "%d")
    wCycler(sc, "aimFovColor", "Aimbot FOV Color", OPTS.fovcolor)
    closeGroup()
    section(sc, "TARGET FILTERS")
    wToggle(sc, "targetNpcs", "Target NPCs", nil, true)
    wToggle(sc, "teamCheck", "Team Check", nil, true)
    wToggle(sc, "wallCheck", "Wall Check", nil, true)
    wToggle(sc, "aliveCheck", "Alive Check", nil, true)
    wToggle(sc, "ignoreDowned", "Ignore Downed / Arrested", nil, true)
    wToggle(sc, "targetCars", "Target Players in Cars", nil, true)
    wToggle(sc, "targetVehicles", "Target Vehicles", nil, true)
    section(sc, "ANTI-AIM")
    local fAA = wToggle(sc, "antiaim", "Anti-Aim")
    openGroup(fAA, "antiaim")
    wCycler(sc, "antiaimMode", "AA Mode", OPTS.aamode)
    wSlider(sc, "antiaimSpeed", "AA Speed (°/s)", 90, 1800, 30, "%d")
    wToggle(sc, "aaShowSpin", "Show My Spin", nil, true)
    closeGroup()

    -- ===== RAGE =====
    sc = makePage("rage")
    section(sc, "WEAPON MODS")
    wToggle(sc, "noRecoil", "No Recoil")
    wToggle(sc, "noSpread", "No Spread")
    wToggle(sc, "noSway", "No Sway")
    wToggle(sc, "noAimSlow", "No Slow on Aim", nil, true)
    wToggle(sc, "instantEquip", "Instant Equip")
    wToggle(sc, "instantReload", "Instant Reload")
    local fFire = wToggle(sc, "fireRateBoost", "Fire Rate Boost")
    openGroup(fFire, "fireRateBoost")
    wSlider(sc, "fireRateMult", "Fire Rate Mult", 0.5, 5, 0.05, "%.2f")
    closeGroup()
    local fPunch = wToggle(sc, "punchBoost", "Punch Speed Boost")
    openGroup(fPunch, "punchBoost")
    wSlider(sc, "punchMult", "Punch Speed Mult", 0.5, 10, 0.1, "%.1f")
    closeGroup()
    section(sc, "LOOT AURA")
    wStatus(sc, "loot", "Idle")
    local fAura = wToggle(sc, "lootAura", "Auto Loot Aura")
    openGroup(fAura, "lootAura")
    wSlider(sc, "auraRadius", "Aura Radius (studs)", 1, 60, 1, "%d")
    closeGroup()
    wToggle(sc, "instaLoot", "Insta Loot (0s Items)", nil, true)
    wToggle(sc, "fastBatch", "Fast Batch / No Delay", nil, true)
    wToggle(sc, "fastPrompt", "Fast Prompt Trigger", nil, true)
    section(sc, "COLLISION & PHASE")
    wStatus(sc, "move", "Ready")
    wToggle(sc, "antiFall", "Anti Fall Animation")
    wToggle(sc, "stopCar", "Stop Car on Player")
    wToggle(sc, "noclip", "Noclip Legit")
    local fNcCar = wToggle(sc, "noclipCar", "Noclip Car")
    openGroup(fNcCar, "noclipCar")
    wSlider(sc, "carSpeed", "Car Speed", 8, 90, 2, "%d")
    wToggle(sc, "carAutoSpeed", "Auto: Car Max Speed", nil, true)
    wNote(sc, "Uses the car's own top speed (learned while driving + car data)")
    wKeybind(sc, "noclipBoostKey", "Boost Key")
    wSlider(sc, "boostMult", "Boost Mult", 1.0, 2.0, 0.1, "%.1f")
    wToggle(sc, "carMouseLock", "Lock Mouse in Car", nil, true)
    wNote(sc, "Safe car speed: up to ~55 (higher = ban risk)")
    closeGroup()
    section(sc, "MOVEMENT")
    local fWs = wToggle(sc, "wsEnable", "Walk Speed")
    openGroup(fWs, "wsEnable")
    wSlider(sc, "walkspeed", "Speed", 8, 60, 1, "%d")
    wSlider(sc, "maxSpeed", "Max Speed", 16, 120, 1, "%d")
    wNote(sc, "Max Speed is the server ceiling. Safe to use: 22-28")
    closeGroup()
    local fBhop = wToggle(sc, "bhop", "Bhop")
    openGroup(fBhop, "bhop")
    wSlider(sc, "bhopBoost", "Bhop Boost", 1.0, 2.0, 0.05, "%.2f")
    wToggle(sc, "autoStrafe", "Auto Strafe")
    wSlider(sc, "autoStrafePower", "Auto Strafe Power", 4, 24, 1, "%d")
    wNote(sc, "Hold LShift: max Bhop Boost + Auto Strafe (capped by Max Speed)")
    closeGroup()
    section(sc, "QUICK VERTICAL MOVE")
    wButton(sc, "Surface Up to Floor [H]", "Surface Up", actionSurfaceUp)
    wButton(sc, "Dive Down (-10 studs)", "Dive Down", actionDiveDown)

    -- ===== SETTINGS =====
    sc = makePage("settings")
    section(sc, "PERFORMANCE")
    local fOpt = wToggle(sc, "fpsOpt", "FPS Optimizer", applyOptimizer, true)
    openGroup(fOpt, "fpsOpt")
    wCycler(sc, "fpsOptMode", "Optimizer Mode", OPTS.optmode, applyOptimizer)
    closeGroup()
    section(sc, "INTERFACE")
    wCycler(sc, "theme", "Menu Color", OPTS.theme, function() doRebuild() end)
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
    wButton(sc, "Reset Settings", "Reset", function() resetSettings() end, true)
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
            it.item.BackgroundColor3 = COL.bg
            it.item.BackgroundTransparency = on and 0.68 or 1
            it.label.TextColor3 = on and WHITE or COL.text
            it.label.Font = on and Enum.Font.GothamBold or Enum.Font.GothamSemibold
        end
        if applyFilter then applyFilter(id) end
    end
    for tid, it in pairs(navRef) do
        it.item.MouseButton1Click:Connect(function() showTab(tid) end)
    end
    showTab(curTab)

    -- ---------- collapsed logo: rounded rectangle with avatar + "Rob Rush" ----------
    local lpos = logoPos or UDim2.fromOffset(rootPos.X.Offset + 8, rootPos.Y.Offset + 8)
    logoBtn = N("TextButton", {
        Name = "RobRushLogo",
        Size = UDim2.fromOffset(138, 40),
        Position = lpos,
        BackgroundColor3 = COL.side,
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
    }, PARENT)
    G.__RRHUB_LOGO = logoBtn
    corner(logoBtn, 12)
    N("UIGradient", { Rotation = 25, Color = ColorSequence.new(COL.side, COL.side2) }, logoBtn)
    N("UIStroke", { Color = COL.stroke, Thickness = 1, Transparency = 0.35 }, logoBtn)
    local lin = N("ImageLabel", { Position = UDim2.fromOffset(6, 6), Size = UDim2.fromOffset(28, 28), BackgroundTransparency = 1, Image = "", ScaleType = Enum.ScaleType.Crop }, logoBtn)
    corner(lin, 8)
    pcall(function()
        local thumb = Players:GetUserThumbnailAsync(LP.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size48x48)
        if thumb then lin.Image = thumb end
    end)
    local ldot = N("Frame", { Position = UDim2.fromOffset(27, 27), Size = UDim2.fromOffset(9, 9), BackgroundColor3 = COL.green, BorderSizePixel = 0 }, logoBtn)
    corner(ldot, 5)
    N("TextLabel", {
        Position = UDim2.fromOffset(42, 0), Size = UDim2.new(1, -46, 1, 0), BackgroundTransparency = 1,
        Font = Enum.Font.GothamBold, TextSize = 14, Text = BRAND, TextColor3 = WHITE,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, logoBtn)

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
local lastEUse = 0
UserInputService.InputBegan:Connect(function(input, gp)
    if input.KeyCode ~= Enum.KeyCode.Unknown then heldKeys[input.KeyCode.Name] = true end
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        lastShotInput = os.clock()
    end
    if input.KeyCode == Enum.KeyCode.E then
        -- only remember the press (anti-aim pauses near it); E itself is handled by the game's own ProximityPrompt,
        -- which is instant because HoldDuration is zeroed — no double/auto triggering
        lastEUse = os.clock()
    end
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
local hadSilentTarget = false
RunService.RenderStepped:Connect(function()
    if unloaded then return end
    pcall(updateFov)
    if UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then
        lastShotInput = os.clock()
    end
    if C.silent == true then
        local rage = C.rageSilent == true
        local auto = rage or C.autoShoot == true
        local bone = rage and "Head" or (OPTS.bones[math.floor(tonumber(C.targetBone) or 1)] or "Head")
        local t, pos
        if rage then
            -- Rage Silent: hard mode — no FOV circle, closest to crosshair, else closest in range (sides/behind too)
            t, pos = findAutoTarget(bone)
        else
            -- Silent / Auto Shoot: only what you actually see — on screen and inside the FOV circle (when Use FOV Limit is on)
            local useFov = C.silentFovLimit == true
            t, pos = findTarget(bone, tonumber(C.silentFov) or 140, useFov)
        end
        if t and pos and not rage then
            local hc = tonumber(C.hitChance) or 100
            if hc < 100 and math.random(1, 100) > hc then
                pos = nil
                t = nil
            end
        end
        if pos and t and C.pixelAim then
            local cam = Workspace.CurrentCamera
            if cam then
                local okp, wp = pcall(pixelAimPoint, cam, t.ch, pos)
                if okp and wp then pos = wp end
            end
        end
        silentPos = pos
        silentChar = pos ~= nil and t and t.ch or nil
        local wantShoot = auto and pos ~= nil
        if wantShoot then
            local now = os.clock()
            local interval = rage and 0.05 or 0.12
            -- first shot goes out the same tick the target appears, then the usual interval
            if (not hadSilentTarget) or (now - lastShot > interval) then
                lastShot = now
                lastShotInput = now
                local wpnS = nil
                pcall(function()
                    local chW = LP.Character
                    if chW then wpnS = chW:GetAttribute("Weapon") end
                end)
                pcall(clickShot, wpnS ~= "Fists")
                pcall(forceShot)
            end
        end
        hadSilentTarget = wantShoot
    else
        silentPos = nil
        silentChar = nil
        hadSilentTarget = false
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

local aaYaw, aaTimer, aaSide = 0, 0, 1
local aaWasActive = false
local aaActiveNow = false
local aaAutoRot = false

-- camera aimbot + recoil compensation (runs after the game's camera scripts)
pcall(function()
    RunService:BindToRenderStep("RRHUB_AIM", Enum.RenderPriority.Last.Value - 1, function(dt)
        if unloaded then return end
        -- Anti-Aim visual — applied after the game's own character/camera scripts so nothing overrides it:
        -- Show My Spin on  -> your character visibly spins (whole body, after anything the game does this frame)
        -- Show My Spin off -> your character keeps facing the camera (the spun yaw stays in the replicated root)
        if C.antiaim and aaActiveNow then
            local chV, hrpV = getChar()
            if chV and hrpV then
                if C.aaShowSpin then
                    pcall(function()
                        hrpV.CFrame = CFrame.new(hrpV.Position) * CFrame.Angles(0, math.rad(aaYaw), 0)
                    end)
                else
                    pcall(function()
                        local camV = Workspace.CurrentCamera
                        local f = camV and camV.CFrame.LookVector or Vector3.new(0, 0, -1)
                        local flat = Vector3.new(f.X, 0, f.Z)
                        if flat.Magnitude > 0.01 then
                            hrpV.CFrame = CFrame.lookAt(hrpV.Position, hrpV.Position + flat.Unit)
                        end
                    end)
                end
            end
        end
        pcall(recoilStep, dt)
        if not C.aimbot then return end
        if not keyDown(tostring(C.holdKey)) then return end
        local cam = Workspace.CurrentCamera
        if not cam then return end
        local bone = OPTS.bones[math.floor(tonumber(C.aimBone) or 1)] or "Head"
        local t, pos = findTarget(bone, tonumber(C.aimFov) or 160, C.aimFovLimit == true)
        if t and pos then
            if C.aimPixelAim then
                local okp, wp = pcall(pixelAimPoint, cam, t.ch, pos)
                if okp and wp then pos = wp end
            end
            local goal = CFrame.lookAt(cam.CFrame.Position, pos)
            local sm = math.clamp(math.floor(tonumber(C.smoothMode) or 5), 1, 10)
            local k = 36 * (0.72 ^ (sm - 1)) -- 1 = almost instant, 10 = slowest
            local alpha = 1 - math.exp(-k * dt)
            cam.CFrame = cam.CFrame:Lerp(goal, alpha)
        end
    end)
end)

local acc = { npc = 0, prompt = 0, world = 0, aura = 0, e = 0, opt = 0, cloot = 0 }
local lastForceShot = 0
local lastWeaponAttr, lastEquipAt = nil, 0
local aimBaseChar, aimBaseSpeed = nil, nil
local noclipActive = false
local noclipChar = nil
local noclipTarget = nil
local noclipSaved = {}
local carActive, carTarget, carSaved, carRoot = false, nil, {}, nil
local carGen = 0
local legitPulse = 0
local legitHold = 0
local legitRayParams = RaycastParams.new()
if not pcall(function() legitRayParams.FilterType = Enum.RaycastFilterType.Exclude end) then
    pcall(function() legitRayParams.FilterType = Enum.RaycastFilterType.Blacklist end)
end

local function disableCollisions(inst)
    noclipSaved = {}
    local function one(p)
        if p:IsA("BasePart") then
            local ok, cc = pcall(function() return p.CanCollide end)
            if ok then noclipSaved[p] = cc end
            pcall(function() p.CanCollide = false end)
        end
    end
    if inst:IsA("BasePart") then one(inst) end
    for _, p in ipairs(inst:GetDescendants()) do one(p) end
end

local function restoreCollisions()
    for p, v in pairs(noclipSaved) do
        if p and p.Parent then pcall(function() p.CanCollide = v end) end
    end
    noclipSaved = {}
end

local function finishNoclip(char, hrp, hum)
    restoreCollisions()
    local seated = false
    if hum then pcall(function() seated = hum.SeatPart ~= nil end) end
    if hrp and not seated then
        pcall(function() hrp.AssemblyLinearVelocity = Vector3.zero end)
        local params = RaycastParams.new()
        if not pcall(function() params.FilterType = Enum.RaycastFilterType.Exclude end) then
            pcall(function() params.FilterType = Enum.RaycastFilterType.Blacklist end)
        end
        params.FilterDescendantsInstances = { char }
        internalRay = true
        local ok, hit = pcall(function() return Workspace:Raycast(hrp.Position, Vector3.new(0, -14, 0), params) end)
        internalRay = false
        if ok and hit then
            if (hrp.Position.Y - hit.Position.Y) <= 8 then
                hrp.CFrame = hrp.CFrame + Vector3.new(0, hit.Position.Y + 3 - hrp.Position.Y, 0)
            end
        else
            -- no floor below -> probably under the map: pull up through the surface
            internalRay = true
            local ok2, hit2 = pcall(function() return Workspace:Raycast(hrp.Position, Vector3.new(0, 90, 0), params) end)
            internalRay = false
            if ok2 and hit2 then
                hrp.CFrame = hrp.CFrame + Vector3.new(0, hit2.Position.Y + 3.5 - hrp.Position.Y, 0)
            end
        end
    end
    if hum then
        pcall(function() hum:ChangeState(Enum.HumanoidStateType.Freefall) end)
    end
end

-- car noclip collision storage (separate from the player's)
local function disableCarCollisions(inst)
    carGen = carGen + 1
    carSaved = {}
    local function one(p)
        if p:IsA("BasePart") then
            local ok, cc = pcall(function() return p.CanCollide end)
            if ok then carSaved[p] = cc end
            pcall(function() p.CanCollide = false end)
        end
    end
    if inst:IsA("BasePart") then one(inst) end
    for _, p in ipairs(inst:GetDescendants()) do one(p) end
end

local function restoreCarCollisions()
    for p, v in pairs(carSaved) do
        if p and p.Parent then pcall(function() p.CanCollide = v end) end
    end
    carSaved = {}
end

local function finishCarNoclip()
    local rp = carRoot
    carRoot = nil
    local myGen = carGen
    local restored = false
    local function doRestore()
        if not restored and carGen == myGen then
            restored = true
            restoreCarCollisions()
        end
    end
    if rp and rp.Parent then
        pcall(function()
            rp.AssemblyLinearVelocity = Vector3.zero
            rp.AssemblyAngularVelocity = Vector3.zero
        end)
        local params = RaycastParams.new()
        if not pcall(function() params.FilterType = Enum.RaycastFilterType.Exclude end) then
            pcall(function() params.FilterType = Enum.RaycastFilterType.Blacklist end)
        end
        params.FilterDescendantsInstances = carTarget and { carTarget } or {}
        local deltaY = 0
        internalRay = true
        local ok, hit = pcall(function() return Workspace:Raycast(rp.Position, Vector3.new(0, -16, 0), params) end)
        internalRay = false
        if ok and hit then
            if (rp.Position.Y - hit.Position.Y) <= 10 then
                deltaY = hit.Position.Y + 4 - rp.Position.Y
            end
        else
            internalRay = true
            local ok2, hit2 = pcall(function() return Workspace:Raycast(rp.Position, Vector3.new(0, 120, 0), params) end)
            internalRay = false
            if ok2 and hit2 then
                deltaY = hit2.Position.Y + 4.5 - rp.Position.Y
            end
        end
        if math.abs(deltaY) >= 0.1 then
            -- smooth lift so the car is not snapping and the driver is not ejected
            task.spawn(function()
                local left = deltaY
                for _ = 1, 180 do
                    if carGen ~= myGen then break end
                    if not (rp and rp.Parent) or math.abs(left) < 0.05 then break end
                    local stepv = math.clamp(left, -0.7, 0.7)
                    pcall(function() rp.CFrame = rp.CFrame + Vector3.new(0, stepv, 0) end)
                    left = left - stepv
                    task.wait()
                end
                doRestore()
            end)
            return
        end
    end
    doRestore()
end

-- ====================== CAR TOP SPEED (Noclip Car: Auto) ======================
-- Auto mode keeps noclip-car speed at the car's own top speed (no speed-flag):
-- 1) explicit "MaxSpeed"/"TopSpeed" attributes / values on the car, if the game has them
-- 2) otherwise the fastest speed you actually reached driving this car normally (measured passively)
local carSpeedData = setmetatable({}, { __mode = "k" })

local function carScanMax(model, seat)
    local d = carSpeedData[model]
    if not d then d = {}; carSpeedData[model] = d end
    local now = os.clock()
    if d.attrAt and now - d.attrAt < 5 then return d.attrMax end
    d.attrAt = now
    local best = nil
    local function consider(k, v)
        local lk = string.lower(tostring(k or ""))
        local isMax = lk:find("maxspeed", 1, true) or lk:find("topspeed", 1, true) or lk:find("max_speed", 1, true) or lk:find("top_speed", 1, true) or lk:find("speedmax", 1, true)
        if not isMax then return end
        local num = nil
        if type(v) == "number" then num = v
        elseif type(v) == "string" then num = tonumber(string.match(v, "%d+%.?%d*")) end
        if num and num > 4 and num < 400 then
            if not best or num > best then best = num end
        end
    end
    pcall(function()
        for k, v in pairs(seat:GetAttributes()) do consider(k, v) end
    end)
    pcall(function()
        for k, v in pairs(model:GetAttributes()) do consider(k, v) end
    end)
    pcall(function()
        for _, ch in ipairs(model:GetChildren()) do
            if ch:IsA("NumberValue") or ch:IsA("IntValue") or ch:IsA("StringValue") then
                consider(ch.Name, ch.Value)
            end
        end
    end)
    d.attrMax = best
    return best
end

local function carAutoLimit(model, seat)
    local d = carSpeedData[model]
    if not d then d = {}; carSpeedData[model] = d end
    local am = carScanMax(model, seat)
    if am then return am end
    if d.realMax and d.realMax > 12 then return d.realMax * 0.97 end
    return nil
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
        refreshVehicles()
    end
    if acc.prompt >= 1.2 then
        acc.prompt = 0
        scanPrompts()
    end
    -- E is triggered only by your own key press (InputBegan) — nothing auto-presses it
    -- searched container contents (LSStore attributes)
    acc.cloot = acc.cloot + dt
    if acc.cloot >= 0.4 then
        acc.cloot = 0
        if C.containerLoot then pcall(checkContainerLoot) end
    end
    if acc.world >= 0.8 then
        acc.world = 0
        applyWorld()
        setStatus("loot", C.lootAura and "Active" or "Idle")
        setStatus("move", (C.noclip or C.noclipCar) and "Active" or "Ready")
    end
    acc.opt = acc.opt + dt
    if acc.opt >= 6 then
        acc.opt = 0
        if C.fpsOpt then pcall(applyOptimizer) end
    end

    -- noclip for the player = LEGIT: walking/jumping normal, collisions drop only while pushing into a wall
    local char, hrp, hum = getChar()
    if char and hrp and hum then
        local active = C.noclip == true
        if noclipChar ~= char then
            if noclipActive then restoreCollisions() end
            noclipActive = false
            noclipTarget = nil
            noclipChar = char
            legitPulse = 0
            legitHold = 0
        end
        if active then
            local md = hum.MoveDirection
            local blocked = false
            if md.Magnitude > 0.1 then
                legitRayParams.FilterDescendantsInstances = { char }
                local origin = hrp.Position + Vector3.new(0, -1.2, 0)
                local ok, hit = pcall(function() return Workspace:Raycast(origin, md.Unit * 2.8, legitRayParams) end)
                if ok and hit then blocked = true end
                if blocked then
                    local hv = hrp.AssemblyLinearVelocity
                    hv = Vector3.new(hv.X, 0, hv.Z)
                    if hv.Magnitude > 10 then blocked = false end -- running past a wall, not into it
                end
            end
            if blocked and legitHold < 0.6 then
                legitPulse = 0.14
            end
            if legitPulse > 0 then
                legitPulse = legitPulse - dt
                legitHold = legitHold + dt
                if not noclipActive then
                    noclipActive = true
                    noclipTarget = char
                    disableCollisions(char)
                end
                if md.Magnitude > 0.1 then
                    hrp.CFrame = hrp.CFrame + md.Unit * 16 * dt
                end
            else
                legitHold = 0
                if noclipActive then
                    noclipActive = false
                    noclipTarget = nil
                    restoreCollisions()
                end
            end
        else
            if noclipActive then
                noclipActive = false
                noclipTarget = nil
                finishNoclip(char, hrp, hum)
            end
            legitPulse = 0
            legitHold = 0
        end
    end

    -- Noclip Car: fly the vehicle you're sitting in through walls (WASD cam-relative, Space up, Ctrl down, Boost key speeds up)
    do
        local carOn = C.noclipCar == true
        local cch, chrp, chum = getChar()
        local seat = nil
        if cch and chum then pcall(function() seat = chum.SeatPart end) end
        local carModel = nil
        if seat then
            local cm = seat
            while cm.Parent and cm.Parent:IsA("Model") do cm = cm.Parent end
            carModel = (cm and cm:IsA("Model")) and cm or seat
        end
        -- normal driving (noclip off): remember the real top speed of this car for "Auto: Car Max Speed"
        if seat and carModel and not carOn then
            pcall(function()
                local d = carSpeedData[carModel]
                if not d then d = {}; carSpeedData[carModel] = d end
                local rp0 = seat.AssemblyRootPart or seat
                local v0 = rp0.AssemblyLinearVelocity
                local h0 = math.sqrt(v0.X * v0.X + v0.Z * v0.Z)
                if h0 > 4 and h0 < 150 then
                    d.realMax = math.max(d.realMax or 0, h0)
                end
            end)
        end
        if carOn and seat then
            local rp = nil
            pcall(function() rp = seat.AssemblyRootPart end)
            if not rp then rp = seat end
            carModel = carModel or seat
            if carActive and carTarget ~= carModel then
                restoreCarCollisions()
                carActive = false
            end
            if not carActive then
                carActive = true
                carTarget = carModel
                carRoot = rp
                disableCarCollisions(carModel)
            end
            carRoot = rp
            local cam = Workspace.CurrentCamera
            local fwd = cam and cam.CFrame.LookVector or Vector3.new(0, 0, -1)
            fwd = Vector3.new(fwd.X, 0, fwd.Z)
            if fwd.Magnitude < 0.01 then fwd = Vector3.new(0, 0, -1) else fwd = fwd.Unit end
            local right = cam and cam.CFrame.RightVector or Vector3.new(1, 0, 0)
            right = Vector3.new(right.X, 0, right.Z)
            if right.Magnitude < 0.01 then right = Vector3.new(1, 0, 0) else right = right.Unit end
            local boost = 1
            if keyDown(tostring(C.noclipBoostKey)) then boost = math.clamp(tonumber(C.boostMult) or 1.3, 1, 2.0) end
            local w = (UserInputService:IsKeyDown(Enum.KeyCode.W) and 1 or 0) - (UserInputService:IsKeyDown(Enum.KeyCode.S) and 1 or 0)
            local d = (UserInputService:IsKeyDown(Enum.KeyCode.D) and 1 or 0) - (UserInputService:IsKeyDown(Enum.KeyCode.A) and 1 or 0)
            local up = (UserInputService:IsKeyDown(Enum.KeyCode.Space) and 1 or 0) - (UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) and 1 or 0)
            local spd = math.min(math.clamp(tonumber(C.carSpeed) or 40, 8, 90) * boost, 90)
            if C.carAutoSpeed then
                local lim = carAutoLimit(carModel, seat)
                if lim then spd = math.min(spd, lim) end
            end
            local v = (fwd * w + right * d) * spd + Vector3.new(0, up * spd * 0.6, 0)
            if v.Magnitude > 0.05 then
                rp.CFrame = rp.CFrame + v * dt
            end
            pcall(function()
                rp.AssemblyLinearVelocity = Vector3.zero
                rp.AssemblyAngularVelocity = Vector3.zero
            end)
        elseif carActive then
            carActive = false
            finishCarNoclip()
        end
    end

    -- Stop Car on Player: on foot you act like a wall — the bumper reaches you and the car stops dead
    if C.stopCar then
        local chC, hrpC, humC = getChar()
        if chC and hrpC and humC and humC.Health > 0 then
            local seatedC = false
            pcall(function() seatedC = humC.SeatPart ~= nil end)
            if not seatedC then
                local ppos = hrpC.Position
                for _, v in ipairs(vehicleList) do
                    local m, part = v.model, v.part
                    if m and m.Parent and part and part.Parent then
                        if (part.Position - ppos).Magnitude < 20 then
                            local vel = nil
                            pcall(function() vel = part.AssemblyLinearVelocity end)
                            local speed = vel and vel.Magnitude or 0
                            if speed > 2.5 then
                                -- exact distance from HRP to the closest car part surface (oriented box)
                                local minD = math.huge
                                for _, p in ipairs(v.parts or {}) do
                                    if p.Parent then
                                        local okd, d = pcall(function()
                                            local lp = p.CFrame:PointToObjectSpace(ppos)
                                            local half = p.Size * 0.5
                                            local dx = math.max(math.abs(lp.X) - half.X, 0)
                                            local dy = math.max(math.abs(lp.Y) - half.Y, 0)
                                            local dz = math.max(math.abs(lp.Z) - half.Z, 0)
                                            return math.sqrt(dx * dx + dy * dy + dz * dz)
                                        end)
                                        if okd and d < minD then minD = d end
                                        if minD <= 1.9 then break end
                                    end
                                end
                                if minD <= 1.9 then
                                    pcall(function()
                                        part.AssemblyLinearVelocity = Vector3.zero
                                        part.AssemblyAngularVelocity = Vector3.zero
                                    end)
                                    -- don't let the impact throw the player
                                    local hv = hrpC.AssemblyLinearVelocity
                                    if hv.X * hv.X + hv.Z * hv.Z > 1 then
                                        pcall(function() hrpC.AssemblyLinearVelocity = Vector3.new(0, hv.Y, 0) end)
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
    end

    -- keep the mouse locked to the camera while driving (RMB no longer turns into the cursor)
    do
        local _, _, humK = getChar()
        local seated = false
        if humK then pcall(function() seated = humK.SeatPart ~= nil end) end
        local menuOpen = (root ~= nil and root.Visible == true)
        if C.carMouseLock ~= false then
            if menuOpen then
                pcall(function()
                    if UserInputService.MouseBehavior ~= Enum.MouseBehavior.Default then
                        UserInputService.MouseBehavior = Enum.MouseBehavior.Default
                    end
                end)
            elseif seated then
                pcall(function()
                    if UserInputService.MouseBehavior ~= Enum.MouseBehavior.LockCenter then
                        UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
                    end
                end)
            end
        end
    end

    -- Walk Speed toggle + Speed slider; No Slow on Aim keeps base speed when the game tries to slow you
    -- (aiming, punching, etc.); everything is capped by Max Speed (the server-allowed ceiling)
    do
        local chS, _, humS = getChar()
        if chS and humS then
            local cap = math.clamp(tonumber(C.maxSpeed) or 26, 8, 200)
            if C.wsEnable then
                local ws = math.clamp(tonumber(C.walkspeed) or 16, 8, cap)
                if math.abs(humS.WalkSpeed - ws) > 0.05 then
                    pcall(function() humS.WalkSpeed = ws end)
                end
            elseif C.noAimSlow then
                if humS.WalkSpeed < 15.95 then
                    pcall(function() humS.WalkSpeed = 16 end)
                end
            end
        end
    end

    -- Instant Equip: a weapon swap has no cooldown — first shot goes out the same tick you take the gun
    do
        local chE = LP.Character
        if chE then
            local wpn = nil
            pcall(function() wpn = chE:GetAttribute("Weapon") end)
            if wpn ~= lastWeaponAttr then
                lastWeaponAttr = wpn
                lastEquipAt = os.clock()
                if C.instantEquip then
                    pcall(function()
                        if chE:GetAttribute("RRReloading") == true then chE:SetAttribute("RRReloading", false) end
                    end)
                end
            end
        end
    end

    -- Fire Rate / Punch Speed / Instant Equip: shots through the game's own RRShotInput attribute while LMB is held
    if C.fireRateBoost or C.punchBoost or C.instantEquip then
        local chF = LP.Character
        if chF and UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then
            local now = os.clock()
            local wpn = nil
            pcall(function() wpn = chF:GetAttribute("Weapon") end)
            local isFist = (wpn == "Fists")
            local hasGun = (wpn ~= nil and not isFist)
            local equipWind = C.instantEquip and hasGun and (now - lastEquipAt) < 0.6
            if C.punchBoost and isFist then
                local iv = math.clamp(0.42 / math.max(tonumber(C.punchMult) or 2, 0.1), 0.05, 1)
                if now - lastForceShot > iv then
                    lastForceShot = now
                    lastShotInput = now
                    clickShot(false)
                    forceShot()
                end
            elseif hasGun and (C.fireRateBoost or equipWind) then
                local mult = C.fireRateBoost and (tonumber(C.fireRateMult) or 1.5) or 1
                local base = equipWind and 0.05 or 0.12
                local iv = math.clamp(base / math.max(mult, 0.1), 0.03, 1)
                if now - lastForceShot > iv then
                    lastForceShot = now
                    lastShotInput = now
                    clickShot(true)
                    forceShot()
                end
            end
        end
    end

    -- Instant Reload is done by the task.wait / task.delay hook installed at the top of the script

    -- Anti Fall Animation: cancel the "knocked down" layout / ragdoll when hit by a car or thrown out of it
    if C.antiFall then
        local chAF, _, humAF = getChar()
        if chAF and humAF and humAF.Health > 0 then
            local seatedAF = false
            pcall(function() seatedAF = humAF.SeatPart ~= nil end)
            local rtAF = string.lower(roleOfFast(LP, chAF))
            local cuffed = rtAF:find("arrest", 1, true) or rtAF:find("cuff", 1, true) or rtAF:find("jail", 1, true) or rtAF:find("restrain", 1, true) or rtAF:find("задерж", 1, true) or rtAF:find("арест", 1, true) or rtAF:find("наручн", 1, true)
            if not seatedAF and not cuffed then
                local layout = nil
                pcall(function() layout = chAF:GetAttribute("RRLayout") end)
                if layout ~= nil and layout ~= "Stand" then
                    pcall(function() chAF:SetAttribute("RRLayout", "Stand") end)
                end
                local ps = false
                pcall(function() ps = humAF.PlatformStand == true end)
                if ps then pcall(function() humAF.PlatformStand = false end) end
                local st = nil
                pcall(function() st = humAF:GetState() end)
                if st == Enum.HumanoidStateType.FallingDown or st == Enum.HumanoidStateType.Ragdoll or st == Enum.HumanoidStateType.PlatformStanding then
                    pcall(function() humAF:ChangeState(Enum.HumanoidStateType.GettingUp) end)
                end
            end
        end
    end

    -- bhop + auto strafe: auto-jump on every landing, air velocity glides toward the look/strafe direction,
    -- momentum is kept (speed never drops below WalkSpeed * Bhop Boost while airborne)
    if C.bhop then
        local chB, hrpB, humB = getChar()
        if chB and hrpB and humB and not noclipActive and humB.Health > 0 then
            pcall(function()
                local stB = humB:GetState()
                local badSt = stB == Enum.HumanoidStateType.Dead or stB == Enum.HumanoidStateType.Physics or stB == Enum.HumanoidStateType.PlatformStanding or stB == Enum.HumanoidStateType.Seated
                local seatedB = false
                pcall(function() seatedB = humB.SeatPart ~= nil end)
                if not badSt and not seatedB then
                    local maxSpd = math.clamp(tonumber(C.maxSpeed) or 60, 16, 200)
                    local shiftHeld = UserInputService:IsKeyDown(Enum.KeyCode.LeftShift)
                    local boost = math.clamp(tonumber(C.bhopBoost) or 1.15, 1, 2.0)
                    local strafePow = math.clamp(tonumber(C.autoStrafePower) or 12, 4, 24)
                    if shiftHeld then
                        -- LeftShift: maximum allowed bhop boost + max auto strafe (still capped by Max Speed)
                        boost = 2.0
                        strafePow = 24
                    end
                    local baseSpd = math.min((tonumber(humB.WalkSpeed) or 16) * boost, maxSpd)
                    local mv = humB.MoveDirection
                    local moving = mv.Magnitude > 0.05
                    local kdW = UserInputService:IsKeyDown(Enum.KeyCode.W)
                    local kdS = UserInputService:IsKeyDown(Enum.KeyCode.S)
                    local kdMove = moving or kdW or kdS or UserInputService:IsKeyDown(Enum.KeyCode.A) or UserInputService:IsKeyDown(Enum.KeyCode.D)
                    local holdSpace = UserInputService:IsKeyDown(Enum.KeyCode.Space)
                    local vel = hrpB.AssemblyLinearVelocity
                    local curH = Vector3.new(vel.X, 0, vel.Z)
                    local camB = Workspace.CurrentCamera
                    local lookFlat = nil
                    if camB then
                        local lv = camB.CFrame.LookVector
                        local lf = Vector3.new(lv.X, 0, lv.Z)
                        if lf.Magnitude > 0.01 then lookFlat = lf.Unit end
                    end
                    if humB.FloorMaterial ~= Enum.Material.Air then
                        -- on the ground: jump as soon as we touch it (while moving or holding Space)
                        if kdMove or holdSpace then
                            humB.Jump = true
                            if moving then
                                local dir = mv.Unit
                                if C.autoStrafe and lookFlat and kdW and not kdS then dir = lookFlat end
                                local spd = math.max(baseSpd, math.min(curH.Magnitude, maxSpd))
                                local want = dir * spd
                                hrpB.AssemblyLinearVelocity = Vector3.new(want.X, vel.Y, want.Z)
                            end
                        end
                    elseif moving then
                        -- in the air: auto strafe toward where you look (W) / your strafe input, keeping momentum
                        local dir = mv.Unit
                        if C.autoStrafe then
                            if lookFlat and kdS then
                                dir = -lookFlat
                            elseif lookFlat and kdW then
                                dir = lookFlat
                            end
                        end
                        local spd = math.max(baseSpd, math.min(curH.Magnitude, maxSpd))
                        local want = dir * spd
                        local alpha = 0.35
                        if C.autoStrafe then
                            alpha = math.clamp(strafePow * dt, 0.02, 1)
                        end
                        local newH = curH:Lerp(want, alpha)
                        hrpB.AssemblyLinearVelocity = Vector3.new(newH.X, vel.Y, newH.Z)
                    end
                end
            end)
        end
    end

    -- anti-aim: others see you spinning; locally everything works —
    -- it pauses near prompts / while you press E / while the game menu is open, and turns the character
    -- back toward the camera so interactions & actions keep working
    do
        local function aaFaceCamera(hrpX)
            if not hrpX then return end
            pcall(function()
                local camA = Workspace.CurrentCamera
                local f = camA and camA.CFrame.LookVector or Vector3.new(0, 0, -1)
                local flat = Vector3.new(f.X, 0, f.Z)
                if flat.Magnitude > 0.01 then
                    hrpX.CFrame = CFrame.lookAt(hrpX.Position, hrpX.Position + flat.Unit)
                end
            end)
        end
        if C.antiaim then
            local chA, hrpA = getChar()
            local aaSeated = false
            local aaUnsafe = false
            local aaHold = false
            local hA = chA and chA:FindFirstChildOfClass("Humanoid") or nil
            if chA then
                pcall(function()
                    local hA = chA:FindFirstChildOfClass("Humanoid")
                    aaSeated = hA ~= nil and hA.SeatPart ~= nil
                    if hA then
                        local st = hA:GetState()
                        if st == Enum.HumanoidStateType.Physics or st == Enum.HumanoidStateType.PlatformStanding or st == Enum.HumanoidStateType.FallingDown or st == Enum.HumanoidStateType.Dead or st == Enum.HumanoidStateType.Seated then
                            aaUnsafe = true
                        end
                        if hA.PlatformStand or hA.Sit or hA.Health <= 0 then aaUnsafe = true end
                    end
                    local rt = string.lower(roleOfFast(LP, chA))
                    if rt:find("arrest", 1, true) or rt:find("cuff", 1, true) or rt:find("jail", 1, true) or rt:find("restrain", 1, true) or rt:find("задерж", 1, true) or rt:find("арест", 1, true) or rt:find("наручн", 1, true) then
                        aaUnsafe = true
                    end
                    if LP:GetAttribute("RRMenuOpen") == true then aaHold = true end
                end)
                -- "Show My Spin" off = no spin at all (otherwise the backpack kept spinning while the body didn't)
                if C.aaShowSpin == false then aaHold = true end
                if hrpA then
                    if UserInputService:IsKeyDown(Enum.KeyCode.E) or (os.clock() - lastEUse < 0.8) then aaHold = true end
                    if not aaHold then
                        for _, p in ipairs(prompts) do
                            if p.Parent and p.Enabled then
                                local pp = promptPos(p)
                                if pp and (pp - hrpA.Position).Magnitude < 12 then
                                    aaHold = true
                                    break
                                end
                            end
                        end
                    end
                end
            end
            if chA and hrpA and not aaSeated and not aaUnsafe and not aaHold then
                local spd = tonumber(C.antiaimSpeed) or 720
                local amode = math.floor(tonumber(C.antiaimMode) or 1)
                if amode == 1 then
                    aaYaw = aaYaw + spd * dt
                    if aaYaw > 360 then aaYaw = aaYaw - 360 end
                elseif amode == 2 then
                    aaTimer = aaTimer + dt
                    if aaTimer >= 0.08 then
                        aaTimer = 0
                        aaSide = -aaSide
                    end
                    aaYaw = aaSide * 120
                else
                    aaTimer = aaTimer + dt
                    if aaTimer >= 0.15 then
                        aaTimer = 0
                        aaYaw = math.random(0, 359)
                    end
                end
                -- stop the humanoid from fighting our rotation (AutoRotate torque is what was slowing movement)
                if hA and hA.AutoRotate then
                    pcall(function() hA.AutoRotate = false end)
                    aaAutoRot = true
                end
                pcall(function()
                    hrpA.CFrame = CFrame.new(hrpA.Position) * CFrame.Angles(0, math.rad(aaYaw), 0)
                end)
                aaWasActive = true
                aaActiveNow = true
            else
                aaActiveNow = false
                if aaAutoRot then
                    aaAutoRot = false
                    if hA then pcall(function() hA.AutoRotate = true end) end
                end
                if aaWasActive then
                    aaWasActive = false
                    aaFaceCamera(hrpA)
                end
            end
        else
            aaActiveNow = false
            if aaAutoRot then
                aaAutoRot = false
                local _, _, humR = getChar()
                if humR then pcall(function() humR.AutoRotate = true end) end
            end
            if aaWasActive then
                aaWasActive = false
                aaFaceCamera(getHRP())
            end
        end
    end

    -- loot aura (auto-fires prompts around you only when the toggle is on);
    -- Fast Prompt Trigger only makes prompts instant (HoldDuration = 0) — E is still pressed by you
    if acc.aura >= 0.12 then
        acc.aura = 0
        if C.lootAura and hrp then
            local maxd = tonumber(C.auraRadius) or 10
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
            if best and os.clock() - lastPromptFire > 0.08 and bd <= maxd + 2 then
                lastPromptFire = os.clock()
                firePrompt(best)
            end
        else
            auraTargetPos = nil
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
-- player removed from the DataModel (teleport / leave): stop all loops cleanly instead of touching dead services
pcall(function()
    LP.AncestryChanged:Connect(function(_, parent)
        if not parent then unloaded = true end
    end)
end)
buildUI()
G.__RRHUB_KILL = function()
    pcall(unload)
end
pcall(applyWorld)
pcall(applyOptimizer)
refreshNpcs()
refreshVehicles()
scanPromptsFull()

local queued = false
if AUTO.autoQueue then
    local ok, res = pcall(queueCode, queueSnippet())
    queued = ok and res == true
end

print(string.format("[IDCheats] ready | %s v%s | %s | executor=%s | place=%d | queue=%s", BRAND, VERSION, GAME_NAME, ExecName, game.PlaceId, queued and "armed" or "n/a"))
