-- Client Luau source. Requires an existing Roblox client execution context.
-- Uses standard Roblox APIs and standard Player characters only.
-- No game-specific weapon, NPC, or server integration is assumed.

local Settings = {
    Chams = true,
    Aim = false,
    TeamCheck = true,
    VisibilityCheck = true,
    RadiusPixels = 120,
    MaxDistanceStuds = 1200,
    SmoothnessPercent = 35,
    AimKey = Enum.UserInputType.MouseButton2,
    StickyTarget = true,
    MobileLockButton = false,
    Tracer = false,
    FovColor = Color3.fromRGB(235, 115, 145),
    TracerColor = Color3.fromRGB(255, 255, 255),
    ChamsColor = Color3.fromRGB(65, 220, 255),
    FillTransparency = 0.55,
    OutlineTransparency = 0.1,
    LootEnabled = false,
    LootColor = Color3.fromRGB(80, 230, 110),
    LootMaxDistance = 300,
    LootMinValue = 0,
    LootKey = false,
    PlayersEnabled = false,
    PlayersKey = false,
    PlayerBox = true,
    PlayerCornerBox = false,
    PlayerBoxFill = false,
    PlayerName = true,
    PlayerHealthBar = true,
    PlayerDistance = true,
    PlayerWeapon = true,
    PlayerInventoryWorth = true,
    PlayerBoxColor = Color3.fromRGB(255, 255, 255),
    PlayerNameColor = Color3.fromRGB(255, 255, 255),
    PlayerDistanceColor = Color3.fromRGB(200, 200, 200),
    PlayerWeaponColor = Color3.fromRGB(200, 200, 200),
    PlayerWorthColor = Color3.fromRGB(110, 230, 110),
    PlayerFillTransparency = 0.85,
}
local Interface = {
    Watermark = false, Keybinds = false, ToggleButton = false, ShowRadius = true,
    Scale = 0.95, Font = "Inter", MenuKey = Enum.KeyCode.RightShift,
}
-- NEED: real item Instances and values for game-specific loot and price filtering.
-- nil selects automatic dropped-Tool discovery; an explicit array replaces it.
-- Explicit record format: { Object = aBasePartOrModel, Value = aNumberOrNil }.
local InitialLootEntries = nil

for _, key in ipairs({ "Chams", "Aim", "TeamCheck", "VisibilityCheck", "StickyTarget", "MobileLockButton", "Tracer", "LootEnabled" }) do
    assert(type(Settings[key]) == "boolean", key .. " must be a boolean")
end
for _, key in ipairs({ "PlayersEnabled", "PlayerBox", "PlayerCornerBox", "PlayerBoxFill", "PlayerName",
    "PlayerHealthBar", "PlayerDistance", "PlayerWeapon", "PlayerInventoryWorth" }) do
    assert(type(Settings[key]) == "boolean", key .. " must be a boolean")
end
assert(not (Settings.PlayerBox and Settings.PlayerCornerBox), "Choose a full box or corner box")
for _, key in ipairs({ "PlayerBoxColor", "PlayerNameColor", "PlayerDistanceColor", "PlayerWeaponColor", "PlayerWorthColor" }) do
    assert(typeof(Settings[key]) == "Color3", key .. " must be a Color3")
end
for key, maximum in pairs({
    RadiusPixels = 1000,
    MaxDistanceStuds = 10000,
    LootMaxDistance = 10000,
}) do
    local value = Settings[key]
    assert(type(value) == "number" and value == value and value > 0
        and value <= maximum, key .. " is outside its supported range")
end
assert(typeof(Settings.ChamsColor) == "Color3", "ChamsColor must be a Color3")
assert(typeof(Settings.FovColor) == "Color3" and typeof(Settings.TracerColor) == "Color3", "Overlay colors must be Color3 values")
assert(typeof(Settings.LootColor) == "Color3", "LootColor must be a Color3")
assert(type(Settings.LootMinValue) == "number" and Settings.LootMinValue >= 0
    and Settings.LootMinValue <= 1e12, "LootMinValue must be between zero and 1e12")
assert(type(Settings.SmoothnessPercent) == "number" and Settings.SmoothnessPercent >= 0
    and Settings.SmoothnessPercent <= 100, "SmoothnessPercent must be between zero and 100")
local reservedKeys = { [Enum.KeyCode.C] = true, [Enum.KeyCode.F] = true,
    [Enum.KeyCode.End] = true, [Enum.KeyCode.Escape] = true,
    [Enum.KeyCode.Tab] = true, [Enum.KeyCode.Unknown] = true }
local function validMenuKey(key)
    return typeof(key) == "EnumItem" and key.EnumType == Enum.KeyCode and not reservedKeys[key]
        and key ~= Enum.KeyCode.LeftShift and key ~= Enum.KeyCode.Backspace
end
assert(validMenuKey(Interface.MenuKey), "MenuKey must be an unreserved keyboard key")
local function validAimKey(key)
    if typeof(key) ~= "EnumItem" then return false end
    if key.EnumType == Enum.UserInputType then
        return key == Enum.UserInputType.MouseButton1 or key == Enum.UserInputType.MouseButton2
    end
    return key.EnumType == Enum.KeyCode and not reservedKeys[key] and key ~= Interface.MenuKey
end
assert(validAimKey(Settings.AimKey), "AimKey must be a mouse button or an unreserved keyboard key")
assert(Settings.LootKey == false or (validAimKey(Settings.LootKey) and Settings.LootKey ~= Settings.AimKey),
    "LootKey must be false or an unreserved key different from AimKey")
assert(Settings.PlayersKey == false or (validAimKey(Settings.PlayersKey) and Settings.PlayersKey ~= Settings.AimKey
    and Settings.PlayersKey ~= Settings.LootKey), "PlayersKey must be false or a distinct unreserved key")
local function keyLabel(key)
    if key == false then return "None" end
    if key == Enum.UserInputType.MouseButton1 then return "MB1" end
    if key == Enum.UserInputType.MouseButton2 then return "MB2" end
    return ({ RightShift = "RShift", RightControl = "RCtrl", LeftControl = "LCtrl",
        RightAlt = "RAlt", LeftAlt = "LAlt" })[key.Name] or key.Name
end
local function matchesKey(input, key)
    return key ~= false and (input.UserInputType == key or
        (input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == key))
end
local function matchesAimKey(input)
    return matchesKey(input, Settings.AimKey)
end
local function aimKeyLabel()
    return keyLabel(Settings.AimKey)
end
for _, key in ipairs({ "FillTransparency", "OutlineTransparency", "PlayerFillTransparency" }) do
    local value = Settings[key]
    assert(type(value) == "number" and value == value and value >= 0 and value <= 1,
        key .. " must be between zero and one")
end
for _, key in ipairs({ "Watermark", "Keybinds", "ToggleButton", "ShowRadius" }) do
    assert(type(Interface[key]) == "boolean", key .. " must be a boolean")
end
assert(type(Interface.Scale) == "number" and Interface.Scale >= 0.65 and Interface.Scale <= 1.25,
    "Interface scale must be between 0.65 and 1.25")
-- Inter's published Roblox font family: https://devforum.roblox.com/t/2164977
local fontFamilies = {
    Inter = "rbxassetid://12187365364",
    Gotham = Font.fromEnum(Enum.Font.Gotham).Family,
    Roboto = Font.fromEnum(Enum.Font.Roboto).Family,
    ["Source Sans"] = Font.fromEnum(Enum.Font.SourceSans).Family,
}
assert(type(Interface.Font) == "string" and fontFamilies[Interface.Font], "Choose a supported menu font")
local fontCache, fontTargets = {}, setmetatable({}, { __mode = "k" })
local function setTextFont(object, bold)
    local pair = fontCache[Interface.Font]
    if not pair then
        pair = {
            Regular = Font.new(fontFamilies[Interface.Font], Enum.FontWeight.Regular, Enum.FontStyle.Normal),
            Bold = Font.new(fontFamilies[Interface.Font], Enum.FontWeight.Bold, Enum.FontStyle.Normal),
        }
        fontCache[Interface.Font] = pair
    end
    object.FontFace = bold and pair.Bold or pair.Regular
    fontTargets[object] = bold == true
end
local appliedFont
local function refreshFonts()
    if appliedFont == Interface.Font then return end
    for object, bold in pairs(fontTargets) do if object.Parent then setTextFont(object, bold) end end
    appliedFont = Interface.Font
end
local defaults, interfaceDefaults = table.clone(Settings), table.clone(Interface)

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Input = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local GuiService = game:GetService("GuiService")
assert(RunService:IsClient(), "This script requires a Roblox client context")
local localPlayer = assert(Players.LocalPlayer, "LocalPlayer is unavailable")
local playerGui = assert(localPlayer:WaitForChild("PlayerGui", 10), "PlayerGui timed out")

local guiName = "ClientVisualsAim_v1"
local ownerTag = "client_visuals_aim_v1"
local previous = playerGui:FindFirstChild(guiName)
if previous then
    assert(previous:GetAttribute("Owner") == ownerTag, "An unrelated GUI uses the same name")
    local stopEvent = previous:FindFirstChild("Stop")
    assert(stopEvent and stopEvent:IsA("BindableEvent"), "Previous instance cannot be stopped")
    stopEvent:Fire()
    local deadline = os.clock() + 2
    while previous.Parent and os.clock() < deadline do task.wait() end
    assert(previous.Parent == nil, "Previous instance has not finished stopping")
end

local gui, highlightsFolder, lootFolder, playerEspLayer
local connections, highlights = {}, {}
local lootHighlights, lootEntries = {}, nil
local lootStatus, onLootChanged = "Off / auto Tools", nil
local playerViews, inventoryWorth = {}, {}
local playerEspStatus, onPlayerEspChanged = "Off", nil
local running, bound, holding = true, false, false
local mobileLocked, lockedPlayer, lockedCharacter = false, nil, nil
local function releaseAim()
    holding, mobileLocked, lockedPlayer, lockedCharacter = false, false, nil, nil
end
local previousSelection, capturedSelection
local clearProfiles
local bindingName = guiName .. "_" .. tostring(os.clock())

local function connect(signal, callback)
    local connection = signal:Connect(function(...)
        if running then return callback(...) end
    end)
    table.insert(connections, connection)
    return connection
end

local function stop(alreadyDestroying)
    if not running then return end
    running = false
    releaseAim()
    if gui and GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(gui) then
        GuiService.SelectedObject = previousSelection and previousSelection.Parent and previousSelection or nil
    end
    if bound then
        RunService:UnbindFromRenderStep(bindingName)
        bound = false
    end
    for _, connection in ipairs(connections) do connection:Disconnect() end
    table.clear(connections)
    if highlightsFolder then highlightsFolder:Destroy() end
    table.clear(highlights)
    if lootFolder then lootFolder:Destroy() end
    table.clear(lootHighlights)
    lootEntries, onLootChanged = nil, nil
    for _, view in pairs(playerViews) do view.Root:Destroy() end
    table.clear(playerViews); table.clear(inventoryWorth)
    onPlayerEspChanged = nil
    if clearProfiles then clearProfiles(); clearProfiles = nil end
    table.clear(fontTargets); table.clear(fontCache)
    if gui and not alreadyDestroying then gui:Destroy() end
end

local function characterParts(player)
    local character = player.Character
    if not character or not character:IsDescendantOf(Workspace) then return nil end
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if not humanoid or humanoid.Health <= 0 then return nil end
    local part = character:FindFirstChild("Head")
    if not part or not part:IsA("BasePart") then
        part = character:FindFirstChild("HumanoidRootPart")
    end
    if not part or not part:IsA("BasePart") then return nil end
    return character, part
end

local function eligible(player)
    if player == localPlayer or player.Parent ~= Players then return false end
    if Settings.TeamCheck and not player.Neutral and not localPlayer.Neutral
        and player.Team ~= nil and player.Team == localPlayer.Team then
        return false
    end
    return true
end

local function finiteNumber(value)
    return type(value) == "number" and value == value and math.abs(value) < math.huge
end
local boxEdges = { {1,2}, {1,3}, {1,5}, {2,4}, {2,6}, {3,4}, {3,7}, {4,8}, {5,6}, {5,7}, {6,8}, {7,8} }
local function projectedBounds(character, camera)
    local bounds, size = character:GetBoundingBox()
    if not finiteNumber(size.X) or not finiteNumber(size.Y) or not finiteNumber(size.Z)
        or size.X <= 0 or size.Y <= 0 or size.Z <= 0 or not finiteNumber(camera.NearPlaneZ) then return nil end
    local near = math.max(0.01, math.abs(camera.NearPlaneZ))
    local points, depths = {}, {}
    local minX, minY, maxX, maxY = math.huge, math.huge, -math.huge, -math.huge
    local function include(projected)
        if finiteNumber(projected.X) and finiteNumber(projected.Y) then
            minX, minY = math.min(minX, projected.X), math.min(minY, projected.Y)
            maxX, maxY = math.max(maxX, projected.X), math.max(maxY, projected.Y)
        end
    end
    for x = -1, 1, 2 do for y = -1, 1, 2 do for z = -1, 1, 2 do
        local point = bounds:PointToWorldSpace(Vector3.new(size.X * x * 0.5, size.Y * y * 0.5, size.Z * z * 0.5))
        local projected = camera:WorldToViewportPoint(point)
        if not finiteNumber(projected.Z) then return nil end
        table.insert(points, point); table.insert(depths, projected.Z)
        if projected.Z >= near then include(projected) end
    end end end
    for _, edge in ipairs(boxEdges) do
        local a, b = edge[1], edge[2]
        if (depths[a] >= near) ~= (depths[b] >= near) then
            local fraction = (near - depths[a]) / (depths[b] - depths[a])
            include(camera:WorldToViewportPoint(points[a]:Lerp(points[b], fraction)))
        end
    end
    local viewport = camera.ViewportSize
    if minX == math.huge or maxX <= 0 or maxY <= 0 or minX >= viewport.X or minY >= viewport.Y then return nil end
    minX, minY = math.max(0, minX), math.max(0, minY)
    maxX, maxY = math.min(viewport.X, maxX), math.min(viewport.Y, maxY)
    if maxX - minX < 1 or maxY - minY < 1 then return nil end
    return minX, minY, maxX - minX, maxY - minY
end

local function overlayObject(class, parent, name)
    local object = Instance.new(class)
    object.Name, object.Parent = name, parent
    if class == "Frame" or class == "TextLabel" then
        object.BackgroundTransparency, object.BorderSizePixel = 1, 0
        object.Active = false
    end
    return object
end
local function makePlayerView(player)
    local root = overlayObject("Frame", playerEspLayer, "PlayerEsp_" .. player.UserId)
    local fill = overlayObject("Frame", root, "Fill")
    fill.Size = UDim2.new(1, 0, 1, 0)
    local box = overlayObject("Frame", root, "Box")
    box.Size = UDim2.new(1, 0, 1, 0)
    local outline = overlayObject("UIStroke", box, "Outline")
    outline.Thickness = 1
    local corners = overlayObject("Frame", root, "Corners")
    corners.Size = UDim2.new(1, 0, 1, 0)
    local lines = {}
    for index = 1, 8 do
        lines[index] = overlayObject("Frame", corners, "Line" .. index)
        lines[index].BackgroundTransparency = 0
    end
    local health = overlayObject("Frame", root, "HealthBar")
    health.Position, health.Size = UDim2.fromOffset(-6, 0), UDim2.new(0, 3, 1, 0)
    health.BackgroundColor3, health.BackgroundTransparency = Color3.fromRGB(0, 0, 0), 0.2
    local healthFill = overlayObject("Frame", health, "HealthFill")
    healthFill.AnchorPoint, healthFill.Position = Vector2.new(0, 1), UDim2.new(0, 0, 1, 0)
    healthFill.BackgroundTransparency = 0
    local view = { Root = root, Fill = fill, Box = box, Outline = outline, Corners = corners,
        Lines = lines, Health = health, HealthFill = healthFill }
    for _, name in ipairs({ "Name", "Distance", "Weapon", "Worth" }) do
        local label = overlayObject("TextLabel", root, name)
        label.AnchorPoint, label.TextXAlignment = Vector2.new(0.5, 0), Enum.TextXAlignment.Center
        label.Font, label.TextSize, label.RichText = Enum.Font.Gotham, 12, false
        setTextFont(label, false)
        label.TextStrokeColor3, label.TextStrokeTransparency = Color3.fromRGB(0, 0, 0), 0.25
        view[name] = label
    end
    return view
end
local function destroyPlayerView(player)
    if playerViews[player] then playerViews[player].Root:Destroy(); playerViews[player] = nil end
end

-- NEED: an authentic complete inventory valuation; visible equipped Tools do not establish total worth.
local function setInventoryWorth(player, value)
    assert(running, "Cannot configure inventory worth after stopping")
    assert(typeof(player) == "Instance" and player:IsA("Player") and player.Parent == Players,
        "Inventory worth requires a current Player Instance")
    assert(value == nil or (finiteNumber(value) and value >= 0 and value <= 1e12),
        "Inventory worth must be a finite nonnegative number or nil")
    inventoryWorth[player] = value ~= nil and { Value = value, Character = player.Character } or nil
    if onPlayerEspChanged then onPlayerEspChanged() end
end

local function refreshPlayerEsp(camera)
    if not playerEspLayer then return end
    for player, record in pairs(inventoryWorth) do
        if player.Parent ~= Players or player.Character ~= record.Character then inventoryWorth[player] = nil end
    end
    local wanted, candidates, shown, considered = {}, {}, 0, 0
    if Settings.PlayersEnabled and camera then
        for _, player in ipairs(Players:GetPlayers()) do
            if eligible(player) then
                local character, part = characterParts(player)
                if character then
                    local distance = (part.Position - camera.CFrame.Position).Magnitude
                    if distance <= Settings.MaxDistanceStuds then
                        table.insert(candidates, { Player = player, Character = character, Distance = distance })
                    end
                end
            end
        end
        table.sort(candidates, function(a, b) return a.Distance < b.Distance or (a.Distance == b.Distance and a.Player.UserId < b.Player.UserId) end)
        for index = 1, math.min(#candidates, 256) do
            if shown == 128 then break end
            considered = considered + 1
            local entry = candidates[index]
            local player, character = entry.Player, entry.Character
            local x, y, w, h = projectedBounds(character, camera)
            if x then
                shown, wanted[player] = shown + 1, true
                local view = playerViews[player]
                if not view then view = makePlayerView(player); playerViews[player] = view end
                view.Root.Position, view.Root.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
                view.Box.Visible, view.Corners.Visible, view.Fill.Visible = Settings.PlayerBox, Settings.PlayerCornerBox, Settings.PlayerBoxFill
                view.Outline.Color = Settings.PlayerBoxColor
                view.Fill.BackgroundColor3, view.Fill.BackgroundTransparency = Settings.PlayerBoxColor, Settings.PlayerFillTransparency
                local length = math.max(1, math.min(w, h) * 0.22)
                for corner = 0, 3 do
                    local right, bottom = corner % 2 == 1, corner >= 2
                    local horizontal, vertical = view.Lines[corner * 2 + 1], view.Lines[corner * 2 + 2]
                    horizontal.Position = UDim2.fromOffset(right and w - length or 0, bottom and h - 1 or 0)
                    horizontal.Size = UDim2.fromOffset(length, 1)
                    vertical.Position = UDim2.fromOffset(right and w - 1 or 0, bottom and h - length or 0)
                    vertical.Size = UDim2.fromOffset(1, length)
                    horizontal.BackgroundColor3, vertical.BackgroundColor3 = Settings.PlayerBoxColor, Settings.PlayerBoxColor
                end
                local humanoid = character:FindFirstChildOfClass("Humanoid")
                local health, maximum = humanoid.Health, humanoid.MaxHealth
                local validHealth = finiteNumber(health) and finiteNumber(maximum) and maximum > 0
                local barX = x >= 6 and -6 or (x + w + 6 <= camera.ViewportSize.X and w + 3 or 1)
                view.Health.Position = UDim2.fromOffset(barX, 0)
                view.Health.Visible = Settings.PlayerHealthBar and validHealth
                if validHealth then
                    local ratio = math.clamp(health / maximum, 0, 1)
                    view.HealthFill.Size = UDim2.new(1, 0, ratio, 0)
                    view.HealthFill.BackgroundColor3 = Color3.fromRGB(math.floor(255 * (1 - ratio)), math.floor(220 * ratio), 75)
                end
                local viewport = camera.ViewportSize
                local labelWidth = math.min(viewport.X, math.max(w, 240))
                local center = math.clamp(x + w * 0.5, labelWidth * 0.5, math.max(labelWidth * 0.5, viewport.X - labelWidth * 0.5)) - x
                view.Name.Visible, view.Name.Text, view.Name.TextColor3 = Settings.PlayerName, player.Name, Settings.PlayerNameColor
                view.Name.Position, view.Name.Size = UDim2.fromOffset(center, math.max(-16, -y)), UDim2.fromOffset(labelWidth, 16)
                local tool = character:FindFirstChildOfClass("Tool")
                local worth = inventoryWorth[player]
                local value = worth and worth.Character == character and worth.Value or nil
                local labels = {
                    { view.Distance, Settings.PlayerDistance, string.format("%.0f studs", entry.Distance), Settings.PlayerDistanceColor },
                    { view.Weapon, Settings.PlayerWeapon, tool and "Weapon: " .. tool.Name or "Weapon: N/A", Settings.PlayerWeaponColor },
                    { view.Worth, Settings.PlayerInventoryWorth, value ~= nil and string.format("Worth: %.0f", value) or "Worth: N/A", Settings.PlayerWorthColor },
                }
                local rows = 0
                for _, item in ipairs(labels) do if item[2] then rows = rows + 1 end end
                local labelY = math.min(h + 2, math.max(0, viewport.Y - y - rows * 14))
                for _, item in ipairs(labels) do
                    local label = item[1]
                    label.Visible, label.Text, label.TextColor3 = item[2], item[3], item[4]
                    label.Position, label.Size = UDim2.fromOffset(center, labelY), UDim2.fromOffset(labelWidth, 14)
                    if item[2] then labelY = labelY + 14 end
                end
            end
        end
    end
    for player in pairs(playerViews) do if not wanted[player] then destroyPlayerView(player) end end
    playerEspStatus = not Settings.PlayersEnabled and "Off" or not camera and "Waiting for camera" or "Visible players: " .. shown
    if considered < #candidates then playerEspStatus = playerEspStatus .. " (capped)" end
end

local function removeHighlight(player)
    local highlight = highlights[player]
    if highlight then highlight:Destroy(); highlights[player] = nil end
end

local function refreshHighlights()
    local camera = Workspace.CurrentCamera
    for player in pairs(highlights) do
        if player.Parent ~= Players then removeHighlight(player) end
    end
    for _, player in ipairs(Players:GetPlayers()) do
        local character, part = characterParts(player)
        local show = Settings.Chams and eligible(player) and camera and character
            and (part.Position - camera.CFrame.Position).Magnitude <= Settings.MaxDistanceStuds
        if show then
            local highlight = highlights[player]
            if not highlight or highlight.Parent == nil then
                highlight = Instance.new("Highlight")
                highlight.Name = "Player_" .. tostring(player.UserId)
                highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
                highlight.Parent = highlightsFolder
                highlights[player] = highlight
            end
            highlight.Adornee = character
            highlight.FillColor = Settings.ChamsColor
            highlight.FillTransparency = Settings.FillTransparency
            highlight.OutlineTransparency = Settings.OutlineTransparency
        else
            removeHighlight(player)
        end
    end
end

local function setLootEntries(entries)
    assert(running, "Cannot configure loot after stopping")
    local snapshot
    if entries ~= nil then
        assert(type(entries) == "table" and getmetatable(entries) == nil, "Loot entries must be a plain array or nil")
        local count, maximum = 0, 0
        for key in pairs(entries) do
            assert(type(key) == "number" and key >= 1 and key <= 1000 and key % 1 == 0, "Invalid loot array index")
            count, maximum = count + 1, math.max(maximum, key)
        end
        assert(count == maximum, "Loot entries must form a dense array")
        local seen = {}
        snapshot = {}
        for index = 1, count do
            local entry = entries[index]
            assert(type(entry) == "table" and getmetatable(entry) == nil, "Loot records must be plain tables")
            for key in pairs(entry) do assert(key == "Object" or key == "Value", "Unknown loot record field") end
            local object, value = entry.Object, entry.Value
            assert(typeof(object) == "Instance" and (object:IsA("BasePart") or object:IsA("Model")), "Loot Object must be a BasePart or Model")
            assert(value == nil or (type(value) == "number" and value >= 0 and value <= 1e12), "Loot Value must be a finite nonnegative number or nil")
            assert(not seen[object], "Duplicate loot Object")
            seen[object] = true
            snapshot[index] = { Object = object, Value = value }
        end
    end
    lootEntries = snapshot
    if onLootChanged then onLootChanged() end
end

local function refreshLoot()
    if not lootFolder then return end
    local camera, candidates, scanCapped = Workspace.CurrentCamera, {}, false
    if Settings.LootEnabled and camera then
        local entries = lootEntries
        if entries == nil then
            entries = {}
            local children = Workspace:GetChildren()
            scanCapped = #children > 4096
            for index = 1, math.min(#children, 4096) do
                local tool = children[index]
                if tool:IsA("Tool") and tool.Parent == Workspace then
                    local handle = tool:FindFirstChild("Handle")
                    if handle and handle:IsA("BasePart") then
                        table.insert(entries, { Object = handle }) -- Value is unknown, not zero.
                        if #entries == 1000 then scanCapped = true; break end
                    end
                end
            end
        end
        for index, entry in ipairs(entries) do
            local object, value = entry.Object, entry.Value
            local valueMatches = value == nil and Settings.LootMinValue == 0
                or value ~= nil and value >= Settings.LootMinValue
            if valueMatches and object:IsDescendantOf(Workspace) then
                local position
                if object:IsA("BasePart") then position = object.Position
                elseif object:FindFirstChildWhichIsA("BasePart", true) then position = object:GetPivot().Position end
                if position then
                    local distance = (position - camera.CFrame.Position).Magnitude
                    if distance <= Settings.LootMaxDistance then
                        table.insert(candidates, { Object = object, Distance = distance, Order = index })
                    end
                end
            end
        end
    end
    table.sort(candidates, function(a, b)
        return a.Distance < b.Distance or (a.Distance == b.Distance and a.Order < b.Order)
    end)
    local playerCount = 0
    for _ in pairs(highlights) do playerCount = playerCount + 1 end
    local limit = math.max(0, math.min(128, 200 - playerCount))
    local wanted, shown = {}, math.min(#candidates, limit)
    for index = 1, shown do wanted[candidates[index].Object] = true end
    for object, highlight in pairs(lootHighlights) do
        if not wanted[object] then highlight:Destroy(); lootHighlights[object] = nil end
    end
    for index = 1, shown do
        local object = candidates[index].Object
        local highlight = lootHighlights[object]
        if not highlight or highlight.Parent == nil then
            highlight = Instance.new("Highlight")
            highlight.Name, highlight.Adornee = "Loot", object
            highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
            highlight.FillTransparency, highlight.OutlineTransparency = 0.6, 0.1
            highlight.Parent, lootHighlights[object] = lootFolder, highlight
        end
        highlight.FillColor, highlight.OutlineColor = Settings.LootColor, Settings.LootColor
    end
    if not Settings.LootEnabled then lootStatus = "Off / " .. (lootEntries and "explicit source" or "auto Tools")
    elseif not camera then lootStatus = "Waiting for camera"
    elseif lootEntries == nil and Settings.LootMinValue > 0 then lootStatus = "Unknown Tool prices excluded"
    elseif lootEntries == nil then lootStatus = "Tools: " .. shown .. " / prices unknown"
    else lootStatus = "Visible: " .. shown .. " / eligible: " .. #candidates end
    if scanCapped or #candidates > shown then lootStatus = lootStatus .. " (capped)" end
end
if InitialLootEntries ~= nil then setLootEntries(InitialLootEntries) end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.IgnoreWater = true

local function findTarget(camera)
    local ownCharacter = characterParts(localPlayer)
    if not ownCharacter then return nil end
    rayParams.FilterDescendantsInstances = { ownCharacter, camera }
    local center = camera.ViewportSize * 0.5
    local bestDistance = Settings.RadiusPixels
    local bestPart, bestPlayer, bestCharacter
    for _, player in ipairs(Players:GetPlayers()) do
        if eligible(player) then
            local character, part = characterParts(player)
            if character then
                local direction = part.Position - camera.CFrame.Position
                local distance = direction.Magnitude
                if distance > 0.001 and distance <= Settings.MaxDistanceStuds then
                    local projected, onScreen = camera:WorldToViewportPoint(part.Position)
                    if onScreen and projected.Z > 0 then
                        local pixels = (Vector2.new(projected.X, projected.Y) - center).Magnitude
                        if pixels <= bestDistance then
                            local hit
                            if Settings.VisibilityCheck then
                                hit = Workspace:Raycast(camera.CFrame.Position, direction, rayParams)
                            end
                            if not hit or hit.Instance:IsDescendantOf(character) then
                                bestDistance, bestPart, bestPlayer, bestCharacter = pixels, part, player, character
                            end
                        end
                    end
                end
            end
        end
    end
    return bestPart, bestPlayer, bestCharacter
end

local function aimTarget(camera)
    if not characterParts(localPlayer) then lockedPlayer, lockedCharacter = nil, nil; return nil end
    if Settings.StickyTarget and lockedPlayer then
        local character, part = characterParts(lockedPlayer)
        if lockedPlayer.Parent == Players and eligible(lockedPlayer) and character == lockedCharacter and part then
            local direction = part.Position - camera.CFrame.Position
            if direction.Magnitude > 0.001 and direction.Magnitude <= Settings.MaxDistanceStuds then
                local projected, onScreen = camera:WorldToViewportPoint(part.Position)
                if not onScreen or projected.Z <= 0 then return nil end
                if Settings.VisibilityCheck then
                    rayParams.FilterDescendantsInstances = { localPlayer.Character, camera }
                    local hit = Workspace:Raycast(camera.CFrame.Position, direction, rayParams)
                    if hit and not hit.Instance:IsDescendantOf(character) then return nil end
                end
                return part
            end
        end
    end
    lockedPlayer, lockedCharacter = nil, nil
    local part, player, character = findTarget(camera)
    if part then lockedPlayer, lockedCharacter = player, character end
    return part
end

local ok, failure = xpcall(function()
    gui = Instance.new("ScreenGui")
    gui.Name = guiName
    gui:SetAttribute("Owner", ownerTag)
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 20
    gui.Parent = playerGui
    connect(gui.Destroying, function() stop(true) end)
    local stopEvent = Instance.new("BindableEvent")
    stopEvent.Name = "Stop"
    stopEvent.Parent = gui
    connect(stopEvent.Event, function() stop() end)

    highlightsFolder = Instance.new("Folder")
    highlightsFolder.Name = guiName .. "_Highlights"
    highlightsFolder.Parent = Workspace
    lootFolder = Instance.new("Folder")
    lootFolder.Name, lootFolder.Parent = guiName .. "_Loot", Workspace
    playerEspLayer = overlayObject("Frame", gui, "PlayerEspLayer")
    playerEspLayer.Position, playerEspLayer.Size = UDim2.fromOffset(0, 0), UDim2.new(1, 0, 1, 0)
    playerEspLayer.ClipsDescendants = true

    local circle = Instance.new("Frame")
    circle.Name = "AimRadius"
    circle.Visible = Settings.Aim
    circle.AnchorPoint = Vector2.new(0.5, 0.5)
    circle.Size = UDim2.fromOffset(Settings.RadiusPixels * 2, Settings.RadiusPixels * 2)
    circle.BackgroundTransparency = 1
    circle.Parent = gui
    local rounding = Instance.new("UICorner")
    rounding.CornerRadius = UDim.new(1, 0)
    rounding.Parent = circle
    local stroke = Instance.new("UIStroke")
    stroke.Color = Settings.FovColor
    stroke.Transparency = 0.25
    stroke.Thickness = 1
    stroke.Parent = circle
    local tracer = Instance.new("Frame")
    tracer.Name, tracer.Visible, tracer.BorderSizePixel = "TargetTracer", false, 0
    tracer.AnchorPoint = Vector2.new(0.5, 0.5)
    tracer.BackgroundColor3, tracer.Parent = Settings.TracerColor, gui

    local theme = {
        Root = Color3.fromRGB(10, 13, 11), Card = Color3.fromRGB(15, 19, 16),
        Line = Color3.fromRGB(27, 32, 28), Hover = Color3.fromRGB(22, 28, 24),
        Text = Color3.fromRGB(218, 222, 216), Muted = Color3.fromRGB(109, 117, 110),
        Accent = Color3.fromRGB(119, 112, 165), Track = Color3.fromRGB(7, 11, 8),
    }
    local width, height, sidebarWidth = 650, 496, 146
    local painters, focusOrder, sliderControls, pages, tabs = {}, {}, {}, {}, {}
    local activePage, dragState, popup, popupOwner = "Aim", nil, nil, nil
    local bindingCapture = false
    local lootStatusLabel
    local playerEspStatusLabel
    local offset = Vector2.new(0, 0)

    local function make(class, parent, name, properties)
        local object = Instance.new(class)
        object.Name = name
        for key, value in pairs(properties or {}) do object[key] = value end
        object.Parent = parent
        return object
    end
    local function round(object, radius)
        make("UICorner", object, "Corner", { CornerRadius = UDim.new(0, radius) })
    end
    local function border(object, color)
        make("UIStroke", object, "Border", { Color = color or theme.Line, Thickness = 1 })
    end
    local function frame(parent, name, x, y, w, h, color)
        return make("Frame", parent, name, {
            Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
            BackgroundColor3 = color or theme.Card, BorderSizePixel = 0,
        })
    end
    local function text(parent, name, value, x, y, w, h, color, size, bold)
        local object = make("TextLabel", parent, name, {
            Text = value, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
            BackgroundTransparency = 1, BorderSizePixel = 0,
            Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham,
            TextColor3 = color or theme.Text, TextSize = size or 12,
            TextXAlignment = Enum.TextXAlignment.Left,
        })
        setTextFont(object, bold)
        return object
    end
    local function button(parent, name, x, y, w, h)
        local object = make("TextButton", parent, name, {
            Text = "", Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
            BackgroundTransparency = 1, BorderSizePixel = 0, AutoButtonColor = false,
            Selectable = true, Active = true,
        })
        table.insert(focusOrder, object)
        return object
    end
    local panel = frame(gui, "Menu", 0, 0, width, height, theme.Root)
    panel.AnchorPoint = Vector2.new(0.5, 0.5)
    panel.Active = true
    panel.ZIndex = 2
    round(panel, 4); border(panel, Color3.fromRGB(33, 34, 43))
    local menuScale = make("UIScale", panel, "MenuScale", { Scale = 1 })
    local sidebar = frame(panel, "Sidebar", 0, 0, sidebarWidth, height, theme.Root)
    frame(panel, "SidebarSeparator", sidebarWidth, 0, 1, height, theme.Line)
    local header = button(panel, "DragHeader", sidebarWidth + 1, 0, width - sidebarWidth - 1, 42)
    header.Selectable, header.Modal = false, true
    text(header, "Brand", "ROB RUSH", 16, 0, 97, 42, theme.Text, 16, true)
    text(header, "Edition", "CLIENT", 118, 0, 100, 42, theme.Accent, 16, true)
    frame(panel, "HeaderSeparator", sidebarWidth + 1, 42, width - sidebarWidth - 1, 1, theme.Line)
    local content = frame(panel, "Content", sidebarWidth + 1, 43, width - sidebarWidth - 1, height - 43, theme.Root)

    local watermark = frame(gui, "Watermark", 0, 0, 244, 28, theme.Root)
    watermark.AnchorPoint = Vector2.new(1, 0)
    watermark.Position = UDim2.new(1, -18, 0, 18)
    round(watermark, 3); border(watermark)
    local watermarkText = text(watermark, "Title", "ROB RUSH / CLIENT", 10, 0, 224, 28, theme.Accent, 12, true)
    local watermarkScale = make("UIScale", watermark, "WatermarkScale", { Scale = 1 })
    local keybinds = frame(gui, "Keybinds", 0, 0, 244, 108, theme.Root)
    keybinds.AnchorPoint = Vector2.new(1, 1)
    keybinds.Position = UDim2.new(1, -18, 1, -18)
    round(keybinds, 3); border(keybinds)
    text(keybinds, "Heading", "KEYBINDS", 10, 5, 224, 21, theme.Muted, 10, true)
    local keybindScale = make("UIScale", keybinds, "KeybindScale", { Scale = 1 })
    local keybindLabels, lastKeybindSignature = {}, nil
    local function paintKeybindList()
        local lines = {
            { "Menu", "Menu  [" .. keyLabel(Interface.MenuKey) .. "]  " .. (panel.Visible and "OPEN" or "CLOSED") },
            { "Chams", "Chams  [C]  " .. (Settings.Chams and "ON" or "OFF") },
            { "Aimbot", "Aimbot  [F]  " .. (Settings.Aim and "ON" or "OFF") },
            { "AimHold", "Aim hold  [" .. aimKeyLabel() .. "]  " .. (Settings.Aim and holding and not Input:GetFocusedTextBox() and "HELD" or "READY") },
        }
        if Settings.PlayersKey ~= false then table.insert(lines, { "Players", "Players  [" .. keyLabel(Settings.PlayersKey) .. "]  " .. (Settings.PlayersEnabled and "ON" or "OFF") }) end
        if Settings.LootKey ~= false then table.insert(lines, { "Loot", "Loot  [" .. keyLabel(Settings.LootKey) .. "]  " .. (Settings.LootEnabled and "ON" or "OFF") }) end
        if Settings.MobileLockButton and Input.TouchEnabled then table.insert(lines, { "Mobile", "Mobile lock  [TOUCH]  " .. (mobileLocked and "ON" or "OFF") }) end
        if panel.Visible then
            table.insert(lines, { "Close", "Close menu  [ESC]" })
            table.insert(lines, { "Focus", "Menu focus  [TAB]" })
        end
        table.insert(lines, { "Unload", "Unload  [END]" })
        local signature = {}
        for _, line in ipairs(lines) do table.insert(signature, line[1] .. line[2]) end
        signature = table.concat(signature, "\n")
        if signature == lastKeybindSignature then return end
        lastKeybindSignature = signature
        for _, label in pairs(keybindLabels) do label.Visible = false end
        for index, line in ipairs(lines) do
            local label = keybindLabels[line[1]]
            if not label then
                label = text(keybinds, "Keybind_" .. line[1], "", 10, 0, 224, 18, theme.Text, 11)
                keybindLabels[line[1]] = label
            end
            label.Text, label.Visible = line[2], true
            label.Position = UDim2.fromOffset(10, 28 + (index - 1) * 19)
        end
        keybinds.Size = UDim2.fromOffset(244, 33 + #lines * 19)
    end
    local menuToggle = button(gui, "MenuToggle", 18, 18, 112, 32)
    menuToggle.BackgroundColor3, menuToggle.BackgroundTransparency = theme.Root, 0
    menuToggle.ZIndex = 3
    round(menuToggle, 4); border(menuToggle, theme.Accent)
    local toggleText = text(menuToggle, "Caption", "CLOSE MENU", 0, 0, 112, 32, theme.Text, 11, true)
    toggleText.TextXAlignment = Enum.TextXAlignment.Center
    local toggleScale = make("UIScale", menuToggle, "ToggleScale", { Scale = 1 })
    local mobileButton = button(gui, "MobileLock", 0, 0, 112, 42)
    mobileButton.AnchorPoint = Vector2.new(0.5, 1)
    mobileButton.Position = UDim2.new(0.5, 0, 1, -140)
    mobileButton.BackgroundTransparency = 0
    round(mobileButton, 8); border(mobileButton, theme.Accent)
    local mobileText = text(mobileButton, "Caption", "AIM OFF", 0, 0, 112, 42, theme.Text, 13, true)
    mobileText.TextXAlignment = Enum.TextXAlignment.Center

    local function paintMobile()
        mobileButton.Visible = Settings.MobileLockButton and Input.TouchEnabled
        mobileButton.Active, mobileButton.Selectable = Settings.Aim, Settings.Aim
        mobileButton.BackgroundColor3 = mobileLocked and theme.Accent or theme.Card
        mobileText.Text = not Settings.Aim and "AIM OFF" or (mobileLocked and "LOCK ON" or "LOCK OFF")
    end
    connect(mobileButton.Activated, function()
        if not Settings.Aim or not Settings.MobileLockButton or not Input.TouchEnabled then return end
        mobileLocked = not mobileLocked
        if not mobileLocked and not holding then lockedPlayer, lockedCharacter = nil, nil end
        paintMobile()
        paintKeybindList()
    end)

    local function layout(camera)
        if not camera then return end
        local viewport = camera.ViewportSize
        local scale = math.max(0.05, math.min(Interface.Scale,
            math.max(1, viewport.X - 24) / width, math.max(1, viewport.Y - 24) / height))
        menuScale.Scale = scale
        watermarkScale.Scale = math.max(0.05, math.min(Interface.Scale, math.max(1, viewport.X - 36) / 244))
        keybindScale.Scale = math.max(0.05, math.min(Interface.Scale, math.max(1, viewport.X - 36) / 244,
            math.max(1, viewport.Y - 36) / math.max(1, keybinds.Size.Y.Offset)))
        toggleScale.Scale = Interface.Scale
        local marginX, marginY = width * scale * 0.5 + 6, height * scale * 0.5 + 6
        local centerX = math.clamp(viewport.X * 0.5 + offset.X, marginX, math.max(marginX, viewport.X - marginX))
        local centerY = math.clamp(viewport.Y * 0.5 + offset.Y, marginY, math.max(marginY, viewport.Y - marginY))
        offset = Vector2.new(centerX - viewport.X * 0.5, centerY - viewport.Y * 0.5)
        panel.Position = UDim2.fromOffset(centerX, centerY)
    end
    local function changed()
        refreshFonts()
        circle.Size = UDim2.fromOffset(Settings.RadiusPixels * 2, Settings.RadiusPixels * 2)
        stroke.Color = Settings.FovColor
        tracer.BackgroundColor3 = Settings.TracerColor
        watermark.Visible, keybinds.Visible = Interface.Watermark, Interface.Keybinds
        menuToggle.Visible = Interface.ToggleButton
        toggleText.Text = panel.Visible and "CLOSE MENU" or "OPEN MENU"
        watermarkText.Text = "ROB RUSH / CLIENT  |  " .. string.format("%.0f%%", Interface.Scale * 100)
        paintKeybindList()
        paintMobile()
        refreshHighlights()
        refreshLoot()
        refreshPlayerEsp(Workspace.CurrentCamera)
        for _, paint in ipairs(painters) do paint() end
        layout(Workspace.CurrentCamera)
    end
    local function setValue(store, key, value)
        store[key] = value
        if key == "PlayerBox" and value then Settings.PlayerCornerBox = false end
        if key == "PlayerCornerBox" and value then Settings.PlayerBox = false end
        if key == "Aim" or key == "AimKey" or key == "MobileLockButton" then releaseAim() end
        if key == "StickyTarget" then lockedPlayer, lockedCharacter = nil, nil end
        changed()
    end
    local function toggle(key) setValue(Settings, key, not Settings[key]) end
    local function closePopup()
        if popup then popup.Visible = false end
        if popupOwner then popupOwner.ZIndex = 1 end
        popup, popupOwner = nil, nil
    end
    local function restoreFocus()
        if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(gui) then
            GuiService.SelectedObject = previousSelection and previousSelection.Parent and previousSelection or nil
        end
        capturedSelection, previousSelection = false, nil
    end
    local function showMenu(show)
        panel.Visible = show
        dragState = nil
        bindingCapture = false
        closePopup()
        if not show then restoreFocus() end
        changed()
    end
    connect(menuToggle.Activated, function() showMenu(not panel.Visible) end)
    local function feedback(object, paint)
        local hovered, focused = false, false
        local function update() paint(hovered or focused) end
        connect(object.MouseEnter, function() hovered = true; update() end)
        connect(object.MouseLeave, function() hovered = false; update() end)
        connect(object.SelectionGained, function() focused = true; update() end)
        connect(object.SelectionLost, function() focused = false; update() end)
        table.insert(painters, update)
    end
    local function card(page, name, column, heading, y, cardHeight)
        local object = frame(page, name, column == 1 and 10 or 257, y or 10, 237, cardHeight or 433, theme.Card)
        round(object, 3)
        text(object, "Heading", heading, 10, 3, 215, 30, theme.Muted, 10, true)
        frame(object, "Separator", 0, 33, 237, 1, theme.Line)
        return object
    end
    local function checkbox(parent, y, caption, store, key)
        local row = button(parent, "Check_" .. key, 8, y, 221, 28)
        round(row, 2)
        text(row, "Caption", caption, 2, 0, 187, 28, theme.Text, 12, true)
        local box = frame(row, "Box", 199, 5, 18, 18, theme.Line)
        round(box, 4)
        local tick = text(box, "Tick", "✓", 0, -1, 18, 20, Color3.fromRGB(255, 255, 255), 15, true)
        tick.TextXAlignment = Enum.TextXAlignment.Center
        feedback(row, function(highlighted)
            row.BackgroundTransparency = highlighted and 0 or 1
            row.BackgroundColor3 = theme.Hover
            box.BackgroundColor3 = store[key] and theme.Accent or theme.Line
            tick.Visible = store[key]
        end)
        connect(row.Activated, function() setValue(store, key, not store[key]) end)
        return row
    end
    local function slider(parent, y, caption, store, key, low, high, step, format, onSet)
        local row = frame(parent, "Slider_" .. key, 10, y, 217, 51, theme.Card)
        row.BackgroundTransparency = 1
        text(row, "Caption", caption, 0, 0, 150, 20, theme.Text, 12, true)
        local value = text(row, "Value", "", 148, 0, 69, 20, theme.Muted, 11)
        value.TextXAlignment = Enum.TextXAlignment.Right
        local hit = button(row, "Track", 0, 22, 217, 20)
        local track = frame(hit, "Background", 0, 6, 217, 9, theme.Track)
        round(track, 5)
        local fill = frame(track, "Fill", 0, 0, 0, 9, theme.Accent)
        round(fill, 5)
        local control = { get = function() return store[key] end, low = low, high = high, step = step }
        function control.set(number)
            local rounded = low + math.floor((number - low) / step + 0.5) * step
            local valueToSet = math.clamp(rounded, low, high)
            if onSet then onSet(valueToSet) else setValue(store, key, valueToSet) end
        end
        sliderControls[hit] = control
        local function setFromX(x, origin, pixels)
            if pixels <= 0 then return end
            control.set(low + math.clamp((x - origin) / pixels, 0, 1) * (high - low))
        end
        connect(hit.InputBegan, function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1
                or input.UserInputType == Enum.UserInputType.Touch then
                if not popup or not hit:IsDescendantOf(popup) then closePopup() end
                local origin, pixels = hit.AbsolutePosition.X, hit.AbsoluteSize.X
                dragState = { kind = "slider", pointer = input, update = function(x) setFromX(x, origin, pixels) end }
                dragState.update(input.Position.X)
            end
        end)
        feedback(hit, function(highlighted)
            fill.BackgroundColor3 = highlighted and Color3.fromRGB(145, 137, 194) or theme.Accent
            fill.Size = UDim2.new(math.clamp((store[key] - low) / (high - low), 0, 1), 0, 1, 0)
            value.Text = type(format) == "function" and format(store[key]) or string.format(format or "%.0f", store[key])
        end)
    end
    local function action(parent, y, caption, name, callback, enabled, x, rowWidth)
        rowWidth = rowWidth or 217
        local row = button(parent, name, x or 10, y, rowWidth, 27)
        row.BackgroundTransparency = 0
        round(row, 2)
        local title = text(row, "Caption", caption, 0, 0, rowWidth, 27, theme.Text, 12, true)
        title.TextXAlignment = Enum.TextXAlignment.Center
        feedback(row, function(highlighted)
            local available = not enabled or enabled()
            row.Active, row.Selectable = available, available
            row.BackgroundColor3 = highlighted and available and theme.Hover or theme.Track
            title.TextColor3 = available and theme.Text or theme.Muted
        end)
        connect(row.Activated, function() if not enabled or enabled() then callback() end end)
    end
    local function colorCombo(parent, y)
        local colors = {
            { "Cyan", Color3.fromRGB(65, 220, 255) }, { "Purple", theme.Accent },
            { "Green", Color3.fromRGB(110, 220, 140) }, { "Red", Color3.fromRGB(235, 105, 115) },
        }
        local row = frame(parent, "ColorCombo", 10, y, 217, 28)
        row.BackgroundTransparency = 1
        text(row, "Caption", "Chams color", 0, 0, 108, 28, theme.Text, 12, true)
        local select = button(row, "SelectColor", 108, 0, 109, 28)
        local selected = text(select, "Selected", "", 0, 0, 109, 28, theme.Text, 12)
        selected.TextXAlignment = Enum.TextXAlignment.Right
        local list = frame(row, "Options", 103, 27, 114, #colors * 25 + 6, theme.Root)
        list.Visible, list.ZIndex = false, 9
        round(list, 3); border(list)
        connect(select.Activated, function()
            local open = not list.Visible
            closePopup()
            list.Visible = open
            if open then parent.ZIndex = 8; popup, popupOwner = list, parent end
        end)
        for index, option in ipairs(colors) do
            local pick = button(list, "Color_" .. option[1], 3, 3 + (index - 1) * 25, 108, 25)
            text(pick, "Caption", option[1], 7, 0, 97, 25, option[2], 12)
            feedback(pick, function(highlighted)
                pick.BackgroundTransparency = highlighted and 0 or 1
                pick.BackgroundColor3 = theme.Hover
            end)
            connect(pick.Activated, function()
                closePopup()
                setValue(Settings, "ChamsColor", option[2])
            end)
        end
        table.insert(painters, function()
            selected.Text = "Custom  v"
            for _, option in ipairs(colors) do
                if Settings.ChamsColor == option[2] then selected.Text = option[1] .. "  v" end
            end
        end)
    end
    local function colorPicker(row, key, chipX)
        local swatch = button(row, "Pick_" .. key, chipX or 160, 6, 28, 16)
        swatch.BackgroundTransparency = 0
        round(swatch, 3)
        local picker = frame(panel, key .. "Picker", 164, 140, 237, 270, theme.Root)
        picker.Visible, picker.ZIndex = false, 12
        round(picker, 4); border(picker, theme.Accent)
        local title = ({ FovColor = "FOV COLOR", TracerColor = "TRACER COLOR", LootColor = "LOOT COLOR",
            PlayerBoxColor = "BOX COLOR", PlayerNameColor = "NAME COLOR", PlayerDistanceColor = "DISTANCE COLOR",
            PlayerWeaponColor = "WEAPON COLOR", PlayerWorthColor = "INVENTORY WORTH COLOR" })[key]
        text(picker, "Heading", title, 10, 5, 180, 28, theme.Text, 12, true)
        local close = button(picker, "Close", 208, 5, 20, 25)
        text(close, "Caption", "x", 0, 0, 20, 25, theme.Muted, 14)
        connect(close.Activated, closePopup)
        local channels = { Red = 0, Green = 0, Blue = 0 }
        local sample = frame(picker, "Sample", 10, 231, 217, 25, Settings[key])
        round(sample, 3)
        for index, channel in ipairs({ "Red", "Green", "Blue" }) do
            slider(picker, 42 + (index - 1) * 62, channel, channels, channel, 0, 255, 1, "%.0f", function(value)
                channels[channel] = value
                Settings[key] = Color3.fromRGB(channels.Red, channels.Green, channels.Blue)
                changed()
            end)
        end
        connect(swatch.Activated, function()
            local open = not picker.Visible
            closePopup()
            if open then
                local color = Settings[key]
                channels.Red, channels.Green, channels.Blue = math.floor(color.R * 255 + 0.5),
                    math.floor(color.G * 255 + 0.5), math.floor(color.B * 255 + 0.5)
                picker.Visible, popup = true, picker
                changed()
            end
        end)
        table.insert(painters, function()
            swatch.BackgroundColor3, sample.BackgroundColor3 = Settings[key], Settings[key]
        end)
    end
    -- NEED: documented game weapon/ADS API and build-specific source to connect these controls.
    -- They have no setter or input handler; no weapon state or server interface is guessed.
    local function unavailableToggle(parent, y, caption, name, reason, binding)
        local row = button(parent, name, 10, y, 217, 26)
        row.Active, row.Selectable = false, false
        row:SetAttribute("UnavailableReason", reason)
        text(row, "Caption", caption, 0, 0, 179, 26, theme.Muted, 11, true)
        local toggle = frame(row, "DisabledSwitch", 185, 4, 32, 18, theme.Line)
        round(toggle, 9)
        local knob = frame(toggle, "Knob", 2, 2, 14, 14, theme.Muted); round(knob, 7)
        if binding then text(row, "Binding", binding, 138, 0, 43, 26, theme.Muted, 10) end
    end
    local function unavailableSlider(parent, y, caption, name, label, ratio)
        local row = frame(parent, name, 10, y, 217, 49, theme.Card)
        row:SetAttribute("UnavailableReason", "Requires the game's weapon API")
        text(row, "Caption", caption, 0, 0, 217, 20, theme.Muted, 11, true)
        local track = frame(row, "Track", 0, 24, 217, 13, theme.Track); round(track, 2)
        local fill = frame(track, "Fill", 0, 0, 217 * ratio, 13, theme.Line); round(fill, 2)
        local value = text(track, "Value", label, 0, 0, 217, 13, theme.Muted, 10)
        value.TextXAlignment = Enum.TextXAlignment.Center
    end
    local function icon(parent, kind)
        local object = frame(parent, "Icon", 12, 9, 18, 18, theme.Root)
        object.BackgroundTransparency = 1
        if kind == "Aim" or kind == "Misc" then
            local ring = frame(object, "Ring", 2, 2, 14, 14, theme.Root)
            ring.BackgroundTransparency = 1; round(ring, 7); border(ring, theme.Muted)
            if kind == "Aim" then
                frame(object, "Vertical", 8, 0, 1, 18, theme.Muted)
                frame(object, "Horizontal", 0, 8, 18, 1, theme.Muted)
            else
                local center = frame(object, "Center", 6, 6, 6, 6, theme.Root)
                round(center, 3); border(center, theme.Muted)
            end
        elseif kind == "Visuals" then
            local eye = frame(object, "Eye", 0, 4, 18, 10, theme.Root)
            eye.BackgroundTransparency = 1; round(eye, 6); border(eye, theme.Muted)
            local pupil = frame(object, "Pupil", 7, 7, 4, 4, theme.Muted); round(pupil, 2)
        elseif kind == "Players" then
            for index = 0, 1 do
                local head = frame(object, "Head" .. index, index * 9, 2, 6, 6, theme.Muted); round(head, 3)
                local body = frame(object, "Body" .. index, index * 9 - 1, 10, 8, 6, theme.Muted); round(body, 3)
            end
        else
            local folder = frame(object, "Folder", 0, 5, 18, 12, theme.Root)
            folder.BackgroundTransparency = 1; round(folder, 2); border(folder, theme.Muted)
            frame(object, "Tab", 1, 2, 8, 3, theme.Muted)
        end
    end
    local function selectPage(name)
        activePage, dragState = name, nil
        bindingCapture = false
        closePopup()
        for key, page in pairs(pages) do page.Visible = key == name end
        for _, paint in ipairs(painters) do paint() end
        if GuiService.SelectedObject and not GuiService.SelectedObject:IsDescendantOf(sidebar) then restoreFocus() end
    end
    text(sidebar, "CombatHeading", "COMBAT", 12, 5, 120, 25, theme.Muted, 9, true)
    text(sidebar, "VisualsHeading", "VISUALS", 12, 76, 120, 23, theme.Muted, 9, true)
    text(sidebar, "MiscHeading", "MISC", 12, 185, 120, 23, theme.Muted, 9, true)
    for _, spec in ipairs({ { "Aim", 29 }, { "Visuals", 99 }, { "Players", 135 }, { "Misc", 209 }, { "Configs", 245 } }) do
        local name, y = spec[1], spec[2]
        local tab = button(sidebar, "Tab_" .. name, 0, y, sidebarWidth, 36)
        local marker = frame(tab, "Selected", 0, 5, 2, 26, theme.Accent)
        local title = text(tab, "Caption", name, 38, 0, 100, 36, theme.Muted, 13, true)
        icon(tab, name)
        feedback(tab, function(highlighted)
            local selected = activePage == name
            tab.BackgroundTransparency = (selected or highlighted) and 0 or 1
            tab.BackgroundColor3 = theme.Hover
            title.TextColor3 = selected and theme.Text or theme.Muted
            marker.Visible = selected
        end)
        tabs[name] = tab
        connect(tab.Activated, function() selectPage(name) end)
        local page = frame(content, "Page_" .. name, 0, 0, 503, 453, theme.Root)
        page.Visible = name == activePage
        pages[name] = page
    end

    local general = card(pages.Players, "General", 1, "PLAYERS")
    local playersRow = checkbox(general, 41, "Enabled", Settings, "PlayersEnabled")
    local playersBinding = button(playersRow, "PlayersBinding", 145, 4, 45, 20)
    playersBinding.BackgroundColor3, playersBinding.BackgroundTransparency = theme.Track, 0
    round(playersBinding, 3)
    local playersBindingLabel = text(playersBinding, "Caption", "None", 0, 0, 45, 20, theme.Text, 10)
    playersBindingLabel.TextXAlignment = Enum.TextXAlignment.Center
    connect(playersBinding.Activated, function()
        closePopup(); releaseAim(); bindingCapture = "Players"; changed()
    end)
    for index, spec in ipairs({ { "Box", "PlayerBox", "PlayerBoxColor" }, { "Corner box", "PlayerCornerBox" },
        { "Box fill", "PlayerBoxFill" }, { "Name", "PlayerName", "PlayerNameColor" },
        { "Health bar", "PlayerHealthBar" }, { "Distance", "PlayerDistance", "PlayerDistanceColor" },
        { "Weapon", "PlayerWeapon", "PlayerWeaponColor" }, { "Inventory worth", "PlayerInventoryWorth", "PlayerWorthColor" } }) do
        local row = checkbox(general, 69 + (index - 1) * 28, spec[1], Settings, spec[2])
        if spec[3] then colorPicker(row, spec[3]) end
    end
    local worthNote = text(general, "WorthNote", "N/A = unavailable inventory value.", 10, 304, 217, 26, theme.Muted, 10)
    worthNote.TextWrapped = true
    checkbox(general, 341, "Chams", Settings, "Chams")
    checkbox(general, 373, "Team check", Settings, "TeamCheck")
    playerEspStatusLabel = text(general, "PlayerEspStatus", "Off", 10, 408, 217, 20, theme.Muted, 10)
    table.insert(painters, function()
        playersBindingLabel.Text = bindingCapture == "Players" and "..." or keyLabel(Settings.PlayersKey)
        playersBinding:SetAttribute("Capturing", bindingCapture == "Players")
        playerEspStatusLabel.Text = playerEspStatus
    end)
    local camera = card(pages.Players, "Camera", 2, "CAMERA / ESP")
    checkbox(camera, 41, "Enable aim", Settings, "Aim")
    checkbox(camera, 69, "Visibility check", Settings, "VisibilityCheck")
    slider(camera, 107, "Aim radius", Settings, "RadiusPixels", 20, 500, 1, "%.0f px")
    slider(camera, 167, "Smoothness", Settings, "SmoothnessPercent", 0, 100, 1, "%.0f%%")
    text(camera, "Hint", "Enable Aim, then hold the bound key.", 10, 236, 217, 36, theme.Muted, 10).TextWrapped = true
    slider(camera, 290, "Max distance", Settings, "MaxDistanceStuds", 100, 5000, 50, "%.0f st")
    slider(camera, 352, "Box fill transparency", Settings, "PlayerFillTransparency", 0, 1, 0.01, "%.2f")

    general = card(pages.Aim, "Aimbot", 1, "AIMBOT", 10, 235)
    local aimRow = checkbox(general, 41, "Aimbot", Settings, "Aim")
    local bindingButton = button(aimRow, "AimBinding", 145, 4, 45, 20)
    bindingButton.BackgroundTransparency = 0
    bindingButton.BackgroundColor3 = theme.Track
    round(bindingButton, 3)
    local bindingLabel = text(bindingButton, "Caption", "MB2", 0, 0, 45, 20, theme.Text, 10)
    bindingLabel.TextXAlignment = Enum.TextXAlignment.Center
    connect(bindingButton.Activated, function()
        closePopup(); releaseAim(); bindingCapture = "Aim"; changed()
    end)
    table.insert(painters, function()
        bindingLabel.Text = bindingCapture == "Aim" and "..." or aimKeyLabel()
        bindingButton:SetAttribute("Capturing", bindingCapture == "Aim")
    end)
    unavailableToggle(general, 70, "Lock while aiming", "LockWhileAiming", "Requires the game's actual ADS state")
    checkbox(general, 98, "Mobile lock button", Settings, "MobileLockButton")
    slider(general, 131, "Smoothness", Settings, "SmoothnessPercent", 0, 100, 1, "%.0f%%")
    checkbox(general, 190, "Sticky target", Settings, "StickyTarget")
    local fov = card(pages.Aim, "Fov", 1, "FOV", 253, 190)
    local fovRow = checkbox(fov, 41, "Show FOV", Interface, "ShowRadius")
    colorPicker(fovRow, "FovColor")
    slider(fov, 75, "Field of view", Settings, "RadiusPixels", 20, 500, 1, "%.0f px")
    local tracerRow = checkbox(fov, 137, "Tracer", Settings, "Tracer")
    colorPicker(tracerRow, "TracerColor")
    local guns = card(pages.Aim, "GunMods", 2, "GUN MODS")
    for index, spec in ipairs({ { "No recoil", "NoRecoil" }, { "No spread", "NoSpread" },
        { "Full auto", "FullAuto" }, { "Instant equip", "InstantEquip" }, { "Rapid fire", "RapidFire" } }) do
        unavailableToggle(guns, 40 + (index - 1) * 27, spec[1], spec[2], "Requires the game's weapon API")
    end
    unavailableSlider(guns, 177, "Fire rate", "FireRate", "115%", 0.3)
    unavailableToggle(guns, 229, "Auto fire", "AutoFire", "Requires the game's firing and target-state API", "None")
    unavailableSlider(guns, 259, "Auto fire distance", "AutoFireDistance", "300 studs", 0.3)
    unavailableToggle(guns, 313, "Shoot knocked", "ShootKnocked", "Requires the game's knocked-state and firing API")
    unavailableToggle(guns, 342, "Auto fire uses FOV", "AutoFireUsesFov", "Requires the game's firing API")
    local gunNote = text(guns, "Unavailable", "Unavailable: weapon / ADS API needed.", 10, 382, 217, 40, theme.Muted, 10)
    gunNote.TextWrapped = true

    general = card(pages.Visuals, "General", 1, "GENERAL", 10, 205)
    checkbox(general, 41, "Chams", Settings, "Chams")
    checkbox(general, 69, "FOV circle", Interface, "ShowRadius")
    checkbox(general, 97, "Watermark", Interface, "Watermark")
    checkbox(general, 125, "Keybinds", Interface, "Keybinds")
    colorCombo(general, 166)
    local loot = card(pages.Visuals, "LootEsp", 1, "LOOT ESP", 225, 218)
    local lootRow = checkbox(loot, 41, "Enabled", Settings, "LootEnabled")
    colorPicker(lootRow, "LootColor", 110)
    local lootBinding = button(lootRow, "LootBinding", 145, 4, 45, 20)
    lootBinding.BackgroundColor3, lootBinding.BackgroundTransparency = theme.Track, 0
    round(lootBinding, 3)
    local lootBindingLabel = text(lootBinding, "Caption", "None", 0, 0, 45, 20, theme.Text, 10)
    lootBindingLabel.TextXAlignment = Enum.TextXAlignment.Center
    connect(lootBinding.Activated, function()
        closePopup(); releaseAim(); bindingCapture = "Loot"; changed()
    end)
    slider(loot, 76, "Max distance", Settings, "LootMaxDistance", 10, 3000, 10, "%.0f st")
    slider(loot, 132, "Min value", Settings, "LootMinValue", 0, 100000, 1, "%.0f")
    lootStatusLabel = text(loot, "LootStatus", "", 10, 187, 217, 26, theme.Muted, 10)
    lootStatusLabel.TextWrapped = true
    table.insert(painters, function()
        lootBindingLabel.Text = bindingCapture == "Loot" and "..." or keyLabel(Settings.LootKey)
        lootBinding:SetAttribute("Capturing", bindingCapture == "Loot")
        lootStatusLabel.Text = lootStatus
    end)
    local appearance = card(pages.Visuals, "Appearance", 2, "APPEARANCE")
    slider(appearance, 42, "Fill transparency", Settings, "FillTransparency", 0, 1, 0.01, "%.2f")
    slider(appearance, 105, "Outline transparency", Settings, "OutlineTransparency", 0, 1, 0.01, "%.2f")
    slider(appearance, 168, "Max distance", Settings, "MaxDistanceStuds", 100, 5000, 50, "%.0f st")

    general = card(pages.Misc, "Interface", 1, "MENU")
    local menuKeyRow = frame(general, "MenuKeyRow", 10, 41, 217, 28)
    menuKeyRow.BackgroundTransparency = 1
    text(menuKeyRow, "Caption", "Menu key", 0, 0, 110, 28, theme.Text, 12, true)
    local menuBinding = button(menuKeyRow, "MenuBinding", 125, 3, 92, 22)
    menuBinding.BackgroundColor3, menuBinding.BackgroundTransparency = theme.Track, 0
    round(menuBinding, 3)
    local menuBindingLabel = text(menuBinding, "Caption", "RShift", 0, 0, 92, 22, theme.Text, 10)
    menuBindingLabel.TextXAlignment = Enum.TextXAlignment.Center
    connect(menuBinding.Activated, function()
        closePopup(); releaseAim(); bindingCapture = "Menu"; changed()
    end)
    table.insert(painters, function()
        menuBindingLabel.Text = bindingCapture == "Menu" and "Press a key..." or keyLabel(Interface.MenuKey)
        menuBinding:SetAttribute("Capturing", bindingCapture == "Menu")
    end)
    checkbox(general, 76, "Watermark", Interface, "Watermark")
    checkbox(general, 104, "Keybind list", Interface, "Keybinds")
    checkbox(general, 132, "Toggle button", Interface, "ToggleButton")
    local fontRow = frame(general, "FontChoice", 10, 174, 217, 60)
    fontRow.BackgroundTransparency = 1
    text(fontRow, "Caption", "Font", 0, 0, 217, 20, theme.Text, 12, true)
    local fontSelect = button(fontRow, "FontSelect", 0, 23, 217, 28)
    fontSelect.BackgroundColor3, fontSelect.BackgroundTransparency = theme.Track, 0
    round(fontSelect, 3); border(fontSelect)
    local selectedFont = text(fontSelect, "SelectedFont", "Inter", 8, 0, 185, 28, theme.Text, 12)
    text(fontSelect, "Arrow", "v", 197, 0, 14, 28, theme.Muted, 11)
    local fontList = frame(fontRow, "FontOptions", 0, 52, 217, 106, theme.Root)
    fontList.Visible, fontList.ZIndex = false, 9
    round(fontList, 3); border(fontList)
    connect(fontSelect.Activated, function()
        local open = not fontList.Visible
        closePopup()
        fontList.Visible = open
        if open then fontRow.ZIndex = 8; popup, popupOwner = fontList, fontRow end
    end)
    for index, name in ipairs({ "Inter", "Gotham", "Roboto", "Source Sans" }) do
        local choice = button(fontList, "Font_" .. string.gsub(name, " ", ""), 3, 3 + (index - 1) * 25, 211, 25)
        text(choice, "Caption", name, 7, 0, 197, 25, theme.Text, 12)
        feedback(choice, function(highlighted)
            choice.BackgroundColor3, choice.BackgroundTransparency = theme.Hover, highlighted and 0 or 1
        end)
        connect(choice.Activated, function() closePopup(); setValue(Interface, "Font", name) end)
    end
    table.insert(painters, function() selectedFont.Text = Interface.Font end)
    slider(general, 246, "Scale", Interface, "Scale", 0.65, 1.25, 0.01,
        function(value) return string.format("%.0f%%", value * 100) end)
    action(general, 310, "Unload", "Unload", function() stop() end)
    local controls = card(pages.Misc, "Controls", 2, "CONTROLS")
    for index, value in ipairs({ "Chams                 C", "Aim (hold)", "Menu", "Close menu        ESC", "Stop                    END", "Focus                  TAB", "Slider                  LEFT / RIGHT" }) do
        local bindingHint = text(controls, "Binding" .. index, value, 10, 43 + (index - 1) * 27, 217, 23, theme.Text, 11)
        if index == 2 then table.insert(painters, function() bindingHint.Text = "Aim (hold)          " .. aimKeyLabel() end) end
        if index == 3 then table.insert(painters, function() bindingHint.Text = "Menu                  " .. keyLabel(Interface.MenuKey) end) end
    end

    do
        local records, rows, selected = {}, {}, nil
        local profileStatus = "No configs created."
        clearProfiles = function() table.clear(records); table.clear(rows); selected = nil end
        local configCard = card(pages.Configs, "Profile", 1, "CONFIGS")
        local list = make("ScrollingFrame", configCard, "ConfigList", {
            Position = UDim2.fromOffset(10, 41), Size = UDim2.fromOffset(217, 242),
            BackgroundColor3 = theme.Track, BorderSizePixel = 0, ClipsDescendants = true,
            CanvasSize = UDim2.fromOffset(0, 0), CanvasPosition = Vector2.new(0, 0),
            ScrollingDirection = Enum.ScrollingDirection.Y, ScrollBarThickness = 3,
            ScrollBarImageColor3 = theme.Accent, Active = true,
        })
        round(list, 2); border(list)
        local empty = text(list, "EmptyConfigs", "No configs yet", 8, 7, 195, 22, theme.Muted, 12)
        local nameInput = make("TextBox", configCard, "ConfigName", {
            Position = UDim2.fromOffset(10, 292), Size = UDim2.fromOffset(217, 26),
            BackgroundColor3 = theme.Track, BorderSizePixel = 0, Text = "",
            PlaceholderText = "Config name", PlaceholderColor3 = theme.Muted,
            TextColor3 = theme.Text, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left,
            ClearTextOnFocus = false, MultiLine = false, RichText = false,
            Selectable = true, Active = true,
        })
        setTextFont(nameInput, false); round(nameInput, 2)
        make("UIStroke", nameInput, "Border", {
            Color = theme.Line, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        })
        make("UIPadding", nameInput, "Padding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) })
        table.insert(focusOrder, nameInput)
        local function snapshot()
            return { settings = table.clone(Settings), interface = table.clone(Interface) }
        end
        local function refreshList()
            table.sort(records, function(a, b) return a.key < b.key end)
            for index = #rows + 1, #records do
                local slot = index
                local row = button(list, "ConfigEntry_" .. slot, 4, 4 + (slot - 1) * 25, 205, 25)
                local caption = text(row, "Caption", "", 5, 0, 195, 25, theme.Text, 12)
                caption.RichText = false
                caption.TextTruncate = Enum.TextTruncate.AtEnd
                rows[slot] = { root = row, caption = caption }
                feedback(row, function(highlighted)
                    local record = records[slot]
                    local picked = record ~= nil and record == selected
                    row.BackgroundTransparency = (picked or highlighted) and 0 or 1
                    row.BackgroundColor3 = picked and theme.Accent or theme.Hover
                end)
                connect(row.Activated, function()
                    if not records[slot] then return end
                    selected = records[slot]
                    profileStatus = "Config selected. Use Load to apply."
                    changed()
                end)
            end
            for index, row in ipairs(rows) do
                local record = records[index]
                row.root.Visible, row.root.Active, row.root.Selectable = record ~= nil, record ~= nil, record ~= nil
                row.root:SetAttribute("ConfigName", record and record.name or nil)
                row.caption.Text = record and record.name or ""
                if not record and GuiService.SelectedObject == row.root then GuiService.SelectedObject = nameInput end
            end
            empty.Visible = #records == 0
            list.CanvasSize = UDim2.fromOffset(0, #records * 25 + (#records > 0 and 8 or 0))
            -- Return to the top after a list mutation; native scrolling owns pixel scaling.
            list.CanvasPosition = Vector2.new(0, 0)
        end
        local function validateName(value)
            if type(value) ~= "string" or #value > 160 then return nil, "Use a name of 1-40 characters." end
            local name = string.match(value, "^%s*(.-)%s*$")
            local length = utf8.len(name)
            if not length or length < 1 or length > 40 or string.find(name, "[%c]") then
                return nil, "Use 1-40 characters without controls."
            end
            local key = string.lower(name)
            for _, record in ipairs(records) do
                if record.key == key then return nil, "A config with this name exists." end
            end
            return name, key
        end
        local function createConfig()
            local name, key = validateName(nameInput.Text)
            if not name then profileStatus = key; changed(); return end
            if #records >= 32 then profileStatus = "Config limit reached (32)."; changed(); return end
            selected = { name = name, key = key, values = snapshot() }
            table.insert(records, selected)
            nameInput.Text, profileStatus = "", "Config created."
            refreshList(); changed()
        end
        local function hasSelection() return selected ~= nil end
        action(configCard, 327, "Create", "CreateConfig", createConfig, nil, 10, 104)
        action(configCard, 327, "Delete", "DeleteConfig", function()
            local index = table.find(records, selected)
            table.remove(records, index)
            selected = records[math.min(index, #records)]
            profileStatus = "Config deleted."
            refreshList(); changed()
        end, hasSelection, 122, 105)
        action(configCard, 362, "Load", "LoadProfile", function()
            for key, value in pairs(selected.values.settings) do Settings[key] = value end
            for key, value in pairs(selected.values.interface) do Interface[key] = value end
            releaseAim(); profileStatus = "Config loaded."; changed()
        end, hasSelection, 10, 104)
        action(configCard, 362, "Save", "SaveProfile", function()
            selected.values = snapshot()
            profileStatus = "Config saved."; changed()
        end, hasSelection, 122, 105)
        connect(nameInput.FocusLost, function(enterPressed)
            if enterPressed and panel.Visible and pages.Configs.Visible then createConfig() end
        end)
        local profileLabel = text(configCard, "ProfileStatus", "", 10, 395, 217, 30, theme.Muted, 11)
        profileLabel.TextWrapped = true
        table.insert(painters, function() profileLabel.Text = profileStatus end)
        local info = card(pages.Configs, "Info", 2, "CONFIG INFO")
        local note = text(info, "Note", "Create captures current settings.\nSelect a config, then Load to apply.\nSave updates the selected config.\nDelete removes only that config.\n\nUp to 32 configs per session.\nNames: 1-40 characters.\nConfigs are cleared on Unload.", 10, 43, 217, 190, theme.Muted, 12)
        note.TextWrapped, note.TextYAlignment = true, Enum.TextYAlignment.Top
        action(info, 250, "Reset defaults", "ResetDefaults", function()
            for key, value in pairs(defaults) do Settings[key] = value end
            for key, value in pairs(interfaceDefaults) do Interface[key] = value end
            releaseAim(); profileStatus = "Defaults restored."; changed()
        end)
        refreshList()
    end

    connect(header.InputBegan, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            closePopup()
            dragState = { kind = "menu", pointer = input, origin = input.Position, offset = offset }
        end
    end)
    local function samePointer(input, ending)
        if not dragState then return false end
        if dragState.pointer.UserInputType == Enum.UserInputType.Touch then return input == dragState.pointer end
        return input.UserInputType == (ending and Enum.UserInputType.MouseButton1 or Enum.UserInputType.MouseMovement)
    end
    connect(Input.InputChanged, function(input)
        if not samePointer(input, false) then return end
        if dragState.kind == "slider" then dragState.update(input.Position.X)
        else
            local delta = input.Position - dragState.origin
            offset = Vector2.new(dragState.offset.X + delta.X, dragState.offset.Y + delta.Y)
            layout(Workspace.CurrentCamera)
        end
    end)
    local function visible(object)
        local current = object
        while current and current ~= gui do
            if current:IsA("GuiObject") and not current.Visible then return false end
            current = current.Parent
        end
        return current == gui and object.Selectable
    end
    connect(Input.InputBegan, function(input, processed)
        if bindingCapture and Input:GetFocusedTextBox() then return end
        if bindingCapture then
            if input.KeyCode == Enum.KeyCode.End then stop(); return end
            if bindingCapture ~= "Menu" and input.KeyCode == Interface.MenuKey then showMenu(false); return end
            if input.KeyCode == Enum.KeyCode.Escape then bindingCapture = false; changed(); return end
            if (bindingCapture == "Loot" or bindingCapture == "Players") and input.KeyCode == Enum.KeyCode.Backspace then
                local setting = bindingCapture == "Players" and "PlayersKey" or "LootKey"
                bindingCapture = false; setValue(Settings, setting, false); return
            end
            local key = input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode or input.UserInputType
            local menuCapture = bindingCapture == "Menu"
            if (menuCapture and validMenuKey(key)) or (not menuCapture and validAimKey(key)) then
                local setting = ({ Aim = "AimKey", Loot = "LootKey", Players = "PlayersKey", Menu = "MenuKey" })[bindingCapture]
                local conflict = false
                for _, other in ipairs({ "AimKey", "LootKey", "PlayersKey" }) do
                    if other ~= setting and Settings[other] == key then conflict = true end
                end
                if not conflict then bindingCapture = false; setValue(menuCapture and Interface or Settings, setting, key) end
            end
            return
        end
        if not Input:GetFocusedTextBox() and input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == Interface.MenuKey then
            showMenu(not panel.Visible); return
        end
        if not Input:GetFocusedTextBox() and panel.Visible then
            if input.KeyCode == Enum.KeyCode.Escape then showMenu(false); return end
            if input.KeyCode == Enum.KeyCode.Tab then
                local choices = {}
                for _, object in ipairs(focusOrder) do if visible(object) and object:IsDescendantOf(panel) then table.insert(choices, object) end end
                if #choices > 0 then
                    if not capturedSelection then previousSelection, capturedSelection = GuiService.SelectedObject, true end
                    local index = table.find(choices, GuiService.SelectedObject) or 0
                    local direction = Input:IsKeyDown(Enum.KeyCode.LeftShift) and -1 or 1
                    GuiService.SelectedObject = choices[(index - 1 + direction) % #choices + 1]
                end
                return
            end
            local control = sliderControls[GuiService.SelectedObject]
            if control and visible(GuiService.SelectedObject) and
                (input.KeyCode == Enum.KeyCode.Left or input.KeyCode == Enum.KeyCode.Right) then
                control.set(control.get() + (input.KeyCode == Enum.KeyCode.Left and -control.step or control.step))
                return
            end
        end
        if processed or Input:GetFocusedTextBox() then return end
        if matchesKey(input, Settings.PlayersKey) then toggle("PlayersEnabled")
        elseif matchesKey(input, Settings.LootKey) then toggle("LootEnabled")
        elseif matchesAimKey(input) then
            holding = true
        elseif input.KeyCode == Enum.KeyCode.C then toggle("Chams")
        elseif input.KeyCode == Enum.KeyCode.F then toggle("Aim")
        elseif input.KeyCode == Enum.KeyCode.Escape then showMenu(false)
        elseif input.KeyCode == Enum.KeyCode.End then stop(); return end
        paintKeybindList()
    end)
    connect(Input.InputEnded, function(input)
        if samePointer(input, true) then dragState = nil end
        if matchesAimKey(input) then
            holding = false
            if not mobileLocked then lockedPlayer, lockedCharacter = nil, nil end
        end
        paintKeybindList()
    end)
    connect(Input.WindowFocusReleased, function() releaseAim(); dragState = nil; bindingCapture = false; changed() end)
    connect(Players.PlayerRemoving, function(player)
        removeHighlight(player); destroyPlayerView(player); inventoryWorth[player] = nil
    end)

    local elapsed = 0
    onLootChanged = changed
    onPlayerEspChanged = changed
    changed()
    RunService:BindToRenderStep(bindingName, Enum.RenderPriority.Camera.Value + 1, function(dt)
        if not running then return end
        local frameOk, frameError = pcall(function()
            if Interface.Keybinds then paintKeybindList() end
            elapsed = elapsed + dt
            if elapsed >= 0.2 then
                elapsed = 0
                refreshHighlights(); refreshLoot()
                lootStatusLabel.Text = lootStatus
            end
            local camera = Workspace.CurrentCamera
            tracer.Visible = false
            circle.Visible = Interface.ShowRadius and camera ~= nil
            if not camera then
                lockedPlayer, lockedCharacter = nil, nil
                refreshPlayerEsp(nil); playerEspStatusLabel.Text = playerEspStatus
                return
            end
            layout(camera)
            circle.Position = UDim2.fromOffset(camera.ViewportSize.X * 0.5, camera.ViewportSize.Y * 0.5)
            if not Settings.Aim or not (holding or mobileLocked) or Input:GetFocusedTextBox()
                or camera.CameraType == Enum.CameraType.Scriptable then
                refreshPlayerEsp(camera); playerEspStatusLabel.Text = playerEspStatus
                return
            end
            local part = aimTarget(camera)
            if part then
                local smooth = Settings.SmoothnessPercent / 100
                local response = 2 + 28 * (1 - smooth) ^ 2
                local alpha = smooth == 0 and 1 or 1 - math.exp(-response * math.clamp(dt, 0, 0.1))
                local desired = CFrame.lookAt(camera.CFrame.Position, part.Position)
                camera.CFrame = camera.CFrame:Lerp(desired, alpha)
                if Settings.Tracer then
                    local projected, onScreen = camera:WorldToViewportPoint(part.Position)
                    if onScreen and projected.Z > 0 then
                        local center = camera.ViewportSize * 0.5
                        local dx, dy = projected.X - center.X, projected.Y - center.Y
                        local length = math.sqrt(dx * dx + dy * dy)
                        if length > 0.001 then
                            tracer.Position = UDim2.fromOffset(center.X + dx * 0.5, center.Y + dy * 0.5)
                            tracer.Size = UDim2.fromOffset(length, 1)
                            tracer.Rotation, tracer.Visible = math.deg(math.atan2(dy, dx)), true
                        end
                    end
                end
            end
            refreshPlayerEsp(camera); playerEspStatusLabel.Text = playerEspStatus
        end)
        if not frameOk then stop(); warn("Client visuals stopped: " .. tostring(frameError)) end
    end)
    bound = true
end, debug.traceback)

if not ok then stop(); error(failure, 0) end
return { Stop = function() stop() end, SetLootEntries = setLootEntries, SetInventoryWorth = setInventoryWorth }
