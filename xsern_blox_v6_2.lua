-- xSerndev | Blox Fruits | v6.2 | Update 31 (2026-12-24) | patched against xsern_full_re dump 2026-12-27
-- cook45 for kindmops | built from 4 recon passes incl movement_test + commf probes
-- confirmed: TweenService on HRP.CFrame = 0 snapback at speed 170
-- all quest NPCs/mobs/bosses verified from world_origin dumps, correct remotes probed
-- hardcoded against live recon data: Krampus/Chimney/Gift/Santa/TreeElf/Snowman remotes,
-- Brig2 boat, Draco race trial, GetBestQuestNPC, relic combos, elite hunter paths

if not game:IsLoaded() then game.Loaded:Wait() end
repeat task.wait() until game.Players.LocalPlayer

--==[ SERVICES ]==--
local Players    = cloneref and cloneref(game:GetService("Players")) or game:GetService("Players")
local RS         = cloneref and cloneref(game:GetService("ReplicatedStorage")) or game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TS         = cloneref and cloneref(game:GetService("TweenService")) or game:GetService("TweenService")
local TPS        = cloneref and cloneref(game:GetService("TeleportService")) or game:GetService("TeleportService")
local Lighting   = game:GetService("Lighting")
local HttpService = game:GetService("HttpService")
local CS         = game:GetService("CollectionService")
local VIM        = game:GetService("VirtualInputManager")
local UIS        = game:GetService("UserInputService")
local CoreGui    = cloneref and cloneref(game:GetService("CoreGui")) or game:GetService("CoreGui")

local LP = Players.LocalPlayer
local CommF_ = RS:WaitForChild("Remotes"):WaitForChild("CommF_")
local CommE  = RS.Remotes:WaitForChild("CommE")

-- Christmas-specific remotes (from recon)
local XmasEvent   = RS.Remotes:FindFirstChild("ChristmasEvent")
local XmasSleigh  = RS.Remotes:FindFirstChild("ChristmasSleigh")
local XmasKrampusExpress = RS.Remotes:FindFirstChild("ChristmasKrampusExpress")
local XmasKrampusGate    = RS.Remotes:FindFirstChild("ChristmasKrampusGate")
local XmasSanta   = RS.Remotes:FindFirstChild("ChristmasSanta")
local XmasTreeElf = RS.Remotes:FindFirstChild("ChristmasTreeElf")
local SnowmanStack = RS.Remotes:FindFirstChild("SnowmanStackRemote")
local RoomManager = RS.Remotes:FindFirstChild("RoomManager")
local GetBestQuestNPC = RS.Remotes:FindFirstChild("GetBestQuestNPC")
-- BoatUtil helper from decompiled source (unused Ship/Leviathan/ShipOperations/SailingPerks/ServerSeat remote vars removed to free register slots)
local DracoTrial = RS.Remotes:FindFirstChild("DracoTrial")

local MaxLevel = (workspace:GetAttribute("LEVEL_CAP") or 2800)

--==[ STATE + PRE-KILL ]==--
if getgenv().xSern and getgenv().xSern.Uninject then pcall(getgenv().xSern.Uninject) end
-- stop modules left by ANY older build (they used `x = x or` and survived re-injects)
pcall(function() getgenv().xSern_WASDMacro.stop() end)
getgenv().xSern_tikiIdx, getgenv().xSern_tikiDone = nil, nil
getgenv().xSern = {Flags={}, Webhook={url="",events={}}, Killed=false, Connections={}, Threads={}, Settings={}}
local X = getgenv().xSern
local F, S = X.Flags, X.Settings
local function trackConn(c) table.insert(X.Connections, c); return c end
local U = {}  -- helper namespace (keeps top-level under Luau's 200-register cap)
local function trackThread(t) table.insert(X.Threads, t); return t end
-- forward declarations: these were referenced before their `local` definition and resolved to nil globals
local ensureSeated, citizenFarm, bartiloFarm, autoSecretLevels, autoLair
-- Fluent lives inside the UI IIFE; game-logic code notifies through this shim instead of a nil global
local function notify(title, content, dur)
    local fl = X.Fluent
    if fl then pcall(function() fl:Notify({Title=title, Content=content, Duration=dur or 4}) end) end
end

--==[ FS ]==--
local hasfs = (writefile and readfile and isfile and makefolder and isfolder) ~= nil
local ROOT, CFG = "xsern_blox", "xsern_blox/configs"
if hasfs then
    if not isfolder(ROOT) then makefolder(ROOT) end
    if not isfolder(CFG)  then makefolder(CFG)  end
end

--==[ DEBUG ]==--
local logCache, uiLogBuffer, logFrame = {}, {}, nil
-- LOG GATE: nothing is logged during script start, and afterwards only while at least one feature is ON
-- (or for 15 s after pressing a menu button). Errors ("ERR ...") always pass. Debug tab: "Verbose" overrides.
X.ActiveFlags = {"AutoFarmLevel","AutoMastery","CitizenFarm","BartiloFarm","AutoFarmMaterial","AutoBoss","AutoLeviathanOnly",
    "AutoFrozenDim","AutoRetrieveHeart","AutoSeaEvent","Raid_Dark","AutoChristmas",
    "AutoFruitSniper","AutoRainWait","AutoDraco","AutoElite","AutoStats","AutoBuyHaki","AutoSecretLevels","AutoProspector","AutoM1SeaBeast",
    "KillAura","SlowPunch","Fly","PlayerNoclip","ESPMaster","AntiAFK","AutoDodge","AutoBounty","ArgsDumper"}
X.anyOn = function()
    local F0 = X.Flags
    for _, k in X.ActiveFlags do if F0[k] then return true end end
    return false
end
X.logAllowed = function(msg)
    if X.DebugAll then return true end
    if type(msg) == "string" and msg:sub(1, 3) == "ERR" then return true end
    if not X.Ready then return false end
    return X.anyOn() or (X._manualUntil or 0) > tick()
end
local function dbg(tag, msg, force)
    if not X.logAllowed(msg) then return end
    local key = tag .. "|" .. msg
    if not force and logCache[key] and (tick() - logCache[key]) < 2 then return end
    logCache[key] = tick()
    local line = ("[%s] [%s] %s"):format(os.date("%H:%M:%S"), tag, msg)
    print(line)
    if X.LogFile and appendfile then pcall(appendfile, X.LogFile, line .. "\n") end
    table.insert(uiLogBuffer, line)
    if #uiLogBuffer > 250 then table.remove(uiLogBuffer, 1) end
    if logFrame and logFrame.Parent then
        logFrame.Text = table.concat(uiLogBuffer, "\n")
        pcall(function() logFrame.CanvasPosition = Vector2.new(0, 9999999) end)
    end
end
local function safe(tag, fn, ...)
    local ok, err = pcall(fn, ...)
    if not ok then dbg(tag, "ERR " .. tostring(err), true) end
    return ok, err
end

--==[ TRACE — logs every unverified server call: args, return values, errors, time ]==--
if hasfs and appendfile then
    pcall(function() if not isfolder(ROOT .. "/logs") then makefolder(ROOT .. "/logs") end end)
    X.LogFile = ROOT .. "/logs/session_" .. os.date("%Y%m%d_%H%M%S") .. ".txt"
    pcall(writefile, X.LogFile, "xSerndev trace log\n")
end
local function ser(v, depth)
    depth = depth or 0
    local t = typeof(v)
    if t == "Instance" then local ok, n = pcall(function() return v:GetFullName() end); return "<" .. v.ClassName .. " " .. (ok and n or "?") .. ">" end
    if t == "Vector3" then return ("V3(%.1f,%.1f,%.1f)"):format(v.X, v.Y, v.Z) end
    if t == "CFrame" then return ("CF(%.1f,%.1f,%.1f)"):format(v.X, v.Y, v.Z) end
    if t == "string" then return '"' .. (#v > 120 and v:sub(1, 120) .. "…" or v) .. '"' end
    if t == "table" then
        if depth >= 2 then return "{…}" end
        local parts, n = {}, 0
        for k, val in pairs(v) do
            n += 1; if n > 12 then table.insert(parts, "…"); break end
            table.insert(parts, tostring(k) .. "=" .. ser(val, depth + 1))
        end
        return "{" .. table.concat(parts, ", ") .. "}"
    end
    return tostring(v)
end
X.ser = ser
local function traceCall(kind, label, fn, ...)
    local args = table.pack(...)
    local a = {}
    for i = 1, args.n do a[i] = ser(args[i]) end
    local t0 = os.clock()
    local res = table.pack(pcall(fn, ...))
    local ms = (os.clock() - t0) * 1000
    if res[1] then
        local r = {}
        for i = 2, res.n do r[#r + 1] = ser(res[i]) end
        dbg("trace", ("%s %s(%s) -> %s [%.0fms]"):format(kind, label, table.concat(a, ", "), #r > 0 and table.concat(r, ", ") or "nil", ms), true)
        return table.unpack(res, 2, res.n)
    else
        dbg("trace", ("%s %s(%s) ERROR %s"):format(kind, label, table.concat(a, ", "), tostring(res[2])), true)
        error(res[2], 0)
    end
end
-- CommF_ wrapper (AddPoint/Buso are high-frequency: only logged when the result changes)
local quiet = {AddPoint = true, Buso = true}
X.CF = function(cmd, ...)
    if quiet[cmd] then
        local res = table.pack(CommF_:InvokeServer(cmd, ...))
        local key = cmd .. ser(res[1])
        if X._lastQuiet ~= key then X._lastQuiet = key; dbg("trace", "CommF_ " .. cmd .. " -> " .. ser(res[1]), true) end
        return table.unpack(res, 1, res.n)
    end
    return traceCall("CommF_", tostring(cmd), function(...) return CommF_:InvokeServer(cmd, ...) end, ...)
end
X.FS = function(remote, ...)
    if not remote then dbg("trace", "FireServer on MISSING remote (nil)", true); return end
    return traceCall("Fire", remote.Name, function(...) return remote:FireServer(...) end, ...)
end
X.IS = function(remote, ...)
    if not remote then dbg("trace", "InvokeServer on MISSING remote (nil)", true); return end
    return traceCall("Invoke", remote.Name, function(...) return remote:InvokeServer(...) end, ...)
end
X.dumpObj = function(tag, v, maxChildren)
    if not v then dbg(tag, "dumpObj: nil", true); return end
    local kids = {}
    for i, c in v:GetChildren() do if i > (maxChildren or 30) then table.insert(kids, "…"); break end; table.insert(kids, c.Name .. ":" .. c.ClassName) end
    local attrs = {}
    for k, val in v:GetAttributes() do table.insert(attrs, k .. "=" .. ser(val)) end
    local pos = "-"
    pcall(function() pos = ser(v:IsA("Model") and v:GetPivot().Position or v.Position) end)
    dbg(tag, ("OBJ %s [%s] pos=%s tags=%s attrs={%s} kids={%s}"):format(v:GetFullName(), v.ClassName, pos,
        table.concat(CS:GetTags(v), ","), table.concat(attrs, ", "), table.concat(kids, ", ")), true)
end

X.probe = function(tag, fmt, ...)
    X._probeAt = X._probeAt or {}
    if (X._probeAt[tag] or 0) + 5 > tick() then return end
    X._probeAt[tag] = tick()
    local ok, msg = pcall(string.format, fmt, ...)
    dbg(tag, "PROBE " .. (ok and msg or fmt), true)
end

--==[ UTIL ]==--
local function getChar()
    local c = LP.Character
    if not c then return nil end
    return c, c:FindFirstChild("HumanoidRootPart"), c:FindFirstChildOfClass("Humanoid")
end
local function alive() local c,r,h = getChar(); return c and r and h and h.Health > 0 end
local function waitChar(timeout)
    local t0 = tick()
    while tick() - t0 < (timeout or 15) do
        if alive() then return getChar() end
        task.wait(0.1)
    end
    return getChar()
end
local function dist(v)
    local _, r = getChar()
    if not r or not v then return math.huge end
    if typeof(v) == "CFrame" then v = v.Position end
    if typeof(v) == "Instance" and v:IsA("BasePart") then v = v.Position end
    return (r.Position - v).Magnitude
end
local function safeChildren(parent)
    if not parent then return {} end
    local ok, c = pcall(function() return parent:GetChildren() end)
    if not ok or not c then return {} end
    return c
end
local function safeEnemies()
    local e = workspace:FindFirstChild("Enemies")
    if not e then return {} end
    return safeChildren(e)
end

--==[ WORLD ]==--
local realm = require(RS.Util.Realm)
local World = {
    Sea1    = function() return realm.getCurrentSeaAsync() == "Sea1" end,
    Sea2    = function() return realm.getCurrentSeaAsync() == "Sea2" end,
    Sea3    = function() return realm.getCurrentSeaAsync() == "Sea3" end,
    Current = function() return realm.getCurrentSeaAsync() end,
}

--==[ ITEM REPL ]==--
local KEYS, IRS, MATCH
safe("init", function()
    KEYS  = require(RS.ItemReplicationService.KEYS)
    IRS   = require(RS.ItemReplicationService)
    MATCH = require(RS.ItemConfig.Storage).match
end)
local function hasItem(name)
    if not IRS then return false end
    local ok, data = pcall(function() return IRS:GetItems(KEYS.QUANTITY) end)
    if not ok or not data then return false end
    for _, v in data do
        local m = MATCH(v.ItemId); local item = m and m._ok
        if item and item.Index and item.Index.StorageKey == name then return true, v.Value end
    end
    return false
end

--==[ VERIFIED HELPERS (moved to top so they're in-scope for all later usage) ]==--
-- these were declared later causing forward-reference errors
-- all wrapped in a single do-end + xSern namespace for register efficiency
local getDangerRaw, getDangerLevel, currentLocation, isBlueMoon
local findKitsuneIsland
local hasLeviathanInWorkspace, hasLeviathanFog, isLeviathanActive, isLeviathanGravityActive
local findAllLeviathanParts, equipVolcanicMagnet
-- VERIFIED: Leviathan spawn center is Sea Level 6 zone (user-verified in-game coords)
-- Old dump (20000, -4, 15000) was LeviSpawn animation cinematic center, NOT real spawn
local LeviathanSpawnCenter = Vector3.new(-50212, 127, -12279)
do
    local DangerThresholds = {0, 80, 160, 240, 300, 400, 500}
    getDangerRaw = function() return LP:GetAttribute("DangerLevel") or 0 end
    getDangerLevel = function()
        local n = getDangerRaw()
        local lvl = 0
        for i, t in DangerThresholds do
            if t <= n then lvl = i end
        end
        return lvl
    end
    currentLocation = function()
        return _G.CurrentLocation or (LP.Data.SpawnPoint and LP.Data.SpawnPoint.Value) or "?"
    end
    isBlueMoon = function() return Lighting:GetAttribute("IsBlueMoon") == true end
    findKitsuneIsland = function()
        local map = workspace:FindFirstChild("Map")
        return map and map:FindFirstChild("KitsuneIsland") or nil
    end
    hasLeviathanInWorkspace = function()
        -- method 1: workspace.Enemies (classic Leviathan Head + segments)
        local en = workspace:FindFirstChild("Enemies")
        if en then
            for _, v in en:GetChildren() do if v.Name:match("Leviathan") then return true end end
        end
        -- method 2: VERIFIED from SeaBosses.lua dump - tag "SeaBoss" (KingGravelhead = Levi)
        local ok, tagged = pcall(function()
            return game:GetService("CollectionService"):GetTagged("SeaBoss")
        end)
        if ok and tagged and #tagged > 0 then
            for _, t in tagged do
                if t:GetAttribute("Kind") == "KingGravelhead" then return true end
            end
        end
        return false
    end
    hasLeviathanFog = function()
        local ll = Lighting:FindFirstChild("LightingLayers")
        local fog = ll and ll:FindFirstChild("LeviathanFog")
        local intensity = fog and fog:FindFirstChild("Intensity")
        return intensity and intensity.Value and intensity.Value > 0
    end
    isLeviathanGravityActive = function() return math.abs(workspace.Gravity - 278.604) < 0.5 end
    isLeviathanActive = function()
        return hasLeviathanInWorkspace() or hasLeviathanFog() or (math.abs(workspace.Gravity - 278.604) < 0.5)
    end
    findAllLeviathanParts = function()
        local parts = {}
        for _, fname in {"Enemies", "SeaBeasts"} do
        local en = workspace:FindFirstChild(fname)
        for _, v in (en and en:GetChildren() or {}) do
            if v:IsA("Model") and v.Name:match("Leviathan") then
                local hum = v:FindFirstChildWhichIsA("Humanoid", true)
                local hrp = v:FindFirstChild("HumanoidRootPart") or v.PrimaryPart or v:FindFirstChildWhichIsA("BasePart", true)
                local hpVal = v:FindFirstChild("Health")
                local hpA = (hum and hum.Health) or (hpVal and hpVal:IsA("ValueBase") and hpVal.Value) or v:GetAttribute("Health") or 0
                if not hum then hum = {Health = hpA} end
                if hrp and hpA > 0 then
                    local segId = v:GetAttribute("SegmentId")
                    table.insert(parts, {model=v, hum=hum, hrp=hrp, isHead=(v.Name=="Leviathan"), segId=segId})
                end
            end
        end
        end
        return parts
    end
    equipVolcanicMagnet = function()
        for _, v in LP.Backpack:GetChildren() do
            if v:IsA("Tool") and v.Name == "Volcanic Magnet" then
                local c = LP.Character
                local h = c and c:FindFirstChildOfClass("Humanoid")
                if h then h:EquipTool(v); return true end
            end
        end
        pcall(function() X.CF("UseItem", "Volcanic Magnet") end)
        pcall(function() X.CF("EquipItem", "Volcanic Magnet") end)
        return false
    end
end

--==[ TWEEN v5 - STANDARD CHEAT PATTERN - TweenService only, no CFrame step ]==--
-- the broken v4 approach set CFrame every RenderStepped = server rejects/snapsback.
-- correct cheat pattern: use TweenService Create on HRP.CFrame, let it run.
-- lower speed = less snapback. max safe speed 170.
local activeTween, travelMode = nil, false
local function stopTween()
    if activeTween then pcall(function() activeTween:Cancel() end); activeTween = nil end
    travelMode = false
    local _, _, h = getChar()
    if h then h.Sit = false; h.PlatformStand = false end
end
local function calcSpeed(d, cap)
    cap = cap or (S.TweenSpeed or 170)
    return math.min(cap, 200)  -- hard cap at 200, user confirmed safe
end
local function tween(target, speedCap, high)
    if X._retreating then return nil end  -- the retreat owns the character
    if X.ModeFlags and (X._manualUntil or 0) < tick() and not F.Fly then
        local any = false
        if F.MasterToggle then for _, k in X.ModeFlags do if F[k] then any = true; break end end end
        if not any and not F.KillAura and not F.SlowPunch and not F.AutoM1SeaBeast and not F.AutoBounty then return nil end
    end
    local _, r, h = waitChar()
    if not r then return nil end
    if typeof(target) == "CFrame" then target = target.Position end
    if typeof(target) == "Instance" then target = target.Position end
    if h then h.Sit = false end
    local pos = target + Vector3.new(0, high or 0, 0)
    -- sea modes: never tween to a point under the surface (diving fish, sea beasts below water)
    if (F.AutoSeaEvent or F.AutoLeviathanOnly or F.AutoFrozenDim or F.AutoRetrieveHeart) and X.seaY then
        local floor = X.seaY() + (S.SeaHoverHeight or 40)
        if pos.Y < floor then pos = Vector3.new(pos.X, floor, pos.Z) end
    end
    local rot = r.CFrame - r.Position
    local final = CFrame.new(pos) * rot
    local d = (r.Position - final.Position).Magnitude
    if d < 2 then return nil end
    local s = calcSpeed(d, speedCap)
    local t = d / s
    stopTween()
    travelMode = true
    activeTween = TS:Create(r, TweenInfo.new(t, Enum.EasingStyle.Linear, Enum.EasingDirection.Out), {CFrame = final})
    activeTween:Play()
    activeTween.Completed:Connect(function() travelMode = false end)
    return activeTween
end
local function tweenWait(target, speedCap, high)
    local tw = tween(target, speedCap, high)
    if tw then tw.Completed:Wait() end
end

--==[ SEA TRAVEL ]==--
local Travel = {
    Sea1 = function() if not World.Sea1() then dbg("travel","sea1",true); X.CF("TravelMain") end end,
    Sea2 = function() if not World.Sea2() then dbg("travel","sea2",true); X.CF("TravelDressrosa") end end,
    Sea3 = function() if not World.Sea3() then dbg("travel","sea3",true); X.CF("TravelZou") end end,
}

--==[ WEAPON ]==--
local function equipByTooltip(tip)
    tip = tip or "Melee"
    local c, _, h = getChar()
    if not h then return end
    -- CHECK IF ALREADY EQUIPPED CORRECT WEAPON - don't re-equip (prevents switching)
    local currentTool = c and c:FindFirstChildOfClass("Tool")
    if currentTool and currentTool.ToolTip == tip then
        return currentTool  -- already equipped, do nothing
    end
    -- find and equip the EXACT requested tooltip
    for _, v in LP.Backpack:GetChildren() do
        if v:IsA("Tool") and v.ToolTip == tip then
            if c and not c:FindFirstChild("HasBuso") then pcall(function() X.CF("Buso") end) end
            h:EquipTool(v)
            return v
        end
    end
    -- NO FALLBACK - if locked to Melee and no melee found, don't equip something else
    return nil
end
local REMOTE_R, REMOTE_ID
for _, folder in {RS.Util, RS.Common, RS.Remotes, RS.Assets, RS.FX} do
    for _, n in safeChildren(folder) do
        if n:IsA("RemoteEvent") and n:GetAttribute("Id") then REMOTE_R, REMOTE_ID = n, n:GetAttribute("Id") end
    end
end
local function registerHit(targets, head)
    X._combatAt = tick()  -- Auto V3 uses this as "in a fight"
    pcall(function() RS.Modules.Net["RE/RegisterAttack"]:FireServer() end)
    pcall(function()
        RS.Modules.Net["RE/RegisterHit"]:FireServer(head, targets, {},
            tostring(LP.UserId):sub(2,4) .. tostring(coroutine.running()):sub(11,15))
    end)
    if REMOTE_R and REMOTE_ID then
        pcall(function()
            cloneref(REMOTE_R):FireServer(
                string.gsub("RE/RegisterHit", ".", function(c) return string.char(bit32.bxor(string.byte(c), math.floor(workspace:GetServerTimeNow()/10%10)+1)) end),
                bit32.bxor(REMOTE_ID + 909090, RS.Modules.Net.seed:InvokeServer() * 2), head, targets)
        end)
    end
end
-- target-only hit (the Combat > Slow Punch damage path): sends the hit for THIS model's parts, so it lands
-- while we hover above it. Exposed for the sea punches, which each call it with their own target.
X.hitModel = function(model)
    -- at most ~12 hits/s overall: faster spam only fills the remote queue (log: "invocation queue exhausted")
    if (X._hitAt or 0) + 0.08 > tick() then return end
    X._hitAt = tick()
    local parts = {}
    for _, b in model:GetChildren() do if b:IsA("BasePart") then parts[#parts + 1] = {model, b} end end
    if #parts == 0 then return end
    registerHit(parts, model:FindFirstChild("Head") or parts[1][2])
end
-- v6.5 NATIVE ATTACK (U31 CombatController.lua: RegisterAttack:FireServer(animLen, comboIdx) followed by a
-- Validator2 PRNG token and the hit). We don't forge that chain: we aim the camera and send a real M1 click /
-- skill key so the game's own combat code produces every packet itself.
do  -- scoped: keeps top-level under Luau's 200-register cap
local function aimAt(pos)
    local cam = workspace.CurrentCamera
    local _, r = getChar()
    if not cam or not r or not pos then return end
    pcall(function() r.CFrame = CFrame.lookAt(r.Position, Vector3.new(pos.X, r.Position.Y, pos.Z)) end)
    pcall(function() cam.CFrame = CFrame.lookAt(cam.CFrame.Position, pos) end)
end
local function nativeM1(pos)
    aimAt(pos)
    local cam = workspace.CurrentCamera
    local vp = cam and cam.ViewportSize or Vector2.new(800, 600)
    local x, y = vp.X / 2, vp.Y / 2
    if pos and cam then
        local sp, on = cam:WorldToViewportPoint(pos)
        if on then x, y = sp.X, sp.Y end
    end
    pcall(function()
        VIM:SendMouseButtonEvent(x, y, 0, true, game, 0)
        task.wait(0.03)
        VIM:SendMouseButtonEvent(x, y, 0, false, game, 0)
    end)
end
local SkillKeys = {Enum.KeyCode.Z, Enum.KeyCode.X, Enum.KeyCode.C, Enum.KeyCode.V, Enum.KeyCode.F}
local function nativeSkills(pos)
    if not F.SeaUseSkills then return end
    X._skillIdx = (X._skillIdx or 0) % #SkillKeys + 1
    if (X._skillAt or 0) + (S.SkillGap or 0.6) > tick() then return end
    X._skillAt = tick()
    aimAt(pos)
    local k = SkillKeys[X._skillIdx]
    pcall(function()
        VIM:SendKeyEvent(true, k, false, game); task.wait(0.05); VIM:SendKeyEvent(false, k, false, game)
    end)
end
-- "All" rotation: per weapon (Melee -> Blox Fruit -> Sword -> Gun) press Z X C V F once each, and every
-- other call an M1 with the chosen M1 weapon (Melee or Sword). Missing weapons are skipped automatically.
local RotWeapons = {"Melee", "Blox Fruit", "Sword", "Gun"}
local function hasTip(tip)
    local c = LP.Character
    for _, src in {LP.Backpack, c} do
        if src then for _, t in src:GetChildren() do if t:IsA("Tool") and t.ToolTip == tip then return true end end end
    end
    return false
end
local function rotationAttack(pos)
    X._rot = X._rot or {w = 1, k = 0, n = 0}
    local R = X._rot
    R.n += 1
    if R.n % 2 == 0 then  -- M1 turn
        local m1w = F.SeaM1Weapon or "Melee"
        if hasTip(m1w) then equipByTooltip(m1w); nativeM1(pos) end
        return
    end
    -- skill turn: find next weapon that exists
    for _ = 1, #RotWeapons do
        if R.k >= #SkillKeys then R.k = 0; R.w = R.w % #RotWeapons + 1 end
        if hasTip(RotWeapons[R.w]) then break end
        R.k = #SkillKeys
    end
    local w = RotWeapons[R.w]
    if not hasTip(w) then nativeM1(pos); return end
    equipByTooltip(w)
    R.k += 1
    aimAt(pos)
    local k = SkillKeys[R.k]
    pcall(function() VIM:SendKeyEvent(true, k, false, game); task.wait(0.05); VIM:SendKeyEvent(false, k, false, game) end)
end
getgenv().xSern_nativeAttackSet = true
-- single-weapon native attack (mastery): M1 click aimed at the target + this weapon's skill keys, no weapon switching
getgenv().xSern_nativeSingle = function(pos, useSkills)
    nativeM1(pos)
    if useSkills and (X._mSkillAt or 0) + (S.SkillGap or 0.6) < tick() then
        X._mSkillAt = tick()
        X._mSkillIdx = (X._mSkillIdx or 0) % #SkillKeys + 1
        aimAt(pos)
        local k = SkillKeys[X._mSkillIdx]
        pcall(function() VIM:SendKeyEvent(true, k, false, game); task.wait(0.05); VIM:SendKeyEvent(false, k, false, game) end)
    end
end
-- PER-FEATURE ATTACKERS: every feature gets its OWN attacker instance (own skill timer, skill index,
-- weapon rotation, weapon choice and options). Only the raw input (camera aim + VIM click/key) is the
-- game's single input path; no state is shared between features, so they can't step on each other.
-- cfg = {weapon = fn->"All"|tooltip, m1 = fn->tooltip (All mode), skills = fn->bool, gap = fn->sec}
getgenv().xSern_newAttacker = function(name, cfg)
    local A = {name = name, skillAt = 0, skillIdx = 0, rot = {w = 1, k = 0, n = 0}}
    -- cfg.allowKey(keyName) -> bool : per-key filter (e.g. keep transform moves off at sea)
    local function allowed(k) return not cfg.allowKey or cfg.allowKey(k.Name) end
    local function anyAllowed() for _, k in SkillKeys do if allowed(k) then return true end end return false end
    local function press(k) pcall(function() VIM:SendKeyEvent(true, k, false, game); task.wait(0.05); VIM:SendKeyEvent(false, k, false, game) end) end
    function A.hit(pos)
        X._combatAt = tick()
        local wsel = cfg.weapon and cfg.weapon() or "Melee"
        local useSkills = cfg.skills and cfg.skills() and anyAllowed()
        if wsel == "All" then
            local R = A.rot
            R.n += 1
            if R.n % 2 == 0 or not useSkills then
                local m1w = cfg.m1 and cfg.m1() or "Melee"
                if hasTip(m1w) then equipByTooltip(m1w) end
                if not cfg.noM1 then nativeM1(pos) end
                return
            end
            for _ = 1, #RotWeapons do
                if R.k >= #SkillKeys then R.k = 0; R.w = R.w % #RotWeapons + 1 end
                if hasTip(RotWeapons[R.w]) then break end
                R.k = #SkillKeys
            end
            local w = RotWeapons[R.w]
            if not hasTip(w) then if not cfg.noM1 then nativeM1(pos) end; return end
            -- next allowed key of this weapon (disabled keys are skipped, never pressed)
            while R.k < #SkillKeys and not allowed(SkillKeys[R.k + 1]) do R.k += 1 end
            if R.k >= #SkillKeys then return end
            equipByTooltip(w); R.k += 1; aimAt(pos); press(SkillKeys[R.k])
            return
        end
        if wsel then equipByTooltip(wsel) end
        if not cfg.noM1 then nativeM1(pos) end
        local gap = cfg.gap and cfg.gap() or 0.6
        if useSkills and A.skillAt + gap < tick() then
            A.skillAt = tick()
            for _ = 1, #SkillKeys do
                A.skillIdx = A.skillIdx % #SkillKeys + 1
                if allowed(SkillKeys[A.skillIdx]) then break end
            end
            if allowed(SkillKeys[A.skillIdx]) then aimAt(pos); press(SkillKeys[A.skillIdx]) end
        end
    end
    return A
end
getgenv().xSern_nativeAttack = function(pos)
    if (F.SeaWeapon or "All") == "All" then rotationAttack(pos) return end
    nativeM1(pos); nativeSkills(pos)
end
end

local function attackNearby(range, mode)
    range = range or (S.AttackRange or 80)
    local parts = {}
    for _, v in safeEnemies() do
        local hrp = v:FindFirstChild("HumanoidRootPart"); local hum = v:FindFirstChild("Humanoid")
        if hrp and hum and hum.Health > 0 and dist(hrp) <= range then
            for _, b in v:GetChildren() do
                if b:IsA("BasePart") then parts[#parts+1] = {v, b} end
            end
        end
    end
    if #parts == 0 then return end
    if mode ~= "native" then  -- default (farm, mastery, boss, elite, combat): the user-tested registerHit path with the CURRENT weapon
        registerHit(parts, parts[1][1]:FindFirstChild("Head") or parts[1][2]); return
    end
    X._seaAtk = X._seaAtk or getgenv().xSern_newAttacker("sea", {allowKey = X.seaKeyAllowed, 
        weapon = function() return F.SeaWeapon or "All" end, m1 = function() return F.SeaM1Weapon or "Melee" end,
        skills = function() return F.SeaUseSkills ~= false end, gap = function() return S.SkillGap or 0.6 end})
    X._seaAtk.hit(parts[1][2].Position)
end

--==[ FINDERS ]==--
local function findEnemy(name)
    for _, v in safeEnemies() do
        if v.Name == name and v:FindFirstChild("Humanoid") and v.Humanoid.Health > 0 then return v end
    end
end
local function findEnemyContains(sub)
    local lower = sub:lower()
    for _, v in safeEnemies() do
        if v.Name:lower():find(lower) and v:FindFirstChild("Humanoid") and v.Humanoid.Health > 0 then return v end
    end
end
local function nearestEnemy(maxDist, nameFilter)
    maxDist = maxDist or 2000
    local best, bd
    for _, v in safeEnemies() do
        if not nameFilter or v.Name == nameFilter then
            local hrp = v:FindFirstChild("HumanoidRootPart"); local hum = v:FindFirstChild("Humanoid")
            if hrp and hum and hum.Health > 0 then
                local d = dist(hrp)
                if d <= maxDist and (not bd or d < bd) then best, bd = v, d end
            end
        end
    end
    return best, bd
end

-- Mastery farming - weapon-specific mob targets
-- data tables wrapped in do-end to free top-level register slots (Luau cap=200)
local MasteryMobs
local masteryFarm
do
    MasteryMobs = {
        Melee = {Sea1="Toga Warrior", Sea2="Marine Captain", Sea3="Mythological Pirate"},
        Sword = {Sea1="Military Soldier", Sea2="Marine Lieutenant", Sea3="Jungle Pirate"},
        Gun   = {Sea1="Military Spy", Sea2="Lab Subordinate", Sea3="Pistol Billionaire"},
        Fruit = {Sea1="Royal Soldier", Sea2="Water Fighter", Sea3="Grand Devotee"},
    }
    getgenv().xSern_MasteryPos = {
        ["Toga Warrior"]=Vector3.new(-1819,9,-2737), ["Marine Captain"]=Vector3.new(-1928,73,-3120),
        ["Mythological Pirate"]=Vector3.new(-13320,519,-6785), ["Military Soldier"]=Vector3.new(-5418,18,8421),
        ["Marine Lieutenant"]=Vector3.new(-3013,71,-2922), ["Jungle Pirate"]=Vector3.new(-11918,333,-10744),
        ["Military Spy"]=Vector3.new(-5715,77,8835), ["Lab Subordinate"]=Vector3.new(-5898,82,-4555),
        ["Pistol Billionaire"]=Vector3.new(-667,85,6008), ["Royal Soldier"]=Vector3.new(-7176,5541,947),
        ["Water Fighter"]=Vector3.new(-3332,239,-10553), ["Grand Devotee"]=Vector3.new(9720,-1990,10134),
    }
    local MasteryPos = getgenv().xSern_MasteryPos
    -- VERIFIED (xsern_full_re workspace_tree): workspace._WorldOrigin.EnemySpawns children are named "Mob [Lv. N]"
    -- and sit at the mob's spawn. Read live, so the list always matches the sea you are in.
    getgenv().xSern_spawnList = function()
        local out, byName = {}, {}
        local wo = workspace:FindFirstChild("_WorldOrigin")
        local es = wo and wo:FindFirstChild("EnemySpawns")
        for _, sp in (es and es:GetChildren() or {}) do
            local name, lv = sp.Name:match("^(.-)%s*%[Lv%.%s*(%d+)%]")
            name = name or sp.Name
            local ok, pos = pcall(function() return sp:IsA("BasePart") and sp.Position or sp:GetPivot().Position end)
            if ok and pos then
                local e = byName[name]
                if not e then e = {name = name, lv = tonumber(lv) or 0, pos = pos, n = 1}; byName[name] = e; table.insert(out, e)
                else e.pos = (e.pos * e.n + pos) / (e.n + 1); e.n += 1 end
            end
        end
        table.sort(out, function(a, b) return a.lv < b.lv end)
        return out, byName
    end
    masteryFarm = function(weapon)
    weapon = weapon or "Melee"
    local sea = World.Current()
    local mob = MasteryMobs[weapon] and MasteryMobs[weapon][sea]
    local chosen = F.MasteryMob
    if chosen and chosen ~= "Auto (per weapon)" then
        mob = chosen:gsub("%s*%[Lv%.%s*%d+%]$", "")
        local _, byName = getgenv().xSern_spawnList()
        if byName[mob] then MasteryPos[mob] = byName[mob].pos end
    end
    if not mob then dbg("mastery","no map for " .. weapon .. " in " .. sea); return end
    X.probe("mastery", "weapon=%s mob=%s live=%s", weapon, mob, tostring(findEnemy(mob) ~= nil))
    local tip = weapon == "Fruit" and "Blox Fruit" or weapon
    equipByTooltip(tip)
    local target = findEnemy(mob) or nearestEnemy(300, mob)
    if target and target:FindFirstChild("HumanoidRootPart") then
        local ranged = (weapon == "Gun" or weapon == "Fruit")
        -- guns/fruit: hang straight above the mob and fire downward (camera aim points at the mob's root below)
        local off = ranged and Vector3.new(0, S.MasteryRangedHeight or 18, 0) or Vector3.new(0, S.AttackHeight or 20, S.AttackOffset or 6)
        tween(target.HumanoidRootPart.Position + off, S.TweenSpeed or 170)
        if dist(target.HumanoidRootPart) <= (S.AttackRange or 80) then
            if ranged then
                -- VERIFIED U31: guns fire via RE/ShootGunEvent from the game's own mouse-aim path, not RegisterHit
                X._masteryAtk = X._masteryAtk or getgenv().xSern_newAttacker("mastery", {
                    weapon = function() return nil end,  -- mastery equips its own weapon above
                    skills = function() return F.MasterySkills ~= false end, gap = function() return S.SkillGap or 0.6 end})
                X._masteryAtk.hit(target.HumanoidRootPart.Position)
            else
                attackNearby()
            end
        end
    else
        local pos = MasteryPos[mob]
        if pos then dbg("mastery","to " .. mob .. " for " .. weapon, true); tweenWait(pos, S.TweenSpeed or 170) end
    end
    end  -- masteryFarm
end  -- do block

--==[ QUEST SYSTEM - uses GetBestQuestNPC remote (new) ]==--
local Quest = {Current="", Name=""}
if RS.Remotes:FindFirstChild("QuestUpdate") then
    trackConn(RS.Remotes.QuestUpdate.OnClientEvent:Connect(function(a)
        if a and typeof(a) == "table" then
            for i, _ in a.Progress do Quest.Current = i break end
            Quest.Name = a.InternalQuestName
        else Quest.Current = ""; Quest.Name = "" end
    end))
end
local function getBestQuestNPCData()
    if not GetBestQuestNPC then return nil end
    local ok, data = pcall(function() return X.IS(GetBestQuestNPC) end)
    if not ok then return nil end
    return data
end
local function takeBestQuest()
    if Quest.Current ~= "" then return end
    local data = getBestQuestNPCData()
    dbg("quest", "GetBestQuestNPC raw = " .. ser(data), true)
    if not data then dbg("quest","no best quest available"); return end
    -- data format: {NPC=<model>, Position=Vector3, QuestName=string, QuestId=number}
    local pos = data.Position or (data.NPC and data.NPC.PrimaryPart and data.NPC.PrimaryPart.Position)
    local qn, id = data.QuestName, data.QuestId
    if pos and qn and id then
        dbg("quest","taking " .. qn .. " id " .. tostring(id))
        tweenWait(pos, S.TweenSpeed or 280)
        task.wait(0.3)
        pcall(function() X.CF("StartQuest", qn, id) end)
    end
end

--==[ FARM - maxlevel = nearest mob chase ]==--
local function farmTick()
    local lv = LP.Data.Level.Value
    -- quest flow
    if lv < MaxLevel then takeBestQuest() end
    -- find quest mob or nearest
    local target
    if Quest.Current ~= "" then
        target = findEnemy(Quest.Current)
    end
    if not target then target = nearestEnemy(F.FarmRadius or 2000) end
    if target and target:FindFirstChild("HumanoidRootPart") then
        local offset = Vector3.new(0, S.AttackHeight or 20, S.AttackOffset or 6)
        tween(target.HumanoidRootPart.Position + offset, S.TweenSpeed or 280)
        if dist(target.HumanoidRootPart) <= (S.AttackRange or 80) then
            equipByTooltip(); attackNearby()
        end
    else
        -- no enemies loaded: travel to a known hotspot per sea
        local hotspots = {
            Sea1 = Vector3.new(-1143, 40, -497),
            Sea2 = Vector3.new(-5035, 27, -3215),
            Sea3 = Vector3.new(-13234, 331, -7625), -- Deep Forest quest giver
        }
        local hs = hotspots[World.Current()]
        if hs then
            dbg("farm","no enemies, going to hotspot")
            tween(hs, S.TweenSpeed or 280)
        end
    end
end

--==[ MATERIAL MOBS - verified from recon spawns ]==--
local farmMaterial
do
    local MatMap = {
    Sea1 = {
        ["Angel Wings"]    = {mobs={"Shanda","Royal Squad","Royal Soldier"}, pos=Vector3.new(-5957,5470,1751)},
        ["Leather"]        = {mobs={"Brute","Pirate"}, pos=Vector3.new(-1086,28,4343)},
        ["Scrap Metal"]    = {mobs={"Brute","Pirate"}, pos=Vector3.new(-1086,28,4343)},
        ["Magma Ore"]      = {mobs={"Military Soldier","Military Spy","Magma General"}, pos=Vector3.new(-5418,18,8421)},
        ["Fish Tail"]      = {mobs={"Fishman Warrior","Fishman Commando"}, pos=Vector3.new(60737,24,1396)},
    },
    Sea2 = {
        ["Leather"]            = {mobs={"Marine Captain","Marine Lieutenant"}, pos=Vector3.new(-1928,73,-3120)},
        ["Scrap Metal"]        = {mobs={"Marine Captain","Marine Lieutenant"}, pos=Vector3.new(-1928,73,-3120)},
        ["Magma Ore"]          = {mobs={"Magma Ninja","Lava Pirate"}, pos=Vector3.new(-5885,33,-5501)},
        ["Ectoplasm"]          = {mobs={"Ship Deckhand","Ship Engineer","Ship Steward","Ship Officer"}, pos=Vector3.new(1157,126,32930)},
        ["Mystic Droplet"]     = {mobs={"Water Fighter"}, pos=Vector3.new(-3332,239,-10553)},
        ["Radioactive Material"]={mobs={"Factory Staff","Lab Subordinate"}, pos=Vector3.new(386,73,92)},
        ["Vampire Fang"]       = {mobs={"Vampire","Zombie"}, pos=Vector3.new(-6277,9,-1269)},
    },
    Sea3 = {
        ["Leather"]        = {mobs={"Jungle Pirate","Forest Pirate","Musketeer Pirate"}, pos=Vector3.new(-11918,333,-10744)},
        ["Fish Tail"]      = {mobs={"Fishman Raider","Fishman Captain"}, pos=Vector3.new(-10223,333,-8483)},
        ["Conjured Cocoa"] = {mobs={"Chocolate Bar Battler","Cocoa Warrior","Sweet Thief"}, pos=Vector3.new(701,26,-12708)},
        ["Dragon Scale"]   = {mobs={"Dragon Crew Warrior","Dragon Crew Archer"}, pos=Vector3.new(6919,58,-941)},
        ["Gunpowder"]      = {mobs={"Pistol Billionaire","Pirate Millionaire"}, pos=Vector3.new(-667,85,6008)},
        ["Mini Tusk"]      = {mobs={"Mythological Pirate","High Disciple","Grand Devotee","Ocean Prophet"}, pos=Vector3.new(-13320,519,-6785)},
        ["Bones"]          = {mobs={"Reborn Skeleton","Living Zombie","Demonic Soul","Posessed Mummy"}, pos=Vector3.new(-9427,172,6048)},
        ["Candy Cane"]     = {mobs={"Candy Pirate","Candy Rebel","Snow Demon"}, pos=Vector3.new(-1279,29,-14628)},
        ["Prospector"]     = {mobs={"Serpent Hunter","Sun-kissed Warrior","Isle Champion"}, pos=Vector3.new(-16443,72,1693)},
    },
}
farmMaterial = function(mat)
    local sea = World.Current()
    local info = MatMap[sea] and MatMap[sea][mat]
    if not info then dbg("mat","no map for " .. mat .. " in " .. sea); return end
    X.probe("mat", "%s in %s: mobs=%s spawnPos=%s", mat, sea, table.concat(info.mobs, "/"), ser(info.pos))
    local best, bd
    for _, v in safeEnemies() do
        if v:FindFirstChild("HumanoidRootPart") and v:FindFirstChild("Humanoid") and v.Humanoid.Health > 0 and table.find(info.mobs, v.Name) then
            local d = dist(v.HumanoidRootPart)
            if not best or d < bd then best, bd = v, d end
        end
    end
    if best then
        tween(best.HumanoidRootPart.Position + Vector3.new(0, 18, 5), S.TweenSpeed or 280)
        if dist(best.HumanoidRootPart) <= 80 then equipByTooltip(); attackNearby() end
    else
        tweenWait(info.pos, S.TweenSpeed or 280)
    end
end  -- farmMaterial
end  -- do block (MatMap)

--==[ BOSSES - all confirmed from EnemySpawns recon ]==--
local Bosses, bossList, autoBossTick
do
    Bosses = {
    Sea1 = {
        ["The Gorilla King"]=Vector3.new(-1194,11,-550),
        ["Chef"]=Vector3.new(-1120,55,4121),
        ["Vice Admiral"]=Vector3.new(-5011,15,4384),
        ["Yeti"]=Vector3.new(1182,104,-1617),
        ["Mob Boss"]=Vector3.new(-2881,7,5431),
        ["Saber Expert"]=Vector3.new(-1527,34,-33),
        ["Warden"]=Vector3.new(5623,1,734),
        ["Ice Admiral"]=Vector3.new(1212,20,-1430),
        ["Fishman Lord"]=Vector3.new(61353,67,1029),
        ["Magma General"]=Vector3.new(-5626,55,8623),
        ["Sky Warlord"]=Vector3.new(-6272,5473,1888),
        ["Lightning God"]=Vector3.new(-7125,5596,112),
        ["Cyborg"]=Vector3.new(6252,9,4941),
    },
    Sea2 = {
        ["Jeremy"]=Vector3.new(2338,451,700),
        ["Orbitus"]=Vector3.new(-2138,76,-4326),
        ["Smoke Admiral"]=Vector3.new(-4857,234,-5583),
        ["Awakened Ice Admiral"]=Vector3.new(6552,325,-6990),
        ["rip_indra"]=Vector3.new(-26952,22,329),
        -- not in spawns but tp-able:
        ["Darkbeard"]=Vector3.new(3673,113,-3786),
        ["Cursed Captain"]=Vector3.new(922,126,32873),
        ["Tide Keeper"]=Vector3.new(-3608,240,-11418),
    },
    Sea3 = {
        -- confirmed from recon spawns:
        ["Stone"]=Vector3.new(-1110,53,6812),
        ["Hydra Leader"]=Vector3.new(5889,1020,-118),
        ["Kilo Admiral"]=Vector3.new(2998,509,-7344),
        ["Longma"]=Vector3.new(-10156,338,-9446),
        ["Beautiful Pirate"]=Vector3.new(5367,26,-65),
        ["Cake Queen"]=Vector3.new(-678,381,-11114),  -- CORRECTED from spawns
        ["Captain Elephant"]=Vector3.new(-13365,321,-8484),  -- NEW from recon
        -- dynamic/needs summoning:
        ["rip_indra True Form"]=Vector3.new(-5437,816,-2702),
        ["Don Swan"]=Vector3.new(2289,15,863),
        ["Cake Prince"]=Vector3.new(-1860,30,-12120),
        ["Dough King"]=Vector3.new(-2062,67,-12438),
        ["Soul Reaper"]=Vector3.new(-9478,142,5567),
        ["Ice Queen"]=Vector3.new(6675,273,-6885),
        ["Garp"]=Vector3.new(-5058,314,-3167),
        -- xmas:
        ["Krampus"]=Vector3.new(-1279,29,-14628),
        ["Santa"]=Vector3.new(-16642,213,435),
    },
}
local EliteBosses = {"Diablo","Deandre","Urban","Tyrant of the Skies"}
bossList = function(sea)
    sea = sea or World.Current()
    local out = {}
    for k, _ in pairs(Bosses[sea] or {}) do table.insert(out, k) end
    for _, e in EliteBosses do table.insert(out, e .. " (elite)") end
    table.sort(out)
    return out
end
autoBossTick = function()
    if not F.BossTarget or F.BossTarget == "" then return end
    local realName = F.BossTarget:gsub(" %(elite%)$", "")
    X.probe("boss", "target=%s live=%s", realName, tostring((findEnemy(realName) or findEnemyContains(realName:sub(1, 8))) ~= nil))
    local isElite = F.BossTarget:find(" %(elite%)") ~= nil
    -- try live enemy first
    local b = findEnemy(realName) or findEnemyContains(realName:sub(1, 8))
    if b and b:FindFirstChild("HumanoidRootPart") then
        local offset = Vector3.new(0, S.AttackHeight or 20, S.AttackOffset or 7)
        tween(b.HumanoidRootPart.Position + offset, S.TweenSpeed or 280)
        if dist(b.HumanoidRootPart) <= (S.AttackRange or 80) then equipByTooltip(); attackNearby() end
        return
    end
    -- not live
    if isElite then
        if (X._eliteAt or 0) + 60 < tick() then
            X._eliteAt = tick()
            pcall(function() X.CF("EliteHunter") end)
            dbg("boss","took elite hunter quest (elite spawns server-side)")
        end
        task.wait(2)
        return
    end
    local sea = World.Current()
    local pos = Bosses[sea] and Bosses[sea][realName]
    if pos then
        dbg("boss","traveling to " .. realName)
        tweenWait(pos, S.TweenSpeed or 280)
    else
        dbg("boss", realName .. " not in " .. sea .. " - switch sea")
    end
end  -- autoBossTick
end  -- do block (Bosses)

--==[ SEA EVENTS - uses workspace.SeaEvents folder + SeaBeasts ]==--
-- per-key skill filter for ALL sea fights (transform fruits: keep the transform key off). Key -> F.SeaKey_<K>
X.seaKeyAllowed = function(keyName) return F["SeaKey_" .. keyName] == true end
-- SEA SURFACE (VERIFIED: Modules/Boats/CannonAmmo.SEA_SURFACE, used by AimLine.lua); fallback = WaterBase-Plane top
X.seaY = function()
    if X._seaY then return X._seaY end
    local ok, ca = pcall(function() return require(RS.Modules.Boats.CannonAmmo) end)
    if ok and type(ca) == "table" and type(ca.SEA_SURFACE) == "number" then X._seaY = ca.SEA_SURFACE; return X._seaY end
    local wb = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("WaterBase-Plane")
    return wb and (wb.Position.Y + wb.Size.Y / 2) or 0
end
-- clamp a sea-fight position so the player never goes under water (Terrorshark/sharks dive)
X.aboveWater = function(pos)
    local minY = X.seaY() + (S.SeaHoverHeight or 40)
    return Vector3.new(pos.X, math.max(pos.Y, minY), pos.Z)
end
-- SMOOTH SEA MOVES: move the root toward a point at a capped speed instead of snapping (snaps glitch the
-- character). Retreat up and the way back down use the slow speed; normal fight tracking a faster one.
X.stepToward = function(r, target, speed, dt, lookAt)
    local p = r.Position
    local d = target - p
    local step = speed * math.min(dt or 0.016, 0.1)
    local np = d.Magnitude <= step and target or (p + d.Unit * step)
    if lookAt and (lookAt - np).Magnitude > 0.5 then r.CFrame = CFrame.lookAt(np, lookAt)
    else r.CFrame = CFrame.new(np) * (r.CFrame - p) end
    r.AssemblyLinearVelocity = Vector3.zero
    return d.Magnitude <= step
end
X.seaMoveSpeed = function()
    -- slow while going up to retreat and while coming back down after it
    if X._returning then return S.RetreatMoveSpeed or 100 end
    return 250
end
-- SEA FLOOR GUARD: every frame while a sea mode runs and you are NOT seated in a boat, the player can never be
-- below the surface. Catches dash/lunge skills, gravity between ticks and tweens that aim at diving fish.
-- X._seaHover (+ X._seaHoverAt) = current fish-fight hover point: held every frame instead of every loop tick.
do
    local lastWarn = 0
    trackConn(RunService.Heartbeat:Connect(function(dt)
        if X.Killed then return end
        if not (F.AutoSeaEvent or F.AutoLeviathanOnly or F.AutoFrozenDim or F.AutoRetrieveHeart or F.AutoM1SeaBeast) then X._seaHover = nil return end
        local c = LP.Character; local r = c and c:FindFirstChild("HumanoidRootPart"); local h = c and c:FindFirstChildOfClass("Humanoid")
        if not r or not h or h.Health <= 0 then return end
        local fighting = tick() - (X._seaFightAt or 0) < 3 or X._retreating
        if h.SeatPart then
            if not fighting then return end
            pcall(function() h.Sit = false end)
        end
        local sy = X.seaY()
        local hoverY = sy + (S.SeaHoverHeight or 40)
        -- LOW-HP RETREAT: hold far above the sea, out of reach of fish / crew / beasts, until healed
        if X._retreating then
            if not X._retreatPos then
                -- escape AWAY from the nearest enemy as well as up: gunners / crew keep shooting while we climb
                local away = Vector3.zero
                local bestD
                for _, v in safeEnemies() do
                    local er = v:FindFirstChild("HumanoidRootPart")
                    if er then
                        local d = (er.Position - r.Position).Magnitude
                        if d < 400 and (not bestD or d < bestD) then bestD = d; away = Vector3.new(r.Position.X - er.Position.X, 0, r.Position.Z - er.Position.Z) end
                    end
                end
                -- SEA BEASTS: their blast reaches much further than crew/fish, so climb higher (own slider, default 2x)
                -- and move away from the beast itself (beasts are not in safeEnemies)
                local beastRoot
                if X._beastFight and X._beastFight.Parent and tick() - (X._beastFightAt or 0) < 5 then beastRoot = X._beastFight end
                local sbf = workspace:FindFirstChild("SeaBeasts")
                if not beastRoot and sbf then
                    for _, m in sbf:GetChildren() do
                        local br = m:FindFirstChild("HumanoidRootPart") or (m:IsA("Model") and m.PrimaryPart) or m:FindFirstChildWhichIsA("BasePart", true)
                        if br and (br.Position - r.Position).Magnitude < 1500 and (not beastRoot or (br.Position - r.Position).Magnitude < (beastRoot.Position - r.Position).Magnitude) then beastRoot = br end
                    end
                end
                local height = S.SeaRetreatHeight or 500
                if beastRoot then
                    height = S.SeaBeastRetreatHeight or 1000
                    local aw = Vector3.new(r.Position.X - beastRoot.Position.X, 0, r.Position.Z - beastRoot.Position.Z)
                    if aw.Magnitude > 1 then away = aw end
                end
                away = away.Magnitude > 1 and away.Unit * 350 or Vector3.zero
                X._retreatPos = Vector3.new(r.Position.X + away.X, sy + height, r.Position.Z + away.Z)
                dbg("sea", string.format("RETREAT target: %s, %.0f studs above sea", beastRoot and "sea beast nearby" or "normal", height), true)
            end
            X._seaFightAt = tick()  -- keeps the sit-lock off
            -- fully detach: seated chars get dragged back by the seat weld (looked like sinking under the water)
            if h.SeatPart or h.Sit then
                pcall(function() h.Sit = false; h.Jump = true end)
                pcall(function() local sp = h.SeatPart; local w = sp and sp:FindFirstChild("SeatWeld"); if w then w:Destroy() end end)
            end
            -- no physics while we carry the character: no gravity pulling it down between frames
            h.PlatformStand = true
            for _, d in r:GetChildren() do if d:IsA("BodyMover") or d:IsA("AlignPosition") or d:IsA("LinearVelocity") then pcall(function() d:Destroy() end) end end
            -- the ESCAPE is fast (dying in range of gunners was the bug: 60 studs/s kept us in fire ~5 s);
            -- only the last part of the climb and the way back down are slow
            local distLeft = (X._retreatPos - r.Position).Magnitude
            local spd = distLeft > 120 and (S.RetreatEscapeSpeed or 300) or (S.RetreatMoveSpeed or 100)
            pcall(stopTween)
            X.stepToward(r, X._retreatPos, spd, dt)
            r.AssemblyAngularVelocity = Vector3.zero
            if (X._retreatLog or 0) + 1 < tick() then
                X._retreatLog = tick()
                dbg("sea", string.format("RETREAT hp=%.0f/%.0f y=%.0f left=%.0f", h.Health, h.MaxHealth, r.Position.Y - sy, distLeft), true)
            end
            return
        end
        -- hold the fight hover point (fresh within 0.6 s)
        if X._seaHover and tick() - (X._seaHoverAt or 0) < 0.6 then
            X.stepToward(r, X._seaHover, X.seaMoveSpeed(), dt)
            return
        end
        if r.Position.Y < sy + 4 then
            r.CFrame = CFrame.new(r.Position.X, hoverY, r.Position.Z) * (r.CFrame - r.Position)
            local v = r.AssemblyLinearVelocity
            r.AssemblyLinearVelocity = Vector3.new(v.X, math.max(v.Y, 0), v.Z)
            if tick() - lastWarn > 3 then lastWarn = tick(); dbg("sea", string.format("FLOOR GUARD: pulled player up from Y=%.0f (sea %.0f)", r.Position.Y, sy), true) end
        end
    end))
end
-- U31 sea beast (redesigned): structure not in dump (folder empty) -> accept every layout + log it once
local function sbHealth(v)
    local h = v:FindFirstChild("Health")
    if h and h:IsA("ValueBase") then return h.Value end
    local a = v:GetAttribute("Health") or v:GetAttribute("HP") or v:GetAttribute("CurrentHealth")
    if type(a) == "number" then return a end
    local hum = v:FindFirstChildWhichIsA("Humanoid", true)
    if hum then return hum.Health end
    return nil
end
local function sbRoot(v)
    return v:FindFirstChild("HumanoidRootPart") or (v:IsA("Model") and v.PrimaryPart) or v:FindFirstChildWhichIsA("BasePart", true)
end
local function sbLogStructure(v)
    X._sbLogged = X._sbLogged or {}
    if X._sbLogged[v] then return end
    X._sbLogged[v] = true
    local parts = {}
    for _, c in v:GetChildren() do table.insert(parts, c.Name .. ":" .. c.ClassName) if #parts >= 25 then break end end
    local attrs = {}
    for k, val in v:GetAttributes() do table.insert(attrs, k .. "=" .. tostring(val)) end
    dbg("seabeast", ("FOUND %s [%s] hp=%s | children: %s | attrs: %s"):format(v.Name, v.ClassName,
        tostring(sbHealth(v)), table.concat(parts, ", "), table.concat(attrs, ", ")), true)
end
local findSeaBeastByTier
do
    local SeaBeastTiers = {
        [1] = {min=30000, max=60000, label="Sea Beast I"},
        [2] = {min=60000, max=150000, label="Sea Beast II"},
        [3] = {min=150000, max=math.huge, label="Sea Beast III"},
    }
    findSeaBeastByTier = function(tier)
    local sb = workspace:FindFirstChild("SeaBeasts")
    if not sb then return end
    local t = SeaBeastTiers[tier]; if not t then return end
    for _, v in safeChildren(sb) do
        local hp = sbHealth(v)
        if hp and hp > 0 then
            sbLogStructure(v)
            if hp >= t.min and hp < t.max then return v, t.label end
        end
    end
    end  -- findSeaBeastByTier
end  -- do block (SeaBeastTiers)
local function findAnySeaBeast()
    for _, v in safeChildren(workspace:FindFirstChild("SeaBeasts")) do
        local hp = sbHealth(v)
        if hp and hp > 0 and sbRoot(v) then sbLogStructure(v); return v end  -- any live beast (U31 HP scale unknown)
    end
end
-- scan workspace.SeaEvents folder
local function findSeaEventByName(sub)
    local se = workspace:FindFirstChild("SeaEvents")
    for _, v in safeChildren(se) do
        if v.Name:lower():find(sub:lower()) then return v end
    end
end
local function findTerrorShark() return findSeaEventByName("Terror") or findSeaEventByName("Shark") end
local function findGhostShip() return findSeaEventByName("Ghost") end
local function findSwanAdmiral() return findEnemyContains("Swan Admiral") end
local function findCursedCaptain() return findEnemyContains("Cursed Captain") end

X._abandoned = setmetatable({}, {__mode = "k"})  -- boats being replaced by a boat reset: never "my boat" again
local function myBoat()
    if not workspace:FindFirstChild("Boats") then return end
    for _, v in safeChildren(workspace.Boats) do
        -- every boat type: Guardian has an "Engine" part, others (Beast Hunter, log 22:29) may not -> any pivot part.
        -- Owner may hold a name or a Player object.
        if v:IsA("Model") and not X._abandoned[v] then
            local ow = v:FindFirstChild("Owner")
            local ov = ow and ow.Value
            local mine = ov ~= nil and (ov == LP or tostring(ov) == LP.Name)
            local hv = v:FindFirstChild("Humanoid")
            local hpOk = hv and tonumber(hv.Value) and hv.Value > 0
            local piv = v:FindFirstChild("Engine") or v.PrimaryPart or v:FindFirstChild("VehicleSeat", true) or v:FindFirstChildWhichIsA("BasePart", true)
            if mine and hpOk and piv and dist(piv) <= 6000 then return v end
        end
    end
end
-- VERIFIED from recon + dump: Boat Dealer NPC exact pos Workspace.NPCs."Boat Dealer"
local BoatSpawnBySea = {
    Sea1 = Vector3.new(-12.7, 10.3, 2955),
    Sea2 = Vector3.new(-390, 77, 673),
    Sea3 = Vector3.new(-16928.9, 7.8, 434.6),  -- VERIFIED from live entity dump
}
-- VERIFIED from Workspace.NPCs.Spy (entity_log.jsonl): Tiki temple roof
local SpyPosTiki = Vector3.new(-16469.5, 527.1, 537.8)
-- VERIFIED from BoatController: closest BoatSpawn child used as spawn CFrame
-- scan BoatDealer shop GUI for available boats (unlocked + affordable)
local function scanAvailableBoats()
    local out = {}
    -- shop GUIs: look for BoatShop or similar
    for _, g in LP.PlayerGui:GetDescendants() do
        if g:IsA("TextLabel") or g:IsA("TextButton") then
            local t = g.Text or ""
            -- match "Boatname [$price]" or "Boatname [FREE]"
            local name, price = t:match("^(.+)%s*%[%$?(%d+)%]"), nil
            if t:find("%[FREE%]") then
                local n = t:match("^(.+)%s*%[FREE%]")
                if n then table.insert(out, {name=n:match("^%s*(.-)%s*$"), free=true, obj=g}) end
            elseif t:find("%[%$") then
                local n, p = t:match("^(.+)%s*%[%$([%d,]+)%]")
                if n and p then
                    p = tonumber((p:gsub(",","")))
                    table.insert(out, {name=n:match("^%s*(.-)%s*$"), price=p, obj=g})
                end
            end
        end
    end
    return out
end

-- VERIFIED internal keys from BoatInfo.lua (Modules/BoatInfo.lua):
-- Display → internal key passed to CommF_:InvokeServer("BuyBoat", <key>)
-- return codes: 1=ok, 0=no money, 2=spawn blocked, 3=no gamepass, 4=locked
local function tryBuyBoatByName(name)
    local BoatKeyMap = {
        ["Dinghy"]            = "Dinghy",
        ["Miracle"]           = "Miracle",
        ["The Sentinel"]      = "The Sentinel",
        ["Sentinel"]          = "The Sentinel",
        ["Sloop"]             = "PirateSloop",       -- default pirate; marine users fallback below
        ["Pirate Sloop"]      = "PirateSloop",
        ["Marine Sloop"]      = "MarineSloop",
        ["Brigade"]           = "PirateBrigade",     -- default pirate
        ["Pirate Brigade"]    = "PirateBrigade",
        ["Marine Brigade"]    = "MarineBrigade",
        ["Grand Brigade"]     = "PirateGrandBrigade",
        ["Pirate Grand Brigade"] = "PirateGrandBrigade",
        ["Marine Grand Brigade"] = "MarineGrandBrigade",
        ["Guardian"]          = "Guardian",
        ["Lantern"]           = "Lantern",
        ["Sleigh"]            = "Sleigh",
        ["Beast Hunter"]      = "Beast Hunter",      -- VERIFIED with space
        ["Galleon"]           = "Brig",              -- VERIFIED: display "Galleon" = internal "Brig"
        ["Brig"]              = "Brig",
        ["Steam Galleon"]     = "Steamship",         -- coming soon
    }
    local key = BoatKeyMap[name] or name
    local ok, r, r2 = pcall(function() return X.CF("BuyBoat", key) end)
    if ok then
        if r == 1 then dbg("sea","BuyBoat OK: " .. key, true)
        elseif r == 0 then dbg("sea","BuyBoat: not enough money", true)
        elseif r == 2 then dbg("sea","BuyBoat: spawn obstructed", true)
        elseif r == 3 then dbg("sea","BuyBoat: no gamepass", true)
        elseif r == 4 then dbg("sea","BuyBoat: locked", true)
        end
    end
    return r
end

-- VERIFIED boat repair flow from DialoguesList/Library.lua
local function repairBoat()
    local price, boatName = X.CF("RefitBoat", "Quote")
    if typeof(price) ~= "number" or price <= 0 then
        dbg("sea","RefitBoat quote invalid: " .. tostring(price), true)
        return false
    end
    local r = X.CF("RefitBoat", "Refit", price)
    if r == 1 then dbg("sea","boat repaired for $" .. price, true); return true end
    if r == 0 then dbg("sea","repair: not enough money", true) end
    if r == 2 then dbg("sea","repair: boat not docked here", true) end
    if r == 3 then dbg("sea","repair: price changed, retry", true) end
    if r == 4 then dbg("sea","repair: no refit needed", true); return true end
    return false
end

-- fire proximity prompt on Boat Dealer NPC (opens shop)
local function openBoatDealer()
    for _, v in workspace:GetDescendants() do
        if v:IsA("Model") and v.Name == "Boat Dealer" then
            local pp = v:FindFirstChildWhichIsA("ProximityPrompt", true)
            if pp then pcall(fireproximityprompt, pp); return true end
        end
    end
    -- fallback: scan NPCs folder
    local npcs = workspace:FindFirstChild("NPCs")
    if npcs then
        for _, v in npcs:GetDescendants() do
            if v:IsA("ProximityPrompt") and v.Parent and v.Parent.Name:lower():find("boat") then
                pcall(fireproximityprompt, v)
                return true
            end
        end
    end
    return false
end

-- auto-click a boat button in shop GUI
local function clickBoatButton(boatName)
    for _, g in LP.PlayerGui:GetDescendants() do
        if g:IsA("TextButton") and g.Text and g.Text:find(boatName) then
            pcall(function() g.MouseButton1Click:Fire() end)
            pcall(function() g.Activated:Fire() end)
            task.wait(0.3)
            -- then find "Confirm" button
            for _, c in LP.PlayerGui:GetDescendants() do
                if c:IsA("TextButton") and c.Text and c.Text:find("Confirm") then
                    pcall(function() c.MouseButton1Click:Fire() end)
                    pcall(function() c.Activated:Fire() end)
                    return true
                end
            end
            return true
        end
    end
    return false
end

local function buyBoat(boatName)
    boatName = boatName or "Brigade"
    local sea = World.Current()
    local spot = BoatSpawnBySea[sea]
    if not spot then return end
    dbg("sea","traveling to boat dealer @ " .. math.floor(spot.X) .. "," .. math.floor(spot.Z), true)
    tweenWait(spot, S.TweenSpeed or 170)
    task.wait(1)
    -- method 1: fire ProximityPrompt to open shop, then click boat
    if openBoatDealer() then
        task.wait(0.8)
        dbg("sea","shop opened, clicking " .. boatName, true)
        if clickBoatButton(boatName) then
            task.wait(1.5)
        end
    end
    -- method 2: direct BuyBoat remote (fallback)
    dbg("sea","firing BuyBoat remote for " .. boatName, true)
    tryBuyBoatByName(boatName)
    task.wait(2.5)  -- wait for boat to spawn in water
    -- find boat + proper ServerSeat sit (NOT VehicleSeat:Sit — that blocks Driving.begin)
    local b = myBoat()
    if b and b:FindFirstChild("VehicleSeat") then
        dbg("sea","tweening to boat seat", true)
        tweenWait(b.VehicleSeat.Position + Vector3.new(0, 5, 0), S.TweenSpeed or 170)
        stopTween()  -- clears travelMode -> collision restored before we land on the deck
        task.wait(0.3)
        -- proper ServerSeat flow via ensureSeated (fires RE/ServerSeat, waits for occupant attr)
        if ensureSeated and ensureSeated() then
            dbg("sea","sitting in boat (ServerSeat)", true)
        else
            -- fallback only if ServerSeat remote didn't exist
            local _, _, h = getChar()
            if h then
                pcall(function() b.VehicleSeat:Sit(h) end)
                dbg("sea","sitting in boat (VehicleSeat fallback)", true)
            end
        end
    else
        dbg("sea","boat not found in workspace yet", true)
    end
end
local function tpToSeaBeast(sb)
    local root = sb and sbRoot(sb)
    if not root then return end
    local water = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("WaterBase-Plane")
    if not water then return end
    local a = Vector3.new(0, root.Position.Y, 0)
    local b = Vector3.new(0, water.Position.Y, 0)
    if (a - b).Magnitude <= 175 then
        tweenWait(root.CFrame * CFrame.new(0, 60, 30), 300)
    else
        tweenWait(CFrame.new(root.Position.X, water.Position.Y + 60, root.Position.Z), 300)
    end
end

--==[ SEA BEAST M1 ATTACK - fists work on sea beasts even without fruit ]==--
-- M1 = basic punch, no skill cooldown, high frequency
local function seaBeastM1(sb)
    local root = sb and sbRoot(sb)
    if not root then return false end
    if (sbHealth(sb) or 0) <= 0 then return false end
    -- unequip any tool (M1 works bare-fists on sea beast)
    local c, _, h = getChar()
    if (F.SeaWeapon or "All") ~= "All" then equipByTooltip(F.SeaWeapon) end
    -- lock position above beast
    local _, r = getChar()
    if not r then return false end
    local offset = Vector3.new(0, S.SeaHoverHeight or 40, 6)
    local lock = RunService.Heartbeat:Connect(function(dt)
        local _, r2, h2 = getChar()
        if r2 and sb and sb.Parent and root.Parent and not X._retreating then
            -- fight flag refreshed every frame: the sit-lock re-seated the player 3 s into long beast fights
            X._seaFightAt = tick()
            X._beastFight, X._beastFightAt = root, tick()  -- retreat uses the sea beast height while this is fresh
            local hp = X.aboveWater(root.Position + offset)
            X._seaHover, X._seaHoverAt = hp, tick()
            if X.stepToward(r2, hp, X.seaMoveSpeed(), dt, root.Position) then X._returning = false end
        end
        if h2 then h2.PlatformStand = true end
    end)
    -- M1 spam: RegisterAttack per punch
    local maxTime = 60  -- max 1 min per beast
    local t0 = tick()
    X._beastAtk = X._beastAtk or getgenv().xSern_newAttacker("sea_beast", {allowKey = X.seaKeyAllowed, noM1 = true,
        weapon = function() return F.SeaWeapon or "All" end, m1 = function() return F.SeaM1Weapon or "Melee" end,
        skills = function() return F.SeaUseSkills ~= false end, gap = function() return S.SkillGap or 0.6 end})
    local hitWeapon = (F.SeaWeapon == nil or F.SeaWeapon == "All") and (F.SeaM1Weapon or "Melee") or F.SeaWeapon
    local hp0, underSince = sbHealth(sb), nil
    local running = function() return F.AutoSeaEvent or F.AutoM1SeaBeast end
    while sb and sb.Parent and (sbHealth(sb) or 0) > 0 and (tick() - t0) < maxTime and not X.Killed and running() and not X._retreating do
        -- VERIFIED from the live log: attrs HealthEnabled=false + Act="Under" while the beast is submerged
        -- (no damage possible). Wait above it; give up after 10 s so sharks etc. aren't ignored.
        if sb:GetAttribute("HealthEnabled") == false then
            underSince = underSince or tick()
            if tick() - underSince > 10 then dbg("sea", sb.Name .. " stays under water - leaving it", true); break end
        else
            underSince = nil
            equipByTooltip(hitWeapon)
            pcall(X.hitModel, sb)  -- damage path that lands from hover height (same as Fish Punch)
            if F.SeaUseSkills ~= false then pcall(X._beastAtk.hit, root.Position) end
        end
        task.wait(S.BeastPunchDelay or 0.05)
    end
    X.probe("seafight", "beast %s hp %s -> %s (%.0fs)", sb.Name, tostring(hp0), tostring(sbHealth(sb)), tick() - t0)
    lock:Disconnect()
    if h and h.Parent then h.PlatformStand = false end
    task.spawn(ensureSeated)  -- back to the helm after the fight
    if (sbHealth(sb) or 0) <= 0 and X.Webhook.events.seabeast ~= false then U.sendHook("Sea beast killed", sb.Name, 3066993) end
    return (sbHealth(sb) or 0) <= 0
end
--==[ SEA PATROL - varies by event tier ]==--
-- normal events (sea beasts I-III, terror shark, swan admiral, cursed cap, ghost ship):
--   patrol between regular sea points, stay inside map bounds, normal sea level
-- HIGH level events (Leviathan, Prehistoric, Kitsune fruit, Elder Kitsune, Cursed Pirate):
--   patrol rough sea (far north) but CLAMPED - never over map edge (-54807 is edge)
-- high sea level (6+) targets - clamped so we don't go over -54807 edge
local SeaLevel6_Bounds = {minX=-40000, maxX=40000, minZ=-50000, maxZ=40000}  -- cap safe area

-- Per-category high level event check (SCOPED: only matches real event entities)
local HighLevelEvents, findHighLevelTarget
do
    HighLevelEvents = {
        Leviathan      = {names={"Leviathan"},             flag="SeaEvt_Leviathan",    folders={"SeaBeasts","Enemies"}},
        Prehistoric    = {names={"Prehistoric","Dinosaur","Magma Golem"}, flag="SeaEvt_Prehistoric",  folders={"SeaBeasts","Enemies"}},
        KitsuneFruit   = {names={"Kitsune"},               flag="SeaEvt_KitsuneFruit", folders={"workspace"}, asFruit=true},
        ElderKitsune   = {names={"Elder Kitsune"},         flag="SeaEvt_ElderKitsune", folders={"Enemies"}},
        CursedPirate   = {names={"Cursed Pirate"},         flag="SeaEvt_CursedPirate", folders={"Enemies"}},
        Frozen         = {names={"Frozen Guardian","Frost Beast","Frost Giant"}, flag="SeaEvt_Frozen", folders={"SeaBeasts","Enemies"}},
    }
    findHighLevelTarget = function()
    for cat, def in pairs(HighLevelEvents) do
        if F[def.flag] then
            if def.asFruit then
                -- VERIFIED: Kitsune Island spawns at workspace.Map.KitsuneIsland during Blue Moon
                if cat == "KitsuneFruit" then
                    local ki = findKitsuneIsland()
                    if ki and isBlueMoon() then return ki, cat end
                end
                -- Kitsune fruit may also spawn as world fruit (fallback)
                for _, v in workspace:GetChildren() do
                    if (v:IsA("Tool") or v:IsA("Model")) and v.Name:find("Kitsune") and v.Name:find("Fruit") then
                        return v, cat
                    end
                end
            else
                for _, folderName in def.folders do
                    local folder = workspace:FindFirstChild(folderName)
                    if folder then
                        for _, v in folder:GetChildren() do
                            if v:IsA("Model") then
                                for _, n in def.names do
                                    if v.Name:find(n) then
                                        local hum = v:FindFirstChildWhichIsA("Humanoid")
                                        if hum and hum.Health > 0 then return v, cat end
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    return nil, nil
    end  -- findHighLevelTarget
end  -- do block (HighLevelEvents)

local function hasHighLevelEventActive()
    local targets = {"Leviathan","Prehistoric","Kitsune","Elder","Cursed Pirate","Frozen","Frost"}
    for _, name in targets do
        if findEnemyContains(name) then return true, name end
    end
    local se = workspace:FindFirstChild("SeaEvents")
    if se then
        for _, v in safeChildren(se) do
            for _, k in targets do if v.Name:find(k) then return true, v.Name end end
        end
    end
    return false
end
local function clampSeaPos(p)
    return Vector3.new(
        math.clamp(p.X, SeaLevel6_Bounds.minX, SeaLevel6_Bounds.maxX), p.Y,
        math.clamp(p.Z, SeaLevel6_Bounds.minZ, SeaLevel6_Bounds.maxZ)
    )
end
-- ROCK AVOIDANCE: check if target is inside an island mesh (too close to land)
local function isNearLand(pos)
    -- raycast down to check if there's land close under water
    local rp = RaycastParams.new()
    rp.FilterType = Enum.RaycastFilterType.Include
    rp.FilterDescendantsInstances = {workspace:FindFirstChild("Map"), workspace:FindFirstChild("_WorldOrigin")}
    local ray = workspace:Raycast(pos + Vector3.new(0, 100, 0), Vector3.new(0, -300, 0), rp)
    if ray and ray.Instance and ray.Position.Y > 0 then
        return true  -- land above water
    end
    return false
end
local function safePatrolPos(target)
    target = clampSeaPos(target)
    -- if target lands on rocks, nudge away
    for attempt = 1, 5 do
        if not isNearLand(target) then return target end
        -- nudge 500 studs away from land
        target = target + Vector3.new(math.random(-1,1) * 500, 0, math.random(-1,1) * 500)
        target = clampSeaPos(target)
    end
    return target
end
-- BOAT HEALTH CHECK
local function boatHealth(b)
    -- VERIFIED (ShipHud.lua health() / ShipClient.lua): hull HP = boat.Humanoid.Value  (a ValueBase NAMED "Humanoid",
    -- not a Humanoid instance), max = boat:GetAttribute("MaxHealth") (falls back to Value, like the game does)
    b = b or myBoat()
    if not b then return nil, nil end
    local hv = b:FindFirstChild("Humanoid")
    if hv and hv:IsA("ValueBase") then
        local v = tonumber(hv.Value)
        if v then
            -- VERIFIED (ShipHud.lua health()): MaxHealth SHRINKS with damage (the grey "locked" part of the Ship bar);
            -- the real full value is OriginalMaxHealth. Percentages must use that one (log: 1640/2242 shown as 73 %,
            -- real 1640/2500 = 66 % - the reset threshold was practically never reached).
            local cur = tonumber(b:GetAttribute("MaxHealth")) or v
            local full = tonumber(b:GetAttribute("OriginalMaxHealth")) or cur
            return v, full, cur
        end
    end
    if hv and hv:IsA("Humanoid") then return hv.Health, hv.MaxHealth end
    return nil, nil
end

-- VERIFIED: No DestroyBoat remote exists in Blox Fruits (checked all CommF_/RE calls)
-- Boat can only be removed by: HP→0, or sailing away → despawn, or buying new (replaces old)
-- This function just unsits player; buyBoat auto-replaces existing one
local function destroyMyBoat()
    local b = myBoat()
    if not b then return end
    task.wait(0.3)
    local _, _, h = getChar()
    if h and h.Sit then pcall(function() h.Sit = false end) end
end

-- BLOX FRUITS BOAT: "VehicleSeat" is a plain Part, not a real VehicleSeat class.
-- Find real Seat instance; if none, we glue character to the seat Part via CFrame lock.
local function findRealSeat(b)
    -- PRIORITY 0 (all boat types): any part whose ServerSeatRole is "Helm" - the ServerSeat system seats on tagged
    -- parts, which are not always VehicleSeats (Beast Hunter, log 22:29: never tweened to a seat)
    for _, v in b:GetDescendants() do
        if v:IsA("BasePart") and v:GetAttribute("ServerSeatRole") == "Helm" then return v, true end
    end
    -- PRIORITY: Helm (driver) seat first, avoid Cannon/Harpoon
    for _, v in b:GetDescendants() do
        if (v:IsA("VehicleSeat") or v:IsA("Seat")) then
            local role = v:GetAttribute("ServerSeatRole")
            if role == "Helm" or role == nil then
                -- VehicleSeat without role = default driver
                if v:IsA("VehicleSeat") then return v, true end
            end
        end
    end
    -- fallback: any VehicleSeat
    for _, v in b:GetDescendants() do
        if v:IsA("VehicleSeat") then
            local role = v:GetAttribute("ServerSeatRole")
            if role ~= "Cannon" and role ~= "Harpoon" then return v, true end
        end
    end
    -- last resort
    local vs = b:FindFirstChild("VehicleSeat")
    return vs, vs and vs:IsA("VehicleSeat")
end

-- VERIFIED from ServerSeatController/LocalSeat.lua:261 — RE/ServerSeat:FireServer("Sit", seatPart)
-- The seat part is tagged "ServerSeat" (CollectionService). Server validates proximity
-- and sets ServerSeatOccupant attribute. BoatController.Driving.refresh() sees this
-- and begins the Input loop → our hook gets called → boat drives.
-- CRITICAL: Driving.begin needs BOTH view (from snapshot) AND occupant. If we sit before
-- snapshot arrives, begin bails out. We must force refresh after view arrives.
local ServerSeatRE = RS:FindFirstChild("Modules") and RS.Modules:FindFirstChild("Net")
    and RS.Modules.Net:FindFirstChild("RE/ServerSeat")
    or RS:FindFirstChild("Remotes") and RS.Remotes:FindFirstChild("ServerSeat")

-- force Driving to re-check after sitting
getgenv().xSern_forceDriveBegin = (function()
    local DrivingMod, BoatsMod, BoatCtrl
    pcall(function()
        DrivingMod = require(RS.Controllers.BoatController.Driving)
        BoatsMod = require(RS.Controllers.BoatController.Boats)
        BoatCtrl = require(RS.Controllers.BoatController)
    end)
    return {
        force = function(boat)
            if not boat or not DrivingMod or not BoatsMod then return false end
            -- check if already driving
            if BoatCtrl and BoatCtrl.getDrivenBoat and BoatCtrl.getDrivenBoat() == boat then
                return true
            end
            -- get boat config via fromModel
            local cfg = BoatsMod.fromModel and BoatsMod.fromModel(boat) or (BoatsMod.byModel and BoatsMod.byModel[boat])
            if not cfg then return false end
            -- wait for view (snapshot) to arrive, up to 5s
            local t0 = tick()
            while not cfg.view and tick() - t0 < 5 do task.wait(0.1) end
            if not cfg.view then return false end
            -- force Driving.refresh which calls begin if conditions met
            pcall(function() DrivingMod.refresh(cfg) end)
            task.wait(0.1)
            -- if begin didn't fire, force it manually
            if BoatCtrl.getDrivenBoat() ~= boat then
                pcall(function() DrivingMod.begin(cfg) end)
                task.wait(0.1)
            end
            return BoatCtrl.getDrivenBoat() == boat
        end,
        isDriving = function(boat)
            if not BoatCtrl or not BoatCtrl.getDrivenBoat then return false end
            return BoatCtrl.getDrivenBoat() == boat
        end,
    }
end)()
local function findServerSeatPart(b)
    -- PRIORITY 1: ServerSeat-tagged part with ServerSeatRole == "Helm" (driver seat)
    for _, p in b:GetDescendants() do
        if p:IsA("BasePart") and p:HasTag("ServerSeat") then
            local role = p:GetAttribute("ServerSeatRole")
            if role == "Helm" then return p end
        end
    end
    -- PRIORITY 2: VehicleSeat (native driver seat)
    local vs = b:FindFirstChild("VehicleSeat", true)
    if vs and vs:IsA("VehicleSeat") then return vs end
    -- PRIORITY 3: ServerSeat without specific role (avoid Cannon/Harpoon)
    for _, p in b:GetDescendants() do
        if p:IsA("BasePart") and p:HasTag("ServerSeat") then
            local role = p:GetAttribute("ServerSeatRole")
            if role ~= "Cannon" and role ~= "Harpoon" then return p end
        end
    end
    return vs  -- last resort
end
ensureSeated = function()
    local b = myBoat(); if not b then return false end
    local _, r, h = getChar()
    if not h or not r then return false end
    -- CORRECT METHOD: fire ServerSeat RE with seat part
    local seatPart = findServerSeatPart(b)
    if seatPart then
        -- FAST EXIT: already sitting? don't re-attempt (causes visible kicks every retry cycle)
        local occId = seatPart:GetAttribute("ServerSeatOccupant")
        if occId == LP.UserId then return true end
        -- also check VehicleSeat occupancy as fallback (patch may use native seat occupant)
        local vs = b:FindFirstChild("VehicleSeat")
        if vs and vs:IsA("VehicleSeat") and vs.Occupant == h and h.Sit then
            return true  -- VehicleSeat:Sit already took, don't retry ServerSeat
        end
        -- no sit active → try ServerSeat flow once (not 5 retries, prevents visible kick spam)
        pcall(function() h.Sit = false end)
        task.wait(0.1)
        if ServerSeatRE then
            -- single attempt: teleport + fire remote + wait. no retries (prevents kick-loop visual)
            pcall(function()
                r.CFrame = seatPart.CFrame + Vector3.new(0, 4, 0)  -- drop into seat, never inside the deck
                r.AssemblyLinearVelocity = Vector3.zero
            end)
            task.wait(0.25)
            pcall(function() ServerSeatRE:FireServer("Sit", seatPart) end)
            task.wait(0.3)
            occId = seatPart:GetAttribute("ServerSeatOccupant")
            if occId == LP.UserId then
                dbg("sea", "ServerSeat OK", true)
                X._seatedAt = tick()
                if getgenv().xSern_forceDriveBegin then
                    local ok = getgenv().xSern_forceDriveBegin.force(b)
                    dbg("sea", "forceDrive=" .. tostring(ok), true)
                end
                return true
            end
            -- ServerSeat didn't take; fall through to VehicleSeat fallback below
        end
        -- fallback to real seat if VehicleSeat
        if seatPart:IsA("VehicleSeat") or seatPart:IsA("Seat") then
            pcall(function() seatPart:Sit(h) end)
            task.wait(0.05)
            return seatPart.Occupant == h
        end
        return occId == LP.UserId
    end
    -- last resort: original fallback (works for cannon/harpoon seats)
    local seat, isRealSeat = findRealSeat(b)
    if not seat then return false end
    if isRealSeat then
        if seat.Occupant == h then return true end
        pcall(function() seat:Sit(h) end)
        task.wait(0.05)
        return seat.Occupant == h
    else
        pcall(function() r.CFrame = seat.CFrame * CFrame.new(0, 2, 0) end)
        local existing = r:FindFirstChild("BoatSeatWeld")
        if not existing then
            local w = Instance.new("WeldConstraint")
            w.Name = "BoatSeatWeld"
            w.Part0 = seat
            w.Part1 = r
            w.Parent = r
        end
        pcall(function() h.Sit = true end)
        return true
    end
end

-- BOAT MOVE — ANCHOR TRICK: prevents server physics correction + real CFrame move
-- key: anchor Engine → set CFrame → unanchor. all welded parts (hull, sail, seat) follow.
local function pickBoatPivot(b)
    return b:FindFirstChild("Engine") or b.PrimaryPart or b:FindFirstChild("VehicleSeat", true) or b:FindFirstChildWhichIsA("BasePart", true)
end

-- WORLD EDGE: hard-clamp so boat NEVER sails off the map
-- Sea 3 real bounds from reverse dump (farthest locations verified):
--   X: -22710 to 29523  (Hell/Heaven Dim to Ancient Clock)
--   Z: -14767 to 16000  (Sea of Treats to Trial of Speed)
-- World bounds — accommodates verified sea level 6 center at X=-50212, Z=-12279
-- Edge of map ~ -55000 X, extrapolated from sea level progression
local WorldBounds = {minX=-55000, maxX=29000, minZ=-20000, maxZ=20000}
-- EDGE GUARD: boat may never plan or drive outside these (inset from WorldBounds). The Leviathan spawn centre
-- (-50212, -12279, user-verified) stays inside. Tune with the "Map edge margin" slider.
local function edgeSafe(p, margin)
    margin = margin or (S.EdgeMargin or 2500)
    return p.X > WorldBounds.minX + margin and p.X < WorldBounds.maxX - margin
       and p.Z > WorldBounds.minZ + margin and p.Z < WorldBounds.maxZ - margin
end
local function clampWorld(p)
    return Vector3.new(
        math.clamp(p.X, WorldBounds.minX, WorldBounds.maxX),
        p.Y,
        math.clamp(p.Z, WorldBounds.minZ, WorldBounds.maxZ)
    )
end

-- SEA LEVELS 1-6: concentric rings around Tiki (-16642, 213, 435) verified from dump
-- Phase 1: straight DUE EAST from Tiki until reaching sea level radius
-- Phase 2: circle AROUND that ring at the same radius
-- USER-VERIFIED exact coords per sea level (read from in-game HUD position display)
local SeaLevelCenters = {
    [1] = Vector3.new(-24338, 77,   1181),
    [2] = Vector3.new(-28018, 79,    472),
    [3] = Vector3.new(-31580, 74,  -1032),
    [4] = Vector3.new(-35828, 41,  -2984),
    [5] = Vector3.new(-40712, 87,  -5522),
    [6] = Vector3.new(-50212, 127,-12279),
}
--==[ DANGER FIELD — VERIFIED ReplicatedStorage.DangerDistance + Util.GetDangerLevel (U31 dump) ]==--
-- DangerDistance returns function(pos) -> danger value on the game's own field (client fetches landmarks via
-- Remotes.DangerDistance once). GetDangerLevel(v).level: 1=None(0-80) 2=Low 3=Medium 4=High 5=Extreme 6=Crazy 7=????(500+)
-- ASSUMPTION (checked at runtime, see "Danger Probe"): server's LP.DangerLevel attribute uses the same scale.
local Danger = {field=nil, getLevel=nil, loading=false, cache=nil}
local function dangerReady()
    if Danger.field then return true end
    if not Danger.loading then
        Danger.loading = true
        task.spawn(function()  -- require yields on InvokeServer; never block the caller
            pcall(function() Danger.getLevel = require(RS.Util.GetDangerLevel) end)
            pcall(function() Danger.field = require(RS.DangerDistance) end)
            dbg("danger", "field loaded=" .. tostring(Danger.field ~= nil and Danger.getLevel ~= nil), true)
        end)
    end
    return false
end
local function dangerLevelAt(pos)
    if not dangerReady() or not Danger.getLevel then return nil end
    local ok, v = pcall(Danger.field, Vector3.new(pos.X, 0, pos.Z))
    if not ok or type(v) ~= "number" or v ~= v then return nil end
    return Danger.getLevel(v).level, v
end
-- nearest open-water point (from `from`) whose level >= want; 24 bearings x rings of 1500 studs up to 18000
local function findDangerTarget(want, from, exact)
    local best, bestD
    for ring = 1, 12 do
        local r = ring * 1500
        for i = 0, 23 do
            local a = i * math.pi / 12
            local p = clampWorld(Vector3.new(from.X + math.cos(a) * r, from.Y, from.Z + math.sin(a) * r))
            local lvl = dangerLevelAt(p)
            if lvl and ((exact and lvl == want) or (not exact and lvl >= want)) and not isNearLand(p) then
                local d = (Vector3.new(p.X, 0, p.Z) - Vector3.new(from.X, 0, from.Z)).Magnitude
                if d > 400 and (not bestD or d < bestD) then best, bestD = p, d end
            end
        end
        if best then return best, bestD end  -- first ring that has a hit = nearest
    end
    return nil
end
getgenv().xSern_Danger = {levelAt = dangerLevelAt, find = findDangerTarget}
-- v6.3: GRADIENT steering on the game's danger field (fixes "reaches L4 then U-turns into Tiki").
-- Band for wanted game level k = [T[k], T[k+1]) with T = GetDangerLevel thresholds. Below band -> climb the
-- field, above -> descend, inside -> follow the iso-line (prefer mid-band). Strong heading continuity and a
-- hard ban on >110 deg turns, so the boat never reverses toward the island it just left.
local function dangerSailTarget(uiLevel, boatPos, tag)
    -- CORRECTED: DangerDistance(pos) is a DISTANCE-to-landmark field (studs), NOT danger points.
    -- Current level comes ONLY from the server attribute (same value the compass shows).
    local want = math.clamp((uiLevel or 3) + 1, 2, 7)
    local cur = getDangerLevel()            -- attribute, thresholds 0/80/160/240/300/400/500 -> 1..7
    local _, v0 = dangerLevelAt(boatPos)    -- distance from land here
    if not v0 then return nil end
    -- learn where each level starts on the land-distance field (min field value seen at that attr level)
    X._dLo = X._dLo or {}
    if cur >= 1 and (not X._dLo[cur] or v0 < X._dLo[cur]) then X._dLo[cur] = v0 end
    -- in-zone target value: middle of the band if next level's start is known, else go DEPTH past the entry edge
    local goalV
    if cur == want then
        local lo = X._dLo[want] or v0
        local hi = X._dLo[want + 1]
        goalV = hi and (lo + hi) / 2 or (lo + (S.DangerDepth or 10000))
    end
    X._dGoal = goalV
    local key = "_dDir_" .. tag
    local prev = X[key]
    local best, bestScore, fallback, fbScore
    for i = 0, 23 do
        local ang = i * math.pi / 12
        local dir = Vector3.new(math.cos(ang), 0, math.sin(ang))
        local p = boatPos + dir * 1200
        local _, v = dangerLevelAt(p)
        if v and edgeSafe(p) and not isNearLand(p) then
            local score
            if cur < want then score = v - v0          -- too safe: move away from land
            elseif cur > want then score = v0 - v      -- too dangerous: move toward land
            else score = -math.abs(v - goalV) end      -- right level: steer to band middle / deep inside, then follow it
            local dot = prev and dir:Dot(prev) or 1
            score = score + 30 * dot
            if not fbScore or score > fbScore then fallback, fbScore = dir, score end
            if dot > -0.34 and (not bestScore or score > bestScore) then best, bestScore = dir, score end
        end
    end
    local dir = best or fallback
    if not dir then return nil end
    -- low-pass the heading so it can't snap between ticks
    if prev then dir = (prev * 0.6 + dir * 0.4); dir = dir.Magnitude > 0.01 and dir.Unit or prev end
    X[key] = dir
    return clampWorld(boatPos + dir * 1500), cur, want, v0
end

local function seaLevelEntry(level)
    return SeaLevelCenters[math.clamp(level or 3, 1, 6)]
end
-- phase 2 (ring circle): 8 points evenly around the ring at the radius
-- Ring = tight circle around exact user-verified sea level center
-- Keep Y from center coord (ground/water level at that coord varies)
-- Radius 1200 so we stay well INSIDE the sea level zone, never past the center
local function seaLevelRing(level)
    local center = seaLevelEntry(level)
    local r = 1200
    local points = {}
    for i = 1, 6 do
        local angle = (i - 1) * (math.pi * 2 / 6)
        points[i] = Vector3.new(
            center.X + math.cos(angle) * r,
            center.Y,  -- use exact Y from user-verified center
            center.Z + math.sin(angle) * r
        )
    end
    return points
end

--==[ BOAT HACKS v2 — DEEP RESEARCH IMPLEMENTATION ]==--
-- From Boats.lua line 211: Object.Anchored = Object ~= Data.root or Data.poseMotor == nil
-- → ALL boat parts anchored except root. AssemblyLinearVelocity on anchored parts = NO-OP
-- SOLUTION: 3 combined approaches
--  A) Hook BoatController.Input module → force throttle=127 → game sends to server
--  B) Modify stats.maxSpeedTo via __index → server simulates at custom speed
--  C) NoCollisionConstraint between character and every boat descendant → true noclip

local BoatHack = {
    installed = false,
    sailTarget = nil,        -- target Vector3 for auto-sail, or nil for manual
    autoSteer = false,       -- true during tweenBoat, false during manual drive
    inputHooked = false,
    statsHooked = {},        -- boat.id → original maxSpeedTo for restore
    noclipConns = {},        -- part → PropertyChangedSignal conn (keeps CanCollide=false)
    renderConn = nil,
    logTick = 0,
    logInterval = 1.0,       -- debug every 1s
}
-- expose to getgenv so WASDMacro closure can reach it
getgenv().xSern_BoatHack = BoatHack

--==[ LOCALSEAT PATCH - stop game from unseating us ]==--
-- The game's LocalSeat has a Humanoid.Sit PropertyChangedSignal that:
--   if Humanoid.Sit AND Config.standPending AND NOT Config.seated:
--       Humanoid.Sit = false  (kicks us)
-- Fix: patch Config.seated=true via debug.getupvalue on LocalSeat module funcs
getgenv().xSern_patchLocalSeat = (function()
    local LocalSeat
    local patched = false
    local function tryPatch()
        if patched then return true end
        local ok, mod = pcall(function()
            return require(RS.Controllers.ServerSeatController.LocalSeat)
        end)
        if not ok or not mod then return false end
        LocalSeat = mod
        -- Find Config via debug.getupvalues on any module function
        local target_fn = mod.start or mod.onApproved or mod.onReleased
        if not target_fn then return false end
        local Config
        for i = 1, 30 do
            local ok2, name, val = pcall(debug.getupvalue, target_fn, i)
            if not ok2 or name == nil then break end
            if type(val) == "table" and (val.seated ~= nil or val.standPending ~= nil or val.humanoid ~= nil) then
                Config = val
                break
            end
        end
        if not Config then return false end
        getgenv().xSern_LocalSeatConfig = Config
        patched = true
        return true
    end
    return {
        tryPatch = tryPatch,
        -- Set standPending=false → neither kick path fires:
        --   Sit signal: if Sit AND standPending AND NOT seated → nope, standPending=false
        --   StateChanged: if Seated AND seated → nope, seated stays false
        --   Sit signal: if NOT Sit AND seated → nope, seated=false
        killKick = function()
            if not tryPatch() then return false end
            local c = getgenv().xSern_LocalSeatConfig
            if c then
                c.standPending = false
                c.pending = nil
                c.hopPending = false
                -- Config.seated stays false; game then doesn't try to stop us
                return true
            end
            return false
        end,
    }
end)()
-- apply patch at startup
task.spawn(function()
    for i = 1, 10 do
        if getgenv().xSern_patchLocalSeat.tryPatch() then
            break
        end
        task.wait(0.5)
    end
end)

-- deep debug: throttled so we don't spam
local function bdbg(tag, msg)
    local now = tick()
    if now - BoatHack.logTick < BoatHack.logInterval then return end
    BoatHack.logTick = now
    -- only log critical tags (filter out state/stats spam)
    if tag == "state" or tag == "stats" then return end
    dbg("boat", "[" .. tag .. "] " .. msg, true)
end

-- A) HOOK Input.sample() to always return max throttle + steer-to-target
--==[ SEA ROUTE PLANNER (v6.7) ]==--
-- Grid A* over a 6000 x 6000 stud window around the boat (20-stud cells), built in the background:
--  * rocks: every Map.SeaScenery part at the waterline, as its real footprint (oriented box)
--  * islands/docks: every solid Map part that crosses the waterline (GetPartBoundsInBox on a thin slab at sea
--    level); plain blocks by footprint, meshes/unions/wedges by one down-ray per cell (their exact shape)
--  * clearance field = EXACT distance from each cell centre to the nearest rock/part box (meshes: distance to their
--    hit cells): cells closer than half the hull width + 4 are blocked, cells within 100 studs
--    of anything cost extra, so the route runs through the middle of a passage instead of along a rock
-- The route is replanned every 0.2 s in its own thread (never inside the input hook); the boat steers at a point on
-- the route ahead of the bow (pure pursuit) at full throttle.
do
    local PL = {grid = nil, path = nil, req = nil, building = false}
    X.planner = PL
    local C, R = 20, 3000
    local G = math.floor(2 * R / C)
    local SQ2 = math.sqrt(2)
    local function waterLevel(map)
        local wb = map and map:FindFirstChild("WaterBase-Plane")
        return wb and (wb.Position.Y + wb.Size.Y / 2) or X.seaY()
    end
    local function skipName(inst)
        local nm = inst.Name:lower()
        return nm:find("water") or nm:find("ocean") or nm:find("collider") or nm:find("zone")
    end
    -- footprint on the water = the part's two most horizontal axes, flattened (half extents not shrunk: conservative)
    local function footprint(cf, size)
        local axes = {{cf.RightVector, size.X / 2}, {cf.UpVector, size.Y / 2}, {cf.LookVector, size.Z / 2}}
        table.sort(axes, function(a, b) return math.abs(a[1].Y) < math.abs(b[1].Y) end)
        local out = {}
        for i = 1, 2 do
            local v = Vector3.new(axes[i][1].X, 0, axes[i][1].Z)
            local m = v.Magnitude
            if m < 1e-3 then v, m = Vector3.new(1, 0, 0), 1 end
            out[i] = {v.X / m, v.Z / m, axes[i][2]}
        end
        return out
    end
    local function fpBounds(ox, oz, px, pz, fp, extra)
        local a, b = fp[1], fp[2]
        local ea, eb = a[3] + extra, b[3] + extra
        local ax = math.abs(a[1]) * ea + math.abs(b[1]) * eb
        local az = math.abs(a[2]) * ea + math.abs(b[2]) * eb
        return math.max(0, math.floor((px - ax - ox) / C)), math.min(G - 1, math.floor((px + ax - ox) / C)),
               math.max(0, math.floor((pz - az - oz) / C)), math.min(G - 1, math.floor((pz + az - oz) / C)), ea, eb
    end
    -- exact distance from every cell centre (within `reach`) to a box footprint; keeps the minimum per cell
    local function stampBox(clr, ox, oz, px, pz, fp, reach)
        local a, b = fp[1], fp[2]
        local ea, eb = a[3], b[3]
        local gx0, gx1, gz0, gz1 = fpBounds(ox, oz, px, pz, fp, reach)
        if gx0 > gx1 or gz0 > gz1 then return 1 end
        for gz = gz0, gz1 do
            local dz = oz + (gz + 0.5) * C - pz
            local row = gz * G + 1
            for gx = gx0, gx1 do
                local dx = ox + (gx + 0.5) * C - px
                local qa = math.abs(dx * a[1] + dz * a[2]) - ea
                local qb = math.abs(dx * b[1] + dz * b[2]) - eb
                if qa < 0 then qa = 0 end
                if qb < 0 then qb = 0 end
                local d = math.sqrt(qa * qa + qb * qb)
                local i = row + gx
                if d < clr[i] then clr[i] = d end
            end
        end
        return (gx1 - gx0 + 1) * (gz1 - gz0 + 1)
    end

    local function buildGrid(center, hw)
        local t0 = tick()
        local map = workspace:FindFirstChild("Map")
        local waterY = waterLevel(map)
        local ox, oz = center.X - R, center.Z - R
        local N2 = G * G
        local INF = 1e6
        local reach = hw + 110          -- distances beyond this only matter as "open water"
        local clr = table.create(N2, INF)  -- studs to the nearest obstacle (exact for boxes)
        local raw = table.create(N2, 0)    -- mesh cells hit by down-rays (distance added after the loop)
        local work = 0
        local function step(n) work += n; if work > 6000 then work = 0; task.wait() end end
        local rocks, land, rayCells = 0, 0, 0
        local sc = map and map:FindFirstChild("SeaScenery")
        if sc then
            for _, d in sc:GetDescendants() do
                if d:IsA("BasePart") and d.Transparency < 0.9 then
                    local px, pz = d.Position.X, d.Position.Z
                    if math.abs(px - center.X) < R + 300 and math.abs(pz - center.Z) < R + 300 then
                        local cf, sz = d.CFrame, d.Size
                        local vy = math.abs(cf.RightVector.Y) * sz.X / 2 + math.abs(cf.UpVector.Y) * sz.Y / 2 + math.abs(cf.LookVector.Y) * sz.Z / 2
                        if d.Position.Y + vy > waterY - 2 and d.Position.Y - vy < waterY + 60 then
                            rocks += 1
                            step(stampBox(clr, ox, oz, px, pz, footprint(cf, sz), reach))
                        end
                    end
                end
                step(1)
            end
        end
        if map then
            local op = OverlapParams.new()
            op.FilterType = Enum.RaycastFilterType.Include
            op.FilterDescendantsInstances = {map}
            local found = {}
            pcall(function() found = workspace:GetPartBoundsInBox(CFrame.new(center.X, waterY + 3, center.Z), Vector3.new(2 * R, 5, 2 * R), op) end)
            local rp = RaycastParams.new()
            rp.FilterType = Enum.RaycastFilterType.Include
            for _, p in found do
                if not (sc and p:IsDescendantOf(sc)) and p.CanCollide and p.Transparency < 0.9 and not skipName(p) then
                    land += 1
                    local cf, sz = p.CFrame, p.Size
                    local fp = footprint(cf, sz)
                    local px, pz = p.Position.X, p.Position.Z
                    local vert = math.max(math.abs(cf.RightVector.Y), math.abs(cf.UpVector.Y), math.abs(cf.LookVector.Y))
                    local isBox = p:IsA("Part") and p.Shape == Enum.PartType.Block and vert > 0.95
                    local gx0, gx1, gz0, gz1 = fpBounds(ox, oz, px, pz, fp, 0)
                    local cells = math.max(0, gx1 - gx0 + 1) * math.max(0, gz1 - gz0 + 1)
                    if isBox or cells > 8000 then
                        step(stampBox(clr, ox, oz, px, pz, fp, reach))
                    elseif cells > 0 then
                        -- exact shape: one down-ray per cell against this part only
                        rp.FilterDescendantsInstances = {p}
                        for gz = gz0, gz1 do
                            local cz = oz + (gz + 0.5) * C
                            for gx = gx0, gx1 do
                                local i = gz * G + gx + 1
                                if raw[i] == 0 then
                                    local cx = ox + (gx + 0.5) * C
                                    if workspace:Raycast(Vector3.new(cx, waterY + 400, cz), Vector3.new(0, -402, 0), rp) then
                                        raw[i] = 1; rayCells += 1
                                    end
                                end
                            end
                            step((gx1 - gx0 + 1) * 3)
                        end
                    end
                end
                step(2)
            end
        end
        -- mesh cells: chamfer 3-4 distance transform (units of C/3), minus half a cell (the surface can be anywhere
        -- inside the hit cell), merged into the exact box distances
        local dist = table.create(N2, INF)
        for i = 1, N2 do if raw[i] == 1 then dist[i] = 0 end end
        if rayCells > 0 then
            for gz = 0, G - 1 do
                local row = gz * G + 1
                for gx = 0, G - 1 do
                    local i = row + gx
                    local d = dist[i]
                    if d > 0 then
                        if gx > 0 then d = math.min(d, dist[i - 1] + 3) end
                        if gz > 0 then
                            local u = i - G
                            d = math.min(d, dist[u] + 3)
                            if gx > 0 then d = math.min(d, dist[u - 1] + 4) end
                            if gx < G - 1 then d = math.min(d, dist[u + 1] + 4) end
                        end
                        dist[i] = d
                    end
                end
                step(G)
            end
            for gz = G - 1, 0, -1 do
                local row = gz * G + 1
                for gx = G - 1, 0, -1 do
                    local i = row + gx
                    local d = dist[i]
                    if d > 0 then
                        if gx < G - 1 then d = math.min(d, dist[i + 1] + 3) end
                        if gz < G - 1 then
                            local dn = i + G
                            d = math.min(d, dist[dn] + 3)
                            if gx > 0 then d = math.min(d, dist[dn - 1] + 4) end
                            if gx < G - 1 then d = math.min(d, dist[dn + 1] + 4) end
                        end
                        dist[i] = d
                    end
                end
                step(G)
            end
            for i = 1, N2 do
                if dist[i] < INF then
                    local d = math.max(0, dist[i] * C / 3 - C * 0.5)
                    if d < clr[i] then clr[i] = d end
                end
            end
        end  -- rayCells > 0
        -- cost: 0 = blocked (hull would touch), 1 = open water, up to 3.5 close to obstacles
        local cost = table.create(N2, 1)
        local blocked = 0
        for i = 1, N2 do
            local c = clr[i]
            if c <= hw + 4 then  -- half the hull width (already +4 slack) + 4 studs hard margin
                cost[i] = 0; blocked += 1
            else
                local k = (hw + 100 - c) / 100
                if k > 0 then cost[i] = 1 + 2.5 * k end
            end
            if i % 8000 == 0 then task.wait() end
        end
        return {ox = ox, oz = oz, cost = cost, center = center, hw = hw, at = tick(), waterY = waterY,
            rocks = rocks, land = land, rayCells = rayCells, blockedPct = blocked / N2 * 100, secs = tick() - t0}
    end

    local function lineFree(grid, a, b)
        local d = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
        local n = math.max(1, math.ceil(d.Magnitude / (C * 0.5)))
        local cost = grid.cost
        for s = 1, n do
            local px, pz = a.X + d.X * (s / n), a.Z + d.Z * (s / n)
            local gx, gz = math.floor((px - grid.ox) / C), math.floor((pz - grid.oz) / C)
            if gx >= 0 and gz >= 0 and gx < G and gz < G and cost[gz * G + gx + 1] == 0 then return false end
        end
        return true
    end
    PL.lineFree = lineFree
    -- highest cell cost on a straight line (math.huge if it crosses a blocked cell)
    local function lineMaxCost(grid, a, b)
        local d = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
        local n = math.max(1, math.ceil(d.Magnitude / (C * 0.5)))
        local cost, m = grid.cost, 0
        for s = 0, n do
            local px, pz = a.X + d.X * (s / n), a.Z + d.Z * (s / n)
            local gx, gz = math.floor((px - grid.ox) / C), math.floor((pz - grid.oz) / C)
            if gx >= 0 and gz >= 0 and gx < G and gz < G then
                local c = cost[gz * G + gx + 1]
                if c == 0 then return math.huge end
                if c > m then m = c end
            end
        end
        return m
    end

    local DX = {1, -1, 0, 0, 1, 1, -1, -1}
    local DZ = {0, 0, 1, -1, 1, -1, 1, -1}
    local DL = {1, 1, 1, 1, SQ2, SQ2, SQ2, SQ2}
    local gS, par, stamp, closed = {}, {}, {}, {}
    local planId = 0
    local function plan(grid, sx, sz, hx, hz, T)
        planId += 1
        local id = planId
        local cost, ox, oz = grid.cost, grid.ox, grid.oz
        local sgx, sgz = math.floor((sx - ox) / C), math.floor((sz - oz) / C)
        if sgx < 1 or sgz < 1 or sgx > G - 2 or sgz > G - 2 then return nil, "outside", 0 end
        local tx, tz = T.X, T.Z
        local tgx, tgz = math.floor((tx - ox) / C), math.floor((tz - oz) / C)
        local goalIn = tgx >= 0 and tgz >= 0 and tgx < G and tgz < G
        local goalI = goalIn and (tgz * G + tgx + 1) or -1
        local W = 1.4
        local heapI, heapF, hn = {}, {}, 0
        local function push(i, f)
            hn += 1
            local k = hn
            while k > 1 do
                local p = k // 2
                if heapF[p] <= f then break end
                heapI[k], heapF[k] = heapI[p], heapF[p]
                k = p
            end
            heapI[k], heapF[k] = i, f
        end
        local function pop()
            local top = heapI[1]
            local li, lf = heapI[hn], heapF[hn]
            hn -= 1
            if hn == 0 then return top end
            local k = 1
            while true do
                local c = k * 2
                if c > hn then break end
                if c < hn and heapF[c + 1] < heapF[c] then c += 1 end
                if heapF[c] >= lf then break end
                heapI[k], heapF[k] = heapI[c], heapF[c]
                k = c
            end
            heapI[k], heapF[k] = li, lf
            return top
        end
        local function hOf(gx, gz)
            local dx, dz = (ox + (gx + 0.5) * C - tx) / C, (oz + (gz + 0.5) * C - tz) / C
            return math.sqrt(dx * dx + dz * dz)
        end
        local si = sgz * G + sgx + 1
        stamp[si], gS[si], par[si] = id, 0, 0
        push(si, W * hOf(sgx, sgz))
        local bestI, bestH = si, hOf(sgx, sgz)
        local exp, found, status = 0, nil, "partial"
        while hn > 0 do
            local i = pop()
            if closed[i] ~= id then
                closed[i] = id
                exp += 1
                local gx, gz = (i - 1) % G, (i - 1) // G
                local h = hOf(gx, gz)
                if h < bestH then bestH, bestI = h, i end
                if i == goalI or h < 2 then found, status = i, "goal"; break end
                if not goalIn and (gx <= 1 or gz <= 1 or gx >= G - 2 or gz >= G - 2) then found, status = i, "edge"; break end
                if exp > 25000 then break end
                if exp % 1000 == 0 then task.wait() end  -- ~8 ms chunks in game (log: 40k cells = 335 ms)
                local g0 = gS[i]
                for k = 1, 8 do
                    local nx, nz = gx + DX[k], gz + DZ[k]
                    if nx >= 0 and nz >= 0 and nx < G and nz < G then
                        local j = nz * G + nx + 1
                        if closed[j] ~= id then
                            local cj = cost[j]
                            local nearStart = math.abs(nx - sgx) <= 3 and math.abs(nz - sgz) <= 3
                            if cj == 0 and nearStart then cj = 4 end  -- boat already inside a rock margin: let it out
                            if cj > 0 and k > 4 and not nearStart then
                                -- no diagonal corner cutting past a blocked cell
                                if cost[gz * G + nx + 1] == 0 or cost[nz * G + gx + 1] == 0 then cj = 0 end
                            end
                            if cj > 0 then
                                local ng = g0 + DL[k] * cj
                                if i == si then
                                    -- first step: turning around costs (a boat cannot reverse its heading on the spot)
                                    local dot = (DX[k] * hx + DZ[k] * hz) / DL[k]
                                    ng += (1 - dot) * 6
                                end
                                if stamp[j] ~= id or ng < gS[j] then
                                    stamp[j], gS[j], par[j] = id, ng, i
                                    push(j, ng + W * hOf(nx, nz))
                                end
                            end
                        end
                    end
                end
            end
        end
        local endI = found or bestI
        local rev = {}
        local i, guard = endI, 0
        while i and i ~= 0 and guard < 30000 do
            local gx, gz = (i - 1) % G, (i - 1) // G
            rev[#rev + 1] = Vector3.new(ox + (gx + 0.5) * C, 0, oz + (gz + 0.5) * C)
            i = par[i]
            guard += 1
        end
        local pts = {}
        for k = #rev, 1, -1 do pts[#pts + 1] = rev[k] end
        if #pts < 2 then return nil, status, exp end
        -- string pulling: keep only the corners the boat really has to turn at. A shortcut is only allowed if it
        -- never gets closer to an obstacle than the A* route did on that stretch (keeps the middle of a passage)
        local function cellCost(p)
            local gx, gz = math.floor((p.X - ox) / C), math.floor((p.Z - oz) / C)
            if gx < 0 or gz < 0 or gx >= G or gz >= G then return 1 end
            local c = cost[gz * G + gx + 1]
            return c == 0 and 4 or c
        end
        local sm = {pts[1]}
        local anchor, k = 1, 2
        local runMax = math.max(cellCost(pts[1]), cellCost(pts[2]))
        while k <= #pts do
            local ok = false
            if k < #pts then
                local nm = math.max(runMax, cellCost(pts[k + 1]))
                if lineMaxCost(grid, pts[anchor], pts[k + 1]) <= nm + 0.05 then ok, runMax = true, nm end
            end
            if ok then
                k += 1
            else
                sm[#sm + 1] = pts[k]; anchor = k
                runMax = math.max(cellCost(pts[k]), k < #pts and cellCost(pts[k + 1]) or 1)
                k += 1
            end
            if k % 200 == 0 then task.wait() end
        end
        return sm, status, exp
    end

    -- called from the input hook every frame: direction to a point on the route ahead of the bow
    PL.steerDir = function(cur, spd, T)
        local P = PL.path
        if not P or tick() - P.at > 1.5 or (Vector3.new(P.T.X - T.X, 0, P.T.Z - T.Z)).Magnitude > 60 then return nil end
        local pts = P.pts
        if #pts < 2 then return nil end
        local c = Vector3.new(cur.X, 0, cur.Z)
        local bestSeg, bestD, bestT = 1, math.huge, 0
        for s = 1, #pts - 1 do
            local a, b = pts[s], pts[s + 1]
            local ab = b - a
            local L2 = ab:Dot(ab)
            local t = L2 > 0 and math.clamp((c - a):Dot(ab) / L2, 0, 1) or 0
            local d = (a + ab * t - c).Magnitude
            if d < bestD then bestSeg, bestD, bestT = s, d, t end
        end
        local function pointAt(L)
            local s = bestSeg
            local p = pts[s] + (pts[s + 1] - pts[s]) * bestT
            local left = L
            while true do
                local nxt = pts[s + 1]
                local seg = (nxt - p).Magnitude
                if seg >= left or s + 1 >= #pts then
                    if seg < 1e-3 then return nxt end
                    return p + (nxt - p).Unit * math.min(left, seg)
                end
                left -= seg
                p = nxt
                s += 1
            end
        end
        local L = math.clamp(spd * 1.6, 150, 450)
        local tp = pointAt(L)
        local g = PL.grid
        while g and L > 60 and not lineFree(g, c, tp) do L *= 0.6; tp = pointAt(L) end
        local d = tp - c
        if d.Magnitude < 1 then return nil end
        return d.Unit, P
    end

    -- point L studs further along the grid route (far guidance for the 500-stud ray route; nil if no fresh route)
    PL.goalPoint = function(cur, T, L)
        local P = PL.path
        if not P or tick() - P.at > 1.5 or (Vector3.new(P.T.X - T.X, 0, P.T.Z - T.Z)).Magnitude > 60 then return nil end
        local pts = P.pts
        if #pts < 2 then return nil end
        local c = Vector3.new(cur.X, 0, cur.Z)
        local bestSeg, bestD, bestT = 1, math.huge, 0
        for s = 1, #pts - 1 do
            local a, b = pts[s], pts[s + 1]
            local ab = b - a
            local L2 = ab:Dot(ab)
            local t = L2 > 0 and math.clamp((c - a):Dot(ab) / L2, 0, 1) or 0
            local d = (a + ab * t - c).Magnitude
            if d < bestD then bestSeg, bestD, bestT = s, d, t end
        end
        local s = bestSeg
        local p = pts[s] + (pts[s + 1] - pts[s]) * bestT
        local left = L
        while true do
            local nxt = pts[s + 1]
            local seg = (nxt - p).Magnitude
            if seg >= left or s + 1 >= #pts then
                if seg < 1e-3 then return nxt end
                return p + (nxt - p).Unit * math.min(left, seg)
            end
            left -= seg
            p = nxt
            s += 1
        end
    end
    trackThread(task.spawn(function()
        while not X.Killed do
            task.wait(0.2)
            local req = PL.req
            if req and tick() - req.at < 1 then
                local b = myBoat()
                local eng = b and (b:FindFirstChild("Engine") or b.PrimaryPart)
                if eng then
                    local cur = eng.Position
                    local hw = 20
                    pcall(function() local e = b:GetExtentsSize(); hw = math.clamp(math.min(e.X, e.Z) / 2 + 4, 10, 40) end)
                    local g = PL.grid
                    local off = g and Vector3.new(cur.X - g.center.X, 0, cur.Z - g.center.Z).Magnitude or math.huge
                    if not PL.building and (not g or off > 900 or tick() - g.at > 10 or math.abs(g.hw - hw) > 4) then
                        PL.building = true
                        local c0 = Vector3.new(cur.X, 0, cur.Z)
                        task.spawn(function()
                            local ok, ng = pcall(buildGrid, c0, hw)
                            PL.building = false
                            if ok and ng then
                                PL.grid = ng
                                dbg("sail", string.format("GRID built: rocks=%d land parts=%d exact-shape cells=%d blocked=%.1f%% hull half-width=%.0f (%.1fs)",
                                    ng.rocks, ng.land, ng.rayCells, ng.blockedPct, ng.hw, ng.secs), true)
                            else
                                dbg("sail", "GRID build failed: " .. tostring(ng), true)
                            end
                        end)
                    end
                    g = PL.grid
                    if g then
                        local look = eng.CFrame.LookVector
                        local fl = Vector3.new(look.X, 0, look.Z)
                        fl = fl.Magnitude > 0.01 and fl.Unit or Vector3.new(0, 0, -1)
                        local t0 = os.clock()
                        local ok, pts, status, exp = pcall(plan, g, cur.X, cur.Z, fl.X, fl.Z, req.T)
                        local ms = (os.clock() - t0) * 1000
                        if ok and pts then
                            PL.path = {pts = pts, T = req.T, at = tick(), status = status, exp = exp, ms = ms}
                        elseif not ok then
                            dbg("sail", "PLAN error: " .. tostring(pts), true)
                        end
                        if (PL.logAt or 0) + 2 < tick() then
                            PL.logAt = tick()
                            local len = 0
                            if ok and pts then for k = 2, #pts do len += (pts[k] - pts[k - 1]).Magnitude end end
                            dbg("sail", string.format("PLAN %s: %d corners, %.0f studs, %d cells searched, %.0f ms",
                                tostring(ok and status or "error"), ok and pts and #pts or 0, len, ok and exp or 0, ms), true)
                        end
                    end
                end
            end
        end
    end))
end

local function hookInputModule()
    if BoatHack.inputHooked then return end
    local ok, InputMod = pcall(function()
        return require(RS:WaitForChild("Controllers",5):WaitForChild("BoatController",5):WaitForChild("Input",5))
    end)
    if not ok or not InputMod then
        dbg("boat","INPUT HOOK FAILED: " .. tostring(InputMod), true)
        return false
    end
    dbg("boat","Input module acquired: " .. type(InputMod), true)
    -- IDEMPOTENT HOOK: use getgenv flag to find REAL original across re-executes
    if getgenv().xSern_realOrigSample then
        -- real original already captured in a previous execute, restore it
        InputMod.sample = getgenv().xSern_realOrigSample
        InputMod.sampleAxes = getgenv().xSern_realOrigSampleAxes
    else
        -- first time ever: whatever's in InputMod.sample IS the real original
        getgenv().xSern_realOrigSample = InputMod.sample
        getgenv().xSern_realOrigSampleAxes = InputMod.sampleAxes
    end
    BoatHack._origSample = getgenv().xSern_realOrigSample
    BoatHack._origSampleAxes = getgenv().xSern_realOrigSampleAxes
    -- Update 31 Input.lua: sample() = {throttle=Sim.encodeAxis(t), steer=Sim.encodeAxis(s), boost=isBoostHeld()}
    -- and Driving.produce calls Input.sample() through the module table. We override ONLY sampleAxes()
    -- (decoded -1..1) so the game's own encodeAxis keeps the wire format correct. sample() stays original.
    local function computeAxes()
        local throttle, steer = 127, 0
        if (X._reverseUntil or 0) > tick() then
            -- back straight off a rock (escape phase 1) - but never onto a rock behind the stern
            local RP = BoatHack._rpath
            if RP and RP.rear and RP.rear < 40 then return 0, 0 end
            return -1, 0
        end
        if BoatHack.sailTarget and BoatHack.autoSteer then
            local b = myBoat()
            if b then
                local engine = b:FindFirstChild("Engine") or b.PrimaryPart
                if engine then
                    local cur = engine.Position
                    local look = engine.CFrame.LookVector
                    -- TIKI EXIT: als nog in sluis → stuur naar tiki waypoint ipv sea target
                    local effTargetVec = BoatHack.sailTarget
                    local inTiki = false  -- explicit flag: only the recorded sluice path skips the obstacle route
                    if getgenv().xSern_tikiExit and getgenv().xSern_tikiExit.getActiveWaypoint then
                        local wp = getgenv().xSern_tikiExit.getActiveWaypoint(cur)
                        if wp then effTargetVec = wp; inTiki = true end
                    end
                    -- STUCK ESCAPE phase 2: drive to the open-water point picked by the escape scan
                    if X._escapePoint and (X._escapeUntil or 0) > tick() then effTargetVec = X._escapePoint end
                    -- EDGE GUARD v6.9: the target is clamped INTO the safe box (edge margin + 300 studs) instead of
                    -- swapping it for the map centre. The old version (log 21:07) fought the danger target at the edge
                    -- and, because the swapped target looked like a sluice waypoint, steered with NO obstacle avoidance
                    -- straight into a rock. Now the route (rocks, islands) always stays on.
                    if not inTiki then
                        local m = (S.EdgeMargin or 2500) + 300
                        local cx = math.clamp(effTargetVec.X, WorldBounds.minX + m, WorldBounds.maxX - m)
                        local cz = math.clamp(effTargetVec.Z, WorldBounds.minZ + m, WorldBounds.maxZ - m)
                        if cx ~= effTargetVec.X or cz ~= effTargetVec.Z then
                            effTargetVec = Vector3.new(cx, effTargetVec.Y, cz)
                            if (X._edgeLog or 0) + 3 < tick() then X._edgeLog = tick(); dbg("sail", string.format("EDGE GUARD: target clamped inside the safe box -> %.0f,%.0f", cx, cz), true) end
                        end
                    end
                    -- BASELINE: direct steer toward target via cross product (works for any angle)
                    local toTgt = Vector3.new(effTargetVec.X - cur.X, 0, effTargetVec.Z - cur.Z)
                    local toTgtUnit = toTgt.Magnitude > 0 and toTgt.Unit or Vector3.new(0,0,-1)
                    local baseCross = look.X * toTgtUnit.Z - look.Z * toTgtUnit.X
                    local baseDot = look.X * toTgtUnit.X + look.Z * toTgtUnit.Z
                    local baseAngErr = math.atan2(baseCross, baseDot)
                    -- OBSTACLE AVOIDANCE: 7 rays ±60°, detect and deflect only
                    -- v6.4 OBSTACLE SCAN — only real, solid, above-water geometry counts:
                    --  * horizontal rays (flattened heading) at 3 heights above the waterline, so bow pitch can't aim at the sea floor
                    --  * Include-filter = workspace.Map + Terrain only (no boats, players, NPCs, sea beasts, collider zones)
                    --  * a hit counts only if: CanCollide, Transparency < 0.9, hit point above water+2, surface normal not "floor-like"
                    --  * side choice is sticky for 2s (no left/right flip-flop), and it only overrides when the path AHEAD is blocked
                    local function obstScan()
                        local flat = Vector3.new(look.X, 0, look.Z)
                        if flat.Magnitude < 0.01 then return 0, false end
                        flat = flat.Unit
                        local rp = RaycastParams.new()
                        rp.FilterType = Enum.RaycastFilterType.Include
                        local inc = {workspace.Terrain}
                        local map = workspace:FindFirstChild("Map")
                        if map then inc[2] = map end
                        rp.FilterDescendantsInstances = inc
                        rp.IgnoreWater = true
                        local waterY = cur.Y
                        local wb = map and map:FindFirstChild("WaterBase-Plane")
                        if wb then waterY = wb.Position.Y + wb.Size.Y / 2 end
                        -- VERIFIED (workspace_tree): sea rocks live in Map.SeaScenery (SeaFormationRocks is filled at runtime
                        -- by RockGenerator). Boat sim uses its own colliders, so scenery counts even if CanCollide=false.
                        local scenery = map and map:FindFirstChild("SeaScenery")
                        local function solidHit(h, minY)
                            if not h or not h.Instance then return false end
                            local inst = h.Instance
                            if inst:IsA("BasePart") then
                                local isScenery = scenery and inst:IsDescendantOf(scenery)
                                if inst.Transparency >= 0.9 then return false end
                                if not inst.CanCollide and not isScenery then return false end
                                local nm = inst.Name:lower()
                                if nm:find("water") or nm:find("ocean") or nm:find("collider") or nm:find("zone") then return false end
                            end
                            if h.Position.Y < waterY + (minY or 2) then return false end
                            if h.Normal.Y > 0.8 then return false end  -- a floor/beach top, not a wall in front of us
                            return true
                        end
                        -- hull width: rays from port, centre and starboard so rocks beside the centre line are seen
                        local hw = 20
                        pcall(function() local e = b:GetExtentsSize(); hw = math.clamp(math.min(e.X, e.Z) / 2 + 8, 12, 45) end)
                        local function clearance(dir, len)
                            local best = len
                            local perp = Vector3.new(-dir.Z, 0, dir.X)
                            for _, off in ipairs({-hw, 0, hw}) do
                            for _, hgt in ipairs({1.5, 4, 12, 25}) do  -- 1.5 = low rocks just above the surface
                                local origin = Vector3.new(cur.X, waterY + hgt, cur.Z) + perp * off
                                local h = workspace:Raycast(origin, dir * len, rp)
                                if solidHit(h, hgt < 2 and 0.5 or 2) then best = math.min(best, (h.Position - origin).Magnitude) end
                            end
                            end
                            return best
                        end
                        local function rot(deg)
                            local r = math.rad(deg); local c, s2 = math.cos(r), math.sin(r)
                            return Vector3.new(flat.X * c - flat.Z * s2, 0, flat.X * s2 + flat.Z * c)
                        end
                        -- look-ahead scales with speed: react ~6 s before contact, never under 250 studs
                        local spd = 0
                        pcall(function() local v = engine.AssemblyLinearVelocity; spd = Vector3.new(v.X, 0, v.Z).Magnitude end)
                        local BLOCK = math.clamp(spd * 6, 250, 600)
                        local LEN = BLOCK + 150
                        local ahead = math.min(clearance(flat, LEN), clearance(rot(-8), LEN), clearance(rot(8), LEN))
                        BoatHack._ahead, BoatHack._block = ahead, BLOCK
                        if ahead >= BLOCK then BoatHack._avoidSide = nil; return 0, false end
                        -- sticky side
                        if BoatHack._avoidSide and tick() - BoatHack._avoidAt < 2 then
                            return BoatHack._avoidSide * math.rad(80), true
                        end
                        local left, right = 0, 0
                        for _, d in ipairs({25, 45, 70}) do
                            left = left + clearance(rot(-d), LEN)
                            right = right + clearance(rot(d), LEN)
                        end
                        local side = (left > right) and -1 or 1
                        BoatHack._avoidSide, BoatHack._avoidAt = side, tick()
                        dbg("sail", ("OBSTACLE ahead %.0f studs -> turn %s (L%.0f/R%.0f)"):format(ahead, side < 0 and "left" or "right", left, right), true)
                        return side * math.rad(80), true  -- hard turn (full rudder)
                    end
                    -- ROUTE (v6.10): hull casts + rock boxes (below) feed a turning-circle route: only paths the boat can
                    -- really sail (measured turn rate) and that stay clear for 3 s of travel are ever chosen.
                    -- RAY ROUTE (v6.8): what the boat can see within 500 studs decides where it goes.
                    --  * 72 headings (5°): a box as wide as the hull (+6 studs each side) is shape-cast (Blockcast) along
                    --    each heading at the waterline, so a heading only counts as open if the whole hull fits
                    --  * plus the exact rock boxes from Map.SeaScenery (rocks a cast may not hit) and down-probes for beaches
                    --  * route search inside the 500-stud circle: straight at the goal, one straight leg, or one leg out
                    --    and a second leg to the goal (also shape-cast); cheapest = length + distance left + turning
                    --  * the goal is 500 studs along the grid route (only guidance for islands far away), else the target
                    local function pathScan()
                        local P = BoatHack._rpath or {at = 0, clear = {}, rocks = {}}
                        BoatHack._rpath = P
                        local N, LEN = 72, 500
                        local now = tick()
                        local spd = 0
                        pcall(function() local v = engine.AssemblyLinearVelocity; spd = Vector3.new(v.X, 0, v.Z).Magnitude end)
                        if P.lastPos and now - P.lastT >= 0.25 then
                            P.measSpd = Vector3.new(cur.X - P.lastPos.X, 0, cur.Z - P.lastPos.Z).Magnitude / (now - P.lastT)
                            P.lastPos, P.lastT = cur, now
                        elseif not P.lastPos then
                            P.lastPos, P.lastT = cur, now
                        end
                        spd = math.max(spd, P.measSpd or 0)
                        local flat = Vector3.new(look.X, 0, look.Z)
                        flat = flat.Magnitude > 0.01 and flat.Unit or Vector3.new(0, 0, -1)
                        local function dirOf(i) local a = (i - 1) / N * math.pi * 2; return Vector3.new(math.cos(a), 0, math.sin(a)) end
                        local function idxOf(v) local a = math.atan2(v.Z, v.X); if a < 0 then a += math.pi * 2 end; return math.floor(a / (math.pi * 2) * N + 0.5) % N + 1 end
                        local function angBetween(u, v) return math.acos(math.clamp(u:Dot(v), -1, 1)) end
                        local map = workspace:FindFirstChild("Map")
                        local wb = map and map:FindFirstChild("WaterBase-Plane")
                        local waterY = wb and (wb.Position.Y + wb.Size.Y / 2) or X.seaY()
                        local scenery = map and map:FindFirstChild("SeaScenery")
                        local hullHalf, halfLen = 16, 40
                        pcall(function() local e = b:GetExtentsSize(); hullHalf = math.clamp(math.min(e.X, e.Z) / 2, 8, 35); halfLen = math.clamp(math.max(e.X, e.Z) / 2, 20, 90) end)
                        local hw = hullHalf + 6
                        local rp = RaycastParams.new()
                        rp.FilterType = Enum.RaycastFilterType.Include
                        rp.FilterDescendantsInstances = map and {workspace.Terrain, map} or {workspace.Terrain}
                        rp.IgnoreWater = true
                        local function obstacle(h)
                            local inst = h and h.Instance
                            if not inst then return false end
                            local nm = inst.Name:lower()
                            if nm:find("water") or nm:find("ocean") or nm:find("collider") or nm:find("zone") then return false end
                            if inst:IsA("BasePart") then
                                if inst.Transparency >= 0.9 then return false end
                                if not inst.CanCollide and not (scenery and inst:IsDescendantOf(scenery)) then return false end
                            end
                            return true
                        end
                        -- rock boxes within reach (refreshed every 0.5 s): footprint = the two most horizontal axes
                        if now - (P.rocksAt or 0) > 0.5 then
                            P.rocksAt = now
                            local list = {}
                            if scenery then
                                for _, d in scenery:GetDescendants() do
                                    if d:IsA("BasePart") and d.Transparency < 0.9 then
                                        local cf, sz = d.CFrame, d.Size
                                        local ax = {{cf.RightVector, sz.X / 2}, {cf.UpVector, sz.Y / 2}, {cf.LookVector, sz.Z / 2}}
                                        local vy = math.abs(ax[1][1].Y) * ax[1][2] + math.abs(ax[2][1].Y) * ax[2][2] + math.abs(ax[3][1].Y) * ax[3][2]
                                        local r = sz.Magnitude / 2
                                        local fd = Vector3.new(d.Position.X - cur.X, 0, d.Position.Z - cur.Z).Magnitude
                                        if d.Position.Y + vy > waterY - 2 and d.Position.Y - vy < waterY + 60 and fd - r < 2 * LEN + 100 then
                                            table.sort(ax, function(p1, p2) return math.abs(p1[1].Y) < math.abs(p2[1].Y) end)
                                            local f = {x = d.Position.X, z = d.Position.Z, r = r}
                                            for k = 1, 2 do
                                                local v = Vector3.new(ax[k][1].X, 0, ax[k][1].Z)
                                                local m = v.Magnitude
                                                if m < 1e-3 then v, m = Vector3.new(1, 0, 0), 1 end
                                                f["a" .. k .. "x"], f["a" .. k .. "z"], f["e" .. k] = v.X / m, v.Z / m, ax[k][2]
                                            end
                                            list[#list + 1] = f
                                        end
                                    end
                                end
                            end
                            P.rocks = list
                        end
                        -- STREAM AHEAD (v6.14): with StreamingEnabled, rocks only exist on the client once they are
                        -- streamed in. Log 22:19:07-11: rocks=0 and a clear 500-stud scan, then the rock appeared
                        -- 20 studs off the bow at 154 studs/s - it simply was not loaded yet. So we ask the server to stream
                        -- the water ahead (bow direction and goal direction, 600-1500 studs) every 0.5 s.
                        if workspace.StreamingEnabled and now - (P.streamAt or 0) > 0.5 and not P.streaming then
                            P.streamAt, P.streaming = now, true
                            local pts = {}
                            for _, d in {600, 1000, 1500} do pts[#pts + 1] = Vector3.new(cur.X + flat.X * d, waterY, cur.Z + flat.Z * d) end
                            local tg = Vector3.new(effTargetVec.X - cur.X, 0, effTargetVec.Z - cur.Z)
                            if tg.Magnitude > 1 then
                                tg = tg.Unit
                                for _, d in {700, 1200} do pts[#pts + 1] = Vector3.new(cur.X + tg.X * d, waterY, cur.Z + tg.Z * d) end
                            end
                            task.spawn(function()
                                for _, sp in pts do pcall(function() LP:RequestStreamAroundAsync(sp, 2) end) end
                                P.streaming = false
                            end)
                        end
                        -- distance along a leg to the first rock box (box inflated by hw); 2D slab test, pure arithmetic
                        local function rockDist(o, dir, len)
                            local best = len
                            for _, rk in P.rocks do
                                local ox, oz = rk.x - o.X, rk.z - o.Z
                                local along = ox * dir.X + oz * dir.Z
                                if along > -rk.r - hw and along - rk.r - hw < best and math.abs(ox * dir.Z - oz * dir.X) < rk.r + hw then
                                    local tmin, tmax, hit = 0, best, true
                                    for k = 1, 2 do
                                        local axx, azz, e = rk["a" .. k .. "x"], rk["a" .. k .. "z"], rk["e" .. k] + hw
                                        local o0 = -(ox * axx + oz * azz)
                                        local d0 = dir.X * axx + dir.Z * azz
                                        if math.abs(d0) < 1e-6 then
                                            if math.abs(o0) > e then hit = false break end
                                        else
                                            local t1, t2 = (-e - o0) / d0, (e - o0) / d0
                                            if t1 > t2 then t1, t2 = t2, t1 end
                                            if t1 > tmin then tmin = t1 end
                                            if t2 < tmax then tmax = t2 end
                                            if tmin > tmax then hit = false break end
                                        end
                                    end
                                    if hit then best = tmin end
                                end
                            end
                            return best
                        end
                        local boxSize = Vector3.new(hw * 2, 13, 4)
                        -- free distance from o along dir (hull box cast + rock boxes + beach probes every `probe` studs)
                        local function cast(o, dir, len, probe)
                            local best = len
                            local start = Vector3.new(o.X, waterY + 7.5, o.Z)
                            local travelled = 0
                            for _ = 1, 4 do
                                local s0 = start + dir * travelled
                                local h = workspace:Blockcast(CFrame.lookAt(s0, s0 + dir), boxSize, dir * (len - travelled), rp)
                                if not h then break end
                                if obstacle(h) then best = travelled + h.Distance break end
                                travelled += h.Distance + 3   -- water / zone / invisible part: look past it
                                if travelled >= len then break end
                            end
                            best = math.min(best, rockDist(o, dir, best))
                            for d = 30, best, probe do
                                local pr = Vector3.new(o.X + dir.X * d, waterY + 150, o.Z + dir.Z * d)
                                local h = workspace:Raycast(pr, Vector3.new(0, -153, 0), rp)
                                if h and obstacle(h) then best = math.min(best, math.max(d - 20, 0)) break end
                            end
                            return best
                        end
                        -- BOAT MODEL (measured live): heading, yaw rate, course over ground (drift) and turn response.
                        -- The route only uses turns the boat can really make (log 21:16:22: a -21° turn 266 studs before
                        -- a rock at 150 studs/s was not possible -> hit). Rudder delay and drift are simulated as well:
                        -- the Monte Carlo test showed a 0.4 s rudder delay + drift alone caused contact in 7-37 % of runs
                        -- when the route assumed an instant turn.
                        local yaw = math.atan2(flat.Z, flat.X)
                        local function wrapA(a) return (a + math.pi) % (2 * math.pi) - math.pi end
                        if P.kBoat ~= b.Name then P.kBoat, P.kTurn, P.kappa, P.kSamples = b.Name, nil, nil, 0 end
                        local mem = getgenv().xSern_turnK2 and getgenv().xSern_turnK2[b.Name]
                        if not P.kTurn and mem then P.kTurn, P.kappa, P.kSamples = mem.k, mem.kappa, 20 end
                        do
                            local dtY = now - (P.lastYawT or now)
                            if P.lastYaw and dtY > 0.005 and dtY < 0.5 then
                                local rr = wrapA(yaw - P.lastYaw) / dtY
                                P.yawRate = P.yawRate and (P.yawRate * 0.6 + rr * 0.4) or rr
                            end
                            P.lastYaw, P.lastYawT = yaw, now
                            -- course over ground from position (the hull can slide sideways in turns)
                            if not P.cPos or now - P.cT >= 0.15 then
                                if P.cPos then
                                    local dx, dz = cur.X - P.cPos.X, cur.Z - P.cPos.Z
                                    if dx * dx + dz * dz > 9 then P.course = math.atan2(dz, dx) end
                                    -- signed speed along the heading (negative = going backwards)
                                    P.vSigned = (dx * flat.X + dz * flat.Z) / math.max(now - P.cT, 0.01)
                                end
                                P.cPos, P.cT = cur, now
                            end
                            -- turn-rate calibration only from FULL input held >= 0.6 s: then the game's helm is at its cap,
                            -- so this is the real maximum turn rate (the helm is an integrator, see HELM SERVO below)
                            if P.lastU ~= nil and P.lastU ~= (P.steadyS or 99) then P.steadyS, P.steadySince = P.lastU, now end
                            if P.steadySince and now - P.steadySince > 0.6 and math.abs(P.steadyS) >= 0.99 and spd > 40 and P.yawRate then
                                local k = P.yawRate / P.steadyS
                                if math.abs(k) < 4 then
                                    P.kTurn = P.kTurn and (P.kTurn * 0.9 + k * 0.1) or k
                                    local kap = k / spd
                                    P.kappa = P.kappa and (P.kappa * 0.9 + kap * 0.1) or kap
                                    P.kSamples = (P.kSamples or 0) + 1
                                    if P.kSamples >= 20 then
                                        getgenv().xSern_turnK2 = getgenv().xSern_turnK2 or {}
                                        getgenv().xSern_turnK2[b.Name] = {k = P.kTurn, kappa = P.kappa}
                                    end
                                end
                            end
                        end
                        local calibrated = (P.kSamples or 0) >= 20 and P.kTurn and math.abs(P.kTurn) >= 0.1
                        local kT = calibrated and P.kTurn or 0.45                  -- uncalibrated: 26°/s, sign +
                        local kap = calibrated and P.kappa or (0.45 / 150)
                        local turnSign = kT >= 0 and 1 or -1
                        local vNow = math.max(spd, 40)
                        -- planning rate: the lower of "fixed rate" and "fixed turning circle" models, minus 15 %
                        local rateMax = math.clamp(math.min(math.abs(kT), math.abs(kap) * vNow) * 0.85, 0.08, 2.5)
                        -- helm ramp time (measured: full input from ~straight until 63 % of the max turn rate), +20 % margin
                        if P.rampT0 and P.yawRate and P.lastU and math.abs(P.lastU) >= 0.99 then
                            local wNow = P.yawRate * turnSign * P.lastU
                            if wNow >= 0.63 * rateMax / 0.85 then
                                local tm = now - P.rampT0
                                if tm > 0.03 and tm < 2 then P.tauEst = P.tauEst and (P.tauEst * 0.8 + tm * 0.2) or tm end
                                P.rampT0 = nil
                            end
                        end
                        local TAU = math.clamp((P.tauEst or 0.4) * 1.2, 0.15, 1.5)
                        local TAUD = 0.3   -- drift time constant used for prediction
                        if (P.kLogAt or 0) + 15 < now and calibrated then
                            P.kLogAt = now
                            dbg("sail", string.format("TURN RATE measured: full rudder = %.0f°/s (sign %+d, %d samples) -> turning circle %.0f studs at %.0f studs/s",
                                math.deg(math.abs(kT)), turnSign, P.kSamples, spd / math.max(math.abs(kT), 0.05), spd), true)
                        end
                        -- SCAN (72 hull casts) + LOCAL ROCK FIELD + ROUTE every 0.12 s; the chosen rudder is held in between
                        if now - P.at > 0.12 or P.steerS == nil then
                            P.at = now
                            P.clearRaw = P.clearRaw or {}
                            for i = 1, N do
                                local cr = cast(cur, dirOf(i), LEN, 50)
                                P.clearRaw[i] = cr
                                P.clear[i] = math.max(cr - halfLen, 0)
                            end
                            -- local rock distance field: 1100 x 1100 studs, 10-stud cells, exact distance to every rock
                            -- footprint (rebuilt every 0.5 s around the boat)
                            local LC, LG = 10, 110
                            if now - (P.lfAt or 0) > 0.5 or not P.lf then
                                P.lfAt = now
                                local ox, oz = cur.X - LC * LG / 2, cur.Z - LC * LG / 2
                                local CAP = 120
                                local f = table.create(LG * LG, CAP)
                                for _, rk in P.rocks do
                                    local reach = CAP + rk.r
                                    if math.abs(rk.x - cur.X) < LC * LG / 2 + reach and math.abs(rk.z - cur.Z) < LC * LG / 2 + reach then
                                        local ext = math.abs(rk.a1x) * rk.e1 + math.abs(rk.a2x) * rk.e2 + CAP
                                        local ezt = math.abs(rk.a1z) * rk.e1 + math.abs(rk.a2z) * rk.e2 + CAP
                                        local gx0, gx1 = math.max(0, math.floor((rk.x - ext - ox) / LC)), math.min(LG - 1, math.floor((rk.x + ext - ox) / LC))
                                        local gz0, gz1 = math.max(0, math.floor((rk.z - ezt - oz) / LC)), math.min(LG - 1, math.floor((rk.z + ezt - oz) / LC))
                                        for gz = gz0, gz1 do
                                            local dz = oz + (gz + 0.5) * LC - rk.z
                                            local row = gz * LG + 1
                                            for gx = gx0, gx1 do
                                                local dx = ox + (gx + 0.5) * LC - rk.x
                                                local q1 = math.abs(dx * rk.a1x + dz * rk.a1z) - rk.e1
                                                local q2 = math.abs(dx * rk.a2x + dz * rk.a2z) - rk.e2
                                                local d
                                                if q1 <= 0 and q2 <= 0 then d = math.max(q1, q2)
                                                else d = math.sqrt(math.max(q1, 0) ^ 2 + math.max(q2, 0) ^ 2) end
                                                local i = row + gx
                                                if d < f[i] then f[i] = d end
                                            end
                                        end
                                    end
                                end
                                P.lf, P.lfOx, P.lfOz = f, ox, oz
                            end
                            local lf, lox, loz = P.lf, P.lfOx, P.lfOz
                            local function rockGap(x, z)
                                local gx, gz = math.floor((x - lox) / LC), math.floor((z - loz) / LC)
                                if gx < 0 or gz < 0 or gx >= LG or gz >= LG then return 120 end
                                return lf[gz * LG + gx + 1] - LC * 0.71  -- cell centre -> worst case inside the cell
                            end
                            -- free space from the hull casts (islands, terrain, anything casts hit) as a polar map
                            local function castGap(x, z)
                                local dx, dz = x - cur.X, z - cur.Z
                                local r = math.sqrt(dx * dx + dz * dz)
                                if r < 5 then return 120 end
                                local a = math.atan2(dz, dx); if a < 0 then a += math.pi * 2 end
                                local i = math.floor(a / (math.pi * 2) * N + 0.5) % N + 1
                                local m = math.min(P.clearRaw[i], P.clearRaw[(i - 2) % N + 1], P.clearRaw[i % N + 1])
                                if m >= LEN - 1 then return 120 end
                                return m - r
                            end
                            -- goal: 500 studs along the grid route (far islands) or the target itself
                            local goal = effTargetVec
                            if X.planner then
                                X.planner.req = {T = effTargetVec, at = now}
                                local gp = X.planner.goalPoint(cur, effTargetVec, LEN)
                                if gp then goal = gp end
                            end
                            local gx0, gz0 = goal.X, goal.Z
                            -- ROUTE: simulate the paths the boat can really sail - rudder s held for tTurn seconds, then
                            -- straight - for 3.5 s of travel, starting from the boat's CURRENT yaw rate and course, with
                            -- rudder delay and drift. A path counts only if the hull (bow, centre, stern; beam + 12 studs)
                            -- stays clear of every rock and every cast hit along it.
                            local v = math.max(spd, 60)
                            local H = math.clamp(v * 3.5, 220, 480)
                            local STEP = 15
                            local dtS = STEP / v
                            local beam = hullHalf + 12
                            local bow = halfLen * 0.85
                            local prevS = P.steerS or 0
                            local r0 = math.clamp(P.yawRate or 0, -rateMax * 1.5, rateMax * 1.5)
                            local chi0 = P.course or yaw
                            if math.abs(wrapA(chi0 - yaw)) > math.rad(60) then chi0 = yaw end  -- reversing / standing still
                            local best, bestF
                            local longest, longestD
                            local feasible, total = 0, 0
                            local function simulate(s, tTurn)
                                local x, z, psi, chi, r, t, d = cur.X, cur.Z, yaw, chi0, r0, 0, 0
                                local minGap = 120
                                local kr, kd = math.min(1, dtS / TAU), math.min(1, dtS / TAUD)
                                while d < H do
                                    local rT = (t < tTurn) and (turnSign * s * rateMax) or 0
                                    r += (rT - r) * kr
                                    psi += r * dtS
                                    chi += wrapA(psi - chi) * kd
                                    x += math.cos(chi) * STEP; z += math.sin(chi) * STEP; d += STEP; t += dtS
                                    local hx, hz = math.cos(psi) * bow, math.sin(psi) * bow
                                    local g = math.min(rockGap(x, z), rockGap(x + hx, z + hz), rockGap(x - hx, z - hz)) - beam
                                    local cg = math.min(castGap(x, z), castGap(x + hx, z + hz)) - 12
                                    if cg < g then g = cg end
                                    if g < 0 then return x, z, psi, d, minGap end  -- hit at distance d
                                    if g < minGap then minGap = g end
                                end
                                return x, z, psi, nil, minGap
                            end
                            for _, s in {-1, -0.7, -0.45, -0.25, -0.1, 0, 0.1, 0.25, 0.45, 0.7, 1} do
                                for _, tTurn in (s == 0 and {0} or {0.5, 1.2, 2.5, 99}) do
                                    total += 1
                                    local ex, ez, ey, hitD, minGap = simulate(s, tTurn)
                                    if hitD then
                                        if not longestD or hitD > longestD then longestD, longest = hitD, s end
                                    else
                                        feasible += 1
                                        local gdx, gdz = gx0 - ex, gz0 - ez
                                        local gd = math.sqrt(gdx * gdx + gdz * gdz)
                                        local endAng = 0
                                        if gd > 1 then endAng = math.acos(math.clamp((math.cos(ey) * gdx + math.sin(ey) * gdz) / gd, -1, 1)) end
                                        local f = gd + endAng * 70
                                              + math.max(0, 40 - minGap) * 4       -- prefer ~40 studs beyond the margin
                                              + math.abs(s - prevS) * 25            -- no rudder flip-flop
                                              + math.abs(s) * math.min(tTurn, 3) * 5
                                        if not bestF or f < bestF then bestF, best = f, s end
                                    end
                                end
                            end
                            if best then
                                P.steerS, P.boxed, P.brake = best, false, false
                                P.desc = string.format("rudder %+.2f (%d/%d paths clear for %.0f studs)", best, feasible, total, H)
                            else
                                -- no clear path at this speed: the path that gets furthest; coast (slower = tighter turn),
                                -- and only if even that one hits within ~1.5 s of travel: brake
                                P.steerS, P.boxed = longest or 0, true
                                P.brake = (longestD or 0) < v * 1.5
                                P.desc = string.format("NO clear path in %.0f studs -> rudder %+.2f (gets %.0f studs), %s", H, longest or 0, longestD or 0, P.brake and "BRAKING" or "coasting")
                            end
                            P.open, P.need = feasible, H
                            P.goalDist = math.sqrt((gx0 - cur.X) ^ 2 + (gz0 - cur.Z) ^ 2)
                        end
                        local front = P.clear[idxOf(flat)] or LEN
                        -- room behind the stern (going backwards blind put the stern on a rock in the Monte Carlo test)
                        local rear = ((P.clearRaw and P.clearRaw[idxOf(Vector3.new(-flat.X, 0, -flat.Z))]) or LEN) - halfLen
                        P.rear = rear
                        local vS = P.vSigned or spd
                        local s = P.steerS or 0
                        P.lastS = s
                        -- HELM SERVO. VERIFIED (Boats/Sim/Steering.lua step() + Config.lua): for boats without a fixed turn
                        -- radius the helm is an INTEGRATOR - |input| < 0.5 (INPUT_THRESHOLD) = let go (helm decays to
                        -- straight), |input| >= 0.5 = helm moves further at a rate ~ input, capped; yaw rate = helm x
                        -- speed/maxSpeed. So input -0.45 did NOTHING (log 21:50:29-58: steer -58 for 30 s, heading unchanged,
                        -- "turn rate 0°/s"). The route's rudder s is a wanted TURN RATE; full input until the measured yaw
                        -- rate gets there, 0 inside the band. s = +-1 is held as full input (that also calibrates the max).
                        local u
                        if math.abs(s) >= 0.99 then
                            u = s > 0 and 1 or -1
                        else
                            local wantW = s * rateMax
                            local w = (P.yawRate or 0) * turnSign
                            local db = math.max(math.rad(2), rateMax * 0.08)
                            if wantW - w > db then u = 1 elseif wantW - w < -db then u = -1 else u = 0 end
                        end
                        if u ~= 0 and u ~= P.lastU and math.abs((P.yawRate or 0)) < rateMax * 0.3 then P.rampT0 = now end
                        P.lastU = u
                        local ang = u * math.pi / 4  -- computeAxes turns this into steer = u * 127
                        -- full throttle while a clear path exists; coast when none does; brake only right before contact,
                        -- only while still moving forward, and only with room behind
                        local thr = 127
                        if P.boxed then thr = (P.brake and vS > 25 and rear > 40) and -127 or 0 end
                        if front < 25 and not P.revUntil and rear > 60 then P.revUntil = now + 3 end
                        if P.revUntil then
                            if now < P.revUntil and front < 90 and rear > 40 then thr = -127; ang = 0; P.lastS = 0; P.lastU = 0 else P.revUntil = nil end
                        end
                        -- the route only predicts FORWARD motion: going backwards, or boxed in and (almost) standing still,
                        -- the rudder stays straight - turning there swings the stern onto rocks (Monte Carlo runs A54/H58).
                        -- Getting out of a box is the stuck escape's job (it checks the room behind the stern too).
                        if vS < -5 or (P.boxed and vS < 20) then ang = 0; P.lastS = 0; P.lastU = 0 end
                        if (X._pathLog or 0) + 2 < now then
                            X._pathLog = now
                            dbg("sail", string.format("ROUTE %s | goal %.0f studs | front=%.0f spd=%.0f rocks=%d turn=%.0f°/s%s -> thr=%d",
                                tostring(P.desc), P.goalDist or 0, front, spd, #P.rocks, math.deg(rateMax / 0.85), calibrated and "" or " (uncalibrated)", thr), true)
                        end
                        BoatHack._ahead, BoatHack._block = front, P.need
                        return ang, thr
                    end
                    local obstAng, pathThr = 0, nil
                    if not inTiki then obstAng, pathThr = pathScan() end
                    local bestAng = inTiki and baseAngErr or obstAng
                    local to = toTgt
                    if to.Magnitude > 100 then
                        -- PROPER RAYCAST FAN: steer naar bestAng van fanScan (al berekend)
                        -- bestAng is de hoek offset van huidige look die geeft beste clear+alignment
                        -- positief bestAng = naar rechts draaien, negatief = naar links
                        steer = math.clamp(math.floor(bestAng * 4 / math.pi * 127), -127, 127)
                        -- angleErr voor debug log
                        local toEff = Vector3.new(effTargetVec.X - cur.X, 0, effTargetVec.Z - cur.Z)
                        local toEffUnit = toEff.Magnitude > 0 and toEff.Unit or Vector3.new(0,0,-1)
                        local cross = look.X * toEffUnit.Z - look.Z * toEffUnit.X
                        local dot = look.X * toEffUnit.X + look.Z * toEffUnit.Z
                        local angleErr = math.atan2(cross, dot)
                        if pathThr then
                            throttle = pathThr
                            -- reversing off a rock: straight back (no rudder), the scan turns us once there is room
                            if throttle < 0 then steer = 0 end
                        end
                    else
                        throttle = 60
                        steer = 0
                    end
                    -- occasional debug log (every ~2s) so we can verify in game
                    if (X._lastSteerLog or 0) + 2 < tick() then
                        X._lastSteerLog = tick()
                        dbg("sail", string.format("steer=%d thr=%d | look(%.2f,%.2f) to(%.2f,%.2f) ang=%.2f",
                            steer, throttle, look.X, look.Z,
                            (BoatHack.sailTarget.X - cur.X), (BoatHack.sailTarget.Z - cur.Z),
                            math.deg(math.atan2(look.Z * (BoatHack.sailTarget.X - cur.X) - look.X * (BoatHack.sailTarget.Z - cur.Z),
                                                look.X * (BoatHack.sailTarget.X - cur.X) + look.Z * (BoatHack.sailTarget.Z - cur.Z)))), true)
                    end
                end
            end
        elseif F.BoatBoost then
            if UIS:IsKeyDown(Enum.KeyCode.W) then throttle = 127
            elseif UIS:IsKeyDown(Enum.KeyCode.S) then throttle = -127
            else throttle = 0 end
            if UIS:IsKeyDown(Enum.KeyCode.A) then steer = -127
            elseif UIS:IsKeyDown(Enum.KeyCode.D) then steer = 127
            else steer = 0 end
        end
        return math.clamp(throttle / 127, -1, 1), math.clamp(steer / 127, -1, 1)
    end
    InputMod.sampleAxes = function(...)
        if X.Killed or (not F.BoatBoost and not BoatHack.sailTarget) then
            return BoatHack._origSampleAxes(...)
        end
        local ok, t, st = pcall(computeAxes)
        if not ok then return BoatHack._origSampleAxes(...) end
        return t, st
    end
    BoatHack.inputHooked = true
    BoatHack._inputMod = InputMod
    dbg("boat","INPUT HOOK OK — sampleAxes() overridden (U31 encodeAxis path kept)", true)
    return true
end

local function unhookInputModule()
    if not BoatHack.inputHooked or not BoatHack._inputMod then return end
    BoatHack._inputMod.sample = BoatHack._origSample
    BoatHack._inputMod.sampleAxes = BoatHack._origSampleAxes
    BoatHack.inputHooked = false
    dbg("boat","INPUT HOOK removed", true)
end

-- B) MODIFY stats.maxSpeedTo via Boats module interception
local function hookStatsForBoat()
    local ok, BoatsCtrl = pcall(function()
        return require(RS:WaitForChild("Controllers",5):WaitForChild("BoatController",5):WaitForChild("Boats",5))
    end)
    if not ok or not BoatsCtrl then
        dbg("boat","STATS HOOK FAILED: " .. tostring(BoatsCtrl), true)
        return
    end
    -- iterate all tracked boats and force max speed
    local count = 0
    for id, data in pairs(BoatsCtrl.byId or {}) do
        local view = data.view
        local stats = view and view.stats
        if stats then
            if BoatHack.statsHooked[id] == nil then
                BoatHack.statsHooked[id] = stats.maxSpeedTo or 100
            end
            local wanted = S.BoatSpeed or 300
            pcall(function()
                stats.maxSpeedTo = wanted
                stats.maxSpeedFrom = wanted
                stats.rampTicks = 0  -- no ramp up
                stats.rampStart = 0
            end)
            count = count + 1
        end
        -- also check predictor
        if data.predictor and data.predictor.stats then
            pcall(function()
                data.predictor.stats.maxSpeedTo = S.BoatSpeed or 300
                data.predictor.stats.maxSpeedFrom = S.BoatSpeed or 300
                data.predictor.stats.rampTicks = 0
            end)
        end
    end
    if count > 0 then bdbg("stats", "patched " .. count .. " boats @ " .. (S.BoatSpeed or 300)) end
end

-- C) TRUE NOCLIP via CollisionGroup: boat passes through terrain/rocks but char still collides with deck
local PhysicsService = game:GetService("PhysicsService")
pcall(function() PhysicsService:RegisterCollisionGroup("xSernBoat") end)
pcall(function() PhysicsService:RegisterCollisionGroup("xSernPlayer") end)
-- boat won't collide with terrain (Default) but WILL collide with player
pcall(function() PhysicsService:CollisionGroupSetCollidable("xSernBoat", "Default", false) end)
pcall(function() PhysicsService:CollisionGroupSetCollidable("xSernBoat", "xSernPlayer", true) end)
pcall(function() PhysicsService:CollisionGroupSetCollidable("xSernPlayer", "Default", true) end)
-- apply xSernPlayer group to character parts (heartbeat loop)
trackThread(task.spawn(function()
    while not X.Killed do
        task.wait(1)
        if F.BoatNoclip then
            local c = LP.Character
            if c then
                for _, p in c:GetDescendants() do
                    if p:IsA("BasePart") then
                        pcall(function() p.CollisionGroup = "xSernPlayer" end)
                    end
                end
            end
        end
    end
end))
local function noclipBoat(b, enable)
    if not b then return end
    local count = 0
    for _, p in b:GetDescendants() do
        if p:IsA("BasePart") then
            if enable then
                if not BoatHack.noclipConns[p] then
                    -- use CollisionGroup instead of CanCollide (keeps player collision)
                    pcall(function() p.CollisionGroup = "xSernBoat" end)
                    BoatHack.noclipConns[p] = p:GetPropertyChangedSignal("CollisionGroup"):Connect(function()
                        if F.BoatNoclip and p.CollisionGroup ~= "xSernBoat" then
                            pcall(function() p.CollisionGroup = "xSernBoat" end)
                        end
                    end)
                    count = count + 1
                end
            else
                if BoatHack.noclipConns[p] then
                    pcall(function() p.CollisionGroup = "Default" end)
                end
                if BoatHack.noclipConns[p] then
                    pcall(function() BoatHack.noclipConns[p]:Disconnect() end)
                    BoatHack.noclipConns[p] = nil
                end
            end
        end
    end
    if enable and count > 0 then bdbg("noclip", "watchers added on " .. count .. " parts") end
end

-- PERSISTENT BOAT HACKS driver (handles A+B+C each frame)
local boatBoostConn
local function startBoatBoost()
    if boatBoostConn then return end
    hookInputModule()  -- install A once
    boatBoostConn = RunService.Heartbeat:Connect(function()
        if X.Killed then return end
        local b = myBoat()
        if not b then
            if F.BoatBoost or F.BoatNoclip then bdbg("tick","no boat found via myBoat()") end
            return
        end
        -- C) noclip watchers
        -- B) stats patching for speed override
        if F.BoatBoost then hookStatsForBoat() end
        -- deep debug: log boat state every logInterval
        local engine = pickBoatPivot(b)
        if engine then
            local vel = engine.AssemblyLinearVelocity
            local speed = math.sqrt(vel.X*vel.X + vel.Z*vel.Z)
            bdbg("state", string.format("boat @ (%d,%d) speed=%.1f anchored=%s target=%s inputHook=%s",
                math.floor(engine.Position.X), math.floor(engine.Position.Z),
                speed, tostring(engine.Anchored),
                BoatHack.sailTarget and string.format("(%d,%d)", BoatHack.sailTarget.X, BoatHack.sailTarget.Z) or "nil",
                tostring(BoatHack.inputHooked)))
        end
    end)
    trackConn(boatBoostConn)
    dbg("boat","boost loop armed", true)
end
local function stopBoatBoost()
    if boatBoostConn then pcall(function() boatBoostConn:Disconnect() end); boatBoostConn = nil end
    unhookInputModule()
    -- disconnect noclip watchers
    for p, conn in pairs(BoatHack.noclipConns) do
        pcall(function() conn:Disconnect() end)
        if p and p.Parent then pcall(function() p.CollisionGroup = "Default" end) end
    end
    BoatHack.noclipConns = {}
    dbg("boat","boost loop stopped + hooks removed", true)
end

-- AUTO SAIL = HEARTBEAT CFrame LOOP + ANCHOR
-- WHY: TweenService on dynamic parts fails because server Sim overwrites CFrame each tick.
-- WHY anchored: physics can't push, server BoatSnapshot can't win vs our 60Hz direct writes.
-- The Blox Fruits anti-cheat tolerates anchored-and-moved boats for short durations.
-- Player stays seated via native weld tree. Bow +Z faces destination.
-- v6.2: NO boat tween/CFrame anymore — every sail goes through the WASD macro (user requirement,
-- and events only spawn on legit driving). Name kept so existing call sites keep working.
local function tweenBoat(target, _duration)
    target = clampWorld(target)
    if getgenv().xSern_WASDMacro then getgenv().xSern_WASDMacro.setTarget(target) end
    task.wait(1.5)
    return true
end

-- Release boat anchor when all sail modes off
local function releaseBoatAnchor()
    if not X._boatAnchoredByUs then return end
    local b = myBoat()
    if b then
        local engine = pickBoatPivot(b)
        if engine and engine.Parent then
            pcall(function() engine.Anchored = false end)
            dbg("sea","boat anchor RELEASED",true)
        end
    end
    X._boatAnchoredByUs = nil
end

-- keep tpMyBoat name for backward compat, but it now uses tween
local function tpMyBoat(target)
    return tweenBoat(target, 3)  -- fast tween (3s per leg)
end

-- preserve current boat Y (sits on water surface) + lift slightly

-- SAFE LAUNCH POINT per sea - clearly in open water, east of starting dock
local SeaLaunchPoint = {
    Sea1 = Vector3.new(500, 15, 3500),
    Sea2 = Vector3.new(500, 15, 1000),
    Sea3 = Vector3.new(-13500, 15, 3500),  -- east of Tiki, confirmed open water
}

-- REAL SAIL via WASD input - uses executor's native key injection (Wave: keypress/keyrelease)
local _keypress   = rawget(getfenv(), "keypress")   or rawget(_G, "keypress")
local _keyrelease = rawget(getfenv(), "keyrelease") or rawget(_G, "keyrelease")
local function keyCodeToByte(key)
    local m = {[Enum.KeyCode.W]=0x57, [Enum.KeyCode.A]=0x41, [Enum.KeyCode.S]=0x53, [Enum.KeyCode.D]=0x44}
    return m[key] or 0
end
local function sendKey(key, down)
    -- method 1: executor's native (most reliable in Wave/Synapse)
    if _keypress and _keyrelease then
        local byte = keyCodeToByte(key)
        if byte ~= 0 then
            if down then pcall(_keypress, byte) else pcall(_keyrelease, byte) end
            return
        end
    end
    -- method 2: VirtualInputManager fallback
    pcall(function() VIM:SendKeyEvent(down, key, false, game) end)
end

local wasdHeld = {w=false, a=false, s=false, d=false}
local function releaseAllKeys()
    if wasdHeld.w then sendKey(Enum.KeyCode.W, false); wasdHeld.w=false end
    if wasdHeld.a then sendKey(Enum.KeyCode.A, false); wasdHeld.a=false end
    if wasdHeld.s then sendKey(Enum.KeyCode.S, false); wasdHeld.s=false end
    if wasdHeld.d then sendKey(Enum.KeyCode.D, false); wasdHeld.d=false end
end

-- WELD character HRP to boat seat so physics motion locks them together
local function weldCharToBoat()
    local b = myBoat(); if not b then return nil end
    local seat = b:FindFirstChild("VehicleSeat"); if not seat then return nil end
    local _, r, h = getChar()
    if not r or not h then return nil end
    -- position char on seat first
    pcall(function() r.CFrame = seat.CFrame * CFrame.new(0, 2, 0) end)
    task.wait()
    -- create weld
    local weld = Instance.new("WeldConstraint")
    weld.Part0 = seat
    weld.Part1 = r
    weld.Parent = r
    return weld
end
local function unweldChar(weld)
    if weld then pcall(function() weld:Destroy() end) end
end

-- v6.2: WASD only (was: AssemblyLinearVelocity + PivotTo + weld)
local function sailTowards(target, maxDuration)
    if not myBoat() then dbg("sea","sail: no boat", true); return false end
    target = clampWorld(target)
    ensureSeated()
    if getgenv().xSern_WASDMacro then getgenv().xSern_WASDMacro.setTarget(target) end
    local t0 = tick()
    while tick() - t0 < (maxDuration or 20) and not X.Killed and myBoat() do
        if dist(target) < 200 then break end
        task.wait(0.5)
    end
    return true
end

-- LAUNCH BOAT: TP from land/dock to open-water launch point

-- SIT LOCK + BOAT NOCLIP during AutoSeaEvent
local sitLockConn
local function startSitLock()
    if sitLockConn then return end
    local lastReseatAttempt = 0
    local BODY_MOVER_CLASSES = {
        BodyVelocity=true, BodyPosition=true, BodyGyro=true, BodyAngularVelocity=true,
        BodyForce=true, BodyThrust=true, LinearVelocity=true, AngularVelocity=true,
        AlignPosition=true, AlignOrientation=true, VectorForce=true, LineForce=true, Torque=true,
    }
    sitLockConn = RunService.Heartbeat:Connect(function()
        if X.Killed or not (F.AutoSeaEvent or F.AutoLeviathanOnly or F.AutoFrozenDim or F.AutoRetrieveHeart or F.AutoKitsuneIsland or F.AutoPrehistoricIsland) then return end
        if X._sitLockPaused then return end
        if tick() - (X._seaFightAt or 0) < 3 then return end  -- fighting a sea target: stay off the seat
        local b = myBoat(); if not b then return end
        local seat, isReal = findRealSeat(b)
        if not seat then return end
        local _, r, h = getChar()
        if not h or not r or not r.Parent then return end
        -- strip BodyMovers from HRP (fly module leftovers etc) — prevents Stand("BodyMover")
        for _, d in r:GetChildren() do
            if BODY_MOVER_CLASSES[d.ClassName] then
                pcall(function() d:Destroy() end)
            end
        end
        -- clear game's standPending flag so Sit=true isn't auto-reversed
        if getgenv().xSern_LocalSeatConfig then
            getgenv().xSern_LocalSeatConfig.standPending = false
            getgenv().xSern_LocalSeatConfig.pending = nil
        end
        -- NO BOAT NOCLIP here. Boat needs normal collision so char stands on deck.
        -- The separate Boat Noclip toggle (F.BoatNoclip) handles rock-passthrough separately.
        -- NO TELEPORT. If player is kicked, leave them standing. The Input hook keeps
        -- driving the boat as long as Driving.produce is active (already running once begun).
        -- Only force Humanoid.Sit back to true if character is STILL ON BOAT and seat occupied:
        if isReal and seat.Occupant == h and not h.Sit then
            pcall(function() h.Sit = true end)
        end
        -- If char is standing on deck (not in seat), far from seat — one-time teleport back
        if r.Position.Y < seat.Position.Y - 8 and (Vector3.new(r.Position.X,0,r.Position.Z) - Vector3.new(seat.Position.X,0,seat.Position.Z)).Magnitude < 60 then
            -- fell through the deck: put back on seat (one write, then ServerSeat flow)
            pcall(function() r.CFrame = seat.CFrame + Vector3.new(0, 4, 0); r.AssemblyLinearVelocity = Vector3.zero end)
            if tick() - lastReseatAttempt > 2.0 then lastReseatAttempt = tick(); task.spawn(ensureSeated) end
            return
        end
        if isReal and seat.Occupant ~= h and (r.Position - seat.Position).Magnitude < 50 then
            if tick() - lastReseatAttempt > 2.0 then
                lastReseatAttempt = tick()
                pcall(function() seat:Sit(h) end)
            end
        end
    end)
    trackConn(sitLockConn)
end
local function stopSitLock()
    if sitLockConn then pcall(function() sitLockConn:Disconnect() end); sitLockConn = nil end
    -- also cleanup weld
    local _, r = getChar()
    if r then
        local w = r:FindFirstChild("BoatSeatWeld")
        if w then pcall(function() w:Destroy() end) end
    end
end

-- GOD MODE: immortal char + immortal boat
local godConn
local function startGodMode()
    -- DISABLED (v6.6): health/boat-HP writes are client-side only (the server owns both), so it never protected
    -- anything; disabling the Dead state only desynced the client when the server killed us. Kept as a no-op.
    do return end
    if godConn then return end
    godConn = RunService.Heartbeat:Connect(function()
        if not (F.AutoSeaEvent or F.AutoLeviathanOnly or F.AutoFrozenDim or F.AutoRetrieveHeart) then return end
        if X.Killed then return end
        local _, r, h = getChar()
        if h and r and r.Parent then
            pcall(function()
                h.MaxHealth = math.max(h.MaxHealth, 15000)
                h.Health = h.MaxHealth
                h.BreakJointsOnDeath = false
                h.RequiresNeck = false
            end)
            pcall(function() h:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false) end)
            pcall(function() h:SetStateEnabled(Enum.HumanoidStateType.Dead, false) end)
        end
        -- BOAT immortality: restore HP + prevent destruction
        local b = myBoat()
        if b then
            for _, v in b:GetDescendants() do
                if v:IsA("NumberValue") or v:IsA("IntValue") then
                    local nm = v.Name:lower()
                    if nm == "health" or nm == "hp" or nm == "shiphealth" or nm == "hull" then
                        local maxv = v:GetAttribute("Max") or v.Parent:FindFirstChild("MaxHealth")
                        maxv = maxv and (typeof(maxv) == "Instance" and maxv.Value or maxv) or 2500
                        if v.Value < maxv then pcall(function() v.Value = maxv end) end
                    end
                end
                if v:IsA("Humanoid") then
                    pcall(function()
                        v.MaxHealth = math.max(v.MaxHealth, 2500)
                        v.Health = v.MaxHealth
                    end)
                end
            end
        end
    end)
    trackConn(godConn)
end
local function stopGodMode()
    if godConn then pcall(function() godConn:Disconnect() end); godConn = nil end
end

-- RESPAWN handler: when char dies, TP back to boat INSTEAD of re-buying
trackConn(LP.CharacterAdded:Connect(function(c)
    -- all auto-sail modes (Leviathan hunt / Frozen Dimension / Heart too), not only Sea Events
    if not (F.AutoSeaEvent or F.AutoLeviathanOnly or F.AutoFrozenDim or F.AutoRetrieveHeart) then return end
    dbg("sea","char respawned during an auto-sail mode", true)
    local hrp = c:WaitForChild("HumanoidRootPart", 5)
    if not hrp then return end
    task.wait(1)
    -- try to TP back to existing boat first
    local b = myBoat()
    if b then
        local seat = b:FindFirstChild("VehicleSeat")
        if seat then
            dbg("sea","TP character back to existing boat", true)
            pcall(function() hrp.CFrame = seat.CFrame + Vector3.new(0, 4, 0) end)
            task.wait(0.3)
            ensureSeated()
            return
        end
    end
    -- no boat → buy new
    dbg("sea","no boat, triggering re-buy", true)
    X._lastBoat = nil
end))

--==[ FISH PUNCH (sea fish: Shark / Piranha / Terrorshark) ]==--
X.fishPunch = function(target)
    local hum = target:FindFirstChildOfClass("Humanoid"); local tr = target:FindFirstChild("HumanoidRootPart")
    if not hum or not tr or hum.Health <= 0 then return end
    -- hover Y is anchored to the SEA SURFACE, never to the fish: piranhas chase the player upward, and a
    -- fish-relative hover made both climb together (log: depth 16 -> 309 -> 620 -> 1274)
    local function hoverPos() return Vector3.new(tr.Position.X, X.seaY() + (S.SeaHoverHeight or 40), tr.Position.Z) end
    local _, r, h = getChar(); if not r or not h then return end
    local flat = (Vector3.new(r.Position.X, 0, r.Position.Z) - Vector3.new(tr.Position.X, 0, tr.Position.Z)).Magnitude
    if flat > 40 then X._seaHover = nil; tween(hoverPos(), S.TweenSpeed or 170); task.wait(0.1); return end
    stopTween()
    pcall(sethiddenproperty, LP, "SimulationRadius", math.huge)
    -- damage = target-only hit (works from above, like Combat > Slow Punch); the attacker only adds skill keys
    X._fishAtk = X._fishAtk or getgenv().xSern_newAttacker("sea_fish", {allowKey = X.seaKeyAllowed, noM1 = true,
        weapon = function() return F.SeaWeapon or "All" end, m1 = function() return F.SeaM1Weapon or "Melee" end,
        skills = function() return F.SeaUseSkills ~= false end, gap = function() return S.SkillGap or 0.6 end})
    local hitWeapon = (F.SeaWeapon == nil or F.SeaWeapon == "All") and (F.SeaM1Weapon or "Melee") or F.SeaWeapon
    h.PlatformStand = true
    local lock = RunService.Heartbeat:Connect(function(dt)
        local _, r2 = getChar()
        if r2 and tr.Parent and hum.Health > 0 and not X._retreating then
            local hp = hoverPos()
            X._seaHover = hp; X._seaHoverAt = tick(); X._seaFightAt = tick()
            if X.stepToward(r2, hp, X.seaMoveSpeed(), dt, tr.Position) then X._returning = false end
            r2.AssemblyAngularVelocity = Vector3.zero
        end
    end)
    local t0 = tick()
    while hum.Health > 0 and tr.Parent and tick() - t0 < 30 and F.AutoSeaEvent and not X.Killed and not X._retreating do
        -- a fish that left the water (chasing us up) is out of reach of the sea fight: drop it
        if tr.Position.Y > X.seaY() + (S.SeaHoverHeight or 40) + 60 then dbg("sea", "fish left the water, skipping " .. target.Name, true); break end
        equipByTooltip(hitWeapon)
        pcall(X.hitModel, target)
        if F.SeaUseSkills ~= false then pcall(X._fishAtk.hit, tr.Position) end
        task.wait(S.FishPunchDelay or 0.025)
    end
    lock:Disconnect()
    if h.Parent then h.PlatformStand = false end
    X.probe("seafight", "%s done hp=%s depth=%.0f (%.1fs)", target.Name, tostring(hum.Health), tr.Position.Y - X.seaY(), tick() - t0)
end

--==[ CREW PUNCH (ghost / pirate ship crew) ]==--
-- Separate from Fish Punch: crew stand on a ship deck, so we hover a short, own height above THEM
-- (S.CrewHoverHeight, still clamped above the sea surface), own attacker, own delay.
X.crewPunch = function(target)
    local hum = target:FindFirstChildOfClass("Humanoid"); local tr = target:FindFirstChild("HumanoidRootPart")
    if not hum or not tr or hum.Health <= 0 then return end
    local function hoverPos()
        local p = tr.Position + Vector3.new(0, S.CrewHoverHeight or 50, 0)
        local floor = X.seaY() + 4
        local ceil = X.seaY() + 170  -- deck height + the 100-stud max hover; still stops any chase-climb loop
        return Vector3.new(p.X, math.clamp(p.Y, floor, ceil), p.Z)
    end
    local _, r, h = getChar(); if not r or not h then return end
    if (r.Position - tr.Position).Magnitude > 60 then X._seaHover = nil; tween(hoverPos(), S.TweenSpeed or 170); task.wait(0.1); return end
    stopTween()
    pcall(sethiddenproperty, LP, "SimulationRadius", math.huge)
    -- damage = target-only hit (works from above, like Combat > Slow Punch); the attacker only adds skill keys
    X._crewAtk = X._crewAtk or getgenv().xSern_newAttacker("sea_crew", {allowKey = X.seaKeyAllowed, noM1 = true,
        weapon = function() return F.SeaWeapon or "All" end, m1 = function() return F.SeaM1Weapon or "Melee" end,
        skills = function() return F.SeaUseSkills ~= false end, gap = function() return S.SkillGap or 0.6 end})
    local hitWeapon = (F.SeaWeapon == nil or F.SeaWeapon == "All") and (F.SeaM1Weapon or "Melee") or F.SeaWeapon
    h.PlatformStand = true
    local lock = RunService.Heartbeat:Connect(function(dt)
        local _, r2 = getChar()
        if r2 and tr.Parent and hum.Health > 0 and not X._retreating then
            local hp = hoverPos()
            X._seaHover = hp; X._seaHoverAt = tick(); X._seaFightAt = tick()
            if X.stepToward(r2, hp, X.seaMoveSpeed(), dt, tr.Position) then X._returning = false end
        end
    end)
    local t0 = tick()
    while hum.Health > 0 and tr.Parent and tick() - t0 < 20 and F.AutoSeaEvent and not X.Killed and not X._retreating do
        equipByTooltip(hitWeapon)
        pcall(X.hitModel, target)
        if F.SeaUseSkills ~= false then pcall(X._crewAtk.hit, tr.Position) end
        task.wait(S.CrewPunchDelay or 0.025)
    end
    lock:Disconnect()
    if h.Parent then h.PlatformStand = false end
    X.probe("seafight", "crew %s done hp=%s (%.1fs)", target.Name, tostring(hum.Health), tick() - t0)
end

-- SHIP PUNCH (own feature, not shared with crew/fish): sink the enemy ship itself after its crew is dead.
-- VERIFIED (ShipClient.lua / ShipHud.lua): every ship is a model in workspace.Boats with a ValueBase "Humanoid"
-- (= hull HP) and attribute MaxHealth. UNVERIFIED: that enemy ships have no player Owner, and which damage path
-- the server accepts on a hull -> we send the target-only hit on hull parts AND the allowed skill keys, and log hp.
X.enemyShipHP = function(ship)
    local hv = ship:FindFirstChild("Humanoid")
    if hv and hv:IsA("ValueBase") and type(hv.Value) == "number" then return hv.Value, ship:GetAttribute("MaxHealth") end
    return nil
end
X.isEnemyShip = function(ship)
    if not ship:IsA("Model") then return false end
    local hp = X.enemyShipHP(ship)
    if not hp or hp <= 0 then return false end
    local ow = ship:FindFirstChild("Owner")
    if ow then
        local v = tostring(ow.Value)
        if v == LP.Name or Players:FindFirstChild(v) then return false end  -- mine or another player's boat
    end
    return true
end
X.shipRoot = function(ship)
    return ship.PrimaryPart or ship:FindFirstChild("Engine") or ship:FindFirstChildWhichIsA("BasePart", true)
end
X.shipPunch = function(ship)
    local root = X.shipRoot(ship)
    if not root then return end
    local hp0, maxHp = X.enemyShipHP(ship)
    X._shipLogged = X._shipLogged or {}
    if not X._shipLogged[ship] then
        X._shipLogged[ship] = true
        local ow = ship:FindFirstChild("Owner")
        X.probe("seafight", "ENEMY SHIP %s owner=%s hp=%s/%s root=%s", ship.Name, ow and tostring(ow.Value) or "none", tostring(hp0), tostring(maxHp), root.Name)
    end
    local function hoverPos()
        local p = root.Position + Vector3.new(0, S.ShipHoverHeight or 35, 0)
        return Vector3.new(p.X, math.clamp(p.Y, X.seaY() + 10, X.seaY() + 150), p.Z)
    end
    local _, r, h = getChar(); if not r or not h then return end
    if (r.Position - root.Position).Magnitude > 120 then X._seaHover = nil; tween(hoverPos(), S.TweenSpeed or 170); task.wait(0.1); return end
    stopTween()
    -- hull parts closest to the deck centre (ship models nest their parts)
    local parts = {}
    for _, d in ship:GetDescendants() do
        if d:IsA("BasePart") and d.Transparency < 0.9 then parts[#parts + 1] = d end
    end
    table.sort(parts, function(a, b) return (a.Position - root.Position).Magnitude < (b.Position - root.Position).Magnitude end)
    local targets = {}
    for i = 1, math.min(8, #parts) do targets[i] = {ship, parts[i]} end
    X._shipAtk = X._shipAtk or getgenv().xSern_newAttacker("sea_ship", {allowKey = X.seaKeyAllowed, noM1 = true,
        weapon = function() return F.SeaWeapon or "All" end, m1 = function() return F.SeaM1Weapon or "Melee" end,
        skills = function() return F.SeaUseSkills ~= false end, gap = function() return S.SkillGap or 0.6 end})
    local hitWeapon = (F.SeaWeapon == nil or F.SeaWeapon == "All") and (F.SeaM1Weapon or "Melee") or F.SeaWeapon
    h.PlatformStand = true
    local lock = RunService.Heartbeat:Connect(function(dt)
        local _, r2 = getChar()
        if r2 and root.Parent and not X._retreating then
            local hp = hoverPos()
            X._seaHover = hp; X._seaHoverAt = tick(); X._seaFightAt = tick()
            if X.stepToward(r2, hp, X.seaMoveSpeed(), dt, root.Position) then X._returning = false end
        end
    end)
    local t0, lastHp, lastDrop = tick(), hp0, tick()
    while ship.Parent and (X.enemyShipHP(ship) or 0) > 0 and tick() - t0 < 45 and F.AutoSeaEvent and not X.Killed and not X._retreating do
        equipByTooltip(hitWeapon)
        if #targets > 0 and (X._shipHitAt or 0) + 0.1 < tick() then
            X._shipHitAt = tick()
            pcall(registerHit, targets, root)
        end
        pcall(X._shipAtk.hit, root.Position)
        local hpNow = X.enemyShipHP(ship)
        if hpNow and lastHp and hpNow < lastHp then lastHp, lastDrop = hpNow, tick() end
        if tick() - lastDrop > 12 then
            X._shipNoDamage = X._shipNoDamage or setmetatable({}, {__mode = "k"})
            X._shipNoDamage[ship] = tick() + 60  -- crew entries take over for this ship
            X.probe("seafight", "ship %s: no hull damage for 12 s (hp %s) - fighting its crew instead for 60 s", ship.Name, tostring(hpNow))
            break
        end
        -- crew respawned / still alive on deck: let the crew check take over
        task.wait(S.ShipPunchDelay or 0.05)
    end
    lock:Disconnect()
    if h.Parent then h.PlatformStand = false end
    X.probe("seafight", "ship %s done hp %s -> %s (%.1fs)", ship.Name, tostring(hp0), tostring(X.enemyShipHP(ship)), tick() - t0)
end

--==[ SEA LOW-HP RETREAT ]==--
-- Real "god mode" isn't possible from the client (the server owns HP). This is what actually keeps you alive:
-- below S.SeaRetreatHP % HP every sea fight stops and you're held high above the water until S.SeaResumeHP %.
task.spawn(function()
    while task.wait(0.2) do
        if X.Killed then break end
        local sailing = F.AutoSeaEvent or F.AutoLeviathanOnly or F.AutoFrozenDim or F.AutoRetrieveHeart or F.AutoM1SeaBeast
        local _, _, h = getChar()
        if not F.SeaRetreat or not sailing or not h or h.Health <= 0 or h.MaxHealth <= 0 then
            if X._retreating then X._retreating, X._retreatPos = false, nil end
        else
            local pct = h.Health / h.MaxHealth * 100
            if not X._retreating and pct <= (S.SeaRetreatHP or 35) then
                X._retreating, X._retreatPos = true, nil
                stopTween()
                dbg("sea", string.format("RETREAT: HP %.0f%% <= %d%% - holding above the sea until %d%%", pct, S.SeaRetreatHP or 35, S.SeaResumeHP or 70), true)
                notify("Sea", string.format("Low HP (%.0f%%) - retreating up", pct), 4)
            elseif X._retreating and pct >= (S.SeaResumeHP or 70) then
                X._retreating, X._retreatPos = false, nil
                X._returning = true  -- the next fight lock brings us down slowly, then speeds up
                pcall(function() h.PlatformStand = false end)
                dbg("sea", string.format("RETREAT over: HP %.0f%% - back to fighting/sailing", pct), true)
            end
        end
    end
end)

--==[ BOAT HP WATCHER ]==--
-- Runs independent of the sea loop so it also fires during fights / Leviathan / long sails.
-- Reset = leave the low boat, go to the Boat Dealer, buy F.BoatType again, sit at the helm.
-- v6.13 fixes (it "did not work"):
--  * percent now uses OriginalMaxHealth (MaxHealth shrinks with damage, so the threshold was never reached)
--  * the old boat is marked abandoned before the rebuy, so myBoat() / the helm seat pick the NEW boat, not the wreck
--  * no reset while the low-HP retreat owns the character (travel tweens are blocked then) - it waits for it
--  * if no new boat shows up, the old one is used again instead of leaving you without a boat
-- UNVERIFIED: whether the server despawns the old boat on a new BuyBoat (logged as old_boat_gone=...)
task.spawn(function()
    local waitLog = 0
    while task.wait(0.5) do
        if X.Killed then break end
        local sailing = F.AutoSeaEvent or F.AutoLeviathanOnly or F.AutoFrozenDim or F.AutoRetrieveHeart
        if F.BoatHPReset and sailing and not X._boatResetting then
            local b = myBoat()
            local hp, full, curMax = boatHealth(b)
            if b and hp and full and full > 0 then
                local pct = hp / full * 100
                local th = F.BoatHPThreshold or 25
                if pct > 0 and pct <= th and X._retreating then
                    if tick() > waitLog then waitLog = tick() + 5; dbg("boatreset", string.format("hull %.0f%% <= %d%% but the low-HP retreat is active - reset right after it", pct, th), true) end
                elseif pct > 0 and pct <= th and (X._boatResetAt or 0) + 20 < tick() then
                    X._boatResetting = true; X._boatResetAt = tick()
                    local ok, err = pcall(function()
                        dbg("boatreset", string.format("hull %d/%d (%.0f%%, bar max now %d) <= %d%% -> resetting boat", hp, full, pct, curMax or full, th), true)
                        notify("Boat", string.format("Hull %.0f%% — resetting boat", pct), 5)
                        if getgenv().xSern_WASDMacro then pcall(getgenv().xSern_WASDMacro.clearTarget) end
                        releaseAllKeys(); stopTween()
                        BoatHack.sailTarget = nil
                        local _, _, h = getChar()
                        if h then pcall(function() h.Sit = false; h.Jump = true end) end
                        task.wait(0.4)
                        X._abandoned[b] = true  -- from now on myBoat() ignores the wreck
                        -- RESET THE CHARACTER instead of flying back (user request): respawn, then buy the new boat.
                        -- UNVERIFIED: that the game accepts a client-side reset (Health = 0 on our own humanoid, which
                        -- the client owns). If no respawn comes within 4 s we log it and fall back to the old travel.
                        if F.AutoSeaEvent then
                            local oldChar = LP.Character
                            local hum = oldChar and oldChar:FindFirstChildOfClass("Humanoid")
                            local respawned = false
                            if hum then
                                dbg("boatreset", "resetting character (respawn, then new boat)", true)
                                pcall(function() hum.Health = 0 end)
                                local t1 = tick()
                                while tick() - t1 < 4 and LP.Character == oldChar and hum.Health > 0 do task.wait(0.1) end
                                if hum.Health <= 0 or LP.Character ~= oldChar then
                                    local t2 = tick()
                                    while tick() - t2 < 15 and (LP.Character == oldChar or not (LP.Character and LP.Character:FindFirstChild("HumanoidRootPart"))) do task.wait(0.2) end
                                    respawned = LP.Character ~= oldChar
                                    task.wait(1.5)
                                end
                            end
                            dbg("boatreset", respawned and "respawned - buying the new boat from the spawn point"
                                or "character reset NOT possible (game blocked Health=0) - travelling to the dealer instead", true)
                        end
                        buyBoat(F.BoatType or "Guardian")
                        local nb = myBoat()
                        local t0 = tick()
                        while not nb and tick() - t0 < 10 do task.wait(0.5); nb = myBoat() end
                        local nhp, nfull = boatHealth(nb)
                        dbg("boatreset", string.format("after rebuy: boat=%s hp=%s/%s new=%s old_boat_gone=%s",
                            nb and nb.Name or "none", tostring(nhp), tostring(nfull), tostring(nb ~= nil), tostring(b.Parent == nil)), true)
                        if not nb and b.Parent then
                            X._abandoned[b] = nil  -- no new boat: keep sailing the old one rather than none
                            dbg("boatreset", "no new boat appeared - continuing with the old boat", true)
                        end
                        notify("Boat", nb and "New boat ready" or "Rebuy failed — check log [boatreset]", 5)
                        U.sendHook("Boat reset", string.format("hull %.0f%% -> rebought %s", pct, tostring(F.BoatType)), 15158332)
                    end)
                    if not ok then dbg("ERR", "boatreset: " .. tostring(err), true) end
                    X._lastBoat = tick()
                    X._boatResetting = false
                elseif X.logAllowed and (X._boatHpLog or 0) + 10 < tick() then
                    X._boatHpLog = tick()
                    dbg("boatreset", string.format("hull %d/%d (%.0f%%, bar max now %d), reset at <= %d%%", hp, full, pct, curMax or full, th), false)
                end
            end
        end
    end
end)

local function autoSeaEvent()
    do  -- PROBE: everything sea-related near the boat (names are what we still need to verify)
        local b0 = myBoat(); local e0 = b0 and pickBoatPivot(b0)
        local near = {}
        for _, v in safeEnemies() do
            local r0 = v:FindFirstChild("HumanoidRootPart")
            if r0 and e0 and (r0.Position - e0.Position).Magnitude < 3000 then table.insert(near, v.Name) end
            if #near >= 15 then break end
        end
        local sbn = {}; for _, v in safeChildren(workspace:FindFirstChild("SeaBeasts")) do table.insert(sbn, v.Name .. "(hp " .. tostring(sbHealth(v)) .. ")") end
        local sen = {}; for _, v in safeChildren(workspace:FindFirstChild("SeaEvents")) do table.insert(sen, v.Name) end
        local hp, mx = boatHealth()
        X.probe("seaprobe", "boat=%s hp=%s/%s danger=L%d(raw %s) | enemies<3000: %s | SeaBeasts: %s | SeaEvents: %s",
            b0 and b0.Name or "none", tostring(hp), tostring(mx), getDangerLevel(), tostring(getDangerRaw()),
            table.concat(near, ","), table.concat(sbn, ","), table.concat(sen, ","))
    end
    dbg("sea", "autoSeaEvent tick: level=" .. (F.SeaLevel or 3) .. " boat=" .. tostring(myBoat() ~= nil), true)
    -- STAGE 0: boat HP reset runs in its own watcher thread (see BOAT HP WATCHER); pause while it works
    if X._boatResetting then task.wait(0.5) return end
    if X._retreating then task.wait(0.5) return end
    -- STAGE 1: hunt active target. Every target must be near the BOAT (not just the player): chasing a fish
    -- or beast across the map left the boat >2500 studs behind -> myBoat() = nil -> a new boat got bought.
    local SEA_RANGE = 1500
    local bAnchor do local b0 = myBoat(); local e0 = b0 and pickBoatPivot(b0); bAnchor = e0 and e0.Position end
    local function inRange(part)
        if not part then return false end
        local ref = bAnchor
        if not ref then local _, r0 = getChar(); ref = r0 and r0.Position end
        if not ref then return false end
        return (Vector3.new(part.Position.X, 0, part.Position.Z) - Vector3.new(ref.X, 0, ref.Z)).Magnitude <= SEA_RANGE
    end
    local function nearestEnemy(match)
        local best, bd
        for _, v in safeEnemies() do
            local r0 = v:FindFirstChild("HumanoidRootPart"); local h0 = v:FindFirstChildOfClass("Humanoid")
            if r0 and h0 and h0.Health > 0 and match(v.Name, v.Name:lower()) and inRange(r0) then
                local d = dist(r0)
                if not bd or d < bd then best, bd = v, d end
            end
        end
        return best
    end
    -- CREW TARGET LOCK: stay on one crew member until it is dead (max 25 s). The log (21:51:55-21:52:10) showed the
    -- nearest crew member changing every tick while we flew between ships, under fire from ~15 pirates.
    local function crewLock(kind, find)
        local L = X._crewLock
        if L and L.kind == kind and L.m.Parent and tick() - L.at < 25 then
            local h0 = L.m:FindFirstChildOfClass("Humanoid"); local r0 = L.m:FindFirstChild("HumanoidRootPart")
            if h0 and r0 and h0.Health > 0 and inRange(r0) then return L.m end
        end
        local m = find()
        X._crewLock = m and {m = m, kind = kind, at = tick()} or nil
        return m
    end
    local function beastOfTier(tier)
        local v = findSeaBeastByTier(tier)
        return v and inRange(sbRoot(v)) and v or nil
    end
    local checks = {
        {F.SeaEvt_Beast1, function() return beastOfTier(1) end},
        {F.SeaEvt_Beast2, function() return beastOfTier(2) end},
        {F.SeaEvt_Beast3, function() return beastOfTier(3) end},
        {F.SeaEvt_Terror,  function() return nearestEnemy(function(_, l) return l:find("terror") ~= nil end) end},
        {F.SeaEvt_Shark,   function() return nearestEnemy(function(_, l) return l:find("shark") ~= nil and not l:find("terror") end) end},
        {F.SeaEvt_Piranha, function() return nearestEnemy(function(_, l) return l:find("piranha") ~= nil end) end},
        -- Ship Raid crew (seen in game: "Pirate Helmsman [Lv. 2000]", "Pirate Gunner …")
        -- SHIP FIRST: sink the enemy ship itself - its crew dies with it (seen in game: one hull ~15 s instead of
        -- killing every crew member while the gunners keep shooting). A hull that takes no damage is skipped for
        -- 60 s and the crew entries below take over.
        {F.SeaEvt_PirateShip or F.SeaEvt_Ghost, kind = "ship", function()
            local bf = workspace:FindFirstChild("Boats")
            local best, bd
            X._shipNoDamage = X._shipNoDamage or setmetatable({}, {__mode = "k"})
            for _, v in bf and bf:GetChildren() or {} do
                if X.isEnemyShip(v) and (X._shipNoDamage[v] or 0) < tick() then
                    local rt = X.shipRoot(v)
                    if rt and inRange(rt) then
                        local d = dist(rt)
                        if not bd or d < bd then best, bd = v, d end
                    end
                end
            end
            return best
        end},
        -- Gunners first: they are the ones shooting at you and the boat
        {F.SeaEvt_PirateShip, kind = "crew", function() return crewLock("pirate", function()
            return nearestEnemy(function(n) return n:find("Gunner") ~= nil end)
                or nearestEnemy(function(n) return n:find("Helmsman") ~= nil or n:find("^Pirate ") ~= nil end)
        end) end},
        -- Ghost ship crew (seen in game: "Fish Crew Member [Lv. 2000]"); the hull itself is not a target
        {F.SeaEvt_Ghost, kind = "crew", function() return crewLock("ghost", function() return nearestEnemy(function(_, l)
            return (l:find("crew") or l:find("ghost") or l:find("haunt") or l:find("raider") or l:find("deckhand")) ~= nil end) end) end},
    }
    for _, c in checks do
        if c[1] then
            local target = c[2]()
            if target then
                dbg("sea","hunting " .. target.Name, true)
                -- FIGHT MODE: leave the helm and keep the sit-lock from pulling us back into the seat (it did: the
                -- boat drifts next to the fish and seat:Sit() dragged the player down to water level every 2 s)
                X._seaFightAt = tick()
                do
                    local _, _, hh = getChar()
                    if hh and hh.SeatPart then
                        if getgenv().xSern_WASDMacro then pcall(getgenv().xSern_WASDMacro.clearTarget) end
                        releaseAllKeys()
                        pcall(function() hh.Sit = false; hh.Jump = true end)
                        dbg("sea", "left the helm to fight " .. target.Name, true)
                    end
                end
                -- is this a sea beast? (in SeaBeasts folder)
                if target.Parent and target.Parent.Name == "SeaBeasts" then
                    dbg("sea","M1 attack on sea beast", true)
                    tpToSeaBeast(target)
                    task.wait(0.5)
                    seaBeastM1(target)
                elseif c.kind == "ship" then
                    -- SHIP PUNCH (own feature): crew is dead -> sink the hull
                    X.shipPunch(target)
                elseif c.kind == "crew" and target:FindFirstChild("HumanoidRootPart") then
                    -- CREW PUNCH (own feature): ship crew stand on a deck above the water -> fight them close
                    X.crewPunch(target)
                elseif target:FindFirstChild("HumanoidRootPart") then
                    -- FISH PUNCH (own feature, modelled on the raid punch but separate): lock above the fish every
                    -- frame (clamped above the sea surface), PlatformStand, own attacker + own delay slider.
                    X.fishPunch(target)
                end
                return
            end
        end
    end
    -- STAGE 3: ensure boat
    if not myBoat() then
        local since = tick() - (X._lastBoat or 0)
        -- always buy on first run (X._lastBoat=nil), then throttle
        if X._lastBoat == nil or since > (F.BoatSitDelay or 15) then
            X._lastBoat = tick()
            dbg("sea","buying " .. (F.BoatType or "Brigade") .. " (auto)", true)
            buyBoat(F.BoatType or "Brigade")
        else
            if (X._waitBuyLog or 0) + 3 < tick() then X._waitBuyLog = tick(); dbg("sea","waiting " .. math.floor((F.BoatSitDelay or 15) - since) .. "s before retry buy", true) end
            task.wait(0.5)  -- log 22:29:15: this branch spun hundreds of times per second
        end
        return
    end
    -- ensure we're seated BEFORE patrolling
    ensureSeated()
    -- STAGE 4: USE USER-VERIFIED COORDS as waypoints — progress L1→L2→...→Ltarget, then circle
    local level = F.SeaLevel or 3
    local target
    local b = myBoat()
    local engine = b and pickBoatPivot(b)
    local boatPos = engine and Vector3.new(engine.Position.X, 0, engine.Position.Z) or Vector3.zero
    local targetCenter = SeaLevelCenters[level]
    target = clampWorld(targetCenter)  -- fallback only when the danger field is unavailable
    if engine then
        local dp, cur, want = dangerSailTarget(level, engine.Position, "sea")
        if dp then
            target = dp
            dbg("sea", ("DANGER sail: attr L%s want L%d -> %d,%d | field %.0f goal %s"):format(tostring(cur), want, math.floor(dp.X), math.floor(dp.Z),
                select(2, dangerLevelAt(engine.Position)) or -1, X._dGoal and string.format("%.0f", X._dGoal) or "-"), true)
            X._ringIdx = 0
        else
            dbg("sea", "danger field not ready — fallback to fixed L" .. level .. " centre", true)
        end
    end
    -- PURE WASD MACRO
    if getgenv().xSern_WASDMacro then
        getgenv().xSern_WASDMacro.setTarget(target)
    end
    task.wait(1.5)
end

--==[ CHRISTMAS 2026 - correctly using recon-discovered remotes ]==--
-- Krampus = this year's event boss (NOT Dapper Jack - that was wrong)
-- entities: ChristmasGiftBoxes, ChristmasGiftSacks, PresentPad, ChristmasChimneyRooms
-- remotes: ChristmasEvent, ChristmasSleigh, ChristmasKrampusExpress, ChristmasKrampusGate,
--          ChristmasSanta (F), ChristmasTreeElf (F), SnowmanStackRemote (E), RoomManager (E)

function U.findKrampus() return findEnemyContains("Krampus") end
function U.findSanta()   return findEnemyContains("Santa") or findEnemyContains("Claus") end
function U.findSnowmanMob() return findEnemyContains("Snowman") or findEnemyContains("Snow Demon") end
function U.findFrostboss() return findEnemyContains("Frost") end

function U.findGiftBox()
    local f = workspace:FindFirstChild("ChristmasGiftBoxes")
    if not f then return end
    for _, v in safeChildren(f) do
        if v:IsA("Model") and v:FindFirstChildWhichIsA("BasePart", true) then
            return v
        end
    end
end
function U.findGiftSack()
    local f = workspace:FindFirstChild("ChristmasGiftSacks")
    if not f then return end
    for _, v in safeChildren(f) do
        if v:IsA("Model") then return v end
    end
end
function U.findPresentPad()
    return workspace:FindFirstChild("PresentPad")
end
function U.findChimneyRoom()
    local cr = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("ChristmasChimneyRooms")
    if not cr then return end
    for _, room in safeChildren(cr) do if room:IsA("Model") then return room end end
end

-- VERIFIED (ChristmasLocal/GiftBoxConfig.lua + ChristmasTalk "Hunt" line): gift boxes are BROKEN, not collected.
--   workspace.ChristmasGiftBoxes.ChristmasGiftBox, part "Core", attrs GiftBoxState ("Idle"/"Broken"), GiftBoxHits,
--   HITS_TO_BREAK = 3. A thief mob (CollectionService tag "ChristmasGiftMob") jumps out -> beat it for the drops.
-- UNVERIFIED: which attack registers a hit on the box (we use the native M1 aimed at Core and log GiftBoxHits).
function U.collectGift(g)
    if not g or not g.Parent then return false end
    if g:GetAttribute("GiftBoxState") and g:GetAttribute("GiftBoxState") ~= "Idle" then return false end
    local core = g:FindFirstChild("Core") or g:FindFirstChildWhichIsA("BasePart", true)
    if not core then return false end
    tweenWait(core.Position + Vector3.new(0, 3, 4), S.TweenSpeed or 170)
    equipByTooltip(F.RaidWeapon or "Melee")
    local h0 = g:GetAttribute("GiftBoxHits") or 0
    local t0 = tick()
    while g.Parent and (g:GetAttribute("GiftBoxState") or "Idle") == "Idle" and tick() - t0 < 10 and F.AutoChristmas do
        if dist(core) > 12 then tween(core.Position + Vector3.new(0, 3, 4), S.TweenSpeed or 170) end
        X._xmasBoxAtk = X._xmasBoxAtk or getgenv().xSern_newAttacker("xmas_box", {
            weapon = function() return F.RaidWeapon or "Melee" end, skills = function() return false end})
        X._xmasBoxAtk.hit(core.Position)
        task.wait(0.25)
    end
    dbg("xmas", string.format("giftbox hits %s -> %s, state=%s (%.1fs)", tostring(h0), tostring(g:GetAttribute("GiftBoxHits")),
        tostring(g:GetAttribute("GiftBoxState")), tick() - t0), true)
    -- beat the thief that jumped out
    local CS = game:GetService("CollectionService")
    local t1 = tick()
    while tick() - t1 < 20 and F.AutoChristmas do
        local mob
        for _, m in CS:GetTagged("ChristmasGiftMob") do
            local hum = m:FindFirstChildOfClass("Humanoid"); local r = m:FindFirstChild("HumanoidRootPart")
            if hum and r and hum.Health > 0 and (r.Position - core.Position).Magnitude < 200 then mob = m; break end
        end
        if not mob then break end
        dbg("xmas", "gift thief: " .. mob.Name, true)
        X.xmasPunch(mob, 8)
    end
    return true
end

-- find ALL gift boxes/sacks sorted by distance (batch collection)
function U.allGifts()
    local list = {}
    for _, folder in {workspace:FindFirstChild("ChristmasGiftBoxes")} do
        if folder then
            for _, g in safeChildren(folder) do
                if g:IsA("Model") and g:FindFirstChildWhichIsA("BasePart", true) and (g:GetAttribute("GiftBoxState") or "Idle") == "Idle" then
                    table.insert(list, g)
                end
            end
        end
    end
    local _, r = getChar()
    if r then
        local p = r.Position
        table.sort(list, function(a, b)
            local pa = a:GetPivot().Position
            local pb = b:GetPivot().Position
            return (pa - p).Magnitude < (pb - p).Magnitude
        end)
    end
    return list
end

--==[ LEVIATHAN HUNT — VERIFIED FROM DialoguesList.lua ]==--
-- Spy flow:   CommF_:InvokeServer("InfoLeviathan", "1") returns -1 or 1-5 (clue stage)
--             CommF_:InvokeServer("InfoLeviathan", "2") bribes 1500 frag, advances stage
--             stage 5 = full clue (The Leviathan is out there!)
-- Watcher:    CommF_:InvokeServer("OpenLeviathanGate") -> true = summoned
--             return (nil, -3) = other crew busy, else = need more allies
-- Talk NPC:   RS.Remotes.OnTalkToNPC:FireServer(<npc model>)

local OnTalkToNPC = RS.Remotes:FindFirstChild("OnTalkToNPC")

local function findSpy()
    local npcs = workspace:FindFirstChild("NPCs")
    if not npcs then return nil end
    for _, v in npcs:GetChildren() do
        if v.Name == "Spy" then return v end
    end
    return nil
end
local function findFrozenWatcher()
    local npcs = workspace:FindFirstChild("NPCs")
    if not npcs then return nil end
    for _, v in npcs:GetChildren() do
        if v.Name == "Frozen Watcher" or v.Name:find("Watcher") then return v end
    end
    return nil
end
local function getLeviClueStage()
    local ok, r = pcall(function() return X.CF("InfoLeviathan", "1") end)
    if ok and type(r) == "number" then return r end
    return -1
end
local function bribeSpy()
    -- fire OnTalkToNPC first (opens dialog server-side)
    local spy = findSpy()
    if spy and OnTalkToNPC then
        pcall(function() X.FS(OnTalkToNPC, spy) end)
    end
    task.wait(0.2)
    -- now call InfoLeviathan "2" which bribes 1500 frag, advances clue
    local ok, r = pcall(function() return X.CF("InfoLeviathan", "2") end)
    if ok then
        if r == 0 then dbg("levi","bribe: NOT enough fragments (need 1500)", true); return 0 end
        dbg("levi","bribe OK, new stage: " .. tostring(r), true)
        return r
    end
    return -1
end
local function openLeviathanGate()
    -- talk to Frozen Watcher first
    local watcher = findFrozenWatcher()
    if watcher and OnTalkToNPC then
        pcall(function() X.FS(OnTalkToNPC, watcher) end)
    end
    task.wait(0.2)
    local ok, r, r2 = pcall(function() return X.CF("OpenLeviathanGate") end)
    if ok then
        if r then  -- VERIFIED: dialogue treats any truthy first value as "gate opened"
            dbg("levi","GATE OPENED - Leviathan summoning", true)
            return true
        end
        if r2 == -3 then dbg("levi","another crew already fighting Leviathan", true); return false end
        dbg("levi","Watcher: you need more allies before the gate opens (server rule, crew/players nearby)", true)
    end
    return false
end

-- VERIFIED: head is named exactly "Leviathan", segments have SegmentId attribute
-- Priority order: segments 1-4 first (break them), THEN head (main body)

-- VERIFIED harpoon fire: CommF_:InvokeServer("FireHarpoon", pitch, yaw, seat, serverTime)
-- pitch -0.174..0.785 rad, yaw -1.134..1.134 rad, seat = harpoon seat model
local function findHarpoonSeat()
    local b = myBoat(); if not b then return nil end
    for _, v in b:GetDescendants() do
        if v:IsA("Model") and (v.Name:find("Harpoon") or v.Name == "WhalerHarpoon" or v.Name == "LeviathanBallista") then
            if v:FindFirstChild("Seat") then return v end
        end
    end
    return nil
end
local function fireHarpoonAt(targetPos)
    local seat = findHarpoonSeat()
    if not seat then dbg("levi","no harpoon seat on boat", true); return false end
    local _, r, h = getChar()
    if not h or not h.Sit then dbg("levi","must be sitting in harpoon seat", true); return false end
    -- compute aim from seat.Position to targetPos
    local sp = (seat.Seat and seat.Seat.Position) or seat:GetPivot().Position
    local dir = (targetPos - sp)
    -- yaw (horizontal), pitch (vertical)
    local yaw = math.atan2(dir.X, -dir.Z)  -- clamped later server-side
    yaw = math.clamp(yaw, -1.134, 1.134)
    local horiz = math.sqrt(dir.X*dir.X + dir.Z*dir.Z)
    local pitch = math.atan2(dir.Y, horiz)
    pitch = math.clamp(pitch, -0.174, 0.785)
    local t = workspace:GetServerTimeNow()
    local ok, r = pcall(function() return X.CF("FireHarpoon", pitch, yaw, seat, t) end)
    if ok then
        dbg("levi","HARPOON fired pitch=" .. string.format("%.2f", pitch) .. " yaw=" .. string.format("%.2f", yaw), true)
        return true
    end
    return false
end

-- VERIFIED attack flow: hit segments 1-4, then main body (Leviathan head)
-- Each segment is a separate Model in workspace.Enemies with Humanoid
local function attackAllLeviathanParts()
    local parts = findAllLeviathanParts()
    if #parts == 0 then return false end
    -- sort: non-head first by distance
    local segments, head = {}, nil
    for _, p in parts do
        if p.isHead then head = p else table.insert(segments, p) end
    end
    table.sort(segments, function(a, b) return dist(a.hrp) < dist(b.hrp) end)
    -- target: nearest segment, else head
    local target = segments[1] or head
    if not target then return false end
    if not X._leviHooked then X._leviHooked = true; U.sendHook("Leviathan", "engaging " .. target.model.Name, 10181046) end
    dbg("levi","engaging " .. target.model.Name .. " (HP " .. math.floor(target.hum.Health) .. ")", true)
    tween(X.aboveWater(target.hrp.Position + Vector3.new(0, 25, 10)), S.TweenSpeed or 170)
    if dist(target.hrp) <= 100 then
        equipByTooltip(F.RaidWeapon or "Melee")
        attackNearby(300, "native")
        -- also try harpoon if we have one
        if F.Levi_UseHarpoon and findHarpoonSeat() then
            pcall(fireHarpoonAt, target.hrp.Position)
        end
    end
    return true
end

local function autoLeviathan()
    if X._boatResetting or X._retreating then task.wait(0.5) return end
    X.probe("levi", "fog=%s gravity=%.2f inWS=%s parts=%d watcher=%s spy=%s clue=%s danger=L%d harpoonSeat=%s",
        tostring(hasLeviathanFog()), workspace.Gravity, tostring(hasLeviathanInWorkspace()), #findAllLeviathanParts(),
        tostring(findFrozenWatcher() ~= nil), tostring(findSpy() ~= nil), tostring(X._leviClueStage), getDangerLevel(), tostring(findHarpoonSeat() ~= nil))
    for _, part in findAllLeviathanParts() do X.dumpObj("levi", part.model, 20) break end
    -- STAGE 0 — VERIFIED (DialoguesList.lua, Spy): InfoLeviathan "1" -> -1 (nothing yet) or clue stage 1..5,
    -- InfoLeviathan "2" (bribe, ƒ1500) -> 0 = not enough fragments, else the new stage. Stage 5 = "The Leviathan is out there!".
    -- From stage 1 that is 4 bribes. We do NOT start hunting before stage 5 (sailing earlier is pointless).
    if not X._leviClueAt or tick() - X._leviClueAt > 45 then
        X._leviClueStage = getLeviClueStage(); X._leviClueAt = tick()
        dbg("levi", "clue stage = " .. tostring(X._leviClueStage) .. "/5", true)
    end
    local stage = X._leviClueStage or -1
    if stage < 5 then
        if stage == -1 then
            X.probe("levi_clue", "Spy knows nothing yet (stage -1): no Leviathan cycle on this server yet — waiting (try another server)")
            task.wait(3); return
        end
        if not F.Levi_BribeSpy then
            X.probe("levi_clue", "clue %d/5 — turn on 'Bribe The Spy' (needs %d more bribes, ƒ%d) or wait", stage, 5 - stage, (5 - stage) * 1500)
            task.wait(3); return
        end
        if X._leviNoFrag and tick() - X._leviNoFrag < 60 then task.wait(3); return end
        local spy = findSpy()
        local spyPos = SpyPosTiki
        if spy then pcall(function() spyPos = spy:GetPivot().Position end) end
        if dist(spyPos) > 12 then
            dbg("levi", "going to Spy for bribe " .. (stage) .. "/5", true)
            tweenWait(spyPos + Vector3.new(0, 3, 3), S.TweenSpeed or 170)
            task.wait(0.4)
            return
        end
        local new = bribeSpy()
        if new == 0 then
            X._leviNoFrag = tick()
            notify("Leviathan", "Not enough fragments for the bribe (ƒ1500)", 6)
        elseif type(new) == "number" and new > 0 then
            X._leviClueStage = new; X._leviClueAt = tick()
            notify("Leviathan", "Bribe OK — clue " .. new .. "/5" .. (new >= 5 and " · Leviathan is out there!" or ""), 5)
        end
        task.wait(1.2)
        return
    end
    if not X._leviOutThere then X._leviOutThere = true; notify("Leviathan", "Clue 5/5 — the Leviathan is out there. Sailing to the ???? zone.", 6) end
    -- STAGE 1: need boat (Beast Hunter for Heart)
    if not myBoat() then
        if X._lastBoat == nil or (tick() - (X._lastBoat or 0)) > 15 then
            X._lastBoat = tick()
            buyBoat(F.BoatType or "Beast Hunter")
        end
        return
    end
    ensureSeated()
    -- STAGE 2: Leviathan ACTIVE? attack whichever segment is nearest
    if hasLeviathanInWorkspace() then
        releaseAllKeys()
        if attackAllLeviathanParts() then return end
    end
    -- STAGE 3: Fog present but no parts visible yet? sail TO spawn center
    if isLeviathanActive() and not hasLeviathanInWorkspace() then
        dbg("levi","FOG detected, sailing to spawn center", true)
        tweenBoat(LeviathanSpawnCenter)
        return
    end
    -- STAGE 4: Frozen Watcher visible? try OpenLeviathanGate
    local watcher = findFrozenWatcher()
    local wpos
    if watcher then pcall(function() wpos = watcher:GetPivot().Position end) end
    if wpos then
        if dist(wpos) > 50 then
            X.probe("levi_watcher", "Frozen Watcher found @ %s — sailing there (%.0f studs)", X.ser(wpos), dist(wpos))
            tweenBoat(wpos + Vector3.new(0, 10, 10))
            return
        end
        if (X._gateAt or 0) + 10 < tick() then
            X._gateAt = tick()
            local ok = openLeviathanGate()
            notify("Leviathan", ok and "Gate opened — Leviathan incoming!" or "Watcher: need more allies / another crew is fighting", 6)
        end
        task.wait(1)
        return
    end
    -- STAGE 5: WASD-DRIVE escalating through verified Sea Level centers toward D7
    -- events only spawn on legit driving — no tween, just Input hook sailTarget
    local b0 = myBoat(); local e0 = b0 and pickBoatPivot(b0)
    local target
    if e0 then target = dangerSailTarget(6, e0.Position, "levi") end
    if target then
        dbg("levi", "DANGER sail to L7(????) -> " .. math.floor(target.X) .. "," .. math.floor(target.Z), true)
    else
        local patrols = {SeaLevelCenters[4], SeaLevelCenters[5], SeaLevelCenters[6]}
        X._leviPatrolIdx = ((X._leviPatrolIdx or 0) % #patrols) + 1
        target = clampWorld(patrols[X._leviPatrolIdx])
        if not edgeSafe(target) then target = SeaLevelCenters[5] end
        dbg("levi", "danger field unavailable, fixed patrol " .. X._leviPatrolIdx, true)
    end
    if getgenv().xSern_WASDMacro then getgenv().xSern_WASDMacro.setTarget(target) end
    task.wait(1.5)
end


--==[ FROZEN DIMENSION FINDER - VERIFIED ]==--
-- Frozen Watcher NPC = workspace.NPCs["Frozen Watcher"] (only exists when dim is spawned)
-- The dimension model may also exist in workspace or SeaEvents
local function autoFrozenDim()
    local w0 = findFrozenWatcher()
    X.probe("frozen", "watcher=%s danger=L%d fog=%s", w0 and w0:GetFullName() or "none", getDangerLevel(), tostring(hasLeviathanFog()))
    if w0 then X.dumpObj("frozen", w0, 20) end
    if not myBoat() then
        if X._lastBoat == nil or (tick() - (X._lastBoat or 0)) > 15 then
            X._lastBoat = tick()
            buyBoat(F.BoatType or "Beast Hunter")
        end
        return
    end
    ensureSeated()
    -- primary: find Frozen Watcher NPC
    local watcher = findFrozenWatcher()
    if watcher and watcher:FindFirstChild("HumanoidRootPart") then
        local wd = dist(watcher.HumanoidRootPart)
        if wd > 50 then
            dbg("frozen","approaching Watcher @ " .. math.floor(watcher.HumanoidRootPart.Position.X) .. "," .. math.floor(watcher.HumanoidRootPart.Position.Z), true)
            tweenBoat(watcher.HumanoidRootPart.Position + Vector3.new(0, 10, 10))
            return
        end
        -- at Watcher: try to open the gate (summons Leviathan)
        releaseAllKeys()
        local ok = openLeviathanGate()
        notify("Frozen Dim", ok and "gate opened!" or "need more allies", 5)
        if ok then F.AutoFrozenDim = false end  -- one-shot
        task.wait(2)
        return
    end
    -- WASD-DRIVE: patrol escalating Sea Levels to raise DangerLevel to 7
    local b0 = myBoat(); local e0 = b0 and pickBoatPivot(b0)
    local target
    if e0 then target = dangerSailTarget(6, e0.Position, "frozen") end
    if target then
        dbg("frozen", "DANGER sail to L7(????) -> " .. math.floor(target.X) .. "," .. math.floor(target.Z), true)
    else
        local patrols = {SeaLevelCenters[4], SeaLevelCenters[5], SeaLevelCenters[6]}
        X._frozenPatrolIdx = ((X._frozenPatrolIdx or 0) % #patrols) + 1
        target = clampWorld(patrols[X._frozenPatrolIdx])
        if not edgeSafe(target) then target = SeaLevelCenters[5] end
        dbg("frozen", "danger field unavailable, fixed patrol " .. X._frozenPatrolIdx, true)
    end
    if getgenv().xSern_WASDMacro then getgenv().xSern_WASDMacro.setTarget(target) end
    task.wait(1.5)
end

--==[ LEVIATHAN HEART RETRIEVAL ]==--
-- Find heart entity, harpoon it, sail back to Tiki
local function findLeviathanHeart()
    for _, v in workspace:GetChildren() do
        if (v:IsA("Model") or v:IsA("BasePart")) and (v.Name:find("Leviathan Heart") or v.Name:find("LeviathanHeart") or v.Name == "Heart") then
            return v
        end
    end
    local se = workspace:FindFirstChild("SeaEvents")
    if se then
        for _, v in se:GetChildren() do
            if v.Name:find("Heart") then return v end
        end
    end
    return nil
end
-- VERIFIED from Controllers/BoatController/Cannons/Harpoon.lua:
-- CommF_:InvokeServer("FireHarpoon", pitch, yaw, seat, workspace:GetServerTimeNow())
local function fireHarpoon(target)
    local pos
    if typeof(target) == "Instance" then
        pos = target:IsA("Model") and target:GetPivot().Position or target.Position
    elseif typeof(target) == "Vector3" then
        pos = target
    elseif typeof(target) == "CFrame" then
        pos = target.Position
    else
        return false
    end
    return fireHarpoonAt(pos)
end
local function autoRetrieveHeart()
    do
        local cands = {}
        for _, v in workspace:GetChildren() do if v.Name:lower():find("heart") then table.insert(cands, v.Name .. ":" .. v.ClassName) end end
        for _, v in safeChildren(workspace:FindFirstChild("SeaEvents")) do table.insert(cands, "SeaEvents/" .. v.Name) end
        X.probe("heart", "heart candidates: %s | harpooned=%s", table.concat(cands, ", "), tostring(X._heartHarpooned))
    end
    if not myBoat() then
        if X._lastBoat == nil or (tick() - (X._lastBoat or 0)) > (F.BoatSitDelay or 15) then
            X._lastBoat = tick()
            buyBoat(F.BoatType or "Guardian")
        end
        return
    end
    ensureSeated()
    local heart = findLeviathanHeart()
    if not heart then
        -- no heart yet - need Leviathan killed first; patrol
        local b0 = myBoat(); local e0 = b0 and pickBoatPivot(b0)
        local t = e0 and dangerSailTarget(6, e0.Position, "heart")
        dbg("heart","no heart - patrolling Leviathan zone (danger L7)", true)
        if t and getgenv().xSern_WASDMacro then getgenv().xSern_WASDMacro.setTarget(t) end
        task.wait(1.5)
        return
    end
    -- heart found! harpoon it and sail back to Tiki
    local hpos = heart:IsA("Model") and heart:GetPivot().Position or heart.Position
    dbg("heart","HEART found @ " .. math.floor(hpos.X) .. "," .. math.floor(hpos.Z), true)
    if not X._heartHarpooned then
        releaseAllKeys()
        -- sail close to heart
        if dist(hpos) > 300 then
            sailTowards(hpos, 10)
            return
        end
        -- fire harpoon
        fireHarpoon(heart)
        notify("Heart", "harpoon fired", 4)
        X._heartHarpooned = true
        task.wait(1)
    end
    -- sail back to Tiki
    local tiki = SeaLaunchPoint.Sea3 and Vector3.new(SeaLaunchPoint.Sea3.X, 15, SeaLaunchPoint.Sea3.Z) or Vector3.new(-13500, 15, 3500)
    dbg("heart","sailing heart back to Tiki", true)
    sailTowards(tiki, 30)
    if dist(tiki) < 200 then
        notify("Heart", "DELIVERED to Tiki", 6)
        F.AutoRetrieveHeart = false
        X._heartHarpooned = false
    end
end

local function autoChristmas()
    do
        local gb = workspace:FindFirstChild("ChristmasGiftBoxes"); local gs = workspace:FindFirstChild("ChristmasGiftSacks")
        X.probe("xmas", "giftBoxes=%d giftSacks=%d presentPad=%s chimney=%s krampus=%s santaQuest=%s remotes: Event=%s Sleigh=%s Express=%s Gate=%s Santa=%s Elf=%s Snow=%s Room=%s",
            gb and #gb:GetChildren() or -1, gs and #gs:GetChildren() or -1, tostring(workspace:FindFirstChild("PresentPad") ~= nil),
            tostring(U.findChimneyRoom() ~= nil), tostring(U.findKrampus() ~= nil), tostring(X._xmasQuest),
            tostring(XmasEvent ~= nil), tostring(XmasSleigh ~= nil), tostring(XmasKrampusExpress ~= nil), tostring(XmasKrampusGate ~= nil),
            tostring(XmasSanta ~= nil), tostring(XmasTreeElf ~= nil), tostring(SnowmanStack ~= nil), tostring(RoomManager ~= nil))
        local g = U.findGiftBox(); if g then X.dumpObj("xmas", g, 15) end
        local pp = workspace:FindFirstChild("PresentPad"); if pp then X.dumpObj("xmas", pp, 15) end
    end
    local XM = getgenv().xSern_xmas
    if F.Xmas_SecretSanta and XM and XM.secretSanta() then return end
    if F.Xmas_SantaQuest and XM and XM.santaRestock() then return end
    if F.Xmas_TreeElf and XM and XM.treeElf() then return end
    -- Krampus boss (spawned by the Tree Elf summon)
    if F.Xmas_Boss then
        local k = U.findKrampus()
        if k and k:FindFirstChild("HumanoidRootPart") then
            dbg("xmas","boss: " .. k.Name, true)
            X.xmasPunch(k, 10)
            return
        end
    end
    -- Gift boxes: break them (3 hits) and beat the thief
    if F.Xmas_Gifts then
        local g = U.allGifts()[1]
        if g then dbg("xmas", "gift box @ " .. X.ser(g:GetPivot().Position), true); U.collectGift(g); return end
    end
    if F.Xmas_CandyFarm then
        farmMaterial("Candy Cane")
        return
    end
    if (X._xmasIdleLog or 0) + 15 < tick() then X._xmasIdleLog = tick(); dbg("xmas","nothing to do right now (all enabled parts idle)", true) end
    task.wait(1)
end

--==[ PREHISTORIC ISLAND — VERIFIED from PrehistoricIslandClient.lua dump ]==--
-- Dragon Eggs at workspace.Map.PrehistoricIsland.Core.SpawnedDragonEggs
-- Tag: "PrehistoricIslandDragonEgg". Each egg has a ProximityPrompt.
-- Must have attribute LP:GetAttribute("PrehistoricIslandParticipant") = true to interact
getgenv().xSern_prehistoric = (function()
    local function findEggs()
        local map = workspace:FindFirstChild("Map")
        local pi = map and map:FindFirstChild("PrehistoricIsland")
        local core = pi and pi:FindFirstChild("Core")
        local sp = core and core:FindFirstChild("SpawnedDragonEggs")
        if not sp then return {} end
        local eggs = {}
        for _, egg in sp:GetChildren() do
            local prompt = egg:FindFirstChildWhichIsA("ProximityPrompt", true)
            if prompt then table.insert(eggs, {model=egg, prompt=prompt}) end
        end
        return eggs
    end
    return { run = function(dist, tween, S, dbg)
        local map0 = workspace:FindFirstChild("Map"); local pi0 = map0 and map0:FindFirstChild("PrehistoricIsland")
        X.probe("prehistoric", "island=%s eggs=%d participant=%s", pi0 and pi0:GetFullName() or "none", #findEggs(),
            tostring(LP:GetAttribute("PrehistoricIslandParticipant")))
        if pi0 then X.dumpObj("prehistoric", pi0, 25) end
        local eggs = findEggs()
        if #eggs == 0 then
            dbg("prehistoric","no eggs - traveling to island", true)
            local map = workspace:FindFirstChild("Map")
            local pi = map and map:FindFirstChild("PrehistoricIsland")
            if pi then tween(pi:GetPivot().Position + Vector3.new(0, 50, 10), S.TweenSpeed or 170) end
            task.wait(2); return
        end
        table.sort(eggs, function(a,b) return dist(a.model) < dist(b.model) end)
        local t = eggs[1]
        dbg("prehistoric","collecting egg " .. t.model.Name .. " (" .. #eggs .. " left)", true)
        tween(t.model:GetPivot().Position + Vector3.new(0, 3, 0), S.TweenSpeed or 170)
        task.wait(0.3)
        if dist(t.model:GetPivot()) <= 30 then
            pcall(fireproximityprompt, t.prompt); task.wait(0.5)
        end
    end }
end)()
local function autoPrehistoricIsland() getgenv().xSern_prehistoric.run(dist, tween, S, dbg) end

--==[ BLUE MOON / KITSUNE — VERIFIED from BlueMoonClient.lua dump ]==--
-- Lighting:GetAttribute("IsBlueMoon") = true during event
-- Kitsune Island at workspace.Map.KitsuneIsland.optimizedcylinder
-- Blue Embers spawn 200-250 studs from player, collected via Touched event
-- RE/CollectBlueEmber:FireServer() fires on touch (auto)
getgenv().xSern_bluemoon = (function()
    local function findEmbers()
        local embers = {}
        for _, v in workspace:GetChildren() do
            if v:IsA("Model") or v.Name:find("Ember") then
                local p = v:IsA("Model") and v.PrimaryPart or v
                if p and p:GetAttribute("ParticleScale") and not p:GetAttribute("IsPlayerEmber") then
                    table.insert(embers, p)
                end
            end
        end
        return embers
    end
    return { findEmbers = findEmbers }
end)()
local function autoBlueMoon()
    do
        local ki0 = findKitsuneIsland()
        X.probe("bluemoon", "isBlueMoon=%s moonPhase=%s island=%s embers=%d", tostring(isBlueMoon()), tostring(Lighting:GetAttribute("MoonPhase")),
            ki0 and ki0:GetFullName() or "none", #getgenv().xSern_bluemoon.findEmbers())
        if ki0 then X.dumpObj("bluemoon", ki0, 25) end
    end
    if not isBlueMoon() then
        dbg("bluemoon","not Blue Moon time - waiting")
        task.wait(5)
        return
    end
    local ki = findKitsuneIsland()
    if ki then
        local cyl = ki:FindFirstChild("optimizedcylinder") or ki.PrimaryPart
        if cyl and dist(cyl) > 2000 then
            dbg("bluemoon","traveling to Kitsune Island", true)
            tweenBoat(cyl.Position)
            return
        end
    end
    -- VERIFIED (DialoguesList.lua BlueMoonShrine): TouchKitsuneStatue:FireServer() then KitsuneStatuePray:InvokeServer()
    if ki and (X._prayAt or 0) + 15 < tick() then
        X._prayAt = tick()
        local net = RS.Modules:FindFirstChild("Net")
        local touch = net and net:FindFirstChild("RE/TouchKitsuneStatue")
        local pray = net and net:FindFirstChild("RF/KitsuneStatuePray")
        if touch then pcall(function() X.FS(touch) end) end
        if pray then
            local ok, r = pcall(function() return X.IS(pray) end)
            dbg("bluemoon", "shrine pray -> " .. tostring(ok and r), true)
        end
    end
    -- collect embers
    local embers = getgenv().xSern_bluemoon.findEmbers()
    if #embers == 0 then
        dbg("bluemoon","no embers - waiting for spawn")
        task.wait(1)
        return
    end
    table.sort(embers, function(a,b) return dist(a) < dist(b) end)
    for i = 1, math.min(3, #embers) do
        local e = embers[i]
        if e and e.Parent then
            dbg("bluemoon","touching ember " .. i .. "/" .. #embers, true)
            tween(e.Position + Vector3.new(0, 1, 0), S.TweenSpeed or 170)
            task.wait(0.2)
        end
    end
end

--==[ FRUIT ]==--
local function findWorldFruit()
    for _, v in workspace:GetChildren() do
        if v.Name:find("Fruit") and v.Name ~= "Fruit " and (v:IsA("Tool") or v:IsA("Model"))
           and v:FindFirstChild("Handle", true) and not Players:GetPlayerFromCharacter(v) then return v end
    end
end
local function snipeFruit(target)
    local f0 = findWorldFruit()
    if f0 then X.dumpObj("fruit", f0, 10) else X.probe("fruit", "no world fruit found (filter: Tool/Model + Handle, name contains Fruit)") end
    local f = findWorldFruit(); if not f then return end
    if target and target ~= "any" and not f.Name:lower():find(target:lower()) then return end
    dbg("fruit","sniping " .. f.Name)
    local pos = f:IsA("Model") and f:GetPivot().Position or f.Position
    tweenWait(pos + Vector3.new(0, 3, 0), 400)
    task.wait(0.2)
    local _, r = getChar()
    if f:IsA("Tool") then
        if r then pcall(firetouchinterest, r, f.Handle or f, 0); pcall(firetouchinterest, r, f.Handle or f, 1) end
    else
        for _, p in f:GetDescendants() do
            if p:IsA("BasePart") then pcall(firetouchinterest, r, p, 0); pcall(firetouchinterest, r, p, 1) end
        end
    end
end
local function isRaining()
    for _, g in LP.PlayerGui:GetDescendants() do
        if g:IsA("TextLabel") and g.Text and (g.Text:find("fruit has spawned") or g.Text:find("Fruit rain") or g.Text:find("raining")) then return true end
    end
    return false
end

--==[ DRACO TRIAL — VERIFIED from DialoguesList.lua:3510 ]==--
-- Remote: ReplicatedStorage.Remotes.DracoTrial:InvokeServer() (NO ARGS)
-- NPC: "Draco Statue" (NPCList.lua:1158) with DialoguesList.DracoStatue
-- Trial flow: talk to statue → fire remote → enter arena → collect relics → extract
local function autoDracoTrial()
    do
        local npcs0 = workspace:FindFirstChild("NPCs"); local names = {}
        for _, v in safeChildren(npcs0) do if v.Name:find("Draco") then table.insert(names, v.Name) end end
        X.probe("draco", "race=%s draco NPCs: %s remote=%s", tostring(LP.Data.Race.Value), table.concat(names, ","), tostring(DracoTrial ~= nil))
    end
    if not DracoTrial then dbg("draco","no DracoTrial remote",true); return end
    local statue
    local npcs = workspace:FindFirstChild("NPCs")
    if npcs then
        for _, v in npcs:GetChildren() do
            if v.Name == "Draco Statue" or v.Name:find("Draco") then statue = v; break end
        end
    end
    if not statue or not statue:FindFirstChild("HumanoidRootPart") then
        dbg("draco","no Draco Statue in workspace - V5 area needed",true); task.wait(2); return
    end
    local hrp = statue.HumanoidRootPart
    if dist(hrp) > 30 then
        dbg("draco","approaching Statue @ " .. math.floor(hrp.Position.X) .. "," .. math.floor(hrp.Position.Z),true)
        tween(hrp.Position + Vector3.new(0, 3, 5), S.TweenSpeed or 170)
        task.wait(1.5); return
    end
    dbg("draco","firing DracoTrial()",true)
    local ok, r = pcall(function() return X.IS(DracoTrial) end)
    if ok then notify("Draco", "Trial started!", 5) end
    task.wait(3)
end

--==[ RAIDS v4 ]==--
local RaidCtl = {raiding = false}
if RS.Remotes:FindFirstChild("Raids") then
    trackConn(RS.Remotes.Raids.OnClientEvent:Connect(function(a)
        RaidCtl.raiding = (a == "StartTimer")
        dbg("raid","state: " .. tostring(a), true)
    end))
end
local function usableFruit()
    if not IRS then return end
    for _, v in IRS:GetItems(KEYS.QUANTITY) do
        local item = MATCH(v.ItemId)._ok
        if item.Display.Category == "Blox Fruit" and item.Quality.MoneyPrice < 1000000 then return item.Index.StorageKey end
    end
end
--==[ SLOW-PUNCH KILL - locked hover, no gravity fall, per-hit server register ]==--
-- old version: set CFrame once per hit, gap between hits = gravity pulls you down = damage
-- fixed version: RenderStepped lock on CFrame + PlatformStand = TRUE so no fall physics
local function slowPunchTarget(target, maxWait)
    if not target or not target:FindFirstChild("HumanoidRootPart") then return false end
    maxWait = maxWait or 6
    local hum = target:FindFirstChild("Humanoid")
    if not hum or hum.Health <= 0 then return false end
    local hrp = target.HumanoidRootPart
    local offset = Vector3.new(0, S.AttackHeight or 15, S.AttackOffset or 4)
    -- move into position first
    tween(hrp.Position + offset, S.TweenSpeed or 170)
    local t0 = tick()
    while dist(hrp) > 40 and (tick() - t0) < 3 do
        if X.Killed or hum.Health <= 0 then return hum.Health <= 0 end
        task.wait(0.05)
    end
    -- equip based on raid weapon choice (Melee default, Sword if user picks)
    equipByTooltip(F.RaidWeapon or "Melee")
    pcall(sethiddenproperty, LP, "SimulationRadius", math.huge)
    -- LOCK character above target - no gravity, no fall
    local _, r, h = getChar()
    if not r or not h then return false end
    h.PlatformStand = true  -- disable physics/walk - no gravity acts
    local lockConn = RunService.Heartbeat:Connect(function()
        if not hrp.Parent or hum.Health <= 0 or X.Killed then return end
        local c, r2 = getChar()
        if r2 and hrp.Parent then
            r2.CFrame = CFrame.new(hrp.Position + offset)
            r2.AssemblyLinearVelocity = Vector3.new()
            r2.AssemblyAngularVelocity = Vector3.new()
        end
    end)
    local punchDelay = S.RaidPunchDelay or 0.15
    X._raidAtk = X._raidAtk or getgenv().xSern_newAttacker("raid", {
        -- raids: M1 only with the locked Raid Weapon (Melee or Sword), no skills
        weapon = function() return F.RaidWeapon or "Melee" end, skills = function() return false end})
    local t1 = tick()
    while hum and hum.Health > 0 and (tick() - t1) < maxWait and not X.Killed do
        pcall(X._raidAtk.hit, hrp.Position)
        task.wait(punchDelay)
    end
    lockConn:Disconnect()
    if h and h.Parent then h.PlatformStand = false end
    return hum and hum.Health <= 0
end

--==[ ISLAND-TO-ISLAND for raids (from recon Locations.Island 1..5) ]==--
-- confirmed from recon: Island 1..4 at X=~82700-82900 in raid dimension

local function autoDarkRaid()
    X.probe("raid", "raiding=%s summonedAt=%s microchip=%s beli=%d sea=%s", tostring(RaidCtl.raiding), tostring(X._raidSummonedAt),
        tostring(hasItem("Special Microchip")), LP.Data.Beli.Value, World.Current())
    -- BLOCK: just finished a raid, don't re-enter for 30s
    if X._raidEndedAt and (tick() - X._raidEndedAt) < 30 then
        dbg("raid","post-raid cooldown (" .. math.floor(30 - (tick() - X._raidEndedAt)) .. "s left)")
        task.wait(2)
        return
    end
    -- prevent re-summoning: if we already summoned recently, just WAIT for raid to start
    if X._raidSummonedAt and (tick() - X._raidSummonedAt) < 60 then
        if RaidCtl.raiding then
            -- raid started! proceed to combat below
        else
            dbg("raid","waiting for teleport to raid dim... (" .. math.floor(tick() - X._raidSummonedAt) .. "s)")
            task.wait(1)
            return
        end
    end
    if not RaidCtl.raiding then
        -- prep dungeon
        if not hasItem("Special Microchip") then
            if LP.Data.Beli.Value >= 100000 then
                pcall(function() X.CF("RaidsNpc", "Select", "Dark") end)
            else
                local fruit = usableFruit()
                if fruit then pcall(function() X.CF("LoadFruit", fruit) end); task.wait(0.5)
                    pcall(function() X.CF("RaidsNpc", "Select", "Dark") end)
                end
            end
        end
        -- summon via exact recon-confirmed path
        if World.Sea2() then
            local ci = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("CircleIsland")
            if ci and ci:FindFirstChild("RaidSummon2") then
                local cd = ci.RaidSummon2:FindFirstChildWhichIsA("ClickDetector", true)
                if cd then pcall(fireclickdetector, cd) end
            end
        elseif World.Sea3() then
            tweenWait(Vector3.new(-5018, 315, -2828), S.TweenSpeed or 170); task.wait(1)
            -- EXACT path from recon: Workspace.Map.Boat Castle.RaidSummon2.Button.Main.ClickDetector
            local bc = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("Boat Castle")
            local rs = bc and bc:FindFirstChild("RaidSummon2")
            local btn = rs and rs:FindFirstChild("Button")
            local main = btn and btn:FindFirstChild("Main")
            local cd = main and main:FindFirstChildWhichIsA("ClickDetector")
            if cd then
                pcall(fireclickdetector, cd)
                X._raidSummonedAt = tick()  -- block re-summon for 60s
                dbg("raid","summon clicked, waiting teleport", true)
            end
        end
        local t0 = tick()
        repeat task.wait(0.25) until RaidCtl.raiding or (tick() - t0) >= 60
        if not RaidCtl.raiding then
            dbg("raid","summon timeout, aborting raid cycle", true)
            X._raidSummonedAt = nil
            return
        end
    end
    -- raid active: STRICT target filter — only real raid enemies, never NPCs
    local wasRaiding = true
    pcall(sethiddenproperty, LP, "SimulationRadius", math.huge)
    local function isValidRaidEnemy(v)
        if not v or not v.Parent then return false end
        if v.Parent.Name ~= "Enemies" then return false end  -- must be in workspace.Enemies
        if CS:HasTag(v, "NPC") then return false end
        if v.Name:find("MISC") or v.Name:find("Shopkeeper") or v.Name:find("Dealer") or v.Name:find("Vendor") then return false end
        local hrp = v:FindFirstChild("HumanoidRootPart")
        local hum = v:FindFirstChild("Humanoid")
        if not hrp or not hum then return false end
        if hum.Health <= 0 then return false end
        if hum.MaxHealth < 500 then return false end  -- safezone NPCs have low HP
        return true
    end
    local currentIslandIdx = 1
    local noEnemyTicks = 0
    while RaidCtl.raiding and F.Raid_Dark and not X.Killed do
        -- find NEAREST valid enemy
        local best, bd
        for _, v in safeEnemies() do
            if isValidRaidEnemy(v) then
                local d = dist(v.HumanoidRootPart)
                if not bd or d < bd then best, bd = v, d end
            end
        end
        if best then
            noEnemyTicks = 0
            dbg("raid","target: " .. best.Name .. " (maxhp " .. math.floor(best.Humanoid.MaxHealth) .. ") @ " .. math.floor(bd), true)
            slowPunchTarget(best, 8)
        else
            if not RaidCtl.raiding then
                dbg("raid","raid ended during combat", true)
                break
            end
            noEnemyTicks = noEnemyTicks + 1
            if noEnemyTicks >= 2 then
                -- Islands coords change per raid - re-read them FRESH every time
                currentIslandIdx = (currentIslandIdx % 5) + 1
                local wo = workspace:FindFirstChild("_WorldOrigin")
                local locs = wo and wo:FindFirstChild("Locations")
                local isl = locs and locs:FindFirstChild("Island " .. currentIslandIdx)
                if isl and isl:IsA("BasePart") and RaidCtl.raiding then
                    local pos = isl.Position  -- fresh read, this raid's coords
                    dbg("raid","Island " .. currentIslandIdx .. " @ " .. math.floor(pos.X) .. "," .. math.floor(pos.Y) .. "," .. math.floor(pos.Z), true)
                    tweenWait(pos + Vector3.new(0, 30, 0), S.TweenSpeed or 170)
                    task.wait(1)  -- let enemies stream
                else
                    dbg("raid","Island " .. currentIslandIdx .. " missing, retry", true)
                    task.wait(2)
                end
                noEnemyTicks = 0
            else
                dbg("raid","no enemies here, waiting...", true)
                task.wait(1)
            end
        end
        task.wait(0.1)
    end
    X._raidSummonedAt = nil  -- allow next raid summon
    X._raidEndedAt = tick()  -- 30s cooldown before next raid
    dbg("raid","loop ended, 30s cooldown", true)
    U.sendHook("Raid", "raid finished", 15105570)
    -- DO NOT disable Raid_Dark toggle - user wants auto-re-raid
    -- but use cooldown to prevent tweening to stale Island coords during dim-transition
end

--==[ STATS / HAKI ]==--
-- auto stats with weight-based distribution per priority
local function autoStats()
    local pts = LP.Data.Points.Value
    if pts <= 0 then return end
    local prio = F.StatPriority or "Melee"
    -- weights per priority: {Melee, Defense, Sword, Gun, DevilFruit}
    local weights = {
        ["Melee"]  = {Melee=4, Defense=1},
        ["Sword"]  = {Sword=4, Defense=1},
        ["Gun"]    = {Gun=4, Defense=1},
        ["Fruit"]  = {DevilFruit=4, Defense=1},
        ["Balanced"] = {Melee=2, Defense=2, Sword=1},
    }
    local w = weights[prio] or weights.Melee
    local totalW = 0; for _, v in pairs(w) do totalW = totalW + v end
    for stat, weight in pairs(w) do
        local allocation = math.floor(pts * weight / totalW)
        if allocation > 0 then
            pcall(function() X.CF("AddPoint", stat, allocation) end)
        end
    end
end
local function buyHaki()
    local c = LP.Character; if not c then return end
    local beli = LP.Data.Beli.Value
    if not CS:HasTag(c, "Buso")  and beli >= 25000  then pcall(function() X.CF("BuyHaki","Buso")  end) end
    if not CS:HasTag(c, "Geppo") and beli >= 10000  then pcall(function() X.CF("BuyHaki","Geppo") end) end
    if not CS:HasTag(c, "Soru")  and beli >= 100000 then pcall(function() X.CF("BuyHaki","Soru")  end) end
end

--==[ CODES ]==--
local redeem
do
    local CODES = {"EASTEREXP","XMASEXP","SNOWDAY","HOHOHO","FROSTEXP","SANTA2026","CHRISTMASUPDATE","XMAS2026","KRAMPUS2026","SLEIGH","FESTIVE",
        "kittgaming","Sub2UncleKizaru","TantaiGaming","StrawHatMaine","Axiore","Magicbus","Starcodeheo","Bluxxy","Enyu_is_Pro","JCWK",
        "Sub2CaptainMaui","Sub2Fer999","Sub2NoobMaster123","Sub2Daigrock","Sub2OfficialNoobie","TheGreatAce"}
    redeem = function()
        for _, c in CODES do pcall(function() X.IS(RS.Remotes.Redeem, c) end) end
        dbg("code","attempted " .. #CODES .. " codes")
    end
end

--==[ ESP - safe, interval-based ]==--
function U.clearESPTag(tag)
    pcall(function()
        for _, m in workspace:GetDescendants() do
            if m and m.Name == tag and (m:IsA("Highlight") or m:IsA("BillboardGui")) then m:Destroy() end
        end
    end)
    pcall(function()
        for _, p in Players:GetPlayers() do
            if p.Character then
                for _, m in p.Character:GetDescendants() do
                    if m and m.Name == tag then m:Destroy() end
                end
            end
        end
    end)
end
function U.mkESP(obj, text, color, tag)
    if not obj then return end
    if not (obj:IsA("Model") or obj:IsA("BasePart")) then return end
    -- find existing BillboardGui + Highlight separately (same tag name)
    local existingBG, existingHL
    for _, c in obj:GetChildren() do
        if c.Name == tag then
            if c:IsA("BillboardGui") then existingBG = c
            elseif c:IsA("Highlight") then existingHL = c end
        end
    end
    if existingBG then
        -- update text + color each tick (fixes stale distance)
        local tl = existingBG:FindFirstChildOfClass("TextLabel")
        if tl then
            tl.Text = text
            tl.TextColor3 = color
        end
        -- re-adornee if PrimaryPart changed (character respawn etc)
        if obj:IsA("Model") and existingBG.Adornee == nil then
            existingBG.Adornee = obj.PrimaryPart or obj:FindFirstChild("HumanoidRootPart") or obj:FindFirstChildWhichIsA("BasePart")
        end
        if existingHL then existingHL.FillColor = color end
        return
    end
    pcall(function()
        local h = Instance.new("Highlight")
        h.Name = tag; h.FillColor = color; h.OutlineColor = Color3.new(1,1,1)
        h.FillTransparency = 0.6; h.OutlineTransparency = 0
        h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        h.Parent = obj
        local bg = Instance.new("BillboardGui")
        bg.Name = tag
        bg.Adornee = (obj:IsA("Model") and (obj.PrimaryPart or obj:FindFirstChild("HumanoidRootPart") or obj:FindFirstChildWhichIsA("BasePart"))) or obj
        bg.Size = UDim2.new(0, 200, 0, 40); bg.AlwaysOnTop = true
        bg.StudsOffset = Vector3.new(0, 3, 0); bg.Parent = obj
        local tl = Instance.new("TextLabel", bg)
        tl.Size = UDim2.new(1,0,1,0); tl.BackgroundTransparency = 1
        tl.Text = text; tl.TextColor3 = color; tl.TextStrokeTransparency = 0
        tl.Font = Enum.Font.GothamBold; tl.TextSize = 13
    end)
end
local ESPThread
function U.startESP()
    if ESPThread then return end
    ESPThread = trackThread(task.spawn(function()
        while not X.Killed do
            if not F.ESPMaster then task.wait(0.5); continue end
            pcall(function()
            if F.ESPPlayers then
                for _, p in Players:GetPlayers() do
                    if p ~= LP and p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
                        local _, r = getChar()
                        if r then
                            local d = math.floor((p.Character.HumanoidRootPart.Position - r.Position).Magnitude)
                            U.mkESP(p.Character, p.Name .. " [" .. d .. "]", Color3.fromRGB(255,80,80), "xSernESP_Player")
                        end
                    end
                end
            end
            if F.ESPChests then
                for _, v in workspace:GetDescendants() do
                    if v and (v.Name == "Chest1" or v.Name == "Chest2" or v.Name == "Chest3") and v:IsA("BasePart") then
                        U.mkESP(v, "Chest " .. v.Name:sub(-1), Color3.fromRGB(255,215,0), "xSernESP_Chest")
                    end
                end
            end
            if F.ESPFruits then
                for _, v in workspace:GetChildren() do
                    if v.Name and v.Name:find("Fruit") and v.Name ~= "Fruit " then
                        U.mkESP(v, v.Name, Color3.fromRGB(80,255,255), "xSernESP_Fruit")
                    end
                end
            end
            if F.ESPBosses then
                for _, v in safeEnemies() do
                    if v:FindFirstChild("Humanoid") and v.Humanoid.MaxHealth >= 10000 then
                        U.mkESP(v, v.Name .. " [" .. math.floor(v.Humanoid.Health) .. "]", Color3.fromRGB(255,0,255), "xSernESP_Boss")
                    end
                end
            end
            if F.ESPGifts then
                for _, f in {workspace:FindFirstChild("ChristmasGiftBoxes"), workspace:FindFirstChild("ChristmasGiftSacks")} do
                    for _, v in safeChildren(f) do
                        if v:IsA("Model") then U.mkESP(v, "Gift", Color3.fromRGB(255,80,80), "xSernESP_Gift") end
                    end
                end
            end
            end)
            task.wait(S.ESPInterval or 0.2)
        end
    end))
end
function U.stopESP()
    if ESPThread then pcall(function() task.cancel(ESPThread) end); ESPThread = nil end
    for _, t in {"xSernESP_Player","xSernESP_Chest","xSernESP_Fruit","xSernESP_Boss","xSernESP_Gift"} do U.clearESPTag(t) end
end

--==[ SERVER / UTIL ]==--
function U.rejoin() TPS:TeleportToPlaceInstance(game.PlaceId, game.JobId, LP) end
function U.hopLow(max)
    max = max or 5
    for i = 1, 50 do
        local ok, srv = pcall(function() return RS.__ServerBrowser:InvokeServer(i) end)
        if ok and type(srv) == "table" then
            for id, v in srv do
                if v.Count and v.Count <= max then return RS.__ServerBrowser:InvokeServer("teleport", id) end
            end
        end
    end
end

--==[ WEBHOOK ]==--
function U.sendHook(title, desc, color)
    if X.Webhook.url == "" then return end
    local body = {username="xSerndev", embeds={{title=title, description=desc, color=color or 5814783, footer={text=LP.Name .. " | " .. os.date("%H:%M:%S")}}}}
    local req = http_request or request or (syn and syn.request) or (fluxus and fluxus.request)
    if not req then return end
    pcall(function() req({Url=X.Webhook.url, Method="POST", Headers={["Content-Type"]="application/json"}, Body=HttpService:JSONEncode(body)}) end)
end

--==[ ANTI AC + ANTI AFK (silent) ]==--
-- BLOCKED REMOTES = outbound calls that trigger server teleport-snap-back + ban detection
-- found via reverse engineering: CheckTeleportGlitchFix, Validator, Validator2, ClientLoDPosition
safe("init", function()
    assert(getrawmetatable and hookmetamethod)
    -- ALWAYS blocked: pure anti-cheat/ban remotes (safe to always drop)
    local alwaysBlocked = {
        CheckTeleportGlitchFix = true,
        TeleportDetect         = true,
        CHECKER_1              = true,
        CHECKER                = true,
        GUI_CHECK              = true,
        OneMoreTime            = true,
        checkingSPEED          = true,
        BANREMOTE              = true,
        PERMAIDBAN             = true,
        KICKREMOTE             = true,
        BR_KICKPC              = true,
        BR_KICKMOBILE          = true,
    }
    -- CONDITIONAL blocked: ONLY during sail/sea-event modes
    -- ClientLoDPosition + Validator stream position/aim data
    -- blocking them unconditionally breaks skill aim (attacks snap to camera)
    -- v6.5: EMPTY. U31 CombatController fires Validator2 with every hit; blocking it killed all damage at sea.
    local conditionalBlocked = {}
    local function isInSailMode()
        return F.AutoSeaEvent or F.AutoLeviathanOnly or F.AutoFrozenDim
               or F.AutoRetrieveHeart or F.AutoLair or F.AutoKitsuneIsland
               or F.AutoPrehistoricIsland or F.AutoMirageIsland or F.AutoTreasureIsland
    end
    local old
    old = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
        if X.Killed then return old(self, ...) end
        local method = getnamecallmethod and getnamecallmethod() or ""
        if (method == "FireServer" or method == "InvokeServer") and self and self.Name then
            local nm = self.Name
            if alwaysBlocked[nm] then return end
            if conditionalBlocked[nm] and isInSailMode() then return end
        end
        return old(self, ...)
    end))
    dbg("init","anti-TP: always-block pure ban remotes, conditional-block pos stream only during sail", true)
end)

local antiAfkConn
function U.enableAntiAFK()
    if antiAfkConn then return end
    antiAfkConn = LP.Idled:Connect(function()
        local vu = game:GetService("VirtualUser")
        pcall(function() vu:CaptureController(); vu:ClickButton2(Vector2.new()) end)
    end)
    trackConn(antiAfkConn)
end
function U.disableAntiAFK()
    if antiAfkConn then pcall(function() antiAfkConn:Disconnect() end); antiAfkConn = nil end
end

--==[ NO-COLLIDE - only during travel, not idle ]==--
trackConn(RunService.Stepped:Connect(function()
    if X.Killed then return end
    if not travelMode then
        if X._charNoCollide then
            X._charNoCollide = false
            local c0 = LP.Character
            if c0 then for _, p in c0:GetDescendants() do
                if p:IsA("BasePart") and (p.Name:find("Torso") or p.Name == "Head") then p.CanCollide = true end
            end end
        end
        return
    end
    local _, _, hh = getChar()
    if hh and hh.SeatPart then return end  -- seated on boat: keep collision
    X._charNoCollide = true
    local c = LP.Character
    if c then for _, p in c:GetDescendants() do if p:IsA("BasePart") and p.CanCollide then p.CanCollide = false end end end
end))

--==[ WASD MACRO - pure VirtualInputManager keyboard sail ]==--
-- From Input.lua: GetMoveVector() reads actual keyboard W/A/S/D state
-- Driving.produce only runs if ServerSeatOccupant attribute = LP.UserId
-- This macro fires REAL keypresses, game handles everything natively.
getgenv().xSern_WASDMacro = (function()
    local VIM = game:GetService("VirtualInputManager")
    local Players = game:GetService("Players")
    local LP = Players.LocalPlayer
    local held = {W=false, A=false, S=false, D=false}
    local targetPos = nil
    local running = false
    local lastLog = 0

    local function key(k, down)
        if held[k] == down then return end
        held[k] = down
        pcall(function()
            VIM:SendKeyEvent(down, Enum.KeyCode[k], false, game)
        end)
    end

    local function releaseAll()
        for k in pairs(held) do key(k, false) end
    end

    local function pressOnly(set)
        local wanted = {}
        for _, k in ipairs(set) do wanted[k] = true end
        for k in pairs(held) do
            if not wanted[k] then key(k, false) end
        end
        for k in pairs(wanted) do key(k, true) end
    end

    local function findBoat()
        local char = LP.Character
        if not char then return nil, nil end
        local h = char:FindFirstChildOfClass("Humanoid")
        if h and h.SeatPart then
            local seat = h.SeatPart
            local b = seat
            while b and b.Parent ~= workspace do b = b.Parent end
            if b and b:IsA("Model") then
                local eng = b:FindFirstChild("Engine") or b.PrimaryPart or b:FindFirstChildWhichIsA("BasePart")
                return b, eng
            end
        end
        return nil, nil
    end

    local function obstacleCast(boat, pos, dir, dist)
        local rp = RaycastParams.new()
        rp.FilterType = Enum.RaycastFilterType.Exclude
        rp.FilterDescendantsInstances = {boat, LP.Character or Instance.new("Model")}
        local hit = workspace:Raycast(pos + Vector3.new(0, 3, 0), dir.Unit * dist, rp)
        if hit and hit.Instance then
            local nm = hit.Instance.Name:lower()
            if nm:find("water") or nm:find("terrain") or nm:find("ocean") then
                return dist, false
            end
            return (hit.Position - pos).Magnitude, true
        end
        return dist, false
    end

    local function step()
        if not targetPos then releaseAll(); return end
        local bh0 = getgenv().xSern_BoatHack
        if bh0 and bh0.inputHooked then releaseAll(); return end  -- hook drives sampleAxes(); don't double-steer
        local boat, engine = findBoat()
        if not boat or not engine then releaseAll(); return end
        local pos = engine.Position
        local look = engine.CFrame.LookVector
        local flatLook = Vector3.new(look.X, 0, look.Z)
        if flatLook.Magnitude < 0.01 then releaseAll(); return end
        flatLook = flatLook.Unit

        -- TIKI EXIT: als in tiki zone, stuur naar volgende recorded waypoint
        local effTarget = targetPos
        if getgenv().xSern_tikiExit and getgenv().xSern_tikiExit.getActiveWaypoint then
            local wp = getgenv().xSern_tikiExit.getActiveWaypoint(pos)
            if wp then effTarget = wp end
        end

        local to = Vector3.new(effTarget.X - pos.X, 0, effTarget.Z - pos.Z)
        if to.Magnitude < 150 then
            pressOnly({})
            return
        end
        local toUnit = to.Unit

        -- angle error: +ve = target is to the right, -ve = left
        local cross = flatLook.X * toUnit.Z - flatLook.Z * toUnit.X
        local dot = flatLook.X * toUnit.X + flatLook.Z * toUnit.Z
        local angleErr = math.atan2(cross, dot)

        -- obstacle avoidance: cast forward + 30° sides
        local centerD, centerBlock = obstacleCast(boat, pos, flatLook, 250)
        local keys = {"W"}
        local override = nil

        if centerBlock and centerD < 200 then
            -- pick clearer side
            local leftDir = Vector3.new(flatLook.X * math.cos(-math.rad(45)) - flatLook.Z * math.sin(-math.rad(45)),
                                        0,
                                        flatLook.X * math.sin(-math.rad(45)) + flatLook.Z * math.cos(-math.rad(45)))
            local rightDir = Vector3.new(flatLook.X * math.cos(math.rad(45)) - flatLook.Z * math.sin(math.rad(45)),
                                         0,
                                         flatLook.X * math.sin(math.rad(45)) + flatLook.Z * math.cos(math.rad(45)))
            local leftD = obstacleCast(boat, pos, leftDir, 400)
            local rightD = obstacleCast(boat, pos, rightDir, 400)
            if leftD > rightD then
                override = "A"
            else
                override = "D"
            end
        end

        if override then
            table.insert(keys, override)
        elseif math.abs(angleErr) > math.rad(5) then
            if cross > 0 then
                table.insert(keys, "D")  -- target is to right
            else
                table.insert(keys, "A")  -- target is to left
            end
        end

        pressOnly(keys)

        if tick() - lastLog > 2 then
            lastLog = tick()
            local pressed = ""
            for k, v in pairs(held) do if v then pressed = pressed .. k end end
            if X.logAllowed("") then print(string.format("[WASD] keys=[%s] angErr=%.1f° distToTgt=%d obst=%s(%d)",
                pressed, math.deg(angleErr), math.floor(to.Magnitude),
                tostring(centerBlock), math.floor(centerD))) end
        end
    end

    local function startLoop()
        if running then return end
        running = true
        task.spawn(function()
            while running do
                task.wait(0.1)
                pcall(step)
            end
            releaseAll()
        end)
    end

    return {
        setTarget = function(v)
            targetPos = v
            -- also arm the Input hook (for Driving.produce path)
            local bh = getgenv().xSern_BoatHack
            if bh then
                bh.sailTarget = v
                bh.autoSteer = true
            end
            startLoop()
        end,
        clearTarget = function()
            targetPos = nil
            local bh = getgenv().xSern_BoatHack
            if bh then
                bh.sailTarget = nil
                bh.autoSteer = false
            end
            releaseAll()
        end,
        stop = function()
            targetPos = nil
            running = false
            releaseAll()
        end,
        isActive = function() return running and targetPos ~= nil end,
        releaseAll = releaseAll,
    }
end)()

--==[ TIKI EXIT PATH - recorded manual sail out of tiki sluis ]==--
getgenv().xSern_tikiExit = (function()
    local Path = {
        Vector3.new(-17013.8, 23.9, 440.4),
        Vector3.new(-17013.8, 23.9, 440.3),
        Vector3.new(-17018.8, 23.9, 438.3),
        Vector3.new(-17034.5, 23.9, 431.4),
        Vector3.new(-17060.7, 23.9, 423.9),
        Vector3.new(-17095.5, 23.9, 420.3),
        Vector3.new(-17135.9, 23.9, 425.4),
        Vector3.new(-17169.4, 23.9, 448.8),
        Vector3.new(-17195.5, 23.9, 483.7),
        Vector3.new(-17223.1, 24.0, 521.2),
        Vector3.new(-17255.3, 23.9, 561.3),
        Vector3.new(-17296.7, 23.9, 595.3),
        Vector3.new(-17333.2, 23.9, 639.3),
        Vector3.new(-17373.4, 23.9, 681.4),
        Vector3.new(-17428.8, 23.9, 699.6),
        Vector3.new(-17486.3, 23.9, 718.7),
        Vector3.new(-17545.0, 24.0, 737.1),
        Vector3.new(-17602.5, 24.0, 755.0),
        Vector3.new(-17664.8, 24.0, 774.1),
        Vector3.new(-17727.7, 24.0, 793.3),
    }
    local EXIT_END = Path[#Path]  -- (-17727, 793) in open water
    return {
        path = Path,
        exitEnd = EXIT_END,
        -- true als boot nog in tiki zone zit (binnen 2000 studs van eerste waypoint, en nog niet voorbij exit end)
        needsExit = function(boatPos)
            if not boatPos then return false end
            local toFirst = (Vector2.new(boatPos.X, boatPos.Z) - Vector2.new(Path[1].X, Path[1].Z)).Magnitude
            local toEnd = (Vector2.new(boatPos.X, boatPos.Z) - Vector2.new(EXIT_END.X, EXIT_END.Z)).Magnitude
            return toFirst < 2000 and toEnd > 500
        end,
        -- DISABLED: tween put boat under water, char drowns. WASD only now.
        doExit = function(boat, abortCheck) return end,
        -- WASD waypoint targets: Input.sample hook steert naar deze reeks
        getActiveWaypoint = function(boatPos)
            if not boatPos then return nil end
            local p2 = Vector2.new(boatPos.X, boatPos.Z)
            local toFirst = (p2 - Vector2.new(Path[1].X, Path[1].Z)).Magnitude
            local G = getgenv()
            -- route finished: stay OFF until boat is far away (re-arms on next departure from the dock)
            if G.xSern_tikiDone then
                if toFirst > 2500 or toFirst < 40 then G.xSern_tikiDone = nil end
                return nil
            end
            if toFirst >= 2000 then G.xSern_tikiIdx = nil; return nil end
            local idx = G.xSern_tikiIdx
            if not idx then
                local bd; idx = 1
                for i, wp in Path do
                    local d = (p2 - Vector2.new(wp.X, wp.Z)).Magnitude
                    if not bd or d < bd then bd, idx = d, i end
                end
            end
            -- advance by PROGRESS, not by radius: passed waypoint i when we're past it along segment i -> i+1
            while idx < #Path do
                local a2 = Vector2.new(Path[idx].X, Path[idx].Z)
                local b2 = Vector2.new(Path[idx + 1].X, Path[idx + 1].Z)
                local seg = b2 - a2
                local passed = seg.Magnitude > 0 and (p2 - a2):Dot(seg) / seg.Magnitude >= seg.Magnitude * 0.5
                if (p2 - a2).Magnitude < 80 or passed then idx += 1 else break end
            end
            G.xSern_tikiIdx = idx
            local last = Path[#Path]
            local beyondEnd = (p2 - Vector2.new(Path[#Path - 1].X, Path[#Path - 1].Z)):Dot(
                Vector2.new(last.X - Path[#Path - 1].X, last.Z - Path[#Path - 1].Z)) > 0
            if idx >= #Path and (beyondEnd or (p2 - Vector2.new(last.X, last.Z)).Magnitude < 150) then
                G.xSern_tikiDone, G.xSern_tikiIdx = true, nil
                return nil  -- out of the sluice: hand over to danger steering
            end
            return Path[math.min(idx + 1, #Path)]
        end,
    }
end)()

--==[ BG LOOPS ]==--
-- STUCK ESCAPE: CollisionGroup noclip + velocity push + CFrame bump
getgenv().xSern_stuckEscape = (function()
    local PS = game:GetService("PhysicsService")
    pcall(function() PS:RegisterCollisionGroup("xSernNoclip") end)
    pcall(function() PS:CollisionGroupSetCollidable("xSernNoclip", "Default", false) end)
    return {
        apply = function(b, enable)
            if not b then return end
            for _, p in b:GetDescendants() do
                if p:IsA("BasePart") then
                    pcall(function()
                        p.CollisionGroup = enable and "xSernNoclip" or "Default"
                        p.CanCollide = not enable
                    end)
                end
            end
        end
    }
end)()
-- STUCK ESCAPE (v6.6): after 3 s without progress, scan 16 headings around the boat for open water,
-- back off straight for 1.5 s, then drive to the most open point (biased toward the real target) for 5/8/12 s.
-- Each retry excludes the heading that already failed. Resets after 10 s of normal movement.
do
    local function escapeScan(b, cur, target, avoidDirs)
        local map = workspace:FindFirstChild("Map")
        local rp = RaycastParams.new()
        rp.FilterType = Enum.RaycastFilterType.Include
        rp.FilterDescendantsInstances = map and {workspace.Terrain, map} or {workspace.Terrain}
        rp.IgnoreWater = true
        local waterY = X.seaY()
        local function clear(dir, len)
            local best = len
            for _, hgt in ipairs({1.5, 6, 18}) do
                local o = Vector3.new(cur.X, waterY + hgt, cur.Z)
                local h = workspace:Raycast(o, dir * len, rp)
                if h and h.Normal.Y < 0.8 then best = math.min(best, (h.Position - o).Magnitude) end
            end
            return best
        end
        local toT = target and Vector3.new(target.X - cur.X, 0, target.Z - cur.Z)
        toT = toT and toT.Magnitude > 1 and toT.Unit or nil
        local bestDir, bestScore, bestClear
        for i = 0, 15 do
            local a = math.rad(i * 22.5)
            local dir = Vector3.new(math.cos(a), 0, math.sin(a))
            local skip = false
            for _, ad in avoidDirs do if dir:Dot(ad) > 0.7 then skip = true; break end end
            if not skip then
                local c = clear(dir, 600)
                local score = c + (toT and dir:Dot(toT) * 150 or 0)
                if c >= 150 and (not bestScore or score > bestScore) then bestDir, bestScore, bestClear = dir, score, c end
            end
        end
        return bestDir, bestClear
    end
    trackThread(task.spawn(function()
        while not X.Killed do
            task.wait(1)
            if not (BoatHack.sailTarget and BoatHack.autoSteer) then
                X._lastBoatPos, X._stuckCount, X._escapeTries, X._escapePoint = nil, 0, 0, nil
            else
                local b = myBoat(); local engine = b and pickBoatPivot(b)
                if engine then
                    local pos = engine.Position
                    X._stuckSamples = X._stuckSamples or {}
                    table.insert(X._stuckSamples, {t = tick(), p = pos})
                    while #X._stuckSamples > 0 and tick() - X._stuckSamples[1].t > 3.2 do table.remove(X._stuckSamples, 1) end
                    local old = X._stuckSamples[1]
                    local moved = old and (pos - old.p).Magnitude or 999
                    local escaping = (X._escapeUntil or 0) > tick() or (X._reverseUntil or 0) > tick()
                    -- a boat that stands still because we're fighting or not at the helm isn't stuck
                    -- (no SeatPart check: Blox boats seat via ServerSeat, so SeatPart is often nil even at the helm,
                    --  which silently disabled stuck detection)
                    if tick() - (X._seaFightAt or 0) < 5 or X._retreating then X._stuckSamples = {}; old = nil end
                    if old and tick() - old.t >= 2.8 and moved < 40 and not escaping then
                        X._stuckCount = (X._stuckCount or 0) + 1
                        local te = getgenv().xSern_tikiExit
                        local inSluice = te and te.needsExit and te.needsExit(pos)
                        local seatedFor = tick() - (X._seatedAt or 0)
                        dbg("sail", "STUCK #" .. X._stuckCount .. " (moved " .. math.floor(moved) .. " studs in 3s)", true)
                        if not inSluice and seatedFor > 12 then
                            X._escapeTries = (X._escapeTries or 0) + 1
                            X._escapeAvoid = X._escapeAvoid or {}
                            local look = engine.CFrame.LookVector
                            table.insert(X._escapeAvoid, Vector3.new(look.X, 0, look.Z).Unit)  -- the heading that just failed
                            local dir, c = escapeScan(b, pos, BoatHack.sailTarget, X._escapeAvoid)
                            if not dir then X._escapeAvoid = {}; dir, c = escapeScan(b, pos, BoatHack.sailTarget, {}) end
                            if dir then
                                local dur = ({5, 8, 12})[math.min(X._escapeTries, 3)]
                                X._reverseUntil = tick() + 1.5
                                X._escapePoint = pos + dir * math.min(c, 500)
                                X._escapeUntil = tick() + 1.5 + dur
                                X._dDir_sea, X._dDir_levi, X._dDir_frozen = nil, nil, nil
                                BoatHack._avoidSide = nil
                                dbg("sail", string.format("ESCAPE try %d: reverse 1.5s, then %ds toward open water %s (clear %.0f studs)",
                                    X._escapeTries, dur, X.ser(X._escapePoint), c), true)
                            else
                                X._reverseUntil = tick() + 2.5
                                dbg("sail", "ESCAPE: no open heading found, reversing 2.5s", true)
                            end
                            X._stuckSamples = {}
                        end
                    elseif moved >= 40 and not escaping then
                        X._stuckCount = 0
                        if (X._lastGoodMove or 0) == 0 then X._lastGoodMove = tick() end
                        if tick() - X._lastGoodMove > 10 then X._escapeTries, X._escapeAvoid, X._escapePoint = 0, {}, nil end
                    end
                    if moved < 40 then X._lastGoodMove = 0 end
                end
            end
        end
    end))
end
trackThread(task.spawn(function() while not X.Killed do task.wait(2.5) if F.AutoDodge and alive() then pcall(function() CommE:FireServer("Dodge", nil, 30, true, workspace:GetServerTimeNow()) end) end end end))
trackThread(task.spawn(function() while not X.Killed do task.wait(1) if F.AutoStats then autoStats() end end end))
-- auto secret levels loop (every 5s)
trackThread(task.spawn(function()
    while not X.Killed do
        task.wait(5)
        if F.AutoSecretLevels and alive() then safe("secret", autoSecretLevels) end
    end
end))
-- auto prospector drill loop
trackThread(task.spawn(function()
    while not X.Killed do
        task.wait(1)
        if F.AutoProspector and alive() then safe("prospector", getgenv().xSern_autoProspector) end
    end
end))
-- auto-redeem at start removed (v6.5): use Main > Redeem All Codes

--==[ LAIRS — Update 31 Cave Dungeons ]==--
-- VERIFIED (xsern_full_re 2026-12-27): Controllers/CaveEntryController.lua, Modules/CaveDungeon.lua
--   gates   = BaseParts tagged "CaveGate" (CollectionService), attr "RiftKind"
--   remote  = Net "RE/CaveGate": server -> client view table {blocked, lock, leaving, out} / true on enter-accepted
--             client -> server FireServer("Enter") or FireServer("Leave") (only after a view with .leaving)
--   inside  = CaveController:Holds(hrpPos); CaveController:GetSnapshot() -> {dungeon, caveId, name}
-- ASSUMED: lair enemies live in workspace.Enemies (not confirmed in dump). RF/CaveDungeonAction args UNKNOWN -> unused.
do
    local Net = RS:FindFirstChild("Modules") and RS.Modules:FindFirstChild("Net")
    local CaveGateRE = Net and Net:FindFirstChild("RE/CaveGate")
    local CaveCtl
    pcall(function() CaveCtl = require(RS.Controllers.CaveController) end)
    local view, viewAt = nil, 0
    if CaveGateRE then
        trackConn(CaveGateRE.OnClientEvent:Connect(function(a)
            if typeof(a) == "table" then view, viewAt = a, tick() else view = nil end
        end))
    end
    local function holds(pos)
        if not CaveCtl or not pos then return false end
        local ok, h = pcall(function() return CaveCtl:Holds(pos) end)
        return ok and h == true
    end
    local function inLair() local _, r = getChar(); return r ~= nil and holds(r.Position) end
    local function nearestGate()
        local best, bd
        for _, g in CS:GetTagged("CaveGate") do
            if g:IsA("BasePart") then
                local d = dist(g)
                if not bd or d < bd then best, bd = g, d end
            end
        end
        return best, bd
    end
    X.LairInfo = function()
        local snap; if CaveCtl then pcall(function() snap = CaveCtl:GetSnapshot() end) end
        local g, d = nearestGate()
        return ("inLair=%s cave=%s gate=%s"):format(tostring(inLair()),
            snap and tostring(snap.name or snap.caveId) or "-", g and (math.floor(d) .. " studs") or "none streamed")
    end
    autoLair = function()
        do
            local g0, d0 = nearestGate()
            X.probe("lair", "remote=%s ctl=%s inLair=%s gates=%d nearest=%s view=%s", tostring(CaveGateRE ~= nil), tostring(CaveCtl ~= nil),
                tostring(inLair()), #CS:GetTagged("CaveGate"), g0 and (math.floor(d0) .. " studs") or "none", ser(view))
            for _, tg in {"CaveDungeonDoor", "CaveDungeonKey", "CaveDungeonChest", "CaveDungeonCrate"} do
                local n = #CS:GetTagged(tg); if n > 0 then X.probe("lair_" .. tg, "%s tagged=%d", tg, n) end
            end
            if g0 then X.dumpObj("lair", g0, 10) end
        end
        if not CaveGateRE then dbg("lair", "Net RE/CaveGate missing — build changed, re-dump", true); task.wait(3); return end
        if inLair() then
            local best, bd
            for _, v in safeEnemies() do
                local hrp, hum = v:FindFirstChild("HumanoidRootPart"), v:FindFirstChild("Humanoid")
                if hrp and hum and hum.Health > 0 and holds(hrp.Position) then
                    local d = dist(hrp)
                    if not bd or d < bd then best, bd = v, d end
                end
            end
            if best then
                X._lairIdleSince = nil
                slowPunchTarget(best, 8)
                return
            end
            X._lairIdleSince = X._lairIdleSince or tick()
            if F.Lair_AutoLeave and view and view.leaving then
                dbg("lair", "lair cleared, leaving", true)
                view = nil; X.FS(CaveGateRE, "Leave"); X._lairIdleSince = nil
            end
            task.wait(1)
            return
        end
        local g = nearestGate()
        if not g then dbg("lair", "no CaveGate streamed in — sail/tp near a lair"); task.wait(2); return end
        if dist(g) > 10 then tweenWait(g.Position + Vector3.new(0, 3, 0), S.TweenSpeed or 170); task.wait(0.5); return end
        if view and tick() - viewAt < 10 and not view.leaving then
            if view.blocked or view.lock then dbg("lair", "gate blocked/locked: " .. tostring(view.blocked or view.lock), true); task.wait(3); return end
            dbg("lair", "entering lair", true)
            view = nil; X.FS(CaveGateRE, "Enter")
            task.wait(3)
        else
            task.wait(0.5)  -- standing on gate, waiting for server view push
        end
    end
end

-- CHRISTMAS PUNCH: Christmas' own fight routine (was sharing the raid slow-punch). Own lock connection,
-- own height (12 above, 3 offset), own attacker, own timeout; raid settings no longer affect it.
X.xmasPunch = function(target, maxWait)
    local hum = target and target:FindFirstChildOfClass("Humanoid"); local hrp = target and target:FindFirstChild("HumanoidRootPart")
    if not hum or not hrp or hum.Health <= 0 then return false end
    local offset = Vector3.new(0, 12, 3)
    tween(hrp.Position + offset, S.TweenSpeed or 170)
    local t0 = tick()
    while dist(hrp) > 40 and tick() - t0 < 4 and F.AutoChristmas and hum.Health > 0 do task.wait(0.05) end
    local _, r, h = getChar(); if not r or not h then return false end
    X._xmasAtk = X._xmasAtk or getgenv().xSern_newAttacker("xmas", {
        weapon = function() return F.RaidWeapon or "Melee" end, skills = function() return true end, gap = function() return 0.7 end})
    h.PlatformStand = true
    local lock = RunService.Heartbeat:Connect(function()
        local _, r2 = getChar()
        if r2 and hrp.Parent and hum.Health > 0 then
            r2.CFrame = CFrame.new(hrp.Position + offset); r2.AssemblyLinearVelocity = Vector3.zero
        end
    end)
    local t1 = tick()
    while hum.Health > 0 and hrp.Parent and tick() - t1 < (maxWait or 8) and F.AutoChristmas and not X.Killed do
        pcall(X._xmasAtk.hit, hrp.Position)
        task.wait(0.08)
    end
    lock:Disconnect()
    if h.Parent then h.PlatformStand = false end
    return hum.Health <= 0
end
--==[ CHRISTMAS 2026 — verified NPC flows ]==--
-- Secret Santa (DialoguesList/NPCs/SecretSanta.lua):
--   Net RF/InteractChristmasNPC() -> (text, accepted, questIdx) | "CompletedAll";  RF/GetQuestsCompleted() -> 0..3
--   quest 1 = 5 elf enemies near your level, 2 = 5 red magic trees, 3 = 3 holiday chests
-- Santa Claus (ChristmasLocal/SantaConfig.lua): RF Remotes.ChristmasSanta("Status"|"Restock"), REACH 18,
--   needs 10 "Christmas Stocking"; results Closed/Far/Busy/Short/Restocked/Undelivered
-- Tree Elf (ChristmasLocal/TreeElfConfig.lua): RF Remotes.ChristmasTreeElf("Status"|"Summon"), REACH 18,
--   stands at (-1311, 31.9, -14694.5); results Closed/Far/Busy/Summoned/Short/Snowed/Full/Summoning/Fighting/Cleared
-- UNVERIFIED: NPC model locations (found at runtime by exact name), red-tree entity name (quest 2 stays gated).
do
    local Net = RS:FindFirstChild("Modules") and RS.Modules:FindFirstChild("Net")
    local InteractRF = Net and Net:FindFirstChild("RF/InteractChristmasNPC")
    local CompletedRF = Net and Net:FindFirstChild("RF/GetQuestsCompleted")
    local ELF_AT = Vector3.new(-1311, 31.9, -14694.5)
    local XM = {}
    local function npcPos(name)
        for _, root in {workspace:FindFirstChild("NPCs"), RS:FindFirstChild("NPCs")} do
            local m = root and root:FindFirstChild(name)
            if m then local ok, cf = pcall(function() return m:GetPivot() end); if ok then return cf.Position, m end end
        end
    end
    local function goNear(pos, reach)
        if dist(pos) > reach then tweenWait(pos + Vector3.new(0, 3, 4), S.TweenSpeed or 170); task.wait(0.3) end
        return dist(pos) <= reach + 4
    end
    local function ask(remote, cmd)
        if not remote or not remote:IsA("RemoteFunction") then dbg("xmas", "remote missing for " .. tostring(cmd), true); return nil end
        local ok, r = pcall(function() return X.IS(remote, cmd) end)
        return ok and r or nil
    end
    function XM.secretSanta()
        if X._xmasQuest == "done" then return false end
        if not X._xmasQuestAt or tick() - X._xmasQuestAt > 30 then
            X._xmasQuestAt = tick()
            if not InteractRF then dbg("xmas", "RF/InteractChristmasNPC missing", true); return false end
            local pos = npcPos("Secret Santa")
            if not pos then dbg("xmas", "Secret Santa NPC not found (workspace.NPCs / RS.NPCs) — retry in 30s", true); return false end
            goNear(pos, 15)
            local ok, text, accepted, idx = pcall(function() return X.IS(InteractRF) end)
            if not ok then dbg("xmas", "InteractChristmasNPC err " .. tostring(text), true); return false end
            if text == "CompletedAll" then dbg("xmas", "Secret Santa: all 3 done", true); notify("Christmas", "Secret Santa: all 3 quests done", 5); X._xmasQuest = "done"; return false end
            if accepted then X._xmasQuest = idx end
            local done = CompletedRF and select(2, pcall(function() return X.IS(CompletedRF) end))
            dbg("xmas", ("Secret Santa text=%s accepted=%s quest=%s completed=%s"):format(tostring(text), tostring(accepted), tostring(X._xmasQuest), tostring(done)), true)
        end
        if X._xmasQuest == 1 then
            local elf = findEnemyContains("Elf")
            if elf and elf:FindFirstChild("HumanoidRootPart") then X.xmasPunch(elf, 8); return true end
            dbg("xmas", "quest 1: no Elf enemy streamed in")
        elseif X._xmasQuest == 3 then
            -- ASSUMPTION: "holiday chests" = the Christmas gift boxes (break 3)
            local g = U.allGifts()[1]
            if g then U.collectGift(g); return true end
        elseif X._xmasQuest == 2 then
            dbg("xmas", "quest 2 (red magic trees): entity name unknown — do it by hand once with Scan Entities on")
        end
        return false
    end
    function XM.santaRestock()
        if (X._santaAt or 0) + 60 > tick() then return false end
        X._santaAt = tick()
        local pos = npcPos("Santa Claus")
        if not pos then dbg("xmas", "Santa Claus NPC not found — retry in 60s", true); return false end
        goNear(pos, 18)
        local st = ask(XmasSanta, "Status")
        dbg("xmas", "Santa Status -> " .. X.ser(st), true)
        local r = ask(XmasSanta, "Restock")
        dbg("xmas", "Santa Restock -> " .. tostring(r), true)
        if r == "Restocked" then notify("Christmas", "Santa restocked (10 stockings delivered)", 5); X._santaAt = 0
        elseif r == "Short" then notify("Christmas", "Santa: need 10 Christmas Stockings", 5) end
        return r == "Restocked"
    end
    function XM.treeElf()
        if (X._elfAt or 0) + 45 > tick() then return false end
        X._elfAt = tick()
        goNear(ELF_AT, 18)
        local st = ask(XmasTreeElf, "Status")
        dbg("xmas", "Tree Elf Status -> " .. X.ser(st), true)
        if type(st) == "table" and (st.Open or st.Fight) then
            dbg("xmas", "Krampus fight already open — walk into the portal at the tree", true)
            return false
        end
        local r = ask(XmasTreeElf, "Summon")
        dbg("xmas", "Tree Elf Summon -> " .. tostring(r), true)
        if r == "Summoned" then notify("Christmas", "Krampus summoned — portal opening at the tree", 6)
        elseif r == "Short" then notify("Christmas", "Tree Elf: not enough items (break gift boxes)", 5) end
        return false
    end
    getgenv().xSern_xmas = XM
end

trackThread(task.spawn(function()
    while not X.Killed do
        task.wait(1)
        local sailing = F.AutoSeaEvent or F.AutoLeviathanOnly or F.AutoFrozenDim or F.AutoRetrieveHeart
        if sailing and BoatHack.sailTarget then
            local b = myBoat(); local e = b and pickBoatPivot(b)
            if e then
                local d = (Vector3.new(e.Position.X, 0, e.Position.Z) - Vector3.new(BoatHack.sailTarget.X, 0, BoatHack.sailTarget.Z)).Magnitude
                if d < 400 then
                    local lvl = F.AutoSeaEvent and (F.SeaLevel or 3) or 6
                    local t = dangerSailTarget(lvl, e.Position, F.AutoSeaEvent and "sea" or "levi")
                    if t then getgenv().xSern_WASDMacro.setTarget(t) end
                end
            end
        end
    end
end))

--==[ MODE WATCHER: cancel travel when the active mode changes or is turned off ]==--
X.ModeFlags = {"AutoFarmLevel","AutoMastery","CitizenFarm","BartiloFarm","AutoFarmMaterial","AutoBoss","AutoLeviathanOnly","AutoFrozenDim",
    "AutoRetrieveHeart","AutoSeaEvent","Raid_Dark","AutoChristmas","AutoFruitSniper",
    "AutoRainWait","AutoDraco","AutoElite"}
trackThread(task.spawn(function()
    local last = ""
    while not X.Killed do
        task.wait(0.15)
        local mode = ""
        if F.MasterToggle then
            for _, k in X.ModeFlags do if F[k] then mode = k; break end end
        end
        if mode ~= last then
            if last ~= "" then
                stopTween()
                pcall(function() getgenv().xSern_WASDMacro.clearTarget() end)
                dbg("mode", "mode " .. last .. " -> " .. (mode == "" and "none" or mode) .. ": travel cancelled", true)
            end
            last = mode
        end
    end
end))

--==[ MAIN LOOP ]==--
trackThread(task.spawn(function()
    dbg("init","main loop armed", true)
    while not X.Killed do
        task.wait()
        if not F.MasterToggle then continue end
        if not alive() then task.wait(0.5); continue end
        -- release boat anchor when all sail modes off
        if X._boatAnchoredByUs and not (F.AutoSeaEvent or F.AutoLeviathanOnly
            or F.AutoFrozenDim or F.AutoRetrieveHeart) then
            releaseBoatAnchor()
        end
        if F.AutoBuyHaki and (X._hakiAt or 0) + 30 < tick() then X._hakiAt = tick(); buyHaki() end
        if F.AutoFarmLevel then safe("farm", farmTick)
        elseif F.AutoMastery then safe("mastery", masteryFarm, F.MasteryWeapon or "Melee")
        elseif F.CitizenFarm then safe("citizen", citizenFarm)
        elseif F.BartiloFarm then safe("bartilo", bartiloFarm)
        elseif F.AutoFarmMaterial and F.MaterialTarget then safe("mat", farmMaterial, F.MaterialTarget)
        elseif F.AutoBoss and F.BossTarget then safe("boss", autoBossTick)
        elseif F.AutoLeviathanOnly then safe("levi", autoLeviathan)
        elseif F.AutoFrozenDim then safe("frozen", autoFrozenDim)
        elseif F.AutoRetrieveHeart then safe("heart", autoRetrieveHeart)
        elseif F.AutoSeaEvent then safe("sea", autoSeaEvent)
        elseif F.Raid_Dark then safe("raid", autoDarkRaid)
        elseif F.AutoChristmas then safe("xmas", autoChristmas)
        elseif F.AutoFruitSniper then safe("fruit", snipeFruit, F.FruitTarget or "any")
        elseif F.AutoRainWait then if isRaining() then safe("fruit", snipeFruit, "any") end
        elseif F.AutoDraco then safe("draco", autoDracoTrial)
        elseif F.AutoElite then
            -- find an elite in workspace, else request spawn
            local e = findEnemyContains("Diablo") or findEnemyContains("Deandre") or findEnemyContains("Urban") or findEnemyContains("Tyrant")
            if e and e:FindFirstChild("HumanoidRootPart") then
                tween(e.HumanoidRootPart.Position + Vector3.new(0, 20, 7), S.TweenSpeed or 280)
                if dist(e.HumanoidRootPart) <= 80 then equipByTooltip(); attackNearby() end
            else
                if (X._eliteAt or 0) + 60 < tick() then X._eliteAt = tick(); getgenv().xSern_requestElite() end
                task.wait(3)
            end
        end
    end
end))

trackThread(task.spawn(function()
    while not X.Killed do
        task.wait(0.1)
        if F.KillAura and alive() then
            local r = S.KillAuraRange or 80
            for _, v in safeEnemies() do
                if v:FindFirstChild("HumanoidRootPart") and v:FindFirstChildOfClass("Humanoid") and v.Humanoid.Health > 0 and dist(v.HumanoidRootPart) <= r then
                    v.Humanoid:ChangeState(15)
                end
            end
            equipByTooltip(); attackNearby(r, true)
        end
    end
end))

--==[ SECRET LEVELS - from recon: TextLabel.Text="Secret Levels Available!" ]==--
-- Secret Levels — moved to getgenv namespace to save registers at top-level
getgenv().xSern_secretLevels = (function()
    local function getLbl()
        local hud = LP.PlayerGui:FindFirstChild("HUDRoot")
        if not hud then return nil end
        local ok, lbl = pcall(function()
            return hud.Root.HUD.CoreSafeArea.LeftColumn.ExpAndLevel.Content.Bar.Exp
        end)
        return ok and lbl or nil
    end
    return {
        run = function()
            local lbl = getLbl()
            if not lbl or not lbl.Text or not lbl.Text:lower():find("secret") then return end
            -- v6.5: previous version spammed invented remote names. The real claim flow is not in the client dump.
            if (X._secretLog or 0) + 60 < tick() then X._secretLog = tick(); dbg("secret", "label=" .. ser(lbl.Text) .. " path=" .. lbl:GetFullName() .. " — claim manually once and send the trace lines around it", true) end
        end
    }
end)()
autoSecretLevels = getgenv().xSern_secretLevels.run

--==[ HIGH-XP CITIZEN & BARTILO QUESTS (recon confirmed) - inlined to save registers ]==--
citizenFarm = function()
    if not World.Sea3() then Travel.Sea3(); task.wait(2); return end
    if Quest.Current == "" and (X._qAt or 0) + 5 < tick() then X._qAt = tick(); pcall(function() X.CF("StartQuest", "CitizenQuest", 1) end) end
    local fp = findEnemy("Forest Pirate")
    if fp and fp:FindFirstChild("HumanoidRootPart") then
        tween(fp.HumanoidRootPart.Position + Vector3.new(0, 18, 6), S.TweenSpeed or 170)
        if dist(fp.HumanoidRootPart) <= 80 then equipByTooltip(); attackNearby() end
    else
        tweenWait(Vector3.new(-13601,332,-7742), S.TweenSpeed or 170)  -- Forest Pirate spawn
    end
end
bartiloFarm = function()
    if not World.Sea2() then Travel.Sea2(); task.wait(2); return end
    if Quest.Current == "" and (X._qAt or 0) + 5 < tick() then X._qAt = tick(); pcall(function() X.CF("StartQuest", "BartiloQuest", 1) end) end
    local sp = findEnemy("Swan Pirate")
    if sp and sp:FindFirstChild("HumanoidRootPart") then
        tween(sp.HumanoidRootPart.Position + Vector3.new(0, 18, 6), S.TweenSpeed or 170)
        if dist(sp.HumanoidRootPart) <= 80 then equipByTooltip(); attackNearby() end
    else
        tweenWait(Vector3.new(967,73,1181), S.TweenSpeed or 170)  -- Swan Pirate spawn
    end
end

--==[ HAKI + ELITE HUNTER - into getgenv to free slots ]==--
getgenv().xSern_checkHaki = function()
    local ok, titles = pcall(function() return X.CF("getTitles") end)
    if not ok or type(titles) ~= "table" then return {} end
    local progress = {}
    for _, t in titles do
        if t.InternalName and t.InternalName:find("Haki") then
            table.insert(progress, {name=t.Name, unlocked=t.Unlocked})
        end
    end
    return progress
end
getgenv().xSern_getElitePoints = function()
    local ok, p = pcall(function() return X.CF("EliteHunter", "Progress") end)
    return ok and p or 0
end
getgenv().xSern_requestElite = function()
    pcall(function() X.CF("EliteHunter") end)
end

--==[ DRAGON DOJO / DRAGON TALON BUYER ]==--

-- UI data tables moved to getgenv namespace to free top-level locals (Luau cap=200)
getgenv().xSern_MeleeBuyers = {
    Godhuman      = {sea="Sea3", pos=Vector3.new(-13774, 333, -9879), remote="BuyGodhuman"},
    ElectricClaw  = {sea="Sea3", pos=Vector3.new(-10371, 331, -10131), remote="BuyElectricClaw"},
    DragonTalon   = {sea="Sea3", pos=Vector3.new(5661, 1210, 863), remote="BuyDragonTalon"},
    SharkmanKarate= {sea="Sea2", pos=Vector3.new(-2602, 239, -10317), remote="BuySharkmanKarate"},
    DeathStep     = {sea="Sea2", pos=Vector3.new(6356, 296, -6763), remote="BuyDeathStep"},
    Superhuman    = {sea="Sea2", pos=Vector3.new(1379, 247, -5190), remote="BuySuperhuman"},
    DragonClaw    = {sea="Sea2", pos=Vector3.new(702, 187, 653), remote=nil},
    SanguineArt   = {sea="Sea3", pos=Vector3.new(-13774, 333, -9879), remote="BuySanguineArt"},
}
getgenv().xSern_RelicRemotes = {
    CrowMark   = RS.Remotes:FindFirstChild("RelicCrowMark"),
    Deadeye    = RS.Remotes:FindFirstChild("RelicDeadeye"),
    Punish     = RS.Remotes:FindFirstChild("RelicPunish"),
    Combo      = RS.Remotes:FindFirstChild("RelicCombo"),
    OffhandSwap= RS.Remotes:FindFirstChild("RelicOffhandSwap"),
}

--==[ PROSPECTOR + SNOWMAN STACK - into getgenv to free top-level slots ]==--
getgenv().xSern_autoProspector = function()
    local pd = RS.Remotes:FindFirstChild("ProspectorDrillRemote")
    if pd then pcall(function() X.FS(pd) end) end
end
getgenv().xSern_autoSnowmanStack = function()
    local sm = RS.Remotes:FindFirstChild("SnowmanStackRemote")
    if sm then pcall(function() X.FS(sm) end) end
end

--==[ TRIAL TELEPORTS (Sea3) - all 7 trials + temple of time ]==--
getgenv().xSern_Trials = {}  -- v6.5: all previous trial coords were unverified/fabricated -> removed

--==[ AUTO AWAKENING - fruit awakening via Awakener remote ]==--
-- after each raid, open awakening screen and spend points on each skill
-- skills unlock in order: Z, X, C, V, F
getgenv().xSern_FruitSkills = {
    ["Dark-Dark"]    = {"Dark Rocks", "Black Spiral", "Black Hole", "Dark Bomb", "Teleport"},
    ["Dragon"]       = {"Dragon Breath", "Dragon Claw", "Fly", "Shock Wave", "Dragon Form"},
    ["Dough"]        = {"Dough Rupture", "Dough Blizzard", "Dough Giant", "Dough Death", "Dough Awakening"},
    ["Kitsune"]      = {"Tail Swipe", "Bite", "Fox Fire", "Spirit Realm", "Awakening"},
    ["Leopard"]      = {"Pounce", "Dash", "Rage", "Transform", "Awakening"},
    ["Magma"]        = {"Magma Fist", "Magma Fall", "Meteor", "Shower", "Magma Form"},
    ["Light"]        = {"Light Kick", "Divine Light", "Light Form", "Light Ball", "Awakening"},
    ["Rubber"]       = {"Gum Gum Rocket", "Pistol", "Bazooka", "Gatling", "Jet Gatling"},
    ["Quake"]        = {"Quake Punch", "Shockwave", "Earthquake", "Tsunami", "Awakening"},
    ["Buddha"]       = {"Buddha Punch", "Giant Form", "Palm", "Clap", "Awakening"},
    ["Phoenix"]      = {"Phoenix Fist", "Flight", "Rebirth", "Blue Flame", "Awakening"},
    ["Ice"]          = {"Ice Age", "Ice Skates", "Freeze", "Ice Dragon", "Awakening"},
}

--==[ FLUENT UI - WRAPPED IN IIFE FOR FRESH 200-REGISTER SCOPE ]==--
;(function()
-- SernUI: style C (dark flat, blue accent, text sidebar). Fluent-compatible API subset used by this script:
-- CreateWindow / AddTab / AddToggle / AddSlider / AddDropdown / AddButton / AddParagraph / AddInput / Notify / Options.
-- Insert toggles the window; a small X tab at the top centre of the screen toggles it too.
local Fluent = (function()
    local TS2 = game:GetService("TweenService")
    local UIS2 = game:GetService("UserInputService")
    local C = {
        bg = Color3.fromRGB(20, 20, 20), panel = Color3.fromRGB(15, 15, 15), row = Color3.fromRGB(26, 26, 26),
        line = Color3.fromRGB(42, 42, 42), box = Color3.fromRGB(28, 28, 28), text = Color3.fromRGB(230, 230, 230),
        sub = Color3.fromRGB(189, 189, 189), muted = Color3.fromRGB(120, 120, 120), accent = Color3.fromRGB(76, 141, 255),
    }
    local FONT, FONT_B = Enum.Font.Gotham, Enum.Font.GothamBold
    local function new(class, props, children)
        local o = Instance.new(class)
        for k, v in pairs(props or {}) do o[k] = v end
        for _, ch in children or {} do ch.Parent = o end
        return o
    end
    local function stroke(parent, color) return new("UIStroke", {Color = color or C.line, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = parent}) end
    local function label(text, size, color, font, props)
        local l = new("TextLabel", {BackgroundTransparency = 1, Text = text or "", TextSize = size or 13, TextColor3 = color or C.sub,
            Font = font or FONT, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, 0, 0, 16)})
        for k, v in pairs(props or {}) do l[k] = v end
        return l
    end

    local function tw(obj, t, props, style)
        local ok, tn = pcall(function() return TS2:Create(obj, TweenInfo.new(t, style or Enum.EasingStyle.Quint, Enum.EasingDirection.Out), props) end)
        if ok and tn then tn:Play() end
        return tn
    end
    local function seg(parent, cx, cy, len, rot, th, color, z)
        return new("Frame", {BackgroundColor3 = color, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromOffset(cx, cy), Size = UDim2.fromOffset(len, th or 2), Rotation = rot, ZIndex = z or 1, Parent = parent})
    end
    local function drawX(parent, size, color, z)
        local c = size / 2
        return {seg(parent, c, c, size * 1.1, 45, 2, color, z), seg(parent, c, c, size * 1.1, -45, 2, color, z)}
    end
    local function drawCheck(parent, color, z)   -- for a 12 px box
        return {seg(parent, 3.9, 7.1, 4.6, 45, 2, color, z), seg(parent, 7.6, 5.9, 7.4, -50, 2, color, z)}
    end
    local function drawChevron(parent, color, z) -- 10 x 6 area
        return {seg(parent, 3, 3, 5, 40, 1.6, color, z), seg(parent, 6.6, 3, 5, -40, 1.6, color, z)}
    end
    local Lib = {Options = {}, _conns = {}}
    local guiParent = (gethui and gethui()) or game:GetService("CoreGui")

    function Lib:Notify(cfg)
        if not Lib._toasts then return end
        -- holder keeps the list layout stable while the card itself slides
        local holder = new("Frame", {BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, ClipsDescendants = false, Parent = Lib._toasts})
        local t = new("Frame", {BackgroundColor3 = C.bg, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
            Position = UDim2.new(0, 40, 0, 0), BackgroundTransparency = 1, ClipsDescendants = true, Parent = holder})
        local st = stroke(t); st.Transparency = 1
        local line = new("Frame", {BackgroundColor3 = C.accent, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 2), BackgroundTransparency = 1, Parent = t})
        local body = new("Frame", {BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 2), Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = t}, {
            new("UIPadding", {PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 10), PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10)}),
            new("UIListLayout", {Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder}),
        })
        local tl = label(tostring(cfg.Title or ""), 13, C.text, FONT_B, {Parent = body, LayoutOrder = 1, TextTransparency = 1})
        local cl = label(tostring(cfg.Content or ""), 12, C.sub, FONT, {Parent = body, LayoutOrder = 2, TextWrapped = true, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, 0), TextTransparency = 1})
        -- timer bar shrinking along the bottom
        local timer = new("Frame", {BackgroundColor3 = C.accent, BackgroundTransparency = 0.6, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(1, 0, 0, 1), Parent = t})
        local d = cfg.Duration or 4
        tw(t, 0.35, {Position = UDim2.new(0, 0, 0, 0), BackgroundTransparency = 0})
        tw(st, 0.35, {Transparency = 0}); tw(line, 0.35, {BackgroundTransparency = 0})
        tw(tl, 0.35, {TextTransparency = 0}); tw(cl, 0.35, {TextTransparency = 0})
        tw(timer, d, {Size = UDim2.new(0, 0, 0, 1)}, Enum.EasingStyle.Linear)
        task.delay(d, function()
            if not t.Parent then return end
            tw(t, 0.3, {Position = UDim2.new(0, 40, 0, 0), BackgroundTransparency = 1})
            tw(st, 0.3, {Transparency = 1}); tw(line, 0.3, {BackgroundTransparency = 1}); tw(timer, 0.3, {BackgroundTransparency = 1})
            tw(tl, 0.3, {TextTransparency = 1}); tw(cl, 0.3, {TextTransparency = 1})
            task.wait(0.32)
            if holder.Parent then holder:Destroy() end
        end)
    end

    function Lib:CreateWindow(cfg)
        for _, old in (guiParent:GetChildren()) do if old.Name == "SernUI" then pcall(function() old:Destroy() end) end end
        local gui = new("ScreenGui", {Name = "SernUI", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 999, IgnoreGuiInset = true})
        pcall(function() gui.Parent = guiParent end)
        if not gui.Parent then gui.Parent = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui") end
        Lib._gui = gui
        Lib._toasts = new("Frame", {BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -16, 1, -16),
            Size = UDim2.new(0, 260, 0, 400), Parent = gui}, {new("UIListLayout", {Padding = UDim.new(0, 8), VerticalAlignment = Enum.VerticalAlignment.Bottom})})

        local main = new("CanvasGroup", {Name = "Main", GroupTransparency = 0, BackgroundColor3 = C.bg, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.fromOffset(660, 480), Parent = gui})
        local mainStroke = stroke(main)
        new("Frame", {BackgroundColor3 = C.accent, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 2), Parent = main})
        local side = new("ScrollingFrame", {BackgroundColor3 = C.bg, BorderSizePixel = 0, Position = UDim2.fromOffset(0, 2), Size = UDim2.new(0, 120, 1, -2),
            ScrollBarThickness = 2, ScrollBarImageColor3 = C.line, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Parent = main},
            {new("UIListLayout", {SortOrder = Enum.SortOrder.LayoutOrder}), new("UIPadding", {PaddingTop = UDim.new(0, 6)})})
        new("Frame", {BackgroundColor3 = C.line, BorderSizePixel = 0, Position = UDim2.new(0, 120, 0, 2), Size = UDim2.new(0, 1, 1, -2), Parent = main})
        local head = label(cfg.Title or "xSerndev", 13, C.text, FONT_B, {Parent = side, Size = UDim2.new(1, 0, 0, 22), LayoutOrder = -2})
        new("UIPadding", {PaddingLeft = UDim.new(0, 14), Parent = head})
        local subt = label((tostring(cfg.SubTitle or ""):gsub("^|%s*", ""):gsub("|", "-")), 10, C.muted, FONT, {Parent = side, Size = UDim2.new(1, 0, 0, 18), LayoutOrder = -1, TextTruncate = Enum.TextTruncate.AtEnd})
        new("UIPadding", {PaddingLeft = UDim.new(0, 14), Parent = subt})
        local pages = new("Frame", {BackgroundTransparency = 1, Position = UDim2.fromOffset(121, 2), Size = UDim2.new(1, -121, 1, -2), Parent = main})

        -- drag by the top 30 px of the content area or the sidebar header
        do
            local dragging, start, startPos
            local grip = new("Frame", {BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 40), Parent = main, ZIndex = 0})
            grip.InputBegan:Connect(function(i)
                if i.UserInputType == Enum.UserInputType.MouseButton1 then dragging, start, startPos = true, i.Position, main.Position end
            end)
            table.insert(Lib._conns, UIS2.InputChanged:Connect(function(i)
                if dragging and i.UserInputType == Enum.UserInputType.MouseMovement then
                    local d = i.Position - start
                    main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
                end
            end))
            table.insert(Lib._conns, UIS2.InputEnded:Connect(function(i)
                if i.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end
            end))
        end

        -- top-centre X tab: always there, toggles the window (highlighted while the menu is hidden)
        local xtab = new("TextButton", {Name = "Toggle", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.fromOffset(44, 26),
            BackgroundColor3 = C.bg, BorderSizePixel = 0, Text = "", AutoButtonColor = false, ZIndex = 100, Parent = gui})
        stroke(xtab)
        local xline = new("Frame", {BackgroundColor3 = C.accent, BorderSizePixel = 0, Position = UDim2.new(0, 0, 1, -2), Size = UDim2.new(1, 0, 0, 2), ZIndex = 101, Parent = xtab})
        local xicon = new("Frame", {BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -1), Size = UDim2.fromOffset(10, 10), ZIndex = 101, Parent = xtab})
        local xsegs = drawX(xicon, 10, C.accent, 102)
        local Window = {Tabs = {}, _gui = gui}
        -- pure fade: the whole window is a CanvasGroup, so one GroupTransparency tween fades everything together
        local animTok = 0
        local FADE = 0.16
        local function setVisible(v)
            animTok += 1
            local tok = animTok
            if v then
                main.Visible = true
                -- the border UIStroke renders outside the CanvasGroup, so it gets its own matching tween
                tw(main, FADE, {GroupTransparency = 0}, Enum.EasingStyle.Sine)
                tw(mainStroke, FADE, {Transparency = 0}, Enum.EasingStyle.Sine)
            else
                tw(main, FADE, {GroupTransparency = 1}, Enum.EasingStyle.Sine)
                tw(mainStroke, FADE, {Transparency = 1}, Enum.EasingStyle.Sine)
                task.delay(FADE, function() if animTok == tok then main.Visible = false end end)
            end
            xline.Visible = not v
            for _, sg in xsegs do tw(sg, 0.2, {BackgroundColor3 = v and C.muted or C.accent}) end
        end
        local shown = true
        Window.Toggle = function() shown = not shown; setVisible(shown) end
        xtab.MouseEnter:Connect(function() tw(xtab, 0.15, {BackgroundColor3 = C.row}) end)
        xtab.MouseLeave:Connect(function() tw(xtab, 0.15, {BackgroundColor3 = C.bg}) end)
        xtab.MouseButton1Click:Connect(Window.Toggle)
        local key = cfg.MinimizeKey or Enum.KeyCode.Insert
        table.insert(Lib._conns, UIS2.InputBegan:Connect(function(i, gp)
            if i.KeyCode == key then Window.Toggle() end
        end))
        main.Visible = true; xline.Visible = false
        for _, sg in xsegs do sg.BackgroundColor3 = C.muted end

        local current
        local function selectTab(tab)
            for _, t in Window.Tabs do
                local on = (t == tab)
                t._page.Visible = on
                tw(t._btn, 0.2, {TextColor3 = on and C.text or C.muted})
                tw(t._btnFrame, 0.2, {BackgroundTransparency = on and 0 or 1})
                t._bar.Visible = true
                tw(t._bar, 0.25, {Size = on and UDim2.new(0, 2, 1, 0) or UDim2.new(0, 2, 0, 0), Position = on and UDim2.new(0, 0, 0, 0) or UDim2.new(0, 0, 0.5, 0)})
            end
            if tab._page then tab._page.CanvasPosition = Vector2.new() end
            current = tab
        end

        function Window:AddTab(tcfg)
            local tab = {}
            local btn = new("TextButton", {BackgroundColor3 = C.panel, BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 28),
                Text = "", AutoButtonColor = false, LayoutOrder = #Window.Tabs + 1, Parent = side})
            local tl = label(tcfg.Title or "Tab", 12, C.muted, FONT, {Parent = btn, Size = UDim2.new(1, -14, 1, 0), Position = UDim2.fromOffset(14, 0)})
            tab._bar = new("Frame", {BackgroundColor3 = C.accent, BorderSizePixel = 0, Size = UDim2.new(0, 2, 0, 0), Position = UDim2.new(0, 0, 0.5, 0), Parent = btn})
            btn.MouseEnter:Connect(function() if current ~= tab then tw(tl, 0.15, {TextColor3 = C.sub}) end end)
            btn.MouseLeave:Connect(function() if current ~= tab then tw(tl, 0.15, {TextColor3 = C.muted}) end end)
            tab._btn = tl
            btn.BackgroundTransparency = 1
            tab._btnFrame = btn
            local page = new("ScrollingFrame", {BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.new(1, 0, 1, 0), ScrollBarThickness = 3,
                ScrollBarImageColor3 = C.line, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Visible = false, Parent = pages},
                {new("UIListLayout", {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder}),
                 new("UIPadding", {PaddingTop = UDim.new(0, 12), PaddingBottom = UDim.new(0, 12), PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14)})})
            tab._page = page
            local n = 0
            local function row(h)
                n += 1
                return new("Frame", {BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, h or 24), LayoutOrder = n, Parent = page})
            end
            btn.MouseButton1Click:Connect(function() selectTab(tab) end)

            function tab:AddParagraph(p)
                local f = row(0); f.AutomaticSize = Enum.AutomaticSize.Y
                new("UIListLayout", {Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder, Parent = f})
                new("UIPadding", {PaddingTop = UDim.new(0, n > 1 and 8 or 0), Parent = f})
                local t = label(p.Title or "", 12, C.text, FONT_B, {Parent = f, Name = "Title", LayoutOrder = 1})
                new("Frame", {BackgroundColor3 = C.line, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 1), LayoutOrder = 2, Parent = f})
                local c = label(p.Content or "", 11, C.muted, FONT, {Parent = f, Name = "Content", TextWrapped = true, LayoutOrder = 3,
                    AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, 0), Visible = (p.Content or "") ~= ""})
                local o = {Instance = f}
                function o:SetDesc(s) c.Text = s; c.Visible = s ~= "" end
                function o:SetTitle(s) t.Text = s end
                return o
            end

            function tab:AddButton(b)
                local f = row(26)
                local bt = new("TextButton", {BackgroundColor3 = C.box, BorderSizePixel = 0, Size = UDim2.new(1, 0, 1, 0), Text = "", AutoButtonColor = false, Parent = f})
                stroke(bt)
                label(b.Title or "Button", 12, C.sub, FONT, {Parent = bt, Size = UDim2.new(1, -16, 1, 0), Position = UDim2.fromOffset(8, 0)})
                local bst = bt:FindFirstChildOfClass("UIStroke")
                bt.MouseEnter:Connect(function() tw(bt, 0.15, {BackgroundColor3 = C.row}); if bst then tw(bst, 0.15, {Color = Color3.fromRGB(62, 62, 62)}) end end)
                bt.MouseLeave:Connect(function() tw(bt, 0.15, {BackgroundColor3 = C.box}); if bst then tw(bst, 0.15, {Color = C.line}) end end)
                bt.MouseButton1Down:Connect(function() if bst then tw(bst, 0.08, {Color = C.accent}) end end)
                bt.MouseButton1Up:Connect(function() if bst then tw(bst, 0.3, {Color = C.line}) end end)
                bt.MouseButton1Click:Connect(function() if b.Callback then task.spawn(b.Callback) end end)
                return {Instance = f}
            end

            function tab:AddToggle(id, t)
                local f = row(22)
                local o = {Value = t.Default == true, Type = "Toggle"}
                local hit = new("TextButton", {BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, 0), Text = "", Parent = f})
                local bx = new("Frame", {BackgroundColor3 = C.box, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.5, 0), Size = UDim2.fromOffset(12, 12), Parent = f})
                local bs = stroke(bx)
                local ck = new("Frame", {BackgroundTransparency = 1, Size = UDim2.fromOffset(12, 12), Parent = bx})
                local ckScale = new("UIScale", {Scale = 0, Parent = ck})
                drawCheck(ck, Color3.new(1, 1, 1), 3)
                label(t.Title or id, 12, C.sub, FONT, {Parent = f, Size = UDim2.new(1, -22, 1, 0), Position = UDim2.fromOffset(22, 0), TextTruncate = Enum.TextTruncate.AtEnd})
                local first = true
                local function paint()
                    local d = first and 0 or 0.18
                    first = false
                    tw(bx, d, {BackgroundColor3 = o.Value and C.accent or C.box})
                    tw(bs, d, {Color = o.Value and C.accent or Color3.fromRGB(58, 58, 58)})
                    tw(ckScale, d + 0.05, {Scale = o.Value and 1 or 0}, Enum.EasingStyle.Back)
                end
                hit.MouseEnter:Connect(function() if not o.Value then tw(bs, 0.15, {Color = Color3.fromRGB(90, 90, 90)}) end end)
                hit.MouseLeave:Connect(function() if not o.Value then tw(bs, 0.15, {Color = Color3.fromRGB(58, 58, 58)}) end end)
                function o:SetValue(v) o.Value = v == true; paint(); if o._cb then task.spawn(o._cb, o.Value) end end
                function o:OnChanged(fn) o._cb = fn; task.spawn(fn, o.Value); return o end
                hit.MouseButton1Click:Connect(function() o:SetValue(not o.Value) end)
                paint()
                Lib.Options[id] = o
                return o
            end

            function tab:AddSlider(id, s)
                local f = row(36)
                local o = {Value = s.Default or s.Min or 0, Type = "Slider"}
                local min, max, rnd = s.Min or 0, s.Max or 100, s.Rounding or 0
                label(s.Title or id, 12, C.sub, FONT, {Parent = f, Size = UDim2.new(1, -60, 0, 16), TextTruncate = Enum.TextTruncate.AtEnd})
                local val = label("", 11, C.muted, FONT, {Parent = f, Size = UDim2.new(0, 60, 0, 16), Position = UDim2.new(1, -60, 0, 0), TextXAlignment = Enum.TextXAlignment.Right})
                local bar = new("TextButton", {BackgroundColor3 = C.box, BorderSizePixel = 0, Position = UDim2.fromOffset(0, 22), Size = UDim2.new(1, 0, 0, 8), Text = "", AutoButtonColor = false, Parent = f})
                stroke(bar)
                local fill = new("Frame", {BackgroundColor3 = C.accent, BorderSizePixel = 0, Size = UDim2.new(0, 0, 1, 0), Parent = bar})
                local knob = new("Frame", {BackgroundColor3 = C.text, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 0, 0.5, 0), Size = UDim2.fromOffset(4, 12), Parent = bar})
                local function paint(fast)
                    local a = math.clamp((max > min) and (o.Value - min) / (max - min) or 0, 0, 1)
                    tw(fill, fast and 0.06 or 0.2, {Size = UDim2.new(a, 0, 1, 0)})
                    tw(knob, fast and 0.06 or 0.2, {Position = UDim2.new(a, 0, 0.5, 0)})
                    val.Text = tostring(o.Value)
                end
                bar.MouseEnter:Connect(function() tw(knob, 0.15, {Size = UDim2.fromOffset(6, 14)}) end)
                bar.MouseLeave:Connect(function() tw(knob, 0.15, {Size = UDim2.fromOffset(4, 12)}) end)
                local function snap(v)
                    v = math.clamp(v, min, max)
                    local m = 10 ^ rnd
                    return math.floor(v * m + 0.5) / m
                end
                function o:SetValue(v, fast) o.Value = snap(tonumber(v) or min); paint(fast); if o._cb then task.spawn(o._cb, o.Value) end end
                function o:OnChanged(fn) o._cb = fn; task.spawn(fn, o.Value); return o end
                local dragging = false
                local function fromX(x) o:SetValue(min + (max - min) * math.clamp((x - bar.AbsolutePosition.X) / math.max(bar.AbsoluteSize.X, 1), 0, 1), true) end
                bar.InputBegan:Connect(function(i) if i.UserInputType == Enum.UserInputType.MouseButton1 then dragging = true; fromX(i.Position.X) end end)
                table.insert(Lib._conns, UIS2.InputChanged:Connect(function(i) if dragging and i.UserInputType == Enum.UserInputType.MouseMovement then fromX(i.Position.X) end end))
                table.insert(Lib._conns, UIS2.InputEnded:Connect(function(i) if i.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end end))
                o.Value = snap(o.Value); paint()
                Lib.Options[id] = o
                return o
            end

            function tab:AddDropdown(id, d)
                local f = row(24)
                f.ZIndex = 2
                local o = {Values = d.Values or {}, Value = d.Default, Type = "Dropdown", Multi = d.Multi == true}
                if o.Multi then
                    -- Multi: Value = set {key=true}; Default may be a list or a set
                    local set = {}
                    if type(d.Default) == "table" then for k, v in d.Default do if type(k) == "number" then set[v] = true elseif v then set[k] = true end end end
                    o.Value = set
                end
                label(d.Title or id, 12, C.sub, FONT, {Parent = f, Size = UDim2.new(1, -170, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd})
                local btn = new("TextButton", {BackgroundColor3 = C.box, BorderSizePixel = 0, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0),
                    Size = UDim2.fromOffset(160, 20), Text = "", AutoButtonColor = false, Parent = f})
                stroke(btn)
                local cur = label("", 11, C.text, FONT, {Parent = btn, Size = UDim2.new(1, -24, 1, 0), Position = UDim2.fromOffset(6, 0), TextTruncate = Enum.TextTruncate.AtEnd})
                local chev = new("Frame", {BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(1, -16, 0.5, 0), Size = UDim2.fromOffset(10, 6), Parent = btn})
                drawChevron(chev, C.muted)
                local list
                local function close()
                    if not list then return end
                    local l = list; list = nil
                    tw(l, 0.12, {Size = UDim2.fromOffset(160, 0)})
                    task.delay(0.13, function() if l.Parent then l:Destroy() end end)
                end
                local function paint()
                    if o.Multi then
                        local on = {}
                        for _, v in o.Values do if o.Value[v] then on[#on + 1] = tostring(v) end end
                        cur.Text = #on > 0 and table.concat(on, ", ") or "none"
                    else
                        cur.Text = o.Value ~= nil and tostring(o.Value) or "—"
                    end
                end
                function o:SetValue(v)
                    if o.Multi then
                        -- accepts a set, a list, or a saved "Z,X,C" string
                        local set = {}
                        if type(v) == "string" then for k in v:gmatch("[^,%s]+") do set[k] = true end
                        elseif type(v) == "table" then for k, x in v do if type(k) == "number" then set[x] = true elseif x then set[k] = true end end end
                        o.Value = set; paint()
                        if o._cb then task.spawn(o._cb, set) end
                        return
                    end
                    o.Value = v; paint(); close(); if o._cb then task.spawn(o._cb, v) end
                end
                function o:SetValues(vs) o.Values = vs or {}; close() end
                function o:OnChanged(fn) o._cb = fn; task.spawn(fn, o.Value); return o end
                btn.MouseButton1Click:Connect(function()
                    if list then close(); return end
                    -- only one dropdown open at a time
                    if Lib._openDD and Lib._openDD ~= close then pcall(Lib._openDD) end
                    Lib._openDD = close
                    local h = math.min(#o.Values, 7) * 20
                    list = new("ScrollingFrame", {BackgroundColor3 = C.panel, BorderSizePixel = 0, ZIndex = 50,
                        Position = UDim2.fromOffset(btn.AbsolutePosition.X - gui.AbsolutePosition.X, btn.AbsolutePosition.Y - gui.AbsolutePosition.Y + 22),
                        Size = UDim2.fromOffset(160, 0), ClipsDescendants = true, CanvasSize = UDim2.fromOffset(0, #o.Values * 20), ScrollBarThickness = 3, ScrollBarImageColor3 = C.line, Parent = gui},
                        {new("UIListLayout", {})})
                    stroke(list)
                    tw(list, 0.18, {Size = UDim2.fromOffset(160, h)})
                    for _, v in o.Values do
                        local it = new("TextButton", {BackgroundColor3 = C.panel, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 20), Text = "", ZIndex = 51, AutoButtonColor = false, Parent = list})
                        if o.Multi then
                            -- checkbox row: stays open, click toggles
                            local bx = new("Frame", {BackgroundColor3 = o.Value[v] and C.accent or C.box, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 0.5),
                                Position = UDim2.new(0, 6, 0.5, 0), Size = UDim2.fromOffset(12, 12), ZIndex = 52, Parent = it})
                            local bst = stroke(bx); bst.Color = o.Value[v] and C.accent or Color3.fromRGB(58, 58, 58)
                            local ck = new("Frame", {BackgroundTransparency = 1, Size = UDim2.fromOffset(12, 12), ZIndex = 53, Parent = bx})
                            local cks = new("UIScale", {Scale = o.Value[v] and 1 or 0, Parent = ck})
                            drawCheck(ck, Color3.new(1, 1, 1), 54)
                            local lb = label(tostring(v), 11, o.Value[v] and C.text or C.sub, FONT, {Parent = it, ZIndex = 52, Size = UDim2.new(1, -28, 1, 0), Position = UDim2.fromOffset(24, 0), TextTruncate = Enum.TextTruncate.AtEnd})
                            it.MouseEnter:Connect(function() tw(it, 0.12, {BackgroundColor3 = C.row}) end)
                            it.MouseLeave:Connect(function() tw(it, 0.12, {BackgroundColor3 = C.panel}) end)
                            it.MouseButton1Click:Connect(function()
                                local set = table.clone(o.Value); set[v] = not set[v] or nil
                                o.Value = set; paint()
                                tw(bx, 0.15, {BackgroundColor3 = set[v] and C.accent or C.box})
                                tw(bst, 0.15, {Color = set[v] and C.accent or Color3.fromRGB(58, 58, 58)})
                                tw(cks, 0.18, {Scale = set[v] and 1 or 0}, Enum.EasingStyle.Back)
                                tw(lb, 0.15, {TextColor3 = set[v] and C.text or C.sub})
                                if o._cb then task.spawn(o._cb, set) end
                            end)
                        else
                        label(tostring(v), 11, v == o.Value and C.accent or C.sub, FONT, {Parent = it, ZIndex = 52, Size = UDim2.new(1, -12, 1, 0), Position = UDim2.fromOffset(6, 0), TextTruncate = Enum.TextTruncate.AtEnd})
                        it.MouseEnter:Connect(function() tw(it, 0.12, {BackgroundColor3 = C.row}) end)
                        it.MouseLeave:Connect(function() tw(it, 0.12, {BackgroundColor3 = C.panel}) end)
                        it.MouseButton1Click:Connect(function() o:SetValue(v) end)
                        end
                    end
                end)
                page:GetPropertyChangedSignal("CanvasPosition"):Connect(close)
                -- click anywhere outside the list (or its button) closes it
                table.insert(Lib._conns, UIS2.InputBegan:Connect(function(inp)
                    if not list then return end
                    if inp.UserInputType ~= Enum.UserInputType.MouseButton1 and inp.UserInputType ~= Enum.UserInputType.Touch then return end
                    local m = Vector2.new(inp.Position.X, inp.Position.Y)  -- same space as AbsolutePosition
                    local function inside(g)
                        local p, sz = g.AbsolutePosition, g.AbsoluteSize
                        return m.X >= p.X and m.X <= p.X + sz.X and m.Y >= p.Y and m.Y <= p.Y + sz.Y
                    end
                    if not inside(list) and not inside(btn) then close() end
                end))
                main:GetPropertyChangedSignal("Visible"):Connect(close)
                paint()
                Lib.Options[id] = o
                return o
            end

            function tab:AddInput(id, i)
                local f = row(42)
                local o = {Value = i.Default or "", Type = "Input"}
                label(i.Title or id, 12, C.sub, FONT, {Parent = f})
                local tb = new("TextBox", {BackgroundColor3 = C.box, BorderSizePixel = 0, Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, 0, 0, 22),
                    Text = o.Value, PlaceholderText = i.Placeholder or "", PlaceholderColor3 = C.muted, TextColor3 = C.text, TextSize = 11, Font = FONT,
                    TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false, Parent = f})
                stroke(tb)
                new("UIPadding", {PaddingLeft = UDim.new(0, 6), Parent = tb})
                function o:SetValue(v) o.Value = tostring(v or ""); tb.Text = o.Value; if o._cb then task.spawn(o._cb, o.Value) end end
                function o:OnChanged(fn) o._cb = fn; task.spawn(fn, o.Value); return o end
                tb.FocusLost:Connect(function() o:SetValue(tb.Text) end)
                Lib.Options[id] = o
                return o
            end

            table.insert(Window.Tabs, tab)
            if #Window.Tabs == 1 then selectTab(tab) end
            return tab
        end

        function Window:SelectTab(i)
            local t = Window.Tabs[i]
            if t then selectTab(t) end
        end
        function Window:Destroy()
            for _, c in Lib._conns do pcall(function() c:Disconnect() end) end
            Lib._conns = {}
            pcall(function() gui:Destroy() end)
        end
        return Window
    end
    return Lib
end)()
X.Fluent = Fluent

local Window = Fluent:CreateWindow({Title="xSerndev", SubTitle="| Blox Fruits | v6.5 U31", TabWidth=160, MinimizeKey=Enum.KeyCode.Insert})
local Tabs = {
    Main      = Window:AddTab({Title="Main", Icon="home"}),
    Combat    = Window:AddTab({Title="Combat", Icon="swords"}),
    Bounty    = Window:AddTab({Title="Bounty", Icon="trophy"}),
    Farm      = Window:AddTab({Title="Farm", Icon="trending-up"}),
    Mastery   = Window:AddTab({Title="Mastery", Icon="target"}),
    Bosses    = Window:AddTab({Title="Bosses", Icon="skull"}),
    Sea       = Window:AddTab({Title="Sea Events", Icon="waves"}),
    HighLevel = Window:AddTab({Title="Leviathan", Icon="crown"}),
    Raids     = Window:AddTab({Title="Raids", Icon="flame"}),
    Christmas = Window:AddTab({Title="Christmas", Icon="gift"}),
    Fruits    = Window:AddTab({Title="Fruits", Icon="apple"}),
    Melee     = Window:AddTab({Title="Fighting Style", Icon="hand"}),
    Race      = Window:AddTab({Title="Race", Icon="zap"}),
    Haki      = Window:AddTab({Title="Rainbow Haki", Icon="award"}),
    Elite     = Window:AddTab({Title="Elite Hunter", Icon="crosshair"}),
    Trials    = Window:AddTab({Title="Trials", Icon="mountain"}),
    Event     = Window:AddTab({Title="Events", Icon="star"}),
    ESP       = Window:AddTab({Title="ESP", Icon="eye"}),
    Teleport  = Window:AddTab({Title="Teleport", Icon="map-pin"}),
    Tuning    = Window:AddTab({Title="Tuning", Icon="sliders"}),
    Webhook   = Window:AddTab({Title="Webhook", Icon="bell"}),
    Debug     = Window:AddTab({Title="Debug", Icon="terminal"}),
    Settings  = Window:AddTab({Title="Settings", Icon="cog"}),
}

for _, tab in pairs(Tabs) do
    local orig = tab.AddButton
    tab.AddButton = function(self, cfg)
        if type(cfg) == "table" and type(cfg.Callback) == "function" then
            local cb = cfg.Callback
            cfg.Callback = function(...) X._manualUntil = tick() + 15; return cb(...) end
        end
        return orig(self, cfg)
    end
end
----[ MAIN ]----
-- MAIN AUTOMATIONS (v6.9): Auto Observation, Auto Haki, Auto V3, Auto V4 - four separate features.
-- FEATURE RUNNER: one clean supervisor thread starts every feature step in a FRESH thread. Reason (log 21:10): a thread
-- that called into game code (the Observation module) lost the executor's capabilities ("lacking capability Plugin");
-- after that even logging failed and the feature was dead for good. Now a bad step only loses its own throw-away thread,
-- errors are logged by the supervisor, and a step that hangs > 10 s is abandoned.
-- VERIFIED from the dump:
--  * Observation.lua: E toggles observation (0.4 s debounce in the handler) and fires Remotes.CommE("Ken", active); needs
--    the "Ken" tag on the character, blocked while a "KenDisabled" child exists; Remotes.DisableKen fires when it breaks.
--  * Aura.lua: J = Remotes.CommF_:InvokeServer("Buso") when the character has the "Buso" tag; on = "HasBuso" child.
--  * RaceAbility.lua: T fires Remotes.CommE("ActivateAbility") when a race ability tool is in backpack/character.
--  * RaceV4Button.lua: transform needs the "Awakening" tool, Character.RaceEnergy.Value >= 1 and
--    Character.RaceTransformed.Value == false; the mobile button fires Events.ActivateRaceV4.
X.features = {}
X.addFeature = function(name, interval, step)
    X.features[name] = {interval = interval, step = step, next = 0, busy = false, startedAt = 0}
end
trackThread(task.spawn(function()
    while not X.Killed do
        task.wait(0.1)
        for name, f in X.features do
            if f.busy and tick() - f.startedAt > 10 then
                f.busy = false
                dbg("main", name .. ": step hung for 10 s - started a fresh one", true)
            end
            if not f.busy and tick() >= f.next then
                f.busy, f.next, f.startedAt = true, tick() + f.interval, tick()
                task.spawn(function()
                    local ok, err = pcall(f.step)
                    if not ok then f.err = tostring(err) end
                    f.busy = false
                end)
            end
            if f.err then
                local e = f.err
                f.err = nil
                if e ~= f.lastErr or tick() - (f.errAt or 0) > 10 then
                    f.lastErr, f.errAt = e, tick()
                    dbg("main", name .. " error (fresh thread next tick): " .. e, true)
                end
            end
        end
    end
end))
X.pressKey = function(key)
    if UIS:GetFocusedTextBox() then return false end  -- never type into chat
    VIM:SendKeyEvent(true, key, false, game)
    task.wait(0.06)
    VIM:SendKeyEvent(false, key, false, game)
    return true
end
X.alive = function()
    local c = LP.Character
    local h = c and c:FindFirstChildOfClass("Humanoid")
    return c, h and h.Health > 0 and h or nil
end
do  -- AUTO OBSERVATION (E)
    local K = {blockedUntil = 0, offSince = nil, pressedAt = 0, fails = 0, logAt = 0}
    pcall(function() trackConn(RS.Remotes:WaitForChild("DisableKen", 5).OnClientEvent:Connect(function() K.blockedUntil = tick() + 6 end)) end)
    -- state without ever blocking or touching game code in this thread: the game call runs in a throw-away thread
    local function kenActive()
        -- two independent throw-away threads: the game's own state query (can hang after a respawn) and a plain read
        -- of the observation manager's flag; the query wins when it answers within 0.5 s
        local box = {}
        task.spawn(function()
            local ok, v = pcall(function() return RS.Events.IsObservationActive:Invoke() end)
            if ok and v ~= nil then box.inv = v end
        end)
        task.spawn(function()
            local ok, v = pcall(function() local om = require(RS.Global).OM; return om and om.active end)
            if ok and v ~= nil then box.om = v end
        end)
        local t = tick()
        while box.inv == nil and tick() - t < 0.5 do task.wait() end
        if box.inv ~= nil then return box.inv end
        return box.om
    end
    X.addFeature("AutoObservation", 0.4, function()
        if not F.AutoObservation or F.MasterToggle == false then K.offSince = nil return end
        local c, h = X.alive()
        if not h then K.offSince = nil return end
        if tick() < K.blockedUntil or c:FindFirstChild("KenDisabled") then return end
        if not c:HasTag("Ken") then
            if tick() > K.logAt then K.logAt = tick() + 30; dbg("main", "AUTO OBSERVATION: this character has no observation haki (no Ken tag)", true) end
            return
        end
        local active = kenActive()
        if active == nil then
            if tick() > K.logAt then K.logAt = tick() + 30; dbg("main", "AUTO OBSERVATION: state unknown right now - not pressing E (it is a toggle)", true) end
            return
        end
        if active then K.offSince = nil return end
        -- off: wait until it has been off for 1 s (your own E presses and the game's 0.4 s debounce settle first)
        K.offSince = K.offSince or tick()
        if tick() - K.offSince < 1 or tick() - K.pressedAt < 2 then return end
        K.pressedAt = tick()
        X.pressKey(Enum.KeyCode.E)
        task.wait(1)
        if kenActive() == true then
            K.offSince, K.fails = nil, 0
            dbg("main", "AUTO OBSERVATION: on (E key)", true)
        else
            K.fails += 1
            dbg("main", "AUTO OBSERVATION: E key did not turn it on (try " .. K.fails .. ") - retrying in 2 s", true)
        end
    end)
end
do  -- AUTO HAKI (J, armament / body haki)
    local B = {offSince = nil, at = 0, logAt = 0, userPressAt = 0}
    -- Watch for USER's own J press and pause AutoBuso for 5s after it.
    -- Without this, AutoBuso races against the user's toggle: user presses J
    -- to turn haki OFF, 1s later AutoBuso turns it back ON.
    pcall(function()
        local UIS = game:GetService("UserInputService")
        trackConn(UIS.InputBegan:Connect(function(input, processed)
            if processed then return end
            if input.KeyCode == Enum.KeyCode.J then
                B.userPressAt = tick()
            end
        end))
    end)
    X.addFeature("AutoBuso", 0.4, function()
        if not F.AutoBuso or F.MasterToggle == false then B.offSince = nil return end
        -- RESPECT user's manual J for 5 seconds after they press it.
        if tick() - B.userPressAt < 5 then return end
        local c, h = X.alive()
        if not h then B.offSince = nil return end
        if not c:HasTag("Buso") then
            if tick() > B.logAt then B.logAt = tick() + 30; dbg("main", "AUTO HAKI: this character has no armament haki (no Buso tag)", true) end
            return
        end
        if c:FindFirstChild("HasBuso") then B.offSince = nil return end
        B.offSince = B.offSince or tick()
        if tick() - B.offSince < 1 or tick() - B.at < 2 then return end  -- J is a toggle: let your own presses settle
        B.at = tick()
        X.CF("Buso")  -- exactly what the J handler sends
        task.wait(1)
        if c:FindFirstChild("HasBuso") then
            B.offSince = nil
            dbg("main", "AUTO HAKI: armament haki on", true)
        else
            dbg("main", "AUTO HAKI: CommF_(Buso) sent but no HasBuso yet - retrying in 2 s", true)
        end
    end)
end
do  -- AUTO V3 (race ability, T, only while fighting)
    local RaceAbilityTools = {"Last Resort", "Agility", "Water Body", "Heavenly Blood", "Heightened Senses", "Energy Core", "Primordial Reign"}
    local V = {nextUse = 0, logAt = 0}
    X.addFeature("AutoRaceV3", 0.4, function()
        if not F.AutoRaceV3 or F.MasterToggle == false then return end
        local c, h = X.alive()
        if not h or tick() < V.nextUse then return end
        if tick() - math.max(X._combatAt or 0, X._seaFightAt or 0, X._hitAt or 0) >= 4 then return end
        local bp = LP:FindFirstChildOfClass("Backpack")
        local tool
        for _, n in RaceAbilityTools do
            if (bp and bp:FindFirstChild(n)) or c:FindFirstChild(n) then tool = n break end
        end
        if not tool then
            if tick() > V.logAt then V.logAt = tick() + 30; dbg("main", "AUTO V3: no race ability tool (V3 not unlocked?)", true) end
            return
        end
        V.nextUse = tick() + 6  -- real cooldown unknown: the server ignores early presses
        if X.pressKey(Enum.KeyCode.T) then
            dbg("main", "AUTO V3: T pressed (" .. tool .. ")", true)
        else
            CommE:FireServer("ActivateAbility")
            dbg("main", "AUTO V3: chat focused -> CommE(ActivateAbility) (" .. tool .. ")", true)
        end
    end)
end
do  -- AUTO V4 (transform when the race bar is full)
    local V = {nextTry = 0, logAt = 0, method = nil}
    local function transformed(c) local tr = c:FindFirstChild("RaceTransformed"); return tr ~= nil and tr.Value == true end
    local function waitTransformed(c, secs)
        local t = tick()
        while tick() - t < secs do if transformed(c) then return true end task.wait(0.1) end
        return transformed(c)
    end
    local tries = {
        {"ActivateRaceV4 event", function() RS.Events.ActivateRaceV4:Fire() end},
        {"Y key", function() X.pressKey(Enum.KeyCode.Y) end},
        {"Awakening tool", function(c)
            local h = c:FindFirstChildOfClass("Humanoid")
            local bp = LP:FindFirstChildOfClass("Backpack")
            local tool = c:FindFirstChild("Awakening") or (bp and bp:FindFirstChild("Awakening"))
            if not tool or not h then return end
            local prev = c:FindFirstChildOfClass("Tool")
            h:EquipTool(tool); task.wait(0.15)
            tool:Activate()
            task.wait(0.3)
            if prev and prev ~= tool and prev.Parent then h:EquipTool(prev) end
        end},
    }
    X.addFeature("AutoRaceV4", 0.5, function()
        if not F.AutoRaceV4 or F.MasterToggle == false then return end
        local c, h = X.alive()
        if not h or tick() < V.nextTry then return end
        local bp = LP:FindFirstChildOfClass("Backpack")
        local hasAw = c:FindFirstChild("Awakening") or (bp and bp:FindFirstChild("Awakening"))
        local en = c:FindFirstChild("RaceEnergy")
        if not hasAw or not en then
            if tick() > V.logAt then V.logAt = tick() + 30; dbg("main", string.format("AUTO V4: waiting (Awakening tool=%s, RaceEnergy=%s)", tostring(hasAw ~= nil), en and string.format("%.2f", en.Value) or "missing"), true) end
            return
        end
        if en.Value < 1 or transformed(c) then return end
        V.nextTry = tick() + 3
        local order = {}
        if V.method then for _, t in tries do if t[1] == V.method then order[1] = t end end end
        for _, t in tries do if t[1] ~= V.method then order[#order + 1] = t end end
        for _, t in order do
            -- each attempt in its own throw-away thread too (the event / tool run game code)
            task.spawn(function() pcall(t[2], c) end)
            if waitTransformed(c, 1.5) then
                V.method = t[1]
                dbg("main", "AUTO V4: transformed via " .. t[1], true)
                return
            end
            dbg("main", "AUTO V4: " .. t[1] .. " did not transform, trying the next way", true)
        end
        dbg("main", "AUTO V4: no method transformed (bar " .. string.format("%.2f", en.Value) .. ")", true)
        V.nextTry = tick() + 10
    end)
end
Tabs.Main:AddParagraph({Title="xSerndev v6.1", Content="lv" .. LP.Data.Level.Value .. " | " .. LP.Data.Race.Value .. " | " .. World.Current()})
Tabs.Main:AddToggle("MasterToggle",{Title="Master Toggle", Default=true}):OnChanged(function(v) F.MasterToggle=v; dbg("main","master="..tostring(v), true) end); F.MasterToggle=true
Tabs.Main:AddToggle("AntiAFK",{Title="Anti-AFK (silent)", Default=false}):OnChanged(function(v) F.AntiAFK=v; if v then U.enableAntiAFK() else U.disableAntiAFK() end end)
Tabs.Main:AddToggle("AutoDodge",{Title="Auto Dodge", Default=false}):OnChanged(function(v) F.AutoDodge=v end)
Tabs.Main:AddToggle("AutoObservation",{Title="Auto Observation haki (E, re-enables after it breaks)", Default=false}):OnChanged(function(v) F.AutoObservation=v end)
Tabs.Main:AddToggle("AutoBuso",{Title="Auto Haki (J, armament / body haki)", Default=false}):OnChanged(function(v) F.AutoBuso=v end)
Tabs.Main:AddToggle("AutoRaceV3",{Title="Auto V3 race ability (T) in fights: sea events, farm, bosses", Default=false}):OnChanged(function(v) F.AutoRaceV3=v end)
Tabs.Main:AddToggle("AutoRaceV4",{Title="Auto V4 transform (Y) when the race bar is full", Default=false}):OnChanged(function(v) F.AutoRaceV4=v end)
-- INFINITE ZOOM: Player.CameraMaxZoomDistance is what the default camera scripts clamp the scroll zoom to.
-- The game can set it back (respawn / its own scripts), so a change listener re-applies it while the toggle is on;
-- turning it off restores the value the game had.
do
    local ZOOM = 100000
    local origMax, conn
    local function apply()
        if LP.CameraMaxZoomDistance ~= ZOOM then
            pcall(function() LP.CameraMaxZoomDistance = ZOOM end)
        end
    end
    Tabs.Main:AddToggle("InfiniteZoom",{Title="Infinite camera zoom", Default=false}):OnChanged(function(v)
        F.InfiniteZoom = v
        if v then
            if not origMax then origMax = LP.CameraMaxZoomDistance end
            apply()
            if not conn then
                conn = trackConn(LP:GetPropertyChangedSignal("CameraMaxZoomDistance"):Connect(function()
                    if F.InfiniteZoom and not X.Killed then task.defer(apply) end
                end))
            end
            dbg("main", "infinite zoom ON (max zoom " .. ZOOM .. ", was " .. tostring(origMax) .. ")", true)
        else
            if conn then pcall(function() conn:Disconnect() end); conn = nil end
            if origMax then pcall(function() LP.CameraMaxZoomDistance = origMax end) end
            dbg("main", "infinite zoom OFF (max zoom back to " .. tostring(origMax) .. ")", true)
        end
    end)
end
Tabs.Main:AddToggle("AutoStats",{Title="Auto Stats (1x per second)", Default=false}):OnChanged(function(v) F.AutoStats=v end)
Tabs.Main:AddToggle("AutoBuyHaki",{Title="Auto Buy Haki (every 30s, unverified tags)", Default=false}):OnChanged(function(v) F.AutoBuyHaki=v end)
Tabs.Main:AddDropdown("StatPriority",{Title="Stat Priority", Values={"Melee","Sword","Gun","Fruit","Balanced"}, Default="Melee", Multi=false}):OnChanged(function(v) F.StatPriority=v end); F.StatPriority="Melee"
Tabs.Main:AddToggle("AutoSecretLevels",{Title="Secret Levels notice (claim flow unverified)", Default=false}):OnChanged(function(v) F.AutoSecretLevels=v end)
Tabs.Main:AddButton({Title="Redeem All Codes", Callback=redeem})
Tabs.Main:AddButton({Title="Rejoin", Callback=U.rejoin})
Tabs.Main:AddButton({Title="Server Hop (low)", Callback=function() U.hopLow(5) end})
Tabs.Main:AddButton({Title="Release Movement (unstick)", Callback=function()
    stopTween()
    local c, r = getChar()
    if r then for _, d in r:GetChildren() do
        if d:IsA("BodyVelocity") or d:IsA("BodyPosition") or d:IsA("BodyGyro") or d:IsA("LinearVelocity") or d:IsA("AlignPosition") then d:Destroy() end
    end end
    if c then for _, d in c:GetDescendants() do
        if d:IsA("BasePart") and (d.Name == "HumanoidRootPart" or d.Name:find("Torso")) then d.CanCollide = true end
    end end
end})

----[ COMBAT ]----
Tabs.Combat:AddToggle("KillAura",{Title="Kill Aura", Default=false}):OnChanged(function(v) F.KillAura=v end)
Tabs.Combat:AddSlider("KARange",{Title="Kill Aura Range", Default=80, Min=20, Max=400, Rounding=0}):OnChanged(function(v) S.KillAuraRange=v end); S.KillAuraRange=80
Tabs.Combat:AddButton({Title="Buy All Haki", Callback=buyHaki})

-- SLOW PUNCH = kill aura with configurable delay (1-50ms)
Tabs.Combat:AddToggle("SlowPunch",{Title="Slow Punch (kill aura w/ delay)", Default=false}):OnChanged(function(v) F.SlowPunch=v end)
Tabs.Combat:AddSlider("SlowPunchRange",{Title="Slow Punch Range (studs)", Default=50, Min=10, Max=500, Rounding=0}):OnChanged(function(v) S.SlowPunchRange=v end); S.SlowPunchRange=50
Tabs.Combat:AddSlider("SlowPunchHeight",{Title="Slow Punch hover height (studs above enemy)", Default=12, Min=3, Max=40, Rounding=0}):OnChanged(function(v) S.SlowPunchHeight=v end); S.SlowPunchHeight=12
Tabs.Combat:AddSlider("SlowPunchDelay",{Title="Slow Punch Delay (ms)", Default=25, Min=1, Max=50, Rounding=0}):OnChanged(function(v) S.SlowPunchDelay=v end); S.SlowPunchDelay=25
-- Slow Punch loop — nearest enemy IN RANGE → hover above → punch with ms delay
-- Uses same registerHit as Kill Aura (proven anti-cheat bypass)
trackThread(task.spawn(function()
    local function nearestEnemyInRange(range)
        local best, bd
        for _, v in safeEnemies() do
            local hrp = v:FindFirstChild("HumanoidRootPart")
            local hum = v:FindFirstChild("Humanoid")
            if hrp and hum and hum.Health > 0 then
                local d = dist(hrp)
                if d <= range and (not bd or d < bd) then
                    best, bd = v, d
                end
            end
        end
        return best
    end
    while not X.Killed do
        if F.SlowPunch and alive() then
            local range = S.SlowPunchRange or 50
            local target = nearestEnemyInRange(range)
            if target then
                local thrp = target.HumanoidRootPart
                local _, r, h = getChar()
                if r and h and h.Health > 0 then
                    -- hover 5s above target, facing them
                    pcall(function()
                        local hoverPos = thrp.Position + Vector3.new(0, S.SlowPunchHeight or 12, 0)
                        r.CFrame = CFrame.lookAt(hoverPos, thrp.Position)
                        r.AssemblyLinearVelocity = Vector3.zero
                    end)
                    -- punch
                    attackNearby(range, true)
                end
                -- ms delay between punches
                task.wait((S.SlowPunchDelay or 25) / 1000)
            else
                -- no enemy in range, light scan
                task.wait(0.15)
            end
        else
            task.wait(0.25)
        end
    end
end))

-- TWEEN TO PLAYER — dropdown + refresh
local Players = game:GetService("Players")
local function getServerPlayerNames()
    local names = {}
    for _, p in Players:GetPlayers() do
        if p ~= LP then table.insert(names, p.Name) end
    end
    if #names == 0 then table.insert(names, "(no players)") end
    return names
end
local tweenPlayerDD = Tabs.Combat:AddDropdown("TweenPlayerTarget",{Title="Player to tween", Values=getServerPlayerNames(), Default=getServerPlayerNames()[1], Multi=false}):OnChanged(function(v) F.TweenPlayerTarget=v end)
Tabs.Combat:AddButton({Title="Refresh Player List", Callback=function()
    local vals = getServerPlayerNames()
    pcall(function() tweenPlayerDD:SetValues(vals) end)
    Fluent:Notify({Title="Players", Content=#vals .. " players in server", Duration=3})
end})
Tabs.Combat:AddButton({Title="Tween to Player", Callback=function()
    local name = F.TweenPlayerTarget
    if not name or name == "(no players)" then
        Fluent:Notify({Title="Tween", Content="no player selected", Duration=3}); return
    end
    local p = Players:FindFirstChild(name)
    if not p or not p.Character or not p.Character:FindFirstChild("HumanoidRootPart") then
        Fluent:Notify({Title="Tween", Content="player not in workspace", Duration=3}); return
    end
    local pos = p.Character.HumanoidRootPart.Position
    dbg("tween","tween to " .. name .. " @ " .. math.floor(pos.X) .. "," .. math.floor(pos.Z), true)
    tween(pos + Vector3.new(0, 3, 3), S.TweenSpeed or 170)
end})

----[ BOUNTY FARM ]----
-- hunts nearest live PLAYER (not NPC), hovers above, M1 spams + rotates Z/X/C/V/F skills
-- retreats under X% HP, re-engages above Y% HP, server-hops when everyone killed 3× or no hittable target
Tabs.Bounty:AddParagraph({Title="Bounty Farm", Content="Hunts nearest real player (not AFK, not safe-zone, same team excluded). Hovers above them, cycles ALL weapons' Z/X/C/V/F + M1s continuously. Server-hops when the server is cleared."})

Tabs.Bounty:AddToggle("AutoBounty",{Title="Auto Bounty Farm", Default=false}):OnChanged(function(v) F.AutoBounty=v end)

-- M1s removed per user request. Only skill-cycler fires moves, all aimed at target.
Tabs.Bounty:AddToggle("BountyDeepDbg",{Title="Deep bounty debug (verbose logs — for sharing)", Default=false}):OnChanged(function(v) F.BountyDeepDbg=v end); F.BountyDeepDbg=false
-- Skill keys multi-select dropdown: which keys the clicker may press.
-- F.BountyKeys is a table {Z=true, X=true, C=true, V=false, F=false}.
-- Melee/Sword/Gun only use Z/X of this set (those weapons have only 2 skills);
-- Blox Fruit uses ALL enabled keys.
F.BountyKeys = {Z=true, X=true, C=true, V=false, F=false}
Tabs.Bounty:AddDropdown("BountyKeys",{
    Title="Skill keys to press",
    Values={"Z","X","C","V","F"},
    Default={Z=true, X=true, C=true},
    Multi=true,
}):OnChanged(function(v)
    -- v is a table {Z=true,X=true,...}
    F.BountyKeys = v or {}
end)

Tabs.Bounty:AddSlider("BountyHoverHeight",{Title="Hover height above player", Default=20, Min=4, Max=40, Rounding=0}):OnChanged(function(v) S.BountyHoverHeight=v end); S.BountyHoverHeight=20
-- TweenService hover speed in studs/sec. Linear motion from current pos to
-- hover point. 185 is the tuned default. Up to 500 if your ping allows.
-- Higher = faster follow when target runs.
Tabs.Bounty:AddSlider("BountyHoverP",{Title="Hover tween speed (studs/sec)", Default=185, Min=50, Max=500, Rounding=0}):OnChanged(function(v) S.BountyHoverP=v end); S.BountyHoverP=185
-- Skill rotation gap: how long between individual key presses.
-- Lower = faster move spam.
Tabs.Bounty:AddSlider("BountySkillGap",{Title="Skill press gap (ms)", Default=200, Min=50, Max=3000, Rounding=0}):OnChanged(function(v) S.BountySkillGap=v end); S.BountySkillGap=200
-- Weapon dwell: how long to spend on each weapon before cycling to the next.
Tabs.Bounty:AddSlider("BountyWeaponDwell",{Title="Seconds per weapon (Melee/Fruit/Sword/Gun)", Default=1, Min=1, Max=10, Rounding=0}):OnChanged(function(v) S.BountyWeaponDwell=v end); S.BountyWeaponDwell=1
-- Key hold: how long each VIM keypress is held. Shorter = faster chaining.
Tabs.Bounty:AddSlider("BountyKeyHold",{Title="Key hold time (ms)", Default=30, Min=20, Max=200, Rounding=0}):OnChanged(function(v) S.BountyKeyHold=v end); S.BountyKeyHold=30

Tabs.Bounty:AddToggle("BountyAutoHop",{Title="Auto server hop (after clear)", Default=true}):OnChanged(function(v) F.BountyAutoHop=v end); F.BountyAutoHop=true
Tabs.Bounty:AddSlider("BountyKillsPerPlayer",{Title="Kills per player before hop", Default=3, Min=1, Max=10, Rounding=0}):OnChanged(function(v) S.BountyKillsPerPlayer=v end); S.BountyKillsPerPlayer=3

Tabs.Bounty:AddSlider("BountyRetreatHP",{Title="Retreat when HP below (%)", Default=35, Min=5, Max=95, Rounding=0}):OnChanged(function(v) S.BountyRetreatHP=v end); S.BountyRetreatHP=35
Tabs.Bounty:AddSlider("BountyEngageHP",{Title="Re-engage when HP above (%)", Default=60, Min=5, Max=100, Rounding=0}):OnChanged(function(v) S.BountyEngageHP=v end); S.BountyEngageHP=60

Tabs.Bounty:AddToggle("BountyAutoLoadCfg",{Title="Auto-load bounty config on inject", Default=false}):OnChanged(function(v)
    F.BountyAutoLoadCfg = v
    if hasfs then pcall(function() writefile(CFG .. "/bounty_autoload.txt", v and "1" or "0") end) end
end)

-- DEEP BOUNTY DEBUG: prints ONLY to the executor console (no UI log pane, no
-- logfile append) so it stays easy to copy/paste and doesn't bloat the script's
-- normal log file. Gated by F.BountyDeepDbg toggle in the Bounty tab.
local function BDBG(fmt, ...)
    if not F.BountyDeepDbg then return end
    local args = {...}
    local msg
    if #args > 0 then
        local ok, s = pcall(string.format, fmt, table.unpack(args))
        msg = ok and s or (tostring(fmt).." [fmt-err]")
    else
        msg = tostring(fmt)
    end
    print(("[%s] [bdbg] %s"):format(os.date("%H:%M:%S"), msg))
end
-- BOUNTY LOOP STATE
local BountyState = {
    killCounts = {},        -- [userId] = kills counted against them this session
    lastTarget = nil,
    lastTargetAt = 0,
    retreating = false,
    hopPending = false,
    deadThisChase = {},     -- [userId] = true (reset after they respawn alive again)
    cfgFileBounty = CFG .. "/bounty.json",
    -- Chase tracking: when the nearest target stays the same across ticks AND
    -- its distance stays large (> CHASE_GIVEUP_DIST) for > CHASE_GIVEUP_SECONDS,
    -- temporarily ban them so the next-nearest target gets picked. Prevents
    -- infinite chase of a runner.
    chase = {},             -- [uid] = {startAt=tick, minDist=X, lastDist=X}
    runnerBan = {},         -- [uid] = tick() ban-expiry
}
-- how long a target may stay too far away before we give up on them
local CHASE_GIVEUP_SECONDS = 10
local CHASE_GIVEUP_DIST    = 250     -- "too far away" threshold for giveup
local RUNNER_BAN_SECONDS   = 20      -- ban a confirmed runner for N seconds
-- TARGET LOCK-ON: once we're chasing someone, don't switch to another target
-- just because they moved a bit further away. We stay locked until the current
-- target is unreachable (dead / safe-zone / runner-banned). This fixes the
-- "quits mid-tween when they stand still" complaint — before, if another
-- player happened to spawn closer during the tween, we'd re-pick immediately.
local TARGET_LOCK_TIMEOUT  = 15      -- max seconds to hold the lock without progress

local BountyKeys = {"AutoBounty","BountyHoverHeight","BountyHoverP",
    "BountySkillGap","BountyWeaponDwell","BountyKeyHold",
    "BountyKeys","BountyAutoHop","BountyKillsPerPlayer","BountyRetreatHP","BountyEngageHP","BountyAutoLoadCfg"}

local function saveBountyConfig()
    if not hasfs then Fluent:Notify({Title="Bounty", Content="no file API", Duration=3}); return end
    local out = {}
    for _, id in ipairs(BountyKeys) do
        local opt = Fluent.Options and Fluent.Options[id]
        if opt then
            local ok, v = pcall(function() return opt.Value end)
            if ok and (type(v) == "boolean" or type(v) == "number" or type(v) == "string") then out[id] = v end
        end
    end
    writefile(BountyState.cfgFileBounty, HttpService:JSONEncode(out))
    Fluent:Notify({Title="Bounty", Content="config saved", Duration=3})
end
local function loadBountyConfig(silent)
    if not hasfs or not isfile(BountyState.cfgFileBounty) then
        if not silent then Fluent:Notify({Title="Bounty", Content="no saved bounty config", Duration=3}) end
        return
    end
    local ok, data = pcall(function() return HttpService:JSONDecode(readfile(BountyState.cfgFileBounty)) end)
    if not ok or type(data) ~= "table" then return end
    for _, id in ipairs(BountyKeys) do
        local v = data[id]
        if v ~= nil then
            local opt = Fluent.Options and Fluent.Options[id]
            if opt then pcall(function() opt:SetValue(v) end) end
        end
    end
    if not silent then Fluent:Notify({Title="Bounty", Content="bounty config loaded", Duration=3}) end
end

Tabs.Bounty:AddButton({Title="Save Bounty Config", Callback=saveBountyConfig})
Tabs.Bounty:AddButton({Title="Load Bounty Config", Callback=function() loadBountyConfig(false) end})

-- auto-load bounty config on inject (independent from main config)
if hasfs and isfile(CFG .. "/bounty_autoload.txt") and readfile(CFG .. "/bounty_autoload.txt") == "1" then
    task.delay(1.2, loadBountyConfig, true)
end

-- helpers: find nearest real hittable player
-- Team rule: Marines can ONLY hit non-Marines (friendly fire off).
-- Pirates can hit ANYONE including other Pirates (pirate free-for-all).
-- No-team players are treated like Pirates (no skip).
local function isMarineTeamName(name)
    if not name then return false end
    local s = tostring(name):lower()
    return s:find("marine") ~= nil
end
-- Team excludes ONLY when the target also has a ForceField (spawn / PvP-off).
-- A same-team player WITHOUT a ForceField has PvP enabled (hardcore / free
-- PvP in BF) and IS attackable. The old blanket "same team = skip" ignored
-- those players and left bounty stuck on a dead target forever.
local function _playerHasForceField(p)
    local c = p.Character
    if not c then return false end
    return c:FindFirstChildOfClass("ForceField") ~= nil
end
local function teamExcludes(p)
    if not LP.Team or not isMarineTeamName(LP.Team.Name) then return false end
    if not p.Team then return false end
    if LP.Team ~= p.Team then return false end
    -- Same team → still attackable if they have NO ForceField (PvP on).
    return _playerHasForceField(p)
end
local function playerAlive(p)
    local c = p.Character
    if not c then return false end
    local h = c:FindFirstChildOfClass("Humanoid")
    local r = c:FindFirstChild("HumanoidRootPart")
    return h ~= nil and r ~= nil and h.Health > 0
end
-- VERIFIED via workspace_tree dump: Blox Fruits safe zones live at
-- workspace._WorldOrigin.SafeZones.Safezone (Part). 8 instances in Sea 3.
-- Fallback paths: workspace.SafeZones, workspace.Map.SafeZones.
-- A char is in a safe zone when HRP is inside ANY safezone part OR has ForceField.
-- Cached: scanning descendants every tick is wasteful; refresh once per 10s or when map changes.
local _safeZoneCache = {parts = {}, at = 0, invalidated = true}
local function _refreshSafeZoneCache()
    _safeZoneCache.parts = {}
    _safeZoneCache.at = tick()
    _safeZoneCache.invalidated = false
    -- 1) Try known paths first (fast)
    local rootNames = {"SafeZones", "_WorldOrigin.SafeZones", "Map.SafeZones"}
    local roots = {
        workspace:FindFirstChild("SafeZones"),
        workspace:FindFirstChild("_WorldOrigin") and workspace._WorldOrigin:FindFirstChild("SafeZones"),
        workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("SafeZones"),
    }
    for i, root in ipairs(roots) do
        if root then
            local before = #_safeZoneCache.parts
            for _, d in root:GetDescendants() do
                if d:IsA("BasePart") then
                    table.insert(_safeZoneCache.parts, d)
                end
            end
            BDBG("SZ cache: %s -> +%d parts", rootNames[i], #_safeZoneCache.parts - before)
        else
            BDBG("SZ cache: %s -> MISSING", rootNames[i])
        end
    end
    -- 2) FALLBACK: if nothing found, scan the whole workspace for any BasePart
    -- whose name or ancestor name matches "safezone" (case-insensitive). BF has
    -- moved these parts around between updates; this catches new locations.
    if #_safeZoneCache.parts == 0 then
        BDBG("SZ cache: known paths empty, scanning workspace by name")
        local scanned = 0
        for _, d in workspace:GetDescendants() do
            scanned = scanned + 1
            if scanned > 50000 then break end  -- safety: don't scan forever
            if d:IsA("BasePart") then
                local parent = d.Parent
                local hit = (d.Name:lower():find("safezone") ~= nil)
                           or (parent and parent.Name:lower():find("safezone") ~= nil)
                if hit then
                    table.insert(_safeZoneCache.parts, d)
                end
            end
        end
        BDBG("SZ cache: fallback scan found %d parts (scanned %d objects)",
            #_safeZoneCache.parts, scanned)
    end
    BDBG("SZ cache REFRESH complete: %d parts total", #_safeZoneCache.parts)
end
local function _getSafeZoneParts()
    if _safeZoneCache.invalidated or (tick() - _safeZoneCache.at > 10) then
        _refreshSafeZoneCache()
    end
    -- If the refresh produced zero parts (roots not yet loaded / sea transition
    -- in progress) short-circuit the 10s TTL: try again on the next call after
    -- 0.5s. Without this the cache would stick at 0 for the full TTL and every
    -- player would look "not in SZ" while BF's banner says we ARE in one.
    if #_safeZoneCache.parts == 0 and tick() - _safeZoneCache.at > 0.5 then
        BDBG("SZ cache: 0 parts, retry soon")
        _safeZoneCache.invalidated = true
    end
    return _safeZoneCache.parts
end
-- Safezone parts are typically flat disks on the ground. Extend the OBB
-- vertically by a fixed range (±150 studs) so HRP standing on top still matches,
-- but don't make it infinite or the whole map registers as safezone.
-- Horizontal margin: 6 studs outside the mesh (server radius > visual).
local SZ_MARGIN_XZ = 6
local SZ_MARGIN_Y  = 150
local function posInSafeZone(pos)
    if not pos then return false end
    local parts = _getSafeZoneParts()
    for _, part in parts do
        if part.Parent then
            local ok, local_p = pcall(function() return part.CFrame:PointToObjectSpace(pos) end)
            if ok then
                local hs = part.Size * 0.5
                if math.abs(local_p.X) <= hs.X + SZ_MARGIN_XZ
                   and math.abs(local_p.Z) <= hs.Z + SZ_MARGIN_XZ
                   and math.abs(local_p.Y) <= hs.Y + SZ_MARGIN_Y then
                    BDBG("posInSafeZone HIT: pos=(%.0f,%.0f,%.0f) matched %s size=(%.0f,%.0f,%.0f)",
                        pos.X, pos.Y, pos.Z, part:GetFullName(), part.Size.X, part.Size.Y, part.Size.Z)
                    return true
                end
            end
        end
    end
    if F.BountyDeepDbg and ((BountyState._posSZmissLog or 0) + 2 < tick()) then
        BountyState._posSZmissLog = tick()
        BDBG("posInSafeZone MISS: pos=(%.0f,%.0f,%.0f) cache=%d parts",
            pos.X, pos.Y, pos.Z, #parts)
    end
    return false
end
local function inSafeZone(p)
    local c = p.Character
    if not c then
        BDBG("inSafeZone(%s): no character", p.Name)
        return false
    end
    if c:FindFirstChildOfClass("ForceField") then
        BDBG("inSafeZone(%s): ForceField present -> true", p.Name)
        return true
    end
    local hrp = c:FindFirstChild("HumanoidRootPart")
    if hrp and posInSafeZone(hrp.Position) then
        BDBG("inSafeZone(%s): HRP in SZ -> true", p.Name)
        return true
    end
    return false
end
-- Secondary signal: the "Safe Zone - PvP disabled" banner exists in PlayerGui
-- when the character is inside a safe zone. If we can find ANY visible UI
-- containing those exact words, it's a safe zone.
-- CRITICAL: also check ScreenGui.Enabled up the chain (common on BF banners)
-- and match case-insensitively, since BF has used both "Safe Zone" and "SAFE ZONE".
local function _pgSafeZoneBannerVisible()
    local pg = LP:FindFirstChildOfClass("PlayerGui")
    if not pg then return false end
    for _, gui in pg:GetDescendants() do
        if gui:IsA("TextLabel") or gui:IsA("TextButton") then
            local txt = (gui.Text or ""):lower()
            if txt:find("safe zone") and (txt:find("pvp") or txt:find("disabled")) then
                -- Also require the label itself to be VISUALLY present. BF's HUD
                -- keeps the label widget in the tree even outside safe zones but
                -- zero-sizes it or sets TextTransparency=1 to hide it. Check both.
                local labelShown = gui.Visible
                    and (gui.TextTransparency or 0) < 1
                    and gui.AbsoluteSize.X > 0 and gui.AbsoluteSize.Y > 0
                if not labelShown then
                    BDBG("banner: %s matches text but widget itself not shown "
                        .."(Visible=%s TextTrans=%.2f AbsSize=%.0fx%.0f)",
                        gui:GetFullName(), tostring(gui.Visible),
                        gui.TextTransparency or 0,
                        gui.AbsoluteSize.X, gui.AbsoluteSize.Y)
                else
                    -- Walk up; log which exact ancestor fails so we know which
                    -- attribute BF toggles.
                    local vis, failReason = true, nil
                    local walker = gui.Parent
                    while walker and walker ~= pg do
                        if walker:IsA("GuiObject") and walker.Visible == false then
                            vis = false
                            failReason = "GuiObject.Visible=false @ "..walker:GetFullName()
                            break
                        end
                        if walker:IsA("ScreenGui") and walker.Enabled == false then
                            vis = false
                            failReason = "ScreenGui.Enabled=false @ "..walker:GetFullName()
                            break
                        end
                        if walker:IsA("LayerCollector") and walker.Enabled == false then
                            vis = false
                            failReason = "LayerCollector.Enabled=false @ "..walker:GetFullName()
                            break
                        end
                        -- Zero-size ancestor also hides children
                        if walker:IsA("GuiObject") and walker.AbsoluteSize.X == 0 then
                            vis = false
                            failReason = "zero-width @ "..walker:GetFullName()
                            break
                        end
                        walker = walker.Parent
                    end
                    if vis then
                        BDBG("banner HIT: %s text=%q (widget visible, ancestors ok)",
                            gui:GetFullName(), gui.Text or "")
                        if (BountyState._bannerLog or 0) + 5 < tick() then
                            BountyState._bannerLog = tick()
                            dbg("bounty", "safe-zone banner detected via PlayerGui", true)
                        end
                        return true
                    else
                        BDBG("banner: %s widget OK but ancestor hidden: %s",
                            gui:GetFullName(), failReason or "?")
                    end
                end
            end
        end
    end
    return false
end
-- Banner check result cache: scanning PlayerGui descendants every single loop
-- tick was eating ~30% CPU and causing the heavy lag the user reported.
-- Cache for 0.75s, which is still responsive for entering/leaving safe zones.
local _bannerCache = {at = 0, lpSZ = false, died = false}
-- Additional banner check: BF shows "Died Recently - PvP disabled" for a few
-- seconds after respawn. During that window attacks will be rejected and the
-- char can't move properly, so we must pause bounty like we would in a SZ.
local function _pgDiedRecentlyBannerVisible()
    local pg = LP:FindFirstChildOfClass("PlayerGui")
    if not pg then return false end
    for _, gui in pg:GetDescendants() do
        if gui:IsA("TextLabel") or gui:IsA("TextButton") then
            local txt = (gui.Text or ""):lower()
            if txt:find("died recently") and txt:find("pvp") then
                local labelShown = gui.Visible
                    and (gui.TextTransparency or 0) < 1
                    and gui.AbsoluteSize.X > 0 and gui.AbsoluteSize.Y > 0
                if labelShown then
                    local vis = true
                    local walker = gui.Parent
                    while walker and walker ~= pg do
                        if walker:IsA("GuiObject") and walker.Visible == false then vis=false; break end
                        if walker:IsA("ScreenGui") and walker.Enabled == false then vis=false; break end
                        if walker:IsA("LayerCollector") and walker.Enabled == false then vis=false; break end
                        walker = walker.Parent
                    end
                    if vis then return true end
                end
            end
        end
    end
    return false
end
-- LP's own safe-zone check — blocks ALL attacks when we're in a safe zone.
-- Cached: 0.75s is more than fast enough to react to zone transitions and
-- keeps the expensive PlayerGui descendants scan from running 15x/sec.
local function lpInSafeZone()
    if tick() - _bannerCache.at < 0.75 then
        return _bannerCache.lpSZ
    end
    local c = LP.Character
    if not c then
        _bannerCache = {at = tick(), lpSZ = false, died = false}
        return false
    end
    local result = false
    if c:FindFirstChildOfClass("ForceField") then result = true
    elseif _pgDiedRecentlyBannerVisible() then result = true
    elseif _pgSafeZoneBannerVisible() then result = true
    end
    if not result then
        local hrp = c:FindFirstChild("HumanoidRootPart")
        if hrp and posInSafeZone(hrp.Position) then result = true end
    end
    _bannerCache = {at = tick(), lpSZ = result, died = false}
    return result
end
-- invalidate the safezone cache on map change (travel between seas)
-- AND reset bounty hover state on respawn so a fresh char doesn't inherit
-- old PlatformStand / stuck-sample from the dead body.
trackConn(LP.CharacterAdded:Connect(function(c)
    _safeZoneCache.invalidated = true
    BountyState._stuckSample = nil
    BountyState.lastTarget = nil   -- force re-pick after respawn
    -- The new character spawns with PlatformStand=false; don't let a stale
    -- true value leak in during the first ticks. The loop will set it again
    -- when it actually starts hovering.
    task.wait(0.3)
    local h = c:FindFirstChildOfClass("Humanoid")
    if h then pcall(function() h.PlatformStand = false end) end
end))
-- BF character streaming: players outside ~500 studs have p.Character == nil
-- locally. Fall back to CommF_:InvokeServer("GetPlayerLocation", name) which
-- returns their server-side Vector3. Cache per-player (~5s) to avoid rate-limit
-- kicks. The remote may return nil or a table {CFrame=...}/{Position=...}; try
-- several shapes defensively because BF has tweaked this over versions.
BountyState._locCache = BountyState._locCache or {}
-- per-UserId tick() of the last observed death. BF's server-side cooldown is
-- ~5s; we use 6s to stay clear of the slop. Populated by:
--   a) a Humanoid.Died event on a streamed-out char becoming streamed-in
--   b) a Humanoid.HealthChanged that crosses to 0
--   c) a chat/notification banner saying "Player died recently"
BountyState.recentDead = BountyState.recentDead or {}
BountyState._deathWatch = BountyState._deathWatch or {}
local RECENT_DEAD_COOLDOWN = 6
local function _markDead(uid)
    if uid then
        BountyState.recentDead[uid] = tick()
        local p = Players:GetPlayerByUserId(uid)
        BDBG("_markDead: uid=%d name=%s cooldown=%ds", uid,
            p and p.Name or "?", RECENT_DEAD_COOLDOWN)
    end
end
local function _recentlyDied(uid)
    local at = BountyState.recentDead[uid]
    return at and (tick() - at < RECENT_DEAD_COOLDOWN)
end
local function _wireDeathWatch(p)
    if not p or p == LP or BountyState._deathWatch[p] then return end
    BountyState._deathWatch[p] = true
    local function hook(char)
        if not char then return end
        local h = char:FindFirstChildOfClass("Humanoid") or char:WaitForChild("Humanoid", 5)
        if not h then return end
        local uid = p.UserId
        pcall(function()
            h.Died:Connect(function() _markDead(uid) end)
        end)
        pcall(function()
            h.HealthChanged:Connect(function(hp)
                if hp <= 0 then _markDead(uid) end
            end)
        end)
    end
    if p.Character then hook(p.Character) end
    pcall(function()
        p.CharacterAdded:Connect(hook)
    end)
end
-- wire everyone currently in, and everyone who joins
for _, p in Players:GetPlayers() do _wireDeathWatch(p) end
pcall(function()
    Players.PlayerAdded:Connect(_wireDeathWatch)
end)
-- BF has no reliable server remote that returns another player's position.
-- "GetPlayerLocation" does not exist in v31. Instead we FORCE REPLICATION of
-- the target by setting LP.ReplicationFocus to them. Once Roblox streams their
-- char into our workspace we can read HRP normally. Cache the request so we
-- don't keep flipping focus every tick.
BountyState._focusQueue = BountyState._focusQueue or {}
BountyState._focusIdx = BountyState._focusIdx or 0
local function _requestStream(p)
    if not p or not p.Parent then return end
    local isNew = not BountyState._focusQueue[p.UserId]
    BountyState._focusQueue[p.UserId] = tick()
    if isNew then
        BDBG("_requestStream: queued %s (uid=%d), queueSize=%d",
            p.Name, p.UserId, (function()
                local n = 0; for _ in pairs(BountyState._focusQueue) do n=n+1 end; return n
            end)())
    end
end
-- Every tick, rotate ReplicationFocus to one queued player so Roblox streams
-- them in. Running on a separate task so it never blocks the attack loop.
task.spawn(function()
    while not (getgenv().xSern and getgenv().xSern.Killed) do
        task.wait(0.25)
        local pending = {}
        for uid, at in pairs(BountyState._focusQueue) do
            if tick() - at < 3 then pending[#pending+1] = uid
            else BountyState._focusQueue[uid] = nil end
        end
        if #pending > 0 then
            BountyState._focusIdx = BountyState._focusIdx + 1
            local uid = pending[((BountyState._focusIdx - 1) % #pending) + 1]
            local p = Players:GetPlayerByUserId(uid)
            if p and p.Character then
                pcall(function() LP.ReplicationFocus = p.Character end)
                BDBG("stream-task: ReplicationFocus -> %s (char present now)", p.Name)
            else
                BDBG("stream-task: wanted uid=%d name=%s but p.Character=%s",
                    uid, p and p.Name or "?", tostring(p and p.Character))
            end
        else
            pcall(function() LP.ReplicationFocus = nil end)
        end
    end
end)
-- Returns (position, hasLocalChar). Local HRP preferred; if the char isn't
-- streamed yet, queue a focus request and return nil for this tick.
local function _getPlayerPos(p)
    local hrp = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
    if hrp then
        BDBG("_getPlayerPos(%s): local HRP @ (%.0f,%.0f,%.0f)", p.Name,
            hrp.Position.X, hrp.Position.Y, hrp.Position.Z)
        return hrp.Position, true
    end
    BDBG("_getPlayerPos(%s): no local HRP (char=%s), queuing stream",
        p.Name, tostring(p.Character))
    _requestStream(p)
    return nil, false
end
-- Streamed-out players have no Humanoid locally. Treat them as alive unless
-- the server told us otherwise. Only players with a local Humanoid at Health<=0
-- are truly dead.
local function _playerLikelyAlive(p)
    local c = p.Character
    if not c then return true end -- streamed out = probably alive, far away
    local h = c:FindFirstChildOfClass("Humanoid")
    if not h then return true end -- loading
    return h.Health > 0
end
-- Fallback: BF shows a red banner "Player died recently, you can't attack them
-- yet!" when you try to hit someone within the 5s cooldown. If we see this
-- banner, flag the current target (lastTarget) as recently-dead so the loop
-- picks a different one immediately.
local function _checkPlayerDiedBanner()
    local pg = LP:FindFirstChild("PlayerGui")
    if not pg then return end
    for _, d in pg:GetDescendants() do
        if d:IsA("TextLabel") or d:IsA("TextButton") then
            local t = d.Text
            if t and (t:lower():find("died recently")
                      or t:lower():find("you can't attack them yet")) then
                -- walk parents, require everything to be Visible/Enabled
                local vis = true
                local n = d
                while n and n ~= pg do
                    if n:IsA("GuiObject") and n.Visible == false then vis = false; break end
                    if n:IsA("ScreenGui") and n.Enabled == false then vis = false; break end
                    n = n.Parent
                end
                if vis and BountyState.lastTarget then
                    _markDead(BountyState.lastTarget.UserId)
                end
                return
            end
        end
    end
end
-- Pick the nearest alive, hittable player (team + safezone filtered).
-- Distance is measured in 3D from LP's HRP. Scans the ENTIRE server, uses the
-- BF GetPlayerLocation remote for players outside our streaming range.
-- Validate a specific target still meets all pick criteria. Returns (pos,hasLocal)
-- when still valid, nil otherwise.
-- Per-target "last-moved" + jump tracker. Three kill criteria:
--  1. HRP stationary >1.5s (was 4s - ragdoll detection, more aggressive now)
--  2. HRP jumped >500 studs in a tick (respawn / server-teleport)
--  3. HRP teleported INTO a safe zone (BF respawn protection)
BountyState._lastMovedAt = BountyState._lastMovedAt or {}
BountyState._lastPos     = BountyState._lastPos     or {}
local function _looksRagdolled(p, pos)
    local uid = p.UserId
    local lastPos = BountyState._lastPos[uid]
    local now = tick()
    if not lastPos or (lastPos - pos).Magnitude > 1 then
        BountyState._lastPos[uid] = pos
        BountyState._lastMovedAt[uid] = now
        return false
    end
    local age = now - (BountyState._lastMovedAt[uid] or now)
    return age > 1.5
end
-- Detect respawn / server TP: HRP jumped >500 studs between ticks → player died
-- and respawned elsewhere. Mark dead and break the lock immediately.
BountyState._jumpPrevPos = BountyState._jumpPrevPos or {}
local function _looksTeleported(p, pos)
    local uid = p.UserId
    local prev = BountyState._jumpPrevPos[uid]
    BountyState._jumpPrevPos[uid] = pos
    if not prev then return false end
    return (prev - pos).Magnitude > 500
end
local function _targetStillValid(p)
    if not p or not p.Parent then return nil end
    if teamExcludes(p) then return nil end
    if _recentlyDied(p.UserId) then return nil end
    if not _playerLikelyAlive(p) then return nil end
    local pos, hasLocal = _getPlayerPos(p)
    if not pos then return nil end
    if posInSafeZone(pos) then
        -- Target walked / respawned into a safe zone → unhittable, break lock
        BDBG("target-in-SZ: %s pos=(%.0f,%.0f,%.0f), breaking lock", p.Name, pos.X, pos.Y, pos.Z)
        BountyState._jumpPrevPos[p.UserId] = nil
        return nil
    end
    if hasLocal and _looksTeleported(p, pos) then
        _markDead(p.UserId)
        BDBG("target-teleport: %s jumped >500 studs, marked dead (respawn/tp)", p.Name)
        return nil
    end
    if hasLocal and _looksRagdolled(p, pos) then
        _markDead(p.UserId)
        BDBG("ragdoll-detect: %s stationary >1.5s, marked dead", p.Name)
        return nil
    end
    -- Check ForceField too: a target that just respawned has FF for ~15s
    local c = p.Character
    if c and c:FindFirstChildOfClass("ForceField") then
        BDBG("target-has-FF: %s has ForceField, breaking lock", p.Name)
        return nil
    end
    return pos, hasLocal
end
local function nearestBountyTarget()
    BDBG("nearestBountyTarget: tick start; LP.Team=%s",
        LP.Team and LP.Team.Name or "nil")
    local myHrp = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
    if not myHrp then BDBG("nearestBountyTarget: my HRP nil"); return nil end
    _checkPlayerDiedBanner()
    if lpInSafeZone() then
        BDBG("nearestBountyTarget: LP in safe zone -> abort (no target)")
        if (BountyState._lpSZLog or 0) + 5 < tick() then
            BountyState._lpSZLog = tick()
            dbg("bounty", "LP is in a safe zone -> no target picked", true)
        end
        return nil
    end
    -- TARGET LOCK-ON with break-ratio: keep the locked target UNLESS another
    -- player is dramatically closer (< locked_dist * LOCK_BREAK_RATIO). This
    -- stops mid-tween switching when a locked target is 2000 studs away and
    -- someone 1800 studs away is suddenly marginally closer, while still
    -- allowing a switch to an obviously-closer player who spawned next to us.
    local LOCK_BREAK_RATIO = 0.5    -- new target must be at most 50% of locked's distance
    local lockDist = nil
    local locked = BountyState.lastTarget
    if locked and tick() - (BountyState.lastTargetAt or 0) < TARGET_LOCK_TIMEOUT then
        local pos, hasLocal = _targetStillValid(locked)
        if pos then
            lockDist = (pos - myHrp.Position).Magnitude
            BDBG("nearestBountyTarget: existing LOCK %s @ %.0f (age %.1fs), will break only if someone < %.0f studs",
                locked.Name, lockDist, tick() - BountyState.lastTargetAt,
                lockDist * LOCK_BREAK_RATIO)
        else
            BDBG("nearestBountyTarget: lock on %s broken (invalid)", locked.Name)
            BountyState.chase[locked.UserId] = nil
            BountyState.lastTarget = nil
            -- Clear per-target tracking + hover hold so next target starts fresh
            BountyState._jumpPrevPos[locked.UserId] = nil
            BountyState._lastPos[locked.UserId] = nil
            BountyState._lastMovedAt[locked.UserId] = nil
            if BountyState._clearHoldTarget then BountyState._clearHoldTarget() end
            if _hoverTween then pcall(function() _hoverTween:Cancel() end); _hoverTween = nil end
            locked = nil
        end
    else
        locked = nil
    end
    local best, bd, bestPos, bestLocal
    local myPos = myHrp.Position
    local skipped = {}
    local allPlayers = Players:GetPlayers()
    BDBG("nearestBountyTarget: scanning %d players, myPos=(%.0f,%.0f,%.0f)",
        #allPlayers, myPos.X, myPos.Y, myPos.Z)
    for _, p in allPlayers do
        if p ~= LP then
            _wireDeathWatch(p) -- lazy-wire anyone we missed
            if teamExcludes(p) then
                skipped[#skipped+1] = p.Name .. "(team)"
                BDBG("  [SKIP] %s: team-excluded (LP.Team=%s p.Team=%s)",
                    p.Name, LP.Team and LP.Team.Name or "?",
                    p.Team and p.Team.Name or "?")
            elseif _recentlyDied(p.UserId) then
                skipped[#skipped+1] = p.Name .. "(died-recently)"
                local ago = tick() - (BountyState.recentDead[p.UserId] or 0)
                BDBG("  [SKIP] %s: died %.1fs ago (cooldown %ds)",
                    p.Name, ago, RECENT_DEAD_COOLDOWN)
            -- runner-ban is NOT a hard skip anymore (user wants pure
            -- nearest-wins). Banned players stay in the candidate pool so
            -- "closest" always picks the truly nearest player on the map.
            elseif not _playerLikelyAlive(p) then
                skipped[#skipped+1] = p.Name .. "(dead)"
                BDBG("  [SKIP] %s: not alive", p.Name)
            else
                local pos, hasLocal = _getPlayerPos(p)
                if not pos then
                    skipped[#skipped+1] = p.Name .. "(no-loc)"
                    BDBG("  [SKIP] %s: no position (streamed out)", p.Name)
                elseif posInSafeZone(pos) then
                    skipped[#skipped+1] = p.Name .. "(safe)"
                    BDBG("  [SKIP] %s: in safe zone at (%.0f,%.0f,%.0f)",
                        p.Name, pos.X, pos.Y, pos.Z)
                elseif pos.Y < -1000 or pos.Y > 3000 then
                    -- ABSOLUTE sea-band check, not relative to our own Y
                    -- (we could be hovering 200+ studs above the map).
                    -- Sea 1 ≈ Y 0-100, Sea 3 ≈ Y 300-700, Sea 2 ≈ Y -5000.
                    -- Anything below -1000 or above 3000 is definitely out of reach.
                    skipped[#skipped+1] = p.Name .. "(other-sea)"
                    BDBG("  [SKIP] %s: other sea (pos.Y=%.0f absolute band)",
                        p.Name, pos.Y)
                else
                    local d = (pos - myPos).Magnitude
                    BDBG("  [CAND] %s: d=%.0f studs (%s)",
                        p.Name, d, hasLocal and "local-char" or "no-char")
                    if not bd or d < bd then
                        best, bd, bestPos, bestLocal = p, d, pos, hasLocal
                    end
                end
            end
        end
    end
    -- LOCK-ON evaluation: if we had a locked target and nobody beats it by
    -- LOCK_BREAK_RATIO, keep the lock. Otherwise the new nearest wins.
    if locked and lockDist then
        local lockedPos = select(1, _getPlayerPos(locked))
        if best and best ~= locked and bd < lockDist * LOCK_BREAK_RATIO then
            BDBG("LOCK BREAK: %s @ %.0f beats locked %s @ %.0f by >%.0f%% → switching",
                best.Name, bd, locked.Name, lockDist, (1 - LOCK_BREAK_RATIO) * 100)
        else
            BDBG("LOCK HOLD: keeping %s @ %.0f (new best was %s @ %.0f)",
                locked.Name, lockDist,
                best and best.Name or "nobody", bd or -1)
            best, bd, bestPos = locked, lockDist, lockedPos
        end
    end
    if best then
        BDBG("nearestBountyTarget: WINNER %s @ %.0f studs",
            best.Name, bd)
        dbg("bounty", string.format("TARGET -> %s @ %.0f studs", best.Name, bd), true)
    else
        BDBG("nearestBountyTarget: NO WINNER. skipped=[%s]",
            table.concat(skipped, ", "))
        if (BountyState._noTgtLog or 0) + 5 < tick() then
            BountyState._noTgtLog = tick()
            dbg("bounty", "no target. skipped: " .. table.concat(skipped, ", "), true)
        end
    end
    return best, bd, bestPos
end

-- check if there's ANYONE worth hunting server-wide, including streamed-out
-- players reachable via the remote. Mirrors nearestBountyTarget's filter.
local function anyHittablePlayer()
    for _, p in Players:GetPlayers() do
        if p ~= LP and not teamExcludes(p)
           and not _recentlyDied(p.UserId)
           and _playerLikelyAlive(p) then
            local pos = _getPlayerPos(p)
            if pos and not posInSafeZone(pos) then return true end
        end
    end
    return false
end

-- fire ALL weapons' skills (Z/X/C/V/F) + M1 while hovering above player
-- Uses same hit remote as Kill Aura, so M1s hit even from hover position
local BountyWeapons = {"Melee","Blox Fruit","Sword","Gun"}
local BountyKeyEnum = {Enum.KeyCode.Z, Enum.KeyCode.X, Enum.KeyCode.C, Enum.KeyCode.V, Enum.KeyCode.F}

-- BF anti-cheat: a kill where only ONE weapon type dealt damage is flagged as
-- "suspicious kill" → no bounty reward. The server requires >=2 different
-- weapon types to have landed damage on the target before the killing blow.
-- We track per-target which types have hit, and run a MIX PHASE that forces
-- a fresh hit from a not-yet-used type before switching into the regular
-- high-DPS rotation.
BountyState.hitTypes = BountyState.hitTypes or {}        -- {[uid]={Melee=true,...}}
BountyState._mixDone = BountyState._mixDone or {}        -- {[uid]=true} once >=2 types hit
local REQUIRED_HIT_TYPES = 2

local function _hitTypesForTarget(uid)
    BountyState.hitTypes[uid] = BountyState.hitTypes[uid] or {}
    return BountyState.hitTypes[uid]
end
local function _countHitTypes(uid)
    local n, t = 0, _hitTypesForTarget(uid)
    for _ in pairs(t) do n = n + 1 end
    return n
end
local function _markHitType(uid, weaponName)
    if not uid or not weaponName then return end
    local t = _hitTypesForTarget(uid)
    if not t[weaponName] then
        t[weaponName] = true
        dbg("bounty", "weapon-mix: "..weaponName.." on uid "..uid.." (now "
            .._countHitTypes(uid).."/"..REQUIRED_HIT_TYPES..")", true)
        if _countHitTypes(uid) >= REQUIRED_HIT_TYPES then
            BountyState._mixDone[uid] = true
        end
    end
end
-- Clear tracking when the target dies (respawn resets BF's weapon-damage set)
-- Hook into the existing _markDead via a wrapper on the Died event callers.
local _origMarkDead = _markDead
_markDead = function(uid)
    _origMarkDead(uid)
    BountyState.hitTypes[uid] = nil
    BountyState._mixDone[uid] = nil
end

-- Does the LP actually hold a tool of this weapon type?
local function _hasWeapon(weaponName)
    local c = LP.Character
    for _, src in {LP.Backpack, c} do
        if src then
            for _, t in src:GetChildren() do
                if t:IsA("Tool") and t.ToolTip == weaponName then return true end
            end
        end
    end
    return false
end
-- Build the list of weapon types that LP can actually use this moment.
local function _availableWeaponTypes()
    local out = {}
    for _, w in BountyWeapons do
        if _hasWeapon(w) then out[#out+1] = w end
    end
    return out
end

-- cache the last tool we tried to equip, so we're not re-equipping every M1 tick (tool spam)
local function bountyEnsureM1Weapon()
    local m1w = F.BountyM1Weapon or "Melee"
    local c = LP.Character
    local held = c and c:FindFirstChildOfClass("Tool")
    if held and held.ToolTip == m1w then return end  -- already holding it
    equipByTooltip(m1w)
end

-- Low-level: fire one registerHit on target. Does NOT equip (caller does that
-- so the weapon type we mark is the one actually swinging). Returns true on hit.
local function _rawHitTarget(target)
    local tc = target.Character
    if not tc then return false end
    local parts = {}
    for _, bp in tc:GetChildren() do
        if bp:IsA("BasePart") then parts[#parts+1] = {tc, bp} end
    end
    if #parts == 0 then return false end
    local ok = pcall(function()
        registerHit(parts, tc:FindFirstChild("Head") or parts[1][2])
    end)
    return ok
end

-- MIX PHASE: if the target hasn't yet been struck by REQUIRED_HIT_TYPES
-- different weapon types, pick one it hasn't been hit with yet, equip it, land
-- a hit, and mark it. Returns true if a mix-shot was done this tick (caller
-- should skip the regular attack to avoid double-M1 confusion).
local function _bountyMixPhase(target)
    local uid = target.UserId
    if BountyState._mixDone[uid] then
        BDBG("mix(%s): already done", target.Name)
        return false
    end
    local already = _hitTypesForTarget(uid)
    local pool = _availableWeaponTypes()
    local alreadyList = {}
    for k in pairs(already) do alreadyList[#alreadyList+1] = k end
    BDBG("mix(%s): pool=[%s] already=[%s] need=%d",
        target.Name, table.concat(pool, ","), table.concat(alreadyList, ","),
        REQUIRED_HIT_TYPES)
    local pick
    for _, w in pool do
        if not already[w] then pick = w; break end
    end
    if not pick then
        if _countHitTypes(uid) >= REQUIRED_HIT_TYPES then
            BountyState._mixDone[uid] = true
            BDBG("mix(%s): threshold reached, marking done", target.Name)
        else
            BDBG("mix(%s): no fresh weapon type available (pool exhausted)", target.Name)
        end
        return false
    end
    BDBG("mix(%s): PICK=%s -> equip", target.Name, pick)
    equipByTooltip(pick)
    -- longer settle: BF's registerHit validates against the currently-equipped
    -- tool; a 50ms wait sometimes fires before the equip replicates → the hit
    -- credits the previous weapon type. 150ms matches skillRotate.
    task.wait(0.15)
    local ok = _rawHitTarget(target)
    BDBG("mix(%s): rawHit=%s with %s", target.Name, tostring(ok), pick)
    if ok then _markHitType(uid, pick) end
    return true
end

-- SIMPLE M1: uses registerHit (same as Kill Aura). Works at hover distance.
-- No equip-cycling — attack with whatever weapon is currently held.
-- WEAPON CYCLE + KEY SET:
-- Melee/Sword/Gun have only Z + X skills. Blox Fruit has Z/X/C/V/F.
-- The cycler spends WEAPON_DWELL_SECONDS on each weapon, fires all enabled
-- keys for that weapon type, then switches. Order: Melee → Blox Fruit →
-- Sword → Gun → repeat.
local WeaponOrder = {"Melee", "Blox Fruit", "Sword", "Gun"}
local MeleeKeys = {Z=true, X=true}   -- these weapons only have 2 skills
local function _keysForWeapon(weapon)
    if weapon == "Blox Fruit" then
        return F.BountyKeys or {}
    end
    -- Melee/Sword/Gun: intersect user-enabled with Z/X
    local out = {}
    local userKeys = F.BountyKeys or {}
    if MeleeKeys.Z and userKeys.Z then out.Z = true end
    if MeleeKeys.X and userKeys.X then out.X = true end
    return out
end
local KeyEnum = {
    Z = Enum.KeyCode.Z, X = Enum.KeyCode.X,
    C = Enum.KeyCode.C, V = Enum.KeyCode.V, F = Enum.KeyCode.F,
}
local function _hasWeaponInInventory(wname)
    local c = LP.Character
    for _, src in {LP.Backpack, c} do
        if src then
            for _, t in src:GetChildren() do
                if t:IsA("Tool") and t.ToolTip == wname then return true end
            end
        end
        if c then break end
    end
    return false
end
-- HARD AIM: force HRP rotation + camera + mouse pointer onto the target, then
-- hold them for a few frames so BF's skill handler reads the correct direction
-- when the VIM key fires. We do NOT rely on the position tween carrying the
-- rotation (that was the bug — the tween end-CFrame rotation never actually
-- commits until the tween finishes, so mid-flight the aim is stale).
local function _aimAt(hrp)
    if not hrp then return end
    local _, myR = getChar()
    if not myR then return end
    local tgtPos = hrp.Position
    pcall(function()
        -- Rotate the char body toward the target. Keep current position; only change yaw/pitch.
        myR.CFrame = CFrame.lookAt(myR.Position, tgtPos)
        myR.AssemblyAngularVelocity = Vector3.zero
    end)
    local cam = workspace.CurrentCamera
    if cam then
        pcall(function()
            local behind = myR.Position - (tgtPos - myR.Position).Unit * 15
                             + Vector3.new(0, 5, 0)
            cam.CFrame = CFrame.lookAt(behind, tgtPos)
        end)
    end
    -- Mouse pointer aim (some BF skills check Mouse.Hit, not camera). Use VIM
    -- to move the mouse to the target's screen position.
    pcall(function()
        if cam then
            local sp, onScreen = cam:WorldToViewportPoint(tgtPos)
            if onScreen then
                VIM:SendMouseMoveEvent(sp.X, sp.Y, game)
            end
        end
    end)
end
-- Press one key. Cancels the position tween briefly so our forced aim sticks,
-- fires the key, then control returns to the main loop which re-issues hover.
local function _bountyPressKey(target, weapon, keyName)
    local hrp = target.Character and target.Character:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    -- STOP the position tween so myR.CFrame rotation we set below is NOT
    -- overwritten by the next tween step mid-press.
    if _hoverTween then
        pcall(function() _hoverTween:Cancel() end)
        _hoverTween = nil
    end
    -- Aim THREE times with a tiny gap so Roblox commits the rotation before VIM fires
    _aimAt(hrp)
    task.wait()
    _aimAt(hrp)
    local k = KeyEnum[keyName]
    if not k then return end
    BDBG("press %s (weapon=%s target=%s)", keyName, weapon, target.Name)
    local holdMs = S.BountyKeyHold or 30
    pcall(function()
        VIM:SendKeyEvent(true, k, false, game)
        task.wait(holdMs / 1000)
        VIM:SendKeyEvent(false, k, false, game)
    end)
    -- Re-aim right after release so follow-up VFX cones stay on target
    _aimAt(hrp)
    _markHitType(target.UserId, weapon)
end
-- Called from main loop every tick while hovering in position.
-- Advances the cycle state and fires at most one keypress per call.
-- The cycle state is per-target UID so changing targets resets it.
local function bountySkillRotate(target)
    local uid = target.UserId
    local cs = BountyState._cycleState
    if not cs or cs.uid ~= uid then
        cs = {
            uid = uid,
            wIdx = 1,
            wStart = tick(),
            keysFired = {},  -- keyName -> true for current weapon
        }
        BountyState._cycleState = cs
    end
    local now = tick()
    -- Weapon switch when dwell elapsed (user-tunable via slider)
    local dwell = S.BountyWeaponDwell or 1
    if now - cs.wStart >= dwell then
        cs.wIdx = (cs.wIdx % #WeaponOrder) + 1
        cs.wStart = now
        cs.keysFired = {}
        BDBG("weapon-switch -> %s", WeaponOrder[cs.wIdx])
    end
    -- Find first unfired enabled key for current weapon
    local wname = WeaponOrder[cs.wIdx]
    if not _hasWeaponInInventory(wname) then
        BDBG("skip weapon %s (not in inventory)", wname)
        -- fast-forward: advance to next weapon on next call
        cs.wStart = 0
        return
    end
    -- Equip the weapon (cheap no-op if already held)
    local held = LP.Character and LP.Character:FindFirstChildOfClass("Tool")
    if not held or held.ToolTip ~= wname then
        equipByTooltip(wname)
        task.wait(0.1)   -- let equip replicate
    end
    local wKeys = _keysForWeapon(wname)
    local picked
    for name, enabled in pairs(wKeys) do
        if enabled and not cs.keysFired[name] then picked = name; break end
    end
    if not picked then
        BDBG("all keys fired for %s this cycle, wait for next weapon", wname)
        return
    end
    cs.keysFired[picked] = true
    _bountyPressKey(target, wname, picked)
end

-- SIMPLE M1 (slow-punch kill-aura). Uses registerHit. Only fires AFTER the
-- mix threshold (>= 2 different weapon types already landed) — this is the
-- "suspicious kill" guard the user asked for.
local function bountyAttackOnce(target)
    local tc = target.Character
    if not tc then return end
    -- Aim first so M1 lands in the right direction
    local hrp = tc:FindFirstChild("HumanoidRootPart")
    if hrp then _aimAt(hrp) end
    local ok = _rawHitTarget(target)
    if ok then _markHitType(target.UserId, F.BountyM1Weapon or "Melee") end
end

-- TWEENSERVICE HOVER + STATIC HOLD.
-- Two modes:
--  1. Long-distance travel → real TweenService tween (constant stud/sec)
--  2. Close hold (<3 studs) → direct CFrame snap + zero velocity each tick
--     (gravity-proof, no bounce, aim-rotation sticks)
-- Re-tween threshold is 2 studs so hover TRACKS the enemy instead of drifting
-- behind. Rotation is rebuilt every call via lookAt, so aim follows target
-- continuously.
local HOVER_TWEEN_SPEED_DEFAULT = 185  -- studs per second (slider-tunable)
local _hoverTween = nil
local _hoverTweenTarget = nil
local function _bountyHoverStop()
    if _hoverTween then
        pcall(function() _hoverTween:Cancel() end)
        _hoverTween = nil
    end
    _hoverTweenTarget = nil
    local _, r, h = getChar()
    if h then pcall(function() h.PlatformStand = false end) end
    if r then
        pcall(function() r.AssemblyLinearVelocity = Vector3.zero end)
    end
end
local function _bountyHoverTo(hoverPos, lookAtPos)
    local _, r, h = getChar()
    if not r then return end
    if h then pcall(function() h.PlatformStand = false end) end
    -- Build the destination CFrame: position = hoverPos, orientation = lookAt target.
    local destCFrame
    if lookAtPos then
        destCFrame = CFrame.lookAt(hoverPos, lookAtPos)
    else
        destCFrame = CFrame.new(hoverPos) * (r.CFrame - r.CFrame.Position)
    end
    local dist = (r.Position - hoverPos).Magnitude
    -- CLOSE-HOLD MODE: inside 3 studs we SNAP every tick. This cancels gravity
    -- drift (the "bounce" the user reported) and makes the aim-rotation stick
    -- instantly instead of lagging behind the tween interpolation.
    if dist < 3 then
        if _hoverTween then
            pcall(function() _hoverTween:Cancel() end)
            _hoverTween = nil
        end
        pcall(function()
            r.CFrame = destCFrame
            r.AssemblyLinearVelocity = Vector3.zero
            r.AssemblyAngularVelocity = Vector3.zero
        end)
        _hoverTweenTarget = hoverPos
        return
    end
    -- TRAVEL MODE: real linear tween. Re-issue when target moves >2 studs
    -- (not 8) so we TRACK the enemy instead of drifting behind.
    local needNew = false
    if not _hoverTween or not _hoverTweenTarget then
        needNew = true
    elseif (_hoverTweenTarget - hoverPos).Magnitude > 2 then
        needNew = true
    elseif _hoverTween.PlaybackState ~= Enum.PlaybackState.Playing then
        needNew = true
    end
    if not needNew then return end
    local speed = S.BountyHoverP or HOVER_TWEEN_SPEED_DEFAULT
    speed = math.max(10, speed)
    local duration = dist / speed
    if _hoverTween then pcall(function() _hoverTween:Cancel() end) end
    local info = TweenInfo.new(duration, Enum.EasingStyle.Linear, Enum.EasingDirection.Out)
    _hoverTween = TS:Create(r, info, {CFrame = destCFrame})
    _hoverTweenTarget = hoverPos
    _hoverTween:Play()
end
-- STATIC HOLD for retreat / close-hover. Snap + zero velocity each call.
local function _bountyHoldStatic(cf)
    local _, r, h = getChar()
    if not r then return end
    if h then pcall(function() h.PlatformStand = false end) end
    if _hoverTween then
        pcall(function() _hoverTween:Cancel() end)
        _hoverTween = nil
    end
    pcall(function()
        r.CFrame = cf
        r.AssemblyLinearVelocity = Vector3.zero
        r.AssemblyAngularVelocity = Vector3.zero
    end)
end
-- 60Hz STEADY-HOLD via Heartbeat. The 100ms loop tick was too slow for a
-- stationary hover — gravity pulled the char down by ~1-2 studs between
-- ticks, which is exactly the "pingpong binnen inPos" the logs show.
-- Snap-range is 25 studs (matches inPos threshold) so hold engages the moment
-- the loop considers us "in position" — no more drift-reset-drift cycles.
BountyState._holdTarget = nil   -- {pos=Vector3, look=Vector3} or nil
local _steadyConn = nil
local function _startSteadyHold()
    if _steadyConn then return end
    _steadyConn = RunService.Heartbeat:Connect(function()
        local tgt = BountyState._holdTarget
        if not tgt then return end
        local _, r, h = getChar()
        if not r then return end
        local pos = tgt.pos
        local look = tgt.look
        local dist = (r.Position - pos).Magnitude
        -- SNAP whenever we're within 25 studs — this is the engage radius of
        -- the loop so hold is on the ENTIRE attack window. Travel >25 studs
        -- stays on the linear tween.
        if dist > 25 then return end
        if _hoverTween then
            pcall(function() _hoverTween:Cancel() end)
            _hoverTween = nil
        end
        local cf
        if look then
            cf = CFrame.lookAt(pos, look)
        else
            cf = CFrame.new(pos) * (r.CFrame - r.CFrame.Position)
        end
        pcall(function()
            r.CFrame = cf
            r.AssemblyLinearVelocity = Vector3.zero
            r.AssemblyAngularVelocity = Vector3.zero
        end)
    end)
end
local function _stopSteadyHold()
    BountyState._holdTarget = nil
    if _steadyConn then
        pcall(function() _steadyConn:Disconnect() end)
        _steadyConn = nil
    end
end
BountyState._hoverStop = function()
    _stopSteadyHold()
    _bountyHoverStop()
end
BountyState._setHoldTarget = function(pos, look)
    BountyState._holdTarget = {pos = pos, look = look}
    _startSteadyHold()
end
BountyState._clearHoldTarget = function()
    BountyState._holdTarget = nil
end
-- RETREAT ANCHOR: relative to ENEMY position, not absolute. Static Y+500
-- had a fatal flaw: the enemy could fly up with V3/Dragon/Fruit and reach us
-- from above during retreat. By anchoring N studs above the enemy's CURRENT
-- position each tick, we stay out of their reach even as they chase.
local RETREAT_STUDS_ABOVE_ENEMY = 350  -- high enough most ranged skills can't reach
local function retreatPos()
    local _, r = getChar()
    if not r then return nil end
    -- Get last-known enemy pos (prefer streamed HRP; fallback to last tracked)
    local enemyPos
    local lt = BountyState.lastTarget
    if lt and lt.Character then
        local thrp = lt.Character:FindFirstChild("HumanoidRootPart")
        if thrp then enemyPos = thrp.Position end
    end
    if not enemyPos then
        -- scan remaining players for nearest known pos as retreat anchor base
        local best, bd
        for _, p in Players:GetPlayers() do
            if p ~= LP and not teamExcludes(p) and not _recentlyDied(p.UserId) then
                local pos = _getPlayerPos(p)
                if pos then
                    local d = (r.Position - pos).Magnitude
                    if not best or d < bd then best, bd = pos, d end
                end
            end
        end
        enemyPos = best
    end
    if not enemyPos then
        -- no enemy at all → just hold our ground high
        if not BountyState._retreatAnchor then
            BountyState._retreatAnchor = Vector3.new(r.Position.X, r.Position.Y + 500, r.Position.Z)
        end
        return BountyState._retreatAnchor
    end
    -- LIVE ANCHOR: recompute every call from the enemy's current pos. This is
    -- what keeps us ABOVE them as they move or climb.
    local anchor = Vector3.new(enemyPos.X, enemyPos.Y + RETREAT_STUDS_ABOVE_ENEMY, enemyPos.Z)
    BountyState._retreatAnchor = anchor  -- stored so logs / debug still see it
    return anchor
end

local function bountyHop()
    if BountyState.hopPending then
        BDBG("bountyHop: already pending, skip")
        return
    end
    BountyState.hopPending = true
    BDBG("bountyHop: FIRING hopLow(8)")
    dbg("bounty", "HOP triggered — server cleared or no hittable player", true)
    pcall(function() notify("Bounty", "server cleared -> hopping", 5) end)
    task.wait(1)
    local ok, err = pcall(U.hopLow, 8)
    BDBG("bountyHop: hopLow result ok=%s err=%s", tostring(ok), tostring(err))
    -- Fallback timeout: if hopLow silently failed or server-swap didn't fire
    -- CharacterAdded, release the lock after 15s instead of 60s. 60s was too
    -- long — bounty was dead in the water while the user could see hittable
    -- players right there. CharacterAdded listener also resets this on
    -- post-hop respawn.
    task.delay(15, function() BountyState.hopPending = false end)
end

-- MAIN BOUNTY LOOP
trackThread(task.spawn(function()
    local wasEnabled = false
    while not X.Killed do
        -- FULL CLEANUP when user disables bounty: tear down hover physics, reset
        -- every piece of state. Otherwise leftover BodyVelocity/BodyGyro or stale
        -- state keeps interfering with the user's manual play (that was the
        -- "everything feels like level 1" bug).
        if not F.AutoBounty and wasEnabled then
            wasEnabled = false
            BountyState.retreating = false
            BountyState.hopPending = false
            BountyState._retreatTPAt = 0
            BountyState._retreatAnchor = nil
            BountyState._stuckSample = nil
            BountyState.lastTarget = nil
            BountyState.lastTargetAt = 0
            BountyState.chase = {}
            BountyState._lastTweenTo = nil
            pcall(stopTween)
            pcall(BountyState._hoverStop)  -- destroys BV + BG + unsets PlatformStand
            dbg("bounty", "disabled -> hover physics removed, char fully released", true)
        end
        if F.AutoBounty and alive() then
            wasEnabled = true
            local _, r, h = getChar()
            local hpPct = (h and h.MaxHealth and h.MaxHealth > 0) and (h.Health / h.MaxHealth * 100) or 100
            -- Retreat gate with STRICT handoff so the attack branch can't
            -- tween-back-to-target on the same tick a retreat started.
            local prevRetreating = BountyState.retreating
            if not BountyState.retreating and hpPct <= (S.BountyRetreatHP or 35) then
                BountyState.retreating = true
                BountyState._retreatTPAt = 0
                BountyState.lastTarget = nil
                BountyState.chase = {}
                pcall(stopTween)
                -- Tear down the attack BP/BG so retreat builds a fresh one pointed
                -- at the retreat anchor. Prevents "two hover forces fighting".
                pcall(BountyState._hoverStop)
                BDBG("RETREAT START: hpPct=%.1f threshold=%d", hpPct, S.BountyRetreatHP or 35)
                dbg("bounty", ("RETREAT: hp %.0f%% <= %d%%"):format(hpPct, S.BountyRetreatHP or 35), true)
                notify("Bounty", ("Retreating (%.0f%% HP)"):format(hpPct), 3)
            elseif BountyState.retreating and hpPct >= (S.BountyEngageHP or 60) then
                BountyState.retreating = false
                BountyState._retreatTPAt = 0
                BountyState._retreatAnchor = nil
                BountyState.lastTarget = nil
                pcall(stopTween)
                -- Tear down the retreat BP so next tick builds a fresh one
                -- aimed at the target. Prevents "two anchors fighting".
                pcall(BountyState._hoverStop)
                BDBG("RE-ENGAGE: hpPct=%.1f threshold=%d", hpPct, S.BountyEngageHP or 60)
                dbg("bounty", ("RE-ENGAGE: hp %.0f%% >= %d%%"):format(hpPct, S.BountyEngageHP or 60), true)
                notify("Bounty", ("Re-engaging (%.0f%% HP)"):format(hpPct), 3)
            end
            if BountyState.retreating then
                -- Retreat: 60Hz Heartbeat holds us AT the anchor, gravity-proof.
                -- Loop just updates the anchor pos; actual hold runs continuously.
                local rp = retreatPos()
                if r and rp then
                    local dist = (r.Position - rp).Magnitude
                    if dist > 60 then
                        BountyState._clearHoldTarget()   -- travel phase, let tween drive
                        _bountyHoverTo(rp, nil)
                    else
                        BountyState._setHoldTarget(rp, nil)   -- 60Hz static hold
                    end
                end
                task.wait(0.1)
            else
                local target, tdist, tpos = nearestBountyTarget()
                if target then
                    local uid = target.UserId
                    -- track if this target died since last tick → increment kill count
                    -- Only reliable when char is streamed; otherwise skip kill-counting this tick.
                    local hasLocalChar = target.Character
                        and target.Character:FindFirstChild("HumanoidRootPart") ~= nil
                    local alive_now = hasLocalChar and playerAlive(target) or true
                    if BountyState.deadThisChase[uid] and alive_now and hasLocalChar then
                        BountyState.deadThisChase[uid] = nil
                    end
                    if hasLocalChar and not alive_now and not BountyState.deadThisChase[uid] then
                        BountyState.deadThisChase[uid] = true
                        BountyState.killCounts[uid] = (BountyState.killCounts[uid] or 0) + 1
                        _markDead(uid)   -- enforce BF's 5s respawn cooldown
                        dbg("bounty", ("KILL #" .. BountyState.killCounts[uid] .. " on " .. target.Name), true)
                    end
                    if alive_now then
                        BountyState.lastTarget = target
                        BountyState.lastTargetAt = tick()
                        local thrp = target.Character and target.Character:FindFirstChild("HumanoidRootPart")
                        local tvel = Vector3.zero
                        if thrp then
                            pcall(function() tvel = thrp.AssemblyLinearVelocity end)
                        end
                        -- PREDICTIVE anchor: take target's current pos, add his
                        -- velocity * expected travel time so we aim ahead of him
                        -- instead of at where he was. Clamp ETA to 3s so we don't
                        -- fly into the sun when he's at mach speed.
                        local tweenSpeed = S.TweenSpeed or 170
                        local rawDist = (r and thrp) and (r.Position - thrp.Position).Magnitude or 0
                        local eta = math.clamp(rawDist / math.max(tweenSpeed, 1), 0, 3)
                        local predictedPos = thrp
                            and (thrp.Position + tvel * eta)
                            or tpos
                        BDBG("loop: target=%s hasLocal=%s raw=(%s) vel=(%.0f,%.0f,%.0f)|%.0f eta=%.2fs pred=(%.0f,%.0f,%.0f)",
                            target.Name, tostring(thrp ~= nil),
                            thrp and string.format("%.0f,%.0f,%.0f", thrp.Position.X, thrp.Position.Y, thrp.Position.Z) or "?",
                            tvel.X, tvel.Y, tvel.Z, tvel.Magnitude, eta,
                            predictedPos.X, predictedPos.Y, predictedPos.Z)
                        -- Runner-ban disabled per user request: always chase
                        -- the nearest player, even if they're outrunning us.
                        -- The target lock-on in nearestBountyTarget handles the
                        -- "don't switch mid-tween" problem on its own.
                        -- Steady hover: use TARGET'S ACTUAL position (not predictive)
                        -- as the hover anchor. Prediction-jitter was making the hover
                        -- point wobble which caused the "up/down bounce" the user
                        -- reported. Prediction is fine for AIM but bad for POSITION.
                        local anchorPos = thrp and thrp.Position or tpos
                        if anchorPos and r then
                            local hoverPos = anchorPos + Vector3.new(0, S.BountyHoverHeight or 20, 0)
                            local toHover = (r.Position - hoverPos).Magnitude
                            -- inPos == steady snap range (25). Once Heartbeat
                            -- snaps us, we're at 0 distance within 1 frame, so
                            -- attacks fire immediately after.
                            local inPosition = toHover <= 25
                            BDBG("hover: toHover=%.1f inPos=%s",
                                toHover, tostring(inPosition))
                            -- 60Hz steady-hold is set EVERY tick regardless of
                            -- inPosition state. The Heartbeat connection itself
                            -- gates on 25-stud range, so far-away ticks are
                            -- no-ops but as soon as the tween gets us close,
                            -- hold engages instantly (no 100ms gap of gravity).
                            BountyState._setHoldTarget(hoverPos, thrp and thrp.Position or anchorPos)
                            _bountyHoverTo(hoverPos, thrp and thrp.Position or anchorPos)
                            if inPosition and thrp then
                                local lpSZ = lpInSafeZone()
                                local tgtSZ = inSafeZone(target)
                                BDBG("attack-gate: inPos=%s lpSZ=%s tgtSZ=%s",
                                    tostring(inPosition), tostring(lpSZ), tostring(tgtSZ))
                                if lpSZ then
                                    BDBG("ATTACK SUPPRESSED: LP in safe zone -> releasing char")
                                    pcall(BountyState._hoverStop)
                                    if (BountyState._szLog or 0) + 5 < tick() then
                                        BountyState._szLog = tick()
                                        dbg("bounty", "LP in safe zone — attacks suppressed", true)
                                    end
                                elseif tgtSZ then
                                    BDBG("ATTACK SUPPRESSED: target %s in safe zone", target.Name)
                                    if (BountyState._szLog or 0) + 5 < tick() then
                                        BountyState._szLog = tick()
                                        dbg("bounty", "target entered safe zone — picking next", true)
                                    end
                                else
                                    BDBG("ATTACK GO: engaging %s", target.Name)
                                    local cam = workspace.CurrentCamera
                                    pcall(function()
                                        if cam then cam.CFrame = CFrame.lookAt(cam.CFrame.Position, thrp.Position) end
                                    end)
                                    -- SKILL CLICKER ONLY. No M1 anymore. Cycles through
                                    -- Melee/Fruit/Sword/Gun at WEAPON_DWELL_SECONDS each,
                                    -- firing enabled keys per weapon, all aimed at target.
                                    if (BountyState._lastSkill or 0) + ((S.BountySkillGap or 200) / 1000) < tick() then
                                        BountyState._lastSkill = tick()
                                        bountySkillRotate(target)
                                    end
                                end
                            elseif inPosition and not thrp then
                                BDBG("attack-gate: inPosition but target not streamed yet, waiting")
                            end
                        else
                            BDBG("loop: anchorPos=nil OR r=nil, cannot hover/attack")
                        end
                    end
                    -- check if everyone hittable has been killed N times → hop
                    if F.BountyAutoHop then
                        local threshold = S.BountyKillsPerPlayer or 3
                        local allCapped, anyFound = true, false
                        for _, p in Players:GetPlayers() do
                            if p ~= LP and not teamExcludes(p) and not _recentlyDied(p.UserId) then
                                local pos = _getPlayerPos(p)
                                if pos and not posInSafeZone(pos) then
                                    anyFound = true
                                    if (BountyState.killCounts[p.UserId] or 0) < threshold then
                                        allCapped = false
                                        break
                                    end
                                end
                            end
                        end
                        if anyFound and allCapped then
                            BDBG("all-capped-check: everyone killed %d times -> HOP", threshold)
                            bountyHop()
                        end
                    end
                    -- Attack/hover tick: 100ms. Fast enough that hover tracks the
                    -- enemy closely (no drift behind) and aim refreshes between
                    -- presses, but target *picking* is throttled separately
                    -- via the existing lock-on in nearestBountyTarget.
                    task.wait(0.1)
                else
                    local any = anyHittablePlayer()
                    local lpSZ = lpInSafeZone()
                    BDBG("no-target branch: anyHittable=%s lpSZ=%s autoHop=%s",
                        tostring(any), tostring(lpSZ), tostring(F.BountyAutoHop))
                    -- FIX: only hop when the server is truly cleared (no hittable
                    -- players). LP in a safe zone with hittable players outside
                    -- = wait for us to leave the zone, NOT hop. Earlier code had
                    -- `(not any or lpSZ)` which spammed hops the moment we
                    -- touched a safe-zone edge, locking bounty for 60s per hop.
                    if F.BountyAutoHop and not any then bountyHop() end
                    -- FULL HOVER RELEASE while idle: tear down BodyVelocity/BodyGyro
                    -- so manual play works. User's complaint: "na bounty voelt
                    -- alles als level 1" — this is the fix.
                    pcall(BountyState._hoverStop)
                    task.wait(1)
                end
            end
        else
            task.wait(0.5)
        end
    end
end))
-- reset kill counts + dead cache whenever a brand-new server is entered
trackConn(LP.CharacterAdded:Connect(function()
    -- fresh character = possibly new server; wipe kill tracking only if we just hopped
    if BountyState.hopPending then
        BountyState.killCounts = {}
        BountyState.deadThisChase = {}
        BountyState.hopPending = false
        dbg("bounty", "new server detected, kill counts reset", true)
    end
end))

----[ FLY - WASD + Space/Shift, camera-relative, server-safe ]----
-- BodyVelocity + BodyGyro approach: moves char physically so server accepts
-- speed cap 250 studs/sec to stay under anti-cheat teleport detection
S.FlySpeed = 60
local flyState = {bv=nil, bg=nil, conn=nil, inputConn1=nil, inputConn2=nil, keys={W=false,A=false,S=false,D=false,Space=false,LeftShift=false}}
local function startFly()
    if flyState.bv then return end
    local char, r, h = getChar()
    if not r or not h then return end
    -- clean any old flight objects
    for _, d in r:GetChildren() do
        if d.Name == "xSernFly_BV" or d.Name == "xSernFly_BG" then d:Destroy() end
    end
    -- disable death from falling + platform stand off
    pcall(function() h:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false) end)
    pcall(function() h:SetStateEnabled(Enum.HumanoidStateType.Freefall, false) end)
    pcall(function() h:SetStateEnabled(Enum.HumanoidStateType.Landed, false) end)
    pcall(function() h.PlatformStand = false end)

    local bv = Instance.new("BodyVelocity")
    bv.Name = "xSernFly_BV"
    bv.MaxForce = Vector3.new(1e9, 1e9, 1e9)
    bv.Velocity = Vector3.zero
    bv.Parent = r
    local bg = Instance.new("BodyGyro")
    bg.Name = "xSernFly_BG"
    bg.MaxTorque = Vector3.new(1e9, 1e9, 1e9)
    bg.P = 1e5
    bg.D = 500
    bg.CFrame = workspace.CurrentCamera.CFrame
    bg.Parent = r
    flyState.bv = bv
    flyState.bg = bg

    -- key listeners
    flyState.inputConn1 = UIS.InputBegan:Connect(function(input, gp)
        if gp then return end
        local k = input.KeyCode
        if k == Enum.KeyCode.W then flyState.keys.W = true end
        if k == Enum.KeyCode.A then flyState.keys.A = true end
        if k == Enum.KeyCode.S then flyState.keys.S = true end
        if k == Enum.KeyCode.D then flyState.keys.D = true end
        if k == Enum.KeyCode.Space then flyState.keys.Space = true end
        if k == Enum.KeyCode.LeftShift then flyState.keys.LeftShift = true end
    end)
    flyState.inputConn2 = UIS.InputEnded:Connect(function(input)
        local k = input.KeyCode
        if k == Enum.KeyCode.W then flyState.keys.W = false end
        if k == Enum.KeyCode.A then flyState.keys.A = false end
        if k == Enum.KeyCode.S then flyState.keys.S = false end
        if k == Enum.KeyCode.D then flyState.keys.D = false end
        if k == Enum.KeyCode.Space then flyState.keys.Space = false end
        if k == Enum.KeyCode.LeftShift then flyState.keys.LeftShift = false end
    end)
    trackConn(flyState.inputConn1); trackConn(flyState.inputConn2)

    -- render loop: compute camera-relative velocity
    flyState.conn = RunService.RenderStepped:Connect(function()
        if not flyState.bv or not flyState.bv.Parent then return end
        local cam = workspace.CurrentCamera
        if not cam then return end
        local look = cam.CFrame.LookVector
        local right = cam.CFrame.RightVector
        local up = Vector3.new(0, 1, 0)
        local v = Vector3.zero
        if flyState.keys.W then v = v + look end
        if flyState.keys.S then v = v - look end
        if flyState.keys.A then v = v - right end
        if flyState.keys.D then v = v + right end
        if flyState.keys.Space then v = v + up end
        if flyState.keys.LeftShift then v = v - up end
        if v.Magnitude > 0 then v = v.Unit * (S.FlySpeed or 60) end
        flyState.bv.Velocity = v
        flyState.bg.CFrame = cam.CFrame
    end)
    trackConn(flyState.conn)
    dbg("fly","ENABLED speed=" .. (S.FlySpeed or 60), true)
end
local function stopFly()
    if flyState.conn then pcall(function() flyState.conn:Disconnect() end); flyState.conn=nil end
    if flyState.inputConn1 then pcall(function() flyState.inputConn1:Disconnect() end); flyState.inputConn1=nil end
    if flyState.inputConn2 then pcall(function() flyState.inputConn2:Disconnect() end); flyState.inputConn2=nil end
    if flyState.bv then pcall(function() flyState.bv:Destroy() end); flyState.bv=nil end
    if flyState.bg then pcall(function() flyState.bg:Destroy() end); flyState.bg=nil end
    for k in pairs(flyState.keys) do flyState.keys[k] = false end
    -- restore humanoid states
    local _, _, h = getChar()
    if h then
        pcall(function() h:SetStateEnabled(Enum.HumanoidStateType.FallingDown, true) end)
        pcall(function() h:SetStateEnabled(Enum.HumanoidStateType.Freefall, true) end)
        pcall(function() h:SetStateEnabled(Enum.HumanoidStateType.Landed, true) end)
    end
    dbg("fly","disabled", true)
end
-- re-start fly on respawn if toggle still on
trackConn(LP.CharacterAdded:Connect(function()
    if F.Fly then
        task.wait(1.5)  -- wait for char to load
        startFly()
    end
end))

Tabs.Combat:AddToggle("Fly",{Title="Fly (WASD + Space up + LeftShift down)", Default=false}):OnChanged(function(v)
    F.Fly = v
    if v then startFly() else stopFly() end
end)
Tabs.Combat:AddSlider("FlySpeed",{Title="Fly Speed (studs/sec, 250+ risky)", Default=60, Min=20, Max=500, Rounding=0}):OnChanged(function(v) S.FlySpeed=v end)

-- PLAYER NOCLIP — walk through all parts
-- Heartbeat loop sets CanCollide=false on all character BaseParts. Also handles char respawn.
getgenv().xSern_playerNoclip = (function()
    local conn, respawnConn
    local function apply(c)
        if not c then return end
        for _, p in c:GetDescendants() do
            if p:IsA("BasePart") and p.CanCollide then
                pcall(function() p.CanCollide = false end)
            end
        end
    end
    return {
        start = function()
            if conn then return end
            conn = game:GetService("RunService").Stepped:Connect(function()
                if not F.PlayerNoclip then return end
                apply(LP.Character)
            end)
            respawnConn = LP.CharacterAdded:Connect(function(c)
                task.wait(0.5)
                apply(c)
            end)
        end,
        stop = function()
            if conn then pcall(function() conn:Disconnect() end); conn = nil end
            if respawnConn then pcall(function() respawnConn:Disconnect() end); respawnConn = nil end
            -- restore collision (approximate - only HRP/Head stay non-collide in Roblox default)
            local c = LP.Character
            if c then
                for _, p in c:GetDescendants() do
                    if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then
                        pcall(function() p.CanCollide = true end)
                    end
                end
            end
        end,
    }
end)()
Tabs.Combat:AddToggle("PlayerNoclip",{Title="Player Noclip (walk through walls)", Default=false}):OnChanged(function(v)
    F.PlayerNoclip = v
    if v then getgenv().xSern_playerNoclip.start(); dbg("pnoclip","ENABLED",true)
    else getgenv().xSern_playerNoclip.stop(); dbg("pnoclip","disabled",true) end
end)

----[ FARM ]----
Tabs.Farm:AddToggle("AutoFarmLevel",{Title="Auto Farm (uses GetBestQuestNPC)", Default=false}):OnChanged(function(v)
    F.AutoFarmLevel=v
    if v then F.AutoFarmMaterial=false F.AutoBoss=false F.AutoSeaEvent=false F.Raid_Dark=false F.AutoChristmas=false end
end)
Tabs.Farm:AddSlider("FarmRadius",{Title="Nearest-mob Radius", Default=2000, Min=500, Max=6000, Rounding=0}):OnChanged(function(v) F.FarmRadius=v end); F.FarmRadius=2000
Tabs.Farm:AddDropdown("MaterialTarget",{Title="Material", Values={"Leather","Fish Tail","Conjured Cocoa","Dragon Scale","Gunpowder","Mini Tusk","Bones","Magma Ore","Ectoplasm","Mystic Droplet","Radioactive Material","Vampire Fang","Angel Wings","Candy Cane"}, Default="Dragon Scale", Multi=false}):OnChanged(function(v) F.MaterialTarget=v end); F.MaterialTarget="Dragon Scale"
Tabs.Farm:AddToggle("AutoFarmMaterial",{Title="Auto Farm Material", Default=false}):OnChanged(function(v)
    F.AutoFarmMaterial=v
    if v then F.AutoFarmLevel=false F.AutoBoss=false F.AutoSeaEvent=false F.Raid_Dark=false F.AutoChristmas=false F.CitizenFarm=false F.BartiloFarm=false end
end)
Tabs.Farm:AddParagraph({Title="MEGA XP QUESTS", Content="Citizen (Sea 3, Forest Pirates) and Bartilo (Sea 2, Swan Pirates) quests. Rewards not verified."})
Tabs.Farm:AddToggle("CitizenFarm",{Title="Auto Citizen Quest (250M XP)", Default=false}):OnChanged(function(v)
    F.CitizenFarm=v
    if v then F.AutoFarmLevel=false F.AutoFarmMaterial=false F.AutoBoss=false F.AutoSeaEvent=false F.Raid_Dark=false F.AutoChristmas=false F.BartiloFarm=false end
end)
Tabs.Farm:AddToggle("BartiloFarm",{Title="Auto Bartilo Quest (35M XP)", Default=false}):OnChanged(function(v)
    F.BartiloFarm=v
    if v then F.AutoFarmLevel=false F.AutoFarmMaterial=false F.AutoBoss=false F.AutoSeaEvent=false F.Raid_Dark=false F.AutoChristmas=false F.CitizenFarm=false end
end)

----[ MASTERY ]----
local function masteryMobValues()
    local vals = {"Auto (per weapon)"}
    for _, e in (getgenv().xSern_spawnList()) do table.insert(vals, ("%s [Lv. %d]"):format(e.name, e.lv)) end
    return vals
end
local masteryMobDD = Tabs.Mastery:AddDropdown("MasteryMob",{Title="Mob to farm (current sea)", Values=masteryMobValues(), Default="Auto (per weapon)", Multi=false}):OnChanged(function(v) F.MasteryMob=v end); F.MasteryMob="Auto (per weapon)"
Tabs.Mastery:AddButton({Title="Refresh mob list (after changing sea)", Callback=function()
    local vals = masteryMobValues()
    masteryMobDD:SetValues(vals)
    Fluent:Notify({Title="Mastery", Content=(#vals - 1) .. " mobs found in " .. World.Current(), Duration=4})
end})
Tabs.Mastery:AddToggle("MasterySkills",{Title="Gun/Fruit: also use skills Z-F", Default=false}):OnChanged(function(v) F.MasterySkills=v end); F.MasterySkills=false
Tabs.Mastery:AddSlider("MasteryRangedHeight",{Title="Gun/Fruit hover height above mob", Default=18, Min=6, Max=60, Rounding=0}):OnChanged(function(v) S.MasteryRangedHeight=v end); S.MasteryRangedHeight=18
Tabs.Mastery:AddDropdown("MasteryWeapon",{Title="Weapon to grind", Values={"Melee","Sword","Gun","Fruit"}, Default="Melee", Multi=false}):OnChanged(function(v) F.MasteryWeapon=v end); F.MasteryWeapon="Melee"
Tabs.Mastery:AddToggle("AutoMastery",{Title="Auto Mastery Farm", Default=false}):OnChanged(function(v)
    F.AutoMastery=v
    if v then F.AutoFarmLevel=false F.AutoFarmMaterial=false F.AutoBoss=false F.AutoSeaEvent=false F.Raid_Dark=false F.AutoChristmas=false F.CitizenFarm=false F.BartiloFarm=false end
end)
Tabs.Mastery:AddButton({Title="TP to Current Mastery Mob", Callback=function()
    local sea = World.Current()
    local mob = MasteryMobs[F.MasteryWeapon or "Melee"] and MasteryMobs[F.MasteryWeapon or "Melee"][sea]
    local MP = getgenv().xSern_MasteryPos
    if mob and MP[mob] then tween(MP[mob], S.TweenSpeed or 170) end
end})

----[ BOSSES ]----
local bossDropdown
local function refreshBossList()
    if bossDropdown then
        local list = bossList(World.Current())
        bossDropdown:SetValues(list)
        if list[1] then bossDropdown:SetValue(list[1]); F.BossTarget = list[1] end
    end
end
Tabs.Bosses:AddParagraph({Title="Current Sea: "..World.Current(), Content="list filtered by current sea. switch sea → Refresh."})
bossDropdown = Tabs.Bosses:AddDropdown("BossTarget",{Title="Boss (sea-filtered)", Values=bossList(), Default=bossList()[1], Multi=false})
bossDropdown:OnChanged(function(v) F.BossTarget=v end); F.BossTarget=bossList()[1]
Tabs.Bosses:AddButton({Title="Refresh Boss List", Callback=refreshBossList})
Tabs.Bosses:AddToggle("AutoBoss",{Title="Auto Boss Farm", Default=false}):OnChanged(function(v)
    F.AutoBoss=v
    if v then F.AutoFarmLevel=false F.AutoFarmMaterial=false F.AutoSeaEvent=false F.Raid_Dark=false F.AutoChristmas=false end
end)
Tabs.Bosses:AddButton({Title="TP to Boss", Callback=function()
    local sea = World.Current()
    local realName = (F.BossTarget or ""):gsub(" %(elite%)$", "")
    local p = Bosses[sea] and Bosses[sea][realName]
    if p then tweenWait(p, S.TweenSpeed or 280) else Fluent:Notify({Title="xSerndev", Content="no fixed spawn", Duration=3}) end
end})

----[ SEA EVENTS ]----
Tabs.Sea:AddToggle("SeaEvt_Beast1",{Title="Sea Beast I (low tier)", Default=false}):OnChanged(function(v) F.SeaEvt_Beast1=v end); F.SeaEvt_Beast1=true
Tabs.Sea:AddToggle("SeaEvt_Beast2",{Title="Sea Beast II (mid tier)", Default=false}):OnChanged(function(v) F.SeaEvt_Beast2=v end); F.SeaEvt_Beast2=true
Tabs.Sea:AddToggle("SeaEvt_Beast3",{Title="Sea Beast III (high tier)", Default=false}):OnChanged(function(v) F.SeaEvt_Beast3=v end); F.SeaEvt_Beast3=true
Tabs.Sea:AddToggle("SeaEvt_Terror",{Title="Terror Shark", Default=false}):OnChanged(function(v) F.SeaEvt_Terror=v end)
Tabs.Sea:AddToggle("SeaEvt_Ghost",{Title="Ghost / Haunted Ship (Ship Raid crew)", Default=false}):OnChanged(function(v) F.SeaEvt_Ghost=v end)
Tabs.Sea:AddToggle("SeaEvt_PirateShip",{Title="Pirate Ships (Ship Raid boats)", Default=false}):OnChanged(function(v) F.SeaEvt_PirateShip=v end)
Tabs.Sea:AddToggle("SeaEvt_Shark",{Title="Sharks", Default=false}):OnChanged(function(v) F.SeaEvt_Shark=v end)
Tabs.Sea:AddToggle("SeaEvt_Piranha",{Title="Piranhas", Default=false}):OnChanged(function(v) F.SeaEvt_Piranha=v end)
Tabs.Sea:AddDropdown("SeaWeapon",{Title="Sea fight weapon (All = skills of all 4)", Values={"All","Melee","Blox Fruit","Sword","Gun"}, Default="All", Multi=false}):OnChanged(function(v) F.SeaWeapon=v end); F.SeaWeapon="All"
Tabs.Sea:AddDropdown("SeaM1Weapon",{Title="M1 weapon in All mode", Values={"Melee","Sword"}, Default="Melee", Multi=false}):OnChanged(function(v) F.SeaM1Weapon=v end); F.SeaM1Weapon="Melee"
Tabs.Sea:AddToggle("SeaUseSkills",{Title="Use skills at sea (only the keys ticked below)", Default=false}):OnChanged(function(v) F.SeaUseSkills=v end); F.SeaUseSkills=false
Tabs.Sea:AddDropdown("SeaSkillKeys",{Title="Sea skill keys (untick transform moves)", Values={"Z","X","C","V","F"}, Multi=true, Default={}}):OnChanged(function(set)
    for _, k in {"Z", "X", "C", "V", "F"} do F["SeaKey_" .. k] = set and set[k] == true end
end)
Tabs.Sea:AddSlider("CrewHoverHeight",{Title="Ship crew: hover height above crew", Default=50, Min=3, Max=100, Rounding=0}):OnChanged(function(v) S.CrewHoverHeight=v end); S.CrewHoverHeight=50
Tabs.Sea:AddSlider("ShipHoverHeight",{Title="Enemy ship: hover height above the hull", Default=35, Min=10, Max=120, Rounding=0}):OnChanged(function(v) S.ShipHoverHeight=v end); S.ShipHoverHeight=35
Tabs.Sea:AddSlider("ShipPunchDelay",{Title="Enemy ship hit delay (ms)", Default=50, Min=10, Max=300, Rounding=0}):OnChanged(function(v) S.ShipPunchDelay=v/1000 end); S.ShipPunchDelay=0.05
Tabs.Sea:AddSlider("CrewPunchDelay",{Title="Ship crew punch delay (ms)", Default=25, Min=10, Max=300, Rounding=0}):OnChanged(function(v) S.CrewPunchDelay=v/1000 end); S.CrewPunchDelay=0.025
Tabs.Sea:AddToggle("SeaRetreat",{Title="Low-HP retreat during sea fights (keeps you alive)", Default=true}):OnChanged(function(v) F.SeaRetreat=v end); F.SeaRetreat=true
Tabs.Sea:AddSlider("SeaRetreatHP",{Title="Retreat at HP %", Default=35, Min=10, Max=80, Rounding=0}):OnChanged(function(v) S.SeaRetreatHP=v end); S.SeaRetreatHP=35
Tabs.Sea:AddSlider("SeaResumeHP",{Title="Resume at HP %", Default=70, Min=40, Max=100, Rounding=0}):OnChanged(function(v) S.SeaResumeHP=v end); S.SeaResumeHP=70
Tabs.Sea:AddSlider("SeaRetreatHeight",{Title="Retreat height above sea (studs)", Default=500, Min=80, Max=600, Rounding=0}):OnChanged(function(v) S.SeaRetreatHeight=v end); S.SeaRetreatHeight=500
Tabs.Sea:AddSlider("SeaBeastRetreatHeight",{Title="Retreat height vs sea beasts (studs, blast reaches far)", Default=1000, Min=200, Max=2000, Rounding=0}):OnChanged(function(v) S.SeaBeastRetreatHeight=v end); S.SeaBeastRetreatHeight=1000
Tabs.Sea:AddSlider("RetreatEscapeSpeed",{Title="Retreat escape speed (studs/s, out of enemy range)", Default=300, Min=100, Max=600, Rounding=0}):OnChanged(function(v) S.RetreatEscapeSpeed=v end); S.RetreatEscapeSpeed=300
Tabs.Sea:AddSlider("RetreatMoveSpeed",{Title="Retreat / return move speed (studs/s)", Default=100, Min=20, Max=200, Rounding=0}):OnChanged(function(v) S.RetreatMoveSpeed=v end); S.RetreatMoveSpeed=100
Tabs.Sea:AddSlider("BeastPunchDelay",{Title="Sea beast punch delay (ms)", Default=50, Min=10, Max=300, Rounding=0}):OnChanged(function(v) S.BeastPunchDelay=v/1000 end); S.BeastPunchDelay=0.05
Tabs.Sea:AddSlider("FishPunchDelay",{Title="Fish punch delay (ms) - sharks/piranhas/terrorshark", Default=25, Min=10, Max=300, Rounding=0}):OnChanged(function(v) S.FishPunchDelay=v/1000 end); S.FishPunchDelay=0.025
Tabs.Sea:AddSlider("SeaHoverHeight",{Title="Hover height above sea target", Default=40, Min=4, Max=60, Rounding=0}):OnChanged(function(v) S.SeaHoverHeight=v end); S.SeaHoverHeight=40
-- removed: PatrolRadius + BoatSitDelay sliders (auto now, sea level handles radius)
Tabs.Sea:AddToggle("BoatHPReset",{Title="Reset boat if HP low", Default=false}):OnChanged(function(v) F.BoatHPReset=v end)
Tabs.Sea:AddSlider("BoatHPThreshold",{Title="Boat HP Reset Threshold %", Default=25, Min=5, Max=75, Rounding=0}):OnChanged(function(v) F.BoatHPThreshold=v end); F.BoatHPThreshold=25
Tabs.Sea:AddDropdown("BoatType",{Title="Boat Type", Values={"Dinghy","Miracle","Sentinel","Sloop","Brigade","Grand Brigade","Guardian","Beast Hunter","Pirate Brigade","Marine Brigade"}, Default="Guardian", Multi=false}):OnChanged(function(v) F.BoatType=v end); F.BoatType="Guardian"
Tabs.Sea:AddButton({Title="Scan Available Boats", Callback=function()
    local avail = scanAvailableBoats()
    local names = {}
    for _, b in avail do table.insert(names, b.name .. (b.free and " [FREE]" or " [$" .. (b.price or "?") .. "]")) end
    local msg = #names > 0 and table.concat(names, " | ") or "no shop GUI open - go to boat dealer first"
    dbg("sea", msg, true)
    Fluent:Notify({Title="Available Boats", Content=msg, Duration=8})
end})
-- Movement mode: wasd = legit drive (events spawn), tween_debug = old CFrame hack (events DO NOT spawn)
startBoatBoost()  -- installs Input hook (needed for WASD auto-steer); noclip only if toggled
Tabs.Sea:AddDropdown("SeaLevel",{Title="Sea Level (1=safe shore, 6=Leviathan zone)", Values={"1","2","3","4","5","6"}, Default="3", Multi=false}):OnChanged(function(v)
    F.SeaLevel=tonumber(v)
    -- reset phase so new level starts from phase 1 (straight east to new ring)
    X._reachedRing = false
    X._ringIdx = 0
end); F.SeaLevel=3
-- Sail duration slider removed - tween/sail auto-calculate based on distance (80 studs/s)
-- Central cleanup when any sail mode turns OFF
-- Stops WASD auto-sail + char tween + releases anchor + resets state
local function stopAllSailMode()
    -- STOP WASD auto-sail: release all held keys
    BoatHack.sailTarget = nil
    BoatHack.autoSteer = false
    if getgenv().xSern_WASDMacro then
        getgenv().xSern_WASDMacro.clearTarget()
    end
    -- cancel any active TweenService tween on character
    stopTween()
    stopSitLock()
    stopGodMode()
    releaseAllKeys()
    -- release boat anchor (legacy tween mode may have anchored)
    if X._boatAnchoredByUs then
        releaseBoatAnchor()
    end
    -- cancel any character fly BV/BG from autosail char fly
    local c = LP.Character
    if c then
        local r = c:FindFirstChild("HumanoidRootPart")
        if r then
            for _, d in r:GetChildren() do
                if d.Name == "xSernFly_BV" or d.Name == "xSernFly_BG" then
                    pcall(function() d:Destroy() end)
                end
            end
        end
    end
    -- reset per-task indices
    X._ringIdx = 0
    X._leviPatrolIdx = 0
    X._frozenPatrolIdx = 0
    X._reachedRing = false
    X._launched = false
    X._patrolIdx = 0
    X._sitLockPaused = false
    -- fight state: release the hover lock and physics lock
    X._seaHover, X._seaFightAt, X._escapePoint, X._escapeUntil, X._reverseUntil = nil, 0, nil, 0, 0
    do local _, _, h = getChar(); if h then pcall(function() h.PlatformStand = false end) end end
    dbg("sail","ALL SAIL MODES STOPPED - cleaned up",true)
end

Tabs.Sea:AddToggle("AutoSeaEvent",{Title="Auto Sail (WASD drive + event hunt)", Default=false}):OnChanged(function(v)
    F.AutoSeaEvent=v
    if v then
        F.AutoFarmLevel=false F.AutoFarmMaterial=false F.AutoBoss=false F.Raid_Dark=false F.AutoChristmas=false
        F.AutoMastery=false F.CitizenFarm=false F.BartiloFarm=false F.AutoFruitSniper=false F.AutoRainWait=false
        F.AutoDraco=false F.AutoElite=false
        X._lastBoat = nil
        X._launched = false
        X._patrolIdx = 0
        X._reachedRing = false
        X._ringIdx = 0
        startSitLock()
        startGodMode()
        Fluent:Notify({Title="Sea", Content="auto sea event ON - buying boat", Duration=4})
    else
        stopAllSailMode()
    end
end)
Tabs.Sea:AddSlider("DangerDepth",{Title="Depth into top zone (field units past entry edge)", Default=10000, Min=0, Max=15000, Rounding=0}):OnChanged(function(v) S.DangerDepth=v end); S.DangerDepth=10000
Tabs.Sea:AddSlider("EdgeMargin",{Title="Map edge margin (studs)", Default=2500, Min=500, Max=8000, Rounding=0}):OnChanged(function(v) S.EdgeMargin=v end); S.EdgeMargin=2500
Tabs.Sea:AddButton({Title="Scan Sea Events", Callback=function()
    local hits = {}
    for i=1,3 do local sb, lbl = findSeaBeastByTier(i); if sb then table.insert(hits, lbl.." hp="..tostring(sbHealth(sb))) end end
    if findTerrorShark() then table.insert(hits, "Terror Shark") end
    if findGhostShip() then table.insert(hits, "Ghost Ship") end
    if #hits == 0 then hits = {"no events"} end
    dbg("sea", table.concat(hits, " | "), true)
    Fluent:Notify({Title="Sea", Content=table.concat(hits, " | "), Duration=6})
end})
Tabs.Sea:AddButton({Title="Buy Boat Now", Callback=function() buyBoat(F.BoatType or "Brig2") end})
Tabs.Sea:AddToggle("AutoM1SeaBeast",{Title="Auto M1 Sea Beasts", Default=false}):OnChanged(function(v) F.AutoM1SeaBeast=v end); F.AutoM1SeaBeast=false
-- AUTO M1 LOOP: continuously finds and attacks sea beasts
trackThread(task.spawn(function()
    while not X.Killed do
        if F.AutoM1SeaBeast and alive() and not (F.AutoSeaEvent or F.AutoLeviathanOnly or F.AutoFrozenDim or F.AutoRetrieveHeart) then
            local sb = findAnySeaBeast() or findSeaBeastByTier(3) or findSeaBeastByTier(2) or findSeaBeastByTier(1)
            if sb and (sbHealth(sb) or 0) > 0 then
                pcall(function() tpToSeaBeast(sb); task.wait(0.3); seaBeastM1(sb) end)
                task.wait(0.5)
            else
                task.wait(1.0)
            end
        else
            task.wait(0.5)
        end
    end
end))

----[ HIGH LEVEL (Sea 6+ rare spawns) ]----
----[ LEVIATHAN ]----
Tabs.HighLevel:AddParagraph({Title="Leviathan", Content="1) Bribes the Spy until clue 5/5 (verified). 2) Buys a boat, sails WASD to the ???? zone. 3) Opens the Frozen Watcher gate (verified; needs enough allies). 4) Fights the Leviathan. Harpoon + heart steps are unverified: watch the log."})
Tabs.HighLevel:AddToggle("AutoLeviathanOnly",{Title="Auto Leviathan ONLY (buy boat, hunt Levi, nothing else)", Default=false}):OnChanged(function(v)
    F.AutoLeviathanOnly=v
    if v then
        F.AutoSeaEvent=false F.AutoFrozenDim=false F.AutoRetrieveHeart=false
        F.AutoFarmLevel=false F.AutoBoss=false F.Raid_Dark=false F.AutoChristmas=false
       
        X._lastBoat=nil; startSitLock(); startGodMode()
    else
        stopAllSailMode()
    end
end)
Tabs.HighLevel:AddToggle("AutoFrozenDim",{Title="Auto Frozen Dimension finder (sail + enter portal)", Default=false}):OnChanged(function(v)
    F.AutoFrozenDim=v
    if v then
        F.AutoSeaEvent=false F.AutoLeviathanOnly=false F.AutoRetrieveHeart=false
        F.AutoFarmLevel=false F.AutoBoss=false F.Raid_Dark=false F.AutoChristmas=false
       
        X._lastBoat=nil; startSitLock(); startGodMode()
    else
        stopAllSailMode()
    end
end)
Tabs.HighLevel:AddToggle("AutoRetrieveHeart",{Title="Auto Retrieve Leviathan Heart (harpoon + sail to Tiki)", Default=false}):OnChanged(function(v)
    F.AutoRetrieveHeart=v
    if v then
        F.AutoSeaEvent=false F.AutoLeviathanOnly=false F.AutoFrozenDim=false
        F.AutoFarmLevel=false F.AutoBoss=false F.Raid_Dark=false F.AutoChristmas=false
       
        X._heartHarpooned = false
        X._lastBoat=nil; startSitLock(); startGodMode()
    else
        stopAllSailMode()
    end
end)
-- VERIFIED Leviathan clue bribe (InfoLeviathan stage advance)
Tabs.HighLevel:AddToggle("Levi_BribeSpy",{Title="Bribe The Spy until clue 5/5 (1500 frag/bribe)", Default=false}):OnChanged(function(v)
    F.Levi_BribeSpy=v
    X._leviClueStage = nil  -- recheck
end)
-- VERIFIED Prehistoric Island (PrehistoricIslandClient.lua dump) — needs participant attribute
Tabs.HighLevel:AddToggle("Levi_UseHarpoon",{Title="Fire Harpoon during Leviathan fight", Default=false}):OnChanged(function(v) F.Levi_UseHarpoon=v end); F.Levi_UseHarpoon=false
Tabs.HighLevel:AddButton({Title="Check DangerLevel + Location", Callback=function()
    local dl = getDangerLevel()
    local raw = getDangerRaw()
    local loc = currentLocation()
    local fog = hasLeviathanFog() and "YES" or "no"
    local gra = isLeviathanGravityActive() and "YES" or "no"
    local inWS = hasLeviathanInWorkspace() and "YES" or "no"
    Fluent:Notify({Title="Sea State", Content="D"..dl.." ("..raw..") | "..loc.." | fog:"..fog.." | gravity:"..gra.." | levi_in_ws:"..inWS, Duration=10})
end})
Tabs.HighLevel:AddButton({Title="Danger Probe (field vs attribute)", Callback=function()
    local _, r = getChar(); if not r then return end
    local lvl, v = getgenv().xSern_Danger.levelAt(r.Position)
    local msg = ("land distance field: %.0f | DangerLevel attr: L%d (raw %s)"):format(v or -1, getDangerLevel(), tostring(getDangerRaw()))
    dbg("danger", msg, true); Fluent:Notify({Title="Danger", Content=msg, Duration=8})
end})
Tabs.HighLevel:AddButton({Title="Check Levi Clue Stage", Callback=function()
    local s = getLeviClueStage()
    Fluent:Notify({Title="Levi Clue", Content="stage " .. s .. "/5" .. (s==5 and " (FULL CLUE)" or ""), Duration=6})
end})
Tabs.HighLevel:AddButton({Title="Bribe Spy until 5/5 (1500 frag each)", Callback=function()
    task.spawn(function()
        local spy = findSpy()
        if spy and spy:FindFirstChild("HumanoidRootPart") then
            tweenWait(spy.HumanoidRootPart.Position + Vector3.new(0, 3, 3), 280)
            task.wait(0.3)
        else
            tweenWait(SpyPosTiki, 280)
            task.wait(0.5)
        end
        local r
        for _ = 1, 5 do
            r = bribeSpy()
            if type(r) ~= "number" or r <= 0 or r >= 5 then break end
            task.wait(1)
        end
        X._leviClueStage, X._leviClueAt = (type(r) == "number" and r > 0) and r or X._leviClueStage, tick()
        Fluent:Notify({Title="Bribe", Content=r == 0 and "need 1500 frag" or ("clue " .. tostring(r) .. "/5" .. (r == 5 and " — Leviathan is out there!" or "")), Duration=6})
    end)
end})
Tabs.HighLevel:AddButton({Title="Open Leviathan Gate (Watcher)", Callback=function()
    local ok = openLeviathanGate()
    Fluent:Notify({Title="Watcher", Content=ok and "gate OPEN" or "failed (no Watcher / no allies)", Duration=5})
end})
Tabs.HighLevel:AddButton({Title="Repair My Boat (RefitBoat)", Callback=function()
    local ok = repairBoat()
    Fluent:Notify({Title="Repair", Content=ok and "repaired" or "failed", Duration=4})
end})
----[ RAIDS ]----
Tabs.Raids:AddToggle("Raid_Dark",{Title="Auto Raid", Default=false}):OnChanged(function(v)
    F.Raid_Dark=v
    if v then F.AutoFarmLevel=false F.AutoFarmMaterial=false F.AutoBoss=false F.AutoSeaEvent=false F.AutoChristmas=false F.CitizenFarm=false F.BartiloFarm=false end
end)
Tabs.Raids:AddDropdown("RaidWeapon",{Title="Raid Weapon (LOCKED)", Values={"Melee","Sword"}, Default="Melee", Multi=false}):OnChanged(function(v) F.RaidWeapon=v end); F.RaidWeapon="Melee"
Tabs.Raids:AddSlider("RaidPunchDelay",{Title="Raid Punch Delay (ms)", Default=15, Min=1, Max=200, Rounding=0}):OnChanged(function(v) S.RaidPunchDelay=v/1000 end); S.RaidPunchDelay=0.015

----[ CHRISTMAS - all based on recon-found remotes ]----
Tabs.Christmas:AddToggle("Xmas_SecretSanta",{Title="Secret Santa quests (elves + gift boxes auto, red trees manual)", Default=false}):OnChanged(function(v) F.Xmas_SecretSanta=v end); F.Xmas_SecretSanta=false
Tabs.Christmas:AddToggle("Xmas_Boss",{Title="Fight Krampus when he is up", Default=false}):OnChanged(function(v) F.Xmas_Boss=v end)
Tabs.Christmas:AddToggle("Xmas_Gifts",{Title="Break Gift Boxes + beat thieves", Default=false}):OnChanged(function(v) F.Xmas_Gifts=v end)
Tabs.Christmas:AddToggle("Xmas_SantaQuest",{Title="Santa Claus restock (10 Christmas Stockings)", Default=false}):OnChanged(function(v) F.Xmas_SantaQuest=v end)
Tabs.Christmas:AddToggle("Xmas_TreeElf",{Title="Tree Elf: summon Krampus when you have the items", Default=false}):OnChanged(function(v) F.Xmas_TreeElf=v end)
Tabs.Christmas:AddToggle("Xmas_CandyFarm",{Title="Farm Candy Cane Mobs", Default=false}):OnChanged(function(v) F.Xmas_CandyFarm=v end)
Tabs.Christmas:AddToggle("AutoChristmas",{Title="AUTO CHRISTMAS (runs all enabled above)", Default=false}):OnChanged(function(v)
    F.AutoChristmas=v
    if v then F.AutoFarmLevel=false F.AutoFarmMaterial=false F.AutoBoss=false F.AutoSeaEvent=false F.Raid_Dark=false end
end)
Tabs.Christmas:AddButton({Title="Scan Entities", Callback=function()
    local msg = {}
    if U.findKrampus() then table.insert(msg, "KRAMPUS") end
    if U.findSanta() then table.insert(msg, "Santa") end
    if U.findSnowmanMob() then table.insert(msg, "Snowman") end
    if U.findGiftBox() then table.insert(msg, "GiftBox") end
    if U.findGiftSack() then table.insert(msg, "GiftSack") end
    if U.findChimneyRoom() then table.insert(msg, "ChimneyRoom") end
    if U.findPresentPad() then table.insert(msg, "PresentPad") end
    if #msg == 0 then msg = {"nothing here - travel"} end
    dbg("xmas", table.concat(msg, " | "), true)
    Fluent:Notify({Title="Xmas", Content=table.concat(msg, " | "), Duration=6})
end})

----[ FRUITS ]----
Tabs.Fruits:AddDropdown("FruitTarget",{Title="Target", Values={"any","Dragon","Leopard","Kitsune","Yeti","Dough","Shadow","Venom","Control","Spirit","Soul","Mammoth","T-Rex","Gas","Blizzard","Buddha","Portal","Phoenix","Rumble","Light","Magma","Quake","String","Rubber","Eagle"}, Default="any", Multi=false}):OnChanged(function(v) F.FruitTarget=v end); F.FruitTarget="any"
Tabs.Fruits:AddToggle("AutoFruitSniper",{Title="Auto Fruit Sniper", Default=false}):OnChanged(function(v) F.AutoFruitSniper=v end)
Tabs.Fruits:AddToggle("AutoRainWait",{Title="Auto Rain Wait", Default=false}):OnChanged(function(v) F.AutoRainWait=v end)
Tabs.Fruits:AddButton({Title="Scan World Fruit", Callback=function()
    local f = findWorldFruit()
    Fluent:Notify({Title="xSerndev", Content=f and ("found: "..f.Name) or "none", Duration=4})
end})
Tabs.Fruits:AddButton({Title="Store All Backpack Fruits", Callback=function()
    for _, v in LP.Backpack:GetChildren() do
        if v.Name:find("Fruit") and v:IsA("Tool") then
            local ori = v:GetAttribute("OriginalName") or v.Name
            pcall(function() X.CF("StoreFruit", ori, v) end)
        end
    end
end})

----[ FIGHTING STYLES ]----
Tabs.Melee:AddParagraph({Title="Fighting Styles", Content="UNVERIFIED: Buy* remote names and NPC coords are guessed. Watch the result before relying on them."})
for name, info in pairs(getgenv().xSern_MeleeBuyers) do
    Tabs.Melee:AddButton({Title="Unlock " .. name .. " (" .. info.sea .. ")", Callback=function()
        if info.sea == "Sea1" then Travel.Sea1() elseif info.sea == "Sea2" then Travel.Sea2() else Travel.Sea3() end
        task.wait(1.5)
        tweenWait(info.pos, S.TweenSpeed or 280)
        task.wait(0.5)
        if info.remote then pcall(function() X.CF(info.remote) end) end
    end})
end
Tabs.Melee:AddButton({Title="Buy All Haki (Buso/Geppo/Soru)", Callback=buyHaki})

----[ RACE ]----
Tabs.Race:AddParagraph({Title="Race: " .. LP.Data.Race.Value, Content="Draco is the new V5 race-awakening quest (DracoTrial remote)."})
Tabs.Race:AddToggle("AutoDraco",{Title="Auto Draco Trial (V5)", Default=false}):OnChanged(function(v)
    F.AutoDraco=v
    if v then F.AutoFarmLevel=false F.AutoFarmMaterial=false F.AutoBoss=false F.AutoSeaEvent=false F.Raid_Dark=false F.AutoChristmas=false end
end)
Tabs.Race:AddButton({Title="Fire Draco Trial NOW", Callback=function()
    if DracoTrial then
        local ok, d = pcall(function() return X.IS(DracoTrial) end)
        Fluent:Notify({Title="Draco", Content=ok and ("fired → "..tostring(d)) or ("err: "..tostring(d)), Duration=5})
    else
        Fluent:Notify({Title="Draco", Content="no DracoTrial remote", Duration=3})
    end
end})

----[ RAINBOW HAKI ]----
Tabs.Haki:AddParagraph({Title="Rainbow Haki (7 colors)", Content="unlock all 7 by completing color-specific feats. check progress below."})
Tabs.Haki:AddButton({Title="Check My Haki Progress", Callback=function()
    local prog = getgenv().xSern_checkHaki()
    local msg = {}
    for _, h in prog do table.insert(msg, h.name .. "=" .. (h.unlocked and "✓" or "✗")) end
    if #msg == 0 then msg = {"no haki data"} end
    dbg("haki", table.concat(msg, " | "), true)
    Fluent:Notify({Title="Haki", Content=table.concat(msg, " | "), Duration=8})
end})

----[ ELITE HUNTER ]----
Tabs.Elite:AddParagraph({Title="Elite Hunter", Content="Diablo, Deandre, Urban, Tyrant of the Skies. 30 kills = Yama unlock."})
Tabs.Elite:AddButton({Title="Check Elite Points", Callback=function()
    local p = getgenv().xSern_getElitePoints()
    Fluent:Notify({Title="Elite", Content="progress: " .. tostring(p) .. "/30", Duration=5})
end})
Tabs.Elite:AddToggle("AutoElite",{Title="Auto Hunt Elites", Default=false}):OnChanged(function(v)
    F.AutoElite=v
    if v then F.AutoFarmLevel=false F.AutoFarmMaterial=false F.AutoBoss=false F.AutoSeaEvent=false F.Raid_Dark=false F.AutoChristmas=false end
end)

----[ TRIALS ]----
Tabs.Trials:AddParagraph({Title="Trials", Content="Removed: the old trial coordinates were not real. Stand at a trial and use Debug > Scan Everything to log your position, then send it to add a verified teleport."})

----[ EVENT (prospector / snowman / relic combos) ]----
Tabs.Event:AddParagraph({Title="Event Systems", Content="Prospector mining, Snowman Stack, Relic combos — all discovered via recon remotes."})
Tabs.Event:AddToggle("AutoProspector",{Title="Auto Prospector Drill (unverified args)", Default=false}):OnChanged(function(v) F.AutoProspector=v end)
Tabs.Event:AddButton({Title="Fire Snowman Stack", Callback=getgenv().xSern_autoSnowmanStack})
Tabs.Event:AddParagraph({Title="Relic Combos", Content="RelicCrowMark, RelicDeadeye, RelicPunish, RelicCombo, RelicOffhandSwap - fire via buttons."})
for name, remote in pairs(getgenv().xSern_RelicRemotes) do
    if remote then
        Tabs.Event:AddButton({Title="Fire Relic " .. name, Callback=function()
            pcall(function() X.FS(remote) end)
            dbg("relic","fired " .. name, true)
        end})
    end
end

----[ ESP ]----
Tabs.ESP:AddSlider("ESPInterval",{Title="Scan Interval (ms)", Default=200, Min=50, Max=5000, Rounding=0}):OnChanged(function(v) S.ESPInterval=v/1000 end); S.ESPInterval=0.2
Tabs.ESP:AddToggle("ESPMaster",{Title="ESP Master", Default=false}):OnChanged(function(v) F.ESPMaster=v; if v then U.startESP() else U.stopESP() end end)
Tabs.ESP:AddToggle("ESPPlayers",{Title="Players", Default=false}):OnChanged(function(v) F.ESPPlayers=v; if not v then U.clearESPTag("xSernESP_Player") end end)
Tabs.ESP:AddToggle("ESPChests",{Title="Chests", Default=false}):OnChanged(function(v) F.ESPChests=v; if not v then U.clearESPTag("xSernESP_Chest") end end)
Tabs.ESP:AddToggle("ESPFruits",{Title="Fruits", Default=false}):OnChanged(function(v) F.ESPFruits=v; if not v then U.clearESPTag("xSernESP_Fruit") end end)
Tabs.ESP:AddToggle("ESPBosses",{Title="Bosses", Default=false}):OnChanged(function(v) F.ESPBosses=v; if not v then U.clearESPTag("xSernESP_Boss") end end)
Tabs.ESP:AddToggle("ESPGifts",{Title="Xmas Gifts", Default=false}):OnChanged(function(v) F.ESPGifts=v; if not v then U.clearESPTag("xSernESP_Gift") end end)

----[ TELEPORT - full map from recon Locations ]----
getgenv().xSern_islands = {
    Sea1 = {["Pirate Starter"]=Vector3.new(1014,16,1463), ["Marine Starter"]=Vector3.new(-2921,-11,2112), ["Middle Town"]=Vector3.new(-826,-4,1613), ["Jungle"]=Vector3.new(-1516,-4,-130), ["Desert"]=Vector3.new(1067,-14,4430), ["Frozen Village"]=Vector3.new(1277,-14,-1473), ["Pirate Village"]=Vector3.new(-1133,-4,4199), ["Marine Fortress"]=Vector3.new(-4935,-14,4318), ["Colosseum"]=Vector3.new(-1666,-14,-3242), ["Skylands"]=Vector3.new(-4248,1102,-370), ["Prison"]=Vector3.new(5278,-14,743), ["Magma Village"]=Vector3.new(-5528,-14,8691), ["Underwater City"]=Vector3.new(61380,-14,1222), ["Fountain City"]=Vector3.new(5657,-14,4419), ["Sewers"]=Vector3.new(-197,-546,107), ["Whirlpool"]=Vector3.new(4079,-14,-1815)},
    Sea2 = {["Café"]=Vector3.new(-380,73,303), ["Kingdom of Rose"]=Vector3.new(-195,155,280), ["Mansion"]=Vector3.new(-393,367,688), ["Green Zone"]=Vector3.new(-2341,155,-3396), ["Graveyard Island"]=Vector3.new(-5578,88,-782), ["Dark Arena"]=Vector3.new(3807,12,-3452), ["Snow Mountain"]=Vector3.new(856,50,-5278), ["Hot and Cold"]=Vector3.new(-5734,49,-5146), ["Cursed Ship"]=Vector3.new(901,144,33073), ["Ice Castle"]=Vector3.new(6062,155,-6881), ["Forgotten Island"]=Vector3.new(-3194,155,-10795), ["Colosseum"]=Vector3.new(-1836,73,1360), ["Factory"]=Vector3.new(431,238,-433), ["Swan's Room"]=Vector3.new(2294,12,663), ["l'Église de Prophétie"]=Vector3.new(240,-58,1824)},
    Sea3 = {["Tiki Outpost"]=Vector3.new(-16642,213,435), ["Hydra Island"]=Vector3.new(5299,-990,345), ["Castle on the Sea"]=Vector3.new(-5437,816,-2702), ["Dragon Dojo"]=Vector3.new(5704,1168,937), ["Haunted Castle"]=Vector3.new(-9531,-133,5763), ["Great Tree"]=Vector3.new(3036,816,-7150), ["Floating Turtle"]=Vector3.new(-12165,-549,-8455), ["Mansion"]=Vector3.new(-12548,290,-7487), ["Port Town"]=Vector3.new(-610,58,6436), ["Sea of Treats"]=Vector3.new(-1505,58,-10724), ["Secret Temple"]=Vector3.new(5226,64,859), ["Friendly Arena"]=Vector3.new(5013,73,-1571), ["Sealed Cavern"]=Vector3.new(10346,-2227,9646), ["Submerged Island"]=Vector3.new(10533,-2029,9940), ["Beautiful Pirate Domain"]=Vector3.new(5367,71,-226), ["Festive Snow"]=Vector3.new(-5411,781,-2682), ["North Pole (Candy)"]=Vector3.new(-1132,45,-14500)},
}
Tabs.Teleport:AddParagraph({Title="Note", Content="Sea 1 coords are from before the Update 30 rework and may be off. Invented entries (trials, observatories, Rough Sea) were removed."})
for sea, list in pairs(getgenv().xSern_islands) do
    local names = {}; for n, _ in pairs(list) do table.insert(names, n) end; table.sort(names)
    Tabs.Teleport:AddParagraph({Title=sea, Content=""})
    local dd = Tabs.Teleport:AddDropdown("tp_"..sea,{Title=sea, Values=names, Default=names[1], Multi=false})
    Tabs.Teleport:AddButton({Title="TP "..sea, Callback=function()
        local target = dd.Value
        if target and list[target] then
            if sea=="Sea1" then Travel.Sea1() elseif sea=="Sea2" then Travel.Sea2() else Travel.Sea3() end
            task.wait(1); tweenWait(list[target], S.TweenSpeed or 280)
        end
    end})
end

----[ TUNING ]----
Tabs.Tuning:AddSlider("TweenSpeed",{Title="Max Tween Speed (170 safe, 200 cap)", Default=170, Min=50, Max=200, Rounding=0}):OnChanged(function(v) S.TweenSpeed=v end); S.TweenSpeed=170
Tabs.Tuning:AddSlider("AttackRange",{Title="Attack Range", Default=80, Min=20, Max=200, Rounding=0}):OnChanged(function(v) S.AttackRange=v end); S.AttackRange=80
Tabs.Tuning:AddSlider("AttackHeight",{Title="Hover Height", Default=20, Min=0, Max=100, Rounding=0}):OnChanged(function(v) S.AttackHeight=v end); S.AttackHeight=20
Tabs.Tuning:AddSlider("AttackOffset",{Title="Z Offset", Default=6, Min=-30, Max=30, Rounding=0}):OnChanged(function(v) S.AttackOffset=v end); S.AttackOffset=6

----[ WEBHOOK ]----
Tabs.Webhook:AddInput("WHURL",{Title="URL", Default="", Placeholder="https://discord..."}):OnChanged(function(v) X.Webhook.url=v end)
Tabs.Webhook:AddButton({Title="Test", Callback=function() U.sendHook("test","xSerndev v6.5 on "..LP.Name, 5814783) end})

----[ DEBUG ]----
Tabs.Debug:AddParagraph({Title="Live Log", Content=""})
local logBox = Tabs.Debug:AddParagraph({Title="log", Content="init..."})
task.spawn(function()
    task.wait(0.5)
    if not logBox or not logBox.Instance then return end
    for _, d in logBox.Instance:GetDescendants() do
        if d:IsA("TextLabel") and d.Name:lower():find("content") then
            d.TextSize = 11; d.Font = Enum.Font.Code
            d.TextXAlignment = Enum.TextXAlignment.Left; d.TextYAlignment = Enum.TextYAlignment.Top
            d.RichText = false; d.TextWrapped = true
            logFrame = d; d.Text = "log ready\n"; break
        end
    end
end)
Tabs.Debug:AddButton({Title="Clear", Callback=function() uiLogBuffer={}; if logFrame then logFrame.Text="cleared\n" end; logCache={} end})
Tabs.Debug:AddToggle("DebugAll",{Title="Verbose: log everything (also with all features off)", Default=false}):OnChanged(function(v) X.DebugAll = v end)
Tabs.Debug:AddParagraph({Title="Trace log file", Content=X.LogFile and ("Workspace/" .. X.LogFile) or "executor has no appendfile — copy from console (F9)"})
Tabs.Debug:AddButton({Title="Log My Position + Sea + Danger", Callback=function()
    local _, r = getChar()
    dbg("pos", ("pos=%s sea=%s danger=L%d(raw %s) location=%s"):format(r and X.ser(r.Position) or "-", World.Current(), getDangerLevel(), tostring(getDangerRaw()), tostring(currentLocation())), true)
end})
Tabs.Debug:AddButton({Title="Scan Sea Entities (Enemies/SeaBeasts/SeaEvents within 5000)", Callback=function()
    local _, r = getChar(); if not r then return end
    local n = 0
    for _, folder in {"SeaBeasts", "SeaEvents"} do
        for _, v in safeChildren(workspace:FindFirstChild(folder)) do X.dumpObj("scan_" .. folder, v, 30); n += 1 end
    end
    for _, v in safeEnemies() do
        local p0 = v:FindFirstChild("HumanoidRootPart")
        if p0 and (p0.Position - r.Position).Magnitude < 5000 then
            local h = v:FindFirstChild("Humanoid")
            dbg("scan_enemy", ("%s hp=%s/%s pos=%s dist=%d"):format(v.Name, h and math.floor(h.Health) or "-", h and math.floor(h.MaxHealth) or "-", X.ser(p0.Position), math.floor((p0.Position - r.Position).Magnitude)), true)
            n += 1
        end
    end
    for _, tg in {"SeaBoss", "CaveGate", "PrehistoricIslandDragonEgg", "ServerSeat"} do dbg("scan_tag", tg .. " tagged=" .. #CS:GetTagged(tg), true) end
    dbg("scan", "sea entity scan done: " .. n .. " objects", true)
end})
Tabs.Debug:AddButton({Title="Scan NPCs within 300 studs", Callback=function()
    local _, r = getChar(); if not r then return end
    for _, v in safeChildren(workspace:FindFirstChild("NPCs")) do
        local ok, pos = pcall(function() return v:GetPivot().Position end)
        if ok and (pos - r.Position).Magnitude < 300 then X.dumpObj("scan_npc", v, 15) end
    end
end})
Tabs.Debug:AddButton({Title="Scan My Boat", Callback=function()
    local b = myBoat(); if not b then dbg("scan_boat", "no boat", true); return end
    X.dumpObj("scan_boat", b, 40)
    local hp, mx = boatHealth(); dbg("scan_boat", "health=" .. tostring(hp) .. "/" .. tostring(mx), true)
    local seat = findServerSeatPart(b); if seat then X.dumpObj("scan_boat", seat, 10) end
end})
Tabs.Debug:AddButton({Title="Scan Everything", Callback=function()
    dbg("scan","=== scan ===", true)
    dbg("scan","sea: " .. World.Current() .. " | level: " .. LP.Data.Level.Value, true)
    dbg("scan","race: " .. LP.Data.Race.Value .. " | fruit: " .. LP.Data.DevilFruit.Value, true)
    dbg("scan","enemies in workspace: " .. #safeEnemies(), true)
    local ne = nearestEnemy(5000)
    if ne then dbg("scan","nearest: " .. ne.Name .. " @ " .. math.floor(dist(ne.HumanoidRootPart)), true) else dbg("scan","no enemies within 5000", true) end
    if U.findKrampus() then dbg("scan","Krampus PRESENT", true) end
    if U.findGiftBox() then dbg("scan","gift box present", true) end
    if U.findChimneyRoom() then dbg("scan","chimney present", true) end
    local sb = findAnySeaBeast(); if sb then sbLogStructure(sb); dbg("scan","sea beast hp=" .. tostring(sbHealth(sb)), true) end
    dbg("scan","=== done ===", true)
end})

----[ SETTINGS + UNINJECT ]----
local function doUninject()
    if X.Killed then return end
    dbg("uninject","start", true)
    X.Killed = true
    for k in pairs(F) do F[k] = false end
    pcall(function() if getgenv().xSern_ArgDumper and getgenv().xSern_ArgDumper.available then getgenv().xSern_ArgDumper.disable() end end)
    pcall(U.stopESP); pcall(stopTween); pcall(U.disableAntiAFK)
    pcall(stopSitLock); pcall(stopGodMode); pcall(releaseAllKeys); pcall(stopBoatBoost)
    pcall(function() getgenv().xSern_playerNoclip.stop() end)
    pcall(function()
        local b = myBoat()
        if b then for _, p in b:GetDescendants() do if p:IsA("BasePart") and p.CollisionGroup ~= "Default" then p.CollisionGroup = "Default" end end end
        local c = LP.Character
        if c then for _, p in c:GetDescendants() do if p:IsA("BasePart") and p.CollisionGroup ~= "Default" then p.CollisionGroup = "Default" end end end
    end)
    pcall(function() getgenv().xSern_WASDMacro.stop() end)
    for _, c in ipairs(X.Connections) do pcall(function() c:Disconnect() end) end
    for _, t in ipairs(X.Threads) do pcall(function() task.cancel(t) end) end
    -- RESTORE CHARACTER state so character isn't stuck flying/ragdolled
    local char, hrp, hum = getChar()
    if hum then
        pcall(function() hum.PlatformStand = false end)
        pcall(function() hum.Sit = false end)
        pcall(function() hum.WalkSpeed = 16 end)
        pcall(function() hum.JumpPower = 50 end)
        pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, true) end)
        pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.Dead, true) end)
        pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.Running, true) end)
        pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, true) end)
        pcall(function() hum:ChangeState(Enum.HumanoidStateType.Running) end)
    end
    if char then
        for _, d in char:GetDescendants() do
            if d.Name == "fixvelo" or d.Name == "BoatSeatWeld" then pcall(function() d:Destroy() end) end
            if d:IsA("BasePart") then
                pcall(function() d.AssemblyLinearVelocity = Vector3.zero end)
                pcall(function() d.AssemblyAngularVelocity = Vector3.zero end)
                pcall(function() d.CanCollide = true end)  -- restore collision
            end
        end
    end
    pcall(function() Window:Destroy() end)
    for _, g in CoreGui:GetChildren() do if g.Name:find("Fluent") or g.Name == "SernUI" then pcall(function() g:Destroy() end) end end
    task.wait(0.3)
    getgenv().xSern = nil
    print("[xSerndev v4] uninjected - char state restored")
end
X.Uninject = doUninject

----[ ARGS DUMPER — integrated into Settings tab ]----
-- Hooks __namecall → every FireServer/InvokeServer/FireAllClients.
-- Writes to Desktop/args_dump_<GameName>/dump_<YYYYMMDD_HHMMSS>.json
-- Toggle in Settings replaces the F7/F8 hotkeys of the standalone version.
getgenv().xSern_ArgDumper = getgenv().xSern_ArgDumper or (function()
    if not hookmetamethod then return {available=false, reason="no hookmetamethod"} end
    local MarketplaceService = game:GetService("MarketplaceService")
    local gameName = "UnknownGame"
    pcall(function()
        local info = MarketplaceService:GetProductInfo(game.PlaceId)
        if info and info.Name then
            gameName = info.Name:gsub("[^%w%._ %-]", "_"):gsub(" +", "_"):sub(1, 60)
        end
    end)
    local rootFolder = "args_dump_" .. gameName
    local sessionStamp = os.date("%Y%m%d_%H%M%S")
    local sessionFile  = rootFolder .. "/dump_" .. sessionStamp .. ".json"
    local MAX_DEPTH, MAX_TBL_KEYS, MAX_STR = 6, 40, 500
    local State = {
        enabled = false, buffer = {}, bufLimit = 50, flushEvery = 3,
        lastFlush = tick(), totalCalls = 0, totalFlushed = 0,
        gameName = gameName, folder = rootFolder, file = sessionFile,
    }
    local function serialize(v, depth)
        depth = depth or 0
        if depth > MAX_DEPTH then return "<max-depth>" end
        local t = typeof(v)
        if t == "nil" then return nil end
        if t == "boolean" or t == "number" then return v end
        if t == "string" then
            if #v > MAX_STR then return v:sub(1, MAX_STR) .. "...<truncated>" end
            return v
        end
        if t == "Vector3" then return {_type="Vector3", x=v.X, y=v.Y, z=v.Z} end
        if t == "Vector2" then return {_type="Vector2", x=v.X, y=v.Y} end
        if t == "CFrame"  then return {_type="CFrame", components={v:GetComponents()}} end
        if t == "Color3"   then return {_type="Color3", r=v.R, g=v.G, b=v.B} end
        if t == "UDim"     then return {_type="UDim", scale=v.Scale, offset=v.Offset} end
        if t == "UDim2"    then return {_type="UDim2", xs=v.X.Scale, xo=v.X.Offset, ys=v.Y.Scale, yo=v.Y.Offset} end
        if t == "EnumItem" or t == "Enum" then return {_type=t, value=tostring(v)} end
        if t == "NumberSequence" or t == "ColorSequence" or t == "NumberRange" then
            return {_type=t, value=tostring(v)}
        end
        if t == "BrickColor" then return {_type="BrickColor", name=v.Name} end
        if t == "Instance" then
            local full = v.Name
            pcall(function() full = v:GetFullName() end)
            return {_type="Instance", class=v.ClassName, name=v.Name, path=full}
        end
        if t == "buffer" then return "<buffer>" end
        if t == "table" then
            local out, n = {}, 0
            local isArray = true
            for k in pairs(v) do if type(k) ~= "number" then isArray = false; break end end
            for k, val in pairs(v) do
                n = n + 1
                if n > MAX_TBL_KEYS then out._truncated = true; break end
                local key = isArray and k or (type(k) == "string" and k or tostring(k))
                out[key] = serialize(val, depth + 1)
            end
            return out
        end
        local ok, s = pcall(tostring, v)
        return "<" .. t .. ":" .. (ok and s or "?") .. ">"
    end
    local function flush(reason)
        if #State.buffer == 0 then return end
        if not hasfs then
            dbg("argdumper", "flush skipped: executor has no file API", true)
            return
        end
        -- Always re-check folder existence before writing. Some executors wipe
        -- their workspace folder between sessions, or isfolder() lies on first call.
        local folderOk = pcall(function()
            if not isfolder(rootFolder) then makefolder(rootFolder) end
        end)
        if not folderOk or not isfolder(rootFolder) then
            dbg("argdumper", "FAILED to create/find folder: "..rootFolder, true)
            return
        end
        local chunk = State.buffer; State.buffer = {}
        local wrapper = {
            meta = {
                flushed_at = os.time(), flushed_clock = os.clock(),
                count = #chunk, reason = reason or "auto", session = sessionStamp,
            },
            entries = chunk,
        }
        local ok, enc = pcall(function() return HttpService:JSONEncode(wrapper) end)
        if not ok then
            dbg("argdumper", "JSON encode failed on chunk size "..#chunk, true)
            return
        end
        local writeOk, writeErr = pcall(function()
            if not isfile(State.file) then writefile(State.file, enc .. "\n")
            else appendfile(State.file, enc .. "\n") end
        end)
        if not writeOk then
            dbg("argdumper", "write FAILED: "..tostring(writeErr), true)
            return
        end
        State.totalFlushed = State.totalFlushed + #chunk
        State.lastFlush = tick()
        -- verify what we wrote actually exists
        local size = 0
        pcall(function()
            if isfile(State.file) then size = #readfile(State.file) end
        end)
        dbg("argdumper", ("flushed %d entries to %s (file now %d bytes, reason=%s)")
            :format(#chunk, State.file, size, reason or "auto"), true)
    end
    local function record(kind, remote, args)
        if not State.enabled then return end
        local path = remote.Name
        pcall(function() path = remote:GetFullName() end)
        local entry = {
            t = os.time(), clock = os.clock(), kind = kind,
            remote = {class = remote.ClassName, name = remote.Name, path = path},
            args = {},
        }
        local argCount = select("#", table.unpack(args))
        for i = 1, argCount do entry.args[i] = serialize(args[i]) end
        entry.arg_count = argCount
        table.insert(State.buffer, entry)
        State.totalCalls = State.totalCalls + 1
        if #State.buffer >= State.bufLimit or (tick() - State.lastFlush) > State.flushEvery then
            flush("buffer_or_time")
        end
    end
    -- install __namecall hook ONCE (idempotent against re-executes via getgenv cache)
    local origNamecall
    origNamecall = hookmetamethod(game, "__namecall", function(self, ...)
        local method = getnamecallmethod()
        if State.enabled and typeof(self) == "Instance" then
            if method == "FireServer" and self:IsA("RemoteEvent") then
                record("FireServer", self, {...})
            elseif method == "InvokeServer" and self:IsA("RemoteFunction") then
                record("InvokeServer", self, {...})
            elseif method == "FireAllClients" and self:IsA("RemoteEvent") then
                record("FireAllClients", self, {...})
            end
        end
        return origNamecall(self, ...)
    end)
    -- periodic flush loop
    task.spawn(function()
        while not (getgenv().xSern and getgenv().xSern.Killed) do
            task.wait(State.flushEvery)
            if State.enabled and #State.buffer > 0 and (tick() - State.lastFlush) > State.flushEvery then
                flush("time")
            end
        end
    end)
    return {
        available = true,
        state = State,
        enable = function()
            if not hasfs then
                notify("Args Dumper", "executor lacks file API", 4)
                return false
            end
            -- Generate a FRESH session file every enable() so re-inject doesn't
            -- overwrite the previous dump. Format: dump_YYYYMMDD_HHMMSS.json.
            -- YYYYMMDD part rolls over at midnight, HHMMSS changes each enable.
            -- Folder stays constant.
            local fresh = os.date("%Y%m%d_%H%M%S")
            sessionStamp  = fresh
            State.file    = rootFolder .. "/dump_" .. fresh .. ".json"
            State.enabled = true
            State.lastFlush = tick()
            State.buffer = {}
            State.totalCalls = 0
            State.totalFlushed = 0
            notify("Args Dumper", "ON -> " .. State.file, 4)
            return true
        end,
        disable = function()
            State.enabled = false
            flush("manual_stop")
            notify("Args Dumper", ("OFF | %d calls logged"):format(State.totalCalls), 4)
        end,
        stats = function()
            return State.totalCalls, #State.buffer, State.totalFlushed, State.file
        end,
    }
end)()

-- UI entries on the Settings tab
if getgenv().xSern_ArgDumper.available then
    local AD = getgenv().xSern_ArgDumper
    -- Try to resolve an absolute workspace path. Most executors sandbox writefile
    -- to their OWN workspace folder (Desktop is NOT reachable). We surface the
    -- true location so the user can open it in Explorer. No executor exposes an
    -- API to get the absolute path, so we show the common fallback paths.
    Tabs.Settings:AddParagraph({
        Title = "Args Dumper — file location",
        Content = "Executors sandbox writefile() to their OWN workspace folder (Desktop is blocked).\n"
            .. "Files go to:  " .. AD.state.folder .. "/dump_<timestamp>.json\n\n"
            .. "To open this in Explorer, paste ONE of these in the Windows address bar:\n"
            .. "  Wave:     %localappdata%\\Wave\\workspace\\" .. AD.state.folder .. "\n"
            .. "  Synapse:  %localappdata%\\Synapse\\workspace\\" .. AD.state.folder .. "\n"
            .. "  Fluxus:   %localappdata%\\Fluxus\\workspace\\" .. AD.state.folder .. "\n"
            .. "  Script-Ware: %localappdata%\\ScriptWare\\Workspace\\" .. AD.state.folder .. "\n\n"
            .. "Buffered 50 entries or 3s per flush. Check executor console for flush logs.",
    })
    Tabs.Settings:AddToggle("ArgsDumper",{Title="Args Dumper (dump all remote args)", Default=false}):OnChanged(function(v)
        F.ArgsDumper = v
        if v then
            if AD.enable() then
                notify("Args Dumper", "ON. Writing to " .. AD.state.folder, 5)
            end
        else
            AD.disable()
        end
    end)
    Tabs.Settings:AddButton({Title="Args Dumper: show stats & path", Callback=function()
        local total, buf, flushed, file = AD.stats()
        local pathExists = false
        pcall(function() pathExists = isfile(file) end)
        notify("Args Dumper",
            string.format("calls=%d buf=%d written=%d\nfile=%s\nexists=%s",
                total, buf, flushed, file, tostring(pathExists)), 10)
        print("[ArgDumper] file =", file)
        print("[ArgDumper] exists =", pathExists)
        print("[ArgDumper] folder =", AD.state.folder)
    end})
    Tabs.Settings:AddButton({Title="Args Dumper: force flush now", Callback=function()
        -- Hacky but effective: toggle disable (which flushes) and if it was on,
        -- re-enable. If it was off, just note nothing was buffered.
        local total, buf, flushed, _ = AD.stats()
        if buf == 0 then
            notify("Args Dumper", "buffer empty, nothing to flush", 4)
            return
        end
        local wasOn = AD.state.enabled
        AD.disable()  -- triggers flush("manual_stop")
        if wasOn then AD.enable() end
        notify("Args Dumper", "force-flushed "..buf.." entries", 4)
    end})
    Tabs.Settings:AddButton({Title="Args Dumper: verify file is being written", Callback=function()
        local _, _, _, file = AD.stats()
        local info = "file="..file.."\n"
        pcall(function()
            if isfile(file) then
                local content = readfile(file)
                info = info .. "size="..#content.." bytes\nfirst 300 chars:\n"
                    .. content:sub(1, 300)
            else
                info = info .. "FILE DOES NOT EXIST YET\n"
                    .. "folder exists? " .. tostring(isfolder(AD.state.folder))
            end
        end)
        notify("Args Dumper", info, 15)
        print("[ArgDumper verify]", info)
    end})
else
    Tabs.Settings:AddParagraph({Title="Args Dumper", Content="Unavailable: this executor lacks hookmetamethod."})
end

Tabs.Settings:AddButton({Title="Uninject", Callback=doUninject})
local CFG_FILE = CFG .. "/default.json"
local function saveConfig()
    if not hasfs then Fluent:Notify({Title="Config", Content="executor has no file API", Duration=4}); return end
    local out = {}
    for id, opt in pairs(Fluent.Options or {}) do
        local ok, v = pcall(function() return opt.Value end)
        if ok and opt.Multi and type(v) == "table" then
            local ks = {}; for k, on in v do if on then ks[#ks + 1] = tostring(k) end end
            table.sort(ks); out[id] = table.concat(ks, ",")
        elseif ok and (type(v) == "boolean" or type(v) == "number" or type(v) == "string") then out[id] = v end
    end
    writefile(CFG_FILE, HttpService:JSONEncode(out))
    Fluent:Notify({Title="Config", Content="saved " .. CFG_FILE, Duration=4})
end
local function loadConfig(silent)
    if not hasfs or not isfile(CFG_FILE) then if not silent then Fluent:Notify({Title="Config", Content="no saved config", Duration=4}) end return end
    local ok, data = pcall(function() return HttpService:JSONDecode(readfile(CFG_FILE)) end)
    if not ok or type(data) ~= "table" then return end
    for id, v in pairs(data) do
        local opt = Fluent.Options and Fluent.Options[id]
        if opt then pcall(function() opt:SetValue(v) end) end
    end
    if not silent then Fluent:Notify({Title="Config", Content="loaded", Duration=4}) end
end
Tabs.Settings:AddButton({Title="Save Config", Callback=saveConfig})
Tabs.Settings:AddButton({Title="Load Config", Callback=function() loadConfig(false) end})
Tabs.Settings:AddToggle("AutoLoadCfg",{Title="Auto-load config on inject", Default=false}):OnChanged(function(v)
    if hasfs then pcall(function() writefile(CFG .. "/autoload.txt", v and "1" or "0") end) end
end)
if hasfs and isfile(CFG .. "/autoload.txt") and readfile(CFG .. "/autoload.txt") == "1" then task.delay(1, loadConfig, true) end
Tabs.Settings:AddParagraph({Title="Hotkeys", Content="Insert = show/hide menu (or click the X tab at the top centre) · RightControl = uninject"})
trackConn(UIS.InputBegan:Connect(function(input, gp)
    if gp then return end
    if input.KeyCode == Enum.KeyCode.RightControl then doUninject() end
end))

Window:SelectTab(1)
task.delay(2, function() X.Ready = true end)
Fluent:Notify({Title="xSerndev v6.5", Content="Update 31 build", Duration=5})
if F.AntiAFK then U.enableAntiAFK() end
dbg("init", "xSerndev v6.5 ready | level " .. LP.Data.Level.Value .. " | sea " .. World.Current(), true)

end)()  -- end UI IIFE
