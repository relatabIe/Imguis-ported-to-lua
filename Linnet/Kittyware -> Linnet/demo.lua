local Players = game:GetService("Players")

local LIB_URL = "https://github.com/relatabIe/Imguis-ported-to-lua/blob/main/Linnet/Kittyware%20-%3E%20Linnet/lib.lua"
local Library
if isfile and readfile and isfile("kittyware/lib.lua") then
    Library = loadstring(readfile("kittyware/lib.lua"))()
else
    Library = loadstring(game:HttpGet(LIB_URL))()
end

local U = Library.Util
local Theme = Library.Theme
local LocalPlayer = Players.LocalPlayer
local NAME = "yari"

local Window = Library:CreateWindow({ Title = "Kitty", Suffix = "ware", Footer = "Lifetime" })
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

-- esp preview: a copy of your character in a viewport, with the esp worked out from where its parts
-- land on screen, the same way a real esp boxes a player
local preview = PlayersTab:AddPanel({ Title = "ESP Preview", Side = 2 })
local STAGE_W, STAGE_H = 409, 344
local BOX_H, BOX_MID = 270, 163
local stage = preview:AddCustom(STAGE_H)
stage.ClipsDescendants = true

local viewport = U.new("ViewportFrame", {
    Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Ambient = Color3.fromRGB(165, 165, 165),
    LightColor = Color3.fromRGB(240, 240, 240), LightDirection = Vector3.new(-0.35, -1, 0.55),
    ZIndex = 7, Parent = stage,
})
local previewCamera = U.new("Camera", { FieldOfView = 22, Parent = viewport })
viewport.CurrentCamera = previewCamera

local esp = { arms = {} }
do
    local function piece(colour, z, transparency)
        return U.new("Frame", {
            BackgroundColor3 = colour, BackgroundTransparency = transparency or 0, BorderSizePixel = 0,
            ZIndex = z, Parent = stage,
        })
    end
    local black, white = Color3.new(0, 0, 0), Color3.new(1, 1, 1)
    for i = 1, 8 do
        esp.arms[i] = { back = piece(black, 8, 0.25), ink = piece(white, 9) }
    end

    esp.fullBack = U.frame({ ZIndex = 8, Parent = stage })
    U.new("UIStroke", { Color = black, Thickness = 3, Transparency = 0.25, Parent = esp.fullBack })
    esp.full = U.frame({ ZIndex = 9, Parent = stage })
    esp.fullStroke = U.new("UIStroke", { Color = white, Thickness = 1, Parent = esp.full })

    esp.healthBack, esp.health = piece(black, 8, 0.25), piece(Theme.Health, 9)
    esp.armorBack, esp.armor = piece(black, 8, 0.25), piece(Theme.Accent, 9)
    U.paint(esp.armor, "BackgroundColor3", "Accent")

    local function caption(font, size, colour, align)
        return U.text({
            Size = UDim2.fromOffset(160, 12), FontFace = font, TextSize = size, TextColor3 = colour,
            TextXAlignment = align or Enum.TextXAlignment.Center, ZIndex = 9, Parent = stage,
        })
    end
    esp.name = caption(Library.Fonts.Medium, 11, white)
    esp.name.Text = NAME
    esp.weapon = caption(Library.Fonts.Medium, 10, Theme.Label)
    esp.distance = caption(Library.Fonts.Regular, 10, Theme.Value)
    esp.distance.Text = "24 m"
    esp.scoped = caption(Library.Fonts.Semibold, 9, Theme.Accent, Enum.TextXAlignment.Left)
    esp.scoped.Text = "SCOPED"
    U.paint(esp.scoped, "TextColor3", "Accent")
    esp.reload = caption(Library.Fonts.Semibold, 9, Color3.fromRGB(236, 196, 140), Enum.TextXAlignment.Left)
    esp.reload.Text = "RELOAD"
end

local function put(f, x, y, w, h)
    f.Position, f.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
end

-- pixel box, x1/y1 exclusive
local box = { 155, 28, 255, 298 }
local HEALTH, ARMOR = 0.82, 0.63

local function updatePreview()
    local f = Library.Flags
    local on = f.esp_enabled
    local x0, y0, x1, y1 = box[1], box[2], box[3], box[4]
    local w, h = x1 - x0, y1 - y0
    local cx = (x0 + x1) / 2
    local boxColour = f.esp_box_color or Color3.new(1, 1, 1)
    local corners = on and f.esp_box and f.esp_box_style ~= "Full"
    local full = on and f.esp_box and f.esp_box_style == "Full"

    local across, down = math.max(4, math.floor(w / 4 + 0.5)), math.max(4, math.floor(h / 7 + 0.5))
    local arms = {
        { x0, y0, across, 1 }, { x1 - across, y0, across, 1 },
        { x0, y1 - 1, across, 1 }, { x1 - across, y1 - 1, across, 1 },
        { x0, y0, 1, down }, { x1 - 1, y0, 1, down },
        { x0, y1 - down, 1, down }, { x1 - 1, y1 - down, 1, down },
    }
    for i, a in ipairs(arms) do
        local arm = esp.arms[i]
        put(arm.back, a[1] - 1, a[2] - 1, a[3] + 2, a[4] + 2)
        put(arm.ink, a[1], a[2], a[3], a[4])
        arm.ink.BackgroundColor3 = boxColour
        arm.back.Visible, arm.ink.Visible = corners, corners
    end
    put(esp.fullBack, x0 + 2, y0 + 2, w - 4, h - 4)
    put(esp.full, x0 + 1, y0 + 1, w - 2, h - 2)
    esp.fullStroke.Color = boxColour
    esp.fullBack.Visible, esp.full.Visible = full, full

    local fillH = math.floor(h * HEALTH + 0.5)
    put(esp.healthBack, x0 - 6, y0 - 1, 4, h + 2)
    put(esp.health, x0 - 5, y1 - fillH, 2, fillH)
    esp.healthBack.Visible, esp.health.Visible = on and f.esp_health, on and f.esp_health

    local armored = on and f.esp_armor
    put(esp.armorBack, x0 - 1, y1 + 3, w + 2, 4)
    put(esp.armor, x0, y1 + 4, math.floor(w * ARMOR + 0.5), 2)
    esp.armorBack.Visible, esp.armor.Visible = armored, armored

    esp.name.Visible = on and f.esp_name
    esp.name.TextColor3 = f.esp_name_color or Color3.new(1, 1, 1)
    put(esp.name, cx - 80, y0 - 15, 160, 12)

    local y = y1 + (armored and 9 or 4)
    esp.weapon.Visible = on and f.esp_weapon
    esp.weapon.Text = f.esp_ammo and "AK-47  24/30" or "AK-47"
    if esp.weapon.Visible then
        put(esp.weapon, cx - 80, y, 160, 12)
        y += 12
    end
    esp.distance.Visible = on and f.esp_distance
    put(esp.distance, cx - 80, y, 160, 12)

    local fy = y0 - 2
    for _, item in ipairs({ { esp.scoped, f.esp_scoped }, { esp.reload, f.esp_reload } }) do
        item[1].Visible = on and item[2]
        if item[1].Visible then
            put(item[1], x1 + 5, fy, 60, 11)
            fy += 11
        end
    end
end

-- character copy
local model, bodyParts, yaw = nil, {}, 0

local function project(p)
    local rel = previewCamera.CFrame:PointToObjectSpace(p)
    local focal = (STAGE_H / 2) / math.tan(math.rad(previewCamera.FieldOfView) / 2)
    return STAGE_W / 2 + rel.X * focal / -rel.Z, STAGE_H / 2 - rel.Y * focal / -rel.Z
end

local function measureBox()
    local x0, y0, x1, y1 = math.huge, math.huge, -math.huge, -math.huge
    for _, part in ipairs(bodyParts) do
        local cf, half = part.CFrame, part.Size / 2
        for _, sx in ipairs({ -1, 1 }) do
            for _, sy in ipairs({ -1, 1 }) do
                for _, sz in ipairs({ -1, 1 }) do
                    local x, y = project(cf * Vector3.new(half.X * sx, half.Y * sy, half.Z * sz))
                    x0, y0, x1, y1 = math.min(x0, x), math.min(y0, y), math.max(x1, x), math.max(y1, y)
                end
            end
        end
    end
    box = { math.floor(x0), math.floor(y0), math.ceil(x1), math.ceil(y1) }
end

local function pose()
    if not model then return end
    model:PivotTo(CFrame.Angles(0, yaw, 0))
    measureBox()
    updatePreview()
end

local function copyCharacter(character)
    local archivable = character.Archivable
    character.Archivable = true
    local ok, copy = pcall(function() return character:Clone() end)
    character.Archivable = archivable
    if not ok or not copy or not copy.PrimaryPart then return nil end

    for _, d in ipairs(copy:GetDescendants()) do
        if d:IsA("LuaSourceContainer") or d:IsA("Sound") or d:IsA("ForceField") or d:IsA("BillboardGui") then
            d:Destroy()
        elseif d:IsA("BasePart") then
            d.Anchored = true
        elseif d:IsA("Humanoid") then
            d.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
        end
    end
    return copy
end

-- frames the camera on the body at yaw 0 so turning it later doesn't make the shot jump around
local function frameCamera()
    model:PivotTo(CFrame.identity)
    local top, bottom = -math.huge, math.huge
    for _, part in ipairs(bodyParts) do
        local cf, half = part.CFrame, part.Size / 2
        for _, sy in ipairs({ -1, 1 }) do
            for _, sx in ipairs({ -1, 1 }) do
                local y = (cf * Vector3.new(half.X * sx, half.Y * sy, 0)).Y
                top, bottom = math.max(top, y), math.min(bottom, y)
            end
        end
    end
    local focal = (STAGE_H / 2) / math.tan(math.rad(previewCamera.FieldOfView) / 2)
    local distance = (top - bottom) * focal / BOX_H
    local aim = (top + bottom) / 2 - (STAGE_H / 2 - BOX_MID) * distance / focal
    previewCamera.CFrame = CFrame.lookAt(Vector3.new(0, aim, -distance), Vector3.new(0, aim, 0))
end

local function showCharacter(character)
    local copy = character and copyCharacter(character)
    if not copy then return end
    if model then model:Destroy() end
    model = copy
    bodyParts = {}
    for _, d in ipairs(model:GetDescendants()) do
        if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" and not d:FindFirstAncestorWhichIsA("Accessory") then
            table.insert(bodyParts, d)
        end
    end
    model.Parent = viewport
    frameCamera()
    pose()
end

task.spawn(function()
    local character = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
    if not character:FindFirstChildOfClass("Humanoid") then character:WaitForChild("Humanoid", 5) end
    task.wait(0.5)
    showCharacter(character)
end)

-- drag to turn it
do
    local UserInputService = game:GetService("UserInputService")
    local Press, Move = Enum.UserInputType.MouseButton1, Enum.UserInputType.MouseMovement
    local Touch = Enum.UserInputType.Touch
    local dragging, lastX = false, 0
    stage.InputBegan:Connect(function(input)
        if input.UserInputType == Press or input.UserInputType == Touch then
            dragging, lastX = true, input.Position.X
        end
    end)
    U.connect(UserInputService.InputChanged, function(input)
        if not dragging or (input.UserInputType ~= Move and input.UserInputType ~= Touch) then return end
        yaw += (input.Position.X - lastX) * 0.012
        lastX = input.Position.X
        pose()
    end)
    U.connect(UserInputService.InputEnded, function(input)
        if input.UserInputType == Press or input.UserInputType == Touch then dragging = false end
    end)
end

for _, flag in ipairs({
    "esp_enabled", "esp_box", "esp_box_color", "esp_box_style", "esp_name", "esp_name_color", "esp_health",
    "esp_armor", "esp_weapon", "esp_ammo", "esp_distance", "esp_scoped", "esp_reload",
}) do
    Library.Options[flag]:OnChanged(updatePreview)
end
updatePreview()

preview:AddLabel("Drag the preview to turn it.")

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
    Tooltip = "Right click or double click the slider to type a value",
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

local tools = Misc:AddMultiPanel({ Title = "Tools", Side = 2 })
local client = tools:AddSection("Client")
client:AddToggle("tools_antiafk", { Text = "Anti AFK", Default = true, Tooltip = "Stops the idle kick" })
client:AddButtonBox({
    Text = "Server", Values = { "Rejoin", "Server hop", "Copy job id" }, Placeholder = "Pick an action",
    Callback = function(v) Library:Notify(v) end,
})
local chat = tools:AddSection("Chat")
chat:AddToggle("chat_spy", { Text = "Chat spy", Tooltip = "Shows whispers and team chat" })
chat:AddInput("chat_prefix", { Text = "Command prefix", Default = ";", MaxLength = 2 })

-- configs + settings
Window:AddSettings()
Library:LoadAutoload()
Library:Notify("Kittyware loaded, " .. Library.KeyName(Library.MenuKey) .. " hides the menu")
