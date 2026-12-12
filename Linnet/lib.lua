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

local function pointer(input)
    if input and input.UserInputType == Enum.UserInputType.Touch then
        return Vector2.new(input.Position.X, input.Position.Y) + GuiService:GetGuiInset()
    end
    return UserInputService:GetMouseLocation()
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
local FAMILY = "rbxasset://fonts/families/BuilderSans.json"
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
local MainScale = new("UIScale", { Parent = MainGui })
local TopScale = new("UIScale", { Parent = TopGui })
Library.Gui, Library.TopGui = MainGui, TopGui

local function toUnits(gui, p)
    return (p - gui.AbsolutePosition) / Library.Scale
end

local function viewUnits(gui)
    return gui.AbsoluteSize / Library.Scale
end

function Library:SetScale(s)
    s = math.clamp(tonumber(s) or 1, 0.5, 2)
    self.Scale = s
    MainScale.Scale, TopScale.Scale = s, s
end

-- flags
function Library:_set(flag, value)
    if not flag then return end
    self.Flags[flag] = value
    self:_refreshDeps()
end

function Library:_depends(row, rule)
    if not rule then return end
    local dim = fill(row, "Panel", {
        Size = UDim2.fromScale(1, 1), BackgroundTransparency = 0.4, ZIndex = 40, Visible = false, Active = true,
    })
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

-- an icon is a size x size frame of stroke pieces; colour is a theme key or a function of the theme
local function icon(parent, name, size, key, width, z)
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

local function gem(parent, axisX, axisY, opts)
    local z, fade = opts.ZIndex or 1, opts.Transparency
    local holder = frame({ Size = UDim2.fromOffset(0, 0), ZIndex = z, Parent = parent })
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
    local as = anchor.AbsoluteSize / Library.Scale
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
    local width = opts.Width or anchor.AbsoluteSize.X / Library.Scale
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
local PICK_W, PICK_INNER, SV_H = 196, 172, 110

local function openPicker(owner, anchor, get, set, allowAlpha)
    local colour, alpha = get()
    local h, s, v = colour:ToHSV()
    local height = allowAlpha and 198 or 180
    local wrap, face = shell(PICK_W)

    local sv = new("Frame", {
        Position = UDim2.fromOffset(12, 12), Size = UDim2.fromOffset(PICK_INNER, SV_H),
        BackgroundColor3 = Color3.fromHSV(h, 1, 1), BorderSizePixel = 0, ZIndex = 51, Parent = face,
    })
    corner(sv, 3)
    local white = new("Frame", {
        Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0,
        ZIndex = 52, Parent = sv,
    })
    corner(white, 3)
    new("UIGradient", { Transparency = NumberSequence.new(0, 1), Parent = white })
    local black = new("Frame", {
        Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0,
        ZIndex = 53, Parent = sv,
    })
    corner(black, 3)
    new("UIGradient", { Transparency = NumberSequence.new(1, 0), Rotation = 90, Parent = black })
    local cursor = frame({
        AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(9, 9), ZIndex = 54, Parent = sv,
    })
    corner(cursor, FULL)
    new("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 1.5, Parent = cursor })

    local hueY = 12 + SV_H + 10
    local hueBar = new("Frame", {
        Position = UDim2.fromOffset(12, hueY), Size = UDim2.fromOffset(PICK_INNER, 10),
        BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 51, Parent = face,
    })
    corner(hueBar, 3)
    local rainbow = {}
    for k = 0, 6 do
        table.insert(rainbow, ColorSequenceKeypoint.new(k / 6, Color3.fromHSV((k / 6) % 1, 1, 1)))
    end
    new("UIGradient", { Color = ColorSequence.new(rainbow), Parent = hueBar })
    local hueKnob = new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(0, -2), Size = UDim2.fromOffset(4, 14),
        BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 52, Parent = hueBar,
    })
    corner(hueKnob, 2)

    local alphaBar, alphaFill, alphaKnob
    local alphaY = hueY + 18
    if allowAlpha then
        alphaBar = frame({
            Position = UDim2.fromOffset(12, alphaY), Size = UDim2.fromOffset(PICK_INNER, 10), ZIndex = 51,
            Parent = face,
        })
        checker(alphaBar, Vector2.new(PICK_INNER, 10), 5, 51)
        alphaFill = new("Frame", {
            Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, ZIndex = 52, Parent = alphaBar,
        })
        new("UIGradient", { Transparency = NumberSequence.new(1, 0), Parent = alphaFill })
        alphaKnob = new("Frame", {
            AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(0, -2), Size = UDim2.fromOffset(4, 14),
            BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 53, Parent = alphaBar,
        })
        corner(alphaKnob, 2)
    end

    local rowY = (allowAlpha and alphaY or hueY) + 22
    local hexBox = text({
        Class = "TextBox", Position = UDim2.fromOffset(12, rowY), Size = UDim2.fromOffset(90, 18),
        FontFace = Fonts.Medium, TextColor3 = Theme.Text, ZIndex = 51, Parent = face,
    })
    local alphaText = text({
        Position = UDim2.fromOffset(12, rowY), Size = UDim2.fromOffset(PICK_INNER, 18), TextColor3 = Theme.Value,
        TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 51, Visible = allowAlpha and true or false, Parent = face,
    })

    local function push()
        colour = Color3.fromHSV(h, s, v)
        sv.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
        cursor.Position = UDim2.fromScale(s, 1 - v)
        hueKnob.Position = UDim2.new(h, 0, 0, -2)
        if alphaBar then
            alphaFill.BackgroundColor3 = colour
            alphaKnob.Position = UDim2.new(1 - alpha, 0, 0, -2)
            alphaText.Text = math.floor((1 - alpha) * 100 + 0.5) .. "%"
        end
        if not hexBox:IsFocused() then hexBox.Text = hex(colour) end
        set(colour, alpha)
    end

    local function dragOn(area, apply)
        area.InputBegan:Connect(function(input)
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
    dragOn(black, function(x, y) s, v = x, 1 - y end)
    dragOn(hueBar, function(x) h = math.min(x, 0.9999) end)
    if alphaBar then dragOn(alphaBar, function(x) alpha = 1 - x end) end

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
        Fill = "LogoFill", Line = "LogoLine", ZIndex = 81,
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

local function placeGems(parent, spots, z, fade)
    local out = {}
    for i, g in ipairs(spots) do
        local holder = gem(parent, Vector2.new(g[3], g[4]), Vector2.new(g[5], g[6]), {
            ZIndex = z, Transparency = fade,
        })
        holder.Position = UDim2.fromOffset(g[1], g[2])
        table.insert(out, { holder = holder, x = g[1], y = g[2], speed = 0.45 + 0.06 * i })
    end
    return out
end

local function shadow(root)
    for i = 1, 10 do
        local grow = i * 2.5
        local f = new("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 1),
            Size = UDim2.new(1, grow * 2, 1, grow * 2), BackgroundColor3 = Color3.new(0, 0, 0),
            BackgroundTransparency = 0.975, BorderSizePixel = 0, ZIndex = 0, Parent = root,
        })
        corner(f, 8 + grow)
    end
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
    window._gems = placeGems(gemLayer, GEMS, 1)

    local pagesFrame = frame({ Size = UDim2.fromScale(1, 1), ZIndex = 5, Parent = body })
    window._pagesFrame = pagesFrame

    local drag = hit(body, { Size = UDim2.new(1, 0, 0, HEADER_H), ZIndex = 6 })
    drag.InputBegan:Connect(function(input)
        if not isClick(input) then return end
        local start, from = pointer(input), root.Position
        trackDrag(function(p)
            local d = (p - start) / Library.Scale
            root.Position = UDim2.new(from.X.Scale, from.X.Offset + d.X, from.Y.Scale, from.Y.Offset + d.Y)
        end)
    end)

    local logo = gem(body, Vector2.new(0.94, 0), Vector2.new(0, 0.94), {
        Fill = "LogoFill", Line = "LogoLine", ZIndex = 7,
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
    window._footerGems = placeGems(footer, FOOTER_GEMS, 9, 0.86)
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

    table.insert(Library.Windows, window)
    return window
end

function Window:SetVisible(on)
    self.Visible = on
    local root, scale = self._root, self._rootScale
    if on then
        root.Visible = true
        scale.Scale = 0.96
        tween(scale, { Scale = 1 }, Motion.Base)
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
        local inner = frame({
            Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, ZIndex = 50, Parent = wrap,
        })
        local panel = Panel.new(inner, { Title = sopts.Title or opts.Text }, 0)

        gear.MouseButton1Click:Connect(function()
            if popupOwnedBy(gear) then closePopup() return end
            local height = inner.AbsoluteSize.Y / Library.Scale + 2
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
