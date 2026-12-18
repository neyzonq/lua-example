-- Synthetic Roblox API fixture. Does not emulate rendering or a game server.
-- SOURCE is supplied by run_checks.ps1 from the actual delivered script.
local vectorMethods = {}
local vectorMeta = { __type = "Vector" }
function vectorMeta.__index(value, key)
    if key == "Magnitude" then
        return math.sqrt(value.X * value.X + value.Y * value.Y + value.Z * value.Z)
    end
    return vectorMethods[key]
end
local function vec(x, y, z)
    return setmetatable({ X = x, Y = y, Z = z or 0 }, vectorMeta)
end
function vectorMeta.__sub(a, b) return vec(a.X - b.X, a.Y - b.Y, a.Z - b.Z) end
function vectorMeta.__add(a, b) return vec(a.X + b.X, a.Y + b.Y, a.Z + b.Z) end
function vectorMeta.__mul(a, b) return vec(a.X * b, a.Y * b, a.Z * b) end
function vectorMeta.__eq(a, b) return a.X == b.X and a.Y == b.Y and a.Z == b.Z end
function vectorMethods:Lerp(other, alpha) return self + (other - self) * alpha end
local function dim(xs, xo, ys, yo)
    return { X = { Scale = xs, Offset = xo }, Y = { Scale = ys, Offset = yo } }
end
local colorMeta = { __eq = function(a, b) return a.R == b.R and a.G == b.G and a.B == b.B end }
local function color(r, g, b) return setmetatable({ kind = "Color3", R = r / 255, G = g / 255, B = b / 255 }, colorMeta) end
local function enumGroup(names)
    local group = {}
    for _, name in ipairs(names) do group[name] = { kind = "EnumItem", Name = name, EnumType = group } end
    return group
end
local inputTypes = enumGroup({ "MouseButton1", "MouseButton2", "MouseMovement", "Touch", "Keyboard" })
local keyCodes = enumGroup({ "C", "F", "Insert", "End", "Escape", "Tab", "Left", "Right", "LeftShift", "RightShift", "RightControl", "Unknown", "E", "Q", "Backspace" })

local function signal()
    local event = { connections = {} }
    function event:Connect(callback)
        local connection = { Connected = true, callback = callback }
        function connection:Disconnect() self.Connected = false end
        table.insert(self.connections, connection)
        return connection
    end
    function event:Fire(...)
        for _, connection in ipairs(table.clone(self.connections)) do
            if connection.Connected then connection.callback(...) end
        end
    end
    return event
end

local function fixture()
    local objects, warnings, bindings = {}, {}, {}
    local workspace, failCreation
    local methods, objectMeta = {}, {}
    local function rectangle(object)
        if object.ClassName == "ScreenGui" or not object.Parent then
            local camera = workspace and workspace.CurrentCamera
            local viewport = camera and camera.ViewportSize or vec(800, 600)
            return 0, 0, viewport.X, viewport.Y, 1
        end
        local x, y, w, h, parentScale = rectangle(object.Parent)
        local ownScale = 1
        for _, child in ipairs(object.children) do if child.ClassName == "UIScale" then ownScale = child.Scale end end
        local size, position, anchor = object.Size, object.Position, object.AnchorPoint
        local width = (w * size.X.Scale + size.X.Offset * parentScale) * ownScale
        local height = (h * size.Y.Scale + size.Y.Offset * parentScale) * ownScale
        return x + w * position.X.Scale + position.X.Offset * parentScale - width * anchor.X,
            y + h * position.Y.Scale + position.Y.Offset * parentScale - height * anchor.Y,
            width, height, parentScale * ownScale
    end
    function objectMeta.__index(object, key)
        if key == "AbsolutePosition" or key == "AbsoluteSize" then
            local x, y, w, h = rectangle(object)
            return key == "AbsolutePosition" and vec(x, y) or vec(w, h)
        end
        return methods[key] or object.props[key]
    end
    function objectMeta.__newindex(object, key, value)
        if key == "Parent" then
            local old = object.props.Parent
            if old then
                local index = table.find(old.children, object)
                if index then table.remove(old.children, index) end
            end
            if value then table.insert(value.children, object) end
        end
        object.props[key] = value
    end
    local function new(class)
        if class == failCreation then error("synthetic initialization failure") end
        local object = setmetatable({
            props = { ClassName = class, Name = class, Visible = true, Destroying = signal(),
                Position = dim(0, 0, 0, 0), Size = dim(0, 100, 0, 100), AnchorPoint = vec(0, 0),
                BackgroundTransparency = 0, ZIndex = 1,
            },
            children = {}, attributes = {},
        }, objectMeta)
        if class == "Frame" or class == "TextButton" or class == "TextLabel" or class == "TextBox" or class == "ScrollingFrame" then
            for _, name in ipairs({ "InputBegan", "MouseEnter", "MouseLeave", "SelectionGained", "SelectionLost" }) do object[name] = signal() end
        end
        if class == "BindableEvent" then object.Event = signal() end
        if class == "TextButton" then object.Activated = signal() end
        if class == "TextBox" then object.FocusLost = signal() end
        table.insert(objects, object)
        return object
    end
    function methods:IsA(class)
        return self.ClassName == class or (class == "BasePart" and self.ClassName == "Part")
            or (class == "Model" and self.ClassName == "Tool")
            or (class == "GuiObject" and (self.ClassName == "Frame" or self.ClassName == "TextButton" or self.ClassName == "TextLabel"
                or self.ClassName == "TextBox" or self.ClassName == "ScrollingFrame"))
    end
    function methods:IsDescendantOf(ancestor)
        local parent = self.Parent
        while parent do
            if parent == ancestor then return true end
            parent = parent.Parent
        end
        return false
    end
    function methods:FindFirstChild(name, recursive)
        for _, child in ipairs(self.children) do if child.Name == name then return child end end
        if recursive then
            for _, child in ipairs(self.children) do local found = child:FindFirstChild(name, true); if found then return found end end
        end
    end
    function methods:FindFirstChildOfClass(class)
        for _, child in ipairs(self.children) do if child.ClassName == class then return child end end
    end
    function methods:GetChildren() return table.clone(self.children) end
    function methods:FindFirstChildWhichIsA(class, recursive)
        for _, child in ipairs(self.children) do if child:IsA(class) then return child end end
        if recursive then
            for _, child in ipairs(self.children) do
                local found = child:FindFirstChildWhichIsA(class, true)
                if found then return found end
            end
        end
    end
    function methods:GetPivot()
        local part = self:FindFirstChildWhichIsA("BasePart", true)
        return { Position = self.PivotPosition or (self:IsA("BasePart") and self.Position) or (part and part.Position) or vec(0, 0, 0) }
    end
    function methods:GetBoundingBox()
        local origin = self.BoundsCenter or self:GetPivot().Position
        local angle = self.BoundsYaw or 0
        return { PointToWorldSpace = function(_, point)
            return origin + vec(point.X * math.cos(angle) + point.Z * math.sin(angle), point.Y,
                -point.X * math.sin(angle) + point.Z * math.cos(angle))
        end }, self.BoundsSize or vec(4, 6, 2)
    end
    function methods:WaitForChild(name) return self:FindFirstChild(name) end
    function methods:SetAttribute(key, value) self.attributes[key] = value end
    function methods:GetAttribute(key) return self.attributes[key] end
    function methods:Fire(...) self.Event:Fire(...) end
    function methods:Destroy()
        if self.destroyed then return end
        self.destroyed = true
        self.Destroying:Fire()
        for _, child in ipairs(table.clone(self.children)) do child:Destroy() end
        self.Parent = nil
    end

    workspace = new("Workspace")
    local players = new("Players")
    players.PlayerRemoving = signal()
    local roster = {}
    function players:GetPlayers() return table.clone(roster) end
    local run = {}
    function run:IsClient() return true end
    function run:BindToRenderStep(name, priority, callback) bindings[name] = callback end
    function run:UnbindFromRenderStep(name) bindings[name] = nil end
    local input = {
        InputBegan = signal(), InputChanged = signal(), InputEnded = signal(), WindowFocusReleased = signal(),
        TouchEnabled = false,
    }
    function input:GetFocusedTextBox() return self.focus end
    function input:IsKeyDown() return self.shiftHeld or false end
    local function character(x, y, z, health)
        local model = new("Model"); model.Parent = workspace
        local humanoid = new("Humanoid"); humanoid.Health = health or 100; humanoid.MaxHealth = 100; humanoid.Parent = model
        local head = new("Part"); head.Name = "Head"; head.Position = vec(x, y, z); head.Parent = model
        return model, head
    end
    local function addPlayer(name, team, x, y, z, health)
        local player = new("Player")
        player.Name, player.UserId, player.Team, player.Neutral = name, #roster + 1, team, false
        player.Parent = players
        player.Character = character(x, y, z, health)
        table.insert(roster, player)
        return player
    end
    local own = addPlayer("Local", "Blue", 400, 300, 10)
    players.LocalPlayer = own
    local playerGui = new("PlayerGui"); playerGui.Parent = own
    local teammate = addPlayer("Team", "Blue", 400, 300, 100)
    local enemy = addPlayer("Visible", "Red", 410, 300, 100)
    local blocked = addPlayer("Blocked", "Red", 404, 300, 100)
    addPlayer("Dead", "Red", 400, 300, 100, 0)
    addPlayer("OutsideRadius", "Red", 750, 300, 100)
    addPlayer("Behind", "Red", 400, 300, -100)
    addPlayer("Far", "Red", 400, 300, 2000)
    local wall = new("Part"); wall.Parent = workspace
    function workspace:Raycast(origin, direction)
        if self.blockAll then return { Instance = wall } end
        if direction == blocked.Character:FindFirstChild("Head").Position then
            return { Instance = wall }
        end
        return nil
    end
    local lerps = {}
    local frameMethods = {}
    local function frame(position, target)
        return setmetatable({ Position = position, Target = target }, { __index = frameMethods })
    end
    function frameMethods:Lerp(target, alpha)
        table.insert(lerps, { target = target.Target, alpha = alpha })
        return frame(self.Position, target.Target)
    end
    local function makeCamera()
        local camera = new("Camera")
        camera.CFrame, camera.ViewportSize, camera.CameraType = frame(vec(0, 0, 0)), vec(800, 600), "Custom"
        camera.NearPlaneZ = -0.5
        function camera:WorldToViewportPoint(position)
            if self.failProjection then error("synthetic projection failure") end
            return position, position.X >= 0 and position.X <= 800 and position.Y >= 0
                and position.Y <= 600 and position.Z > 0
        end
        return camera
    end
    workspace.CurrentCamera = makeCamera()
    local guiService = {}
    local services = { Players = players, RunService = run, UserInputService = input, Workspace = workspace, GuiService = guiService }
    local env = setmetatable({
        game = { GetService = function(_, name) return assert(services[name], name) end },
        Instance = { new = new },
        Vector2 = { new = vec },
        Vector3 = { new = vec },
        Color3 = { fromRGB = color },
        UDim2 = { new = dim, fromOffset = function(x, y) return dim(0, x, 0, y) end },
        UDim = { new = function(scale, offset) return { Scale = scale, Offset = offset } end },
        CFrame = { lookAt = frame }, RaycastParams = { new = function() return {} end },
        Font = {
            new = function(family, weight, style) return { kind = "Font", Family = family, Weight = weight, Style = style } end,
            fromEnum = function(value) return { kind = "Font", Family = "synthetic:" .. value, Weight = "Regular", Style = "Normal" } end,
        },
        Enum = {
            HighlightDepthMode = { AlwaysOnTop = "AlwaysOnTop" },
            RaycastFilterType = { Exclude = "Exclude" }, Font = { Gotham = "Gotham", GothamBold = "GothamBold", Roboto = "Roboto", SourceSans = "SourceSans" },
            FontWeight = { Regular = "Regular", Bold = "Bold" }, FontStyle = { Normal = "Normal" },
            ScrollingDirection = { Y = "Y" }, TextTruncate = { AtEnd = "AtEnd" }, ApplyStrokeMode = { Border = "Border" },
            TextXAlignment = { Left = "Left", Center = "Center", Right = "Right" }, TextYAlignment = { Top = "Top" }, CameraType = { Scriptable = "Scriptable" },
            RenderPriority = { Camera = { Value = 200 } },
            UserInputType = inputTypes, KeyCode = keyCodes,
        },
        typeof = function(value)
            if getmetatable(value) == objectMeta then return "Instance" end
            return type(value) == "table" and value.kind or type(value)
        end,
        warn = function(value) table.insert(warnings, value) end,
        task = { wait = function() error("unexpected wait in immediate-signal fixture") end },
    }, { __index = getfenv(0) })
    local state = {
        workspace = workspace, players = players, input = input, own = own, enemy = enemy,
        teammate = teammate, blocked = blocked, gui = playerGui, lerps = lerps, warnings = warnings,
        makeCamera = makeCamera, character = character, guiService = guiService,
    }
    function state:start(source)
        local chunk = assert(loadstring(source or SOURCE, "client_visuals_aim.lua"))
        setfenv(chunk, env)
        self.controller = chunk()
    end
    function state:step(dt)
        for _, callback in pairs(table.clone(bindings)) do callback(dt or 1 / 60) end
    end
    function state:key(key) input.InputBegan:Fire({ KeyCode = keyCodes[key], UserInputType = inputTypes.Keyboard }, false) end
    function state:releaseKey(key) input.InputEnded:Fire({ KeyCode = keyCodes[key], UserInputType = inputTypes.Keyboard }) end
    function state:addEnemy(name, x, y, z) return addPlayer(name, "Red", x, y, z) end
    function state:view(player) return self:find("PlayerEsp_" .. player.UserId) end
    function state:perspectiveCamera()
        local camera = self.makeCamera()
        function camera:WorldToViewportPoint(point)
            if point.Z == 0 then return vec(math.huge, math.huge, 0), false end
            local x, y = self.ViewportSize.X * 0.5 + point.X * 100 / point.Z,
                self.ViewportSize.Y * 0.5 - point.Y * 100 / point.Z
            return vec(x, y, point.Z), point.Z > 0 and x >= 0 and y >= 0 and x <= self.ViewportSize.X and y <= self.ViewportSize.Y
        end
        self.workspace.CurrentCamera = camera
        return camera
    end
    function state:lootPart(name, x, y, z)
        local part = new("Part"); part.Name, part.Position, part.Parent = name, vec(x, y, z), workspace
        return part
    end
    function state:lootModel(name, x, y, z)
        local model = new("Model"); model.Name, model.Parent = name, workspace
        local part = self:lootPart("Mesh", x, y, z); part.Parent = model
        return model, part
    end
    function state:droppedTool(name, x, y, z)
        local tool = new("Tool"); tool.Name, tool.Parent = name, workspace
        local handle = self:lootPart("Handle", x, y, z); handle.Parent = tool
        return tool, handle
    end
    function state:find(name, page)
        local root = page and self.gui:FindFirstChild("Page_" .. page, true) or self.gui
        return assert(root:FindFirstChild(name, true), "missing UI object: " .. name)
    end
    function state:click(name, page)
        if page and not self:find("Page_" .. page).Visible then self:click("Tab_" .. page) end
        self:find(name, page).Activated:Fire()
    end
    function state:createConfig(name)
        self:find("ConfigName", "Configs").Text = name
        self:click("CreateConfig", "Configs")
    end
    function state:dragSlider(key, fraction, page)
        if page and not self:find("Page_" .. page).Visible then self:click("Tab_" .. page) end
        local track = self:find("Slider_" .. key, page):FindFirstChild("Track")
        local position, startingSize = track.AbsolutePosition, track.AbsoluteSize
        local pointer = { UserInputType = inputTypes.MouseButton1, Position = vec(position.X, position.Y + 10) }
        track.InputBegan:Fire(pointer)
        input.InputChanged:Fire({ UserInputType = inputTypes.MouseMovement, Position = vec(position.X + startingSize.X * fraction, position.Y + 10) })
        input.InputEnded:Fire({ UserInputType = inputTypes.MouseButton1 })
    end
    function state:dragPicker(key, channel, number)
        local track = self:find(key .. "Picker"):FindFirstChild("Slider_" .. channel, true):FindFirstChild("Track")
        local position = track.AbsolutePosition
        local pointer = { UserInputType = inputTypes.MouseButton1, Position = vec(position.X, position.Y + 10) }
        track.InputBegan:Fire(pointer)
        input.InputChanged:Fire({ UserInputType = inputTypes.MouseMovement,
            Position = vec(position.X + track.AbsoluteSize.X * number / 255, position.Y + 10) })
        input.InputEnded:Fire({ UserInputType = inputTypes.MouseButton1 })
    end
    function state:failCreation(class) failCreation = class end
    function state:externalSelection()
        local object = new("Frame"); object.Name = "ExistingUserUI"; object.Parent = playerGui
        return object
    end
    function state:menuSnapshot()
        local menu = self:find("Menu")
        local origin = menu.AbsolutePosition
        local items = {}
        local function visit(object)
            if object:IsA("GuiObject") then
                if not object.Visible then return end
                local x, y, w, h, scale = rectangle(object)
                local corner = object:FindFirstChildOfClass("UICorner")
                local stroke = object:FindFirstChildOfClass("UIStroke")
                local radius = corner and math.min(math.min(w, h) * 0.5,
                    math.min(w, h) * corner.CornerRadius.Scale + corner.CornerRadius.Offset * scale) or 0
                table.insert(items, {
                    name = object.Name, x = x - origin.X, y = y - origin.Y, width = w, height = h,
                    background = object.BackgroundColor3, transparency = object.BackgroundTransparency,
                    radius = radius, border = stroke and stroke.Color, borderWidth = stroke and stroke.Thickness * scale,
                    text = object.ClassName == "TextBox" and object.Text == "" and object.PlaceholderText or object.Text,
                    textColor = object.ClassName == "TextBox" and object.Text == "" and object.PlaceholderColor3 or object.TextColor3,
                    fontSize = (object.TextSize or 12) * scale,
                    bold = object.FontFace and object.FontFace.Weight == "Bold" or object.Font == "GothamBold", align = object.TextXAlignment,
                    wrap = object.TextWrapped == true, top = object.TextYAlignment == "Top",
                })
            end
            local children = table.clone(object.children)
            local order = {}; for index, child in ipairs(children) do order[child] = index end
            table.sort(children, function(a, b)
                if a.ZIndex == b.ZIndex then return order[a] < order[b] end
                return a.ZIndex < b.ZIndex
            end)
            for _, child in ipairs(children) do if child:IsA("GuiObject") then visit(child) end end
        end
        visit(menu)
        local function encode(value)
            if type(value) == "string" then
                return '"' .. string.gsub(string.gsub(string.gsub(string.gsub(value, "\\", "\\\\"), '"', '\\"'), "\n", "\\n"), "\r", "\\r") .. '"'
            elseif type(value) == "number" or type(value) == "boolean" then return tostring(value)
            elseif type(value) == "table" then
                local fields = {}
                if #value > 0 then
                    for _, item in ipairs(value) do table.insert(fields, encode(item)) end
                    return "[" .. table.concat(fields, ",") .. "]"
                end
                for key, item in pairs(value) do table.insert(fields, encode(key) .. ":" .. encode(item)) end
                return "{" .. table.concat(fields, ",") .. "}"
            end
            return "null"
        end
        return encode({ width = menu.AbsoluteSize.X, height = menu.AbsoluteSize.Y, items = items })
    end
    function state:hold() input.InputBegan:Fire({ UserInputType = inputTypes.MouseButton2 }, false) end
    function state:release() input.InputEnded:Fire({ UserInputType = inputTypes.MouseButton2 }) end
    function state:highlights()
        local found = {}
        for _, object in ipairs(objects) do
            if object.ClassName == "Highlight" and object.Parent then table.insert(found, object) end
        end
        return found
    end
    function state:lootHighlights()
        local found = {}
        for _, highlight in ipairs(self:highlights()) do if highlight.Name == "Loot" then table.insert(found, highlight) end end
        return found
    end
    function state:assertStopped()
        assert(next(bindings) == nil, "render callback leaked")
        assert(#self.gui.children == 0, "GUI leaked")
        assert(#self:highlights() == 0, "highlights leaked")
        for _, object in ipairs(objects) do
            for _, value in pairs(object.props) do
                if type(value) == "table" and value.connections then
                    for _, connection in ipairs(value.connections) do
                        assert(not connection.Connected, "event connection leaked")
                    end
                end
            end
        end
        for _, event in ipairs({ input.InputBegan, input.InputChanged, input.InputEnded, input.WindowFocusReleased }) do
            for _, connection in ipairs(event.connections) do assert(not connection.Connected) end
        end
        for _, connection in ipairs(players.PlayerRemoving.connections) do assert(not connection.Connected) end
    end
    return state
end

local count = 0
local function test(name, callback)
    callback()
    count = count + 1
    print("passed: " .. name)
end
local function aimFixture()
    local state = fixture(); state:start(); state:key("F"); state:hold()
    return state
end
local function geometryFixture()
    local s = fixture(); s:start(); s:perspectiveCamera()
    for _, player in ipairs(s.players:GetPlayers()) do
        if player ~= s.own and player ~= s.enemy then player.Character:FindFirstChildOfClass("Humanoid").Health = 0 end
    end
    s.enemy.Character:FindFirstChild("Head").Position = vec(0, 0, 10)
    s:click("Check_PlayersEnabled", "Players")
    return s
end

test("startup, chams, team and health filters, aim defaults off", function()
    local s = fixture(); s:start(); s:hold(); s:step()
    assert(#s.lerps == 0)
    assert(#s:highlights() == 4, "expected visible, blocked, outside-radius and behind players")
    for _, highlight in ipairs(s:highlights()) do
        assert(highlight.Adornee ~= s.own.Character and highlight.Adornee ~= s.teammate.Character)
        assert(highlight.DepthMode == "AlwaysOnTop")
    end
    s.controller.Stop(); s:assertStopped()
end)
test("visible nearest target, range/radius/depth rejection and smoothing", function()
    local s = aimFixture(); s:step()
    assert(#s.lerps == 1 and s.lerps[1].target == s.enemy.Character:FindFirstChild("Head").Position)
    assert(math.abs(s.lerps[1].alpha - (1 - math.exp(-13.83 / 60))) < 1e-10)
    s:release(); s:step(); assert(#s.lerps == 1)
    s.controller.Stop(); s:assertStopped()
end)
test("focus loss and text input suppress aiming", function()
    local s = aimFixture(); s.input.WindowFocusReleased:Fire(); s:step(); assert(#s.lerps == 0)
    s:hold(); s.input.focus = {}; s:step(); assert(#s.lerps == 0)
    s.input.focus = nil; s:release(); s:step(); assert(#s.lerps == 0)
    s.controller.Stop(); s:assertStopped()
end)
test("visibility toggle reaches target selection", function()
    local s = aimFixture()
    s:click("Check_VisibilityCheck", "Players")
    s:step(); assert(s.lerps[1].target == s.blocked.Character:FindFirstChild("Head").Position)
    s.controller.Stop(); s:assertStopped()
end)
test("camera replacement, missing camera and cutscene", function()
    local s = aimFixture(); s.workspace.CurrentCamera = nil; s:step(0.25)
    assert(#s.lerps == 0 and #s:highlights() == 0)
    s.workspace.CurrentCamera = s.makeCamera(); s:step(0.25); assert(#s.lerps == 1)
    s.workspace.CurrentCamera.CameraType = "Scriptable"; s:step(); assert(#s.lerps == 1)
    s.controller.Stop(); s:assertStopped()
end)
test("local death and target respawn", function()
    local s = aimFixture()
    s.own.Character:FindFirstChildOfClass("Humanoid").Health = 0
    s:step(); assert(#s.lerps == 0)
    s.own.Character:FindFirstChildOfClass("Humanoid").Health = 100
    s.enemy.Character = s.character(411, 300, 100)
    s:step(0.25); assert(s.lerps[1].target == s.enemy.Character:FindFirstChild("Head").Position)
    local found = false
    for _, highlight in ipairs(s:highlights()) do if highlight.Adornee == s.enemy.Character then found = true end end
    assert(found, "respawned character was not highlighted")
    s.controller.Stop(); s:assertStopped()
end)
test("player removal and Chams toggle destroy highlights", function()
    local s = fixture(); s:start(); local before = #s:highlights()
    s.players.PlayerRemoving:Fire(s.enemy); s.enemy.Parent = nil
    assert(#s:highlights() == before - 1)
    s:key("C"); assert(#s:highlights() == 0)
    s.controller.Stop(); s:assertStopped()
end)
test("End key and repeated Stop clean owned resources", function()
    local s = aimFixture(); s:key("End"); s.controller.Stop(); s:assertStopped()
end)
test("rerun replaces previous instance", function()
    local s = fixture(); s:start(); local previous = s.gui.children[1]
    s:start(); assert(previous.Parent == nil and #s.gui.children == 1)
    s.controller.Stop(); s:assertStopped()
end)
test("runtime failure reports original error and cleans up", function()
    local s = aimFixture(); s.workspace.CurrentCamera.failProjection = true; s:step()
    assert(#s.warnings == 1 and string.find(s.warnings[1], "synthetic projection failure", 1, true))
    s:assertStopped()
end)
test("invalid numeric settings fail before initialization", function()
    for _, replacement in ipairs({ '"bad"', "0", "-1", "math.huge", "(0/0)" }) do
        local s = fixture()
        local source = string.gsub(SOURCE, "RadiusPixels = 120", "RadiusPixels = " .. replacement, 1)
        local ok, problem = pcall(function() s:start(source) end)
        assert(not ok and string.find(tostring(problem), "RadiusPixels", 1, true))
        s:assertStopped()
    end
end)
test("initialization failure cleans partial GUI", function()
    local s = fixture()
    s:failCreation("UIStroke")
    local ok, problem = pcall(function() s:start() end)
    assert(not ok and string.find(tostring(problem), "synthetic initialization failure", 1, true))
    s:assertStopped()
end)
test("sidebar navigation and shared checkbox states", function()
    local s = fixture(); s:start()
    for _, name in ipairs({ "Aim", "Visuals", "Players", "Misc", "Configs" }) do
        s:click("Tab_" .. name)
        for _, other in ipairs({ "Aim", "Visuals", "Players", "Misc", "Configs" }) do
            assert(s:find("Page_" .. other).Visible == (name == other))
            assert(s:find("Tab_" .. other):FindFirstChild("Selected").Visible == (name == other))
        end
    end
    s:click("Tab_Players"); s:click("Check_Chams", "Players")
    assert(#s:highlights() == 0)
    s:click("Tab_Visuals")
    local row = s:find("Check_Chams", "Visuals")
    assert(not row:FindFirstChild("Tick", true).Visible)
    row.MouseEnter:Fire(); assert(row.BackgroundTransparency == 0)
    row.MouseLeave:Fire(); assert(row.BackgroundTransparency == 1)
    row.SelectionGained:Fire(); assert(row.BackgroundTransparency == 0)
    row.SelectionLost:Fire(); assert(row.BackgroundTransparency == 1)
    s:click("Check_Chams", "Visuals"); assert(#s:highlights() == 4)
    s.controller.Stop(); s:assertStopped()
end)
test("radius and smoothness sliders change actual target selection and smoothing", function()
    local s = aimFixture()
    s.enemy.Character:FindFirstChild("Head").Position = vec(450, 300, 100)
    s:dragSlider("RadiusPixels", -0.5, "Players"); s:step(); assert(#s.lerps == 0)
    assert(s:find("AimRadius").Size.X.Offset == 40)
    s:dragSlider("RadiusPixels", 1.5, "Players")
    assert(s:find("AimRadius").Size.X.Offset == 1000)
    s:dragSlider("SmoothnessPercent", 1, "Players"); s:step()
    assert(#s.lerps == 1 and math.abs(s.lerps[1].alpha - (1 - math.exp(-2 / 60))) < 1e-10)
    s.controller.Stop(); s:assertStopped()
end)
test("appearance sliders and color dropdown update existing highlights", function()
    local s = fixture(); s:start(); s:click("Tab_Visuals")
    s:dragSlider("FillTransparency", 0.37, "Visuals")
    s:dragSlider("OutlineTransparency", 0, "Visuals")
    s:click("SelectColor", "Visuals")
    assert(s:find("Options", "Visuals").Visible)
    s:click("Color_Red", "Visuals")
    assert(not s:find("Options", "Visuals").Visible)
    for _, highlight in ipairs(s:highlights()) do
        assert(math.abs(highlight.FillTransparency - 0.37) < 1e-10)
        assert(highlight.OutlineTransparency == 0 and math.abs(highlight.FillColor.R - 235 / 255) < 1e-10)
    end
    s:click("SelectColor", "Visuals"); s:key("RightShift"); s:key("RightShift")
    assert(not s:find("Options", "Visuals").Visible)
    s.controller.Stop(); s:assertStopped()
end)
test("interface toggles and menu scale reach their displayed objects", function()
    local s = aimFixture(); s:click("Tab_Visuals")
    s:click("Check_Watermark", "Visuals"); s:click("Check_Keybinds", "Visuals")
    assert(s:find("Watermark").Visible and s:find("Keybinds").Visible)
    s:step(); assert(s:find("AimRadius").Visible)
    s:click("Check_ShowRadius", "Visuals"); s:step(); assert(not s:find("AimRadius").Visible)
    s:click("Tab_Misc"); s:dragSlider("Scale", 0, "Misc")
    assert(math.abs(s:find("MenuScale").Scale - 0.65) < 1e-10)
    s.controller.Stop(); s:assertStopped()
end)
test("menu drag, release, viewport fit and focus loss", function()
    local s = fixture(); s:start()
    local menu, header = s:find("Menu"), s:find("DragHeader")
    local pointer = { UserInputType = inputTypes.MouseButton1, Position = vec(300, 100) }
    header.InputBegan:Fire(pointer)
    s.input.InputChanged:Fire({ UserInputType = inputTypes.MouseMovement, Position = vec(10000, 10000) })
    assert(menu.AbsolutePosition.X >= 6 and menu.AbsolutePosition.Y >= 6)
    assert(menu.AbsolutePosition.X + menu.AbsoluteSize.X <= 794)
    s.input.InputEnded:Fire({ UserInputType = inputTypes.MouseButton1 })
    local last = menu.Position.X.Offset
    s.input.InputChanged:Fire({ UserInputType = inputTypes.MouseMovement, Position = vec(-10000, -10000) })
    assert(menu.Position.X.Offset == last)
    header.InputBegan:Fire(pointer); s.input.WindowFocusReleased:Fire()
    s.input.InputChanged:Fire({ UserInputType = inputTypes.MouseMovement, Position = vec(300, 100) })
    assert(menu.Position.X.Offset == last)
    s.workspace.CurrentCamera.ViewportSize = vec(320, 240); s:step()
    assert(menu.AbsolutePosition.X >= 6 and menu.AbsolutePosition.Y >= 6)
    assert(menu.AbsolutePosition.X + menu.AbsoluteSize.X <= 314)
    assert(menu.AbsolutePosition.Y + menu.AbsoluteSize.Y <= 234)
    s.controller.Stop(); s:assertStopped()
end)
test("touch slider ignores unrelated pointers and stops on matching release", function()
    local s = fixture(); s:start()
    s:click("Tab_Players")
    local track = s:find("Slider_RadiusPixels", "Players"):FindFirstChild("Track")
    local pos, size = track.AbsolutePosition, track.AbsoluteSize
    local own = { UserInputType = inputTypes.Touch, Position = vec(pos.X, pos.Y) }
    track.InputBegan:Fire(own)
    s.input.InputChanged:Fire({ UserInputType = inputTypes.Touch, Position = vec(pos.X + size.X, pos.Y) })
    assert(s:find("AimRadius").Size.X.Offset == 40)
    own.Position = vec(pos.X + size.X, pos.Y); s.input.InputChanged:Fire(own)
    assert(s:find("AimRadius").Size.X.Offset == 1000)
    s.input.InputEnded:Fire(own)
    own.Position = pos; s.input.InputChanged:Fire(own)
    assert(s:find("AimRadius").Size.X.Offset == 1000)
    s.controller.Stop(); s:assertStopped()
end)
test("session profile save/change/load restores settings and interface", function()
    local s = fixture(); s:start(); s:click("Tab_Configs")
    assert(not s:find("LoadProfile", "Configs").Active)
    s:click("LoadProfile", "Configs"); assert(s:find("ProfileStatus", "Configs").Text == "No configs created.")
    s:click("Tab_Visuals"); s:dragSlider("FillTransparency", 0.8, "Visuals")
    s:click("Check_Watermark", "Visuals")
    s:click("Tab_Players"); s:dragSlider("RadiusPixels", 0.5, "Players")
    s:createConfig("Baseline")
    assert(s:find("LoadProfile", "Configs").Active)
    s:click("ResetDefaults", "Configs")
    assert(s:find("AimRadius").Size.X.Offset == 240 and not s:find("Watermark").Visible)
    s:click("LoadProfile", "Configs")
    assert(s:find("AimRadius").Size.X.Offset == 520 and s:find("Watermark").Visible)
    for _, highlight in ipairs(s:highlights()) do assert(math.abs(highlight.FillTransparency - 0.8) < 1e-10) end
    assert(s:find("ProfileStatus", "Configs").Text == "Config loaded.")
    s.controller.Stop(); s:assertStopped()
end)
test("keyboard focus, arrows, Escape and Stop preserve existing UI selection", function()
    local s = fixture(); s:start()
    local original = s:externalSelection(); s.guiService.SelectedObject = original
    s:key("Tab"); assert(s.guiService.SelectedObject.Name == "Tab_Aim")
    s:click("Tab_Players")
    s:key("Tab")
    s.guiService.SelectedObject = s:find("Slider_RadiusPixels", "Players"):FindFirstChild("Track")
    s:key("Right"); assert(s:find("AimRadius").Size.X.Offset == 242)
    s.input.InputBegan:Fire({ KeyCode = keyCodes.Escape, UserInputType = inputTypes.Keyboard }, true)
    assert(not s:find("Menu").Visible and s.guiService.SelectedObject == original)
    s:key("RightShift"); s:key("Tab"); s:key("End")
    assert(s.guiService.SelectedObject == original and original.Parent == s.gui)
    original:Destroy(); s:assertStopped()
end)
test("invalid transparency and interface scale are rejected before initialization", function()
    for _, replacement in ipairs({ '"bad"', "-0.1", "1.1", "(0/0)" }) do
        local s = fixture()
        local source = string.gsub(SOURCE, "FillTransparency = 0.55", "FillTransparency = " .. replacement, 1)
        assert(not pcall(function() s:start(source) end)); s:assertStopped()
    end
    local s = fixture()
    local source = string.gsub(SOURCE, "Scale = 0.95", 'Scale = "bad"', 1)
    assert(not pcall(function() s:start(source) end)); s:assertStopped()
end)
test("Unload button removes menu, visuals and all menu event handlers", function()
    local s = fixture(); s:start(); s:click("Tab_Misc"); s:click("Unload", "Misc"); s:assertStopped()
end)
test("new defaults and original outer frame are preserved", function()
    local s = fixture(); s:start(); s:step()
    assert(s:find("Menu").Size.X.Offset == 650 and s:find("Menu").Size.Y.Offset == 496)
    assert(s:find("Sidebar").Size.X.Offset == 146)
    assert(s:find("Menu").BackgroundColor3 == color(10, 13, 11))
    assert(s:find("Menu").ZIndex == 2 and s:find("Page_Aim").Visible)
    assert(s:find("AimRadius").Size.X.Offset == 240 and s:find("AimRadius").Visible)
    assert(s:find("Slider_SmoothnessPercent", "Aim"):FindFirstChild("Value").Text == "35%")
    assert(s:find("AimBinding", "Aim"):FindFirstChild("Caption").Text == "MB2")
    s.controller.Stop(); s:assertStopped()
end)
test("sticky target resists closer enemies, follows beyond acquisition FOV, releases on death", function()
    local s = aimFixture(); s:step()
    local original = s.enemy.Character:FindFirstChild("Head")
    local other = s:addEnemy("NewEnemy", 402, 300, 100)
    s:step(); assert(s.lerps[#s.lerps].target == original.Position)
    original.Position = vec(600, 300, 100)
    s:step(); assert(s.lerps[#s.lerps].target == original.Position)
    s.enemy.Character:FindFirstChildOfClass("Humanoid").Health = 0
    s:step(); assert(s.lerps[#s.lerps].target == other.Character:FindFirstChild("Head").Position)
    other.Character:FindFirstChild("Head").Position = vec(402, 300, 2000)
    local countBefore = #s.lerps; s:step(); assert(#s.lerps == countBefore)
    s.controller.Stop(); s:assertStopped()
end)
test("sticky occlusion pauses without changing ownership and toggle permits nearest selection", function()
    local s = aimFixture(); s:step()
    local original = s.enemy.Character:FindFirstChild("Head")
    local other = s:addEnemy("NewEnemy", 402, 300, 100)
    s.workspace.blockAll = true; s:step(); assert(#s.lerps == 1)
    s.workspace.blockAll = false; s:step(); assert(s.lerps[#s.lerps].target == original.Position)
    s:click("Check_StickyTarget", "Aim"); s:step()
    assert(s.lerps[#s.lerps].target == other.Character:FindFirstChild("Head").Position)
    s.controller.Stop(); s:assertStopped()
end)
test("rebind captures a keyboard key, rejects reserved keys and respects text focus", function()
    local s = fixture(); s:start(); s:key("F")
    s:click("AimBinding", "Aim"); s:key("F")
    assert(s:find("AimBinding", "Aim"):GetAttribute("Capturing"))
    s.input.focus = {}; s:key("E"); assert(s:find("AimBinding", "Aim"):GetAttribute("Capturing"))
    s.input.focus = nil; s:key("E")
    assert(s:find("AimBinding", "Aim"):FindFirstChild("Caption").Text == "E")
    s:hold(); s:step(); assert(#s.lerps == 0)
    s:key("E"); s:step(); assert(#s.lerps == 1)
    s:releaseKey("E"); s:step(); assert(#s.lerps == 1)
    s:click("AimBinding", "Aim"); s:key("Escape")
    assert(s:find("Menu").Visible and s:find("AimBinding", "Aim"):FindFirstChild("Caption").Text == "E")
    s.controller.Stop(); s:assertStopped()
end)
test("zero smoothness snaps and higher percentages produce smaller movement", function()
    local s = aimFixture()
    local alphas = {}
    for _, percent in ipairs({ 0, 20, 90, 100 }) do
        s:dragSlider("SmoothnessPercent", percent / 100, "Aim"); s:step()
        table.insert(alphas, s.lerps[#s.lerps].alpha)
    end
    assert(alphas[1] == 1 and alphas[2] > alphas[3] and alphas[3] > alphas[4] and alphas[4] > 0)
    s:dragSlider("SmoothnessPercent", 0.35, "Aim")
    s:step(1 / 30); local combined = 1 - s.lerps[#s.lerps].alpha
    s:step(1 / 60); local half = 1 - s.lerps[#s.lerps].alpha
    assert(math.abs(combined - half * half) < 1e-10)
    s.controller.Stop(); s:assertStopped()
end)
test("mobile lock works without mouse hold and clears on focus loss or master disable", function()
    local s = fixture(); s.input.TouchEnabled = true; s:start()
    assert(not s:find("MobileLock").Visible)
    s:click("Check_MobileLockButton", "Aim"); assert(s:find("MobileLock").Visible)
    s:click("MobileLock"); s:step(); assert(#s.lerps == 0)
    s:key("F"); s:click("MobileLock"); s:step(); assert(#s.lerps == 1)
    assert(s:find("MobileLock"):FindFirstChild("Caption").Text == "LOCK ON")
    s:click("MobileLock"); s:step(); assert(#s.lerps == 1)
    s:click("MobileLock"); s.input.WindowFocusReleased:Fire(); s:step(); assert(#s.lerps == 1)
    assert(s:find("MobileLock"):FindFirstChild("Caption").Text == "LOCK OFF")
    s:click("MobileLock"); s:key("F"); s:key("F"); s:step(); assert(#s.lerps == 1)
    s.controller.Stop(); s:assertStopped()
end)
test("desktop clients do not expose or activate the mobile button", function()
    local s = fixture(); s:start(); s:key("F"); s:click("Check_MobileLockButton", "Aim")
    assert(not s:find("MobileLock").Visible)
    s:click("MobileLock"); s:step(); assert(#s.lerps == 0)
    s.controller.Stop(); s:assertStopped()
end)
test("RGB picker keeps popup open and FOV/Tracer colors independent from Chams", function()
    local s = fixture(); s:start()
    s:click("Pick_FovColor", "Aim")
    s:dragPicker("FovColor", "Red", 17); s:dragPicker("FovColor", "Green", 45); s:dragPicker("FovColor", "Blue", 239)
    assert(s:find("FovColorPicker").Visible)
    assert(s:find("AimRadius"):FindFirstChildOfClass("UIStroke").Color == color(17, 45, 239))
    s:click("Pick_TracerColor", "Aim")
    assert(not s:find("FovColorPicker").Visible and s:find("TracerColorPicker").Visible)
    s:dragPicker("TracerColor", "Red", 1)
    assert(s:find("TargetTracer").BackgroundColor3 == color(1, 255, 255))
    assert(s:find("AimRadius"):FindFirstChildOfClass("UIStroke").Color == color(17, 45, 239))
    for _, highlight in ipairs(s:highlights()) do assert(highlight.FillColor == color(65, 220, 255)) end
    s:key("RightShift"); assert(not s:find("TracerColorPicker").Visible and s:find("Menu").ZIndex == 2)
    s.controller.Stop(); s:assertStopped()
end)
test("tracer reaches the current projected target and disappears on release or death", function()
    local s = aimFixture(); s:click("Check_Tracer", "Aim"); s:step()
    local line = s:find("TargetTracer")
    assert(line.Visible and line.Position.X.Offset == 405 and line.Position.Y.Offset == 300)
    assert(line.Size.X.Offset == 10 and line.Rotation == 0)
    s:release(); s:step(); assert(not line.Visible)
    s:hold(); s.enemy.Character:FindFirstChildOfClass("Humanoid").Health = 0
    s:step(); assert(not line.Visible)
    s.controller.Stop(); s:assertStopped()
end)
test("game-specific controls are explicitly unavailable without fabricated handlers", function()
    local s = fixture(); s:start()
    for _, name in ipairs({ "NoRecoil", "NoSpread", "FullAuto", "InstantEquip", "RapidFire", "AutoFire", "ShootKnocked", "AutoFireUsesFov", "LockWhileAiming" }) do
        local control = s:find(name, "Aim")
        assert(not control.Active and not control.Selectable and control:GetAttribute("UnavailableReason"))
        assert(#control.Activated.connections == 0)
    end
    for _, name in ipairs({ "FireRate", "AutoFireDistance" }) do assert(s:find(name, "Aim"):GetAttribute("UnavailableReason")) end
    s.controller.Stop(); s:assertStopped()
end)
test("session profile restores the new key, color, smoothness and sticky setting", function()
    local s = fixture(); s:start(); s:click("AimBinding", "Aim"); s:key("E")
    s:dragSlider("SmoothnessPercent", 0.6, "Aim"); s:click("Check_StickyTarget", "Aim")
    s:click("Pick_FovColor", "Aim"); s:dragPicker("FovColor", "Blue", 17)
    s:createConfig("Aim options"); s:click("ResetDefaults", "Configs")
    s:click("LoadProfile", "Configs"); s:click("Tab_Aim")
    assert(s:find("AimBinding", "Aim"):FindFirstChild("Caption").Text == "E")
    assert(s:find("Slider_SmoothnessPercent", "Aim"):FindFirstChild("Value").Text == "60%")
    assert(not s:find("Check_StickyTarget", "Aim"):FindFirstChild("Tick", true).Visible)
    assert(math.abs(s:find("AimRadius"):FindFirstChildOfClass("UIStroke").Color.B - 17 / 255) < 1e-10)
    s.controller.Stop(); s:assertStopped()
end)
test("invalid smoothness and non-enum bindings fail before initialization", function()
    for _, value in ipairs({ '"bad"', "-1", "101", "(0/0)", "math.huge" }) do
        local s = fixture()
        local source = string.gsub(SOURCE, "SmoothnessPercent = 35", "SmoothnessPercent = " .. value, 1)
        assert(not pcall(function() s:start(source) end)); s:assertStopped()
    end
    for _, value in ipairs({ '"MB2"', "Enum.KeyCode.Unknown", "Enum.KeyCode.F" }) do
        local s = fixture()
        local source = string.gsub(SOURCE, "AimKey = Enum.UserInputType.MouseButton2", "AimKey = " .. value, 1)
        assert(not pcall(function() s:start(source) end)); s:assertStopped()
    end
end)
test("binding capture can be cancelled by menu close and End still stops the script", function()
    local s = fixture(); s:start(); s:click("AimBinding", "Aim"); s:key("RightShift"); s:key("RightShift")
    assert(not s:find("AimBinding", "Aim"):GetAttribute("Capturing"))
    assert(s:find("AimBinding", "Aim"):FindFirstChild("Caption").Text == "MB2")
    s:click("AimBinding", "Aim"); s:key("E")
    assert(s:find("Binding2", "Misc").Text == "Aim (hold)          E")
    s:click("AimBinding", "Aim"); s:key("End"); s:assertStopped()
end)
test("Loot ESP defaults, optional bind and original outer frame", function()
    local s = fixture(); s:start(); s:click("Tab_Visuals")
    assert(s:find("LootBinding", "Visuals"):FindFirstChild("Caption").Text == "None")
    assert(s:find("Slider_LootMaxDistance", "Visuals"):FindFirstChild("Value").Text == "300 st")
    assert(s:find("Slider_LootMinValue", "Visuals"):FindFirstChild("Value").Text == "0")
    assert(s:find("Pick_LootColor", "Visuals").BackgroundColor3 == color(80, 230, 110))
    assert(not s:find("Check_LootEnabled", "Visuals"):FindFirstChild("Tick", true).Visible)
    assert(s:find("Menu").Size.X.Offset == 650 and s:find("Menu").Size.Y.Offset == 496)
    s.controller.Stop(); s:assertStopped()
end)
test("automatic loot shows dropped Tools through walls and ignores scenery and held Tools", function()
    local s = fixture(); s:start()
    local tool, handle = s:droppedTool("Dropped", 100, 0, 0)
    local held = s:droppedTool("Equipped", 90, 0, 0); held.Parent = s.own.Character
    s:lootPart("Gold decoration", 80, 0, 0):SetAttribute("Value", 99999)
    assert(#s:lootHighlights() == 0)
    s:click("Check_LootEnabled", "Visuals")
    assert(#s:lootHighlights() == 1 and s:lootHighlights()[1].Adornee == handle)
    assert(s:lootHighlights()[1].DepthMode == "AlwaysOnTop")
    assert(s:lootHighlights()[1].FillColor == color(80, 230, 110))
    assert(string.find(s:find("LootStatus", "Visuals").Text, "prices unknown", 1, true))
    tool.Parent = s.own.Character; s:step(0.25); assert(#s:lootHighlights() == 0)
    s.controller.Stop(); s:assertStopped()
end)
test("loot distance is inclusive and updates while items move or camera disappears", function()
    local s = fixture(); s:start()
    local _, near = s:droppedTool("Boundary", 300, 0, 0)
    local _, far = s:droppedTool("Far", 300.01, 0, 0)
    s:click("Check_LootEnabled", "Visuals"); assert(#s:lootHighlights() == 1)
    assert(s:lootHighlights()[1].Adornee == near)
    s:dragSlider("LootMaxDistance", (500 - 10) / 2990, "Visuals"); assert(#s:lootHighlights() == 2)
    far.Position = vec(501, 0, 0); s:step(0.25); assert(#s:lootHighlights() == 1)
    near:Destroy(); s:step(0.25); assert(#s:lootHighlights() == 0)
    s.workspace.CurrentCamera = nil; s:step(0.25)
    assert(s:find("LootStatus", "Visuals").Text == "Waiting for camera")
    s.controller.Stop(); s:assertStopped()
end)
test("unknown Tool prices are not replaced with guessed attributes or zero", function()
    local s = fixture(); s:start()
    local tool, handle = s:droppedTool("Expensive", 100, 0, 0)
    tool:SetAttribute("Price", 999999); handle:SetAttribute("Value", 999999)
    s:click("Check_LootEnabled", "Visuals"); assert(#s:lootHighlights() == 1)
    s:dragSlider("LootMinValue", 0.00001, "Visuals"); assert(#s:lootHighlights() == 0)
    assert(s:find("LootStatus", "Visuals").Text == "Unknown Tool prices excluded")
    s.controller.Stop(); s:assertStopped()
end)
test("explicit loot supports parts, models, real zero and inclusive minimum values", function()
    local s = fixture(); s:start()
    local part = s:lootPart("Part", 100, 0, 0)
    local model = s:lootModel("Model", 120, 0, 0)
    local zero = s:lootPart("Zero", 90, 0, 0)
    local unknown = s:lootPart("Unknown", 70, 0, 0)
    s.controller.SetLootEntries({ { Object = part, Value = 1000 }, { Object = model, Value = 999 },
        { Object = zero, Value = 0 }, { Object = unknown } })
    s:click("Check_LootEnabled", "Visuals"); assert(#s:lootHighlights() == 4)
    s:dragSlider("LootMinValue", 0.01, "Visuals")
    assert(#s:lootHighlights() == 1 and s:lootHighlights()[1].Adornee == part)
    s.controller.Stop(); s:assertStopped()
end)
test("explicit source replaces auto discovery, owns snapshots and distinguishes empty from auto", function()
    local s = fixture(); s:start(); s:droppedTool("Auto", 100, 0, 0)
    local part = s:lootPart("Explicit", 120, 0, 0)
    local entry = { Object = part, Value = 1000 }
    local list = { entry }; s.controller.SetLootEntries(list)
    entry.Value, list[1] = -1, nil
    s:click("Check_LootEnabled", "Visuals"); s:dragSlider("LootMinValue", 0.01, "Visuals")
    assert(#s:lootHighlights() == 1 and s:lootHighlights()[1].Adornee == part)
    s.controller.SetLootEntries({}); assert(#s:lootHighlights() == 0)
    assert(s:find("LootStatus", "Visuals").Text == "Visible: 0 / eligible: 0")
    s:dragSlider("LootMinValue", 0, "Visuals"); s.controller.SetLootEntries(nil)
    assert(#s:lootHighlights() == 1 and s:lootHighlights()[1].Adornee ~= part)
    s.controller.Stop(); s:assertStopped()
end)
test("invalid loot data fails atomically before lookups or arithmetic", function()
    local s = fixture(); s:start(); local part = s:lootPart("Valid", 10, 0, 0)
    s.controller.SetLootEntries({ { Object = part, Value = 10 } })
    s:click("Check_LootEnabled", "Visuals")
    local badInputs = { false, "bad", { [2] = { Object = part } }, { [1.5] = { Object = part } },
        { { Object = {} } }, { { Object = s.gui } }, { { Object = part, Value = "100" } },
        { { Object = part, Value = -1 } }, { { Object = part, Value = 0 / 0 } },
        { { Object = part, Value = math.huge } }, { { Object = part, Price = 100 } },
        { { Object = part }, { Object = part } }, { [1001] = { Object = part } },
        setmetatable({}, { __index = function() error("must not execute") end }) }
    for _, input in ipairs(badInputs) do
        assert(not pcall(s.controller.SetLootEntries, input))
        assert(#s:lootHighlights() == 1 and s:lootHighlights()[1].Adornee == part)
    end
    s.controller.Stop(); s:assertStopped()
    assert(not pcall(s.controller.SetLootEntries, {}))
end)
test("loot RGB recolors existing highlights independently", function()
    local s = fixture(); s:start(); s:droppedTool("Auto", 100, 0, 0)
    s:click("Check_LootEnabled", "Visuals"); local previous = s:lootHighlights()[1]
    s:click("Pick_LootColor", "Visuals"); s:dragPicker("LootColor", "Red", 17)
    assert(s:find("LootColorPicker").Visible and s:find("LootColorPicker"):FindFirstChild("Heading").Text == "LOOT COLOR")
    assert(s:lootHighlights()[1] == previous and previous.FillColor == color(17, 230, 110))
    assert(s:find("AimRadius"):FindFirstChildOfClass("UIStroke").Color == color(235, 115, 145))
    s.controller.Stop(); s:assertStopped()
end)
test("optional loot key toggles, rejects Aim conflicts, ignores chat and clears to None", function()
    local s = fixture(); s:start(); s:droppedTool("Auto", 100, 0, 0)
    s:click("LootBinding", "Visuals"); s:hold()
    assert(s:find("LootBinding", "Visuals"):GetAttribute("Capturing"))
    s:key("E"); s:key("E"); assert(#s:lootHighlights() == 1)
    s.input.focus = {}; s:key("E"); assert(#s:lootHighlights() == 1)
    s.input.focus = nil; s:key("E"); assert(#s:lootHighlights() == 0)
    s:click("AimBinding", "Aim"); s:key("E"); assert(s:find("AimBinding", "Aim"):GetAttribute("Capturing"))
    s:key("Escape"); s:click("LootBinding", "Visuals"); s:key("Backspace")
    assert(s:find("LootBinding", "Visuals"):FindFirstChild("Caption").Text == "None")
    s:key("E"); assert(#s:lootHighlights() == 0)
    s.controller.Stop(); s:assertStopped()
end)
test("loot cap keeps closest objects and reports truncation", function()
    local s = fixture(); s:start()
    for distance = 150, 1, -1 do s:droppedTool("Item" .. distance, distance, 0, 0) end
    s:click("Check_LootEnabled", "Visuals"); assert(#s:lootHighlights() == 128)
    for _, highlight in ipairs(s:lootHighlights()) do assert(highlight.Adornee.Position.X <= 128) end
    assert(string.find(s:find("LootStatus", "Visuals").Text, "capped", 1, true))
    s.controller.Stop(); s:assertStopped()
end)
test("profile round trip restores loot enabled, range, threshold, color and optional key", function()
    local s = fixture(); s:start(); local part = s:lootPart("Valued", 700, 0, 0)
    s.controller.SetLootEntries({ { Object = part, Value = 1000 } })
    s:click("Check_LootEnabled", "Visuals")
    s:dragSlider("LootMaxDistance", (900 - 10) / 2990, "Visuals")
    s:dragSlider("LootMinValue", 0.005, "Visuals")
    s:click("LootBinding", "Visuals"); s:key("E")
    s:click("Pick_LootColor", "Visuals"); s:dragPicker("LootColor", "Blue", 17)
    s:createConfig("Loot options"); s:click("ResetDefaults", "Configs"); assert(#s:lootHighlights() == 0)
    s:click("LoadProfile", "Configs"); assert(#s:lootHighlights() == 1)
    assert(s:lootHighlights()[1].FillColor == color(80, 230, 17))
    assert(s:find("Slider_LootMaxDistance", "Visuals"):FindFirstChild("Value").Text == "900 st")
    assert(s:find("Slider_LootMinValue", "Visuals"):FindFirstChild("Value").Text == "500")
    assert(s:find("LootBinding", "Visuals"):FindFirstChild("Caption").Text == "E")
    s.controller.Stop(); s:assertStopped()
end)
test("invalid loot settings are rejected before initialization", function()
    for _, value in ipairs({ '"bad"', "-1", "(0/0)", "math.huge" }) do
        local s = fixture()
        local source = string.gsub(SOURCE, "LootMinValue = 0", "LootMinValue = " .. value, 1)
        assert(not pcall(function() s:start(source) end)); s:assertStopped()
    end
    for _, value in ipairs({ '"E"', "Enum.KeyCode.F", "Enum.UserInputType.MouseButton2" }) do
        local s = fixture()
        local source = string.gsub(SOURCE, "LootKey = false", "LootKey = " .. value, 1)
        assert(not pcall(function() s:start(source) end)); s:assertStopped()
    end
end)
test("color dropdown overlays the lower Loot card and restores stacking when closed", function()
    local s = fixture(); s:start(); s:click("SelectColor", "Visuals")
    local general = s:find("Page_Visuals"):FindFirstChild("General")
    local loot = s:find("LootEsp", "Visuals")
    assert(general.ZIndex > loot.ZIndex and s:find("Options", "Visuals").Visible)
    s:click("Color_Red", "Visuals"); assert(general.ZIndex == loot.ZIndex)
    s.controller.Stop(); s:assertStopped()
end)
test("player ESP defaults and all requested control colors", function()
    local s = fixture(); s:start(); s:click("Tab_Players")
    assert(#s:find("PlayerEspLayer").children == 0)
    assert(s:find("PlayersBinding", "Players"):FindFirstChild("Caption").Text == "None")
    for _, field in ipairs({ "PlayerBox", "PlayerName", "PlayerHealthBar", "PlayerDistance", "PlayerWeapon", "PlayerInventoryWorth" }) do
        assert(s:find("Check_" .. field, "Players"):FindFirstChild("Tick", true).Visible)
    end
    for _, field in ipairs({ "PlayersEnabled", "PlayerCornerBox", "PlayerBoxFill" }) do
        assert(not s:find("Check_" .. field, "Players"):FindFirstChild("Tick", true).Visible)
    end
    assert(s:find("Pick_PlayerBoxColor", "Players").BackgroundColor3 == color(255,255,255))
    assert(s:find("Pick_PlayerNameColor", "Players").BackgroundColor3 == color(255,255,255))
    assert(s:find("Pick_PlayerDistanceColor", "Players").BackgroundColor3 == color(200,200,200))
    assert(s:find("Pick_PlayerWeaponColor", "Players").BackgroundColor3 == color(200,200,200))
    assert(s:find("Pick_PlayerWorthColor", "Players").BackgroundColor3 == color(110,230,110))
    assert(s:find("Menu").Size.X.Offset == 650 and s:find("Menu").Size.Y.Offset == 496)
    s.controller.Stop(); s:assertStopped()
end)
test("player ESP renders enemies through occlusion and excludes local, dead, team and behind-camera players", function()
    local s = fixture(); s:start(); s.workspace.blockAll = true
    s.enemy.DisplayName = "Different nickname"
    s:click("Check_PlayersEnabled", "Players")
    assert(#s:find("PlayerEspLayer").children == 3)
    local view = s:view(s.enemy)
    assert(view:FindFirstChild("Name").Text == "Visible")
    assert(view:FindFirstChild("Distance").Text == "518 studs")
    assert(view:FindFirstChild("Weapon").Text == "Weapon: N/A")
    assert(view:FindFirstChild("Worth").Text == "Worth: N/A")
    assert(view.Position.X.Offset == 408 and view.Position.Y.Offset == 297)
    assert(view.Size.X.Offset == 4 and view.Size.Y.Offset == 6)
    s.controller.Stop(); s:assertStopped()
end)
test("full and corner boxes are exclusive and fill remains independent", function()
    local s = fixture(); s:start(); s:click("Check_PlayersEnabled", "Players")
    local view = s:view(s.enemy)
    assert(view:FindFirstChild("Box").Visible and not view:FindFirstChild("Corners").Visible)
    s:click("Check_PlayerCornerBox", "Players")
    assert(not view:FindFirstChild("Box").Visible and view:FindFirstChild("Corners").Visible)
    assert(#view:FindFirstChild("Corners").children == 8)
    s:click("Check_PlayerBoxFill", "Players")
    assert(view:FindFirstChild("Fill").Visible and view:FindFirstChild("Fill").BackgroundTransparency == 0.85)
    s:dragSlider("PlayerFillTransparency", 0.5, "Players")
    assert(view:FindFirstChild("Fill").BackgroundTransparency == 0.5)
    s:click("Check_PlayerBox", "Players")
    assert(view:FindFirstChild("Box").Visible and not view:FindFirstChild("Corners").Visible)
    assert(view:FindFirstChild("Fill").Visible)
    s.controller.Stop(); s:assertStopped()
end)
test("each player overlay component can be disabled independently", function()
    local s = fixture(); s:start(); s:click("Check_PlayersEnabled", "Players")
    local view = s:view(s.enemy)
    for _, item in ipairs({ { "PlayerName", "Name" }, { "PlayerHealthBar", "HealthBar" }, { "PlayerDistance", "Distance" },
        { "PlayerWeapon", "Weapon" }, { "PlayerInventoryWorth", "Worth" } }) do
        s:click("Check_" .. item[1], "Players"); assert(not view:FindFirstChild(item[2]).Visible)
        assert(view:FindFirstChild("Box").Visible)
        s:click("Check_" .. item[1], "Players"); assert(view:FindFirstChild(item[2]).Visible)
    end
    s.controller.Stop(); s:assertStopped()
end)
test("all five player color pickers update existing overlay components", function()
    local s = fixture(); s:start(); s:click("Check_PlayersEnabled", "Players")
    for _, key in ipairs({ "PlayerBoxColor", "PlayerNameColor", "PlayerDistanceColor", "PlayerWeaponColor", "PlayerWorthColor" }) do
        s:click("Pick_" .. key, "Players"); s:dragPicker(key, "Red", 17)
    end
    local view = s:view(s.enemy)
    assert(view:FindFirstChild("Box"):FindFirstChild("Outline").Color == color(17,255,255))
    assert(view:FindFirstChild("Name").TextColor3 == color(17,255,255))
    assert(view:FindFirstChild("Distance").TextColor3 == color(17,200,200))
    assert(view:FindFirstChild("Weapon").TextColor3 == color(17,200,200))
    assert(view:FindFirstChild("Worth").TextColor3 == color(17,230,110))
    for _, highlight in ipairs(s:highlights()) do assert(highlight.FillColor == color(65,220,255)) end
    s.controller.Stop(); s:assertStopped()
end)
test("health bar follows health and validates its denominator", function()
    local s = fixture(); s:start(); s:click("Check_PlayersEnabled", "Players")
    local hum = s.enemy.Character:FindFirstChildOfClass("Humanoid")
    hum.Health = 50; s:step()
    local bar = s:view(s.enemy):FindFirstChild("HealthBar")
    assert(bar.Visible and bar:FindFirstChild("HealthFill").Size.Y.Scale == 0.5)
    assert(bar:FindFirstChild("HealthFill").BackgroundColor3 == color(127,110,75))
    hum.MaxHealth = 0; s:step(); assert(not bar.Visible)
    hum.MaxHealth, hum.Health = 100, 200; s:step()
    assert(bar.Visible and bar:FindFirstChild("HealthFill").Size.Y.Scale == 1)
    s.controller.Stop(); s:assertStopped()
end)
test("weapon text follows the equipped standard Tool without inventing inventory prices", function()
    local s = fixture(); s:start(); s:click("Check_PlayersEnabled", "Players")
    local tool = s:droppedTool("Test Rifle", 0,0,0)
    tool.Parent = s.enemy.Character; tool:SetAttribute("Price", 99999); s:step()
    assert(s:view(s.enemy):FindFirstChild("Weapon").Text == "Weapon: Test Rifle")
    assert(s:view(s.enemy):FindFirstChild("Worth").Text == "Worth: N/A")
    tool.Parent = s.workspace; s:step()
    assert(s:view(s.enemy):FindFirstChild("Weapon").Text == "Weapon: N/A")
    s.controller.Stop(); s:assertStopped()
end)
test("inventory worth distinguishes unknown and zero and rejects invalid updates atomically", function()
    local s = fixture(); s:start(); s:click("Check_PlayersEnabled", "Players")
    s.controller.SetInventoryWorth(s.enemy, 0)
    assert(s:view(s.enemy):FindFirstChild("Worth").Text == "Worth: 0")
    s.controller.SetInventoryWorth(s.enemy, 12500)
    for _, value in ipairs({ false, "bad", -1, 0/0, math.huge }) do
        assert(not pcall(s.controller.SetInventoryWorth, s.enemy, value))
        assert(s:view(s.enemy):FindFirstChild("Worth").Text == "Worth: 12500")
    end
    assert(not pcall(s.controller.SetInventoryWorth, {}, 1))
    assert(not pcall(s.controller.SetInventoryWorth, s.gui, 1))
    s.controller.SetInventoryWorth(s.enemy, nil)
    assert(s:view(s.enemy):FindFirstChild("Worth").Text == "Worth: N/A")
    s.controller.Stop(); s:assertStopped()
    assert(not pcall(s.controller.SetInventoryWorth, s.enemy, 1))
end)
test("player overlay key toggles, ignores text and cannot collide with Aim or Loot", function()
    local s = fixture(); s:start(); s:click("PlayersBinding", "Players"); s:hold()
    assert(s:find("PlayersBinding", "Players"):GetAttribute("Capturing"))
    s:key("E"); s:key("E"); assert(#s:find("PlayerEspLayer").children == 3)
    s.input.focus = {}; s:key("E"); assert(#s:find("PlayerEspLayer").children == 3)
    s.input.focus = nil; s:key("E"); assert(#s:find("PlayerEspLayer").children == 0)
    s:click("AimBinding", "Aim"); s:key("E"); assert(s:find("AimBinding", "Aim"):GetAttribute("Capturing")); s:key("Escape")
    s:click("LootBinding", "Visuals"); s:key("E"); assert(s:find("LootBinding", "Visuals"):GetAttribute("Capturing")); s:key("Escape")
    s:click("PlayersBinding", "Players"); s:key("Backspace")
    assert(s:find("PlayersBinding", "Players"):FindFirstChild("Caption").Text == "None")
    s.controller.Stop(); s:assertStopped()
end)
test("perspective bounding rectangle matches known geometry, rotation and viewport resize", function()
    local s = geometryFixture(); local view = s:view(s.enemy)
    assert(math.abs(view.Position.X.Offset - (400 - 200/9)) < 1e-8)
    assert(math.abs(view.Position.Y.Offset - (300 - 300/9)) < 1e-8)
    assert(math.abs(view.Size.X.Offset - 400/9) < 1e-8 and math.abs(view.Size.Y.Offset - 600/9) < 1e-8)
    s.enemy.Character.BoundsYaw = math.pi/2; s:step()
    assert(math.abs(view.Size.X.Offset - 25) < 1e-8 and math.abs(view.Size.Y.Offset - 75) < 1e-8)
    s.workspace.CurrentCamera.ViewportSize = vec(1280,720); s:step()
    assert(math.abs(view.Position.X.Offset + view.Size.X.Offset/2 - 640) < 1e-8)
    assert(math.abs(view.Position.Y.Offset + view.Size.Y.Offset/2 - 360) < 1e-8)
    s.controller.Stop(); s:assertStopped()
end)
test("near-plane and viewport clipping reject behind-camera boxes without enormous coordinates", function()
    local s = geometryFixture(); local head = s.enemy.Character:FindFirstChild("Head")
    head.Position = vec(0,0,0.2); s:step()
    local view = s:view(s.enemy)
    assert(view.Position.X.Offset == 0 and view.Position.Y.Offset == 0)
    assert(view.Size.X.Offset == 800 and view.Size.Y.Offset == 600)
    local bar = view:FindFirstChild("HealthBar")
    assert(bar.AbsolutePosition.X >= 0 and bar.AbsolutePosition.X + bar.AbsoluteSize.X <= 800)
    head.Position = vec(0,0,-10); s:step(); assert(#s:find("PlayerEspLayer").children == 0)
    head.Position = vec(40,0,10); s:step(); view = s:view(s.enemy)
    assert(math.abs(view.Position.X.Offset - (400 + 3800/11)) < 1e-8)
    assert(math.abs(view.Position.X.Offset + view.Size.X.Offset - 800) < 1e-8)
    head.Position = vec(100,0,10); s:step(); assert(#s:find("PlayerEspLayer").children == 0)
    s.controller.Stop(); s:assertStopped()
end)
test("degenerate geometry and nonfinite projection are rejected and can recover", function()
    local s = geometryFixture(); local model = s.enemy.Character
    model.BoundsSize = vec(0,6,2); s:step(); assert(#s:find("PlayerEspLayer").children == 0)
    model.BoundsSize = vec(0/0,6,2); s:step(); assert(#s:find("PlayerEspLayer").children == 0)
    model.BoundsSize = vec(4,6,2)
    local camera = s.workspace.CurrentCamera; local original = camera.WorldToViewportPoint
    function camera:WorldToViewportPoint() return vec(math.huge,math.huge,10), false end
    s:step(); assert(#s:find("PlayerEspLayer").children == 0)
    camera.WorldToViewportPoint = original; s:step(); assert(#s:find("PlayerEspLayer").children == 1)
    s.controller.Stop(); s:assertStopped()
end)
test("player death, character replacement, camera loss and removal clear stale overlays and worth", function()
    local s = geometryFixture(); s.controller.SetInventoryWorth(s.enemy,1000)
    s.enemy.Character:FindFirstChildOfClass("Humanoid").Health = 0; s:step()
    assert(#s:find("PlayerEspLayer").children == 0)
    s.enemy.Character = s.character(0,0,12); s:step()
    assert(s:view(s.enemy):FindFirstChild("Worth").Text == "Worth: N/A")
    s.workspace.CurrentCamera = nil; s:step(); assert(#s:find("PlayerEspLayer").children == 0)
    s:perspectiveCamera(); s:step(); assert(#s:find("PlayerEspLayer").children == 1)
    s.players.PlayerRemoving:Fire(s.enemy); s.enemy.Parent = nil
    assert(#s:find("PlayerEspLayer").children == 0)
    assert(not pcall(s.controller.SetInventoryWorth,s.enemy,1000))
    s.controller.Stop(); s:assertStopped()
end)
test("overlays use the camera orientation after this script's aiming update", function()
    local s = fixture(); s:start(); local camera = s.workspace.CurrentCamera
    local original = camera.WorldToViewportPoint
    function camera:WorldToViewportPoint(point)
        local projected, onScreen = original(self,point)
        return vec(projected.X - (self.CFrame.Target and 10 or 0),projected.Y,projected.Z),onScreen
    end
    s:click("Check_PlayersEnabled", "Players"); assert(s:view(s.enemy).Position.X.Offset == 408)
    s:key("F"); s:hold(); s:step()
    assert(s:view(s.enemy).Position.X.Offset == 398)
    s.controller.Stop(); s:assertStopped()
end)
test("profiles restore player overlay flags, fill, colors and binding", function()
    local s = fixture(); s:start(); s:click("Check_PlayersEnabled", "Players")
    s:click("Check_PlayerCornerBox", "Players"); s:click("Check_PlayerBoxFill", "Players"); s:click("Check_PlayerName", "Players")
    s:dragSlider("PlayerFillTransparency",0.3,"Players")
    s:click("Pick_PlayerBoxColor","Players"); s:dragPicker("PlayerBoxColor","Blue",17)
    s:click("PlayersBinding","Players"); s:key("E")
    s:createConfig("Player options"); s:click("ResetDefaults","Configs")
    assert(#s:find("PlayerEspLayer").children == 0)
    s:click("LoadProfile","Configs"); local view = s:view(s.enemy)
    assert(view:FindFirstChild("Corners").Visible and not view:FindFirstChild("Box").Visible)
    assert(view:FindFirstChild("Fill").Visible and view:FindFirstChild("Fill").BackgroundTransparency == 0.3)
    assert(not view:FindFirstChild("Name").Visible)
    assert(view:FindFirstChild("Box"):FindFirstChild("Outline").Color == color(255,255,17))
    assert(s:find("PlayersBinding","Players"):FindFirstChild("Caption").Text == "E")
    s.controller.Stop(); s:assertStopped()
end)
test("invalid player flags, colors, alpha, simultaneous box modes and keys fail validation", function()
    for _, patch in ipairs({ { "PlayersEnabled = false", 'PlayersEnabled = "true"' },
        { "PlayerCornerBox = false", "PlayerCornerBox = true" },
        { "PlayerFillTransparency = 0.85", "PlayerFillTransparency = -1" },
        { "PlayerFillTransparency = 0.85", "PlayerFillTransparency = (0/0)" },
        { "PlayerNameColor = Color3.fromRGB%(255, 255, 255%)", 'PlayerNameColor = "white"' },
        { "PlayersKey = false", "PlayersKey = Enum.UserInputType.MouseButton2" },
        { "PlayersKey = false", 'PlayersKey = "E"' } }) do
        local s = fixture(); local source, replacements = string.gsub(SOURCE,patch[1],patch[2],1)
        assert(replacements == 1 and not pcall(function() s:start(source) end)); s:assertStopped()
    end
end)
test("player renderer failure stops owned work and preserves actual characters", function()
    local s = fixture(); s:start(); s:click("Check_PlayersEnabled","Players")
    s.workspace.CurrentCamera.failProjection = true; s:step()
    assert(#s.warnings == 1 and string.find(s.warnings[1],"synthetic projection failure",1,true))
    s:assertStopped()
    assert(s.enemy.Parent == s.players and s.enemy.Character.Parent == s.workspace)
end)
test("player overlay cap selects nearest visible players and reports truncation", function()
    local s = fixture(); s:start(); s:key("C")
    local first, last
    for index = 1,150 do
        local player = s:addEnemy("Extra" .. index,410,300,100+index*0.01)
        first = first or player; last = player
    end
    s:click("Check_PlayersEnabled","Players")
    assert(#s:find("PlayerEspLayer").children == 128)
    assert(s.gui:FindFirstChild("PlayerEsp_" .. first.UserId,true))
    assert(not s.gui:FindFirstChild("PlayerEsp_" .. last.UserId,true))
    assert(string.find(s:find("PlayerEspStatus","Players").Text,"capped",1,true))
    s.controller.Stop(); s:assertStopped()
end)
test("Menu defaults are RShift, Inter, 95 percent and hidden optional panels", function()
    local s = fixture(); s:start(); s:click("Tab_Misc")
    assert(s:find("MenuBinding","Misc"):FindFirstChild("Caption").Text == "RShift")
    assert(s:find("SelectedFont","Misc").Text == "Inter")
    assert(s:find("Slider_Scale","Misc"):FindFirstChild("Value").Text == "95%")
    assert(math.abs(s:find("MenuScale").Scale - 0.95) < 1e-10)
    assert(not s:find("Watermark").Visible and not s:find("Keybinds").Visible and not s:find("MenuToggle").Visible)
    assert(s:find("Brand").FontFace.Family == "rbxassetid://12187365364")
    assert(s:find("Brand").FontFace.Weight == "Bold")
    assert(s:find("Menu").Size.X.Offset == 650 and s:find("Menu").Size.Y.Offset == 496)
    s.controller.Stop(); s:assertStopped()
end)
test("configured menu key works even when game-processed and ignores text focus", function()
    local s = fixture(); s:start(); s:key("Insert"); assert(s:find("Menu").Visible)
    s.input.InputBegan:Fire({ KeyCode = keyCodes.RightShift, UserInputType = inputTypes.Keyboard },true)
    assert(not s:find("Menu").Visible)
    s:key("RightShift"); assert(s:find("Menu").Visible)
    s.input.focus = {}; s:key("RightShift"); assert(s:find("Menu").Visible)
    s.input.focus = nil; s.controller.Stop(); s:assertStopped()
end)
test("menu key capture rejects collisions and updates the actual toggle and hints", function()
    local s = fixture(); s:start(); s:click("AimBinding","Aim"); s:key("E")
    s:click("MenuBinding","Misc"); s:key("E")
    assert(s:find("MenuBinding","Misc"):GetAttribute("Capturing"))
    s:key("Q"); assert(s:find("MenuBinding","Misc"):FindFirstChild("Caption").Text == "Q")
    assert(s:find("Binding3","Misc").Text == "Menu                  Q")
    assert(string.find(s:find("Keybind_Menu").Text,"[Q]",1,true))
    s:key("RightShift"); assert(s:find("Menu").Visible)
    s:key("Q"); assert(not s:find("Menu").Visible)
    s:key("Q"); assert(s:find("Menu").Visible)
    s:click("AimBinding","Aim"); s:key("Q")
    assert(not s:find("Menu").Visible and s:find("AimBinding","Aim"):FindFirstChild("Caption").Text == "E")
    s.controller.Stop(); s:assertStopped()
end)
test("menu key is mandatory, keyboard-only, cancelable and accepts its current key", function()
    local s = fixture(); s:start(); s:click("MenuBinding","Misc")
    for _, key in ipairs({ "Backspace","C","F","Tab","LeftShift" }) do s:key(key) end
    s:hold(); assert(s:find("MenuBinding","Misc"):GetAttribute("Capturing"))
    s:key("Escape"); assert(s:find("MenuBinding","Misc"):FindFirstChild("Caption").Text == "RShift")
    s:click("MenuBinding","Misc"); s:key("RightShift")
    assert(s:find("Menu").Visible and not s:find("MenuBinding","Misc"):GetAttribute("Capturing"))
    s.controller.Stop(); s:assertStopped()
end)
test("watermark shows menu info and follows its switch and scale", function()
    local s = fixture(); s:start(); s:click("Check_Watermark","Misc")
    assert(s:find("Watermark").Visible and string.find(s:find("Watermark"):FindFirstChild("Title").Text,"95%",1,true))
    s:dragSlider("Scale",(1.05-0.65)/0.6,"Misc")
    assert(string.find(s:find("Watermark"):FindFirstChild("Title").Text,"105%",1,true))
    s:click("Check_Watermark","Misc"); assert(not s:find("Watermark").Visible)
    s.controller.Stop(); s:assertStopped()
end)
test("keybind list contains current bindings and updates hold, toggles, optional keys and visibility", function()
    local s = fixture(); s:start(); s:click("Check_Keybinds","Misc")
    assert(s:find("Keybinds").Visible)
    for _, name in ipairs({ "Menu","Chams","Aimbot","AimHold","Unload","Close","Focus" }) do assert(s:find("Keybind_" .. name).Visible) end
    s:key("F"); s:hold(); assert(string.find(s:find("Keybind_AimHold").Text,"HELD",1,true))
    s:release(); assert(string.find(s:find("Keybind_AimHold").Text,"READY",1,true))
    s:click("LootBinding","Visuals"); s:key("E"); s:key("E")
    assert(string.find(s:find("Keybind_Loot").Text,"[E]  ON",1,true))
    s:click("PlayersBinding","Players"); s:key("Q"); s:key("Q")
    assert(string.find(s:find("Keybind_Players").Text,"[Q]  ON",1,true))
    s:key("RightShift")
    assert(not s:find("Keybind_Close").Visible and not s:find("Keybind_Focus").Visible)
    assert(string.find(s:find("Keybind_Menu").Text,"CLOSED",1,true))
    s.workspace.CurrentCamera.ViewportSize = vec(320,240); s:step()
    local list = s:find("Keybinds")
    assert(list.AbsolutePosition.X >= 18-1e-8 and list.AbsolutePosition.Y >= 18-1e-8)
    s.controller.Stop(); s:assertStopped()
end)
test("toggle button reopens hidden menu and stays outside menu keyboard navigation", function()
    local s = fixture(); s:start(); s:click("Check_ToggleButton","Misc")
    local toggle = s:find("MenuToggle"); assert(toggle.Visible)
    s:click("MenuToggle"); assert(not s:find("Menu").Visible and toggle.Visible)
    assert(toggle:FindFirstChild("Caption").Text == "OPEN MENU")
    s:click("MenuToggle"); assert(s:find("Menu").Visible)
    s:key("Tab"); assert(s.guiService.SelectedObject.Name == "Tab_Aim")
    s:click("Check_ToggleButton","Misc"); assert(not toggle.Visible)
    s.controller.Stop(); s:assertStopped()
end)
test("font dropdown updates existing interface and ESP text and new views inherit the font", function()
    local s = fixture(); s:start(); s:click("Check_PlayersEnabled","Players")
    local view = s:view(s.enemy)
    s:click("FontSelect","Misc"); assert(s:find("FontOptions","Misc").Visible)
    s:click("Font_Gotham","Misc")
    assert(not s:find("FontOptions","Misc").Visible and s:find("SelectedFont","Misc").Text == "Gotham")
    assert(view:FindFirstChild("Name").FontFace.Family == "synthetic:Gotham")
    assert(s:find("Brand").FontFace.Family == "synthetic:Gotham" and s:find("Brand").FontFace.Weight == "Bold")
    s:click("FontSelect","Misc"); s:click("Font_Roboto","Misc")
    assert(s:find("Watermark"):FindFirstChild("Title").FontFace.Family == "synthetic:Roboto")
    s:click("Check_PlayersEnabled","Players"); s:click("Check_PlayersEnabled","Players")
    assert(s:view(s.enemy):FindFirstChild("Name").FontFace.Family == "synthetic:Roboto")
    s:click("FontSelect","Misc"); s:click("Font_SourceSans","Misc")
    assert(s:find("SelectedFont","Misc").FontFace.Family == "synthetic:SourceSans")
    s:click("FontSelect","Misc"); s:click("Font_Inter","Misc")
    assert(s:find("SelectedFont","Misc").FontFace.Family == "rbxassetid://12187365364")
    s.controller.Stop(); s:assertStopped()
end)
test("scale uses percent steps and retains viewport fit without changing base frame", function()
    local s = fixture(); s:start(); s:dragSlider("Scale",0.51,"Misc")
    assert(s:find("Slider_Scale","Misc"):FindFirstChild("Value").Text == "96%")
    s:dragSlider("Scale",-1,"Misc"); assert(s:find("Slider_Scale","Misc"):FindFirstChild("Value").Text == "65%")
    s:dragSlider("Scale",2,"Misc"); assert(s:find("Slider_Scale","Misc"):FindFirstChild("Value").Text == "125%")
    s.workspace.CurrentCamera.ViewportSize = vec(320,240); s:step()
    local menu = s:find("Menu")
    assert(menu.Size.X.Offset == 650 and menu.Size.Y.Offset == 496)
    assert(menu.AbsolutePosition.X >= 6 and menu.AbsolutePosition.Y >= 6)
    assert(menu.AbsolutePosition.X + menu.AbsoluteSize.X <= 314)
    assert(menu.AbsolutePosition.Y + menu.AbsoluteSize.Y <= 234)
    s.controller.Stop(); s:assertStopped()
end)
test("profile round trip restores Menu key, font, percent scale and all menu switches", function()
    local s = fixture(); s:start(); s:click("MenuBinding","Misc"); s:key("Q")
    s:click("FontSelect","Misc"); s:click("Font_Roboto","Misc")
    s:dragSlider("Scale",0.75,"Misc")
    for _, key in ipairs({ "Watermark","Keybinds","ToggleButton" }) do s:click("Check_" .. key,"Misc") end
    s:createConfig("Menu options"); s:click("ResetDefaults","Configs")
    assert(s:find("MenuBinding","Misc"):FindFirstChild("Caption").Text == "RShift")
    assert(s:find("SelectedFont","Misc").Text == "Inter" and s:find("Slider_Scale","Misc"):FindFirstChild("Value").Text == "95%")
    assert(not s:find("MenuToggle").Visible)
    s:click("LoadProfile","Configs")
    assert(s:find("MenuBinding","Misc"):FindFirstChild("Caption").Text == "Q")
    assert(s:find("SelectedFont","Misc").Text == "Roboto" and s:find("Slider_Scale","Misc"):FindFirstChild("Value").Text == "110%")
    assert(s:find("MenuToggle").Visible and s:find("Watermark").Visible and s:find("Keybinds").Visible)
    s:key("Q"); assert(not s:find("Menu").Visible)
    s.controller.Stop(); s:assertStopped()
end)
test("Unload removes every owned surface and queued callbacks cannot recreate the menu", function()
    local s = fixture(); s:start()
    for _, key in ipairs({ "Watermark","Keybinds","ToggleButton" }) do s:click("Check_" .. key,"Misc") end
    s:click("Check_PlayersEnabled","Players"); s:key("F"); s:hold()
    local delayedKey = s.input.InputBegan.connections[1].callback
    local delayedToggle = s:find("MenuToggle").Activated.connections[1].callback
    s:click("Unload","Misc"); s:assertStopped()
    delayedKey({ KeyCode = keyCodes.RightShift, UserInputType = inputTypes.Keyboard },false)
    delayedToggle(); s:assertStopped()
    assert(s.enemy.Character.Parent == s.workspace)
end)
test("invalid Menu keys, unsupported fonts and nonboolean menu switches fail validation", function()
    for _, replacement in ipairs({ "false", "Enum.UserInputType.MouseButton2", "Enum.KeyCode.C", "Enum.KeyCode.LeftShift", "Enum.KeyCode.End" }) do
        local s = fixture()
        local source = string.gsub(SOURCE,"MenuKey = Enum.KeyCode.RightShift","MenuKey = " .. replacement,1)
        assert(not pcall(function() s:start(source) end)); s:assertStopped()
    end
    for _, patch in ipairs({ { 'Font = "Inter"','Font = "MissingFont"' }, { 'Font = "Inter"','Font = 7' },
        { 'ToggleButton = false','ToggleButton = "yes"' } }) do
        local s = fixture(); local source, replacements = string.gsub(SOURCE,patch[1],patch[2],1)
        assert(replacements == 1 and not pcall(function() s:start(source) end)); s:assertStopped()
    end
end)
test("empty named-config list disables operations requiring selection", function()
    local s = fixture(); s:start(); s:click("Tab_Configs")
    assert(s:find("EmptyConfigs","Configs").Visible)
    assert(s:find("ConfigName","Configs").PlaceholderText == "Config name")
    for _, name in ipairs({ "DeleteConfig", "LoadProfile", "SaveProfile" }) do
        local control = s:find(name,"Configs")
        assert(not control.Active and not control.Selectable)
        control.Activated:Fire()
    end
    assert(s:find("ProfileStatus","Configs").Text == "No configs created.")
    assert(s:find("ConfigList","Configs").CanvasSize.Y.Offset == 0)
    s.controller.Stop(); s:assertStopped()
end)
test("Create trims names, sorts rows, selects the new config and snapshots without loading", function()
    local s = fixture(); s:start(); s:createConfig("  Zebra  ")
    s:click("Check_Watermark","Misc"); s:createConfig("alpha")
    assert(s:find("ConfigEntry_1","Configs"):GetAttribute("ConfigName") == "alpha")
    assert(s:find("ConfigEntry_2","Configs"):GetAttribute("ConfigName") == "Zebra")
    assert(s:find("ConfigEntry_1","Configs").BackgroundTransparency == 0)
    assert(s:find("ConfigName","Configs").Text == "")
    assert(not s:find("EmptyConfigs","Configs").Visible)
    s:click("ConfigEntry_2","Configs"); assert(s:find("Watermark").Visible)
    s:click("LoadProfile","Configs"); assert(not s:find("Watermark").Visible)
    s:click("ConfigEntry_1","Configs"); assert(not s:find("Watermark").Visible)
    s:click("LoadProfile","Configs"); assert(s:find("Watermark").Visible)
    s.controller.Stop(); s:assertStopped()
end)
test("Save updates only the selected snapshot and selection alone never loads it", function()
    local s = fixture(); s:start(); s:createConfig("Alpha")
    s:click("Check_Watermark","Misc"); s:createConfig("Beta")
    s:click("Check_Keybinds","Misc"); s:click("ConfigEntry_1","Configs")
    assert(s:find("Watermark").Visible and s:find("Keybinds").Visible)
    s:find("ConfigName","Configs").Text = "Does not rename"
    s:click("SaveProfile","Configs")
    assert(s:find("ProfileStatus","Configs").Text == "Config saved.")
    assert(s:find("ConfigEntry_1","Configs"):GetAttribute("ConfigName") == "Alpha")
    s:click("ConfigEntry_2","Configs"); s:click("LoadProfile","Configs")
    assert(s:find("Watermark").Visible and not s:find("Keybinds").Visible)
    s:click("ConfigEntry_1","Configs"); s:click("LoadProfile","Configs")
    assert(s:find("Watermark").Visible and s:find("Keybinds").Visible)
    s.controller.Stop(); s:assertStopped()
end)
test("Delete removes just the selected record, chooses its neighbor and preserves live settings", function()
    local s = fixture(); s:start()
    for _, name in ipairs({ "Alpha","Beta","Gamma" }) do s:createConfig(name) end
    s:click("Check_Watermark","Misc"); s:click("ConfigEntry_2","Configs")
    s:click("DeleteConfig","Configs")
    assert(s:find("Watermark").Visible)
    assert(s:find("ConfigEntry_1","Configs"):GetAttribute("ConfigName") == "Alpha")
    assert(s:find("ConfigEntry_2","Configs"):GetAttribute("ConfigName") == "Gamma")
    assert(s:find("ConfigEntry_2","Configs").BackgroundTransparency == 0)
    assert(not s:find("ConfigEntry_3","Configs").Visible)
    s:click("LoadProfile","Configs"); assert(not s:find("Watermark").Visible)
    s:click("DeleteConfig","Configs"); s:click("DeleteConfig","Configs")
    assert(s:find("EmptyConfigs","Configs").Visible and not s:find("LoadProfile","Configs").Active)
    assert(s:find("ConfigList","Configs").CanvasPosition.Y == 0)
    s:createConfig("Beta"); assert(s:find("LoadProfile","Configs").Active)
    s.controller.Stop(); s:assertStopped()
end)
test("invalid config names are rejected atomically before text processing or snapshot creation", function()
    local s = fixture(); s:start(); s:createConfig("Keep")
    for _, value in ipairs({ "", "  ", "a\nb", "a\0b", string.rep("x",41), string.rep("x",161), "\255", 7, {} }) do
        s:createConfig(value)
        assert(s:find("ProfileStatus","Configs").Text ~= "Config created.")
        assert(s:find("ConfigEntry_1","Configs"):GetAttribute("ConfigName") == "Keep")
        assert(#s:find("ConfigList","Configs"):GetChildren() == 4)
    end
    s:click("LoadProfile","Configs"); assert(s:find("ProfileStatus","Configs").Text == "Config loaded.")
    s.controller.Stop(); s:assertStopped()
end)
test("duplicate config names ignore surrounding whitespace and ASCII letter case", function()
    local s = fixture(); s:start(); s:createConfig("Alpha")
    s:click("Check_Watermark","Misc"); s:createConfig("  aLPHA  ")
    assert(s:find("ProfileStatus","Configs").Text == "A config with this name exists.")
    s:click("LoadProfile","Configs"); assert(not s:find("Watermark").Visible)
    s.controller.Stop(); s:assertStopped()
end)
test("config names accept bounded UTF8 and render literal markup as text", function()
    local s = fixture(); s:start()
    local name = string.rep(utf8.char(0x1F680),40)
    s:createConfig(name); assert(s:find("ConfigEntry_1","Configs"):GetAttribute("ConfigName") == name)
    s:createConfig(name .. "x"); assert(s:find("ProfileStatus","Configs").Text ~= "Config created.")
    s:createConfig("<b>Literal</b>")
    local caption = s:find("ConfigEntry_1","Configs"):FindFirstChild("Caption")
    assert(caption.Text == "<b>Literal</b>" and caption.RichText == false and caption.TextTruncate == "AtEnd")
    assert(s:find("ConfigName","Configs").RichText == false)
    s.controller.Stop(); s:assertStopped()
end)
test("config capacity is bounded, scrolling covers every row and deletion frees a slot", function()
    local s = fixture(); s:start()
    for index = 1,32 do s:createConfig(string.format("Config %02d",index)) end
    local list = s:find("ConfigList","Configs")
    assert(list.CanvasSize.Y.Offset == 808 and list.ScrollingDirection == "Y" and list.ClipsDescendants)
    assert(s:find("ConfigEntry_32","Configs"):GetAttribute("ConfigName") == "Config 32")
    s:createConfig("Overflow"); assert(s:find("ProfileStatus","Configs").Text == "Config limit reached (32).")
    list.CanvasPosition = vec(0,500); s:click("DeleteConfig","Configs")
    assert(list.CanvasPosition.Y == 0 and not s:find("ConfigEntry_32","Configs").Visible)
    s:createConfig("Replacement"); assert(s:find("ProfileStatus","Configs").Text == "Config created.")
    s.controller.Stop(); s:assertStopped()
end)
test("config input supports Enter, respects text focus and suppresses hidden-page submissions", function()
    local s = fixture(); s:start(); s:click("Tab_Configs")
    local box = s:find("ConfigName","Configs"); s.input.focus = box
    for _, key in ipairs({ "RightShift","F","End","C" }) do s:key(key) end
    assert(s:find("Menu").Visible and not s:find("Check_Aim","Aim"):FindFirstChild("Tick",true).Visible)
    box.Text = "Enter config"; s.input.focus = nil; box.FocusLost:Fire(true)
    assert(s:find("ConfigEntry_1","Configs"):GetAttribute("ConfigName") == "Enter config")
    box.Text = "Not submitted"; box.FocusLost:Fire(false)
    s:click("Tab_Misc"); box.FocusLost:Fire(true)
    assert(s:find("ConfigList","Configs").CanvasSize.Y.Offset == 33)
    s.controller.Stop(); s:assertStopped()
end)
test("config rows reuse bounded resources, follow font selection and reset after Unload", function()
    local s = fixture(); s:start(); s:createConfig("First")
    local row = s:find("ConfigEntry_1","Configs")
    s:click("FontSelect","Misc"); s:click("Font_Roboto","Misc")
    for index = 1,64 do s:click("DeleteConfig","Configs"); s:createConfig("Cycle " .. index) end
    assert(s:find("ConfigEntry_1","Configs") == row and #row.Activated.connections == 1)
    assert(row:FindFirstChild("Caption").FontFace.Family == "synthetic:Roboto")
    assert(s:find("ConfigName","Configs").FontFace.Family == "synthetic:Roboto")
    s.guiService.SelectedObject = row; s:click("DeleteConfig","Configs")
    assert(s.guiService.SelectedObject == s:find("ConfigName","Configs"))
    local callbacks = table.clone(s:find("CreateConfig","Configs").Activated.connections)
    s.controller.Stop(); s:assertStopped()
    for _, callback in ipairs(callbacks) do callback.callback() end
    s:assertStopped(); s:start(); s:click("Tab_Configs")
    assert(s:find("EmptyConfigs","Configs").Visible and not s:find("LoadProfile","Configs").Active)
    s.controller.Stop(); s:assertStopped()
end)
print("Synthetic API behavioral checks passed: " .. tostring(count))
if EXPORT_LAYOUT then
    local s = fixture(); s:start()
    print("__MENU_LAYOUT__" .. s:menuSnapshot())
    s:click("Tab_Visuals")
    print("__LOOT_LAYOUT__" .. s:menuSnapshot())
    s:click("Tab_Players")
    print("__PLAYERS_LAYOUT__" .. s:menuSnapshot())
    s:click("Tab_Misc")
    print("__MENUSET_LAYOUT__" .. s:menuSnapshot())
    s:createConfig("231123123"); s:createConfig("312131")
    s:click("ConfigEntry_1","Configs")
    print("__CONFIG_LAYOUT__" .. s:menuSnapshot())
    s.controller.Stop(); s:assertStopped()
end
