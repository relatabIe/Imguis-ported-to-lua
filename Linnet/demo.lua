local Players = game:GetService("Players")

local LIB_URL = "https://raw.githubusercontent.com/relatabIe/Imguis-ported-to-lua/main/Linnet/lib.lua"
local Library
if isfile and readfile and isfile("linnet/lib.lua") then
    Library = loadstring(readfile("linnet/lib.lua"))()
else
    Library = loadstring(game:HttpGet(LIB_URL))()
end

local U = Library.Util
local Theme = Library.Theme
local LocalPlayer = Players.LocalPlayer
local NAME = "yari"

local Window = Library:CreateWindow({ Title = "Linnet", Suffix = ".gg", Footer = "Lifetime" })
Library:SetWatermarkUser(NAME)

-- aimbot
local Aimbot = Window:AddPage({ Name = "Aimbot", Icon = "crosshair" })
local General = Aimbot:AddTab("General")
local Weapons = Aimbot:AddTab("Weapons")
local Other = Aimbot:AddTab("Other")

local main = General:AddPanel({ Title = "Main", Side = 1 })
main:AddToggle("aim_enabled", { Text = "Enabled", Default = true })
    :AddKeybind("aim_key", { Default = Enum.UserInputType.MouseButton2, Mode = "Hold" })
main:AddToggle("aim_silent", { Text = "Silent aim", Depends = "aim_enabled" })
main:AddToggle("aim_visible", { Text = "Visible only", Default = true, Depends = "aim_enabled" })
main:AddToggle("aim_team", { Text = "Ignore teammates", Default = true, Depends = "aim_enabled" })
main:AddSlider("aim_fov", {
    Text = "Field of view", Min = 0, Max = 180, Default = 90, Suffix = "°", Depends = "aim_enabled",
})
main:AddDropdown("aim_hitbox", {
    Text = "Hitbox", Values = { "Head", "Neck", "Chest", "Stomach", "Nearest" }, Default = "Head",
    Depends = "aim_enabled",
})

local targeting = General:AddPanel({ Title = "Targeting", Side = 1 })
targeting:AddDropdown("aim_priority", {
    Text = "Priority", Values = { "Crosshair", "Distance", "Health" }, Inline = true, Depends = "aim_enabled",
})
targeting:AddSlider("aim_distance", {
    Text = "Max distance", Min = 0, Max = 500, Default = 250, Suffix = " m", Depends = "aim_enabled",
})
local predict = targeting:AddToggle("aim_predict", {
    Text = "Predict movement", Default = true, Depends = "aim_enabled",
})
local tuning = predict:AddSettings({ Title = "Prediction" })
tuning:AddSlider("aim_predict_strength", {
    Text = "Strength", Min = 0, Max = 2, Step = 0.05, Default = 1, Suffix = "x",
})
tuning:AddSlider("aim_predict_ping", {
    Text = "Ping offset", Min = 0, Max = 200, Default = 40, Suffix = " ms",
})
tuning:AddToggle("aim_predict_gravity", { Text = "Account for gravity" })
targeting:AddToggle("aim_autowall", { Text = "Autowall", Depends = "aim_enabled" })

local smoothing = General:AddPanel({ Title = "Smoothing", Side = 2 })
smoothing:AddSlider("aim_smooth", {
    Text = "Smoothness", Min = 0, Max = 100, Default = 35, Suffix = "%", Depends = "aim_enabled",
})
smoothing:AddDropdown("aim_curve", {
    Text = "Curve", Values = { "Linear", "Ease out", "Ease in out" }, Default = "Ease out",
    Depends = "aim_enabled",
})
smoothing:AddRange("aim_hitchance", {
    Text = "Hit chance", Min = 0, Max = 100, Default = { 40, 85 }, Suffix = "%", Depends = "aim_enabled",
})

local fov = General:AddPanel({ Title = "Field of view", Side = 2 })
fov:AddToggle("fov_draw", { Text = "Draw circle", Default = true, Depends = "aim_enabled" })
    :AddColor("fov_color", { Default = Color3.new(1, 1, 1), Transparency = 1 })
fov:AddToggle("fov_dynamic", { Text = "Dynamic size", Depends = "aim_enabled" })

local group = Weapons:AddPanel({ Title = "Weapon group", Side = 1 })
group:AddDropdown("wpn_group", {
    Text = "Group", Values = { "Rifles", "Pistols", "Snipers", "SMGs", "Shotguns" }, Default = "Rifles",
})
group:AddToggle("wpn_override", { Text = "Override general" })
group:AddSlider("wpn_fov", {
    Text = "Field of view", Min = 0, Max = 180, Default = 60, Suffix = "°", Depends = "wpn_override",
})
group:AddSlider("wpn_smooth", {
    Text = "Smoothness", Min = 0, Max = 100, Default = 20, Suffix = "%", Depends = "wpn_override",
})
group:AddDropdown("wpn_hitbox", {
    Text = "Hitbox", Values = { "Head", "Neck", "Chest", "Stomach", "Nearest" }, Inline = true,
    Depends = "wpn_override",
})

local accuracy = Weapons:AddPanel({ Title = "Accuracy", Side = 2 })
accuracy:AddDropdown("wpn_hitboxes", {
    Text = "Hitboxes", Values = { "Head", "Chest", "Stomach", "Arms", "Legs" }, Default = { "Head", "Chest" },
    Multi = true,
})
accuracy:AddSlider("wpn_damage", {
    Text = "Minimum damage", Min = 0, Max = 100, Default = 30, Suffix = " hp",
})
accuracy:AddSlider("wpn_delay", {
    Text = "First shot delay", Min = 0, Max = 500, Default = 80, Suffix = " ms",
})
accuracy:AddToggle("wpn_scope", { Text = "Auto scope", Default = true })
accuracy:AddToggle("wpn_stop", { Text = "Auto stop" })

local trigger = Other:AddPanel({ Title = "Triggerbot", Side = 1 })
trigger:AddToggle("trig_enabled", { Text = "Enabled" })
    :AddKeybind("trig_key", { Default = Enum.KeyCode.LeftAlt, Mode = "Hold" })
trigger:AddToggle("trig_scoped", { Text = "Only when scoped", Depends = "trig_enabled" })
trigger:AddRange("trig_delay", {
    Text = "Reaction delay", Min = 0, Max = 300, Default = { 40, 120 }, Suffix = " ms",
    Depends = "trig_enabled",
})
trigger:AddSlider("trig_chance", {
    Text = "Hit chance", Min = 0, Max = 100, Default = 70, Suffix = "%", Depends = "trig_enabled",
})

local recoil = Other:AddPanel({ Title = "Recoil control", Side = 2 })
recoil:AddToggle("rcs_enabled", { Text = "Enabled" })
recoil:AddSlider("rcs_x", {
    Text = "Horizontal", Min = 0, Max = 100, Default = 60, Suffix = "%", Depends = "rcs_enabled",
})
recoil:AddSlider("rcs_y", {
    Text = "Vertical", Min = 0, Max = 100, Default = 80, Suffix = "%", Depends = "rcs_enabled",
})

-- visuals
local Visuals = Window:AddPage({ Name = "Visuals", Icon = "eye" })
local PlayersTab = Visuals:AddTab("Players")
local Chams = Visuals:AddTab("Chams")
local VisualsOther = Visuals:AddTab("Other")

local espMain = PlayersTab:AddPanel({ Title = "Main", Side = 1 })
espMain:AddToggle("esp_enabled", { Text = "Enabled", Default = true })
espMain:AddToggle("esp_box", { Text = "Bounding box", Default = true, Depends = "esp_enabled" })
    :AddColor("esp_box_color", { Default = Color3.new(1, 1, 1) })
espMain:AddDropdown("esp_box_style", {
    Text = "Box style", Values = { "Corners", "Full", "3D" }, Inline = true, Depends = "esp_enabled",
})

local info = PlayersTab:AddPanel({ Title = "Information", Side = 1 })
info:AddToggle("esp_name", { Text = "Name", Default = true, Depends = "esp_enabled" })
    :AddColor("esp_name_color", { Default = Color3.new(1, 1, 1) })
info:AddToggle("esp_health", { Text = "Health", Default = true, Depends = "esp_enabled" })
info:AddToggle("esp_armor", { Text = "Armor", Default = true, Depends = "esp_enabled" })
info:AddToggle("esp_weapon", { Text = "Weapon", Default = true, Depends = "esp_enabled" })
info:AddToggle("esp_ammo", { Text = "Ammo", Depends = "esp_enabled" })
info:AddToggle("esp_distance", { Text = "Distance", Default = true, Depends = "esp_enabled" })

local flags = PlayersTab:AddPanel({ Title = "Flags", Side = 1 })
flags:AddToggle("esp_scoped", { Text = "Scoped", Default = true, Depends = "esp_enabled" })
flags:AddToggle("esp_reload", { Text = "Reloading", Default = true, Depends = "esp_enabled" })
flags:AddToggle("esp_flashed", { Text = "Flashed", Depends = "esp_enabled" })
flags:AddToggle("esp_defusing", { Text = "Defusing", Depends = "esp_enabled" })

-- esp preview: the local avatar with the esp drawn around it
local preview = PlayersTab:AddPanel({ Title = "ESP Preview", Side = 2 })
local stage = preview:AddCustom(344)
local cx = 205
local box = { x0 = cx - 50, y0 = 23, x1 = cx + 50, y1 = 304 }

local avatar = U.new("ImageLabel", {
    AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(cx, (box.y0 + box.y1) / 2),
    Size = UDim2.fromOffset(300, 300), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit, ZIndex = 7, Parent = stage,
})
task.spawn(function()
    local ok, image = pcall(function()
        return Players:GetUserThumbnailAsync(LocalPlayer.UserId, Enum.ThumbnailType.AvatarThumbnail, Enum.ThumbnailSize.Size420x420)
    end)
    if ok then avatar.Image = image end
end)

local function rect(x, y, w, h, colour, z)
    return U.new("Frame", {
        Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = colour,
        BorderSizePixel = 0, ZIndex = z or 8, Parent = stage,
    })
end

local esp = {}
do
    local outline = Color3.new(0, 0, 0)
    local across, down = 25, 34
    local x0, y0, x1, y1 = box.x0, box.y0, box.x1 - 1, box.y1 - 1
    local arms = {
        { x0, y0, across, 1 }, {
            x1 - across, y0, across + 1, 1,
        }, { x0, y1, across, 1 }, { x1 - across, y1, across + 1, 1 },
        { x0, y0, 1, down }, { x1, y0, 1, down }, {
            x0, y1 - down, 1, down + 1,
        }, { x1, y1 - down, 1, down + 1 },
    }
    esp.corners, esp.cornerInk = {}, {}
    for _, a in ipairs(arms) do
        local back = rect(a[1] - 1, a[2] - 1, a[3] + 2, a[4] + 2, outline, 8)
        back.BackgroundTransparency = 0.2
        local ink = rect(a[1], a[2], a[3], a[4], Color3.new(1, 1, 1), 9)
        table.insert(esp.corners, back)
        table.insert(esp.corners, ink)
        table.insert(esp.cornerInk, ink)
    end
    esp.full = U.frame({
        Position = UDim2.fromOffset(x0, y0), Size = UDim2.fromOffset(x1 - x0 + 1, y1 - y0 + 1), ZIndex = 9,
        Parent = stage,
    })
    esp.fullStroke = U.new("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 1, Parent = esp.full })

    local health = 0.82
    esp.healthBack = rect(x0 - 8, y0 - 1, 4, y1 - y0 + 3, outline, 8)
    esp.health = rect(x0 - 7, y1 - (y1 - y0) * health, 2, (y1 - y0) * health + 1, Theme.Health, 9)

    esp.armorBack = rect(x0 - 1, y1 + 4, x1 - x0 + 3, 4, outline, 8)
    esp.armor = rect(x0, y1 + 5, (x1 - x0 + 1) * 0.63, 2, Theme.Accent, 9)
    U.paint(esp.armor, "BackgroundColor3", "Accent")

    local function caption(str, y, font, size, colour)
        return U.text({
            AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(cx, y), Size = UDim2.fromOffset(160, 14),
            Text = str, FontFace = font, TextSize = size, TextColor3 = colour,
            TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 9, Parent = stage,
        })
    end
    esp.name = caption(NAME, 11, Library.Fonts.Regular, 11, Color3.new(1, 1, 1))
    esp.weapon = caption("AK-47", 320, Library.Fonts.Medium, 9, Theme.Label)
    esp.distance = caption("24 m", 333, Library.Fonts.Regular, 10, Theme.Value)

    local function flag(str, colour)
        return U.text({
            Size = UDim2.fromOffset(60, 12), Text = str, FontFace = Library.Fonts.Medium, TextSize = 8,
            TextColor3 = colour, ZIndex = 9, Parent = stage,
        })
    end
    esp.scoped = flag("SCOPED", Theme.Accent)
    U.paint(esp.scoped, "TextColor3", "Accent")
    esp.reload = flag("RELOAD", Color3.fromRGB(236, 196, 140))
end

local function updatePreview()
    local f = Library.Flags
    local on = f.esp_enabled
    local corners, full = f.esp_box_style ~= "Full", f.esp_box_style == "Full"
    local boxColour = f.esp_box_color or Color3.new(1, 1, 1)
    for _, part in ipairs(esp.corners) do part.Visible = on and f.esp_box and corners end
    for _, ink in ipairs(esp.cornerInk) do ink.BackgroundColor3 = boxColour end
    esp.full.Visible = on and f.esp_box and full
    esp.fullStroke.Color = boxColour
    esp.healthBack.Visible, esp.health.Visible = on and f.esp_health, on and f.esp_health
    esp.armorBack.Visible, esp.armor.Visible = on and f.esp_armor, on and f.esp_armor
    esp.name.Visible = on and f.esp_name
    esp.name.TextColor3 = f.esp_name_color or Color3.new(1, 1, 1)
    esp.weapon.Visible = on and f.esp_weapon
    esp.weapon.Text = f.esp_ammo and "AK-47  24/30" or "AK-47"
    esp.distance.Visible = on and f.esp_distance
    esp.distance.Position = UDim2.fromOffset(cx, f.esp_weapon and 333 or 320)

    local y = 27
    for _, item in ipairs({ { esp.scoped, f.esp_scoped }, { esp.reload, f.esp_reload } }) do
        item[1].Visible = on and item[2]
        if item[1].Visible then
            item[1].Position = UDim2.fromOffset(box.x1 + 5, y - 6)
            y += 13
        end
    end
end

for _, flag in ipairs({
    "esp_enabled", "esp_box", "esp_box_color", "esp_box_style", "esp_name", "esp_name_color", "esp_health", "esp_armor",
    "esp_weapon", "esp_ammo", "esp_distance", "esp_scoped", "esp_reload",
}) do
    Library.Options[flag]:OnChanged(updatePreview)
end
updatePreview()

preview:AddButton({ Text = "Manage elements", Icon = "sliders", Callback = function()
    Library:Notify("Toggle elements in Information and Flags")
end })

local chams = Chams:AddPanel({ Title = "Chams", Side = 1 })
chams:AddToggle("chams_enabled", { Text = "Enabled" }):AddColor("chams_color", {
    Default = Color3.fromRGB(244, 145, 210), Transparency = 0.3,
})
chams:AddToggle("chams_hidden", { Text = "Through walls", Depends = "chams_enabled" })
    :AddColor("chams_hidden_color", { Default = Color3.fromRGB(94, 167, 254), Transparency = 0.5 })
chams:AddDropdown("chams_material", {
    Text = "Material", Values = { "Flat", "Textured", "Metallic", "Glow" }, Inline = true,
    Depends = "chams_enabled",
})

local localChams = Chams:AddPanel({ Title = "Local", Side = 1 })
localChams:AddToggle("chams_hands", { Text = "Hand chams" })
localChams:AddToggle("chams_weapon", { Text = "Weapon chams" })

local glowPanel = Chams:AddPanel({ Title = "Glow", Side = 2 })
glowPanel:AddToggle("glow_enabled", { Text = "Enabled" })
glowPanel:AddSlider("glow_amount", {
    Text = "Amount", Min = 0, Max = 100, Default = 60, Suffix = "%", Depends = "glow_enabled",
})

local radar = VisualsOther:AddPanel({ Title = "Radar", Side = 1 })
radar:AddToggle("radar_enabled", { Text = "Enabled" })
radar:AddSlider("radar_range", {
    Text = "Range", Min = 10, Max = 100, Default = 50, Suffix = " m", Depends = "radar_enabled",
})

local indicators = VisualsOther:AddPanel({ Title = "Indicators", Side = 2 })
indicators:AddToggle("ind_arrows", { Text = "Offscreen arrows" })
    :AddColor("ind_arrow_color", { Default = Color3.fromRGB(244, 145, 210) })
indicators:AddToggle("ind_sniper", { Text = "Sniper crosshair" })
indicators:AddToggle("ind_hitmarker", { Text = "Hit marker", Default = true })

-- world
local World = Window:AddPage({ Name = "World", Icon = "globe" })

local lighting = World:AddPanel({ Title = "Lighting", Side = 1 })
lighting:AddSlider("world_night", { Text = "Night mode", Min = 0, Max = 100, Default = 0, Suffix = "%" })
lighting:AddSlider("world_brightness", {
    Text = "Brightness", Min = 0, Max = 100, Default = 50, Suffix = "%",
})
lighting:AddToggle("world_fullbright", { Text = "Fullbright" })
lighting:AddToggle("world_sky", { Text = "Custom sky" })
    :AddColor("world_sky_color", { Default = Color3.fromRGB(102, 84, 170) })

local removals = World:AddPanel({ Title = "Removals", Side = 1 })
removals:AddToggle("world_nofog", { Text = "Fog", Default = true })
removals:AddToggle("world_noflash", { Text = "Flashbang", Default = true })
removals:AddToggle("world_nosmoke", { Text = "Smoke" })
removals:AddToggle("world_noscope", { Text = "Scope overlay" })

local weather = World:AddPanel({ Title = "Weather", Side = 2 })
weather:AddToggle("weather_enabled", { Text = "Enabled" })
weather:AddDropdown("weather_type", {
    Text = "Type", Values = { "Rain", "Snow", "Ash" }, Inline = true, Depends = "weather_enabled",
})

local items = World:AddPanel({ Title = "Items", Side = 2 })
items:AddToggle("items_enabled", { Text = "Item ESP", Default = true })
items:AddDropdown("items_show", {
    Text = "Show", Values = { "Weapons", "Grenades", "Ammo", "Armor" }, Default = { "Weapons", "Grenades" },
    Multi = true, Depends = "items_enabled",
})
items:AddSlider("items_distance", {
    Text = "Max distance", Min = 10, Max = 150, Default = 60, Suffix = " m", Depends = "items_enabled",
})

local effects = World:AddPanel({ Title = "Effects", Side = 2 })
effects:AddToggle("fx_tracers", {
    Text = "Bullet tracers", Default = true,
}):AddColor("fx_tracer_color", { Default = Color3.fromRGB(244, 145, 210) })
effects:AddToggle("fx_impacts", { Text = "Bullet impacts" }):AddColor("fx_impact_color", {
    Default = Color3.new(1, 1, 1), Transparency = 0.45,
})

-- misc
local Misc = Window:AddPage({ Name = "Misc", Icon = "layers" })

local movement = Misc:AddPanel({ Title = "Movement", Side = 1 })
movement:AddToggle("move_bhop", { Text = "Bunny hop" }):AddKeybind("move_bhop_key", {
    Default = Enum.KeyCode.Space, Mode = "Hold",
})
movement:AddToggle("move_strafe", { Text = "Auto strafe" })
movement:AddDropdown("move_strafe_mode", {
    Text = "Strafe mode", Values = { "Legit", "Rage" }, Inline = true, Depends = "move_strafe",
})
movement:AddToggle("move_edge", { Text = "Edge jump" }):AddKeybind("move_edge_key", { Default = Enum.KeyCode.C })

local view = Misc:AddPanel({ Title = "View", Side = 1 })
local camera = workspace.CurrentCamera
local baseFov = camera.FieldOfView
Library:OnUnload(function() camera.FieldOfView = baseFov end)
view:AddSlider("view_fov", {
    Text = "Field of view", Min = 60, Max = 120, Default = math.floor(baseFov + 0.5), Suffix = "°",
    Callback = function(v) camera.FieldOfView = v end,
})
view:AddSlider("view_model", { Text = "Viewmodel", Min = 40, Max = 90, Default = 68, Suffix = "°" })

local other = Misc:AddPanel({ Title = "Other", Side = 2 })
other:AddToggle("misc_spectators", { Text = "Spectator list" })
other:AddToggle("misc_hitsound", { Text = "Hit sound" })
other:AddDropdown("misc_sound", {
    Text = "Sound", Values = { "Click", "Bell", "Pop" }, Inline = true, Depends = "misc_hitsound",
})
other:AddSlider("misc_volume", {
    Text = "Volume", Min = 0, Max = 100, Default = 70, Suffix = "%", Depends = "misc_hitsound",
})
other:AddKeybind("misc_panic", {
    Text = "Panic key", Default = Enum.KeyCode.End, Modes = false, ShowInList = false,
    Pressed = function() Library:Unload() end,
})

-- configs + settings
Window:AddSettings()
Library:LoadAutoload()
Library:Notify("Linnet loaded, " .. Library.KeyName(Library.MenuKey) .. " hides the menu")
