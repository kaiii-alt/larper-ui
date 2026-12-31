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
  Scale = 0,
  Opacity = 0.9,
  ToggleKey = 0xA1,
  Font = Drawing.Fonts.System,
  FontWidth = 0.48,
  TextK = 1.12,
  Placeholder = "Stormmed...",
  Avatar = true,
  Rims = true,
  Folder = "LarpClient",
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

local TEXT = RGB(245, 245, 247)
local MUTED = RGB(142, 142, 152)
local QUIET = RGB(98, 98, 107)
local SOLID = RGB(17, 17, 21)
local INPUT = RGB(17, 17, 20)
local ELEVATED = RGB(23, 23, 27)
local WHITE = RGB(255, 255, 255)
local BLACK = 0
local SUCCESS = RGB(135, 221, 176)
local SWITCH_OFF = RGB(46, 46, 49)
local KNOB_OFF = RGB(207, 207, 214)
local KNOB_ON = RGB(24, 24, 27)

local Pool = { Square = {}, Outline = {}, Text = {}, Image = {} }
local Last = { Square = {}, Outline = {}, Text = {}, Image = {} }
local Used = { Square = 0, Outline = 0, Text = 0, Image = 0 }
local Made = { Square = 0, Outline = 0, Text = 0, Image = 0 }
local Order = 0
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

local function Take(kind)
  local i = Used[kind] + 1
  Used[kind] = i
  local o, l = Pool[kind][i], Last[kind][i]
  if not o then
    o = Drawing.new(kind == "Outline" and "Square" or kind)
    l = {}
    Pool[kind][i], Last[kind][i] = o, l
  end
  if i > Made[kind] then Made[kind] = i end
  if not l.Shown then l.Shown = true; o.Visible = true end
  return o, l
end

local function BeginFrame()
  Used.Square, Used.Outline, Used.Text, Used.Image = 0, 0, 0, 0
  Order = 0
end

local function EndFrame()
  for kind, list in pairs(Pool) do
    for i = Used[kind] + 1, Made[kind] do
      local l = Last[kind][i]
      if l and l.Shown then l.Shown = false; list[i].Visible = false end
    end
  end
end

local function Place(o, l, x, y, w, h)
  if l.X ~= x or l.Y ~= y then l.X, l.Y = x, y; o.Position = Vector2.new(x, y) end
  if w and (l.W ~= w or l.H ~= h) then l.W, l.H = w, h; o.Size = Vector2.new(w, h) end
end

local function Stamp(o, l, a)
  if l.Z ~= Order then l.Z = Order; o.ZIndex = Order end
  if l.A ~= a then l.A = a; o.Transparency = a end
end

local Gx, Gy, S, Fade = 0, 0, 1, 1
local Clip = nil

local function SetClip(x, y, w, h)
  if not x then Clip = nil return end
  Clip = { px(Gx + x * S), px(Gy + y * S), px(Gx + (x + w) * S), px(Gy + (y + h) * S), x, y, x + w, y + h }
end

local function Box(x, y, w, h, col, a, r)
  Order = Order + 1
  a = (a or 1) * Fade
  if a <= 0.004 or w <= 0 or h <= 0 then return end
  local x1, y1 = px(Gx + x * S), px(Gy + y * S)
  local x2, y2 = px(Gx + (x + w) * S), px(Gy + (y + h) * S)
  if x2 <= x1 then x2 = x1 + 1 end
  if y2 <= y1 then y2 = y1 + 1 end
  r = (r or 0) * S
  if Clip then
    local nx1, ny1 = math.max(x1, Clip[1]), math.max(y1, Clip[2])
    local nx2, ny2 = math.min(x2, Clip[3]), math.min(y2, Clip[4])
    if nx1 >= nx2 or ny1 >= ny2 then return end
    if nx1 ~= x1 or ny1 ~= y1 or nx2 ~= x2 or ny2 ~= y2 then r = 0 end
    x1, y1, x2, y2 = nx1, ny1, nx2, ny2
  end
  local o, l = Take("Square")
  Place(o, l, x1, y1, x2 - x1, y2 - y1)
  local cr = px(math.min(r, (x2 - x1) / 2, (y2 - y1) / 2))
  if l.C ~= col then l.C = col; o.Color = C3(col) end
  if not l.F then l.F = true; o.Filled = true end
  if l.R ~= cr then l.R = cr; o.Corner = cr end
  Stamp(o, l, a)
end

local function Rim(x, y, w, h, col, a, r)
  Order = Order + 1
  a = (a or 1) * Fade
  if not Cfg.Rims or a <= 0.004 then return end
  local x1, y1 = px(Gx + x * S), px(Gy + y * S)
  local x2, y2 = px(Gx + (x + w) * S), px(Gy + (y + h) * S)
  if Clip and (y1 < Clip[2] or y2 > Clip[4] or x1 < Clip[1] or x2 > Clip[3]) then return end
  local o, l = Take("Outline")
  Place(o, l, x1, y1, x2 - x1, y2 - y1)
  local cr = px(math.min((r or 0) * S, (x2 - x1) / 2, (y2 - y1) / 2))
  if l.C ~= col then l.C = col; o.Color = C3(col) end
  if l.F ~= false then l.F = false; o.Filled = false; o.Thickness = 1 end
  if l.R ~= cr then l.R = cr; o.Corner = cr end
  Stamp(o, l, a)
end

local function Hair(x, y, w, a)
  Box(x, y, w, 1 / S, WHITE, a or 0.07)
end

local function FontPx(size, scale)
  return math.max(9, px(size * scale * Cfg.TextK))
end

local function TextW(str, size)
  return #str * FontPx(size, Cfg.Scale) * Cfg.FontWidth / Cfg.Scale
end

local function Str(str, x, cy, size, col, a, align)
  Order = Order + 1
  a = (a or 1) * Fade
  if str == "" or a <= 0.004 then return end
  local fs = FontPx(size, S)
  local w = #str * fs * Cfg.FontWidth
  local X = px(Gx + x * S)
  local left = X
  if align == "center" then left = X - w / 2 elseif align == "right" then X = px(X - w); left = X end
  local Y = px(Gy + cy * S - fs / 2)
  if Clip and (Y < Clip[2] - 1 or Y + fs > Clip[4] + 1 or left < Clip[1] - 2 or left > Clip[3]) then return end
  local o, l = Take("Text")
  if l.T ~= str then l.T = str; o.Text = str end
  if l.C ~= col then l.C = col; o.Color = C3(col) end
  if l.Ft ~= Cfg.Font then l.Ft = Cfg.Font; o.Font = Cfg.Font; o.Outline = false end
  if l.S ~= fs then l.S = fs; o.Size = fs end
  local center = align == "center"
  if l.Ce ~= center then l.Ce = center; o.Center = center end
  Place(o, l, X, Y)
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
  Order = Order + 1
  a = (a or 1) * Fade
  if a <= 0.004 then return end
  x, y, w, h = px(x), px(y), math.max(1, px(w)), math.max(1, px(h))
  if Clip and (x < Clip[1] or y < Clip[2] - 1 or x + w > Clip[3] or y + h > Clip[4] + 1) then return end
  local o, l = Take("Image")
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

local function Icon(name, cx, cy, a)
  if not Assets then return end
  local set = Assets.icons[name]
  if not set then return end
  local as = set[SI]
  local k = S / Cfg.Scale
  ImagePx(Bytes(as), Gx + cx * S - as[1] * k / 2, Gy + cy * S - as[2] * k / 2, as[1] * k, as[2] * k, a)
end

local function Big(str, x, cy, a)
  if not Assets then Str(str, x, cy, 13, TEXT, a) return end
  local set = Assets.title[SI]
  local k = S / Cfg.Scale
  local pen = Gx + x * S
  local top = Gy + cy * S - set.h * k / 2
  for i = 1, #str do
    local ch = string.sub(str, i, i)
    if ch == " " then
      pen = pen + set.space * k
    else
      local g = set.chars[ch] or set.chars["?"]
      local key = Decoded[g]
      if not key then key = Decode(g[3]); Decoded[g] = key end
      ImagePx(key, pen - k, top, g[1] * k, set.h * k, a)
      pen = pen + g[2] * k
    end
  end
end

local function BigW(str)
  if not Assets then return TextW(str, 13) end
  local set = Assets.title[SI]
  local w = 0
  for i = 1, #str do
    local ch = string.sub(str, i, i)
    if ch == " " then w = w + set.space
    else w = w + (set.chars[ch] or set.chars["?"])[2] end
  end
  return w / Cfg.Scale
end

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
  return (math.floor(tick() * 2) % 2 == 0) and "|" or ""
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
  offX = 0, offY = 0, drag = nil, popup = nil, popupRect = nil, inPopup = false, help = "",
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

local function ScrollBar(name, x, y, h)
  local s = UI.scroll[name]
  if not s or s.max <= 0 then return end
  local th = math.max(18, h * h / (h + s.max))
  local ty = y + (h - th) * (s.cur / s.max)
  local hov = Hover(x - 4, y, 10, h)
  Box(x, ty, 2, th, MUTED, hov and 0.75 or 0.4, 1)
  Hit(x - 4, y, 10, h, function()
    UI.drag = function()
      s.target = Clamp((MY - y - th / 2) / math.max(1, h - th), 0, 1) * s.max
      s.cur = s.target
    end
  end)
end

local function Toggle(x, y, t)
  Box(x, y, 24, 13, Lerp(SWITCH_OFF, TEXT, t), 1, 6.5)
  local f = 2.7 * (1 - math.abs(t * 2 - 1))
  local kx = x + 2 + 11 * t - f * t
  Box(kx - 0.5, y + 2.5, 10 + f, 10, BLACK, 0.18, 5)
  Box(kx, y + 2, 9 + f, 9, Lerp(KNOB_OFF, KNOB_ON, t), 1, 4.5)
end

local function Field(x, y, w, h, lit, r)
  Box(x, y, w, h, INPUT, 0.92, r or 6)
  Rim(x, y, w, h, WHITE, 0.09 + 0.5 * lit, r or 6)
end

local function Outlined(x, y, w, h, label, click, col)
  local hov = Hover(x, y, w, h)
  local d = Anim("out" .. label .. x .. ":" .. math.floor(y), hov and 1 or 0, 160)
  Box(x, y, w, h, WHITE, 0.045 * d, 6)
  Rim(x, y, w, h, WHITE, 0.11 + 0.08 * d, 6)
  Str(label, x + w / 2, y + h / 2, 6.5, col or Lerp(MUTED, TEXT, d), 1, "center")
  Hit(x, y, w, h, click)
end

local function Panel(x, y, w, h, alpha)
  local keep = Fade
  Fade = Fade * (alpha or 1)
  for i = 3, 1, -1 do Box(x - i * 3, y - i * 3 + 3, w + i * 6, h + i * 6, BLACK, 0.06, 18 + i * 3) end
  Box(x, y, w, h, SOLID, Cfg.Opacity, 18)
  Box(x + 14, y + 1, w - 28, 1 / S, WHITE, 0.05)
  Rim(x, y, w, h, WHITE, 0.09, 18)
  Fade = keep
end

local Setting = {}
Setting.__index = Setting

function Setting:Get() return self.Value end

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

function Builder:Toggle(name, default, cb) return NewSetting(self.Settings, "toggle", name, default and true or false, cb) end
function Builder:Slider(name, default, min, max, step, cb) return NewSetting(self.Settings, "slider", name, default, cb, { Min = min, Max = max, Step = step or 1 }) end
function Builder:Range(name, lo, hi, min, max, step, cb) return NewSetting(self.Settings, "range", name, { lo, hi }, cb, { Min = min, Max = max, Step = step or 1 }) end
function Builder:Dropdown(name, options, default, cb) return NewSetting(self.Settings, "dropdown", name, default or options[1], cb, { Options = options }) end
function Builder:Multi(name, options, selected, cb) return NewSetting(self.Settings, "multi", name, selected or {}, cb, { Options = options }) end
function Builder:Color(name, rgb, cb) return NewSetting(self.Settings, "color", name, { rgb[1], rgb[2], rgb[3] }, cb) end
function Builder:Text(name, default, cb) return NewSetting(self.Settings, "text", name, default or "", cb) end
function Builder:Button(name, cb) return NewSetting(self.Settings, "button", name, nil, cb) end
function Builder:Section(name) return NewSetting(self.Settings, "section", name) end
function Builder:Bind(vk) self.Key = vk return self end

function Builder:SetEnabled(on)
  on = on and true or false
  if self.Enabled == on then return end
  self.Enabled = on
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

local function RowHeight(s)
  if s.Kind == "section" then return 18 end
  return 26
end

local function OpenPopup(s)
  if UI.popup and UI.popup.s == s then UI.popup = nil return end
  local p = { s = s }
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

local function DrawSetting(s, x, y, w)
  local cy = y + 13
  if s.Kind == "section" then
    local name = string.upper(s.Name)
    Str(name, x + 4, y + 9, 6, QUIET)
    local tw = TextW(name, 6)
    Hair(x + tw + 10, y + 9, w - tw - 14)
    return
  end
  if s.Kind == "button" then
    Outlined(x + 2, y + 3, w - 4, 20, s.Name, function() if s.Callback then s.Callback() end end)
    return
  end
  local hov = Hover(x, y, w, 26)
  local d = Anim(s.id .. "h", hov and 1 or 0, 160)
  Box(x, y, w, 26, WHITE, 0.028 * d, 7)
  local bx, bw = x + w * 0.5, w * 0.5 - 4
  if s.Kind == "toggle" then
    Str(Cut(s.Name, 7, w - 42), x + 4, cy, 7, TEXT)
    Toggle(x + w - 28, y + 6.5, Anim(s.id, s.Value and 1 or 0, 180))
    Hit(x, y, w, 26, function() s:Set(not s.Value) end)
  elseif s.Kind == "slider" or s.Kind == "range" then
    local boxW = s.Kind == "range" and 58 or 44
    local x1, x2 = x + w * 0.5 - 8, x + w - boxW - 12
    Str(Cut(s.Name, 7, x1 - x - 10), x + 4, cy, 7, TEXT)
    local editing = Focus and Focus.id == s.id
    Field(x + w - boxW - 4, y + 3, boxW, 20, editing and 1 or d * 0.15)
    local label = s.Kind == "range" and (Fmt(s.Value[1]) .. "-" .. Fmt(s.Value[2])) or Fmt(s.Value)
    if editing then label = Focus.text .. Caret() end
    Str(label, x + w - 10, cy, 7, editing and TEXT or Lerp(MUTED, TEXT, d), 1, "right")
    Box(x1, cy - 2, x2 - x1, 4, WHITE, 0.14, 2)
    local span = s.Max - s.Min
    local lo, hi = 0, 0
    if s.Kind == "range" then
      lo = Anim(s.id .. "a", (s.Value[1] - s.Min) / span, 160)
      hi = Anim(s.id .. "b", (s.Value[2] - s.Min) / span, 160)
    else
      hi = Anim(s.id .. "a", (s.Value - s.Min) / span, 160)
    end
    Box(x1 + (x2 - x1) * lo, cy - 2, (x2 - x1) * (hi - lo), 4, TEXT, 1, 2)
    local function Knob(f)
      local k = 7 + 2 * d
      local kx = x1 + (x2 - x1) * f
      Box(kx - k / 2 - 1, cy - k / 2 - 1, k + 2, k + 2, BLACK, 0.2, k / 2 + 1)
      Box(kx - k / 2, cy - k / 2, k, k, WHITE, 1, k / 2)
    end
    if s.Kind == "range" then Knob(lo) end
    Knob(hi)
    Hit(x1 - 5, y, x2 - x1 + 10, 26, function()
      local knob = 2
      if s.Kind == "range" then
        local v = s.Min + Clamp((MX - x1) / (x2 - x1), 0, 1) * span
        if math.abs(v - s.Value[1]) < math.abs(v - s.Value[2]) then knob = 1 end
      end
      UI.drag = function() SliderDrag(s, x1, x2, knob) end
      UI.drag()
    end)
    if s.Kind == "slider" then
      Hit(x + w - boxW - 4, y + 3, boxW, 20, function()
        StartEdit(s.id, Fmt(s.Value), "0123456789.-", 8, nil, function(t)
          local n = tonumber(t)
          if n then s:Set(n) end
        end)
      end)
    end
  else
    Str(Cut(s.Name, 7, w * 0.5 - 12), x + 4, cy, 7, TEXT)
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
      Str(Cut(label, 7, bw - 22), bx + 6, cy, 7, TEXT)
      Icon("chevron-down", bx + bw - 9, cy, 0.7)
      Hit(bx, y + 3, bw, 20, function() OpenPopup(s) end)
    elseif s.Kind == "color" then
      Str(string.format("#%02X%02X%02X", s.Value[1], s.Value[2], s.Value[3]), bx + 6, cy, 7, MUTED)
      Box(x + w - 23, y + 7, 14, 12, RGB(s.Value[1], s.Value[2], s.Value[3]), 1, 3)
      Hit(bx, y + 3, bw, 20, function() OpenPopup(s) end)
    elseif s.Kind == "text" then
      local label = editing and (Focus.text .. Caret()) or s.Value
      local room = math.max(4, math.floor((bw - 12) / math.max(0.1, TextW("a", 7))))
      if #label > room then label = string.sub(label, #label - room + 1) end
      Str(label, bx + 6, cy, 7, TEXT)
      Hit(bx, y + 3, bw, 20, function()
        StartEdit(s.id, s.Value, nil, 64, nil, function(t) s:Set(t) end)
      end)
    end
    if open then UI.popup.x, UI.popup.y, UI.popup.w, UI.popup.seen = bx, y + 25, bw, true end
  end
end

local function DrawKeyRow(mod, x, y, w, title, fallback)
  local cy = y + 13
  local waiting = Capture and Capture.owner == mod
  Str(title or "Keybind", x + 4, cy, 7, TEXT)
  local bx = x + w - 108
  Field(bx, y + 3, 80, 20, waiting and 0.6 or (Hover(bx, y + 3, 80, 20) and 0.15 or 0))
  Str(waiting and "Press a key..." or KeyName(mod.Key), bx + 7, cy, 7, mod.Key and TEXT or MUTED)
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
  local x, y, w = p.x, p.y, p.w
  local h
  if s.Kind == "color" then w, h = 150, 70 x = p.x + p.w - 150
  else h = #s.Options * 18 + 6 end
  if y + h > H - 6 then y = p.y - h - 24 end
  UI.popupRect = { x, y, w, h }
  local t = Anim("popup" .. s.id, 1, 160)
  Box(x - 3, y - 1, w + 6, h + 6, BLACK, 0.2, 10)
  Box(x, y, w, h, ELEVATED, 0.98 * t, 8)
  Rim(x, y, w, h, WHITE, 0.12, 8)
  Hit(x, y, w, h, function() end)
  if s.Kind == "color" then
    local bars = { "h", "sat", "v" }
    for i, key in ipairs(bars) do
      local by = y + 10 + (i - 1) * 20
      local n = 32
      for j = 0, n - 1 do
        local f = (j + 0.5) / n
        local r, g, b = HSVtoRGB(key == "h" and f or p.h, key == "sat" and f or (key == "h" and 1 or p.sat), key == "v" and f or (key == "h" and 1 or p.v))
        Box(x + 10 + j * 130 / n, by, 130 / n + 0.6, 8, RGB(r, g, b), 1, (j == 0 or j == n - 1) and 3 or 0)
      end
      local kx = x + 10 + 130 * p[key]
      Box(kx - 2, by - 2, 4, 12, WHITE, 1, 2)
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
      if chosen then Box(x + 2, oy + 1, w - 4, 16, WHITE, 0.1, 6)
      elseif hov then Box(x + 2, oy + 1, w - 4, 16, WHITE, 0.06, 6) end
      Str(Cut(opt, 7, w - 24), x + 8, oy + 9, 7, (chosen or hov) and TEXT or Lerp(MUTED, TEXT, 0.5))
      if chosen and s.Kind == "multi" then Icon("check", x + w - 10, oy + 9, 1) end
      Hit(x, oy, w, 18, function()
        if s.Kind == "multi" then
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
  UI.inPopup = false
end

local function Visible(s) return not s.Visible or s.Visible() end

local function SaveState()
  local fav = {}
  for _, m in ipairs(Modules) do if m.Favorite then fav[m.key] = true end end
  Saved.fav = fav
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
    end
  end)
end

local function ConfigDir() return Cfg.Folder .. "/configs" end

local function ListConfigs()
  local out = {}
  local ok, files = pcall(listfiles, ConfigDir())
  if ok and type(files) == "table" then
    for _, f in ipairs(files) do
      local n = string.match(f, "([^/\\]+)%.json$")
      if n then out[#out + 1] = n end
    end
  end
  UI.configs = out
end

local function Toast(t) UI.toast = { t, tick() } end

local function SaveConfig(name)
  local data = { modules = {} }
  for _, m in ipairs(Modules) do
    local vals = {}
    for _, s in ipairs(m.Settings) do
      if s.Value ~= nil then vals[s.Name] = s.Value end
    end
    data.modules[m.key] = { enabled = m.Enabled, key = m.Key or 0, values = vals }
  end
  local ok = pcall(function()
    makefolder(Cfg.Folder)
    makefolder(ConfigDir())
    writefile(ConfigDir() .. "/" .. name .. ".json", HttpService:JSONEncode(data))
  end)
  if ok then Saved.profile = name; SaveState() end
  Toast(ok and ("Saved " .. name) or "Could not save")
  ListConfigs()
end

local function LoadConfig(name)
  local ok, data = pcall(function() return HttpService:JSONDecode(readfile(ConfigDir() .. "/" .. name .. ".json")) end)
  if not ok or type(data) ~= "table" or type(data.modules) ~= "table" then Toast("Could not load " .. name) return end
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
  Saved.profile = name
  SaveState()
  Toast("Loaded " .. name)
end

local Menu = setmetatable({ Settings = {} }, Builder)

local function CurrentList()
  local q = string.lower(UI.query)
  local out = {}
  for _, m in ipairs(Modules) do
    local ok
    if q ~= "" then ok = string.find(string.lower(m.Name), q, 1, true) ~= nil
    elseif UI.cat == "Favorites" then ok = m.Favorite
    else ok = m.Category == UI.cat end
    if ok then out[#out + 1] = m end
  end
  table.sort(out, function(a, b) return string.lower(a.Name) < string.lower(b.Name) end)
  return out
end

local function Select(m)
  if UI.selected == m then UI.selected = nil
  else
    UI.selected, UI.shown = m, m
    UI.scroll.inspector = nil
  end
  UI.popup, Capture = nil, nil
end

local function DrawRow(m, x, y, w)
  local hov = Hover(x, y, w, 28)
  local d = Anim(m.key .. "h", hov and 1 or 0, 160)
  local on = Anim(m.key .. "o", m.Enabled and 1 or 0, 180)
  local sel = Anim(m.key .. "s", UI.selected == m and 1 or 0, 180)
  local lift = d * 0.8
  y = y - lift
  local lit = math.max(on, d * 0.55, sel)
  if lit > 0.01 then
    Box(x, y + 2, w, 28, BLACK, 0.18 * on, 10)
    Box(x, y, w, 28, SOLID, on, 10)
    Box(x, y, w, 28, WHITE, 0.055 * lit, 10)
    Rim(x, y, w, 28, WHITE, 0.07 * lit + 0.07 * on, 10)
  end
  local col = Lerp(Lerp(MUTED, TEXT, 0.72 + 0.28 * d), TEXT, on)
  local label = Cut(m.Name, 8, w - 80)
  Str(label, x + 26, y + 14, 8, col)
  if UI.query ~= "" then
    local lx = x + 32 + TextW(label, 8)
    Str(Cut(m.Category, 6.5, x + w - 54 - lx), lx, y + 14, 6.5, QUIET)
  end
  if m.Favorite then Icon("star-filled", x + 13, y + 14, 1)
  else Icon("star", x + 13, y + 14, 0.35 + 0.4 * d) end
  if sel > 0.01 then Box(x + w - 51, y + 5.5, 17, 17, WHITE, 0.09 * sel, 8.5) end
  Icon("chevron-right", x + w - 42.5, y + 14, 0.4 + 0.3 * d + 0.3 * sel)
  Toggle(x + w - 32, y + 7.5, on)
  Hit(x, y, w, 28, function() m:SetEnabled(not m.Enabled) end, function() Select(m) end)
  Hit(x + w - 53, y, 20, 28, function() Select(m) end)
  Hit(x + 2, y + 3, 22, 22, function()
    m.Favorite = not m.Favorite
    SaveState()
  end)
  if hov and m.Description ~= "" then UI.help = m.Description end
end

local function DrawModules()
  local editing = Focus and Focus.id == "search"
  Field(12, 12, 544, 26, editing and 1 or (Hover(12, 12, 544, 26) and 0.12 or 0), 8)
  if editing then Rim(11, 11, 546, 28, WHITE, 0.22, 9) end
  Icon("search", 23, 25, 0.55)
  local label = editing and (Focus.text .. Caret()) or (UI.query ~= "" and UI.query or Cfg.Placeholder)
  Str(label, 34, 25, 7.5, (UI.query ~= "" or editing) and TEXT or MUTED)
  Hit(12, 12, 544, 26, function()
    StartEdit("search", UI.query, nil, 32, function(t) UI.query = t; UI.scroll.list = nil end, nil)
  end)
  local list = CurrentList()
  local sc = Scroller("list")
  local top, bottom = 46, H - 44
  local rows = math.ceil(#list / 2)
  sc.max = math.max(0, rows * 34 + 3 - (bottom - 50))
  SetClip(6, top, 548, bottom - top)
  local cw = 263
  for i, m in ipairs(list) do
    local col, row = (i - 1) % 2, math.floor((i - 1) / 2)
    local y = 53 + row * 34 - sc.cur
    if y + 28 > top and y < bottom then DrawRow(m, 12 + col * (cw + 8), y, cw) end
  end
  if #list == 0 then
    Str((UI.cat == "Favorites" and UI.query == "") and "Star a module to add it here." or "No matches", 20, 66, 7, MUTED)
  end
  SetClip()
  ScrollBar("list", 560, 50, bottom - 50)
end

local function DrawConfigs()
  Big("Configs", 16, 26)
  local editing = Focus and Focus.id == "cfgname"
  Field(16, 44, 220, 22, editing and 0.8 or 0, 7)
  Str(editing and (Focus.text .. Caret()) or "Config name...", 24, 55, 7, editing and TEXT or MUTED)
  Hit(16, 44, 220, 22, function()
    StartEdit("cfgname", "", "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 -_", 28, nil, function(t)
      t = string.gsub(t, "^%s+", "")
      t = string.gsub(t, "%s+$", "")
      if t ~= "" then SaveConfig(t) end
    end)
  end)
  Str("Type a name and press Enter to save", 246, 55, 6.5, QUIET)
  local sc = Scroller("configs")
  sc.max = math.max(0, #UI.configs * 34 - (H - 130))
  SetClip(12, 78, 544, H - 126)
  for i, name in ipairs(UI.configs) do
    local y = 80 + (i - 1) * 34 - sc.cur
    if y + 28 > 78 and y < H - 48 then
      Box(16, y, 534, 28, WHITE, 0.045, 10)
      Rim(16, y, 534, 28, WHITE, Saved.profile == name and 0.2 or 0.07, 10)
      Str(name, 28, y + 14, 8, TEXT)
      Outlined(412, y + 4, 62, 20, "Load", function() LoadConfig(name) end)
      Outlined(480, y + 4, 62, 20, "Delete", function()
        pcall(delfile, ConfigDir() .. "/" .. name .. ".json")
        ListConfigs()
        Toast("Deleted " .. name)
      end)
    end
  end
  if #UI.configs == 0 then Str("No saved configs yet.", 20, 92, 7, MUTED) end
  SetClip()
  ScrollBar("configs", 560, 80, H - 130)
end

local function DrawSettingsPage()
  Big("Settings", 16, 26)
  local sc = Scroller("settings")
  SetClip(12, 44, 544, H - 92)
  local y = 46 - sc.cur
  for _, s in ipairs(Menu.Settings) do
    if Visible(s) then
      DrawSetting(s, 16, y, 420)
      y = y + RowHeight(s)
    end
  end
  DrawKeyRow(Menu, 16, y, 420, "Menu key", Cfg.ToggleKey)
  y = y + 26
  SetClip()
  sc.max = math.max(0, y + sc.cur - (H - 50))
  ScrollBar("settings", 560, 50, H - 100)
end

local function DrawFooter()
  local bottom = H - 44
  for i, p in ipairs(Presets) do
    if i <= 2 then
      local x = 8 + (i - 1) * 116
      local y = bottom + 6
      local hov = Hover(x, y, 108, 20)
      Box(x, y, 108, 20, WHITE, hov and 0.045 or 0, 6)
      Str(Cut(p.Name, 6.5, 70), x + 8, y + 10, 6.5, p.Value and TEXT or Lerp(MUTED, TEXT, 0.6))
      Toggle(x + 80, y + 3.5, Anim("preset" .. i, p.Value and 1 or 0, 180))
      Hit(x, y, 108, 20, function()
        p.Value = not p.Value
        if p.Callback then p.Callback(p.Value) end
      end)
    end
  end
  Str(Cut("Profile: " .. Saved.profile, 6.5, 300), 244, bottom + 16, 6.5, MUTED)
  if UI.help ~= "" then Str(Cut(UI.help, 6.5, 540), 12, bottom + 34, 6.5, MUTED) end
end

local function DrawInspector(k)
  local m = UI.shown
  if not m or k < 0.01 then return end
  local ix = 578 + 12 * (1 - k)
  local keep = Fade
  Fade = Fade * k
  Panel(ix, 0, 224, H)
  local title = m.Name
  while BigW(title) > 170 and #title > 3 do title = string.sub(title, 1, #title - 1) end
  Big(title, ix + 10, 20)
  Str(m.Enabled and "Enabled" or "Disabled", ix + 10, 39, 6.5, MUTED)
  Toggle(ix + 190, 33, Anim("insp" .. m.key, m.Enabled and 1 or 0, 180))
  Hit(ix + 186, 29, 32, 21, function() m:SetEnabled(not m.Enabled) end)
  local hov = Hover(ix + 196, 8, 22, 22)
  Box(ix + 196, 8, 22, 22, WHITE, hov and 0.07 or 0, 11)
  Icon("x", ix + 207, 19, hov and 1 or 0.65)
  Hit(ix + 196, 8, 22, 22, function() UI.selected, UI.popup, Capture = nil, nil, nil end)
  local top, bottom = 54, H - 10
  local sc = Scroller("inspector")
  SetClip(ix, top, 224, bottom - top)
  local y = 58 - sc.cur
  if m.Description ~= "" then
    for _, line in ipairs(Wrap(m.Description, 7, 196)) do
      Str(line, ix + 10, y + 6, 7, MUTED)
      y = y + 11
    end
    y = y + 6
  end
  local any = false
  for _, s in ipairs(m.Settings) do if Visible(s) then any = true end end
  if any then
    if m.Settings[1].Kind ~= "section" then
      DrawSetting({ Kind = "section", Name = "Settings" }, ix + 6, y, 212)
      y = y + 18
    end
    for _, s in ipairs(m.Settings) do
      if Visible(s) then
        local rh = RowHeight(s)
        if y + rh > top and y < bottom then DrawSetting(s, ix + 6, y, 212) end
        y = y + rh
      end
    end
  end
  DrawSetting({ Kind = "section", Name = "Keybind" }, ix + 6, y + 2, 212)
  y = y + 20
  DrawKeyRow(m, ix + 6, y, 212)
  y = y + 32
  Outlined(ix + 8, y, 208, 20, "Reset module settings", function()
    for _, s in ipairs(m.Settings) do
      if s.Default ~= nil then s:Set(Copy(s.Default)) end
    end
  end)
  y = y + 26
  SetClip()
  sc.max = math.max(0, y + sc.cur - bottom)
  ScrollBar("inspector", ix + 219, top, bottom - top)
  Fade = keep
end

local function DrawSidebar()
  local x = -134
  Panel(x, 0, 124, H)
  if Assets then
    local lg = Assets.logo[SI]
    local k = S / Cfg.Scale
    ImagePx(Bytes(lg), Gx + (x + 14) * S, Gy + 14 * S, lg[1] * k, lg[2] * k, 1)
  end
  if Assets and Cfg.Title == "Larp Client" then
    local br = Assets.brand[SI]
    local k = S / Cfg.Scale
    ImagePx(Bytes(br), Gx + (x + 42) * S, Gy + 12 * S, br[1] * k, br[2] * k, 1)
  else
    Str(Cfg.Title, x + 42, 18, 10, TEXT)
  end
  if Cfg.Version ~= "" then Str("Version " .. Cfg.Version, x + 42, 31, 6, QUIET) end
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
    Box(x + 8, at, 108, ih, WHITE, 0.075, 9)
  end
  for i, r in ipairs(rows) do
    local e = r.e
    if i == split then Hair(x + 10, r.y - 6, 104) end
    local hov = Hover(x + 8, r.y, 108, ih)
    local d = Anim("nav" .. e.name, hov and 1 or 0, 160)
    local sel = Anim("navs" .. e.name, r.selected and 1 or 0, 180)
    Box(x + 8, r.y, 108, ih, WHITE, 0.045 * d * (1 - sel), 9)
    local base = Lerp(MUTED, TEXT, 0.45)
    Icon(e.icon, x + 22, r.y + ih / 2, math.max(sel, 0.6 + 0.3 * d))
    Str(e.name, x + 37, r.y + ih / 2, 7.5, Lerp(Lerp(base, TEXT, d * 0.85), TEXT, sel))
    Hit(x + 8, r.y, 108, ih, function()
      UI.popup, Capture = nil, nil
      if r.tool then
        UI.view, UI.selected = e.name, nil
        if e.name == "Configs" then ListConfigs() end
      else
        UI.view, UI.cat, UI.query = "Modules", e.name, ""
      end
      UI.scroll.list = nil
    end)
  end
  Hair(x + 10, H - 42, 104)
  local hov = Hover(x + 8, H - 40, 108, 32)
  Box(x + 8, H - 40, 108, 32, WHITE, hov and 0.05 or 0, 9)
  local ax, ay = x + 14, H - 36
  if UI.avatar then
    ImagePx(UI.avatar, Gx + ax * S, Gy + ay * S, 24 * S, 24 * S, 1, 12 * S)
  else
    Box(ax, ay, 24, 24, ELEVATED, 1, 12)
    Str(string.upper(string.sub(LocalPlayer.Name, 1, 1)), ax + 12, ay + 12, 9, TEXT, 1, "center")
  end
  Box(ax + 16, ay + 16, 8, 8, SOLID, 1, 4)
  Box(ax + 17, ay + 17, 6, 6, SUCCESS, 1, 3)
  Str(Cut(LocalPlayer.Name, 7.5, 68), ax + 32, ay + 6, 7.5, TEXT)
  Str("Online", ax + 32, ay + 18, 6.5, MUTED)
end

local function Render(k)
  DrawSidebar()
  Panel(0, 0, W, H)
  if UI.view == "Modules" then
    DrawModules()
  elseif UI.view == "Configs" then
    DrawConfigs()
  elseif UI.view == "Settings" then
    DrawSettingsPage()
  else
    Big("Editor", 16, 26)
    Str("The HUD editor arrives with the HUD update.", 18, 52, 7, MUTED)
  end
  DrawFooter()
  DrawInspector(k)
  if UI.toast then
    local age = tick() - UI.toast[2]
    if age < 2.2 then
      local a = Clamp((2.2 - age) * 3, 0, 1)
      local tw = TextW(UI.toast[1], 7) + 24
      Box(W / 2 - tw / 2, H - 74, tw, 22, ELEVATED, 0.98 * a, 11)
      Rim(W / 2 - tw / 2, H - 74, tw, 22, WHITE, 0.14 * a, 11)
      Str(UI.toast[1], W / 2, H - 63, 7, TEXT, a, "center")
    else
      UI.toast = nil
    end
  end
  DrawPopup()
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

local ScaleChoice = "Auto"

local function ApplyScale()
  if ScaleChoice == "Auto" then Cfg.Scale = AutoScale()
  else Cfg.Scale = tonumber((string.gsub(ScaleChoice, "%%", ""))) / 100 end
  SI = ScaleIndex()
end

local function Dispatch(right)
  if Focus then EndEdit(Focus.id ~= "cfgname") end
  local p = UI.popupRect
  for i = #UI.hits, 1, -1 do
    local h = UI.hits[i]
    if MX >= h[1] and MY >= h[2] and MX < h[3] and MY < h[4] then
      if p and not h[7] then UI.popup = nil return end
      local fn = right and h[6] or h[5]
      if fn then fn() return end
      if not right then return end
    end
  end
  UI.popup = nil
end

local function ApplyInput(o)
  if not UI.alive then return end
  local block = false
  if UI.open and o > 0.05 then
    local over = Inside(-134, 0, 700, H) or (UI.selected and Inside(578, 0, 224, H))
    local p = UI.popupRect
    if p and Inside(p[1], p[2], p[3], p[4]) then over = true end
    block = (over or Focus ~= nil or Capture ~= nil or UI.drag ~= nil) and true or false
  end
  local send = not block
  if UI.inputSent ~= send then
    UI.inputSent = send
    setrobloxinput(send)
  end
end

local function Step()
  ReadInput()
  local active = isrbxactive()
  if active and not Focus and not Capture and Menu.Key and KeyEdge(Menu.Key) then
    UI.open = not UI.open
    if UI.open then
      if ScaleChoice == "Auto" then ApplyScale() end
    else
      UI.popup, UI.popupRect, UI.drag = nil, nil, nil
    end
  end
  if active and not Focus and not Capture then
    for _, m in ipairs(Modules) do
      if m.Key and KeyEdge(m.Key) then m:SetEnabled(not m.Enabled) end
    end
  end
  local o = Anim("open", UI.open and 1 or 0, 280)
  BeginFrame()
  if o > 0.01 then
    S = Cfg.Scale
    Fade = o
    local k = Anim("inspector", UI.selected and 1 or 0, 270)
    local shift = Clamp(k * 2, 0, 1)
    local vp = Camera.ViewportSize
    Gx = px(vp.X / 2 - (700 + 236 * shift) * S / 2 + 134 * S + UI.offX)
    Gy = px(vp.Y / 2 - H * S / 2 + (1 - o) * 8 * S + UI.offY)
    MX, MY = (Input.X - Gx) / S, (Input.Y - Gy) / S
    UI.hits, UI.help = {}, ""
    Clip = nil
    Render(k)
    Clip = nil
  else
    MX, MY = -9999, -9999
  end
  if UI.open and o > 0.85 then
    if Input.Click then Dispatch(false) end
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
  ApplyInput(o)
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
  local m = setmetatable({
    Category = cat, Name = name, Description = description or "", Callback = cb,
    Enabled = false, Favorite = Saved.fav[key] == true, Settings = {}, key = key,
  }, Builder)
  Modules[#Modules + 1] = m
  return m
end

function Api:Preset(name, cb)
  local p = { Name = name, Value = false, Callback = cb }
  Presets[#Presets + 1] = p
  return p
end

function Api:SetOpen(v) UI.open = v and true or false end
function Api:Notify(t) Toast(tostring(t)) end
function Api:Destroy() Lib._Destroy() end

function Lib._Destroy()
  UI.alive, UI.open = false, false
  UI.gen = UI.gen + 1
  Focus, Capture = nil, nil
  for kind, list in pairs(Pool) do
    for _, o in ipairs(list) do pcall(function() o:Remove() end) end
    Pool[kind], Last[kind], Used[kind], Made[kind] = {}, {}, 0, 0
  end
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
  UI.alive, UI.open, UI.view, UI.cat, UI.query = true, false, "Modules", "Combat", ""
  UI.selected, UI.shown, UI.popup, UI.drag, UI.scroll = nil, nil, nil, nil, {}
  UI.gen = UI.gen + 1
  local gen = UI.gen
  if Cfg.Scale and Cfg.Scale > 0 then ScaleChoice = tostring(px(Cfg.Scale * 100)) .. "%" else ScaleChoice = "Auto" end
  ApplyScale()
  LoadState()
  Menu.Settings = {}
  Menu.Key = Cfg.ToggleKey
  Menu:Section("Interface")
  Menu:Slider("Window opacity", px(Cfg.Opacity * 100), 55, 100, 1, function(v) Cfg.Opacity = v / 100 end)
  Menu:Dropdown("Scale", { "Auto", "100%", "125%", "150%", "175%", "200%" }, ScaleChoice, function(v)
    ScaleChoice = v
    ApplyScale()
  end)
  Menu:Toggle("Outlines", Cfg.Rims, function(v) Cfg.Rims = v end)
  Menu:Button("Reset window position", function() UI.offX, UI.offY = 0, 0 end)
  Menu:Button("Unload", function() Lib._Destroy() end)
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
  return setmetatable({}, Api)
end

_G.Larp = Lib
