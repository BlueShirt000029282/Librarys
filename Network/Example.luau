-- Replace <user>/<repo> with your GitHub path (file must be served raw)
local Library = loadstring(game:HttpGet("https://raw.githubusercontent.com/BlueShirt000029282/Librarys/refs/heads/main/Network/Source.luau"))()

local Window = Library:CreateWindow({
    Title    = "The Network",
    Subtitle = "Example",
    Folder   = "TheNetworkExample",   -- config folder
    Status   = "Free",                -- bottom card text (or SecondsLeft / Expires)

    -- floating open/close button (touch devices)
    MobileImage      = nil,           -- your image: "rbxassetid://123456" / 123456 / "settings"; nil = default dino
    MobileSize       = 52,            -- button size in px
    MobilePosition   = UDim2.fromOffset(16, 50),
    ShowMobileButton = true,          -- true = also show on PC (testing); remove/false for mobile-only
    -- MobileButton  = false,         -- never create the button
})

---------------------------------------------------------------------------
-- Tab 1: Main (no sub-tabs)
---------------------------------------------------------------------------
local Main = Window:AddTab("Main", { Icon = "home", Description = "Basic controls" })

local Controls = Main:AddSection("Controls", "Left", "sliders")

Controls:AddToggle({
    Name = "Enabled",
    Description = "Simple toggle",
    Default = false,
    Flag = "main_enabled",
    Callback = function(v) print("Enabled:", v) end,
})

Controls:AddToggle({
    Name = "Toggle with keybind",
    Keybind = Enum.KeyCode.X,       -- right-click the badge for Always / Toggle / Hold
    Flag = "main_bound",
    Callback = function(v) print("Bound toggle:", v) end,
})

Controls:AddSlider({
    Name = "Speed",
    Min = 0, Max = 100, Default = 25, Increment = 1, Suffix = " st/s",
    Flag = "main_speed",
    Callback = function(v) print("Speed:", v) end,
})

Controls:AddDropdown({
    Name = "Mode",
    Options = { "Easy", "Normal", "Hard" },
    Default = "Normal",
    Flag = "main_mode",
    Callback = function(v) print("Mode:", v) end,
})

Controls:AddDropdown({
    Name = "Multi select",
    Options = { "A", "B", "C", "D" },
    Multi = true,
    Default = { "A" },
    Flag = "main_multi",
    Callback = function(set) for k in pairs(set) do print("selected", k) end end,
})

local Extra = Main:AddSection("Extra", "Right", "wand-2")

Extra:AddInput({
    Name = "Text input",
    Placeholder = "type here",
    Flag = "main_text",
    Callback = function(v) print("Input:", v) end,
})

Extra:AddKeybind({
    Name = "Action key",
    Default = Enum.KeyCode.E,
    Mode = "Toggle",
    Flag = "main_key",
    Callback = function(state) print("Keybind state:", state) end,
})

Extra:AddColorPicker({
    Name = "Accent color",
    Default = Color3.fromRGB(255, 80, 120),
    Flag = "main_color",
    Callback = function(c) Library:SetAccent(c) end,
})

Extra:AddInput({
    Name = "Mobile button image",
    Placeholder = "rbxassetid://... (empty = default)",
    Flag = "main_mobile_img",
    Callback = function(v)
        if Library.SetMobileImage then Library:SetMobileImage(v ~= "" and v or nil) end
    end,
})

Extra:AddButtons({
    { Name = "Notify", Callback = function()
        Library:Notify({ Title = "Hello", Content = "This is a notification.", Duration = 3, Icon = "bell" })
    end },
    { Name = "Print flags", Callback = function()
        for k, v in pairs(Library.Flags) do print(k, v) end
    end },
})

Extra:AddParagraph({ Title = "Paragraph", Content = "Static text block with a title." })
Extra:AddDivider()
Extra:AddLabel("Just a label.")

---------------------------------------------------------------------------
-- Tab 2: sub-tabs
---------------------------------------------------------------------------
local Visuals = Window:AddTab("Visuals", { Icon = "eye", Description = "Sub-tab example" })

local Players = Visuals:AddSubTab("Players", { Icon = "users" })
Players:AddSection("ESP", "Left", "eye"):AddToggle({ Name = "Boxes", Flag = "esp_boxes" })

local World = Visuals:AddSubTab("World", { Icon = "globe" })
World:AddSection("Lighting", "Left", "sun"):AddSlider({
    Name = "Brightness", Min = 0, Max = 5, Default = 1, Increment = 0.1, Flag = "world_brightness",
    Callback = function(v) game:GetService("Lighting").Brightness = v end,
})

---------------------------------------------------------------------------
-- Built-in Settings tab (menu key, configs, theme, UI scale, unload)
---------------------------------------------------------------------------
Window:AddSettingsTab()

Library.OnUnload = function() print("UI unloaded") end
Library:Notify({ Title = "Loaded", Content = "Press Insert to toggle the menu.", Duration = 4 })
