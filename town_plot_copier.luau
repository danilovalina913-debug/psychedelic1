-- Psychedelic Studio | Town Plot Copier (experimental)
-- Original implementation using the F3X SyncAPI interface. No external loaders.
-- Creates supported parts only on your own plot. It does not bypass F3X permissions.

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local me = Players.LocalPlayer
local env = (getgenv and getgenv()) or _G
if env.PsyPlotCopier and env.PsyPlotCopier.Destroy then
    pcall(env.PsyPlotCopier.Destroy)
end

local active = true
local busy = false
local cancel = false
local connections = {}
local DELAY_PER_PART = 0.12

local function connect(signal, fn)
    local c = signal:Connect(fn)
    table.insert(connections, c)
    return c
end
local function rounded(parent, radius)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, radius)
    c.Parent = parent
end
local function create(class, properties, parent)
    local o = Instance.new(class)
    for k, v in pairs(properties) do o[k] = v end
    o.Parent = parent
    return o
end
local function getGuiParent()
    if type(gethui) == "function" then
        local ok, gui = pcall(gethui)
        if ok and gui then return gui end
    end
    local ok, gui = pcall(function() return game:GetService("CoreGui") end)
    if ok and gui then return gui end
    return me:WaitForChild("PlayerGui")
end
local gui = create("ScreenGui", {
    Name = "PsyTownPlotCopier", ResetOnSpawn = false,
    IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, getGuiParent())
local window = create("Frame", {
    Size = UDim2.fromOffset(440, 390), Position = UDim2.fromScale(0.5, 0.5),
    AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = Color3.fromRGB(16, 17, 23),
    BorderSizePixel = 0, Active = true,
}, gui)
rounded(window, 16)
local outline = create("UIStroke", { Color = Color3.fromRGB(72, 78, 92), Transparency = 0.35 }, window)
local function text(parent, value, pos, size, fontSize, color)
    return create("TextLabel", {
        BackgroundTransparency = 1, Text = value, Position = pos, Size = size,
        Font = Enum.Font.Gotham, TextSize = fontSize, TextColor3 = color or Color3.fromRGB(226, 230, 240),
        TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Center,
    }, parent)
end
local title = text(window, "PLOT COPIER", UDim2.fromOffset(20, 16), UDim2.fromOffset(270, 24), 17)
title.Font = Enum.Font.GothamBold
text(window, "P S Y C H E D E L I C  /  T O W N", UDim2.fromOffset(21, 41), UDim2.fromOffset(290, 16), 10, Color3.fromRGB(137, 144, 162))
local function button(label, position, size, color)
    local b = create("TextButton", {
        Text = label, Position = position, Size = size, Font = Enum.Font.GothamBold,
        TextSize = 12, TextColor3 = Color3.fromRGB(242, 245, 250),
        BackgroundColor3 = color, AutoButtonColor = true, BorderSizePixel = 0,
    }, window)
    rounded(b, 9)
    return b
end
local close = button("×", UDim2.new(1, -48, 0, 15), UDim2.fromOffset(30, 30), Color3.fromRGB(44, 47, 57))
close.TextSize = 20
text(window, "USERNAME ВЛАДЕЛЬЦА", UDim2.fromOffset(20, 74), UDim2.fromOffset(250, 20), 10, Color3.fromRGB(149, 156, 171)).Font = Enum.Font.GothamBold
local input = create("TextBox", {
    Position = UDim2.fromOffset(20, 97), Size = UDim2.new(1, -40, 0, 38),
    BackgroundColor3 = Color3.fromRGB(30, 32, 41), BorderSizePixel = 0,
    Text = "", PlaceholderText = "Например: RobloxUsername", ClearTextOnFocus = false,
    TextColor3 = Color3.fromRGB(240, 242, 248), PlaceholderColor3 = Color3.fromRGB(120, 126, 140),
    Font = Enum.Font.Gotham, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left,
}, window)
rounded(input, 9)
local padding = Instance.new("UIPadding")
padding.PaddingLeft = UDim.new(0, 12)
padding.Parent = input
local startLabel = text(window, "НАЧАТЬ С НОМЕРА (продолжение после остановки)", UDim2.fromOffset(20, 116), UDim2.new(1, -40, 0, 14), 10, Color3.fromRGB(158, 165, 181))
local startBox = create("TextBox", {
    Position = UDim2.fromOffset(20, 130), Size = UDim2.fromOffset(84, 26), BackgroundColor3 = Color3.fromRGB(27, 29, 38),
    BorderSizePixel = 0, Font = Enum.Font.Gotham, TextSize = 12, Text = "1", PlaceholderText = "1",
    TextColor3 = Color3.fromRGB(226, 230, 240), ClearTextOnFocus = false,
}, window)
rounded(startBox, 6)
local clearButton = button("CLEAR MY PLOT", UDim2.new(0.62, 6, 0, 130), UDim2.new(0.38, -20, 0, 26), Color3.fromRGB(66, 46, 52))
local hint = text(window, "Встань в центре участка и возьми BTools.\nЕсли копия оборвалась — впиши номер блока в поле выше и нажми COPY снова.", UDim2.fromOffset(20, 162), UDim2.new(1, -40, 0, 34), 11, Color3.fromRGB(158, 165, 181))
hint.TextWrapped = true
hint.TextYAlignment = Enum.TextYAlignment.Top
local startButton = button("COPY TO MY PLOT", UDim2.fromOffset(20, 202), UDim2.new(0.5, -24, 0, 36), Color3.fromRGB(86, 138, 109))
local testButton = button("TEST", UDim2.new(0.5, 4, 0, 202), UDim2.new(0.25, -12, 0, 36), Color3.fromRGB(50, 59, 77))
local stopButton = button("STOP", UDim2.new(0.75, 4, 0, 202), UDim2.new(0.25, -24, 0, 36), Color3.fromRGB(64, 50, 58))
local bar = create("Frame", {Position = UDim2.fromOffset(20, 246), Size = UDim2.new(1, -40, 0, 5), BackgroundColor3 = Color3.fromRGB(40, 43, 54), BorderSizePixel = 0}, window)
rounded(bar, 3)
local fill = create("Frame", {Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.fromRGB(118, 211, 151), BorderSizePixel = 0}, bar)
rounded(fill, 3)
local logButton = button("DEBUG", UDim2.fromOffset(20, 348), UDim2.new(0.4, -24, 0, 26), Color3.fromRGB(44, 47, 59))
local copyLogButton = button("COPY LOG", UDim2.new(0.4, 0, 0, 348), UDim2.new(0.6, -20, 0, 26), Color3.fromRGB(44, 47, 59))
local status = text(window, "Готово. Копируй постройки с разрешения автора.", UDim2.fromOffset(20, 286), UDim2.new(1, -40, 0, 56), 11, Color3.fromRGB(170, 177, 191))
status.TextWrapped = true
status.TextYAlignment = Enum.TextYAlignment.Top
local function setStatus(message)
    if active then status.Text = message end
end

-- Drag the title bar without overriding character controls elsewhere.
local dragging, dragInput, dragStart, startPosition
connect(window.InputBegan, function(i)
    if (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch)
        and i.Position.Y - window.AbsolutePosition.Y <= 65 then
        dragging = true; dragInput = i; dragStart = i.Position; startPosition = window.Position
    end
end)
connect(UIS.InputChanged, function(i)
    if not dragging then return end
    if (dragInput.UserInputType == Enum.UserInputType.Touch and i == dragInput)
        or (dragInput.UserInputType == Enum.UserInputType.MouseButton1 and i.UserInputType == Enum.UserInputType.MouseMovement) then
        local delta = i.Position - dragStart
        window.Position = UDim2.new(startPosition.X.Scale, startPosition.X.Offset + delta.X, startPosition.Y.Scale, startPosition.Y.Offset + delta.Y)
    end
end)
connect(UIS.InputEnded, function(i)
    if i == dragInput then dragging = false; dragInput = nil end
end)

local function findArea(username)
    local areas = workspace:FindFirstChild("Private Building Areas")
    if not areas then return nil, "Не найдена папка участков Town." end
    local wanted = string.lower(username .. "BuildArea")
    for _, area in ipairs(areas:GetChildren()) do
        if string.lower(area.Name) == wanted then
            local build = area:FindFirstChild("Build")
            if build then return build end
            return nil, "Участок найден, но папка Build отсутствует."
        end
    end
    return nil, "Участок не найден. Игрок должен быть в сервере с созданным участком."
end
-- F3X is called "Building Tools", but some games ship it under another name
-- ("F3X Btools!"), so fall back to scanning the character for SyncAPI.
local function findTool()
    local char = me.Character
    if not char then return nil end
    local tool = char:FindFirstChild("Building Tools")
    if not tool then
        for _, child in ipairs(char:GetChildren()) do
            if child:IsA("Tool") and child:FindFirstChild("SyncAPI") then tool = child; break end
        end
    end
    if not tool then return nil end
    local sync = tool:FindFirstChild("SyncAPI")
    local endpoint = sync and sync:FindFirstChild("ServerEndpoint")
    if endpoint and endpoint:IsA("RemoteFunction") then return endpoint end
    return nil
end
local function partKind(part)
    if part:IsA("WedgePart") then return "Wedge" end
    if part:IsA("CornerWedgePart") then return "Corner" end
    if part:IsA("TrussPart") then return "Truss" end
    if part.ClassName ~= "Part" then return nil end
    if part.Shape == Enum.PartType.Ball then return "Ball" end
    if part.Shape == Enum.PartType.Cylinder then return "Cylinder" end
    if part.Shape == Enum.PartType.Block then return "Normal" end
    return nil
end
-- Town marks plot-owned parts with attributes; anything else in Build is
-- scanned but never modified or deleted.
local function isPlotPart(part)
    if part:GetAttribute("PlotId") ~= nil or part:GetAttribute("Plot") ~= nil then return true end
    if part:GetAttribute("Owner") ~= nil or part:GetAttribute("OwnerId") ~= nil then return true end
    local marker = part:FindFirstChild("PlotId") or part:FindFirstChild("Plot")
    if marker and marker:IsA("Folder") then return true end
    return false
end
local function scanBuild(build)
    local parts, skipped, mins, maxs = {}, 0, nil, nil
    local skipKinds, marked = {}, 0
    for index, part in ipairs(build:GetDescendants()) do
        if part:IsA("BasePart") then
            local kind = partKind(part)
            local own = isPlotPart(part)
            if own then marked += 1 end
            if not kind or part:FindFirstChildOfClass("SpecialMesh") then
                skipped += 1
                if not skipKinds[part.ClassName] then skipKinds[part.ClassName] = 0 end
                skipKinds[part.ClassName] += 1
            else
                local cf, size = part.CFrame, part.Size
                local decals = {}
                for _, child in ipairs(part:GetChildren()) do
                    if child:IsA("Decal") or child:IsA("Texture") then
                        local d = {kind = child.ClassName, face = child.Face, texture = child.Texture, transparency = child.Transparency}
                        if child:IsA("Texture") then d.u, d.v = child.StudsPerTileU, child.StudsPerTileV end
                        table.insert(decals, d)
                    end
                end
                table.insert(parts, {kind = kind, cf = cf, size = size, color = part.Color,
                    material = part.Material, transparency = part.Transparency, reflectance = part.Reflectance,
                    collide = part.CanCollide, decals = decals, id = index, instance = part})
                for x = -1, 1, 2 do for y = -1, 1, 2 do for z = -1, 1, 2 do
                    local point = cf:PointToWorldSpace(Vector3.new(size.X*x/2, size.Y*y/2, size.Z*z/2))
                    if not mins then mins, maxs = point, point else
                        mins = Vector3.new(math.min(mins.X, point.X), math.min(mins.Y, point.Y), math.min(mins.Z, point.Z))
                        maxs = Vector3.new(math.max(maxs.X, point.X), math.max(maxs.Y, point.Y), math.max(maxs.Z, point.Z))
                    end
                end end end
            end
        end
    end
    local kinds = {}
    for name, count in pairs(skipKinds) do table.insert(kinds, name .. "×" .. count) end
    if #kinds > 0 then
        table.sort(kinds)
        log("Пропущено (" .. skipped .. "): " .. table.concat(kinds, ", "))
    end
    if not mins then return parts, skipped, nil, kinds, marked end
    return parts, skipped, Vector3.new((mins.X + maxs.X)/2, mins.Y, (mins.Z + maxs.Z)/2), kinds, marked
end
-- Keeps the raw F3X responses. Town can refuse a request by returning nil
-- instead of raising an error, so the reason has to be recorded, not guessed.
local logLines = {}
local function log(line)
    table.insert(logLines, line)
    if #logLines > 40 then table.remove(logLines, 1) end
    print("[PsyPlotCopier] " .. line)
end
local function call(endpoint, action, ...)
    local ok, result = pcall(endpoint.InvokeServer, endpoint, action, ...)
    if not ok then
        log(action .. " -> ошибка: " .. tostring(result))
        error("F3X " .. action .. ": " .. tostring(result))
    end
    return result
end
-- A successful InvokeServer may return before the part's parent replicates.
local function waitUntil(check, seconds)
    local deadline = os.clock() + seconds
    repeat
        if check() then return true end
        task.wait(0.1)
    until os.clock() >= deadline
    return check()
end
local function removeCreated(endpoint, part)
    if not part or not part.Parent then return false end
    local ok = pcall(call, endpoint, "Remove", {part})
    return ok and waitUntil(function() return part.Parent == nil end, 1.5)
end
local function describeEnvironment(parent)
    local parts = { "участок: " .. parent:GetFullName() }
    table.insert(parts, "персонаж: " .. (me.Character and "есть" or "нет"))
    local tool = me.Character and me.Character:FindFirstChildOfClass("Tool")
    table.insert(parts, "в руках: " .. (tool and tool.Name or "ничего"))
    local perms = parent.Parent and parent.Parent:FindFirstChild("[Permissions]")
    table.insert(parts, "Permissions: " .. (perms and "есть" or "нет"))
    return table.concat(parts, " · ")
end
local function tryCreateAtStagingPoint(endpoint, parent, kind, stagingCF)
    -- Creating at the player's position avoids rejecting the initial 4x1x2
    -- part just because the copied part's target centre is near the plot edge.
    local ok, part = pcall(call, endpoint, "CreatePart", kind, stagingCF, parent)
    if not ok then return nil, tostring(part) end
    if typeof(part) ~= "Instance" or not part:IsA("BasePart") then
        return nil, "CreatePart(" .. kind .. ") вернул " .. typeof(part)
    end
    if not waitUntil(function() return part:IsDescendantOf(parent) end, 3) then
        return nil, "CreatePart(" .. kind .. ") не появился в Build за 3 сек"
    end
    return part
end
-- A refusal does not say why: Town returns nil both when a shape is ignored and
-- when the plot is full or the requests come too fast. Retry with growing delays
-- so a temporary refusal does not abort a copy.
local RETRY_DELAYS = {0.4, 1, 2}
local function createAtStagingPoint(endpoint, parent, kind, stagingCF, retries)
    local firstError
    local extra = retries or #RETRY_DELAYS
    for index = 0, extra do
        if index > 0 then task.wait(RETRY_DELAYS[index] or 2) end
        local part, err = tryCreateAtStagingPoint(endpoint, parent, kind, stagingCF)
        if part then
            if index > 0 then log("Блок создан с попытки " .. (index + 1) .. ".") end
            return part
        end
        firstError = firstError or err
        log(string.format("%s (попытка %d), CFrame=(%.1f, %.1f, %.1f)",
            err, index + 1, stagingCF.Position.X, stagingCF.Position.Y, stagingCF.Position.Z))
    end
    log(describeEnvironment(parent))
    error(tostring(firstError) .. ". Сервер отказал " .. (extra + 1) .. " раза подряд.")
end
local function makePart(endpoint, parent, item, targetCF, stagingCF)
    local part = createAtStagingPoint(endpoint, parent, item.kind, stagingCF)
    local resizeOK, resizeError = pcall(call, endpoint, "SyncResize", {{Part = part, CFrame = targetCF, Size = item.size}})
    local function isPlaced()
        return part.Parent and (part.Position - targetCF.Position).Magnitude < 0.15
            and (part.Size - item.size).Magnitude < 0.15
            and part.CFrame.LookVector:Dot(targetCF.LookVector) > 0.999
            and part.CFrame.UpVector:Dot(targetCF.UpVector) > 0.999
    end
    local confirmed = resizeOK and waitUntil(isPlaced, 1.5)
    if not confirmed and resizeOK then
        -- One repeat, because a single SyncResize can be dropped without an error.
        resizeOK, resizeError = pcall(call, endpoint, "SyncResize", {{Part = part, CFrame = targetCF, Size = item.size}})
        confirmed = resizeOK and waitUntil(isPlaced, 2.5)
    end
    if not confirmed then
        local removed = removeCreated(endpoint, part)
        local detail = resizeOK and "сервер не подтвердил размер/позицию" or tostring(resizeError)
        error("SyncResize: " .. detail .. ". Возможно, блок не помещается в участке. " ..
            (removed and "Блок удалён." or "Проверь лишний блок рядом с собой."))
    end
    call(endpoint, "SyncColor", {{Part = part, Color = item.color, UnionColoring = false}})
    call(endpoint, "SyncMaterial", {{Part = part, Material = item.material, Transparency = item.transparency, Reflectance = item.reflectance}})
    call(endpoint, "SyncCollision", {{Part = part, CanCollide = item.collide}})
    call(endpoint, "SyncAnchor", {{Part = part, Anchored = true}})
    local failedTextures = 0
    for _, d in ipairs(item.decals) do
        local ok = pcall(function()
            call(endpoint, "CreateTextures", {{Part = part, Face = d.face, TextureType = d.kind}})
            local change = {Part = part, Face = d.face, TextureType = d.kind, Texture = d.texture, Transparency = d.transparency}
            if d.kind == "Texture" then change.StudsPerTileU, change.StudsPerTileV = d.u, d.v end
            call(endpoint, "SyncTexture", {change})
        end)
        if not ok then failedTextures += 1 end
    end
    return failedTextures
end

local debugPanel
local function showLog()
    if not active then return end
    if debugPanel then debugPanel:Destroy(); debugPanel = nil; return end
    debugPanel = create("Frame", {
        Size = UDim2.fromOffset(560, 300), Position = UDim2.new(0.5, 0, 0.5, 0),
        AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = Color3.fromRGB(12, 13, 19),
        BorderSizePixel = 0, ZIndex = 20,
    }, gui)
    rounded(debugPanel, 12)
    create("UIStroke", { Color = Color3.fromRGB(90, 97, 115) }, debugPanel)
    local header = text(debugPanel, "DEBUG LOG", UDim2.fromOffset(16, 8), UDim2.new(1, -80, 0, 30), 13, Color3.fromRGB(226, 230, 240))
    header.ZIndex = 21
    local closeLog = button("X", UDim2.new(1, -44, 0, 10), UDim2.fromOffset(30, 26), Color3.fromRGB(64, 50, 58))
    closeLog.ZIndex = 21
    closeLog.Parent = debugPanel
    connect(closeLog.Activated, function() if debugPanel then debugPanel:Destroy(); debugPanel = nil end end)
    local body = text(debugPanel, #logLines == 0 and "(пока пусто)" or table.concat(logLines, "\n"),
        UDim2.fromOffset(16, 46), UDim2.new(1, -32, 0, 0), 11, Color3.fromRGB(190, 196, 210))
    body.TextWrapped = true
    body.AutomaticSize = Enum.AutomaticSize.Y
    body.TextYAlignment = Enum.TextYAlignment.Top
    body.ZIndex = 21
end
connect(logButton.Activated, showLog)
connect(copyLogButton.Activated, function()
    if #logLines == 0 then setStatus("Лог пуст."); return end
    local value = table.concat(logLines, "\n")
    if setclipboard then pcall(setclipboard, value) end
    setStatus("Лог скопирован в буфер и выведен в консоль (F9).")
end)
-- Deletes only parts that belong to the local plot, leaving Town's own plot
-- furniture (ground, fences) untouched.
local function isOwnPlotPart(part, destination)
    return part:IsDescendantOf(destination) and isPlotPart(part)
end
connect(clearButton.Activated, function()
    if busy then setStatus("Дождись остановки текущего действия."); return end
    local destination, destError = findArea(me.Name)
    if not destination then setStatus("Участок: " .. destError); return end
    local endpoint = findTool()
    if not endpoint then setStatus("Возьми Building Tools в руки."); return end
    local victims = {}
    for _, part in ipairs(destination:GetDescendants()) do
        if part:IsA("BasePart") and isOwnPlotPart(part, destination) then table.insert(victims, part) end
    end
    if #victims == 0 then
        setStatus("Не нашёл блоков своего участка. Возможно, у них другой признак владельца — тогда удаляй вручную.")
        return
    end
    busy, cancel = true, false
    log("CLEAR: блоков к удалению " .. #victims)
    setStatus("Удаляю " .. #victims .. " блоков своего участка…")
    task.spawn(function()
        local removed, failed = 0, 0
        for index, part in ipairs(victims) do
            if cancel or not active then break end
            if part.Parent then
                if removeCreated(endpoint, part) then removed += 1 else failed += 1 end
            end
            if active and index % 10 == 0 then
                setStatus(string.format("Удалено: %d / %d", index, #victims))
            end
            task.wait(0.05)
        end
        busy = false
        if not active then return end
        setStatus(string.format("Удалено: %d. Не удалось: %d.", removed, failed))
    end)
end)
connect(testButton.Activated, function()
    if busy then setStatus("Дождись остановки текущего действия."); return end
    local destination, destError = findArea(me.Name)
    if not destination then setStatus("Участок: " .. destError); return end
    local endpoint = findTool()
    if not endpoint then setStatus("TEST: не найден SyncAPI в BTools, которые сейчас в руках."); return end
    local root = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
    if not root then setStatus("TEST: персонаж не найден."); return end
    local stage = CFrame.new(root.Position + Vector3.new(0, 3, 0))
    busy, cancel = true, false
    log("TEST: endpoint=" .. endpoint:GetFullName())
    log(describeEnvironment(destination))
    setStatus("TEST: проверяю, какие типы блоков сервер вообще создаёт…")
    task.spawn(function()
        -- Probes every type the copier can emit, so a refused shape is known
        -- before a long copy starts.
        local working, broken, leftovers = {}, {}, 0
        for _, kind in ipairs({"Normal", "Wedge", "Corner", "Truss", "Cylinder", "Ball"}) do
            if not active or cancel then break end
            local ok, part = pcall(createAtStagingPoint, endpoint, destination, kind, stage, 0)
            if ok and part then
                table.insert(working, kind)
                if not removeCreated(endpoint, part) then leftovers += 1 end
            else
                table.insert(broken, kind)
                log(kind .. ": " .. tostring(part))
            end
            task.wait(0.3)
        end
        busy = false
        if not active then return end
        local summary = "TEST: работают — " .. (#working > 0 and table.concat(working, ", ") or "ничего")
            .. "; не создаются — " .. (#broken > 0 and table.concat(broken, ", ") or "нет")
        if leftovers > 0 then summary ..= ". Не удалилось блоков: " .. leftovers .. ", убери вручную." end
        log(summary)
        setStatus(summary)
    end)
end)
connect(stopButton.Activated, function()
    if busy then cancel = true; setStatus("Остановка после текущего блока…") end
end)
connect(startButton.Activated, function()
    if busy then setStatus("Копирование уже идёт."); return end
    local username = input.Text:match("^%s*(.-)%s*$")
    if username == "" then setStatus("Введи username владельца, не Display Name."); return end
    if string.lower(username) == string.lower(me.Name) then setStatus("Выбери чужой участок, не свой."); return end
    local source, sourceError = findArea(username)
    if not source then setStatus(sourceError); return end
    local destination, destError = findArea(me.Name)
    if not destination then setStatus("Создай свой участок. " .. destError); return end
    local endpoint = findTool()
    if not endpoint then setStatus("Возьми Building Tools в руки и попробуй снова."); return end
    local character = me.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if not root or not humanoid then setStatus("Персонаж не найден."); return end
    local parts, skipped, origin, skipKinds, marked = scanBuild(source)
    if #parts == 0 then setStatus("Нет поддерживаемых блоков; пропущено: " .. skipped); return end
    local startIndex = math.clamp(tonumber(startBox.Text) or 1, 1, math.max(#parts, 1))
    local floor = root.Position - Vector3.new(0, humanoid.HipHeight + root.Size.Y / 2, 0)
    local offset = floor - origin
    local stagingCF = CFrame.new(root.Position + Vector3.new(0, 3, 0))
    busy, cancel = true, false
    fill.Size = UDim2.fromScale(0, 1)
    setStatus(string.format("Копирую блоки %d–%d из %d. Не убирай BTools.", startIndex, #parts, #parts))
    log("COPY: с блока " .. startIndex .. " из " .. #parts .. "; пропущено " .. skipped
        .. "; блоков с признаком владельца в источнике: " .. marked)
    task.spawn(function()
        local done, failedTextures, remappedNow = 0, 0, 0
        local fatal, lastId
        for index = startIndex, #parts do
            local item = parts[index]
            if cancel or not active then break end
            if not endpoint:IsDescendantOf(me.Character or me) or not destination.Parent then
                fatal = "BTools убраны или участок исчез."; break
            end
            local ok, result = pcall(makePart, endpoint, destination, item, CFrame.new(offset) * item.cf, stagingCF)
            if not ok then fatal = tostring(result); break end
            lastId = index
            done += 1; failedTextures += result
            if active then
                fill.Size = UDim2.fromScale(index / #parts, 1)
                setStatus(string.format("Блоков: %d / %d · пропущено: %d", index, #parts, skipped))
            end
            task.wait(DELAY_PER_PART)
        end
        busy = false
        if not active then return end
        if fatal then
            log("Остановка: " .. fatal .. " · последний блок " .. tostring(lastId))
            if active and lastId then startBox.Text = tostring(lastId + 1) end
            setStatus("Остановлено на " .. tostring(lastId or done) .. "/" .. #parts .. ". " .. fatal
                .. " Для продолжения нажми COPY (номер уже вписан).")
        elseif cancel then
            if active and lastId then startBox.Text = tostring(lastId + 1) end
            setStatus("Остановлено на " .. tostring(lastId or 0) .. "/" .. #parts
                .. ". Копия осталась, номер продолжения вписан — нажми COPY снова.")
        else
            setStatus(string.format("Готово: %d блоков. Пропущено: %d; ошибок текстур: %d.", done, skipped, failedTextures))
        end
    end)
end)
local function destroy()
    if not active then return end
    active, cancel = false, true
    for _, c in ipairs(connections) do c:Disconnect() end
    gui:Destroy()
    if env.PsyPlotCopier and env.PsyPlotCopier.Destroy == destroy then env.PsyPlotCopier = nil end
end
connect(close.Activated, destroy)
env.PsyPlotCopier = {Destroy = destroy}
