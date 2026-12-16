--// ESP Player (Distance + Skeleton) + WindUI
local WindUI = loadstring(game:HttpGet("https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"))()

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera

local METERS_PER_STUD = 0.36
local GAME_GRAVITY = 27.250000000000004 -- จาก Units.Gravity

--// Settings
local ESP = {
    ShowDistance = false,
    ShowSkeleton = false,
    SkeletonColor = Color3.fromRGB(255, 255, 255),
    DistanceColor = Color3.fromRGB(255, 255, 255),
    MaxDistance = 2000,
    Objects = {},
}

--// Bones (ต่อกระดูก)
local R15_BONES = {
    { "Head", "UpperTorso" }, { "UpperTorso", "LowerTorso" },
    { "UpperTorso", "LeftUpperArm" }, { "LeftUpperArm", "LeftLowerArm" }, { "LeftLowerArm", "LeftHand" },
    { "UpperTorso", "RightUpperArm" }, { "RightUpperArm", "RightLowerArm" }, { "RightLowerArm", "RightHand" },
    { "LowerTorso", "LeftUpperLeg" }, { "LeftUpperLeg", "LeftLowerLeg" }, { "LeftLowerLeg", "LeftFoot" },
    { "LowerTorso", "RightUpperLeg" }, { "RightUpperLeg", "RightLowerLeg" }, { "RightLowerLeg", "RightFoot" },
}
local R6_BONES = {
    { "Head", "Torso" },
    { "Torso", "Left Arm" }, { "Torso", "Right Arm" },
    { "Torso", "Left Leg" }, { "Torso", "Right Leg" },
}

--// หา character จาก workspace.Live (fallback เป็น player.Character)
local function getCharacter(player)
    local live = workspace:FindFirstChild("Live")
    return (live and live:FindFirstChild(player.Name)) or player.Character
end

--// Drawing helpers
local function newLine()
    local l = Drawing.new("Line")
    l.Thickness = 1.5
    l.Visible = false
    return l
end

local function newText()
    local t = Drawing.new("Text")
    t.Size = 14
    t.Center = true
    t.Outline = true
    t.Visible = false
    return t
end

local function removeESP(player)
    local obj = ESP.Objects[player]
    if obj then
        for _, l in ipairs(obj.Lines) do l:Remove() end
        obj.Text:Remove()
        ESP.Objects[player] = nil
    end
end

local function createESP(player)
    if player == LocalPlayer then return end
    removeESP(player)
    local lines = {}
    for i = 1, #R15_BONES do lines[i] = newLine() end
    ESP.Objects[player] = { Lines = lines, Text = newText() }
end

local function hideAll(obj)
    for _, l in ipairs(obj.Lines) do l.Visible = false end
    obj.Text.Visible = false
end

--// อัปเดตทุกเฟรม
RunService.RenderStepped:Connect(function()
    Camera = workspace.CurrentCamera
    local myChar = getCharacter(LocalPlayer)
    local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")

    for player, obj in pairs(ESP.Objects) do
        local char = getCharacter(player)
        local root = char and char:FindFirstChild("HumanoidRootPart")
        local hum = char and char:FindFirstChildOfClass("Humanoid")

        if not (root and hum and hum.Health > 0 and myRoot) then
            hideAll(obj)
            continue
        end

        local dist = (myRoot.Position - root.Position).Magnitude
        if dist > ESP.MaxDistance then
            hideAll(obj)
            continue
        end

        --// Distance
        if ESP.ShowDistance then
            local head = char:FindFirstChild("Head") or root
            local pos, onScreen = Camera:WorldToViewportPoint(head.Position + Vector3.new(0, 1.5, 0))
            if onScreen then
                obj.Text.Position = Vector2.new(pos.X, pos.Y)
                obj.Text.Text = ("[%d m]"):format(math.floor(dist * METERS_PER_STUD))
                obj.Text.Color = ESP.DistanceColor
                obj.Text.Visible = true
            else
                obj.Text.Visible = false
            end
        else
            obj.Text.Visible = false
        end

        --// Skeleton
        for _, l in ipairs(obj.Lines) do l.Visible = false end
        if ESP.ShowSkeleton then
            local bones = hum.RigType == Enum.HumanoidRigType.R15 and R15_BONES or R6_BONES
            for i, bone in ipairs(bones) do
                local a = char:FindFirstChild(bone[1])
                local b = char:FindFirstChild(bone[2])
                local line = obj.Lines[i]
                if a and b and line then
                    local pa, va = Camera:WorldToViewportPoint(a.Position)
                    local pb, vb = Camera:WorldToViewportPoint(b.Position)
                    if va and vb then
                        line.From = Vector2.new(pa.X, pa.Y)
                        line.To = Vector2.new(pb.X, pb.Y)
                        line.Color = ESP.SkeletonColor
                        line.Visible = true
                    end
                end
            end
        end
    end
end)

--// ผู้เล่นเข้า/ออก
for _, p in ipairs(Players:GetPlayers()) do createESP(p) end
Players.PlayerAdded:Connect(createESP)
Players.PlayerRemoving:Connect(removeESP)

--// Aimbot (กดเมาส์ขวาค้างเพื่อล็อกเป้า) + Smart Ballistics
local UserInputService = game:GetService("UserInputService")

-- ข้อมูลปืนทั้งหมดจาก WeaponConfig (vel = m/s, drag = แรงต้านอากาศ)
local WeaponsDB = {
    -- AR
    HK416     = { name = "HK416",      vel = 880, drag = 0.45 },
    AKM       = { name = "AKM",        vel = 715, drag = 0.50 },
    BerylM762 = { name = "Beryl M762", vel = 715, drag = 0.50 },
    SCARL     = { name = "SCAR-L",     vel = 870, drag = 0.45 },
    M16A4     = { name = "M16A4",      vel = 900, drag = 0.45 },
    AUG       = { name = "AUG A3",     vel = 940, drag = 0.45 },
    Groza     = { name = "Groza",      vel = 715, drag = 0.50 },
    -- DMR
    SKS       = { name = "SKS",        vel = 800, drag = 0.30 },
    Mini14    = { name = "Mini-14",    vel = 990, drag = 0.32 },
    SLR       = { name = "SLR",        vel = 840, drag = 0.30 },
    VSS       = { name = "VSS",        vel = 330, drag = 0.50 },
    Mk14      = { name = "Mk14 EBR",   vel = 853, drag = 0.30 },
    -- SR
    Kar98k    = { name = "Kar98k",     vel = 760, drag = 0.28 },
    M24       = { name = "M24",        vel = 790, drag = 0.28 },
    AWM       = { name = "AWM",        vel = 945, drag = 0.20 },
    -- SMG
    UMP45     = { name = "UMP45",      vel = 360, drag = 0.60 },
    Vector    = { name = "Vector",     vel = 300, drag = 0.60 },
    MicroUZI  = { name = "Micro UZI",  vel = 350, drag = 0.60 },
    Tommy     = { name = "Tommy",      vel = 280, drag = 0.60 },
    -- LMG
    M249      = { name = "M249",       vel = 915, drag = 0.45 },
    -- SG
    S1897     = { name = "S1897",      vel = 360, drag = 1.50 },
    S686      = { name = "S686",       vel = 370, drag = 1.50 },
    S12K      = { name = "S12K",       vel = 350, drag = 1.50 },
    DBS       = { name = "DBS",        vel = 360, drag = 1.50 },
    -- Pistol
    P92       = { name = "P92",        vel = 380, drag = 0.65 },
    P18C      = { name = "P18C",       vel = 375, drag = 0.65 },
    R1895     = { name = "R1895",      vel = 330, drag = 0.65 },
    FlareGun  = { name = "Flare Gun",  vel = 120, drag = 0.20 },
    -- Special
    Crossbow  = { name = "Crossbow",   vel = 160, drag = 0.25 },
}

local Aim = {
    Enabled = false,
    ShowFOV = false,
    FOV = 150,
    Smooth = 0.25, -- 0.05 = ช้า/นุ่ม, 1 = ล็อกทันที
    TargetPart = "Smart",
    Holding = false,
    Target = nil,
    TargetChar = nil,
    WallCheck = true,
    Prediction = 0.12, -- วินาที: ชดเชยเป้าที่กำลังวิ่ง
    StickyLeash = 2.2, -- ล็อกค้างได้ไกลสุด = FOV x ค่านี้ (กันหลุดตอนรถวิ่งเร็ว)
}

local FOVCircle = Drawing.new("Circle")
FOVCircle.Thickness = 1
FOVCircle.NumSides = 64
FOVCircle.Filled = false
FOVCircle.Color = Color3.new(1, 1, 1)
FOVCircle.Visible = false

UserInputService.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton2 and not UserInputService:GetFocusedTextBox() then
        Aim.Holding = true
    end
end)
UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton2 then Aim.Holding = false end
end)

-- วิธีขยับเป้า: "Mouse" (mousemoverel, เข้ากับกล้องเกมส่วนใหญ่) หรือ "Camera" (ยัด CFrame ตรงๆ)
local HasMouseMove = type(mousemoverel) == "function"
Aim.Method = HasMouseMove and "Mouse" or "Camera"
Aim.Remainder = Vector2.new(0, 0)
Aim.HiddenSince = nil
Aim.WallGrace = 0.3 -- วินาทีที่ยังล็อกค้างแม้เป้าโดนบังชั่วคราว
Aim.MaxPredictOffset = 8 -- studs (โหมด manual): กันเป้าที่ลอยกระเด็น/ragdoll ทำให้เล็งเลย
Aim.MaxAutoOffset = 350  -- studs (โหมด auto): รองรับรถวิ่งเร็วระยะไกล
Aim.AutoPredict = true   -- นำเป้าอัตโนมัติตามระยะ + แรงต้านอากาศ
Aim.AutoWeapon = true    -- เช็คปืนที่ถืออัตโนมัติ
Aim.BulletSpeed = 2400   -- studs/วินาที (ใช้เมื่อปิด AutoWeapon หรือไม่พบปืน)
Aim.DefaultDrag = 0.45   -- แรงต้านอากาศสำรอง
Aim.BulletDrop = true    -- ชดเชยกระสุนตกตามสูตรเกม
Aim.DropScale = 1        -- ตัวคูณแรงโน้มถ่วงของกระสุน
Aim.Zeroing = 100        -- ระยะตั้งศูนย์เล็งของปืน (เมตร)
Aim.ShowAimPoint = false
Aim.LastLead, Aim.LastDist = 0, 0
Aim.CurrentGunName = "Manual"
Aim.MouseGain = 0.55     -- ปรับอัตโนมัติตามความไวเมาส์/สโคป (กันสั่น + กันตามหลัง)
Aim.PrevTarget = nil
Aim.PrevErr = nil
Aim.PrevMove = nil
Aim.Track = setmetatable({}, { __mode = "k" }) -- ประวัติการเคลื่อนที่ของเป้าแต่ละตัว

-- เชื่อมต่อ WeaponClientService แบบปลอดภัย เพื่อดึง Zeroing/Stats จริงของปืนที่ถืออยู่
local WeaponService = nil
task.spawn(function()
    pcall(function()
        local mods = ReplicatedStorage:FindFirstChild("RELOCATED_MODULES")
        local sys = mods and mods:FindFirstChild("Systems")
        local gp = sys and sys:FindFirstChild("Gameplay")
        local ws = gp and gp:FindFirstChild("WeaponSystem")
        local pkg = ws and ws:FindFirstChild("SystemPackage")
        local wcs = pkg and pkg:FindFirstChild("WeaponClientService")
        if wcs and wcs:IsA("ModuleScript") then
            WeaponService = require(wcs)
        end
    end)
end)

-- ดึงค่า v0 (studs/s), drag และระยะ Zeroing จากปืนที่กำลังถืออยู่
local function getActiveBallistics()
    local zeroMeters = Aim.Zeroing

    if WeaponService then
        local okZ, z = pcall(WeaponService.getZeroing)
        if okZ and type(z) == "number" and z > 0 then
            zeroMeters = z
        end
        local okS, st = pcall(WeaponService.getStats)
        if okS and type(st) == "table" and st.isGun and type(st.v0) == "number" then
            Aim.CurrentGunName = tostring(st.id or "Gun")
            return st.v0, tonumber(st.drag) or Aim.DefaultDrag, zeroMeters
        end
    end

    if Aim.AutoWeapon then
        local myChar = getCharacter(LocalPlayer)
        local eq = myChar and myChar:GetAttribute("Equipped")
        local w = eq and WeaponsDB[eq]
        if w then
            Aim.CurrentGunName = w.name
            return w.vel / METERS_PER_STUD, w.drag, zeroMeters
        end
        Aim.CurrentGunName = eq and (tostring(eq) .. " (Manual)") or "None"
    else
        Aim.CurrentGunName = "Manual"
    end
    return math.max(Aim.BulletSpeed, 1), Aim.DefaultDrag, zeroMeters
end

-- สมการ Ballistics.dist ของเกม (ระยะทางจริงที่กระสุนบินได้ในเวลา t)
local function distFor(v0, drag, t)
    if drag < 0.0001 then return v0 * t end
    return (v0 / drag) * (1 - math.exp(-drag * t))
end

-- สมการ Ballistics.timeFor ของเกม (คิดแรงต้านอากาศ)
local function timeFor(v0, drag, d)
    if d <= 0 then return 0 end
    if drag < 0.0001 then return d / v0 end
    local v1 = 1 - drag * d / v0
    if v1 <= 1e-6 then return nil end
    return -math.log(v1) / drag
end

-- สมการ Ballistics.zeroAngle ของเกม (มุมยกจากระยะ Zeroing)
local function zeroAngle(v0, drag, zeroMeters)
    local zeroDist = zeroMeters / METERS_PER_STUD
    local tz = timeFor(v0, drag, zeroDist)
    if not tz then return 0 end
    return math.atan2(0.5 * GAME_GRAVITY * tz * tz, zeroDist)
end

-- สมการ Ballistics.elevate ของเกม (ยกเวกเตอร์ทิศทางขึ้นตามมุม angle)
local function elevateDir(dir, angle)
    if math.abs(angle) < 1e-7 then return dir end
    local right = dir:Cross(Vector3.new(0, 1, 0))
    if right.Magnitude < 0.0001 then return dir end
    return (CFrame.fromAxisAngle(right.Unit, angle) * dir).Unit
end

local function isTargetInVehicle(char, hum)
    if char:GetAttribute("InVehicle") == true then return true end
    if hum and hum.SeatPart ~= nil then return true end
    return false
end

-- ติดตามความเร็ว + ความเร่งจาก Sliding Window (กันภาพสั่นเวลา FPS สูงกว่า Network Tick และตามรถเลี้ยวได้)
local function updateTargetMotion(char, root, hum)
    if not root then return end
    local now = os.clock()
    local pos = root.Position
    local inVeh = isTargetInVehicle(char, hum)
    local tr = Aim.Track[char]

    if not tr then
        Aim.Track[char] = {
            samples = { { pos = pos, t = now } },
            lastSample = now,
            vel = Vector3.zero,
            acc = Vector3.zero,
            lastVelTime = now,
            inVeh = inVeh,
        }
        return
    end

    local latest = tr.samples[#tr.samples]
    local dtLatest = now - latest.t
    -- รีเซ็ตเฉพาะเมื่อหายไปนานหรือวาปเกิน 450 studs/s (ไม่ตัดรถเร็วที่ 100-200+ studs/s ทิ้ง)
    if dtLatest > 0.5 or (dtLatest > 0.001 and (pos - latest.pos).Magnitude / dtLatest > 450) then
        tr.samples = { { pos = pos, t = now } }
        tr.lastSample = now
        tr.vel = Vector3.zero
        tr.acc = Vector3.zero
        tr.lastVelTime = now
        tr.inVeh = inVeh
        return
    end

    if now - tr.lastSample >= 0.02 then
        table.insert(tr.samples, { pos = pos, t = now })
        tr.lastSample = now
        if #tr.samples > 14 then
            table.remove(tr.samples, 1)
        end
    end

    -- หาจุดอ้างอิง ~65ms และ ~135ms ก่อนหน้า เพื่อคำนวณความเร็วและความเร่งที่นิ่งสุดๆ
    local sMid, sOld = nil, nil
    for i = #tr.samples, 1, -1 do
        local s = tr.samples[i]
        local age = now - s.t
        if not sMid and age >= 0.06 then
            sMid = s
        elseif sMid and not sOld and age >= 0.13 then
            sOld = s
            break
        end
    end
    if not sMid then sMid = tr.samples[1] end

    local winDt = now - sMid.t
    if winDt >= 0.02 then
        local measuredVel = (pos - sMid.pos) / winDt

        -- ถ้านั่งรถอยู่ ลองผสานกับ AssemblyLinearVelocity ของรถเพื่อลดดีเลย์ตอนรถออกตัว/หักเลี้ยว
        if inVeh then
            local physVel = (hum and hum.SeatPart and hum.SeatPart.AssemblyLinearVelocity) or root.AssemblyLinearVelocity
            if physVel and physVel.Magnitude > 5 then
                local diff = (physVel - measuredVel).Magnitude
                if diff < math.max(measuredVel.Magnitude * 0.45, 25) then
                    measuredVel = measuredVel:Lerp(physVel, 0.55)
                end
            end
        end

        local frameDt = math.max(now - tr.lastVelTime, 0.001)
        local smoothRate = (inVeh or measuredVel.Magnitude > 28) and 24 or 16
        local newVel = tr.vel:Lerp(measuredVel, math.clamp(frameDt * smoothRate, 0.05, 1))

        -- คำนวณความเร่งเฉพาะรถ / เป้าที่เคลื่อนที่เร็ว (เพื่อให้โค้งตามรถตอนเลี้ยวได้)
        if (inVeh or newVel.Magnitude > 28) and sOld and (sMid.t - sOld.t) >= 0.03 then
            local vRecent = (pos - sMid.pos) / winDt
            local vOlder = (sMid.pos - sOld.pos) / (sMid.t - sOld.t)
            local dtMid = (now - sOld.t) * 0.5
            local rawAcc = (vRecent - vOlder) / math.max(dtMid, 0.03)
            if rawAcc.Magnitude > 70 then rawAcc = rawAcc.Unit * 70 end
            tr.acc = tr.acc:Lerp(rawAcc, math.clamp(frameDt * 7, 0.02, 0.5))
        else
            tr.acc = tr.acc:Lerp(Vector3.zero, math.clamp(frameDt * 15, 0.1, 1))
        end

        tr.vel = newVel
        tr.lastVelTime = now
    end

    tr.inVeh = inVeh
end

-- อ่านความเร็ว/ความเร่งล่าสุดของเป้า (ไม่คำนวณซ้ำหลายรอบในเฟรมเดียว)
local function readTargetMotion(char, root, hum)
    local tr = Aim.Track[char]
    if not tr then
        updateTargetMotion(char, root, hum)
        tr = Aim.Track[char]
    end
    if not tr then return Vector3.zero, Vector3.zero, false end

    local vel, acc, inVeh = tr.vel, tr.acc, tr.inVeh
    -- คนเดินบนพื้นปกติ: ตัดแกนตั้งกันสั่นเวลาเดินขึ้นลงบันได/เนิน (รถเก็บแกนตั้งไว้ตามเนิน!)
    if not inVeh and vel.Magnitude <= 28 and hum and hum.FloorMaterial ~= Enum.Material.Air then
        vel = Vector3.new(vel.X, 0, vel.Z)
        acc = Vector3.zero
    end
    return vel, acc, inVeh
end

-- เอาเฉพาะโมเดลที่เป็นผู้เล่นจริง (ตัด NPC / ศพ / โมเดลอื่นใน Live / ตัวเราเอง)
local function isRealPlayerModel(char)
    local plr = Players:FindFirstChild(char.Name)
    return plr ~= nil and plr ~= LocalPlayer
end

local function getBodyPart(char)
    return char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso") or char:FindFirstChild("HumanoidRootPart")
end

local function getAimPart(char)
    if Aim.TargetPart == "Smart" then
        local hum = char:FindFirstChildOfClass("Humanoid")
        local tr = Aim.Track[char]
        local fastOrVeh = isTargetInVehicle(char, hum) or (tr and tr.vel.Magnitude > 28)
        if fastOrVeh then
            return getBodyPart(char) or char:FindFirstChild("Head")
        end
        return char:FindFirstChild("Head") or getBodyPart(char)
    end
    return char:FindFirstChild(Aim.TargetPart) or char:FindFirstChild("HumanoidRootPart")
end

-- เช็คว่าไม่มีกำแพงบัง (ทะลุกระจกรถ/พาร์ทโปร่งใส/พาร์ทไม่ชนได้ตรงตามระบบกระสุนเกม)
local function isVisible(part)
    local myChar = getCharacter(LocalPlayer)
    local targetChar = part.Parent
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.IgnoreWater = true
    params.FilterDescendantsInstances = { myChar, targetChar }

    local origin = Camera.CFrame.Position
    local goal = part.Position
    local cur = origin

    for _ = 1, 6 do
        local dir = goal - cur
        if dir.Magnitude < 0.05 then return true end
        local hit = workspace:Raycast(cur, dir, params)
        if not hit then return true end
        local inst = hit.Instance
        if CollectionService:HasTag(inst, "Glass") or not inst.CanCollide or inst.Transparency >= 0.8 then
            cur = hit.Position + dir.Unit * 0.05
        else
            return false
        end
    end
    return false
end

-- ตำแหน่งที่จะเล็ง (จำลองวิถีกระสุนจริง 3D ของเกม: Drag + Gravity + Zeroing + Car Curve)
local function getAimPoint(part)
    local char = part.Parent
    local root = char:FindFirstChild("HumanoidRootPart")
    local hum = char:FindFirstChildOfClass("Humanoid")
    local origin = Camera.CFrame.Position
    local base = part.Position
    local vel, acc, inVeh = readTargetMotion(char, root, hum)

    local v0, drag, zeroMeters = getActiveBallistics()
    local zAng = Aim.BulletDrop and zeroAngle(v0, drag, zeroMeters) or 0
    local aimPos = base
    local t = 0

    if Aim.AutoPredict then
        local maxOffset = Aim.MaxAutoOffset
        for _ = 1, 6 do
            local toAim = aimPos - origin
            local d = toAim.Magnitude
            if d < 0.01 then break end

            local tRaw = timeFor(v0, drag, d)
            t = math.min(tRaw or (d / math.max(v0, 1)), 2.5)

            local tAcc = (inVeh or vel.Magnitude > 28) and math.min(t, 0.45) or 0
            local leadOffset = vel * t + acc * (0.5 * tAcc * tAcc)
            if leadOffset.Magnitude > maxOffset then
                leadOffset = leadOffset.Unit * maxOffset
            end
            local targetFuture = base + leadOffset

            if Aim.BulletDrop then
                local firedDir = elevateDir(toAim.Unit, zAng)
                local travel = tRaw and distFor(v0, drag, t) or d
                local bulletPos = origin + firedDir * travel - Vector3.new(0, 0.5 * GAME_GRAVITY * Aim.DropScale * t * t, 0)
                aimPos = aimPos + (targetFuture - bulletPos)
            else
                aimPos = targetFuture
            end
        end
    else
        t = Aim.Prediction
        local leadOffset = vel * t
        if leadOffset.Magnitude > Aim.MaxPredictOffset then
            leadOffset = leadOffset.Unit * Aim.MaxPredictOffset
        end
        aimPos = base + leadOffset
    end

    Aim.LastLead, Aim.LastDist = t, (base - origin).Magnitude
    return aimPos, vel
end

-- เป้าใช้ได้ไหม: ยังมีชีวิต / อยู่บนจอ / อยู่ใน FOV (/ ไม่โดนกำแพงบัง ถ้า checkWall)
local function isValid(part, fovLimit, checkWall)
    if not (part and part.Parent) then return false end
    local hum = part.Parent:FindFirstChildOfClass("Humanoid")
    if not (hum and hum.Health > 0) then return false end
    if checkWall and Aim.WallCheck and not isVisible(part) then return false end

    local aimPos = getAimPoint(part)
    local pos, onScreen = Camera:WorldToViewportPoint(aimPos)
    if not onScreen then return false end
    local d = (Vector2.new(pos.X, pos.Y) - UserInputService:GetMouseLocation()).Magnitude
    return d <= fovLimit, d
end

-- หาเป้าใหม่: เฉพาะผู้เล่นจริงที่อยู่ในวง FOV และใกล้เมาส์/crosshair ที่สุด
local function acquireTarget()
    local live = workspace:FindFirstChild("Live")
    if not live then return nil end

    local best, bestDist = nil, math.huge
    for _, char in ipairs(live:GetChildren()) do
        if isRealPlayerModel(char) then
            local part = getAimPart(char)
            local ok, d = isValid(part, Aim.FOV, true)
            if ok and d < bestDist then
                best, bestDist = part, d
            elseif not ok and Aim.WallCheck and Aim.TargetPart == "Head" and isTargetInVehicle(char, char:FindFirstChildOfClass("Humanoid")) then
                -- ถ้านั่งรถแล้วขอบหลังคาบังหัว ให้ลองจับตัวแทน
                local body = getBodyPart(char)
                if body then
                    local okB, dB = isValid(body, Aim.FOV, true)
                    if okB and dB < bestDist then
                        best, bestDist = body, dB
                    end
                end
            end
        end
    end
    return best
end

-- จุดเล็งจริงที่คำนวณได้ + ข้อความระยะ/เวลานำ (ไว้ดูตอนจูนค่า)
local AimDot = Drawing.new("Circle")
AimDot.Radius = 4
AimDot.Filled = true
AimDot.Color = Color3.fromRGB(255, 60, 60)
AimDot.Visible = false

local AimInfo = Drawing.new("Text")
AimInfo.Size = 13
AimInfo.Center = true
AimInfo.Outline = true
AimInfo.Color = Color3.fromRGB(255, 255, 255)
AimInfo.Visible = false

-- อัปเดตความเร็วเป้าทุกคนตลอดเวลา (แม้ยังไม่กดล็อก) เพื่อให้ค่าความเร็วพร้อมใช้ทันทีที่กด
local function updateTracks()
    local live = workspace:FindFirstChild("Live")
    if not live then return end
    for _, char in ipairs(live:GetChildren()) do
        if isRealPlayerModel(char) then
            updateTargetMotion(char, char:FindFirstChild("HumanoidRootPart"), char:FindFirstChildOfClass("Humanoid"))
        end
    end
end

-- รันหลังสคริปต์กล้องของเกม (+2: หลังกล้องเกม แต่ก่อน CombatWeapon ที่ +3)
RunService:BindToRenderStep("AimbotStep", Enum.RenderPriority.Camera.Value + 2, function(dt)
    Camera = workspace.CurrentCamera

    FOVCircle.Position = UserInputService:GetMouseLocation()
    FOVCircle.Radius = Aim.FOV
    FOVCircle.Visible = Aim.Enabled and Aim.ShowFOV
    AimDot.Visible = false
    AimInfo.Visible = false

    if Aim.Enabled then updateTracks() end

    if not (Aim.Enabled and Aim.Holding) then
        Aim.Target = nil
        Aim.TargetChar = nil
        Aim.PrevTarget = nil
        Aim.PrevErr = nil
        Aim.PrevMove = nil
        Aim.HiddenSince = nil
        Aim.Remainder = Vector2.new(0, 0)
        return
    end

    -- Sticky: ล็อกต่อจนเป้าตาย/หลุดวงกว้าง; โดนเสา/ขอบรถบังชั่วคราวไม่ทำให้หลุด
    if Aim.TargetChar then
        if not Aim.TargetChar.Parent then
            Aim.Target = nil
            Aim.TargetChar = nil
        elseif Aim.TargetPart == "Smart" or not (Aim.Target and Aim.Target.Parent) then
            local resolved = getAimPart(Aim.TargetChar)
            if resolved then Aim.Target = resolved end
        end
    end

    if Aim.Target then
        local stillOk = isValid(Aim.Target, Aim.FOV * Aim.StickyLeash, false)
        if stillOk and Aim.WallCheck and not isVisible(Aim.Target) then
            local body = Aim.TargetPart == "Head" and isTargetInVehicle(Aim.Target.Parent, Aim.Target.Parent:FindFirstChildOfClass("Humanoid")) and getBodyPart(Aim.Target.Parent)
            if body and isVisible(body) then
                Aim.Target = body
                Aim.HiddenSince = nil
            else
                local grace = isTargetInVehicle(Aim.Target.Parent, Aim.Target.Parent:FindFirstChildOfClass("Humanoid")) and 0.55 or Aim.WallGrace
                Aim.HiddenSince = Aim.HiddenSince or os.clock()
                if os.clock() - Aim.HiddenSince > grace then stillOk = false end
            end
        else
            Aim.HiddenSince = nil
        end
        if not stillOk then
            Aim.Target = nil
            Aim.TargetChar = nil
            Aim.PrevTarget = nil
            Aim.PrevErr = nil
            Aim.PrevMove = nil
            Aim.HiddenSince = nil
        end
    end
    if not Aim.Target then
        Aim.Target = acquireTarget()
        Aim.TargetChar = Aim.Target and Aim.Target.Parent or nil
        Aim.PrevTarget = nil
        Aim.PrevErr = nil
        Aim.PrevMove = nil
    end
    if not Aim.Target then return end

    local point, targetVel = getAimPoint(Aim.Target)
    local sp, onScreen = Camera:WorldToViewportPoint(point)
    if not onScreen then return end

    if Aim.ShowAimPoint then
        AimDot.Position = Vector2.new(sp.X, sp.Y)
        AimDot.Visible = true
        AimInfo.Position = Vector2.new(sp.X, sp.Y + 10)
        AimInfo.Text = ("%dm | %s | lead %.2fs"):format(math.floor(Aim.LastDist * METERS_PER_STUD), Aim.CurrentGunName, Aim.LastLead)
        AimInfo.Visible = true
    end

    local baseSmooth = math.clamp(Aim.Smooth, 0.01, 1)
    local alpha = 1 - (1 - baseSmooth) ^ (dt * 60)

    if Aim.Method == "Mouse" and HasMouseMove then
        local mousePos = UserInputService:GetMouseLocation()
        local err = Vector2.new(sp.X, sp.Y) - mousePos

        -- ปรับ Gain อัตโนมัติตามความไวเมาส์จริง/สโคป (เช็คแกน X กัน recoil หลอก)
        if Aim.PrevTarget == Aim.Target and Aim.PrevErr and Aim.PrevMove then
            local px, pm = Aim.PrevErr.X, Aim.PrevMove.X
            if math.abs(px) > 2 and math.abs(pm) > 1.5 and math.abs(err.X) > 1.5 then
                if err.X * px < 0 then
                    Aim.MouseGain = math.max(0.12, Aim.MouseGain * 0.85)
                elseif math.abs(err.X) > 3 and math.abs(err.X) >= math.abs(px) * 0.85 then
                    Aim.MouseGain = math.min(2.0, Aim.MouseGain * 1.06)
                end
            end
        end

        -- Feedforward การเคลื่อนที่ของเป้าบนจอต่อ 1 เฟรม (กันลากตามหลังรถและชดเชยดีเลย์ mousemoverel)
        local spNext, nextOn = Camera:WorldToViewportPoint(point + targetVel * dt)
        local targetScreenMotion = nextOn and (Vector2.new(spNext.X, spNext.Y) - Vector2.new(sp.X, sp.Y)) or Vector2.zero
        if targetScreenMotion.Magnitude > 60 then targetScreenMotion = Vector2.zero end

        -- เมื่อล็อกเข้าใกล้เป้าหรือกำลังกดยิงค้าง เพิ่มความนิ่งสู้แรงดีดและรถหักเลี้ยว
        if err.Magnitude < 20 or UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then
            alpha = math.max(alpha, math.clamp(baseSmooth * 2.5, 0.85, 1))
        end

        local move = (err * alpha + targetScreenMotion) * Aim.MouseGain + Aim.Remainder
        Aim.PrevTarget = Aim.Target
        Aim.PrevErr = err

        if move.Magnitude < 0.2 then
            Aim.Remainder = move
            Aim.PrevMove = Vector2.zero
            return
        end
        local mx = move.X >= 0 and math.floor(move.X) or math.ceil(move.X)
        local my = move.Y >= 0 and math.floor(move.Y) or math.ceil(move.Y)
        Aim.Remainder = Vector2.new(move.X - mx, move.Y - my)
        Aim.PrevMove = Vector2.new(mx, my)
        if mx ~= 0 or my ~= 0 then mousemoverel(mx, my) end
    else
        if UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then
            alpha = math.max(alpha, math.clamp(baseSmooth * 2.5, 0.85, 1))
        end
        local goal = CFrame.new(Camera.CFrame.Position, point)
        Camera.CFrame = Camera.CFrame:Lerp(goal, alpha)
    end
end)

--// No Recoil (ดึงกล้องกลับเมื่อมันสะบัดขึ้นเองตอนยิง โดยที่ไม่ได้ขยับเมาส์)
local NoRecoil = {
    Enabled = false,
    Strength = 1, -- 1 = ตัดแรงสะบัดทั้งหมด, 0.5 = ตัดครึ่งหนึ่ง
    Firing = false,
    LastCF = nil,
}

UserInputService.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        NoRecoil.Firing = true
        NoRecoil.LastCF = Camera.CFrame
    end
end)
UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        NoRecoil.Firing = false
        NoRecoil.LastCF = nil
    end
end)

-- รันหลังสคริปต์กล้องของเกม เพื่อทับค่า recoil
RunService:BindToRenderStep("NoRecoilStep", Enum.RenderPriority.Camera.Value + 50, function()
    Camera = workspace.CurrentCamera
    if not (NoRecoil.Enabled and NoRecoil.Firing) or Aim.Holding then
        NoRecoil.LastCF = Camera.CFrame
        return
    end

    local mouseDelta = UserInputService:GetMouseDelta()
    local cf = Camera.CFrame

    if NoRecoil.LastCF and mouseDelta.Magnitude < 0.5 then
        local lastPitch = NoRecoil.LastCF:ToEulerAnglesYXZ()
        local curPitch, curYaw = cf:ToEulerAnglesYXZ()
        local kick = curPitch - lastPitch
        if kick > 0 then
            local newPitch = curPitch - kick * NoRecoil.Strength
            Camera.CFrame = CFrame.new(cf.Position) * CFrame.fromEulerAnglesYXZ(newPitch, curYaw, 0)
        end
    end

    NoRecoil.LastCF = Camera.CFrame
end)

--// Config (บันทึกลงไฟล์ แล้วโหลดกลับอัตโนมัติเมื่อรันใหม่)
local HttpService = game:GetService("HttpService")
local CONFIG_FOLDER = "ESPHub"
local CONFIG_PATH = CONFIG_FOLDER .. "/config.json"

local Defaults = {
    UIKey = "RightShift",
    ShowDistance = false,
    ShowSkeleton = false,
    SkeletonColor = { 255, 255, 255 },
    DistanceColor = { 255, 255, 255 },
    MaxDistance = 2000,
    AimEnabled = false,
    ShowFOV = false,
    TargetPart = "Smart",
    Method = Aim.Method,
    FOV = 150,
    WallCheck = true,
    NoRecoil = false,
    NoRecoilStrength = 100, -- %
    Smooth = 25,            -- x0.01
}

local Config = {}
for k, v in pairs(Defaults) do Config[k] = v end

-- โหลดไฟล์ (ถ้ามี) และเช็คชนิดข้อมูล กันไฟล์พัง
pcall(function()
    if isfile and readfile and isfile(CONFIG_PATH) then
        local data = HttpService:JSONDecode(readfile(CONFIG_PATH))
        for k, default in pairs(Defaults) do
            local v = data[k]
            if v ~= nil and type(v) == type(default) then
                if type(default) ~= "table" or (#v == 3 and type(v[1]) == "number") then
                    Config[k] = v
                end
            end
        end
    end
end)

local saveQueued = false
local function saveConfig()
    if saveQueued then return end
    saveQueued = true
    task.delay(0.5, function() -- รวมการเปลี่ยนค่าถี่ๆ (เช่นลากสไลเดอร์) ให้เขียนไฟล์ครั้งเดียว
        saveQueued = false
        pcall(function()
            if makefolder and isfolder and not isfolder(CONFIG_FOLDER) then makefolder(CONFIG_FOLDER) end
            writefile(CONFIG_PATH, HttpService:JSONEncode(Config))
        end)
    end)
end

local function setConfig(key, value)
    Config[key] = value
    saveConfig()
end

local function toColor3(t) return Color3.fromRGB(t[1], t[2], t[3]) end
local function fromColor3(c)
    return { math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5) }
end

-- ถ้า executor ไม่มี mousemoverel แต่ config เก่าบันทึก "Mouse" ไว้ ให้ถอยกลับเป็น Camera
if Config.Method == "Mouse" and not HasMouseMove then Config.Method = "Camera" end

-- ใช้ค่าที่โหลดมากับระบบจริงทันที
ESP.ShowDistance = Config.ShowDistance
ESP.ShowSkeleton = Config.ShowSkeleton
ESP.SkeletonColor = toColor3(Config.SkeletonColor)
ESP.DistanceColor = toColor3(Config.DistanceColor)
ESP.MaxDistance = Config.MaxDistance
Aim.Enabled = Config.AimEnabled
Aim.ShowFOV = Config.ShowFOV
Aim.TargetPart = Config.TargetPart
Aim.Method = Config.Method
Aim.FOV = Config.FOV
Aim.WallCheck = Config.WallCheck
Aim.Smooth = Config.Smooth / 100
NoRecoil.Enabled = Config.NoRecoil
NoRecoil.Strength = Config.NoRecoilStrength / 100

--// UI
local Window = WindUI:CreateWindow({
    Title = "ESP Hub",
    Icon = "eye",
    Author = "ESP Player",
    Folder = "ESPHub",
})

--// ปุ่มเปิด/ปิด UI
local function applyToggleKey(name)
    local ok, keyCode = pcall(function() return Enum.KeyCode[name] end)
    if ok and keyCode then
        pcall(function() Window:SetToggleKey(keyCode) end)
    end
end
applyToggleKey(Config.UIKey)

local Tab = Window:Tab({ Title = "ESP", Icon = "eye" })

Tab:Keybind({
    Title = "ปุ่มเปิด/ปิด UI",
    Value = Config.UIKey,
    Callback = function(key)
        local name = typeof(key) == "EnumItem" and key.Name or tostring(key)
        applyToggleKey(name)
        setConfig("UIKey", name)
    end,
})

Tab:Toggle({
    Title = "Show Distance",
    Value = Config.ShowDistance,
    Callback = function(state) ESP.ShowDistance = state; setConfig("ShowDistance", state) end,
})

Tab:Toggle({
    Title = "Show Skeleton",
    Value = Config.ShowSkeleton,
    Callback = function(state) ESP.ShowSkeleton = state; setConfig("ShowSkeleton", state) end,
})

Tab:Colorpicker({
    Title = "Skeleton Color",
    Default = ESP.SkeletonColor,
    Callback = function(color) ESP.SkeletonColor = color; setConfig("SkeletonColor", fromColor3(color)) end,
})

Tab:Colorpicker({
    Title = "Distance Color",
    Default = ESP.DistanceColor,
    Callback = function(color) ESP.DistanceColor = color; setConfig("DistanceColor", fromColor3(color)) end,
})

Tab:Slider({
    Title = "Max Distance",
    Value = { Min = 100, Max = 5000, Default = Config.MaxDistance },
    Callback = function(v) ESP.MaxDistance = v; setConfig("MaxDistance", v) end,
})

local AimTab = Window:Tab({ Title = "Aimbot", Icon = "crosshair" })

AimTab:Toggle({
    Title = "Aimbot (กดเมาส์ขวาค้าง)",
    Value = Config.AimEnabled,
    Callback = function(state) Aim.Enabled = state; setConfig("AimEnabled", state) end,
})

AimTab:Toggle({
    Title = "Show FOV Circle",
    Value = Config.ShowFOV,
    Callback = function(state) Aim.ShowFOV = state; setConfig("ShowFOV", state) end,
})

AimTab:Dropdown({
    Title = "Target Part",
    Values = { "Smart", "Head", "HumanoidRootPart" },
    Value = Config.TargetPart,
    Callback = function(option) Aim.TargetPart = option; setConfig("TargetPart", option) end,
})

AimTab:Dropdown({
    Title = "Aim Method (Mouse = ใช้ mousemoverel)",
    Values = { "Mouse", "Camera" },
    Value = Config.Method,
    Callback = function(option) Aim.Method = option; setConfig("Method", option) end,
})

AimTab:Slider({
    Title = "FOV",
    Value = { Min = 30, Max = 600, Default = Config.FOV },
    Callback = function(v) Aim.FOV = v; setConfig("FOV", v) end,
})

AimTab:Toggle({
    Title = "Wall Check (ไม่ล็อกเป้าหลังกำแพง)",
    Value = Config.WallCheck,
    Callback = function(state) Aim.WallCheck = state; setConfig("WallCheck", state) end,
})

AimTab:Toggle({
    Title = "No Recoil",
    Value = Config.NoRecoil,
    Callback = function(state) NoRecoil.Enabled = state; setConfig("NoRecoil", state) end,
})

AimTab:Slider({
    Title = "No Recoil Strength (%)",
    Value = { Min = 10, Max = 100, Default = Config.NoRecoilStrength },
    Callback = function(v) NoRecoil.Strength = v / 100; setConfig("NoRecoilStrength", v) end,
})

AimTab:Slider({
    Title = "Smoothness (ยิ่งน้อยยิ่งนุ่ม)",
    Value = { Min = 1, Max = 100, Default = Config.Smooth },
    Callback = function(v) Aim.Smooth = v / 100; setConfig("Smooth", v) end,
})

--// แท็บ Config
local ConfigTab = Window:Tab({ Title = "Config", Icon = "save" })

ConfigTab:Button({
    Title = "Save Config ตอนนี้",
    Callback = function() saveConfig() end,
})

ConfigTab:Button({
    Title = "Reset Config (ลบไฟล์ แล้วรันสคริปต์ใหม่)",
    Callback = function()
        pcall(function()
            if isfile and delfile and isfile(CONFIG_PATH) then delfile(CONFIG_PATH) end
        end)
    end,
})
