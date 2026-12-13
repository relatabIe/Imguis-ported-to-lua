local Players = game:GetService("Players")

local Library = (function()
-- kittyware ui - yari

-- services
local cloneref = cloneref or function(o) return o end
local function service(name) return cloneref(game:GetService(name)) end

local Players          = service("Players")
local RunService       = service("RunService")
local UserInputService = service("UserInputService")
local TweenService     = service("TweenService")
local TextService      = service("TextService")
local HttpService      = service("HttpService")
local GuiService       = service("GuiService")
local CoreGui          = service("CoreGui")
local LocalPlayer      = Players.LocalPlayer

local env = (getgenv and getgenv()) or _G
if env.KittywareUI and env.KittywareUI.Unload then
    pcall(function() env.KittywareUI:Unload() end)
end

local Library = {
    Version       = "1.0.0",
    Folder        = "kittyware",
    Flags         = {},
    Options       = {},
    Animations    = true,
    Notifications = true,
    Scale         = 1,
    BaseScale     = 1.15,
    MenuKey       = Enum.KeyCode.RightShift,
    Unloaded      = false,
    Windows       = {},
    _conns        = {},
    _onUnload     = {},
    _onTheme      = {},
    _binds        = {},
    _deps         = {},
}
env.KittywareUI = Library

-- theme
local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end

local Theme = {
    Accent      = rgb(142, 187, 255),
    Body        = rgb(20, 20, 20),
    Header      = rgb(23, 23, 23),
    Footer      = rgb(24, 24, 24),
    Divider     = rgb(47, 47, 47),
    Panel       = rgb(28, 28, 28),
    PanelBorder = rgb(46, 46, 46),
    PanelLine   = rgb(48, 48, 48),
    Field       = rgb(36, 36, 36),
    FieldHover  = rgb(42, 42, 42),
    FieldBorder = rgb(56, 56, 56),
    Track       = rgb(48, 48, 48),
    CheckOff    = rgb(31, 31, 31),
    CheckEdge   = rgb(62, 62, 62),
    Text        = rgb(252, 252, 252),
    Label       = rgb(240, 240, 240),
    TextOff     = rgb(168, 168, 168),
    Value       = rgb(172, 172, 172),
    Note        = rgb(162, 162, 162),
    Hint        = rgb(112, 112, 112),
    Icon        = rgb(158, 158, 158),
    IconDim     = rgb(108, 108, 108),
    NavIcon     = rgb(236, 236, 236),
    TabOff      = rgb(166, 162, 165),
    Chip        = rgb(226, 226, 226),
    Danger      = rgb(232, 112, 122),
    Health      = rgb(156, 194, 162),
}
Library.Theme = Theme

Library.Accents = {
    rgb(142, 187, 255),
    rgb(244, 145, 210),
    rgb(167, 141, 251),
    rgb(50, 212, 153),
    rgb(246, 158, 12),
    rgb(228, 228, 228),
}

local function hsv(h, s, v) return Color3.fromHSV(h, math.clamp(s, 0, 1), math.clamp(v, 0, 1)) end

local function derive()
    local h, s = Theme.Accent:ToHSV()
    Theme.CheckInk  = hsv(h, math.min(1, s * 1.6), 0.09)
    Theme.Muted     = Theme.Accent:Lerp(rgb(110, 110, 110), 0.63)
end
derive()

-- a strong table on purpose: roblox can collect the lua handle of an instance nothing in lua points at
-- while the instance is still on screen, so a weak one quietly drops the logo, glow rows and so on
local painted = {}

local function paint(inst, prop, key)
    painted[inst] = painted[inst] or {}
    painted[inst][prop] = key
    inst[prop] = type(key) == "function" and key(Theme) or Theme[key]
    return inst
end

function Library:SetTheme(changes)
    for k, v in pairs(changes) do Theme[k] = v end
    derive()
    for inst, props in pairs(painted) do
        if inst.Parent == nil then
            painted[inst] = nil
        else
            for prop, key in pairs(props) do
                pcall(function() inst[prop] = type(key) == "function" and key(Theme) or Theme[key] end)
            end
        end
    end
    for _, fn in ipairs(self._onTheme) do pcall(fn) end
end

function Library:SetAccent(color) self:SetTheme({ Accent = color }) end
function Library:OnTheme(fn) table.insert(self._onTheme, fn) return fn end

-- helpers
local function connect(signal, fn)
    local c = signal:Connect(fn)
    table.insert(Library._conns, c)
    return c
end

local function safe(fn, ...)
    if type(fn) ~= "function" then return end
    task.spawn(function(...)
        local ok, err = pcall(fn, ...)
        if not ok then warn("[kittyware] callback error: " .. tostring(err)) end
    end, ...)
end

local Motion = { Fast = 0.12, Base = 0.2, Slow = 0.3 }

local function tween(inst, props, t, style, dir)
    if not Library.Animations or t == 0 then
        for k, v in pairs(props) do inst[k] = v end
        return nil
    end
    local info = TweenInfo.new(t or Motion.Base, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out)
    local tw = TweenService:Create(inst, info, props)
    tw:Play()
    return tw
end

local function new(class, props)
    local inst = Instance.new(class)
    local parent
    for k, v in pairs(props or {}) do
        if k == "Parent" then parent = v else inst[k] = v end
    end
    if parent then inst.Parent = parent end
    return inst
end

local function frame(props)
    props.BorderSizePixel = 0
    if props.BackgroundColor3 == nil and props.BackgroundTransparency == nil then
        props.BackgroundTransparency = 1
    end
    return new("Frame", props)
end

local function fill(parent, key, props)
    props.BackgroundTransparency = props.BackgroundTransparency or 0
    props.BorderSizePixel = 0
    props.Parent = parent
    local f = new("Frame", props)
    paint(f, "BackgroundColor3", key)
    return f
end

local Fonts

local function text(props)
    local class = props.Class or "TextLabel"
    props.Class = nil
    local base = {
        BackgroundTransparency = 1, BorderSizePixel = 0,
        FontFace = Fonts.Regular, TextSize = 11, TextColor3 = Theme.Label,
        TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Center,
    }
    if class == "TextButton" then base.AutoButtonColor = false end
    if class == "TextBox" then base.ClearTextOnFocus = false end
    for k, v in pairs(props) do base[k] = v end
    return new(class, base)
end

local function hit(parent, props)
    props = props or {}
    props.Class = "TextButton"
    props.Text = ""
    props.Size = props.Size or UDim2.fromScale(1, 1)
    props.Parent = parent
    return text(props)
end

local FULL = UDim.new(1, 0)

local function corner(inst, r)
    return new("UICorner", { CornerRadius = typeof(r) == "UDim" and r or UDim.new(0, r or 4), Parent = inst })
end

local function stroke(inst, key, thickness, transparency)
    local s = new("UIStroke", {
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        Thickness = thickness or 1, Transparency = transparency or 0, Parent = inst,
    })
    paint(s, "Color", key)
    return s
end

local function pad(inst, l, t, r, b)
    return new("UIPadding", {
        PaddingLeft = UDim.new(0, l or 0), PaddingTop = UDim.new(0, t or 0),
        PaddingRight = UDim.new(0, r or l or 0), PaddingBottom = UDim.new(0, b or t or 0), Parent = inst,
    })
end

local function list(inst, horizontal, gap, halign, valign)
    return new("UIListLayout", {
        FillDirection = horizontal and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical,
        Padding = UDim.new(0, gap or 0), SortOrder = Enum.SortOrder.LayoutOrder,
        HorizontalAlignment = halign or Enum.HorizontalAlignment.Left,
        VerticalAlignment = valign or Enum.VerticalAlignment.Top, Parent = inst,
    })
end

-- a box with a 1px inside border, the way the fields and checkboxes are drawn
local function bordered(parent, props, faceKey, edgeKey, radius)
    props.Parent = parent
    local edge = fill(parent, edgeKey, props)
    corner(edge, radius)
    local face = fill(edge, faceKey, {
        Position = UDim2.fromOffset(1, 1), Size = UDim2.new(1, -2, 1, -2), ZIndex = edge.ZIndex,
    })
    corner(face, math.max(radius - 1, 0))
    return edge, face
end

local function args(flag, opts)
    if type(flag) == "table" then return flag.Flag, flag end
    return flag, opts or {}
end

local function isClick(input)
    return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end

local function isMove(input)
    return input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch
end

-- AbsolutePosition counts from under the top bar even with IgnoreGuiInset, while GetMouseLocation
-- counts from the top of the screen, so the bar's height comes off to put both in the same space
local function pointer(input)
    if input and input.UserInputType == Enum.UserInputType.Touch then
        return Vector2.new(input.Position.X, input.Position.Y)
    end
    return UserInputService:GetMouseLocation() - GuiService:GetGuiInset()
end

local function inside(obj, p)
    if not obj or not obj.Parent or not obj.Visible then return false end
    local a, s = obj.AbsolutePosition, obj.AbsoluteSize
    return p.X >= a.X and p.Y >= a.Y and p.X <= a.X + s.X and p.Y <= a.Y + s.Y
end

local function trackDrag(onMove, onEnd)
    local move, stop
    move = UserInputService.InputChanged:Connect(function(i)
        if isMove(i) then onMove(pointer(i)) end
    end)
    stop = UserInputService.InputEnded:Connect(function(i)
        if isClick(i) then
            move:Disconnect()
            stop:Disconnect()
            if onEnd then onEnd() end
        end
    end)
end

local function round(v, step)
    if not step or step <= 0 then return v end
    return math.floor(v / step + 0.5) * step
end

local function decimals(step)
    local s = tostring(step)
    local dot = s:find("%.")
    return dot and (#s - dot) or 0
end

local function hex(c)
    return string.format("#%02X%02X%02X",
        math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
end

-- "Kitty" + accent "ware" as one rich-text label; two labels side by side leave a gap whenever the
-- measured width and the drawn width disagree. returns a paint function so it follows the accent
local function brandText(title, suffix)
    return function(t)
        return title .. '<font color="' .. hex(t.Accent) .. '">' .. suffix .. "</font>"
    end
end

local function fromHex(s)
    s = tostring(s):gsub("#", "")
    if #s ~= 6 then return nil end
    local r, g, b = tonumber(s:sub(1, 2), 16), tonumber(s:sub(3, 4), 16), tonumber(s:sub(5, 6), 16)
    if not (r and g and b) then return nil end
    return rgb(r, g, b)
end

-- files
local canFile = type(writefile) == "function" and type(readfile) == "function" and type(isfile) == "function"

local function ensureFolder(path)
    if not (canFile and isfolder and makefolder) then return end
    local built = ""
    for part in path:gmatch("[^/]+") do
        built = built == "" and part or (built .. "/" .. part)
        if not isfolder(built) then pcall(makefolder, built) end
    end
end

local function readJson(path)
    if not canFile or not isfile(path) then return nil end
    local ok, data = pcall(function() return HttpService:JSONDecode(readfile(path)) end)
    return ok and data or nil
end

local function writeJson(path, data)
    if not canFile then return false end
    ensureFolder(path:match("^(.*)/[^/]+$") or "")
    return (pcall(function() writefile(path, HttpService:JSONEncode(data)) end))
end

-- fonts
local getasset = getcustomasset or getsynasset
local INTER_URL = "https://cdn.jsdelivr.net/npm/inter-font@3.19.0/ttf/Inter-%s.ttf"

-- inter is what the menu is drawn in; roblox doesn't ship it, so it's fetched once and loaded as a custom family
local function interFamily()
    if not (canFile and getasset and isfolder and makefolder) then return nil end
    local dir = Library.Folder .. "/fonts"
    ensureFolder(dir)
    local faces = {}
    for _, face in ipairs({ { "Regular", 400 }, { "Medium", 500 }, { "SemiBold", 600 } }) do
        local path = dir .. "/Inter-" .. face[1] .. ".ttf"
        if not isfile(path) then
            local ok, data = pcall(function() return game:HttpGet(INTER_URL:format(face[1])) end)
            if not ok or type(data) ~= "string" or #data < 50000 then return nil end
            writefile(path, data)
        end
        table.insert(faces, { name = face[1], weight = face[2], style = "normal", assetId = getasset(path) })
    end
    local json = dir .. "/Inter.json"
    writefile(json, HttpService:JSONEncode({ name = "Inter", faces = faces }))
    return getasset(json)
end

local interOk, interAsset = pcall(interFamily)
local FAMILY = interOk and interAsset or "rbxasset://fonts/families/BuilderSans.json"
Fonts = {
    Regular  = Font.new(FAMILY, Enum.FontWeight.Regular),
    Medium   = Font.new(FAMILY, Enum.FontWeight.Medium),
    Semibold = Font.new(FAMILY, Enum.FontWeight.SemiBold),
}
Library.Fonts = Fonts

local measured = {}
local function measure(str, size, font)
    font = font or Fonts.Regular
    local key = str .. "|" .. size .. "|" .. font.Family .. "|" .. font.Weight.Name
    if measured[key] then return measured[key] end
    local ok, v = pcall(function()
        local p = Instance.new("GetTextBoundsParams")
        p.Text, p.Size, p.Font, p.Width = str, size, font, 1e4
        return TextService:GetTextBoundsAsync(p)
    end)
    if not ok then v = TextService:GetTextSize(str, size, Enum.Font.BuilderSans, Vector2.new(1e4, 1e4)) end
    measured[key] = v
    return v
end

-- screen guis
local function makeGui(name, order)
    local gui = new("ScreenGui", {
        Name = name, ResetOnSpawn = false, IgnoreGuiInset = true,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = order,
    })
    if syn and syn.protect_gui then pcall(syn.protect_gui, gui) end
    local ok = pcall(function() gui.Parent = (gethui and gethui()) or CoreGui end)
    if not ok or not gui.Parent then gui.Parent = LocalPlayer:WaitForChild("PlayerGui") end
    return gui
end

local MainGui = makeGui("kittyware", 9000)
local TopGui = makeGui("kittyware.top", 9001)
local MainScale = new("UIScale", { Scale = Library.BaseScale, Parent = MainGui })
local TopScale = new("UIScale", { Scale = Library.BaseScale, Parent = TopGui })
Library.Gui, Library.TopGui = MainGui, TopGui

-- Scale is what the user picks (1 = 100%), BaseScale makes 100% a bit bigger than the layout's pixel sizes
local function pxScale() return Library.Scale * Library.BaseScale end

local function toUnits(gui, p)
    return (p - gui.AbsolutePosition) / pxScale()
end

local function viewUnits(gui)
    return gui.AbsoluteSize / pxScale()
end

function Library:SetScale(s)
    s = math.clamp(tonumber(s) or 1, 0.5, 2)
    self.Scale = s
    MainScale.Scale, TopScale.Scale = pxScale(), pxScale()
end

-- flags
function Library:_set(flag, value)
    if not flag then return end
    self.Flags[flag] = value
    self:_refreshDeps()
end

function Library:_depends(row, rule)
    if not rule then return end
    -- a button, not a frame, so a disabled row really can't be clicked
    local dim = hit(row, { BackgroundTransparency = 0.4, ZIndex = 40, Visible = false })
    paint(dim, "BackgroundColor3", "Panel")
    table.insert(self._deps, { dim = dim, rule = rule })
    self:_refreshDeps()
end

function Library:_refreshDeps()
    for _, d in ipairs(self._deps) do
        local rule, on = d.rule, true
        if type(rule) == "string" then
            on = self.Flags[rule] == true
        elseif type(rule) == "table" then
            on = self.Flags[rule[1]] == rule[2]
        elseif type(rule) == "function" then
            on = rule(self.Flags) and true or false
        end
        d.dim.Visible = not on
    end
end

Library.Util = {
    new = new, frame = frame, fill = fill, text = text, corner = corner, stroke = stroke, pad = pad,
    list = list, tween = tween, connect = connect, paint = paint, measure = measure, hex = hex,
}

-- generated by tools/assets.py from the icon paths, don't edit by hand

-- assets
local ASSET_PNG = {
    ["cat"] = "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",
    ["check"] = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAABdUlEQVR42u3bMU7DQBBG4WfEAaB1xRW4DGdIlZojuIYmV6DnHJwFGtqhMRIgnF3bs/Hs+h/JRYp1/D7ZkSxtOjNjz3PFzkcAAhCAAAQgAAEIQAACEEATcwsMwAtwyFlw3VB8D7wC9+PnB+AOeDy3qGvkdfhv/Pd8ADetPwJT8bv4DUjFn1InqPkRSMU/A8dW7wCX+FoB3OJrBHCNrw3APb4mgCLxtQAUi68BoGh8dIDi8ZEBLhIfFeBi8XMADuM79jC+czcRD4CZpY7Bfs+bmfUZ6+Ye/XjuqXkq8J1ZAO//XIw3wibxawA8ETaLzwUYzlzcWoRN43MBGC/EG2Hz+DkA3ggh4ucCeCGEiV8CsBYhVPxSgKUI4eLXAMxFCBm/FiAXIWy8B0AOQth4L4AUQth4T4C5CCHivQFyEcLElwBIIYSKLwUwhRAu3syKbZA4Ap8/dmmcUhsVtppO/xdAm6QEIAABCEAAAhCAAAQgAAEIQAB7my91Xb/vLtKVxAAAAABJRU5ErkJggg==",
    ["check@2.4"] = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAABi0lEQVR42u3awW3CQBCF4UdIFZThtJEWuKGki/QBx62BNpIucoyUDiYXS+GAvbPrWTw7fitZQggL/5+9BsveiQi2PJ6w8UEAAhCAAAQgAAEIQAACxBkHAAOA/RYBzgC+AXwC+AFwyq2wC3Q1mAAc77z/AuAr+hEwFQ8Ar9GnwFx8+HOAJv4aFUAT/z43/3sG0MZfIk4Bs/geAUzjewMwj+8JoEl8LwDN4nsAaBrvHaB5vGeAh8SXAOzHa+xDpHgAgIjklpOI/Mr/OCvWqV2S5Meb5XfmPjBMbESKEK8B+JjZmNR7vIgsOgkex/na15wvPAcMij2Tetzz2imAcQNaIKwerwVogeAivgTAEsFNfCmABYKr+BqAJQju4msBahBcxosInit/PS83t6Lm/ifce/3Y33mDa4GlR4LLPb90ClghrBpvBVCLsHq8JUApgot4awAtgpv4FgA5BFfxrQCmENzFi0jTJ0SGm4cTrrm7tGuNSI/I8CkxAhCAAAQgAAEIQAACEIAABCCAcvwBUcLdmiU98DMAAAAASUVORK5CYII=",
    ["check@3.5"] = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAABoElEQVR42u3aL1LDQBSA8a8MBs0ZcNyAC6BSyykQXa6B6Smoy6AQWG6A4wxocFtTgSDZ/8l727czVZkk/X5Nk0myG+895zwuOPNhAAZgAAZgAAZgAAZwtuOys54BuAeugS/gBficXcN738vn4P8fu7n1Np3cDI3Admb5Fnjt9RwQigd4nFqg/QiIiQf4Ba56OwJi47u8DKbGf/QEkPPL73sByIl/mroCaAPIjX/u4RzQJF4LQLN4DQBN46UDNI+XDLBIvFSAxeJjnwfcAg/ADfANvM1dVzXFxzwP2E3cYx8a3M+PPn240v3OLRwCOx+1x4cA3iO+xKg5PgTwE/llRq3xtQByEVaPr/EXyEUQEV96EsxFEBMfAuC045oIouJjAGoiiIuPBaiBIDI+BaAEQWx8KkAugtj4HIDWCG7pd4q5K7oe4ksAaiO4td4ql27AaY6vAVCK4NaeV1BrQ05jfE2AVAQnZWZJ7Q06TfEtAEIITtrcolYzRIbTtJS7P+/n9w2fJmePXiZJ2URJAzAAAzAAAzAAAzAAAzAAAzCAlHEEMiVUjXrExW8AAAAASUVORK5CYII=",
    ["chevron-down"] = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAABNUlEQVR42u3awa3CMBCE4eGJwlLFvhPVcYIq6Gy55IAEUWATjy3lXykSQhB7PrDjGE6ZqSPXnw5eAAAAAAAAAAAAAAAAAAAAAAAAAAAAAHCwOm947yTpMj++SnqY+75P+5lZOaZ8ryieq3LEh/anyrmqQ+Dy4bmbpDB88jG39U2f7HNAa4Sl8PXacQi0Hg6x0mZpCLTsUBjDl9satmOuNjR4B5sDj/wVtQwxDTpObfOLe6aOwSZXqcPlKkYJ3wqgGiQ6rC3kXq8vBeoSPjM33Q2u1f1leby0bNbKayTp/+Vcu9fJ8B+hLev3puFdGyL3Ochw4Z07Qr8iWMK7t8S+RbCF77EnuIZgDd9rU3QJwR7edRUYdVO1OwC/CwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAPZ6Aj1HAOgYWhAJAAAAAElFTkSuQmCC",
    ["chevron-down@2.3"] = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAABS0lEQVR42u3ZQW6DMBSE4UlW7rmy7TnhAl2Wc5Xd68aVoqStsLHHlvI/yatI2PMBBl4uEaFXrqtevAAAAAAAAAAAAAAAAAAAAAAAAAAAAACgrFIeo+r0/NcTEy+SvvJYzBDt5o+ImrHEc31GRKo8XslIea7HWmqOd6loi6es/lttkt4l7R3P/Iek2x+/v5XO3XoTvOUFpgHhbXvALmk1IxwJv1ZdeY3vwx57Qte5pl2Ya46Zz47lKtOkl6jtFuv9bK5ZsHN/keMFpWTh1vCtAc4GsIfvAVAbZEj4XgClgYaFr/0WaPn2tt29PWrE90VPgBbv770/rrp3hPYcYJsxvKslVoNgCe/sCZYg2MK7m6JHEKzhR3SF/0Owhx/VFv9BWB+aGfbwjsfgkcekRgSfBYB/hgAAAAAAAAAAAAAAAAAAAAAAAAAAAADAW9/wyWH5eh+3MgAAAABJRU5ErkJggg==",
    ["crosshair"] = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAAD/UlEQVR42u1bMUhcQRB9P0TEQkWQcFjI9dqIyKUQNBqr6wJJiqBFqgQUQrAXr1LwJJ2VzUkKTWsqE2LAIqJoY9BSrwghBsSkEE0xKZyD45zZ/+92/z+/9xe2+bs7O/t2dv7M7KxHRGjkcg8NXu7XYc40gC4AHQBa+NsFgDMAPwAc3yUAUgDGAAwCGADQC6DJZ8w/AAcAdgBsAdgA8DMsBr0QdEAzgAkAzwGMOqL5GcAqgAKAy9sKQArAGwCvAbSFtGF/ACwBeOdMKojIRZ0hoiuKrlzxnNa82xLIEtEh1a8cMg91AWCuCkZPiKhARFNENEJEa0KfNW6b4r4nVdCfixKAdiJaD8DUKRHliSgj0NAAqOyXYRqnAeZbZ95CBSBNRHsBdnuKiDwDnaAAlKrHNP2kYo95DAWAdIDznvNZeK0AlAORC6AX0q4BaPfZ+V1F1F0DUH40dn0kIdBxCOoLvAfQp7StsJW3HaEFu81zrijtfcyzE2doDkBWaVtkq68eLiXx3ItKe5Z5tzKEsgYxy1v8Qm2PQGXNG/jM2ugATekVLA2oZYHmsiXNgkEp1gTAjEHheZbMDgt0hy1pegbFqJrNmjOUAlBUXNeHjhTeMIDxMkW66YBmBsA3xcXuFh2oKs3cnCPnKcyaq8ZcliSgGcAvwaUtcjTntgcRPY4qdQuu9IPKeIL0G5xQ/PmFGCy+9HtcEL638dp8AyKfhEjOb0YvLiFkj6W4U4gsPTZJQEoJYxVitPiSFBSE76O8RhWAMYXgWgwj3hrPYyYABoUBxYjtfJf+QlH4PmgCYEAY8DXG9x4S7wMmAHqFATsxBkDivVcDIK1Yft9jDIDEexOv9cbNUJdC5BVXrfx1aMrWYkq31jC2q3QFVw5Ah9L5aQCCLwE8ihCEYQBfLMZ3SEegxZKp8Qh333auluR6XADgwpLWSoR82851ISnBM6XzBx9i9VCCm6xzgihBSYedSfGAtOJHj8QgBqDVEWVNaSksfsyRk8rSE+Mj3qNEh441JXjgZzrGrEi8H5hMYcl0HIoxAEN+5nElAFvCgG5cBxvjVjJCWOzGGisB2FCIPYshABrPG0lIzCcouip86wQwGaPdnxQWL64tCYsLBC5xnYomKcPZGOz+rKL8lqQcw+RqrNEvRxv+etwvHjBtCEjkLUS1NeC3oCVvCJJM26TIfAQwr7S9tQTBVckzL1KZ5zXANlfYlBhZqEEnuEiR8QxiX0qcdJYl9gLAvuE47ETsL2R4Tk3s95lnZ09mzgE8AXCktPfz7yfHhkiYRk6O5+pX+hwxr+cIIV2+oVNlk2TpJF0+eTBx957MNPyjKZcANPyzueThJGL4dLYeACB5PX6Lyn9tq4Vqlik24gAAAABJRU5ErkJggg==",
    ["download"] = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAACDUlEQVR42u2bv07DMBCHv1aMsDF1KmuZyxxGmNuUhUfgDXgbFhoxVqx0hhmExFBmxNi1CosHBHZyJXbs0DupauXIvvt98Z+cnfbKsmSXrc+OmwJQADtuexF9Z8Cl+X0DLGME0Yu0CmTAw4+y0xgQYg2BS2HZvwVwICzTSVABKAAFoAAUgAJQAApAASgABaAAFIACSBPAAFgAG+AVmASMd2J8bIzPQeMWy7Js+lmUvy2vqVNY6hQ1dXJLnUXT+H30gDNL2RzIPd753LQp8d36EHhzlPuC4BJf5btVANcV15pCqBJf57s1AHfALACEOvEz4zuJZbDwDEEivkjtOcAXhNbEg/+jseKbWBeEZMSHehKU9IS/XPMuHsKeDeaCOy61IOJD5wJ1PSG6+DaSoaYQgoqvmwQz/JzfF8IJ0Ld4WfyOJCGzJB5Zw8TDlsy4LG/oSxx/v8Xze+lw8NHtxfH3Wz6/r4Pga8yL44+xI+SCEHzCS+klqQL4SOElqZhviS1jidZNUQWgABSAAlAACqASwNpSNuyQrqFQkxPAi6VsDFx1QPyViVWiybklNgKeHQ6egPeE7/zYce3YBqFqT/DW05ZWCjYHLrbdFD0CHoHDjov/BE6A1barwAqYmga6LH7qEi9ZBpeG3ryj3f6kLuPc5lxgBJyb7/1ERa/NRHfvmvVT+dOUPgkqAAWgAJKwL88EE7tnCLFiAAAAAElFTkSuQmCC",
    ["eye"] = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAAC8klEQVR42u2bsWvTQRTHP1UnpZ0cmsEMoVhEAkUQ4pKhQbtJkIAuWnDNpoWM/Q/s1KngYIZoUbCdJBnqphCQQglSIR3SwQ6uOvpcTgghd7+7X36/pPp7D275ce9777539+7du/vNiQhZlgtkXJQAJUAJUAKUACVACciuXJpBm3ngGnAFuGy+/QJ+AqfA4H8i4DpwF7gN3AJuesy630AP+AJ0gQ7wLS0D51I4CywDj4CHwI2EML8Cb4DXwPF5JeAeUAfupzyr9oFtoJ0ImohMWsoi0pHpS8e0PZH9kygviMiOzF52jC2x+hF3CdSAF8ab+0gP+GQc27Hx9D+M98fsBlfNDrFsHOYd4zR95BR4BrydxhLY9ByZrog8F5GlCWbZksHoera5mfYSaHoY8U5EVhPwLaNl1WBHSTMNAi6KyF5Ewx9FpJJCx0dLxbTlkj1jc2IERHV+YwodHy0bHiQk4gRfAY8dAcpT4HOA28mZmGEFWDTfzoBDs7d/D8AqAS8dAVcTeDKJE3Q5vA8iMh8wYisi0vJYwy1T1xd33tgSyzG6gGsO0N3A6dqIsb83AtvYdWDVQglYEJGBY+RDDNuaIMjZCmzLNhMGtmDJBmSL8HqB076RQKTXCFwOPUfE6EVA2WFMKXDNu6QvIu9N6UfUDfEJJQdO2YeAdkJbXcvR8eqY+lUHEa2Etsh2FAFrFsWDQANyjs7nHXp5Bwm5QBsOLDhrLgJsAU9ohLduwal66FYtuusxIsbIAGlYoeCI7UnA8/cD9PsJ7Ag4zg6Fv3WG83NFS6y0HeO4vDjm21GA/pEnZpTYbC9qWnwMAbYRqsfAPXOx7iFFT8woqUfNsGECTkzCcVQeAJXAhg/HfCsAVQ/dqqnrg+mSirF9XFL1xHYYyvw2mPlASENhPQzpcVgTIplKiWlSNOtpcb0Y0auxjF+O6vV41h9IZP6JTOYfSekzuZT/GcrkQ8l/6qnsLAjQ1+JKgBKgBCgBSoASoAQoAedB/gBSzyKhzmldxwAAAABJRU5ErkJggg==",
    ["folder"] = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAACP0lEQVR42u3aO2hUQRTG8V+MKAHFSlELIRaSQrAxopWKIEoqkQRB0EYQ0cJaBS3UytbC0kLEBwTEwkpBIlFTKRZWGgTfZSBpEscit5BwZ7OY3Ozd3fPBFLszO4//zpxzZjg9KSXdrFW6XAEgAHS5Vi9Svx7HsAcb0dNkv3P4ilcYrTWBlFKuXE0pTael60tK6UyDcVpaekrc4Co8wdAys76NC+1gA+5XsHg4j+t1A7BwB5zC3YrHPITndQXwFoMl7b5hHH+a7HctjmBNSd177KqjEezPGLHHKaXe/zAw21JK7zJ93qqLEfz3w9HMZAeWMMCBBt7hRN28wDAelh2TJW6yG7iUqXuJn1VsbPwujvQoppo5AsOZf2o5SL9JrdN0EdOUzm2lQuGLLTRzfbiGp2Vuf6UAjGOkxfZ+qIhxWnYZeoTdeNZCCCNFrFMaB1RlBMs0iMPYUWzRKiLcfdhaUjdRXO6aug1WpYmiVKlePMDxEvj9+Nzp7wFzuJKpG+iWB5GPme/XxYtQAAgAASAABIAAEAACQAAIAAEgAASAABAAAkAACAABIAAEgAAQAAJANwOYzbTZ0Mbry819tgzAZKbxuTYGkJv7ZC5P8Ds2l/zgDl5oPk+wDjv7IM6W1P3AlhyARhldnaKbuJwD0IcP2N6hi/+EnZjJeYEZnNYor659NVWsbWYxNziG/eYzuzpF48WaxiySLL1QJ80nT+3FpooSplSUKfoLr81np93TZLZ4RIIBIAAEgAAQAAJA9+gv8KSw34l/TlAAAAAASUVORK5CYII=",
    ["folder-open"] = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAADW0lEQVR42u2aS0hVQRiAP7XoYRFkL4tAXYgR1cIebrK7SZI2FdnGHtTCbJO2MCSoVhYZQrSxdkXQQ4qiTUiL1EJJjEDCRVBKVoL0gCJbVE6LMwuR+b3Hex537j3nh1ncmXPn8c3MP///z+QopYiy5BJxiQHEACIuc5KULwb2AluB5UCOy3r/AaNAL/DIagJKKSmdV0pNKO8yrJQ6OkM7aU05hmMwF3gM7PaZ9RXgVCbogDsBDB6gEThnG4DpK+AwcDPgNiuB57YC6Ae2GL77DPQBky7rnadXUZ6hbEBoI+1KsFhQYveVUnkpKJgSpdSQUOdFW5Tg1B/VQmfLPDRQNcPpsN+2U6AG6DBtE4+LrBVoEsq6gXGP9f8BRoAeoNPLFqgRZsoP0q9VODKolNozm76FZQo3hNTOBuAhcMY2X6AHqA1Rt7cAdbY5Q7eBbcDTkNprA5Z5dYb8ln6gSoPYCZQC8z3WuQioFvLrgAs2KMGg02al1HdD3/tsUYJBywBwyZC/PkoBkXdCPCOOCMUA0gBgH3AP+Kg9SBVC6hD6cjBMACXaHn8AHADW+OBLeJVb2pUvDxrAOqBLn/O2SYV2vLYHCeAGsNbi7Z6vo135QQBoxAmd2y7FwFkpJJZqPCAP5w6gUNh/T4C/aVDuCaDeUDYOrPTTFG4W/tdmgYl8WuhbuV+mcL4Q7ZlI6oSEI+1CfpFfOqAJWGrIvwx8tVgXKD8AFAiz/00DsEEqhfwPfgBoAhYKs//LEgAJQ94P7T16ArBamP0xi2YfYAfmSLRnO+Ck8N9WnKtxG6QA8w1Ulx8Aig15wzg3wDbPvm8r4Jmw97EcwBfgFT4ERa/ps7R+yu92ywAkki1/r1HhZp1slEJgY7Lln80RoYSQ3xUVAKb9/wl4E2UA3VEJihYBZW6Wf7YCcHX+ZzMAkwJ8D7yN8groxkVYXApbLcmgwZcKZrorACPCNycyCMBxt+c/wjvBMWCV4bvr2v6ftHTgc4FdwCFD2SCwyS2AFmbxviZDpAG46hbAAm0tlWTJ4F/i3Arh9m7wN3AE+JkFgx8FjpHC7fALfZT0ZfDgO7U9MMQsH0tPl1qcG6MKYIUFN72STOI86O4F7uK8FSSV1+LEDyRiADGAGEAMIAYQA4iM/AdUfZG3pewWPAAAAABJRU5ErkJggg==",
    ["globe"] = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAAEcUlEQVR42u1bTWhTQRD+nlhKQYwBkVCwBK+2UAsloAWhWjx4UfDn5lkhLT16kaIieLDorTeFnKo5FXoy8SDUgyhRMKU3qSmVgIcaKRbrYTx0A+F1ZnfeTxI1b+Bdlv1mZr+d3bezPx4RoZflAHpcDnbBZhbAIIA0gAFTtgNgC8BXAOv/EwEZAFMAJgCMAxgG0OfA/AZQBfAOwAqAEoB6uxz02jAH9AO4AeA6gHMx6XwF4DmAAoBffysBGQCzAG4BONymDvsBYAHAk9iigoji+OaIaJc6J7vGZmTfoyq4SERr1D1ZMz50hYCHARz9QkT1APXrBqOVh50kIEVEywqnvhHRPBHliOipUKdqPk6eGuy80eWSZeNbWwnIElFF0dvTROQZzGVL3dPmk+Sy0eEZna6oqBgf20JAVjHe77U0vPl9EupOt9SZFup88unyjA3XvJCNm4CUo+ffm3D14/JC/ZdM3ZdC3TxTN2ds2iIhFScBtjFfYHodRHSQiDYFzChTf1Sou2l0gYmGgmNOiIUA22w/b8HNCJjHFsxjATNjwcxH+Tto/vNhGg8iWmUwP4nomAVzzNTxy6rDlo2Ei1EIWLOEvQ13RcA9UETcAwF7xYErWCbFUATMWSY8z+FMUcAOKQgYErBFB86zTIxzQQnIWNb2OYcjaQH3LMAv95mgI+3A5Sy5Q4bDSDtCs0Lefh/AW0d+dVUoXwyQoy0G1N2Ut8ZHv/SZNqmywX4iaggrPE/Re1z410IsuWshhkFzKHArxoZpmzMCbgj5/CMAms0DbhNkKUSmvqTUva9Pja9+OWza5oyAspDYaHr/jDAGL4WIgEuCrjPKKOASqLIrAjICywVl748J5eUQEVAOaMMfBQUhgjK2bfEpQeELpdOnmLIKgO0QBGwbrMZGEJ+nbARMMICaYuZvyihT9jHCjt1HpQ3pj1BjyidsBIwzgNcBHD7RAQJOBMBzvo/bCBhmAO+Uxo4ASAkRFFY4bMrY0gjn+7BEQFZY/KwqjR0XyjciELAR0JbG9z7T1n0nQ4OCkpvmCyu323A+cCcifrB5BNdKQDrk8hMhl8bd1JnmhsBADx0KDyTH4wwBOz3U7h1uEtwSKhcjjs1iG8Z7VJ+2uGQoKyQfk8rkZUTAj0U4fhsTdI4o8ZMCPsslQ+vmcoJfTnbon92OtcVJ4QLGujQJVl1LR4t8B9BgyociEMBhG8aWRjjfq7alMLd0PBvA4c8RkhdtcvU5AP6sa3nsJ2BF6IVcB7K3uLPLnBBBKzYCSoKya0qjH4QNjEMhGn9I2Pz4oMRLPpdsBNSxdyEJzD6hpzBaEcrPhyDgfEAbreKx+397bau7Lko+Z8qOAsgrDL8R1hNhboudE/7fbxTYvPHZ3bZkW3y//MLeVTRuMryrYL8k/M8vBOj9C8IaoKTA3hUmvwX2jmGvH40lh6PJ8XhyQSK5IpNckkquySUXJZOrssll6eS6fPJgojefzPT8o6k4CUCvP5tLHk7iH3w62w0Cktfjf5P8AfGBQN2Z17+XAAAAAElFTkSuQmCC",
    ["layers"] = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAAFh0lEQVR42u2bf2iWVRTHvyun/SGtRZDbtPJX0h/pJrHKKCpngf2yMqYzUGmZi2wWVFRUkP0YFWlWWiYoWVRQzopQDANLDZSUhNJlFM7KIjcXRGoln/7wDl4enud973l+vO877MCF8e557j33PPd+7/mec24FoJNZTtFJLoNKOPZESee6v/dL2nkyGGCEpLslzZV0duB/v0laJWmZpANF0wgoRpsIrMRf3nDvZK5b1gNcC6wjvqxzfQw4A9wObCU92QrMykLXihSPwSGS2tweH5vRjt3nMGK5pGPlggHDgaeBw4Yv+i2wAKhybYH7zVcOuzHrSrkFGoAVxqW8GZiRp88Z7hmLrADqi2mAKUCnUckPgMmGMSa7dyzS6XTLzAAtwBajUq8B4xOssvGuD4t84XRNxQCVQDvQZVDgELAIqEkRrWtcnz0GPfY63SvjGKAGeAroNQ54LzAow3O70o2x16BXT74PEjZIK/C3ccnNLJJHmdtmurF95R9gfiEDTDd0uBZoKsHEw0B5rUHvWfkM8I1HB68DE8pg4sFW73QrJD9EGeCiPC/1OkyoK8OJB1udc5Ly4deVYQa4JeLhdmDwAJh4sA0GFgLHQ+Y0u/+53IhQX4S3vETSakmXD6BAT4OkVyUtjoh6/RHGBSqBPwvsn0+Bm8v4q/vS77OiQPAJTyTdBcwro4lb6PeLhfyA1YYj5SfgEaC6BJMeAtwHfGc8ur08wTnADkPHx4DFwNgiTHw48IyRfu8B7onDBW4A1hvJyBpgUgYTb3CxQot8XoB+e7PBS4A3jYNvAG4sUVzRm35blRnjQOSIQZmvgDuKFFc00++4X6UKeBg4YFBuP/AQcHrKwHYIeDIu/U5jb7YCOw0K/wW8AIxKAdgWJKXfwR+qgQ7gvTDqWKBNAzYal+x64JO0gS2kzXdz6gge2cEHg0dfRwyrXga8TfpijSv2t45APzuiDDA1ZNC+BMtrHPCSMbiSRVyxL6TPqWFkqDKENFRJ2iRpegxC0iWpXdIwSY9JOmh4t0fSIkm1kuZL2h1j/GmSNro5BGVwGBkaVeBL7AbaEgLmXcDXGQPbPMdV8snoqNRYp7NcPvnVpaaWSToUk642SbpK0nmSKlx9wGZJG2L2V+1Scm2S6go8+5Gkm6JSY6OBbs+9+S/wMnBBCVng+cASx0V85OcgXwnrdHQM1/Nd4IoiTjzOSfOxM5i3I9RopMYAm4BbM5x4HF9jDXBpEk9wJPCcR7QobcC0AluuHHGcZUyarvBQ4AHgR4MiB4HHc0NQhlYNPOqCLr7S7ThKVdZcYA6w3aCYBTCtwNbPOFtLQYaui+HLRwFmHGBLHHMIK5FplHSOpG2SfvE8hxvdOTzbcHZ/JukdSUhqljTF8O5bzg/50vP5WkmTJHVL2p6vRGZpjnWPu1yhxaIjgeeNgJk6sIXkO3OTI0ujtkBjRMo7ztIaCjxoBMzUgC3QwlLpjWEGiMoML0yYGptrBMzEwObaqY5XhMl03xWQmxxNWpV1vSdgJgW2YS5E9nueMS6OOgX2kHFVlhv8FTfWUXfc7QWW5fPYPNqFwHLPSpbIY/A2bFVZ15RBWuxq4H2D3s2F/IA7jU7IlqzKWAu0Zmw1hcd9SmSSVGV1pQCYvsBmqSrtA551kedYZXLWqqzetMpYjcAWlH3A/cBpabnC1qqsNADTF9hyZZvLKmXGBZqMVVlxylitwAbwYZy7BUmW5QT8qrKCgNmSIrDBiZsoE0t5YaKWExVkVsBsB84EzkgAbCPK6cJEZU5kdlxGxU/f50Skj5bzpamWGICZGrCV06WpOICZGNjKyQBxAXNlsa7NpYkBvpGZ/ouTtSEZp9XFvjhZbAPkSn3O1dluSbtKoUQpDfD/7fFykP8AL1BKgsEcxQ8AAAAASUVORK5CYII=",
    ["pin"] = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAADGElEQVR42u2aT0hUQRjAf0oQQglC0W1REMnCS2UKezFWEiyEDv2DCooOBXkWT0JXr10EIagg/1AH3RSDwEt0qI4tnrI6CCGkUCEe9OvQBLK8t85782bmxc4Hw+Iw+/357cw3M5/TICLUszRS53IgY31twHHgkCV/fwErwGreANwCHgDdjn6498Aj4ImpogbDHNAIPAeueJrBM8B1YNcXgDJwwfMyfgVc9JEEx3IQPMqHMdcz4DDwHWjKSTLfAo4BP13NgEsxwb8AOoEGS61T2aiWJuWTsyVwNqJvDbiqtilbsqJsrGn6ZA3A0Yi+d8COg+m+o2zp+GQNwO+IvoLDNV/Q9MkagEpEXzcw7CD44ZgDV8XlLnAC+FTjlLYKfAHmgLeGAReBIaBVHbXjTpsnU0EQkbRtSvRkwsDGhKaNqbQ2TAC0ici6RQi6wa8rX5wDQET6EkAoJtBbTBB8n0kMpvWAZbX/TmuMHUqgV2fstLK97Ps6vApcAx4CgypBFoBS1bjWBDqjxr4BvqlEt5A269ssiFT2ODUTteMk2Z0i+n4Ad0JJLAAIAAKAACAACAACgAAg5wBMKzbOKk42ANwHegwrNlFje5TubMXwOry39YvIYo2ra1cCXV019CwqW5n4nYWScyJS3ufePptC7+w+OsvKtjcARRGZ0yhabIhIewr97eq7+8lcwmJLJgBGNSs2m4bTtV/p0JFRVwBGNB16KSIdGSyxDqVLR0ZsA+jVcGLetE5Xo/44r2G/1yaAWolpQURKFgKvbiVlK5OEm8Rwc4zBryIy4CDw6jagbEdJs42q8KmY/nvAkodT7JKyncRXo5PgkRqO+JKlhL4aAYir6u56BLCb0FcrZfHL1MlDyU3in6rlTTZt/Hu8CdgADub8R90GWvj7cCrTHLAFjP8Hs3pcN/i0DySeAjdyGvwz4CYOXojcBW4Dp3OwJLaBj8BjYBLHT2UxeONbvXvM4uHNcSiKBgABQAAQAAQAAUAAEAAEAG7ls2afdfF1F2gBXgNn1N8fgPOq3lAXAP7JoPpc8OWAbwAhCfqWP502fK5J7VmbAAAAAElFTkSuQmCC",
    ["power"] = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAAEFElEQVR42u2bW4hVVRjHfyNlSJdJmSLywQyLHmbsQnSRhMZCyOghKyOioiQ0e9EiJKzMkKCb9lJKYlIJkgRiMQRFMlCKlqSllhNe8kJWg2R2gRnFfw+zHw70fXv22meds/dh9h82zPw3Z63v++211llrr3XaJDGSNYoRrqIBzEiuwnRWQfWOBT4Drk/+3w5MB/4YKS1gYU3yJH8vHEld4PKMXjUIVgAqABWACkAFoAJQAagADDOdH9NsAM8DvwDHgCUFJv8aMAD8C6zJVYKk0Gux/q85gWWsN8pYH1jGI0YZ74XmE9oC5gEvGv7tBTz9KYb3MLCsUV1gKvCWc+9IAQD6HH8BMLsRAN52/H3A6wUAWJa8U7C0ArgiJoBXgU7DPw7clwyIRegeYJvhnw28EQtAF/CMc+8xYGeB3wJ/A48CJ417dwH3xwCwyPGXAh+XYB7wI/BkYOyZAUx2KO5I5gJl0VpgndN6H6gHwFzHf7mEM8Kljv9EPQAseluAj0oI4AdglfP13ZkHwL3AhYa/ssTrghWOPysPAGt294/T18qiHcDWkJlqGoBphrcROF3y1eFGw7sZGBcCoMOZSW1qgeXxF45/TQiALsff1gIAvgEGDf/qEACXGd4gsLtFXpLsMrwJIQAuNbxjEQP8K6OXV0cNb3wIgAsMrz9igB9k9PLquOGdT8D2+GjDOxUxwF6gG3ioJvneiOUPGN45IQBOO0tMIkPobdAYkPkBel3gT8Nrp3VkNfeTIQD6s46iJdVEw/stBMB+p1lNahEAVxregRAAPzn+jS2QfKfTXfeGADgMHDL87hYAcJvjfx26GNpseHe2AADr2N333jwmDUCP4V0CzCx5359u+J/mWQ73AGcMf3aJATzu+J+Qc29wjWx159hTbPR1saRBI9bt9ewNvu/4i0v49F9yZqvvUufucI/TCuaX6OnPcGL8ebjPZil8mnzdUILkx0na58Q3LwYAJK1yKuhL+l6RALwWujnL57NW0iHpaEpF7QUlvzaldU6JCQBJd6dUtlXSxCYm3ibpw5R4ns1aVmjFz6VUekjSHU1IvkvSlpQ4go7J5AngHaXrFUmjGpT8fEkDKXV/Hlpm3kBWDwNhv6S5EROfmXSzNPVKGtMsAEharuF1RNISSZNzlD8heeLfZahng6TRefJoq/Nnc0+T/XxQH/AVQydK9gK/AyeSe+cBFyW7UZ0M7ehel7Hc5cBTuTOI0DynStqp5utXSQ/WG3/MAeoFSWealPxKSWNjxB17lB4v6U1nVRZD6yRdGzPmescAT+0MnSCbBdxE/Sc/NgCrgYOxA20UgFpNAm4FbmFoi/oqb5em5uXlHuDL5Pq2kcE1AwDOq7UO4Nyanef+5N39qWYGUhQAqh9MlET/ASl98K50YrUKAAAAAElFTkSuQmCC",
    ["refresh"] = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAAEu0lEQVR42u2bb2hXVRjHP4uI0jXJqchPWguWRfYieyEUBBs0m+CbSgoqy0bIYuSbst4UTXrTP4IQyf6YExF04XpjpFP4DQa9CNRetAiSTY1ENC3ntiJo317c84P145z773fP3db9PXDYeH73nnOe7z33e57nOc9tkESR5QYKLnUA6gAUXG7McawVwFqgDWgBlgKLzG/TwO/AeeAscAq4UON47cBm8/9+YNh2UYPnXaAL2ACsB+5JeO8vwHHgBHAY+Duh8eUqXYcVBElZt+WS+iSNKzuZlrRX0oMx57DH0sce27VZckAj8C5wEXgLaM2w71uALcC3wFHzhMPk1pi6zADoBsaB13Ig1kfN8j4ArJprEmwEPgeeSnDPJHDOkNwU0AAsBlYacmyK2c/TwEbgVeCzuQBgHbAXuDfGtYOG0EaA0YhrV5u+O42BS0OubQI+Be4HelNZkZLoOiVNRBDXmKRXJDXXSKqbJA3FIMpjkpaYewYsvw/Y+k9rfJhMStruYXfpkHQiYuyTkko+AVgX8eQHJbV6MH522yrpWsgcTvkCoFHSaMjAfZ4Nn93aJJUjQMgcgIMhA/bkaPzs1p/AmRqoxRHqDtnqXgJ2z1EsswXY6dsPqHh4NtmRk/El4CHjM1TLiPn7si8A3gSWWfRfAX05GL8JOOTLw4yKBpcb37568CngPhO6+pafgLsz6OdL4MmksUCv45odORkPcFdG/ShNMPS8RTcOvJ8j0X2TUT/lpAB0OULaXTkz/Vbga2Am5f3XDInvTsoBHwHbLPplwJUiJEXXO6K6/43xYQCscOTwjhclLb7WoR8pCgBtjkzOKAU5F2ix6M4tMNvaiXEu4ALAloa6sMCML1cFc9ZzAdcrsMiim1pAAGyOqXMC8JdFd3UBAWBbwTcnAWB/TN18lcUW3XQSDhg270wkicxTKcVdwWH5gOEFZvRsucOiO1+U+oA1BFmsajlTFAAeduhPFwWATuxZpUtFAKAZeNyiH0oTDr8D/EGQSkra/gGOONgYz2lyEmWVHAcOPRlVdhzJ+aBkzDKH8bB7XCugI6MnsiHHp78duNOi35cmHG7IaFI/52R8K0FZTrXMEJHD9EmCM8AbOQHwocP9/QC47KtCZGdIhkgEBU15hNB9wGMW/W/A2z5LZCpncdvmcNvrcSx9gNcJslikKZEZSMD0/XN0NB62Ux2M208SDjiN+/SojD2P6HPZf+z47UfgRTwUS58JAaEdOElwiuOb7QdDlv114IVYSz/lLrCRoJAZR8naJwS1vR342ed/cBBeRZ4AviODMrmwIqMlpiQtSoZMiVst73mzKbUbixhrwlSvJR4jDQCVtismSV6RtE/Ss5JWx5jUGkNwh2P2P2qq11KBXMs22At8b5yNpogE5XOmAUyY7MxFgkyzjBNTMpmcxgRzOGQIbzK1FTWsgEpbJemA8pXLkrqz2E6zcIV/BZ4xxHfM8y4wA7xngp4v8Hg2eD2mrjqJ2kVQzdUP/Jmh4WcJynJWxvbwqK1Iqj32JyduuclsS4+YNNXtJC+OGjLJjKO+llRYhUg72Z4LlIAHjDPTAtzGfz+aumrIseJwXcrDpfT90RT17wbrANQBqAMwn+VfBp8IAZJJaFsAAAAASUVORK5CYII=",
    ["save"] = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAACdklEQVR42u2bMWsUQRSAvxwpbYwpJNVdYZM0ChqQs7BIJYJYXMxfMHCCIPgTxCZFhOhPyN0VIkgqQYukMRDTJI1FUgWLnCDE1mfhFEFm9mZvZ3Zn796D4dhldmbet2/eezM3OyMiTLM0mHJRAApgymU2R91F4IH5vVLyOIfAIfAB+BG0ZREZVVoisi3pyIaINDzG7VVmRoTB+8AAmE/Mcr8Cj4Gzog1lAWiZjuYTnb7fgIdFIWQ5wVcJKw9wC/gILMSwgEXgyPHMPnB66bpjqTMIrOxN4EYUS3A4hxcOB9S11LVJJ5STulQ2MxzjgYgsjNNuIyPk2d78mwpN/llG/2NPBxcAW5w/TWDeB4dQx0wwKIS6psLBINR5LRAEQt0XQ4UhzEYcXCdQO7+BnREQALoOCO+Bu8CfPHlA3xJr+466wxIWQPsicrVAnrCRNw/II59KMPXbwMsC0+E5cD2WD9gsab63CvqER7EA7AHrJQD4nMMxfnesJ6JFgbfAPaAP/Ays+C/gNfAuxzOHlnvXYkeBPVPQTVEFoAAUgAJQAApg6gC0gR7//saSSGVo+minBuApsAusAnMRX9ic6WPX9JkEgDawVYH1boWwhEagXZkqd4QqB7BSIYCVMs8HZM3L/2U1ksJ9j75LB+CSQaJ7jJoHKAAFoAAUgAJQAApAASgABaAAnAAuLPeaNdKr6amTE8Cx5d4d7KcwUpOuGauPTrU5KuvbV9OhPMCSDULWafFt4MmETPUesDZpx+V95RxYBk7yRoETY3LnNVe+41LeJwx+MfR6NTX7ZaMD43wxktJHU75yYRzdjsvrFwGgmaACUAAKYOLkL39cJvvMhr+WAAAAAElFTkSuQmCC",
    ["settings"] = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAAE/ElEQVR42u2bT2jdRRDHP0lqqNQkQntoaO2h1r9QebFUPb5a6hNzeaIHNWAE03qQHKwtOYhFsIdaML32oNBa2lpFG7GBmotCMZhETbDQP6TpJS0JmFBsFEpIOx4cIfzY3d/u7/fey/slb+BROjv7ndn5bXZnZnfrRISVTPWscFq1RHofAp4EmvX/t4FLwGTFLRGRSv5eFZELYqcLKlMxm+oquAZ8BrztKfs50FUJoyrlgJPAG4F9TgEdy2ER7E4weLRP93KYAZPAxoR9b+iCmdkZ8JJl8ANAG1CnvzblRWmjYmTWAc8YePP6tz22iDemvHlPjMw4YJ2B9wswY+DPaJsPRmYcsNoyA2w074mxpJFgE7ABWACuA/cscs1Au4F/04FtamtXrNuOj7hZx3ITmCvXDOgGhtWQy8C4frFzQDEimwfOA+sNOD87dJja1itWPsIvqu55teWy2jYcsn36bINtGsU9HSP3IzAEPAK8YpH5Rwf0t6X9AWAaWGNp/0YH+yywI8ae3zWaHE2TC7SJyKyUjvZ7xOf7S6hvVsdg1RdnzEgJjTkRkKScKKHekaQO2FdCI3oTZGq9JdS/L9QBjSJyywJ2WES2icgOETkTo/gnEcmnSFfziuGiM2rLNrXNRLd0TN7p8JvAcQO/F3g/wtuuK/J2YK1uQ38A/cAPJdquC7odPqXb8CwwAvTpv4vpU2CvAaMT+MJ3ETxq8OKMiDRVuICS5NektkbpqEneFgiZEpjzoUGGhVqBF4DcojhhWvOBAWAqJf6c2trhMSarA0whaUtKw3JAD/BajNyXwCeRZCmUWrxDcMs0OmRZTAoJp2VPgpW7J6GuggXvUMgusMth2IFAg46k2L6OBOo66MDaFRoHDDnA+kVkVZm+fJKZcL+IDDgwhpIEQjtjDPs6xqhcTP8JEenT30SMbC5G19mY/juThsJ7YoDfcvQ97Rh40SBfdDjitENPV4yNe9LkAohIu4hcsYD/ZunT6hj8JoeuTQ4ntFr6jFrkL6ntpHUAIlIvIl9ZFG0xyHdaZIseuoqWvp0G2Uctsqd8F07fgsg94ANL2xOWPT9K1zV0jaM+lfXBfMyC8WE5KkLjwF0Df42lihOliwG6LnpimnTfBSZqx+NlcMDDQIOlzBWlaQNva4CurZ6YJt0NamvJHfCxhX/VwDPF8ZsNxVMTFVXWB/NqoK2J7ge065ZiotEq3gbHReTltNtgXCDUlYFA6N2kDogLhc9mKBQuJHGAKxka0AQkK8nQr6EOcKXDBzOaDhdCHJDlgsjzjmq2twO+NQB8n7JYmXMsjNEFL5dS13e+a5atJtho4P2VMugaA17XknU5i6JYzh7vCymK3jDwXtSafNrK8JSeORwvU3TbYrlWMxnigEHgnQhvLfBRBg5GDgAPeh/Lr5CjsT9FpGElH46+VzseT+iAZX9BonZFJmBadovIcMTDCyJyzpDd5UVk0PJVdjt07Lb0GTQspkXVvRCRHVZbvcaV9Pj5ca0G1zvkmkVkyjCYY44+xwzyU4rlqlhvUZuCj+/rEx4/XwGuOe4IolfW+g38DY4+prZ+xx3B/yvW19SmuWq7KXrHM8x2td3J8lVZ053g5yz3f9dpmw9GZhwwbPnKJyMHHTnlNXpiUHswkaEnM4eXqG/t0VQ1HY118N9TOAKezXVQezi5vB5OUo1PZ5fKAbXX49VC/wLNkuBXDudh9QAAAABJRU5ErkJggg==",
    ["shadow"] = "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",
    ["sliders"] = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAACWUlEQVR42u2bvW4TQRCAP6N0EYrcukGu4AFIilRJg8RPGUPlFvkN3PAApiUNvavELRiJxqmQQHkAUkUEiZZDUcpkKG6RTNgFr3PrvWNmpGvWupmdTzuzu+O5loigWW6hXOoIYAvYAzoaAbwCPgIT4KsDkVRaNcoBW875eTkB7mlZAXc8Y3ctCRqAfABGQAFIhc/nJRLbTW0WzpeAdhHfM5B0cikiHY/NnqSVgc/X0ArYTbzqtjOs9t2YEDhNPJmzDABOYwC8BI4TTWQf+LRi54+dT3/IWuCF78Am8AhYr3AiX5Zw/ukNbV4A09CPa/94eVqDnWpi5wAlAC48Yz80AZh6Eu9rTbdBgDYwBLrATCMAuwwZAANgABoNYM/d+S+BN6yosluXXaBDWcmdh/oWeKJlBWx79D3UFAKtJuYY9Unwb9fhHaAP3E5kO7X+X3IOjIGjmCS4487iqUKjSv1E1ASPFg2BfuLJ9DOs9r7lgAgA48R2xxl8HccehJZJUr0Fc0Dtk+Ay0gMOIwDYOeB/A+BbSleaAHzwOPxOE4BvwDPKtpYrdxN8ruk6bAURA2AADIABSCQD4ICy2amtbRcYUf5fyFy3x6YmAAWwcW3sMRU1bzQhBDY8Y+uWBElfFIXqm6SIbWKKrD1E6w/lgDbwHrjP6trYHlB2py1yy6xMfygEhit0HmdrmEN/CEA3Qzh2c+gPAZhlADDLoj/QLY6IjESkkPRSOFuheSTV34SDkATaZyd2DjAAOgCc4O86VwPgBb9Xmyv93qApRdEOZQvOWdUfW1hVWHsS/AkIfYIHDe6lmwAAAABJRU5ErkJggg==",
    ["trash"] = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAAB6UlEQVR42u2bMW4CMRBFHwjKNKm4AzeIKMgJSJN0FCBRECUn4BjQIaWhI004QVLlBrkDFU2gQ5kUuIp2yXrXZlfwR3IDYjx+tmcGyb9mZlyy1blwa5wI8g3QAmoZf2PAGvgEfqJGZ2axRsvMpma2tfy2dT5aseKsRcoBPeAFuA7kbwMMgVXoQGMA6AFvkQ7sXWgIoQG0gK+AO590EtouP1SyCkwiLh7ne1LVMlgHBinfPQJNVwWyjKb7TZINgsYdMKN2UjL5uIDPcYrPTqi464Hvf5LNC/ice85V6hVIa3L2BXzuPedSKxyyFe4CfeCq4BzLCHHfu5HFvoEF8OHTB3SB9zPb7NskCGlXoH+Gp72vHOABYHGGa134/hdISoJJiee15IX9F1OuJJg20TJmTc7bzCZ89pB1Y5QDBEAABEAABEAABEAABEAABEAABEAABEAABEAABEAABEAABEAABEAABEAABEAABEAAOP4SA04ju8FzbosBIO2N/qhEACPPWAu9Fq8f0f+MzawRUX/0dzSOvCTfulijaIamwFPFr/UMeCaSZCa2JIZTS2p8q8Cag3qrqjb01RPlKYMrDuqtTcV2PpeiLG8fsHJHbQbsSlz4zsXQziunCyGbyyONJcDr0CDS2prU4xduv01nw7X0epptAAAAAElFTkSuQmCC",
    ["user"] = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAADdElEQVR42u2aS0iUURTHfyO5SKZQEsJFWAqRoBBR0AsiKBIydy5s4WNVUIsCIcStES2kFgbusnQjPXYFURCZ2EiWbdIQpEJKRkpRfBCCp4V3EcO9n/PN95y8Bwb0zD3/c+5/vjlz7jk3ISJsZSlgi4slwBKwxWVbBD6PAMeA/UCp0v0CJoF3wPv/kYAi4DrQClRusnYKuA/cAVYCj0xEgn61ikha3Eta2QYaX9Cb7xbv0h1kjIkAC6EHQJNPWA+B5nzKAbey2PxH4Lv6uxw45LC2CfgJtOdDDqh1eJyXRaRdRHZr7Har95Yd7GvzIQekDMG/FZGKLOwr1FqdpOJOQL0h8A8iknSBk1Q2Oqn3M2a/K8GLBv0VYMkFzpKyceMjFjlgXvOJ9XnA69Pgzcf1CagCijX6Rx4wdbbFylfsDkPlBv2IB8wRl74iJWCHQZ/2gJl26StSAv4Y9EkPmEmXviIlYMagr/aAWe3SV6QEfDbo6zxg1rn0FSkBK8CgRn8px69BUtlmyqCffQK/C6EnGl0p0JUDVtc/HaPNfMSmECoyFEMiIp0ucDoNGPPKR6wPQ20Op7mnIlLjYFuj1pikLV8aIi+BMw7vvwDeAN/U/3uBU8A5B5tXwFm/Aw2KgD3A6ywaoNnKFHAamM6XucA0cAEY9wFrXGFNk2eDkQngBDDgAWNAYUzkc1scEWlw6BSZOj8NYcSWCHk8fhI4DxwHDmRMhr4Aw8AzYCisgBL2fgB2OmwJsARg7wf4KYeBo2zM/3cBhR7x1oDfbNwfSAGjcSRgO3ANaFEbD1ImgV7gLrAah0KoWURmJHyZUb4jLYS6MU9wwpJ7wNUoCqFeAprZk9tdhJYwc8DNLDb/SZ331zxurlD1Cw46rGkGfgAdYeQAp/n/qoh0iEhZAAeXMoW96uf9gVwCGTY4HxKRyhBOcJXKl06GgybANP8fE5GdIR2tUb7G/Lg/4LYSbMQ8/18MMektOvz6NAaZA+Y0jPeH+Mlnvvo18cwF9QRUASUa/eMIf/50vkvc3B8o8GH+n4qQgJTX+wMFPoyqZyMkYNbrSN4NAQmDfj1CAtZdxmr7AZYAS4AlIGcCljW6hRjsYSHLWD0T8FzTj+uJAQGZMYyqWANpiJQAN4B9bIy/e2LyJF9mY3z+FbgNzNvRmE2ClgBLgCUgC/kL/j/G0XFRPfcAAAAASUVORK5CYII=",
}

local ASSET_TAG = "ef9de8cc"
local SHADOW_SIZE, SHADOW_PAD = 160, 48

-- images
-- the pngs in 01b_assets go to the workspace folder once and load through getcustomasset.
-- without file access everything falls back to the frame-built shapes below
local Images = {}
do
    local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
    local lookup = {}
    for k = 1, 64 do lookup[B64:byte(k)] = k - 1 end

    local function unbase64(str)
        local out = table.create(math.ceil(#str / 4))
        for k = 1, #str, 4 do
            local a, b, c, d = str:byte(k, k + 3)
            local v = lookup[a] * 262144 + lookup[b] * 4096 + (lookup[c] or 0) * 64 + (lookup[d] or 0)
            local x, y, z = math.floor(v / 65536), math.floor(v / 256) % 256, v % 256
            if d == 61 then
                out[#out + 1] = c == 61 and string.char(x) or string.char(x, y)
            else
                out[#out + 1] = string.char(x, y, z)
            end
        end
        return table.concat(out)
    end

    if canFile and getasset then
        local dir = Library.Folder .. "/assets/" .. ASSET_TAG
        ensureFolder(dir)
        for name, data in pairs(ASSET_PNG) do
            local path = dir .. "/" .. name .. ".png"
            pcall(function()
                if not isfile(path) then writefile(path, unbase64(data)) end
                Images[name] = getasset(path)
            end)
        end
    end
end

local function image(parent, name, props)
    props.Image = Images[name]
    props.BackgroundTransparency = 1
    props.BorderSizePixel = 0
    props.ScaleType = props.ScaleType or Enum.ScaleType.Stretch
    props.Parent = parent
    return new("ImageLabel", props)
end

-- strokes
local function segment(parent, a, b, width, key, z, transparency)
    local d = b - a
    local f = fill(parent, key, {
        BackgroundTransparency = transparency,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromOffset((a.X + b.X) / 2, (a.Y + b.Y) / 2),
        Size = UDim2.fromOffset(d.Magnitude + width, width),
        Rotation = math.deg(math.atan2(d.Y, d.X)),
        ZIndex = z,
    })
    corner(f, FULL)
    return f
end

local function ring(parent, center, radius, width, key, z)
    local size = radius * 2 - width
    local f = frame({
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(center.X, center.Y),
        Size = UDim2.fromOffset(size, size), ZIndex = z, Parent = parent,
    })
    corner(f, FULL)
    return f, stroke(f, key, width)
end

-- svg paths
local function parsePath(src)
    local shapes, cur, start, shape = {}, Vector2.zero, Vector2.zero, nil
    local i, n = 1, #src

    local function skip()
        while i <= n and src:sub(i, i):match("[%s,]") do i += 1 end
        return i <= n
    end

    -- ".5.5" is two numbers, so a second dot ends the first one
    local function number()
        skip()
        local s = i
        if src:sub(i, i):match("[%-%+]") then i += 1 end
        local dot = false
        while i <= n do
            local c = src:sub(i, i)
            if c:match("%d") then
                i += 1
            elseif c == "." and not dot then
                dot = true
                i += 1
            else
                break
            end
        end
        return tonumber(src:sub(s, i - 1)) or 0
    end

    local function flag()
        skip()
        local c = src:sub(i, i)
        i += 1
        return c == "1"
    end

    local function lineTo(p)
        table.insert(shape.points, p)
        cur = p
    end

    local function cubic(c1, c2, e)
        local a = cur
        for k = 1, 8 do
            local t = k / 8
            local u = 1 - t
            lineTo(a * (u * u * u) + c1 * (3 * u * u * t) + c2 * (3 * u * t * t) + e * (t * t * t))
        end
    end

    local function arc(rx, ry, rotation, large, sweep, e)
        local a = cur
        local phi = math.rad(rotation)
        local cp, sp = math.cos(phi), math.sin(phi)
        local dx, dy = (a.X - e.X) / 2, (a.Y - e.Y) / 2
        local x1, y1 = cp * dx + sp * dy, -sp * dx + cp * dy
        rx, ry = math.abs(rx), math.abs(ry)
        local lambda = (x1 * x1) / (rx * rx) + (y1 * y1) / (ry * ry)
        if lambda > 1 then
            rx *= math.sqrt(lambda)
            ry *= math.sqrt(lambda)
        end
        local num = rx * rx * ry * ry - rx * rx * y1 * y1 - ry * ry * x1 * x1
        local den = rx * rx * y1 * y1 + ry * ry * x1 * x1
        local k = math.sqrt(math.max(num / den, 0)) * (large == sweep and -1 or 1)
        local cx1, cy1 = k * rx * y1 / ry, -k * ry * x1 / rx
        local cx = cp * cx1 - sp * cy1 + (a.X + e.X) / 2
        local cy = sp * cx1 + cp * cy1 + (a.Y + e.Y) / 2

        local function angle(ux, uy, vx, vy)
            local d = (ux * vx + uy * vy) / (math.sqrt(ux * ux + uy * uy) * math.sqrt(vx * vx + vy * vy))
            local s = (ux * vy - uy * vx) < 0 and -1 or 1
            return s * math.acos(math.clamp(d, -1, 1))
        end
        local t1 = angle(1, 0, (x1 - cx1) / rx, (y1 - cy1) / ry)
        local dt = angle((x1 - cx1) / rx, (y1 - cy1) / ry, (-x1 - cx1) / rx, (-y1 - cy1) / ry)
        if not sweep and dt > 0 then dt -= 2 * math.pi end
        if sweep and dt < 0 then dt += 2 * math.pi end

        local steps = math.ceil(math.abs(dt) / 0.45)
        for s = 1, steps do
            local t = t1 + dt * s / steps
            lineTo(Vector2.new(
                cx + cp * rx * math.cos(t) - sp * ry * math.sin(t),
                cy + sp * rx * math.cos(t) + cp * ry * math.sin(t)))
        end
        cur = e
    end

    local command
    while skip() do
        local c = src:sub(i, i)
        if c:match("%a") then
            command = c
            i += 1
        elseif command == "M" then
            command = "L"
        elseif command == "m" then
            command = "l"
        end
        local rel = command:match("%l") ~= nil
        local o = rel and cur or Vector2.zero
        local up = command:upper()
        if up == "M" then
            local x, y = number(), number()
            cur = o + Vector2.new(x, y)
            start = cur
            shape = { points = { cur } }
            table.insert(shapes, shape)
        elseif up == "L" then
            local x, y = number(), number()
            lineTo(o + Vector2.new(x, y))
        elseif up == "H" then
            lineTo(Vector2.new(o.X + number(), cur.Y))
        elseif up == "V" then
            lineTo(Vector2.new(cur.X, o.Y + number()))
        elseif up == "C" then
            local c1 = o + Vector2.new(number(), number())
            local c2 = o + Vector2.new(number(), number())
            cubic(c1, c2, o + Vector2.new(number(), number()))
        elseif up == "A" then
            local rx, ry, rot = number(), number(), number()
            local large, sweep = flag(), flag()
            arc(rx, ry, rot, large, sweep, o + Vector2.new(number(), number()))
        elseif up == "Z" then
            shape.closed = true
            cur = start
        elseif up == "O" then
            table.insert(shapes, { circle = Vector2.new(number(), number()), radius = number() })
        else
            i += 1
        end
    end
    return shapes
end

-- drop points that sit on a straight run, fewer frames per icon
local function simplify(points, tolerance)
    if #points < 3 then return points end
    local keep = { [1] = true, [#points] = true }
    local function walk(a, b)
        local pa, pb = points[a], points[b]
        local d = pb - pa
        local len = d.Magnitude
        local best, index = 0, nil
        for k = a + 1, b - 1 do
            local p = points[k]
            local dist = len > 1e-6 and math.abs(d.X * (pa.Y - p.Y) - d.Y * (pa.X - p.X)) / len or (p - pa).Magnitude
            if dist > best then best, index = dist, k end
        end
        if index and best > tolerance then
            keep[index] = true
            walk(a, index)
            walk(index, b)
        end
    end
    walk(1, #points)
    local out = {}
    for k = 1, #points do
        if keep[k] then table.insert(out, points[k]) end
    end
    return out
end

-- icons (paths from lucide, ISC licence; "O cx cy r" is a circle)
local ICONS = {
    crosshair = "O12 12 10 M22 12h-4 M6 12H2 M12 6V2 M12 22v-4",
    eye = "M2.062 12.348a1 1 0 0 1 0-.696 10.75 10.75 0 0 1 19.876 0 1 1 0 0 1 0 .696 10.75 10.75 0 0 1-19.876 0 O12 12 3",
    globe = "O12 12 10 M12 2a14.5 14.5 0 0 0 0 20 14.5 14.5 0 0 0 0-20 M2 12h20",
    layers = "M12.83 2.18a2 2 0 0 0-1.66 0L2.6 6.08a1 1 0 0 0 0 1.83l8.58 3.91a2 2 0 0 0 1.66 0l8.58-3.9a1 1 0 0 0 0-1.83z "
        .. "M2 12a1 1 0 0 0 .58.91l8.6 3.91a2 2 0 0 0 1.65 0l8.58-3.9A1 1 0 0 0 22 12 "
        .. "M2 17a1 1 0 0 0 .58.91l8.6 3.91a2 2 0 0 0 1.65 0l8.58-3.9A1 1 0 0 0 22 17",
    folder = "M20 20a2 2 0 0 0 2-2V8a2 2 0 0 0-2-2h-7.9a2 2 0 0 1-1.69-.9L9.6 3.9A2 2 0 0 0 7.93 3H4"
        .. "a2 2 0 0 0-2 2v13a2 2 0 0 0 2 2Z",
    settings = "M12.22 2h-.44a2 2 0 0 0-2 2v.18a2 2 0 0 1-1 1.73l-.43.25a2 2 0 0 1-2 0l-.15-.08"
        .. "a2 2 0 0 0-2.73.73l-.22.38a2 2 0 0 0 .73 2.73l.15.1a2 2 0 0 1 1 1.72v.51"
        .. "a2 2 0 0 1-1 1.74l-.15.09a2 2 0 0 0-.73 2.73l.22.38a2 2 0 0 0 2.73.73l.15-.08"
        .. "a2 2 0 0 1 2 0l.43.25a2 2 0 0 1 1 1.73V20a2 2 0 0 0 2 2h.44a2 2 0 0 0 2-2v-.18"
        .. "a2 2 0 0 1 1-1.73l.43-.25a2 2 0 0 1 2 0l.15.08a2 2 0 0 0 2.73-.73l.22-.39"
        .. "a2 2 0 0 0-.73-2.73l-.15-.08a2 2 0 0 1-1-1.74v-.5a2 2 0 0 1 1-1.74l.15-.09"
        .. "a2 2 0 0 0 .73-2.73l-.22-.38a2 2 0 0 0-2.73-.73l-.15.08a2 2 0 0 1-2 0l-.43-.25"
        .. "a2 2 0 0 1-1-1.73V4a2 2 0 0 0-2-2z O12 12 3",
    sliders = "M21 4h-7 M10 4H3 M21 12h-9 M8 12H3 M21 20h-5 M12 20H3 M14 2v4 M8 10v4 M16 18v4",
    save = "M15.2 3a2 2 0 0 1 1.4.6l3.8 3.8a2 2 0 0 1 .6 1.4V19a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V5"
        .. "a2 2 0 0 1 2-2z M17 21v-7a1 1 0 0 0-1-1H8a1 1 0 0 0-1 1v7 M7 3v4a1 1 0 0 0 1 1h7",
    download = "M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4 M7 10l5 5 5-5 M12 15V3",
    trash = "M3 6h18 M19 6v14c0 1-1 2-2 2H7c-1 0-2-1-2-2V6 M8 6V4c0-1 1-2 2-2h4c1 0 2 1 2 2v2",
    refresh = "M3 12a9 9 0 0 1 9-9 9.75 9.75 0 0 1 6.74 2.74L21 8 M21 3v5h-5 "
        .. "M21 12a9 9 0 0 1-9 9 9.75 9.75 0 0 1-6.74-2.74L3 16 M8 16H3v5",
    ["folder-open"] = "M6 14l1.5-2.9A2 2 0 0 1 9.24 10H20a2 2 0 0 1 1.94 2.5l-1.54 6a2 2 0 0 1-1.95 1.5H4"
        .. "a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h3.9a2 2 0 0 1 1.69.9l.81 1.2a2 2 0 0 0 1.67.9H18a2 2 0 0 1 2 2v2",
    power = "M12 2v10 M18.4 6.6a9 9 0 1 1-12.77.04",
    ["chevron-down"] = "M6 9l6 6 6-6",
    check = "M20 6 9 17l-5-5",
    pin = "M12 17v5 M9 10.76a2 2 0 0 1-1.11 1.79l-1.78.9A2 2 0 0 0 5 15.24V16a1 1 0 0 0 1 1h12"
        .. "a1 1 0 0 0 1-1v-.76a2 2 0 0 0-1.11-1.79l-1.78-.9A2 2 0 0 1 15 10.76V7a1 1 0 0 1 1-1"
        .. " 2 2 0 0 0 0-4H8a2 2 0 0 0 0 4 1 1 0 0 1 1 1z",
    user = "M19 21v-2a4 4 0 0 0-4-4H9a4 4 0 0 0-4 4v2 O12 7 4",
    cat = "M12 5c.67 0 1.35.09 2 .26 1.78-2 5.03-2.84 6.42-2.26 1.4.58-.42 7-.42 7 .57 1.07 1 2.24 1 3.44"
        .. "C21 17.9 16.97 21 12 21C7.03 21 3 18 3 13.44c0-1.25.5-2.4 1-3.44 0 0-1.89-6.42-.5-7"
        .. " 1.39-.58 4.72.23 6.5 2.23A9.04 9.04 0 0 1 12 5Z M8 14v.5 M16 14v.5 M11.25 16.25h1.5L12 17l-.75-.75Z",
}
Library.Icons = ICONS

local parsed = {}
local function iconShapes(name)
    if not parsed[name] then
        local shapes = parsePath(ICONS[name] or ICONS.crosshair)
        for _, s in ipairs(shapes) do
            if s.points then s.points = simplify(s.points, 0.3) end
        end
        parsed[name] = shapes
    end
    return parsed[name]
end

-- an icon is a size x size image, or frame-built stroke pieces when images can't load.
-- colour is a theme key or a function of the theme
local function icon(parent, name, size, key, width, z)
    local variant = width and width ~= 2 and (name .. "@" .. width) or name
    local picture = Images[variant] or (variant ~= name and Images[name])
    if picture then
        local img = image(parent, Images[variant] and variant or name, { Size = UDim2.fromOffset(size, size), ZIndex = z })
        paint(img, "ImageColor3", key)
        local obj = { Frame = img }
        function obj:SetColor(newKey) paint(img, "ImageColor3", newKey) end
        function obj:SetTransparency(t, time) tween(img, { ImageTransparency = t }, time or 0) end
        return obj
    end

    local holder = frame({ Size = UDim2.fromOffset(size, size), ZIndex = z, Parent = parent })
    local k = size / 24
    local w = (width or 2) * k
    local parts = {}
    for _, s in ipairs(iconShapes(name)) do
        if s.circle then
            local f, st = ring(holder, s.circle * k, s.radius * k, w, key, z)
            table.insert(parts, { stroke = st, frame = f })
        else
            local pts = s.points
            for p = 1, #pts - 1 do
                table.insert(parts, { frame = segment(holder, pts[p] * k, pts[p + 1] * k, w, key, z) })
            end
            if s.closed and (pts[#pts] - pts[1]).Magnitude > 0.01 then
                table.insert(parts, { frame = segment(holder, pts[#pts] * k, pts[1] * k, w, key, z) })
            end
        end
    end

    local obj = { Frame = holder }
    function obj:SetColor(newKey)
        for _, p in ipairs(parts) do
            if p.stroke then paint(p.stroke, "Color", newKey) else paint(p.frame, "BackgroundColor3", newKey) end
        end
    end
    function obj:SetTransparency(t, time)
        for _, p in ipairs(parts) do
            if p.stroke then
                tween(p.stroke, { Transparency = t }, time or 0)
            else
                tween(p.frame, { BackgroundTransparency = t }, time or 0)
            end
        end
    end
    return obj
end

-- soft accent glow: rows with a horizontal gaussian gradient, each row's strength is the vertical one
local function glow(parent, rect, center, sigma, strength, z, cornerRadius)
    local x0, y0, x1, y1 = rect[1], rect[2], rect[3], rect[4]
    local rows = {}
    local step = 2
    for y = y0, y1 - 1, step do
        local yc = y + step / 2
        local gy = math.exp(-((yc - center.Y) ^ 2) / (2 * sigma.Y ^ 2))
        if strength * gy > 0.004 then
            local left = x0
            if cornerRadius and yc < cornerRadius then
                local dy = cornerRadius - yc
                left = x0 + cornerRadius - math.sqrt(math.max(cornerRadius ^ 2 - dy * dy, 0))
            end
            local width = x1 - left
            local keys = {}
            for k = 0, 15 do
                local t = k / 15
                local x = left + width * t
                local gx = math.exp(-((x - center.X) ^ 2) / (2 * sigma.X ^ 2))
                table.insert(keys, NumberSequenceKeypoint.new(t, 1 - gx))
            end
            local row = fill(parent, "Accent", {
                Position = UDim2.fromOffset(left, y), Size = UDim2.fromOffset(width, step),
                BackgroundTransparency = 1 - strength * gy, ZIndex = z,
            })
            new("UIGradient", { Transparency = NumberSequence.new(keys), Parent = row })
            table.insert(rows, row)
        end
    end
    return rows
end

-- checker behind colours so transparency reads. corner cells stay light so a rounded base keeps its shape
local function checker(parent, size, cell, z, radius)
    local base = new("Frame", {
        Size = UDim2.fromOffset(size.X, size.Y), BackgroundColor3 = rgb(205, 205, 205), BorderSizePixel = 0,
        ZIndex = z, Parent = parent,
    })
    if radius then corner(base, radius) end
    local cols, rows = math.ceil(size.X / cell), math.ceil(size.Y / cell)
    for cy = 0, rows - 1 do
        for cx = 0, cols - 1 do
            local sideX, sideY = cx == 0 or cx == cols - 1, cy == 0 or cy == rows - 1
            if (cx + cy) % 2 == 1 and not (radius and sideX and sideY) then
                new("Frame", {
                    Position = UDim2.fromOffset(cx * cell, cy * cell),
                    Size = UDim2.fromOffset(math.min(cell, size.X - cx * cell), math.min(cell, size.Y - cy * cell)),
                    BackgroundColor3 = rgb(155, 155, 155), BorderSizePixel = 0, ZIndex = z, Parent = base,
                })
            end
        end
    end
    return base
end

Library.Util.icon = icon

-- popups
-- a stack, so a popup opened from inside another one (a picker in a gear panel) keeps its parent open
local Popup = { stack = {}, current = nil }

local function isOpen(wrap)
    for _, p in ipairs(Popup.stack) do
        if p.frame == wrap then return true end
    end
    return false
end

local function closePopup(all)
    repeat
        local cur = table.remove(Popup.stack)
        if not cur then break end
        Popup.current = Popup.stack[#Popup.stack]
        if cur.onClose then pcall(cur.onClose) end
        local wrap = cur.frame
        local tw = tween(wrap, { Size = UDim2.fromOffset(wrap.Size.X.Offset, 0) }, Motion.Fast)
        if tw then
            tw.Completed:Connect(function() if not isOpen(wrap) then wrap.Visible = false end end)
        else
            wrap.Visible = false
        end
    until not all
end

local function placePopup(wrap, anchor, w, h, gap, alignRight)
    gap = gap or 4
    local a = toUnits(TopGui, anchor.AbsolutePosition)
    local as = anchor.AbsoluteSize / pxScale()
    local view = viewUnits(TopGui)
    local x = alignRight and (a.X + as.X - w) or a.X
    local y = a.Y + as.Y + gap
    if y + h > view.Y - 8 then y = a.Y - gap - h end
    x = math.clamp(x, 8, math.max(8, view.X - w - 8))
    y = math.clamp(y, 8, math.max(8, view.Y - h - 8))
    wrap.Position = UDim2.fromOffset(x, y)
end

local function openPopup(wrap, owner, height, onClose)
    while Popup.current and not owner:IsDescendantOf(Popup.current.frame) do closePopup() end
    Popup.current = { frame = wrap, owner = owner, onClose = onClose }
    table.insert(Popup.stack, Popup.current)
    wrap.Visible = true
    wrap.Size = UDim2.fromOffset(wrap.Size.X.Offset, 0)
    tween(wrap, { Size = UDim2.fromOffset(wrap.Size.X.Offset, height) }, Motion.Base)
end

local function popupOwnedBy(owner)
    return Popup.current ~= nil and Popup.current.owner == owner
end

local function shell(width)
    local wrap = frame({
        Size = UDim2.fromOffset(width, 0), ClipsDescendants = true, ZIndex = 50, Visible = false,
        Parent = TopGui,
    })
    -- popups live on the top gui and frames don't stop clicks, so without this button a click in
    -- a popup also lands on whatever row is underneath it in the window
    hit(wrap, { ZIndex = 50 })
    local edge, face = bordered(wrap, {
        Size = UDim2.fromScale(1, 1), ZIndex = 50,
    }, "Panel", "PanelBorder", 6)
    return wrap, face, edge
end

connect(UserInputService.InputBegan, function(input)
    if not isClick(input) and input.UserInputType ~= Enum.UserInputType.MouseButton2 then return end
    local p = pointer(input)
    while Popup.current and not inside(Popup.current.frame, p) and not inside(Popup.current.owner, p) do
        closePopup()
    end
end)

-- dropdown list
local ITEM_H = 26
local MAX_ITEMS = 8

-- opts: Selected(v), Pick(v), KeepOpen, Width, AlignRight, OnClose
local function openList(owner, anchor, values, opts)
    local isSelected, onPick = opts.Selected, opts.Pick
    local width = opts.Width or anchor.AbsoluteSize.X / pxScale()
    local shown = math.min(#values, MAX_ITEMS)
    local height = shown * ITEM_H + 8
    local wrap, face = shell(width)
    local scroll = new("ScrollingFrame", {
        Position = UDim2.fromOffset(0, 4), Size = UDim2.new(1, 0, 1, -8), BackgroundTransparency = 1, BorderSizePixel = 0,
        CanvasSize = UDim2.fromOffset(0, #values * ITEM_H), ScrollBarThickness = #values > MAX_ITEMS and 2 or 0,
        ScrollBarImageColor3 = Theme.FieldBorder, ScrollingDirection = Enum.ScrollingDirection.Y, ZIndex = 51, Parent = face,
    })
    local pill = new("Frame", {
        Position = UDim2.fromOffset(4, 0), Size = UDim2.new(1, -8, 0, ITEM_H), BackgroundColor3 = Color3.new(1, 1, 1),
        BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 51, Parent = scroll,
    })
    corner(pill, 4)

    local items = {}
    local function refresh()
        for _, item in ipairs(items) do
            local on = isSelected(item.value)
            paint(item.label, "TextColor3", on and "Accent" or "Text")
            item.check:SetTransparency(on and 0 or 1, Motion.Fast)
        end
    end

    for i, value in ipairs(values) do
        local y = (i - 1) * ITEM_H
        local button = hit(scroll, {
            Position = UDim2.fromOffset(4, y), Size = UDim2.new(1, -8, 0, ITEM_H), ZIndex = 52,
        })
        local label = text({
            Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -36, 1, 0), Text = tostring(value),
            TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 53, Parent = button,
        })
        local check = icon(button, "check", 12, "Accent", 2.4, 53)
        check.Frame.AnchorPoint = Vector2.new(1, 0.5)
        check.Frame.Position = UDim2.new(1, -5, 0.5, 0)
        table.insert(items, { value = value, label = label, check = check })

        button.MouseEnter:Connect(function()
            tween(pill, { Position = UDim2.fromOffset(4, y), BackgroundTransparency = 0.96 }, Motion.Fast)
        end)
        button.MouseLeave:Connect(function()
            tween(pill, { BackgroundTransparency = 1 }, Motion.Fast)
        end)
        button.MouseButton1Click:Connect(function()
            onPick(value)
            if opts.KeepOpen then refresh() else closePopup() end
        end)
    end
    refresh()

    placePopup(wrap, anchor, width, height, 4, opts.AlignRight)
    openPopup(wrap, owner, height, function()
        if opts.OnClose then opts.OnClose() end
        task.delay(0.3, function() if not isOpen(wrap) then wrap:Destroy() end end)
    end)
    return refresh
end

-- colour picker
local PICK_W, PICK_INNER, SV_H, BAR_H = 196, 172, 110, 8

local function pickerKnob(parent, z)
    local k = new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromOffset(6, 14),
        BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = z, Parent = parent,
    })
    corner(k, FULL)
    new("UIStroke", { Color = Color3.new(0, 0, 0), Transparency = 0.55, Parent = k })
    return k
end

local function openPicker(owner, anchor, get, set, allowAlpha)
    local colour, alpha = get()
    local h, s, v = colour:ToHSV()
    local wrap, face = shell(PICK_W)

    -- saturation / value
    local sv = new("Frame", {
        Position = UDim2.fromOffset(12, 12), Size = UDim2.fromOffset(PICK_INNER, SV_H),
        BackgroundColor3 = Color3.fromHSV(h, 1, 1), BorderSizePixel = 0, ZIndex = 51, Parent = face,
    })
    corner(sv, 4)
    for _, layer in ipairs({ { Color3.new(1, 1, 1), NumberSequence.new(0, 1), 0 },
        { Color3.new(0, 0, 0), NumberSequence.new(1, 0), 90 } }) do
        local f = new("Frame", {
            Size = UDim2.fromScale(1, 1), BackgroundColor3 = layer[1], BorderSizePixel = 0, ZIndex = 52, Parent = sv,
        })
        corner(f, 4)
        new("UIGradient", { Transparency = layer[2], Rotation = layer[3], Parent = f })
    end
    -- white ring with a faint dark edge so it reads on light and dark colours alike
    local cursor = frame({ AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(10, 10), ZIndex = 54, Parent = sv })
    corner(cursor, FULL)
    new("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 2, Parent = cursor })
    local cursorEdge = frame({
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(14, 14),
        ZIndex = 54, Parent = cursor,
    })
    corner(cursorEdge, FULL)
    new("UIStroke", { Color = Color3.new(0, 0, 0), Transparency = 0.6, Parent = cursorEdge })

    -- hue
    local hueY = 12 + SV_H + 10
    local hueBar = new("Frame", {
        Position = UDim2.fromOffset(12, hueY), Size = UDim2.fromOffset(PICK_INNER, BAR_H),
        BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 51, Parent = face,
    })
    corner(hueBar, FULL)
    local rainbow = {}
    for k = 0, 12 do
        table.insert(rainbow, ColorSequenceKeypoint.new(k / 12, Color3.fromHSV((k / 12) % 1, 1, 1)))
    end
    new("UIGradient", { Color = ColorSequence.new(rainbow), Parent = hueBar })
    local hueKnob = pickerKnob(hueBar, 52)

    -- alpha
    local alphaBar, alphaFill, alphaKnob
    local alphaY = hueY + BAR_H + 10
    if allowAlpha then
        alphaBar = frame({
            Position = UDim2.fromOffset(12, alphaY), Size = UDim2.fromOffset(PICK_INNER, BAR_H), ZIndex = 51,
            Parent = face,
        })
        checker(alphaBar, Vector2.new(PICK_INNER, BAR_H), 4, 51, BAR_H / 2)
        alphaFill = new("Frame", { Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, ZIndex = 52, Parent = alphaBar })
        corner(alphaFill, FULL)
        new("UIGradient", { Transparency = NumberSequence.new(1, 0), Parent = alphaFill })
        alphaKnob = pickerKnob(alphaBar, 53)
    end

    -- hex and opacity fields
    local rowY = (allowAlpha and alphaY or hueY) + BAR_H + 12
    local _, hexFace = bordered(face, {
        Position = UDim2.fromOffset(12, rowY), Size = UDim2.fromOffset(allowAlpha and 110 or PICK_INNER, 22),
        ZIndex = 51,
    }, "Field", "FieldBorder", 4)
    local hexBox = text({
        Class = "TextBox", Position = UDim2.fromOffset(8, 0), Size = UDim2.new(1, -16, 1, 0),
        FontFace = Fonts.Medium, TextColor3 = Theme.Text, ZIndex = 52, Parent = hexFace,
    })
    local alphaText
    if allowAlpha then
        local _, alphaFace = bordered(face, {
            AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, rowY), Size = UDim2.fromOffset(54, 22),
            ZIndex = 51,
        }, "Field", "FieldBorder", 4)
        alphaText = text({
            Size = UDim2.fromScale(1, 1), FontFace = Fonts.Medium, TextColor3 = Theme.Value,
            TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 52, Parent = alphaFace,
        })
    end
    local height = rowY + 22 + 12

    -- knobs stay inside the rounded ends
    local function along(t) return UDim2.new(0, 3 + t * (PICK_INNER - 6), 0.5, 0) end

    local function push()
        colour = Color3.fromHSV(h, s, v)
        sv.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
        cursor.Position = UDim2.fromScale(s, 1 - v)
        hueKnob.Position = along(h)
        if alphaBar then
            alphaFill.BackgroundColor3 = colour
            alphaKnob.Position = along(1 - alpha)
            alphaText.Text = math.floor((1 - alpha) * 100 + 0.5) .. "%"
        end
        if not hexBox:IsFocused() then hexBox.Text = hex(colour) end
        set(colour, alpha)
    end

    -- the drag zones are buttons on top, so presses land on them and nothing behind the popup
    local function dragOn(area, pad, apply)
        local zone = hit(face, {
            Position = area.Position - UDim2.fromOffset(0, pad), Size = area.Size + UDim2.fromOffset(0, pad * 2),
            ZIndex = 56,
        })
        zone.InputBegan:Connect(function(input)
            if not isClick(input) then return end
            local function at(p)
                local a, size = area.AbsolutePosition, area.AbsoluteSize
                apply(math.clamp((p.X - a.X) / size.X, 0, 1), math.clamp((p.Y - a.Y) / size.Y, 0, 1))
                push()
            end
            at(pointer(input))
            trackDrag(at)
        end)
    end
    dragOn(sv, 0, function(x, y) s, v = x, 1 - y end)
    dragOn(hueBar, 4, function(x) h = math.min(x, 0.9999) end)
    if alphaBar then dragOn(alphaBar, 4, function(x) alpha = 1 - x end) end

    hexBox.FocusLost:Connect(function()
        local c = fromHex(hexBox.Text)
        if c then
            local nh, ns, nv = c:ToHSV()
            if ns > 0 and nv > 0 then h = nh end
            s, v = ns, nv
        end
        push()
    end)

    push()
    placePopup(wrap, anchor, PICK_W, height, 6, true)
    openPopup(wrap, owner, height, function()
        task.delay(0.3, function() if not isOpen(wrap) then wrap:Destroy() end end)
    end)
end

-- keys
local KEY_NAMES = {
    LeftShift = "LShift", RightShift = "RShift", LeftControl = "LCtrl", RightControl = "RCtrl",
    LeftAlt = "LAlt", RightAlt = "RAlt", MouseButton1 = "M1", MouseButton2 = "M2", MouseButton3 = "M3",
    Return = "Enter", Backspace = "Back", Escape = "Esc", Delete = "Del", PageUp = "PgUp", PageDown = "PgDn",
    CapsLock = "Caps", One = "1", Two = "2", Three = "3", Four = "4", Five = "5", Six = "6", Seven = "7",
    Eight = "8", Nine = "9", Zero = "0",
}

local function keyName(key)
    if not key then return "None" end
    return KEY_NAMES[key.Name] or key.Name
end
Library.KeyName = keyName

local function keyFromInput(input)
    local t = input.UserInputType
    if t == Enum.UserInputType.Keyboard then return input.KeyCode end
    if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.MouseButton2
        or t == Enum.UserInputType.MouseButton3 then
        return t
    end
    return nil
end

local function encodeKey(key)
    if not key then return nil end
    return tostring(key):gsub("^Enum%.", "")
end

local function decodeKey(str)
    if type(str) ~= "string" then return nil end
    local kind, name = str:match("^(%w+)%.(%w+)$")
    local ok, key = pcall(function() return Enum[kind][name] end)
    return ok and key or nil
end

local Listening = nil
local swallowed = nil

connect(UserInputService.InputBegan, function(input, processed)
    if Library.Unloaded then return end
    local key = keyFromInput(input)
    if Listening then
        -- clicking the chip again cancels, that's handled by the chip itself
        if key == Enum.UserInputType.MouseButton1 and inside(Listening._chip, pointer(input)) then return end
        if key then
            local bind = Listening
            Listening = nil
            swallowed = input
            if key == Enum.KeyCode.Escape or key == Enum.KeyCode.Backspace then key = nil end
            bind:SetKey(key)
        end
        return
    end
    if processed and UserInputService:GetFocusedTextBox() then return end
    if not key then return end
    for _, bind in ipairs(Library._binds) do
        if bind.Value == key then bind:_press() end
    end
end)

connect(UserInputService.InputEnded, function(input)
    local key = keyFromInput(input)
    if not key then return end
    for _, bind in ipairs(Library._binds) do
        if bind.Value == key then bind:_release() end
    end
end)

-- notifications
local toastHolder = frame({
    AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -24, 1, -30), Size = UDim2.fromOffset(320, 400),
    ZIndex = 80, Parent = TopGui,
})
list(toastHolder, false, 8, Enum.HorizontalAlignment.Right, Enum.VerticalAlignment.Bottom)

local toastOrder = 0

function Library:Notify(message, duration)
    if not self.Notifications or self.Unloaded then return end
    -- anything sent during the intro waits for it, otherwise it'd sit under the dim
    local left = (self._introEnds or 0) - os.clock()
    if left > 0 then
        task.delay(left, self.Notify, self, message, duration)
        return
    end
    if type(message) == "table" then
        duration = message.Duration
        message = message.Text or message.Title
    end
    message = tostring(message)
    duration = duration or 3

    toastOrder += 1
    local width = measure(message, 11, Fonts.Medium).X + 44
    local slot = frame({
        Size = UDim2.fromOffset(width, 36), LayoutOrder = toastOrder, ZIndex = 80, Parent = toastHolder,
    })
    local card, face = bordered(slot, {
        Position = UDim2.fromOffset(0, 10), Size = UDim2.fromScale(1, 1), ZIndex = 80,
    }, "Panel", "PanelBorder", 6)
    card.BackgroundTransparency, face.BackgroundTransparency = 1, 1
    local mark = icon(face, "cat", 14, "Accent", 2, 81).Frame
    mark.Position = UDim2.fromOffset(8, 11)
    local label = text({
        Position = UDim2.fromOffset(29, 0), Size = UDim2.new(1, -35, 1, 0), Text = message,
        FontFace = Fonts.Medium, TextColor3 = Theme.Text, TextTransparency = 1, ZIndex = 81, Parent = face,
    })

    tween(card, { Position = UDim2.fromOffset(0, 0), BackgroundTransparency = 0 }, Motion.Base)
    tween(face, { BackgroundTransparency = 0 }, Motion.Base)
    tween(label, { TextTransparency = 0 }, Motion.Base)
    task.delay(duration, function()
        if not slot.Parent then return end
        tween(card, { Position = UDim2.fromOffset(0, 8), BackgroundTransparency = 1 }, Motion.Slow)
        tween(face, { BackgroundTransparency = 1 }, Motion.Slow)
        tween(label, { TextTransparency = 1 }, Motion.Slow)
        mark.Visible = false
        task.delay(Library.Animations and Motion.Slow or 0, function() slot:Destroy() end)
    end)
end

-- watermark
local watermark = frame({
    Position = UDim2.fromOffset(20, 20), Size = UDim2.fromOffset(200, 28), Visible = false, ZIndex = 70,
    Parent = TopGui,
})
do
    local _, face = bordered(watermark, {
        Size = UDim2.fromScale(1, 1), ZIndex = 70,
    }, "Panel", "PanelBorder", 6)
    fill(face, "Accent", { Position = UDim2.fromOffset(4, 0), Size = UDim2.new(1, -8, 0, 1), ZIndex = 71 })
    local brand = text({
        Position = UDim2.fromOffset(11, 0), Size = UDim2.new(0, 120, 1, 0), RichText = true,
        FontFace = Fonts.Medium, TextColor3 = Theme.Text, ZIndex = 71, Parent = face,
    })
    paint(brand, "Text", brandText("Kitty", "ware"))
    local info = text({ Size = UDim2.fromScale(0, 1), TextColor3 = Theme.Value, ZIndex = 71, Parent = face })

    Library._watermarkUser = LocalPlayer.Name
    local function layout()
        local bw = measure("Kittyware", 11, Fonts.Medium).X
        info.Position = UDim2.fromOffset(11 + bw + 10, 0)
        local iw = measure(info.Text, 11).X
        info.Size = UDim2.new(0, iw + 4, 1, 0)
        watermark.Size = UDim2.fromOffset(11 + bw + 10 + iw + 12, 28)
    end

    local frames, elapsed = 0, 0
    connect(RunService.RenderStepped, function(dt)
        frames += 1
        elapsed += dt
        if elapsed < 0.5 then return end
        local fps = math.floor(frames / elapsed + 0.5)
        frames, elapsed = 0, 0
        if not watermark.Visible then return end
        info.Text = Library._watermarkUser .. "   |   " .. fps .. " fps"
        layout()
    end)
end

function Library:SetWatermark(on) watermark.Visible = on and true or false end
function Library:SetWatermarkUser(name) self._watermarkUser = tostring(name) end

-- keybind list
local bindList = frame({
    Position = UDim2.fromOffset(20, 330), Size = UDim2.fromOffset(180, 32), Visible = false, ZIndex = 70,
    Parent = TopGui,
})
do
    local _, face = bordered(bindList, {
        Size = UDim2.fromScale(1, 1), ZIndex = 70,
    }, "Panel", "PanelBorder", 6)
    text({
        Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -24, 0, 31), Text = "Keybinds",
        FontFace = Fonts.Semibold, TextSize = 12, TextColor3 = Theme.Text, ZIndex = 71, Parent = face,
    })
    fill(face, "PanelLine", { Position = UDim2.fromOffset(0, 31), Size = UDim2.new(1, 0, 0, 1), ZIndex = 71 })
    local rows = frame({
        Position = UDim2.fromOffset(0, 36), Size = UDim2.new(1, 0, 1, -36), ZIndex = 71, Parent = face,
    })
    list(rows)

    local pool = {}
    local function rowAt(i)
        if pool[i] then return pool[i] end
        local r = frame({ Size = UDim2.new(1, 0, 0, 22), LayoutOrder = i, ZIndex = 71, Parent = rows })
        local name = text({
            Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -70, 1, 0), ZIndex = 72, Parent = r,
        })
        local key = text({
            Position = UDim2.new(1, -62, 0, 0), Size = UDim2.new(0, 50, 1, 0), FontFace = Fonts.Medium, TextSize = 10,
            TextColor3 = Theme.Value, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 72, Parent = r,
        })
        pool[i] = { frame = r, name = name, key = key }
        return pool[i]
    end

    local acc = 0
    connect(RunService.RenderStepped, function(dt)
        acc += dt
        if acc < 0.15 or not bindList.Visible then return end
        acc = 0
        local shown = 0
        for _, bind in ipairs(Library._binds) do
            if bind.Value and bind.Text and bind.ShowInList ~= false then
                shown += 1
                local r = rowAt(shown)
                r.frame.Visible = true
                r.name.Text = bind.Text
                r.name.TextColor3 = bind:GetState() and Theme.Label or Theme.TextOff
                r.key.Text = keyName(bind.Value)
            end
        end
        for i = shown + 1, #pool do pool[i].frame.Visible = false end
        bindList.Size = UDim2.fromOffset(180, 42 + shown * 22)
    end)
end

function Library:SetKeybindList(on) bindList.Visible = on and true or false end

-- window
local Panel = {}
Panel.__index = Panel

local Window = {}
Window.__index = Window
local Page = {}
Page.__index = Page
local Tab = {}
Tab.__index = Tab

local WIN_W, WIN_H = 860, 580
local HEADER_H = 45
local FOOTER_Y = 548
local TOP_TABS, TOP_PLAIN = 98, 62
local CLIP_BOTTOM = 536
local COL_LEFT, COL_RIGHT, COL_W = 16, 435, 409
local NAV_STEP, NAV_RIGHT, NAV_PILL = 38, 29, 34

-- soft drop shadow, a blurred 9-slice; without images there's no shadow rather than a hard one
local function shadow(root)
    if not Images.shadow then return end
    local pad, mid = SHADOW_PAD, SHADOW_SIZE / 2
    image(root, "shadow", {
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 6),
        Size = UDim2.new(1, pad * 2, 1, pad * 2), ImageColor3 = Color3.new(0, 0, 0), ImageTransparency = 0.45,
        ScaleType = Enum.ScaleType.Slice, SliceCenter = Rect.new(mid - 1, mid - 1, mid + 1, mid + 1),
        ZIndex = 0,
    })
end

-- intro
-- plays on the top gui while the script keeps building the window underneath, then hands over to it
local function playIntro(window, title, suffix)
    local Back, Quint, Quad = Enum.EasingStyle.Back, Enum.EasingStyle.Quint, Enum.EasingStyle.Quad
    local holder = frame({ Size = UDim2.fromScale(1, 1), ZIndex = 90, Parent = TopGui })
    local dim = new("Frame", {
        Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1,
        BorderSizePixel = 0, ZIndex = 90, Parent = holder,
    })
    local stage = frame({
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -10), Size = UDim2.fromOffset(260, 170),
        ZIndex = 91, Parent = holder,
    })

    -- the shadow image doubles as a soft glow once it's tinted
    local halo
    if Images.shadow then
        halo = image(stage, "shadow", {
            AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(130, 44),
            Size = UDim2.fromOffset(150, 150), ImageTransparency = 1, ZIndex = 91,
        })
        paint(halo, "ImageColor3", "Accent")
    end

    local mark, markScale = icon(stage, "cat", 56, "Accent", 2, 93).Frame, nil
    mark.AnchorPoint = Vector2.new(0.5, 0.5)
    mark.Position = UDim2.fromOffset(130, 44)
    if mark:IsA("ImageLabel") then
        mark.ImageTransparency, mark.Rotation = 1, -14
        markScale = new("UIScale", { Scale = 0.35, Parent = mark })
    else
        mark.Visible = false
    end

    local brand = text({
        Position = UDim2.fromOffset(0, 88), Size = UDim2.new(1, 0, 0, 24), RichText = true,
        Text = brandText(title, suffix)(Theme),
        FontFace = Fonts.Semibold, TextSize = 20, TextColor3 = Theme.Text,
        TextXAlignment = Enum.TextXAlignment.Center, MaxVisibleGraphemes = 0, ZIndex = 93, Parent = stage,
    })
    local welcome = text({
        Position = UDim2.fromOffset(0, 114), Size = UDim2.new(1, 0, 0, 16), TextColor3 = Theme.Value,
        TextXAlignment = Enum.TextXAlignment.Center, TextTransparency = 1, ZIndex = 93, Parent = stage,
    })
    local track = fill(stage, "Track", {
        AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(130, 146), Size = UDim2.fromOffset(150, 2),
        BackgroundTransparency = 1, ZIndex = 93,
    })
    corner(track, FULL)
    local bar = fill(track, "Accent", { Size = UDim2.fromScale(0, 1), ZIndex = 94 })
    corner(bar, FULL)

    tween(dim, { BackgroundTransparency = 0.4 }, 0.4, Quad)
    task.wait(0.12)
    if halo then tween(halo, { ImageTransparency = 0.55 }, 0.6, Quad) end
    if markScale then
        tween(markScale, { Scale = 1 }, 0.55, Back)
        tween(mark, { ImageTransparency = 0, Rotation = 0 }, 0.45, Quint)
    else
        mark.Visible = true
    end

    task.wait(0.35)
    local letters = utf8.len(title .. suffix) or #(title .. suffix)
    tween(brand, { MaxVisibleGraphemes = letters }, 0.04 * letters, Enum.EasingStyle.Linear)

    task.wait(0.3)
    welcome.Text = "welcome back, " .. tostring(Library._watermarkUser or LocalPlayer.Name)
    tween(welcome, { TextTransparency = 0 }, 0.35, Quad)
    tween(track, { BackgroundTransparency = 0 }, 0.3, Quad)
    tween(bar, { Size = UDim2.fromScale(1, 1) }, 0.9, Quad, Enum.EasingDirection.InOut)
    task.wait(1.05)

    -- out: everything lifts and fades, the window scales in behind it
    tween(stage, { Position = UDim2.new(0.5, 0, 0.5, -26) }, 0.35, Quint)
    tween(dim, { BackgroundTransparency = 1 }, 0.45, Quad)
    if halo then tween(halo, { ImageTransparency = 1 }, 0.3, Quad) end
    if markScale then
        tween(markScale, { Scale = 1.15 }, 0.35, Quint)
        tween(mark, { ImageTransparency = 1 }, 0.3, Quad)
    else
        mark.Visible = false
    end
    tween(brand, { TextTransparency = 1 }, 0.3, Quad)
    tween(welcome, { TextTransparency = 1 }, 0.3, Quad)
    tween(track, { BackgroundTransparency = 1 }, 0.3, Quad)
    tween(bar, { BackgroundTransparency = 1 }, 0.3, Quad)

    window._intro = false
    if window.Visible then window:SetVisible(true) end
    task.wait(0.5)
    holder:Destroy()
end

function Library:CreateWindow(opts)
    opts = opts or {}
    local window = setmetatable({
        Pages = {},
        Visible = true,
        Title = opts.Title or "Kitty",
        Suffix = opts.Suffix or "ware",
    }, Window)

    local root = frame({
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(WIN_W, WIN_H), ZIndex = 1, Parent = MainGui,
    })
    local rootScale = new("UIScale", { Parent = root })
    shadow(root)

    local body = fill(root, "Body", { Size = UDim2.fromScale(1, 1), ClipsDescendants = true, ZIndex = 1 })
    corner(body, 8)

    -- header
    local header = fill(body, "Header", { Size = UDim2.new(1, 0, 0, HEADER_H), ZIndex = 1 })
    corner(header, 8)
    fill(header, "Header", { Position = UDim2.fromOffset(0, 16), Size = UDim2.new(1, 0, 1, -16), ZIndex = 1 })

    glow(body, { 1, 1, 300, HEADER_H }, Vector2.new(20, 12), Vector2.new(70, 80), 0.27, 2, 8)
    glow(body, { 1, HEADER_H + 1, 300, HEADER_H + 140 }, Vector2.new(15, 46), Vector2.new(74, 30), 0.44, 2)
    fill(body, "Divider", {
        Position = UDim2.fromOffset(1, HEADER_H), Size = UDim2.new(1, -2, 0, 1), ZIndex = 3,
    })

    local pagesFrame = frame({ Size = UDim2.fromScale(1, 1), ZIndex = 5, Parent = body })
    window._pagesFrame = pagesFrame

    local drag = hit(body, { Size = UDim2.new(1, 0, 0, HEADER_H), ZIndex = 6 })
    drag.InputBegan:Connect(function(input)
        if not isClick(input) then return end
        local start, from = pointer(input), root.Position
        trackDrag(function(p)
            local d = (p - start) / pxScale()
            root.Position = UDim2.new(from.X.Scale, from.X.Offset + d.X, from.Y.Scale, from.Y.Offset + d.Y)
        end)
    end)

    local logo = icon(body, "cat", 18, "Accent", 2, 7)
    logo.Frame.Position = UDim2.fromOffset(15, 14)

    local brand = text({
        Position = UDim2.fromOffset(42, 0), Size = UDim2.fromOffset(300, HEADER_H), RichText = true,
        FontFace = Fonts.Medium, TextSize = 13, TextColor3 = Theme.Text, ZIndex = 7, Parent = body,
    })
    paint(brand, "Text", brandText(window.Title, window.Suffix))

    local nav = frame({ Size = UDim2.new(1, 0, 0, HEADER_H), ZIndex = 7, Parent = body })
    local pill = fill(nav, "Accent", {
        AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(NAV_PILL, NAV_PILL),
        BackgroundTransparency = 0.875, Visible = false, ZIndex = 7,
    })
    corner(pill, 6)
    window._nav, window._pill = nav, pill

    -- footer
    local footer = fill(body, "Footer", {
        Position = UDim2.fromOffset(0, FOOTER_Y + 1), Size = UDim2.new(1, 0, 0, WIN_H - FOOTER_Y - 1),
        ZIndex = 8,
    })
    corner(footer, 8)
    fill(footer, "Footer", { Size = UDim2.new(1, 0, 0, 12), ZIndex = 8 })
    fill(body, "Divider", {
        Position = UDim2.fromOffset(1, FOOTER_Y), Size = UDim2.new(1, -2, 0, 1), ZIndex = 9,
    })
    local pageLabel = text({
        Position = UDim2.fromOffset(16, 0), Size = UDim2.new(0.5, 0, 1, 0), FontFace = Fonts.Medium,
        ZIndex = 11, Parent = footer,
    })
    paint(pageLabel, "TextColor3", "Accent")
    window._footerText = text({
        AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 0), Size = UDim2.new(0.5, 0, 1, 0),
        Text = opts.Footer or "Lifetime", FontFace = Fonts.Medium, TextColor3 = Theme.Value,
        TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 11, Parent = footer,
    })
    window._pageLabel = pageLabel

    window._root, window._rootScale, window._body = root, rootScale, body


    connect(UserInputService.InputBegan, function(input, processed)
        if Listening or swallowed == input or UserInputService:GetFocusedTextBox() then return end
        if input.KeyCode == Library.MenuKey and Library.MenuKey ~= Enum.KeyCode.Unknown then
            window:Toggle()
        end
    end)

    -- mouse: a modal button unlocks the cursor in first person and shift lock while the window shows,
    -- and some games hide the cursor, so it's forced on while the menu is open
    new("TextButton", {
        Text = "", BackgroundTransparency = 1, Size = UDim2.fromOffset(0, 0), Modal = true, Parent = root,
    })
    local iconWas = nil
    connect(RunService.RenderStepped, function()
        if root.Visible and window.Visible then
            if iconWas == nil then iconWas = UserInputService.MouseIconEnabled end
            UserInputService.MouseIconEnabled = true
        elseif iconWas ~= nil then
            UserInputService.MouseIconEnabled = iconWas
            iconWas = nil
        end
    end)
    Library:OnUnload(function()
        if iconWas ~= nil then UserInputService.MouseIconEnabled = iconWas end
    end)

    table.insert(Library.Windows, window)

    if opts.Intro ~= false and Library.Animations then
        window._intro = true
        Library._introEnds = os.clock() + 2.7
        root.Visible = false
        task.spawn(playIntro, window, window.Title, window.Suffix)
    end
    return window
end

function Window:SetVisible(on)
    self.Visible = on
    local root, scale = self._root, self._rootScale
    -- the intro shows the window itself when it's done
    if self._intro then return end
    if on then
        root.Visible = true
        scale.Scale = 0.94
        tween(scale, { Scale = 1 }, Motion.Slow)
    else
        closePopup(true)
        local tw = tween(scale, { Scale = 0.96 }, Motion.Fast)
        if tw then
            tw.Completed:Connect(function() if not self.Visible then root.Visible = false end end)
        else
            root.Visible = false
        end
    end
end

function Window:Toggle() self:SetVisible(not self.Visible) end

function Window:SetFooter(str) self._footerText.Text = tostring(str) end

function Window:_layoutNav()
    local n = #self.Pages
    for i, page in ipairs(self.Pages) do
        page._navX = WIN_W - NAV_RIGHT - NAV_STEP * (n - i)
        page._navButton.Position = UDim2.fromOffset(page._navX, HEADER_H / 2 + 1)
    end
    if self.Current then self._pill.Position = UDim2.fromOffset(self.Current._navX, HEADER_H / 2 + 1) end
end

function Window:AddPage(opts)
    if type(opts) == "string" then opts = { Name = opts } end
    local page = setmetatable({ Window = self, Name = opts.Name or "Page", Tabs = {} }, Page)

    local button = hit(self._nav, {
        AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(NAV_PILL, NAV_PILL),
        BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, ZIndex = 8,
    })
    corner(button, 6)
    local glyph = icon(button, opts.Icon or "layers", 17, "NavIcon", 2, 9)
    glyph.Frame.AnchorPoint = Vector2.new(0.5, 0.5)
    glyph.Frame.Position = UDim2.fromScale(0.5, 0.5)
    page._navButton, page._glyph = button, glyph

    button.MouseEnter:Connect(function()
        if self.Current ~= page then tween(button, { BackgroundTransparency = 0.97 }, Motion.Fast) end
    end)
    button.MouseLeave:Connect(function() tween(button, { BackgroundTransparency = 1 }, Motion.Fast) end)
    button.MouseButton1Click:Connect(function() self:SelectPage(page) end)

    page.Frame = frame({
        Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 5, Parent = self._pagesFrame,
    })

    table.insert(self.Pages, page)
    self:_layoutNav()
    if not self.Current then self:SelectPage(page) end
    return page
end

function Window:SelectPage(page)
    local old = self.Current
    if old == page then return end
    self.Current = page
    closePopup(true)
    if old then
        old.Frame.Visible = false
        old._glyph:SetColor("NavIcon")
    end
    page.Frame.Visible = true
    page._glyph:SetColor("Accent")
    page._navButton.BackgroundTransparency = 1
    self._pageLabel.Text = page.Name

    local target = UDim2.fromOffset(page._navX, HEADER_H / 2 + 1)
    if self._pill.Visible then
        tween(self._pill, { Position = target }, Motion.Base)
    else
        self._pill.Position = target
        self._pill.Visible = true
    end
    if page.Current then page.Current:_reveal() end
end

-- pages and tabs
local function makeScroll(parent, top)
    local scroll = new("ScrollingFrame", {
        Position = UDim2.fromOffset(0, top - 6), Size = UDim2.new(1, 0, 0, CLIP_BOTTOM - top + 6),
        BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 0,
        ScrollingDirection = Enum.ScrollingDirection.Y, ElasticBehavior = Enum.ElasticBehavior.Never,
        AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Visible = false, ZIndex = 5,
        Parent = parent,
    })
    pad(scroll, 0, 6, 0, 8)
    local function column(x)
        local col = frame({
            Position = UDim2.fromOffset(x, 0), Size = UDim2.fromOffset(COL_W, 0),
            AutomaticSize = Enum.AutomaticSize.Y, ZIndex = 5, Parent = scroll,
        })
        list(col, false, 12)
        return col
    end
    return scroll, column(COL_LEFT), column(COL_RIGHT)
end

local function newTab(page, name, top)
    local tab = setmetatable({ Page = page, Name = name, _order = 0 }, Tab)
    tab.Scroll, tab.Left, tab.Right = makeScroll(page.Frame, top)
    table.insert(page.Tabs, tab)
    return tab
end

function Page:_tabBar()
    if self._bar then return self._bar end
    local bar = frame({
        Position = UDim2.fromOffset(0, HEADER_H + 1), Size = UDim2.new(1, 0, 0, 50), ZIndex = 6,
        Parent = self.Frame,
    })
    self._bar = bar
    self._underline = fill(bar, "Accent", {
        Position = UDim2.fromOffset(16, 42), Size = UDim2.fromOffset(0, 2), ZIndex = 7,
    })
    corner(self._underline, 1)
    self._tabX = 18
    return bar
end

function Page:AddTab(name)
    assert(not self._plain, "kittyware: a page either has tabs or panels straight on it, not both")
    local bar = self:_tabBar()
    local tab = newTab(self, name, TOP_TABS)
    local width = measure(name, 11).X
    local label = text({
        Class = "TextButton", Position = UDim2.fromOffset(self._tabX, 22), Size = UDim2.fromOffset(width + 2, 18),
        Text = name, TextColor3 = Theme.TabOff, ZIndex = 7, Parent = bar,
    })
    tab._label, tab._x, tab._w = label, self._tabX, width
    self._tabX += width + 23

    label.MouseEnter:Connect(function()
        if self.Current ~= tab then tween(label, { TextColor3 = Theme.TabOff:Lerp(Theme.Label, 0.5) }, Motion.Fast) end
    end)
    label.MouseLeave:Connect(function()
        if self.Current ~= tab then tween(label, { TextColor3 = Theme.TabOff }, Motion.Fast) end
    end)
    label.MouseButton1Click:Connect(function() self:SelectTab(tab) end)

    if not self.Current then self:SelectTab(tab) end
    return tab
end

function Page:SelectTab(tab)
    local old = self.Current
    if old == tab then return end
    self.Current = tab
    closePopup(true)
    if old then
        old.Scroll.Visible = false
        if old._label then
            old._label.TextColor3 = Theme.TabOff
        end
    end
    if tab._label then
        tab._label.TextColor3 = Theme.Text
        local line = self._underline
        local pos, size = UDim2.fromOffset(tab._x - 2, 42), UDim2.fromOffset(tab._w + 5, 2)
        if old then
            tween(line, { Position = pos, Size = size }, Motion.Base)
        else
            line.Position, line.Size = pos, size
        end
    end
    tab:_reveal()
end

function Tab:_reveal()
    local scroll = self.Scroll
    self._home = self._home or scroll.Position
    scroll.Visible = true
    scroll.Position = self._home + UDim2.fromOffset(0, 8)
    tween(scroll, { Position = self._home }, Motion.Base)
end

function Tab:AddPanel(opts)
    if type(opts) == "string" then opts = { Title = opts } end
    opts = opts or {}
    local side = opts.Side
    local right = side == 2 or side == "Right" or side == "right"
    self._order += 1
    return Panel.new(right and self.Right or self.Left, opts, self._order)
end

function Page:AddPanel(opts)
    if not self._plain then
        assert(#self.Tabs == 0, "kittyware: a page either has tabs or panels straight on it, not both")
        self._plain = newTab(self, self.Name, TOP_PLAIN)
        self.Current = self._plain
        if self.Window.Current == self then self._plain:_reveal() end
    end
    return self._plain:AddPanel(opts)
end

-- panel
function Panel.new(parent, opts, order)
    local self = setmetatable({ _order = 0 }, Panel)
    local body = fill(parent, "Panel", {
        Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order or 0, ZIndex = 5,
    })
    corner(body, 6)
    stroke(body, "PanelBorder", 1)
    text({
        Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -24, 0, 35), Text = opts.Title or "",
        FontFace = Fonts.Semibold, TextSize = 12, TextColor3 = Theme.Text, ZIndex = 6, Parent = body,
    })
    fill(body, "PanelLine", { Position = UDim2.fromOffset(0, 34), Size = UDim2.new(1, 0, 0, 1), ZIndex = 6 })
    local rows = frame({
        Position = UDim2.fromOffset(0, 35), Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
        ZIndex = 6, Parent = body,
    })
    pad(rows, 0, 6, 0, 7)
    list(rows)
    self.Frame, self.Rows = body, rows
    return self
end

function Panel:_row(height, opts)
    self._order += 1
    local row = frame({
        Size = UDim2.new(1, 0, 0, height), LayoutOrder = self._order, ZIndex = 6, Parent = self.Rows,
    })
    if opts and opts.Depends then Library:_depends(row, opts.Depends) end
    return row
end

local function register(flag, obj, opts)
    obj.Flag = flag
    obj.NoSave = opts.NoSave
    obj._changed = {}
    function obj:OnChanged(fn) table.insert(self._changed, fn) return self end
    function obj:_fire(...)
        safe(opts.Callback, ...)
        for _, fn in ipairs(self._changed) do safe(fn, ...) end
    end
    if flag then Library.Options[flag] = obj end
    return obj
end

local function rowText(row, str, props)
    props = props or {}
    props.Text = str or ""
    props.Position = props.Position or UDim2.fromOffset(12, 0)
    props.Size = props.Size or UDim2.new(1, -24, 1, 0)
    props.ZIndex = props.ZIndex or 7
    props.Parent = row
    return text(props)
end

-- key chip
local function keyChip(parent, flag, opts, padding, z)
    local chip = text({
        Class = "TextButton", Size = UDim2.fromOffset(32, 20), BackgroundTransparency = 0,
        FontFace = Fonts.Medium, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Center,
        LayoutOrder = opts.LayoutOrder or 0, ZIndex = z, Parent = parent,
    })
    paint(chip, "BackgroundColor3", "Field")
    corner(chip, 4)

    local bind = register(flag, {
        Type = "Keybind", Value = opts.Default, Mode = opts.Mode or "Toggle", Toggled = false,
        Text = opts.Text, ShowInList = opts.ShowInList, _chip = chip,
    }, opts)
    local waiting = false

    local function refresh()
        local name = waiting and "..." or keyName(bind.Value)
        chip.Text = name
        chip.Size = UDim2.fromOffset(math.max(32, measure(name, 10, Fonts.Medium).X + padding), 20)
        paint(chip, "TextColor3", waiting and "Accent" or "Chip")
    end

    function bind:SetKey(key)
        waiting = false
        self.Value = key
        Library:_set(flag, key)
        refresh()
        self:_fire(key)
    end
    function bind:Set(key) self:SetKey(key) end

    function bind:SetMode(mode)
        self.Mode = mode
        if mode == "Always" then self.Toggled = true end
    end

    -- on a toggle, Toggle mode flips the toggle; Hold and Always only gate it
    function bind:GetState()
        local gate = self._linked == nil or self._linked.Value
        if self.Mode == "Always" then return gate end
        if self.Mode == "Hold" then return gate and self.Toggled end
        if self._linked then return self._linked.Value end
        return self.Toggled
    end

    function bind:_press()
        if self.Mode == "Toggle" then
            if self._linked then self._linked:Set(not self._linked.Value) else self.Toggled = not self.Toggled end
        elseif self.Mode == "Hold" then
            self.Toggled = true
        end
        safe(opts.Pressed, self:GetState())
    end

    function bind:_release()
        if self.Mode == "Hold" then self.Toggled = false end
    end

    function bind:Save() return { key = encodeKey(self.Value), mode = self.Mode } end
    function bind:Load(data)
        if type(data) ~= "table" then return end
        self:SetKey(decodeKey(data.key))
        if data.mode then self:SetMode(data.mode) end
    end

    chip.MouseEnter:Connect(function() tween(chip, { BackgroundColor3 = Theme.FieldHover }, Motion.Fast) end)
    chip.MouseLeave:Connect(function() tween(chip, { BackgroundColor3 = Theme.Field }, Motion.Fast) end)
    chip.MouseButton1Click:Connect(function()
        if waiting then
            waiting = false
            Listening = nil
        else
            waiting = true
            Listening = bind
        end
        refresh()
    end)
    if opts.Modes ~= false then
        chip.MouseButton2Click:Connect(function()
            if popupOwnedBy(chip) then closePopup() return end
            openList(chip, chip, { "Toggle", "Hold", "Always" }, {
                Width = 92, AlignRight = true,
                Selected = function(v) return bind.Mode == v end,
                Pick = function(v) bind:SetMode(v) end,
            })
        end)
    end

    table.insert(Library._binds, bind)
    if flag then Library.Flags[flag] = bind.Value end
    refresh()
    return bind, chip
end

-- swatch
local function swatch(parent, flag, opts, z)
    local box = frame({
        Size = UDim2.fromOffset(16, 16), LayoutOrder = opts.LayoutOrder or 0, ZIndex = z, Parent = parent,
    })
    checker(box, Vector2.new(16, 16), 4, z, 4)
    local face = new("Frame", {
        Size = UDim2.fromScale(1, 1), BackgroundColor3 = opts.Default or Color3.new(1, 1, 1),
        BackgroundTransparency = opts.Transparency or 0, BorderSizePixel = 0, ZIndex = z, Parent = box,
    })
    corner(face, 4)
    local button = hit(box, { ZIndex = z + 1 })

    local obj = register(flag, {
        Type = "Color", Value = face.BackgroundColor3, Transparency = face.BackgroundTransparency,
    }, opts)

    function obj:Set(colour, transparency, silent)
        self.Value = colour or self.Value
        if transparency ~= nil then self.Transparency = transparency end
        face.BackgroundColor3, face.BackgroundTransparency = self.Value, self.Transparency
        Library:_set(flag, self.Value)
        if not silent then self:_fire(self.Value, self.Transparency) end
    end
    function obj:Save() return { hex = hex(self.Value), alpha = self.Transparency } end
    function obj:Load(data)
        if type(data) ~= "table" then return end
        self:Set(fromHex(data.hex), tonumber(data.alpha))
    end

    button.MouseButton1Click:Connect(function()
        if popupOwnedBy(box) then closePopup() return end
        openPicker(box, box,
            function() return obj.Value, obj.Transparency end,
            function(c, a) obj:Set(c, opts.Transparency ~= nil and a or nil) end,
            opts.Transparency ~= nil)
    end)

    if flag then Library.Flags[flag] = obj.Value end
    return obj, box
end

-- toggle
function Panel:AddToggle(flag, opts)
    flag, opts = args(flag, opts)
    local row = self:_row(32, opts)
    local box, face = bordered(row, {
        Position = UDim2.fromOffset(12, 8), Size = UDim2.fromOffset(16, 16), ZIndex = 7,
    }, "CheckOff", "CheckEdge", 3)
    local mark = icon(box, "check", 13, "CheckInk", 3.5, 9)
    mark.Frame.Position = UDim2.fromOffset(1.5, 1.5)
    local name = rowText(row, opts.Text, {
        Position = UDim2.fromOffset(38, 0), Size = UDim2.new(1, -50, 1, 0),
    })
    local clicker = hit(row, { ZIndex = 8 })

    local extras = frame({
        AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 0), Size = UDim2.fromOffset(0, 32),
        AutomaticSize = Enum.AutomaticSize.X, ZIndex = 9, Parent = row,
    })
    list(extras, true, 8, Enum.HorizontalAlignment.Right, Enum.VerticalAlignment.Center)
    local extraCount = 0

    local toggle = register(flag, { Type = "Toggle", Value = false, Text = opts.Text }, opts)

    function toggle:Set(v, silent)
        v = v and true or false
        local changed = v ~= self.Value
        self.Value = v
        Library:_set(flag, v)
        paint(box, "BackgroundColor3", v and "Accent" or "CheckEdge")
        tween(face, { BackgroundTransparency = v and 1 or 0 }, Motion.Fast)
        mark:SetTransparency(v and 0 or 1, Motion.Fast)
        paint(name, "TextColor3", v and "Label" or "TextOff")
        if changed and not silent then self:_fire(v) end
    end
    function toggle:Save() return self.Value end
    function toggle:Load(v) self:Set(v) end

    clicker.MouseButton1Click:Connect(function() toggle:Set(not toggle.Value) end)

    local function nextOrder()
        extraCount += 1
        return -extraCount
    end

    function toggle:AddKeybind(bflag, bopts)
        bflag, bopts = args(bflag, bopts)
        bopts.Text = bopts.Text or opts.Text
        bopts.LayoutOrder = nextOrder()
        local bind = keyChip(extras, bflag, bopts, 18, 10)
        bind._linked = self
        return self
    end

    function toggle:AddColor(cflag, copts)
        cflag, copts = args(cflag, copts)
        copts.LayoutOrder = nextOrder()
        swatch(extras, cflag, copts, 10)
        return self
    end

    function toggle:AddSettings(sopts)
        sopts = sopts or {}
        local gear = hit(extras, { Size = UDim2.fromOffset(18, 18), LayoutOrder = nextOrder(), ZIndex = 10 })
        local glyph = icon(gear, "settings", 13, "IconDim", 2, 11)
        glyph.Frame.Position = UDim2.fromOffset(2.5, 2.5)
        gear.MouseEnter:Connect(function() glyph:SetColor("Icon") end)
        gear.MouseLeave:Connect(function() if not popupOwnedBy(gear) then glyph:SetColor("IconDim") end end)

        local width = sopts.Width or 260
        -- kept visible at zero height so the panel inside gets measured before the first open
        local wrap = frame({
            Size = UDim2.fromOffset(width, 0), ClipsDescendants = true, ZIndex = 50, Parent = TopGui,
        })
        hit(wrap, { ZIndex = 50 })
        local inner = frame({
            Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, ZIndex = 50, Parent = wrap,
        })
        local panel = Panel.new(inner, { Title = sopts.Title or opts.Text }, 0)

        gear.MouseButton1Click:Connect(function()
            if popupOwnedBy(gear) then closePopup() return end
            local height = inner.AbsoluteSize.Y / pxScale() + 2
            placePopup(wrap, gear, width, height, 6, true)
            wrap.Visible = true
            openPopup(wrap, gear, height, function() glyph:SetColor("IconDim") end)
            glyph:SetColor("Icon")
        end)
        return panel
    end

    toggle:Set(opts.Default, true)
    if opts.Default then safe(opts.Callback, true) end
    return toggle
end

-- slider
local function sliderTrack(row)
    local track = fill(row, "Track", {
        Position = UDim2.fromOffset(16, 31), Size = UDim2.new(1, -33, 0, 4), ZIndex = 7,
    })
    corner(track, FULL)
    local bar = fill(track, "Accent", { Size = UDim2.fromScale(0, 1), ZIndex = 7 })
    corner(bar, FULL)
    local function knob()
        local k = new("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromOffset(10, 10),
            BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 8, Parent = track,
        })
        corner(k, FULL)
        return k
    end
    return track, bar, knob
end

local function formatter(opts)
    if opts.Format then return opts.Format end
    local places = decimals(opts.Step or 1)
    local suffix = opts.Suffix or ""
    return function(v) return string.format("%." .. places .. "f", v) .. suffix end
end

function Panel:AddSlider(flag, opts)
    flag, opts = args(flag, opts)
    local min, max, step = opts.Min or 0, opts.Max or 100, opts.Step or 1
    local format = formatter(opts)
    local row = self:_row(42, opts)
    rowText(row, opts.Text, { Size = UDim2.new(1, -24, 0, 26) })
    local value = rowText(row, "", {
        Size = UDim2.new(1, -24, 0, 26), TextColor3 = Theme.Value, TextXAlignment = Enum.TextXAlignment.Right,
    })
    local track, bar, makeKnob = sliderTrack(row)
    local knob = makeKnob()
    local clicker = hit(row, { ZIndex = 9 })

    local slider = register(flag, { Type = "Slider", Value = min, Min = min, Max = max }, opts)

    function slider:Set(v, silent)
        v = math.clamp(round(tonumber(v) or min, step), min, max)
        local changed = v ~= self.Value
        self.Value = v
        Library:_set(flag, v)
        local t = (v - min) / math.max(max - min, 1e-9)
        bar.Size = UDim2.fromScale(t, 1)
        knob.Position = UDim2.fromScale(t, 0.5)
        value.Text = format(v)
        if changed and not silent then self:_fire(v) end
    end
    function slider:Save() return self.Value end
    function slider:Load(v) self:Set(v) end

    local function at(p)
        local t = math.clamp((p.X - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
        slider:Set(min + (max - min) * t)
    end
    local dragging, hovered = false, false
    local function showKnob() tween(knob, { BackgroundTransparency = (dragging or hovered) and 0 or 1 }, Motion.Fast) end
    clicker.MouseEnter:Connect(function() hovered = true showKnob() end)
    clicker.MouseLeave:Connect(function() hovered = false showKnob() end)
    clicker.InputBegan:Connect(function(input)
        if not isClick(input) then return end
        dragging = true
        showKnob()
        at(pointer(input))
        trackDrag(at, function() dragging = false showKnob() end)
    end)

    slider:Set(opts.Default or min, true)
    return slider
end

function Panel:AddRange(flag, opts)
    flag, opts = args(flag, opts)
    local min, max, step = opts.Min or 0, opts.Max or 100, opts.Step or 1
    local format = formatter(opts)
    local row = self:_row(42, opts)
    rowText(row, opts.Text, { Size = UDim2.new(1, -24, 0, 26) })
    local value = rowText(row, "", {
        Size = UDim2.new(1, -24, 0, 26), TextColor3 = Theme.Value, TextXAlignment = Enum.TextXAlignment.Right,
    })
    local track, bar, makeKnob = sliderTrack(row)
    local knobs = { makeKnob(), makeKnob() }
    local clicker = hit(row, { ZIndex = 9 })

    local range = register(flag, { Type = "Range", Value = { min, max }, Min = min, Max = max }, opts)

    function range:Set(v, silent)
        local a = math.clamp(round(tonumber(v[1]) or min, step), min, max)
        local b = math.clamp(round(tonumber(v[2]) or max, step), min, max)
        if a > b then a, b = b, a end
        self.Value = { a, b }
        Library:_set(flag, self.Value)
        local span = math.max(max - min, 1e-9)
        local ta, tb = (a - min) / span, (b - min) / span
        bar.Position, bar.Size = UDim2.fromScale(ta, 0), UDim2.fromScale(tb - ta, 1)
        knobs[1].Position, knobs[2].Position = UDim2.fromScale(ta, 0.5), UDim2.fromScale(tb, 0.5)
        value.Text = format(a) .. " – " .. format(b)
        if not silent then self:_fire(a, b) end
    end
    function range:Save() return self.Value end
    function range:Load(v) if type(v) == "table" then self:Set(v) end end

    local dragging, hovered, grabbed = false, false, 1
    local function showKnobs()
        for _, k in ipairs(knobs) do tween(k, { BackgroundTransparency = (dragging or hovered) and 0 or 1 }, Motion.Fast) end
    end
    local function valueAt(p)
        local t = math.clamp((p.X - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
        return min + (max - min) * t
    end
    clicker.MouseEnter:Connect(function() hovered = true showKnobs() end)
    clicker.MouseLeave:Connect(function() hovered = false showKnobs() end)
    clicker.InputBegan:Connect(function(input)
        if not isClick(input) then return end
        local v = valueAt(pointer(input))
        grabbed = math.abs(v - range.Value[1]) <= math.abs(v - range.Value[2]) and 1 or 2
        local function move(p)
            local nv = { range.Value[1], range.Value[2] }
            nv[grabbed] = valueAt(p)
            range:Set(nv)
        end
        dragging = true
        showKnobs()
        move(pointer(input))
        trackDrag(move, function() dragging = false showKnobs() end)
    end)

    range:Set(opts.Default or { min, max }, true)
    return range
end

-- dropdown
function Panel:AddDropdown(flag, opts)
    flag, opts = args(flag, opts)
    local inline = opts.Inline
    local row = self:_row(inline and 32 or 62, opts)
    rowText(row, opts.Text, not inline and { Size = UDim2.new(1, -24, 0, 26) } or nil)

    local props = inline
        and {
            AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 2),
            Size = UDim2.fromOffset(opts.Width or 140, 28), ZIndex = 7,
        }
        or { Position = UDim2.fromOffset(12, 31), Size = UDim2.new(1, -24, 0, 28), ZIndex = 7 }
    local box, face = bordered(row, props, "Field", "FieldBorder", 4)
    local shown = text({
        Position = UDim2.fromOffset(9, 0), Size = UDim2.new(1, -34, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd,
        TextColor3 = inline and Theme.Label or Theme.Text, ZIndex = 8, Parent = face,
    })
    local chevron = icon(face, "chevron-down", 14, "Icon", 2.3, 8)
    local spin = chevron.Frame
    spin.AnchorPoint = Vector2.new(0.5, 0.5)
    spin.Position = UDim2.new(1, -12, 0.5, 0)
    local clicker = hit(box, { ZIndex = 9 })

    local dropdown = register(flag, {
        Type = "Dropdown", Values = opts.Values or {}, Multi = opts.Multi,
    }, opts)

    local function selected(v)
        if dropdown.Multi then return table.find(dropdown.Value, v) ~= nil end
        return dropdown.Value == v
    end

    local function display()
        if not dropdown.Multi then return dropdown.Value and tostring(dropdown.Value) or "None" end
        local parts = {}
        for _, v in ipairs(dropdown.Values) do
            if selected(v) then table.insert(parts, tostring(v)) end
        end
        return #parts > 0 and table.concat(parts, ", ") or "None"
    end

    function dropdown:Set(v, silent)
        if self.Multi then
            local picked = {}
            for _, item in ipairs(type(v) == "table" and v or {}) do
                if table.find(self.Values, item) then table.insert(picked, item) end
            end
            self.Value = picked
        else
            self.Value = table.find(self.Values, v) and v or nil
        end
        Library:_set(flag, self.Value)
        shown.Text = display()
        if not silent then self:_fire(self.Value) end
    end
    function dropdown:SetValues(values)
        self.Values = values
        self:Set(self.Value, true)
    end
    function dropdown:Save() return self.Value end
    function dropdown:Load(v) self:Set(v) end

    local function setOpen(open)
        tween(spin, { Rotation = open and 180 or 0 }, Motion.Base)
        paint(box, "BackgroundColor3", open and "Accent" or "FieldBorder")
    end

    clicker.MouseEnter:Connect(function() tween(face, { BackgroundColor3 = Theme.FieldHover }, Motion.Fast) end)
    clicker.MouseLeave:Connect(function() tween(face, { BackgroundColor3 = Theme.Field }, Motion.Fast) end)
    clicker.MouseButton1Click:Connect(function()
        if popupOwnedBy(box) then closePopup() return end
        if #dropdown.Values == 0 then return end
        setOpen(true)
        openList(box, box, dropdown.Values, {
            Selected = selected,
            KeepOpen = dropdown.Multi,
            OnClose = function() setOpen(false) end,
            Pick = function(v)
                if not dropdown.Multi then return dropdown:Set(v) end
                local picked = table.clone(dropdown.Value)
                local at = table.find(picked, v)
                if at then table.remove(picked, at) else table.insert(picked, v) end
                dropdown:Set(picked)
            end,
        })
    end)

    dropdown:Set(opts.Default or (opts.Multi and {} or dropdown.Values[1]), true)
    return dropdown
end

-- keybind / colour rows
function Panel:AddKeybind(flag, opts)
    flag, opts = args(flag, opts)
    local row = self:_row(32, opts)
    rowText(row, opts.Text)
    local holder = frame({
        AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 0), Size = UDim2.fromOffset(0, 32),
        AutomaticSize = Enum.AutomaticSize.X, ZIndex = 8, Parent = row,
    })
    list(holder, true, 0, Enum.HorizontalAlignment.Right, Enum.VerticalAlignment.Center)
    return (keyChip(holder, flag, opts, 25, 8))
end

function Panel:AddColor(flag, opts)
    flag, opts = args(flag, opts)
    local row = self:_row(32, opts)
    rowText(row, opts.Text)
    local holder = frame({
        AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 0), Size = UDim2.fromOffset(16, 32),
        ZIndex = 8, Parent = row,
    })
    list(holder, true, 0, Enum.HorizontalAlignment.Right, Enum.VerticalAlignment.Center)
    return (swatch(holder, flag, opts, 8))
end

-- buttons
local BUTTON_INK = { Field = "Label", Accent = "CheckInk", Danger = "Danger" }

local function makeButton(parent, opts, props)
    local style = opts.Style or "Field"
    local faceKey = style == "Accent" and "Accent" or "Field"
    props.Text = ""
    props.Class = "TextButton"
    props.BackgroundTransparency = 0
    props.Parent = parent
    local button = text(props)
    paint(button, "BackgroundColor3", faceKey)
    corner(button, 4)

    local ink = BUTTON_INK[style] or "Label"
    local textWidth = measure(opts.Text or "", 11, Fonts.Medium).X
    local width = textWidth + (opts.Icon and 21 or 0)
    local content = frame({
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(width, 16), ZIndex = button.ZIndex + 1, Parent = button,
    })
    local glyph
    if opts.Icon then
        glyph = icon(content, opts.Icon, 13, ink, 2, button.ZIndex + 1)
        glyph.Frame.Position = UDim2.fromOffset(1, 1.5)
    end
    local caption = text({
        Position = UDim2.fromOffset(opts.Icon and 21 or 0, 0), Size = UDim2.new(0, textWidth + 2, 1, 0),
        Text = opts.Text or "", FontFace = Fonts.Medium, ZIndex = button.ZIndex + 1, Parent = content,
    })
    paint(caption, "TextColor3", ink)

    local obj = { Frame = button, Disabled = false }
    function obj:SetDisabled(off)
        self.Disabled = off and true or false
        button.Active = not self.Disabled
        caption.TextTransparency = self.Disabled and 0.55 or 0
        if glyph then glyph:SetTransparency(self.Disabled and 0.55 or 0) end
    end
    function obj:SetText(str)
        caption.Text = tostring(str)
    end

    local hoverKey = faceKey == "Accent"
        and function(t) return t.Accent:Lerp(Color3.new(1, 1, 1), 0.12) end
        or "FieldHover"
    button.MouseEnter:Connect(function() if not obj.Disabled then paint(button, "BackgroundColor3", hoverKey) end end)
    button.MouseLeave:Connect(function() paint(button, "BackgroundColor3", faceKey) end)
    button.MouseButton1Click:Connect(function()
        if obj.Disabled then return end
        safe(opts.Callback)
    end)
    obj:SetDisabled(opts.Disabled)
    return obj
end

function Panel:AddButton(opts)
    local row = self:_row(42, opts)
    return makeButton(row, opts, {
        Position = UDim2.fromOffset(12, 5), Size = UDim2.new(1, -24, 0, 30), ZIndex = 7,
    })
end

function Panel:AddButtons(buttons)
    local row = self:_row(42, buttons)
    local holder = frame({
        Position = UDim2.fromOffset(12, 5), Size = UDim2.new(1, -24, 0, 30), ZIndex = 7, Parent = row,
    })
    list(holder, true, 8)
    local n, out = #buttons, {}
    for i, opts in ipairs(buttons) do
        out[i] = makeButton(holder, opts, {
            Size = UDim2.new(1 / n, -8 * (n - 1) / n, 1, 0), LayoutOrder = i, ZIndex = 7,
        })
    end
    return table.unpack(out)
end

-- input
function Panel:AddInput(flag, opts)
    flag, opts = args(flag, opts)
    local titled = opts.Text ~= nil
    local row = self:_row(titled and 62 or 46, opts)
    if titled then rowText(row, opts.Text, { Size = UDim2.new(1, -24, 0, 26) }) end
    local edge, face = bordered(row, {
        Position = UDim2.fromOffset(12, titled and 31 or 5), Size = UDim2.new(1, -24, 0, titled and 28 or 30), ZIndex = 7,
    }, "Field", "FieldBorder", 4)
    local left = 10
    if opts.Icon then
        local glyph = icon(face, opts.Icon, 13, "Hint", 2, 8)
        glyph.Frame.AnchorPoint = Vector2.new(0.5, 0.5)
        glyph.Frame.Position = UDim2.new(0, 14.5, 0.5, 0)
        left = 29
    end
    local box = text({
        Class = "TextBox", Position = UDim2.fromOffset(left, 0), Size = UDim2.new(1, -left - 10, 1, 0),
        Text = opts.Default or "", PlaceholderText = opts.Placeholder or "", PlaceholderColor3 = Theme.Hint,
        TextColor3 = Theme.Text, ClipsDescendants = true, ZIndex = 8, Parent = face,
    })

    local input = register(flag, { Type = "Input", Value = box.Text, Box = box }, opts)

    function input:Set(v, silent)
        v = tostring(v or "")
        if opts.Numeric then v = v:gsub("[^%d%.%-]", "") end
        if opts.MaxLength then v = v:sub(1, opts.MaxLength) end
        self.Value = v
        if box.Text ~= v then box.Text = v end
        Library:_set(flag, v)
        if not silent then self:_fire(v) end
    end
    function input:Save() return self.Value end
    function input:Load(v) self:Set(v) end

    box.Focused:Connect(function() paint(edge, "BackgroundColor3", "Accent") end)
    box.FocusLost:Connect(function(enter)
        paint(edge, "BackgroundColor3", "FieldBorder")
        if opts.Finished then input:Set(box.Text) end
        if enter then safe(opts.Submitted, box.Text) end
    end)
    if not opts.Finished then
        box:GetPropertyChangedSignal("Text"):Connect(function()
            if box.Text ~= input.Value then input:Set(box.Text) end
        end)
    end

    input:Set(box.Text, true)
    return input
end

-- label / custom
function Panel:AddLabel(str, opts)
    opts = opts or {}
    local row = self:_row(20, opts)
    local caption = rowText(row, str, {
        TextColor3 = opts.Color or Theme.Note, TextWrapped = opts.Wrap and true or false,
    })
    if opts.Wrap then
        row.AutomaticSize = Enum.AutomaticSize.Y
        caption.Size = UDim2.new(1, -24, 0, 0)
        caption.AutomaticSize = Enum.AutomaticSize.Y
        caption.TextYAlignment = Enum.TextYAlignment.Top
        pad(row, 0, 3, 0, 4)
    end
    local obj = { Frame = row, Label = caption }
    function obj:SetText(s) caption.Text = tostring(s) end
    function obj:SetVisible(on) row.Visible = on end
    return obj
end

function Panel:AddCustom(height)
    return self:_row(height or 32)
end

-- configs
local function configDir() return Library.Folder .. "/configs" end
local function configPath(name) return configDir() .. "/" .. name .. ".json" end

local function cleanName(name)
    name = tostring(name or ""):gsub("[^%w%s%-_]", ""):gsub("^%s+", ""):gsub("%s+$", "")
    return name
end

function Library:SaveConfig(name)
    name = cleanName(name)
    if name == "" then return false, "give the config a name first" end
    local data = {}
    for flag, option in pairs(self.Options) do
        if option.Save and not option.NoSave then data[flag] = option:Save() end
    end
    if not writeJson(configPath(name), data) then return false, "this executor can't write files" end
    return true
end

function Library:LoadConfig(name)
    local data = readJson(configPath(cleanName(name)))
    if not data then return false, "couldn't read that config" end
    for flag, value in pairs(data) do
        local option = self.Options[flag]
        if option and option.Load and not option.NoSave then pcall(option.Load, option, value) end
    end
    return true
end

function Library:DeleteConfig(name)
    local path = configPath(cleanName(name))
    if not (canFile and delfile and isfile(path)) then return false end
    return (pcall(delfile, path))
end

function Library:ListConfigs()
    local out = {}
    if not (canFile and listfiles and isfolder and isfolder(configDir())) then return out end
    for _, file in ipairs(listfiles(configDir())) do
        local name = file:gsub("\\", "/"):match("([^/]+)%.json$")
        if name then table.insert(out, name) end
    end
    table.sort(out)
    return out
end

function Library:SetAutoload(name)
    return writeJson(self.Folder .. "/autoload.json", { name = name and cleanName(name) or nil })
end

function Library:GetAutoload()
    local data = readJson(self.Folder .. "/autoload.json")
    return data and data.name or nil
end

function Library:LoadAutoload()
    local name = self:GetAutoload()
    if name then self:LoadConfig(name) end
    return name
end

-- unload
function Library:OnUnload(fn) table.insert(self._onUnload, fn) return fn end

function Library:Unload()
    if self.Unloaded then return end
    self.Unloaded = true
    for _, fn in ipairs(self._onUnload) do pcall(fn) end
    for _, c in ipairs(self._conns) do pcall(function() c:Disconnect() end) end
    MainGui:Destroy()
    TopGui:Destroy()
    if env.KittywareUI == self then env.KittywareUI = nil end
end

-- settings pages
local SCALES = { "90%", "100%", "110%", "125%" }

function Window:AddSettings(opts)
    opts = opts or {}
    local window = self

    -- configs
    local configs = self:AddPage({ Name = "Configs", Icon = "folder" })
    local listPanel = configs:AddPanel({ Title = "Configs", Side = 1 })
    local manage = configs:AddPanel({ Title = "Manage", Side = 2 })

    local entries = frame({
        Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, ZIndex = 6,
        Parent = listPanel.Rows,
    })
    entries.LayoutOrder = 1
    list(entries)
    local empty = listPanel:AddLabel("No configs saved yet.")
    empty.Frame.LayoutOrder = 2

    local nameInput = manage:AddInput({ Placeholder = "Config name", Icon = "save", NoSave = true })
    local selectedName

    local load, delete
    local function selectName(name)
        selectedName = name
        local exists = name and table.find(Library:ListConfigs(), name) ~= nil
        load:SetDisabled(not exists)
        delete:SetDisabled(not exists)
    end

    local refresh
    local function rowFor(name, order, autoload)
        local row = hit(entries, { Size = UDim2.new(1, 0, 0, 28), LayoutOrder = order, ZIndex = 7 })
        local tint = fill(row, "Accent", {
            Position = UDim2.fromOffset(6, 2), Size = UDim2.new(1, -12, 1, -4), BackgroundTransparency = 1,
            ZIndex = 7,
        })
        corner(tint, 4)
        local caption = text({
            Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -60, 1, 0), Text = name, ZIndex = 8,
            Parent = row,
        })
        paint(caption, "TextColor3", name == selectedName and "Accent" or "Label")
        if name == selectedName then tint.BackgroundTransparency = 0.9 end
        if autoload then
            text({
                AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 0), Size = UDim2.new(0, 60, 1, 0),
                Text = "autoload", TextSize = 10, TextColor3 = Theme.Hint, TextXAlignment = Enum.TextXAlignment.Right,
                ZIndex = 8, Parent = row,
            })
        end
        row.MouseButton1Click:Connect(function()
            nameInput:Set(name)
            selectName(name)
            refresh()
        end)
    end

    refresh = function()
        for _, child in ipairs(entries:GetChildren()) do
            if child:IsA("GuiObject") then child:Destroy() end
        end
        local names, auto = Library:ListConfigs(), Library:GetAutoload()
        for i, name in ipairs(names) do rowFor(name, i, name == auto) end
        empty:SetVisible(#names == 0)
        selectName(selectedName)
    end

    manage:AddButton({ Text = "Save", Icon = "save", Style = "Accent", Callback = function()
        local ok, err = Library:SaveConfig(nameInput.Value)
        if ok then
            selectedName = cleanName(nameInput.Value)
            Library:Notify("Saved " .. selectedName)
            refresh()
        else
            Library:Notify(err)
        end
    end })
    load, delete = manage:AddButtons({
        { Text = "Load", Icon = "download", Callback = function()
            if selectedName and Library:LoadConfig(selectedName) then Library:Notify("Loaded " .. selectedName) end
        end },
        { Text = "Delete", Icon = "trash", Callback = function()
            if selectedName and Library:DeleteConfig(selectedName) then
                Library:Notify("Deleted " .. selectedName)
                selectedName = nil
                nameInput:Set("")
                refresh()
            end
        end },
    })
    manage:AddButtons({
        { Text = "Refresh", Icon = "refresh", Callback = function() refresh() end },
        { Text = "Autoload", Icon = "pin", Callback = function()
            if not selectedName then return Library:Notify("Pick a config first") end
            local current = Library:GetAutoload()
            local name = current ~= selectedName and selectedName or nil
            Library:SetAutoload(name)
            Library:Notify(name and ("Autoloading " .. name) or "Autoload cleared")
            refresh()
        end },
    })
    nameInput:OnChanged(function(v) selectName(cleanName(v)) end)
    refresh()

    -- settings
    local settings = self:AddPage({ Name = "Settings", Icon = "settings" })
    local interface = settings:AddPanel({ Title = "Interface", Side = 1 })
    local accent = settings:AddPanel({ Title = "Accent", Side = 2 })
    local about = settings:AddPanel({ Title = "About", Side = 2 })

    interface:AddKeybind("ui_menu_key", {
        Text = "Menu key", Default = Library.MenuKey, Modes = false, ShowInList = false,
        Callback = function(key) Library.MenuKey = key or Enum.KeyCode.Unknown end,
    })
    interface:AddDropdown("ui_scale", {
        Text = "UI scale", Values = SCALES, Default = "100%", Inline = true,
        Callback = function(v) Library:SetScale((tonumber(v:match("%d+")) or 100) / 100) end,
    })
    interface:AddToggle("ui_animations", {
        Text = "Animations", Default = true, Callback = function(on) Library.Animations = on end,
    })
    interface:AddToggle("ui_watermark", {
        Text = "Watermark", Default = opts.Watermark or false, Callback = function(on) Library:SetWatermark(on) end,
    })
    interface:AddToggle("ui_keybinds", {
        Text = "Keybind list", Default = opts.KeybindList or false, Callback = function(on) Library:SetKeybindList(on) end,
    })
    interface:AddToggle("ui_notifications", {
        Text = "Notifications", Default = true, Callback = function(on) Library.Notifications = on end,
    })

    local accentColor = accent:AddColor("ui_accent", {
        Text = "Accent color", Default = Theme.Accent,
        Callback = function(c) Library:SetAccent(c) end,
    })

    -- selected dot: a thin lighter ring, a dark gap, then the dot, all solid circles so the edges stay smooth
    local dots = accent:AddCustom(30)
    local marks = {}
    local function circle(x, size, colour, z, parent)
        local c = new("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, 14), Size = UDim2.fromOffset(size, size),
            BackgroundColor3 = colour, BorderSizePixel = 0, ZIndex = z, Parent = parent,
        })
        corner(c, FULL)
        return c
    end
    local function markDot()
        local preset = table.find(Library.Accents, Theme.Accent) ~= nil
        for i, m in ipairs(marks) do
            local on = (m.custom and not preset) or Library.Accents[i] == Theme.Accent
            if on and not m.ring.Visible then
                m.pop.Scale = 0.7
                tween(m.pop, { Scale = 1 }, Motion.Slow, Enum.EasingStyle.Back)
            end
            m.ring.Visible = on
        end
    end
    local function selectionRing(x)
        local ring = circle(x, 23, Theme.Accent, 7, dots)
        paint(ring, "BackgroundColor3", function(t) return t.Accent:Lerp(Color3.new(1, 1, 1), 0.22) end)
        ring.Visible = false
        local gap = circle(0, 20, rgb(14, 14, 14), 7, ring)
        gap.Position = UDim2.fromScale(0.5, 0.5)
        return ring
    end
    local function dotButton(x)
        return hit(dots, {
            AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, 14), Size = UDim2.fromOffset(24, 24),
            ZIndex = 10,
        })
    end

    for i, colour in ipairs(Library.Accents) do
        local x = 20.5 + (i - 1) * 28
        local ring = selectionRing(x)
        circle(x, 16, colour, 8, dots)
        marks[i] = { ring = ring, pop = new("UIScale", { Parent = ring }) }
        dotButton(x).MouseButton1Click:Connect(function() accentColor:Set(colour) end)
    end

    -- custom: a hue dot with the current accent in the middle, opens the picker. it takes the ring
    -- whenever the accent isn't one of the presets
    do
        local x = 20.5 + #Library.Accents * 28
        local ring = selectionRing(x)
        local wheel = circle(x, 16, Color3.new(1, 1, 1), 8, dots)
        local hues = {}
        for k = 0, 6 do table.insert(hues, ColorSequenceKeypoint.new(k / 6, Color3.fromHSV(k / 6 % 1, 0.75, 1))) end
        new("UIGradient", { Color = ColorSequence.new(hues), Rotation = 45, Parent = wheel })
        local middle = circle(0, 7, Theme.Accent, 9, wheel)
        middle.Position = UDim2.fromScale(0.5, 0.5)
        paint(middle, "BackgroundColor3", "Accent")
        stroke(middle, "Panel", 1.5)
        table.insert(marks, { ring = ring, pop = new("UIScale", { Parent = ring }), custom = true })

        -- a drag fires many times a frame and every accent change repaints the whole ui, so batch them
        local pending = nil
        local function apply(c)
            if c == Theme.Accent then return end
            local queued = pending ~= nil
            pending = c
            if queued then return end
            task.defer(function()
                local latest = pending
                pending = nil
                accentColor:Set(latest)
            end)
        end

        local button = dotButton(x)
        button.MouseButton1Click:Connect(function()
            if popupOwnedBy(button) then closePopup() return end
            openPicker(button, button, function() return Theme.Accent, 0 end, apply, false)
        end)
    end
    Library:OnTheme(markDot)
    markDot()

    about:AddButton({ Text = opts.UnloadText or "Unload", Icon = "power", Style = "Danger", Callback = function()
        Library:Unload()
    end })

    return configs, settings
end

return Library
end)()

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
Library:Notify("Kittyware loaded, " .. Library.KeyName(Library.MenuKey) .. " hides the menu")
