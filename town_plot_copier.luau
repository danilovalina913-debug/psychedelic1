-- Psychedelic Studio | Town Plot Copier (experimental)
-- Original implementation using the F3X SyncAPI interface. No external loaders.
-- Creates supported parts only on your own plot. It does not bypass F3X permissions.

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local me = Players.LocalPlayer
local env = (getgenv and getgenv()) or _G
if env.PsyPlotCopier and env.PsyPlotCopier.Destroy then
    pcall(env.PsyPlotCopier.Destroy)
end

local active = true
local busy = false
local cancel = false
local connections = {}
local MAX_PARTS = 500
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
    Size = UDim2.fromOffset(440, 330), Position = UDim2.fromScale(0.5, 0.5),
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
local hint = text(window, "Встань в центре своего участка, куда поставить копию.\nСоздай участок и возьми BTools в руки.", UDim2.fromOffset(20, 143), UDim2.new(1, -40, 0, 40), 11, Color3.fromRGB(158, 165, 181))
hint.TextWrapped = true
hint.TextYAlignment = Enum.TextYAlignment.Top
local startButton = button("COPY TO MY PLOT", UDim2.fromOffset(20, 194), UDim2.new(0.65, -24, 0, 38), Color3.fromRGB(86, 138, 109))
local stopButton = button("STOP", UDim2.new(0.65, 8, 0, 194), UDim2.new(0.35, -28, 0, 38), Color3.fromRGB(64, 50, 58))
local bar = create("Frame", {Position = UDim2.fromOffset(20, 244), Size = UDim2.new(1, -40, 0, 5), BackgroundColor3 = Color3.fromRGB(40, 43, 54), BorderSizePixel = 0}, window)
rounded(bar, 3)
local fill = create("Frame", {Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.fromRGB(118, 211, 151), BorderSizePixel = 0}, bar)
rounded(fill, 3)
local status = text(window, "Готово. Копируй постройки с разрешения автора.", UDim2.fromOffset(20, 256), UDim2.new(1, -40, 0, 49), 11, Color3.fromRGB(170, 177, 191))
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
local function findTool()
    local char = me.Character
    local tool = char and char:FindFirstChild("Building Tools")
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
local function snapshot(build)
    local parts, skipped, mins, maxs = {}, 0, nil, nil
    for _, part in ipairs(build:GetDescendants()) do
        if part:IsA("BasePart") then
            local kind = partKind(part)
            if not kind or part:FindFirstChildOfClass("SpecialMesh") then
                skipped += 1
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
                    collide = part.CanCollide, decals = decals})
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
    if not mins then return parts, skipped, nil end
    return parts, skipped, Vector3.new((mins.X + maxs.X)/2, mins.Y, (mins.Z + maxs.Z)/2)
end
local function call(endpoint, action, ...)
    local ok, result = pcall(endpoint.InvokeServer, endpoint, action, ...)
    if not ok then error("F3X " .. action .. ": " .. tostring(result)) end
    return result
end
local function makePart(endpoint, parent, item, targetCF)
    local part = call(endpoint, "CreatePart", item.kind, targetCF, parent)
    if typeof(part) ~= "Instance" or not part:IsA("BasePart") or not part:IsDescendantOf(parent) then
        error("Сервер не создал блок. Проверь BTools, разрешения и границы участка.")
    end
    call(endpoint, "SyncResize", {{Part = part, CFrame = targetCF, Size = item.size}})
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
    local parts, skipped, origin = snapshot(source)
    if #parts == 0 then setStatus("Нет поддерживаемых блоков; пропущено: " .. skipped); return end
    if #parts > MAX_PARTS then setStatus("Слишком много блоков: " .. #parts .. ". Лимит этой версии: " .. MAX_PARTS); return end
    local floor = root.Position - Vector3.new(0, humanoid.HipHeight + root.Size.Y / 2, 0)
    local offset = floor - origin
    busy, cancel = true, false
    fill.Size = UDim2.fromScale(0, 1)
    setStatus("Копирую " .. #parts .. " блоков. Не убирай BTools из рук.")
    task.spawn(function()
        local done, failedTextures = 0, 0
        local fatal
        for _, item in ipairs(parts) do
            if cancel or not active then break end
            if not endpoint:IsDescendantOf(me.Character or me) or not destination.Parent then
                fatal = "BTools убраны или участок исчез."; break
            end
            local ok, result = pcall(makePart, endpoint, destination, item, CFrame.new(offset) * item.cf)
            if not ok then fatal = tostring(result); break end
            done += 1; failedTextures += result
            if active then
                fill.Size = UDim2.fromScale(done / #parts, 1)
                setStatus(string.format("Блоков: %d / %d · пропущено: %d", done, #parts, skipped))
            end
            task.wait(DELAY_PER_PART)
        end
        busy = false
        if not active then return end
        if fatal then
            setStatus("Остановлено на " .. done .. "/" .. #parts .. ". " .. fatal .. " Частичная постройка осталась на участке.")
        elseif cancel then
            setStatus("Остановлено: " .. done .. "/" .. #parts .. ". Уже созданные блоки остались на участке.")
        else
            setStatus(string.format("Готово: %d блоков. Пропущено: %d; ошибок текстур: %d. Проверь копию.", done, skipped, failedTextures))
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
