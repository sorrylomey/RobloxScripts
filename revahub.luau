--[[
    REVAHUB — Voidware-style UI, clean rebuild for Rob Rush
    Single-file Luau script, ready to drop into a GitHub repo.

    Usage:
      loadstring(game:HttpGet("https://raw.githubusercontent.com/<you>/<repo>/main/revahub.luau"))()

    Everything below is plain Lua. Tune the CONFIG and PAT sections for your game.
]]

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local Workspace = game:GetService("Workspace")

local LP = Players.LocalPlayer

-- ====================== EXECUTOR COMPAT ======================
-- Solara / Xeno / Delta / Wave / Swift / AWP / Real / Arceus ... (PC + mobile)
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
local old = PARENT:FindFirstChild("Voidware")
if old then old:Destroy() end

-- filesystem wrappers: some executors miss isfile/writefile/readfile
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
local CFG = "revahub_cfg.json"
local Saved = { fly = false, tp = false, place = true, every5 = true, pick = "all", opacity = 0.06, eggs = {} }
if fs.exists(CFG) then
    local raw = fs.read(CFG)
    if raw then
        local ok, data = pcall(function() return HttpService:JSONDecode(raw) end)
        if ok and type(data) == "table" then
            for k in pairs(Saved) do
                if data[k] ~= nil then Saved[k] = data[k] end
            end
        end
    end
end
Saved.opacity = math.clamp(tonumber(Saved.opacity) or 0.06, 0.03, 0.42)
if Saved.pick ~= "sel" then Saved.pick = "all" end
if type(Saved.eggs) ~= "table" then Saved.eggs = {} end

local lastSave = 0
local function save(force)
    local now = os.clock()
    if not force and now - lastSave < 0.4 then return end
    lastSave = now
    fs.write(CFG, HttpService:JSONEncode(Saved))
end

-- Name patterns for scanning the map (edit these if Information shows 0)
local PAT = {
    egg   = { "egg" },
    stand = { "stand", "nest", "hatch", "pad", "plot" },
}
local STEAL_SPEED = 150
local TP_OFFSET   = Vector3.new(0, 3, 0)

-- ====================== AUTO-RELOAD ON PLACE CHANGE ======================
-- 134478737307892 = ROB RUSH (main place), 106029229464386 = Looty Sands (map)
local AUTO = {
    places = { [134478737307892] = true, [106029229464386] = true },
    raw = "",                    -- optional: GitHub raw url of revahub.luau
    localFile = "revahub.luau",  -- fallback: copy of this file in the executor workspace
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
    local src
    local raw = %q
    if raw ~= "" then
        local ok, body = pcall(function() return game:HttpGet(raw) end)
        if ok and type(body) == "string" and #body > 200 then src = body end
    end
    if not src then
        local ok, body = pcall(function() return readfile(%q) end)
        if ok and type(body) == "string" and #body > 200 then src = body end
    end
    if not src then return end
    local f = loadstring(src)
    if f then pcall(f) end
end)
]]):format(AUTO.raw, AUTO.localFile)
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
    if type(fluxus) == "table" and type(fluxus.queue_on_teleport) == "function" then
        if pcall(function() fluxus.queue_on_teleport(code) end) then return true end
    end
    return false
end

local function armTeleportReload()
    return queueCode(queueSnippet())
end

armTeleportReload()

-- ====================== STATE / LOGIC ======================
local State = { mode = "off", phase = "steal", grabbed = 0, eggs = {}, stands = {}, home = nil, origin = nil, target = nil, targetTime = 0 }

local function getHRP()
    local c = LP.Character
    if not c then return nil end
    return c:FindFirstChild("HumanoidRootPart")
end

local function matches(name, pats)
    local low = string.lower(name)
    for _, p in ipairs(pats) do
        if string.find(low, p, 1, true) then return true end
    end
    return false
end

local function insideSet(x, set)
    local a = x.Parent
    while a and a ~= Workspace do
        if set[a] then return true end
        a = a.Parent
    end
    return false
end

local function scan(pats)
    local out, set = {}, {}
    local list = Workspace:GetDescendants()
    for _, d in ipairs(list) do
        if (d:IsA("BasePart") or d:IsA("Model")) and matches(d.Name, pats) then
            if not (LP.Character and d:IsDescendantOf(LP.Character)) and not insideSet(d, set) then
                local pos
                if d:IsA("BasePart") then
                    pos = d.Position
                else
                    local ok, cf = pcall(function() return d:GetPivot() end)
                    if ok then pos = cf.Position end
                end
                if pos then
                    set[d] = true
                    out[#out + 1] = { obj = d, pos = pos, name = d.Name }
                end
            end
        end
    end
    return out
end

local function hasPick()
    for _, v in pairs(Saved.eggs) do
        if v == true then return true end
    end
    return false
end

local function nearestEgg(fromPos)
    local selMode = Saved.pick == "sel"
    local any = hasPick()
    local best, bd = nil, math.huge
    for _, e in ipairs(State.eggs) do
        if e.obj and e.obj.Parent then
            local allowed = (not selMode) or (any and Saved.eggs[e.name] == true)
            if allowed then
                local dd = (e.pos - fromPos).Magnitude
                if dd < bd then best, bd = e, dd end
            end
        end
    end
    return best, bd
end

local function flyTo(goal, dt)
    local hrp = getHRP()
    if not hrp then return end
    local cur = hrp.Position
    local d = (goal - cur).Magnitude
    if d < 0.5 then return end
    local step = math.min(1, (STEAL_SPEED * dt) / d)
    local rot = hrp.CFrame - cur
    hrp.CFrame = CFrame.new(cur:Lerp(goal, step)) * rot
    pcall(function() hrp.AssemblyLinearVelocity = Vector3.zero end)
end

local lastTp = 0
local function teleport(goal)
    local now = os.clock()
    if now - lastTp < 0.12 then return end
    lastTp = now
    local hrp = getHRP()
    if not hrp then return end
    local rot = hrp.CFrame - hrp.Position
    hrp.CFrame = CFrame.new(goal) * rot
    pcall(function() hrp.AssemblyLinearVelocity = Vector3.zero end)
end

local function refreshMode()
    if Saved.fly then
        State.mode = "fly"
    elseif Saved.tp then
        State.mode = "tp"
    else
        State.mode = "off"
    end
    State.phase = "steal"
end

-- ====================== UI HELPERS ======================
local WHITE = Color3.fromRGB(255, 255, 255)
local DARK  = Color3.fromRGB(60, 34, 104)
local searchables = {}
local orders = {}
local pages, pageScroll, navItems = {}, {}, {}
local search, applySearch
local activeTab = "farm"
local L_count
local hidCon

local function new(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props) do o[k] = v end
    if parent then o.Parent = parent end
    return o
end

local function corner(o, r)
    return new("UICorner", { CornerRadius = UDim.new(0, r) }, o)
end

local function stroke(o, trans, thick)
    return new("UIStroke", { Color = WHITE, Transparency = trans or 0.35, Thickness = thick or 1.4 }, o)
end

local function orderOf(sc)
    orders[sc] = (orders[sc] or 0) + 1
    return orders[sc]
end

-- ====================== WINDOW ======================
local W, H = 620, 460
local cam = Workspace.CurrentCamera
local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)

local win = new("Frame", {
    Name = "Voidware",
    Size = UDim2.fromOffset(W, H),
    Position = UDim2.fromOffset(vp.X * 0.60 - W / 2, vp.Y * 0.5 - H / 2),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
})

local border = new("Frame", {
    Size = UDim2.new(1, 3, 1, 3),
    Position = UDim2.fromOffset(-1.5, -1.5),
    BackgroundColor3 = Color3.fromRGB(232, 222, 255),
    BackgroundTransparency = 0.5,
    BorderSizePixel = 0,
}, win)
corner(border, 21)

local shell = new("Frame", {
    Size = UDim2.fromScale(1, 1),
    BackgroundColor3 = Color3.fromRGB(104, 62, 160),
    BackgroundTransparency = Saved.opacity,
    BorderSizePixel = 0,
}, win)
corner(shell, 19)
local shellGrad = new("UIGradient", { Rotation = 70 }, shell)
shellGrad.Color = ColorSequence.new(Color3.fromRGB(120, 74, 188), Color3.fromRGB(84, 48, 138))

-- header
local header = new("Frame", { Size = UDim2.new(1, 0, 0, 48), BackgroundTransparency = 1 }, shell)
local hdrag = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Active = true }, header)

local logo = new("Frame", {
    Position = UDim2.fromOffset(16, 10),
    Size = UDim2.fromOffset(28, 28),
    BackgroundColor3 = WHITE,
    BorderSizePixel = 0,
}, header)
corner(logo, 8)
new("TextLabel", {
    Size = UDim2.fromScale(1, 1),
    BackgroundTransparency = 1,
    Font = Enum.Font.GothamBold,
    TextSize = 16,
    Text = "V",
    TextColor3 = DARK,
}, logo)

new("TextLabel", {
    Position = UDim2.fromOffset(52, 6),
    Size = UDim2.fromOffset(160, 22),
    BackgroundTransparency = 1,
    Font = Enum.Font.GothamBold,
    TextSize = 18,
    Text = "Voidware",
    TextColor3 = WHITE,
    TextXAlignment = Enum.TextXAlignment.Left,
}, header)
new("TextLabel", {
    Position = UDim2.fromOffset(52, 26),
    Size = UDim2.fromOffset(160, 12),
    BackgroundTransparency = 1,
    Font = Enum.Font.Gotham,
    TextSize = 10,
    Text = "discord.gg/voidware",
    TextColor3 = WHITE,
    TextTransparency = 0.5,
    TextXAlignment = Enum.TextXAlignment.Left,
}, header)

local lang = new("Frame", {
    Position = UDim2.fromOffset(156, 12),
    Size = UDim2.fromOffset(46, 24),
    BackgroundColor3 = WHITE,
    BackgroundTransparency = 0.05,
    BorderSizePixel = 0,
}, header)
corner(lang, 12)
new("TextLabel", {
    Size = UDim2.fromScale(1, 1),
    BackgroundTransparency = 1,
    Font = Enum.Font.GothamBold,
    TextSize = 11,
    Text = "en",
    TextColor3 = DARK,
}, lang)

local body = new("Frame", {
    Position = UDim2.fromOffset(0, 48),
    Size = UDim2.new(1, 0, 1, -48),
    BackgroundTransparency = 1,
}, shell)

-- window buttons
local minimized, big = false, false
local function winBtn(glyph, offsetRight, fn)
    local b = new("TextButton", {
        Position = UDim2.new(1, offsetRight, 0, 11),
        Size = UDim2.fromOffset(26, 24),
        BackgroundTransparency = 1,
        Text = glyph,
        Font = Enum.Font.GothamBold,
        TextSize = 15,
        TextColor3 = WHITE,
        TextTransparency = 0.25,
        AutoButtonColor = false,
    }, header)
    b.MouseEnter:Connect(function() b.TextTransparency = 0 end)
    b.MouseLeave:Connect(function() b.TextTransparency = 0.25 end)
    b.MouseButton1Click:Connect(fn)
    return b
end

winBtn("—", -92, function()
    minimized = not minimized
    body.Visible = not minimized
    local h = minimized and 48 or (big and 560 or H)
    TweenService:Create(win, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
        Size = UDim2.fromOffset(big and 780 or W, h),
    }):Play()
end)

winBtn("□", -64, function()
    big = not big
    local nw, nh = big and 780 or W, big and 560 or H
    TweenService:Create(win, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
        Size = UDim2.fromOffset(nw, minimized and 48 or nh),
    }):Play()
end)

local function unload()
    save(true)
    State.mode = "off"
    if hidCon then hidCon:Disconnect() end
    win:Destroy()
end

winBtn("×", -36, function() unload() end)

-- dragging
local dragging, dragOff = false, Vector2.new()
hdrag.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragOff = Vector2.new(input.Position.X, input.Position.Y) - Vector2.new(win.AbsolutePosition.X, win.AbsolutePosition.Y)
    end
end)
UserInputService.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        win.Position = UDim2.fromOffset(input.Position.X - dragOff.X, input.Position.Y - dragOff.Y)
    end
end)
UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = false
    end
end)

-- ====================== SIDEBAR ======================
local side = new("Frame", {
    Position = UDim2.fromOffset(12, 10),
    Size = UDim2.new(0, 176, 1, -20),
    BackgroundTransparency = 1,
}, body)

-- search
local sbox = new("Frame", {
    Size = UDim2.fromOffset(176, 34),
    BackgroundColor3 = WHITE,
    BackgroundTransparency = 0.90,
    BorderSizePixel = 0,
}, side)
corner(sbox, 10)
local ring = new("Frame", { Position = UDim2.fromOffset(12, 11), Size = UDim2.fromOffset(11, 11), BackgroundTransparency = 1 }, sbox)
corner(ring, 6)
stroke(ring, 0.4, 1.5)
search = new("TextBox", {
    Position = UDim2.fromOffset(30, 0),
    Size = UDim2.new(1, -38, 1, 0),
    BackgroundTransparency = 1,
    Font = Enum.Font.Gotham,
    TextSize = 13,
    PlaceholderText = "Search",
    PlaceholderColor3 = Color3.fromRGB(210, 200, 228),
    Text = "",
    TextColor3 = WHITE,
    TextXAlignment = Enum.TextXAlignment.Left,
    ClearTextOnFocus = false,
}, sbox)

-- nav
local TABS = {
    { id = "info", name = "Information", icon = "circle" },
    { id = "gui",  name = "GUI Settings", icon = "square" },
    { id = "farm", name = "Auto Farm", icon = "diamond" },
    { id = "eggs", name = "Egg Selected", icon = "circle", section = "Taming" },
}
local cursor = 46
for _, t in ipairs(TABS) do
    if t.section then
        new("TextLabel", {
            Position = UDim2.fromOffset(12, cursor + 4),
            Size = UDim2.fromOffset(150, 18),
            BackgroundTransparency = 1,
            Font = Enum.Font.GothamBold,
            TextSize = 12,
            Text = t.section,
            TextColor3 = WHITE,
            TextTransparency = 0.15,
            TextXAlignment = Enum.TextXAlignment.Left,
        }, side)
        cursor = cursor + 26
    end
    local item = new("TextButton", {
        Position = UDim2.fromOffset(0, cursor),
        Size = UDim2.fromOffset(176, 34),
        BackgroundColor3 = WHITE,
        BackgroundTransparency = 1,
        Text = "",
        AutoButtonColor = false,
    }, side)
    corner(item, 10)
    local ic = new("Frame", {
        Position = UDim2.fromOffset(12, 11),
        Size = UDim2.fromOffset(12, 12),
        BackgroundTransparency = 1,
    }, item)
    corner(ic, t.icon == "square" and 3 or 6)
    if t.icon == "diamond" then ic.Rotation = 45 end
    local st = stroke(ic, 0.45, 1.6)
    local lb = new("TextLabel", {
        Position = UDim2.fromOffset(34, 0),
        Size = UDim2.new(1, -40, 1, 0),
        BackgroundTransparency = 1,
        Font = Enum.Font.GothamSemibold,
        TextSize = 13,
        Text = t.name,
        TextColor3 = WHITE,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, item)
    lb.TextTransparency = 0.25
    navItems[t.id] = { item = item, label = lb, strokes = { st } }
    item.MouseEnter:Connect(function()
        if activeTab ~= t.id then item.BackgroundTransparency = 0.94 end
    end)
    item.MouseLeave:Connect(function()
        if activeTab ~= t.id then item.BackgroundTransparency = 1 end
    end)
    cursor = cursor + 38
end

-- bottom status
local statusBox = new("Frame", {
    Position = UDim2.new(0, 0, 1, -42),
    Size = UDim2.fromOffset(176, 36),
    BackgroundTransparency = 1,
}, side)
local av = new("Frame", {
    Position = UDim2.fromOffset(2, 3),
    Size = UDim2.fromOffset(30, 30),
    BackgroundColor3 = WHITE,
    BackgroundTransparency = 0.05,
    BorderSizePixel = 0,
}, statusBox)
corner(av, 15)
new("TextLabel", {
    Size = UDim2.fromScale(1, 1),
    BackgroundTransparency = 1,
    Font = Enum.Font.GothamBold,
    TextSize = 13,
    Text = "R",
    TextColor3 = DARK,
}, av)
L_count = new("TextLabel", {
    Position = UDim2.fromOffset(42, 2),
    Size = UDim2.fromOffset(120, 32),
    BackgroundTransparency = 1,
    Font = Enum.Font.GothamSemibold,
    TextSize = 11,
    Text = "0\n0",
    TextColor3 = WHITE,
    TextTransparency = 0.15,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextYAlignment = Enum.TextYAlignment.Center,
}, statusBox)

-- ====================== CONTENT ======================
local content = new("Frame", {
    Position = UDim2.fromOffset(198, 10),
    Size = UDim2.new(1, -210, 1, -20),
    BackgroundTransparency = 1,
}, body)

local function makePage(id)
    local p = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false }, content)
    local sc = new("ScrollingFrame", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 3,
        ScrollBarImageColor3 = WHITE,
        ScrollBarImageTransparency = 0.65,
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollingDirection = Enum.ScrollingDirection.Y,
    }, p)
    new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 8) }, sc)
    pages[id] = p
    pageScroll[id] = sc
    return sc
end

local function section(sc, text)
    local f = new("Frame", { Size = UDim2.new(1, -8, 0, 30), BackgroundTransparency = 1, LayoutOrder = orderOf(sc) }, sc)
    new("TextLabel", {
        Position = UDim2.fromOffset(12, 6),
        Size = UDim2.new(1, -12, 0, 20),
        BackgroundTransparency = 1,
        Font = Enum.Font.GothamBold,
        TextSize = 13,
        Text = text,
        TextColor3 = WHITE,
        TextTransparency = 0.05,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, f)
    return f
end

local function note(sc, text, height)
    local f = new("Frame", { Size = UDim2.new(1, -8, 0, height or 40), BackgroundTransparency = 1, LayoutOrder = orderOf(sc) }, sc)
    new("TextLabel", {
        Position = UDim2.fromOffset(12, 0),
        Size = UDim2.new(1, -24, 1, 0),
        BackgroundTransparency = 1,
        Font = Enum.Font.Gotham,
        TextSize = 11,
        Text = text,
        TextColor3 = WHITE,
        TextTransparency = 0.4,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top,
    }, f)
    return f
end

local function chevrons(pill)
    new("TextLabel", {
        Position = UDim2.new(1, -17, 0.5, -8),
        Size = UDim2.fromOffset(10, 7),
        BackgroundTransparency = 1,
        Font = Enum.Font.GothamBold,
        TextSize = 5,
        Text = "▲",
        TextColor3 = WHITE,
        TextTransparency = 0.35,
    }, pill)
    new("TextLabel", {
        Position = UDim2.new(1, -17, 0.5, 1),
        Size = UDim2.fromOffset(10, 7),
        BackgroundTransparency = 1,
        Font = Enum.Font.GothamBold,
        TextSize = 5,
        Text = "▼",
        TextColor3 = WHITE,
        TextTransparency = 0.35,
    }, pill)
end

local function rowBase(sc, title, height)
    local row = new("TextButton", {
        Size = UDim2.new(1, -8, 0, height or 44),
        BackgroundColor3 = WHITE,
        BackgroundTransparency = 0.88,
        Text = "",
        AutoButtonColor = false,
        LayoutOrder = orderOf(sc),
    }, sc)
    corner(row, 10)
    local tl = new("TextLabel", {
        Position = UDim2.fromOffset(16, 0),
        Size = UDim2.new(1, -150, 1, 0),
        BackgroundTransparency = 1,
        Font = Enum.Font.GothamBold,
        TextSize = 14,
        Text = title,
        TextColor3 = WHITE,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, row)
    row.MouseEnter:Connect(function() row.BackgroundTransparency = 0.84 end)
    row.MouseLeave:Connect(function() row.BackgroundTransparency = 0.88 end)
    searchables[#searchables + 1] = { row = row, text = title }
    return row, tl
end

-- row with a dropdown pill that cycles through values on click
local function cyclerRow(sc, title, values, initialIdx, onChange)
    local api = {}
    local row = rowBase(sc, title, 44)
    local pill = new("Frame", {
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -10, 0.5, 0),
        Size = UDim2.fromOffset(118, 26),
        BackgroundColor3 = WHITE,
        BackgroundTransparency = 0.88,
        BorderSizePixel = 0,
    }, row)
    corner(pill, 8)
    local val = new("TextLabel", {
        Position = UDim2.fromOffset(10, 0),
        Size = UDim2.new(1, -30, 1, 0),
        BackgroundTransparency = 1,
        Font = Enum.Font.GothamSemibold,
        TextSize = 12,
        Text = "",
        TextColor3 = WHITE,
        TextTransparency = 0.15,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
    }, pill)
    chevrons(pill)

    local idx = math.clamp(initialIdx or 1, 1, #values)
    local function paint()
        val.Text = tostring(values[idx])
    end
    paint()
    api.get = function() return idx, values[idx] end
    api.set = function(i, fire)
        idx = math.clamp(i, 1, #values)
        paint()
        if fire and onChange then onChange(idx, values[idx]) end
    end
    row.MouseButton1Click:Connect(function()
        idx = idx % #values + 1
        paint()
        if onChange then onChange(idx, values[idx]) end
    end)
    return api
end

-- row with a pointer icon that runs an action on click
local function actionRow(sc, title, onClick)
    local row = rowBase(sc, title, 44)
    new("TextLabel", {
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -18, 0.5, 0),
        Size = UDim2.fromOffset(20, 22),
        BackgroundTransparency = 1,
        Font = Enum.Font.GothamBold,
        TextSize = 19,
        Text = "›",
        TextColor3 = WHITE,
        TextTransparency = 0.25,
    }, row)
    row.MouseButton1Click:Connect(onClick)
    return row
end

-- row with a slider and a percent pill
local function sliderRow(sc, title, initial, changed)
    local row = new("Frame", {
        Size = UDim2.new(1, -8, 0, 50),
        BackgroundColor3 = WHITE,
        BackgroundTransparency = 0.88,
        BorderSizePixel = 0,
        LayoutOrder = orderOf(sc),
    }, sc)
    corner(row, 10)
    new("TextLabel", {
        Position = UDim2.fromOffset(16, 8),
        Size = UDim2.new(1, -100, 0, 18),
        BackgroundTransparency = 1,
        Font = Enum.Font.GothamBold,
        TextSize = 14,
        Text = title,
        TextColor3 = WHITE,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, row)
    local val = new("TextLabel", {
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -16, 0, 9),
        Size = UDim2.fromOffset(60, 16),
        BackgroundTransparency = 1,
        Font = Enum.Font.GothamBold,
        TextSize = 12,
        Text = "0%",
        TextColor3 = WHITE,
        TextTransparency = 0.15,
        TextXAlignment = Enum.TextXAlignment.Right,
    }, row)
    local bar = new("Frame", {
        Position = UDim2.fromOffset(16, 34),
        Size = UDim2.new(1, -32, 0, 5),
        BackgroundColor3 = WHITE,
        BackgroundTransparency = 0.82,
        BorderSizePixel = 0,
    }, row)
    corner(bar, 3)
    local fill = new("Frame", { Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = WHITE, BackgroundTransparency = 0.15, BorderSizePixel = 0 }, bar)
    corner(fill, 3)
    local knob = new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Size = UDim2.fromOffset(12, 12),
        Position = UDim2.new(0, 0, 0.5, 0),
        BackgroundColor3 = WHITE,
        BorderSizePixel = 0,
        ZIndex = 2,
    }, bar)
    corner(knob, 6)

    local t = math.clamp(initial, 0, 1)
    local function paint()
        fill.Size = UDim2.new(t, 0, 1, 0)
        knob.Position = UDim2.new(t, 0, 0.5, 0)
        val.Text = tostring(math.floor(t * 100 + 0.5)) .. "%"
    end
    paint()

    local hit = new("TextButton", {
        Position = UDim2.fromOffset(-8, -12),
        Size = UDim2.new(1, 16, 0, 28),
        BackgroundTransparency = 1,
        Text = "",
    }, bar)
    local sdrag = false
    hit.MouseButton1Down:Connect(function() sdrag = true end)
    UserInputService.InputChanged:Connect(function(input)
        if sdrag and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local rel = (input.Position.X - bar.AbsolutePosition.X) / bar.AbsoluteSize.X
            t = math.clamp(rel, 0, 1)
            paint()
            changed(t)
        end
    end)
    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then sdrag = false end
    end)
    searchables[#searchables + 1] = { row = row, text = title }
    return { set = function(v) t = math.clamp(v, 0, 1); paint() end }
end

-- row with a label on the left and a live value on the right
local function valueRow(sc, label, initial)
    local row = new("Frame", {
        Size = UDim2.new(1, -8, 0, 40),
        BackgroundColor3 = WHITE,
        BackgroundTransparency = 0.88,
        BorderSizePixel = 0,
        LayoutOrder = orderOf(sc),
    }, sc)
    corner(row, 10)
    new("TextLabel", {
        Position = UDim2.fromOffset(16, 0),
        Size = UDim2.new(1, -150, 1, 0),
        BackgroundTransparency = 1,
        Font = Enum.Font.GothamBold,
        TextSize = 13,
        Text = label,
        TextColor3 = WHITE,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, row)
    local v = new("TextLabel", {
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -16, 0.5, 0),
        Size = UDim2.fromOffset(140, 20),
        BackgroundTransparency = 1,
        Font = Enum.Font.GothamSemibold,
        TextSize = 12,
        Text = tostring(initial),
        TextColor3 = WHITE,
        TextTransparency = 0.15,
        TextXAlignment = Enum.TextXAlignment.Right,
        TextTruncate = Enum.TextTruncate.AtEnd,
    }, row)
    searchables[#searchables + 1] = { row = row, text = label }
    return v
end

-- ====================== PAGES ======================
-- Auto Farm
local scFarm = makePage("farm")
cyclerRow(scFarm, "Items Choice", { "All", "Selected" }, Saved.pick == "sel" and 2 or 1, function(idx)
    Saved.pick = (idx == 2) and "sel" or "all"
    save()
end)
cyclerRow(scFarm, "Steal Mode", { "Off", "Fly", "Teleport" }, Saved.fly and 2 or (Saved.tp and 3 or 1), function(idx)
    Saved.fly = (idx == 2)
    Saved.tp = (idx == 3)
    refreshMode()
    save()
end)
section(scFarm, "Place & Hatch")
cyclerRow(scFarm, "Place Carried Eggs", { "Off", "On" }, Saved.place and 2 or 1, function(idx)
    Saved.place = (idx == 2)
    save()
end)
cyclerRow(scFarm, "Auto Place Every 5", { "Off", "On" }, Saved.every5 and 2 or 1, function(idx)
    Saved.every5 = (idx == 2)
    save()
end)
actionRow(scFarm, "Go Home Now", function()
    State.phase = "home"
end)

-- GUI Settings
local scGui = makePage("gui")
local t0 = (0.40 - math.clamp(Saved.opacity, 0.04, 0.40)) / 0.36
sliderRow(scGui, "Panel opacity", t0, function(t)
    local op = 0.40 - 0.36 * t
    shell.BackgroundTransparency = op
    Saved.opacity = op
    save()
end)
actionRow(scGui, "Center window", function()
    local c = Workspace.CurrentCamera
    local size = c and c.ViewportSize or vp
    win.Position = UDim2.fromOffset(size.X * 0.60 - win.AbsoluteSize.X / 2, size.Y * 0.5 - win.AbsoluteSize.Y / 2)
end)
actionRow(scGui, "Unload script", function() unload() end)
note(scGui, "RightShift hides and shows the panel. Settings are saved to revahub_cfg.json in the executor workspace.", 34)

-- Information
local scInfo = makePage("info")
local L_mode = valueRow(scInfo, "Steal mode", "off")
local L_phase = valueRow(scInfo, "Phase", "steal")
local L_eggs = valueRow(scInfo, "Eggs found", "0")
local L_stands = valueRow(scInfo, "Stands found", "0")
local L_home = valueRow(scInfo, "Home", "-")
local L_grab = valueRow(scInfo, "Grabbed", "0")
valueRow(scInfo, "Executor", ExecName)
note(scInfo, "Map discovery is the PAT table at the top of the script — if Eggs or Stands stay 0, add the real object names there.", 34)

-- Egg Selected
local scEggs = makePage("eggs")
note(scEggs, "Checked eggs only (works with Items Choice = Selected).", 20)
local eggRows = {}
local eggSig = nil

local function rebuildEggs()
    local names, seen = {}, {}
    for _, e in ipairs(State.eggs) do
        if not seen[e.name] then
            seen[e.name] = true
            names[#names + 1] = e.name
        end
    end
    table.sort(names)
    local sig = table.concat(names, "|")
    if eggSig ~= nil and sig == eggSig then return end
    eggSig = sig
    for _, r in ipairs(eggRows) do r:Destroy() end
    eggRows = {}
    for i, name in ipairs(names) do
        local row = new("TextButton", {
            Size = UDim2.new(1, -8, 0, 38),
            BackgroundColor3 = WHITE,
            BackgroundTransparency = 0.88,
            Text = "",
            AutoButtonColor = false,
            LayoutOrder = 1000 + i,
        }, scEggs)
        corner(row, 10)
        local on = Saved.eggs[name] == true
        new("TextLabel", {
            Position = UDim2.fromOffset(16, 0),
            Size = UDim2.new(1, -60, 1, 0),
            BackgroundTransparency = 1,
            Font = Enum.Font.GothamSemibold,
            TextSize = 13,
            Text = name,
            TextColor3 = WHITE,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
        }, row)
        local box = new("Frame", {
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, -14, 0.5, 0),
            Size = UDim2.fromOffset(18, 18),
            BackgroundColor3 = WHITE,
            BackgroundTransparency = 0.88,
            BorderSizePixel = 0,
        }, row)
        corner(box, 5)
        local st = stroke(box, 0.35, 1.2)
        local function paint()
            box.BackgroundTransparency = on and 0 or 0.88
            st.Transparency = on and 1 or 0.35
        end
        paint()
        row.MouseButton1Click:Connect(function()
            on = not on
            Saved.eggs[name] = on
            paint()
            save()
        end)
        eggRows[#eggRows + 1] = row
    end
end

-- ====================== TABS / SEARCH ======================
applySearch = function()
    local q = string.lower(search.Text)
    for _, item in ipairs(searchables) do
        item.row.Visible = (q == "") or (string.find(string.lower(item.text), q, 1, true) ~= nil)
    end
end
search:GetPropertyChangedSignal("Text"):Connect(applySearch)

local function showTab(id)
    activeTab = id
    for pid, p in pairs(pages) do p.Visible = (pid == id) end
    for tid, it in pairs(navItems) do
        local on = (tid == id)
        it.item.BackgroundTransparency = on and 0.84 or 1
        it.label.TextTransparency = on and 0 or 0.25
        for _, st in ipairs(it.strokes) do st.Transparency = on and 0.05 or 0.45 end
    end
    applySearch()
end
for tid, it in pairs(navItems) do
    it.item.MouseButton1Click:Connect(function() showTab(tid) end)
end
showTab("farm")

-- ====================== SHOW / UNLOAD ======================
hidCon = UserInputService.InputBegan:Connect(function(input, gp)
    if not gp and input.KeyCode == Enum.KeyCode.RightShift then
        win.Visible = not win.Visible
    end
end)

-- ====================== MAIN LOOP ======================
task.spawn(function()
    local char = LP.Character or LP.CharacterAdded:Wait()
    local hrp = char:WaitForChild("HumanoidRootPart", 5)
    if hrp then State.origin = hrp.Position end
    if Saved.fly then State.mode = "fly" elseif Saved.tp then State.mode = "tp" end
end)

task.spawn(function()
    local acc = 0
    while win.Parent do
        local dt = task.wait(0.05)
        acc = acc + dt
        if acc >= 1.0 then
            acc = 0
            pcall(function()
                State.eggs = scan(PAT.egg)
                State.stands = scan(PAT.stand)
                if State.origin and #State.stands > 0 then
                    local best, bd = nil, math.huge
                    for _, s in ipairs(State.stands) do
                        local dd = (s.pos - State.origin).Magnitude
                        if dd < bd then best, bd = s, dd end
                    end
                    State.home = best
                end
                if State.target then
                    local found = false
                    for _, e in ipairs(State.eggs) do
                        if e.obj == State.target then found = true break end
                    end
                    if not found then
                        State.grabbed = State.grabbed + 1
                        State.target = nil
                    elseif os.clock() - State.targetTime > 4 then
                        State.target = nil
                    end
                end
            end)
        end

        if State.mode ~= "off" then
            local hrp = getHRP()
            if hrp then
                if State.phase == "home" then
                    local h = State.home
                    if h then
                        local goal = h.pos + TP_OFFSET
                        if State.mode == "tp" then
                            if (hrp.Position - goal).Magnitude > 5 then
                                teleport(goal)
                            else
                                task.wait(0.25)
                                State.grabbed = 0
                                State.target = nil
                                State.phase = "steal"
                            end
                        else
                            flyTo(goal, dt)
                            if (hrp.Position - goal).Magnitude < 4 then
                                task.wait(0.25)
                                State.grabbed = 0
                                State.target = nil
                                State.phase = "steal"
                            end
                        end
                    else
                        State.phase = "steal"
                    end
                else
                    local e = nearestEgg(hrp.Position)
                    if e then
                        if State.target == nil then
                            State.target = e.obj
                            State.targetTime = os.clock()
                        end
                        local goal = e.pos + TP_OFFSET
                        if State.mode == "tp" then
                            if (hrp.Position - goal).Magnitude > 4 then teleport(goal) end
                        else
                            flyTo(goal, dt)
                        end
                    elseif State.grabbed > 0 and Saved.place then
                        State.phase = "home"
                    end
                    if Saved.every5 and State.grabbed >= 5 then
                        State.phase = "home"
                    end
                end
            end
        elseif State.phase ~= "steal" then
            State.phase = "steal"
        end
    end
end)

task.spawn(function()
    local upd, eggT = 0, 0
    while win.Parent do
        local dt = task.wait(0.25)
        upd = upd + dt
        eggT = eggT + dt
        if upd >= 0.5 then
            upd = 0
            L_mode.Text = State.mode
            L_phase.Text = State.phase
            L_eggs.Text = tostring(#State.eggs)
            L_stands.Text = tostring(#State.stands)
            L_home.Text = State.home and State.home.name or "-"
            L_grab.Text = tostring(State.grabbed)
            L_count.Text = tostring(State.grabbed) .. "\n" .. tostring(#State.eggs)
        end
        if eggT >= 1.5 then
            eggT = 0
            rebuildEggs()
        end
    end
end)

if type(syn) == "table" and type(syn.protect_gui) == "function" then pcall(syn.protect_gui, win) end
win.Parent = PARENT
