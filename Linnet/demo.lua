local Players = game:GetService("Players")

local Library = (function()
-- linnet.gg ui - yari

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
if env.LinnetUI and env.LinnetUI.Unload then
    pcall(function() env.LinnetUI:Unload() end)
end

local Library = {
    Version       = "1.0.0",
    Folder        = "linnet",
    Flags         = {},
    Options       = {},
    Animations    = true,
    Notifications = true,
    Scale         = 1,
    BaseScale     = 1.15,
    MenuKey       = Enum.KeyCode.Insert,
    Unloaded      = false,
    Windows       = {},
    _conns        = {},
    _onUnload     = {},
    _onTheme      = {},
    _binds        = {},
    _deps         = {},
}
env.LinnetUI = Library

-- theme
local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end

local Theme = {
    Accent      = rgb(244, 145, 210),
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
    rgb(244, 145, 210),
    rgb(167, 141, 251),
    rgb(94, 167, 254),
    rgb(50, 212, 153),
    rgb(246, 158, 12),
    rgb(228, 228, 228),
}

local function hsv(h, s, v) return Color3.fromHSV(h, math.clamp(s, 0, 1), math.clamp(v, 0, 1)) end

local function derive()
    local h, s = Theme.Accent:ToHSV()
    Theme.CheckInk  = Theme.Accent:Lerp(rgb(16, 0, 10), 0.92)
    Theme.GemFill   = hsv(h, math.min(0.77, s * 1.9), 0.56)
    Theme.GemLine   = hsv(h, math.min(0.79, s * 1.95), 0.42)
    Theme.LogoFill  = Theme.Accent:Lerp(rgb(255, 255, 255), 0.12)
    Theme.LogoLine  = Theme.Accent:Lerp(rgb(60, 10, 40), 0.3)
    Theme.Muted     = Theme.Accent:Lerp(rgb(110, 110, 110), 0.63)
end
derive()

local painted = setmetatable({}, { __mode = "k" })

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
        for prop, key in pairs(props) do
            pcall(function() inst[prop] = type(key) == "function" and key(Theme) or Theme[key] end)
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
        if not ok then warn("[linnet] callback error: " .. tostring(err)) end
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

local MainGui = makeGui("linnet", 9000)
local TopGui = makeGui("linnet.top", 9001)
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

-- generated by tools/assets.py from the icon paths and gem table, don't edit by hand

-- assets
local ASSET_PNG = {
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
    ["footgem1"] = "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",
    ["footgem2"] = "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",
    ["gem1"] = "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",
    ["gem10"] = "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",
    ["gem11"] = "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",
    ["gem12"] = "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",
    ["gem13"] = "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",
    ["gem14"] = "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",
    ["gem15"] = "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",
    ["gem16"] = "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",
    ["gem2"] = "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",
    ["gem3"] = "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",
    ["gem4"] = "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",
    ["gem5"] = "iVBORw0KGgoAAAANSUhEUgAAAGAAAABXCAYAAAD750AtAAAMEUlEQVR42u1da2wbWRX+7IwzdW0naeo0SZsHSfoITaUk5bGAAAkkhBBCIFYgKAiEEOIh1IqVEAIEKAXBsovESgiJRQghpC0sixYtICgrpLLQZVk1btPEj6RN7SSOY6eJEzdx4tjjBz88tux779gznms7aX2k/OjMeDpzvjPnfudx7zVcu3YNDamfGBsqaADQAKAhDQAaADyi0gXgAwC+BeAFAPMAMgD+AECsxQMIj5CyewCcBzBe8NencO3HAPQDuADgXgMA7TJAKPo8gG6N93grgFdkEP7dAEBZThPKHgfQweneJ2QQPgXgSgMA4GyBReeU3ab3ps3NzbBarbBarQgEAkilUuQlz8lgPP0oATDKsGyr3puKophXts1mg9VqxaFDh/Lnjx07Brfbjd3dXfKnT8njyCWeL2nYB6kII8Oqx3mwkEOHDlHKFsXyt00kEvB4PNjc3GSdflEeF+IHEQCRYdXnedFhu92OlpaWvNKbm5t13W92dhahUIh16nUZBO9+dkFWhrJHedz48OHDsFqtWF9fRzqdzh9fX1+HIAjo6+vj8gLDw8MQRRGLi4vkqcdkZqSbIfEE4D2EKznLLVrq6spbtdVqhSAIeYU7nc6ia0OhEEwmE4aGhvjw2YEBiKKIO3fuKDGkCwB+V08AjABeBfA23Z+MPCCur6/nj1ksFgwPDyu6nDNnzmBubq7ouN/vh8lk4vYlHD9+HKIowu12sxjSFXlwfrpeADyhVfkGgyE/KBYOkul0GtevX6eUXEq6u7uRTCZx715xwOr1emEymdDd3c0FhKNHj2JsbAwej4crQ+IBwMVSJ5uamihFW61sNhkOh5HJZKgXLye9vb2QJAlLS0tFx+fm5iAIAjo6+MRlNpstDwKDIV2U3dIFAIlaAfAVAL2FB9ra2oqUbbFYVN+s0PUAgNlsRktLi6rfDg4OQpIkBIPBouNutxujo6Noa2vjAkJzczNGR0eVGNLjBYOztxbZ0EukwsbGxnDy5El0dXVpUn4mk0E4HNbkfkg5c+YM9ZtMJgO3242dnR2uFG94eBj9/f2sU4/Jg/O7qw3A5+Q8TF56enoqvlk4HKYGODXuh5SRkRG0trZSgZXL5UIikeAKwsDAAE6fPg2FzOsrAD5ZTQAukiH+iRMnKr4Z6X5EUazIbRgMBoyMjFBf3+7uLlwuFzXG8GBI586dQ1NTE+v0FQBfrwYAnwAwVkSKdSg/9wXocT+knz579iwVCT948AAul4t7xGm32zE2NobDhw+zTj8F4BneABRZvyAIutzPxsYGJEniBkAufhgZGYHBYKC+NDJu4MmQjhw5ojRW/pFFeioB4MMA3k76fqPRyM39mEwmpRfRJK2trRgZGaGOB4NBeL1eLopPpVKIRCJYXl6G1+stNc48DuBnPGhokfUbjUbd7ocEQK/1q4mWl5aWNOeNJElCNBrN/21vb7OCMpRJsesC4H0A3ktav8lkqlhBkUiEshqeAOSiZUmSKKsvFS0nEokiRUejUcRiMb2P8pJeAKhQm7f1C4JQEf0sJ319fZAkCX6/n4qWTSYTDAZDXtHRaBR7e3u8H8ED4Md6AHgngA+SyldT4NACQDWUn5OhoSEkk0kqWiYzqpVILuVis9kgSRJWV1fJSyb0piKonI8e5pOjhaSl8XQ/sVisyKqj0SiXYEwQBCqZmIs7Njc3cfv2bfInfwfwvB4A3oRsr0yRXzWbzVy5v9ForPgL2N3dLVL29vY2ksmkbmWbTKYiZdtstpLvzSjeAMBlvcm4i7x9v5L7UUNnCy06p2xGnh56CvY5ZRcW7MtJMBhEJBIhD/8CwP/0APBGAJ8pPNDZ2amYUlYrLArHcj+kVUej0aIyJHQU7Avdn91ux7lz5yq+XyaTYVl/TMn3awHgUjWsn3Q/QDaburKyUqRsHrkbs9lM1SOcTmcRAFosnSULCwss5jQBIKQHgDcA+CKr80Bv9Ei6HwC4efMmeBXsC/02K04hlaUHgFgsxrJ+Ju3UCoBu5pNMJikXwis3b7FYKGXnCvblDIBkQ3oA0DrwqgWgk3Q/7e3tJVPEuVC90G9rDNVRqmBPUj+FFHBZYQVZlQKwubnJqoxdBfB7vQBcJJN1hb4/F6oXKptDqA6DwUAp22azUVlNPcITAAXrn9BbE7aR7qetrQ3b29sIBoPVCtUxPDyMrq4uVFvIZzeZTKpcFw/aqRaAS2QjbCQSYf1nmkJ10qpv3LhRdI3P50NHR0fFrkXLoKnX+kvQzsvQ2ZYilGs1URM9kgENq1o0MDAAn8+X/3c8HofX68WpU6dq+gVUAsDi4iLLC1wGENQLwLugYYJDYW99zsLVpij6+/uxtraGaDSaPxYIBNDR0cGtjUQNAFpTKrFYDAsLC+ThWQBP8mjM8sgT1Qxae+tRYWfBzMwM5YrGx8f37Regd+AtV5IMIVt2XCFPxONx7O3tob29HXa7Xbfyc/kfsiDy4MEDKm/PSyRJopJ0Wt5DL+1UWxP+C4A3A/gzeWJnZwe3bt3C8vIyePbXkCzE5/NVhWnppaB6gi6tXRFB+Uv4Luvk/Pw8PB4Plyxkc3MzBgYGio6l0+miAXo/AFCCdr5WzYna30d2MvMSeWJ1dRWTk5O66GlhkEd2QqyurmJtba2qAIiiqCoFzot2VtqWchXZosyLLEYwNTVFdSZX6opI4f0VVDoA86KdevqC1pHtbfkm66TX64XL5dJVhWppaUFvby9V6eIJQiUA8KSdPBqznkS2PYWawr+2tobJyUlsbGxU/ECDg4MUL19cXMT29nbdAOBJO3m1Jv5TZknPs15wenpa6aFVJeOq6Yq0piF4006e3dERZJt0md2/Pp8PTqezoi6EY8eOUbNaNjY2qHYSrZJIJKhyZjkAeNPOaixX8xNkZ0jOsYruDoeDWX5U44rIFLTX66WaePVYf7k0RCgUYjG8Z/XQzmqtF/QvmSU9x4qeZ2ZmWIMYytVxSVckSZIuV6QlBshkMqxn3uPl+6uxYNMOgE8D+BoUitYzMzOIx+Oa2gltNlvRsZWVFaUlBLgm4RRo54Re2lmLFbOeQbaN0cXqhHA4HMyCfClXxKK81WRA1aSdtVqy7FXZJf2GNRA6nU7VruTIkSM4fvw4yF6hSgI/tQBUe+Ct1ZpxcWQn8n1V6SWnp6dVJdwGBwep1hKv16u5Bq0GgEgkwqKd/4CO5QjqvWjfz5GdST8FxtQkh8NRNt8jCAIXV6QGAAWyMIEDvmri63Lg9isw8vMul6usMru7u9He3k5F3vfv31etfLLLjgSgFrSznstWpgB8AcCXWCeXlpZw+/btkm5F6StQ075YjoKWoJ2X8ZCtG/qs/DVMssJ+h8OhaNVWq5Wanb63t6fKFZEAGI3GosklJbKdKw/jwq0OAG9BtpgBspXR7XZTq5+gIGVNdlj4/X5sbW1V7P9L0M4f4SFfOffLAD4PgMph+/1+TE1NMVsbKxmQSyXhakk79+PSxb+WY4bXWJTQ4XBQ863sdjs6OzupawOBgOYvoNa0c7+uHT0N4B1gTGROpVLweDyYn5+nvgKylFhqorQSALWmnft98e6LAD4r11qLZHl5Gbdu3cq3touiSLmiVCrFdEXpdJrKQZnN5rrQzoOwevpvZZb0HzBmVTocjrzL6OnpoZamCYVCVPpbiYLWg3YelOXr3cguePRTljXPzs7i7t27qgdkFgDhcLgutPOg7R/wBLILZ1MF4UAggJs3b6KpqYmatbOzs1Nk3aSiBUFgWf9cLWjnQdzA4YrMkqglfre2tuBwOGCxWKgZ+wsLC/nxQmUWdAKNHTQU5S6yi4Q8BUblam5ujjnBO+eKSAAKu7FrTTsP+hYm3wDwcQBUSWxlZYWqnoXDYYRCITUp78to7CGjWl6QXdLLYEzqBqM7owwAvwTw3wYA2sQH4P0Afljuwng8Xqo1Jl4v3/+w7KL0bQAfBXC/wt9P1Jp2PozbWP1JDtz+pvF3daGdD+s+Yn5kF5PSMpheRmMjN+7yPQAfUuFWXq7WrkiNnfSAv8os6aUyvh8NAKonIQAfAfCd/UY7H7W9JH+A7PSqXBfYpAIodZNHYS/JqwAGkd3e0IfGbqp1Dd7QAKAhDQAaADQkL/8Hr0nBxvB4OYMAAAAASUVORK5CYII=",
    ["gem6"] = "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",
    ["gem7"] = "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",
    ["gem8"] = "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",
    ["gem9"] = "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",
    ["globe"] = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAAEcUlEQVR42u1bTWhTQRD+nlhKQYwBkVCwBK+2UAsloAWhWjx4UfDn5lkhLT16kaIieLDorTeFnKo5FXoy8SDUgyhRMKU3qSmVgIcaKRbrYTx0A+F1ZnfeTxI1b+Bdlv1mZr+d3bezPx4RoZflAHpcDnbBZhbAIIA0gAFTtgNgC8BXAOv/EwEZAFMAJgCMAxgG0OfA/AZQBfAOwAqAEoB6uxz02jAH9AO4AeA6gHMx6XwF4DmAAoBffysBGQCzAG4BONymDvsBYAHAk9iigoji+OaIaJc6J7vGZmTfoyq4SERr1D1ZMz50hYCHARz9QkT1APXrBqOVh50kIEVEywqnvhHRPBHliOipUKdqPk6eGuy80eWSZeNbWwnIElFF0dvTROQZzGVL3dPmk+Sy0eEZna6oqBgf20JAVjHe77U0vPl9EupOt9SZFup88unyjA3XvJCNm4CUo+ffm3D14/JC/ZdM3ZdC3TxTN2ds2iIhFScBtjFfYHodRHSQiDYFzChTf1Sou2l0gYmGgmNOiIUA22w/b8HNCJjHFsxjATNjwcxH+Tto/vNhGg8iWmUwP4nomAVzzNTxy6rDlo2Ei1EIWLOEvQ13RcA9UETcAwF7xYErWCbFUATMWSY8z+FMUcAOKQgYErBFB86zTIxzQQnIWNb2OYcjaQH3LMAv95mgI+3A5Sy5Q4bDSDtCs0Lefh/AW0d+dVUoXwyQoy0G1N2Ut8ZHv/SZNqmywX4iaggrPE/Re1z410IsuWshhkFzKHArxoZpmzMCbgj5/CMAms0DbhNkKUSmvqTUva9Pja9+OWza5oyAspDYaHr/jDAGL4WIgEuCrjPKKOASqLIrAjICywVl748J5eUQEVAOaMMfBQUhgjK2bfEpQeELpdOnmLIKgO0QBGwbrMZGEJ+nbARMMICaYuZvyihT9jHCjt1HpQ3pj1BjyidsBIwzgNcBHD7RAQJOBMBzvo/bCBhmAO+Uxo4ASAkRFFY4bMrY0gjn+7BEQFZY/KwqjR0XyjciELAR0JbG9z7T1n0nQ4OCkpvmCyu323A+cCcifrB5BNdKQDrk8hMhl8bd1JnmhsBADx0KDyTH4wwBOz3U7h1uEtwSKhcjjs1iG8Z7VJ+2uGQoKyQfk8rkZUTAj0U4fhsTdI4o8ZMCPsslQ+vmcoJfTnbon92OtcVJ4QLGujQJVl1LR4t8B9BgyociEMBhG8aWRjjfq7alMLd0PBvA4c8RkhdtcvU5AP6sa3nsJ2BF6IVcB7K3uLPLnBBBKzYCSoKya0qjH4QNjEMhGn9I2Pz4oMRLPpdsBNSxdyEJzD6hpzBaEcrPhyDgfEAbreKx+397bau7Lko+Z8qOAsgrDL8R1hNhboudE/7fbxTYvPHZ3bZkW3y//MLeVTRuMryrYL8k/M8vBOj9C8IaoKTA3hUmvwX2jmGvH40lh6PJ8XhyQSK5IpNckkquySUXJZOrssll6eS6fPJgojefzPT8o6k4CUCvP5tLHk7iH3w62w0Cktfjf5P8AfGBQN2Z17+XAAAAAElFTkSuQmCC",
    ["layers"] = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAAFh0lEQVR42u2bf2iWVRTHvyun/SGtRZDbtPJX0h/pJrHKKCpngf2yMqYzUGmZi2wWVFRUkP0YFWlWWiYoWVRQzopQDANLDZSUhNJlFM7KIjcXRGoln/7wDl4enud973l+vO877MCF8e557j33PPd+7/mec24FoJNZTtFJLoNKOPZESee6v/dL2nkyGGCEpLslzZV0duB/v0laJWmZpANF0wgoRpsIrMRf3nDvZK5b1gNcC6wjvqxzfQw4A9wObCU92QrMykLXihSPwSGS2tweH5vRjt3nMGK5pGPlggHDgaeBw4Yv+i2wAKhybYH7zVcOuzHrSrkFGoAVxqW8GZiRp88Z7hmLrADqi2mAKUCnUckPgMmGMSa7dyzS6XTLzAAtwBajUq8B4xOssvGuD4t84XRNxQCVQDvQZVDgELAIqEkRrWtcnz0GPfY63SvjGKAGeAroNQ54LzAow3O70o2x16BXT74PEjZIK/C3ccnNLJJHmdtmurF95R9gfiEDTDd0uBZoKsHEw0B5rUHvWfkM8I1HB68DE8pg4sFW73QrJD9EGeCiPC/1OkyoK8OJB1udc5Ly4deVYQa4JeLhdmDwAJh4sA0GFgLHQ+Y0u/+53IhQX4S3vETSakmXD6BAT4OkVyUtjoh6/RHGBSqBPwvsn0+Bm8v4q/vS77OiQPAJTyTdBcwro4lb6PeLhfyA1YYj5SfgEaC6BJMeAtwHfGc8ur08wTnADkPHx4DFwNgiTHw48IyRfu8B7onDBW4A1hvJyBpgUgYTb3CxQot8XoB+e7PBS4A3jYNvAG4sUVzRm35blRnjQOSIQZmvgDuKFFc00++4X6UKeBg4YFBuP/AQcHrKwHYIeDIu/U5jb7YCOw0K/wW8AIxKAdgWJKXfwR+qgQ7gvTDqWKBNAzYal+x64JO0gS2kzXdz6gge2cEHg0dfRwyrXga8TfpijSv2t45APzuiDDA1ZNC+BMtrHPCSMbiSRVyxL6TPqWFkqDKENFRJ2iRpegxC0iWpXdIwSY9JOmh4t0fSIkm1kuZL2h1j/GmSNro5BGVwGBkaVeBL7AbaEgLmXcDXGQPbPMdV8snoqNRYp7NcPvnVpaaWSToUk642SbpK0nmSKlx9wGZJG2L2V+1Scm2S6go8+5Gkm6JSY6OBbs+9+S/wMnBBCVng+cASx0V85OcgXwnrdHQM1/Nd4IoiTjzOSfOxM5i3I9RopMYAm4BbM5x4HF9jDXBpEk9wJPCcR7QobcC0AluuHHGcZUyarvBQ4AHgR4MiB4HHc0NQhlYNPOqCLr7S7ThKVdZcYA6w3aCYBTCtwNbPOFtLQYaui+HLRwFmHGBLHHMIK5FplHSOpG2SfvE8hxvdOTzbcHZ/JukdSUhqljTF8O5bzg/50vP5WkmTJHVL2p6vRGZpjnWPu1yhxaIjgeeNgJk6sIXkO3OTI0ujtkBjRMo7ztIaCjxoBMzUgC3QwlLpjWEGiMoML0yYGptrBMzEwObaqY5XhMl03xWQmxxNWpV1vSdgJgW2YS5E9nueMS6OOgX2kHFVlhv8FTfWUXfc7QWW5fPYPNqFwHLPSpbIY/A2bFVZ15RBWuxq4H2D3s2F/IA7jU7IlqzKWAu0Zmw1hcd9SmSSVGV1pQCYvsBmqSrtA551kedYZXLWqqzetMpYjcAWlH3A/cBpabnC1qqsNADTF9hyZZvLKmXGBZqMVVlxylitwAbwYZy7BUmW5QT8qrKCgNmSIrDBiZsoE0t5YaKWExVkVsBsB84EzkgAbCPK6cJEZU5kdlxGxU/f50Skj5bzpamWGICZGrCV06WpOICZGNjKyQBxAXNlsa7NpYkBvpGZ/ouTtSEZp9XFvjhZbAPkSn3O1dluSbtKoUQpDfD/7fFykP8AL1BKgsEcxQ8AAAAASUVORK5CYII=",
    ["logo"] = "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",
    ["pin"] = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAADGElEQVR42u2aT0hUQRjAf0oQQglC0W1REMnCS2UKezFWEiyEDv2DCooOBXkWT0JXr10EIagg/1AH3RSDwEt0qI4tnrI6CCGkUCEe9OvQBLK8t85782bmxc4Hw+Iw+/357cw3M5/TICLUszRS53IgY31twHHgkCV/fwErwGreANwCHgDdjn6498Aj4ImpogbDHNAIPAeueJrBM8B1YNcXgDJwwfMyfgVc9JEEx3IQPMqHMdcz4DDwHWjKSTLfAo4BP13NgEsxwb8AOoEGS61T2aiWJuWTsyVwNqJvDbiqtilbsqJsrGn6ZA3A0Yi+d8COg+m+o2zp+GQNwO+IvoLDNV/Q9MkagEpEXzcw7CD44ZgDV8XlLnAC+FTjlLYKfAHmgLeGAReBIaBVHbXjTpsnU0EQkbRtSvRkwsDGhKaNqbQ2TAC0ici6RQi6wa8rX5wDQET6EkAoJtBbTBB8n0kMpvWAZbX/TmuMHUqgV2fstLK97Ps6vApcAx4CgypBFoBS1bjWBDqjxr4BvqlEt5A269ssiFT2ODUTteMk2Z0i+n4Ad0JJLAAIAAKAACAACAACgAAg5wBMKzbOKk42ANwHegwrNlFje5TubMXwOry39YvIYo2ra1cCXV019CwqW5n4nYWScyJS3ufePptC7+w+OsvKtjcARRGZ0yhabIhIewr97eq7+8lcwmJLJgBGNSs2m4bTtV/p0JFRVwBGNB16KSIdGSyxDqVLR0ZsA+jVcGLetE5Xo/44r2G/1yaAWolpQURKFgKvbiVlK5OEm8Rwc4zBryIy4CDw6jagbEdJs42q8KmY/nvAkodT7JKyncRXo5PgkRqO+JKlhL4aAYir6u56BLCb0FcrZfHL1MlDyU3in6rlTTZt/Hu8CdgADub8R90GWvj7cCrTHLAFjP8Hs3pcN/i0DySeAjdyGvwz4CYOXojcBW4Dp3OwJLaBj8BjYBLHT2UxeONbvXvM4uHNcSiKBgABQAAQAAQAAUAAEAAEAG7ls2afdfF1F2gBXgNn1N8fgPOq3lAXAP7JoPpc8OWAbwAhCfqWP502fK5J7VmbAAAAAElFTkSuQmCC",
    ["power"] = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAAEFElEQVR42u2bW4hVVRjHfyNlSJdJmSLywQyLHmbsQnSRhMZCyOghKyOioiQ0e9EiJKzMkKCb9lJKYlIJkgRiMQRFMlCKlqSllhNe8kJWg2R2gRnFfw+zHw70fXv22meds/dh9h82zPw3Z63v++211llrr3XaJDGSNYoRrqIBzEiuwnRWQfWOBT4Drk/+3w5MB/4YKS1gYU3yJH8vHEld4PKMXjUIVgAqABWACkAFoAJQAagADDOdH9NsAM8DvwDHgCUFJv8aMAD8C6zJVYKk0Gux/q85gWWsN8pYH1jGI0YZ74XmE9oC5gEvGv7tBTz9KYb3MLCsUV1gKvCWc+9IAQD6HH8BMLsRAN52/H3A6wUAWJa8U7C0ArgiJoBXgU7DPw7clwyIRegeYJvhnw28EQtAF/CMc+8xYGeB3wJ/A48CJ417dwH3xwCwyPGXAh+XYB7wI/BkYOyZAUx2KO5I5gJl0VpgndN6H6gHwFzHf7mEM8Kljv9EPQAseluAj0oI4AdglfP13ZkHwL3AhYa/ssTrghWOPysPAGt294/T18qiHcDWkJlqGoBphrcROF3y1eFGw7sZGBcCoMOZSW1qgeXxF45/TQiALsff1gIAvgEGDf/qEACXGd4gsLtFXpLsMrwJIQAuNbxjEQP8K6OXV0cNb3wIgAsMrz9igB9k9PLquOGdT8D2+GjDOxUxwF6gG3ioJvneiOUPGN45IQBOO0tMIkPobdAYkPkBel3gT8Nrp3VkNfeTIQD6s46iJdVEw/stBMB+p1lNahEAVxregRAAPzn+jS2QfKfTXfeGADgMHDL87hYAcJvjfx26GNpseHe2AADr2N333jwmDUCP4V0CzCx5359u+J/mWQ73AGcMf3aJATzu+J+Qc29wjWx159hTbPR1saRBI9bt9ewNvu/4i0v49F9yZqvvUufucI/TCuaX6OnPcGL8ebjPZil8mnzdUILkx0na58Q3LwYAJK1yKuhL+l6RALwWujnL57NW0iHpaEpF7QUlvzaldU6JCQBJd6dUtlXSxCYm3ibpw5R4ns1aVmjFz6VUekjSHU1IvkvSlpQ4go7J5AngHaXrFUmjGpT8fEkDKXV/Hlpm3kBWDwNhv6S5EROfmXSzNPVKGtMsAEharuF1RNISSZNzlD8heeLfZahng6TRefJoq/Nnc0+T/XxQH/AVQydK9gK/AyeSe+cBFyW7UZ0M7ehel7Hc5cBTuTOI0DynStqp5utXSQ/WG3/MAeoFSWealPxKSWNjxB17lB4v6U1nVRZD6yRdGzPmescAT+0MnSCbBdxE/Sc/NgCrgYOxA20UgFpNAm4FbmFoi/oqb5em5uXlHuDL5Pq2kcE1AwDOq7UO4Nyanef+5N39qWYGUhQAqh9MlET/ASl98K50YrUKAAAAAElFTkSuQmCC",
    ["refresh"] = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAAEu0lEQVR42u2bb2hXVRjHP4uI0jXJqchPWguWRfYieyEUBBs0m+CbSgoqy0bIYuSbst4UTXrTP4IQyf6YExF04XpjpFP4DQa9CNRetAiSTY1ENC3ntiJo317c84P145z773fP3db9PXDYeH73nnOe7z33e57nOc9tkESR5QYKLnUA6gAUXG7McawVwFqgDWgBlgKLzG/TwO/AeeAscAq4UON47cBm8/9+YNh2UYPnXaAL2ACsB+5JeO8vwHHgBHAY+Duh8eUqXYcVBElZt+WS+iSNKzuZlrRX0oMx57DH0sce27VZckAj8C5wEXgLaM2w71uALcC3wFHzhMPk1pi6zADoBsaB13Ig1kfN8j4ArJprEmwEPgeeSnDPJHDOkNwU0AAsBlYacmyK2c/TwEbgVeCzuQBgHbAXuDfGtYOG0EaA0YhrV5u+O42BS0OubQI+Be4HelNZkZLoOiVNRBDXmKRXJDXXSKqbJA3FIMpjkpaYewYsvw/Y+k9rfJhMStruYXfpkHQiYuyTkko+AVgX8eQHJbV6MH522yrpWsgcTvkCoFHSaMjAfZ4Nn93aJJUjQMgcgIMhA/bkaPzs1p/AmRqoxRHqDtnqXgJ2z1EsswXY6dsPqHh4NtmRk/El4CHjM1TLiPn7si8A3gSWWfRfAX05GL8JOOTLw4yKBpcb37568CngPhO6+pafgLsz6OdL4MmksUCv45odORkPcFdG/ShNMPS8RTcOvJ8j0X2TUT/lpAB0OULaXTkz/Vbga2Am5f3XDInvTsoBHwHbLPplwJUiJEXXO6K6/43xYQCscOTwjhclLb7WoR8pCgBtjkzOKAU5F2ix6M4tMNvaiXEu4ALAloa6sMCML1cFc9ZzAdcrsMiim1pAAGyOqXMC8JdFd3UBAWBbwTcnAWB/TN18lcUW3XQSDhg270wkicxTKcVdwWH5gOEFZvRsucOiO1+U+oA1BFmsajlTFAAeduhPFwWATuxZpUtFAKAZeNyiH0oTDr8D/EGQSkra/gGOONgYz2lyEmWVHAcOPRlVdhzJ+aBkzDKH8bB7XCugI6MnsiHHp78duNOi35cmHG7IaFI/52R8K0FZTrXMEJHD9EmCM8AbOQHwocP9/QC47KtCZGdIhkgEBU15hNB9wGMW/W/A2z5LZCpncdvmcNvrcSx9gNcJslikKZEZSMD0/XN0NB62Ux2M208SDjiN+/SojD2P6HPZf+z47UfgRTwUS58JAaEdOElwiuOb7QdDlv114IVYSz/lLrCRoJAZR8naJwS1vR342ed/cBBeRZ4AviODMrmwIqMlpiQtSoZMiVst73mzKbUbixhrwlSvJR4jDQCVtismSV6RtE/Ss5JWx5jUGkNwh2P2P2qq11KBXMs22At8b5yNpogE5XOmAUyY7MxFgkyzjBNTMpmcxgRzOGQIbzK1FTWsgEpbJemA8pXLkrqz2E6zcIV/BZ4xxHfM8y4wA7xngp4v8Hg2eD2mrjqJ2kVQzdUP/Jmh4WcJynJWxvbwqK1Iqj32JyduuclsS4+YNNXtJC+OGjLJjKO+llRYhUg72Z4LlIAHjDPTAtzGfz+aumrIseJwXcrDpfT90RT17wbrANQBqAMwn+VfBp8IAZJJaFsAAAAASUVORK5CYII=",
    ["save"] = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAACdklEQVR42u2bMWsUQRSAvxwpbYwpJNVdYZM0ChqQs7BIJYJYXMxfMHCCIPgTxCZFhOhPyN0VIkgqQYukMRDTJI1FUgWLnCDE1mfhFEFm9mZvZ3Zn796D4dhldmbet2/eezM3OyMiTLM0mHJRAApgymU2R91F4IH5vVLyOIfAIfAB+BG0ZREZVVoisi3pyIaINDzG7VVmRoTB+8AAmE/Mcr8Cj4Gzog1lAWiZjuYTnb7fgIdFIWQ5wVcJKw9wC/gILMSwgEXgyPHMPnB66bpjqTMIrOxN4EYUS3A4hxcOB9S11LVJJ5STulQ2MxzjgYgsjNNuIyPk2d78mwpN/llG/2NPBxcAW5w/TWDeB4dQx0wwKIS6psLBINR5LRAEQt0XQ4UhzEYcXCdQO7+BnREQALoOCO+Bu8CfPHlA3xJr+466wxIWQPsicrVAnrCRNw/II59KMPXbwMsC0+E5cD2WD9gsab63CvqER7EA7AHrJQD4nMMxfnesJ6JFgbfAPaAP/Ays+C/gNfAuxzOHlnvXYkeBPVPQTVEFoAAUgAJQAApg6gC0gR7//saSSGVo+minBuApsAusAnMRX9ic6WPX9JkEgDawVYH1boWwhEagXZkqd4QqB7BSIYCVMs8HZM3L/2U1ksJ9j75LB+CSQaJ7jJoHKAAFoAAUgAJQAApAASgABaAAnAAuLPeaNdKr6amTE8Cx5d4d7KcwUpOuGauPTrU5KuvbV9OhPMCSDULWafFt4MmETPUesDZpx+V95RxYBk7yRoETY3LnNVe+41LeJwx+MfR6NTX7ZaMD43wxktJHU75yYRzdjsvrFwGgmaACUAAKYOLkL39cJvvMhr+WAAAAAElFTkSuQmCC",
    ["settings"] = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAAE/ElEQVR42u2bT2jdRRDHP0lqqNQkQntoaO2h1r9QebFUPb5a6hNzeaIHNWAE03qQHKwtOYhFsIdaML32oNBa2lpFG7GBmotCMZhETbDQP6TpJS0JmFBsFEpIOx4cIfzY3d/u7/fey/slb+BROjv7ndn5bXZnZnfrRISVTPWscFq1RHofAp4EmvX/t4FLwGTFLRGRSv5eFZELYqcLKlMxm+oquAZ8BrztKfs50FUJoyrlgJPAG4F9TgEdy2ER7E4weLRP93KYAZPAxoR9b+iCmdkZ8JJl8ANAG1CnvzblRWmjYmTWAc8YePP6tz22iDemvHlPjMw4YJ2B9wswY+DPaJsPRmYcsNoyA2w074mxpJFgE7ABWACuA/cscs1Au4F/04FtamtXrNuOj7hZx3ITmCvXDOgGhtWQy8C4frFzQDEimwfOA+sNOD87dJja1itWPsIvqu55teWy2jYcsn36bINtGsU9HSP3IzAEPAK8YpH5Rwf0t6X9AWAaWGNp/0YH+yywI8ae3zWaHE2TC7SJyKyUjvZ7xOf7S6hvVsdg1RdnzEgJjTkRkKScKKHekaQO2FdCI3oTZGq9JdS/L9QBjSJyywJ2WES2icgOETkTo/gnEcmnSFfziuGiM2rLNrXNRLd0TN7p8JvAcQO/F3g/wtuuK/J2YK1uQ38A/cAPJdquC7odPqXb8CwwAvTpv4vpU2CvAaMT+MJ3ETxq8OKMiDRVuICS5NektkbpqEneFgiZEpjzoUGGhVqBF4DcojhhWvOBAWAqJf6c2trhMSarA0whaUtKw3JAD/BajNyXwCeRZCmUWrxDcMs0OmRZTAoJp2VPgpW7J6GuggXvUMgusMth2IFAg46k2L6OBOo66MDaFRoHDDnA+kVkVZm+fJKZcL+IDDgwhpIEQjtjDPs6xqhcTP8JEenT30SMbC5G19mY/juThsJ7YoDfcvQ97Rh40SBfdDjitENPV4yNe9LkAohIu4hcsYD/ZunT6hj8JoeuTQ4ntFr6jFrkL6ntpHUAIlIvIl9ZFG0xyHdaZIseuoqWvp0G2Uctsqd8F07fgsg94ANL2xOWPT9K1zV0jaM+lfXBfMyC8WE5KkLjwF0Df42lihOliwG6LnpimnTfBSZqx+NlcMDDQIOlzBWlaQNva4CurZ6YJt0NamvJHfCxhX/VwDPF8ZsNxVMTFVXWB/NqoK2J7ge065ZiotEq3gbHReTltNtgXCDUlYFA6N2kDogLhc9mKBQuJHGAKxka0AQkK8nQr6EOcKXDBzOaDhdCHJDlgsjzjmq2twO+NQB8n7JYmXMsjNEFL5dS13e+a5atJtho4P2VMugaA17XknU5i6JYzh7vCymK3jDwXtSafNrK8JSeORwvU3TbYrlWMxnigEHgnQhvLfBRBg5GDgAPeh/Lr5CjsT9FpGElH46+VzseT+iAZX9BonZFJmBadovIcMTDCyJyzpDd5UVk0PJVdjt07Lb0GTQspkXVvRCRHVZbvcaV9Pj5ca0G1zvkmkVkyjCYY44+xwzyU4rlqlhvUZuCj+/rEx4/XwGuOe4IolfW+g38DY4+prZ+xx3B/yvW19SmuWq7KXrHM8x2td3J8lVZ053g5yz3f9dpmw9GZhwwbPnKJyMHHTnlNXpiUHswkaEnM4eXqG/t0VQ1HY118N9TOAKezXVQezi5vB5OUo1PZ5fKAbXX49VC/wLNkuBXDudh9QAAAABJRU5ErkJggg==",
    ["shadow"] = "iVBORw0KGgoAAAANSUhEUgAAAKAAAACgCAYAAACLz2ctAAARPUlEQVR42u2d7Y7rrA6FgWTu/4J3A+fPeaUIYXstQxLSglT1YzrTNHlmGRtjh7DGGmusscYaa6yxxhprrLHGGmusscYaa6yxxhprrPGtI67vPdUo60Ks7zXzKOtCre+woPzxi/frwH0VkPGHjzP+ADhlAfjs8cWlanODGL/suOLLzkN5ye/9DIDxovfHL1e+8lYQ4wuPI974ntlgK4PhKgvAMSoWXwpjL1DlAfX8GgB7wRv1+lPnojh/Pur1KUCME8PHgNTz2owAlsGvXWG+XwtgHAQe+7xHHdH3j3IGELDY573K+3oAvaqngeX92Wgg7wbO+7Pp1DBOrHooXOxjFM7ec+W5yChY7GMviOUbAOyFz3qMvmZBOdJR8VxYBir0NQvKxyGMk8EnPdcgY97jMdNXKCCrdIX4mQUnM1+8HMInAWRN7Oj7EYrYAyMLXe+9x0S/GsBe+Jh76fEoEEcq4AjwpMc9QD4CYZwIPgvCUY/vgHAkfKMee83zpRDuk8KHANh6br3Ho4g9/6jIXI+BT3oeHSse//1O/bva34qjIdxDeCwO6DGtEnTIz0eAqH0fVDm84CGva5CU6piLE8KpTXAcDB8CHHLzquKIc+Q1tRpszE36m9b8cMT68q0AXgFfC5gEQpdIc80CGIN/3oeoXf1aBoHLhIo+DuGdJtgLHwqY9bzHLPc6IV5ze75FA8j8/7+TBNMcDPMrmeNLx36j+kUASg9wSXgPCuRoCEfBlxUA8+l5VhTTOk4Jtgg4OENA3R+YX1pOhgZect4jithjjkeZXQnA/P/jzxU4/4F4vj+/3wLx7JiUq2G7CkBmId8Ln3afGs89MEqOyohANOpg5MbjM3ypUr94AqwF+vl3WAgR6LrB3G9QP2vVg4GvBZ72ugSlxySPUEDU5J7hqx/HCpIogNgCF40NMqb4UQWMHVB64PPcWkrJmGRtPmhd0KIooAVgC7761jruM2gMhMEJWxeY+03q11KWIACJwreBr0lAWhC2jtergBaAWVA+6XYIx9saGoRFuHaSKZ5qJSR2gqnNvyT4NuPxBsJ4JYRXwXdUyleDqP2D1/PH1spI6ADNDeZ+o/qxoRYJPu1+U4C0QDx/rtchQRyPrACowZdOEMYTfAc4Rcin75eN92rrxUNVcH84JV+CEIFvE55boLJKKClLBOJ/iNMhAXg04EuV6p0hREdufJ9bQy8jAIyD1C8YF1+CkLn1QsiYYdT8IvBt1X0S5n4H6Ay1zm0WTLFHBV3A7g+pn2WGNcfjfNvB10ZByMwBR8OXDJUOhgK34n6WEl6ugvsN670BTJlKwhxQUra9AdyuQLiRzskdAGbD9Hrhk2A8z3FrU4w4JdPmA3rLZHgVcG/c7waYCQARmQsiJhid+2ngbSGEjxM+KzWr/jueZbjH1oI94Rc2w8VyRFrw7Q0Qd3BumMiwDKqAKIA1fEc17/s0jk0Db1M+PwkQBmMueEk4Zr/B/LLZLwh8mwKfBKMEoWSKzxcccUQ0B0Ra5aghrG8fIa8RUb3NSO1iVPAyM7zfnIJvmV7LC9YA/ANARCHUElq9Jlib+x3CLZ3UTzO/ltrlxnnVTHG4K0V/v2ETUiQTEBIAnmaC/wAIW3NCFMAITvgDMff7zwR/KvXTwGNS9hOognWoxTLDU2bDIEB6gtGJgO+vAWPLQWmFZyKogswcsBV6OZSA80eYEqBzzdw4d0VIYGhdi2l3xcVB4HkcEckJaZniP0UN699FPeIeBUQ93ySY3pYiaVk0WwPCej0YUT8PiBSkV+YDMubXyuvzOCF/ijlmVJDxhNHwS0v9PsqcLwQsnSuDECIOCbv19FX5gMGRkIBC+Ceo4J9giqW5IOuIsA5IPfdLQtzP8nallZQsePUZcGpemw/IBJ4RRWTWgy0V/DNCM7UpRlZFUAWsATwvsx0VfB/D7GbB3GrwJQC+3sD0lCshyNKcxxFJQDDaMsdeM9wLYGut9yPM+xCY98bf1WKb1j6YQMYFp64NY8UCQyMrhpkLJiM080eoILIyEsgEAEmxalgiaHbPwG3V37ISGOq5oJaxftu+kKudEKQ6QnQqIGOKd8MhsYLSmlMlrYJYDsJBzPdaEG8VeMmhgJqqM17xa4oTxY4qCEhwmg1US2YYNV2MB9zKcE6Ax9tSPel2ENAh88AwU0LqyEaAlkecwASFpKgfOkfUluaiAQmigC0PuJVcGoR9vXt1nyuzi6aWJcDzHTXPg39vv6DcGrNXJDo8YXROuBsBawTABCQlBCAJwdpOac33zgqYHPmNTJ0cT7B5mk1JyE44qzIpUhPGA+Fu5A9u5IoI4gUjAFoxPhY+tB6OJQzljqzou6tjWdkxwblSkpSAspayj8wDRyvgAcAnOSsboXhM5YfHegbuF4Zd0OpScWDSajJ2yW3AHhJvLLDlhNRrsNIuthZ8B5G/mMjaieg80NqQNG02DLsiwprjRIRprG2dG+CIsBuBWhBGEL6tEaxOHfuckZAYMr24JBSzP2Bue8MzqWMvMaKOTFICAmA24nybYnpbEGr/HMkRbtGuSXlLgcrRKyVauY5IFiOylAPdtumNA0ahKNAZPum4DmL+m4jyxGwR0dcCGAkHBN3EPiJ8g0I4QgElC6DB1xNOsWptBzLT+2u9YATM4AQPCd8w5d1aNWMsLzgbRSQL+LmS+jMOxhQe70xFyhkP2lPGF62gilRU9SpgapTLTQ3vmDm+ESWHr2rK81oFRGo0R4ciIst7ESj5i+4NkSrZn2ELinecHK0oGBM7VfxvlkB0IPcZR2N1xZvgwHrd6LqptQfDmziAno+rmnG/CsBRJ4QtINnbXSkFPIBrfZdkbIVkgEP/+Ub9w5dvUEA08yIQsSok1R/pOef1utnMEKTeTM93QGOsTIZS+YU5oLfdF5rqPyK0E4k5IFsbJ5AeLOrdjup7fOlIL2yEyHpz1iZstjsnouCRVDZ2eYxdf5+2sXmaRPHiYIVkkmHZsITV+NATdmJfG6FwcQZFfBrA2YFfx7YAXGMB+D1D6om7ji38XiDac9LLgNet1wrR6h5t1Yp8DvNaGNBIegrg0w1wXQlrAfv0FqWPh9VMMCjdxgPZEdP6nAB+nnUOyuTXcto4IPpfrbUgQH7GdCpn6qMUxy0Yn6nB2oJ6lEJ+lQlGTk4BlYtRnQAqmQVGINshMJCN+g7W8QRQwW8Fdb8JvkiaB1RdAqgYnts5jaoXwDzgeNhGiB7lQ0D9GhPsPSFsN0qkoGMCQLSW3YpRvdQ6hh7TrU1NypNzvDfMATVTo819PMBJYLTamUajrG0hNiVJTajR42OgRKYanunFVwDo8ea83ca1zuMtBTz34W3BV6dUoSn5UpFy5vhKQykzqZBs9OBnFJD1bi1zpqmcdmut6ZZTXmDp2JaJfH5WTHJWvieqiNOo3p0AFqPuHWNiPSCiF/sQ5nSJSDwoRA3nugM6AiMLHmuiHwnb7A87H2hwGG13lYHC3RJ8h9FlMg5QwIOA8AC/WwbU3wp6P+aM7A+Y1kBAh4Y0rLanUlncaMCXBgBYlLZcrTZdDKiecA8SYy1vjgOWYHdeRP8bPfOpw9F5XKpYkAdURpAU8HDAd4Dqj8wHAxnYLrOW6C1C0+PSaIBnnQAmnJKJzpObUhbXKpeRLyjPdm5OY8FYv+aBD11mLJ3r768LRKPhFnQe1LpQRwd8VxWorFuyHgqQ1vfLRvgGCc+UX/CC0ZiUNa+x+q3lRr/dT8Dbnd5RorfVF/hTPf40oMyCuUbCN5Y5tpY2pwNQypNDQAyDwikofFbXSQnAq4qUSwB+BEVkIfSEbxjzOix4vQ+I6Xl+rwC1kdE5X6vDeCLbX5VqVeSONg25AdlHUcAWoAcxJ8zk/K8HrDLjHNATVC6gCdPa3aPtrzYSwJ5GNdlQQM0MH4bj4k1wQFPgXjEHbHXYYbt9a4q3KSB+HO2vslCJ9IpWXVmYLpxB/GcAKYF3gEt7lvnVUr9eEQfUwJPShQqxonE0Hluqp7W/apXDvbJZIWKG/51umhqijkn9HEl3u3ylZL94zVeKBxYy9CJBWDsasaP9ldVAcHS7Vikcg6hgC0iPAiKp/pfmEO43Jh9EYh6YFdNVB5XrFveJbH91CL3W7m5YXUP4zwDRWklhPGF2RWQaBWQ84wK2n89VddG6wd/R8HStdVqt/ZWnNjSrgF4zrJnjjxK4PsAkBcYjvkQJ95sSTyMAXd1WHoEPKZ+Gtr9KnQ4I64ggzghqjhEIM7ENQDp3jzshaLAZ8YotBbQg1FoSSMti53ALUhk/Ba4eH2KCURVszQf/GQFrBD4mpd+jemUmL1jLr0Oau2SlzxoSGG61tt8q07uBHYd6FBBZlssNqD6gGrYgZByREeBNkQ2jHTCqfueLrkGnAViUYPMG9NtlHRCvI2IF1j+B84QPMIPGs7HpEiD3G9Px6wZ3EnySEh7BTgzVPOqNaP4XgSSECAZu0WxuCcADhFADrxBJCr1OyRRhGDQuiKhgrNLmkTrNCICJ6JDeOwcs5MoImi3DOiGZXA25vJjRfnHohSnkUxpbIzUIA7jKsTXifYmY+40ywaxHnI3MGCtla1TS6qVFjPabAtCMCuYgF+4+yLIYWehAybY7DU4FDI6M7gM0yVbKlmdF5IoycI95wUXpMRuFMMn5Z5kMclsbgVDluxNAZNvmoWRQH4QTYu0rDgHbV/za4kTMhJ1psofCdxgtUC34kLamaN2aXgjZtCzWAw6zFycqRp8MRAVrtUuGOfaoXy98TB8Oq4bhCAgzsHkpA15waWTFMOo3DNY79wVHUDEy+Xc3Jbn0HHQ+wDlfApveoJvui1Izht1qqqVfefcSP1rIcr8hF9BSwVCZ3wSAWF/crdGFUspwRpWPNb+sGUaVMCv7gw/j59lR1MijflNsSmLh1JyS83owutSVhP28d8J3NYQaYAe5ZzgEfPP6ZRkxd2VE11VStflT3WM3k/M/rd29p+Gzp4mMlXGMlpjzVtaS4MuA01HuUr8n8wGtL6JBaGXRWF3II+l0jFBAxikpQL1ADcwCwlcGKeC0+YAR2D9cHBBKSQ2xAWMk4PM6HqHDIUEhLEQRy+KAz9vXZPpsmACYYhRCyRzWALbAZUyuZnZ7FbCn6qvnvqeS6i21pfeHQi8shLGCqXY6asBbtZ2TEzy0Dy9a4MdjkjWokJrTnjK+r8qGQdaCUSAtEGOjpXyrhnNp5BZeDd9oCFEgS8dGdLaI6PRrwawpjgCEpREozo2q9drzMNjsRseiPQNgcAKWHQ1yHusdd1dnba3ps3RvtbRnbqFD+eLADVqsEo5ouBM64LvcJMcbofZCyAIZOud6KHzRuVGndJrl4ARuOvieKE4UAc/YagYYBdPcq3YR+Ge5oi/KCFVkoEPSrMpbTbBHOTQANDX0Pkagi53ni53cMxB6H4cB8JW3AOiFMBBK5YXtaviugDA4IENM7aPwXQ3gCAi9QI4CL15UKWIUiD3APQ7f0wAic63oALIHujjwXHlL3CIwssAV4vO/CkAPhCgwkXxthOLFQQv0HkVkIGPaKjwG310AjoDQAxWjdPGCc+VZSy0dUHpM7KPw3Qlgz0VGQfSY13jzeWFia0xmymjwbgvF3Algr5mLnc9HAhcHXbRRQI4MJL96Ke5qNWTAYud48YF18dABIKtu06jeeWzhuRHD2KW9p8zqFQCOrFRQ7shsfpsCjgRxhLLFSSEMNxSKLG+4+DMdR7zxPW+C8fb9HN8E4GhnYPbvORqQ27ZRfjuAvccVX3Yeykt+7+cAHHV8b1W+0eCUb73Abz7O+GWQvQq8NyvEt6jam0BeF3MB+R3A/crFiwu2daHW916ArbHGGmusscYaa6yxxhprrLHGGmusscYaa6yxxhpr/PD4H/KEXY2PlwNRAAAAAElFTkSuQmCC",
    ["sliders"] = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAACWUlEQVR42u2bvW4TQRCAP6N0EYrcukGu4AFIilRJg8RPGUPlFvkN3PAApiUNvavELRiJxqmQQHkAUkUEiZZDUcpkKG6RTNgFr3PrvWNmpGvWupmdTzuzu+O5loigWW6hXOoIYAvYAzoaAbwCPgIT4KsDkVRaNcoBW875eTkB7mlZAXc8Y3ctCRqAfABGQAFIhc/nJRLbTW0WzpeAdhHfM5B0cikiHY/NnqSVgc/X0ArYTbzqtjOs9t2YEDhNPJmzDABOYwC8BI4TTWQf+LRi54+dT3/IWuCF78Am8AhYr3AiX5Zw/ukNbV4A09CPa/94eVqDnWpi5wAlAC48Yz80AZh6Eu9rTbdBgDYwBLrATCMAuwwZAANgABoNYM/d+S+BN6yosluXXaBDWcmdh/oWeKJlBWx79D3UFAKtJuYY9Unwb9fhHaAP3E5kO7X+X3IOjIGjmCS4487iqUKjSv1E1ASPFg2BfuLJ9DOs9r7lgAgA48R2xxl8HccehJZJUr0Fc0Dtk+Ay0gMOIwDYOeB/A+BbSleaAHzwOPxOE4BvwDPKtpYrdxN8ruk6bAURA2AADIABSCQD4ICy2amtbRcYUf5fyFy3x6YmAAWwcW3sMRU1bzQhBDY8Y+uWBElfFIXqm6SIbWKKrD1E6w/lgDbwHrjP6trYHlB2py1yy6xMfygEhit0HmdrmEN/CEA3Qzh2c+gPAZhlADDLoj/QLY6IjESkkPRSOFuheSTV34SDkATaZyd2DjAAOgCc4O86VwPgBb9Xmyv93qApRdEOZQvOWdUfW1hVWHsS/AkIfYIHDe6lmwAAAABJRU5ErkJggg==",
    ["trash"] = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAAB6UlEQVR42u2bMW4CMRBFHwjKNKm4AzeIKMgJSJN0FCBRECUn4BjQIaWhI004QVLlBrkDFU2gQ5kUuIp2yXrXZlfwR3IDYjx+tmcGyb9mZlyy1blwa5wI8g3QAmoZf2PAGvgEfqJGZ2axRsvMpma2tfy2dT5aseKsRcoBPeAFuA7kbwMMgVXoQGMA6AFvkQ7sXWgIoQG0gK+AO590EtouP1SyCkwiLh7ne1LVMlgHBinfPQJNVwWyjKb7TZINgsYdMKN2UjL5uIDPcYrPTqi464Hvf5LNC/ice85V6hVIa3L2BXzuPedSKxyyFe4CfeCq4BzLCHHfu5HFvoEF8OHTB3SB9zPb7NskCGlXoH+Gp72vHOABYHGGa134/hdISoJJiee15IX9F1OuJJg20TJmTc7bzCZ89pB1Y5QDBEAABEAABEAABEAABEAABEAABEAABEAABEAABEAABEAABEAABEAABEAABEAABEAAOP4SA04ju8FzbosBIO2N/qhEACPPWAu9Fq8f0f+MzawRUX/0dzSOvCTfulijaIamwFPFr/UMeCaSZCa2JIZTS2p8q8Cag3qrqjb01RPlKYMrDuqtTcV2PpeiLG8fsHJHbQbsSlz4zsXQziunCyGbyyONJcDr0CDS2prU4xduv01nw7X0epptAAAAAElFTkSuQmCC",
    ["user"] = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAADdElEQVR42u2aS0iUURTHfyO5SKZQEsJFWAqRoBBR0AsiKBIydy5s4WNVUIsCIcStES2kFgbusnQjPXYFURCZ2EiWbdIQpEJKRkpRfBCCp4V3EcO9n/PN95y8Bwb0zD3/c+5/vjlz7jk3ISJsZSlgi4slwBKwxWVbBD6PAMeA/UCp0v0CJoF3wPv/kYAi4DrQClRusnYKuA/cAVYCj0xEgn61ikha3Eta2QYaX9Cb7xbv0h1kjIkAC6EHQJNPWA+B5nzKAbey2PxH4Lv6uxw45LC2CfgJtOdDDqh1eJyXRaRdRHZr7Har95Yd7GvzIQekDMG/FZGKLOwr1FqdpOJOQL0h8A8iknSBk1Q2Oqn3M2a/K8GLBv0VYMkFzpKyceMjFjlgXvOJ9XnA69Pgzcf1CagCijX6Rx4wdbbFylfsDkPlBv2IB8wRl74iJWCHQZ/2gJl26StSAv4Y9EkPmEmXviIlYMagr/aAWe3SV6QEfDbo6zxg1rn0FSkBK8CgRn8px69BUtlmyqCffQK/C6EnGl0p0JUDVtc/HaPNfMSmECoyFEMiIp0ucDoNGPPKR6wPQ20Op7mnIlLjYFuj1pikLV8aIi+BMw7vvwDeAN/U/3uBU8A5B5tXwFm/Aw2KgD3A6ywaoNnKFHAamM6XucA0cAEY9wFrXGFNk2eDkQngBDDgAWNAYUzkc1scEWlw6BSZOj8NYcSWCHk8fhI4DxwHDmRMhr4Aw8AzYCisgBL2fgB2OmwJsARg7wf4KYeBo2zM/3cBhR7x1oDfbNwfSAGjcSRgO3ANaFEbD1ImgV7gLrAah0KoWURmJHyZUb4jLYS6MU9wwpJ7wNUoCqFeAprZk9tdhJYwc8DNLDb/SZ331zxurlD1Cw46rGkGfgAdYeQAp/n/qoh0iEhZAAeXMoW96uf9gVwCGTY4HxKRyhBOcJXKl06GgybANP8fE5GdIR2tUb7G/Lg/4LYSbMQ8/18MMektOvz6NAaZA+Y0jPeH+Mlnvvo18cwF9QRUASUa/eMIf/50vkvc3B8o8GH+n4qQgJTX+wMFPoyqZyMkYNbrSN4NAQmDfj1CAtZdxmr7AZYAS4AlIGcCljW6hRjsYSHLWD0T8FzTj+uJAQGZMYyqWANpiJQAN4B9bIy/e2LyJF9mY3z+FbgNzNvRmE2ClgBLgCUgC/kL/j/G0XFRPfcAAAAASUVORK5CYII=",
}

-- where each gem image sits around its centre, in display pixels: x, y, w, h
local ASSET_RECT = {
    ["footgem1"] = { -19.000, -21.000, 41.500, 38.500 },
    ["footgem2"] = { -23.000, -22.000, 41.000, 39.000 },
    ["gem1"] = { -16.000, -20.500, 36.500, 36.000 },
    ["gem10"] = { -21.500, -25.500, 48.000, 45.500 },
    ["gem11"] = { -19.500, -19.500, 41.000, 36.500 },
    ["gem12"] = { -19.500, -23.500, 44.000, 42.000 },
    ["gem13"] = { -19.000, -21.000, 41.000, 38.500 },
    ["gem14"] = { -22.500, -21.000, 42.000, 39.000 },
    ["gem15"] = { -27.000, -25.000, 48.500, 45.000 },
    ["gem16"] = { -26.000, -22.500, 49.500, 43.000 },
    ["gem2"] = { -17.000, -19.000, 36.500, 35.000 },
    ["gem3"] = { -20.000, -21.500, 42.000, 40.000 },
    ["gem4"] = { -24.000, -22.500, 42.500, 40.000 },
    ["gem5"] = { -25.500, -23.000, 48.000, 43.500 },
    ["gem6"] = { -20.500, -20.500, 35.500, 35.500 },
    ["gem7"] = { -19.500, -20.000, 41.500, 37.500 },
    ["gem8"] = { -19.000, -26.000, 45.000, 45.000 },
    ["gem9"] = { -22.500, -22.000, 46.500, 42.000 },
    ["logo"] = { -11.750, -11.250, 23.500, 22.500 },
}

local ASSET_TAG = "0f58fba0"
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

-- convex polygons out of axis-aligned clip frames. each piece is a clip rect holding one big
-- rotated frame whose edge lies on a polygon edge, so the rect is cut along that edge
local function halfPlane(parent, x0, y0, x1, y1, p, q, inward, key, z, transparency)
    if x1 - x0 < 0.5 or y1 - y0 < 0.5 then return end
    local clip = frame({
        Position = UDim2.fromOffset(x0, y0), Size = UDim2.fromOffset(x1 - x0, y1 - y0),
        ClipsDescendants = true, ZIndex = z, Parent = parent,
    })
    local d = q - p
    if d.Magnitude < 1e-4 then
        fill(clip, key, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = transparency, ZIndex = z })
        return
    end
    d = d.Unit
    local n = Vector2.new(-d.Y, d.X)
    if n:Dot(inward) < 0 then n = -n end
    local mid = (p + q) / 2
    local rectCenter = Vector2.new((x0 + x1) / 2, (y0 + y1) / 2)
    local span = 2 * ((mid - rectCenter).Magnitude + (x1 - x0) + (y1 - y0)) + 4
    local c = mid + n * (span / 2) - Vector2.new(x0, y0)
    fill(clip, key, {
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(c.X, c.Y),
        Size = UDim2.fromOffset(span, span), Rotation = math.deg(math.atan2(d.Y, d.X)),
        BackgroundTransparency = transparency, ZIndex = z,
    })
end

local function edgeX(p, q, y)
    if math.abs(q.Y - p.Y) < 1e-6 then return p.X end
    return p.X + (q.X - p.X) * (y - p.Y) / (q.Y - p.Y)
end

local function fillConvex(parent, pts, key, z, transparency)
    local ys = {}
    for _, p in ipairs(pts) do ys[math.floor(p.Y + 0.5)] = true end
    local sorted = {}
    for y in pairs(ys) do table.insert(sorted, y) end
    table.sort(sorted)

    local function edgesAt(y)
        local left, right, xl, xr = nil, nil, math.huge, -math.huge
        for k = 1, #pts do
            local p, q = pts[k], pts[k % #pts + 1]
            local lo, hi = math.min(p.Y, q.Y), math.max(p.Y, q.Y)
            if hi - lo > 1e-6 and y >= lo and y <= hi then
                local x = edgeX(p, q, y)
                if x < xl then xl, left = x, { p, q } end
                if x > xr then xr, right = x, { p, q } end
            end
        end
        return left, right
    end

    local function band(y0, y1, left, right)
        local l0, l1 = edgeX(left[1], left[2], y0), edgeX(left[1], left[2], y1)
        local r0, r1 = edgeX(right[1], right[2], y0), edgeX(right[1], right[2], y1)
        local innerL, innerR = math.max(l0, l1), math.min(r0, r1)
        if innerL > innerR + 0.5 and y1 - y0 >= 2 then
            local ym = math.floor((y0 + y1) / 2)
            band(y0, ym, left, right)
            band(ym, y1, left, right)
            return
        end
        local xm = math.floor((innerL + innerR) / 2 + 0.5)
        local lx, rx = math.floor(math.min(l0, l1)), math.ceil(math.max(r0, r1))
        halfPlane(parent, lx, y0, xm, y1, left[1], left[2], Vector2.new(1, 0), key, z, transparency)
        halfPlane(parent, xm, y0, rx, y1, right[1], right[2], Vector2.new(-1, 0), key, z, transparency)
    end

    for k = 1, #sorted - 1 do
        local y0, y1 = sorted[k], sorted[k + 1]
        local left, right = edgesAt((y0 + y1) / 2)
        if left and right then band(y0, y1, left, right) end
    end
end

-- gems: lucide's gem in its 24 unit box, mapped through two axes so each one can look tilted
local GEM = {
    outline = {
        Vector2.new(6, 3), Vector2.new(18, 3), Vector2.new(22, 9), Vector2.new(12, 22), Vector2.new(2, 9),
    },
    facets  = {
        Vector2.new(11, 3), Vector2.new(8, 9), Vector2.new(12, 22), Vector2.new(16, 9), Vector2.new(13, 3),
    },
    girdle  = { Vector2.new(2, 9), Vector2.new(22, 9) },
    pivot   = Vector2.new(12, 12.5),
}

-- opts.Asset names a pre-rendered image of the same gem; it's tinted with the fill colour and the
-- lines are drawn darker in the image itself
local function gem(parent, axisX, axisY, opts)
    local z, fade = opts.ZIndex or 1, opts.Transparency
    local holder = frame({ Size = UDim2.fromOffset(0, 0), ZIndex = z, Parent = parent })
    local rect = opts.Asset and ASSET_RECT[opts.Asset]
    if rect and Images[opts.Asset] then
        local scale = opts.AssetScale or 1
        local img = image(holder, opts.Asset, {
            Position = UDim2.fromOffset(rect[1] * scale, rect[2] * scale),
            Size = UDim2.fromOffset(rect[3] * scale, rect[4] * scale),
            ImageTransparency = fade or 0, ZIndex = z,
        })
        paint(img, "ImageColor3", opts.Fill or "GemFill")
        return holder
    end
    local function place(u)
        local d = u - GEM.pivot
        return axisX * d.X + axisY * d.Y
    end
    local outline = {}
    for k, u in ipairs(GEM.outline) do outline[k] = place(u) end
    fillConvex(holder, outline, opts.Fill or "GemFill", z, fade)

    local width = 1.1 * math.sqrt(math.abs(axisX.X * axisY.Y - axisX.Y * axisY.X))
    local line = opts.Line or "GemLine"
    local function polyline(points, closed)
        local n = #points
        for k = 1, closed and n or n - 1 do
            segment(holder, place(points[k]), place(points[k % n + 1]), width, line, z + 1, fade)
        end
    end
    polyline(GEM.outline, true)
    polyline(GEM.facets, false)
    polyline(GEM.girdle, false)
    return holder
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
Library.Util.gem = gem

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
    local mark = gem(face, Vector2.new(0.62, 0), Vector2.new(0, 0.62), {
        Asset = "logo", AssetScale = 0.62, Fill = "LogoFill", Line = "LogoLine", ZIndex = 81,
    })
    mark.Position = UDim2.fromOffset(15, 17)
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
        Position = UDim2.fromOffset(11, 0), Size = UDim2.new(0, 40, 1, 0), Text = "Linnet",
        FontFace = Fonts.Medium, TextColor3 = Theme.Text, ZIndex = 71, Parent = face,
    })
    local dot = text({
        Size = UDim2.fromScale(0, 1), Text = ".gg", FontFace = Fonts.Medium, ZIndex = 71, Parent = face,
    })
    paint(dot, "TextColor3", "Accent")
    local info = text({ Size = UDim2.fromScale(0, 1), TextColor3 = Theme.Value, ZIndex = 71, Parent = face })

    Library._watermarkUser = LocalPlayer.Name
    local function layout()
        local bw = measure("Linnet", 11, Fonts.Medium).X
        local dw = measure(".gg", 11, Fonts.Medium).X
        dot.Position = UDim2.fromOffset(11 + bw, 0)
        info.Position = UDim2.fromOffset(11 + bw + dw + 10, 0)
        local iw = measure(info.Text, 11).X
        info.Size = UDim2.new(0, iw + 4, 1, 0)
        brand.Size = UDim2.new(0, bw + 2, 1, 0)
        watermark.Size = UDim2.fromOffset(11 + bw + dw + 10 + iw + 12, 28)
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

-- background gems: centre, then where one unit of the icon's x and y axes land
local GEMS = {
    { 489.5, 59.5, 1.522, 0.821, -0.702, 1.298 },
    { 403.9, 77.2, 1.550, 0.462, -0.358, 1.398 },
    { 800.0, 95.2, 1.785, 0.467, -0.267, 1.615 },
    { 44.4, 176.1, 1.793, -0.840, 0.817, 1.513 },
    { 327.4, 176.2, 2.068, -0.406, 0.391, 1.788 },
    { 259.2, 262.5, 1.480, -0.919, 0.815, 1.255 },
    { 582.0, 250.0, 1.760, 0.370, -0.320, 1.540 },
    { 755.8, 292.0, 1.894, 1.166, -0.969, 1.634 },
    { 430.1, 303.9, 1.993, 0.298, -0.165, 1.764 },
    { 102.6, 321.3, 2.057, 0.871, -0.704, 1.760 },
    { 816.9, 419.4, 1.732, 0.368, -0.266, 1.481 },
    { 188.5, 431.2, 1.855, 0.867, -0.685, 1.601 },
    { 515.5, 442.6, 1.758, 0.554, -0.440, 1.509 },
    { 35.5, 477.7, 1.781, -0.447, 0.448, 1.576 },
    { 353.8, 501.0, 2.071, -0.873, 0.805, 1.731 },
    { 680.0, 512.7, 2.133, -0.297, 0.356, 1.809 },
}

-- these two sit under the footer, which lets a little of them through
local FOOTER_GEMS = {
    { 285.0, 570.0, 1.760, 0.570, -0.490, 1.520 },
    { 600.0, 572.0, 1.720, -0.800, 0.690, 1.480 },
}

local function placeGems(parent, spots, prefix, z, fade)
    local out = {}
    for i, g in ipairs(spots) do
        local holder = gem(parent, Vector2.new(g[3], g[4]), Vector2.new(g[5], g[6]), {
            Asset = prefix .. i, ZIndex = z, Transparency = fade,
        })
        holder.Position = UDim2.fromOffset(g[1], g[2])
        table.insert(out, { holder = holder, x = g[1], y = g[2], speed = 0.45 + 0.06 * i })
    end
    return out
end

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

    local mark, markScale
    if Images.logo then
        mark = image(stage, "logo", {
            AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(130, 44), Size = UDim2.fromOffset(58, 58),
            ImageTransparency = 1, Rotation = -14, ZIndex = 93,
        })
        paint(mark, "ImageColor3", "LogoFill")
        markScale = new("UIScale", { Scale = 0.35, Parent = mark })
    else
        mark = gem(stage, Vector2.new(2.3, 0), Vector2.new(0, 2.3), {
            Fill = "LogoFill", Line = "LogoLine", ZIndex = 93,
        })
        mark.Position = UDim2.fromOffset(130, 44)
        mark.Visible = false
    end

    local brand = text({
        Position = UDim2.fromOffset(0, 88), Size = UDim2.new(1, 0, 0, 24), RichText = true,
        Text = title .. '<font color="' .. hex(Theme.Accent) .. '">' .. suffix .. "</font>",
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
        Title = opts.Title or "Linnet",
        Suffix = opts.Suffix or ".gg",
    }, Window)

    local root = frame({
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(WIN_W, WIN_H), ZIndex = 1, Parent = MainGui,
    })
    local rootScale = new("UIScale", { Parent = root })
    shadow(root)

    local body = fill(root, "Body", { Size = UDim2.fromScale(1, 1), ClipsDescendants = true, ZIndex = 1 })
    corner(body, 8)
    new("UIStroke", { Color = Color3.new(1, 1, 1), Transparency = 0.914, Thickness = 1, Parent = body })

    -- header
    local header = fill(body, "Header", { Size = UDim2.new(1, 0, 0, HEADER_H), ZIndex = 1 })
    corner(header, 8)
    fill(header, "Header", { Position = UDim2.fromOffset(0, 16), Size = UDim2.new(1, 0, 1, -16), ZIndex = 1 })

    glow(body, { 1, 1, 300, HEADER_H }, Vector2.new(20, 12), Vector2.new(70, 80), 0.27, 2, 8)
    glow(body, { 1, HEADER_H + 1, 300, HEADER_H + 140 }, Vector2.new(15, 46), Vector2.new(74, 30), 0.44, 2)
    fill(body, "Divider", {
        Position = UDim2.fromOffset(1, HEADER_H), Size = UDim2.new(1, -2, 0, 1), ZIndex = 3,
    })

    local gemLayer = frame({ Size = UDim2.fromScale(1, 1), ZIndex = 4, Parent = body })
    window._gems = placeGems(gemLayer, GEMS, "gem", 1)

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

    local logo = gem(body, Vector2.new(0.94, 0), Vector2.new(0, 0.94), {
        Asset = "logo", AssetScale = 0.94, Fill = "LogoFill", Line = "LogoLine", ZIndex = 7,
    })
    logo.Position = UDim2.fromOffset(24, 24)

    local titleWidth = measure(window.Title, 13, Fonts.Medium).X
    text({
        Position = UDim2.fromOffset(42, 0), Size = UDim2.fromOffset(titleWidth + 2, HEADER_H), Text = window.Title,
        FontFace = Fonts.Medium, TextSize = 13, TextColor3 = Theme.Text, ZIndex = 7, Parent = body,
    })
    local suffix = text({
        Position = UDim2.fromOffset(42 + titleWidth, 0), Size = UDim2.fromOffset(60, HEADER_H), Text = window.Suffix,
        FontFace = Fonts.Medium, TextSize = 13, ZIndex = 7, Parent = body,
    })
    paint(suffix, "TextColor3", "Accent")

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
    window._footerGems = placeGems(footer, FOOTER_GEMS, "footgem", 9, 0.86)
    for _, g in ipairs(window._footerGems) do
        g.y -= FOOTER_Y + 1
        g.holder.Position = UDim2.fromOffset(g.x, g.y)
    end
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

    window._root, window._rootScale, window._body, window._gemLayer = root, rootScale, body, gemLayer

    connect(RunService.RenderStepped, function()
        if not window.Visible or not Library.Animations or not gemLayer.Visible then return end
        local t = os.clock()
        for _, group in ipairs({ window._gems, window._footerGems }) do
            for _, g in ipairs(group) do
                g.holder.Position = UDim2.fromOffset(g.x, g.y + math.sin(t * g.speed) * 3)
            end
        end
    end)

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

function Window:SetBackground(on)
    self._gemLayer.Visible = on
    for _, g in ipairs(self._footerGems) do g.holder.Visible = on end
end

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
    assert(not self._plain, "linnet: a page either has tabs or panels straight on it, not both")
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
        assert(#self.Tabs == 0, "linnet: a page either has tabs or panels straight on it, not both")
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
    if env.LinnetUI == self then env.LinnetUI = nil end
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
    interface:AddToggle("ui_background", {
        Text = "Background texture", Default = true, Callback = function(on) window:SetBackground(on) end,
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

    local dots = accent:AddCustom(30)
    local rings = {}
    local function markDot()
        for i, r in ipairs(rings) do r.Visible = Library.Accents[i] == Theme.Accent end
    end
    for i, colour in ipairs(Library.Accents) do
        local x = 20.5 + (i - 1) * 28
        local dot = new("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, 14), Size = UDim2.fromOffset(16, 16),
            BackgroundColor3 = colour, BorderSizePixel = 0, ZIndex = 7, Parent = dots,
        })
        corner(dot, FULL)
        local ringFrame = frame({
            AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, 14), Size = UDim2.fromOffset(21, 21),
            Visible = false, ZIndex = 7, Parent = dots,
        })
        corner(ringFrame, FULL)
        stroke(ringFrame, "Accent", 1.5)
        rings[i] = ringFrame
        local button = hit(dots, {
            AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, 14), Size = UDim2.fromOffset(24, 24), ZIndex = 8,
        })
        button.MouseButton1Click:Connect(function() accentColor:Set(colour) end)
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
Library:Notify("Linnet loaded, " .. Library.KeyName(Library.MenuKey) .. " hides the menu")
