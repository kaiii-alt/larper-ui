if _G.Larp and _G.Larp._Destroy then pcall(_G.Larp._Destroy) end

local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local LocalPlayer = Players.LocalPlayer
local Mouse = LocalPlayer:GetMouse()
local Camera = workspace.CurrentCamera
local Assets = _G.LarpAssets

local Cfg = {
  Title = "Larp Client",
  Version = "2.3.2",
  ToggleKey = 0xA1,
  Font = Drawing.Fonts.System,
  FontWidth = 0.48,
  TextK = 1.12,
  Placeholder = "Stormmed...",
  Avatar = true,
  Rims = true,
  Folder = "LarpClient",
  Modules = true,
  CenterBoth = true,
  Scale = 1.5,
  Light = false,
  Cards = "Filled",
  Enabled = "Glow",
  Switches = "Pill",
  Sliders = "Pill",
  Rounding = 100,
  AccentGlow = true,
  Ripple = true,
  HoverLift = true,
  CustomMenu = true,
  Primary = { 234, 234, 234 },
  Secondary = { 160, 160, 160 },
  Gradient = false,
  Backdrop = "None",
  Dim = 42,
  Blur = 2,
  BlurArea = "Window",
  Intensity = 0.55,
  Radius = 1,
  Open = "Fade",
  Close = "Reverse",
  Speed = 280,
  Opacity = 88,
  UiScale = 80,
}

local function Clamp(v, a, b)
  if v < a then return a elseif v > b then return b end
  return v
end

local function px(v) return math.floor(v + 0.5) end

local function RGB(r, g, b) return px(Clamp(r, 0, 255)) * 65536 + px(Clamp(g, 0, 255)) * 256 + px(Clamp(b, 0, 255)) end

local function Split(c) return math.floor(c / 65536) % 256, math.floor(c / 256) % 256, c % 256 end

local function Lerp(a, b, t)
  local ar, ag, ab = Split(a)
  local br, bg, bb = Split(b)
  return RGB(ar + (br - ar) * t, ag + (bg - ag) * t, ab + (bb - ab) * t)
end

local C, G, M, Cf, HX = {}, {}, {}, {}, {}
C.BLACK = 0
C.SNOW = RGB(255, 255, 255)
C.SUCCESS = RGB(135, 221, 176)
C.DARK = RGB(24, 24, 27)

local function ApplyTheme()
  if Cfg.Light then
    C.TEXT, C.MUTED, C.QUIET = RGB(23, 23, 26), RGB(94, 94, 104), RGB(138, 138, 148)
    C.SOLID, C.INPUT, C.ELEVATED = RGB(246, 246, 248), C.SNOW, C.SNOW
    C.SWITCH_OFF, C.KNOB_OFF = RGB(208, 208, 214), C.SNOW
  else
    C.TEXT, C.MUTED, C.QUIET = RGB(245, 245, 247), RGB(142, 142, 152), RGB(98, 98, 107)
    C.SOLID, C.INPUT, C.ELEVATED = RGB(17, 17, 21), RGB(17, 17, 20), RGB(23, 23, 27)
    C.SWITCH_OFF, C.KNOB_OFF = RGB(46, 46, 49), RGB(207, 207, 214)
  end
end
ApplyTheme()

local function Lum(c)
  local r, g, b = Split(c)
  return (0.299 * r + 0.587 * g + 0.114 * b) / 255
end

local function Accent()
  local c = RGB(Cfg.Primary[1], Cfg.Primary[2], Cfg.Primary[3])
  if Cfg.Gradient then
    c = Lerp(c, RGB(Cfg.Secondary[1], Cfg.Secondary[2], Cfg.Secondary[3]), (math.sin(tick() * 2) + 1) / 2)
  end
  if Cfg.Light and Lum(c) > 0.75 then return C.TEXT end
  return c
end

local function OnAccent()
  if Lum(Accent()) > 0.6 then return C.DARK end
  return C.SNOW
end

local function Chromatic()
  local p = Cfg.Primary
  return math.max(p[1], p[2], p[3]) - math.min(p[1], p[2], p[3]) > 30
end

local Live, Free, All, Scopes = {}, {}, {}, {}
local Frame = 0
local Scope = { key = "root", layer = 3, seq = 0, n = {}, frame = 0 }
local Root = Scope
local Colors = {}
local ColorCount = 0

local function C3(c)
  local v = Colors[c]
  if not v then
    if ColorCount > 4000 then Colors, ColorCount = {}, 0 end
    local r, g, b = Split(c)
    v = Color3.fromRGB(r, g, b)
    Colors[c] = v
    ColorCount = ColorCount + 1
  end
  return v
end

local function Enter(key, layer)
  local prev = Scope
  local sc = Scopes[key]
  if not sc then sc = { key = key }; Scopes[key] = sc end
  if sc.frame ~= Frame then sc.frame, sc.seq, sc.n = Frame, 0, {} end
  sc.layer = layer or prev.layer
  Scope = sc
  return prev
end

local function Leave(prev) Scope = prev end

local function Release(id, rec)
  if rec.l.Shown then rec.l.Shown = false; rec.o.Visible = false end
  rec.l = { D = rec.l.D }
  local list = Free[rec.bucket]
  if not list then list = {}; Free[rec.bucket] = list end
  list[#list + 1] = rec
  Live[id] = nil
end

local function Take(kind, data)
  local n = (Scope.n[kind] or 0) + 1
  Scope.n[kind] = n
  local id = Scope.key .. "/" .. kind .. n
  local bucket = data or kind
  local rec = Live[id]
  if rec and rec.bucket ~= bucket then Release(id, rec); rec = nil end
  if not rec then
    local list = Free[bucket]
    if list and #list > 0 then rec = table.remove(list)
    else
      rec = { o = Drawing.new(kind == "Outline" and "Square" or kind), l = {}, bucket = bucket }
      All[#All + 1] = rec
    end
    Live[id] = rec
  end
  rec.f = Frame
  return rec.o, rec.l
end

local function BeginFrame()
  Frame = Frame + 1
  Root.frame, Root.seq, Root.n = Frame, 0, {}
  Scope = Root
end

local function EndFrame()
  for id, rec in pairs(Live) do
    if rec.f ~= Frame then Release(id, rec) end
  end
end

local function Place(o, l, x, y, w, h)
  if l.X ~= x or l.Y ~= y then l.X, l.Y = x, y; o.Position = Vector2.new(x, y) end
  if w and (l.W ~= w or l.H ~= h) then l.W, l.H = w, h; o.Size = Vector2.new(w, h) end
end

local function Stamp(o, l, a)
  local z = Scope.layer * 10000 + Scope.seq
  if l.Z ~= z then l.Z = z; o.ZIndex = z end
  if l.A ~= a then l.A = a; o.Transparency = a end
  if not l.Shown then l.Shown = true; o.Visible = true end
end

local Gx, Gy, S, Fade = 0, 0, 1, 1
local Clip = nil
local TF = { on = false, cx = 0, cy = 0, kx = 1, ky = 1, ty = 0 }
local GEO = nil
local ImageFade = 1

local function Warp(x1, y1, x2, y2)
  if not TF.on then return x1, y1, x2, y2 end
  x1 = TF.cx + (x1 - TF.cx) * TF.kx
  x2 = TF.cx + (x2 - TF.cx) * TF.kx
  y1 = TF.cy + (y1 - TF.cy) * TF.ky + TF.ty
  y2 = TF.cy + (y2 - TF.cy) * TF.ky + TF.ty
  return x1, y1, x2, y2
end

local function SetClip(x, y, w, h)
  if not x or GEO then Clip = nil return end
  local x1, y1, x2, y2 = Warp(Gx + x * S, Gy + y * S, Gx + (x + w) * S, Gy + (y + h) * S)
  Clip = { px(x1), px(y1), px(x2), px(y2), x, y, x + w, y + h }
end

function G.Tri(ax, ay, bx, by, cx, cy, col, a)
  local o, l = Take("Triangle")
  ax, ay, bx, by, cx, cy = px(ax), px(ay), px(bx), px(by), px(cx), px(cy)
  if l.AX ~= ax or l.AY ~= ay then l.AX, l.AY = ax, ay; o.PointA = Vector2.new(ax, ay) end
  if l.BX ~= bx or l.BY ~= by then l.BX, l.BY = bx, by; o.PointB = Vector2.new(bx, by) end
  if l.CX ~= cx or l.CY ~= cy then l.CX, l.CY = cx, cy; o.PointC = Vector2.new(cx, cy) end
  if l.C ~= col then l.C = col; o.Color = C3(col) end
  if not l.F then l.F = true; o.Filled = true end
  Stamp(o, l, a)
end

function G.Fan(poly, col, a)
  local n = #poly
  for i = 3, n - 3, 2 do
    G.Tri(poly[1], poly[2], poly[i], poly[i + 1], poly[i + 2], poly[i + 3], col, a)
  end
end

function G.RoundedPoly(x1, y1, x2, y2, r, detail)
  if r < 2.5 then return { x1, y1, x2, y1, x2, y2, x1, y2 } end
  local seg = math.min(detail or 4, r > 9 and 4 or (r > 5 and 3 or 2))
  local out = {}
  local corners = { { x2 - r, y1 + r, -1.5708 }, { x2 - r, y2 - r, 0 }, { x1 + r, y2 - r, 1.5708 }, { x1 + r, y1 + r, 3.14159 } }
  for _, c in ipairs(corners) do
    for i = 0, seg do
      local t = c[3] + 1.5708 * i / seg
      out[#out + 1] = c[1] + math.cos(t) * r
      out[#out + 1] = c[2] + math.sin(t) * r
    end
  end
  return out
end

function G.Cross(ax, ay, bx, by, x, y)
  return (bx - ax) * (y - ay) - (by - ay) * (x - ax)
end

function G.ClipPoly(poly, cell)
  local out = poly
  local c, m = cell.poly, #cell.poly
  for e = 1, m, 2 do
    local ax, ay = c[e], c[e + 1]
    local bx, by = c[(e + 1) % m + 1], c[(e + 2) % m + 1]
    local src = out
    out = {}
    local n = #src
    if n == 0 then break end
    local px0, py0 = src[n - 1], src[n]
    local d0 = G.Cross(ax, ay, bx, by, px0, py0)
    for i = 1, n, 2 do
      local qx, qy = src[i], src[i + 1]
      local d1 = G.Cross(ax, ay, bx, by, qx, qy)
      if (d1 >= 0) ~= (d0 >= 0) then
        local t = d0 / (d0 - d1)
        out[#out + 1] = px0 + (qx - px0) * t
        out[#out + 1] = py0 + (qy - py0) * t
      end
      if d1 >= 0 then
        out[#out + 1] = qx
        out[#out + 1] = qy
      end
      px0, py0, d0 = qx, qy, d1
    end
  end
  return out
end

function G.NewCell(poly)
  local n = #poly / 2
  local sx, sy, x1, y1, x2, y2 = 0, 0, 1e9, 1e9, -1e9, -1e9
  for i = 1, #poly, 2 do
    local x, y = poly[i], poly[i + 1]
    sx, sy = sx + x, sy + y
    x1, y1, x2, y2 = math.min(x1, x), math.min(y1, y), math.max(x2, x), math.max(y2, y)
  end
  return { poly = poly, cx = sx / n, cy = sy / n, x1 = x1, y1 = y1, x2 = x2, y2 = y2, dx = 0, dy = 0, cos = 1, sin = 0, alpha = 1 }
end

function G.CellAt(x, y)
  local best, bd = GEO.cells[1], 1e18
  for _, c in ipairs(GEO.cells) do
    if x >= c.x1 and x <= c.x2 and y >= c.y1 and y <= c.y2 then
      local inside = true
      local p, m = c.poly, #c.poly
      for e = 1, m, 2 do
        if G.Cross(p[e], p[e + 1], p[(e + 1) % m + 1], p[(e + 2) % m + 1], x, y) < 0 then inside = false break end
      end
      if inside then return c end
    end
    local d = (c.cx - x) ^ 2 + (c.cy - y) ^ 2
    if d < bd then best, bd = c, d end
  end
  return best
end

function G.Move(c, x, y)
  local ux, uy = x - c.cx, y - c.cy
  return c.cx + ux * c.cos - uy * c.sin + c.dx, c.cy + ux * c.sin + uy * c.cos + c.dy
end

function G.TiltPoint(x, y)
  local ux, uy = (x - GEO.cx) * GEO.kx, (y - GEO.cy) * GEO.ky
  return GEO.cx + ux * GEO.cos - uy * GEO.sin, GEO.cy + ux * GEO.sin + uy * GEO.cos
end

function G.Piece(poly, c, col, a)
  local out = {}
  for i = 1, #poly, 2 do out[i], out[i + 1] = G.Move(c, poly[i], poly[i + 1]) end
  G.Fan(out, col, a * c.alpha)
end

function G.Emit(x1, y1, x2, y2, r, col, a)
  local small = math.max(x2 - x1, y2 - y1) <= 60
  local poly = G.RoundedPoly(x1, y1, x2, y2, math.min(r, (x2 - x1) / 2, (y2 - y1) / 2), small and 1 or 4)
  if GEO.kind == "tilt" then
    for i = 1, #poly, 2 do poly[i], poly[i + 1] = G.TiltPoint(poly[i], poly[i + 1]) end
    G.Fan(poly, col, a)
    return
  end
  if math.max(x2 - x1, y2 - y1) <= GEO.size then
    G.Piece(poly, G.CellAt((x1 + x2) / 2, (y1 + y2) / 2), col, a)
    return
  end
  for _, c in ipairs(GEO.cells) do
    if c.alpha > 0.02 and x1 < c.x2 and x2 > c.x1 and y1 < c.y2 and y2 > c.y1 then
      local part = G.ClipPoly(poly, c)
      if #part >= 6 then G.Piece(part, c, col, a) end
    end
  end
end

function G.Slab(x1, y1, x2, y2, col, a)
  if x2 <= x1 or y2 <= y1 then return end
  local o, l = Take("Square")
  Place(o, l, x1, y1, x2 - x1, y2 - y1)
  if l.C ~= col then l.C = col; o.Color = C3(col) end
  if not l.F then l.F = true; o.Filled = true end
  if l.R ~= 0 then l.R = 0; o.Corner = 0 end
  Stamp(o, l, a)
end

function G.Inset(r, d)
  local v = r - d - 0.5
  return px(r - math.sqrt(math.max(0, r * r - v * v)))
end

function G.ClippedShape(outline, x1, y1, x2, y2, r, col, a)
  local cx1, cy1, cx2, cy2 = Clip[1], Clip[2], Clip[3], Clip[4]
  local function Line(ax, ay, bx, by) G.Slab(math.max(ax, cx1), math.max(ay, cy1), math.min(bx, cx2), math.min(by, cy2), col, a) end
  r = px(math.min(r, (x2 - x1) / 2, (y2 - y1) / 2))
  if outline then
    local top, bot = math.max(y1 + r, y1 + 1), math.min(y2 - r, y2 - 1)
    Line(x1, top, x1 + 1, bot)
    Line(x2 - 1, top, x2, bot)
    if r == 0 then
      Line(x1, y1, x2, y1 + 1)
      Line(x1, y2 - 1, x2, y2)
      return
    end
    Line(x1 + G.Inset(r, 0), y1, x2 - G.Inset(r, 0), y1 + 1)
    Line(x1 + G.Inset(r, 0), y2 - 1, x2 - G.Inset(r, 0), y2)
    for d = 1, r - 1 do
      local now, before = G.Inset(r, d), G.Inset(r, d - 1)
      local run = math.max(1, before - now)
      Line(x1 + now, y1 + d, x1 + now + run, y1 + d + 1)
      Line(x2 - now - run, y1 + d, x2 - now, y1 + d + 1)
      Line(x1 + now, y2 - d - 1, x1 + now + run, y2 - d)
      Line(x2 - now - run, y2 - d - 1, x2 - now, y2 - d)
    end
    return
  end
  for d = 0, r - 1 do
    local i = G.Inset(r, d)
    Line(x1 + i, y1 + d, x2 - i, y1 + d + 1)
    Line(x1 + i, y2 - d - 1, x2 - i, y2 - d)
  end
  Line(x1, y1 + r, x2, y2 - r)
end

local function Shape(kind, x, y, w, h, col, a, r)
  Scope.seq = Scope.seq + 1
  a = (a or 1) * Fade
  if a <= 0.004 or w <= 0 or h <= 0 then return end
  local ax, ay, bx, by = Warp(Gx + x * S, Gy + y * S, Gx + (x + w) * S, Gy + (y + h) * S)
  local x1, y1, x2, y2 = px(ax), px(ay), px(bx), px(by)
  if x2 <= x1 then x2 = x1 + 1 end
  if y2 <= y1 then y2 = y1 + 1 end
  r = (r or 0) * S * Cfg.Rounding / 100
  if GEO then
    if kind == "Outline" or a < 0.025 or (col == C.BLACK and a < 0.3) then return end
    G.Emit(x1, y1, x2, y2, r, col, a)
    return
  end
  if Clip then
    if x2 <= Clip[1] or x1 >= Clip[3] or y2 <= Clip[2] or y1 >= Clip[4] then return end
    if x1 < Clip[1] or y1 < Clip[2] or x2 > Clip[3] or y2 > Clip[4] then
      G.ClippedShape(kind == "Outline", x1, y1, x2, y2, r, col, a)
      return
    end
  end
  local o, l = Take(kind)
  Place(o, l, x1, y1, x2 - x1, y2 - y1)
  local cr = px(math.min(r, (x2 - x1) / 2, (y2 - y1) / 2))
  if l.C ~= col then l.C = col; o.Color = C3(col) end
  if kind == "Outline" then
    if l.F ~= false then l.F = false; o.Filled = false; o.Thickness = 1 end
  elseif not l.F then l.F = true; o.Filled = true end
  if l.R ~= cr then l.R = cr; o.Corner = cr end
  Stamp(o, l, a)
end

local function Box(x, y, w, h, col, a, r) Shape("Square", x, y, w, h, col, a, r) end

local function Rim(x, y, w, h, col, a, r)
  if Cfg.Rims then Shape("Outline", x, y, w, h, col, a, r) end
end

local function Hair(x, y, w, a)
  Box(x, y, w, 1 / S, C.TEXT, a or 0.07)
end

local function Glow(x, y, w, h, r, col, a, size)
  if a <= 0.01 or GEO or (col ~= C.BLACK and not Cfg.AccentGlow) then return end
  local n = Clamp(px(size * S), 2, 22)
  for i = 1, n do
    local g = i / S
    local f = 1 - (i - 1) / n
    Rim(x - g, y - g, w + g * 2, h + g * 2, col, a * f * f, r + g)
  end
end

local function Soft(x, y, w, h, r, a, drop, spread)
  if a <= 0.01 then return end
  for i = 5, 1, -1 do
    local g = spread * i / 5
    Box(x - g, y - g + drop, w + g * 2, h + g * 2, C.BLACK, a / 5, r + g)
  end
end

local function Bloom() return Cfg.Intensity / 0.55 end

local function FontPx(size, scale)
  return math.max(9, px(size * scale * Cfg.TextK))
end

local function TextW(str, size)
  return #str * FontPx(size, Cfg.Scale) * Cfg.FontWidth / Cfg.Scale
end

local function Str(str, x, cy, size, col, a, align)
  Scope.seq = Scope.seq + 1
  a = (a or 1) * Fade
  if str == "" or a <= 0.004 then return end
  local fs = FontPx(size, S)
  local X, Y = Gx + x * S, Gy + cy * S
  if GEO then
    if GEO.kind == "tilt" then X, Y = G.TiltPoint(X, Y)
    else
      local c = G.CellAt(X, Y)
      X, Y = G.Move(c, X, Y)
      a = a * c.alpha
    end
    a = a * GEO.text
    if a <= 0.004 then return end
  end
  if TF.on then
    local ax, ay = Warp(X, Y, X, Y)
    X, Y = ax, ay
    fs = math.max(2, px(fs * math.min(TF.kx, TF.ky)))
  end
  local w = #str * fs * Cfg.FontWidth
  local center = align == "center"
  local left = X
  if center then left = X - w / 2 elseif align == "right" then X = X - w; left = X end
  local top = Y - fs / 2
  if Clip then
    if left < Clip[1] - 2 or left > Clip[3] then return end
    local over = math.max(0, Clip[2] - top, top + fs - Clip[4])
    if over >= fs * 0.55 then return end
    a = a * (1 - over / (fs * 0.55))
  end
  local o, l = Take("Text")
  if l.T ~= str then l.T = str; o.Text = str end
  if l.C ~= col then l.C = col; o.Color = C3(col) end
  if l.Ft ~= Cfg.Font then l.Ft = Cfg.Font; o.Font = Cfg.Font; o.Outline = false end
  if l.S ~= fs then l.S = fs; o.Size = fs end
  if l.Ce ~= center then l.Ce = center; o.Center = center end
  local drawY = top
  if center then
    if not Cfg.CenterBoth then drawY = top else drawY = Y end
  end
  Place(o, l, px(X), px(drawY))
  Stamp(o, l, a)
end

local function Cut(str, size, room)
  if TextW(str, size) <= room then return str end
  local n = math.max(1, math.floor(room / math.max(0.1, TextW("a", size))) - 2)
  return string.sub(str, 1, n) .. ".."
end

local function Wrap(str, size, room)
  local lines, line = {}, ""
  for word in string.gmatch(str, "%S+") do
    local try = line == "" and word or (line .. " " .. word)
    if TextW(try, size) > room and line ~= "" then
      lines[#lines + 1] = line
      line = word
    else
      line = try
    end
  end
  if line ~= "" then lines[#lines + 1] = line end
  return lines
end

local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local B64Map = {}
for i = 1, 64 do B64Map[string.byte(B64, i)] = i - 1 end

local function Decode(str)
  local out, acc, nb = {}, 0, 0
  for i = 1, #str do
    local v = B64Map[string.byte(str, i)]
    if v then
      acc = acc * 64 + v
      nb = nb + 6
      if nb >= 8 then
        nb = nb - 8
        local p = 2 ^ nb
        local byte = math.floor(acc / p)
        out[#out + 1] = string.char(byte)
        acc = acc - byte * p
      end
    end
  end
  return table.concat(out)
end

local Decoded = {}

local function ImagePx(data, x, y, w, h, a, round)
  Scope.seq = Scope.seq + 1
  a = (a or 1) * Fade * ImageFade
  if a <= 0.004 or GEO then return end
  local ax, ay, bx, by = Warp(x, y, x + w, y + h)
  x, y, w, h = px(ax), px(ay), math.max(1, px(bx - ax)), math.max(1, px(by - ay))
  if Clip then
    if x < Clip[1] - 1 or x + w > Clip[3] + 1 then return end
    local over = math.max(0, Clip[2] - y, y + h - Clip[4])
    if over >= h * 0.35 then return end
    a = a * (1 - over / (h * 0.35))
  end
  local o, l = Take("Image", data)
  if l.D ~= data then l.D = data; o.Data = data end
  round = round or 0
  if l.Ro ~= round then l.Ro = round; o.Rounding = round end
  Place(o, l, x, y, w, h)
  Stamp(o, l, a)
end

local function Bytes(asset)
  local d = Decoded[asset]
  if not d then
    d = Decode(asset[3])
    Decoded[asset] = d
  end
  return d
end

local function ScaleIndex()
  if not Assets then return 3 end
  local best, bd = 1, math.huge
  for i, v in ipairs(Assets.scales) do
    local d = math.abs(v - Cfg.Scale)
    if d < bd then best, bd = i, d end
  end
  return best
end

local SI = 3

local function Skin()
  if Cfg.Light and Assets.dark then return Assets.dark end
  return Assets
end

local function Picture(as, x, y, a, size)
  local w = size and size * S or as[1] * S / Assets.scales[SI]
  ImagePx(Bytes(as), Gx + x * S - w / 2, Gy + y * S - w / 2, w, w, a)
end

local function Nearest(set, want)
  local best = set[1]
  for _, as in ipairs(set) do
    if math.abs(as[1] - want) < math.abs(best[1] - want) then best = as end
  end
  return best
end

local function Icon(name, cx, cy, a, size)
  if not Assets then return end
  local set = Skin().icons[name]
  if not set then return end
  if size then Picture(Nearest(set, size * S), cx, cy, a, size)
  else Picture(set[SI], cx, cy, a) end
end

local function Logo(cx, cy, size, a)
  if Assets then Picture(Nearest(Skin().logo, size * S), cx, cy, a or 1, size) end
end

local function Big(str, x, cy, a) Str(str, x, cy, 13, C.TEXT, a) end

local function BigW(str) return TextW(str, 13) end

local Anims = {}

local function Anim(id, target, ms)
  local now = tick()
  local a = Anims[id]
  if not a then
    Anims[id] = { v = target, from = target, to = target, t = now }
    return target
  end
  if a.to ~= target then a.from, a.to, a.t = a.v, target, now end
  local p = math.min(1, (now - a.t) / (ms / 1000))
  local e = 1 - (1 - p) ^ 3
  a.v = a.from + (a.to - a.from) * e
  return a.v
end

local Input = { X = 0, Y = 0, Down = false, RDown = false, Click = false, RClick = false, Up = false }
local KeyWas, KeyHold = {}, {}
local MX, MY = -9999, -9999

local function ReadInput()
  local wd, wr = Input.Down, Input.RDown
  Input.X, Input.Y = Mouse.X, Mouse.Y
  local active = isrbxactive()
  Input.Down = (active and ismouse1pressed()) and true or false
  Input.RDown = (active and ismouse2pressed()) and true or false
  Input.Click = Input.Down and not wd
  Input.RClick = Input.RDown and not wr
  Input.Up = wd and not Input.Down
end

local function KeyEdge(vk)
  local d = iskeypressed(vk)
  local was = KeyWas[vk]
  KeyWas[vk] = d
  return d and not was
end

local function KeyRepeat(vk)
  local d = iskeypressed(vk)
  local now = tick()
  if not d then KeyHold[vk] = nil return false end
  local h = KeyHold[vk]
  if not h then KeyHold[vk] = now + 0.4 return true end
  if now >= h then KeyHold[vk] = now + 0.035 return true end
  return false
end

local KeyMap = {}
for i = 0, 25 do KeyMap[#KeyMap + 1] = { 0x41 + i, string.char(97 + i), string.char(65 + i) } end
for i = 0, 9 do KeyMap[#KeyMap + 1] = { 0x30 + i, tostring(i), string.sub(")!@#$%^&*(", i + 1, i + 1) } end
KeyMap[#KeyMap + 1] = { 0x20, " ", " " }
KeyMap[#KeyMap + 1] = { 0xBE, ".", ">" }
KeyMap[#KeyMap + 1] = { 0xBC, ",", "<" }
KeyMap[#KeyMap + 1] = { 0xBD, "-", "_" }
KeyMap[#KeyMap + 1] = { 0xBF, "/", "?" }
KeyMap[#KeyMap + 1] = { 0xBA, ";", ":" }
KeyMap[#KeyMap + 1] = { 0xBB, "=", "+" }

local KeyNames = { [0x08] = "Backspace", [0x09] = "Tab", [0x0D] = "Enter", [0x14] = "Caps", [0x20] = "Space", [0x21] = "PgUp",
  [0x22] = "PgDn", [0x23] = "End", [0x24] = "Home", [0x25] = "Left", [0x26] = "Up", [0x27] = "Right", [0x28] = "Down",
  [0x2D] = "Insert", [0x2E] = "Delete", [0xA0] = "LShift", [0xA1] = "RShift", [0xA2] = "LCtrl", [0xA3] = "RCtrl",
  [0xA4] = "LAlt", [0xA5] = "RAlt", [0x05] = "Mouse4", [0x06] = "Mouse5", [0xC0] = "`" }
for i = 0, 25 do KeyNames[0x41 + i] = string.char(65 + i) end
for i = 0, 9 do KeyNames[0x30 + i] = tostring(i) end
for i = 1, 12 do KeyNames[0x6F + i] = "F" .. i end

local function KeyName(vk)
  if not vk then return "Unbound" end
  return KeyNames[vk] or ("Key " .. vk)
end

local Focus = nil
local Capture = nil

local function StartEdit(id, text, filter, max, live, commit)
  Focus = { id = id, text = text, filter = filter, max = max or 40, live = live, commit = commit }
  for _, k in ipairs(KeyMap) do KeyWas[k[1]] = iskeypressed(k[1]) end
  KeyWas[0x0D], KeyWas[0x1B] = iskeypressed(0x0D), iskeypressed(0x1B)
end

local function EndEdit(apply)
  local f = Focus
  Focus = nil
  if f and apply and f.commit then f.commit(f.text) end
end

local function PollTyping()
  if not Focus then return end
  local shift = iskeypressed(0x10)
  local before = Focus.text
  for _, k in ipairs(KeyMap) do
    if KeyEdge(k[1]) then
      local ch = shift and k[3] or k[2]
      if (not Focus.filter or string.find(Focus.filter, ch, 1, true)) and #Focus.text < Focus.max then
        Focus.text = Focus.text .. ch
      end
    end
  end
  if KeyRepeat(0x08) and #Focus.text > 0 then Focus.text = string.sub(Focus.text, 1, #Focus.text - 1) end
  if Focus.live and before ~= Focus.text then Focus.live(Focus.text) end
  if KeyEdge(0x0D) then EndEdit(true) return end
  if KeyEdge(0x1B) then EndEdit(false) return end
end

local function Caret()
  return "|"
end

local function StartCapture(target)
  Capture = target
  for vk = 3, 254 do KeyWas[vk] = iskeypressed(vk) end
end

local function PollCapture()
  if not Capture then return end
  for vk = 5, 254 do
    if vk ~= 0x10 and vk ~= 0x11 and vk ~= 0x12 and KeyEdge(vk) then
      if vk == 0x1B or vk == 0x2E then Capture.set(nil) else Capture.set(vk) end
      Capture = nil
      return
    end
  end
end

local W, H = 566, 408
local Categories = {
  { name = "Favorites", icon = "star" }, { name = "Combat", icon = "swords" }, { name = "Movement", icon = "footprints" },
  { name = "Player", icon = "user" }, { name = "Visuals", icon = "eye" }, { name = "Cosmetics", icon = "paintbrush" },
  { name = "Base Finding", icon = "search" }, { name = "Misc", icon = "list" }, { name = "DonutSmp", icon = "donutsmp" },
}
local Tools = { { name = "Editor", icon = "panels-top-left" }, { name = "Configs", icon = "folder" }, { name = "Settings", icon = "settings" } }

local Modules = {}
local Presets = {}
local Saved = { fav = {}, profile = "default" }
local UI = {
  open = false, alive = false, gen = 0, view = "Modules", cat = "Combat", query = "", selected = nil, shown = nil,
  notes = {}, bounds = {}, fps = 60, started = 0, armed = 0, cfgQuery = "", silent = false,
  offX = 0, offY = 0, drag = nil, popup = nil, popupRect = nil, inPopup = false, help = "",
  favVersion = 0, listSig = nil, cells = nil, geoAt = 0, list = {}, p = 0, dt = 0.016, last = tick(), reveal = 0, inspAt = 0, tab = "GUI Settings", ripples = {},
  scroll = {}, hits = {}, configs = {}, avatar = nil, toast = nil, inputSent = nil,
}

local function Scroller(name)
  local s = UI.scroll[name]
  if not s then
    s = { cur = 0, target = 0, max = 0 }
    UI.scroll[name] = s
  end
  s.target = Clamp(s.target, 0, s.max)
  s.cur = s.cur + (s.target - s.cur) * 0.28
  if math.abs(s.target - s.cur) < 0.2 then s.cur = s.target end
  return s
end

local function Inside(x, y, w, h)
  return MX >= x and MX < x + w and MY >= y and MY < y + h
end

local function Hover(x, y, w, h)
  if not Inside(x, y, w, h) then return false end
  if Clip and not Inside(Clip[5], Clip[6], Clip[7] - Clip[5], Clip[8] - Clip[6]) then return false end
  local p = UI.popupRect
  if p and not UI.inPopup and Inside(p[1], p[2], p[3], p[4]) then return false end
  return true
end

local function Hit(x, y, w, h, click, right)
  local x2, y2 = x + w, y + h
  if Clip then
    x, y = math.max(x, Clip[5]), math.max(y, Clip[6])
    x2, y2 = math.min(x2, Clip[7]), math.min(y2, Clip[8])
    if x >= x2 or y >= y2 then return end
  end
  UI.hits[#UI.hits + 1] = { x, y, x2, y2, click, right, UI.inPopup }
end

local function Ease(p)
  p = Clamp(p, 0, 1)
  return 1 - (1 - p) ^ 3
end

local function ScrollBar(name, x, y, h)
  local s = UI.scroll[name]
  if not s or s.max <= 0 then return end
  local th = math.max(18, h * h / (h + s.max))
  local ty = y + (h - th) * (s.cur / s.max)
  local hov = Hover(x - 4, y, 10, h)
  Box(x, ty, 2, th, C.MUTED, hov and 0.75 or 0.4, 1)
  Hit(x - 4, y, 10, h, function()
    UI.drag = function()
      s.target = Clamp((MY - y - th / 2) / math.max(1, h - th), 0, 1) * s.max
      s.cur = s.target
    end
  end)
end

local function Toggle(x, y, t)
  local style = Cfg.Switches
  local on = Accent()
  local f = 2.7 * (1 - math.abs(t * 2 - 1))
  if style == "Minimal" then
    local kx = x + 12 * t - f * t * 0.5
    local knob = Chromatic() and on or RGB(104, 104, 112)
    Box(x + 3, y + 4.5, 20, 4, Lerp(C.SWITCH_OFF, Lerp(C.SWITCH_OFF, knob, 0.6), t), 1, 2)
    Glow(kx, y + 0.5, 12 + f * 0.5, 12, 6, on, 0.22 * t * Bloom(), 2.5 * Cfg.Radius)
    Box(kx, y + 0.5, 12 + f * 0.5, 12, Lerp(C.SNOW, knob, t), 1, 6)
    Box(kx + 4, y + 4.5, 4 + f * 0.5, 4, Lerp(RGB(96, 96, 104), C.SNOW, t), 1, 2)
    return
  end
  local tr, kr = 6.5, 4.5
  if style == "Square" then tr, kr = 3, 2 end
  Glow(x, y, 24, 13, tr, on, 0.3 * t * Bloom(), 3 * Cfg.Radius)
  Box(x, y, 24, 13, Lerp(C.SWITCH_OFF, on, t), 1, tr)
  local kx = x + 2 + 11 * t - f * t
  Box(kx - 0.5, y + 2.5, 10 + f, 10, C.BLACK, 0.16, kr + 0.5)
  Box(kx, y + 2, 9 + f, 9, Lerp(C.KNOB_OFF, OnAccent(), t), 1, kr)
end

local function Field(x, y, w, h, lit, r)
  Box(x, y, w, h, C.INPUT, 0.92, r or 6)
  Rim(x, y, w, h, C.TEXT, 0.09 + 0.5 * lit, r or 6)
end

local function Outlined(x, y, w, h, label, click, col)
  local hov = Hover(x, y, w, h)
  local d = Anim("out" .. label .. px(x), hov and 1 or 0, 160)
  local pressed = hov and Input.Down
  Glow(x, y, w, h, 6, C.TEXT, 0.14 * d * Bloom(), 3 * Cfg.Radius)
  Box(x, y, w, h, C.TEXT, pressed and 0.09 or 0.045 * d, 6)
  Rim(x, y, w, h, C.TEXT, 0.11 + 0.08 * d, 6)
  Str(label, x + w / 2, y + h / 2, 6.5, col or Lerp(C.MUTED, C.TEXT, d), 1, "center")
  Hit(x, y, w, h, click)
end

local function Panel(x, y, w, h, alpha)
  local keep = Fade
  Fade = Fade * (alpha or 1)
  Glow(x, y, w, h, 18, C.BLACK, 0.2, 9)
  Box(x, y, w, h, C.SOLID, Cfg.Opacity / 100, 18)
  Rim(x, y, w, h, C.TEXT, 0.08, 18)
  Fade = keep
end

local Setting = {}
Setting.__index = Setting

function Setting:Get() return self.Value end

function Setting:OnChange(fn)
  self.Callback = fn
  return self
end

function Setting:ShowWhen(fn)
  self.Visible = fn
  return self
end

local function Copy(v)
  if type(v) ~= "table" then return v end
  local o = {}
  for k, x in pairs(v) do o[k] = x end
  return o
end

function Setting:Set(v)
  if self.Kind == "slider" then
    v = Clamp(tonumber(string.format("%.6f", math.floor(v / self.Step + 0.5) * self.Step)), self.Min, self.Max)
    if v == self.Value then return end
  elseif self.Kind == "range" then
    v = { Clamp(v[1], self.Min, self.Max), Clamp(v[2], self.Min, self.Max) }
  end
  self.Value = v
  if self.Callback then
    if self.Kind == "range" then self.Callback(v[1], v[2])
    elseif self.Kind == "color" then self.Callback(v[1], v[2], v[3])
    else self.Callback(v) end
  end
end

local SettingSeq = 0

local function NewSetting(list, kind, name, default, cb, extra)
  SettingSeq = SettingSeq + 1
  local s = setmetatable({ Kind = kind, Name = name, Value = default, Default = Copy(default), Callback = cb, id = "s" .. SettingSeq }, Setting)
  if extra then for k, v in pairs(extra) do s[k] = v end end
  list[#list + 1] = s
  return s
end

local Builder = {}
Builder.__index = Builder

local function Add(mod, kind, name, default, cb, extra)
  for _, s in ipairs(mod.Settings) do
    if s.Name == name and s.Kind == kind then
      if cb then s.Callback = cb end
      return s
    end
  end
  return NewSetting(mod.Settings, kind, name, default, cb, extra)
end

function Builder:Toggle(name, default, cb) return Add(self, "toggle", name, default and true or false, cb) end
function Builder:Slider(name, default, min, max, step, cb) return Add(self, "slider", name, default, cb, { Min = min, Max = max, Step = step or 1 }) end
function Builder:Range(name, lo, hi, min, max, step, cb) return Add(self, "range", name, { lo, hi }, cb, { Min = min, Max = max, Step = step or 1 }) end
function Builder:Dropdown(name, options, default, cb) return Add(self, "dropdown", name, default or options[1], cb, { Options = options }) end
function Builder:Multi(name, options, selected, cb) return Add(self, "multi", name, selected or {}, cb, { Options = options }) end
function Builder:Color(name, rgb, cb) return Add(self, "color", name, { rgb[1], rgb[2], rgb[3] }, cb) end
function Builder:Text(name, default, cb) return Add(self, "text", name, default or "", cb) end
function Builder:Button(name, cb) return Add(self, "button", name, nil, cb) end
function Builder:Section(name) return Add(self, "section", name) end
function Builder:OnToggle(fn) self.Callback = fn return self end

function Builder:Find(name)
  for _, s in ipairs(self.Settings) do
    if s.Name == name then return s end
  end
  return nil
end

function Builder:Bind(vk) self.Key = vk return self end

function Builder:SetEnabled(on)
  on = on and true or false
  if self.Enabled == on then return end
  self.Enabled = on
  if not UI.silent and Cfg.Hud.notifications then
    UI.notes[#UI.notes + 1] = { title = on and "Enabled" or "Disabled", msg = self.Name, on = on, t = tick() }
    if #UI.notes > 5 then table.remove(UI.notes, 1) end
  end
  if not UI.silent then UI.flash = { text = self.Name .. (on and " enabled" or " disabled"), t = tick() } end
  if self.Callback then self.Callback(on) end
end

local function HSVtoRGB(h, s, v)
  local i = math.floor(h * 6)
  local f = h * 6 - i
  local p, q, t = v * (1 - s), v * (1 - f * s), v * (1 - (1 - f) * s)
  i = i % 6
  local r, g, b
  if i == 0 then r, g, b = v, t, p
  elseif i == 1 then r, g, b = q, v, p
  elseif i == 2 then r, g, b = p, v, t
  elseif i == 3 then r, g, b = p, q, v
  elseif i == 4 then r, g, b = t, p, v
  else r, g, b = v, p, q end
  return px(r * 255), px(g * 255), px(b * 255)
end

local function RGBtoHSV(r, g, b)
  r, g, b = r / 255, g / 255, b / 255
  local mx, mn = math.max(r, g, b), math.min(r, g, b)
  local d = mx - mn
  local h = 0
  if d > 0 then
    if mx == r then h = ((g - b) / d) % 6
    elseif mx == g then h = (b - r) / d + 2
    else h = (r - g) / d + 4 end
    h = h / 6
  end
  return h, mx == 0 and 0 or d / mx, mx
end

local function Fmt(n)
  local s = string.format("%.3f", n)
  s = string.gsub(s, "0+$", "")
  s = string.gsub(s, "%.$", "")
  return s
end

local function RowHeight(s, w)
  if s.Kind == "section" then return 18 end
  if s.Kind == "slider" and w < 240 then return 38 end
  if s.Kind == "themes" then return 50 end
  if s.Kind == "swatches" then return 18 end
  if s.Kind == "segmented" then return 22 end
  return 26
end

local function OpenPopup(s)
  if UI.popup and UI.popup.s == s then UI.popup = nil return end
  local p = { s = s, at = tick() }
  if s.Kind == "color" then p.h, p.sat, p.v = RGBtoHSV(s.Value[1], s.Value[2], s.Value[3]) end
  UI.popup = p
end

local function SliderDrag(s, x1, x2, knob)
  local f = Clamp((MX - x1) / (x2 - x1), 0, 1)
  local v = s.Min + (s.Max - s.Min) * f
  if s.Kind == "range" then
    v = Clamp(math.floor(v / s.Step + 0.5) * s.Step, s.Min, s.Max)
    local lo, hi = s.Value[1], s.Value[2]
    if knob == 1 then lo = math.min(v, hi) else hi = math.max(v, lo) end
    if lo ~= s.Value[1] or hi ~= s.Value[2] then s:Set({ lo, hi }) end
  else
    s:Set(v)
  end
end

local function SliderBar(x1, x2, cy, lo, hi, d, two)
  local style = Cfg.Sliders
  local c = Accent()
  local th, rad = 6, 3
  if style == "Minimal" then th, rad = 2, 1 elseif style == "Classic" then th, rad = 5, 1 end
  Box(x1, cy - th / 2, x2 - x1, th, C.TEXT, 0.13, rad)
  local a, b = x1 + (x2 - x1) * lo, x1 + (x2 - x1) * hi
  if two then
    Glow(a, cy - th / 2, b - a, th, rad, c, 0.2 * Bloom(), 2.5 * Cfg.Radius)
    Box(a, cy - th / 2, b - a, th, c, 1, rad)
  else
    Glow(x1, cy - th / 2, math.max(th, b - x1 + th / 2), th, rad, c, 0.2 * Bloom(), 2.5 * Cfg.Radius)
    Box(x1, cy - th / 2, math.max(th, b - x1 + th / 2), th, c, 1, rad)
  end
  local function Knob(at)
    if style == "Classic" then
      Box(at - 2.5, cy - 6, 5, 12, C.KNOB_OFF == C.SNOW and C.MUTED or C.SNOW, 1, 1)
    elseif style == "Minimal" then
      local k = 6 + 2 * d
      Box(at - k / 2, cy - k / 2, k, k, c, 1, k / 2)
    else
      local k = 6 + d
      Glow(at - k / 2, cy - k / 2, k, k, k / 2, c, (0.25 + 0.2 * d) * Bloom(), 3 * Cfg.Radius)
      Box(at - k / 2, cy - k / 2, k, k, C.SNOW, 1, k / 2)
      Box(at - k / 4, cy - k / 4, k / 2, k / 2, C.MUTED, 0.7, k / 4)
    end
  end
  if two then Knob(a) end
  Knob(b)
end

local function ThemeTile(x, y, w, light, chosen)
  local bg = light and C.SNOW or RGB(17, 17, 20)
  local line = light and RGB(218, 218, 224) or RGB(44, 44, 50)
  Box(x, y, w, 34, bg, 1, 7)
  Box(x + 4, y + 4, 8, 26, line, 0.7, 2)
  for i = 0, 2 do Box(x + 16, y + 6 + i * 8, w - 21, 4, line, 1, 2) end
  Rim(x, y, w, 34, chosen and Accent() or C.TEXT, chosen and 0.9 or 0.12, 7)
  Str(light and "Light" or "Dark", x + 3, y + 43, 6.5, chosen and C.TEXT or C.MUTED)
end

local Swatches = {
  { 24, 24, 27 }, { 239, 68, 68 }, { 249, 115, 22 }, { 234, 179, 8 }, { 34, 197, 94 },
  { 6, 182, 212 }, { 59, 130, 246 }, { 168, 85, 247 }, { 236, 72, 153 },
}

local function DrawSettingBody(s, x, y, w)
  local cy = y + 13
  if s.Kind == "section" then
    local name = string.upper(s.Name)
    Str(name, x + 4, y + 9, 6, C.QUIET)
    local tw = TextW(name, 6)
    Hair(x + tw + 10, y + 9, w - tw - 14)
    return
  end
  if s.Kind == "button" then
    Outlined(x + 2, y + 3, w - 4, 20, s.Name, function() if s.Callback then s.Callback() end end)
    return
  end
  if s.Kind == "themes" then
    local tw = (w - 10) / 2
    ThemeTile(x + 2, y + 2, tw, true, Cfg.Light)
    ThemeTile(x + 8 + tw, y + 2, tw, false, not Cfg.Light)
    Hit(x + 2, y + 2, tw, 46, function() s:Set(true) end)
    Hit(x + 8 + tw, y + 2, tw, 46, function() s:Set(false) end)
    return
  end
  if s.Kind == "swatches" then
    local step = (w - 4) / #Swatches
    local size = math.min(12, step - 3)
    for i, c in ipairs(Swatches) do
      local sx = x + 2 + (i - 1) * step
      local chosen = Cfg.Primary[1] == (i == 1 and 234 or c[1]) and Cfg.Primary[2] == (i == 1 and 234 or c[2])
      local grow = Anim("sw" .. i, Hover(sx, y + 2, step, 14) and 1 or 0, 160)
      if chosen then Rim(sx - 2, y + 1, size + 4, size + 4, C.TEXT, 0.8, 5) end
      Glow(sx, y + 3, size, size, 3.5, RGB(c[1], c[2], c[3]), (chosen and 0.45 or 0.3 * grow) * Bloom(), 3 * Cfg.Radius)
      Box(sx - grow / 2, y + 3 - grow / 2, size + grow, size + grow, RGB(c[1], c[2], c[3]), 1, 3.5)
      Hit(sx, y, step, 18, function() s:Set(i == 1 and { 234, 234, 234 } or c) end)
    end
    return
  end
  if s.Kind == "segmented" then
    local sw = (w - 4) / #s.Options
    local index = 1
    for i, o in ipairs(s.Options) do if o == s.Value then index = i end end
    Box(x + 2, y + 1, w - 4, 20, C.TEXT, 0.05, 6)
    local at = x + 2 + Anim(s.id .. "seg", (index - 1) * sw, 200)
    Glow(at, y + 1, sw, 20, 6, Accent(), 0.25 * Bloom(), 3.5 * Cfg.Radius)
    Box(at, y + 1, sw, 20, Accent(), 1, 6)
    for i, o in ipairs(s.Options) do
      Str(o, x + 2 + (i - 1) * sw + 7, y + 11, 6.5, i == index and OnAccent() or C.TEXT)
      Hit(x + 2 + (i - 1) * sw, y + 1, sw, 20, function() s:Set(o) end)
    end
    return
  end
  if s.Kind == "menukey" then
    local waiting = Capture and Capture.owner == s
    Str(Cut(s.Name, 7, w - 100), x + 4, cy, 7, C.TEXT)
    local bx = x + w - 88
    Field(bx, y + 3, 60, 20, waiting and 0.6 or (Hover(bx, y + 3, 60, 20) and 0.15 or 0))
    Str(waiting and "Press..." or KeyName(s.Value), bx + 7, cy, 7, C.TEXT)
    Hit(bx, y + 3, 60, 20, function()
      StartCapture({ owner = s, set = function(vk) s:Set(vk or 0xA1) end })
    end)
    Field(x + w - 24, y + 3, 20, 20, Hover(x + w - 24, y + 3, 20, 20) and 0.15 or 0)
    Icon("x", x + w - 14, cy, 0.8)
    Hit(x + w - 24, y + 3, 20, 20, function() s:Set(0xA1) end)
    return
  end
  local hov = Hover(x, y, w, RowHeight(s, w))
  local d = Anim(s.id .. "h", hov and 1 or 0, 160)
  Box(x, y, w, RowHeight(s, w), C.TEXT, 0.028 * d, 7)
  local bx, bw = x + w * 0.5, w * 0.5 - 4
  if s.Kind == "toggle" then
    Str(Cut(s.Name, 7, w - 42), x + 4, cy, 7, C.TEXT)
    Toggle(x + w - 28, y + 6.5, Anim(s.id, s.Value and 1 or 0, 180))
    Hit(x, y, w, 26, function() s:Set(not s.Value) end)
  elseif s.Kind == "slider" or s.Kind == "range" then
    local two = s.Kind == "range"
    local stacked = s.Kind == "slider" and w < 240
    local boxW = two and 58 or 44
    local x1, x2 = x + w * 0.5 - 8, x + w - boxW - 12
    local ty, th = cy, 26
    if stacked then x1, x2, ty, th = x + 7, x + w - 7, y + 31, 14 end
    Str(Cut(s.Name, 7, (stacked and x + w - boxW or x1) - x - 12), x + 4, cy, 7, C.TEXT)
    local editing = Focus and Focus.id == s.id
    Field(x + w - boxW - 4, y + 3, boxW, 20, editing and 1 or d * 0.15)
    local label = two and (Fmt(s.Value[1]) .. "-" .. Fmt(s.Value[2])) or Fmt(s.Value)
    if editing then label = Focus.text .. "_" end
    Str(label, x + w - 10, cy, 7, editing and C.TEXT or Lerp(C.MUTED, C.TEXT, d), 1, "right")
    local span = math.max(0.000001, s.Max - s.Min)
    local lo, hi = 0, 0
    if two then
      lo = Anim(s.id .. "a", (s.Value[1] - s.Min) / span, 160)
      hi = Anim(s.id .. "b", (s.Value[2] - s.Min) / span, 160)
    else
      hi = Anim(s.id .. "a", (s.Value - s.Min) / span, 160)
    end
    SliderBar(x1, x2, ty, lo, hi, d, two)
    Hit(x1 - 5, ty - th / 2, x2 - x1 + 10, th, function()
      local knob = 2
      if two then
        local v = s.Min + Clamp((MX - x1) / (x2 - x1), 0, 1) * span
        if math.abs(v - s.Value[1]) < math.abs(v - s.Value[2]) then knob = 1 end
      end
      UI.drag = function() SliderDrag(s, x1, x2, knob) end
      UI.drag()
    end)
    if not two then
      Hit(x + w - boxW - 4, y + 3, boxW, 20, function()
        StartEdit(s.id, Fmt(s.Value), "0123456789.-", 8, nil, function(t)
          local n = tonumber(t)
          if n then s:Set(n) end
        end)
      end)
    end
  else
    Str(Cut(s.Name, 7, w * 0.5 - 12), x + 4, cy, 7, C.TEXT)
    local editing = Focus and Focus.id == s.id
    local open = UI.popup and UI.popup.s == s
    Field(bx, y + 3, bw, 20, (editing or open) and 0.6 or d * 0.15)
    if s.Kind == "dropdown" or s.Kind == "multi" then
      local label = s.Value
      if s.Kind == "multi" then
        local t = {}
        for _, o in ipairs(s.Options) do if s.Value[o] then t[#t + 1] = o end end
        label = #t == 0 and "None" or table.concat(t, ", ")
      end
      Str(Cut(label, 7, bw - 22), bx + 6, cy, 7, C.TEXT)
      Icon("chevron-down", bx + bw - 9, cy, 0.7)
      Hit(bx, y + 3, bw, 20, function() OpenPopup(s) end)
    elseif s.Kind == "color" then
      Str(string.format("#%02X%02X%02X", s.Value[1], s.Value[2], s.Value[3]), bx + 6, cy, 7, C.MUTED)
      Box(x + w - 23, y + 7, 14, 12, RGB(s.Value[1], s.Value[2], s.Value[3]), 1, 3)
      Hit(bx, y + 3, bw, 20, function() OpenPopup(s) end)
    elseif s.Kind == "text" then
      local label = editing and (Focus.text .. Caret()) or s.Value
      local room = math.max(4, math.floor((bw - 12) / math.max(0.1, TextW("a", 7))))
      if #label > room then label = string.sub(label, #label - room + 1) end
      Str(label, bx + 6, cy, 7, C.TEXT)
      Hit(bx, y + 3, bw, 20, function()
        StartEdit(s.id, s.Value, nil, 64, nil, function(t) s:Set(t) end)
      end)
    end
    if open then UI.popup.x, UI.popup.y, UI.popup.w, UI.popup.seen = bx, y + 25, bw, true end
  end
end

local function DrawSetting(s, x, y, w)
  local prev = Enter("set:" .. (s.id or ("sec" .. tostring(s.Name))))
  DrawSettingBody(s, x, y, w)
  Leave(prev)
end

local function DrawKeyRow(mod, x, y, w, title, fallback)
  local cy = y + 13
  local waiting = Capture and Capture.owner == mod
  Str(title or "Keybind", x + 4, cy, 7, C.TEXT)
  local bx = x + w - 108
  Field(bx, y + 3, 80, 20, waiting and 0.6 or (Hover(bx, y + 3, 80, 20) and 0.15 or 0))
  Str(waiting and "Press a key..." or KeyName(mod.Key), bx + 7, cy, 7, mod.Key and C.TEXT or C.MUTED)
  Hit(bx, y + 3, 80, 20, function()
    StartCapture({ owner = mod, set = function(vk) mod.Key = vk or fallback end })
  end)
  local xx = x + w - 24
  Field(xx, y + 3, 20, 20, Hover(xx, y + 3, 20, 20) and 0.15 or 0)
  Icon("x", xx + 10, cy, mod.Key and 0.9 or 0.4)
  Hit(xx, y + 3, 20, 20, function() mod.Key = fallback end)
end

local function DrawPopup()
  local p = UI.popup
  UI.popupRect = nil
  if not p then return end
  if not p.seen then UI.popup = nil return end
  p.seen = false
  local s = p.s
  UI.inPopup = true
  local prev = Enter("popup", 8)
  local x, y, w = p.x, p.y, p.w
  local h
  if s.Kind == "color" then
    w, h = 150, 70
    x = math.max(6, p.x + p.w - 150)
  else h = #s.Options * 18 + 6 end
  if y + h > H - 6 then y = p.y - h - 24 end
  UI.popupRect = { x, y, w, h }
  local t = Ease((tick() - p.at) / 0.16)
  local keep = Fade
  Fade = keep * t
  y = y - (1 - t) * 6
  Soft(x, y, w, h, 8, 0.3, 3, 6)
  Box(x, y, w, h, C.ELEVATED, 0.99, 8)
  Rim(x, y, w, h, C.TEXT, 0.12, 8)
  Hit(x, y, w, h, function() end)
  if s.Kind == "color" then
    local bars = { "h", "sat", "v" }
    local grad = Assets and Assets.grad
    for i, key in ipairs(bars) do
      local by = y + 10 + (i - 1) * 20
      local hr, hg, hb = HSVtoRGB(p.h, 1, 1)
      local tr, tg, tb = HSVtoRGB(p.h, p.sat, 1)
      if grad then
        local function Strip(as) ImagePx(Bytes(as), Gx + (x + 10) * S, Gy + by * S, 130 * S, 8 * S, 1) end
        if key == "h" then Strip(grad.hue)
        elseif key == "sat" then
          Box(x + 10, by, 130, 8, RGB(hr, hg, hb), 1, 4)
          Strip(grad.white)
        else
          Box(x + 10, by, 130, 8, RGB(tr, tg, tb), 1, 4)
          Strip(grad.black)
        end
      end
      local kx = x + 10 + 130 * p[key]
      local cr, cg, cb = HSVtoRGB(p.h, key == "h" and 1 or p.sat, key == "v" and p.v or 1)
      if key == "sat" then cr, cg, cb = HSVtoRGB(p.h, p.sat, 1) end
      Glow(kx - 5, by - 1, 10, 10, 5, C.SNOW, 0.3 * Bloom(), 3)
      Box(kx - 5, by - 1, 10, 10, C.SNOW, 1, 5)
      Box(kx - 3.5, by + 0.5, 7, 7, RGB(cr, cg, cb), 1, 3.5)
      Hit(x + 6, by - 4, 138, 16, function()
        UI.drag = function()
          p[key] = Clamp((MX - (x + 10)) / 130, 0, 1)
          local r, g, b = HSVtoRGB(p.h, p.sat, p.v)
          s:Set({ r, g, b })
        end
        UI.drag()
      end)
    end
  else
    for i, opt in ipairs(s.Options) do
      local oy = y + 3 + (i - 1) * 18
      local chosen
      if s.Kind == "multi" then chosen = s.Value[opt] else chosen = s.Value == opt end
      local hov = Hover(x, oy, w, 18)
      if chosen then Box(x + 2, oy + 1, w - 4, 16, C.TEXT, 0.1, 6)
      elseif hov then Box(x + 2, oy + 1, w - 4, 16, C.TEXT, 0.06, 6) end
      Str(Cut(opt, 7, w - 24), x + 8, oy + 9, 7, (chosen or hov) and C.TEXT or Lerp(C.MUTED, C.TEXT, 0.5))
      if chosen and s.Kind == "multi" then Icon("check", x + w - 10, oy + 9, 1) end
      Hit(x, oy, w, 18, function()
        if s.Kind == "menu" then
          UI.popup = nil
          s.Pick(opt)
        elseif s.Kind == "multi" then
          local v = Copy(s.Value)
          v[opt] = not v[opt] or nil
          s:Set(v)
        else
          s:Set(opt)
          UI.popup = nil
        end
      end)
    end
  end
  Fade = keep
  UI.inPopup = false
  Leave(prev)
end

local function Visible(s) return not s.Visible or s.Visible() end

local GuiKeys = { "Hud", "HudPos", "Snap", "Grid", "Light", "Cards", "Enabled", "Switches", "Sliders", "Rounding", "AccentGlow", "Ripple", "HoverLift", "CustomMenu",
  "Primary", "Secondary", "Gradient", "Backdrop", "Dim", "Blur", "BlurArea", "Intensity", "Radius", "Open", "Close", "Speed", "Opacity", "UiScale", "ToggleKey" }

local function SaveState()
  local fav = {}
  for _, m in ipairs(Modules) do if m.Favorite then fav[m.key] = true end end
  Saved.fav = fav
  local gui = {}
  for _, k in ipairs(GuiKeys) do gui[k] = Cfg[k] end
  Saved.gui = gui
  pcall(function()
    makefolder(Cfg.Folder)
    writefile(Cfg.Folder .. "/state.json", HttpService:JSONEncode(Saved))
  end)
end

local function LoadState()
  Saved = { fav = {}, profile = "default" }
  pcall(function()
    local d = HttpService:JSONDecode(readfile(Cfg.Folder .. "/state.json"))
    if type(d) == "table" then
      if type(d.fav) == "table" then Saved.fav = d.fav end
      if type(d.profile) == "string" then Saved.profile = d.profile end
      if type(d.gui) == "table" then
        for _, k in ipairs(GuiKeys) do
          local v = d.gui[k]
          if v ~= nil and type(v) == type(Cfg[k]) then
            if k == "Hud" or k == "HudPos" then
              for key, value in pairs(v) do Cfg[k][key] = value end
            else
              Cfg[k] = v
            end
          end
        end
      end
    end
  end)
end

function Cf.ConfigDir() return Cfg.Folder .. "/configs" end

function Cf.ListConfigs()
  local out = { "default" }
  local ok, files = pcall(listfiles, Cf.ConfigDir())
  if ok and type(files) == "table" then
    for _, f in ipairs(files) do
      local n = string.match(f, "([^/\\]+)%.json$")
      if n and n ~= "default" then out[#out + 1] = n end
    end
  end
  UI.configs = out
end

local function Toast(t) UI.toast = { t, tick() } end

function Cf.Serialize()
  local data = { modules = {} }
  for _, m in ipairs(Modules) do
    local vals = {}
    for _, s in ipairs(m.Settings) do
      if s.Value ~= nil then vals[s.Name] = s.Value end
    end
    data.modules[m.key] = { enabled = m.Enabled, key = m.Key or 0, values = vals }
  end
  return HttpService:JSONEncode(data)
end

function Cf.ConfigPath(name) return Cf.ConfigDir() .. "/" .. name .. ".json" end

function Cf.WriteConfig(name, text)
  return pcall(function()
    makefolder(Cfg.Folder)
    makefolder(Cf.ConfigDir())
    writefile(Cf.ConfigPath(name), text)
  end)
end

function Cf.ReadConfig(name)
  local ok, text = pcall(readfile, Cf.ConfigPath(name))
  if ok and type(text) == "string" then return text end
  return nil
end

function Cf.SaveConfig(name)
  local ok = Cf.WriteConfig(name, Cf.Serialize())
  if ok then Saved.profile = name; SaveState() end
  Toast(ok and ("Saved " .. name) or "Could not save")
  Cf.ListConfigs()
end

function Cf.ResetModules()
  UI.silent = true
  for _, m in ipairs(Modules) do
    pcall(m.SetEnabled, m, false)
    m.Key = nil
    for _, s in ipairs(m.Settings) do
      if s.Default ~= nil then pcall(s.Set, s, Copy(s.Default)) end
    end
  end
  UI.silent = false
end

function Cf.Apply(data)
  UI.silent = true
  for _, m in ipairs(Modules) do
    local e = data.modules[m.key]
    if type(e) == "table" then
      if type(e.values) == "table" then
        for _, s in ipairs(m.Settings) do
          local v = e.values[s.Name]
          if v ~= nil and s.Value ~= nil and type(v) == type(s.Value) then pcall(s.Set, s, v) end
        end
      end
      m.Key = (type(e.key) == "number" and e.key > 0) and e.key or nil
      pcall(m.SetEnabled, m, e.enabled and true or false)
    end
  end
  UI.silent = false
end

function Cf.Parse(text)
  local ok, data = pcall(function() return HttpService:JSONDecode(text) end)
  if ok and type(data) == "table" and type(data.modules) == "table" then return data end
  return nil
end

function Cf.LoadConfig(name)
  local text = Cf.ReadConfig(name)
  local data = text and Cf.Parse(text)
  if not data and name ~= "default" then Toast("Could not load " .. name) return end
  Cf.ResetModules()
  if data then Cf.Apply(data) end
  Saved.profile = name
  SaveState()
  Toast("Loaded " .. name)
end

local function CurrentList()
  local sig = UI.cat .. "\0" .. UI.query .. "\0" .. UI.favVersion .. "\0" .. #Modules
  if UI.listSig == sig then return UI.list end
  local q = string.lower(UI.query)
  local out = {}
  for _, m in ipairs(Modules) do
    local ok
    if q ~= "" then ok = string.find(string.lower(m.Name), q, 1, true) ~= nil
    elseif UI.cat == "Favorites" then ok = m.Favorite
    else ok = m.Category == UI.cat end
    if ok then out[#out + 1] = m end
  end
  local sectioned = q == "" and UI.cat ~= "Favorites"
  table.sort(out, function(a, b)
    local sa, sb = sectioned and (a.Section or "") or "", sectioned and (b.Section or "") or ""
    if sa ~= sb then return sa < sb end
    local fa, fb = a.Favorite and true or false, b.Favorite and true or false
    if fa ~= fb then return fa end
    return string.lower(a.Name) < string.lower(b.Name)
  end)
  local rows, heads, y, col, section = {}, {}, 53, 0, ""
  for _, m in ipairs(out) do
    local sec = sectioned and (m.Section or "") or ""
    if sec ~= section then
      section = sec
      if col == 1 then y, col = y + 34, 0 end
      heads[#heads + 1] = { text = string.upper(sec), y = y }
      y = y + 24
    end
    rows[#rows + 1] = { m = m, col = col, y = y }
    col = col + 1
    if col == 2 then col, y = 0, y + 34 end
  end
  if col == 1 then y = y + 34 end
  UI.listSig, UI.list = sig, { rows = rows, heads = heads, height = y - 53 }
  return UI.list
end

local function Select(m)
  if UI.selected == m then UI.selected = nil
  else
    UI.selected, UI.shown = m, m
    UI.scroll.inspector = nil
    UI.inspAt = tick()
  end
  UI.popup, Capture = nil, nil
end

local function DrawRow(m, x, y, w)
  local hov = Hover(x, y, w, 28)
  local d = Anim(m.key .. "h", hov and 1 or 0, 160)
  local on = Anim(m.key .. "o", m.Enabled and 1 or 0, 180)
  local sel = Anim(m.key .. "s", UI.selected == m and 1 or 0, 180)
  if Cfg.HoverLift then
    Soft(x, y, w, 28, 10, 0.22 * d, 1 + d, 2.5)
    y = y - d * 1.5
  end
  local c = Accent()
  local style, cards = Cfg.Enabled, Cfg.Cards
  local lit = math.max(on, d * 0.55, sel)
  if lit > 0.01 then
    if style == "Glow" and on > 0.01 then Glow(x, y, w, 28, 10, c, 0.22 * on * Bloom(), 5 * Cfg.Radius)
    elseif d > 0.01 then Glow(x, y, w, 28, 10, C.TEXT, 0.07 * d * Bloom(), 3 * Cfg.Radius) end
    if cards ~= "Outline" then Box(x, y, w, 28, C.TEXT, 0.055 * lit, 10) end
    if (style == "Glow" or style == "Tint") and on > 0.01 then Box(x, y, w, 28, c, (style == "Glow" and 0.035 or 0.08) * on, 10) end
    if cards ~= "Flat" then
      Rim(x, y, w, 28, C.TEXT, 0.07 * lit, 10)
      if style == "Glow" and on > 0.01 then
        Rim(x, y, w, 28, c, 0.2 * on, 10)
      end
    end
  end
  local ripple = UI.ripples[m.key]
  if ripple then
    local p = (tick() - ripple[3]) / 0.45
    if p >= 1 then UI.ripples[m.key] = nil
    else
      local rr = Ease(p) * w
      local ax, bx = math.max(x, ripple[1] - rr), math.min(x + w, ripple[1] + rr)
      local ay, by = math.max(y, ripple[2] - rr), math.min(y + 28, ripple[2] + rr)
      if bx > ax and by > ay then Box(ax, ay, bx - ax, by - ay, C.TEXT, 0.09 * (1 - p), 10) end
    end
  end
  local col = Lerp(Lerp(C.MUTED, C.TEXT, 0.72 + 0.28 * d), style == "Text" and c or C.TEXT, on)
  local label = Cut(m.Name, 8, w - 80)
  Str(label, x + 26, y + 14, 8, col)
  if UI.query ~= "" then
    local lx = x + 32 + TextW(label, 8)
    Str(Cut(m.Category, 6.5, x + w - 54 - lx), lx, y + 14, 6.5, C.QUIET)
  end
  if m.Favorite then Icon("star-filled", x + 13, y + 14, 1)
  else Icon("star", x + 13, y + 14, 0.35 + 0.4 * d) end
  if sel > 0.01 then Box(x + w - 51, y + 5.5, 17, 17, C.TEXT, 0.09 * sel, 8.5) end
  Icon("chevron-right", x + w - 42.5 + d * 1.5, y + 14, 0.4 + 0.3 * d + 0.3 * sel)
  Toggle(x + w - 32, y + 7.5, on)
  local function Flip()
    if Cfg.Ripple then UI.ripples[m.key] = { MX, MY, tick() } end
    m:SetEnabled(not m.Enabled)
  end
  Hit(x, y, w, 28, Flip, function() Select(m) end)
  Hit(x + w - 53, y, 20, 28, function() Select(m) end)
  Hit(x + 2, y + 3, 22, 22, function()
    m.Favorite = not m.Favorite
    UI.favVersion = UI.favVersion + 1
    SaveState()
  end)
  if hov and m.Description ~= "" then UI.help = m.Description end
end

local function DrawModules()
  local editing = Focus and Focus.id == "search"
  Field(12, 12, 544, 26, Anim("searchlit", editing and 1 or (Hover(12, 12, 544, 26) and 0.12 or 0), 160), 8)
  local ring = Anim("searchring", editing and 1 or 0, 180)
  Glow(12, 12, 544, 26, 8, Accent(), 0.3 * ring * Bloom(), 5 * Cfg.Radius)
  if ring > 0.01 then Rim(12, 12, 544, 26, Accent(), 0.55 * ring, 8) end
  Icon("search", 23, 25, 0.55)
  local label = editing and (Focus.text .. Caret()) or (UI.query ~= "" and UI.query or Cfg.Placeholder)
  Str(label, 34, 25, 7.5, (UI.query ~= "" or editing) and C.TEXT or C.MUTED)
  Hit(12, 12, 544, 26, function()
    StartEdit("search", UI.query, nil, 32, function(t) UI.query = t; UI.scroll.list = nil; UI.reveal = tick() end, nil)
  end)
  local list = CurrentList()
  local sc = Scroller("list")
  local top, bottom = 46, H - 44
  sc.max = math.max(0, list.height + 3 - (bottom - 50))
  SetClip(3, top, 554, bottom - top)
  local cw = 263
  for i, head in ipairs(list.heads) do
    local y = head.y - sc.cur
    if y + 24 > top and y < bottom then
      local prev = Enter("head:" .. head.text, 4)
      local tw = TextW(head.text, 6.5)
      Str(head.text, 284, y + 10, 6.5, C.MUTED, 1, "center")
      Hair(14, y + 10, 270 - tw / 2 - 14, 0.09)
      Hair(298 + tw / 2, y + 10, 552 - 298 - tw / 2, 0.09)
      Leave(prev)
    end
  end
  for i, row in ipairs(list.rows) do
    local y = row.y - sc.cur
    if y + 36 > top and y - 8 < bottom then
      local m = row.m
      local r = Ease((tick() - UI.reveal - math.min(math.floor(i / 2), 10) * 0.022) / 0.24)
      local mx = Anim(m.key .. UI.cat .. "x", 12 + row.col * (cw + 8), 240)
      local my = Anim(m.key .. UI.cat .. "y", row.y, 240)
      local keep = Fade
      Fade = keep * r
      local prev = Enter("row:" .. m.key, 4)
      DrawRow(m, mx, my - sc.cur + (1 - r) * 9, cw)
      Leave(prev)
      Fade = keep
    end
  end
  if #list.rows == 0 then
    Str((UI.cat == "Favorites" and UI.query == "") and "Star a module to add it here." or "No matches", 20, 66, 7, C.MUTED)
  end
  SetClip()
  ScrollBar("list", 560, 50, bottom - 50)
end

local function Tabs(names, current, pick)
  local x, at, width = 20, 20, 0
  local spots = {}
  for i, name in ipairs(names) do
    local w = TextW(name, 7.5)
    spots[i] = { name = name, x = x, w = w }
    if name == current then at, width = x, w end
    x = x + w + 20
  end
  local ux, uw = Anim("tabline", at, 220), Anim("tabwidth", width, 220)
  Glow(ux, 27, uw, 2, 1, C.TEXT, 0.4, 3)
  Box(ux, 27, uw, 2, C.TEXT, 1, 1)
  for _, t in ipairs(spots) do
    local hov = Hover(t.x - 6, 8, t.w + 12, 22)
    Str(t.name, t.x, 17, 7.5, t.name == current and C.TEXT or Lerp(C.MUTED, C.TEXT, hov and 0.4 or 0))
    Hit(t.x - 6, 8, t.w + 12, 22, function() pick(t.name) end)
  end
end

local function Prompt(title, hint, text, commit)
  UI.prompt = { title = title, hint = hint, commit = commit }
  StartEdit("prompt", text, nil, 120, nil, function(t)
    UI.prompt = nil
    t = string.gsub(t, "^%s+", "")
    t = string.gsub(t, "%s+$", "")
    if t ~= "" then commit(t) end
  end)
end

function Cf.CleanName(t)
  return (string.gsub(t, "[^%w %-_]", ""))
end

local function Button(x, y, w, h, label, click, primary)
  local hov = Hover(x, y, w, h)
  local d = Anim("btn" .. label .. px(x) .. ":" .. px(w), hov and 1 or 0, 160)
  if primary then
    Glow(x, y, w, h, h / 2, C.TEXT, 0.2 + 0.1 * d, 3)
    Box(x, y, w, h, C.TEXT, 0.3 + 0.1 * d, h / 2)
    Str(label, x + w / 2, y + h / 2, 6.5, C.TEXT, 1, "center")
  else
    Box(x, y, w, h, C.TEXT, 0.02 + 0.045 * d, h > 20 and 8 or h / 2)
    Rim(x, y, w, h, C.TEXT, 0.1 + 0.08 * d, h > 20 and 8 or h / 2)
    Str(label, x + w / 2, y + h / 2, 6.5, Lerp(C.MUTED, C.TEXT, 0.35 + 0.65 * d), 1, "center")
  end
  Hit(x, y, w, h, click)
end

function Cf.DisplayName(n)
  if n == "default" then return "Default" end
  return n
end

function Cf.ImportConfig(source)
  local text
  if string.find(source, "^https?://") then
    local ok, body = pcall(httpget, source)
    text = ok and body or nil
  else
    local ok, body = pcall(readfile, Cfg.Folder .. "/" .. source)
    if not ok then ok, body = pcall(readfile, Cfg.Folder .. "/" .. source .. ".json") end
    text = ok and body or nil
  end
  if type(text) ~= "string" or not Cf.Parse(text) then Toast("Nothing to import there") return end
  local name = Cf.CleanName((string.gsub(string.match(source, "([^/\\]+)$") or "imported", "%.json$", "")))
  if name == "" or name == "default" then name = "imported" end
  Cf.WriteConfig(name, text)
  Cf.ListConfigs()
  Toast("Imported " .. name)
end

function Cf.Pick(option)
  local name = UI.picked or Saved.profile
  local text = Cf.ReadConfig(name) or Cf.Serialize()
  if option == "Duplicate" then
    Prompt("Duplicate " .. Cf.DisplayName(name), "Name the copy.", name .. " copy", function(t)
      Cf.WriteConfig(Cf.CleanName(t), text)
      Cf.ListConfigs()
    end)
  elseif option == "Rename" then
    if name == "default" then Toast("Default cannot be renamed") return end
    Prompt("Rename " .. name, "Change its name.", name, function(t)
      t = Cf.CleanName(t)
      if t == "" or t == name or t == "default" then return end
      Cf.WriteConfig(t, text)
      pcall(delfile, Cf.ConfigPath(name))
      if Saved.profile == name then Saved.profile = t; SaveState() end
      UI.picked = t
      Cf.ListConfigs()
    end)
  elseif option == "Delete" then
    if name == "default" then Toast("Default cannot be deleted") return end
    pcall(delfile, Cf.ConfigPath(name))
    if Saved.profile == name then Saved.profile = "default"; SaveState() end
    UI.picked = nil
    Cf.ListConfigs()
    Toast("Deleted " .. name)
  end
end

local More = { Kind = "menu", id = "more", Options = { "Duplicate", "Rename", "Delete" }, Pick = Cf.Pick }

local function DrawConfigs()
  Tabs({ "My Configs" }, "My Configs", function() end)
  Big("Configs", 20, 46)
  local searching = Focus and Focus.id == "cfgsearch"
  Field(108, 35, 300, 22, searching and 0.5 or 0, 9)
  Str(searching and (Focus.text .. Caret()) or (UI.cfgQuery ~= "" and UI.cfgQuery or "Search configs..."), 118, 46, 7.5, (searching or UI.cfgQuery ~= "") and C.TEXT or C.QUIET)
  Hit(108, 35, 300, 22, function()
    StartEdit("cfgsearch", UI.cfgQuery, nil, 32, function(t) UI.cfgQuery = t end, nil)
  end)
  Button(20, 66, 100, 26, "Save as new config", function()
    Prompt("Save as new config", "Saves your current settings.", "", function(t) Cf.SaveConfig(Cf.CleanName(t)) end)
  end)
  Button(128, 66, 78, 26, "Import config", function()
    Prompt("Import config", "A config URL, or a file in workspace/" .. Cfg.Folder, "", Cf.ImportConfig)
  end)
  Button(214, 66, 44, 26, "More", function() OpenPopup(More) end)
  if UI.popup and UI.popup.s == More then UI.popup.x, UI.popup.y, UI.popup.w, UI.popup.seen = 214, 95, 80, true end
  local armed = tick() - UI.armed < 3
  Button(266, 66, 80, 26, armed and "Confirm reset" or "Reset config", function()
    if tick() - UI.armed < 3 then
      UI.armed = 0
      Cf.ResetModules()
      Toast("Config reset")
    else
      UI.armed = tick()
    end
  end)
  local q = string.lower(UI.cfgQuery)
  local shown = {}
  for _, n in ipairs(UI.configs) do
    if q == "" or string.find(string.lower(n), q, 1, true) then shown[#shown + 1] = n end
  end
  local sc = Scroller("configs")
  local top, bottom = 98, H - 46
  sc.max = math.max(0, #shown * 62 - (bottom - top - 4))
  SetClip(6, top, 550, bottom - top)
  for i, name in ipairs(shown) do
    local y = top + 4 + (i - 1) * 62 - sc.cur
    if y + 56 > top and y < bottom then
      local prev = Enter("cfg:" .. name, 4)
      local active = Saved.profile == name
      local hov = Anim("cfgh" .. name, Hover(14, y, 538, 56) and 1 or 0, 160)
      local picked = (UI.picked or Saved.profile) == name
      Soft(14, y, 538, 56, 14, 0.2 * hov, 2, 4)
      Box(14, y, 538, 56, C.TEXT, 0.035 + 0.02 * hov, 14)
      Rim(14, y, 538, 56, C.TEXT, picked and 0.16 or 0.07, 14)
      Str(Cf.DisplayName(name), 28, y + 15, 9, C.TEXT)
      Str(active and "Active" or "Local", 28, y + 29, 6.5, C.MUTED)
      Hit(14, y, 538, 56, function() UI.picked = name end)
      Button(410, y + 32, 64, 18, active and "Update" or "Load", function()
        if Saved.profile == name then Cf.SaveConfig(name) else Cf.LoadConfig(name) end
        UI.picked = name
      end, true)
      Button(480, y + 32, 64, 18, "Share", function()
        local text = Cf.ReadConfig(name) or Cf.Serialize()
        local ok = pcall(setclipboard, text)
        Toast(ok and "Config copied to clipboard" or "Could not copy")
      end)
      Leave(prev)
    end
  end
  SetClip()
  ScrollBar("configs", 561, top + 4, bottom - top - 8)
  local pr = UI.prompt
  if pr then
    if not (Focus and Focus.id == "prompt") then UI.prompt = nil return end
    local prev = Enter("prompt", 7)
    UI.hits = {}
    Box(0, 0, W, H, C.BLACK, 0.55, 18)
    local bx, by = W / 2 - 140, H / 2 - 46
    Soft(bx, by, 280, 92, 12, 0.3, 4, 8)
    Box(bx, by, 280, 92, C.ELEVATED, 0.99, 12)
    Rim(bx, by, 280, 92, C.TEXT, 0.14, 12)
    Str(pr.title, bx + 14, by + 16, 9, C.TEXT)
    Str(pr.hint, bx + 14, by + 32, 6.5, C.MUTED)
    Field(bx + 12, by + 42, 256, 22, 0.5, 7)
    local typed = Focus.text
    local room = math.floor(240 / math.max(0.1, TextW("a", 7.5)))
    if #typed > room then typed = string.sub(typed, #typed - room + 1) end
    Str(typed .. Caret(), bx + 20, by + 53, 7.5, C.TEXT)
    Str("Enter to confirm, Esc to cancel", bx + 14, by + 78, 6.5, C.QUIET)
    Hit(bx, by, 280, 92, function()
      StartEdit("prompt", typed, nil, 120, nil, function(t)
        UI.prompt = nil
        if t ~= "" then pr.commit(t) end
      end)
    end)
    Leave(prev)
  end
end

local Pages = {}
local Columns = { ["Main color"] = 1, ["Style"] = 1, ["Main menu"] = 1, ["Accent color"] = 2, ["Backdrop"] = 2, ["Bloom"] = 2,
  ["Animation"] = 3, ["Transparent"] = 3, ["ClickUI"] = 3 }

local function DrawCards(groups)
  local sc = Scroller("settings")
  local widths, xs = { 158, 194, 160 }, { 20, 186, 388 }
  local heights = { 0, 0, 0 }
  SetClip(8, 58, 552, H - 104)
  for gi, g in ipairs(groups) do
    local col = Columns[g.title] or 1
    local w, x = widths[col], xs[col]
    local h = 38
    for _, st in ipairs(g.items) do h = h + RowHeight(st, w - 12) + 4 end
    local r = Ease((tick() - UI.reveal - gi * 0.03) / 0.26)
    local y = 62 + heights[col] - sc.cur + (1 - r) * 10
    local keep = Fade
    Fade = keep * r
    local prev = Enter("card:" .. g.title, 4)
    Box(x, y, w, h, C.TEXT, 0.035, 10)
    Rim(x, y, w, h, C.TEXT, 0.08, 10)
    Str(g.title, x + 8, y + 12, 8.5, C.TEXT)
    Str(Cut(g.text, 6.2, w - 14), x + 8, y + 25, 6.2, C.MUTED)
    local iy = y + 36
    for _, st in ipairs(g.items) do
      local rh = RowHeight(st, w - 12)
      if iy + rh > 58 and iy < H - 46 then DrawSetting(st, x + 6, iy, w - 12) end
      iy = iy + rh + 4
    end
    Leave(prev)
    Fade = keep
    heights[col] = heights[col] + h + 8
  end
  local tallest = math.max(heights[1], heights[2], heights[3])
  SetClip()
  sc.max = math.max(0, tallest - (H - 112))
  ScrollBar("settings", 561, 62, H - 112)
end

local HudList = {
  { "watermark", "Watermark / server / FPS" }, { "info", "Coordinates" }, { "modules", "Active modules" },
  { "keybinds", "Keybinds" }, { "notifications", "Notifications" }, { "island", "Island Lyrics" },
}

local function OpenEditor()
  UI.editing = true
  UI.open, UI.popup, UI.popupRect, UI.drag, UI.selected = false, nil, nil, nil, nil
end

local function HudCard(id, title, subtitle, on, y, click)
  local prev = Enter("hudcard:" .. id, 4)
  local hov = Anim("hc" .. id, Hover(20, y, 524, 34) and 1 or 0, 160)
  local lit = Anim("hcl" .. id, on and 1 or 0, 200)
  Glow(20, y, 524, 34, 13, C.TEXT, 0.1 * lit, 3)
  Box(20, y, 524, 34, C.TEXT, 0.015 + 0.015 * lit + 0.02 * hov, 13)
  Rim(20, y, 524, 34, C.TEXT, 0.06 + 0.06 * lit, 13)
  Str(title, 30, y + 11, 7.5, C.TEXT)
  Str(subtitle, 30, y + 24, 6.5, C.MUTED)
  Toggle(512, y + 10.5, Anim("hct" .. id, on and 1 or 0, 180))
  Hit(20, y, 524, 34, click)
  Leave(prev)
end

local function DrawHudPage()
  local sc = Scroller("settings")
  SetClip(8, 58, 552, H - 104)
  local y = 60 - sc.cur
  local prev = Enter("hudpage", 4)
  local hov = Anim("openhud", Hover(20, y, 524, 24) and 1 or 0, 160)
  Box(20, y, 524, 24, C.TEXT, 0.02 + 0.04 * hov, 10)
  Rim(20, y, 524, 24, C.TEXT, 0.08, 10)
  Str("Open HUD editor", 30, y + 12, 7.5, C.TEXT)
  Hit(20, y, 524, 24, OpenEditor)
  Str("Use Editor for placement and previews. Dragging also works while the menu is open.", 24, y + 36, 6.5, C.MUTED)
  Leave(prev)
  y = y + 48
  for i, item in ipairs(HudList) do
    local id = item[1]
    local built = Cfg.Hud[id] ~= nil
    local on = built and Cfg.Hud[id]
    if y + 34 > 58 and y < H - 46 then
      local r = Ease((tick() - UI.reveal - math.min(i, 10) * 0.025) / 0.24)
      local keep = Fade
      Fade = keep * r
      HudCard(id, item[2], built and (on and "Visible" or "Hidden") or "Disabled", on, y + (1 - r) * 8, function()
        if not built then Toast(item[2] .. " is not built yet") return end
        Cfg.Hud[id] = not Cfg.Hud[id]
        SaveState()
      end)
      Fade = keep
    end
    y = y + 38
  end
  if y + 18 > 58 and y < H - 46 then DrawSetting({ Kind = "section", Name = "Placement guides" }, 20, y, 524) end
  y = y + 22
  for _, g in ipairs({ { "Snap", "Snap to viewport edges and center while dragging" }, { "Grid", "8px grid while dragging" } }) do
    if y + 34 > 58 and y < H - 46 then
      HudCard(g[1], g[1] == "Grid" and "8px Grid" or g[1], g[2], Cfg[g[1]], y, function()
        Cfg[g[1]] = not Cfg[g[1]]
        SaveState()
      end)
    end
    y = y + 38
  end
  SetClip()
  sc.max = math.max(0, y + sc.cur - (H - 48))
  ScrollBar("settings", 561, 62, H - 112)
end

local function DrawSettingsPage()
  Tabs({ "GUI Settings", "HUD" }, UI.tab, function(name)
    UI.tab, UI.reveal, UI.popup = name, tick(), nil
    UI.scroll.settings = nil
  end)
  Big(UI.tab == "HUD" and "HUD overlays" or "GUI Settings", 20, 44)
  if UI.tab == "HUD" then DrawHudPage() else DrawCards(Pages["GUI Settings"] or {}) end
end

local function DrawFooter()
  local bottom = H - 44
  for i, p in ipairs(Presets) do
    if i <= 2 then
      local x = 8 + (i - 1) * 116
      local y = bottom + 6
      local hov = Hover(x, y, 108, 20)
      Box(x, y, 108, 20, C.TEXT, hov and 0.045 or 0, 6)
      Str(Cut(p.Name, 6.5, 70), x + 8, y + 10, 6.5, p.Value and C.TEXT or Lerp(C.MUTED, C.TEXT, 0.6))
      Toggle(x + 80, y + 3.5, Anim("preset" .. i, p.Value and 1 or 0, 180))
      Hit(x, y, 108, 20, function()
        p.Value = not p.Value
        if p.Callback then p.Callback(p.Value) end
      end)
    end
  end
  Str(Cut("Profile: " .. Saved.profile, 6.5, 300), 244, bottom + 16, 6.5, C.MUTED)
  if UI.help ~= "" then Str(Cut(UI.help, 6.5, 540), 12, bottom + 34, 6.5, C.MUTED) end
end

local function DrawInspector(k)
  local m = UI.shown
  if not m or k < 0.01 then return end
  local ix = 578 + 14 * (1 - k)
  local keep = Fade
  Fade = keep * k
  Panel(ix, 0, 224, H)
  local title = m.Name
  while BigW(title) > 170 and #title > 3 do title = string.sub(title, 1, #title - 1) end
  Big(title, ix + 10, 20)
  Str(m.Enabled and "Enabled" or "Disabled", ix + 10, 39, 6.5, C.MUTED)
  Toggle(ix + 190, 33, Anim("insp" .. m.key, m.Enabled and 1 or 0, 180))
  Hit(ix + 186, 29, 32, 21, function() m:SetEnabled(not m.Enabled) end)
  local hov = Hover(ix + 196, 8, 22, 22)
  Box(ix + 196, 8, 22, 22, C.TEXT, Anim("inspx", hov and 0.08 or 0, 160), 11)
  Icon("x", ix + 207, 19, hov and 1 or 0.65)
  Hit(ix + 196, 8, 22, 22, function() UI.selected, UI.popup, Capture = nil, nil, nil end)
  local top, bottom = 54, H - 10
  local sc = Scroller("inspector")
  SetClip(ix, top, 224, bottom - top)
  local y = 58 - sc.cur
  local index = 0
  local base = Fade
  local function Reveal()
    index = index + 1
    local r = Ease((tick() - UI.inspAt - 0.06 - math.min(index, 14) * 0.022) / 0.24)
    Fade = base * r
    return (1 - r) * 8
  end
  if m.Description ~= "" then
    local slide = Reveal()
    for _, line in ipairs(Wrap(m.Description, 7, 196)) do
      Str(line, ix + 10, y + 6 + slide, 7, C.MUTED)
      y = y + 11
    end
    y = y + 6
  end
  local any = false
  for _, s in ipairs(m.Settings) do if Visible(s) then any = true end end
  if any then
    if m.Settings[1].Kind ~= "section" then
      DrawSetting({ Kind = "section", Name = "Settings" }, ix + 6, y + Reveal(), 212)
      y = y + 18
    end
    for _, s in ipairs(m.Settings) do
      if Visible(s) then
        local rh = RowHeight(s, 212)
        if y + rh > top and y < bottom then DrawSetting(s, ix + 6, y + Reveal(), 212) end
        y = y + rh
      end
    end
  end
  local slide = Reveal()
  local head, key, reset = y + 2 + slide, y + 20 + slide, y + 52 + slide
  DrawSetting({ Kind = "section", Name = "Keybind" }, ix + 6, head, 212)
  DrawKeyRow(m, ix + 6, key, 212)
  Outlined(ix + 8, reset, 208, 20, "Reset module settings", function()
    for _, s in ipairs(m.Settings) do
      if s.Default ~= nil then s:Set(Copy(s.Default)) end
    end
  end)
  y = y + 52
  y = y + 26
  Fade = base
  SetClip()
  sc.max = math.max(0, y + sc.cur - bottom)
  ScrollBar("inspector", ix + 219, top, bottom - top)
  Fade = keep
end

local function DrawSidebar()
  local x = -134
  Panel(x, 0, 124, H)
  Logo(x + 23, 24, 21, 1)
  Str(Cfg.Title, x + 39, 24, 11, C.TEXT)
  Hit(x, 0, 124, 44, function()
    local ox, oy = UI.offX - Input.X, UI.offY - Input.Y
    UI.drag = function() UI.offX, UI.offY = ox + Input.X, oy + Input.Y end
  end)
  Hair(x + 10, 45, 104)
  local entries = {}
  for _, c in ipairs(Categories) do entries[#entries + 1] = c end
  local split = #entries + 1
  for _, t in ipairs(Tools) do entries[#entries + 1] = t end
  local top, bottom = 54, H - 48
  local pitch = Clamp(math.floor((bottom - top - 10) / #entries), 22, 28)
  local ih = math.min(24, pitch - 2)
  local rows, y, selY = {}, top, nil
  for i, e in ipairs(entries) do
    if i == split then y = y + 10 end
    local iy = y + (pitch - ih) / 2
    local tool = i >= split
    local selected = (tool and UI.view == e.name) or (not tool and UI.view == "Modules" and UI.cat == e.name)
    rows[i] = { e = e, y = iy, tool = tool, selected = selected }
    if selected then selY = iy end
    y = y + pitch
  end
  if selY then
    local at = Anim("navpill", selY, 200)
    local stretch = math.min(5, math.abs(selY - at) * 0.12)
    Glow(x + 8, at - stretch / 2, 108, ih + stretch, 9, Accent(), 0.16 * Bloom(), 4 * Cfg.Radius)
    Box(x + 8, at - stretch / 2, 108, ih + stretch, C.TEXT, 0.075, 9)
  end
  for i, r in ipairs(rows) do
    local e = r.e
    if i == split then Hair(x + 10, r.y - 6, 104) end
    local hov = Hover(x + 8, r.y, 108, ih)
    local d = Anim("nav" .. e.name, hov and 1 or 0, 160)
    local sel = Anim("navs" .. e.name, r.selected and 1 or 0, 180)
    Box(x + 8, r.y, 108, ih, C.TEXT, 0.045 * d * (1 - sel), 9)
    local base = Lerp(C.MUTED, C.TEXT, 0.45)
    Icon(e.icon, x + 22 + d, r.y + ih / 2, math.max(sel, 0.6 + 0.3 * d))
    Str(e.name, x + 37 + d, r.y + ih / 2, 7.5, Lerp(Lerp(base, C.TEXT, d * 0.85), C.TEXT, sel))
    Hit(x + 8, r.y, 108, ih, function()
      UI.popup, Capture, UI.selected = nil, nil, nil
      UI.reveal = tick()
      if e.name == "Editor" then
        OpenEditor()
      elseif r.tool then
        UI.view = e.name
        if e.name == "Configs" then Cf.ListConfigs() end
      else
        UI.view, UI.cat, UI.query = "Modules", e.name, ""
      end
      UI.scroll.list, UI.scroll.settings = nil, nil
    end)
  end
  Hair(x + 10, H - 42, 104)
  local hov = Hover(x + 8, H - 40, 108, 32)
  Box(x + 8, H - 40, 108, 32, C.TEXT, hov and 0.05 or 0, 9)
  local ax, ay = x + 14, H - 36
  if UI.avatar then
    ImagePx(UI.avatar, Gx + ax * S, Gy + ay * S, 24 * S, 24 * S, 1, 12 * S)
  else
    Box(ax, ay, 24, 24, C.ELEVATED, 1, 12)
    Str(string.upper(string.sub(LocalPlayer.Name, 1, 1)), ax + 12, ay + 12, 9, C.TEXT, 1, "center")
  end
  Box(ax + 16, ay + 16, 8, 8, C.SOLID, 1, 4)
  Box(ax + 17, ay + 17, 6, 6, C.SUCCESS, 1, 3)
  Str(Cut(LocalPlayer.Name, 7.5, 68), ax + 32, ay + 6, 7.5, C.TEXT)
  Str("Online", ax + 32, ay + 18, 6.5, C.MUTED)
end

local function DrawHandle()
  local hov = Hover(236, H + 8, 78, 16)
  local d = Anim("handle", hov and 1 or 0, 160)
  Box(236 - 3 * d, H + 13, 78 + 6 * d, 6, C.TEXT, 0.35 + 0.3 * d, 3)
  Hit(232, H + 8, 86, 16, function()
    local ox, oy = UI.offX - Input.X, UI.offY - Input.Y
    UI.drag = function() UI.offX, UI.offY = ox + Input.X, oy + Input.Y end
  end)
  local hx = Hover(336, H + 7, 18, 18)
  local e = Anim("closex", hx and 1 or 0, 160)
  Glow(336 - e, H + 7 - e, 18 + 2 * e, 18 + 2 * e, 9 + e, C.TEXT, (0.1 + 0.22 * e) * Bloom(), 4)
  Box(336 - e, H + 7 - e, 18 + 2 * e, 18 + 2 * e, C.SOLID, 0.92, 9 + e)
  Rim(336 - e, H + 7 - e, 18 + 2 * e, 18 + 2 * e, C.TEXT, 0.14 + 0.2 * e, 9 + e)
  Icon("x", 345, H + 16, 0.7 + 0.3 * e)
  Hit(336, H + 7, 18, 18, function()
    UI.open, UI.popup, UI.popupRect, UI.drag = false, nil, nil, nil
  end)
end

local function DrawBackdrop()
  local style = Cfg.Backdrop
  if style == "None" then return end
  local vp = Camera.ViewportSize
  local ux, uy, uw, uh = -Gx / S, -Gy / S, vp.X / S, vp.Y / S
  Box(ux, uy, uw, uh, C.BLACK, Cfg.Dim / 100, 0)
  local c1 = Accent()
  local c2 = RGB(Cfg.Secondary[1], Cfg.Secondary[2], Cfg.Secondary[3])
  local t = tick()
  if style == "Gradient" then
    local n = 90
    for i = 0, n - 1 do
      local f = i / (n - 1)
      Box(ux, uy + uh * (0.35 + 0.65 * i / n), uw, uh * 0.65 / n, Lerp(c2, c1, f), 0.3 * f * f, 0)
    end
  elseif style == "Aurora" then
    local n = 72
    for i = 0, n - 1 do
      local f = i / (n - 1)
      local mid = uy + uh * (0.2 + 0.07 * math.sin(t * 0.45 + f * 9))
      local half = uh * (0.14 + 0.05 * math.sin(t * 0.7 + f * 13))
      local col = Lerp(c1, c2, f)
      local x0, x1 = ux + uw * i / n, ux + uw * (i + 1) / n
      for layer = 1, 5 do
        local h = half * layer / 5
        Box(x0, mid - h, x1 - x0, h * 2, col, 0.022, 0)
      end
    end
  elseif style == "Nebula" then
    for i = 1, 12 do
      local r = 50 + (i * 37) % 90
      local nx = ux + uw * ((i * 0.137 + t * 0.006 * (i % 3 + 1)) % 1)
      local ny = uy + uh * ((i * 0.291) % 1) + math.sin(t * 0.4 + i) * 14
      for layer = 1, 7 do
        local q = r * layer / 7
        Box(nx - q, ny - q, q * 2, q * 2, i % 2 == 0 and c1 or c2, 0.014, q)
      end
    end
  elseif style == "Waves" then
    local n = 80
    for row = 0, 2 do
      for i = 0, n - 1 do
        local y = uy + uh * (0.72 + row * 0.08) + math.sin(t * 1.4 + i * 0.18 + row) * 18
        local x0, x1 = ux + uw * i / n, ux + uw * (i + 1) / n
        for layer = 0, 3 do
          Box(x0, y + layer * 5, x1 - x0, uy + uh - y - layer * 5, row == 1 and c2 or c1, 0.011, 0)
        end
      end
    end
  end
end

local function Render(k)
  local prev = Enter("side", 3)
  DrawSidebar()
  Leave(prev)
  prev = Enter("main", 3)
  Panel(0, 0, W, H)
  local keep = Fade
  local r = Ease((tick() - UI.reveal) / 0.22)
  if UI.view == "Configs" then
    DrawConfigs()
  elseif UI.view == "Settings" then
    DrawSettingsPage()
  else
    DrawModules()
  end
  Fade = keep
  Leave(prev)
  prev = Enter("foot", 5)
  DrawFooter()
  DrawHandle()
  Leave(prev)
  prev = Enter("insp", 6)
  DrawInspector(k)
  Leave(prev)
  if UI.toast then
    local age = tick() - UI.toast[2]
    if age < 2.2 then
      prev = Enter("toast", 9)
      local a = Clamp((2.2 - age) * 3, 0, 1) * Ease(age / 0.18)
      local lift = (1 - Ease(age / 0.18)) * 8
      local tw = TextW(UI.toast[1], 7) + 24
      Box(W / 2 - tw / 2, H - 74 + lift, tw, 22, C.ELEVATED, 0.98 * a, 11)
      Rim(W / 2 - tw / 2, H - 74 + lift, tw, 22, C.TEXT, 0.14 * a, 11)
      Str(UI.toast[1], W / 2, H - 63 + lift, 7, C.TEXT, a, "center")
      Leave(prev)
    else
      UI.toast = nil
    end
  end
  DrawPopup()
end

function HX.HudScale()
  return math.max(0.8, Cfg.Scale * 0.8)
end

function HX.RootPart()
  local ch = LocalPlayer.Character
  return ch and ch:FindFirstChild("HumanoidRootPart")
end

function HX.Clock()
  local ok, t = pcall(function() return os.date("%H:%M") end)
  if ok and type(t) == "string" then return t end
  local s = math.floor(tick() - UI.started)
  return string.format("%02d:%02d", math.floor(s / 60), s % 60)
end

function HX.HudBack() return Cfg.Light and C.SNOW or RGB(11, 11, 14) end

function HX.HudPanel(x, y, w, h, r)
  Glow(x, y, w, h, r, C.BLACK, 0.18, 6)
  Box(x, y, w, h, HX.HudBack(), 0.86, r)
  Rim(x, y, w, h, C.TEXT, 0.07, r)
end

function HX.Card(w, h, title, icon, count)
  HX.HudPanel(0, 0, w, h, 12)
  SetClip(0, 0, w, 32)
  Box(0, 0, w, h, HX.HudBack(), 0.6, 12)
  SetClip()
  Hair(1, 32, w - 2, 0.07)
  Str(title, 12, 16, 11, C.TEXT)
  Icon(icon, w - 19, 16, 0.6, 13)
  if count then Str(tostring(count), w - 32, 16, 10, C.QUIET, 1, "right") end
end

local Hud = {}

function Hud.watermark(preview)
  local parts = {}
  local fps = math.floor(UI.fps + 0.5) .. " fps"
  local ok, players = pcall(function() return #Players:GetPlayers() end)
  local server = ok and (players == 1 and "1 player" or players .. " players") or "Roblox"
  local time = HX.Clock()
  parts[1] = { LocalPlayer.Name, 22 }
  parts[2] = { server, 0 }
  parts[3] = { fps, 17 }
  parts[4] = { time, 0 }
  local total = 24
  for i, part in ipairs(parts) do
    total = total + part[2] + TextW(part[1], 10.5) + (i > 1 and 14 or 0)
  end
  total = Anim("hudwm", total, 200)
  return 48 + total, 42, function()
    HX.HudPanel(0, 0, 42, 42, 11)
    Logo(21, 21, 26, 1)
    HX.HudPanel(48, 6, total, 30, 8)
    local x = 60
    for i, part in ipairs(parts) do
      if i == 1 then
        if UI.avatar then ImagePx(UI.avatar, Gx + x * S, Gy + 13 * S, 16 * S, 16 * S, 1, 8 * S)
        else Box(x, 13, 16, 16, Accent(), 0.8, 8) end
      elseif i == 3 then
        for b = 0, 2 do
          local bh = 4 + b * 3 + math.sin(tick() * 3 + b) * 0.8
          Box(x + b * 4, 26 - bh, 2.5, bh, C.TEXT, 0.9, 1)
        end
      end
      x = x + part[2]
      Str(part[1], x, 21, 10.5, C.TEXT)
      x = x + TextW(part[1], 10.5) + 14
    end
  end
end

function Hud.info()
  local root = HX.RootPart()
  local text = "0.0, 0.0, 0.0"
  if root then
    local p = root.Position
    text = string.format("%.1f, %.1f, %.1f", p.X, p.Y, p.Z)
  end
  local lead = TextW("XYZ", 11.5) + 7
  local w = 16 + lead + TextW(text, 11.5)
  return w, 27, function()
    HX.HudPanel(0, 0, w, 27, 8)
    Str("XYZ", 8, 13.5, 11.5, Accent())
    Str(text, 8 + lead, 13.5, 11.5, C.TEXT)
  end
end

function Hud.modules(preview)
  local rows = {}
  for _, m in ipairs(Modules) do
    local a = Anim("hudm" .. m.key, m.Enabled and 1 or 0, 220)
    if a > 0.01 then rows[#rows + 1] = { name = m.Name, a = a, on = m.Enabled } end
  end
  if preview and #rows == 0 then rows = { { name = "Backtrack", a = 1, on = true }, { name = "Fullbright", a = 1, on = true } } end
  if #rows == 0 then return nil end
  table.sort(rows, function(a, b) return string.lower(a.name) < string.lower(b.name) end)
  local count, widest, total = 0, 0, 0
  for _, r in ipairs(rows) do
    if r.on then count = count + 1 end
    widest = math.max(widest, TextW(r.name, 10.5) + 24)
    total = total + 19 * r.a
  end
  local w = Anim("hudmw", math.max(132, widest, TextW("Modules", 11) + TextW("000", 10) + 56), 180)
  local h = 39 + total + 9
  return w, h, function()
    HX.Card(w, h, "Modules", "list", count)
    local y = 39
    for _, r in ipairs(rows) do
      Str(r.name, 12 - (1 - r.a) * 8, y + 9.5 * r.a, 10.5, C.TEXT, r.a * 0.95)
      y = y + 19 * r.a
    end
  end
end

function Hud.keybinds(preview)
  local rows = {}
  for _, m in ipairs(Modules) do
    if m.Key then rows[#rows + 1] = { name = m.Name, key = string.upper(KeyName(m.Key)), on = m.Enabled, k = m.key } end
  end
  if preview and #rows == 0 then rows = { { name = "Backtrack", key = "R", on = true, k = "p1" }, { name = "Speed", key = "V", k = "p2" } } end
  if #rows == 0 then return nil end
  table.sort(rows, function(a, b) return string.lower(a.name) < string.lower(b.name) end)
  local w = math.max(168, TextW("KeyBinds", 11) + 52)
  for _, r in ipairs(rows) do w = math.max(w, TextW(r.name, 10.5) + TextW(r.key, 10.5) + 54) end
  local h = 48 + 22 * #rows
  return w, h, function()
    HX.Card(w, h, "KeyBinds", "keyboard")
    for i, r in ipairs(rows) do
      local y = 39 + (i - 1) * 22
      local lit = Anim("hudk" .. r.k, r.on and 1 or 0, 200)
      local kw = TextW(r.key, 10.5) + 12
      Str(r.name, 12, y + 11, 10.5, Lerp(C.MUTED, Chromatic() and Accent() or C.TEXT, lit))
      Box(w - 12 - kw, y + 2.5, kw, 17, C.TEXT, 0.07 + 0.05 * lit, 4)
      Str(r.key, w - 12 - kw / 2, y + 11, 10, Lerp(C.MUTED, C.TEXT, 0.5 + 0.5 * lit), 1, "center")
    end
  end
end

function Hud.notifications(preview)
  local now = tick()
  for i = #UI.notes, 1, -1 do
    if now - UI.notes[i].t > 2.5 then table.remove(UI.notes, i) end
  end
  local list = UI.notes
  if preview and #list == 0 then list = { { title = "Enabled", msg = "Backtrack", on = true, t = now - 1 } } end
  if #list == 0 then return nil end
  return 260, 178, function(px0, py0)
    local vp = Camera.ViewportSize
    local bottom = py0 + 89 * S > vp.Y / 2
    local right = px0 + 130 * S > vp.X / 2
    local n = 0
    for i = #list, 1, -1 do
      local note = list[i]
      local age = now - note.t
      local enter = Clamp(age / 0.33, 0, 1)
      local leave = Clamp((age - 2.2) / 0.28, 0, 1)
      local prev = Enter("hudn" .. note.msg .. math.floor(note.t * 100))
      local w = math.min(260, 52 + TextW(note.title, 10) + 5 + TextW(note.msg, 10) + 14)
      local x = right and (260 - w) or 0
      local slot = Anim("slot" .. note.t, n * 37, 240)
      local back = 1 + 2.70158 * (enter - 1) ^ 3 + 1.70158 * (enter - 1) ^ 2
      local y = bottom and (148 - slot + (1 - back) * 14) or (slot - (1 - back) * 14)
      local keep = Fade
      Fade = keep * math.min(1, enter * 2) * (1 - leave)
      HX.HudPanel(x, y, w, 30, 10)
      Icon("power", x + 19, y + 15, note.on and 1 or 0.45, 15)
      Icon("chevron-right", x + 38, y + 15, 0.5, 16)
      Str(note.title, x + 52, y + 15, 10, C.TEXT)
      Str(note.msg, x + 57 + TextW(note.title, 10), y + 15, 10, Chromatic() and Accent() or C.MUTED)
      Fade = keep
      Leave(prev)
      n = n + 1
    end
  end
end

function Hud.island()
  local now = tick()
  local text, playing = Cfg.Title, false
  if UI.flash and now - UI.flash.t < 2.2 then text = UI.flash.text
  elseif UI.song then text, playing = UI.song, true end
  local w = Anim("island", Clamp(TextW(text, 9.5) + 62, 110, 340), 260)
  return 340, 26, function()
    local x = 170 - w / 2
    HX.HudPanel(x, 0, w, 24, 12)
    Logo(x + 13, 12, 13, 1)
    for b = 0, 3 do
      local bh = playing and (3 + 7 * math.abs(math.sin(now * (3.1 + b) + b * 1.7))) or (3 + 2 * math.abs(math.sin(now * 1.6 + b)))
      Box(x + w - 24 + b * 3.5, 12 - bh / 2, 2, bh, Accent(), 0.95, 1)
    end
    if w >= TextW(text, 9.5) + 56 then Str(text, 170 - 2, 12, 9.5, C.TEXT, 1, "center") end
  end
end

HX.HudOrder = { "watermark", "info", "modules", "keybinds", "notifications", "island" }

function HX.DrawHud()
  Gx, Gy, S, Fade = 0, 0, HX.HudScale(), 1
  TF.on, GEO, Clip, ImageFade = false, nil, nil, 1
  local vp = Camera.ViewportSize
  UI.bounds = {}
  for _, id in ipairs(HX.HudOrder) do
    if Cfg.Hud[id] then
      Gx, Gy = 0, 0
      local prev = Enter("hud:" .. id, 1)
      local w, h, draw = Hud[id](UI.editing)
      if w then
        local pos = Cfg.HudPos[id]
        local bx, by = px(pos[1] * math.max(0, vp.X - w * S)), px(pos[2] * math.max(0, vp.Y - h * S))
        Gx, Gy = bx, by
        draw(bx, by)
        UI.bounds[id] = { bx, by, w * S, h * S }
      end
      Leave(prev)
    end
  end
end

function HX.HudUnderMouse()
  for i = #HX.HudOrder, 1, -1 do
    local id = HX.HudOrder[i]
    local b = UI.bounds[id]
    if b and Input.X >= b[1] and Input.X <= b[1] + b[3] and Input.Y >= b[2] and Input.Y <= b[2] + b[4] then return id, b end
  end
  return nil
end

function HX.DragHud(id, b)
  local ox, oy = Input.X - b[1], Input.Y - b[2]
  UI.hudDrag = function()
    local vp = Camera.ViewportSize
    local x, y = Input.X - ox, Input.Y - oy
    if Cfg.Grid then x, y = px(x / 8) * 8, px(y / 8) * 8 end
    if Cfg.Snap then
      local function Near(v, target) return math.abs(v - target) < 10 end
      if Near(x, 12) or Near(x, 0) then x = 12 elseif Near(x + b[3], vp.X - 12) or Near(x + b[3], vp.X) then x = vp.X - 12 - b[3]
      elseif Near(x + b[3] / 2, vp.X / 2) then x = vp.X / 2 - b[3] / 2 end
      if Near(y, 12) or Near(y, 0) then y = 12 elseif Near(y + b[4], vp.Y - 12) or Near(y + b[4], vp.Y) then y = vp.Y - 12 - b[4]
      elseif Near(y + b[4] / 2, vp.Y / 2) then y = vp.Y / 2 - b[4] / 2 end
    end
    Cfg.HudPos[id] = { Clamp(x / math.max(1, vp.X - b[3]), 0, 1), Clamp(y / math.max(1, vp.Y - b[4]), 0, 1) }
  end
end

function HX.DrawEditor()
  local vp = Camera.ViewportSize
  Gx, Gy, S, Fade = 0, 0, HX.HudScale(), 1
  local prev = Enter("editdim", 0)
  Box(0, 0, vp.X / S, vp.Y / S, C.BLACK, 0.4, 0)
  Leave(prev)
  prev = Enter("editor", 2)
  for _, id in ipairs(HX.HudOrder) do
    local b = UI.bounds[id]
    if b then
      local over = HX.HudUnderMouse() == id
      Rim(b[1] / S - 3, b[2] / S - 3, b[3] / S + 6, b[4] / S + 6, C.TEXT, over and 0.8 or 0.3, 10)
    end
  end
  local cx, cy = vp.X / S / 2, vp.Y / S - 64
  HX.HudPanel(cx - 110, cy, 220, 44, 14)
  Str("Drag elements to move them", cx, cy + 14, 10, C.MUTED, 1, "center")
  Box(cx - 40, cy + 24, 80, 16, C.TEXT, 0.18, 8)
  Str("Done", cx, cy + 32, 10, C.TEXT, 1, "center")
  UI.done = { (cx - 40) * S, (cy + 24) * S, 80 * S, 16 * S }
  Leave(prev)
end

local function AutoScale()
  local vp = Camera.ViewportSize
  local fit = math.min((vp.X - 40) / 936, (vp.Y - 40) / H, 2)
  local best = 1
  for _, v in ipairs({ 1, 1.25, 1.5, 1.75, 2 }) do
    if v <= fit then best = v end
  end
  return best
end

local function ApplyScale()
  Cfg.Scale = AutoScale() * 0.85 * Cfg.UiScale / 80
  SI = ScaleIndex()
end

function M.Hash(n)
  return (math.sin(n * 12.9898) * 43758.5453) % 1
end

function M.BackOut(p)
  local c = 1.70158
  local q = p - 1
  return 1 + (c + 1) * q * q * q + c * q * q
end

M.Cut3 = { Shatter = true, Crumble = true, Slice = true }

function M.MotionStyle(closing)
  local style = closing and Cfg.Close or Cfg.Open
  if closing and style == "Reverse" then style = Cfg.Open end
  return style
end

function M.BuildCells(style, x0, y0, x1, y1)
  local cells = {}
  if style == "Slice" then
    local n = 12
    local h = (y1 - y0) / n
    for i = 0, n - 1 do
      local a, b = y0 + i * h, y0 + (i + 1) * h
      cells[#cells + 1] = G.NewCell({ x0, a, x1, a, x1, b, x0, b })
    end
    return cells, 16 * S
  end
  local cols, rows = 6, 3
  if style == "Crumble" then cols, rows = 7, 4 end
  local cw, ch = (x1 - x0) / cols, (y1 - y0) / rows
  local pts = {}
  for r = 0, rows do
    pts[r] = {}
    for c = 0, cols do
      local jx = (c > 0 and c < cols) and (M.Hash(c * 17 + r * 31) - 0.5) * cw * 0.7 or 0
      local jy = (r > 0 and r < rows) and (M.Hash(c * 53 + r * 11 + 5) - 0.5) * ch * 0.7 or 0
      pts[r][c] = { x0 + c * cw + jx, y0 + r * ch + jy }
    end
  end
  for r = 0, rows - 1 do
    for c = 0, cols - 1 do
      local a, b, d, e = pts[r][c], pts[r][c + 1], pts[r + 1][c + 1], pts[r + 1][c]
      if (r + c) % 2 == 0 then
        cells[#cells + 1] = G.NewCell({ a[1], a[2], b[1], b[2], d[1], d[2] })
        cells[#cells + 1] = G.NewCell({ a[1], a[2], d[1], d[2], e[1], e[2] })
      else
        cells[#cells + 1] = G.NewCell({ a[1], a[2], b[1], b[2], e[1], e[2] })
        cells[#cells + 1] = G.NewCell({ b[1], b[2], d[1], d[2], e[1], e[2] })
      end
    end
  end
  return cells, 30 * S
end

function M.AnimateCells(style, q, vp)
  local cx, cy = GEO.cx, GEO.cy
  for i, c in ipairs(GEO.cells) do
    local h1, h2, h3 = M.Hash(i), M.Hash(i + 101), M.Hash(i + 211)
    local angle = 0
    if style == "Shatter" then
      local f = q * q
      local ux, uy = c.cx - cx, c.cy - cy
      local len = math.max(1, math.sqrt(ux * ux + uy * uy))
      local push = math.min(1, q * 6) * 4 + f * (220 + 260 * h1)
      c.dx = ux / len * push + (h2 - 0.5) * f * 160
      c.dy = uy / len * push + f * f * 420 * (0.4 + h3)
      angle = (h2 - 0.5) * f * 5
      c.alpha = Clamp((1 - q) * 1.8, 0, 1)
    elseif style == "Crumble" then
      local low = (c.cy - cy) / math.max(1, H * S)
      local delay = Clamp(0.28 - low * 0.5 + h1 * 0.22, 0, 0.6)
      local t = Clamp((q - delay) / (1 - delay), 0, 1)
      c.dx = (h2 - 0.5) * t * 120
      c.dy = math.min(1, q * 5) * (h3 - 0.5) * 4 + t * t * vp.Y * 0.75
      angle = (h3 - 0.5) * t * 4.5
      c.alpha = 1 - t * t * t
    else
      local dir = i % 2 == 0 and 1 or -1
      local t = Clamp((q * 1.35 - h1 * 0.35), 0, 1)
      c.dx = dir * t * t * vp.X * 0.55
      c.dy = 0
      c.alpha = 1 - t * t
    end
    c.cos, c.sin = math.cos(angle), math.sin(angle)
  end
end

function M.Motion(p, closing, vp)
  local style = M.MotionStyle(closing)
  local e, q = Ease(p), 1 - p
  local kx, ky, ty, alpha = 1, 1, 0, e
  TF.on, GEO = false, nil
  if p >= 1 then
    UI.cells = nil
    return 1
  end
  if M.Cut3[style] then
    if not UI.cells or UI.cellStyle ~= style then
      local right = UI.selected and 802 or 566
      UI.cells, UI.cellSize = M.BuildCells(style, Gx - 134 * S - 4, Gy - 4, Gx + right * S + 4, Gy + (H + 28) * S)
      UI.cellStyle = style
    end
    GEO = { kind = "cut", cells = UI.cells, size = UI.cellSize, cx = TF.cx, cy = TF.cy, text = Clamp(1 - q * 1.5, 0, 1) }
    M.AnimateCells(style, q, vp)
    return 1
  end
  if style == "Tilt" then
    local angle = math.rad((1 - e) * -22)
    local k = 0.5 + 0.5 * e
    GEO = { kind = "tilt", cx = TF.cx, cy = TF.cy, kx = k, ky = k * math.cos(math.rad((1 - e) * 12)),
      cos = math.cos(angle), sin = math.sin(angle), text = Clamp((e - 0.55) * 2.2, 0, 1) }
    return e
  end
  if style == "Fade" then
    kx = 0.5 + 0.5 * e
    ky = kx
  elseif style == "Slide" then
    ty = (1 - e) * vp.Y * 0.25
  elseif style == "Pop" then
    kx = 0.9 + 0.1 * M.BackOut(p)
    ky, ty = kx, (1 - e) * 13 * S
  elseif style == "Zoom" then
    kx = 0.55 + 0.45 * e
    ky = kx
  elseif style == "CRT" then
    kx = math.max(0.004, Ease(p / 0.4))
    ky = 0.006 + 0.994 * Ease((p - 0.35) / 0.65)
    alpha = math.min(1, p * 6)
  elseif style == "Implode" then
    kx = math.max(0.01, 1 - q * q * q)
    ky, alpha = kx, p
  end
  TF.kx, TF.ky, TF.ty = kx, ky, ty
  TF.on = kx ~= 1 or ky ~= 1 or ty ~= 0
  return alpha
end

function M.CrtFlash(p)
  local flash = 1 - Ease((p - 0.35) / 0.65)
  if flash <= 0.01 then return end
  local right = UI.selected and 802 or 566
  local x, w = -134, right + 134
  local thin = H * (1 - TF.ky) * 0.5
  local grow = math.min(1, (1 - flash) + 0.02)
  Glow(x, thin * grow, w, H - thin * grow * 2, 18, C.SNOW, 0.55 * flash, 10)
  local keep = TF.on
  Box(x, 0, w, H, C.SNOW, flash, 18)
  if TF.ky < 0.08 then
    local cy = Gy + H * S / 2
    local ax, _, bx = Warp(Gx + x * S, cy, Gx + (x + w) * S, cy)
    local on = TF.on
    TF.on = false
    for i = 1, 7 do
      Box((ax - Gx) / S - i * 1.5, H / 2 - i * 1.6, (bx - ax) / S + i * 3, i * 3.2, C.SNOW, flash * 0.13, i * 1.6)
    end
    Box((ax - Gx) / S, H / 2 - 1, (bx - ax) / S, 2, C.SNOW, flash, 1)
    TF.on = on
  end
  TF.on = keep
end

local function SetOpen(v)
  if v and UI.editing then UI.editing, UI.hudDrag = false, nil end
  if UI.open == v then return end
  UI.open = v
  UI.cells = nil
  if v then
    ApplyScale()
    UI.reveal = tick()
    if UI.selected then UI.inspAt = tick() end
  else
    UI.popup, UI.popupRect, UI.drag = nil, nil, nil
    if Focus then EndEdit(false) end
  end
end

local function Dispatch(right)
  if Focus then EndEdit(Focus.id ~= "cfgname" and Focus.id ~= "prompt") end
  local p = UI.popupRect
  for i = #UI.hits, 1, -1 do
    local h = UI.hits[i]
    if MX >= h[1] and MY >= h[2] and MX < h[3] and MY < h[4] then
      if p and not h[7] then UI.popup = nil return true end
      local fn = right and h[6] or h[5]
      if fn then fn() return true end
      if not right then return true end
    end
  end
  UI.popup = nil
  return false
end

local function ApplyInput(o)
  if not UI.alive then return end
  local block = false
  if UI.open and o > 0.05 then
    local over = Inside(-134, 0, 700, H) or (UI.selected and Inside(578, 0, 224, H))
    local p = UI.popupRect
    if p and Inside(p[1], p[2], p[3], p[4]) then over = true end
    if Inside(230, H, 130, 28) then over = true end
    block = (over or Focus ~= nil or Capture ~= nil or UI.drag ~= nil or UI.hudDrag ~= nil) and true or false
  end
  if UI.editing then block = true end
  local send = not block
  if UI.inputSent ~= send then
    UI.inputSent = send
    setrobloxinput(send)
  end
end

local function Step()
  local now = tick()
  UI.dt = Clamp(now - UI.last, 0, 0.1)
  UI.last = now
  if not UI.connection and UI.dt > 0 then UI.fps = UI.fps + (1 / UI.dt - UI.fps) * 0.05 end
  ReadInput()
  local active = isrbxactive()
  if active and not Focus and not Capture and KeyEdge(Cfg.ToggleKey) then
    if UI.editing then UI.editing, UI.hudDrag = false, nil; SaveState()
    else SetOpen(not UI.open) end
  end
  if UI.editing and active and KeyEdge(0x1B) then UI.editing, UI.hudDrag = false, nil; SaveState() end
  if active and not Focus and not Capture then
    for _, m in ipairs(Modules) do
      if m.Key and KeyEdge(m.Key) then m:SetEnabled(not m.Enabled) end
    end
  end
  local closing = not UI.open
  local dur = Cfg.Speed / 1000
  if closing and Cfg.Close ~= "Reverse" and Cfg.Close ~= "CRT" then dur = dur * 2 end
  UI.p = Clamp(UI.p + (closing and -1 or 1) * UI.dt / math.max(0.02, dur), 0, 1)
  BeginFrame()
  HX.DrawHud()
  if UI.editing then
    MX, MY = -9999, -9999
    HX.DrawEditor()
    if Input.Click then
      local d = UI.done
      if d and Input.X >= d[1] and Input.X <= d[1] + d[3] and Input.Y >= d[2] and Input.Y <= d[2] + d[4] then
        UI.editing = false
        SaveState()
      else
        local id, b = HX.HudUnderMouse()
        if id then HX.DragHud(id, b) end
      end
    end
  end
  if UI.p > 0.001 then
    S = Cfg.Scale
    local k = Anim("inspector", UI.selected and 1 or 0, 270)
    local shift = Clamp(k * 2, 0, 1)
    local vp = Camera.ViewportSize
    Gx = px(vp.X / 2 - (700 + 236 * shift) * S / 2 + 134 * S + UI.offX)
    Gy = px(vp.Y / 2 - H * S / 2 + UI.offY)
    MX, MY = (Input.X - Gx) / S, (Input.Y - Gy) / S
    UI.hits, UI.help = {}, ""
    Clip = nil
    TF.on, GEO = false, nil
    ImageFade = 1
    Fade = Ease(UI.p)
    local prev = Enter("bg", 2)
    DrawBackdrop()
    Leave(prev)
    TF.cx, TF.cy = vp.X / 2 + UI.offX, vp.Y / 2 + UI.offY
    Fade = M.Motion(UI.p, closing, vp)
    if GEO then UI.geoAt = now
    else ImageFade = Clamp((now - UI.geoAt) / 0.16, 0, 1) end
    Render(k)
    Clip = nil
    if UI.p < 1 and M.MotionStyle(closing) == "CRT" then
      prev = Enter("crt", 10)
      M.CrtFlash(UI.p)
      Leave(prev)
    end
    TF.on, GEO = false, nil
    ImageFade = 1
  else
    MX, MY = -9999, -9999
  end
  if UI.open and UI.p > 0.85 then
    local used = false
    if Input.Click then
      used = Dispatch(false)
      if not used and not Inside(-134, 0, 700, H) then
        local id, b = HX.HudUnderMouse()
        if id then HX.DragHud(id, b) end
      end
    end
    if Input.RClick then Dispatch(true) end
    if not UI.alive then return end
    if UI.drag then
      if Input.Down then UI.drag() else UI.drag = nil end
    end
    PollTyping()
    PollCapture()
    if not Focus and not Capture then
      local name = UI.view == "Modules" and "list" or string.lower(UI.view)
      if UI.selected and MX >= 578 then name = "inspector" end
      local sc = UI.scroll[name]
      if sc then
        if KeyRepeat(0x26) then sc.target = sc.target - 34 end
        if KeyRepeat(0x28) then sc.target = sc.target + 34 end
        if KeyRepeat(0x21) then sc.target = sc.target - 240 end
        if KeyRepeat(0x22) then sc.target = sc.target + 240 end
      end
    end
  end
  if UI.hudDrag then
    if Input.Down then UI.hudDrag() else UI.hudDrag = nil; SaveState() end
  end
  ApplyInput(UI.p)
  EndFrame()
end

local Lib = {}
local Api = {}
Api.__index = Api

function Api:Category(name, icon)
  for _, c in ipairs(Categories) do
    if string.lower(c.name) == string.lower(name) then return c.name end
  end
  Categories[#Categories + 1] = { name = name, icon = icon or "list" }
  return name
end

function Api:Module(category, name, description, cb)
  local cat = self:Category(category)
  local key = cat .. "." .. name
  for _, existing in ipairs(Modules) do
    if existing.key == key then
      if cb then existing.Callback = cb end
      if description and description ~= "" then existing.Description = description end
      return existing
    end
  end
  local m = setmetatable({
    Category = cat, Name = name, Description = description or "", Callback = cb,
    Enabled = false, Favorite = Saved.fav[key] == true, Settings = {}, key = key,
  }, Builder)
  Modules[#Modules + 1] = m
  return m
end

function Api:Preset(name, cb)
  for _, p in ipairs(Presets) do
    if p.Name == name then
      if cb then p.Callback = cb end
      return p
    end
  end
  local p = { Name = name, Value = false, Callback = cb }
  Presets[#Presets + 1] = p
  return p
end

function Api:Get(name)
  for _, m in ipairs(Modules) do
    if string.lower(m.Name) == string.lower(name) then return m end
  end
  return nil
end

function Api:SetOpen(v) SetOpen(v and true or false) end
function Api:Notify(title, msg)
  UI.notes[#UI.notes + 1] = { title = tostring(title), msg = tostring(msg or ""), on = true, t = tick() }
end
function Api:NowPlaying(title, artist)
  if not title then UI.song = nil return end
  UI.song = artist and (tostring(title) .. "  ·  " .. tostring(artist)) or tostring(title)
end
function Api:Destroy() Lib._Destroy() end

local function BuildPages()
  local list = {}
  local function Item(kind, name, key, extra, after)
    local st = NewSetting({}, kind, name, Cfg[key], function(v)
      Cfg[key] = v
      if after then after(v) end
      SaveState()
    end, extra)
    st.key = key
    list[#list + 1] = st
    return st
  end
  local function Slide(name, key, min, max, step, after) return Item("slider", name, key, { Min = min, Max = max, Step = step }, after) end
  local function Drop(name, key, options) return Item("dropdown", name, key, { Options = options }) end
  local function Flag(name, key) return Item("toggle", name, key) end
  local function Press(name, fn) return NewSetting({}, "button", name, nil, fn) end
  local function Group(title, text, ...) return { title = title, text = text, items = { ... } } end

  local primary = NewSetting({}, "color", "Primary", { Cfg.Primary[1], Cfg.Primary[2], Cfg.Primary[3] }, function(r, g, b)
    Cfg.Primary = { r, g, b }
    SaveState()
  end)
  local secondary = NewSetting({}, "color", "Secondary", { Cfg.Secondary[1], Cfg.Secondary[2], Cfg.Secondary[3] }, function(r, g, b)
    Cfg.Secondary = { r, g, b }
    SaveState()
  end)
  local swatches = NewSetting({}, "swatches", "Swatches", nil, function(c) primary:Set({ c[1], c[2], c[3] }) end)
  local reset = Press("Reset palette", function()
    primary:Set({ 234, 234, 234 })
    secondary:Set({ 160, 160, 160 })
  end)
  local theme = Item("themes", "Theme", "Light", nil, ApplyTheme)
  local scale = Slide("Scale", "UiScale", 50, 200, 5)
  scale.Callback = function(v)
    Cfg.UiScale = v
    SaveState()
  end
  local menukey = Item("menukey", "ClickUI keybind", "ToggleKey")

  Pages["GUI Settings"] = {
    Group("Main color", "Choose the main GUI theme.", theme),
    Group("Accent color", "Accent colors of the GUI.", swatches, primary, secondary, Flag("Animation gradient", "Gradient"), reset),
    Group("Animation", "GUI open/close animations.", Drop("Open", "Open", { "Fade", "Tilt", "Slide", "Pop", "Zoom", "CRT" }),
      Drop("Close", "Close", { "Reverse", "Shatter", "Crumble", "Slice", "Implode", "CRT" }), Slide("Speed", "Speed", 100, 1000, 10)),
    Group("Transparent", "Make your GUI transparent.", Slide("Opacity", "Opacity", 0, 100, 1)),
    Group("Backdrop", "Shown behind the GUI.", Drop("Style", "Backdrop", { "Aurora", "Nebula", "Waves", "Gradient", "Dim", "None" }),
      Slide("Dim", "Dim", 0, 90, 1), Slide("Blur", "Blur", 0, 4, 1), Item("segmented", "Blur area", "BlurArea", { Options = { "Window", "Everywhere" } })),
    Group("Style", "Look of cards, controls and effects.", Drop("Cards", "Cards", { "Filled", "Outline", "Flat" }),
      Drop("Enabled cards", "Enabled", { "Glow", "Tint", "Text", "None" }), Drop("Switches", "Switches", { "Pill", "Square", "Minimal" }),
      Drop("Sliders", "Sliders", { "Pill", "Minimal", "Classic" }), Slide("Rounding", "Rounding", 0, 200, 1),
      Flag("Accent glow", "AccentGlow"), Flag("Ripple", "Ripple"), Flag("Hover lift", "HoverLift"),
      Press("Reset style", function()
        local defaults = { Cards = "Filled", Enabled = "Glow", Switches = "Pill", Sliders = "Pill", Rounding = 100,
          AccentGlow = true, Ripple = true, HoverLift = true, Intensity = 0.55, Radius = 1 }
        for _, group in ipairs(Pages["GUI Settings"]) do
          for _, st in ipairs(group.items) do
            if st.key and defaults[st.key] ~= nil then st:Set(defaults[st.key]) end
          end
        end
        Toast("Style reset")
      end)),
    Group("Bloom", "Glow around accent colors.", Slide("Intensity", "Intensity", 0, 2, 0.05), Slide("Radius", "Radius", 0.5, 3, 0.1)),
    Group("ClickUI", "Shortcut and size of the client interface.", menukey, scale, Press("Reset scale", function()
      scale:Set(80)
      ApplyScale()
    end)),
    Group("Main menu", "Client title screen outside worlds.", Flag("Custom main menu", "CustomMenu"),
      Press("Reset window position", function() UI.offX, UI.offY = 0, 0 end), Press("Unload", function() Lib._Destroy() end)),
  }
  UI.scaleSetting = scale

end

local function LoadModules(api)
  local data = _G.LarpModules
  if not Cfg.Modules or not data then return end
  for _, row in ipairs(data) do
    local m = api:Module(row[1], row[2], row[3])
    m.Section = row[5] or ""
    for _, st in ipairs(row[4]) do
      local kind, name = st[1], st[2]
      if kind == "t" then NewSetting(m.Settings, "toggle", name, st[3])
      elseif kind == "s" then NewSetting(m.Settings, "slider", name, st[3], nil, { Min = st[4], Max = st[5], Step = st[6] })
      elseif kind == "d" then NewSetting(m.Settings, "dropdown", name, st[3], nil, { Options = st[4] })
      elseif kind == "c" then NewSetting(m.Settings, "color", name, { st[3][1], st[3][2], st[3][3] })
      elseif kind == "x" then NewSetting(m.Settings, "text", name, st[3]) end
    end
  end
end

function Lib._Destroy()
  UI.alive, UI.open, UI.editing = false, false, false
  UI.gen = UI.gen + 1
  Focus, Capture = nil, nil
  for _, rec in ipairs(All) do pcall(function() rec.o:Remove() end) end
  Live, Free, All, Scopes = {}, {}, {}, {}
  if UI.connection then pcall(function() UI.connection:Disconnect() end); UI.connection = nil end
  pcall(setrobloxinput, true)
  UI.inputSent = nil
end

local function LoadAvatar()
  if not Cfg.Avatar then return end
  pcall(function()
    local meta = httpget("https://thumbnails.roblox.com/v1/users/avatar-headshot?userIds=" .. tostring(LocalPlayer.UserId) .. "&size=48x48&format=Png&isCircular=true")
    local data = HttpService:JSONDecode(meta)
    local img = httpget(data.data[1].imageUrl)
    if type(img) == "string" and #img > 100 then UI.avatar = img end
  end)
end

function Lib.new(opts)
  if UI.alive then Lib._Destroy() end
  for k, v in pairs(opts or {}) do Cfg[k] = v end
  Assets = _G.LarpAssets
  if not Assets then warn("[Larp] larp_assets.lua was not loaded, icons and headings are disabled") end
  Modules, Presets, Anims = {}, {}, {}
  UI.listSig = nil
  UI.alive, UI.open, UI.view, UI.cat, UI.query = true, false, "Modules", "Combat", ""
  UI.selected, UI.shown, UI.popup, UI.drag, UI.scroll = nil, nil, nil, nil, {}
  UI.gen = UI.gen + 1
  local gen = UI.gen
  UI.p, UI.tab, UI.ripples, UI.last, UI.reveal = 0, "GUI Settings", {}, tick(), tick()
  UI.notes, UI.flash, UI.song, UI.bounds, UI.editing, UI.hudDrag, UI.prompt = {}, nil, nil, {}, false, nil, nil
  UI.started, UI.fps, UI.silent, UI.armed, UI.picked, UI.cfgQuery = tick(), 60, false, 0, nil, ""
  Cfg.Hud = { watermark = true, info = true, modules = true, keybinds = true, notifications = true, island = true }
  Cfg.HudPos = { watermark = { 0.008, 0.012 }, info = { 0.008, 0.86 }, modules = { 0.992, 0.012 }, keybinds = { 0.008, 0.36 },
    notifications = { 0.992, 0.97 }, island = { 0.5, 0.008 } }
  Cfg.Snap, Cfg.Grid = true, false
  Cf.ListConfigs()
  pcall(function()
    local count, since = 0, 0
    UI.connection = game:GetService("RunService").RenderStepped:Connect(function(dt)
      count, since = count + 1, since + dt
      if since >= 0.5 then UI.fps, count, since = count / since, 0, 0 end
    end)
  end)
  LoadState()
  ApplyTheme()
  ApplyScale()
  BuildPages()
  local api = setmetatable({}, Api)
  LoadModules(api)
  api:Preset("Israel mode")
  api:Preset("Larp Preset")
  LoadAvatar()
  local lastErr, lastAt = nil, 0
  task.spawn(function()
    while UI.alive and UI.gen == gen do
      local ok, err = pcall(Step)
      if not ok then
        local msg = tostring(err)
        if msg ~= lastErr or tick() - lastAt > 3 then
          lastErr, lastAt = msg, tick()
          warn("[Larp] " .. msg)
        end
      end
      if UI.gen ~= gen then break end
      task.wait()
    end
  end)
  return api
end

_G.Larp = Lib
