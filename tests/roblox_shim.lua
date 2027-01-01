-- ================= Roblox API shim =================
math.clamp = function(v, lo, hi) return math.max(lo, math.min(hi, v)) end

local function newSignal()
  local s = {_conns = {}}
  function s:Connect(fn)
    local conn = {Connected = true, _fn = fn}
    conn.Disconnect = function(c) c.Connected = false end
    table.insert(self._conns, conn)
    return conn
  end
  function s:Fire(...)
    local copy = {}
    for i, c in ipairs(self._conns) do copy[i] = c end
    for _, c in ipairs(copy) do
      if c.Connected then c._fn(...) end
    end
  end
  return s
end

-- Vectors
local V2mt
local function newV2(x, y) return setmetatable({X = x or 0, Y = y or 0}, V2mt) end
V2mt = {
  __index = function(t, k)
    if k == "Magnitude" then return math.sqrt(t.X * t.X + t.Y * t.Y) end
  end,
  __sub = function(a, b) return newV2(a.X - b.X, a.Y - b.Y) end,
  __add = function(a, b) return newV2(a.X + b.X, a.Y + b.Y) end,
}
Vector2 = {new = newV2}

local V3mt
local function newV3(x, y, z) return setmetatable({X = x or 0, Y = y or 0, Z = z or 0}, V3mt) end
V3mt = {
  __index = function(t, k)
    if k == "Magnitude" then return math.sqrt(t.X*t.X + t.Y*t.Y + t.Z*t.Z) end
  end,
  __sub = function(a, b) return newV3(a.X - b.X, a.Y - b.Y, a.Z - b.Z) end,
  __add = function(a, b) return newV3(a.X + b.X, a.Y + b.Y, a.Z + b.Z) end,
}
Vector3 = {new = newV3}

local function norm3(x, y, z)
  local m = math.sqrt(x*x + y*y + z*z)
  if m < 1e-9 then return 0, 0, -1 end
  return x/m, y/m, z/m
end

-- CFrame
local CFmt = {}
CFmt.__index = {
  Lerp = function(self, other, a)
    local px = self.Position.X + (other.Position.X - self.Position.X) * a
    local py = self.Position.Y + (other.Position.Y - self.Position.Y) * a
    local pz = self.Position.Z + (other.Position.Z - self.Position.Z) * a
    local lx = self.LookVector.X + (other.LookVector.X - self.LookVector.X) * a
    local ly = self.LookVector.Y + (other.LookVector.Y - self.LookVector.Y) * a
    local lz = self.LookVector.Z + (other.LookVector.Z - self.LookVector.Z) * a
    lx, ly, lz = norm3(lx, ly, lz)
    return makeCF(newV3(px, py, pz), newV3(lx, ly, lz))
  end,
}
function makeCF(pos, look)
  local t = {Position = pos, LookVector = look or newV3(0, 0, -1)}
  setmetatable(t, CFmt)
  return t
end
local function cfFromTo(pos, targetPos)
  local lx, ly, lz = norm3(targetPos.X - pos.X, targetPos.Y - pos.Y, targetPos.Z - pos.Z)
  return makeCF(pos, newV3(lx, ly, lz))
end
CFrame = {
  new = function(a, b)
    if b then return cfFromTo(a, b) end
    if type(a) == "table" and a.X then return makeCF(a, newV3(0, 0, -1)) end
    return makeCF(newV3(0, 0, 0), newV3(0, 0, -1))
  end,
}

-- Color3 with value equality (Roblox compares Color3 by components)
local C3mt = {}
C3mt.__eq = function(a, b)
  return math.abs(a.R - b.R) < 1e-9 and math.abs(a.G - b.G) < 1e-9 and math.abs(a.B - b.B) < 1e-9
end
Color3 = {
  fromRGB = function(r, g, b) return setmetatable({R = r/255, G = g/255, B = b/255}, C3mt) end,
  fromHSV = function(h, s, v) return setmetatable({R = h, G = s, B = v}, C3mt) end,
}

UDim2 = {new = function(xs, xo, ys, yo) return {X = {Scale = xs, Offset = xo}, Y = {Scale = ys, Offset = yo}} end}
UDim = {new = function(s, o) return {Scale = s, Offset = o} end}
RaycastParams = {new = function() return {} end}

local function enumItem(name) return {Name = name} end
Enum = {
  Font = {Gotham = enumItem("Gotham"), GothamBold = enumItem("GothamBold")},
  TextXAlignment = {Left = enumItem("Left")},
  UserInputType = {
    MouseButton1 = enumItem("MouseButton1"), MouseMovement = enumItem("MouseMovement"),
    Touch = enumItem("Touch"), Keyboard = enumItem("Keyboard"),
    Gamepad1 = enumItem("Gamepad1"), Gamepad2 = enumItem("Gamepad2"),
    Gamepad3 = enumItem("Gamepad3"), Gamepad4 = enumItem("Gamepad4"),
    Gamepad5 = enumItem("Gamepad5"), Gamepad6 = enumItem("Gamepad6"),
    Gamepad7 = enumItem("Gamepad7"), Gamepad8 = enumItem("Gamepad8"),
  },
  RaycastFilterType = {Exclude = enumItem("Exclude"), Include = enumItem("Include")},
  RenderPriority = {Last = {Value = 2000}, First = {Value = 0}},
}

-- Instances
local EVENT_NAMES = {Activated = true, InputBegan = true, InputChanged = true, InputEnded = true, PlayerRemoving = true}
local InstanceMethods = {}

local function removeFrom(list, item)
  for i = #list, 1, -1 do
    if list[i] == item then table.remove(list, i) end
  end
end

local function isExcluded(inst, list)
  if not list then return false end
  for _, ig in ipairs(list) do
    local cur = inst
    while cur and cur ~= false do
      if cur == ig then return true end
      cur = cur._parent
    end
  end
  return false
end

function InstanceMethods.IsDescendantOf(self, ancestor)
  local cur = rawget(self, "_parent")
  while cur and cur ~= false do
    if cur == ancestor then return true end
    cur = rawget(cur, "_parent")
  end
  return false
end

function InstanceMethods.Destroy(self)
  if self._parent then removeFrom(self._parent._children, self) end
  rawset(self, "_destroyed", true)
  rawset(self, "_parent", false)
end

function InstanceMethods.FindFirstChild(self, name, recursive)
  for _, c in ipairs(self._children) do
    if c._props.Name == name then return c end
  end
  if recursive then
    for _, c in ipairs(self._children) do
      local found = InstanceMethods.FindFirstChild(c, name, true)
      if found then return found end
    end
  end
  return nil
end

function InstanceMethods.FindFirstChildOfClass(self, className)
  for _, c in ipairs(self._children) do
    if c.ClassName == className then return c end
  end
  return nil
end

function InstanceMethods.WaitForChild(self, name)
  local c = InstanceMethods.FindFirstChild(self, name)
  if not c then error("WaitForChild not found: " .. tostring(name)) end
  return c
end

function InstanceMethods.GetDescendants(self)
  local out = {}
  local function walk(node)
    for _, c in ipairs(node._children) do
      table.insert(out, c)
      walk(c)
    end
  end
  walk(self)
  return out
end

function InstanceMethods.IsA(self, className)
  if className == "Instance" then return true end
  if self.ClassName == className then return true end
  if className == "BasePart" then
    local c = self.ClassName
    if c == "Part" or c == "MeshPart" or c == "UnionOperation" or c == "WedgePart" then return true end
  end
  return false
end

function InstanceMethods.GetPropertyChangedSignal(self, prop)
  local s = self._propSignals[prop]
  if not s then s = newSignal(); self._propSignals[prop] = s end
  return s
end

function InstanceMethods.WorldToViewportPoint(self, pos)
  return self._w2vp(pos)
end

function InstanceMethods.Raycast(self, origin, direction, params)
  local walls = self._walls or {}
  local len2 = direction.X*direction.X + direction.Y*direction.Y + direction.Z*direction.Z
  if len2 < 1e-9 then return nil end
  for _, wall in ipairs(walls) do
    if not wall._destroyed then
      local skip = false
      if params and isExcluded(wall, params.FilterDescendantsInstances) then skip = true end
      if params and params.RespectCanCollide and wall._props.CanCollide == false then skip = true end
      if not skip then
        local wp = wall._props.Position
        local rx, ry, rz = wp.X - origin.X, wp.Y - origin.Y, wp.Z - origin.Z
        local t = (rx*direction.X + ry*direction.Y + rz*direction.Z) / len2
        if t >= 0 and t <= 1 then
          local cx = origin.X + direction.X * t
          local cy = origin.Y + direction.Y * t
          local cz = origin.Z + direction.Z * t
          local dx, dy, dz = wp.X - cx, wp.Y - cy, wp.Z - cz
          local dist = math.sqrt(dx*dx + dy*dy + dz*dz)
          if dist <= 0.5 then
            return {Instance = wall, Position = wp}
          end
        end
      end
    end
  end
  return nil
end

local InstanceMT = {}
InstanceMT.__index = function(inst, key)
  if key == "Parent" then return inst._parent end
  local m = inst._methods[key]
  if m then return m end
  m = InstanceMethods[key]
  if m then return m end
  if EVENT_NAMES[key] then
    local s = inst._events[key]
    if not s then s = newSignal(); inst._events[key] = s end
    return s
  end
  local v = inst._props[key]
  if v ~= nil then return v end
  for _, c in ipairs(inst._children) do
    if c._props.Name == key then return c end
  end
  return nil
end
InstanceMT.__newindex = function(inst, key, value)
  if key == "Parent" then
    local old = rawget(inst, "_parent")
    if old then removeFrom(old._children, inst) end
    rawset(inst, "_parent", value or false)
    if value then table.insert(value._children, inst) end
    return
  end
  inst._props[key] = value
  local sig = inst._propSignals[key]
  if sig then sig:Fire() end
end

local function newInstance(className, parent)
  local inst = setmetatable({
    ClassName = className,
    _children = {}, _props = {}, _events = {}, _propSignals = {}, _methods = {},
    _parent = false, _destroyed = false,
  }, InstanceMT)
  inst._props.Name = className
  if className == "Part" or className == "MeshPart" then
    inst._props.CanCollide = true
    inst._props.Position = newV3(0, 0, 0)
  elseif className == "Camera" then
    inst._props.ViewportSize = newV2(1280, 720)
    inst._props.CFrame = makeCF(newV3(0, 10, 0), newV3(0, 0, -1))
  end
  if parent then inst.Parent = parent end
  return inst
end
Instance = {new = newInstance}

-- ================= World bootstrapping =================
local services = {}
local function makeService(className)
  local i = newInstance(className)
  services[className] = i
  return i
end
Players = makeService("Players")
UserInputService = makeService("UserInputService")
RunService = makeService("RunService")
local ws = newInstance("Workspace")
services["Workspace"] = ws
workspace = ws
game = {GetService = function(self, name) return services[name] end}

RUN_STEPS = {}
function RunService._methods.BindToRenderStep(self, name, priority, fn)
  table.insert(RUN_STEPS, {name = name, priority = priority, fn = fn})
end

H_SCREEN = {x = 640, y = 360}

local Camera = newInstance("Camera")
ws.CurrentCamera = Camera
Camera.ViewportSize = newV2(1280, 720)
Camera.CFrame = makeCF(newV3(0, 10, 0), newV3(0, 0.5, -0.866))
Camera._props._w2vp = function(pos)
  return newV3(H_SCREEN.x, H_SCREEN.y, 5), true
end

local function makeCharacter(name, headPos, partName)
  local model = newInstance("Model")
  model.Name = name
  local hum = newInstance("Humanoid")
  hum.Name = "Humanoid"
  hum.Health = 100
  hum.MaxHealth = 100
  hum.Parent = model
  local head = newInstance("Part")
  head.Name = partName or "Head"
  head.Position = newV3(headPos[1], headPos[2], headPos[3])
  head.CanCollide = false
  head.Parent = model
  model.Parent = ws
  return model, head, hum
end

local LocalPlayer = newInstance("Player")
LocalPlayer.Name = "LocalPlayer"
local localChar = makeCharacter("LocalChar", {0, 10, 0})
LocalPlayer.Character = localChar

local PlayerGui = newInstance("PlayerGui")
PlayerGui.Parent = LocalPlayer

local enemyPlayer = newInstance("Player")
enemyPlayer.Name = "Enemy"
local enemyChar, enemyHead, enemyHum = makeCharacter("EnemyChar", {0, 10, -20})
enemyPlayer.Character = enemyChar

Players.LocalPlayer = LocalPlayer
Players._methods.GetPlayers = function(self) return {LocalPlayer, enemyPlayer} end

UserInputService._state = {lastInput = Enum.UserInputType.Gamepad1, mouseLoc = newV2(100, 250)}
UserInputService._methods.GetLastInputType = function(self) return self._state.lastInput end
UserInputService._methods.GetMouseLocation = function(self) return self._state.mouseLoc end

ws._walls = {}
local extras = {}

local SCRIPT_PATH = rawget(_G, "SCRIPT_PATH") or "Mobile Version of Universal AimBot.lua"
dofile(SCRIPT_PATH)

-- ================= Harness API =================
local function screenGui() return PlayerGui:FindFirstChild("SecretServiceUI") end
local function fovCircle() return screenGui():FindFirstChild("Frame") end
local function infoLabel()
  local main = screenGui():FindFirstChild("MainFrame")
  local scroll = main:FindFirstChild("ScrollingFrame")
  return scroll:FindFirstChildOfClass("TextLabel")
end

H = {}
function H.setInput(kind, mx, my)
  UserInputService._state.lastInput = Enum.UserInputType[kind]
  if mx then UserInputService._state.mouseLoc = newV2(mx, my) end
end
function H.setTargetScreen(x, y)
  H_SCREEN.x = x; H_SCREEN.y = y
end
function H.runFrames(dt, n)
  n = n or 1
  table.sort(RUN_STEPS, function(a, b) return a.priority < b.priority end)
  for i = 1, n do
    for _, step in ipairs(RUN_STEPS) do step.fn(dt) end
  end
end
function H.circle()
  local c = fovCircle()
  return {
    xs = c.Position.X.Scale, xo = c.Position.X.Offset,
    ys = c.Position.Y.Scale, yo = c.Position.Y.Offset,
    visible = c.Visible,
    sizeX = c.Size.X.Offset, sizeY = c.Size.Y.Offset,
  }
end
function H.cam()
  local cf = Camera._props.CFrame
  return {
    x = cf.Position.X, y = cf.Position.Y, z = cf.Position.Z,
    lx = cf.LookVector.X, ly = cf.LookVector.Y, lz = cf.LookVector.Z,
  }
end
function H.overrideCamera(px, py, pz, lx, ly, lz)
  Camera.CFrame = makeCF(newV3(px, py, pz), newV3(lx, ly, lz))
end
function H.target() return infoLabel().Text end
function H.circleVisible() return fovCircle().Visible end
function H.addWall(x, y, z, canCollide)
  local wall = newInstance("Part")
  wall.Position = newV3(x, y, z)
  wall.CanCollide = canCollide
  wall.Parent = ws
  table.insert(ws._walls, wall)
  table.insert(extras, wall)
  return wall
end
function H.addViewmodelWall(x, y, z)
  local model = newInstance("Model")
  model.Name = "Viewmodel"
  model.Parent = ws
  local part = newInstance("Part")
  part.Name = "Gun"
  part.Position = newV3(x, y, z)
  part.CanCollide = true
  part.Parent = model
  table.insert(ws._walls, part)
  table.insert(extras, model)
  return part
end
function H.clearWalls()
  ws._walls = {}
  for _, e in ipairs(extras) do e:Destroy() end
  extras = {}
end
function H.renameEnemyAimPart(newName)
  enemyHead._props.Name = newName
end
function H.resetCamera()
  Camera.CFrame = makeCF(newV3(0, 10, 0), newV3(0, 0.5, -0.866))
end
