--[[
    The Network - custom UI library (v2)

    local Library = loadstring(game:HttpGet("https://raw.githubusercontent.com/<user>/<repo>/main/TheNetwork.lua"))()
    local Window  = Library:CreateWindow({ Title = "The Network", Subtitle = "v2.0", SecondsLeft = LRM_SecondsLeft })
    -- bottom card = clock + key time left: cfg.SecondsLeft / cfg.Expires (unix) / Window:SetTimeLeft(s) / Window:SetStatus(text)
    -- sidebar collapses to an icon rail (button next to the title, or Window:SetCollapsed(true)); drag is smoothed; grip bottom-right resizes

    local Tab  = Window:AddTab("Combat", { Icon = "crosshair", Description = "Aim assist and targeting" })
    local Sec  = Tab:AddSection("Aimbot", "Left", "crosshair")         -- title, side, icon

    local Tab2 = Window:AddTab("Visuals", { Icon = "eye" })
    local Sub  = Tab2:AddSubTab("Players", { Icon = "users" })         -- optional sub-tabs
    local Sec2 = Sub:AddSection("ESP", "Left", "eye")

    Sec:AddToggle({ Name, Description, Default, Flag, Callback })
    Sec:AddSlider({ Name, Description, Min, Max, Default, Increment, Suffix, Flag, Callback })
    Sec:AddDropdown({ Name, Description, Options, Default, Multi, MaxVisible, Flag, Callback })  -- :Refresh(opts, keep)
    Sec:AddInput({ Name, Placeholder, Default, Numeric, Live, ClearOnSubmit, Flag, Callback })
    Sec:AddKeybind({ Name, Description, Default, NoClear, Flag, Callback, ChangedCallback })
    Sec:AddColorPicker({ Name, Description, Default, Flag, Callback })
    Sec:AddButton({ Name, Callback })
    Sec:AddButtons({ { Name, Callback }, { Name, Callback }, ... })   -- equal-width row
    Sec:AddLabel(text) / Sec:AddParagraph({ Title, Content }) / Sec:AddDivider()

    Window:AddSettingsTab()      -- built-in Settings (menu key, notifications, configs, theme)
    Library:Notify({ Title, Content, Duration, Icon })
    Library:SetTheme({ Accent = Color3 }) / Library:SetAccent(Color3) / Library:Toggle() / Library:Unload()
    Library:SaveConfig(name) / Library:LoadConfig(name) / Library:ResetConfig()
    Library.Flags[flag] -> value, Library.Options[flag] -> element (:Set / :Get)
    Icons: lucide name ("settings", "eye", ...) or "rbxassetid://..." or a number.
]]

local Players          = game:GetService("Players")
local TweenService     = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local CoreGui          = game:GetService("CoreGui")
local HttpService      = game:GetService("HttpService")

local LocalPlayer = Players.LocalPlayer
local genv = (typeof(getgenv) == "function" and getgenv()) or _G

if type(genv.TheNetworkUI) == "table" and type(genv.TheNetworkUI.Unload) == "function" then
    pcall(function() genv.TheNetworkUI:Unload() end)
end

local rgb = Color3.fromRGB
local WHITE = Color3.new(1, 1, 1)

local Library = {
    Version              = "2.0",
    Flags                = {},
    Options              = {},
    Connections          = {},
    Painted              = {},
    Refreshers           = {},
    ToggleKey            = Enum.KeyCode.Insert,   -- PC; touch devices get the floating button
    Open                 = true,
    NotificationsEnabled = true,
    Folder               = "TheNetwork",
    BaseScale            = 1,
    UserScale            = 1.11,
    DefaultAccent        = rgb(245, 245, 245),
    KeybindEntries       = {},
}
Library._refreshKeybinds = function() end   -- replaced by the window's keybind list
genv.TheNetworkUI = Library

Library.Themes = {
    Dark = {
        Background = rgb(15, 15, 15),   Panel = rgb(22, 22, 22),        PanelHeader = rgb(26, 26, 26),
        Element = rgb(33, 33, 33),      ElementHover = rgb(42, 42, 42), Field = rgb(29, 29, 29),
        Stroke = rgb(36, 36, 36),       Divider = rgb(38, 38, 38),      ToggleOff = rgb(48, 48, 48),
        Text = rgb(232, 232, 232),      SubText = rgb(128, 128, 128),   Muted = rgb(80, 80, 80),
    },
    Black = {
        Background = rgb(6, 6, 6),      Panel = rgb(13, 13, 13),        PanelHeader = rgb(17, 17, 17),
        Element = rgb(25, 25, 25),      ElementHover = rgb(34, 34, 34), Field = rgb(20, 20, 20),
        Stroke = rgb(28, 28, 28),       Divider = rgb(30, 30, 30),      ToggleOff = rgb(40, 40, 40),
        Text = rgb(236, 236, 236),      SubText = rgb(120, 120, 120),   Muted = rgb(74, 74, 74),
    },
    Graphite = {
        Background = rgb(24, 24, 26),   Panel = rgb(31, 31, 34),        PanelHeader = rgb(36, 36, 39),
        Element = rgb(45, 45, 49),      ElementHover = rgb(55, 55, 59), Field = rgb(40, 40, 44),
        Stroke = rgb(46, 46, 50),       Divider = rgb(50, 50, 54),      ToggleOff = rgb(62, 62, 66),
        Text = rgb(236, 236, 238),      SubText = rgb(140, 140, 146),   Muted = rgb(92, 92, 98),
    },
}

local T = {}
for k, v in pairs(Library.Themes.Dark) do T[k] = v end
T.Accent = Library.DefaultAccent
T.Danger = rgb(235, 80, 90)
Library.Theme = T

local FONT       = Enum.Font.Gotham
local FONT_MED   = Enum.Font.GothamMedium
local FONT_BOLD  = Enum.Font.GothamBold
local FONT_BLACK = Enum.Font.GothamBlack

local MB1   = Enum.UserInputType.MouseButton1
local TOUCH = Enum.UserInputType.Touch
local MOVE  = Enum.UserInputType.MouseMovement
local AUTO_X, AUTO_Y = Enum.AutomaticSize.X, Enum.AutomaticSize.Y
local LEFT, CENTER, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Center, Enum.TextXAlignment.Right

-- lucide icons (asset ids from the Fluent icon set)
local Icons = {
    ["activity"] = 10709752035, ["bar-chart"] = 10709773755, ["bell"] = 10709775704, ["bot"] = 10709782230,
    ["box"] = 10709782497, ["brush"] = 10709782758, ["car"] = 10709789810, ["check"] = 10709790644,
    ["chevron-down"] = 10709790948, ["chevron-right"] = 10709791437, ["clock"] = 10709805144, ["coins"] = 10709811110,
    ["compass"] = 10709811445, ["copy"] = 10709812159, ["cpu"] = 10709813383, ["crosshair"] = 10709818534,
    ["download"] = 10723344270, ["eye"] = 10723346959, ["file"] = 10723374641, ["file-text"] = 10723367380,
    ["flame"] = 10723376114, ["folder"] = 10723387563, ["gamepad-2"] = 10723395215, ["globe"] = 10723404337,
    ["heart"] = 10723406885, ["home"] = 10723407389, ["info"] = 10723415903, ["keyboard"] = 10723416765,
    ["layers"] = 10723424505, ["link"] = 10723426722, ["list"] = 10723433811, ["log-out"] = 10723434906,
    ["map-pin"] = 10734886004, ["minus"] = 10734896206, ["monitor"] = 10734896881, ["mouse-pointer-2"] = 10734898194,
    ["move"] = 10734900011, ["navigation"] = 10734906744, ["package"] = 10734909540, ["paintbrush"] = 10734910187,
    ["paintbrush-2"] = 10734910030, ["palette"] = 10734910430, ["plane"] = 10734922971, ["power"] = 10734930466,
    ["refresh-cw"] = 10734933222, ["rotate-ccw"] = 10734940376, ["save"] = 10734941499, ["search"] = 10734943674,
    ["settings"] = 10734950309, ["settings-2"] = 10734950020, ["shield"] = 10734951847, ["skull"] = 10734962068,
    ["sidebar"] = 10734954301, ["menu"] = 10734887784, ["chevron-left"] = 10709791281, ["chevrons-left"] = 10709797151,
    ["sliders"] = 10734963400, ["sliders-horizontal"] = 10734963191, ["star"] = 10734966248, ["sun"] = 10734974297,
    ["sword"] = 10734975486, ["swords"] = 10734975692, ["tag"] = 10734976528, ["target"] = 10734977012,
    ["trash"] = 10747362393, ["trash-2"] = 10747362241, ["upload"] = 10747366434, ["user"] = 10747373176,
    ["users"] = 10747373426, ["wand-2"] = 10747376349, ["wrench"] = 10747383470, ["x"] = 10747384394,
}
Library.Icons = Icons

local SHORT_KEYS = {
    LeftShift = "LShift", RightShift = "RShift",
    LeftControl = "LCtrl", RightControl = "RCtrl",
    LeftAlt = "LAlt", RightAlt = "RAlt",
    MouseButton1 = "MB1", MouseButton2 = "MB2", MouseButton3 = "MB3",
    Return = "Enter", Insert = "Insert", Delete = "Del",
}

---------------------------------------------------------------------------
-- helpers
---------------------------------------------------------------------------
local function IconId(icon)
    if icon == nil then return nil end
    if type(icon) == "number" then return "rbxassetid://" .. icon end
    if icon:find("^rbx") then return icon end
    local id = Icons[icon] or Icons[(icon:gsub("^lucide%-", ""))]
    return id and ("rbxassetid://" .. id) or nil
end

local function Resolve(key)
    if type(key) == "function" then return key() end
    return T[key]
end

local function Paint(obj, prop, key)
    table.insert(Library.Painted, { obj, prop, key })
    obj[prop] = Resolve(key)
    return obj
end

-- readable colour on top of the accent (dark on a white accent, white on a dark one)
local function OnAccent()
    local c = T.Accent
    return (0.299 * c.R + 0.587 * c.G + 0.114 * c.B) > 0.6 and T.Background or WHITE
end

local function Create(class, props, children)
    local inst = Instance.new(class)
    local parent, theme
    for k, v in pairs(props or {}) do
        if k == "Parent" then parent = v
        elseif k == "Theme" then theme = v
        else inst[k] = v end
    end
    if theme then
        for prop, key in pairs(theme) do Paint(inst, prop, key) end
    end
    for _, child in ipairs(children or {}) do child.Parent = inst end
    if parent then inst.Parent = parent end
    return inst
end

local function Corner(r)
    return Create("UICorner", { CornerRadius = UDim.new(0, r or 6) })
end

local function Stroke(key, thickness, transparency)
    return Create("UIStroke", {
        Thickness = thickness or 1,
        Transparency = transparency or 0,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        Theme = { Color = key or "Stroke" },
    })
end

local function Pad(t, r, b, l)
    return Create("UIPadding", {
        PaddingTop = UDim.new(0, t),
        PaddingRight = UDim.new(0, r or t),
        PaddingBottom = UDim.new(0, b or t),
        PaddingLeft = UDim.new(0, l or r or t),
    })
end

local function List(padding, horizontal, valign)
    return Create("UIListLayout", {
        Padding = UDim.new(0, padding or 0),
        SortOrder = Enum.SortOrder.LayoutOrder,
        FillDirection = horizontal and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical,
        VerticalAlignment = valign or Enum.VerticalAlignment.Top,
    })
end

local function Tween(obj, props, time, style, dir)
    local tw = TweenService:Create(obj, TweenInfo.new(time or 0.2, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out), props)
    tw:Play()
    return tw
end

local function Connect(signal, fn)
    local c = signal:Connect(fn)
    table.insert(Library.Connections, c)
    return c
end

-- TextLabel; painted with Theme.Text unless TextColor3 or Theme is given
local function Text(props)
    local base = {
        BackgroundTransparency = 1,
        Font = FONT_MED,
        TextSize = 13,
        TextXAlignment = LEFT,
        Text = "",
    }
    if props.Theme == nil and props.TextColor3 == nil then base.Theme = { TextColor3 = "Text" } end
    for k, v in pairs(props) do base[k] = v end
    return Create("TextLabel", base)
end

local function Image(icon, props)
    local base = { BackgroundTransparency = 1, Image = IconId(icon) or "", ScaleType = Enum.ScaleType.Fit }
    for k, v in pairs(props) do base[k] = v end
    return Create("ImageLabel", base)
end

local function Hitbox(parent, size, pos)
    return Create("TextButton", {
        BackgroundTransparency = 1,
        Size = size or UDim2.fromScale(1, 1),
        Position = pos or UDim2.new(),
        Text = "",
        AutoButtonColor = false,
        ZIndex = 5,
        Parent = parent,
    })
end

local function SafeCall(fn, ...)
    if type(fn) ~= "function" then return end
    local ok, err = pcall(fn, ...)
    if not ok then warn("[The Network] callback error: " .. tostring(err)) end
end

local function IsPress(input)
    return input.UserInputType == MB1 or input.UserInputType == TOUCH
end

local function IsMove(input)
    return input.UserInputType == MOVE or input.UserInputType == TOUCH
end

-- mobile = Roblox's PreferredInput says Touch; older clients: touch without keyboard
Library.IsMobile = (function()
    local ok, touch = pcall(function() return UserInputService.PreferredInput == Enum.PreferredInput.Touch end)
    if ok then return touch end
    return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
end)()

-- Activated, but ignored when the press moved > 8 px (a swipe/scroll on mobile)
local function OnTap(button, fn)
    local origin
    Connect(button.InputBegan, function(input)
        if IsPress(input) then origin = input.Position end
    end)
    return Connect(button.Activated, function(input)
        local start = origin
        origin = nil
        if start then
            local ok, pos = pcall(function() return input.Position end)
            if ok and typeof(pos) == "Vector3" and (pos - start).Magnitude > 8 then return end
        end
        fn(input)
    end)
end

local function Esc(s)
    return (tostring(s):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end

local function KeyName(key)
    if not key then return "None" end
    return SHORT_KEYS[key.Name] or key.Name
end

-- key from an input while rebinding (keyboard, MB2, MB3); nil = ignore this input
local function CaptureKey(input)
    if input.UserInputType == Enum.UserInputType.Keyboard then return input.KeyCode end
    if input.UserInputType == Enum.UserInputType.MouseButton2 or input.UserInputType == Enum.UserInputType.MouseButton3 then
        return input.UserInputType
    end
end

local function ParseKey(s)
    local et, nm = tostring(s):match("^Enum%.(%w+)%.(%w+)$")
    if not et then return nil end
    local ok, key = pcall(function() return Enum[et][nm] end)
    return ok and key or nil
end

local function KeyMatches(input, key)
    return key ~= nil and (input.KeyCode == key or input.UserInputType == key)
end

local function Mount(gui)
    if typeof(syn) == "table" and type(syn.protect_gui) == "function" then pcall(syn.protect_gui, gui) end
    local targets = {}
    if typeof(gethui) == "function" then
        local ok, h = pcall(gethui)
        if ok and typeof(h) == "Instance" then table.insert(targets, h) end
    end
    table.insert(targets, CoreGui)
    table.insert(targets, LocalPlayer:WaitForChild("PlayerGui"))
    for _, target in ipairs(targets) do
        if pcall(function() gui.Parent = target end) and gui.Parent == target then return end
    end
end

local function MakeDraggable(handle, target)
    local dragging, startInput, startPos
    Connect(handle.InputBegan, function(input)
        if not IsPress(input) then return end
        dragging, startInput, startPos = true, input.Position, target.Position
        local c
        c = input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                dragging = false
                c:Disconnect()
            end
        end)
    end)
    Connect(UserInputService.InputChanged, function(input)
        if dragging and IsMove(input) then
            local d = input.Position - startInput
            target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
        end
    end)
end

-- logo: pixel dino, scale-positioned so any size works
local DINO_W, DINO_H = 40, 43
local DINO = {{22,0,16,2}, {20,2,20,1}, {20,3,4,2}, {26,3,14,2}, {20,5,20,6}, {20,11,10,2}, {20,13,16,2}, {0,15,2,4}, {18,15,10,2}, {15,17,13,2}, {0,19,4,2}, {12,19,20,2}, {0,21,6,2}, {10,21,18,2}, {30,21,2,2}, {0,23,28,4}, {2,27,26,1}, {2,28,24,1}, {4,29,22,2}, {6,31,18,2}, {9,33,13,1}, {10,34,12,1}, {10,35,6,2}, {18,35,4,2}, {10,37,4,2}, {20,37,2,4}, {10,39,2,2}, {10,41,4,2}, {20,41,4,2}}

local function Dino(parent, size, pos)
    local holder = Create("Frame", { BackgroundTransparency = 1, Size = size, Position = pos or UDim2.new(), Parent = parent })
    for _, r in ipairs(DINO) do
        Create("Frame", {
            BorderSizePixel = 0,
            Position = UDim2.fromScale(r[1] / DINO_W, r[2] / DINO_H),
            Size = UDim2.fromScale(r[3] / DINO_W, r[4] / DINO_H),
            Theme = { BackgroundColor3 = "SubText" },
            Parent = holder,
        })
    end
    return holder
end

local function SetFlag(cfg, value)
    if cfg.Flag then Library.Flags[cfg.Flag] = value end
end

local function Register(obj, cfg)
    obj.NoSave = cfg.NoSave
    if cfg.Flag then
        obj.Flag = cfg.Flag
        Library.Flags[cfg.Flag] = obj.Value
        Library.Options[cfg.Flag] = obj
    end
end

---------------------------------------------------------------------------
-- library-level functions
---------------------------------------------------------------------------
function Library:SetTheme(changes)
    for k, v in pairs(changes or {}) do T[k] = v end
    for i = #Library.Painted, 1, -1 do
        local e = Library.Painted[i]
        if e[1].Parent then
            e[1][e[2]] = Resolve(e[3])
        else
            table.remove(Library.Painted, i)
        end
    end
    for _, fn in ipairs(Library.Refreshers) do pcall(fn) end
end

function Library:SetAccent(color)
    Library:SetTheme({ Accent = color })
end

function Library:Notify(cfg)
    if type(cfg) == "string" then cfg = { Content = cfg } end
    cfg = cfg or {}
    if not Library.NotificationsEnabled and not cfg.Force then return end
    local holder = Library.NotifyHolder
    if not holder then return end
    local duration = cfg.Duration or 4

    local Wrap = Create("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = AUTO_Y, Parent = holder })
    local Card = Create("Frame", {
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = AUTO_Y,
        Position = UDim2.new(1, 40, 0, 0),
        Theme = { BackgroundColor3 = "Panel" },
        Parent = Wrap,
    }, { Corner(6), Stroke("Stroke") })
    local Body = Create("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = AUTO_Y, Parent = Card }, { Pad(11, 14, 16, 40), List(3) })
    Image(cfg.Icon or "bell", { Size = UDim2.fromOffset(16, 16), Position = UDim2.fromOffset(14, 12), Theme = { ImageColor3 = "Accent" }, Parent = Card })
    Text({ Text = cfg.Title or "The Network", Font = FONT_BOLD, TextSize = 13, Size = UDim2.new(1, 0, 0, 16), LayoutOrder = 1, Parent = Body })
    Text({ Text = cfg.Content or "", Font = FONT_MED, TextSize = 12, Theme = { TextColor3 = "SubText" }, TextWrapped = true, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = AUTO_Y, LayoutOrder = 2, Parent = Body })
    local Progress = Create("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 14, 1, -6), Size = UDim2.new(1, -28, 0, 2), BorderSizePixel = 0, Theme = { BackgroundColor3 = "Accent" }, Parent = Card }, { Corner(1) })

    Tween(Card, { Position = UDim2.new(0, 0, 0, 0) }, 0.45)
    Tween(Progress, { Size = UDim2.new(0, 0, 0, 2) }, duration, Enum.EasingStyle.Linear)
    task.delay(duration, function()
        if not Card.Parent then return end
        Tween(Card, { Position = UDim2.new(1, 40, 0, 0) }, 0.35, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
        task.wait(0.35)
        if not Wrap.Parent then return end
        local h = Wrap.AbsoluteSize.Y
        Wrap.AutomaticSize = Enum.AutomaticSize.None
        Wrap.Size = UDim2.new(1, 0, 0, h)
        Tween(Wrap, { Size = UDim2.new(1, 0, 0, 0) }, 0.25)
        task.wait(0.25)
        Wrap:Destroy()
    end)
end

function Library:Toggle(state)
    if state == nil then state = not Library.Open end
    Library.Open = state
    local root, scale = Library.Main, Library.MainScale
    if not root then return end
    local base = Library.BaseScale or 1
    if state then
        root.Visible = true
        scale.Scale = base * 0.94
        Tween(scale, { Scale = base }, 0.3)
    else
        local tw = Tween(scale, { Scale = base * 0.94 }, 0.12, Enum.EasingStyle.Quad)
        tw.Completed:Connect(function()
            if not Library.Open then root.Visible = false end
        end)
    end
end

function Library:Unload()
    for _, c in ipairs(Library.Connections) do pcall(function() c:Disconnect() end) end
    Library.Connections = {}
    if Library.Gui then Library.Gui:Destroy() end
    Library.Gui = nil
    Library.Unloaded = true
    SafeCall(Library.OnUnload)
    if genv.TheNetworkUI == Library then genv.TheNetworkUI = nil end
end

-- configs: <Folder>/configs/<name>.json, every flagged option without NoSave
local function ConfigPath(name)
    name = tostring(name or ""):gsub("[^%w%-_ ]", ""):gsub("^%s+", ""):gsub("%s+$", "")
    if name == "" then return nil end
    return Library.Folder .. "/configs/" .. name .. ".json", name
end

function Library:SaveConfig(name)
    local path, clean = ConfigPath(name)
    if not path then return false, "Enter a config name first." end
    if typeof(writefile) ~= "function" then return false, "This executor has no writefile." end
    local ok, err = pcall(function()
        for _, dir in ipairs({ Library.Folder, Library.Folder .. "/configs" }) do
            if typeof(isfolder) == "function" and not isfolder(dir) then makefolder(dir) end
        end
        local data = {}
        for flag, opt in pairs(Library.Options) do
            if not opt.NoSave and opt.Encode then data[flag] = opt:Encode() end
        end
        writefile(path, HttpService:JSONEncode(data))
    end)
    if not ok then return false, "Save failed: " .. tostring(err) end
    return true, "Saved config '" .. clean .. "'."
end

function Library:LoadConfig(name)
    local path, clean = ConfigPath(name)
    if not path then return false, "Enter a config name first." end
    if typeof(readfile) ~= "function" then return false, "This executor has no readfile." end
    if typeof(isfile) == "function" and not isfile(path) then return false, "No config named '" .. clean .. "'." end
    local ok, data = pcall(function() return HttpService:JSONDecode(readfile(path)) end)
    if not ok or type(data) ~= "table" then return false, "Config '" .. clean .. "' is unreadable." end
    for flag, value in pairs(data) do
        local opt = Library.Options[flag]
        if opt and opt.Decode and not opt.NoSave then pcall(opt.Decode, opt, value) end
    end
    return true, "Loaded config '" .. clean .. "'."
end

function Library:ResetConfig()
    for _, opt in pairs(Library.Options) do
        if not opt.NoSave and opt.Set then
            pcall(opt.Set, opt, opt.Default)
            if opt.ResetKey then pcall(opt.ResetKey, opt) end
        end
    end
    return true, "All settings reset to default."
end

function Library.CleanConfigName(name)
    local _, clean = ConfigPath(name)
    return clean
end

function Library:ListConfigs()
    local out = {}
    if typeof(listfiles) ~= "function" then return out end
    local ok, files = pcall(listfiles, Library.Folder .. "/configs")
    if not ok or type(files) ~= "table" then return out end
    for _, f in ipairs(files) do
        local n = tostring(f):match("([^/\\]+)%.json$")
        if n then table.insert(out, n) end
    end
    table.sort(out, function(a, b) return a:lower() < b:lower() end)
    return out
end

function Library:GetAutoload()
    local p = Library.Folder .. "/autoload.txt"
    if typeof(isfile) == "function" and typeof(readfile) == "function" and isfile(p) then
        local ok, v = pcall(readfile, p)
        if ok and type(v) == "string" then
            v = (v:gsub("^%s+", ""):gsub("%s+$", ""))
            if v ~= "" then return v end
        end
    end
    return nil
end

function Library:SetAutoload(name)
    local path, clean = ConfigPath(name)
    if not path then return false, "Select a config first." end
    if typeof(writefile) ~= "function" then return false, "This executor has no writefile." end
    if typeof(isfile) == "function" and not isfile(path) then return false, "No config named '" .. clean .. "'." end
    local ok, err = pcall(function()
        if typeof(isfolder) == "function" and not isfolder(Library.Folder) then makefolder(Library.Folder) end
        writefile(Library.Folder .. "/autoload.txt", clean)
    end)
    if not ok then return false, "Failed: " .. tostring(err) end
    return true, "'" .. clean .. "' will load on startup."
end

function Library:RemoveAutoload()
    local p = Library.Folder .. "/autoload.txt"
    if typeof(isfile) == "function" and typeof(delfile) == "function" and isfile(p) then
        local ok, err = pcall(delfile, p)
        if not ok then return false, "Failed: " .. tostring(err) end
    end
    return true, "Autoload removed."
end

function Library:DeleteConfig(name)
    local path, clean = ConfigPath(name)
    if not path then return false, "Select a config first." end
    if typeof(delfile) ~= "function" then return false, "This executor has no delfile." end
    if typeof(isfile) == "function" and not isfile(path) then return false, "No config named '" .. clean .. "'." end
    local ok, err = pcall(delfile, path)
    if not ok then return false, "Delete failed: " .. tostring(err) end
    if Library:GetAutoload() == clean then Library:RemoveAutoload() end
    return true, "Deleted config '" .. clean .. "'."
end

function Library:LoadAutoload()
    local name = Library:GetAutoload()
    if not name then return false, "No autoload set." end
    return Library:LoadConfig(name)
end

---------------------------------------------------------------------------
-- section + elements
---------------------------------------------------------------------------
local Section = {}
Section.__index = Section

function Section:_next()
    self._order = self._order + 1
    return self._order
end

-- adds a row; "sep" rows (settings) get a divider line between each other,
-- a small spacer when switching between sep / plain rows
function Section:_row(height, sep, search)
    local gap
    if self._hasRows then
        if sep and self._prevSep then
            gap = Create("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 7), LayoutOrder = self:_next(), Parent = self.Container })
            Create("Frame", { BorderSizePixel = 0, Position = UDim2.fromOffset(0, 3), Size = UDim2.new(1, 0, 0, 1), Theme = { BackgroundColor3 = "Divider" }, Parent = gap })
        elseif sep or self._prevSep then
            gap = Create("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 4), LayoutOrder = self:_next(), Parent = self.Container })
        end
    end
    local row = Create("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, height or 0),
        AutomaticSize = height and Enum.AutomaticSize.None or AUTO_Y,
        LayoutOrder = self:_next(),
        Parent = self.Container,
    })
    self._hasRows = true
    self._prevSep = sep and true or false
    table.insert(self.Rows, { Frame = row, Gap = gap, Search = string.lower(search or "") })
    return row
end

local function HeadHeight(cfg)
    return cfg.Description and 32 or 16
end

local function NameDesc(row, cfg, right)
    local name = Text({ Text = cfg.Name or "", Font = FONT_MED, TextSize = 13, Size = UDim2.new(1, -right, 0, 16), TextTruncate = Enum.TextTruncate.AtEnd, Parent = row })
    local desc
    if cfg.Description then
        desc = Text({ Text = cfg.Description, Font = FONT_MED, TextSize = 11, Theme = { TextColor3 = "SubText" }, Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, -right, 0, 14), TextTruncate = Enum.TextTruncate.AtEnd, Parent = row })
    end
    return name, desc
end

local function SearchText(cfg)
    return (cfg.Name or "") .. " " .. (cfg.Description or "")
end

function Section:AddToggle(cfg)
    cfg = cfg or {}
    local Toggle = { Type = "Toggle", Value = cfg.Default == true, Default = cfg.Default == true }
    -- optional keybind: cfg.Keybind = Enum.KeyCode.X (bound) or "None" (bindable, unbound)
    -- modes like the Linoria key picker: Toggle (press flips), Hold (on while held), Always (forced on)
    local bindable = cfg.Keybind ~= nil
    local defaultKey = typeof(cfg.Keybind) == "EnumItem" and cfg.Keybind or nil
    Toggle.Key, Toggle.DefaultKey = defaultKey, defaultKey
    Toggle.Mode = cfg.KeybindMode or "Toggle"
    Toggle.DefaultMode = Toggle.Mode
    local H = HeadHeight(cfg)
    local row = self:_row(H, true, SearchText(cfg))
    NameDesc(row, cfg, bindable and 100 or 44)

    local Track = Create("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0, H / 2), Size = UDim2.fromOffset(28, 14), BackgroundColor3 = T.ToggleOff, Parent = row }, { Corner(7) })
    local Knob = Create("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 2, 0.5, 0), Size = UDim2.fromOffset(10, 10), BackgroundColor3 = T.SubText, Parent = Track }, { Corner(5) })
    local hit = Hitbox(row, UDim2.new(1, 0, 1, 8), UDim2.fromOffset(0, -4))
    local hovering = false

    local Badge
    local listening = false
    local function renderBadge()
        if not Badge then return end
        Badge.Text = listening and "[...]" or ("[" .. KeyName(Toggle.Key) .. "]")
        Badge.TextColor3 = listening and T.Accent or T.SubText
    end
    if bindable then
        Badge = Create("TextButton", {
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, -38, 0, H / 2),
            Size = UDim2.new(0, 0, 0, 18),
            AutomaticSize = AUTO_X,
            BackgroundTransparency = 1,
            Font = FONT_MED,
            TextSize = 12,
            AutoButtonColor = false,
            TextXAlignment = RIGHT,
            Text = "",
            ZIndex = 6,
            Parent = row,
        })
        function Toggle:SetKey(key)
            Toggle.Key = key
            renderBadge()
            Library._refreshKeybinds()
        end
        function Toggle:SetMode(mode)
            Toggle.Mode = mode
            if mode == "Always" then Toggle:Set(true) elseif mode == "Hold" then Toggle:Set(false) end
            Library._refreshKeybinds()
        end
        function Toggle:ResetKey()
            Toggle:SetKey(Toggle.DefaultKey)
            Toggle:SetMode(Toggle.DefaultMode)
        end
        local function openModes()
            Library._openModeMenu(Badge, Toggle.Mode, function(mode) Toggle:SetMode(mode) end)
        end
        -- PC: click = rebind, right-click = mode menu. Touch (no keyboard): tap = mode menu.
        OnTap(Badge, function()
            if Library.IsMobile then openModes() return end
            if listening then return end
            listening = true
            Library._listening = true
            renderBadge()
        end)
        Connect(Badge.MouseButton2Click, openModes)
        Connect(Badge.MouseEnter, function() if not listening then Badge.TextColor3 = T.Text end end)
        Connect(Badge.MouseLeave, renderBadge)
        Connect(UserInputService.InputBegan, function(input, gpe)
            if listening then
                local key = CaptureKey(input)
                if key == nil then return end
                listening = false
                task.defer(function() Library._listening = false end)
                if key == Enum.KeyCode.Escape or key == Enum.KeyCode.Backspace then key = nil end
                Toggle:SetKey(key)
                return
            end
            if gpe or Library._listening or UserInputService:GetFocusedTextBox() then return end
            if KeyMatches(input, Toggle.Key) then
                if Toggle.Mode == "Toggle" then
                    Toggle:Set(not Toggle.Value)
                elseif Toggle.Mode == "Hold" then
                    Toggle:Set(true)
                end
            end
        end)
        Connect(UserInputService.InputEnded, function(input)
            if Toggle.Mode == "Hold" and Toggle.Value and KeyMatches(input, Toggle.Key) then Toggle:Set(false) end
        end)
        table.insert(Library.KeybindEntries, {
            Name = cfg.ListName or ((cfg.Name == nil or cfg.Name == "Enabled") and self.Title or cfg.Name),
            Key = function() return Toggle.Key end,
            Active = function() return Toggle.Value end,
            Mode = function() return Toggle.Mode end,
        })
        table.insert(Library.Refreshers, renderBadge)
        renderBadge()
    end

    local function render(instant)
        local t = instant and 0 or 0.2
        local on = Toggle.Value
        Tween(Track, { BackgroundColor3 = on and T.Accent or (hovering and T.ToggleOff:Lerp(T.SubText, 0.25) or T.ToggleOff) }, t)
        Tween(Knob, {
            Position = on and UDim2.new(0, 16, 0.5, 0) or UDim2.new(0, 2, 0.5, 0),
            BackgroundColor3 = on and OnAccent() or T.SubText,
        }, t)
    end

    function Toggle:Set(value)
        Toggle.Value = value == true
        SetFlag(cfg, Toggle.Value)
        render()
        if bindable then Library._refreshKeybinds() end
        SafeCall(cfg.Callback, Toggle.Value)
        SafeCall(Toggle.Changed, Toggle.Value)
    end
    function Toggle:Get() return Toggle.Value end
    function Toggle:Encode()
        if bindable then return { v = Toggle.Value, k = Toggle.Key and tostring(Toggle.Key) or "None", m = Toggle.Mode } end
        return Toggle.Value
    end
    function Toggle:Decode(v)
        if type(v) == "table" then
            if bindable then
                Toggle:SetKey(ParseKey(v.k))
                if v.m == "Always" or v.m == "Toggle" or v.m == "Hold" then Toggle.Mode = v.m end
            end
            Toggle:Set(v.v == true)
        else
            Toggle:Set(v == true)
        end
    end

    Connect(hit.MouseEnter, function() hovering = true render() end)
    Connect(hit.MouseLeave, function() hovering = false render() end)
    OnTap(hit, function() Toggle:Set(not Toggle.Value) end)
    table.insert(Library.Refreshers, function() render(true) end)
    Register(Toggle, cfg)
    render(true)
    if bindable then Library._refreshKeybinds() end
    return Toggle
end

local function MakeButton(parent, bcfg, size, order)
    local btn = Create("TextButton", {
        Size = size,
        AutoButtonColor = false,
        Text = bcfg.Name or "Button",
        Font = FONT_BOLD,
        TextSize = 12,
        LayoutOrder = order or 0,
        Theme = { BackgroundColor3 = "Element", TextColor3 = "Text" },
        Parent = parent,
    }, { Corner(5) })
    Connect(btn.MouseEnter, function() Tween(btn, { BackgroundColor3 = T.ElementHover }, 0.15) end)
    Connect(btn.MouseLeave, function() Tween(btn, { BackgroundColor3 = T.Element }, 0.15) end)
    OnTap(btn, function()
        btn.BackgroundColor3 = T.Accent:Lerp(T.Element, 0.5)
        Tween(btn, { BackgroundColor3 = T.ElementHover }, 0.35)
        SafeCall(bcfg.Callback)
    end)
    return btn
end

function Section:AddButton(cfg)
    cfg = cfg or {}
    local row = self:_row(28, false, cfg.Name)
    local btn = MakeButton(row, cfg, UDim2.fromScale(1, 1))
    return { Instance = btn, SetText = function(_, t) btn.Text = t end }
end

function Section:AddButtons(list)
    list = list or {}
    local names = {}
    for _, b in ipairs(list) do table.insert(names, b.Name or "") end
    local row = self:_row(28, false, table.concat(names, " "))
    List(4, true).Parent = row
    local n, out = math.max(#list, 1), {}
    for i, b in ipairs(list) do
        out[i] = MakeButton(row, b, UDim2.new(1 / n, -4 * (n - 1) / n, 1, 0), i)
    end
    return out
end

function Section:AddSlider(cfg)
    cfg = cfg or {}
    local min, max = cfg.Min or 0, cfg.Max or 100
    local inc = cfg.Increment or 1
    local decimals = 0
    do
        local s = tostring(inc)
        local dot = s:find("%.")
        if dot then decimals = #s - dot end
    end
    local function snap(v)
        v = math.clamp(v, min, max)
        v = min + math.floor((v - min) / inc + 0.5) * inc
        return math.clamp(tonumber(string.format("%." .. decimals .. "f", v)), min, max)
    end
    local function fmt(v)
        return string.format("%." .. decimals .. "f", v) .. (cfg.Suffix or "")
    end

    local Slider = { Type = "Slider", Value = snap(cfg.Default or min) }
    Slider.Default = Slider.Value
    local H = HeadHeight(cfg)
    local row = self:_row(H + 14, true, SearchText(cfg))
    NameDesc(row, cfg, 90)
    local ValueBox = Create("TextBox", {
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, 0, 0, 0),
        Size = UDim2.fromOffset(80, 16),
        BackgroundTransparency = 1,
        Font = FONT_MED,
        TextSize = 12,
        TextXAlignment = RIGHT,
        ClearTextOnFocus = false,
        Text = "",
        Theme = { TextColor3 = "SubText" },
        Parent = row,
    })
    local Track = Create("Frame", { Position = UDim2.new(0, 0, 1, -4), Size = UDim2.new(1, 0, 0, 4), Theme = { BackgroundColor3 = "ToggleOff" }, Parent = row }, { Corner(2) })
    local Fill = Create("Frame", { Size = UDim2.new(0, 0, 1, 0), BorderSizePixel = 0, Theme = { BackgroundColor3 = "Accent" }, Parent = Track }, { Corner(2) })
    local Knob = Create("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 0, 0.5, 0), Size = UDim2.fromOffset(10, 10), BackgroundColor3 = WHITE, ZIndex = 2, Parent = Track }, { Corner(5), Stroke("Panel", 2) })
    local hit = Hitbox(Track, UDim2.new(1, 10, 0, 18), UDim2.new(0, -5, 0.5, -9))

    local function render(instant)
        local a = (max > min) and (Slider.Value - min) / (max - min) or 0
        Tween(Fill, { Size = UDim2.new(a, 0, 1, 0) }, instant and 0 or 0.1)
        Tween(Knob, { Position = UDim2.new(a, 0, 0.5, 0) }, instant and 0 or 0.1)
        ValueBox.Text = fmt(Slider.Value)
    end

    function Slider:Set(value)
        value = snap(tonumber(value) or Slider.Value)
        local changed = value ~= Slider.Value
        Slider.Value = value
        SetFlag(cfg, value)
        render()
        if changed then
            SafeCall(cfg.Callback, value)
            SafeCall(Slider.Changed, value)
        end
    end
    function Slider:Get() return Slider.Value end
    function Slider:Encode() return Slider.Value end
    function Slider:Decode(v) Slider:Set(v) end

    local dragging = false
    local function update(x)
        local a = math.clamp((x - Track.AbsolutePosition.X) / Track.AbsoluteSize.X, 0, 1)
        Slider:Set(min + (max - min) * a)
    end
    Connect(hit.InputBegan, function(input)
        if not IsPress(input) then return end
        dragging = true
        update(input.Position.X)
        Tween(Knob, { Size = UDim2.fromOffset(13, 13) }, 0.15)
    end)
    Connect(UserInputService.InputChanged, function(input)
        if dragging and IsMove(input) then update(input.Position.X) end
    end)
    Connect(UserInputService.InputEnded, function(input)
        if dragging and IsPress(input) then
            dragging = false
            Tween(Knob, { Size = UDim2.fromOffset(10, 10) }, 0.15)
        end
    end)
    Connect(ValueBox.Focused, function() ValueBox.Text = string.format("%." .. decimals .. "f", Slider.Value) end)
    Connect(ValueBox.FocusLost, function()
        local n = tonumber((ValueBox.Text:gsub("[^%d%.%-]", "")))
        if n then Slider:Set(n) end
        render(true)
    end)

    Register(Slider, cfg)
    render(true)
    return Slider
end

function Section:AddDropdown(cfg)
    cfg = cfg or {}
    local multi = cfg.Multi == true
    local H = HeadHeight(cfg)
    local FY, FH = H + 6, 28
    local CLOSED = FY + FH

    local function toSet(v)
        local set = {}
        if type(v) == "table" then
            for k, x in pairs(v) do
                if x == true then set[k] = true elseif type(k) == "number" then set[x] = true end
            end
        elseif v ~= nil then
            set[v] = true
        end
        return set
    end

    local Dropdown = { Type = "Dropdown", Multi = multi, Options = cfg.Options or {}, Open = false, Default = cfg.Default }
    Dropdown.Value = multi and toSet(cfg.Default) or cfg.Default

    local row = self:_row(CLOSED, true, SearchText(cfg))
    row.ClipsDescendants = true
    NameDesc(row, cfg, 0)

    local Field = Create("TextButton", { Position = UDim2.fromOffset(0, FY), Size = UDim2.new(1, 0, 0, FH), AutoButtonColor = false, Text = "", Theme = { BackgroundColor3 = "Field" }, Parent = row }, { Corner(5) })
    local Selected = Text({ Font = FONT_MED, TextSize = 12, Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -36, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd, Parent = Field })
    local Chev = Image("chevron-down", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -9, 0.5, 0), Size = UDim2.fromOffset(14, 14), Theme = { ImageColor3 = "SubText" }, Parent = Field })

    local OptList = Create("ScrollingFrame", {
        Position = UDim2.fromOffset(0, CLOSED + 4),
        Size = UDim2.new(1, 0, 0, 0),
        BorderSizePixel = 0,
        ScrollBarThickness = 2,
        CanvasSize = UDim2.new(),
        AutomaticCanvasSize = AUTO_Y,
        ScrollingDirection = Enum.ScrollingDirection.Y,
        Theme = { BackgroundColor3 = "Field", ScrollBarImageColor3 = "Divider" },
        Parent = row,
    }, { Corner(5), Pad(4, 4, 4, 4), List(2) })

    local items = {}
    local function isSelected(opt)
        if multi then return Dropdown.Value[opt] == true end
        return Dropdown.Value == opt
    end
    local function displayText()
        if multi then
            local out = {}
            for _, o in ipairs(Dropdown.Options) do
                if Dropdown.Value[o] then table.insert(out, tostring(o)) end
            end
            return #out > 0 and table.concat(out, ", ") or nil
        end
        return Dropdown.Value ~= nil and tostring(Dropdown.Value) or nil
    end
    local function renderItems(instant)
        local t = instant and 0 or 0.15
        for opt, it in pairs(items) do
            local s = isSelected(opt)
            Tween(it.Label, { TextColor3 = s and T.Text or T.SubText }, t)
            Tween(it.Bar, { BackgroundTransparency = s and 0 or 1, BackgroundColor3 = T.Accent }, t)
            Tween(it.Btn, { BackgroundTransparency = s and 0 or 1, BackgroundColor3 = T.Element }, t)
        end
        local txt = displayText()
        Selected.Text = txt or "None"
        Selected.TextColor3 = txt and T.Text or T.SubText
    end
    local function listHeight()
        local n = math.min(#Dropdown.Options, cfg.MaxVisible or 6)
        return n * 26 + math.max(n - 1, 0) * 2 + 8
    end

    function Dropdown:Toggle(state)
        if state == nil then state = not Dropdown.Open end
        Dropdown.Open = state
        local h = state and listHeight() or 0
        Tween(OptList, { Size = UDim2.new(1, 0, 0, h) }, 0.25)
        Tween(row, { Size = UDim2.new(1, 0, 0, CLOSED + (state and h + 4 or 0)) }, 0.25)
        Tween(Chev, { Rotation = state and 180 or 0 }, 0.25)
    end

    function Dropdown:Set(value)
        if multi then Dropdown.Value = toSet(value) else Dropdown.Value = value end
        SetFlag(cfg, Dropdown.Value)
        renderItems()
        SafeCall(cfg.Callback, Dropdown.Value)
        SafeCall(Dropdown.Changed, Dropdown.Value)
    end
    function Dropdown:Get() return Dropdown.Value end
    function Dropdown:Encode()
        if not multi then return Dropdown.Value end
        local out = {}
        for _, o in ipairs(Dropdown.Options) do
            if Dropdown.Value[o] then table.insert(out, o) end
        end
        return out
    end
    function Dropdown:Decode(v) Dropdown:Set(v) end

    local function build()
        for _, it in pairs(items) do it.Btn:Destroy() end
        items = {}
        for i, opt in ipairs(Dropdown.Options) do
            local btn = Create("TextButton", { Size = UDim2.new(1, 0, 0, 26), BackgroundColor3 = T.Element, BackgroundTransparency = 1, AutoButtonColor = false, Text = "", LayoutOrder = i, Parent = OptList }, { Corner(4) })
            local bar = Create("Frame", { Size = UDim2.fromOffset(3, 12), Position = UDim2.new(0, 6, 0.5, -6), BackgroundColor3 = T.Accent, BackgroundTransparency = 1, BorderSizePixel = 0, Parent = btn }, { Corner(2) })
            local lbl = Text({ Text = tostring(opt), Font = FONT_MED, TextSize = 12, TextColor3 = T.SubText, Position = UDim2.fromOffset(16, 0), Size = UDim2.new(1, -22, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd, Parent = btn })
            items[opt] = { Btn = btn, Bar = bar, Label = lbl }
            Connect(btn.MouseEnter, function() if not isSelected(opt) then Tween(lbl, { TextColor3 = T.Text }, 0.1) end end)
            Connect(btn.MouseLeave, function() if not isSelected(opt) then Tween(lbl, { TextColor3 = T.SubText }, 0.1) end end)
            OnTap(btn, function()
                if multi then
                    local set = table.clone(Dropdown.Value)
                    set[opt] = (not set[opt]) or nil
                    Dropdown:Set(set)
                else
                    Dropdown:Set(opt)
                    Dropdown:Toggle(false)
                end
            end)
        end
        renderItems(true)
    end

    function Dropdown:Refresh(options, keepValue)
        Dropdown.Options = options or {}
        if not keepValue then Dropdown.Value = multi and {} or nil end
        SetFlag(cfg, Dropdown.Value)
        build()
        if Dropdown.Open then Dropdown:Toggle(true) end
    end

    Connect(Field.MouseEnter, function() Tween(Field, { BackgroundColor3 = T.Element }, 0.15) end)
    Connect(Field.MouseLeave, function() Tween(Field, { BackgroundColor3 = T.Field }, 0.15) end)
    OnTap(Field, function() Dropdown:Toggle() end)
    table.insert(Library.Refreshers, function() renderItems(true) end)
    Register(Dropdown, cfg)
    build()
    return Dropdown
end

function Section:AddInput(cfg)
    cfg = cfg or {}
    local Input = { Type = "Input", Value = cfg.Default or "", Default = cfg.Default or "" }
    local row = self:_row(50, false, cfg.Name)
    Text({ Text = cfg.Name or "Input", Font = FONT_MED, TextSize = 13, Size = UDim2.new(1, 0, 0, 16), Parent = row })
    local Box = Create("TextBox", {
        Position = UDim2.fromOffset(0, 22),
        Size = UDim2.new(1, 0, 0, 28),
        Font = FONT_MED,
        TextSize = 12,
        PlaceholderText = cfg.Placeholder or "",
        Text = tostring(Input.Value),
        ClearTextOnFocus = false,
        TextXAlignment = LEFT,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ClipsDescendants = true,
        Theme = { BackgroundColor3 = "Field", TextColor3 = "Text", PlaceholderColor3 = "SubText" },
        Parent = row,
    }, { Corner(5), Pad(0, 10, 0, 10) })
    local BoxStroke = Create("UIStroke", { Transparency = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Theme = { Color = "Accent" }, Parent = Box })
    Input.Instance = Box

    function Input:Set(value)
        Input.Value = value
        Box.Text = tostring(value)
        SetFlag(cfg, value)
        SafeCall(cfg.Callback, value)
        SafeCall(Input.Changed, value)
    end
    function Input:Get() return Input.Value end
    function Input:Encode() return Input.Value end
    function Input:Decode(v) Input:Set(v) end

    local function submit()
        local txt = Box.Text
        if cfg.Numeric then
            local n = tonumber(txt)
            if not n then Box.Text = tostring(Input.Value) return end
            txt = n
        end
        if txt ~= Input.Value then Input:Set(txt) end
    end

    Connect(Box.Focused, function() Tween(BoxStroke, { Transparency = 0.35 }, 0.15) end)
    Connect(Box.FocusLost, function()
        Tween(BoxStroke, { Transparency = 1 }, 0.15)
        submit()
        if cfg.ClearOnSubmit then Box.Text = "" end
    end)
    if cfg.Live then
        Connect(Box:GetPropertyChangedSignal("Text"), function()
            if Box:IsFocused() then submit() end
        end)
    end

    Register(Input, cfg)
    return Input
end

function Section:AddKeybind(cfg)
    cfg = cfg or {}
    -- Mode (Linoria key picker): Toggle = press flips the state, Hold = active while held, Always = always active.
    -- cfg.NoModes hides the mode menu (menu key). State: Keybind.Active / Keybind:GetState(); Callback(state) on change.
    local Keybind = { Type = "Keybind", Value = cfg.Default, Default = cfg.Default, Mode = cfg.Mode or "Toggle" }
    Keybind.DefaultMode = Keybind.Mode
    Keybind.Active = Keybind.Mode == "Always"
    local H = HeadHeight(cfg)
    local row = self:_row(H, true, SearchText(cfg))
    NameDesc(row, cfg, 90)
    local Badge = Create("TextButton", {
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, 0, 0, H / 2),
        Size = UDim2.new(0, 0, 0, 18),
        AutomaticSize = AUTO_X,
        BackgroundTransparency = 1,
        Font = FONT_MED,
        TextSize = 12,
        AutoButtonColor = false,
        TextXAlignment = RIGHT,
        Text = "",
        TextColor3 = T.SubText,
        Parent = row,
    })

    local listening = false
    local function render()
        Badge.Text = listening and "[...]" or ("[" .. KeyName(Keybind.Value) .. "]")
        Badge.TextColor3 = listening and T.Accent or T.SubText
    end

    local function setActive(state)
        if Keybind.Active == state then return end
        Keybind.Active = state
        Library._refreshKeybinds()
        SafeCall(cfg.Callback, state)
    end

    function Keybind:Set(key)
        Keybind.Value = key
        if Keybind.Mode ~= "Always" then Keybind.Active = false end
        SetFlag(cfg, key)
        render()
        Library._refreshKeybinds()
        SafeCall(cfg.ChangedCallback, key)
        SafeCall(Keybind.Changed, key)
    end
    function Keybind:SetMode(mode)
        Keybind.Mode = mode
        setActive(mode == "Always")
        Library._refreshKeybinds()
    end
    function Keybind:ResetKey() Keybind:SetMode(Keybind.DefaultMode) end
    function Keybind:Get() return Keybind.Value end
    function Keybind:GetState() return Keybind.Active end
    function Keybind:Encode() return { k = Keybind.Value and tostring(Keybind.Value) or "None", m = Keybind.Mode } end
    function Keybind:Decode(v)
        local keyText = type(v) == "table" and v.k or v
        local key = ParseKey(keyText)
        if key then
            Keybind:Set(key)
        elseif not cfg.NoClear then
            Keybind:Set(nil)
        end
        if type(v) == "table" and (v.m == "Always" or v.m == "Toggle" or v.m == "Hold") then Keybind:SetMode(v.m) end
    end

    local function openModes()
        if cfg.NoModes then return end
        Library._openModeMenu(Badge, Keybind.Mode, function(mode) Keybind:SetMode(mode) end)
    end
    -- PC: click = rebind, right-click = mode menu. Touch (no keyboard): tap = mode menu.
    OnTap(Badge, function()
        if Library.IsMobile and not cfg.NoModes then openModes() return end
        if listening then return end
        listening = true
        Library._listening = true
        render()
    end)
    Connect(Badge.MouseButton2Click, openModes)
    Connect(Badge.MouseEnter, function() if not listening then Badge.TextColor3 = T.Text end end)
    Connect(Badge.MouseLeave, function() render() end)

    Connect(UserInputService.InputBegan, function(input, gpe)
        if listening then
            local key = CaptureKey(input)
            if key == nil then return end
            listening = false
            task.defer(function() Library._listening = false end)
            if key == Enum.KeyCode.Escape or key == Enum.KeyCode.Backspace then
                if cfg.NoClear then render() return end
                key = nil
            end
            Keybind:Set(key)
            return
        end
        if gpe or Library._listening or UserInputService:GetFocusedTextBox() then return end
        if KeyMatches(input, Keybind.Value) then
            if Keybind.Mode == "Toggle" then
                setActive(not Keybind.Active)
            elseif Keybind.Mode == "Hold" then
                setActive(true)
            end
            SafeCall(cfg.Pressed, Keybind.Value)
        end
    end)
    Connect(UserInputService.InputEnded, function(input)
        if Keybind.Mode == "Hold" and Keybind.Active and KeyMatches(input, Keybind.Value) then setActive(false) end
    end)

    if not cfg.NoList then
        table.insert(Library.KeybindEntries, {
            Name = cfg.ListName or cfg.Name or "Keybind",
            Key = function() return Keybind.Value end,
            Active = function() return Keybind.Active end,
            Mode = function() return Keybind.Mode end,
        })
    end
    table.insert(Library.Refreshers, render)
    Register(Keybind, cfg)
    render()
    Library._refreshKeybinds()
    return Keybind
end

function Section:AddColorPicker(cfg)
    cfg = cfg or {}
    local H = HeadHeight(cfg)
    local PANEL = 154
    local ColorPicker = { Type = "ColorPicker", Value = cfg.Default or WHITE, Open = false }
    ColorPicker.Default = ColorPicker.Value
    local h, s, v = ColorPicker.Value:ToHSV()

    local row = self:_row(H, true, SearchText(cfg))
    row.ClipsDescendants = true
    NameDesc(row, cfg, 44)
    local Swatch = Create("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0, H / 2), Size = UDim2.fromOffset(28, 14), BackgroundColor3 = ColorPicker.Value, Parent = row }, { Corner(4), Stroke("Divider") })
    local headHit = Hitbox(row, UDim2.new(1, 0, 0, H + 8), UDim2.fromOffset(0, -4))

    local Panel = Create("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, H + 10), Size = UDim2.new(1, 0, 0, PANEL - 10), Parent = row })
    local SV = Create("Frame", { Size = UDim2.new(1, 0, 0, 96), BackgroundColor3 = Color3.fromHSV(h, 1, 1), Parent = Panel }, { Corner(5) })
    Create("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, Parent = SV }, {
        Corner(5), Create("UIGradient", { Transparency = NumberSequence.new(0, 1) }),
    })
    Create("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), Parent = SV }, {
        Corner(5), Create("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(1, 0) }),
    })
    local SVCursor = Create("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(10, 10), BackgroundTransparency = 1, ZIndex = 3, Parent = SV }, {
        Corner(5), Create("UIStroke", { Color = WHITE, Thickness = 2 }),
    })
    local svHit = Hitbox(SV)

    local keys = {}
    for i = 0, 6 do table.insert(keys, ColorSequenceKeypoint.new(i / 6, Color3.fromHSV((i / 6) % 1, 1, 1))) end
    local Hue = Create("Frame", { Position = UDim2.fromOffset(0, 104), Size = UDim2.new(1, 0, 0, 8), BackgroundColor3 = WHITE, Parent = Panel }, {
        Corner(4), Create("UIGradient", { Color = ColorSequence.new(keys) }),
    })
    local HueCursor = Create("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(4, 14), BackgroundColor3 = WHITE, ZIndex = 3, Parent = Hue }, {
        Corner(2), Create("UIStroke", { Color = Color3.new(0, 0, 0), Transparency = 0.6 }),
    })
    local hueHit = Hitbox(Hue, UDim2.new(1, 0, 0, 20), UDim2.fromOffset(0, -6))

    local Hex = Create("TextBox", {
        Position = UDim2.fromOffset(0, 120),
        Size = UDim2.new(1, 0, 0, 24),
        Font = FONT_MED,
        TextSize = 12,
        Text = "",
        ClearTextOnFocus = false,
        Theme = { BackgroundColor3 = "Field", TextColor3 = "Text" },
        Parent = Panel,
    }, { Corner(5) })

    local function render()
        local c = Color3.fromHSV(h, s, v)
        ColorPicker.Value = c
        Swatch.BackgroundColor3 = c
        SV.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
        SVCursor.Position = UDim2.new(s, 0, 1 - v, 0)
        HueCursor.Position = UDim2.new(h, 0, 0.5, 0)
        Hex.Text = "#" .. c:ToHex():upper()
    end
    local function commit()
        SetFlag(cfg, ColorPicker.Value)
        SafeCall(cfg.Callback, ColorPicker.Value)
        SafeCall(ColorPicker.Changed, ColorPicker.Value)
    end

    function ColorPicker:Set(color)
        h, s, v = color:ToHSV()
        render()
        commit()
    end
    function ColorPicker:Get() return ColorPicker.Value end
    function ColorPicker:Encode() return ColorPicker.Value:ToHex() end
    function ColorPicker:Decode(hex)
        local ok, c = pcall(Color3.fromHex, tostring(hex))
        if ok and c then ColorPicker:Set(c) end
    end
    function ColorPicker:Toggle(state)
        if state == nil then state = not ColorPicker.Open end
        ColorPicker.Open = state
        Tween(row, { Size = UDim2.new(1, 0, 0, state and H + PANEL or H) }, 0.25)
    end

    local dragSV, dragHue = false, false
    local function updateSV(pos)
        s = math.clamp((pos.X - SV.AbsolutePosition.X) / SV.AbsoluteSize.X, 0, 1)
        v = 1 - math.clamp((pos.Y - SV.AbsolutePosition.Y) / SV.AbsoluteSize.Y, 0, 1)
        render()
        commit()
    end
    local function updateHue(pos)
        h = math.clamp((pos.X - Hue.AbsolutePosition.X) / Hue.AbsoluteSize.X, 0, 1)
        render()
        commit()
    end
    Connect(svHit.InputBegan, function(input) if IsPress(input) then dragSV = true updateSV(input.Position) end end)
    Connect(hueHit.InputBegan, function(input) if IsPress(input) then dragHue = true updateHue(input.Position) end end)
    Connect(UserInputService.InputChanged, function(input)
        if not IsMove(input) then return end
        if dragSV then updateSV(input.Position) elseif dragHue then updateHue(input.Position) end
    end)
    Connect(UserInputService.InputEnded, function(input)
        if IsPress(input) then dragSV, dragHue = false, false end
    end)
    Connect(Hex.FocusLost, function()
        local ok, c = pcall(Color3.fromHex, (Hex.Text:gsub("#", "")))
        if ok and c then ColorPicker:Set(c) else render() end
    end)
    OnTap(headHit, function() ColorPicker:Toggle() end)

    Register(ColorPicker, cfg)
    render()
    return ColorPicker
end

function Section:AddLabel(text)
    local row = self:_row(nil, false, text)
    local lbl = Text({
        Text = text or "",
        Font = FONT_MED,
        TextSize = 12,
        Theme = { TextColor3 = "SubText" },
        TextWrapped = true,
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = AUTO_Y,
        Parent = row,
    })
    return { Instance = lbl, Set = function(_, t) lbl.Text = t end }
end

function Section:AddParagraph(cfg)
    cfg = cfg or {}
    local row = self:_row(nil, false, (cfg.Title or "") .. " " .. (cfg.Content or ""))
    local box = Create("Frame", {
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = AUTO_Y,
        Theme = { BackgroundColor3 = "Field" },
        Parent = row,
    }, { Corner(5), Pad(9, 10, 10, 10), List(3) })
    local title = Text({ Text = cfg.Title or "", Font = FONT_BOLD, TextSize = 12, Size = UDim2.new(1, 0, 0, 15), LayoutOrder = 1, Parent = box })
    local body = Text({ Text = cfg.Content or "", Font = FONT_MED, TextSize = 12, Theme = { TextColor3 = "SubText" }, TextWrapped = true, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = AUTO_Y, LayoutOrder = 2, Parent = box })
    return {
        Set = function(_, t, c)
            if t then title.Text = t end
            if c then body.Text = c end
        end,
    }
end

function Section:AddDivider()
    local row = self:_row(1, false, "")
    row.BackgroundTransparency = 0
    row.BorderSizePixel = 0
    Paint(row, "BackgroundColor3", "Divider")
end

---------------------------------------------------------------------------
-- window
---------------------------------------------------------------------------
local RunService = game:GetService("RunService")

local function SplitTitle(s)
    local a, b = s:match("^(.*%s)(%S+)$")
    if not a then return "", s end
    return a, b
end

local function FormatLeft(sec)
    if sec == nil then return "N/A" end
    if sec == math.huge or sec > 315360000 then return "Lifetime" end
    if sec <= 0 then return "Expired" end
    local d, h = math.floor(sec / 86400), math.floor(sec % 86400 / 3600)
    local m, s = math.floor(sec % 3600 / 60), math.floor(sec % 60)
    if d > 0 then return string.format("%dd %dh left", d, h) end
    if h > 0 then return string.format("%dh %dm left", h, m) end
    if m > 0 then return string.format("%dm %ds left", m, s) end
    return string.format("%ds left", s)
end

function Library:CreateWindow(cfg)
    cfg = cfg or {}
    if cfg.ToggleKey then Library.ToggleKey = cfg.ToggleKey end
    if cfg.Accent then T.Accent = cfg.Accent end
    if cfg.Folder then Library.Folder = cfg.Folder end

    local SIZE      = cfg.Size or UDim2.fromOffset(747, 523)
    local SIDE_OPEN = 214
    local SIDE_SHUT = 64
    local M         = 12
    local HEADER    = 50
    local MIN_W, MIN_H = 520, 360
    local Window = { Tabs = {}, Query = "", Collapsed = false }
    Library.Window = Window
    local side = SIDE_OPEN

    local Gui = Create("ScreenGui", {
        Name = "TN_" .. HttpService:GenerateGUID(false):sub(1, 8),
        ResetOnSpawn = false,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        DisplayOrder = 10000,
    })
    Mount(Gui)
    Library.Gui = Gui

    local Root = Create("Frame", { Name = "Root", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = SIZE, BackgroundTransparency = 1, Parent = Gui })
    local MainScale = Create("UIScale", { Scale = 1, Parent = Root })
    Library.Main, Library.MainScale = Root, MainScale
    local Main = Create("Frame", { Size = UDim2.fromScale(1, 1), Theme = { BackgroundColor3 = "Background" }, Parent = Root }, { Corner(8) })

    -- tooltip for the collapsed sidebar
    local Tip = Create("Frame", { AnchorPoint = Vector2.new(0, 0.5), Size = UDim2.fromOffset(0, 26), AutomaticSize = AUTO_X, Visible = false, ZIndex = 20, Theme = { BackgroundColor3 = "ElementHover" }, Parent = Gui }, { Corner(6), Pad(0, 10, 0, 10) })
    local TipText = Text({ Font = FONT_MED, TextSize = 12, Size = UDim2.new(0, 0, 1, 0), AutomaticSize = AUTO_X, ZIndex = 21, Parent = Tip })
    local function ShowTip(obj, text)
        if not Window.Collapsed then return end
        TipText.Text = text
        local p, s = obj.AbsolutePosition, obj.AbsoluteSize
        Tip.Position = UDim2.fromOffset(p.X + s.X + 10, p.Y + s.Y / 2)
        Tip.Visible = true
    end
    local function HideTip() Tip.Visible = false end

    -- sidebar ---------------------------------------------------------------
    local Sidebar = Create("Frame", { BackgroundTransparency = 1, Size = UDim2.new(0, side, 1, 0), ClipsDescendants = true, Parent = Main })
    local Brand = Create("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 58), Parent = Sidebar })
    local LogoBtn = Create("TextButton", { BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Position = UDim2.fromOffset(16, 14), Size = UDim2.fromOffset(28, 30), Parent = Brand })
    local BrandDino = Dino(LogoBtn, UDim2.fromScale(1, 1))
    local ExpandIcon = Image("sidebar", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(18, 18), Visible = false, Theme = { ImageColor3 = "Text" }, Parent = LogoBtn })
    local TitleLbl = Text({ RichText = true, Font = FONT_BOLD, TextSize = 14, Position = UDim2.fromOffset(54, 14), Size = UDim2.new(1, -100, 0, 16), Parent = Brand })
    local SubLbl = Text({ Text = "", Font = FONT_MED, TextSize = 12, Theme = { TextColor3 = "SubText" }, Position = UDim2.fromOffset(54, 31), Size = UDim2.new(1, -100, 0, 14), TextTruncate = Enum.TextTruncate.AtEnd, Parent = Brand })
    -- subtitle is optional; without one the title sits centred next to the dino
    local function setSubtitle(t)
        SubLbl.Text = t or ""
        SubLbl.Visible = t ~= nil and t ~= ""
        TitleLbl.Position = UDim2.fromOffset(54, SubLbl.Visible and 14 or 21)
    end
    setSubtitle(cfg.Subtitle)
    local CollapseBtn = Create("TextButton", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 15), Size = UDim2.fromOffset(28, 28), BackgroundTransparency = 1, AutoButtonColor = false, Text = "", Theme = { BackgroundColor3 = "Element" }, Parent = Brand }, { Corner(6) })
    local CollapseIcon = Image("sidebar", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(16, 16), Theme = { ImageColor3 = "SubText" }, Parent = CollapseBtn })

    local titleStr = cfg.Title or "The Network"
    local function paintTitle()
        local a, b = SplitTitle(titleStr)
        TitleLbl.Text = Esc(a) .. '<font color="#' .. T.Accent:ToHex() .. '">' .. Esc(b) .. "</font>"
    end
    paintTitle()
    table.insert(Library.Refreshers, paintTitle)

    local TabList = Create("ScrollingFrame", {
        Position = UDim2.fromOffset(0, 60),
        Size = UDim2.new(1, 0, 1, -(60 + 68)),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 0,
        CanvasSize = UDim2.new(),
        AutomaticCanvasSize = AUTO_Y,
        ScrollingDirection = Enum.ScrollingDirection.Y,
        Parent = Sidebar,
    }, { Pad(6, 12, 6, 12), List(6) })

    -- bottom card: license time left only
    local Card = Create("Frame", { Position = UDim2.new(0, 12, 1, -56), Size = UDim2.new(1, -24, 0, 44), ClipsDescendants = true, Theme = { BackgroundColor3 = "Panel" }, Parent = Sidebar }, { Corner(6) })
    local CardTitle = Text({ Text = "License", Font = FONT_BOLD, TextSize = 13, Position = UDim2.fromOffset(12, 7), Size = UDim2.new(1, -20, 0, 15), Parent = Card })
    local LeftLbl = Text({ Font = FONT_MED, TextSize = 11, Theme = { TextColor3 = "SubText" }, Position = UDim2.fromOffset(12, 23), Size = UDim2.new(1, -20, 0, 13), TextTruncate = Enum.TextTruncate.AtEnd, Parent = Card })
    -- collapsed rail: the card shrinks to a clock icon (hover = tooltip with the time left)
    local CardIcon = Image("clock", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(16, 16), ImageTransparency = 1, Theme = { ImageColor3 = "SubText" }, Parent = Card })
    local CardHit = Hitbox(Card)

    -- expiry: cfg.Expires (unix time), cfg.SecondsLeft, or Luarmor's LRM_SecondsLeft if it is global
    local expiresAt
    local statusText = cfg.Status
    local function setSecondsLeft(sec)
        if type(sec) ~= "number" then expiresAt = nil
        elseif sec == math.huge then expiresAt = math.huge
        else expiresAt = os.time() + sec end
    end
    if type(cfg.Expires) == "number" then
        expiresAt = cfg.Expires
    elseif cfg.SecondsLeft ~= nil then
        setSecondsLeft(cfg.SecondsLeft)
    else
        setSecondsLeft(rawget(genv, "LRM_SecondsLeft") or rawget(_G, "LRM_SecondsLeft"))
    end
    local function leftText()
        if statusText then return statusText end
        if expiresAt == nil then return FormatLeft(nil) end
        if expiresAt == math.huge then return FormatLeft(math.huge) end
        return FormatLeft(expiresAt - os.time())
    end
    local tick -- set after the watermark exists

    -- header ----------------------------------------------------------------
    local Content = Create("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(side, 0), Size = UDim2.new(1, -(side + M), 1, 0), Parent = Main })
    local Header = Create("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, HEADER), Parent = Content })
    local HeadIcon = Image(nil, { Size = UDim2.fromOffset(18, 18), Position = UDim2.fromOffset(2, 17), Theme = { ImageColor3 = "Accent" }, Parent = Header })
    local HeadTitle = Text({ Font = FONT_BOLD, TextSize = 13, Position = UDim2.fromOffset(30, 11), Size = UDim2.new(0, 0, 0, 16), AutomaticSize = AUTO_X, Parent = Header })
    local HeadDesc = Text({ Font = FONT_MED, TextSize = 11, Theme = { TextColor3 = "SubText" }, Position = UDim2.fromOffset(30, 28), Size = UDim2.new(0, 0, 0, 14), AutomaticSize = AUTO_X, Parent = Header })

    local Gear = Create("TextButton", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 10), Size = UDim2.fromOffset(32, 32), AutoButtonColor = false, Text = "", Theme = { BackgroundColor3 = "Panel" }, Parent = Header }, { Corner(6) })
    local GearIcon = Image("settings", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(16, 16), Theme = { ImageColor3 = "SubText" }, Parent = Gear })

    local SearchFrame = Create("Frame", { Position = UDim2.fromOffset(200, 10), Size = UDim2.new(1, -240, 0, 32), Theme = { BackgroundColor3 = "Panel" }, Parent = Header }, { Corner(6) })
    local SearchStroke = Create("UIStroke", { Transparency = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Theme = { Color = "Accent" }, Parent = SearchFrame })
    Image("search", { Position = UDim2.new(0, 10, 0.5, -7), Size = UDim2.fromOffset(14, 14), Theme = { ImageColor3 = "SubText" }, Parent = SearchFrame })
    local Search = Create("TextBox", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(31, 0),
        Size = UDim2.new(1, -39, 1, 0),
        Font = FONT_MED,
        TextSize = 12,
        Text = "",
        PlaceholderText = Library.IsMobile and "Search..." or "Search... (Ctrl + K)",
        ClearTextOnFocus = false,
        TextXAlignment = LEFT,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Theme = { TextColor3 = "Text", PlaceholderColor3 = "SubText" },
        Parent = SearchFrame,
    })

    -- title + description are always shown in full (labels auto-size to the rendered text);
    -- the search bar takes whatever space is left before the gear
    local function layoutHeader()
        local tw = math.max(HeadTitle.AbsoluteSize.X, HeadDesc.AbsoluteSize.X) / math.max(MainScale.Scale, 0.01)
        local left = 30 + math.ceil(tw) + 20
        SearchFrame.Position = UDim2.fromOffset(left, 10)
        SearchFrame.Size = UDim2.new(1, -(left + 40), 0, 32)
    end
    Connect(HeadTitle:GetPropertyChangedSignal("AbsoluteSize"), layoutHeader)
    Connect(HeadDesc:GetPropertyChangedSignal("AbsoluteSize"), layoutHeader)

    -- watermark (top-left): dino | title | FPS | Ping | date + time
    local Stats = game:GetService("Stats")
    local Watermark = Create("Frame", { Position = UDim2.fromOffset(16, 6), Size = UDim2.fromOffset(0, 36), AutomaticSize = AUTO_X, Theme = { BackgroundColor3 = "Background" }, Parent = Gui }, {
        Corner(6), Pad(0, 14, 0, 11), List(11, true, Enum.VerticalAlignment.Center),
    })
    Library.Watermark = Watermark
    Dino(Watermark, UDim2.fromOffset(20, 21)).LayoutOrder = 1
    local function WMText(order, bold)
        return Text({ Font = bold and FONT_BOLD or FONT_MED, TextSize = 15, Size = UDim2.new(0, 0, 1, 0), AutomaticSize = AUTO_X, LayoutOrder = order, Parent = Watermark })
    end
    local function WMSep(order)
        Create("Frame", { BorderSizePixel = 0, Size = UDim2.fromOffset(1, 16), LayoutOrder = order, Theme = { BackgroundColor3 = "Muted" }, Parent = Watermark })
    end
    local WMName = WMText(2, true)
    WMName.Text = cfg.Title or "The Network"
    WMSep(3)
    local WMFps = WMText(4)
    WMSep(5)
    local WMPing = WMText(6)
    WMSep(7)
    local WMDate = WMText(8)
    MakeDraggable(Watermark, Watermark)

    local frames, lastSample = 0, os.clock()
    Connect(RunService.RenderStepped, function() frames += 1 end)
    local function getPing()
        local ok, v = pcall(function() return Stats.Network.ServerStatsItem["Data Ping"]:GetValue() end)
        if ok and type(v) == "number" then return v end
        local ok2, p = pcall(function() return LocalPlayer:GetNetworkPing() * 2000 end)
        return ok2 and p or 0
    end

    -- keybind list: every bound toggle / keybind as "[Key]  Name   Mode", white = active (Linoria-style)
    -- hidden by default on touch devices (no keyboard)
    local KeyList = Create("Frame", { Position = UDim2.new(0, 16, 0.5, -80), Size = UDim2.fromOffset(210, 0), AutomaticSize = AUTO_Y, Visible = not Library.IsMobile, Theme = { BackgroundColor3 = "Background" }, Parent = Gui }, {
        Corner(6), Pad(8, 10, 9, 10), List(5),
    })
    Library.KeybindList = KeyList
    local KHead = Create("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 16), LayoutOrder = 0, Parent = KeyList })
    Image("keyboard", { Position = UDim2.new(0, 0, 0.5, -7), Size = UDim2.fromOffset(14, 14), Theme = { ImageColor3 = "Text" }, Parent = KHead })
    Text({ Text = "Keybinds", Font = FONT_BOLD, TextSize = 12, Position = UDim2.fromOffset(22, 0), Size = UDim2.new(1, -22, 1, 0), Parent = KHead })
    Create("Frame", { BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 1), LayoutOrder = 1, Theme = { BackgroundColor3 = "Divider" }, Parent = KeyList })
    MakeDraggable(KeyList, KeyList)
    local keyRows = {}
    Library._refreshKeybinds = function()
        if not KeyList.Parent then return end
        for _, r in ipairs(keyRows) do r:Destroy() end
        keyRows = {}
        for i, e in ipairs(Library.KeybindEntries) do
            local key = e.Key()
            if key then
                local active = e.Active()
                local row = Create("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 16), LayoutOrder = 1 + i, Parent = KeyList })
                Text({ Text = "[" .. KeyName(key) .. "]  " .. e.Name, Font = FONT_MED, TextSize = 12, TextColor3 = active and T.Text or T.SubText, Size = UDim2.new(1, -50, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd, Parent = row })
                Text({ Text = e.Mode(), Font = FONT_MED, TextSize = 11, TextColor3 = active and T.Text or T.Muted, TextXAlignment = RIGHT, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.new(0, 46, 1, 0), Parent = row })
                table.insert(keyRows, row)
            end
        end
    end
    table.insert(Library.Refreshers, Library._refreshKeybinds)
    Library._refreshKeybinds()

    -- keybind mode menu: right-click a key badge (tap on touch) -> Always / Toggle / Hold, current one white
    local ModeBlocker = Create("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Visible = false, ZIndex = 40, Parent = Gui })
    local ModeMenu = Create("Frame", { Size = UDim2.fromOffset(96, 0), AutomaticSize = AUTO_Y, Visible = false, ZIndex = 41, Theme = { BackgroundColor3 = "Panel" }, Parent = Gui }, {
        Corner(6), Stroke("Divider"), Pad(4, 4, 4, 4), List(2),
    })
    local modeButtons, modePick = {}, nil
    local function closeModes()
        ModeMenu.Visible, ModeBlocker.Visible = false, false
        modePick = nil
    end
    for i, mode in ipairs({ "Always", "Toggle", "Hold" }) do
        local b = Create("TextButton", { Size = UDim2.new(1, 0, 0, Library.IsMobile and 32 or 24), BackgroundTransparency = 1, AutoButtonColor = false, Text = mode, Font = FONT_MED, TextSize = 12, TextXAlignment = LEFT, ZIndex = 42, LayoutOrder = i, Theme = { BackgroundColor3 = "Element" }, Parent = ModeMenu }, { Corner(4), Pad(0, 8, 0, 8) })
        modeButtons[mode] = b
        Connect(b.MouseEnter, function() Tween(b, { BackgroundTransparency = 0 }, 0.1) end)
        Connect(b.MouseLeave, function() Tween(b, { BackgroundTransparency = 1 }, 0.1) end)
        OnTap(b, function()
            local pick = modePick
            closeModes()
            if pick then pick(mode) end
        end)
    end
    OnTap(ModeBlocker, closeModes)
    Library._openModeMenu = function(anchor, current, onPick)
        modePick = onPick
        for mode, b in pairs(modeButtons) do
            b.TextColor3 = mode == current and T.Accent or T.SubText
            b.BackgroundTransparency = 1
        end
        local p, s = anchor.AbsolutePosition, anchor.AbsoluteSize
        ModeMenu.Position = UDim2.fromOffset(p.X + s.X + 6, p.Y - 4)
        ModeBlocker.Visible, ModeMenu.Visible = true, true
    end

    function tick()
        LeftLbl.Text = leftText()
        local now = os.clock()
        WMFps.Text = math.floor(frames / math.max(now - lastSample, 0.001) + 0.5) .. " FPS"
        frames, lastSample = 0, now
        WMPing.Text = math.floor(getPing() + 0.5) .. " Ping"
        WMDate.Text = (os.date("%A, %I:%M %p"):gsub(", 0", ", "))
    end

    local TabHolder = Create("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, HEADER), Size = UDim2.new(1, 0, 1, -(HEADER + M)), Parent = Content })

    -- resize grip (bottom-right); bigger hit area on touch
    local GRIP = Library.IsMobile and 28 or 12
    local Grip = Create("TextButton", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -2, 1, -2), Size = UDim2.fromOffset(GRIP, GRIP), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 10, Parent = Main })
    local GripDots = {}
    for _, p in ipairs({ { 8, 8 }, { 4, 8 }, { 8, 4 }, { 0, 8 }, { 4, 4 }, { 8, 0 } }) do
        table.insert(GripDots, Create("Frame", { BorderSizePixel = 0, Position = UDim2.fromOffset(p[1] + GRIP - 12, p[2] + GRIP - 12), Size = UDim2.fromOffset(2, 2), ZIndex = 10, Theme = { BackgroundColor3 = "Muted" }, Parent = Grip }, { Corner(1) }))
    end

    Library.NotifyHolder = Create("Frame", {
        AnchorPoint = Vector2.new(1, 1),
        Position = UDim2.new(1, -16, 1, -16),
        Size = UDim2.new(0, 290, 1, -32),
        BackgroundTransparency = 1,
        Parent = Gui,
    }, { List(8, false, Enum.VerticalAlignment.Bottom) })

    -- window functions ------------------------------------------------------
    function Window:SetTitle(t) titleStr = t paintTitle() WMName.Text = t end
    function Window:SetSubtitle(t) setSubtitle(t) end
    function Window:SetStatus(t) statusText = t tick() end            -- nil = back to time left
    function Window:SetTimeLeft(seconds) setSecondsLeft(seconds) tick() end
    function Window:SetExpiry(unixTime) expiresAt = unixTime tick() end
    function Window:Notify(c) Library:Notify(c) end
    function Window:AddSettingsTab() return Library:AddSettingsTab(Window) end
    function Window:SelectTab(name)
        for _, tab in ipairs(Window.Tabs) do
            if tab.Name == name then tab:Select() return tab end
        end
    end

    function Window:SetCollapsed(state, instant)
        Window.Collapsed = state and true or false
        local c = Window.Collapsed
        local t = instant and 0 or 0.3
        side = c and SIDE_SHUT or SIDE_OPEN
        HideTip()
        BrandDino.Visible, ExpandIcon.Visible = true, false
        Tween(Sidebar, { Size = UDim2.new(0, side, 1, 0) }, t)
        Tween(Content, { Position = UDim2.fromOffset(side, 0), Size = UDim2.new(1, -(side + M), 1, 0) }, t)
        Tween(LogoBtn, { Position = UDim2.fromOffset(c and (SIDE_SHUT - 28) / 2 or 16, 14) }, t)
        for _, lbl in ipairs({ TitleLbl, SubLbl, CardTitle, LeftLbl }) do
            Tween(lbl, { TextTransparency = c and 1 or 0 }, t * 0.6)
        end
        Tween(CardIcon, { ImageTransparency = c and 0 or 1 }, t * 0.6)
        CollapseBtn.Visible = not c
        for _, tab in ipairs(Window.Tabs) do tab._render() end
    end

    function Window:Search(q)
        q = tostring(q or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
        Window.Query = q
        for _, tab in ipairs(Window.Tabs) do
            local tabHits = 0
            for _, page in ipairs(tab.Pages) do
                local pageHits = 0
                for _, col in ipairs({ page.Left, page.Right }) do
                    local colHits, colShown = 0, 0
                    for _, sec in ipairs(col.Sections) do
                        local secHits = 0
                        local titleHit = q ~= "" and sec.Title:lower():find(q, 1, true) ~= nil
                        local first = true
                        for _, r in ipairs(sec.Rows) do
                            local show = not r.Hidden and (q == "" or titleHit or r.Search:find(q, 1, true) ~= nil)
                            r.Frame.Visible = show
                            if r.Gap then r.Gap.Visible = show and not first end
                            if show then
                                first = false
                                secHits += 1
                            end
                        end
                        if sec.Hidden then secHits = 0 end
                        sec.Frame.Visible = not sec.Hidden and (q == "" or secHits > 0)
                        colHits += secHits
                        if not sec.Hidden then colShown += 1 end
                    end
                    col.Panel.Visible = colShown > 0 and (q == "" or colHits > 0)
                    pageHits += colHits
                end
                page.Hits = pageHits
                page._render()
                tabHits += pageHits
            end
            tab.Hits = tabHits
            tab._render()
        end
        if q ~= "" then
            local cur = Window.ActiveTab
            if cur and cur.Hits == 0 then
                for _, tab in ipairs(Window.Tabs) do
                    if tab.Hits > 0 then tab:Select() break end
                end
            end
            cur = Window.ActiveTab
            if cur and cur.ActivePage and cur.ActivePage.Hits == 0 then
                for _, page in ipairs(cur.Pages) do
                    if page.Hits > 0 then page:Select() break end
                end
            end
        end
    end

    -- tabs ------------------------------------------------------------------
    local function AddSection(Page, title, sideArg, icon)
        if type(title) == "table" then
            sideArg, icon, title = title.Side, title.Icon, title.Title or title.Name
        end
        local col
        if sideArg == "Right" or sideArg == 2 then
            col = Page.Right
        elseif sideArg == "Left" or sideArg == 1 then
            col = Page.Left
        else
            Page._side += 1
            col = (Page._side % 2 == 1) and Page.Left or Page.Right
        end
        col.Panel.Visible = Window.Query == ""

        local Frame = Create("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = AUTO_Y, LayoutOrder = #col.Sections + 1, Parent = col.Scroll }, { List(0) })
        local Head = Create("Frame", { Size = UDim2.new(1, 0, 0, 36), LayoutOrder = 0, Theme = { BackgroundColor3 = "PanelHeader" }, Parent = Frame }, { Corner(6) })
        Create("Frame", { BorderSizePixel = 0, Position = UDim2.new(0, 0, 1, -6), Size = UDim2.new(1, 0, 0, 6), Theme = { BackgroundColor3 = "PanelHeader" }, Parent = Head })
        local tx = 14
        if icon then
            Image(icon, { Position = UDim2.new(0, 14, 0.5, -7), Size = UDim2.fromOffset(15, 15), Theme = { ImageColor3 = "Accent" }, Parent = Head })
            tx = 37
        end
        Text({ Text = title or "Section", Font = FONT_BOLD, TextSize = 13, Position = UDim2.fromOffset(tx, 0), Size = UDim2.new(1, -(tx + 10), 1, 0), TextTruncate = Enum.TextTruncate.AtEnd, Parent = Head })
        local Body = Create("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = AUTO_Y, LayoutOrder = 1, Parent = Frame }, { Pad(12, 12, 14, 12), List(8) })

        local sec = setmetatable({ Frame = Frame, Head = Head, Body = Body, Container = Body, Title = title or "", Rows = {}, Page = Page, _order = 0 }, Section)
        table.insert(col.Sections, sec)
        return sec
    end

    function Window:AddTab(name, tcfg)
        if type(name) == "table" then tcfg = name name = tcfg.Name end
        tcfg = type(tcfg) == "table" and tcfg or { Description = tcfg }
        local Tab = { Name = name, Icon = tcfg.Icon, Description = tcfg.Description or "", Pages = {}, Active = false, Hits = 0 }

        -- active tab = soft glow: tinted fill fading left->right, faint edge, outer glow
        local Btn = Create("TextButton", { Size = UDim2.new(1, 0, 0, 38), BackgroundTransparency = 1, AutoButtonColor = false, Text = "", LayoutOrder = #Window.Tabs + 1, Theme = { BackgroundColor3 = "Accent" }, Parent = TabList }, { Corner(6) })
        Create("UIGradient", { Transparency = NumberSequence.new(0, 0.6), Parent = Btn })
        local BtnStroke = Create("UIStroke", { Transparency = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Theme = { Color = "Accent" }, Parent = Btn })
        local Glow = Create("ImageLabel", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.new(1, 22, 1, 22),
            BackgroundTransparency = 1,
            Image = "rbxassetid://5554236805",
            ImageTransparency = 1,
            ScaleType = Enum.ScaleType.Slice,
            SliceCenter = Rect.new(23, 23, 277, 277),
            Theme = { ImageColor3 = "Accent" },
            Parent = Btn,
        })
        local Ico = Image(tcfg.Icon or "chevron-right", { Position = UDim2.new(0, 12, 0.5, -8), Size = UDim2.fromOffset(16, 16), ImageColor3 = T.SubText, Parent = Btn })
        local Lbl = Text({ Text = name, Font = FONT_MED, TextSize = 13, TextColor3 = T.SubText, Position = UDim2.fromOffset(40, 0), Size = UDim2.new(1, -48, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd, Parent = Btn })

        local Frame = Create("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false, Parent = TabHolder })
        local SubBar = Create("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 30), Visible = false, Parent = Frame }, { List(4, true) })
        local PageHolder = Create("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = Frame })
        Tab.Frame = Frame

        local hovering = false
        function Tab._render(instant)
            local t = instant and 0 or 0.2
            local on = Tab.Active
            local dim = Window.Query ~= "" and Tab.Hits == 0
            Tween(Btn, { BackgroundTransparency = on and 0.9 or (hovering and 0.96 or 1) }, t)
            Tween(BtnStroke, { Transparency = on and 0.86 or 1 }, t)
            Tween(Glow, { ImageTransparency = on and 0.86 or 1 }, t)
            Tween(Ico, { ImageColor3 = on and T.Accent or (hovering and T.Text or T.SubText), ImageTransparency = dim and 0.65 or 0 }, t)
            Tween(Lbl, { TextColor3 = on and T.Accent or (hovering and T.Text or T.SubText), TextTransparency = Window.Collapsed and 1 or (dim and 0.65 or 0) }, t)
        end

        function Tab:Select()
            if Window.ActiveTab == Tab then return end
            local prev = Window.ActiveTab
            if prev then
                prev.Active = false
                prev.Frame.Visible = false
                prev._render()
            end
            Window.ActiveTab = Tab
            Tab.Active = true
            Tab._render()
            Frame.Visible = true
            Frame.Position = UDim2.fromOffset(0, 8)
            Tween(Frame, { Position = UDim2.fromOffset(0, 0) }, 0.3)
            HeadIcon.Image = IconId(Tab.Icon) or ""
            HeadTitle.Text = name
            HeadDesc.Text = Tab.Description
            HeadTitle.Position = UDim2.fromOffset(30, Tab.Description == "" and 17 or 11)
            layoutHeader()
        end

        local function NewPage(pname, picon, implicit)
            local Page = { Name = pname, Icon = picon, Tab = Tab, Active = false, Hits = 0, _side = 0 }
            Page.Frame = Create("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false, Parent = PageHolder })
            local function Column(xs, xo)
                local Panel = Create("Frame", { Position = UDim2.new(xs, xo, 0, 0), Size = UDim2.new(0.5, -6, 1, 0), Visible = false, Theme = { BackgroundColor3 = "Panel" }, Parent = Page.Frame }, { Corner(6) })
                local Scroll = Create("ScrollingFrame", {
                    BackgroundTransparency = 1,
                    BorderSizePixel = 0,
                    Size = UDim2.fromScale(1, 1),
                    ScrollBarThickness = 2,
                    CanvasSize = UDim2.new(),
                    AutomaticCanvasSize = AUTO_Y,
                    ScrollingDirection = Enum.ScrollingDirection.Y,
                    Theme = { ScrollBarImageColor3 = "Divider" },
                    Parent = Panel,
                }, { List(0) })
                return { Panel = Panel, Scroll = Scroll, Sections = {} }
            end
            Page.Left = Column(0, 0)
            Page.Right = Column(0.5, 6)

            local Pill, PIco, PLbl
            if not implicit then
                Pill = Create("TextButton", { Size = UDim2.new(0, 0, 1, 0), AutomaticSize = AUTO_X, BackgroundTransparency = 1, AutoButtonColor = false, Text = "", LayoutOrder = #Tab.Pages + 1, Theme = { BackgroundColor3 = "Element" }, Parent = SubBar }, {
                    Corner(6), Pad(0, 14, 0, 12), List(8, true, Enum.VerticalAlignment.Center),
                })
                if picon then
                    PIco = Image(picon, { Size = UDim2.fromOffset(14, 14), LayoutOrder = 1, ImageColor3 = T.SubText, Parent = Pill })
                end
                PLbl = Text({ Text = pname, Font = FONT_MED, TextSize = 12, TextColor3 = T.SubText, Size = UDim2.new(0, 0, 1, 0), AutomaticSize = AUTO_X, LayoutOrder = 2, Parent = Pill })
            end

            local hover = false
            function Page._render(instant)
                if not Pill then return end
                local t = instant and 0 or 0.2
                local on = Page.Active
                local dim = Window.Query ~= "" and Page.Hits == 0
                Tween(Pill, { BackgroundTransparency = on and 0 or 1 }, t)
                if PIco then Tween(PIco, { ImageColor3 = on and T.Accent or (hover and T.Text or T.SubText), ImageTransparency = dim and 0.65 or 0 }, t) end
                Tween(PLbl, { TextColor3 = (on or hover) and T.Text or T.SubText, TextTransparency = dim and 0.65 or 0 }, t)
            end

            function Page:Select()
                if Tab.ActivePage == Page then return end
                local prev = Tab.ActivePage
                if prev then
                    prev.Active = false
                    prev.Frame.Visible = false
                    prev._render()
                end
                Tab.ActivePage = Page
                Page.Active = true
                Page._render()
                Page.Frame.Visible = true
                Page.Frame.Position = UDim2.fromOffset(0, 6)
                Tween(Page.Frame, { Position = UDim2.fromOffset(0, 0) }, 0.3)
            end

            function Page:AddSection(...) return AddSection(Page, ...) end

            if Pill then
                Connect(Pill.MouseEnter, function() hover = true Page._render() end)
                Connect(Pill.MouseLeave, function() hover = false Page._render() end)
                OnTap(Pill, function() Page:Select() end)
            end
            table.insert(Library.Refreshers, function() Page._render(true) end)
            table.insert(Tab.Pages, Page)
            if #Tab.Pages == 1 then Page:Select() end
            Page._render(true)
            return Page
        end

        function Tab:AddSubTab(pname, pcfg)
            if type(pname) == "table" then pcfg = pname pname = pcfg.Name end
            pcfg = type(pcfg) == "table" and pcfg or { Icon = pcfg }
            SubBar.Visible = true
            PageHolder.Position = UDim2.fromOffset(0, 38)
            PageHolder.Size = UDim2.new(1, 0, 1, -38)
            return NewPage(pname, pcfg.Icon, false)
        end

        function Tab:AddSection(...)
            local page = Tab.Pages[1] or NewPage(name, nil, true)
            return page:AddSection(...)
        end

        Connect(Btn.MouseEnter, function() hovering = true Tab._render() ShowTip(Btn, name) end)
        Connect(Btn.MouseLeave, function() hovering = false Tab._render() HideTip() end)
        OnTap(Btn, function() Tab:Select() end)
        table.insert(Library.Refreshers, function() Tab._render(true) end)

        table.insert(Window.Tabs, Tab)
        Tab._render(true)
        if #Window.Tabs == 1 then Tab:Select() end
        return Tab
    end

    -- smooth drag + resize --------------------------------------------------
    -- input sets a target; RenderStepped eases the window towards it
    local posTarget, sizeTarget
    local held = 0
    Connect(RunService.RenderStepped, function(dt)
        if not posTarget and not sizeTarget then return end
        local a = 1 - math.exp(-dt * 16)
        if posTarget then
            local p = Root.Position:Lerp(posTarget, a)
            Root.Position = p
            if held == 0 and math.abs(p.X.Offset - posTarget.X.Offset) < 0.3 and math.abs(p.Y.Offset - posTarget.Y.Offset) < 0.3 then
                Root.Position, posTarget = posTarget, nil
            end
        end
        if sizeTarget then
            local s = Root.Size:Lerp(sizeTarget, a)
            Root.Size = s
            if held == 0 and math.abs(s.X.Offset - sizeTarget.X.Offset) < 0.3 and math.abs(s.Y.Offset - sizeTarget.Y.Offset) < 0.3 then
                Root.Size, sizeTarget = sizeTarget, nil
            end
        end
    end)

    local function Track(input, onMove)
        held += 1
        local moveConn, endConn
        moveConn = UserInputService.InputChanged:Connect(function(i)
            if IsMove(i) then onMove(i.Position) end
        end)
        endConn = input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                held = math.max(held - 1, 0)
                moveConn:Disconnect()
                endConn:Disconnect()
            end
        end)
        table.insert(Library.Connections, moveConn)
        table.insert(Library.Connections, endConn)
    end

    local function DragHandle(handle)
        Connect(handle.InputBegan, function(input)
            if not IsPress(input) then return end
            local start, from = input.Position, posTarget or Root.Position
            Track(input, function(pos)
                local d = pos - start
                posTarget = UDim2.new(from.X.Scale, from.X.Offset + d.X, from.Y.Scale, from.Y.Offset + d.Y)
            end)
        end)
    end
    DragHandle(Brand)
    DragHandle(Header)

    -- resize keeps the top-left corner fixed (root is centre-anchored, so move by half the growth)
    Connect(Grip.InputBegan, function(input)
        if not IsPress(input) then return end
        local start = input.Position
        local fromSize, fromPos = sizeTarget or Root.Size, posTarget or Root.Position
        local scale = math.max(MainScale.Scale, 0.1)
        Track(input, function(pos)
            local d = pos - start
            local area = Gui.AbsoluteSize
            local w = math.clamp(fromSize.X.Offset + d.X / scale, MIN_W, math.max(MIN_W, (area.X - 16) / scale))
            local h = math.clamp(fromSize.Y.Offset + d.Y / scale, MIN_H, math.max(MIN_H, (area.Y - 16) / scale))
            local dw, dh = (w - fromSize.X.Offset) * scale, (h - fromSize.Y.Offset) * scale
            sizeTarget = UDim2.fromOffset(w, h)
            posTarget = UDim2.new(fromPos.X.Scale, fromPos.X.Offset + dw / 2, fromPos.Y.Scale, fromPos.Y.Offset + dh / 2)
        end)
    end)
    Connect(Grip.MouseEnter, function() for _, dot in ipairs(GripDots) do Tween(dot, { BackgroundColor3 = T.Text }, 0.15) end end)
    Connect(Grip.MouseLeave, function() for _, dot in ipairs(GripDots) do Tween(dot, { BackgroundColor3 = T.Muted }, 0.15) end end)

    -- behaviour -------------------------------------------------------------
    Connect(CollapseBtn.MouseEnter, function()
        Tween(CollapseBtn, { BackgroundTransparency = 0 }, 0.15)
        Tween(CollapseIcon, { ImageColor3 = T.Text }, 0.15)
    end)
    Connect(CollapseBtn.MouseLeave, function()
        Tween(CollapseBtn, { BackgroundTransparency = 1 }, 0.15)
        Tween(CollapseIcon, { ImageColor3 = T.SubText }, 0.15)
    end)
    OnTap(CollapseBtn, function() Window:SetCollapsed(true) end)

    -- collapsed: hovering the dino swaps it for the expand icon
    Connect(LogoBtn.MouseEnter, function()
        if not Window.Collapsed then return end
        BrandDino.Visible, ExpandIcon.Visible = false, true
        ShowTip(LogoBtn, "Expand sidebar")
    end)
    Connect(LogoBtn.MouseLeave, function()
        BrandDino.Visible, ExpandIcon.Visible = true, false
        HideTip()
    end)
    OnTap(LogoBtn, function()
        if Window.Collapsed then Window:SetCollapsed(false) end
    end)
    Connect(CardHit.MouseEnter, function() ShowTip(Card, "License  -  " .. LeftLbl.Text) end)
    Connect(CardHit.MouseLeave, HideTip)

    Connect(Gear.MouseEnter, function() Tween(GearIcon, { ImageColor3 = T.Text, Rotation = 45 }, 0.25) end)
    Connect(Gear.MouseLeave, function() Tween(GearIcon, { ImageColor3 = T.SubText, Rotation = 0 }, 0.25) end)
    OnTap(Gear, function()
        local tab = Window.SettingsTab or Window:SelectTab("Settings")
        if tab then tab:Select() end
    end)

    Connect(Search.Focused, function() Tween(SearchStroke, { Transparency = 0.6 }, 0.15) end)
    Connect(Search.FocusLost, function() Tween(SearchStroke, { Transparency = 1 }, 0.15) end)
    Connect(Search:GetPropertyChangedSignal("Text"), function() Window:Search(Search.Text) end)

    Connect(UserInputService.InputBegan, function(input, gpe)
        local ctrl = UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.RightControl)
        if input.KeyCode == Enum.KeyCode.K and ctrl and Library.Open and not UserInputService:GetFocusedTextBox() then
            task.defer(function() Search:CaptureFocus() end)
            return
        end
        if gpe or Library._listening or UserInputService:GetFocusedTextBox() then return end
        local key = Library.ToggleKey
        if key and (input.KeyCode == key or input.UserInputType == key) then Library:Toggle() end
    end)

    task.spawn(function()
        while Gui.Parent do
            tick()
            task.wait(1)
        end
    end)

    -- shrink to fit small screens; UserScale comes from Settings > Theme
    local function fit()
        local area = Gui.AbsoluteSize
        if area.X <= 0 then return end
        local sz = sizeTarget or Root.Size
        -- UI Scale is the wanted size; on a small screen (phone) the window is shrunk until it fits
        local fits = math.min((area.X - 24) / sz.X.Offset, (area.Y - 24) / sz.Y.Offset)
        Library.BaseScale = math.clamp(math.min(Library.UserScale or 1, fits), 0.3, 2)
        if Library.Open then MainScale.Scale = Library.BaseScale end
    end
    Library._fit = fit
    fit()
    Connect(Gui:GetPropertyChangedSignal("AbsoluteSize"), fit)

    -- touch devices: floating open/close button: a tap toggles the menu,
    -- moving the finger more than 10 px drags the button instead
    -- cfg: MobileImage (rbxassetid / number / lucide name, default = dino), MobileSize (px, default 52),
    --      MobilePosition (UDim2), MobileButton = false (never show), ShowMobileButton = true (force on PC)
    if (Library.IsMobile or cfg.ShowMobileButton) and cfg.MobileButton ~= false then
        local BTN = cfg.MobileSize or 52
        local Float = Create("TextButton", { Position = cfg.MobilePosition or UDim2.fromOffset(16, 50), Size = UDim2.fromOffset(BTN, BTN), Text = "", AutoButtonColor = false, ZIndex = 15, ClipsDescendants = true, Theme = { BackgroundColor3 = "Background" }, Parent = Gui }, { Corner(12), Stroke("Stroke") })
        local FloatIcon
        function Library:SetMobileImage(img)
            if FloatIcon then FloatIcon:Destroy() FloatIcon = nil end
            local id = IconId(img)
            if id then
                -- custom image fills the whole button (rounded by the button's corner)
                FloatIcon = Create("ImageLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Image = id, ScaleType = Enum.ScaleType.Crop, ZIndex = 16, Parent = Float })
            else
                FloatIcon = Dino(Float, UDim2.fromOffset(BTN * 0.54, BTN * 0.58), UDim2.fromOffset(BTN * 0.23, BTN * 0.21))
            end
        end
        Library:SetMobileImage(cfg.MobileImage)
        Library.MobileButton = Float
        local touch, start, from, moved
        Connect(Float.InputBegan, function(input)
            if not IsPress(input) then return end
            touch, start, from, moved = input, input.Position, Float.Position, false
        end)
        -- only follow the finger that pressed the button (other fingers = joystick / camera)
        local function same(input)
            if not touch then return false end
            if touch.UserInputType == TOUCH then return input == touch end
            return true
        end
        Connect(UserInputService.InputChanged, function(input)
            if not same(input) or not IsMove(input) then return end
            local d = input.Position - start
            if not moved and d.Magnitude > 10 then moved = true end
            if moved then Float.Position = UDim2.fromOffset(from.X.Offset + d.X, from.Y.Offset + d.Y) end
        end)
        Connect(UserInputService.InputEnded, function(input)
            if not same(input) or not IsPress(input) then return end
            if not moved then Library:Toggle() end
            touch = nil
        end)
    end

    -- loads with the sidebar collapsed unless Collapsed = false
    if cfg.Collapsed ~= false then Window:SetCollapsed(true, true) end

    -- open animation
    MainScale.Scale = Library.BaseScale * 0.94
    Tween(MainScale, { Scale = Library.BaseScale }, 0.35)
    return Window
end

---------------------------------------------------------------------------
-- built-in settings tab (menu key, notifications, configs, theme)
---------------------------------------------------------------------------
function Library:AddSettingsTab(Window)
    local Tab = Window:AddTab("Settings", { Icon = "settings", Description = "Menu, configs, and theme" })
    Window.SettingsTab = Tab
    local MenuPage = Tab:AddSubTab("Menu", { Icon = "monitor" })
    local ThemePage = Tab:AddSubTab("Theme", { Icon = "palette" })

    -- Menu
    local Menu = MenuPage:AddSection("Menu", "Left", "monitor")
    Menu:AddKeybind({
        Name = "Menu Key",
        Description = "Default: " .. KeyName(Library.ToggleKey),
        Default = Library.ToggleKey,
        NoClear = true,
        NoList = true,
        NoModes = true,
        Flag = "__MenuKey",
        ChangedCallback = function(key) if key then Library.ToggleKey = key end end,
    })
    Menu:AddToggle({
        Name = "Notifications",
        Description = "Show popup notifications",
        Default = true,
        Flag = "__Notifications",
        Callback = function(v) Library.NotificationsEnabled = v end,
    })
    Menu:AddToggle({
        Name = "Watermark",
        Description = "Name, FPS, ping and time",
        Default = true,
        Flag = "__Watermark",
        Callback = function(v) if Library.Watermark then Library.Watermark.Visible = v end end,
    })
    Menu:AddToggle({
        Name = "Keybind List",
        Description = "Shows bound keys and their state",
        Default = not Library.IsMobile,
        Flag = "__KeybindList",
        Callback = function(v) if Library.KeybindList then Library.KeybindList.Visible = v end end,
    })
    Menu:AddButton({ Name = "Unload", Callback = function() Library:Unload() end })

    local Config = MenuPage:AddSection("Configs", "Right", "box")
    local NameBox = Config:AddInput({ Name = "Config name", Placeholder = "my config" })
    local ListDrop = Config:AddDropdown({ Name = "Saved configs", Options = {}, MaxVisible = 5 })
    local AutoLabel = Config:AddLabel("Autoload: none")

    local function report(ok, msg)
        Library:Notify({ Title = "Config", Content = msg, Icon = ok and "save" or "info", Force = not ok })
    end
    local function refresh(select)
        local prev = select or ListDrop.Value
        local list = Library:ListConfigs()
        ListDrop:Refresh(list, false)
        if prev and table.find(list, prev) then ListDrop:Set(prev) end
        AutoLabel:Set("Autoload: " .. (Library:GetAutoload() or "none"))
    end
    local function picked()
        local v = ListDrop.Value
        if not v then report(false, "Select a config from the list first.") end
        return v
    end

    Config:AddButton({ Name = "Create config", Callback = function()
        local clean = Library.CleanConfigName(NameBox.Instance.Text)
        if not clean then return report(false, "Enter a config name first.") end
        if table.find(Library:ListConfigs(), clean) then return report(false, "'" .. clean .. "' already exists, use Overwrite.") end
        local ok, msg = Library:SaveConfig(clean)
        report(ok, msg)
        if ok then NameBox:Set("") refresh(clean) end
    end })
    Config:AddButton({ Name = "Overwrite config", Callback = function()
        local n = picked() if not n then return end
        report(Library:SaveConfig(n))
    end })
    Config:AddButton({ Name = "Load config", Callback = function()
        local n = picked() if not n then return end
        report(Library:LoadConfig(n))
    end })
    Config:AddButton({ Name = "Delete config", Callback = function()
        local n = picked() if not n then return end
        local ok, msg = Library:DeleteConfig(n)
        report(ok, msg)
        refresh(nil)
    end })
    Config:AddButton({ Name = "Set autoload config", Callback = function()
        local n = picked() if not n then return end
        local ok, msg = Library:SetAutoload(n)
        report(ok, msg)
        refresh()
    end })
    Config:AddButton({ Name = "Remove autoload config", Callback = function()
        local ok, msg = Library:RemoveAutoload()
        report(ok, msg)
        refresh()
    end })
    Config:AddButton({ Name = "Reset to default", Callback = function() report(Library:ResetConfig()) end })

    refresh()
    -- autoload runs after the script has built the rest of the menu
    task.delay(0.4, function()
        if Library.Unloaded then return end
        if Library:GetAutoload() then report(Library:LoadAutoload()) end
    end)

    -- Theme
    local Colors = ThemePage:AddSection("Colors", "Left", "palette")
    local presets = {}
    for presetName in pairs(Library.Themes) do table.insert(presets, presetName) end
    table.sort(presets)
    local ThemeDrop = Colors:AddDropdown({
        Name = "Theme",
        Options = presets,
        Default = "Dark",
        Flag = "__Theme",
        Callback = function(v)
            if v and Library.Themes[v] then Library:SetTheme(Library.Themes[v]) end
        end,
    })
    local AccentPicker = Colors:AddColorPicker({
        Name = "Accent",
        Description = "Main highlight color",
        Default = T.Accent,
        Flag = "__Accent",
        Callback = function(c) Library:SetTheme({ Accent = c }) end,
    })
    Colors:AddButton({
        Name = "Reset Theme",
        Callback = function()
            ThemeDrop:Set("Dark")
            AccentPicker:Set(Library.DefaultAccent)
        end,
    })

    local Interface = ThemePage:AddSection("Interface", "Right", "sliders")
    Interface:AddSlider({
        Name = "UI Scale",
        Description = "Size of the window",
        Min = 70,
        Max = 120,
        Default = math.floor(Library.UserScale * 100 + 0.5),
        Suffix = "%",
        Flag = "__UIScale",
        Callback = function(v)
            Library.UserScale = v / 100
            if Library._fit then Library._fit() end
        end,
    })

    return Tab
end

return Library
