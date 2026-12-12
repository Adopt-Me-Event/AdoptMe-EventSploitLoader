
do
    local h = _G.__PawifyPetFarm
    if type(h)=="table" and type(h.destroy)=="function" then pcall(h.destroy) end
end
local SESSION = { dead = false, conns = {} }
local function alive() return not SESSION.dead end
local function track(conn) SESSION.conns[#SESSION.conns + 1] = conn return conn end

local Players           = game:GetService("Players")
local RS                = game:GetService("ReplicatedStorage")
local RunService        = game:GetService("RunService")
local Workspace         = game:GetService("Workspace")
local CollectionService = game:GetService("CollectionService")
local LP                = Players.LocalPlayer

------------------------------------------------------------------------------------------------
------------------------------------------------------------------------------------------------

local C = {
    -- farm tab
    BabyFarm = false, PetFarm = false, HatchEggs = false, HomeTasks = true, SaveSettings = true,
    FarmKinds = {}, TpPause = true,
    AutoPen = false, PenClaim = true, PenEggs = false, PenPriority = {}, PenExclude = {},
    -- utility tab
    Potion = false, PotionTypes = { "Age-Up Potion", "Tiny Age Potion" }, PotionOnly = "All pets",
    PotionTarget = "Farm pet", PotionKinds = {},
    Neon = false, Mega = false, NeonKinds = {},
    ReleaseAuto = false, ReleaseBy = "Rarity", ReleaseRarities = {}, ReleaseKinds = {},
    ReleaseVersions = { "Regular" }, ReleaseAges = {}, ReleaseKeep = 0, ReleaseKeepFR = true,
    PayTo = "", PayAmount = 0, PayAuto = false, PayKeep = 0,
    TradeTo = "", TradeKind = nil, TradeVersion = "Any", TradePer = 1, TradeTimes = 1, TradeOff = false,

    NoPopups = true, PrefBuy = false, PrefMax = 250,
    HidePlayers = true,
    -- shop tab
    ShopCategory = "All", ShopSearch = "", ShopItem = nil, ShopAmount = 1,
    ShopAuto = false, ShopMax = false, KeepBucks = 0,
    ShopSort = "Cheapest first", ShopAffordable = false,
    BuyEgg = nil, AutoBuyEggs = false,
    -- settings tab
    PetCount = "2 pets", Pet1 = "Auto", Pet2 = "Auto",
    PetOrder = "Youngest first", PetKind = "Any", PetVersion = "Any pet", StickyPet = true,
    WhenGrown = "Switch to the next pet", PriorityTypes = {},
    PetFood = "Food items first", HatchList = {}, HatchCount = 0,
    Delay = 0.25, AutoBuyFood = false, Skip = {}, TaskFloor = true, AntiAFK = true,
    Glide = false, GlideSpeed = 160, AutoRejoin = false, AutoReconnect = false,
    BucksPotion = false, AgingPotion = false,
}

local AGE_NAME = { "Newborn", "Junior", "Pre-Teen", "Teen", "Post-Teen", "Full Grown" }
local RARITY_RANK = { common = 1, uncommon = 2, rare = 3, ultra_rare = 4, legendary = 5 }

-- kind: age = ages the pet · boost = timed farm boost · egg = eggs only · fly / ride = forever
local POTIONS = {
    { id = "pet_age_potion",                    label = "Age-Up Potion",        kind = "age" },
    { id = "tiny_pet_age_potion",               label = "Tiny Age Potion",      kind = "age" },
    { id = "super_age_potion",                  label = "Super Age-Up Potion",  kind = "age", rareOnly = true },
    { id = "pet_bonus_bucks_potion",            label = "Bonus Bucks Potion",   kind = "boost", flag = "bucks" },
    { id = "pet_bonus_aging_potion",            label = "Bonus Aging Potion",   kind = "boost", flag = "aging" },
    { id = "pet_instant_hatch_potion",          label = "Instant Hatch Potion", kind = "egg" },
    { id = "pet_flying_potion",                 label = "Fly-A-Pet Potion",     kind = "fly" },
    { id = "pet_riding_potion",                 label = "Ride-A-Pet Potion",    kind = "ride" },
}

-- Needs a script can finish, in the order they are worked. Anything else is skipped.
-- The 20 needs in AilmentsDB (read live 2026-09-30): these 16 are done by the farm.
local ORDER = {
    "mystery", "hungry", "thirsty", "sick", "sleepy", "dirty", "toilet", "play", "walk", "ride",
    "pet_me", "school", "pizza_party", "salon", "cat_cafe", "beach_party", "bored", "camping",
}
local RANK = {}
for i, k in ipairs(ORDER) do RANK[k] = i end

local UNSUPPORTED = {
    at_work = "a themed-event job, no place to do it",
    party_zone = "admin event only",
}

-- Timed areas. dest = interior; anchor = spot on the main map.
-- room = the other needs that can be done INSIDE the area while it counts down (furniture there,
-- read live 2026-10-11): School / Salon / Cat Café have beds and bowls, the Pizza Shop bowls,
-- the campsite 12 sleeping bags 15–55 studs from its origin (camping counts within 110). The
-- beach and park have nothing inside their perimeter (the fire hydrants are outside).
local AREA = {
    school      = { dest = "School",    room = { sleepy = true, hungry = true, thirsty = true } },
    salon       = { dest = "Salon",     room = { sleepy = true, hungry = true, thirsty = true } },
    pizza_party = { dest = "PizzaShop", room = { hungry = true, thirsty = true } },
    cat_cafe    = { dest = "CatCafe",   room = { sleepy = true, hungry = true, thirsty = true } },
    beach_party = { dest = "MainMap", anchor = "beach" },
    bored       = { dest = "MainMap", anchor = "bored" },
    camping     = { dest = "MainMap", anchor = "camp", room = { sleepy = true } },
}
local ANCHOR_PATH = {
    beach = { "Beach", "BeachPartyAilmentTarget" },
    bored = { "Park", "BoredAilmentTarget" },
    camp  = { "Campsite", "CampsiteOrigin" },
}
local ANCHOR_FALLBACK = {                                   -- read live on 2026-09-25
    beach = Vector3.new(-670.98, 34.04, -1413.08),
    bored = Vector3.new(-401.63, 27.92, -1760.05),
    camp  = Vector3.new(-18.44, 33.79, -1046.01),
}

-- Where to look for furniture that clears a need, after home and the current location.
local PLACES = {
    sleepy  = { "Nursery", "MainMap", "housing" },
    dirty   = { "housing" },
    toilet  = { "MainMap", "Neighborhood", "housing" },
    sick    = { "Hospital" },
    hungry  = { "PetShop", "Nursery", "CatCafe", "PizzaShop" },   -- bowls are Pets-only
    thirsty = { "PetShop", "Nursery", "CatCafe", "PizzaShop" },
}

-- Free furniture placed in YOUR house when "tasks at home" is on (FurnitureDB cost 0).
local HOME_KIND = {
    hungry  = { kind = "ailments_refresh_2024_cheap_food_bowl",  name = "Cheap Food Bowl",  petsOnly = true },
    thirsty = { kind = "ailments_refresh_2024_cheap_water_bowl", name = "Cheap Water Bowl", petsOnly = true },
    sleepy  = { kind = "basiccrib",                             name = "Basic Crib" },
    dirty   = { kind = "cheapbathtub",                          name = "Cheap Bathtub" },
    toilet  = { kind = "ailments_refresh_2024_litter_box",      name = "Litter Box",       petsOnly = true },
}

-- The task floor: 5 x 5 gray tiles of 2048 studs OVER the main map, top at y = 90.
-- Measured 2026-09-26: Interiors["MainMap!Default"] spans 5485 x 4172 studs around
-- (-1260, -1545), ground mostly y 20–40. The area needs still count up there (read off
-- AilmentsDB 2026-09-30): beach / park accept up to 170 studs above their target, the
-- campsite anything within 110 studs of CampsiteOrigin (y 33.8) — 90 is inside all three.
local FLOOR_GRAY = Color3.fromRGB(118, 120, 126)      -- 163,162,165 looked cream in Adopt Me's warm light
local FLOOR_TILE = 2048
local FLOOR_GRID = 5
local FLOOR_TOP  = 90
local MAP_CENTER = Vector3.new(-1260, 0, -1545)

------------------------------------------------------------------------------------------------
------------------------------------------------------------------------------------------------

local uiQueue = {}
local function ui(fn) uiQueue[#uiQueue + 1] = fn end
track(RunService.Heartbeat:Connect(function()
    if #uiQueue == 0 then return end
    local batch = uiQueue
    uiQueue = {}
    for _, fn in ipairs(batch) do pcall(fn) end
end))

------------------------------------------------------------------------------------------------
-- STATE + LOG
------------------------------------------------------------------------------------------------

local S = { status = "Loading…", babyDone = 0, petDone = 0, potions = 0, neons = 0, megas = 0,
            bought = 0, eggsBought = 0, hatched = 0, released = 0, paid = 0, log = {}, ageUps = 0, grown = 0,
            start = os.clock() }
_G.PawifyPetFarmState = S

local function log(msg)
    msg = os.date("%H:%M:%S ") .. tostring(msg)
    table.insert(S.log, 1, msg)
    if #S.log > 120 then table.remove(S.log) end
end
local function setStatus(msg)
    if msg ~= S.status then S.statusAt = os.clock() end
    S.status = msg
end
local function num(text) return math.max(0, math.floor(tonumber(text) or 0)) end

-- One actor at a time: the worker loop and manual buttons both travel and equip.
local Lock = { held = false }
function Lock:run(fn)
    while self.held and alive() do task.wait(0.2) end
    if not alive() then return false end
    self.held = true
    self.byWorker = false                 -- the worker sets it; a manual button leaves it false
    local ok, err = pcall(fn)
    self.held = false
    if not ok then log("error: " .. tostring(err)) end
    return ok
end

local Baby, Farm, Eggs, Potion, Neon, Shop, Floor, Kinds, PetList, Home
local Popups, Pref, Crowd, Saver, Release, License, Pay, Trade
local UI = {flags={}, recent={}, paused=false, profileName="", budget=0, reservedBucks=0, favorites={}, protectedPets={}, petMarksReady=false}
local Booted = {ready=false}
local UIS = game:GetService("UserInputService")
local pawifyTheme, Window = nil, {}
do
    local roles = { "Background", "Surface", "Button", "Accent", "Text", "Muted", "Stroke" }
    local presets = {
        Pink = { "FFF4FB", "FFFFFF", "FAE0F2", "C775B7", "664170", "96729C", "EBC9E7" },
        Lavender = { "F6F0FF", "FFFCFF", "E7DAFA", "9E7ED2", "5C417D", "8D79A5", "DAC8F2" },
        Cloud = { "FFFBFE", "FFFFFF", "F7E7FA", "CC90CA", "644A74", "9D85AA", "EDDAF4" },
        Midnight = { "101827", "18243A", "263451", "8E9EFF", "EFF4FF", "A0AEC6", "394A66" },
        Graphite = { "17191D", "22252B", "30343D", "9A8CF5", "F5F5F7", "ADB2BF", "454B57" },
        Blue = { "EBF5FF", "F8FCFF", "D8EAFF", "3879CA", "173555", "617E9D", "B8D4F2" },
        Green = { "EEF9F2", "FAFFFC", "D9F0E0", "3F9768", "244B36", "6A8975", "B9DAC5" },
        Red = { "FFF0F1", "FFFAFA", "FAD8DE", "C24960", "642735", "A1707B", "E9B4C0" },
        DarkGreen = { "101E19", "1A2D24", "294335", "70C99A", "EAF8EE", "A0BEAD", "3B6150" },
        DarkRed = { "241317", "341D24", "4B2B35", "E56B80", "FFF0F3", "CEA3AF", "71414E" },
        Cyan = { "EAFBFF", "F8FEFF", "D5F2F9", "328BA8", "184B60", "597F8D", "A9DCE8" },
        Gold = { "FFF8E9", "FFFDFA", "F8E8C6", "A87523", "654819", "92794F", "E8D0A1" },
    }
    function pawifyTheme(name)
        local colors = presets[name] or presets.Midnight
        local result = {}
        for i, role in ipairs(roles) do result[role] = Color3.fromHex(colors[i]) end
        local a = result.Accent
        local function linear(v)
            return v <= 0.04045 and v / 12.92 or ((v + 0.055) / 1.055) ^ 2.4
        end
        local luminance = 0.2126 * linear(a.R) + 0.7152 * linear(a.G) + 0.0722 * linear(a.B)
        result.White = luminance > 0.179 and Color3.new(0,0,0) or Color3.new(1,1,1)
        return result
    end
end
do
local function loadLocalRayfield()
-- Rayfield Gen2 v1.2.6 (a53d90b)
-- Modified for Pawify: usage analytics and heartbeat removed.
--
-- Copyright (c) 2026 Corridon Capital
-- This Source Code Form is subject to the terms of the Mozilla Public
-- License, v. 2.0. If a copy of the MPL was not distributed with this
-- file, You can obtain one at https://mozilla.org/MPL/2.0/.
--
--
local a local aa,ab,ac,ad,ae,af,ag,ah,ai,aj,ak,al,am,b,c,d,e,f,g,h,i={function()local b,c,d=a(1)local e return(function(
...)local f,g,h,i,j,k=d(c.utility.variables),d(c.utility.image),d(c.utility.locale),d(c.utility.constants),d(c.utility.
heartbeat),d(c.types)export type Theme=k.Theme export type Translator=k.Translator export type Translations=k.
Translations export type WindowConfiguration=k.WindowConfiguration export type WindowProps=k.WindowProps export type
TabProps=k.TabProps export type TagProps=k.TagProps export type SectionProps=k.SectionProps export type GroupProps=k.
GroupProps export type ButtonProps=k.ButtonProps export type ToggleProps=k.ToggleProps export type SliderProps=k.
SliderProps export type DropdownProps=k.DropdownProps export type InputProps=k.InputProps export type KeybindProps=k.
KeybindProps export type ColorPickerProps=k.ColorPickerProps export type StatProps=k.StatProps export type ProgressProps
=k.ProgressProps export type ConsoleProps=k.ConsoleProps export type TextProps=k.TextProps export type DividerProps=k.
DividerProps export type NotifyProps=k.NotifyProps export type ToastProps=k.ToastProps export type PopupBox=k.PopupBox
export type PopupOption=k.PopupOption export type PopupProps=k.PopupProps export type Moveable=k.Moveable export type
Lockable=k.Lockable export type Window=k.Window export type Tab=k.Tab export type Group=k.Group export type Button=k.
Button export type Toggle=k.Toggle export type Slider=k.Slider export type Dropdown=k.Dropdown export type Input=k.Input
export type Keybind=k.Keybind export type ColorPicker=k.ColorPicker export type Stat=k.Stat export type Progress=k.
Progress export type Console=k.Console export type Section=k.Section export type TabSection=k.TabSection export type
Text=k.Text export type Divider=k.Divider export type Tag=k.Tag export type Popup=k.Popup export type Rayfield=k.
Rayfield type WindowModule={new:(k.WindowProps)->k.Window}local l={}::Rayfield local function m()local n=Instance.new
'ScreenGui'n.Name=f.httpService:GenerateGUID(false)n.ClipToDeviceSafeArea=false n.DisplayOrder=i.displayOrder.banner n.
IgnoreGuiInset=true n.ResetOnSpawn=false n.Enabled=true n.SafeAreaCompatibility=Enum.SafeAreaCompatibility.None n.
ScreenInsets=Enum.ScreenInsets.DeviceSafeInsets n.ZIndexBehavior=Enum.ZIndexBehavior.Sibling n.Parent=f.guiContainer
local o=Instance.new'ImageLabel'o.Name='Banner'o.AnchorPoint=Vector2.new(0.5,0.5)o.BackgroundColor3=Color3.fromRGB(255,
255,255)o.BackgroundTransparency=1 o.BorderColor3=Color3.fromRGB(0,0,0)o.BorderSizePixel=0 g.assign(o,'Image',i.icons.
banner)o.Position=UDim2.fromScale(0.5,0.5)o.Size=UDim2.fromOffset(262,60)o.Parent=n return n end function l.CreateWindow
(n,o:k.WindowProps):k.Window local p:k.Window?,q:(()->())?if f.secureMode then g.preload(function(r)if r<=0 then return
end local function s()if not p or p.unloaded then return end p:Notify{title=h.resolve'Secure mode',content=if r==1 then
h.resolve"An asset couldn't be cached and won't appear."else h.resolve"Some assets couldn't be cached and won't appear."
}end if p then s()else q=s end end)end local r,s,t=m(),pcall(function()return(d(c.components.window)::WindowModule).new(
o)end)if not s then r:Destroy()error(t,0)end local u=t::k.Window p=u local v=if typeof(o)=='table'then o.heartbeat or(o
::any).Heartbeat else nil if v~=nil then j.start(v,function()local w=(u::any).screenGui return not u.unloaded and(w==nil
or w.Parent~=nil)end)end if q then task.spawn(q)q=nil end if f.secureMode then task.spawn(function()local w,x=f.
fontManager:loadFont(i.fontAsset,Enum.FontWeight.Medium),f.fontManager:loadFont(i.fontAsset,Enum.FontWeight.SemiBold)if
not u.unloaded and w and x and w~=f.fallbackFont and x~=f.fallbackFont then u:ChangeTheme{Font=w,TitleFont=x}end end)end
task.spawn(function()task.wait(0.5)r:Destroy()task.wait(0.5)if not u.unloaded then u:Show()end end)return u end return l
end)()end,[3]=function()local b,c,d=a(3)local e return(function(...)local f={}f.__index=f f.__type='Action'local g=c.
Parent.Parent.utility local h,i,j=d(g.variables),d(g.log),d(g.HapticEngine)function f.new(k,l)l=if typeof(l)=='table'
then l else{}local m=setmetatable({window=assert(k,'Missing argument #1 (Window expected)'),name=l.name or l.Name or
'Action',icon=assert(l.icon or l.Icon,'Missing argument (Icon expected)'),callback=assert(l.callback or l.Callback,
'Missing argument (Function expected)'),linkedTab=l.linkedTab or l.LinkedTab},f)m.action=m.window:Create('Frame',{Name=m
.name,BorderSizePixel=0,LayoutOrder=-(l.order or 0),Size=UDim2.fromOffset(24,24),BackgroundTransparency=1,Parent=m.
window.actionContainer})m.iconLabel=m.window:Create('ImageLabel',{Image=m.icon,Size=UDim2.fromOffset(20,20),
BorderSizePixel=0,AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),BackgroundTransparency=1,
ImageTransparency=1,Parent=m.action},{ImageColor3='ActionColor'})m.interact=m.window:Create('TextButton',{
BackgroundTransparency=1,Size=UDim2.fromScale(1,1),BorderSizePixel=0,Position=UDim2.fromScale(0.5,0.5),AnchorPoint=
Vector2.new(0.5,0.5),TextTransparency=1,Parent=m.action})local function n()if not m.window:_settled()then return end if
m.linkedTab and m.window.selectedTab==m.linkedTab then return end if m.isLit and m:isLit()then return end h.tweenService
:Create(m.iconLabel,TweenInfo.new(0.25,Enum.EasingStyle.Quint,Enum.EasingDirection.Out),{ImageTransparency=0.6}):Play()
end m.window:Connect(m.interact.MouseButton1Click,function()j.click()task.spawn(function()local o,p=pcall(m.callback)if
not o then i.warn(`Rayfield encountered an error, with the callback for a {m.__type} component named '{m.name}':`)i.
print(p)end n()end)end)m.window:Connect(m.interact.MouseEnter,function()if not m.window:_interactive()then return end h.
tweenService:Create(m.iconLabel,TweenInfo.new(0.25,Enum.EasingStyle.Quint,Enum.EasingDirection.Out),{ImageTransparency=
0.2}):Play()end)m.window:Connect(m.interact.MouseLeave,n)return m end return f end)()end,[4]=function()local b,c,d=a(4)
local e return(function(...)local f={}f.__index=f f.__type='Button'local g=c.Parent.Parent.utility local h,i,j,k,l,m=d(g
.variables),d(g.functions),d(g.moveable),d(g.lockable),d(g.locale),d(g.HapticEngine)function f.new(n,o)o=if typeof(o)==
'table'then o else{}local p=setmetatable({tab=assert(n,'Missing argument #1 (Tab expected)'),window=n.window,name=o.name
or o.Name or'Button',icon=o.icon or o.Icon,description=o.description or o.Description,compact=n.compact or false,
callback=o.callback or o.Callback or function()end},f)if p.compact then p:_buildCompact()else p:_buildFull()end if p.
description and not p.compact then p.descriptor=d(c.Parent.descriptor).new(p.tab,{description=p.description})end return
p end function f._runCallback(n)n.window:_siaUsed(n,'press')n.window:_runGuarded(n,n.callback)end function f._buildFull(
n)n.main=n.window:Create('Frame',{Size=UDim2.new(1,-20,0,43),BorderSizePixel=0,Name=n.name,BackgroundColor3=Color3.
fromRGB(255,255,255),BackgroundTransparency=1,Parent=n.tab.tabPage},{BackgroundTransparency='ElementTransparency'})n.
stroke=n.window:StyleElementBody(n.main)n.hoverOverlay=n.window:CreateHoverOverlay(n.main)n.container=n.window:Create(
'Frame',{BorderSizePixel=0,Parent=n.main,Size=UDim2.new(0,170,0,16),Position=UDim2.new(0,20,0.5,0),AnchorPoint=Vector2.
new(0,0.5),BackgroundTransparency=1})n.containerLayout=n.window:Create('UIListLayout',{Padding=UDim.new(0,5),
FillDirection=Enum.FillDirection.Horizontal,VerticalAlignment=Enum.VerticalAlignment.Center,HorizontalAlignment=Enum.
HorizontalAlignment.Left,Parent=n.container})if n.icon then n.iconLabel=n.window:Create('ImageLabel',{Image=n.icon,Size=
UDim2.fromOffset(16,16),BorderSizePixel=0,BackgroundTransparency=1,ImageTransparency=1,Parent=n.container},{ImageColor3=
'ContentColor'})end n.title=n.window:Create('TextLabel',{Text=l.t(n.name),Size=UDim2.fromOffset(250,16),BorderSizePixel=
0,BackgroundTransparency=1,TextSize=16,AutomaticSize=Enum.AutomaticSize.X,TextXAlignment=Enum.TextXAlignment.Left,
TextWrapped=true,LayoutOrder=1,TextTransparency=1,Parent=n.container},{TextColor3='ContentColor',FontFace='Font'})n.
interact=n.window:Create('TextButton',{BackgroundTransparency=1,Size=UDim2.fromScale(1,1),BorderSizePixel=0,Position=
UDim2.fromScale(0.5,0.5),AnchorPoint=Vector2.new(0.5,0.5),TextTransparency=1,Parent=n.main})n.window:_wireElementHover(n
)n.window:ConnectFor(n,n.interact.MouseButton1Click,function()m.click()h.tweenService:Create(n.stroke,TweenInfo.new(0.25
,Enum.EasingStyle.Quint,Enum.EasingDirection.Out),{Transparency=1}):Play()h.tweenService:Create(n.main,TweenInfo.new(0.6
,Enum.EasingStyle.Exponential,Enum.EasingDirection.Out),{Size=UDim2.new(1,-26,0,43)}):Play()n:_runCallback()task.wait(
0.11)h.tweenService:Create(n.main,TweenInfo.new(0.25,Enum.EasingStyle.Exponential,Enum.EasingDirection.Out),{Size=UDim2.
new(1,-20,0,43)}):Play()h.tweenService:Create(n.stroke,TweenInfo.new(0.25,Enum.EasingStyle.Quint,Enum.EasingDirection.
Out),{Transparency=n.window.theme.ElementStrokeTransparency}):Play()end)end function f._buildCompact(n)local o=n.window
n.main,n.stroke,n.interact=o:_buildCompactRow(n.tab,n.name)n.hoverOverlay=n.interact o:Create('UIPadding',{PaddingLeft=
UDim.new(0,16),PaddingRight=UDim.new(0,16),Parent=n.interact})o:Create('UIListLayout',{FillDirection=Enum.FillDirection.
Horizontal,VerticalAlignment=Enum.VerticalAlignment.Center,HorizontalAlignment=Enum.HorizontalAlignment.Center,Padding=
UDim.new(0,6),Parent=n.interact})if n.icon then n.iconLabel=o:Create('ImageLabel',{Image=n.icon,Size=UDim2.fromOffset(16
,16),BorderSizePixel=0,BackgroundTransparency=1,LayoutOrder=0,ImageTransparency=1,Parent=n.interact},{ImageColor3=
'ContentColor'})end n.title=o:Create('TextLabel',{Text=l.t(n.name),Size=UDim2.fromOffset(0,16),AutomaticSize=Enum.
AutomaticSize.X,BorderSizePixel=0,BackgroundTransparency=1,TextSize=16,TextXAlignment=Enum.TextXAlignment.Left,
TextTruncate=Enum.TextTruncate.AtEnd,LayoutOrder=1,TextTransparency=1,Parent=n.interact},{TextColor3='ContentColor',
FontFace='Font'})o:Create('UIFlexItem',{FlexMode=Enum.UIFlexMode.Shrink,Parent=n.title})n.window:_wireElementHover(n)n.
window:ConnectFor(n,n.interact.MouseButton1Click,function()m.click()h.tweenService:Create(n.stroke,TweenInfo.new(0.25,
Enum.EasingStyle.Quint,Enum.EasingDirection.Out),{Transparency=1}):Play()n:_runCallback()task.wait(0.11)h.tweenService:
Create(n.stroke,TweenInfo.new(0.25,Enum.EasingStyle.Quint,Enum.EasingDirection.Out),{Transparency=n.window.theme.
ElementStrokeTransparency}):Play()end)end function f._setShown(n,o,p)if o then n.window:_revealCommon(n,p)else n.window:
_hideCommon(n,p)end end function f._minWidth(n)local o=32 if n.icon then o+=22 end o+=i.textWidth(n.window.theme.Font,16
,l.resolve(n.name))return o end j(f)k(f)return f end)()end,[5]=function()local b,c,d=a(5)local e return(function(...)
local f=c.Parent.Parent.utility local g,h,i,j,k,l,m=d(f.variables),d(f.filesystem),d(f.constants),d(f.locale),d(f.
HapticEngine),{},5 function l.buildCollapsedFace(n)local o=n.showIconOnly n.collapsedIcon=n:Create('ImageLabel',{Name=
'CollapsedIcon',AnchorPoint=if o then Vector2.new(0.5,0.5)else Vector2.new(0,0.5),Position=if o then UDim2.fromScale(0.5
,0.5)else UDim2.new(0,16,0.5,0),Size=UDim2.fromOffset(24,24),BackgroundTransparency=1,Image=n.showIcon,ZIndex=i.zIndex.
restoreContent,ImageTransparency=1,Parent=n.main},{ImageColor3='TitlingColor'})n:Create('UICorner',{Parent=n.
collapsedIcon},{CornerRadius='PillCornerRadius'})local p=n:Create('Frame',{Name='CollapsedText',Visible=not o,
AnchorPoint=Vector2.new(0,0.5),Position=UDim2.new(0,50,0.5,0),Size=UDim2.new(1,-60,0,32),BackgroundTransparency=1,ZIndex
=i.zIndex.restoreContent,Parent=n.main})n:Create('UIListLayout',{Padding=UDim.new(0,1),VerticalAlignment=Enum.
VerticalAlignment.Center,SortOrder=Enum.SortOrder.LayoutOrder,Parent=p})n.collapsedTitle=n:Create('TextLabel',{Name=
'Title',Text=n.showName,Size=UDim2.new(1,0,0,16),BackgroundTransparency=1,FontFace=g.brandFont(Enum.FontWeight.Medium),
RichText=true,TextSize=16,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left,LayoutOrder=1,ZIndex=i.zIndex.
restoreContent,TextTransparency=1,Parent=p},{TextColor3='TitlingColor'})n.collapsedSubtitle=n:Create('TextLabel',{Name=
'Subtitle',Text=j.t'Tap to show',Size=UDim2.new(1,0,0,14),BackgroundTransparency=1,FontFace=g.brandFont(Enum.FontWeight.
Medium),TextSize=14,TextXAlignment=Enum.TextXAlignment.Left,LayoutOrder=2,ZIndex=i.zIndex.restoreContent,
TextTransparency=1,Parent=p},{TextColor3='TitlingColor'})n.collapsedInteract=n:Create('TextButton',{Name=
'CollapsedInteract',BackgroundTransparency=1,Size=UDim2.fromScale(1,1),Text='',TextTransparency=1,Visible=false,ZIndex=i
.zIndex.restoreInteract,Parent=n.main})l.bindCollapsedDrag(n)end function l.bindCollapsedDrag(n)
local service=g.userInputService
local active,dragged,startPoint,offset=nil,false,Vector2.zero,Vector2.zero
local function point(input) return Vector2.new(input.Position.X,input.Position.Y) end
n:Connect(n.collapsedInteract.InputBegan,function(input)
if active or not n.hidden or n.animating then return end
local kind=input.UserInputType
if kind~=Enum.UserInputType.Touch and kind~=Enum.UserInputType.MouseButton1 then return end
active=input dragged=false startPoint=point(input)
offset=n.main.AbsolutePosition+n.main.AbsoluteSize*n.main.AnchorPoint-startPoint
end)
n:Connect(service.InputChanged,function(input)
if not active then return end
if not n.hidden or n.animating then active=nil return end
if active.UserInputType==Enum.UserInputType.Touch then
if input~=active then return end
elseif input.UserInputType~=Enum.UserInputType.MouseMovement then return end
local position=point(input)
if not dragged and (position-startPoint).Magnitude<m then return end
dragged=true
local target=position+offset
if n.screenGui and n.screenGui.IgnoreGuiInset then target+=g.guiService:GetGuiInset() end
local camera=workspace.CurrentCamera
if camera then local viewport=camera.ViewportSize local half=n.main.AbsoluteSize/2
 target=Vector2.new(math.clamp(target.X,half.X,math.max(half.X,viewport.X-half.X)),math.clamp(target.Y,half.Y,math.max(half.Y,viewport.Y-half.Y))) end
n.main.Position=UDim2.fromOffset(target.X,target.Y)
end)
n:Connect(service.InputEnded,function(input)
if not active or input~=active then return end
active=nil
if not n.hidden or n.animating then return end
if dragged then n._collapsedPosition=n.main.Position return end
k.click() n:ToggleHide()
end)
n:Connect(service.WindowFocusReleased,function()active=nil end)
end function l.isNewUser()local n=g.
localPlayer if not n then return false end if typeof(h.isfile)~='function'or typeof(h.writefile)~='function'then return
true end local o,p,q=g.fileSystemManager:getPath'lastuser.txt',tostring(n.UserId),true pcall(function()if h.isfile(o)
then q=h.readfile(o)~=p end end)pcall(function()h.writefile(o,p)end)return q end function l.setCollapsedShown(n,o,p)
local q={[n.collapsedIcon]={ImageTransparency=if o then 0 else 1}}if not n.showIconOnly then q[n.collapsedTitle]={
TextTransparency=if o then 0 else 1}q[n.collapsedSubtitle]={TextTransparency=if o then 0.5 else 1}end for r,s in q do if
p then g.tweenService:Create(r,p,s):Play()else for t,u in s do r[t]=u end end end end return l end)()end,[6]=function()
local b,c,d=a(6)local e return(function(...)local f={}f.__index=f f.__type='ColorPicker'local g=c.Parent.Parent.utility
local h,i,j,k,l,m,n,o,p,q,r,s,t,u,v,w,x,y,z=d(g.variables),d(g.functions),d(g.moveable),d(g.lockable),d(g.constants),d(g
.locale),d(g.HapticEngine),ColorSequence.new{ColorSequenceKeypoint.new(0,Color3.fromRGB(255,0,0)),ColorSequenceKeypoint.
new(0.17,Color3.fromRGB(255,255,0)),ColorSequenceKeypoint.new(0.33,Color3.fromRGB(0,255,0)),ColorSequenceKeypoint.new(
0.5,Color3.fromRGB(0,255,255)),ColorSequenceKeypoint.new(0.67,Color3.fromRGB(0,0,255)),ColorSequenceKeypoint.new(0.83,
Color3.fromRGB(255,0,255)),ColorSequenceKeypoint.new(1,Color3.fromRGB(255,0,0))},41,52,Vector2.new(150,120),184,10,214,
10,240,62,8,400 local A,B,C,D,E,F,G,H={wide={height=190,previewPos=UDim2.new(1,-20,0,q+39),previewSize=UDim2.new(1,-(w+
20),0,78),hexPos=UDim2.new(0,w,0,q+90),hexSize=UDim2.new(1,-(w+20+x+y),0,30),alphaFieldPos=UDim2.new(1,-(20+x),0,q+90),
alphaFieldSize=UDim2.new(0,x,0,30)},narrow={height=296,previewPos=UDim2.new(1,-20,0,q+r.Y+40),previewSize=UDim2.new(1,-
40,0,56),hexPos=UDim2.new(0,20,0,q+r.Y+78),hexSize=UDim2.new(1,-(40+x+y),0,30),alphaFieldPos=UDim2.new(1,-(20+x),0,q+r.Y
+78),alphaFieldSize=UDim2.new(0,x,0,30)}},UDim2.new(1,-16,0,p/2),UDim2.fromOffset(40,22),TweenInfo.new(0.5,Enum.
EasingStyle.Exponential,Enum.EasingDirection.Out),TweenInfo.new(0.4,Enum.EasingStyle.Quint,Enum.EasingDirection.Out),
TweenInfo.new(0.3,Enum.EasingStyle.Quint,Enum.EasingDirection.Out),TweenInfo.new(0.12,Enum.EasingStyle.Quint,Enum.
EasingDirection.Out),TweenInfo.new(0.2,Enum.EasingStyle.Quint,Enum.EasingDirection.Out)local function I(J)return math.
clamp(J,0,1)end local function J(K)return math.clamp(math.round(K),0,255)end local K={black=Color3.fromRGB(0,0,0),white=
Color3.fromRGB(255,255,255),red=Color3.fromRGB(255,0,0),green=Color3.fromRGB(0,255,0),blue=Color3.fromRGB(0,0,255),
yellow=Color3.fromRGB(255,255,0),cyan=Color3.fromRGB(0,255,255),magenta=Color3.fromRGB(255,0,255),orange=Color3.fromRGB(
255,165,0),purple=Color3.fromRGB(128,0,128),pink=Color3.fromRGB(255,105,180),brown=Color3.fromRGB(139,69,19),gray=Color3
.fromRGB(128,128,128),grey=Color3.fromRGB(128,128,128)}local function L(M,N,O)if N<=0 then return Color3.new(O,O,O)end
local function P(Q,R,S)S=S%1 if S<0.16666666666666666 then return Q+(R-Q)*6*S elseif S<0.5 then return R elseif S<
0.6666666666666666 then return Q+(R-Q)*(0.6666666666666666-S)*6 end return Q end local Q=if O<0.5 then O*(1+N)else O+N-O
*N local R=2*O-Q return Color3.new(P(R,Q,M+0.3333333333333333),P(R,Q,M),P(R,Q,M-0.3333333333333333))end local function M
(N)local O={}for P in N:gmatch'[%d%.]+'do table.insert(O,tonumber(P))end return O end local function N(O)if typeof(O)~=
'string'then return nil end local P=(O:lower():match'^%s*(.-)%s*$')or''if P==''then return nil end if K[P]then return K[
P]end local Q,R=P:match'^(%a+)',M(P)if(Q=='hsv'or Q=='hsb')and#R>=3 then local S,T,U=(R[1]%360)/360,if R[2]>1 then R[2]/
100 else R[2],if R[3]>1 then R[3]/100 else R[3]return Color3.fromHSV(S,I(T),I(U))end if Q=='hsl'and#R>=3 then local S,T,
U=(R[1]%360)/360,if R[2]>1 then R[2]/100 else R[2],if R[3]>1 then R[3]/100 else R[3]return L(S,I(T),I(U))end if(Q=='rgb'
or Q=='rgba')and#R>=3 then return Color3.fromRGB(J(R[1]),J(R[2]),J(R[3]))end local S=P:match'^#?(%x%x%x%x%x%x)$'or P:
match'^#?(%x%x%x)$'or P:match'^0x(%x%x%x%x%x%x)$'if S then local T,U=pcall(Color3.fromHex,S)if T then return U end end
if#R>=3 and not Q then if R[1]<=1 and R[2]<=1 and R[3]<=1 then return Color3.new(I(R[1]),I(R[2]),I(R[3]))end return
Color3.fromRGB(J(R[1]),J(R[2]),J(R[3]))end return nil end local function O(P,Q)if typeof(P)=='Color3'then return P end
if typeof(P)=='string'then return N(P)or Q end return Q end function f.new(P,Q)Q=if typeof(Q)=='table'then Q else{}local
R=setmetatable({tab=assert(P,'Missing argument #1 (Tab expected)'),window=P.window,name=Q.name or Q.Name or
'Color Picker',icon=Q.icon or Q.Icon,description=Q.description or Q.Description,forgetState=Q.forgetState or Q.
ForgetState or P.forgetState,callback=Q.callback or Q.Callback or function()end,_isOpen=false},f)R.value=O(Q.color or Q.
Color or Q.value or Q.Value or Q.default,Color3.fromRGB(255,255,255))R.hue,R.sat,R.val=R.value:ToHSV()local S=Q.alpha or
Q.Alpha R.alpha=if type(S)=='number'then I(S)else 1 R.flag=Q.flag or Q.Flag or(not R.forgetState and i.
deriveFlagFromName(R.name)or nil)R.window:_registerControl(R)R.main=R.window:Create('Frame',{Size=UDim2.new(1,-20,0,p),
BorderSizePixel=0,Name=R.name,BackgroundColor3=Color3.fromRGB(255,255,255),BackgroundTransparency=1,Parent=R.tab.tabPage
},{BackgroundTransparency='ElementTransparency'})R.stroke=R.window:StyleElementBody(R.main)R.hoverOverlay=R.window:
CreateHoverOverlay(R.main)R:_buildHeader()R:_buildPicker()R.window:ConnectFor(R,R.interact.MouseButton1Click,function()n
.click()if R._isOpen then R:_close()else R:_open()end end)R.window:ConnectFor(R,R.main.MouseEnter,function()if R._isOpen
or not R.window:_interactive()then return end local T=R.window.theme h.tweenService:Create(R.stroke,E,{Transparency=T.
ElementStrokeHoverTransparency,Color=T.ElementStrokeHover}):Play()h.tweenService:Create(R.title,E,{TextColor3=T.
ElementTextHoverColor}):Play()h.tweenService:Create(R.hoverOverlay,E,{BackgroundTransparency=0.97}):Play()end)R.window:
ConnectFor(R,R.main.MouseLeave,function()local T=R.window.theme h.tweenService:Create(R.stroke,E,{Transparency=T.
ElementStrokeTransparency,Color=T.ElementStroke}):Play()h.tweenService:Create(R.title,E,{TextColor3=T.ContentColor}):
Play()h.tweenService:Create(R.hoverOverlay,E,{BackgroundTransparency=1}):Play()end)if R.description then R.descriptor=d(
c.Parent.descriptor).new(R.tab,{description=R.description})end R:_applyPickerVisibility(false,false)R:
_setControlsVisible(false)R.window:ConnectFor(R,R.main:GetPropertyChangedSignal'AbsoluteSize',function()if R.window.
animating or(R.window.hidden and R.window.hasShownOnce)then return end R:_applyLayout()end)R:_applyLayout()R:_render
'instant'return R end function f._buildHeader(P)P.container=P.window:Create('Frame',{Size=UDim2.new(0,170,0,16),Position
=UDim2.new(0,20,0,p/2),AnchorPoint=Vector2.new(0,0.5),BackgroundTransparency=1,BorderSizePixel=0,ZIndex=5,Parent=P.main}
)P.window:Create('UIListLayout',{Padding=UDim.new(0,5),FillDirection=Enum.FillDirection.Horizontal,VerticalAlignment=
Enum.VerticalAlignment.Center,SortOrder=Enum.SortOrder.LayoutOrder,Parent=P.container})if P.icon then P.iconLabel=P.
window:Create('ImageLabel',{Image=P.icon,Size=UDim2.fromOffset(16,16),BorderSizePixel=0,BackgroundTransparency=1,ZIndex=
5,ImageTransparency=1,Parent=P.container},{ImageColor3='ContentColor'})end P.title=P.window:Create('TextLabel',{Text=m.
t(P.name),Size=UDim2.fromOffset(150,16),AutomaticSize=Enum.AutomaticSize.X,BorderSizePixel=0,BackgroundTransparency=1,
TextSize=16,TextXAlignment=Enum.TextXAlignment.Left,LayoutOrder=1,ZIndex=5,TextTransparency=1,Parent=P.container},{
TextColor3='ContentColor',FontFace='Font'})P.preview=P.window:Create('Frame',{AnchorPoint=Vector2.new(1,0.5),Position=B,
Size=C,BackgroundColor3=P.value,BorderSizePixel=0,ZIndex=3,BackgroundTransparency=1,Parent=P.main})P.window:Create(
'UICorner',{CornerRadius=UDim.new(0,8),Parent=P.preview})P.previewShadow=P.window:CreateGlow(P.preview,P.value,20,1)P.
invisibleGroup=P.window:Create('Frame',{Size=UDim2.fromScale(1,1),Position=UDim2.fromScale(0.5,0.5),AnchorPoint=Vector2.
new(0.5,0.5),BackgroundTransparency=1,BorderSizePixel=0,ZIndex=5,Parent=P.preview})P.window:Create('UIListLayout',{
FillDirection=Enum.FillDirection.Horizontal,VerticalAlignment=Enum.VerticalAlignment.Center,HorizontalAlignment=Enum.
HorizontalAlignment.Center,Padding=UDim.new(0,6),SortOrder=Enum.SortOrder.LayoutOrder,Parent=P.invisibleGroup})P.
invisibleIcon=P.window:Create('ImageLabel',{Image=l.icons.colorpicker,Size=UDim2.fromOffset(16,16),
BackgroundTransparency=1,BorderSizePixel=0,ZIndex=5,ImageTransparency=1,Parent=P.invisibleGroup},{ImageColor3=
'ContentColor'})P.invisibleText=P.window:Create('TextLabel',{Text=m.t'Invisible',Size=UDim2.fromOffset(0,16),
AutomaticSize=Enum.AutomaticSize.X,BackgroundTransparency=1,BorderSizePixel=0,TextSize=15,LayoutOrder=1,ZIndex=5,
TextTransparency=1,Parent=P.invisibleGroup},{TextColor3='ContentColor',FontFace='Font'})P.interact=P.window:Create(
'TextButton',{BackgroundTransparency=1,Size=UDim2.new(1,0,0,p),Position=UDim2.fromScale(0,0),BorderSizePixel=0,Text='',
TextTransparency=1,AutoButtonColor=false,ZIndex=10,Parent=P.main})end function f._buildMap(P)P.map=P.window:Create(
'Frame',{Position=UDim2.fromOffset(20,q),Size=UDim2.fromOffset(r.X,r.Y),BackgroundColor3=Color3.fromHSV(P.hue,1,1),
BorderSizePixel=0,ZIndex=2,BackgroundTransparency=1,Parent=P.main})P.window:Create('UICorner',{CornerRadius=UDim.new(0,8
),Parent=P.map})P.mapStroke=P.window:Create('UIStroke',{Color=Color3.fromRGB(255,255,255),Transparency=1,Parent=P.map})P
.satOverlay=P.window:Create('Frame',{Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.fromRGB(255,255,255),
BorderSizePixel=0,ZIndex=3,BackgroundTransparency=1,Parent=P.map})P.window:Create('UICorner',{CornerRadius=UDim.new(0,8)
,Parent=P.satOverlay})P.window:Create('UIGradient',{Transparency=NumberSequence.new{NumberSequenceKeypoint.new(0,0),
NumberSequenceKeypoint.new(1,1)},Parent=P.satOverlay})P.valOverlay=P.window:Create('Frame',{Size=UDim2.fromScale(1,1),
BackgroundColor3=Color3.fromRGB(0,0,0),BorderSizePixel=0,ZIndex=4,BackgroundTransparency=1,Parent=P.map})P.window:
Create('UICorner',{CornerRadius=UDim.new(0,8),Parent=P.valOverlay})P.window:Create('UIGradient',{Rotation=90,
Transparency=NumberSequence.new{NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(1,0)},Parent=P.valOverlay})
end function f._buildPicker(P)P:_buildMap()P.satCursor=P.window:Create('Frame',{AnchorPoint=Vector2.new(0.5,0.5),Size=
UDim2.fromOffset(12,12),BackgroundColor3=Color3.fromRGB(255,255,255),BorderSizePixel=0,ZIndex=6,BackgroundTransparency=1
,Parent=P.map})P.window:Create('UICorner',{CornerRadius=UDim.new(1,0),Parent=P.satCursor})P.satCursorStroke=P.window:
Create('UIStroke',{Color=Color3.fromRGB(255,255,255),Thickness=2,Transparency=1,Parent=P.satCursor})P.mapInteract=P.
window:Create('TextButton',{BackgroundTransparency=1,Size=UDim2.fromScale(1,1),Text='',TextTransparency=1,
AutoButtonColor=false,ZIndex=7,Parent=P.map})P.hueBar=P.window:Create('Frame',{Position=UDim2.fromOffset(s,q),Size=UDim2
.fromOffset(t,r.Y),BackgroundColor3=Color3.fromRGB(255,255,255),BorderSizePixel=0,ZIndex=2,BackgroundTransparency=1,
Parent=P.main})P.window:Create('UICorner',{CornerRadius=UDim.new(1,0),Parent=P.hueBar})P.window:Create('UIGradient',{
Color=o,Rotation=90,Parent=P.hueBar})P.hueHandle=P.window:Create('Frame',{AnchorPoint=Vector2.new(0.5,0.5),Position=
UDim2.new(0.5,0,0,0),Size=UDim2.fromOffset(t+8,8),BackgroundColor3=Color3.fromRGB(255,255,255),BorderSizePixel=0,ZIndex=
4,BackgroundTransparency=1,Parent=P.hueBar})P.window:Create('UICorner',{CornerRadius=UDim.new(1,0),Parent=P.hueHandle})P
.hueHandleStroke=P.window:Create('UIStroke',{Color=Color3.fromRGB(255,255,255),Thickness=2,Transparency=1,Parent=P.
hueHandle})P.hueInteract=P.window:Create('TextButton',{BackgroundTransparency=1,Size=UDim2.new(1,16,1,8),Position=UDim2.
fromScale(0.5,0.5),AnchorPoint=Vector2.new(0.5,0.5),Text='',TextTransparency=1,AutoButtonColor=false,ZIndex=6,Parent=P.
hueBar})P.alphaBar=P.window:Create('Frame',{Position=UDim2.fromOffset(u,q),Size=UDim2.fromOffset(v,r.Y),BackgroundColor3
=P.value,BorderSizePixel=0,ZIndex=2,BackgroundTransparency=1,Parent=P.main})P.window:Create('UICorner',{CornerRadius=
UDim.new(1,0),Parent=P.alphaBar})P.alphaGradient=P.window:Create('UIGradient',{Rotation=90,Transparency=NumberSequence.
new{NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(1,1)},Parent=P.alphaBar})P.alphaHandle=P.window:Create(
'Frame',{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0.5,0,0,0),Size=UDim2.fromOffset(v+8,8),BackgroundColor3=
Color3.fromRGB(255,255,255),BorderSizePixel=0,ZIndex=4,BackgroundTransparency=1,Parent=P.alphaBar})P.window:Create(
'UICorner',{CornerRadius=UDim.new(1,0),Parent=P.alphaHandle})P.alphaHandleStroke=P.window:Create('UIStroke',{Color=
Color3.fromRGB(255,255,255),Thickness=2,Transparency=1,Parent=P.alphaHandle})P.alphaInteract=P.window:Create(
'TextButton',{BackgroundTransparency=1,Size=UDim2.new(1,16,1,8),Position=UDim2.fromScale(0.5,0.5),AnchorPoint=Vector2.
new(0.5,0.5),Text='',TextTransparency=1,AutoButtonColor=false,ZIndex=6,Parent=P.alphaBar})P.hexBox=P.window:Create(
'Frame',{Position=UDim2.new(0,w,0,q+90),Size=UDim2.new(1,-(w+20),0,30),BackgroundColor3=Color3.fromRGB(255,255,255),
BorderSizePixel=0,ZIndex=2,BackgroundTransparency=1,Parent=P.main})P.window:Create('UICorner',{CornerRadius=UDim.new(0,8
),Parent=P.hexBox})P.hexBoxStroke=P.window:Create('UIStroke',{Color=Color3.fromRGB(255,255,255),Transparency=1,Parent=P.
hexBox})P.hexInput=P.window:Create('TextBox',{Text='#'..P.value:ToHex():upper(),PlaceholderText=m.t'Smart Input',Size=
UDim2.new(1,-14,1,0),Position=UDim2.fromScale(0.5,0.5),AnchorPoint=Vector2.new(0.5,0.5),BackgroundTransparency=1,
BorderSizePixel=0,TextSize=15,TextXAlignment=Enum.TextXAlignment.Center,ClearTextOnFocus=false,ZIndex=3,TextTransparency
=1,Parent=P.hexBox},{TextColor3='ContentColor',FontFace='Font',PlaceholderColor3='PlaceholderColor'})P.alphaBox=P.window
:Create('Frame',{Position=UDim2.new(0,w,0,q+90),Size=UDim2.fromOffset(x,30),BackgroundColor3=Color3.fromRGB(255,255,255)
,BorderSizePixel=0,ZIndex=2,BackgroundTransparency=1,Parent=P.main})P.window:Create('UICorner',{CornerRadius=UDim.new(0,
8),Parent=P.alphaBox})P.alphaBoxStroke=P.window:Create('UIStroke',{Color=Color3.fromRGB(255,255,255),Transparency=1,
Parent=P.alphaBox})P.alphaInput=P.window:Create('TextBox',{Text=tostring(math.round(P.alpha*100))..'%',PlaceholderText=
'100%',Size=UDim2.new(1,-10,1,0),Position=UDim2.fromScale(0.5,0.5),AnchorPoint=Vector2.new(0.5,0.5),
BackgroundTransparency=1,BorderSizePixel=0,TextSize=15,TextXAlignment=Enum.TextXAlignment.Center,ClearTextOnFocus=false,
ZIndex=3,TextTransparency=1,Parent=P.alphaBox},{TextColor3='ContentColor',FontFace='Font',PlaceholderColor3=
'PlaceholderColor'})P.window:ConnectFor(P,P.mapInteract.InputBegan,function(Q)if Q.UserInputType==Enum.UserInputType.
MouseButton1 or Q.UserInputType==Enum.UserInputType.Touch then P:_beginDrag('sat',Q.UserInputType==Enum.UserInputType.
MouseButton1)end end)P.window:ConnectFor(P,P.hueInteract.InputBegan,function(Q)if Q.UserInputType==Enum.UserInputType.
MouseButton1 or Q.UserInputType==Enum.UserInputType.Touch then P:_beginDrag('hue',Q.UserInputType==Enum.UserInputType.
MouseButton1)end end)P.window:ConnectFor(P,P.alphaInteract.InputBegan,function(Q)if Q.UserInputType==Enum.UserInputType.
MouseButton1 or Q.UserInputType==Enum.UserInputType.Touch then P:_beginDrag('alpha',Q.UserInputType==Enum.UserInputType.
MouseButton1)end end)P.window:ConnectFor(P,h.userInputService.InputEnded,function(Q)if(Q.UserInputType==Enum.
UserInputType.MouseButton1 or Q.UserInputType==Enum.UserInputType.Touch)and P._drag then P:_endDrag()end end)P.window:
ConnectFor(P,P.hexInput.FocusLost,function()local Q=N(P.hexInput.Text)if Q then P:Set(Q)else P.hexInput.Text='#'..P.
value:ToHex():upper()end end)P.window:ConnectFor(P,P.alphaInput.FocusLost,function()local Q=tonumber((P.alphaInput.Text:
gsub('[^%d%.]','')))if Q then P:SetAlpha(I(Q/100))else P.alphaInput.Text=tostring(math.round(P.alpha*100))..'%'end end)
end function f._beginDrag(P,Q,R)if not P._isOpen then return end P._drag=Q P._dragIsMouse=R P:_setHeld(Q)P:_pump()if P.
_dragConnection then P._dragConnection:Disconnect()P._dragConnection=nil end P._dragConnection=h.runService.
RenderStepped:Connect(function()local S=P._dragIsMouse and not h.userInputService:IsMouseButtonPressed(Enum.
UserInputType.MouseButton1)if P.window.unloaded or not P._drag or S then if S then P:_endDrag()return end if P.
_dragConnection then P._dragConnection:Disconnect()P._dragConnection=nil end return end P:_pump()end)end function f.
_endDrag(P)P._drag=nil P:_setHeld(nil)if P._dragConnection then P._dragConnection:Disconnect()P._dragConnection=nil end
P.window:_siaUsed(P,'set')P.window:_persist(P)end function f._setHeld(P,Q)local R,S,T=if Q=='sat'then UDim2.fromOffset(
16,16)else UDim2.fromOffset(12,12),if Q=='hue'then UDim2.fromOffset(t+12,10)else UDim2.fromOffset(t+8,8),if Q=='alpha'
then UDim2.fromOffset(v+12,10)else UDim2.fromOffset(v+8,8)h.tweenService:Create(P.satCursor,H,{Size=R}):Play()h.
tweenService:Create(P.hueHandle,H,{Size=S}):Play()h.tweenService:Create(P.alphaHandle,H,{Size=T}):Play()end function f.
_mouseLocation(P)local Q,R=h.userInputService:GetMouseLocation(),P.window.screenGui if R and R.IgnoreGuiInset then
return Q-h.guiService:GetGuiInset()end return Q end function f._pump(P)local Q,R,S,T=P.hue,P.sat,P.val,P.alpha if P.
_drag=='sat'then local U=P.map.AbsoluteSize if U.X<=0 or U.Y<=0 then return end local V=P:_mouseLocation()P.sat=I((V.X-P
.map.AbsolutePosition.X)/U.X)P.val=1-I((V.Y-P.map.AbsolutePosition.Y)/U.Y)elseif P._drag=='hue'then local U=P.hueBar.
AbsoluteSize.Y if U<=0 then return end local V=P:_mouseLocation()P.hue=I((V.Y-P.hueBar.AbsolutePosition.Y)/U)elseif P.
_drag=='alpha'then local U=P.alphaBar.AbsoluteSize.Y if U<=0 then return end local V=P:_mouseLocation()P.alpha=1-I((V.Y-
P.alphaBar.AbsolutePosition.Y)/U)else return end if P.hue==Q and P.sat==R and P.val==S and P.alpha==T then return end P.
value=Color3.fromHSV(P.hue,P.sat,P.val)P:_render'drag'P:_fireCallback()end function f._render(P,Q)local R,S,T,U,V,W=
Color3.fromHSV(P.hue,1,1),UDim2.new(P.sat,0,1-P.val,0),UDim2.new(0.5,0,P.hue,0),UDim2.new(0.5,0,1-P.alpha,0),1-P.alpha,1
-0.4*P.alpha if Q=='instant'then P.map.BackgroundColor3=R P.satCursor.Position,P.satCursor.BackgroundColor3=S,P.value P.
hueHandle.Position,P.hueHandle.BackgroundColor3=T,R P.alphaBar.BackgroundColor3=P.value P.alphaHandle.Position,P.
alphaHandle.BackgroundColor3=U,P.value P.preview.BackgroundColor3=P.value P.previewShadow.Color=P.value if not P.window.
hidden then P.preview.BackgroundTransparency=V P.previewShadow.Transparency=W end else local X=if Q=='drag'then G else F
h.tweenService:Create(P.map,X,{BackgroundColor3=R}):Play()h.tweenService:Create(P.satCursor,X,{Position=S,
BackgroundColor3=P.value}):Play()h.tweenService:Create(P.hueHandle,X,{Position=T,BackgroundColor3=R}):Play()h.
tweenService:Create(P.alphaHandle,X,{Position=U,BackgroundColor3=P.value}):Play()h.tweenService:Create(P.alphaBar,F,{
BackgroundColor3=P.value}):Play()local Y,Z={BackgroundColor3=P.value},{Color=P.value}if not P.window.hidden then Y.
BackgroundTransparency=V Z.Transparency=W end h.tweenService:Create(P.preview,F,Y):Play()h.tweenService:Create(P.
previewShadow,F,Z):Play()end if not P.hexInput:IsFocused()then P.hexInput.Text='#'..P.value:ToHex():upper()end if not P.
alphaInput:IsFocused()then P.alphaInput.Text=tostring(math.round(P.alpha*100))..'%'end P:_renderInvisible(Q~='instant')
end function f._renderInvisible(P,Q)local R=0 if P._isOpen and not P.window.hidden then R=I((0.12-P.alpha)/0.12)end
local S=1-R if Q then h.tweenService:Create(P.invisibleIcon,E,{ImageTransparency=S}):Play()h.tweenService:Create(P.
invisibleText,E,{TextTransparency=S}):Play()else P.invisibleIcon.ImageTransparency=S P.invisibleText.TextTransparency=S
end end function f._fireCallback(P)P.window:_runGuarded(P,P.callback,P.value,P.alpha)end function f._open(P)if P._isOpen
then return end P._isOpen=true P:_setControlsVisible(true)if P._outsideClickConn then P.window:Disconnect(P.
_outsideClickConn)end P._outsideClickConn=P.window:Connect(h.userInputService.InputBegan,function(Q)if Q.UserInputType~=
Enum.UserInputType.MouseButton1 and Q.UserInputType~=Enum.UserInputType.Touch then return end local R,S,T=Q.Position,P.
main.AbsolutePosition,P.main.AbsoluteSize if R.X<S.X or R.X>S.X+T.X or R.Y<S.Y or R.Y>S.Y+T.Y then P:_close()end end)h.
tweenService:Create(P.main,D,{Size=UDim2.new(1,-20,0,P._openHeight)}):Play()h.tweenService:Create(P.preview,D,{Position=
P._previewOpenPos,Size=P._previewOpenSize}):Play()P:_applyPickerVisibility(true,true)P:_renderInvisible(true)end
function f._close(P)if not P._isOpen then return end P._isOpen=false if P._outsideClickConn then P.window:Disconnect(P.
_outsideClickConn)P._outsideClickConn=nil end if P._drag then P:_endDrag()end if P.hexInput:IsFocused()then P.hexInput:
ReleaseFocus()end if P.alphaInput:IsFocused()then P.alphaInput:ReleaseFocus()end P:_applyPickerVisibility(false,true)P:
_renderInvisible(true)h.tweenService:Create(P.preview,D,{Position=B,Size=C}):Play()h.tweenService:Create(P.main,D,{Size=
UDim2.new(1,-20,0,p)}):Play()task.delay(E.Time,function()if not P._isOpen then P:_setControlsVisible(false)end end)end
function f._applyPickerVisibility(P,Q,R)local S={[P.map]={BackgroundTransparency=if Q then 0 else 1},[P.satOverlay]={
BackgroundTransparency=if Q then 0 else 1},[P.valOverlay]={BackgroundTransparency=if Q then 0 else 1},[P.mapStroke]={
Transparency=if Q then 0.9 else 1},[P.satCursor]={BackgroundTransparency=if Q then 0 else 1},[P.satCursorStroke]={
Transparency=if Q then 0 else 1},[P.hueBar]={BackgroundTransparency=if Q then 0 else 1},[P.hueHandle]={
BackgroundTransparency=if Q then 0 else 1},[P.hueHandleStroke]={Transparency=if Q then 0 else 1},[P.alphaBar]={
BackgroundTransparency=if Q then 0 else 1},[P.alphaHandle]={BackgroundTransparency=if Q then 0 else 1},[P.
alphaHandleStroke]={Transparency=if Q then 0 else 1},[P.hexBox]={BackgroundTransparency=if Q then 0.9 else 1},[P.
hexBoxStroke]={Transparency=if Q then 0.85 else 1},[P.hexInput]={TextTransparency=if Q then 0.4 else 1},[P.alphaBox]={
BackgroundTransparency=if Q then 0.9 else 1},[P.alphaBoxStroke]={Transparency=if Q then 0.85 else 1},[P.alphaInput]={
TextTransparency=if Q then 0.4 else 1}}for T,U in S do if R then h.tweenService:Create(T,E,U):Play()else for V,W in U do
T[V]=W end end end end function f._setControlsVisible(P,Q)for R,S in{P.map,P.hueBar,P.alphaBar,P.hexBox,P.alphaBox}do S.
Visible=Q end end function f._applyLayout(P)local Q=P.main.AbsoluteSize.X local R=if Q>0 and Q<z then'narrow'else'wide'
if R==P._layoutMode then return end P._layoutMode=R local S=A[R]P._openHeight=S.height P._previewOpenPos=S.previewPos P.
_previewOpenSize=S.previewSize P.hexBox.Position=S.hexPos P.hexBox.Size=S.hexSize P.alphaBox.Position=S.alphaFieldPos P.
alphaBox.Size=S.alphaFieldSize if P._isOpen then h.tweenService:Create(P.main,D,{Size=UDim2.new(1,-20,0,P._openHeight)})
:Play()h.tweenService:Create(P.preview,D,{Position=P._previewOpenPos,Size=P._previewOpenSize}):Play()end end function f.
Set(P,Q,R)P.value=O(Q,P.value)P.hue,P.sat,P.val=P.value:ToHSV()P:_render(if P._isOpen then'animate'else'instant')if not
R then P:_fireCallback()P.window:_persist(P)end end function f.SetAlpha(P,Q,R)P.alpha=I(if type(Q)=='number'then Q else
P.alpha)P:_render(if P._isOpen then'animate'else'instant')if not R then P:_fireCallback()P.window:_persist(P)end end
function f._serialize(P)return P.value:ToHex()..string.format('%02x',math.clamp(math.round((P.alpha or 1)*255),0,255))
end function f._deserialize(P,Q)local R,S=(tostring(Q))if#R>=8 then S=(tonumber(R:sub(7,8),16)or 255)/255 R=R:sub(1,6)
end local T,U=pcall(Color3.fromHex,R)if not T then return end if S then P:SetAlpha(S,true)end P:Set(U)end function f.
_setShown(P,Q,R)local S=P.window if Q then S:_revealCommon(P,R)S:_reveal(P.preview,{BackgroundTransparency=1-P.alpha},R)
S:_reveal(P.previewShadow,{Transparency=1-0.4*P.alpha},R)else S:_hideCommon(P,R)S:_reveal(P.preview,{
BackgroundTransparency=1},R)S:_reveal(P.previewShadow,{Transparency=1},R)if P._isOpen then P:_close()end end end j(f)k(f
)return f end)()end,[7]=function()local b,c,d=a(7)local e return(function(...)local f={}f.__index=f f.__type='Console'
local g=c.Parent.Parent.utility local h,i,j,k,l,m,n,o,p,q,r=d(g.moveable),d(g.locale),120,48,24,17,12,12,1.25,200,Font.
fromEnum(Enum.Font.Code)function f.new(s,t)t=if typeof(t)=='table'then t else{}local u=setmetatable({tab=assert(s,
'Missing argument #1 (Tab expected)'),window=s.window,name=t.name or t.Name,description=t.description or t.Description,
height=math.max(tonumber(t.height or t.Height)or j,k),follow=t.follow or t.Follow or false,maxLines=math.max(tonumber(t.
maxLines or t.MaxLines)or q,1),lines={},lineLabels={},head=1,nextOrder=1,textDirty=true},f)u:_build()u:_setLines(t.text
or t.Text or'')if u.description then u.descriptor=d(c.Parent.descriptor).new(u.tab,{description=u.description})end
return u end function f.Get(s):string if s.textDirty then s.text=table.concat(s.lines,'\n')s.textDirty=false end return
s.text end function f._setLines(s,t)t=if type(t)=='string'then t else tostring(t)table.clear(s.lines)if t~=''then for u
in string.gmatch(t..'\n','([^\n]*)\n')do table.insert(s.lines,u)end end s:_trim()s:_flush()end function f._trim(s)local
t=#s.lines-s.maxLines if t<=0 then return end table.move(s.lines,t+1,#s.lines,1)for u=#s.lines,#s.lines-t+1,-1 do s.
lines[u]=nil end end function f._makeLabel(s)return s.window:Create('TextLabel',{Size=UDim2.new(1,0,0,0),AutomaticSize=
Enum.AutomaticSize.Y,BackgroundTransparency=1,BorderSizePixel=0,FontFace=r,TextSize=o,TextXAlignment=Enum.TextXAlignment
.Left,TextYAlignment=Enum.TextYAlignment.Top,TextWrapped=true,LineHeight=p,RichText=false,TextTransparency=s.
_textTransparency or 1,Parent=s.scroll},{TextColor3='ContentColor'})end local function s(t:string):string return if t==
''then' 'else t end function f._flush(t)t.textDirty=true for u,v in t.lines do local w=t.lineLabels[u]if not w then w=t:
_makeLabel()t.lineLabels[u]=w end w.LayoutOrder=u w.Text=s(v)w.Visible=true end for u=#t.lines+1,#t.lineLabels do t.
lineLabels[u].Visible=false end t.head=1 t.nextOrder=#t.lines+1 t:_follow()end function f._pushLine(t,u:string)t.
textDirty=true if#t.lines<t.maxLines then table.insert(t.lines,u)local v=#t.lines local w=t.lineLabels[v]if not w then w
=t:_makeLabel()t.lineLabels[v]=w end w.LayoutOrder=t.nextOrder w.Text=s(u)w.Visible=true t.nextOrder+=1 return end table
.move(t.lines,2,#t.lines,1)t.lines[#t.lines]=u local v=t.lineLabels[t.head]v.LayoutOrder=t.nextOrder v.Text=s(u)v.
Visible=true t.nextOrder+=1 t.head=(t.head%#t.lineLabels)+1 end function f._build(t)local u=if t.name then l else 0 t.
main=t.window:Create('Frame',{Size=UDim2.new(1,-20,0,t.height+u+m*2),BorderSizePixel=0,Name=t.name or'Console',
BackgroundColor3=Color3.fromRGB(255,255,255),BackgroundTransparency=1,Parent=t.tab.tabPage},{BackgroundTransparency=
'ElementTransparency'})t.stroke=t.window:StyleElementBody(t.main)if t.name then t.container=t.window:Create('Frame',{
Size=UDim2.new(1,-m*2,0,16),Position=UDim2.new(0,m,0,m),BackgroundTransparency=1,BorderSizePixel=0,Parent=t.main})t.
title=t.window:Create('TextLabel',{Text=i.t(t.name),Size=UDim2.fromScale(1,1),BorderSizePixel=0,BackgroundTransparency=1
,TextSize=16,TextXAlignment=Enum.TextXAlignment.Left,TextTransparency=1,Parent=t.container},{TextColor3='ContentColor',
FontFace='Font'})end t.panel=t.window:Create('Frame',{AnchorPoint=Vector2.new(0.5,1),Position=UDim2.new(0.5,0,1,-m),Size
=UDim2.new(1,-m*2,0,t.height),BorderSizePixel=0,ClipsDescendants=true,BackgroundTransparency=1,Parent=t.main},{
BackgroundColor3='StatBackground'})t.window:Create('UICorner',{Parent=t.panel},{CornerRadius='ElementCornerRadius'})t.
panelStroke=t.window:Create('UIStroke',{ApplyStrokeMode=Enum.ApplyStrokeMode.Border,Transparency=1,Parent=t.panel},{
Color='SurfaceStroke'})t.scroll=t.window:Create('ScrollingFrame',{Size=UDim2.new(1,-n*2,1,-n*2),Position=UDim2.
fromScale(0.5,0.5),AnchorPoint=Vector2.new(0.5,0.5),BackgroundTransparency=1,BorderSizePixel=0,AutomaticCanvasSize=Enum.
AutomaticSize.Y,CanvasSize=UDim2.new(0,0,0,0),ScrollBarThickness=0,ScrollingDirection=Enum.ScrollingDirection.Y,Parent=t
.panel})t.scrollLayout=t.window:Create('UIListLayout',{FillDirection=Enum.FillDirection.Vertical,HorizontalAlignment=
Enum.HorizontalAlignment.Left,VerticalAlignment=Enum.VerticalAlignment.Top,SortOrder=Enum.SortOrder.LayoutOrder,Parent=t
.scroll})t:_watchCanvas()end function f._pin(t)local u=t.scroll if not u or not u.Parent then return end u.
CanvasPosition=Vector2.new(0,u.AbsoluteCanvasSize.Y)end function f._follow(t)if not t.follow then return end t:_pin()
task.defer(function()t:_pin()end)end function f._watchCanvas(t)t.window:ConnectFor(t,t.scrollLayout:
GetPropertyChangedSignal'AbsoluteContentSize',function()if t.follow then t:_pin()end end)end function f.Set(t,u)t:
_setLines(u)end function f.Append(t,u)u=if type(u)=='string'then u else tostring(u)for v in string.gmatch(u..'\n',
'([^\n]*)\n')do t:_pushLine(v)end t:_follow()end function f.Clear(t)table.clear(t.lines)t:_flush()end function f.Copy(t)
:boolean local u=(getgenv and getgenv().setclipboard)or setclipboard if typeof(u)~='function'then return false end
return(pcall(u,t:Get()))end function f.SetHeight(t,u)t.height=math.max(tonumber(u)or j,k)local v=if t.name then l else 0
t.panel.Size=UDim2.new(1,-m*2,0,t.height)t.main.Size=UDim2.new(1,-20,0,t.height+v+m*2)end function f._setShown(t,u,v)
local w=t.window w:_reveal(t.main,{BackgroundTransparency=if u then w.theme.ElementTransparency or 0 else 1},v)w:
_reveal(t.stroke,{Transparency=if u then w.theme.ElementStrokeTransparency else 1},v)w:_reveal(t.panel,{
BackgroundTransparency=if u then 0 else 1},v)w:_reveal(t.panelStroke,{Transparency=if u then 0.9 else 1},v)t.
_textTransparency=if u then 0.15 else 1 for x,y in t.lineLabels do w:_reveal(y,{TextTransparency=t._textTransparency},v)
end if t.title then w:_reveal(t.title,{TextTransparency=if u then 0 else 1},v)end if t.descriptor then w:_reveal(t.
descriptor.titleLabel,{TextTransparency=if u then 0.7 else 1},v)end end function f.Remove(t)if t.descriptor then t.
descriptor:Remove()end t.main:Destroy()end h(f)return f end)()end,[8]=function()local b,c,d=a(8)local e return(function(
...)local f={}f.__index=f f.__type='Descriptor'local g=d(c.Parent.Parent.utility.locale)function f.new(h,i)i=if typeof(i
)=='table'then i else{}local j=setmetatable({tab=assert(h,'Missing argument #1 (Tab expected)'),window=h.window,
description=i.description or i.Description or''},f)j.main=j.window:Create('Frame',{AutomaticSize=Enum.AutomaticSize.Y,
BackgroundTransparency=1,Size=UDim2.new(1,-30,0,0),Parent=j.tab.tabPage})j.window:Create('UIListLayout',{SortOrder=Enum.
SortOrder.LayoutOrder,Parent=j.main})j.titleLabel=j.window:Create('TextLabel',{AutomaticSize=Enum.AutomaticSize.Y,
BackgroundTransparency=1,RichText=true,Size=UDim2.new(1,-90,0,0),Text=g.t(j.description),TextSize=12,TextWrapped=true,
TextXAlignment=Enum.TextXAlignment.Left,TextTransparency=1,Parent=j.main},{TextColor3='ContentColor',FontFace='Font'})j.
window:Create('Frame',{BackgroundTransparency=1,BorderSizePixel=0,LayoutOrder=1,Size=UDim2.fromOffset(0,15),Parent=j.
main})return j end return f end)()end,[9]=function()local b,c,d=a(9)local e return(function(...)local f={}f.__index=f f.
__type='Divider'local g,h,i,j,k,l,m,n,o=d(c.Parent.Parent.utility.moveable),d(c.Parent.Parent.utility.locale),1,12,10,14
,12,0.88,0.55 function f.new(p,q)q=if typeof(q)=='table'then q else{}local r,s=q.spacing or q.Spacing,q.text or q.Text
local t=setmetatable({tab=assert(p,'Missing argument #1 (Tab expected)'),window=p.window,text=if s~=nil then tostring(s)
else'',spacing=if type(r)=='number'then math.max(r,0)else j,line=q.line~=false and q.Line~=false},f)t.main=t.window:
Create('Frame',{Size=UDim2.new(1,-40,0,0),BorderSizePixel=0,Name='Divider',BackgroundTransparency=1,Parent=t.tab.tabPage
})t.window:Create('UIListLayout',{FillDirection=Enum.FillDirection.Horizontal,Padding=UDim.new(0,k),SortOrder=Enum.
SortOrder.LayoutOrder,VerticalAlignment=Enum.VerticalAlignment.Center,HorizontalAlignment=Enum.HorizontalAlignment.
Center,Parent=t.main})if t.line then t.left=t:_buildHalf(1)end if t.text~=''then t:_buildLabel()end t:_applyHeight()
return t end function f._buildHalf(p,q)local r=p.window:Create('Frame',{Size=UDim2.new(0,0,0,i),BorderSizePixel=0,
LayoutOrder=q,BackgroundTransparency=1,Parent=p.main},{BackgroundColor3='ContentColor'})p.window:Create('UIFlexItem',{
FlexMode=Enum.UIFlexMode.Fill,Parent=r})return r end function f._buildLabel(p)p.title=p.window:Create('TextLabel',{Text=
h.t(p.text),Size=UDim2.fromOffset(0,l),AutomaticSize=Enum.AutomaticSize.X,BorderSizePixel=0,BackgroundTransparency=1,
TextSize=m,TextXAlignment=Enum.TextXAlignment.Center,LayoutOrder=2,TextTransparency=1,Parent=p.main},{TextColor3=
'ContentColor',FontFace='Font'})if p.line then p.right=p:_buildHalf(3)end end function f._applyHeight(p)local q=if p.
text~=''then l elseif p.line then i else 0 p.main.Size=UDim2.new(1,-40,0,p.spacing*2+q)end function f.Set(p,q)p.text=if
q~=nil then tostring(q)else''if p.text~=''and not p.title then p:_buildLabel()if not p.window.hidden then p:_setShown(
true,true)end end if p.title then p.window:_bindLocale(p.title,'Text',p.text)local r=p.text~=''p.title.Visible=r if p.
right then p.right.Visible=r end end p:_applyHeight()end function f._setShown(p,q,r)local s,t=p.window,if q then n else
1 s:_reveal(p.left,{BackgroundTransparency=t},r)s:_reveal(p.right,{BackgroundTransparency=t},r)s:_reveal(p.title,{
TextTransparency=if q then o else 1},r)end g(f)return f end)()end,[10]=function()local b,c,d=a(10)local e return(
function(...)local f={}f.__index=f f.__type='Drag'local g=c.Parent.Parent.utility local h,i=d(g.variables),d(g.constants
)function f.new(j,k)k=if typeof(k)=='table'then k else{}local l=setmetatable({window=assert(j,
'Missing argument #1 (Window expected)')},f)l.drag=l.window:Create('Frame',{BackgroundTransparency=1,Size=UDim2.
fromOffset(150,20),AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0.5,0,0.5,l.window.size.Y.Offset/2+15),ZIndex=i.
zIndex.drag,Visible=false,Parent=l.window.screenGui})l.dragCosmetic=l.window:Create('Frame',{BackgroundColor3=Color3.
fromRGB(255,255,255),AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.3),ZIndex=i.zIndex.drag,
BackgroundTransparency=1,Size=UDim2.fromOffset(0,4),Parent=l.drag})l.window:Create('UICorner',{CornerRadius=UDim.new(0,
20),Parent=l.dragCosmetic})l.window:CreateGlow(l.dragCosmetic,Color3.fromRGB(255,255,255),10,0.5)l.dragInteract=l.window
:Create('TextButton',{BackgroundTransparency=1,Size=UDim2.fromScale(1,1),TextTransparency=1,ZIndex=i.zIndex.drag,Parent=
l.drag})local m,n,o,p=false,Vector2.zero,(l.window.screenGui)if o and o.IgnoreGuiInset then n=h.guiService:GetGuiInset()
end local function q()local r,s,t=h.userInputService and h.userInputService:GetMouseLocation()or Vector2.new(0,0),p or
Vector2.new(0,0),n or Vector2.new(0,0)return r+s+t end local function r()local s=q()local t,u=s.X,s.Y if l.window.
settings and l.window.settings.keepOnScreen then local v,w,x=l.window.main.AbsoluteSize,l.window.screenGui.AbsoluteSize,
8 local y,z=v.X/2,v.Y/2 t=math.clamp(t,y+x,math.max(y+x,w.X-y-x))u=math.clamp(u,z+x,math.max(z+x,w.Y-z-x))end local v,w=
UDim2.fromOffset(t,u),UDim2.fromOffset(t,u+(l.window.main.Size.Y.Offset/2+15))return v,w end l.window:Connect(l.drag.
MouseEnter,function()if not m and not l.window.hidden then h.tweenService:Create(l.dragCosmetic,TweenInfo.new(0.25,Enum.
EasingStyle.Back,Enum.EasingDirection.Out),{BackgroundTransparency=0.5,Size=UDim2.new(0,120,0,4)}):Play()end end)l.
window:Connect(l.drag.MouseLeave,function()if not m and not l.window.hidden then h.tweenService:Create(l.dragCosmetic,
TweenInfo.new(0.25,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{BackgroundTransparency=0.7,Size=UDim2.new(0,100,0,4)
}):Play()end end)local function s()if not m then return end m=false if not l.window:_interactive()then return end h.
tweenService:Create(l.dragCosmetic,TweenInfo.new(0.35,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Size=UDim2.new(0,
100,0,4),BackgroundTransparency=0.7}):Play()local t,u,v=TweenInfo.new(0.3,Enum.EasingStyle.Quint,Enum.EasingDirection.
Out),r()h.tweenService:Create(l.window.main,t,{Position=u}):Play()h.tweenService:Create(l.drag,t,{Position=v}):Play()end
l.window:Connect(l.dragInteract.InputBegan,function(t,u)if u then return end local v=t.UserInputType.Name if v==
'MouseButton1'or v=='Touch'then if not l.window:_interactive()then return end m=true if o and o.IgnoreGuiInset then n=h.
guiService:GetGuiInset()end p=l.window.main.AbsolutePosition+l.window.main.AbsoluteSize*l.window.main.AnchorPoint-h.
userInputService:GetMouseLocation()if not l.window.hidden then h.tweenService:Create(l.dragCosmetic,TweenInfo.new(0.35,
Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Size=UDim2.new(0,110,0,4),BackgroundTransparency=0}):Play()end end end)
l.window:Connect(h.userInputService.InputEnded,function(t)local u=t.UserInputType.Name if u=='MouseButton1'or u=='Touch'
then s()end end)l.window:Connect(h.userInputService.WindowFocusReleased,s)local t,u=1e-7,1e-60 l.window:Connect(h.
runService.RenderStepped,function(v)if not m then return end if not l.window:_interactive()then s()return end local w,x=
r()l.window.main.Position=l.window.main.Position:Lerp(w,1-t^v)l.drag.Position=l.drag.Position:Lerp(x,1-u^v)end)return l
end return f end)()end,[11]=function()local b,c,d=a(11)local e return(function(...)local f={}f.__index=f f.__type=
'Dropdown'local g=c.Parent.Parent.utility local h,i,j,k,l,m,n,o=d(g.variables),d(g.functions),d(g.image),d(g.constants),
d(g.locale),d(g.HapticEngine),d(g.windowSizing),d(g.lockable)local p,q,r,s,t,u,v,w,x,y,z,A,B,C,D=k.icons.chevron,k.icons
.check,k.icons.dot,k.icons.search,UDim.new(0,12),UDim.new(0,7),30,38,38,5,2,41,6,7,6 local E,F,G,H,I,J,K=C+D,4,22,
TweenInfo.new(0.2,Enum.EasingStyle.Quint,Enum.EasingDirection.Out),TweenInfo.new(0.25,Enum.EasingStyle.Quint,Enum.
EasingDirection.Out),0.4,TweenInfo.new(0.35,Enum.EasingStyle.Exponential,Enum.EasingDirection.Out)local function L(M)
local N,O={},{}for P,Q in M do if typeof(Q)=='string'and not N[Q]then N[Q]=true table.insert(O,Q)end end return O end
local function M(N,O)if N==nil then return{}end if typeof(N)=='string'then return{N}end if typeof(N)=='table'then local
P=L(N)if not O and#P>1 then return{P[1]}end return P end return{}end local function N(O,P)local Q={}for R,S in O do if
table.find(P,S)then table.insert(Q,S)end end return Q end local function O(P,Q)if#P~=#Q then return false end for R,S in
P do if not table.find(Q,S)then return false end end return true end function f.new(P,Q)Q=if typeof(Q)=='table'then Q
else{}local R,S=Q.options or Q.Options or{},Q.multiSelect or Q.MultiSelect or Q.MultipleOptions or false local T=
setmetatable({tab=assert(P,'Missing argument #1 (Tab expected)'),window=P.window,name=Q.name or Q.Name or'Dropdown',icon
=Q.icon or Q.Icon,description=Q.description or Q.Description,forgetState=Q.forgetState or Q.ForgetState or P.forgetState
,flag=Q.flag or Q.Flag or(not(Q.forgetState or Q.ForgetState or P.forgetState)and i.deriveFlagFromName(Q.name or Q.Name
or'Dropdown')or nil),callback=Q.callback or Q.Callback or function()end,options=L(R),multiSelect=S,placeholderText=l.
resolve(Q.placeholder or Q.Placeholder or'None'),value=M(Q.value or Q.Value or Q.currentOption or Q.CurrentOption,S),
_isOpen=false,_optionFrames={}},f)T._desiredValue=T.value T.value=N(T.value,T.options)T.window:_registerControl(T)T.main
=T.window:Create('Frame',{Size=UDim2.new(1,-20,0,41),BorderSizePixel=0,Name=T.name,BackgroundTransparency=1,Parent=T.tab
.tabPage})T.top=T.window:Create('Frame',{Size=UDim2.new(1,0,0,41),Position=UDim2.fromScale(0,0),BorderSizePixel=0,
BackgroundColor3=Color3.fromRGB(255,255,255),BackgroundTransparency=1,ZIndex=1,Parent=T.main},{BackgroundTransparency=
'ElementTransparency'})T.stroke=T.window:StyleElementBody(T.top)T.hoverOverlay=T.window:CreateHoverOverlay(T.top)T.
flashTarget=T.top T.container=T.window:Create('Frame',{BorderSizePixel=0,Parent=T.top,Size=UDim2.new(0,170,0,16),
Position=UDim2.new(0,20,0.5,0),AnchorPoint=Vector2.new(0,0.5),BackgroundTransparency=1,ZIndex=5})T.containerLayout=T.
window:Create('UIListLayout',{Padding=UDim.new(0,5),FillDirection=Enum.FillDirection.Horizontal,VerticalAlignment=Enum.
VerticalAlignment.Center,HorizontalAlignment=Enum.HorizontalAlignment.Left,Parent=T.container})if T.icon then T.
iconLabel=T.window:Create('ImageLabel',{Image=T.icon,Size=UDim2.fromOffset(16,16),BorderSizePixel=0,
BackgroundTransparency=1,ImageTransparency=1,ZIndex=5,Parent=T.container},{ImageColor3='ContentColor'})end T.title=T.
window:Create('TextLabel',{Text=l.t(T.name),Size=UDim2.fromOffset(150,16),BorderSizePixel=0,BackgroundTransparency=1,
TextSize=16,AutomaticSize=Enum.AutomaticSize.X,TextXAlignment=Enum.TextXAlignment.Left,TextWrapped=true,LayoutOrder=1,
TextTransparency=1,ZIndex=5,Parent=T.container},{TextColor3='ContentColor',FontFace='Font'})T.selectedLabel=T.window:
Create('TextLabel',{AnchorPoint=Vector2.new(1,0.5),Position=UDim2.new(1,-41,0.5,0),Size=UDim2.fromOffset(168,15),
BorderSizePixel=0,BackgroundTransparency=1,TextSize=15,TextXAlignment=Enum.TextXAlignment.Right,TextWrapped=true,
TextTransparency=1,ZIndex=5,Parent=T.top},{TextColor3='ContentColor',FontFace='Font'})T.chevron=T.window:Create(
'ImageLabel',{AnchorPoint=Vector2.new(1,0.5),Position=UDim2.new(1,-18,0.5,0),Size=UDim2.fromOffset(16,16),
BorderSizePixel=0,BackgroundTransparency=1,Image='rbxassetid://'..tostring(p),Rotation=180,ImageTransparency=1,ZIndex=5,
Parent=T.top},{ImageColor3='ContentColor'})T.interact=T.window:Create('TextButton',{BackgroundTransparency=1,Size=UDim2.
new(1,0,0,41),Position=UDim2.fromScale(0,0),BorderSizePixel=0,Text='',TextTransparency=1,ZIndex=10,AutoButtonColor=false
,Parent=T.main})T.panel=T.window:Create('Frame',{AnchorPoint=Vector2.new(1,1),Position=UDim2.new(1,0,1,0),Size=UDim2.
new(1,0,1,-(A+B)),BorderSizePixel=0,ClipsDescendants=true,BackgroundColor3=Color3.fromRGB(255,255,255),ZIndex=1,
BackgroundTransparency=1,Parent=T.main})T.panelStroke=T.window:StyleElementPanel(T.panel)T.window:Create('UIListLayout',
{Padding=UDim.new(0,5),FillDirection=Enum.FillDirection.Vertical,VerticalAlignment=Enum.VerticalAlignment.Top,
HorizontalAlignment=Enum.HorizontalAlignment.Center,SortOrder=Enum.SortOrder.LayoutOrder,Parent=T.panel})T.window:
Create('UIPadding',{PaddingTop=UDim.new(0,C),PaddingBottom=UDim.new(0,D),Parent=T.panel})T:_buildSearch()T:
_buildActions()T.list=T.window:Create('ScrollingFrame',{Active=true,Size=UDim2.new(1,0,0,0),BorderSizePixel=0,
BackgroundTransparency=1,ClipsDescendants=true,AutomaticCanvasSize=Enum.AutomaticSize.Y,CanvasSize=UDim2.new(),
ScrollBarImageColor3=Color3.fromRGB(240,240,240),ScrollBarThickness=3,ScrollBarImageTransparency=1,ScrollingDirection=
Enum.ScrollingDirection.Y,LayoutOrder=3,ZIndex=1,Parent=T.panel})T.window:Create('UIFlexItem',{FlexMode=Enum.UIFlexMode.
Fill,Parent=T.list})T.window:ConnectFor(T,T.list:GetPropertyChangedSignal'CanvasPosition',function()T:_syncScrollHint()
end)T.window:ConnectFor(T,T.list:GetPropertyChangedSignal'AbsoluteCanvasSize',function()T:_syncScrollHint()end)T.window:
ConnectFor(T,T.list:GetPropertyChangedSignal'AbsoluteWindowSize',function()T:_syncScrollHint()end)T.listLayout=T.window:
Create('UIListLayout',{Padding=UDim.new(0,5),SortOrder=Enum.SortOrder.LayoutOrder,HorizontalAlignment=Enum.
HorizontalAlignment.Center,Parent=T.list})T.window:Create('UIPadding',{PaddingTop=UDim.new(0,z),PaddingBottom=UDim.new(0
,z),Parent=T.list})T.emptyLabel=T.window:Create('TextLabel',{Name='Empty',Size=UDim2.new(1,-12,0,x),
BackgroundTransparency=1,Text=l.t'No matches',TextSize=14,TextTransparency=0.55,Visible=false,LayoutOrder=1,Parent=T.
list},{TextColor3='ContentColor',FontFace='Font'})local function U(V)return table.find(T.value,V)~=nil end
local function V(W,X)local Y=U(W.name)local Z,_,aa,ab=if T._isOpen then(Y and 0.9 or 0.95)else 1,if T._isOpen then(Y and
0 or 0.3)else 1,if T._isOpen then(Y and 0 or 0.7)else 1,if T._isOpen then(Y and 0.85 or 0.93)else 1 j.assign(W.checkIcon
,'Image',if Y then q else r)if X then local ac=TweenInfo.new(0.3,Enum.EasingStyle.Exponential,Enum.EasingDirection.Out)h
.tweenService:Create(W.frame,ac,{BackgroundTransparency=Z}):Play()h.tweenService:Create(W.title,ac,{TextTransparency=_})
:Play()h.tweenService:Create(W.checkIcon,ac,{ImageTransparency=aa}):Play()h.tweenService:Create(W.stroke,ac,{
Transparency=ab}):Play()else W.frame.BackgroundTransparency=Z W.title.TextTransparency=_ W.checkIcon.ImageTransparency=
aa W.stroke.Transparency=ab end end local function aa()if T.multiSelect then local ab=#T.value if ab==0 then T.
selectedLabel.Text=T.placeholderText elseif ab==1 then T.selectedLabel.Text=T.value[1]else T.selectedLabel.Text=l.
resolve'Various'end else T.selectedLabel.Text=T.value[1]or T.placeholderText end end T._renderOptionState=V T.
_updateSelectedLabel=aa local function ab(ac)local W=T.window:Create('Frame',{Size=UDim2.new(1,-12,0,x),BorderSizePixel=
0,LayoutOrder=#T._optionFrames+1,BackgroundTransparency=1,Parent=T.list},{BackgroundColor3='DropdownHighlight'})local X,
Y,Z,_=T.window:Create('UICorner',{CornerRadius=u,Parent=W}),T.window:Create('UIStroke',{Color=Color3.fromRGB(255,255,255
),Transparency=1,Parent=W}),T.window:Create('TextButton',{BackgroundTransparency=1,Size=UDim2.fromScale(1,1),Text='',
TextTransparency=1,ZIndex=50,Parent=W}),T.window:Create('Frame',{AnchorPoint=Vector2.new(0,0.5),Position=UDim2.new(0,14,
0.5,0),Size=UDim2.fromOffset(170,16),BorderSizePixel=0,BackgroundTransparency=1,ZIndex=5,Parent=W})T.window:Create(
'UIListLayout',{Padding=UDim.new(0,5),FillDirection=Enum.FillDirection.Horizontal,VerticalAlignment=Enum.
VerticalAlignment.Center,SortOrder=Enum.SortOrder.LayoutOrder,Parent=_})local ad,ae=T.window:Create('ImageLabel',{Image=
'rbxassetid://'..tostring(q),Size=UDim2.fromOffset(16,16),BorderSizePixel=0,BackgroundTransparency=1,ImageTransparency=1
,ZIndex=5,Parent=_},{ImageColor3='ContentColor'}),T.window:Create('TextLabel',{Text=ac,Size=UDim2.fromOffset(170,16),
BorderSizePixel=0,BackgroundTransparency=1,TextSize=16,TextXAlignment=Enum.TextXAlignment.Left,TextWrapped=true,
LayoutOrder=1,TextTransparency=1,ZIndex=5,Parent=_},{TextColor3='ContentColor',FontFace='Font'})local af={name=ac,frame=
W,interact=Z,title=ae,checkIcon=ad,container=_,stroke=Y,corner=X,connections={}}table.insert(af.connections,T.window:
ConnectFor(T,W.MouseEnter,function()if not T._isOpen or not T.window:_interactive()then return end if U(af.name)then
return end h.tweenService:Create(W,TweenInfo.new(0.2,Enum.EasingStyle.Quint,Enum.EasingDirection.Out),{
BackgroundTransparency=0.9}):Play()h.tweenService:Create(ae,TweenInfo.new(0.2,Enum.EasingStyle.Quint,Enum.
EasingDirection.Out),{TextTransparency=0.15}):Play()end))table.insert(af.connections,T.window:ConnectFor(T,W.MouseLeave,
function()if not T._isOpen then return end if U(af.name)then return end h.tweenService:Create(W,TweenInfo.new(0.2,Enum.
EasingStyle.Quint,Enum.EasingDirection.Out),{BackgroundTransparency=0.95}):Play()h.tweenService:Create(ae,TweenInfo.new(
0.2,Enum.EasingStyle.Quint,Enum.EasingDirection.Out),{TextTransparency=0.3}):Play()end))table.insert(af.connections,T.
window:ConnectFor(T,Z.MouseButton1Click,function()if not T._isOpen then return end m.click()local ag=U(af.name)if not T.
multiSelect then if ag then T:_close()return end table.clear(T.value)table.insert(T.value,af.name)else if ag then local
ah=table.find(T.value,af.name)if ah then table.remove(T.value,ah)end else table.insert(T.value,af.name)end end T.
_desiredValue=table.clone(T.value)for ah,ai in T._optionFrames do V(ai,true)end aa()local ah=table.find(T.options,ac)T.
window:_siaUsed(T,'pick',if ah and#T.options>1 then(ah-1)/(#T.options-1)else 0)T.window:_runGuarded(T,T.callback,T:
_callbackValue())T.window:_persist(T)if not T.multiSelect then task.wait(0.1)T:_close()end end))return af end T.
_buildOption=ab for ac,ad in T.options do local ae=ab(ad)table.insert(T._optionFrames,ae)end aa()T:_updateCorners()T.
window:ConnectFor(T,T.interact.MouseButton1Click,function()m.click()if T._isOpen then T:_close()else T:_open()end end)T.
window:ConnectFor(T,T.main.MouseEnter,function()if T._isOpen or not T.window:_interactive()then return end h.
tweenService:Create(T.title,I,{TextColor3=T.window.theme.ElementTextHoverColor}):Play()h.tweenService:Create(T.
hoverOverlay,I,{BackgroundTransparency=0.97}):Play()h.tweenService:Create(T.stroke,I,{Transparency=T.window.theme.
ElementStrokeHoverTransparency,Color=T.window.theme.ElementStrokeHover}):Play()end)T.window:ConnectFor(T,T.main.
MouseLeave,function()h.tweenService:Create(T.title,I,{TextColor3=T.window.theme.ContentColor}):Play()h.tweenService:
Create(T.hoverOverlay,I,{BackgroundTransparency=1}):Play()h.tweenService:Create(T.stroke,I,{Transparency=T.window.theme.
ElementStrokeTransparency,Color=T.window.theme.ElementStroke}):Play()end)if T.description then T.descriptor=d(c.Parent.
descriptor).new(T.tab,{description=T.description})end return T end function f._callbackValue(aa)if aa.multiSelect then
return table.clone(aa.value)end return aa.value[1]end function f._buildSearch(aa)aa._searchOpen=false aa.searchbar=aa.
window:Create('Frame',{Name='Search',Size=UDim2.new(1,-12,0,v),BorderSizePixel=0,BackgroundColor3=Color3.fromRGB(255,255
,255),BackgroundTransparency=1,LayoutOrder=1,ClipsDescendants=false,ZIndex=1,Parent=aa.panel})aa.window:Create(
'UICorner',{CornerRadius=UDim.new(0,12),Parent=aa.searchbar})aa.searchStroke=aa.window:Create('UIStroke',{Color=Color3.
fromRGB(255,255,255),Transparency=1,Parent=aa.searchbar})aa.searchShadow=aa.window:CreateGlow(aa.searchbar,Color3.
fromRGB(255,255,255),20,1)aa.searchToggle=aa.window:Create('TextButton',{BackgroundTransparency=1,Size=UDim2.fromScale(1
,1),Text='',TextTransparency=1,ZIndex=51,Parent=aa.searchbar})aa.searchInput=aa.window:Create('TextBox',{Text='',
PlaceholderText=l.t'Search...',Size=UDim2.new(1,-58,0,16),Position=UDim2.new(0,44,0.5,0),AnchorPoint=Vector2.new(0,0.5),
BackgroundTransparency=1,TextSize=16,TextXAlignment=Enum.TextXAlignment.Left,ClearTextOnFocus=false,TextEditable=false,
Interactable=false,ZIndex=52,TextTransparency=1,Parent=aa.searchbar},{TextColor3='ContentColor',FontFace='Font',
PlaceholderColor3='PlaceholderColor'})aa.searchIcon=aa.window:Create('ImageButton',{Image='rbxassetid://'..tostring(s),
Size=UDim2.fromOffset(20,20),Position=UDim2.new(0,24,0.5,0),AnchorPoint=Vector2.new(0.5,0.5),BackgroundTransparency=1,
ScaleType=Enum.ScaleType.Fit,AutoButtonColor=false,ZIndex=53,ImageTransparency=1,Parent=aa.searchbar},{ImageColor3=
'ContentColor'})aa.window:ConnectFor(aa,aa.searchToggle.MouseButton1Click,function()if not aa._searchOpen then aa:
_expandSearch()end end)aa.window:ConnectFor(aa,aa.searchIcon.MouseButton1Click,function()if aa._searchOpen then aa:
_collapseSearch()else aa:_expandSearch()end end)aa.window:ConnectFor(aa,aa.searchInput:GetPropertyChangedSignal'Text',
function()aa:_applyFilter(aa.searchInput.Text)end)aa.window:ConnectFor(aa,aa.searchInput.FocusLost,function()if aa.
searchInput.Text==''then aa:_collapseSearch()end end)end function f._expandSearch(aa)if aa._searchOpen then return end
aa._searchOpen=true aa.searchInput.TextEditable=true aa.searchInput.Interactable=true h.tweenService:Create(aa.searchbar
,K,{Size=UDim2.new(1,-12,0,w),BackgroundTransparency=0.92}):Play()h.tweenService:Create(aa.searchStroke,K,{Transparency=
0.86}):Play()h.tweenService:Create(aa.searchShadow,K,{Transparency=0.92}):Play()h.tweenService:Create(aa.searchInput,K,{
TextTransparency=0.3}):Play()aa:_resizeToOptions()aa.searchInput:CaptureFocus()end function f._collapseSearch(aa)if not
aa._searchOpen then return end aa._searchOpen=false aa.searchInput.TextEditable=false aa.searchInput.Interactable=false
aa.searchInput:ReleaseFocus()aa.searchInput.Text=''h.tweenService:Create(aa.searchbar,K,{Size=UDim2.new(1,-12,0,v),
BackgroundTransparency=1}):Play()h.tweenService:Create(aa.searchStroke,K,{Transparency=1}):Play()h.tweenService:Create(
aa.searchShadow,K,{Transparency=1}):Play()h.tweenService:Create(aa.searchInput,K,{TextTransparency=1}):Play()aa:
_resizeToOptions()end function f._applyFilter(aa,ab)ab=string.lower(ab or'')local ac=0 for ad,ae in aa._optionFrames do
local af=ab==''or string.find(string.lower(ae.name),ab,1,true)~=nil ae.frame.Visible=af if af then ac+=1 end end aa.
emptyLabel.Visible=ac==0 and ab~=''aa:_updateCorners()aa:_resizeToOptions()aa:_syncScrollHint()end function f.
_syncScrollHint(aa)local ab,ac,ad=aa.list.AbsoluteCanvasSize,aa.list.AbsoluteWindowSize,aa.list.CanvasPosition if not ab
or not ac or not ad then return end local ae=aa._isOpen and ac.Y>0 and ab.Y-(ad.Y+ac.Y)>1 h.tweenService:Create(aa.list,
H,{ScrollBarImageTransparency=if ae then J else 1}):Play()end function f._visibleOptions(aa):{string}local ab={}for ac,
ad in aa._optionFrames do if ad.frame.Visible then table.insert(ab,ad.name)end end return ab end function f.
_buildActions(aa)if not aa.multiSelect then return end aa.actions=aa.window:Create('Frame',{Name='Actions',Size=UDim2.
new(1,-12,0,G),BackgroundTransparency=1,LayoutOrder=2,Parent=aa.panel})aa.window:Create('UIListLayout',{Padding=UDim.
new(0,12),FillDirection=Enum.FillDirection.Horizontal,VerticalAlignment=Enum.VerticalAlignment.Center,SortOrder=Enum.
SortOrder.LayoutOrder,Parent=aa.actions})local function ab(ac:string,ad:number,ae:()->())local af=aa.window:Create(
'TextButton',{AutomaticSize=Enum.AutomaticSize.X,Size=UDim2.fromOffset(0,G),BackgroundTransparency=1,Text=l.t(ac),
TextSize=13,TextTransparency=0.45,LayoutOrder=ad,Parent=aa.actions},{TextColor3='ContentColor',FontFace='Font'})aa.
window:ConnectFor(aa,af.MouseEnter,function()h.tweenService:Create(af,H,{TextTransparency=0.15}):Play()end)aa.window:
ConnectFor(aa,af.MouseLeave,function()h.tweenService:Create(af,H,{TextTransparency=0.45}):Play()end)aa.window:
ConnectFor(aa,af.MouseButton1Click,function()ae()aa:_afterBulkChange()end)return af end ab('Select all',1,function()
local ac=aa:_visibleOptions()for ad,ae in ac do if not table.find(aa.value,ae)then table.insert(aa.value,ae)end end end)
ab('Clear',2,function()local ac=aa:_visibleOptions()for ad=#aa.value,1,-1 do if table.find(ac,aa.value[ad])then table.
remove(aa.value,ad)end end end)end function f._afterBulkChange(aa)aa._desiredValue=table.clone(aa.value)for ab,ac in aa.
_optionFrames do aa._renderOptionState(ac,true)end aa:_updateSelectedLabel()aa:_updateCorners()aa.window:_runGuarded(aa,
aa.callback,aa:_callbackValue())aa.window:_persist(aa)m.click()end function f._resizeToOptions(aa)if not aa._isOpen then
return end h.tweenService:Create(aa.main,K,{Size=UDim2.new(1,-20,0,aa:_openHeight())}):Play()end function f.
_updateCorners(aa)local ab={}for ac,ad in aa._optionFrames do if ad.frame.Visible then table.insert(ab,ad)end end for ac
,ad in ab do local ae,af=if ac==1 then t else u,if ac==#ab then t else u ad.corner.TopLeftRadius=ae ad.corner.
TopRightRadius=ae ad.corner.BottomLeftRadius=af ad.corner.BottomRightRadius=af end end local function aa(ab:number):
number return ab*x+math.max(0,ab-1)*y+z*2 end local function ab(ac:number):number return math.max(math.floor((ac-z*2+y)/
(x+y)),1)end function f._pageHeight(ac):number local ad=ac.window.size return n.pageHeight(ad and ad.Y.Offset,ac.window.
layout.mode)end function f._openHeight(ac)local ad=0 for ae,af in ac._optionFrames do if af.frame.Visible then ad+=1 end
end local ae=if ac._searchOpen then w else v local af,ag=A+B+E+ae+y+(if ac.actions then G+y else 0),ac:_pageHeight()
local ah=math.min(math.max(ad,1),F,ab(ag-af))return math.min(af+aa(ah),ag)end function f._open(ac)if ac._isOpen then
return end ac._isOpen=true if ac._outsideClickConn then ac.window:Disconnect(ac._outsideClickConn)end ac.
_outsideClickConn=ac.window:Connect(h.userInputService.InputBegan,function(ad)if ad.UserInputType~=Enum.UserInputType.
MouseButton1 and ad.UserInputType~=Enum.UserInputType.Touch then return end local ae,af,ag=ad.Position,ac.main.
AbsolutePosition,ac.main.AbsoluteSize if ae.X<af.X or ae.X>af.X+ag.X or ae.Y<af.Y or ae.Y>af.Y+ag.Y then ac:_close()end
end)h.tweenService:Create(ac.main,TweenInfo.new(0.5,Enum.EasingStyle.Exponential,Enum.EasingDirection.Out),{Size=UDim2.
new(1,-20,0,ac:_openHeight())}):Play()h.tweenService:Create(ac.chevron,TweenInfo.new(0.7,Enum.EasingStyle.Exponential,
Enum.EasingDirection.Out),{Rotation=0}):Play()h.tweenService:Create(ac.panel,TweenInfo.new(0.4,Enum.EasingStyle.Quint,
Enum.EasingDirection.Out),{BackgroundTransparency=ac.window.theme.ElementTransparency or 0}):Play()h.tweenService:
Create(ac.panelStroke,TweenInfo.new(0.4,Enum.EasingStyle.Quint,Enum.EasingDirection.Out),{Transparency=ac.window.theme.
ElementStrokeTransparency}):Play()h.tweenService:Create(ac.searchIcon,TweenInfo.new(0.4,Enum.EasingStyle.Quint,Enum.
EasingDirection.Out),{ImageTransparency=0.5}):Play()for ad,ae in ac._optionFrames do ac._renderOptionState(ae,true)end
ac:_syncScrollHint()ac:_bringIntoView()end function f._bringIntoView(ac)local ad=ac.tab and ac.tab.tabPage if not ad
then return end local ae,af,ag,ah=ad.AbsoluteWindowSize,ad.CanvasPosition,ad.AbsolutePosition,ac.main.AbsolutePosition
if not ae or not af or not ag or not ah or ae.Y<=0 then return end local ai=ah.Y-ag.Y+af.Y local P=ai+ac:_openHeight()
local Q=P-(af.Y+ae.Y)if Q<=0 then return end local R=math.min(af.Y+Q+8,ai)h.tweenService:Create(ad,TweenInfo.new(0.4,
Enum.EasingStyle.Quint,Enum.EasingDirection.Out),{CanvasPosition=Vector2.new(af.X,R)}):Play()end function f._close(ac)if
not ac._isOpen then return end ac._isOpen=false if ac._outsideClickConn then ac.window:Disconnect(ac._outsideClickConn)
ac._outsideClickConn=nil end ac:_collapseSearch()ac:_syncScrollHint()h.tweenService:Create(ac.chevron,TweenInfo.new(0.7,
Enum.EasingStyle.Exponential,Enum.EasingDirection.Out),{Rotation=180}):Play()h.tweenService:Create(ac.panel,TweenInfo.
new(0.4,Enum.EasingStyle.Quint,Enum.EasingDirection.Out),{BackgroundTransparency=1}):Play()h.tweenService:Create(ac.
panelStroke,TweenInfo.new(0.4,Enum.EasingStyle.Quint,Enum.EasingDirection.Out),{Transparency=1}):Play()h.tweenService:
Create(ac.searchIcon,TweenInfo.new(0.4,Enum.EasingStyle.Quint,Enum.EasingDirection.Out),{ImageTransparency=1}):Play()for
ad,ae in ac._optionFrames do ac._renderOptionState(ae,true)end h.tweenService:Create(ac.main,TweenInfo.new(0.5,Enum.
EasingStyle.Exponential,Enum.EasingDirection.Out),{Size=UDim2.new(1,-20,0,41)}):Play()end function f._destroyOption(ac,
ad)if ad.connections then for ae,af in ad.connections do local ag=table.find(ac.connections,af)if ag then table.remove(
ac.connections,ag)end ac.window:Disconnect(af)end ad.connections=nil end ac.window:DestroySubtree(ad.frame)end function
f._deriveSelection(ac)local ad=ac.value ac.value=N(ac._desiredValue or ac.value,ac.options)return not O(ac.value,ad)end
function f._reindexOptions(ac)for ad,ae in ac._optionFrames do ae.frame.LayoutOrder=ad end end function f._rebindOption(
ac,ad,ae,af)ad.name=ae ad.title.Text=ae ad.frame.LayoutOrder=af end function f._destroyOptionsFrom(ac,ad)local ae,af={},
{}for ag=#ac._optionFrames,ad,-1 do local ah=ac._optionFrames[ag]table.insert(ae,ah.frame)if ah.connections then table.
move(ah.connections,1,#ah.connections,#af+1,af)ah.connections=nil end ac._optionFrames[ag]=nil end ac.window:
DisconnectMany(ac,af)ac.window:DestroySubtrees(ae)end function f.Refresh(ac,ad)ac.options=L(ad or{})local ae,af,ag=ac:
_deriveSelection(),#ac._optionFrames,#ac.options for ah=1,math.min(af,ag)do ac:_rebindOption(ac._optionFrames[ah],ac.
options[ah],ah)end for ah=af+1,ag do local ai=ac._buildOption(ac.options[ah])ai.frame.LayoutOrder=ah table.insert(ac.
_optionFrames,ai)end if ag<af then ac:_destroyOptionsFrom(ag+1)end for ah,ai in ac._optionFrames do ac.
_renderOptionState(ai,false)end ac._updateSelectedLabel()ac:_applyFilter(if ac._searchOpen then ac.searchInput.Text else
'')if ae then ac.window:_runGuarded(ac,ac.callback,ac:_callbackValue())ac.window:_persist(ac)end end function f.Add(ac,
ad)if typeof(ad)~='string'or ad==''then return end if table.find(ac.options,ad)then return end table.insert(ac.options,
ad)local ae=ac._buildOption(ad)table.insert(ac._optionFrames,ae)local af=ac:_deriveSelection()if ac._isOpen then ac.
_renderOptionState(ae,true)end ac:_applyFilter(if ac._searchOpen then ac.searchInput.Text else'')if af then ac.
_updateSelectedLabel()ac.window:_runGuarded(ac,ac.callback,ac:_callbackValue())ac.window:_persist(ac)end end function f.
Remove(ac,ad)local ae=table.find(ac.options,ad)if not ae then return end table.remove(ac.options,ae)for af,ag in ac.
_optionFrames do if ag.name==ad then ac:_destroyOption(ag)table.remove(ac._optionFrames,af)ac:_reindexOptions()break end
end if ac._desiredValue then local af=table.find(ac._desiredValue,ad)if af then table.remove(ac._desiredValue,af)end end
local af=table.find(ac.value,ad)if af then table.remove(ac.value,af)ac._updateSelectedLabel()ac.window:_runGuarded(ac,ac
.callback,ac:_callbackValue())ac.window:_persist(ac)end ac:_applyFilter(if ac._searchOpen then ac.searchInput.Text else
'')end function f.Set(ac,ad,ae)local af=M(ad,ac.multiSelect)ac._desiredValue=af ac.value=N(af,ac.options)for ag,ah in ac
._optionFrames do ac._renderOptionState(ah,true)end ac._updateSelectedLabel()if not ae then ac.window:_runGuarded(ac,ac.
callback,ac:_callbackValue())ac.window:_persist(ac)end end function f._setShown(ac,ad,ae)local af=ac.window af:_reveal(
ac.stroke,{Transparency=if ad then af.theme.ElementStrokeTransparency else 1},ae)af:_reveal(ac.title,{TextTransparency=
if ad then 0 else 1},ae)af:_reveal(ac.top,{BackgroundTransparency=if ad then(af.theme.ElementTransparency or 0)else 1},
ae)if ac.iconLabel then af:_reveal(ac.iconLabel,{ImageTransparency=if ad then 0 else 1},ae)end if ac.descriptor then af:
_reveal(ac.descriptor.titleLabel,{TextTransparency=if ad then 0.7 else 1},ae)end af:_reveal(ac.selectedLabel,{
TextTransparency=if ad then 0.5 else 1},ae)af:_reveal(ac.chevron,{ImageTransparency=if ad then 0.5 else 1},ae)if not ad
and ac._isOpen then ac:_close()end end function f.MoveTo(ac,ad)ac.tab:_moveElement(ac,ad)end function f.MoveToTop(ac)ac.
tab:_moveElement(ac,1)end function f.MoveToBottom(ac)ac.tab:_moveElement(ac,#ac.tab.elements)end function f.MoveUp(ac)
local ad=table.find(ac.tab.elements,ac)if ad then ac.tab:_moveElement(ac,ad-1)end end function f.MoveDown(ac)local ad=
table.find(ac.tab.elements,ac)if ad then ac.tab:_moveElement(ac,ad+1)end end o(f)return f end)()end,[12]=function()local
aa,ab,ac=a(12)local ad return(function(...)local ae={}ae.__index=ae ae.__type='Group'local af,ag,ah,ai,b=ac(ab.Parent.
Parent.utility.moveable),ac(ab.Parent.Parent.utility.log),ac(ab.Parent.Parent.utility.ordering),8,{button=true,toggle=
true,stat=true,slider=true}function ae.new(c,d)d=if typeof(d)=='table'then d else{}local e=string.lower(d.direction or d
.Direction or'row')local f=e=='column'or e=='vertical'local g=not f local h=if g then Enum.FillDirection.Horizontal else
Enum.FillDirection.Vertical local i,j=setmetatable({tab=assert(c,'Missing argument #1 (Tab expected)'),window=c.window,
direction=h,compact=g,forgetState=c.forgetState,elements={}},ae),c.direction==Enum.FillDirection.Horizontal i.main=i.
window:Create('Frame',{Name='Group',BackgroundTransparency=1,BorderSizePixel=0,AutomaticSize=Enum.AutomaticSize.Y,Size=
if g then UDim2.new(1,-20,0,0)else UDim2.new(1,0,0,0),Parent=i.tab.tabPage})if j then i.main.Size=UDim2.new(0,0,0,0)i.
window:Create('UIFlexItem',{FlexMode=Enum.UIFlexMode.Fill,Parent=i.main})end i.tabPage=i.main i.layout=i.window:Create(
'UIListLayout',{FillDirection=h,SortOrder=Enum.SortOrder.LayoutOrder,Padding=UDim.new(0,ai),VerticalAlignment=if g then
Enum.VerticalAlignment.Center else Enum.VerticalAlignment.Top,HorizontalAlignment=if g then Enum.HorizontalAlignment.
Left else Enum.HorizontalAlignment.Center,Parent=i.main})return i end function ae._add(c,d,e)if c.compact and not b[d]
then ag.warn(`Rayfield: a row only holds compact elements (button/toggle/stat/slider), ignoring '{d}'. Use a column for it.`
)return nil end local f=ac(ab.Parent[d]).new(c,e)table.insert(c.elements,f)ah(f,#c.elements*10)c.window:_restoreLate(f)
if c.compact then c:_wrapChild(f)end c:_reflowRow()if not c.window.hidden then f:_setShown(true,true)end return f end
function ae._reflowRow(c)if c.direction~=Enum.FillDirection.Horizontal then return end local d=#c.elements>0 for e,f in
c.elements do if f.__type~='Group'then d=false break end end c.layout.Padding=if d then UDim.new(0,-10)else UDim.new(0,
ai)end function ae._wrapChild(c,d)c.layout.Wraps=true c.layout.HorizontalFlex=Enum.UIFlexAlignment.Fill d._widthManaged=
true local e=if d._minWidth then d:_minWidth()else 0 if e>0 then d.main.AutomaticSize=Enum.AutomaticSize.None d.main.
Size=UDim2.new(0,e,d.main.Size.Y.Scale,d.main.Size.Y.Offset)end end function ae.CreateButton(c,d)return c:_add('button',
d)end function ae.CreateToggle(c,d)return c:_add('toggle',d)end function ae.CreateSwitch(c,d)return c:_add('toggle',d)
end function ae.CreateStat(c,d)return c:_add('stat',d)end function ae.CreateSlider(c,d)return c:_add('slider',d)end
function ae.CreateDropdown(c,d)return c:_add('dropdown',d)end function ae.CreateSection(c,d)return c:_add('section',d)
end function ae.CreateText(c,d)return c:_add('text',d)end function ae.CreateDivider(c,d)return c:_add('divider',d)end
function ae._addGroup(c,d)d=if typeof(d)=='table'then table.clone(d)else{}if c.direction==Enum.FillDirection.Horizontal
then c.layout.VerticalAlignment=Enum.VerticalAlignment.Top if c.tab.direction~=Enum.FillDirection.Horizontal then c.main
.Size=UDim2.new(1,0,0,0)end end local e=ae.new(c,d)table.insert(c.elements,e)e.main.LayoutOrder=#c.elements*10 c:
_reflowRow()return e end function ae.CreateGroup(c,d)return c:_addGroup(d)end function ae._moveElement(c,d,e)local f=
table.find(c.elements,d)if not f then return end table.remove(c.elements,f)e=math.clamp(e,1,#c.elements+1)table.insert(c
.elements,e,d)for g,h in c.elements do ah(h,g*10)end end function ae._setShown(c,d,e)for f,g in c.elements do g:
_setShown(d,e)end end function ae._refreshTheme(c)for d,e in c.elements do if e._refreshTheme then e:_refreshTheme()end
end end af(ae)return ae end)()end,[13]=function()local aa,ab,ac=a(13)local ad return(function(...)local ae={}ae.__index=
ae ae.__type='Input'local af=ab.Parent.Parent.utility local ag,ah,ai,b,c,d,e=ac(af.variables),ac(af.functions),ac(af.
moveable),ac(af.lockable),ac(af.locale),ac(af.constants),ac(af.HapticEngine)local f,g=d.pillResizeInfo,TweenInfo.new(
0.15,Enum.EasingStyle.Quint,Enum.EasingDirection.Out)local function h(i)local j,k=i:match'^([%d%.%-]+)%^([%d%.%-]+)$'if
j and k then local l,m=tonumber(j),tonumber(k)if l and m then return l^m end end return tonumber(i)end function ae.new(i
,j)j=if typeof(j)=='table'then j else{}local k=setmetatable({tab=assert(i,'Missing argument #1 (Tab expected)'),window=i
.window,name=j.name or j.Name or'Input',icon=j.icon or j.Icon,description=j.description or j.Description,forgetState=j.
forgetState or j.ForgetState or i.forgetState,placeholder=j.placeholder or j.Placeholder or'',numeric=j.numeric or j.
Numeric or false,clearOnFocus=j.clearOnFocus or j.ClearOnFocus or false,callback=j.callback or j.Callback or function()
end},ae)k.value=tostring(j.value or j.Value or j.currentValue or j.CurrentValue or'')k.flag=j.flag or j.Flag or(not k.
forgetState and ah.deriveFlagFromName(k.name)or nil)k.window:_registerControl(k)k.main=k.window:Create('Frame',{Size=
UDim2.new(1,-20,0,41),BorderSizePixel=0,Name=k.name,BackgroundColor3=Color3.fromRGB(255,255,255),BackgroundTransparency=
1,Parent=k.tab.tabPage},{BackgroundTransparency='ElementTransparency'})k.stroke=k.window:StyleElementBody(k.main)k.
hoverOverlay=k.window:CreateHoverOverlay(k.main)k.container=k.window:Create('Frame',{Size=UDim2.new(0,170,0,16),Position
=UDim2.new(0,20,0.5,0),AnchorPoint=Vector2.new(0,0.5),BackgroundTransparency=1,BorderSizePixel=0,ZIndex=5,Parent=k.main}
)k.window:Create('UIListLayout',{Padding=UDim.new(0,5),FillDirection=Enum.FillDirection.Horizontal,VerticalAlignment=
Enum.VerticalAlignment.Center,Parent=k.container})if k.icon then k.iconLabel=k.window:Create('ImageLabel',{Image=k.icon,
Size=UDim2.fromOffset(16,16),BorderSizePixel=0,BackgroundTransparency=1,ZIndex=5,ImageTransparency=1,Parent=k.container}
,{ImageColor3='ContentColor'})end k.title=k.window:Create('TextLabel',{Text=c.t(k.name),Size=UDim2.fromOffset(150,16),
AutomaticSize=Enum.AutomaticSize.X,BorderSizePixel=0,BackgroundTransparency=1,TextSize=16,TextXAlignment=Enum.
TextXAlignment.Left,LayoutOrder=1,ZIndex=5,TextTransparency=1,Parent=k.container},{TextColor3='ContentColor',FontFace=
'Font'})k.box=k.window:Create('Frame',{AnchorPoint=Vector2.new(1,0.5),Position=UDim2.new(1,-7,0,20),Size=UDim2.
fromOffset(85,30),BorderSizePixel=0,BackgroundTransparency=1,Parent=k.main},{BackgroundColor3='FieldBackground'})k.
window:Create('UICorner',{CornerRadius=UDim.new(1,0),Parent=k.box})k.boxStroke=k.window:Create('UIStroke',{Transparency=
1,Parent=k.box},{Color='SurfaceStroke'})k.glow=k.window:CreateGlow(k.box,'FieldGlow',20,1)k._glowIdle=1 k.input=k.window
:Create('TextBox',{Text=k.value,PlaceholderText=c.t(k.placeholder),Size=UDim2.new(1,-15,0,15),Position=UDim2.new(0.5,0,
0.5,0),AnchorPoint=Vector2.new(0.5,0.5),BackgroundTransparency=1,BorderSizePixel=0,TextSize=15,TextXAlignment=Enum.
TextXAlignment.Center,TextTruncate=Enum.TextTruncate.AtEnd,ClearTextOnFocus=k.clearOnFocus,TextTransparency=1,Parent=k.
box},{TextColor3='ContentColor',FontFace='Font',PlaceholderColor3='PlaceholderColor'})k.window:ConnectFor(k,k.input:
GetPropertyChangedSignal'Text',function()if k.numeric then local l=(k.input.Text:gsub('[^%d%.%-eE%^]',''))if l~=k.input.
Text then k.input.Text=l return end end k:_sizeBox(true)end)k.window:ConnectFor(k,k.input.Focused,function()ag.
tweenService:Create(k.input,g,{TextTransparency=0}):Play()end)k.window:ConnectFor(k,k.input.FocusLost,function()ag.
tweenService:Create(k.input,g,{TextTransparency=0.6}):Play()if k.clearOnFocus and k.input.Text==''and k.value~=''then k.
input.Text=k.value return end if k.input.Text==k.value then return end k.window:_siaUsed(k,'submit')k:_commit(k.input.
Text)end)k.window:_wireElementHover(k)if k.description then k.descriptor=ac(ab.Parent.descriptor).new(k.tab,{description
=k.description})end k:_sizeBox(false)return k end function ae._sizeBox(i,j)local k=i.input.Text~=''and i.input.Text or i
.placeholder local l=math.clamp(ah.textWidth(i.window.theme.Font,15,k)+30,70,220)if j then ag.tweenService:Create(i.box,
f,{Size=UDim2.fromOffset(l,30)}):Play()else i.box.Size=UDim2.fromOffset(l,30)end end function ae._commit(i,j,k)j=
tostring(j)if i.numeric then local l=h(j)if not l or l~=l or l==math.huge or l==-math.huge then if i.input.Text~=i.value
then i.input.Text=i.value end return end j=tostring(l)end local l=j~=i.value i.value=j if i.input.Text~=j then i.input.
Text=j end if not k then i.window:_runGuarded(i,i.callback,j)i.window:_persist(i)if l and not i.window._loading then e.
click()i.window:_flashResult(i,true)end end end function ae.Set(i,j,k)i:_commit(j,k)end function ae._setShown(i,j,k)
local l=i.window if j then l:_revealCommon(i,k)l:_reveal(i.box,{BackgroundTransparency=l.theme.FieldTransparency},k)l:
_reveal(i.boxStroke,{Transparency=0.85},k)l:_reveal(i.input,{TextTransparency=0.6},k)else l:_hideCommon(i,k)l:_reveal(i.
box,{BackgroundTransparency=1},k)l:_reveal(i.boxStroke,{Transparency=1},k)l:_reveal(i.input,{TextTransparency=1},k)end
end function ae._refreshTheme(i)ag.tweenService:Create(i.box,TweenInfo.new(0.5,Enum.EasingStyle.Quint,Enum.
EasingDirection.Out),{BackgroundTransparency=i.window.theme.FieldTransparency}):Play()end ai(ae)b(ae)return ae end)()end
,[14]=function()local aa,ab,ac=a(14)local ad return(function(...)local ae={}ae.__index=ae ae.__type='Keybind'local af=ab
.Parent.Parent.utility local ag,ah,ai,b,c,d,e,f,g=ac(af.variables),ac(af.functions),ac(af.moveable),ac(af.lockable),ac(
af.locale),ac(af.constants),ac(af.HapticEngine),ac(af.enums),ac(af.log)local h,i,j=d.pillResizeInfo,TweenInfo.new(0.25,
Enum.EasingStyle.Quint,Enum.EasingDirection.Out),{[Enum.UserInputType.MouseButton1]='MB1',[Enum.UserInputType.
MouseButton2]='MB2',[Enum.UserInputType.MouseButton3]='MB3'}local function k(l)if typeof(l)~='EnumItem'or l==Enum.
KeyCode.Unknown then return'None'end return j[l]or l.Name end local function l(m)if typeof(m)=='EnumItem'then return m
end if type(m)=='string'then local n,o=pcall(function()return Enum.KeyCode[m]end)if n and o then return o end local p,q=
pcall(function()return Enum.UserInputType[m]end)if p and q and j[q]then return q end end return Enum.KeyCode.Unknown end
function ae.new(m,n)n=if typeof(n)=='table'then n else{}local o=setmetatable({tab=assert(m,
'Missing argument #1 (Tab expected)'),window=m.window,name=n.name or n.Name or'Keybind',icon=n.icon or n.Icon,
description=n.description or n.Description,forgetState=n.forgetState or n.ForgetState or m.forgetState,isMenuToggle=n.
isMenuToggle or n.IsMenuToggle or false,callback=n.callback or n.Callback or function()end,onChanged=n.onChanged or n.
OnChanged or function()end,hold=n.hold or n.Hold or false,holdThreshold=n.holdThreshold or n.HoldThreshold or 0.2,
recording=false},ae)o.value=l(n.value or n.Value or n.default or n.Default)o.flag=n.flag or n.Flag or(not o.forgetState
and ah.deriveFlagFromName(o.name)or nil)o.window:_registerControl(o)o.main=o.window:Create('Frame',{Size=UDim2.new(1,-20
,0,41),BorderSizePixel=0,Name=o.name,BackgroundColor3=Color3.fromRGB(255,255,255),BackgroundTransparency=1,Parent=o.tab.
tabPage},{BackgroundTransparency='ElementTransparency'})o.stroke=o.window:StyleElementBody(o.main)o.hoverOverlay=o.
window:CreateHoverOverlay(o.main)o.container=o.window:Create('Frame',{Size=UDim2.new(0,170,0,16),Position=UDim2.new(0,20
,0.5,0),AnchorPoint=Vector2.new(0,0.5),BackgroundTransparency=1,BorderSizePixel=0,ZIndex=5,Parent=o.main})o.window:
Create('UIListLayout',{Padding=UDim.new(0,5),FillDirection=Enum.FillDirection.Horizontal,VerticalAlignment=Enum.
VerticalAlignment.Center,Parent=o.container})if o.icon then o.iconLabel=o.window:Create('ImageLabel',{Image=o.icon,Size=
UDim2.fromOffset(16,16),BorderSizePixel=0,BackgroundTransparency=1,ZIndex=5,ImageTransparency=1,Parent=o.container},{
ImageColor3='ContentColor'})end o.title=o.window:Create('TextLabel',{Text=c.t(o.name),Size=UDim2.fromOffset(150,16),
AutomaticSize=Enum.AutomaticSize.X,BorderSizePixel=0,BackgroundTransparency=1,TextSize=16,TextXAlignment=Enum.
TextXAlignment.Left,LayoutOrder=1,ZIndex=5,TextTransparency=1,Parent=o.container},{TextColor3='ContentColor',FontFace=
'Font'})o.box=o.window:Create('TextButton',{AnchorPoint=Vector2.new(1,0.5),Position=UDim2.new(1,-7,0,20),Size=UDim2.
fromOffset(40,30),AutoButtonColor=false,Text='',BorderSizePixel=0,BackgroundTransparency=1,Parent=o.main},{
BackgroundColor3='FieldBackground'})o.window:Create('UICorner',{CornerRadius=UDim.new(1,0),Parent=o.box})o.boxStroke=o.
window:Create('UIStroke',{Transparency=1,Parent=o.box},{Color='SurfaceStroke'})o.glow=o.window:CreateGlow(o.box,
'FieldGlow',20,1)o._glowIdle=0.9 o.keyLabel=o.window:Create('TextLabel',{Text=k(o.value),Size=UDim2.fromScale(1,1),
BackgroundTransparency=1,BorderSizePixel=0,TextSize=15,TextXAlignment=Enum.TextXAlignment.Center,ZIndex=2,
TextTransparency=1,Parent=o.box},{TextColor3='ContentColor',FontFace='Font'})o.window:ConnectFor(o,o.box.
MouseButton1Click,function()e.click()if o.recording then o:_stopRecording()else o:_startRecording()end end)o.window:
ConnectFor(o,ag.userInputService.InputBegan,function(p,q)if q then return end if o.recording then o:_capture(p)return
end if o.window._recordingKeybind then return end if o:_matches(p)then if o.hold then o.window:_siaUsed(o,'press')o:
_beginHold(p)else o.window:_runGuarded(o,o.callback,o.value)end end end)o.window:_wireElementHover(o)if o.description
then o.descriptor=ac(ab.Parent.descriptor).new(o.tab,{description=o.description})end o:_sizeBox(false)return o end
function ae._sizeBox(m,n)local o=math.clamp(ah.textWidth(m.window.theme.Font,15,m.keyLabel.Text)+28,40,200)if n then ag.
tweenService:Create(m.box,h,{Size=UDim2.fromOffset(o,30)}):Play()else m.box.Size=UDim2.fromOffset(o,30)end end function
ae._startRecording(m)local n=m.window._recordingKeybind if n and n~=m then n:_stopRecording()end m.recording=true m.
window._recordingKeybind=m m.keyLabel.Text=c.resolve'Recording'm:_sizeBox(true)ag.tweenService:Create(m.glow,i,{
Transparency=0.7}):Play()ag.tweenService:Create(m.keyLabel,i,{TextTransparency=0}):Play()end function ae._stopRecording(
m)m.recording=false if m.window._recordingKeybind==m then local n=m.window task.defer(function()if n._recordingKeybind==
m then n._recordingKeybind=nil end end)end m.keyLabel.Text=k(m.value)m:_sizeBox(true)ag.tweenService:Create(m.glow,i,{
Transparency=0.9}):Play()ag.tweenService:Create(m.keyLabel,i,{TextTransparency=0.6}):Play()end function ae._capture(m,n)
local o if n.UserInputType==Enum.UserInputType.Keyboard then if n.KeyCode==Enum.KeyCode.Escape then m:_stopRecording()
return end if n.KeyCode==Enum.KeyCode.Backspace then m:_bind(Enum.KeyCode.Unknown)return end o=n.KeyCode elseif n.
UserInputType==Enum.UserInputType.MouseButton2 or n.UserInputType==Enum.UserInputType.MouseButton3 then o=n.
UserInputType end if not o then return end if m.isMenuToggle then local p=m.window:_keybindUsing(o,m)if p then m.window:
Notify{title=c.resolve'Keybind unavailable',content=string.format(c.resolve'%s is bound to %s. Kept %s.',k(o),p.name,k(m
.value))}m:_stopRecording()m.window:_flashResult(m,false)return end elseif o==m.window.settings.toggleKeybind then m.
window:Notify{title=c.resolve'Keybind unavailable',content=string.format(c.resolve'%s is the menu toggle key. Kept %s.',
k(o),k(m.value))}m:_stopRecording()m.window:_flashResult(m,false)return end m:_bind(o)end function ae._bind(m,n)m.window
:_siaUsed(m,'bind')m.value=n m:_stopRecording()m.window:_runGuarded(m,m.onChanged,n)m.window:_persist(m)m.window:
_flashResult(m,true)end function ae._matches(m,n)local o=m.value if typeof(o)~='EnumItem'or o==Enum.KeyCode.Unknown then
return false end if o.EnumType==Enum.KeyCode then return n.KeyCode==o elseif o.EnumType==Enum.UserInputType then return
n.UserInputType==o end return false end function ae._beginHold(m,n)if m._holding or m._holdPress then return end local o
={}m._holdPress=o local p,q=n.KeyCode,n.UserInputType task.delay(m.holdThreshold,function()if m._holdPress~=o then
return end m._holding=true m.window:_runGuarded(m,m.callback,true)end)local r r=m.window:ConnectFor(m,ag.
userInputService.InputEnded,function(s)local t=if p~=Enum.KeyCode.Unknown then s.KeyCode==p else s.UserInputType==q if
not t then return end if m.connections then local u=table.find(m.connections,r)if u then table.remove(m.connections,u)
end end m.window:Disconnect(r)if m._holdPress==o then m._holdPress=nil end if m._holding then m._holding=false m.window:
_runGuarded(m,m.callback,false)end end)end function ae.Set(m,n,o)local p=l(n)if p~=Enum.KeyCode.Unknown then if m.
isMenuToggle then local q=m.window:_keybindUsing(p,m)if q then g.warn('Rayfield: '..k(p).." is bound to '"..tostring(q.
name).."'; kept "..k(m.value))return end elseif p==m.window.settings.toggleKeybind then g.warn('Rayfield: '..k(p)..
' is the menu toggle key; kept '..k(m.value))return end end m.value=p if m.recording then m:_stopRecording()else m.
keyLabel.Text=k(m.value)m:_sizeBox(true)end if not o then m.window:_runGuarded(m,m.onChanged,m.value)m.window:_persist(m
)end end function ae._serialize(m)return{tostring(m.value.EnumType),m.value.Value}end function ae._deserialize(m,n)local
o=tostring(n[1]):gsub('^Enum%.','')local p,q=pcall(function()return Enum[o]end)if not p or not q then return end local r
=f.itemFromValue(q,n[2])if r then m:Set(r)end end function ae._setShown(m,n,o)local p=m.window if n then p:
_revealCommon(m,o)p:_reveal(m.box,{BackgroundTransparency=p.theme.FieldTransparency},o)p:_reveal(m.boxStroke,{
Transparency=0.85},o)p:_reveal(m.keyLabel,{TextTransparency=0.6},o)p:_reveal(m.glow,{Transparency=0.9},o)else p:
_hideCommon(m,o)p:_reveal(m.box,{BackgroundTransparency=1},o)p:_reveal(m.boxStroke,{Transparency=1},o)p:_reveal(m.
keyLabel,{TextTransparency=1},o)p:_reveal(m.glow,{Transparency=1},o)end end function ae._refreshTheme(m)ag.tweenService:
Create(m.box,TweenInfo.new(0.5,Enum.EasingStyle.Quint,Enum.EasingDirection.Out),{BackgroundTransparency=m.window.theme.
FieldTransparency}):Play()end ai(ae)b(ae)return ae end)()end,[15]=function()local aa,ab,ac=a(15)local ad return(function
(...)local ae={}ae.__index=ae ae.__type='Notification'local af=ab.Parent.Parent.utility local ag,ah,ai,b,c,d,e,f,g,h,i,j
,k=ac(af.variables),ac(af.functions),ac(af.constants),ac(af.HapticEngine),TweenInfo.new(0.6,Enum.EasingStyle.Exponential
,Enum.EasingDirection.Out),TweenInfo.new(0.4,Enum.EasingStyle.Exponential,Enum.EasingDirection.Out),TweenInfo.new(0.3,
Enum.EasingStyle.Exponential,Enum.EasingDirection.Out),TweenInfo.new(0.6,Enum.EasingStyle.Exponential,Enum.
EasingDirection.Out),TweenInfo.new(0.9,Enum.EasingStyle.Exponential,Enum.EasingDirection.Out),UDim2.new(0.5,360,0.5,0),
UDim2.new(0.5,0,0.5,0),6,8 local function l(m)return math.clamp(#m*0.06+3,3,9)end function ae.new(m,n)n=if typeof(n)==
'table'then n else{}local o=setmetatable({window=assert(m,'Missing argument #1 (Window expected)'),title=n.title or n.
Title or'Notification',content=n.content or n.Content or'',icon=n.icon or n.Icon,_hovered=false,_dismissed=false},ae)o.
duration=n.duration or n.Duration or l(o.content)local p=o.icon~=nil and o.icon~=0 and o.icon~=''o.main=o.window:Create(
'Frame',{Name='Notification',BackgroundTransparency=1,Size=UDim2.new(1,0,0,0),BorderSizePixel=0,ZIndex=ai.zIndex.
notification,Parent=o.window.notifications})o.window:Create('UIPadding',{PaddingTop=UDim.new(0,k),Parent=o.main})o.body=
o.window:Create('Frame',{BackgroundColor3=Color3.fromRGB(255,255,255),Size=UDim2.new(1,0,1,0),Position=h,AnchorPoint=
Vector2.new(0.5,0.5),Active=true,BorderSizePixel=0,ZIndex=ai.zIndex.notification,BackgroundTransparency=1,Parent=o.main}
)o.window:Create('UIGradient',{Rotation=270,Offset=Vector2.new(0,-0.1),Parent=o.body},{Color={'WindowColor',ah.
toColorSequence}})o.window:Create('UICorner',{Parent=o.body},{CornerRadius='CornerRoundness'})o.stroke=o.window:Create(
'UIStroke',{Transparency=1,Parent=o.body},{Color='SurfaceStroke'})o.shadow=o.window:CreateGlow(o.body,'ShadowColor',20,1
)o.window:Create('UIPadding',{PaddingLeft=UDim.new(0,20),PaddingRight=UDim.new(0,20),Parent=o.body})o.window:Create(
'UIListLayout',{FillDirection=Enum.FillDirection.Horizontal,VerticalAlignment=Enum.VerticalAlignment.Center,
HorizontalAlignment=Enum.HorizontalAlignment.Left,SortOrder=Enum.SortOrder.LayoutOrder,Padding=UDim.new(0,14),Parent=o.
body})if p then o.iconLabel=o.window:Create('ImageLabel',{Image=o.icon,Size=UDim2.fromOffset(24,24),
BackgroundTransparency=1,BorderSizePixel=0,LayoutOrder=1,ZIndex=ai.zIndex.notification,ImageTransparency=1,Parent=o.body
},{ImageColor3='ContentColor'})end o.container=o.window:Create('Frame',{Size=UDim2.fromOffset(p and 222 or 260,0),
AutomaticSize=Enum.AutomaticSize.Y,BackgroundTransparency=1,BorderSizePixel=0,LayoutOrder=2,ZIndex=ai.zIndex.
notification,Parent=o.body})o.window:Create('UIListLayout',{FillDirection=Enum.FillDirection.Vertical,SortOrder=Enum.
SortOrder.LayoutOrder,Padding=UDim.new(0,4),Parent=o.container})o.titleLabel=o.window:Create('TextLabel',{Text=o.title,
Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundTransparency=1,TextSize=16,TextWrapped=true,
TextXAlignment=Enum.TextXAlignment.Left,LayoutOrder=1,ZIndex=ai.zIndex.notification,TextTransparency=1,Parent=o.
container},{TextColor3='ContentColor',FontFace='TitleFont'})if o.content~=''then o.descriptionLabel=o.window:Create(
'TextLabel',{Text=o.content,Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundTransparency=1,TextSize
=15,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Top,LayoutOrder=2,ZIndex
=ai.zIndex.notification,TextTransparency=1,Parent=o.container},{TextColor3='ContentColor',FontFace='Font'})end o.window.
_notificationCount=(o.window._notificationCount or 0)+1 o.main.LayoutOrder=o.window._notificationCount local q=o.window.
_liveNotifications if not q then q={}o.window._liveNotifications=q end table.insert(q,o)while#q>j do local r=table.
remove(q,1)if r and r~=o then task.spawn(r._dismiss,r)end end o._connections={o.window:Connect(o.body.MouseEnter,
function()o._hovered=true end),o.window:Connect(o.body.MouseLeave,function()o._hovered=false end),o.window:Connect(o.
body.InputBegan,function(r)if r.UserInputType==Enum.UserInputType.MouseButton1 or r.UserInputType==Enum.UserInputType.
Touch then o:_dismiss()end end)}task.spawn(function()o:_show()end)return o end function ae._measure(m)local n=m.
iconLabel and 222 or 260 local o=ah.textHeight(m.window.theme.TitleFont,16,m.title,n)if m.descriptionLabel then o=o+4+ah
.textHeight(m.window.theme.Font,15,m.content,n)end return math.max(o,m.iconLabel and 24 or 0)+28 end function ae._show(m
)local n=m:_measure()+k if m._dismissed or not m.main.Parent then return end b.notify()ag.tweenService:Create(m.main,c,{
Size=UDim2.new(1,0,0,n)}):Play()ag.tweenService:Create(m.body,f,{Position=i}):Play()ag.tweenService:Create(m.body,d,{
BackgroundTransparency=0}):Play()ag.tweenService:Create(m.titleLabel,e,{TextTransparency=0}):Play()ag.tweenService:
Create(m.stroke,d,{Transparency=0.95}):Play()ag.tweenService:Create(m.shadow,e,{Transparency=0.6}):Play()task.wait(0.05)
if m._dismissed or not m.main.Parent then return end if m.iconLabel then ag.tweenService:Create(m.iconLabel,e,{
ImageTransparency=0}):Play()end task.wait(0.05)if m._dismissed or not m.main.Parent then return end if m.
descriptionLabel then ag.tweenService:Create(m.descriptionLabel,e,{TextTransparency=0.35}):Play()end local o=0 while o<m
.duration and not m._dismissed and m.main.Parent do local p=task.wait()if not m._hovered then o+=p end end m:_dismiss()
end function ae._dismiss(m)if m._dismissed then return end m._dismissed=true local n=m.window._liveNotifications local o
=n and table.find(n,m)if n and o then table.remove(n,o)end if not m.main.Parent then return end ag.tweenService:Create(m
.body,d,{BackgroundTransparency=1}):Play()ag.tweenService:Create(m.stroke,d,{Transparency=1}):Play()ag.tweenService:
Create(m.shadow,e,{Transparency=1}):Play()ag.tweenService:Create(m.titleLabel,e,{TextTransparency=1}):Play()if m.
descriptionLabel then ag.tweenService:Create(m.descriptionLabel,e,{TextTransparency=1}):Play()end if m.iconLabel then ag
.tweenService:Create(m.iconLabel,e,{ImageTransparency=1}):Play()end ag.tweenService:Create(m.body,g,{Size=UDim2.new(1,-
90,1,0)}):Play()local p=ag.tweenService:Create(m.main,g,{Size=UDim2.new(1,0,0,0)})p:Play()p.Completed:Wait()if not m.
main.Parent then return end for q,r in m._connections do m.window:Disconnect(r)end m.window:DestroySubtree(m.main)end
return ae end)()end,[16]=function()local aa,ab,ac=a(16)local ad return(function(...)local ae={}ae.__index=ae ae.__type=
'Popup'local af=ab.Parent.Parent.utility local ag,ah,ai,b,c,d,e,f,g,h,i,j,k,l,m=ac(af.variables),ac(af.functions),ac(af.
constants),ac(af.locale),ac(af.log),ac(af.HapticEngine),TweenInfo.new(0.5,Enum.EasingStyle.Exponential,Enum.
EasingDirection.Out),TweenInfo.new(0.4,Enum.EasingStyle.Exponential,Enum.EasingDirection.Out),TweenInfo.new(0.3,Enum.
EasingStyle.Exponential,Enum.EasingDirection.Out),TweenInfo.new(0.35,Enum.EasingStyle.Exponential,Enum.EasingDirection.
Out),400,22,24,22,16 local n,o,p,q,r,s,t,u=i-j*2,18,14,15,16,12,300,4 local v,w,x,y,z,A,B,C,D,E,F,G,H,I,J,K=n-u*2,16,13,
20,10,15,14,8,10,40,8,UDim.new(1,0),16,0.5,{}local function L()for M=#J,1,-1 do local N=J[M]if N._closed or not N.
screenGui.Parent then table.remove(J,M)end end end local function M(N)L()return J[#J]==N end function ae.new(N,O)O=if
typeof(O)=='table'then O else{}local P=setmetatable({window=assert(N,'Missing argument #1 (Window expected)'),title=O.
title or O.Title or'Popup',subtitle=O.subtitle or O.Subtitle,content=O.content or O.Content,icon=O.icon or O.Icon,boxes=
O.boxes or O.Boxes,options=O.options or O.Options,dismissable=if O.dismissable~=nil then O.dismissable elseif O.
Dismissable~=nil then O.Dismissable else true,_reveal={},_connections={},_closed=false},ae)if not P.options or#P.options
==0 then P.options={{text='Okay'}}end P:_build()L()table.insert(J,P)task.spawn(function()P:_show()end)return P end
function ae._fade(N,O,P,Q)table.insert(N._reveal,{instance=O,prop=P,to=Q})return O end function ae._build(N)local O,P=N.
window,N.icon~=nil and N.icon~=0 and N.icon~=''N.screenGui=O:Create('ScreenGui',{Name=ag.httpService:GenerateGUID(false)
,IgnoreGuiInset=true,ResetOnSpawn=false,Enabled=true,DisplayOrder=ai.displayOrder.popup,ZIndexBehavior=Enum.
ZIndexBehavior.Global,Parent=ag.guiContainer})N.backdrop=O:Create('Frame',{Name='Backdrop',BackgroundColor3=Color3.
fromRGB(0,0,0),BorderSizePixel=0,Size=UDim2.fromScale(1,1),Active=true,BackgroundTransparency=1,Parent=N.screenGui})N:
_fade(N.backdrop,'BackgroundTransparency',I)N.card=O:Create('Frame',{Name='Card',BackgroundColor3=Color3.fromRGB(255,255
,255),AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0.5,0,0.5,14),Size=UDim2.fromOffset(i,0),AutomaticSize=Enum.
AutomaticSize.Y,Active=true,BorderSizePixel=0,BackgroundTransparency=1,Parent=N.screenGui})N:_fade(N.card,
'BackgroundTransparency',0)O:Create('UIGradient',{Rotation=270,Offset=Vector2.new(0,-0.1),Parent=N.card},{Color={
'WindowColor',ah.toColorSequence}})O:Create('UICorner',{Parent=N.card},{CornerRadius='CornerRoundness'})N.cardStroke=O:
Create('UIStroke',{Transparency=1,Parent=N.card},{Color='SurfaceStroke'})N:_fade(N.cardStroke,'Transparency',0.95)N.
cardShadow=O:CreateGlow(N.card,'ShadowColor',26,1)N:_fade(N.cardShadow,'Transparency',0.55)O:Create('UIPadding',{
PaddingLeft=UDim.new(0,j),PaddingRight=UDim.new(0,j),PaddingTop=UDim.new(0,k),PaddingBottom=UDim.new(0,l),Parent=N.card}
)O:Create('UIListLayout',{FillDirection=Enum.FillDirection.Vertical,HorizontalAlignment=Enum.HorizontalAlignment.Center,
SortOrder=Enum.SortOrder.LayoutOrder,Padding=UDim.new(0,m),Parent=N.card})local Q=N:_measureHeader(P)N:_buildHeader(P,Q)
local R=N:_buildContent()N:_buildFooter()local S=2+(R>0 and 1 or 0)local T=k+Q+R+E+l+m*(S-1)N.card.Size=UDim2.
fromOffset(i,T)N.card.AutomaticSize=Enum.AutomaticSize.None if N.dismissable then table.insert(N._connections,O:Connect(
N.backdrop.InputBegan,function(U)if U.UserInputType==Enum.UserInputType.MouseButton1 or U.UserInputType==Enum.
UserInputType.Touch then N:Close()end end))table.insert(N._connections,O:Connect(ag.userInputService.InputBegan,function
(U,V)if not V and U.KeyCode==Enum.KeyCode.Escape and M(N)then if U==K then return end K=U N:Close()end end))end end
function ae._buildHeader(N,O,P)local Q=N.window local R=Q:Create('Frame',{Name='Header',BackgroundTransparency=1,Size=
UDim2.new(1,0,0,P),LayoutOrder=1,Parent=N.card})Q:Create('UIListLayout',{FillDirection=Enum.FillDirection.Horizontal,
VerticalAlignment=Enum.VerticalAlignment.Center,HorizontalAlignment=Enum.HorizontalAlignment.Left,SortOrder=Enum.
SortOrder.LayoutOrder,Padding=UDim.new(0,s),Parent=R})if O then N:_fade(Q:Create('ImageLabel',{Image=N.icon,Size=UDim2.
fromOffset(r,r),BackgroundTransparency=1,BorderSizePixel=0,LayoutOrder=1,ImageTransparency=1,Parent=R},{ImageColor3=
'TitlingColor'}),'ImageTransparency',0)end local S=Q:Create('Frame',{Name='Text',BackgroundTransparency=1,Size=UDim2.
new(1,O and-(r+s)or 0,0,N._columnH),LayoutOrder=2,Parent=R})Q:Create('UIListLayout',{FillDirection=Enum.FillDirection.
Vertical,SortOrder=Enum.SortOrder.LayoutOrder,Padding=UDim.new(0,3),Parent=S})N:_fade(Q:Create('TextLabel',{Text=b.t(N.
title),Size=UDim2.new(1,0,0,N._titleH),BackgroundTransparency=1,TextSize=o,TextXAlignment=Enum.TextXAlignment.Left,
TextWrapped=true,LayoutOrder=1,TextTransparency=1,Parent=S},{TextColor3='TitlingColor',FontFace='Font'}),
'TextTransparency',0)if N.subtitle and N.subtitle~=''then N:_fade(Q:Create('TextLabel',{Text=b.t(N.subtitle),Size=UDim2.
new(1,0,0,N._subH),BackgroundTransparency=1,TextSize=p,TextXAlignment=Enum.TextXAlignment.Left,TextWrapped=true,
LayoutOrder=2,TextTransparency=1,Parent=S},{TextColor3='TitlingColor',FontFace='Font'}),'TextTransparency',0.55)end end
function ae._buildContent(N)if(not N.content or N.content=='')and(not N.boxes or#N.boxes==0)then return 0 end local O,P=
N.window,if N.boxes and#N.boxes>0 then N:_measureBoxes()else N:_measureText()local Q=math.min(P,t)+u*2 local R=O:Create(
'ScrollingFrame',{Name='Content',BackgroundTransparency=1,BorderSizePixel=0,Size=UDim2.new(1,0,0,Q),CanvasSize=UDim2.
new(0,0,0,0),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollBarThickness=4,ScrollBarImageColor3=Color3.fromRGB(255,255,
255),ScrollingDirection=Enum.ScrollingDirection.Y,LayoutOrder=2,ScrollBarImageTransparency=1,Parent=N.card})N:_fade(R,
'ScrollBarImageTransparency',0.8)O:Create('UIPadding',{PaddingLeft=UDim.new(0,u),PaddingRight=UDim.new(0,u),PaddingTop=
UDim.new(0,u),PaddingBottom=UDim.new(0,u),Parent=R})if N.boxes and#N.boxes>0 then O:Create('UIListLayout',{FillDirection
=Enum.FillDirection.Vertical,HorizontalAlignment=Enum.HorizontalAlignment.Center,SortOrder=Enum.SortOrder.LayoutOrder,
Padding=UDim.new(0,C),Parent=R})for S,T in N.boxes do N:_buildBox(R,T,S)end else N:_fade(O:Create('TextLabel',{Text=b.t(
N.content),Size=UDim2.new(1,0,0,P),BackgroundTransparency=1,TextSize=q,TextXAlignment=Enum.TextXAlignment.Left,
TextYAlignment=Enum.TextYAlignment.Top,TextWrapped=true,TextTransparency=1,Parent=R},{TextColor3='ContentColor',FontFace
='Font'}),'TextTransparency',0.5)end return Q end function ae._buildBox(N,O,P,Q)local R=N.window P=if typeof(P)=='table'
then P else{title=tostring(P)}local S,T,U,V,W=P.icon~=nil and P.icon~=0 and P.icon~='',N:_measureBox(P)local X=R:Create(
'Frame',{Name='Box',BackgroundColor3=Color3.fromRGB(255,255,255),BorderSizePixel=0,Size=UDim2.new(1,-D,0,T),LayoutOrder=
Q,BackgroundTransparency=1,Parent=O})N:_fade(X,'BackgroundTransparency',0)local Y=R:StyleElementPanel(X)N:_fade(Y,
'Transparency',R.theme.ElementStrokeTransparency)R:Create('UIPadding',{PaddingLeft=UDim.new(0,w),PaddingRight=UDim.new(0
,w),PaddingTop=UDim.new(0,x),PaddingBottom=UDim.new(0,x),Parent=X})R:Create('UIListLayout',{FillDirection=Enum.
FillDirection.Horizontal,VerticalAlignment=Enum.VerticalAlignment.Center,HorizontalAlignment=Enum.HorizontalAlignment.
Left,SortOrder=Enum.SortOrder.LayoutOrder,Padding=UDim.new(0,z),Parent=X})if S then N:_fade(R:Create('ImageLabel',{Image
=P.icon,Size=UDim2.fromOffset(y,y),BackgroundTransparency=1,BorderSizePixel=0,LayoutOrder=1,ImageTransparency=1,Parent=X
},{ImageColor3='ContentColor'}),'ImageTransparency',0)end local Z=R:Create('Frame',{BackgroundTransparency=1,Size=UDim2.
new(1,S and-(y+z)or 0,0,W),LayoutOrder=2,Parent=X})R:Create('UIListLayout',{FillDirection=Enum.FillDirection.Vertical,
SortOrder=Enum.SortOrder.LayoutOrder,Padding=UDim.new(0,3),Parent=Z})N:_fade(R:Create('TextLabel',{Text=b.t(P.title or P
.Title or''),Size=UDim2.new(1,0,0,U),BackgroundTransparency=1,TextSize=A,TextXAlignment=Enum.TextXAlignment.Left,
TextWrapped=true,LayoutOrder=1,TextTransparency=1,Parent=Z},{TextColor3='ContentColor',FontFace='TitleFont'}),
'TextTransparency',0)local _=P.description or P.Description if _ and _~=''then N:_fade(R:Create('TextLabel',{Text=b.t(_)
,Size=UDim2.new(1,0,0,V),BackgroundTransparency=1,TextSize=B,TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum
.TextYAlignment.Top,TextWrapped=true,LayoutOrder=2,TextTransparency=1,Parent=Z},{TextColor3='ContentColor',FontFace=
'Font'}),'TextTransparency',0.65)end end function ae._buildFooter(N)local O=N.window local P=O:Create('Frame',{Name=
'Footer',BackgroundTransparency=1,Size=UDim2.new(1,0,0,E),LayoutOrder=3,Parent=N.card})O:Create('UIListLayout',{
FillDirection=Enum.FillDirection.Horizontal,VerticalAlignment=Enum.VerticalAlignment.Center,HorizontalAlignment=Enum.
HorizontalAlignment.Center,HorizontalFlex=Enum.UIFlexAlignment.Fill,SortOrder=Enum.SortOrder.LayoutOrder,Padding=UDim.
new(0,F),Parent=P})for Q,R in N.options do N:_buildButton(P,R,Q)end end function ae._buildButton(N,O,P,Q)local R=N.
window P=if typeof(P)=='table'then P else{text=tostring(P)}local S,T,U,V,W,X,Y=P.style or P.Style or'neutral',P.text or
P.Text or P.name or P.Name or'Okay',P.callback or P.Callback if S=='primary'then V,W,X,Y=R.theme.AccentColor,R.theme.
AccentStroke,R.theme.AccentStroke,0.1 elseif S=='danger'then V,W,X,Y=R.theme.ErrorColor,R.theme.ErrorStrokeColor,R.theme
.ErrorStrokeColor,0 else V,W,X,Y=R.theme.NeutralButton,R.theme.NeutralButtonHover,R.theme.NeutralButtonStroke,0.85 end
local Z=R:Create('Frame',{Name='Button',BackgroundColor3=V,BorderSizePixel=0,Size=UDim2.new(0,0,0,E),LayoutOrder=Q,
BackgroundTransparency=1,Parent=O})N:_fade(Z,'BackgroundTransparency',0)R:Create('UIFlexItem',{FlexMode=Enum.UIFlexMode.
Fill,Parent=Z})R:Create('UICorner',{CornerRadius=G,Parent=Z})local _=R:Create('UIStroke',{Color=X,Transparency=1,Parent=
Z})N:_fade(_,'Transparency',Y)N:_fade(R:Create('TextLabel',{Text=b.t(T),Size=UDim2.fromScale(1,1),BackgroundTransparency
=1,TextSize=H,TextXAlignment=Enum.TextXAlignment.Center,TextTruncate=Enum.TextTruncate.AtEnd,TextColor3=ah.contrastText(
V),TextTransparency=1,Parent=Z},{FontFace='Font'}),'TextTransparency',0)local aj,ak=R:Create('TextButton',{Text='',
BackgroundTransparency=1,Size=UDim2.fromScale(1,1),BorderSizePixel=0,ZIndex=2,Parent=Z}),TweenInfo.new(0.25,Enum.
EasingStyle.Quint,Enum.EasingDirection.Out)table.insert(N._connections,R:Connect(aj.MouseEnter,function()if N._closed
then return end ag.tweenService:Create(Z,ak,{BackgroundColor3=W}):Play()end))table.insert(N._connections,R:Connect(aj.
MouseLeave,function()ag.tweenService:Create(Z,ak,{BackgroundColor3=V}):Play()end))table.insert(N._connections,R:Connect(
aj.MouseButton1Click,function()if N._closed then return end d.click()ag.tweenService:Create(_,ak,{Transparency=1}):Play(
)if U then task.spawn(function()local al,am=pcall(U)if not al then c.warn("Rayfield: popup button '"..T..
"' callback errored:")c.print(am)end end)end N:Close()end))end function ae._measureHeader(aj,ak)local al=n-(if ak then r
+s else 0)aj._titleH=ah.textHeight(aj.window.theme.Font,o,b.resolve(aj.title),al)aj._subH=if aj.subtitle and aj.subtitle
~=''then ah.textHeight(aj.window.theme.Font,p,b.resolve(aj.subtitle),al)else 0 aj._columnH=aj._titleH+(if aj._subH>0
then 3+aj._subH else 0)return math.max(aj._columnH,if ak then r else 0)end function ae._measureText(aj)return ah.
textHeight(aj.window.theme.Font,q,b.resolve(aj.content),v)end function ae._measureBox(aj,ak)ak=if typeof(ak)=='table'
then ak else{title=tostring(ak)}local al=ak.icon~=nil and ak.icon~=0 and ak.icon~=''local am=v-D-w*2-(if al then y+z
else 0)local N,O,P=ah.textHeight(aj.window.theme.TitleFont,A,b.resolve(ak.title or ak.Title or''),am),0,ak.description
or ak.Description if P and P~=''then O=ah.textHeight(aj.window.theme.Font,B,b.resolve(P),am)end local Q=N+(if O>0 then 3
+O else 0)local R=math.max(Q,if al then y else 0)+x*2 return R,N,O,Q end function ae._measureBoxes(aj)local ak=0 for al,
am in aj.boxes do ak+=(aj:_measureBox(am))if al<#aj.boxes then ak+=C end end return ak end function ae._show(aj)if not
aj.screenGui.Parent then return end d.notify()ag.tweenService:Create(aj.card,e,{Position=UDim2.new(0.5,0,0.5,0)}):Play()
for ak,al in aj._reveal do local am=if al.instance==aj.backdrop then h else f ag.tweenService:Create(al.instance,am,{[al
.prop]=al.to}):Play()end end function ae.Close(aj)if aj._closed then return end aj._closed=true local ak=table.find(J,aj
)if ak then table.remove(J,ak)end for al,am in aj._connections do aj.window:Disconnect(am)end aj._connections={}if not
aj.screenGui.Parent then return end ag.tweenService:Create(aj.card,g,{Position=UDim2.new(0.5,0,0.5,10)}):Play()for al,am
in aj._reveal do ag.tweenService:Create(am.instance,g,{[am.prop]=1}):Play()end task.delay(g.Time,function()aj.window:
DestroySubtree(aj.screenGui)end)end return ae end)()end,[17]=function()local aa,ab,ac=a(17)local ad return(function(...)
local ae={}ae.__index=ae ae.__type='Progress'local af=ab.Parent.Parent.utility local ag,ah,ai,aj,ak,al,am,b,c,d,e,f,g,h,
i=ac(af.variables),ac(af.functions),ac(af.moveable),ac(af.locale),60,8,20,6,6,16,14,0.4,TweenInfo.new(0.45,Enum.
EasingStyle.Quint,Enum.EasingDirection.Out),NumberSequence.new{NumberSequenceKeypoint.new(0,0.85),NumberSequenceKeypoint
.new(1,0)},0.9 local j=TweenInfo.new(i,Enum.EasingStyle.Quint,Enum.EasingDirection.InOut,-1,true)local function k(l:
unknown):number?local m=tonumber(l)if m==nil or m~=m or math.abs(m)==math.huge then return nil end return m end function
ae.new(l,m)m=if typeof(m)=='table'then m else{}local n=k(m.steps or m.Steps)n=if n and n>=2 then math.floor(n)else nil
local o=m.range or m.Range local p,q=k(o and o[1])or 0,k(o and o[2])or n or 1 if p>q then p,q=q,p end local r=
setmetatable({tab=assert(l,'Missing argument #1 (Tab expected)'),window=l.window,name=m.name or m.Name or'Progress',icon
=m.icon or m.Icon,description=m.description or m.Description,min=p,max=q,steps=n,value=0,text=m.text or m.Text,format=m.
format or m.Format,showValue=if m.showValue==nil then true else m.showValue==true,indeterminate=m.indeterminate or m.
Indeterminate or false},ae)r.value=r:_clamp(k(m.value or m.Value)or p)r:_build()if r.description then r.descriptor=ac(ab
.Parent.descriptor).new(r.tab,{description=r.description})end return r end function ae._clamp(l,m:number):number return
math.clamp(k(m)or l.min,l.min,l.max)end function ae._ratio(l):number local m=l.max-l.min if m<=0 then return 1 end
return(l.value-l.min)/m end function ae._filledSteps(l):number local m=l.steps::number return math.clamp(math.round(l:
_ratio()*m),0,m)end function ae._readout(l):string if l.text then return aj.resolve(l.text)end if l.format then local m,
n=pcall(l.format,l.value,l.min,l.max)if m and type(n)=='string'then return n end end if l.steps then return string.
format('%d/%d',l:_filledSteps(),l.steps)end return string.format('%d%%',math.round(l:_ratio()*100))end function ae.
_build(l)l.main=l.window:Create('Frame',{Size=UDim2.new(1,-20,0,ak),BorderSizePixel=0,Name=l.name,BackgroundColor3=
Color3.fromRGB(255,255,255),BackgroundTransparency=1,Parent=l.tab.tabPage},{BackgroundTransparency='ElementTransparency'
})l.stroke=l.window:StyleElementBody(l.main)l.container=l.window:Create('Frame',{Size=UDim2.new(0,170,0,d),Position=
UDim2.new(0,am,0,20),AnchorPoint=Vector2.new(0,0.5),BackgroundTransparency=1,BorderSizePixel=0,Parent=l.main})l.window:
Create('UIListLayout',{Padding=UDim.new(0,6),FillDirection=Enum.FillDirection.Horizontal,VerticalAlignment=Enum.
VerticalAlignment.Center,HorizontalAlignment=Enum.HorizontalAlignment.Left,SortOrder=Enum.SortOrder.LayoutOrder,Parent=l
.container})if l.icon then l.iconLabel=l.window:Create('ImageLabel',{Image=l.icon,Size=UDim2.fromOffset(16,16),
BorderSizePixel=0,BackgroundTransparency=1,ImageTransparency=1,Parent=l.container},{ImageColor3='ContentColor'})end l.
title=l.window:Create('TextLabel',{Text=aj.t(l.name),Size=UDim2.fromOffset(250,d),BorderSizePixel=0,
BackgroundTransparency=1,TextSize=d,AutomaticSize=Enum.AutomaticSize.X,TextXAlignment=Enum.TextXAlignment.Left,
TextWrapped=true,LayoutOrder=1,TextTransparency=1,Parent=l.container},{TextColor3='ContentColor',FontFace='Font'})l.
readout=l.window:Create('TextLabel',{Text=l:_readout(),AnchorPoint=Vector2.new(1,0.5),Position=UDim2.new(1,-am,0,20),
Size=UDim2.fromOffset(50,e),AutomaticSize=Enum.AutomaticSize.X,BorderSizePixel=0,BackgroundTransparency=1,TextSize=e,
TextXAlignment=Enum.TextXAlignment.Right,Visible=l.showValue,TextTransparency=1,Parent=l.main},{TextColor3=
'ContentColor',FontFace='Font'})if l.steps then l:_buildSteps()return end l.track=l.window:Create('Frame',{AnchorPoint=
Vector2.new(0.5,1),Position=UDim2.new(0.5,0,1,-16),Size=UDim2.new(1,-am*2,0,al),BorderSizePixel=0,BackgroundTransparency
=1,Parent=l.main},{BackgroundColor3='SliderBackground'})l.window:Create('UICorner',{CornerRadius=UDim.new(1,0),Parent=l.
track})l.fill=l.window:Create('Frame',{AnchorPoint=Vector2.new(0,0.5),Position=UDim2.fromScale(0,0.5),Size=UDim2.
fromScale(if l.indeterminate then 0 else l:_ratio(),1),BackgroundColor3=Color3.fromRGB(255,255,255),BorderSizePixel=0,
ZIndex=2,BackgroundTransparency=1,Parent=l.track})l.window:Create('UICorner',{CornerRadius=UDim.new(1,0),Parent=l.fill})
l.window:Create('UIGradient',{Offset=Vector2.new(0,0.5),Rotation=2,Transparency=h,Parent=l.fill},{Color={
'SliderProgress',ah.toColorSequence}})l.fillGlow=l.window:CreateGlow(l.fill,'AccentColor',20,1)if l.indeterminate then l
:_startSweep()end end function ae._buildSteps(l)local m=l.steps::number l.track=l.window:Create('Frame',{AnchorPoint=
Vector2.new(0.5,1),Position=UDim2.new(0.5,0,1,-17),Size=UDim2.new(1,-am*2,0,b),BackgroundTransparency=1,BorderSizePixel=
0,Parent=l.main})l.window:Create('UIListLayout',{Padding=UDim.new(0,c),FillDirection=Enum.FillDirection.Horizontal,
VerticalAlignment=Enum.VerticalAlignment.Center,HorizontalAlignment=Enum.HorizontalAlignment.Left,SortOrder=Enum.
SortOrder.LayoutOrder,Parent=l.track})l.stepFrames={}for n=1,m do local o=l.window:Create('Frame',{Size=UDim2.new(1/m,-(
c*(m-1))/m,1,0),BorderSizePixel=0,LayoutOrder=n,BackgroundTransparency=1,Parent=l.track},{BackgroundColor3=
'SliderBackground'})l.window:Create('UICorner',{CornerRadius=UDim.new(1,0),Parent=o})local p=l.window:Create('Frame',{
Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.fromRGB(255,255,255),BorderSizePixel=0,ZIndex=2,BackgroundTransparency
=1,Parent=o})l.window:Create('UICorner',{CornerRadius=UDim.new(1,0),Parent=p})l.window:Create('UIGradient',{Rotation=90,
Parent=p},{Color={'SliderProgress',ah.toColorSequence}})table.insert(l.stepFrames,{segment=o,fill=p})end end function ae
._startSweep(l)if l._sweep or l.steps then return end l.fill.AnchorPoint=Vector2.new(0,0.5)l.fill.Position=UDim2.
fromScale(0,0.5)l.fill.Size=UDim2.fromScale(0,1)l._sweep=ag.tweenService:Create(l.fill,j,{Size=UDim2.fromScale(1,1)})l.
_sweep:Play()end function ae._stopSweep(l)if not l._sweep then return end l._sweep:Cancel()l._sweep=nil l.fill.
AnchorPoint=Vector2.new(0,0.5)l.fill.Position=UDim2.fromScale(0,0.5)end function ae._render(l,m:boolean?)l.readout.Text=
l:_readout()if l.steps then if not l._shown then return end local n=l:_filledSteps()for o,p in l.stepFrames do local q=
if o<=n then 0 else 1 if m==false then p.fill.BackgroundTransparency=q else ag.tweenService:Create(p.fill,g,{
BackgroundTransparency=q}):Play()end end return end local n=UDim2.fromScale(l:_ratio(),1)if m==false then l.fill.Size=n
else ag.tweenService:Create(l.fill,g,{Size=n}):Play()end end function ae.Set(l,m)l.value=l:_clamp(m)if l.indeterminate
then l.indeterminate=false l:_stopSweep()end l:_render()end function ae.Get(l):number return l.value end function ae.
GetPercentage(l):number return l:_ratio()end function ae.SetRange(l,m,n)m=k(m)or l.min n=k(n)or l.max if m>n then m,n=n,
m end l.min,l.max=m,n l.value=l:_clamp(l.value)l:_render()end function ae.SetText(l,m)l.text=m l.readout.Text=l:
_readout()end function ae.SetIndeterminate(l,m)m=m==true if m==l.indeterminate then return end l.indeterminate=m if m
then l:_startSweep()else l:_stopSweep()l:_render(false)end end function ae._setShown(l,m,n)local o=l.window l._shown=m o
:_reveal(l.readout,{TextTransparency=if m then f else 1},n)if m then o:_revealCommon(l,n)else o:_hideCommon(l,n)end if l
.steps then local p=l:_filledSteps()for q,r in l.stepFrames do o:_reveal(r.segment,{BackgroundTransparency=if m then 0
else 1},n)o:_reveal(r.fill,{BackgroundTransparency=if m and q<=p then 0 else 1},n)end return end o:_reveal(l.track,{
BackgroundTransparency=if m then 0 else 1},n)o:_reveal(l.fill,{BackgroundTransparency=if m then 0 else 1},n)o:_reveal(l.
fillGlow,{Transparency=if m then o.theme.AccentGlow else 1},n)end function ae.Remove(l)l:_stopSweep()if l.descriptor
then l.descriptor:Remove()end l.main:Destroy()end ai(ae)return ae end)()end,[18]=function()local aa,ab,ac=a(18)local ad
return(function(...)local ae=ab.Parent.Parent.utility local af,ag,ah,ai,aj,ak,al,am=ac(ae.variables),ac(ae.constants),
ac(ae.locale),ac(ab.Parent.action),{},TweenInfo.new(0.25,Enum.EasingStyle.Quint,Enum.EasingDirection.Out),0.6,0.2
local function b(c)if c.__type=='Group'then local d={}local function e(f)for g,h in f.elements do if h.__type=='Group'
then e(h)elseif h.name then table.insert(d,h.name)end end end e(c)return table.concat(d,'\n')end return c.name or''end
local function c(d)local e={}for f,g in d.tabs do if g.neglectSelector then continue end for h,i in g.elements do if i.
__type~='Section'then table.insert(e,i)end end end return e end local function d(e,f,g)af.tweenService:Create(e.
searchPill,g,{BackgroundTransparency=if f then 0.9 else 1}):Play()af.tweenService:Create(e.searchStroke,g,{Transparency=
if f then 0.85 else 1}):Play()af.tweenService:Create(e.searchShadow,g,{Transparency=if f then 0.92 else 1}):Play()af.
tweenService:Create(e.searchIcon,g,{ImageTransparency=if f then 0.65 else 1}):Play()af.tweenService:Create(e.searchInput
,g,{TextTransparency=if f then 0.2 else 1}):Play()end local function e(f,g,h)if f.layout.mode=='sidebar'then return end
for i,j in f.tabs do if not j.neglectSelector and j.topbarItem then j:_applyVisual(if g then(if f.selectedTab==j then
'selected'else'unselected')else'hidden',h)end end end local function f(g,h)h=string.lower(h or'')local i=false for j,k
in g._searchUnits do local l=h==''or string.find(k.text,h,1,true)~=nil k.unit.main.Visible=l if k.unit.descriptor then k
.unit.descriptor.main.Visible=l end i=i or l end g.searchEmpty.Visible=not i and h~=''end local function g(h)h.
_searchUnits={}local i=0 for j,k in c(h)do i+=1 local l=k.main table.insert(h._searchUnits,{unit=k,text=string.lower(b(k
)),homeParent=l.Parent,homeOrder=l.LayoutOrder,descOrder=k.descriptor and k.descriptor.main.LayoutOrder})l.LayoutOrder=i
*10 l.Parent=h.searchPage l.Visible=true if k.descriptor then k.descriptor.main.LayoutOrder=i*10+1 k.descriptor.main.
Parent=h.searchPage k.descriptor.main.Visible=true end end end local function h(i)for j,k in i._searchUnits do local l=k
.unit if l.main and l.main.Parent then l.main.LayoutOrder=k.homeOrder l.main.Parent=k.homeParent l.main.Visible=true end
if l.descriptor and l.descriptor.main and l.descriptor.main.Parent then l.descriptor.main.LayoutOrder=k.descOrder l.
descriptor.main.Parent=k.homeParent l.descriptor.main.Visible=true end end i._searchUnits={}end function aj.open(i)if i.
_searching or i.minimised or not i:_interactive()then return end i._searching=true g(i)f(i,'')i:_jumpTo(i.searchPage)e(i
,false,ak)task.delay(ak.Time,function()if i._searching and i.layout.mode~='sidebar'then i.tabList.Visible=false end end)
i.searchPill.Visible=true d(i,true,ak)i.searchInput:CaptureFocus()af.tweenService:Create(i.searchAction.iconLabel,ak,{
ImageTransparency=am}):Play()end function aj.close(i,j)if not i._searching then return end j=j or{}i._searching=false i.
searchInput.Text=''i.searchInput:ReleaseFocus()i.searchEmpty.Visible=false h(i)local k=if j.jumpTo==nil then i.
selectedTab and i.selectedTab.tabPage else j.jumpTo if k then i:_jumpTo(k)end d(i,false,ak)task.delay(ak.Time,function()
if not i._searching then i.searchPill.Visible=false end end)if j.showTabs then i.tabList.Visible=true e(i,true,ak)end af
.tweenService:Create(i.searchAction.iconLabel,ak,{ImageTransparency=al}):Play()end function aj.toggle(i)if i._searching
then aj.close(i,{showTabs=true})else aj.open(i)end end function aj.railWidth(i,j)if i.searchPill then i.searchPill.Size=
UDim2.new(1,-(j+30),0,35)end end function aj.build(i)i._searching=false i.searchPage=i:Create('ScrollingFrame',{Name=
'Search',Size=UDim2.new(1,-20,1,0),Position=UDim2.new(0.5,0,0,68),AnchorPoint=Vector2.new(0.5,0.5),BorderSizePixel=0,
BackgroundTransparency=1,AutomaticCanvasSize=Enum.AutomaticSize.Y,CanvasSize=UDim2.new(0,0,0,0),ScrollBarThickness=0,
ScrollingDirection=Enum.ScrollingDirection.Y,LayoutOrder=2000,Parent=i.elements})i:Create('UIListLayout',{Padding=UDim.
new(0,7),FillDirection=Enum.FillDirection.Vertical,VerticalAlignment=Enum.VerticalAlignment.Top,HorizontalAlignment=Enum
.HorizontalAlignment.Center,SortOrder=Enum.SortOrder.LayoutOrder,Parent=i.searchPage})i:Create('UIPadding',{PaddingTop=
UDim.new(0,if i.layout.mode=='sidebar'then 53 else 10),PaddingBottom=UDim.new(0,33),Parent=i.searchPage})i.searchEmpty=i
:Create('TextLabel',{Name='NoResults',Text=ah.t'No results',FontFace=af.brandFont(Enum.FontWeight.Medium),TextSize=15,
TextTransparency=0.6,BackgroundTransparency=1,AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0.5,0,0.55,0),Size=
UDim2.fromOffset(200,20),Visible=false,ZIndex=3,Parent=i.main},{TextColor3='ContentColor',FontFace='Font'})local j=i.
layout.mode=='sidebar'local k=if j then i.layout.chromeHeight+8 else i.layout.tabStripTop+1 i.searchPill=i:Create(
'Frame',{Name='SearchBar',AnchorPoint=Vector2.new(if j then 1 else 0.5,0),Position=UDim2.new(if j then 1 else 0.5,if j
then-15 else 0,0,k),Size=UDim2.new(1,if j then-(i.layout.railWidth+30)else-35,0,35),BackgroundColor3=Color3.fromRGB(255,
255,255),BorderSizePixel=0,ZIndex=10,BackgroundTransparency=1,Visible=false,Parent=i.main})i:Create('UICorner',{
CornerRadius=UDim.new(1,0),Parent=i.searchPill})i.searchStroke=i:Create('UIStroke',{Color=Color3.fromRGB(255,255,255),
Thickness=1,Transparency=1,Parent=i.searchPill})i.searchShadow=i:Create('UIShadow',{BlurRadius=UDim.new(0,20),Color=
Color3.fromRGB(255,255,255),ZIndex=-1,Transparency=1,Parent=i.searchPill})i.searchIcon=i:Create('ImageLabel',{Image=
'rbxassetid://'..tostring(ag.icons.search),AnchorPoint=Vector2.new(0,0.5),Position=UDim2.new(0,15,0.5,1),Size=UDim2.
fromOffset(16,16),BackgroundTransparency=1,ZIndex=10,ImageTransparency=1,Parent=i.searchPill},{ImageColor3=
'ContentColor'})i.searchInput=i:Create('TextBox',{Text='',PlaceholderText=ah.t'Search all pages',AnchorPoint=Vector2.
new(0,0.5),Position=UDim2.new(0,40,0.5,0),Size=UDim2.new(1,-110,0,18),BackgroundTransparency=1,TextSize=16,
TextXAlignment=Enum.TextXAlignment.Left,ClearTextOnFocus=false,ClipsDescendants=true,ZIndex=10,TextTransparency=1,Parent
=i.searchPill},{TextColor3='ContentColor',FontFace='Font',PlaceholderColor3='PlaceholderColor'})i:Connect(i.searchInput:
GetPropertyChangedSignal'Text',function()if i._searching then f(i,i.searchInput.Text)end end)i.searchAction=ai.new(i,{
name='Search',icon=ag.icons.search,order=4,callback=function()aj.toggle(i)end})i.searchAction.isLit=function()return i.
_searching end end return aj end)()end,[19]=function()local aa,ab,ac=a(19)local ad return(function(...)local ae={}ae.
__index=ae ae.__type='Section'local af,ag=ac(ab.Parent.Parent.utility.moveable),ac(ab.Parent.Parent.utility.locale)
function ae.new(ah,ai)ai=if typeof(ai)=='table'then ai else{}local aj=setmetatable({tab=assert(ah,
'Missing argument #1 (Tab expected)'),window=ah.window,name=ai.name or ai.Name or'Section',icon=ai.icon or ai.Icon},ae)
local ak=if#aj.tab.elements==0 then 0 else 13 aj.main=aj.window:Create('Frame',{Size=UDim2.new(1,-40,0,20+ak),
BorderSizePixel=0,Name=aj.name,BackgroundTransparency=1,Parent=aj.tab.tabPage})if ak>0 then aj.window:Create('UIPadding'
,{PaddingTop=UDim.new(0,ak),Parent=aj.main})end aj.window:Create('UIListLayout',{FillDirection=Enum.FillDirection.
Horizontal,Padding=UDim.new(0,6),SortOrder=Enum.SortOrder.LayoutOrder,VerticalAlignment=Enum.VerticalAlignment.Top,
Parent=aj.main})if aj.icon then aj.iconLabel=aj.window:Create('ImageLabel',{Image=aj.icon,Size=UDim2.fromOffset(16,16),
BorderSizePixel=0,BackgroundTransparency=1,ImageTransparency=1,Parent=aj.main},{ImageColor3='ContentColor'})end aj.title
=aj.window:Create('TextLabel',{Text=ag.t(aj.name),Size=UDim2.fromOffset(0,16),BorderSizePixel=0,BackgroundTransparency=1
,TextSize=15,AutomaticSize=Enum.AutomaticSize.X,TextXAlignment=Enum.TextXAlignment.Left,TextWrapped=true,LayoutOrder=1,
TextTransparency=1,Parent=aj.main},{TextColor3='ContentColor',FontFace='Font'})return aj end function ae._setShown(ah,ai
,aj)local ak=ah.window ak:_reveal(ah.title,{TextTransparency=if ai then 0.6 else 1},aj)if ah.iconLabel then ak:_reveal(
ah.iconLabel,{ImageTransparency=if ai then 0.65 else 1},aj)end end af(ae)return ae end)()end,[20]=function()local aa,ab,
ac=a(20)local ad return(function(...)local ae=ab.Parent.Parent.utility local af,ag,ah,ai,aj,ak,al,am,b,c=ac(ae.variables
),ac(ae.image),ac(ae.locale),ac(ab.Parent.tabSelector),ac(ab.Parent.search),{},0,0.7,0.95,TweenInfo.new(0.25,Enum.
EasingStyle.Quint,Enum.EasingDirection.Out)local function d(e)return e.layout.mode=='sidebar'and e.profile~=nil and e.
settings.showProfile and af.localPlayer~=nil end local function e(f,g)local h=af.localPlayer if not h then return end f.
profile=f:Create('Frame',{Name='Profile',AnchorPoint=Vector2.new(0.5,1),Position=UDim2.fromScale(0.5,1),Size=UDim2.new(1
,0,0,g.footerHeight),BackgroundTransparency=1,Parent=f.sidebar})f.profileContainer=f:Create('Frame',{AnchorPoint=Vector2
.new(0,0.5),Position=UDim2.new(0,g.rowInset,0.5,0),Size=UDim2.new(1,-g.rowInset,1,0),BackgroundTransparency=1,Parent=f.
profile})f.profileLayout=f:Create('UIListLayout',{Padding=UDim.new(0,10),FillDirection=Enum.FillDirection.Horizontal,
VerticalAlignment=Enum.VerticalAlignment.Center,HorizontalAlignment=Enum.HorizontalAlignment.Left,SortOrder=Enum.
SortOrder.LayoutOrder,Parent=f.profileContainer})f.profileAvatar=f:Create('ImageLabel',{Name='Avatar',Image=ag.avatar(h.
UserId,function(i)if f.profileAvatar and not f.unloaded then ag.assign(f.profileAvatar,'Image',i)end end),Size=UDim2.
fromOffset(g.avatarSize,g.avatarSize),BackgroundColor3=Color3.fromRGB(255,255,255),BorderSizePixel=0,
BackgroundTransparency=1,ImageTransparency=1,Parent=f.profileContainer})f:Create('UICorner',{CornerRadius=UDim.new(1,0),
Parent=f.profileAvatar})f.profileLabels=f:Create('Frame',{Size=UDim2.fromOffset(50,g.avatarSize),AutomaticSize=Enum.
AutomaticSize.X,BackgroundTransparency=1,LayoutOrder=1,Parent=f.profileContainer})f:Create('UIListLayout',{Padding=UDim.
new(0,2),FillDirection=Enum.FillDirection.Vertical,VerticalAlignment=Enum.VerticalAlignment.Center,HorizontalAlignment=
Enum.HorizontalAlignment.Left,SortOrder=Enum.SortOrder.LayoutOrder,Parent=f.profileLabels})f.profileName=f:Create(
'TextLabel',{Text=h.DisplayName,Size=UDim2.fromOffset(50,16),AutomaticSize=Enum.AutomaticSize.X,BackgroundTransparency=1
,TextSize=16,TextXAlignment=Enum.TextXAlignment.Left,TextTransparency=1,Parent=f.profileLabels},{TextColor3=
'TitlingColor',FontFace='Font'})f.profileSubtitle=f:Create('TextLabel',{Text='',Size=UDim2.fromOffset(50,14),
AutomaticSize=Enum.AutomaticSize.X,BackgroundTransparency=1,TextSize=14,TextXAlignment=Enum.TextXAlignment.Left,
LayoutOrder=1,Visible=false,TextTransparency=1,Parent=f.profileLabels},{TextColor3='TitlingColor',FontFace='Font'})end
function ak.build(f,g)f.sidebar=f:Create('Frame',{Name='Sidebar',AnchorPoint=Vector2.new(0,1),Position=UDim2.fromScale(0
,1),Size=UDim2.new(0,g.railWidth,1,-g.chromeHeight),BackgroundTransparency=1,Visible=false,Parent=f.main})f.tabList=f:
Create('ScrollingFrame',{Name='Tabs',Active=true,Size=UDim2.new(1,0,1,0),BackgroundTransparency=1,BorderSizePixel=0,
AutomaticCanvasSize=Enum.AutomaticSize.Y,CanvasSize=UDim2.new(0,0,0,0),ScrollBarThickness=0,ScrollBarImageTransparency=1
,ScrollingDirection=Enum.ScrollingDirection.Y,ClipsDescendants=true,Parent=f.sidebar})f:Create('UIPadding',{PaddingTop=
UDim.new(0,g.railPadding),PaddingBottom=UDim.new(0,g.railPadding),Parent=f.tabList})f.tabListLayout=f:Create(
'UIListLayout',{Padding=UDim.new(0,g.rowSpacing),FillDirection=Enum.FillDirection.Vertical,VerticalAlignment=Enum.
VerticalAlignment.Top,HorizontalAlignment=Enum.HorizontalAlignment.Center,SortOrder=Enum.SortOrder.LayoutOrder,Parent=f.
tabList})e(f,g)ak.reflowProfile(f)end function ak.reflowProfile(f)local g,h=f.layout,d(f)if f.profile then f.profile.
Visible=h end f.tabList.Size=UDim2.new(1,0,1,if h then-g.footerHeight else 0)end function ak.applyWidth(f,g)local h=f.
layout f.sidebar.Size=UDim2.new(0,g,1,-h.chromeHeight)f.elements.Size=UDim2.new(1,-g,1,-h.chromeHeight)f.bottomFade.Size
=UDim2.new(1,-g,h.fadeSize.Y.Scale,h.fadeSize.Y.Offset)aj.railWidth(f,g)local i=g<(h.railWidth::number)for j,k in f.tabs
do if not k.neglectSelector then ai.setRowCollapsed(k,i,h)end end if f.profileContainer then f.profileContainer.Position
=UDim2.new(0,if i then 0 else h.rowInset,0.5,0)f.profileContainer.Size=UDim2.new(1,if i then 0 else-h.rowInset,1,0)f.
profileLayout.HorizontalAlignment=if i then Enum.HorizontalAlignment.Center else Enum.HorizontalAlignment.Left f.
profileLabels.Visible=not i end end function ak.setProfileShown(f,g,h)if not f.profile or not f.profile.Visible then
return end local i={[f.profileAvatar]={ImageTransparency=if g then 0 else 1,BackgroundTransparency=if g then b else 1},[
f.profileName]={TextTransparency=if g then al else 1},[f.profileSubtitle]={TextTransparency=if g then am else 1}}for j,k
in i do if h then af.tweenService:Create(j,h,k):Play()else for l,m in k do j[l]=m end end end end function ak.
setProfileEnabled(f,g)if not f.profile then f.settings.showProfile=g return end if g then f.settings.showProfile=true ak
.reflowProfile(f)ak.setProfileShown(f,true,c)return end ak.setProfileShown(f,false,c)task.delay(c.Time,function()if f.
unloaded or f.settings.showProfile then return end ak.reflowProfile(f)end)f.settings.showProfile=false end function ak.
setSubtitle(f,g)if not f.profileSubtitle then return end local h=if type(g)=='string'and g~=''then ah.resolve(g)else nil
f.profileSubtitle.Text=h or''f.profileSubtitle.Visible=h~=nil end return ak end)()end,[21]=function()local aa,ab,ac=a(21
)local ad return(function(...)local ae={}ae.__index=ae ae.__type='Slider'local af=ab.Parent.Parent.utility local ag,ah,
ai,aj,ak,al,am=ac(af.variables),ac(af.functions),ac(af.odometer),ac(af.moveable),ac(af.lockable),ac(af.locale),ac(af.
HapticEngine)local function b(c)local d=0 while d<6 do local e=c*10^d if math.abs(e-math.round(e))<1e-9 then break end d
+=1 end return d end local function c(d,e,f)local g=d[1]+math.round((f-d[1])/e)*e return math.clamp(g,d[1],d[2])end
local d,e,f,g,h,i=TweenInfo.new(0.45,Enum.EasingStyle.Exponential,Enum.EasingDirection.Out),TweenInfo.new(0.3,Enum.
EasingStyle.Exponential,Enum.EasingDirection.Out),TweenInfo.new(0.3,Enum.EasingStyle.Quint,Enum.EasingDirection.Out),300
,Vector2.new(35,20),Vector2.new(41,22)local function j(k:number):UDim2 return UDim2.new(k,0,1,0)end local function k():
UDim2 return UDim2.new(1,0,0.5,0)end local function l(m:number,n:number,o:number):number return math.clamp((m-n)/o,0,1)
end function ae.new(m,n)n=if typeof(n)=='table'then n else{}local o=setmetatable({tab=assert(m,
'Missing argument #1 (Tab expected)'),window=m.window,name=n.name or n.Name or'Slider',icon=n.icon or n.Icon,description
=n.description or n.Description,forgetState=n.forgetState or n.ForgetState or m.forgetState,range=n.range or n.Range or{
0,100},increment=n.increment or n.Increment or 1,suffix=n.suffix or n.Suffix or'',callback=n.callback or n.Callback or
function()end,dragging=false,minimal=n.minimal or n.Minimal or false,_handleWidth=h.X},ae)assert(typeof(o.range)==
'table'and typeof(o.range[1])=='number'and typeof(o.range[2])=='number',
'A slider range needs two numbers, like { 0, 100 }.')if o.range[1]>o.range[2]then o.range={o.range[2],o.range[1]}end if
o.increment<=0 then o.increment=1 end o.value=if(n.value or n.Value)~=nil then(n.value or n.Value)elseif(n.currentValue
or n.CurrentValue)~=nil then(n.currentValue or n.CurrentValue)else o.range[1]o.value=c(o.range,o.increment,o.value)o.
_decimals=b(o.increment)o.flag=n.flag or n.Flag or(not o.forgetState and ah.deriveFlagFromName(o.name)or nil)o.window:
_registerControl(o)o.main=o.window:Create('Frame',{Size=UDim2.new(1,-20,0,65),BorderSizePixel=0,Name=o.name,
BackgroundColor3=Color3.fromRGB(255,255,255),BackgroundTransparency=1,Parent=o.tab.tabPage},{BackgroundTransparency=
'ElementTransparency'})o.stroke=o.window:StyleElementBody(o.main)o._lastValue=o.value if not o.minimal then o:
_buildLabel()end o.track=o.window:Create('Frame',{AnchorPoint=Vector2.new(1,0.5),Position=UDim2.new(1,-15,0.5,0),Size=
UDim2.fromOffset(222,14),BorderSizePixel=0,BackgroundTransparency=1,Parent=o.main},{BackgroundColor3='SliderBackground'}
)o.window:Create('UICorner',{CornerRadius=UDim.new(0,13),Parent=o.track})o.progress=o.window:Create('Frame',{AnchorPoint
=Vector2.new(0,0.5),Position=UDim2.fromScale(0,0.5),Size=UDim2.fromScale(0,1),BackgroundColor3=Color3.fromRGB(255,255,
255),BorderSizePixel=0,ZIndex=2,BackgroundTransparency=1,Parent=o.track})o.window:Create('UICorner',{CornerRadius=UDim.
new(0,13),Parent=o.progress})o.window:Create('UIGradient',{Offset=Vector2.new(0,0.5),Rotation=2,Transparency=
NumberSequence.new{NumberSequenceKeypoint.new(0,0.85),NumberSequenceKeypoint.new(1,0)},Parent=o.progress},{Color={
'SliderProgress',ah.toColorSequence}})o.progressGlow=o.window:CreateGlow(o.progress,'AccentColor',20,1)o.handle=o.window
:Create('Frame',{AnchorPoint=Vector2.new(0.5,0.5),Position=k(),Size=UDim2.fromOffset(h.X,h.Y),BorderSizePixel=0,ZIndex=
50,BackgroundTransparency=1,Parent=o.progress},{BackgroundColor3='SliderHandle'})o.window:Create('UICorner',{
CornerRadius=UDim.new(1,0),Parent=o.handle})o.handleGlow=o.window:CreateGlow(o.handle,Color3.fromRGB(255,255,255),10,1)o
.handleStroke=o.window:Create('UIStroke',{Transparency=1,Parent=o.handle},{Color='SliderStroke'})o.interact=o.window:
Create('TextButton',{BackgroundTransparency=1,Size=UDim2.fromScale(1,1),Text='',TextTransparency=1,ZIndex=10,Parent=o.
track})o.window:ConnectFor(o,o.main.MouseEnter,function()if not o.window:_interactive()then return end ag.tweenService:
Create(o.track,d,{BackgroundColor3=o.window.theme.SliderBackgroundHover}):Play()end)o.window:ConnectFor(o,o.main.
MouseLeave,function()ag.tweenService:Create(o.track,d,{BackgroundColor3=o.window.theme.SliderBackground}):Play()end)o.
window:ConnectFor(o,o.interact.InputBegan,function(p)if p.UserInputType==Enum.UserInputType.MouseButton1 or p.
UserInputType==Enum.UserInputType.Touch then am.click()o.dragging=true o:_setHeld(true)o:_updateFromMouse()if o.
_dragConnection then o._dragConnection:Disconnect()o._dragConnection=nil end o._dragConnection=ag.runService.
RenderStepped:Connect(function()if o.window.unloaded or not o.dragging then if o._dragConnection then o._dragConnection:
Disconnect()o._dragConnection=nil end return end o:_updateFromMouse()end)end end)o.window:ConnectFor(o,ag.
userInputService.InputEnded,function(p)if p.UserInputType==Enum.UserInputType.MouseButton1 or p.UserInputType==Enum.
UserInputType.Touch then o:_endDrag()end end)o.window:ConnectFor(o,ag.userInputService.WindowFocusReleased,function()o:
_endDrag()end)if o.description and not o.minimal then o.descriptor=ac(ab.Parent.descriptor).new(o.tab,{description=o.
description})end o.window:ConnectFor(o,o.main:GetPropertyChangedSignal'AbsoluteSize',function()if o.window.animating or(
o.window.hidden and o.window.hasShownOnce)then return end o:_applyLayout()end)o:_applyLayout()if o.minimal then o.main.
Size=UDim2.new(1,-20,0,41)o.track.AnchorPoint=Vector2.new(0.5,0.5)o.track.Position=UDim2.new(0.5,0,0.5,0)o.track.Size=
UDim2.new(1,-30,0,14)end o:_renderProgress()return o end function ae._buildLabel(m)m.container=m.window:Create('Frame',{
AnchorPoint=Vector2.new(0,0.5),Position=UDim2.new(0,20,0.5,0),Size=UDim2.fromOffset(170,33),BackgroundTransparency=1,
BorderSizePixel=0,ZIndex=5,Parent=m.main})m.containerLayout=m.window:Create('UIListLayout',{Padding=UDim.new(0,2),
VerticalAlignment=Enum.VerticalAlignment.Center,SortOrder=Enum.SortOrder.LayoutOrder,Parent=m.container})m.
titleContainer=m.window:Create('Frame',{Size=UDim2.new(1,0,0,16),BackgroundTransparency=1,BorderSizePixel=0,ZIndex=5,
Parent=m.container})m.window:Create('UIListLayout',{Padding=UDim.new(0,5),FillDirection=Enum.FillDirection.Horizontal,
VerticalAlignment=Enum.VerticalAlignment.Center,SortOrder=Enum.SortOrder.LayoutOrder,Parent=m.titleContainer})m.
titleFlex=m.window:Create('UIFlexItem',{FlexMode=Enum.UIFlexMode.None,Parent=m.titleContainer})if m.icon then m.
iconLabel=m.window:Create('ImageLabel',{Image=m.icon,Size=UDim2.fromOffset(16,16),BorderSizePixel=0,
BackgroundTransparency=1,ZIndex=5,ImageTransparency=1,Parent=m.titleContainer},{ImageColor3='ContentColor'})end m.title=
m.window:Create('TextLabel',{Text=al.t(m.name),Size=UDim2.new(1,0,0,16),BorderSizePixel=0,BackgroundTransparency=1,
TextSize=16,TextXAlignment=Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd,RichText=true,LayoutOrder=1,
ZIndex=5,TextTransparency=1,Parent=m.titleContainer},{TextColor3='ContentColor',FontFace='Font'})m.window:Create(
'UIFlexItem',{FlexMode=Enum.UIFlexMode.Shrink,Parent=m.title})m.valueHost=m.window:Create('Frame',{Size=UDim2.new(1,0,0,
16),BackgroundTransparency=1,BorderSizePixel=0,ZIndex=6,LayoutOrder=1,Parent=m.container})m.valueOdo=ai.new(m.window,m.
valueHost,{textSize=15,alignment=Enum.HorizontalAlignment.Left,transparency=1,duration=0.28})m.valueOdo:snap(m:_format(m
.value))end function ae._setMainHeight(m,n)if m._widthManaged then m.main.Size=UDim2.new(m.main.Size.X.Scale,m.main.Size
.X.Offset,0,n)else m.main.Size=UDim2.new(1,-20,0,n)end end function ae._applyLayout(m)if m.minimal then return end local
n=m.main.AbsoluteSize.X local o=if n>0 and n<g then'narrow'else'wide'if m._layoutMode==o then return end m._layoutMode=o
if o=='narrow'then m:_setMainHeight(70)m.container.AnchorPoint=Vector2.new(0,0)m.container.Position=UDim2.new(0,20,0,14)
m.container.Size=UDim2.new(1,-40,0,16)m.containerLayout.FillDirection=Enum.FillDirection.Horizontal m.titleFlex.FlexMode
=Enum.UIFlexMode.Fill m.valueHost.AutomaticSize=Enum.AutomaticSize.X m.valueHost.Size=UDim2.new(0,0,0,16)m.track.
AnchorPoint=Vector2.new(0.5,1)m.track.Position=UDim2.new(0.5,0,1,-14)m.track.Size=UDim2.new(1,-30,0,14)else m:
_setMainHeight(65)m.container.AnchorPoint=Vector2.new(0,0.5)m.container.Position=UDim2.new(0,20,0.5,0)m.container.Size=
UDim2.new(0,170,0,33)m.containerLayout.FillDirection=Enum.FillDirection.Vertical m.titleFlex.FlexMode=Enum.UIFlexMode.
None m.valueHost.AutomaticSize=Enum.AutomaticSize.None m.valueHost.Size=UDim2.new(1,0,0,16)m.track.AnchorPoint=Vector2.
new(1,0.5)m.track.Position=UDim2.new(1,-15,0.5,0)m.track.Size=UDim2.new(0,222,0,14)end end function ae._format(m,n)local
o=string.format('%.'..m._decimals..'f',n)if m.suffix~=''then return o..' '..m.suffix end return o end function ae.
_pillTravel(m)return math.max(m.track.AbsoluteSize.X,0)end function ae._renderProgress(m,n)local o=m.range[2]-m.range[1]
local p=if o~=0 then math.clamp((m.value-m.range[1])/o,0,1)else 0 local q=j(p)if n then ag.tweenService:Create(m.
progress,n,{Size=q}):Play()else m.progress.Size=q end end function ae._updateFromMouse(m)local n=m:_pillTravel()if n<=0
then return end local o=l(ag.userInputService:GetMouseLocation().X,m.track.AbsolutePosition.X,n)local p=c(m.range,m.
increment,m.range[1]+o*(m.range[2]-m.range[1]))if p~=m.value then m.value=p if m.valueOdo then m.valueOdo:snap(m:
_format(p))end m._lastValue=p m:_renderProgress(f)m:_fireCallback(p)end end function ae._endDrag(m)if not m.dragging
then return end m.dragging=false m:_setHeld(false)if m._dragConnection then m._dragConnection:Disconnect()m.
_dragConnection=nil end local n=m.range[2]-m.range[1]m.window:_siaUsed(m,'set',if n>0 then(m.value-m.range[1])/n else 0)
m.window:_persist(m)end function ae._setHeld(m,n)if not n then m:_fireCallback(m.value)end local o=if n then i else h m.
_handleWidth=o.X ag.tweenService:Create(m.handle,e,{Size=UDim2.fromOffset(o.X,o.Y),BackgroundTransparency=if n then 0.7
else 0}):Play()ag.tweenService:Create(m.handleStroke,e,{Transparency=if n then 0.6 else 1}):Play()m:_renderProgress(e)
end function ae._fireCallback(m,n)m.window:_runGuarded(m,m.callback,n,m.dragging==true)end function ae.Set(m,n,o)n=c(m.
range,m.increment,n)m.value=n if m.valueOdo then m.valueOdo:to(m:_format(n),n>=(m._lastValue or n))end m._lastValue=n m:
_renderProgress(d)if not o then m:_fireCallback(n)m.window:_persist(m)end end local m=TweenInfo.new(0.4,Enum.EasingStyle
.Exponential,Enum.EasingDirection.Out,0,false,0.35)function ae._setShown(n,o,p)local q=n.window if o then q:
_revealCommon(n,p)q:_reveal(n.track,{BackgroundTransparency=0},p)q:_reveal(n.progress,{BackgroundTransparency=0},p)q:
_reveal(n.handle,{BackgroundTransparency=0},p)if n.valueOdo then n.valueOdo:reveal(0.3,p)end q:_reveal(n.progressGlow,{
Transparency=math.max(0.55,q.theme.AccentGlow)},p,m)q:_reveal(n.handleGlow,{Transparency=0.8},p,m)else q:_hideCommon(n,p
)q:_reveal(n.track,{BackgroundTransparency=1},p)q:_reveal(n.progress,{BackgroundTransparency=1},p)q:_reveal(n.handle,{
BackgroundTransparency=1},p)if n.valueOdo then n.valueOdo:reveal(1,p)end q:_reveal(n.progressGlow,{Transparency=1},p,m)q
:_reveal(n.handleGlow,{Transparency=1},p,m)end end function ae._refreshTheme(n)ag.tweenService:Create(n.progressGlow,
TweenInfo.new(0.5,Enum.EasingStyle.Quint,Enum.EasingDirection.Out),{Transparency=math.max(0.55,n.window.theme.AccentGlow
)}):Play()end function ae._minWidth(n)if n.minimal then return 100 end local o=40 if n.icon then o+=22 end o+=ah.
textWidth(n.window.theme.Font,16,al.resolve(n.name))o+=12 o+=ah.textWidth(n.window.theme.Font,15,n:_format(n.value))
return math.max(o,160)end aj(ae)ak(ae)return ae end)()end,[22]=function()local aa,ab,ac=a(22)local ad return(function(
...)local ae={}ae.__index=ae ae.__type='Statistic'local af=ab.Parent.Parent.utility local ag,ah,ai,aj,ak,al,am=ac(af.
variables),ac(af.functions),ac(af.odometer),ac(af.moveable),ac(af.constants),ac(af.locale),ac(af.log)local b,c,d,e=ak.
statAccents,NumberSequence.new{NumberSequenceKeypoint.new(0,0.85),NumberSequenceKeypoint.new(1,0)},41,TweenInfo.new(0.6,
Enum.EasingStyle.Exponential)local function f(g)return g.fill.Keypoints[1].Value end local function g(h)if h>0 then
return string.format('+%.1f%%',h)elseif h<0 then return string.format('%.1f%%',h)else return'0%'end end local function h
(i)if typeof(i)~='number'then return tostring(i)end local j=math.round(math.abs(i))local k=string.format('%.0f',j)local
l=k:reverse():gsub('%d%d%d','%0,'):reverse()if l:sub(1,1)==','then l=l:sub(2)end return if i<0 and j~=0 then'-'..l else
l end local function i(j)local k=math.round(j)if k>0 then return'+'..h(k)elseif k<0 then return h(k)else return'0'end
end function ae.new(j,k)k=if typeof(k)=='table'then k else{}local l=setmetatable({tab=assert(j,
'Missing argument #1 (Tab expected)'),window=j.window,name=k.name or k.Name or'Statistic',icon=k.icon or k.Icon,
description=k.description or k.Description,value=if(k.value or k.Value)~=nil then(k.value or k.Value)else 0,_hasValue=(k
.value or k.Value)~=nil,numberEasing=if(k.numberEasing~=nil)then k.numberEasing elseif k.NumberEasing~=nil then k.
NumberEasing else true,changeMode=k.changeMode or k.ChangeMode or'percentage',changeBaseline=k.changeBaseline or k.
ChangeBaseline or'previous',prefix=k.prefix or k.Prefix or'',suffix=k.suffix or k.Suffix or'',compact=k.compact or k.
Compact or j.compact or false,display=(k.display or k.Display or'value'),_initialValue=if(k.value or k.Value)~=nil then(
k.value or k.Value)else nil,_lastChange=0},ae)if l.compact then l:_buildCompact()else l:_buildFull()end if l.description
then if l.compact then am.warn(`Rayfield: a compact stat has no room for a description, ignoring it on '{l.name}'.`)else
l.descriptor=ac(ab.Parent.descriptor).new(l.tab,{description=l.description})end end return l end function ae._buildFull(
j)local k=j.window j.main=k:Create('Frame',{Size=UDim2.new(1,-20,0,90),BorderSizePixel=0,Name=j.name,ZIndex=5,
BackgroundTransparency=1,Parent=j.tab.tabPage},{BackgroundColor3='StatBackground',BackgroundTransparency=
'ElementTransparency'})k:Create('UICorner',{Parent=j.main},{CornerRadius='ElementCornerRadius'})j.stroke=k:Create(
'UIStroke',{Transparency=1,Color=Color3.fromRGB(255,255,255),Parent=j.main},{Transparency='ElementStrokeTransparency'})j
.strokeGradient=k:Create('UIGradient',{Rotation=2,Offset=Vector2.new(0,0.5),Color=b.neutral.stroke,Transparency=c,Parent
=j.stroke})j.titleContainer=k:Create('Frame',{Size=UDim2.new(1,-40,0,32),Position=UDim2.fromOffset(20,15),
BorderSizePixel=0,LayoutOrder=-1,BackgroundTransparency=1,ZIndex=5,Parent=j.main})j.gradientContainer=k:Create('Frame',{
Size=UDim2.fromScale(1,1),Position=UDim2.fromOffset(0,0),BorderSizePixel=0,BackgroundTransparency=1,BackgroundColor3=
Color3.fromRGB(255,255,255),ZIndex=5,Parent=j.main})j.glow=k:CreateGlow(j.main,f(b.neutral),13,1)j.title=k:Create(
'TextLabel',{Text=al.t(j.name),Size=UDim2.fromOffset(300,19),BorderSizePixel=0,BackgroundTransparency=1,TextSize=19,
TextXAlignment=Enum.TextXAlignment.Left,TextWrapped=true,LayoutOrder=1,ZIndex=10,TextTransparency=1,Parent=j.
titleContainer},{TextColor3='ContentColor',FontFace='TitleFont'})j.mainGradient=k:Create('UIGradient',{Rotation=2,Offset
=Vector2.new(0,0.5),Color=b.neutral.fill,Transparency=c,Parent=j.gradientContainer})k:Create('UICorner',{Parent=j.
gradientContainer},{CornerRadius='ElementCornerRadius'})if j.icon then j.iconLabel=k:Create('ImageLabel',{Image=j.icon,
Size=UDim2.fromOffset(32,32),BorderSizePixel=0,BackgroundTransparency=1,ZIndex=10,ImageTransparency=1,Parent=j.
titleContainer},{ImageColor3='ContentColor'})end j.containerLayout=k:Create('UIListLayout',{Padding=UDim.new(0,8),
FillDirection=Enum.FillDirection.Horizontal,VerticalAlignment=Enum.VerticalAlignment.Center,HorizontalAlignment=Enum.
HorizontalAlignment.Left,SortOrder=Enum.SortOrder.LayoutOrder,Parent=j.titleContainer})j.valueHost=k:Create('Frame',{
AnchorPoint=Vector2.new(0,1),Position=UDim2.new(0,20,1,-15),Size=UDim2.fromOffset(200,20),BackgroundTransparency=1,
BorderSizePixel=0,ZIndex=10,Parent=j.main})j.changeHost=k:Create('Frame',{AnchorPoint=Vector2.new(1,1),Position=UDim2.
new(1,-20,1,-15),Size=UDim2.fromOffset(200,15),BackgroundTransparency=1,BorderSizePixel=0,ZIndex=10,Parent=j.main})j.
valueOdo=ai.new(k,j.valueHost,{textSize=20,alignment=Enum.HorizontalAlignment.Left,transparency=1})j.valueOdo:snap(j:
_formatValue(j.value))j.changeOdo=ai.new(k,j.changeHost,{textSize=15,alignment=Enum.HorizontalAlignment.Right,
transparency=1})j.changeOdo:snap(j:_formatChange(0))j._accentGradients={j.strokeGradient,j.mainGradient}end function ae.
_buildCompact(j)local k,l=j.window,j.tab.compact or false j.main=k:Create('Frame',{Name=j.name,Size=if l then UDim2.
fromOffset(0,d)else UDim2.new(1,-20,0,d),AutomaticSize=if l then Enum.AutomaticSize.X else Enum.AutomaticSize.None,
ClipsDescendants=true,BorderSizePixel=0,ZIndex=5,BackgroundTransparency=1,Parent=j.tab.tabPage},{BackgroundColor3=
'StatBackground',BackgroundTransparency='ElementTransparency'})k:Create('UICorner',{Parent=j.main},{CornerRadius=
'ElementCornerRadius'})j.stroke=k:Create('UIStroke',{Transparency=1,Color=Color3.fromRGB(255,255,255),Parent=j.main},{
Transparency='ElementStrokeTransparency'})j.strokeGradient=k:Create('UIGradient',{Rotation=2,Offset=Vector2.new(0,0.5),
Color=b.neutral.stroke,Transparency=c,Parent=j.stroke})if l then k:Create('UIFlexItem',{FlexMode=Enum.UIFlexMode.Fill,
Parent=j.main})end k:Create('UIListLayout',{FillDirection=Enum.FillDirection.Horizontal,VerticalAlignment=Enum.
VerticalAlignment.Center,HorizontalFlex=Enum.UIFlexAlignment.Fill,Parent=j.main})j.card=k:Create('Frame',{AutomaticSize=
Enum.AutomaticSize.X,Size=UDim2.fromOffset(0,d),BackgroundColor3=Color3.fromRGB(255,255,255),BorderSizePixel=0,ZIndex=5,
BackgroundTransparency=1,Parent=j.main})k:Create('UICorner',{Parent=j.card},{CornerRadius='ElementCornerRadius'})j.
mainGradient=k:Create('UIGradient',{Rotation=2,Offset=Vector2.new(0,0.5),Color=b.neutral.fill,Transparency=c,Parent=j.
card})k:Create('UIPadding',{PaddingLeft=UDim.new(0,15),PaddingRight=UDim.new(0,15),Parent=j.card})k:Create(
'UIListLayout',{FillDirection=Enum.FillDirection.Horizontal,VerticalAlignment=Enum.VerticalAlignment.Center,
HorizontalFlex=Enum.UIFlexAlignment.SpaceBetween,Padding=UDim.new(0,10),Parent=j.card})j.titleContainer=k:Create('Frame'
,{AutomaticSize=Enum.AutomaticSize.X,Size=UDim2.fromOffset(0,16),BackgroundTransparency=1,BorderSizePixel=0,LayoutOrder=
0,ZIndex=6,Parent=j.card})k:Create('UIFlexItem',{FlexMode=Enum.UIFlexMode.Shrink,Parent=j.titleContainer})k:Create(
'UIListLayout',{Padding=UDim.new(0,6),FillDirection=Enum.FillDirection.Horizontal,VerticalAlignment=Enum.
VerticalAlignment.Center,HorizontalAlignment=Enum.HorizontalAlignment.Left,SortOrder=Enum.SortOrder.LayoutOrder,Parent=j
.titleContainer})if j.icon then j.iconLabel=k:Create('ImageLabel',{Image=j.icon,Size=UDim2.fromOffset(20,20),
BorderSizePixel=0,BackgroundTransparency=1,LayoutOrder=0,ZIndex=6,ImageTransparency=1,Parent=j.titleContainer},{
ImageColor3='ContentColor'})end j.title=k:Create('TextLabel',{Text=al.t(j.name),Size=UDim2.fromOffset(0,16),
AutomaticSize=Enum.AutomaticSize.X,BorderSizePixel=0,BackgroundTransparency=1,TextSize=16,TextXAlignment=Enum.
TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd,LayoutOrder=1,ZIndex=6,TextTransparency=1,Parent=j.
titleContainer},{TextColor3='ContentColor',FontFace='Font'})k:Create('UIFlexItem',{FlexMode=Enum.UIFlexMode.Shrink,
Parent=j.title})j.readoutHost=k:Create('Frame',{AutomaticSize=Enum.AutomaticSize.X,Size=UDim2.fromOffset(0,18),
BackgroundTransparency=1,BorderSizePixel=0,LayoutOrder=1,ZIndex=6,Parent=j.card})j.readoutOdo=ai.new(k,j.readoutHost,{
textSize=17,alignment=Enum.HorizontalAlignment.Right,transparency=1})j.readoutOdo:snap(j.display=='change'and j:
_formatChange(0)or j:_formatValue(j.value))j._accentGradients={j.strokeGradient,j.mainGradient}end function ae.
_setAccent(j,k,l)local m=b[k]j.strokeGradient.Color=m.stroke j.mainGradient.Color=m.fill if j.glow then j.glow.Color=f(m
)end local n,o=if l==1 then 14 elseif l==-1 then-10 else 2,if l==1 then Vector2.new(0.04,0.5)elseif l==-1 then Vector2.
new(-4E-2,0.5)else Vector2.new(0,0.5)for p,q in j._accentGradients do ag.tweenService:Create(q,e,{Rotation=n,Offset=o}):
Play()end end function ae._formatValue(j,k)return j.prefix..h(k)..j.suffix end function ae._formatChange(j,k)if j.
changeMode=='absolute'then return i(k)else return g(k)end end function ae._showValue(j,k,l,m,n)if j.numberEasing and not
n then k:to(j:_formatValue(l),l>=m)else k:snap(j:_formatValue(l))end end function ae._updateFullReadouts(j,k,l,m,n,o,p)j
:_showValue(j.valueOdo,k,l,p)if o then j.changeOdo:snap(o)j._lastChange=0 elseif j.numberEasing and not n then j.
changeOdo:to(j:_formatChange(m),m>=j._lastChange)j._lastChange=m else j.changeOdo:snap(j:_formatChange(m or 0))j.
_lastChange=m or 0 end end function ae._updateCompactReadout(j,k,l,m,n,o,p)if j.display=='change'then if o then j.
readoutOdo:snap(o)j._lastChange=0 elseif j.numberEasing and not n then j.readoutOdo:to(j:_formatChange(m),m>=j.
_lastChange)j._lastChange=m else j.readoutOdo:snap(j:_formatChange(m or 0))j._lastChange=m or 0 end else j:_showValue(j.
readoutOdo,k,l,p)end end function ae.Set(j,k)assert(typeof(k)=='number','Statistic:Set() - value must be a number, got '
..typeof(k))local l,m=j.value,not j._hasValue j.value=k j._hasValue=true if m then j._initialValue=k end local n=if j.
changeBaseline=='initial'then j._initialValue else l local o,p,q,r,s=m or n==k if o then p=0 r='neutral's=0 elseif n==0
then local t,u=if k>0 then'+'else'-',if j.changeMode=='percentage'then'\u{221e}%'else'\u{221e}'q=t..u r=if k>0 then
'positive'else'negative's=if k>0 then 1 else-1 elseif j.changeMode=='percentage'then p=((k-n)/math.abs(n))*100 s=if p>0
then 1 elseif p<0 then-1 else 0 r=if s==1 then'positive'elseif s==-1 then'negative'else'neutral'else p=k-n s=if p>0 then
1 elseif p<0 then-1 else 0 r=if s==1 then'positive'elseif s==-1 then'negative'else'neutral'end j:_setAccent(r,s)if j.
compact then j:_updateCompactReadout(k,l,p,o,q,m)else j:_updateFullReadouts(k,l,p,o,q,m)end end function ae.
ResetBaseline(j,k)local l,m,n=j.value,not j._hasValue,if typeof(k)=='number'then k else j.value j._initialValue=n j.
value=n j._hasValue=true j._lastChange=0 if j.compact then if j.display=='change'then j.readoutOdo:snap(j:_formatChange(
0))else j:_showValue(j.readoutOdo,n,l,m)end else j.changeOdo:snap(j:_formatChange(0))j:_showValue(j.valueOdo,n,l,m)end j
:_setAccent('neutral',0)end function ae._setShown(j,k,l)local m=j.window if j.compact then m:_reveal(j.main,{
BackgroundTransparency=if k then(j.window.theme.ElementTransparency or 0)else 1},l)m:_reveal(j.stroke,{Transparency=if k
then j.window.theme.ElementStrokeTransparency else 1},l)m:_reveal(j.card,{BackgroundTransparency=if k then 0 else 1},l)m
:_reveal(j.title,{TextTransparency=if k then 0 else 1},l)if j.iconLabel then m:_reveal(j.iconLabel,{ImageTransparency=if
k then 0 else 1},l)end j.readoutOdo:reveal(if k then 0 else 1,l)return end if k then m:_revealCommon(j,l)m:_reveal(j.
gradientContainer,{BackgroundTransparency=0},l)m:_reveal(j.glow,{Transparency=0.82},l)j.valueOdo:reveal(0,l)j.changeOdo:
reveal(0,l)else m:_hideCommon(j,l)m:_reveal(j.gradientContainer,{BackgroundTransparency=1},l)m:_reveal(j.glow,{
Transparency=1},l)j.valueOdo:reveal(1,l)j.changeOdo:reveal(1,l)end end function ae._minWidth(j)local k=40 if j.icon then
k+=26 end k+=ah.textWidth(j.window.theme.Font,16,al.resolve(j.name))local l=if j.display=='change'then j:_formatChange(0
)else j:_formatValue(j.value)k+=ah.textWidth(j.window.theme.Font,17,l)return k end aj(ae)return ae end)()end,[23]=
function()local aa,ab,ac=a(23)local ad return(function(...)local ae={}ae.__index=ae ae.__type='Tab'local af=ab.Parent.
Parent.utility local ag,ah,ai,aj,ak=ac(af.variables),ac(af.ordering),ac(af.HapticEngine),ac(ab.Parent.search),ac(ab.
Parent.tabSelector)local function al(am,b)for c,d in b do if d.__type=='Group'then al(am,d.elements)else am:
_unregisterControl(d)end if d.connections then for e,f in d.connections do am:Disconnect(f)end d.connections=nil end if
d._dragConnection then d._dragConnection:Disconnect()d._dragConnection=nil end if am._recordingKeybind==d then am.
_recordingKeybind=nil end if d._outsideClickConn then am:Disconnect(d._outsideClickConn)d._outsideClickConn=nil end end
end local am,b=TweenInfo.new(0.4,Enum.EasingStyle.Quint,Enum.EasingDirection.Out),TweenInfo.new(0.25,Enum.EasingStyle.
Quint,Enum.EasingDirection.Out)function ae.new(c,d)d=if typeof(d)=='table'then d else{}local e=setmetatable({window=
assert(c,'Missing argument #1 (Window expected)'),name=d.name or d.Name,icon=d.icon or d.Icon,neglectSelector=d.
neglectSelector or d.NeglectSelector or false,customOrder=d.customOrder or d.CustomOrder or 0,forgetState=d.forgetState
or d.ForgetState or false,elements={},connections={}},ae)assert(e.name or e.icon,'A tab needs a name or an icon.')if not
e.neglectSelector then ak.build(e,e.window.layout)end e.tabPage=e.window:Create('ScrollingFrame',{Name=e.name,Size=UDim2
.new(1,-20,1,0),Position=UDim2.new(0.5,0,0,68),AnchorPoint=Vector2.new(0.5,0.5),BorderSizePixel=0,BackgroundTransparency
=1,AutomaticCanvasSize=Enum.AutomaticSize.Y,CanvasSize=UDim2.new(0,0,0,0),ScrollBarThickness=0,ScrollingDirection=Enum.
ScrollingDirection.Y,LayoutOrder=e.customOrder or 0,Parent=e.window.elements})e.tabPageLayout=e.window:Create(
'UIListLayout',{Padding=UDim.new(0,7),FillDirection=Enum.FillDirection.Vertical,VerticalAlignment=Enum.VerticalAlignment
.Top,HorizontalAlignment=Enum.HorizontalAlignment.Center,SortOrder=Enum.SortOrder.LayoutOrder,Parent=e.tabPage})e.window
:Create('UIPadding',{PaddingTop=UDim.new(0,10),PaddingBottom=UDim.new(0,33),Parent=e.tabPage})if not e.neglectSelector
then table.insert(e.connections,e.window:Connect(e.topbarItemInteract.MouseButton1Click,function()ai.click()e:Select()
end))table.insert(e.connections,e.window:Connect(e.topbarItemInteract.MouseEnter,function()if not e.window:_interactive(
)then return end if e.window.selectedTab~=e then e:_applyVisual('hover',b)e:_spinGradients()end end))table.insert(e.
connections,e.window:Connect(e.topbarItemInteract.MouseLeave,function()if e.window.selectedTab~=e then e:_applyVisual(
'unselected',b)end end))end return e end function ae._applyVisual(c,d,e)if c.neglectSelector or not c.topbarItem then
return end local f=ak.states[c.window.layout.mode][d]if not f then return end ak.applyVisual(c,f,e)end function ae.
_spinGradients(c)if c.neglectSelector then return end local d=TweenInfo.new(0.7,Enum.EasingStyle.Quint,Enum.
EasingDirection.Out)for e,f in{c.topbarItemGradient,c.topbarItemStrokeGradient}do f.Rotation=-270 ag.tweenService:
Create(f,d,{Rotation=90}):Play()end end function ae.Select(c,d)if c.window._sia then c.window._sia:tab(table.find(c.
window.tabs,c)or 0)end if c.window._searching then aj.close(c.window,{showTabs=true,jumpTo=false})end c.window.
selectedTab=c c.window:_jumpTo(c.tabPage)local e=d or not c.window:_interactive()if not c.neglectSelector and not e then
c:_applyVisual('selected',am)end for f,g in c.window.tabs do if g~=c.window.selectedTab then g:Deselect(e)end end if c~=
c.window.rfSettings and c.window.settingsAction and not e then ag.tweenService:Create(c.window.settingsAction.iconLabel,
TweenInfo.new(0.25,Enum.EasingStyle.Quint,Enum.EasingDirection.Out),{ImageTransparency=0.6}):Play()end end function ae.
Deselect(c,d)if not c.neglectSelector and not d then c:_applyVisual('unselected',am)end end function ae._register(c,d,e)
table.insert(c.elements,d)if e then c.window:_siaElement(d,e)end ah(d,#c.elements*10)c.window:_restoreLate(d)if not c.
window.hidden then d:_setShown(true,true)end return d end function ae.CreateButton(c,d)return c:_register(ac(ab.Parent.
button).new(c,d),'button')end function ae.CreateToggle(c,d)return c:_register(ac(ab.Parent.toggle).new(c,d),'toggle')end
function ae.CreateSwitch(c,d)return c:CreateToggle(d)end function ae.CreateSection(c,d)local e=c:_register(ac(ab.Parent.
section).new(c,d))if c.window._sia then c.window._sia:section(c.window:_siaTab(c),d and(d.name or d.Name))end return e
end function ae.CreateText(c,d)return c:_register(ac(ab.Parent.text).new(c,d))end function ae.CreateDivider(c,d)return c
:_register(ac(ab.Parent.divider).new(c,d))end function ae.CreateProgress(c,d)return c:_register(ac(ab.Parent.progress).
new(c,d))end function ae.CreateConsole(c,d)return c:_register(ac(ab.Parent.console).new(c,d))end function ae.CreateStat(
c,d)return c:_register(ac(ab.Parent.stat).new(c,d))end function ae.CreateSlider(c,d)return c:_register(ac(ab.Parent.
slider).new(c,d),'slider')end function ae.CreateDropdown(c,d)return c:_register(ac(ab.Parent.dropdown).new(c,d),
'dropdown')end function ae.CreateInput(c,d)return c:_register(ac(ab.Parent.input).new(c,d),'input')end function ae.
CreateKeybind(c,d)return c:_register(ac(ab.Parent.keybind).new(c,d),'keybind')end function ae.CreateColorPicker(c,d)
return c:_register(ac(ab.Parent.colorpicker).new(c,d),'colorpicker')end function ae.CreateGroup(c,d)return c:_register(
ac(ab.Parent.group).new(c,d))end function ae._moveElement(c,d,e)local f=table.find(c.elements,d)if not f then return end
table.remove(c.elements,f)e=math.clamp(e,1,#c.elements+1)table.insert(c.elements,e,d)for g,h in c.elements do ah(h,g*10)
end end function ae.Remove(c)local d=c.window if d._searching then aj.close(d,{showTabs=true,jumpTo=d.selectedTab and d.
selectedTab.tabPage})end local e=table.find(d.tabs,c)if e then table.remove(d.tabs,e)end if d.selectedTab==c then d.
selectedTab=nil for f,g in ipairs(d.tabs)do if not g.neglectSelector then g:Select()break end end end al(d,c.elements)
for f,g in c.connections do d:Disconnect(g)end c.connections={}if c.topbarItem then d:DestroySubtree(c.topbarItem)end if
c.tabPage then d:DestroySubtree(c.tabPage)end c.topbarItem=nil c.tabPage=nil c.elements={}end return ae end)()end,[24]=
function()local aa,ab,ac=a(24)local ad return(function(...)local ae={}ae.__index=ae ae.__type='TabSection'local af,ag,ah
,ai,aj=ac(ab.Parent.Parent.utility.locale),ac(ab.Parent.Parent.utility.log),20,6,3 local function ak(al)for am,b in al.
tabs do if not b.neglectSelector then return true end end return#al.tabSections>0 end function ae.new(al,am)am=if
typeof(am)=='table'then am else{}local b=setmetatable({window=assert(al,'Missing argument #1 (Window expected)'),name=am
.name or am.Name or'Section',icon=am.icon or am.Icon},ae)if al.layout.mode~='sidebar'then if not al._warnedTabSection
then al._warnedTabSection=true ag.warn
[[Rayfield: Window:CreateSection needs the sidebar layout; it does nothing on the top strip.]]end b.inert=true return b
end b.main=al:Create('Frame',{Name=b.name,Size=UDim2.new(1,-ah*2,0,0),AutomaticSize=Enum.AutomaticSize.Y,
BackgroundTransparency=1,BorderSizePixel=0,Visible=false,Parent=al.tabList})b.padding=al:Create('UIPadding',{PaddingTop=
UDim.new(0,if ak(al)then ai else 0),PaddingBottom=UDim.new(0,aj),Parent=b.main})al:Create('UIListLayout',{FillDirection=
Enum.FillDirection.Horizontal,Padding=UDim.new(0,6),SortOrder=Enum.SortOrder.LayoutOrder,HorizontalAlignment=Enum.
HorizontalAlignment.Left,VerticalAlignment=Enum.VerticalAlignment.Top,Parent=b.main})if b.icon then b.iconLabel=al:
Create('ImageLabel',{Image=b.icon,Size=UDim2.fromOffset(16,16),BackgroundTransparency=1,BorderSizePixel=0,LayoutOrder=0,
ImageTransparency=1,Parent=b.main},{ImageColor3='ContentColor'})end b.title=al:Create('TextLabel',{Text=af.t(b.name),
Size=UDim2.fromOffset(0,15),AutomaticSize=Enum.AutomaticSize.X,BackgroundTransparency=1,BorderSizePixel=0,TextSize=15,
TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Bottom,TextWrapped=true,LayoutOrder=1,
TextTransparency=1,Parent=b.main},{TextColor3='ContentColor',FontFace='Font'})return b end function ae._setShown(al,am,b
)if not al.main then return end local c=al.window c:_reveal(al.title,{TextTransparency=if am then 0.6 else 1},b)if al.
iconLabel then c:_reveal(al.iconLabel,{ImageTransparency=if am then 0.65 else 1},b)end end function ae._setVisible(al,am
)if al.main then al.main.Visible=am end end function ae.Remove(al)local am=table.find(al.window.tabSections,al)if am
then table.remove(al.window.tabSections,am)end al.window:DestroySubtree(al.main)al.main=nil end return ae end)()end,[25]
=function()local aa,ab,ac=a(25)local ad return(function(...)local ae=ab.Parent.Parent.utility local af,ag,ah,ai=ac(ae.
variables),ac(ae.functions),ac(ae.locale),{}local function aj(ak:string?):string if type(ak)~='string'or ak==''then
return'?'end local al=utf8.offset(ak,2)local am=if al then string.sub(ak,1,al-1)else ak return string.upper(am)end ai.
states={top={selected={background=0,stroke=0,content=0},hover={background=0.4,stroke=0.3,content=0.3},unselected={
background=0.8,stroke=0.65,content=0.5},hidden={background=1,stroke=1,content=1}},sidebar={selected={background=0.4,
stroke=0.5,content=0,shadow=0.8},hover={background=0.7,stroke=0.8,content=0.3,shadow=1},unselected={background=1,stroke=
1,content=0.5,shadow=1},hidden={background=1,stroke=1,content=1,shadow=1}}}local function ak(al,am,b)al.
topbarItemGradient=al.window:Create('UIGradient',{Rotation=90,Parent=am},{Color={'TabBackground',ag.toColorSequence}})al
.topbarItemStrokeGradient=al.window:Create('UIGradient',{Rotation=90,Parent=b},{Color={'TabStroke',ag.toColorSequence}})
end local function al(am,b,c)if c and not am.icon then am.topbarItemInitial=am.window:Create('TextLabel',{Text=aj(am.
name),Size=UDim2.fromOffset(b,b),BorderSizePixel=0,BackgroundTransparency=1,TextSize=b-4,TextXAlignment=Enum.
TextXAlignment.Center,TextYAlignment=Enum.TextYAlignment.Center,Visible=false,TextTransparency=1,Parent=am.
topbarItemContainer},{TextColor3='TabColor',FontFace='Font'})end if am.icon then am.topbarItemIcon=am.window:Create(
'ImageLabel',{Image=am.icon,Size=UDim2.fromOffset(b,b),BorderSizePixel=0,BackgroundTransparency=1,ImageTransparency=1,
Parent=am.topbarItemContainer},{ImageColor3='TabColor'})end if am.name then am.topbarItemTitle=am.window:Create(
'TextLabel',{Text=ah.t(am.name),Size=UDim2.fromOffset(0,16),BorderSizePixel=0,BackgroundTransparency=1,TextSize=16,
AutomaticSize=Enum.AutomaticSize.XY,TextXAlignment=Enum.TextXAlignment.Left,TextWrapped=true,LayoutOrder=1,
TextTransparency=1,Parent=am.topbarItemContainer},{TextColor3='TabColor',FontFace='Font'})end end local function am(b)b.
topbarItem=b.window:Create('Frame',{Name=b.name,Size=UDim2.fromOffset(0,34),AutomaticSize=Enum.AutomaticSize.X,
BackgroundColor3=Color3.fromRGB(255,255,255),BorderSizePixel=0,BackgroundTransparency=1,Visible=false,LayoutOrder=b.
customOrder or 0,Parent=b.window.tabList})b.topbarItemInteract=b.window:Create('TextButton',{Active=false,
BackgroundTransparency=1,Size=UDim2.fromScale(1,1),BorderSizePixel=0,Text='',TextTransparency=1,Parent=b.topbarItem})b.
window:Create('UICorner',{Parent=b.topbarItem},{CornerRadius='PillCornerRadius'})b.topbarItemStroke=b.window:Create(
'UIStroke',{ApplyStrokeMode=Enum.ApplyStrokeMode.Border,Color=Color3.fromRGB(255,255,255),Transparency=1,Parent=b.
topbarItem})ak(b,b.topbarItem,b.topbarItemStroke)b.topbarItemContainer=b.window:Create('Frame',{Size=UDim2.fromOffset(0,
34),AutomaticSize=Enum.AutomaticSize.X,BackgroundTransparency=1,BorderSizePixel=0,Parent=b.topbarItem})b.window:Create(
'UIPadding',{PaddingLeft=UDim.new(0,13),PaddingRight=UDim.new(0,14),Parent=b.topbarItemContainer})b.topbarItemLayout=b.
window:Create('UIListLayout',{Padding=UDim.new(0,6),FillDirection=Enum.FillDirection.Horizontal,VerticalAlignment=Enum.
VerticalAlignment.Center,HorizontalAlignment=Enum.HorizontalAlignment.Center,SortOrder=Enum.SortOrder.LayoutOrder,Parent
=b.topbarItemContainer})al(b,16,false)end local function b(c,d)c.topbarItem=c.window:Create('Frame',{Name=c.name,Size=
UDim2.new(1,-d.rowInset*2,0,d.rowHeight),BackgroundColor3=Color3.fromRGB(255,255,255),BorderSizePixel=0,
BackgroundTransparency=1,Visible=false,LayoutOrder=c.customOrder or 0,Parent=c.window.tabList})c.topbarItemInteract=c.
window:Create('TextButton',{Active=false,BackgroundTransparency=1,Size=UDim2.fromScale(1,1),BorderSizePixel=0,Text='',
TextTransparency=1,Parent=c.topbarItem})c.window:Create('UICorner',{CornerRadius=UDim.new(0,d.rowCornerRadius),Parent=c.
topbarItem})c.topbarItemStroke=c.window:Create('UIStroke',{ApplyStrokeMode=Enum.ApplyStrokeMode.Border,Color=Color3.
fromRGB(255,255,255),Transparency=1,Parent=c.topbarItem})ak(c,c.topbarItem,c.topbarItemStroke)c.topbarItemShadow=c.
window:Create('UIShadow',{BlurRadius=UDim.new(0,20),Color=Color3.fromRGB(255,255,255),Offset=UDim2.new(0,0,0,-15),Spread
=UDim2.new(0,10,0,-30),ZIndex=-1,Transparency=1,Parent=c.topbarItem})c.topbarItemContainer=c.window:Create('Frame',{Size
=UDim2.new(1,-d.rowPadding,0,24),Position=UDim2.new(0,d.rowPadding,0.5,0),AnchorPoint=Vector2.new(0,0.5),
BackgroundTransparency=1,BorderSizePixel=0,Parent=c.topbarItem})c.topbarItemLayout=c.window:Create('UIListLayout',{
Padding=UDim.new(0,d.rowContentSpacing),FillDirection=Enum.FillDirection.Horizontal,VerticalAlignment=Enum.
VerticalAlignment.Center,HorizontalAlignment=Enum.HorizontalAlignment.Left,SortOrder=Enum.SortOrder.LayoutOrder,Parent=c
.topbarItemContainer})al(c,d.rowIconSize,true)end function ai.build(c,d)if d.mode=='sidebar'then b(c,d)else am(c)end end
function ai.setRowCollapsed(c,d,e)if e.mode~='sidebar'or not c.topbarItem then return end if c.topbarItemTitle then c.
topbarItemTitle.Visible=not d end if c.topbarItemInitial then c.topbarItemInitial.Visible=d end local f=if d then 0 else
e.rowPadding c.topbarItemContainer.Size=UDim2.new(1,-f,0,24)c.topbarItemContainer.Position=UDim2.new(0,f,0.5,0)c.
topbarItemLayout.HorizontalAlignment=if d then Enum.HorizontalAlignment.Center else Enum.HorizontalAlignment.Left end
function ai.applyVisual(c,d,e)local f={[c.topbarItem]={BackgroundTransparency=d.background},[c.topbarItemStroke]={
Transparency=d.stroke}}if c.topbarItemIcon then f[c.topbarItemIcon]={ImageTransparency=d.content}end if c.
topbarItemTitle then f[c.topbarItemTitle]={TextTransparency=d.content}end if c.topbarItemInitial then f[c.
topbarItemInitial]={TextTransparency=d.content}end if c.topbarItemShadow and d.shadow then f[c.topbarItemShadow]={
Transparency=d.shadow}end for g,h in f do if e then af.tweenService:Create(g,e,h):Play()else for i,j in h do g[i]=j end
end end end return ai end)()end,[26]=function()local aa,ab,ac=a(26)local ad return(function(...)local ae={}ae.__index=ae
ae.__type='Tag'local af=ab.Parent.Parent.utility local ag,ah,ai,aj,ak=ac(af.variables),ac(af.functions),ac(af.image),
Color3.fromRGB(255,175,15),TweenInfo.new(0.25,Enum.EasingStyle.Quint,Enum.EasingDirection.Out)function ae.new(al,am)am=
if typeof(am)=='table'then am else{}local b=setmetatable({window=assert(al,'Missing argument #1 (Window expected)'),text
=am.text or am.Text or am.title or am.Title,icon=am.icon or am.Icon,color=am.color or am.Color or aj},ae)assert(b.icon
or(b.text and b.text~=''),'A Tag requires an icon, text, or both.')b.main=b.window:Create('Frame',{Name='Tag',Size=UDim2
.fromOffset(10,24),AutomaticSize=Enum.AutomaticSize.X,BackgroundColor3=b.color,BorderSizePixel=0,LayoutOrder=am.order or
am.Order or 0,BackgroundTransparency=1,Parent=b.window.tagContainer})b.window:Create('UICorner',{CornerRadius=UDim.new(1
,0),Parent=b.main})b.window:Create('UIPadding',{PaddingLeft=UDim.new(0,10),PaddingRight=UDim.new(0,10),Parent=b.main})b.
window:Create('UIListLayout',{Padding=UDim.new(0,5),FillDirection=Enum.FillDirection.Horizontal,VerticalAlignment=Enum.
VerticalAlignment.Center,SortOrder=Enum.SortOrder.LayoutOrder,Parent=b.main})local c=ah.contrastColor(b.color)b.
iconLabel=b.window:Create('ImageLabel',{Name='Icon',Image=b.icon or'',ImageColor3=c,Size=UDim2.fromOffset(16,16),
BackgroundTransparency=1,Visible=b.icon~=nil,ZIndex=5,ImageTransparency=1,Parent=b.main})b.title=b.window:Create(
'TextLabel',{Name='Title',AnchorPoint=Vector2.new(0,0.5),Size=UDim2.fromOffset(10,15),AutomaticSize=Enum.AutomaticSize.X
,BackgroundTransparency=1,Text=b.text or'',TextColor3=c,TextSize=15,TextXAlignment=Enum.TextXAlignment.Left,TextWrapped=
true,RichText=true,Visible=b.text~=nil and b.text~='',LayoutOrder=1,ZIndex=5,TextTransparency=1,Parent=b.main},{FontFace
='Font'})b.window.tagContainer.Visible=true if not b.window.hidden then b:_setShown(true,ak)end return b end function ae
._setShown(al,am,b)local c,d=if am then 0 else 1,if typeof(b)=='TweenInfo'then b elseif b then ak else nil if d then ag.
tweenService:Create(al.main,d,{BackgroundTransparency=c}):Play()ag.tweenService:Create(al.iconLabel,d,{ImageTransparency
=c}):Play()ag.tweenService:Create(al.title,d,{TextTransparency=c}):Play()else al.main.BackgroundTransparency=c al.
iconLabel.ImageTransparency=c al.title.TextTransparency=c end end function ae.SetColor(al,am)al.color=am local b=ah.
contrastColor(am)ag.tweenService:Create(al.main,ak,{BackgroundColor3=am}):Play()ag.tweenService:Create(al.iconLabel,ak,{
ImageColor3=b}):Play()ag.tweenService:Create(al.title,ak,{TextColor3=b}):Play()end function ae.SetText(al,am)al.text=am
al.title.Text=am or''al.title.Visible=am~=nil and am~=''end function ae.SetIcon(al,am)al.icon=am ai.assign(al.iconLabel,
'Image',am)al.iconLabel.Visible=am~=nil end function ae.Set(al,am)if am.color or am.Color then al:SetColor(am.color or
am.Color)end if am.text or am.Text or am.title or am.Title then al:SetText(am.text or am.Text or am.title or am.Title)
end if am.icon~=nil or am.Icon~=nil then al:SetIcon(am.icon or am.Icon)end end function ae.Remove(al)al.window:
DestroySubtree(al.main)local am=table.find(al.window.tags,al)if am then table.remove(al.window.tags,am)end if#al.window.
tags==0 then al.window.tagContainer.Visible=false end end return ae end)()end,[27]=function()local aa,ab,ac=a(27)local
ad return(function(...)local ae={}ae.__index=ae ae.__type='Text'local af,ag,ah,ai,aj=ac(ab.Parent.Parent.utility.
moveable),ac(ab.Parent.Parent.utility.locale),16,14,0.45 function ae.new(ak,al)al=if typeof(al)=='table'then al else{}
local am=setmetatable({tab=assert(ak,'Missing argument #1 (Tab expected)'),window=ak.window,name=tostring(al.name or al.
Name or''),text=tostring(al.text or al.Text or''),icon=al.icon or al.Icon},ae)am.main=am.window:Create('Frame',{Size=
UDim2.new(1,-20,0,0),AutomaticSize=Enum.AutomaticSize.Y,BorderSizePixel=0,Name=if am.name~=''then am.name else'Text',
BackgroundColor3=Color3.fromRGB(255,255,255),BackgroundTransparency=1,Parent=am.tab.tabPage},{BackgroundTransparency=
'ElementTransparency'})am.stroke=am.window:StyleElementBody(am.main)am.window:Create('UIPadding',{PaddingTop=UDim.new(0,
14),PaddingBottom=UDim.new(0,14),PaddingLeft=UDim.new(0,20),PaddingRight=UDim.new(0,20),Parent=am.main})am.window:
Create('UIListLayout',{Padding=UDim.new(0,6),SortOrder=Enum.SortOrder.LayoutOrder,Parent=am.main})am.titleRow=am.window:
Create('Frame',{Name='Title',Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,BorderSizePixel=0,
BackgroundTransparency=1,LayoutOrder=1,Parent=am.main})am.window:Create('UIListLayout',{FillDirection=Enum.FillDirection
.Horizontal,Padding=UDim.new(0,6),SortOrder=Enum.SortOrder.LayoutOrder,VerticalAlignment=Enum.VerticalAlignment.Top,
Parent=am.titleRow})if am.icon then am.iconLabel=am.window:Create('ImageLabel',{Image=am.icon,Size=UDim2.fromOffset(16,
16),BorderSizePixel=0,BackgroundTransparency=1,ImageTransparency=1,Parent=am.titleRow},{ImageColor3='ContentColor'})end
am.title=am.window:Create('TextLabel',{Text=ag.t(am.name),Size=UDim2.new(1,if am.icon then-22 else 0,0,0),AutomaticSize=
Enum.AutomaticSize.Y,BorderSizePixel=0,BackgroundTransparency=1,RichText=true,TextSize=ah,TextWrapped=true,
TextXAlignment=Enum.TextXAlignment.Left,LayoutOrder=1,TextTransparency=1,Parent=am.titleRow},{TextColor3='TitlingColor',
FontFace='Font'})am.body=am.window:Create('TextLabel',{Text=ag.t(am.text),Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.
AutomaticSize.Y,BorderSizePixel=0,BackgroundTransparency=1,RichText=true,TextSize=ai,TextWrapped=true,TextXAlignment=
Enum.TextXAlignment.Left,LayoutOrder=2,TextTransparency=1,Parent=am.main},{TextColor3='ContentColor',FontFace='Font'})am
:_applyPresence()return am end function ae._applyPresence(ak)ak.titleRow.Visible=ak.name~=''or ak.icon~=nil ak.body.
Visible=ak.text~=''end function ae.Set(ak,al)ak.text=tostring(al)ak.window:_bindLocale(ak.body,'Text',ak.text)ak:
_applyPresence()end function ae.SetTitle(ak,al)ak.name=tostring(al)ak.window:_bindLocale(ak.title,'Text',ak.name)ak:
_applyPresence()end function ae._setShown(ak,al,am)if al then ak.window:_revealCommon(ak,am)else ak.window:_hideCommon(
ak,am)end ak.window:_reveal(ak.body,{TextTransparency=if al then aj else 1},am)end af(ae)return ae end)()end,[28]=
function()local aa,ab,ac=a(28)local ad return(function(...)local ae={}ae.__index=ae ae.__type='Toast'local af=ab.Parent.
Parent.utility local ag,ah,ai,aj,ak,al,am,b,c,d,e,f,g,h,i,j,k,l,m,n,o,p,q,r=ac(af.variables),ac(af.functions),ac(af.
constants),ac(af.image),ac(af.HapticEngine),TweenInfo.new(0.6,Enum.EasingStyle.Exponential,Enum.EasingDirection.Out),
TweenInfo.new(0.6,Enum.EasingStyle.Exponential,Enum.EasingDirection.Out),TweenInfo.new(0.4,Enum.EasingStyle.Exponential,
Enum.EasingDirection.Out),TweenInfo.new(0.3,Enum.EasingStyle.Exponential,Enum.EasingDirection.Out),TweenInfo.new(0.6,
Enum.EasingStyle.Exponential,Enum.EasingDirection.Out),24,32,18,18,10,28,12,8,140,320,6,UDim2.new(0.5,0,0.5,-180),UDim2.
new(0.5,0,0.5,180),UDim2.new(0.5,0,0.5,0)local function s(t)return math.clamp(#t*0.06+3,3,9)end local function t(u)if
type(u)=='number'then return'rbxassetid://'..tostring(u)end return u end function ae.new(u,v,w)v=if typeof(v)=='table'
then v else{}local x=setmetatable({window=assert(u,'Missing argument #1 (Window expected)'),title=v.title or v.Title or
'',subtitle=v.subtitle or v.Subtitle,icon=v.icon or v.Icon,avatar=v.avatar or v.Avatar,minWidth=v.minWidth or v.MinWidth
,subtitleAbove=v.subtitleAbove or v.SubtitleAbove or false,position=v.position or'Top',_hovered=false,_dismissed=false},
ae)x.duration=v.duration or v.Duration or s(x.title..(x.subtitle or''))local y=x.avatar~=nil and x.avatar~=0 local z=y
or(x.icon~=nil and x.icon~=0 and x.icon~='')x._iconImage=if y then aj.avatar(x.avatar,function(A)if x.iconLabel and not
x._dismissed and x.main.Parent then aj.assign(x.iconLabel,'Image',A)end end)elseif z then t(x.icon)else nil x._iconSize=
if y then f else e x._leftPad=if y then i else g x._rightPad=if y then j else h x._minWidth=math.clamp(x.minWidth or 0,m
,n)local A=x.subtitle~=nil and x.subtitle~=''x.main=x.window:Create('Frame',{Name='Toast',BackgroundTransparency=1,Size=
UDim2.new(0,0,0,0),BorderSizePixel=0,ZIndex=ai.zIndex.toast,Parent=w or x.window.toasts})x.window:Create('UIPadding',{
PaddingTop=UDim.new(0,l),Parent=x.main})x.body=x.window:Create('Frame',{BackgroundColor3=Color3.fromRGB(255,255,255),
Size=UDim2.new(1,0,1,0),Position=if x.position=='Bottom'then q else p,AnchorPoint=Vector2.new(0.5,0.5),Active=true,
BorderSizePixel=0,ZIndex=ai.zIndex.toast,BackgroundTransparency=1,Parent=x.main})x.window:Create('UIGradient',{Rotation=
270,Offset=Vector2.new(0,-0.1),Parent=x.body},{Color={'WindowColor',ah.toColorSequence}})x.window:Create('UICorner',{
CornerRadius=UDim.new(1,0),Parent=x.body})x.stroke=x.window:Create('UIStroke',{Transparency=1,Parent=x.body},{Color=
'SurfaceStroke'})x.shadow=x.window:CreateGlow(x.body,'ShadowColor',20,1)x.window:Create('UIPadding',{PaddingLeft=UDim.
new(0,x._leftPad),PaddingRight=UDim.new(0,x._rightPad),Parent=x.body})x.window:Create('UIListLayout',{FillDirection=Enum
.FillDirection.Horizontal,VerticalAlignment=Enum.VerticalAlignment.Center,HorizontalAlignment=Enum.HorizontalAlignment.
Left,SortOrder=Enum.SortOrder.LayoutOrder,Padding=UDim.new(0,k),Parent=x.body})if z then x.iconLabel=x.window:Create(
'ImageLabel',{Image=x._iconImage,Size=UDim2.fromOffset(x._iconSize,x._iconSize),BackgroundColor3=Color3.fromRGB(255,255,
255),BorderSizePixel=0,LayoutOrder=1,ZIndex=ai.zIndex.toastContent,BackgroundTransparency=1,ImageTransparency=1,Parent=x
.body},if y then nil else{ImageColor3='ContentColor'})x.window:Create('UICorner',{CornerRadius=UDim.new(1,0),Parent=x.
iconLabel})end x.container=x.window:Create('Frame',{AutomaticSize=Enum.AutomaticSize.X,Size=UDim2.fromOffset(0,A and 32
or 16),BackgroundTransparency=1,BorderSizePixel=0,LayoutOrder=2,ZIndex=ai.zIndex.toastContent,Parent=x.body})x.window:
Create('UIListLayout',{FillDirection=Enum.FillDirection.Vertical,VerticalAlignment=Enum.VerticalAlignment.Center,
SortOrder=Enum.SortOrder.LayoutOrder,Padding=UDim.new(0,1),Parent=x.container})x.titleLabel=x.window:Create('TextLabel',
{Text=x.title,AutomaticSize=Enum.AutomaticSize.X,Size=UDim2.fromOffset(0,16),BackgroundTransparency=1,TextSize=16,
TextXAlignment=Enum.TextXAlignment.Left,LayoutOrder=if x.subtitleAbove then 2 else 1,ZIndex=ai.zIndex.toastContent,
TextTransparency=1,Parent=x.container},{TextColor3='ContentColor',FontFace='TitleFont'})if A then x.subtitleLabel=x.
window:Create('TextLabel',{Text=x.subtitle,AutomaticSize=Enum.AutomaticSize.X,Size=UDim2.fromOffset(0,14),
BackgroundTransparency=1,TextSize=14,TextXAlignment=Enum.TextXAlignment.Left,LayoutOrder=if x.subtitleAbove then 1 else
2,ZIndex=ai.zIndex.toastContent,TextTransparency=1,Parent=x.container},{TextColor3='ContentColor',FontFace='Font'})end x
.window._toastCount=(x.window._toastCount or 0)+1 x.main.LayoutOrder=-x.window._toastCount local B=x.window._liveToasts
if not B then B={}x.window._liveToasts=B end local C=B[x.main.Parent]if not C then C={}B[x.main.Parent]=C end x._live=C
table.insert(C,x)while#C>o do local D=table.remove(C,1)if D and D~=x then task.spawn(D._dismiss,D)end end x._connections
={x.window:Connect(x.body.MouseEnter,function()x._hovered=true end),x.window:Connect(x.body.MouseLeave,function()x.
_hovered=false end),x.window:Connect(x.body.InputBegan,function(D)if D.UserInputType==Enum.UserInputType.MouseButton1 or
D.UserInputType==Enum.UserInputType.Touch then x:_dismiss()end end)}task.spawn(function()x:_show()end)return x end
function ae._measure(u)local v,w=ah.textWidth(u.window.theme.TitleFont,16,u.title),if u.subtitleLabel then ah.textWidth(
u.window.theme.Font,14,u.subtitle)else 0 local x,y=math.max(v,w),if u.iconLabel then u._leftPad+u._iconSize+k else u.
_leftPad local z=math.clamp(y+x+u._rightPad,u._minWidth,n)if y+x+u._rightPad>n then local A=n-y-u._rightPad for B,C in{u
.titleLabel,u.subtitleLabel}do if C then C.AutomaticSize=Enum.AutomaticSize.None C.TextTruncate=Enum.TextTruncate.AtEnd
C.Size=UDim2.fromOffset(A,C.Size.Y.Offset)end end end local A=if u.subtitleLabel then 31 else 16 local B=math.max(A,if u
.iconLabel then u._iconSize else 0)+18 return z,B end function ae._show(u)if not u.main.Parent then return end ak.
notify()local v,w=u:_measure()if u._dismissed or not u.main.Parent then return end u.main.Size=UDim2.new(0,v,0,0)ag.
tweenService:Create(u.main,am,{Size=UDim2.new(0,v,0,w+l)}):Play()ag.tweenService:Create(u.body,al,{Position=r}):Play()ag
.tweenService:Create(u.body,b,{BackgroundTransparency=0}):Play()ag.tweenService:Create(u.stroke,b,{Transparency=0.9}):
Play()ag.tweenService:Create(u.shadow,c,{Transparency=0.6}):Play()ag.tweenService:Create(u.titleLabel,c,{
TextTransparency=0}):Play()task.wait(0.05)if u._dismissed or not u.main.Parent then return end if u.iconLabel then ag.
tweenService:Create(u.iconLabel,c,{BackgroundTransparency=0.95}):Play()ag.tweenService:Create(u.iconLabel,c,{
ImageTransparency=0}):Play()end task.wait(0.05)if u._dismissed or not u.main.Parent then return end if u.subtitleLabel
then ag.tweenService:Create(u.subtitleLabel,c,{TextTransparency=0.5}):Play()end local x=0 while x<u.duration and not u.
_dismissed and u.main.Parent do local y=task.wait()if not u._hovered then x+=y end end u:_dismiss()end function ae.
_dismiss(u)if u._dismissed then return end u._dismissed=true local v=u._live local w=v and table.find(v,u)if v and w
then table.remove(v,w)end if not u.main.Parent then return end ag.tweenService:Create(u.body,b,{BackgroundTransparency=1
}):Play()ag.tweenService:Create(u.stroke,b,{Transparency=1}):Play()ag.tweenService:Create(u.shadow,c,{Transparency=1}):
Play()ag.tweenService:Create(u.titleLabel,c,{TextTransparency=1}):Play()if u.subtitleLabel then ag.tweenService:Create(u
.subtitleLabel,c,{TextTransparency=1}):Play()end if u.iconLabel then ag.tweenService:Create(u.iconLabel,c,{
ImageTransparency=1,BackgroundTransparency=1}):Play()end ag.tweenService:Create(u.body,d,{Size=UDim2.new(1,-60,1,0)}):
Play()local x=ag.tweenService:Create(u.main,d,{Size=UDim2.new(0,u.main.Size.X.Offset,0,0)})x:Play()x.Completed:Wait()if
not u.main.Parent then return end for y,z in u._connections do u.window:Disconnect(z)end u.window:DestroySubtree(u.main)
end return ae end)()end,[29]=function()local aa,ab,ac=a(29)local ad return(function(...)local ae={}ae.__index=ae ae.
__type='Toggle'local af=ab.Parent.Parent.utility local ag,ah,ai,aj,ak,al=ac(af.variables),ac(af.functions),ac(af.
moveable),ac(af.lockable),ac(af.locale),ac(af.HapticEngine)function ae.new(am,b)b=if typeof(b)=='table'then b else{}
local c=setmetatable({tab=assert(am,'Missing argument #1 (Tab expected)'),window=am.window,name=b.name or b.Name or
'Switch',icon=b.icon or b.Icon,description=b.description or b.Description,forgetState=b.forgetState or b.ForgetState or
am.forgetState,compact=am.compact or false,flag=b.flag or b.Flag or(not(b.forgetState or b.ForgetState or am.forgetState
)and ah.deriveFlagFromName(b.name or b.Name or'Switch')or nil),callback=b.callback or b.Callback or function()end,value=
if(b.value or b.Value)~=nil then(b.value or b.Value)else false},ae)c.window:_registerControl(c)if c.compact then c:
_buildCompact()else c:_buildFull()end if c.description and not c.compact then c.descriptor=ac(ab.Parent.descriptor).new(
c.tab,{description=c.description})end return c end function ae._buildSwitch(am,b)local c=am.window am.functionContainer=
c:Create('Frame',{BorderSizePixel=0,Size=UDim2.fromOffset(50,21),BackgroundTransparency=1,Parent=b},{BackgroundColor3=
'ToggleTrack'})c:Create('UICorner',{CornerRadius=UDim.new(0,15),Parent=am.functionContainer})am.containerStroke=c:
Create('UIStroke',{Transparency=1,Parent=am.functionContainer},{Color='SurfaceStroke'})am.indicator=c:Create('Frame',{
BorderSizePixel=0,Size=UDim2.fromOffset(25,17),Position=am.value and UDim2.new(1,-28,0.5,0)or UDim2.new(1,-47,0.5,0),
AnchorPoint=Vector2.new(0,0.5),BackgroundColor3=am.value and am.window.theme.AccentColor or am.window.theme.
ToggleKnobOff,BackgroundTransparency=1,Parent=am.functionContainer})c:Create('UICorner',{CornerRadius=UDim.new(1,0),
Parent=am.indicator})am.indicatorStroke=c:Create('UIStroke',{Color=am.value and am.window.theme.AccentStroke or Color3.
fromRGB(255,255,255),Transparency=1,Parent=am.indicator})am.indicatorGlow=c:CreateGlow(am.indicator,'AccentColor',20,1)
am.overlay=c:Create('Frame',{BorderSizePixel=0,Size=UDim2.fromScale(1,1),Position=UDim2.fromScale(0,0),AnchorPoint=
Vector2.new(0,0),BackgroundColor3=Color3.fromRGB(255,255,255),BackgroundTransparency=1,Parent=am.functionContainer},{
Visible='DarkToggleOverlay'})c:Create('UICorner',{CornerRadius=UDim.new(0,15),Parent=am.overlay})am.overlayGradient=c:
Create('UIGradient',{Rotation=90,Color=ColorSequence.new{ColorSequenceKeypoint.new(0,Color3.fromRGB(30,30,30)),
ColorSequenceKeypoint.new(1,Color3.fromRGB(30,30,30))},Transparency=NumberSequence.new{NumberSequenceKeypoint.new(0,1),
NumberSequenceKeypoint.new(1,0.35)},Parent=am.overlay})return am.functionContainer end function ae._performToggle(am)al.
click()am.value=not am.value am:_animateIndicator()am.window:_siaUsed(am,if am.value then'on'else'off',am.value)am.
window:_runGuarded(am,am.callback,am.value)am.window:_persist(am)end function ae._buildFull(am)local b=am.window am.main
=b:Create('Frame',{Size=UDim2.new(1,-20,0,41),BorderSizePixel=0,Name=am.name,BackgroundColor3=Color3.fromRGB(255,255,255
),BackgroundTransparency=1,Parent=am.tab.tabPage},{BackgroundTransparency='ElementTransparency'})am.stroke=b:
StyleElementBody(am.main)am.hoverOverlay=b:CreateHoverOverlay(am.main)am.container=b:Create('Frame',{BorderSizePixel=0,
Parent=am.main,Size=UDim2.new(0,170,0,16),Position=UDim2.new(0,20,0.5,0),AnchorPoint=Vector2.new(0,0.5),
BackgroundTransparency=1})am.containerLayout=b:Create('UIListLayout',{Padding=UDim.new(0,5),FillDirection=Enum.
FillDirection.Horizontal,VerticalAlignment=Enum.VerticalAlignment.Center,HorizontalAlignment=Enum.HorizontalAlignment.
Left,Parent=am.container})if am.icon then am.iconLabel=b:Create('ImageLabel',{Image=am.icon,Size=UDim2.fromOffset(16,16)
,BorderSizePixel=0,BackgroundTransparency=1,ImageTransparency=1,Parent=am.container},{ImageColor3='ContentColor'})end am
.title=b:Create('TextLabel',{Text=ak.t(am.name),Size=UDim2.fromOffset(250,16),BorderSizePixel=0,BackgroundTransparency=1
,TextSize=16,AutomaticSize=Enum.AutomaticSize.X,TextXAlignment=Enum.TextXAlignment.Left,TextWrapped=true,LayoutOrder=1,
TextTransparency=1,Parent=am.container},{TextColor3='ContentColor',FontFace='Font'})am.interact=b:Create('TextButton',{
BackgroundTransparency=1,Size=UDim2.new(1,0,1,0),BorderSizePixel=0,Position=UDim2.fromScale(1,0.5),AnchorPoint=Vector2.
new(1,0.5),TextTransparency=1,ZIndex=10,Parent=am.main})am:_buildSwitch(am.main)am.functionContainer.Position=UDim2.new(
1,-15,0,20)am.functionContainer.AnchorPoint=Vector2.new(1,0.5)am.window:_wireElementHover(am)am.window:ConnectFor(am,am.
interact.MouseButton1Click,function()ag.tweenService:Create(am.stroke,TweenInfo.new(0.25,Enum.EasingStyle.Quint,Enum.
EasingDirection.Out),{Transparency=1}):Play()ag.tweenService:Create(am.main,TweenInfo.new(0.6,Enum.EasingStyle.
Exponential,Enum.EasingDirection.Out),{Size=UDim2.new(1,-26,0,41)}):Play()am:_performToggle()task.wait(0.11)ag.
tweenService:Create(am.main,TweenInfo.new(0.25,Enum.EasingStyle.Exponential,Enum.EasingDirection.Out),{Size=UDim2.new(1,
-20,0,41)}):Play()ag.tweenService:Create(am.stroke,TweenInfo.new(0.25,Enum.EasingStyle.Quint,Enum.EasingDirection.Out),{
Transparency=am.window.theme.ElementStrokeTransparency}):Play()end)end function ae._buildCompact(am)local b=am.window am
.main,am.stroke,am.interact=b:_buildCompactRow(am.tab,am.name,10)am.hoverOverlay=am.interact b:Create('UIPadding',{
PaddingLeft=UDim.new(0,15),PaddingRight=UDim.new(0,15),Parent=am.interact})b:Create('UIListLayout',{FillDirection=Enum.
FillDirection.Horizontal,VerticalAlignment=Enum.VerticalAlignment.Center,HorizontalFlex=Enum.UIFlexAlignment.
SpaceBetween,Padding=UDim.new(0,10),Parent=am.interact})am.container=b:Create('Frame',{AutomaticSize=Enum.AutomaticSize.
X,Size=UDim2.fromOffset(0,16),BackgroundTransparency=1,BorderSizePixel=0,LayoutOrder=0,Parent=am.interact})b:Create(
'UIFlexItem',{FlexMode=Enum.UIFlexMode.Shrink,Parent=am.container})b:Create('UIListLayout',{Padding=UDim.new(0,5),
FillDirection=Enum.FillDirection.Horizontal,VerticalAlignment=Enum.VerticalAlignment.Center,HorizontalAlignment=Enum.
HorizontalAlignment.Left,Parent=am.container})if am.icon then am.iconLabel=b:Create('ImageLabel',{Image=am.icon,Size=
UDim2.fromOffset(16,16),BorderSizePixel=0,BackgroundTransparency=1,LayoutOrder=0,ImageTransparency=1,Parent=am.container
},{ImageColor3='ContentColor'})end am.title=b:Create('TextLabel',{Text=ak.t(am.name),Size=UDim2.fromOffset(0,16),
AutomaticSize=Enum.AutomaticSize.X,BorderSizePixel=0,BackgroundTransparency=1,TextSize=16,TextXAlignment=Enum.
TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd,LayoutOrder=1,TextTransparency=1,Parent=am.container},{
TextColor3='ContentColor',FontFace='Font'})b:Create('UIFlexItem',{FlexMode=Enum.UIFlexMode.Shrink,Parent=am.title})am:
_buildSwitch(am.interact)am.functionContainer.LayoutOrder=1 am.window:_wireElementHover(am)am.window:ConnectFor(am,am.
interact.MouseButton1Click,function()ag.tweenService:Create(am.stroke,TweenInfo.new(0.25,Enum.EasingStyle.Quint,Enum.
EasingDirection.Out),{Transparency=1}):Play()am:_performToggle()task.wait(0.11)ag.tweenService:Create(am.stroke,
TweenInfo.new(0.25,Enum.EasingStyle.Quint,Enum.EasingDirection.Out),{Transparency=am.window.theme.
ElementStrokeTransparency}):Play()end)end function ae._animateIndicator(am)local b=TweenInfo.new(0.6,Enum.EasingStyle.
Exponential,Enum.EasingDirection.Out)if am.indicatorGlow then ag.tweenService:Create(am.indicatorGlow,b,{Transparency=am
.value and am.window.theme.AccentGlow or 1}):Play()end if am.value then ag.tweenService:Create(am.indicator,b,{Position=
UDim2.new(1,-28,0.5,0),BackgroundColor3=am.window.theme.AccentColor,BackgroundTransparency=0}):Play()ag.tweenService:
Create(am.indicatorStroke,b,{Color=am.window.theme.AccentStroke,Transparency=0}):Play()else ag.tweenService:Create(am.
indicator,b,{Position=UDim2.new(1,-47,0.5,0),BackgroundColor3=am.window.theme.ToggleKnobOff,BackgroundTransparency=am.
window.theme.ToggleKnobOffTransparency}):Play()ag.tweenService:Create(am.indicatorStroke,b,{Color=Color3.fromRGB(255,255
,255),Transparency=0.7}):Play()end end local am,b=TweenInfo.new(0.6,Enum.EasingStyle.Exponential,Enum.EasingDirection.
Out),TweenInfo.new(0.6,Enum.EasingStyle.Exponential,Enum.EasingDirection.Out,0,false,0.35)function ae._setShown(c,d,e)
local f=c.window if d then f:_revealCommon(c,e)f:_reveal(c.indicator,{BackgroundColor3=c.value and f.theme.AccentColor
or f.theme.ToggleKnobOff,BackgroundTransparency=c.value and 0 or f.theme.ToggleKnobOffTransparency},e,am)f:_reveal(c.
indicatorStroke,{Color=c.value and f.theme.AccentStroke or Color3.fromRGB(255,255,255),Transparency=c.value and 0 or 0.7
},e,am)f:_reveal(c.indicatorGlow,{Transparency=c.value and f.theme.AccentGlow or 1},e,b)f:_reveal(c.overlay,{
BackgroundTransparency=0},e,am)f:_reveal(c.containerStroke,{Transparency=0.85},e,am)f:_reveal(c.functionContainer,{
BackgroundTransparency=f.theme.ToggleTrackTransparency},e,am)else f:_hideCommon(c,e)f:_reveal(c.indicator,{
BackgroundTransparency=1},e,am)f:_reveal(c.indicatorStroke,{Transparency=1},e,am)f:_reveal(c.indicatorGlow,{Transparency
=1},e,b)f:_reveal(c.overlay,{BackgroundTransparency=1},e,am)f:_reveal(c.containerStroke,{Transparency=1},e,am)f:_reveal(
c.functionContainer,{BackgroundTransparency=1},e,am)end end function ae._refreshTheme(c)local d,e,f=c.window.theme,
TweenInfo.new(0.5,Enum.EasingStyle.Quint,Enum.EasingDirection.Out),ag.tweenService f:Create(c.functionContainer,e,{
BackgroundTransparency=d.ToggleTrackTransparency}):Play()f:Create(c.indicator,e,{BackgroundColor3=c.value and d.
AccentColor or d.ToggleKnobOff,BackgroundTransparency=c.value and 0 or d.ToggleKnobOffTransparency}):Play()f:Create(c.
indicatorStroke,e,{Color=c.value and d.AccentStroke or Color3.fromRGB(255,255,255)}):Play()if c.indicatorGlow then f:
Create(c.indicatorGlow,e,{Transparency=c.value and d.AccentGlow or 1}):Play()end end function ae._minWidth(c)local d=90
if c.icon then d+=21 end d+=ah.textWidth(c.window.theme.Font,16,ak.resolve(c.name))return d end ai(ae)aj(ae)function ae.
Set(c,d,e)local f=c.value~=d c.value=d if f then c:_animateIndicator()end if not e then c.window:_runGuarded(c,c.
callback,c.value)c.window:_persist(c)end end return ae end)()end,[30]=function()local aa,ab,ac=a(30)local ad return(
function(...)local ae=ab.Parent.Parent.utility local af,ag,ah,ai,aj,ak,al,am,b,c,d,e,f,g,h=ac(ae.image),ac(ae.functions)
,ac(ae.persistence),ac(ae.constants),ac(ae.locale),ac(ae.log),ac(ae.HapticEngine),ac(ae.windowSizing),ac(ae.layouts),ac(
ab.Parent.chrome),ac(ab.Parent.search),ac(ab.Parent.sidebar),ac(ae.variables),ab.Parent.Parent.themes,{}h.__index=h
local i,j,k,l,m=TweenInfo.new(0.4,Enum.EasingStyle.Exponential,Enum.EasingDirection.Out),UDim2.fromOffset(185,50),UDim2.
fromOffset(50,50),UDim2.new(0.5,0,0,20),UDim2.new(0.5,0,0,12)local n,o,p,q,r,s,t,u,v=UDim2.new(0.5,0,0,l.Y.Offset+j.Y.
Offset+12),TweenInfo.new(0.2,Enum.EasingStyle.Quint,Enum.EasingDirection.Out),320,41,0.55,0.55,0.04,8,2 local function w
(x):UDim2 local y=f.workspace.CurrentCamera return am.fit(y and y.ViewportSize,x)end local x,y={'TopLeftRadius',
'TopRightRadius','BottomLeftRadius','BottomRightRadius'},(function()return(pcall(function()local x=Instance.new
'UICorner'x.TopLeftRadius=UDim.new(0,1)x:Destroy()end))end)()local function z(A)return if A then b.sidebar else b.top
end local A={WindowColor=true,ElementGradient=true,ElementStrokeGradient=true,TabBackground=true,TabStroke=true,
SliderProgress=true}local function B(C,D)if A[C]and typeof(D)=='Color3'then return ColorSequence.new(D)end return D end
local function C(D)return if typeof(D)=='ColorSequence'then D.Keypoints[1].Value else D end local function D(E,F)local G
=E._toastsTop if not G then return end local H=if E._collapsedShown then n else m if not F or G.Position==H then G.
Position=H return end f.tweenService:Create(G,o,{Position=H}):Play()end local function E(F,G)local H=0.299*F.R+0.587*F.G
+0.114*F.B local I=if H>0.5 then Color3.new(0,0,0)else Color3.new(1,1,1)return F:Lerp(I,G)end local function F(G,H)if H.
ElementGradient then local I=C(G.ElementGradient)if H.ElementStroke==nil then G.ElementStroke=E(I,0.28)end if H.
ElementStrokeGradient==nil then G.ElementStrokeGradient=ColorSequence.new(E(I,0.4))end if H.ElementStrokeHover==nil then
G.ElementStrokeHover=E(I,0.52)end end if H.TabBackground and H.TabStroke==nil then G.TabStroke=ColorSequence.new(E(C(G.
TabBackground),0.4))end end local function G(H)if typeof(H)=='table'then return H elseif typeof(H)=='string'then local I
=g:FindFirstChild(string.lower(H))if I then return ac(I)end ak.warn("Rayfield: unknown theme '"..H.."', using default")
elseif H~=nil then ak.warn[[Rayfield: invalid theme (expected a built-in name or a theme table), using default]]end
return ac(g.default)end local function H(I)local J,K=table.clone(ac(g.default)),G(I)for L,M in K do J[L]=B(L,M)end if
typeof(I)=='table'then F(J,K)end local L=if typeof(I)=='table'then I else nil if not(L and(L.Font or L.font))then J.Font
=f.brandFont(Enum.FontWeight.Medium)end if not(L and(L.TitleFont or L.titleFont))then J.TitleFont=f.brandFont(Enum.
FontWeight.SemiBold)end return J end function h.new(I)I=if typeof(I)=='table'then I else{}if I.translations or I.
Translations then aj.register(I.translations or I.Translations)end if I.translator or I.Translator then aj.translator=I.
translator or I.Translator end aj.setActive(I.locale or I.Locale or aj.detect())local J=I.fallbackFont or I.FallbackFont
if J then f.setFallbackFont(J)end local K=z(I.sidebarLayout or I.SidebarLayout)local L=setmetatable({name=I.name or I.
Name or'Rayfield Window',subheading=I.subtitle or I.Subtitle,layout=K,size=w(K.mode),instances={},connections={},icon=I.
icon or I.Icon,showName=I.showName or I.ShowName or'Rayfield',showIcon=I.showIcon or I.ShowIcon or ai.icons.rayfield,
showIconOnly=I.showIconOnly or I.ShowIconOnly or false,profileText=I.profile or I.Profile,themeProperties={},
localeProperties={},tabs={},tabSections={},tags={},selectedTab=nil,theme=H(I.theme or I.Theme),controls={},configuration
=(function()local L=I.configuration or I.Configuration if not L then return{}end return{autoSave=L.autoSave or L.
AutoSave,autoLoad=L.autoLoad or L.AutoLoad,fileName=L.fileName or L.FileName,customFolder=L.customFolder or L.
CustomFolder}end)()},h)L.Flags=setmetatable({},{__index=function(M,N)local O=L.controls[N]return O and O.value end,
__newindex=function(M,N,O)local P=L.controls[N]if not P then ak.warn("Rayfield: no flag '"..tostring(N).."' to set")
return end P:Set(O)end,__iter=function()local M return function()local N M,N=next(L.controls,M)if M then return M,N.
value end return nil end end})L.settings={toggleKeybind=Enum.KeyCode.K,mouseOverride=true,keepOnScreen=true,welcomeToast
=true,haptics=true,showProfile=true,usageAnalytics=false}L.screenGui=L:Create('ScreenGui',{Name=f.httpService:
GenerateGUID(false),IgnoreGuiInset=true,ResetOnSpawn=false,Enabled=true,DisplayOrder=ai.displayOrder.window,
ZIndexBehavior=Enum.ZIndexBehavior.Global,Parent=f.guiContainer})L.main=L:Create('Frame',{BackgroundColor3=Color3.
fromRGB(255,255,255),Name=L.name,ZIndex=1,AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.new(0.5,0,0.5,0),Size=UDim2.
fromOffset((L.size.X.Offset-50),0),BackgroundTransparency=1,Visible=false,Parent=L.screenGui})L.drag=ac(ab.Parent.drag).
new(L)L.windowCorner=L:Create('UICorner',{Parent=L.main},{CornerRadius='CornerRoundness'})L.windowStroke=L:Create(
'UIStroke',{Transparency=1,Parent=L.main},{Color='SurfaceStroke'})L.windowGradient=L:Create('UIGradient',{Rotation=270,
Offset=Vector2.new(0,-0.1),Parent=L.main},{Color={'WindowColor',ag.toColorSequence}})L.bottomFade=L:Create('Frame',{
BackgroundColor3=Color3.fromRGB(255,255,255),BorderSizePixel=0,AnchorPoint=Vector2.new(1,1),Position=UDim2.fromScale(1,1
),Size=L.layout.fadeSize,ZIndex=ai.zIndex.bottomFade,BackgroundTransparency=1,Parent=L.main})L.bottomFadeCorner=L:
_roundCorners(L.bottomFade,L.layout.fadeCorners)L.bottomFadeGradient=L:Create('UIGradient',{Rotation=270,Offset=Vector2.
new(0,0.2),Transparency=L.layout.fadeTransparency,Parent=L.bottomFade},{Color={'WindowColor',function(M)return
ColorSequence.new(ag.toColorSequence(M).Keypoints[1].Value)end}})L.topbar=L:Create('Frame',{BackgroundTransparency=1,
Size=UDim2.new(1,0,0,L.layout.topbarHeight),Active=true,Parent=L.main})L.topContainer=L:Create('Frame',{Size=UDim2.new(0
,300,0,24),Position=UDim2.new(0,25,0.5,0),AutomaticSize=Enum.AutomaticSize.Y,AnchorPoint=Vector2.new(0,0.5),
BackgroundTransparency=1,Parent=L.topbar})L.topContainerLayout=L:Create('UIListLayout',{Padding=UDim.new(0,8),
FillDirection=Enum.FillDirection.Horizontal,VerticalAlignment=Enum.VerticalAlignment.Center,HorizontalAlignment=Enum.
HorizontalAlignment.Left,SortOrder=Enum.SortOrder.LayoutOrder,Parent=L.topContainer})L.titleContainer=L:Create('Frame',{
Size=UDim2.fromOffset(50,24),Position=UDim2.new(0,25,0.5,0),AutomaticSize=Enum.AutomaticSize.XY,AnchorPoint=Vector2.new(
0,0.5),BackgroundTransparency=1,LayoutOrder=1,Parent=L.topContainer})L.titleContainerLayout=L:Create('UIListLayout',{
Padding=UDim.new(0,3),FillDirection=Enum.FillDirection.Vertical,VerticalAlignment=Enum.VerticalAlignment.Center,
SortOrder=Enum.SortOrder.LayoutOrder,Parent=L.titleContainer})if L.name then L.title=L:Create('TextLabel',{Text=aj.t(L.
name),FontFace=f.brandFont(Enum.FontWeight.Medium),Size=UDim2.fromOffset(50,20),AutomaticSize=Enum.AutomaticSize.X,
BackgroundTransparency=1,TextSize=20,TextXAlignment=Enum.TextXAlignment.Left,TextWrapped=true,TextTransparency=1,Parent=
L.titleContainer},{FontFace='Font',TextColor3='TitlingColor'})end if L.icon then L.topbarIcon=L:Create('ImageLabel',{
Image=L.icon,BackgroundTransparency=1,Size=UDim2.fromOffset(32,32),ImageTransparency=1,Parent=L.topContainer},{
ImageColor3='TitlingColor'})end if L.subheading then L.subtitle=L:Create('TextLabel',{Text=aj.t(L.subheading),Size=UDim2
.fromOffset(50,12),AutomaticSize=Enum.AutomaticSize.X,BackgroundTransparency=1,TextSize=12,TextXAlignment=Enum.
TextXAlignment.Left,TextWrapped=true,TextTransparency=1,Parent=L.titleContainer},{TextColor3='TitlingColor',FontFace=
'Font'})end L.tagContainer=L:Create('Frame',{AnchorPoint=Vector2.new(0,0.5),Position=UDim2.new(0,25,0.5,0),Size=UDim2.
fromOffset(50,24),AutomaticSize=Enum.AutomaticSize.XY,BackgroundTransparency=1,LayoutOrder=2,Visible=false,Parent=L.
topContainer})L.tagContainerLayout=L:Create('UIListLayout',{Padding=UDim.new(0,5),FillDirection=Enum.FillDirection.
Horizontal,VerticalAlignment=Enum.VerticalAlignment.Center,SortOrder=Enum.SortOrder.LayoutOrder,Parent=L.tagContainer})L
.windowShadow=L:CreateGlow(L.main,'ShadowColor',20,1)L.elements=L:Create('Frame',{Size=UDim2.new(1,0,1,-L.layout.
chromeHeight),Position=UDim2.fromScale(1,1),AnchorPoint=Vector2.new(1,1),BackgroundColor3=Color3.fromRGB(255,255,255),
BorderSizePixel=0,BackgroundTransparency=1,ClipsDescendants=true,Parent=L.main})if L.layout.mode=='sidebar'then L.
elementsCorner=L:_roundCorners(L.elements,L.layout.cardCorners)L.elementsStroke=L:Create('UIStroke',{ApplyStrokeMode=
Enum.ApplyStrokeMode.Border,Transparency=1,Parent=L.elements},{Color='SurfaceStroke'})L:Create('UIGradient',{Rotation=L.
layout.cardStrokeRotation,Transparency=L.layout.cardStrokeTransparency,Parent=L.elementsStroke})end L.elementsLayout=L:
Create('UIPageLayout',{Padding=UDim.new(0,0),FillDirection=L.layout.pageDirection,VerticalAlignment=Enum.
VerticalAlignment.Center,HorizontalAlignment=Enum.HorizontalAlignment.Center,SortOrder=Enum.SortOrder.LayoutOrder,
ScrollWheelInputEnabled=false,GamepadInputEnabled=false,TouchInputEnabled=false,EasingStyle=Enum.EasingStyle.Exponential
,TweenTime=0.4,Parent=L.elements})if L.layout.mode=='sidebar'then e.build(L,L.layout)e.applyWidth(L,b.railWidthFor(L.
layout,L.size.X.Offset))else L.tabList=L:Create('ScrollingFrame',{Name='Tabs',Active=true,Size=UDim2.new(1,0,0,L.layout.
tabStripHeight),Position=UDim2.new(0.5,0,0,L.layout.tabStripTop),AnchorPoint=Vector2.new(0.5,0),BackgroundTransparency=1
,AutomaticCanvasSize=Enum.AutomaticSize.X,CanvasSize=UDim2.new(0,0,0,0),ScrollBarThickness=0,ScrollBarImageTransparency=
1,ScrollingDirection=Enum.ScrollingDirection.X,Parent=L.main})L.tabListLayout=L:Create('UIListLayout',{Padding=UDim.new(
0,7),FillDirection=Enum.FillDirection.Horizontal,VerticalAlignment=Enum.VerticalAlignment.Center,HorizontalAlignment=
Enum.HorizontalAlignment.Left,SortOrder=Enum.SortOrder.LayoutOrder,Parent=L.tabList})L:Create('UIPadding',{PaddingLeft=
UDim.new(0,22),PaddingRight=UDim.new(0,10),Parent=L.tabList})end L.actionContainer=L:Create('Frame',{AnchorPoint=Vector2
.new(1,0.5),AutomaticSize=Enum.AutomaticSize.X,Size=UDim2.fromOffset(0,24),Position=UDim2.new(1,-20,0.5,0),
BackgroundTransparency=1,Parent=L.topbar})L.actionsListLayout=L:Create('UIListLayout',{Padding=UDim.new(0,5),
FillDirection=Enum.FillDirection.Horizontal,VerticalAlignment=Enum.VerticalAlignment.Center,HorizontalAlignment=Enum.
HorizontalAlignment.Right,SortOrder=Enum.SortOrder.LayoutOrder,Parent=L.actionContainer})L.rfSettings=L:CreateTab{name=
'Rayfield Settings',customOrder=1000,neglectSelector=true,forgetState=true}ac(ab.Parent.action).new(L,{name='Close',icon
=ai.icons.close,order=1,callback=function()L:ToggleHide()end})L.minimiseAction=ac(ab.Parent.action).new(L,{name=
'Minimise',icon=ai.icons.minimise,order=2,callback=function()L:ToggleMinimise()end})L.settingsAction=ac(ab.Parent.action
).new(L,{name='Settings',icon=ai.icons.settings,order=3,linkedTab=L.rfSettings,callback=function()L.rfSettings:Select()
end})d.build(L)L:_applyRailWidth()L.unloaded=false L.minimised=false L.hidden=true L.animating=false L._revealing=false
L.hasShownOnce=false L._collapsedShown=false L:LoadSettings()if L.layout.mode=='sidebar'then e.reflowProfile(L)e.
setSubtitle(L,L.profileText)end al.setContainer(L.screenGui)al.setEnabled(L.settings.haptics)L:_siaStart(I)c.
buildCollapsedFace(L)L:_bindKeybind()L:_bindMouseOverride()L:_bindTopbarDrag()L:_watchViewport()L:_buildSettingsUI()L:
_syncLiveAnimation()return L end function h._syncLiveAnimation(I)if not I.theme.LiveAnimation then I._liveAnimating=
false return end if I._liveAnimating then return end I._liveAnimating=true I._liveGeneration=(I._liveGeneration or 0)+1
local J=I._liveGeneration task.spawn(function()local K,L=true,TweenInfo.new(10,Enum.EasingStyle.Quint,Enum.
EasingDirection.Out)while I._liveGeneration==J and I._liveAnimating and not I.unloaded do local M=f.tweenService:Create(
I.windowGradient,L,{Offset=Vector2.new(if K then 0.4 else-0.2,0),Rotation=(if K then 220 else 280)})I._liveTween=M M:
Play()M.Completed:Wait()K=not K end if I._liveGeneration==J then I._liveAnimating=false I._liveTween=nil end end)end
function h.ChangeTheme(I,J)local K=if typeof(J)=='table'then J else H(J)for L,M in K do I.theme[L]=B(L,M)end if typeof(J
)=='table'then F(I.theme,K)end for L,M in I.themeProperties do for N,O in M do local P=if typeof(O)=='table'then O[2](I.
theme[O[1] ])else I.theme[O]if (typeof(P)=='Color3'or typeof(P)=='number') and not I._pawifyReduced then f.tweenService:Create(L,TweenInfo.new(0.5,
Enum.EasingStyle.Quint,Enum.EasingDirection.Out),{[N]=P}):Play()else L[N]=P end end end if I.hidden then I.
_themeRefreshPending=true else I:_refreshElementThemes()end I:_syncLiveAnimation()end function h._refreshElementThemes(I
)for J,K in I.tabs do for L,M in K.elements do if M._refreshTheme then M:_refreshTheme()end end end end function h.
CreateTab(I,J)assert(not I.unloaded,'Cannot create a tab on an unloaded window.')local K=ac(ab.Parent.tab).new(I,J)table
.insert(I.tabs,K)if I._sia then I._sia:tabName(#I.tabs,K.name)end if not K.neglectSelector then local L=true for M,N in
I.tabs do if N~=K and not N.neglectSelector then L=false break end end if L then K:Select(true)end if not I.hidden and
not I.minimised then K.topbarItem.Visible=true K:_applyVisual(if I.selectedTab==K then'selected'else'unselected',
TweenInfo.new(0.4,Enum.EasingStyle.Quint,Enum.EasingDirection.Out))end end return K end function h.CreateSection(I,J)
assert(not I.unloaded,'Cannot create a section on an unloaded window.')local K=ac(ab.Parent.tabSection).new(I,J)table.
insert(I.tabSections,K)if not K.inert and not I.hidden and not I.minimised then K:_setVisible(true)K:_setShown(true,
TweenInfo.new(0.4,Enum.EasingStyle.Quint,Enum.EasingDirection.Out))end return K end function h._setTabSectionsShown(I,J,
K)for L,M in I.tabSections do M:_setShown(J,K)end end function h._setTabSectionsVisible(I,J)for K,L in I.tabSections do
L:_setVisible(J)end end function h.CreateTag(I,J)assert(not I.unloaded,'Cannot create a tag on an unloaded window.')
local K=ac(ab.Parent.tag).new(I,J)table.insert(I.tags,K)return K end function h._siaStart(I,J) I.settings.usageAnalytics=false end local I={[true]=1,[false]=0}function h._siaTab(J,K)if K==J.
rfSettings then return 0 end return table.find(J.tabs,K)or 0 end function h._siaElement(J,K,L)if not J._sia then return
end K._sia=J._sia:element(L,K.name,J:_siaTab(K.tab))K._siaKind=L if K.description then J._sia:describe(K._sia,K.
description)end J:_siaState(K)end function h._siaUsed(J,K,L,M)if not J._sia or not K._sia then return end if type(M)==
'boolean'then M=I[M]end J._sia:used(K._sia,L,M)end function h._registerControl(J,K)if not K.flag or K.flag==''or K.
forgetState then return end local L=K.flag if J.controls[L]then local M=2 while J.controls[L..M]do M+=1 end L=L..M ak.
warn("Rayfield: duplicate config flag '"..K.flag.."', saving this one as '"..L..
"'. Set a unique flag to keep it stable across sessions.")end K.flag=L J.controls[L]=K return L end function h.
_restoreLate(J,K)if not J._loadedConfig or not K.flag or K.forgetState then return end local L=J._loading J._loading=
true ah.applyTo(K,J._loadedConfig[K.flag])J._loading=L end function h._siaState(J,K)if not J._sia or not K._sia then
return end local L,M=(K._siaKind)if L=='toggle'then M=if K.value then 1 else 0 elseif L=='slider'and K.range then local
N=K.range[2]-K.range[1]M=if N>0 then(K.value-K.range[1])/N else 0 end if M then J._sia:state(K._sia,M)end end function h
._persist(J,K)J:_siaState(K)if K.flag and not K.forgetState and J.configuration.autoSave and not J._loading then task.
spawn(J.Save,J)end end function h._unregisterControl(J,K)if K.flag and J.controls[K.flag]==K then J.controls[K.flag]=nil
end end function h._keybindUsing(J,K,L)if typeof(K)~='EnumItem'or K==Enum.KeyCode.Unknown then return nil end for M,N in
J.tabs do for O,P in N.elements do if P~=L and P.__type=='Keybind'and P.value==K then return P end end end return nil
end function h.Notify(J,K)if J.unloaded then return end if not J.notifications then J.notifications=J:Create('Frame',{
Name='Notifications',Size=UDim2.new(0,300,0,800),Position=UDim2.new(1,-20,1,-20),AnchorPoint=Vector2.new(1,1),
BackgroundTransparency=1,Parent=J.screenGui})J:Create('UIListLayout',{FillDirection=Enum.FillDirection.Vertical,
VerticalAlignment=Enum.VerticalAlignment.Bottom,HorizontalAlignment=Enum.HorizontalAlignment.Center,SortOrder=Enum.
SortOrder.LayoutOrder,Padding=UDim.new(0,0),Parent=J.notifications})end return ac(ab.Parent.notification).new(J,K)end
function h.Toast(J,K)if J.unloaded then return end K=if typeof(K)=='table'then K else{}local L=K.position or K.Position
or'Top'local M=typeof(L)~='string'or L:lower()~='bottom'K.position=if M then'Top'else'Bottom'local N=if M then
'_toastsTop'else'_toastsBottom'local O=J[N]if not O then O=J:Create('Frame',{Name='Toasts',Size=UDim2.new(0,p,1,-24),
Position=if M then m else UDim2.new(0.5,0,1,-12),AnchorPoint=if M then Vector2.new(0.5,0)else Vector2.new(0.5,1),
BackgroundTransparency=1,ZIndex=ai.zIndex.toast,Parent=J.screenGui})J:Create('UIListLayout',{FillDirection=Enum.
FillDirection.Vertical,VerticalAlignment=if M then Enum.VerticalAlignment.Top else Enum.VerticalAlignment.Bottom,
HorizontalAlignment=Enum.HorizontalAlignment.Center,SortOrder=Enum.SortOrder.LayoutOrder,Padding=UDim.new(0,0),Parent=O}
)J[N]=O if M then D(J,false)end end return ac(ab.Parent.toast).new(J,K,O)end function h.Popup(J,K)if J.unloaded then
return end return ac(ab.Parent.popup).new(J,K)end function h.Hide(J)if J.animating or J.hidden then return end if J._sia
then J._sia:window'minimise'end if J._searching then d.close(J,{showTabs=false,jumpTo=J.selectedTab and J.selectedTab.
tabPage})end if J._recordingKeybind then J._recordingKeybind:_stopRecording()end J.animating=true J._revealing=true J.
hidden=true J.collapsedInteract.Visible=false if J.minimised then J.minimised=false af.assign(J.minimiseAction.iconLabel
,'Image',ai.icons.minimise)end J._restorePosition=J.main.Position local K,L=J:_collapsedRect()local M,N,O,P=TweenInfo.
new(0.18,Enum.EasingStyle.Quint,Enum.EasingDirection.Out),TweenInfo.new(0.35,Enum.EasingStyle.Exponential,Enum.
EasingDirection.InOut),TweenInfo.new(0.35,Enum.EasingStyle.Exponential,Enum.EasingDirection.InOut),TweenInfo.new(0.2,
Enum.EasingStyle.Quint,Enum.EasingDirection.Out)f.tweenService:Create(J.drag.dragCosmetic,M,{Size=UDim2.fromOffset(0,4),
BackgroundTransparency=1}):Play()task.delay(0.18,function()if not J.hidden then return end J.drag.drag.Visible=false end
)J:_fadeSurfaces(false,M)if J.title then f.tweenService:Create(J.title,M,{TextTransparency=1}):Play()end if J.subtitle
then f.tweenService:Create(J.subtitle,M,{TextTransparency=1}):Play()end if J.topbarIcon then f.tweenService:Create(J.
topbarIcon,M,{ImageTransparency=1}):Play()end for Q,R in ipairs(J.actionContainer:GetChildren())do if R:IsA'Frame'then f
.tweenService:Create(R.ImageLabel,M,{ImageTransparency=1}):Play()end end for Q,R in J.tags do R:_setShown(false,M)end
for Q,R in pairs(J.tabs)do if not R.neglectSelector and R.topbarItem then R:_applyVisual('hidden',M)end end J:
_setTabSectionsShown(false,M)J:_fadeSelectedElementsOut()local Q=f.tweenService:Create(J.main,N,{Size=L,Position=K})Q.
Completed:Connect(function()if J.unloaded or not J.hidden then return end J._collapsedShown=true D(J,true)J.
collapsedInteract.Visible=true J.animating=false J._revealing=false end)Q:Play()f.tweenService:Create(J.windowCorner,O,{
CornerRadius=UDim.new(1,0)}):Play()task.delay(0.18,function()if not J.hidden then return end J.topbar.Visible=false J:
_setContentVisible(false)c.setCollapsedShown(J,true,P)end)end function h.ToggleHide(J)if J.animating then return end if
J.hidden then J:Show()else J:Hide()end end function h.ToggleMinimise(J)if J.animating or J.hidden then return end if J.
_sia then J._sia:window(if J.minimised then'restore'else'minimise')end if J._searching then d.close(J,{showTabs=true})
end J.animating=true local K,L=TweenInfo.new(0.5,Enum.EasingStyle.Exponential,Enum.EasingDirection.Out),TweenInfo.new(
0.4,Enum.EasingStyle.Exponential,Enum.EasingDirection.Out)if J.minimised then J.minimised=false af.assign(J.
minimiseAction.iconLabel,'Image',ai.icons.minimise)f.tweenService:Create(J.main,K,{Size=J.size}):Play()J:_fadeSurfaces(
true,L)f.tweenService:Create(J.drag.drag,K,{Position=UDim2.new(J.main.Position.X.Scale,J.main.Position.X.Offset,J.main.
Position.Y.Scale,J.main.Position.Y.Offset+J.size.Y.Offset/2+15)}):Play()task.delay(0.2,function()if J.minimised or J.
hidden then return end J:_setContentVisible(true)for M,N in pairs(J.tabs)do if not N.neglectSelector and N.topbarItem
then N.topbarItem.Visible=true N:_applyVisual(if J.selectedTab==N then'selected'else'unselected',L)end end J:
_setTabSectionsVisible(true)J:_setTabSectionsShown(true,L)J:_revealElements(0.035,0.4)end)task.delay(0.5,function()J.
animating=false end)else J.minimised=true af.assign(J.minimiseAction.iconLabel,'Image',ai.icons.maximise)J:
_fadeSelectedElementsOut()for M,N in pairs(J.tabs)do if not N.neglectSelector and N.topbarItem then N:_applyVisual(
'hidden',L)end end J:_setTabSectionsShown(false,L)task.delay(0.3,function()if not J.minimised then return end J:
_setContentVisible(false)for M,N in pairs(J.tabs)do if not N.neglectSelector and N.topbarItem then N.topbarItem.Visible=
false end end J:_setTabSectionsVisible(false)end)J:_fadeSurfaces(false,L)f.tweenService:Create(J.main,K,{Size=UDim2.
fromOffset(J.size.X.Offset,J.layout.topbarHeight)}):Play()f.tweenService:Create(J.drag.drag,K,{Position=UDim2.new(J.main
.Position.X.Scale,J.main.Position.X.Offset,J.main.Position.Y.Scale,J.main.Position.Y.Offset+J.layout.topbarHeight/2+15)}
):Play()task.delay(0.5,function()J.animating=false end)end end function h._syncDragBar(J)local K=J.drag and J.drag.drag
if not K then return end local L,M=J.main.Position,J.size.Y.Offset/2+15 K.Position=UDim2.new(L.X.Scale,L.X.Offset,L.Y.
Scale,L.Y.Offset+M)end function h._clampedPosition(J,K:UDim2):UDim2 if not J.settings or not J.settings.keepOnScreen
then return K end local L=J.screenGui.AbsoluteSize if L.X<=0 or L.Y<=0 then return K end local M,N=math.min(J.size.X.Offset/2,L.X/2),math.min(J.size.Y.Offset/2,L.Y/2) local X,Y=K.X.Scale*L.X+K.X.Offset,K.Y.Scale*L.Y+K.Y.Offset local P,Q=math.clamp(X,M,L.X-M),math.clamp(Y,N,L.Y-N) if math.abs(P-X)<1 and math.abs(Q-Y)<1 then return K end return UDim2.fromOffset(P,Q)end function h.
_clampToScreen(J)J.main.Position=J:_clampedPosition(J.main.Position)end function h._applyWindowSize(J)if J.unloaded then
return end local K=w(J.layout.mode)
local factor=J._pawifySizeFactor or 1
if factor~=1 then K=UDim2.fromOffset(math.floor(K.X.Offset*factor),math.floor(K.Y.Offset*factor)) end
local L=K~=J.size J.size=K J:_applyRailWidth()if J.hidden or J.minimised or J.
animating or J._revealing then J._pendingResize=J._pendingResize or L return end if not L and not J._pendingResize then
return end J._pendingResize=false J.main.Size=K J:_clampToScreen()J:_syncDragBar()end function h._applyRailWidth(J)if J.
layout.mode~='sidebar'then return end e.applyWidth(J,if J._pawifyCompact then J.layout.railCollapsedWidth else b.railWidthFor(J.layout,J.size.X.Offset))end function h.
_watchViewport(J)local K,L:RBXScriptConnection?=false local function M()if K then return end K=true task.defer(function(
)K=false J:_applyWindowSize()end)end local function N()if L then J:Disconnect(L)L=nil end local O=f.workspace.
CurrentCamera if O then L=J:Connect(O:GetPropertyChangedSignal'ViewportSize',M)end M()end J:Connect(f.workspace:
GetPropertyChangedSignal'CurrentCamera',N)N()local O=0 J:Connect(f.runService.Heartbeat,function(P:number)O+=P if O<v
then return end O=0 J:_applyWindowSize()end)end function h._bindKeybind(J)J:Connect(f.userInputService.InputBegan,
function(K,L)if L or J._recordingKeybind then return end if K.KeyCode==J.settings.toggleKeybind or K.UserInputType==J.
settings.toggleKeybind then J:ToggleHide()end end)end function h._bindMouseOverride(J)local K=f.userInputService
local function L()return J.settings.mouseOverride and not f.secureMode and not J.hidden and not J.minimised end
local function M()if not L()then return end if K:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)then return end if
K.MouseBehavior~=Enum.MouseBehavior.Default then K.MouseBehavior=Enum.MouseBehavior.Default end if not K.
MouseIconEnabled then K.MouseIconEnabled=true end end J:Connect(K:GetPropertyChangedSignal'MouseBehavior',M)J:Connect(K:
GetPropertyChangedSignal'MouseIconEnabled',M)J:Connect(K.InputEnded,function(N)if N.UserInputType==Enum.UserInputType.
MouseButton2 then M()end end)J._freeMouse=M end function h._bindTopbarDrag(J)local K,L,M,N=f.userInputService,false,
Vector2.zero,Vector2.zero if J.screenGui and J.screenGui.IgnoreGuiInset then N=f.guiService:GetGuiInset()end
local function O()local P=K:GetMouseLocation()+M+N local Q,R=P.X,P.Y if J.settings and J.settings.keepOnScreen then
local S,T,U=J.main.AbsoluteSize,J.screenGui.AbsoluteSize,8 local V,W=S.X/2,S.Y/2 Q=math.clamp(Q,V+U,math.max(V+U,T.X-V-U
))R=math.clamp(R,W+U,math.max(W+U,T.Y-W-U))end return UDim2.fromOffset(Q,R)end local function P(Q,R)for S,T in{J.tabList
,J.actionContainer}do local U,V=T.AbsolutePosition,T.AbsoluteSize if Q>=U.X and Q<=U.X+V.X and R>=U.Y and R<=U.Y+V.Y
then return true end end return false end J:Connect(J.topbar.InputBegan,function(Q,R)if R then return end local S=Q.
UserInputType.Name if S~='MouseButton1'and S~='Touch'then return end if P(Q.Position.X,Q.Position.Y)then return end if
not J:_interactive()then return end L=true if J.screenGui and J.screenGui.IgnoreGuiInset then N=f.guiService:
GetGuiInset()end M=J.main.AbsolutePosition+J.main.AbsoluteSize*J.main.AnchorPoint-K:GetMouseLocation()end)J:Connect(K.
InputEnded,function(Q)local R=Q.UserInputType.Name if R=='MouseButton1'or R=='Touch'then L=false end end)J:Connect(K.
WindowFocusReleased,function()L=false end)J:Connect(f.runService.RenderStepped,function()if not L then return end if not
J:_interactive()then L=false return end J.main.Position=O()if J.drag and J.drag.drag then local Q=J.main.Position J.drag
.drag.Position=UDim2.new(Q.X.Scale,Q.X.Offset,Q.Y.Scale,Q.Y.Offset+(J.main.Size.Y.Offset/2+15))end end)end function h.
_buildSettingsUI(J)J.rfSettings:CreateSection{name='General'}J.rfSettings:CreateKeybind{name='Toggle Keybind',icon=ai.
icons.search,value=J.settings.toggleKeybind,isMenuToggle=true,onChanged=function(K)J.settings.toggleKeybind=K J:
SaveSettings()end}local K=J.rfSettings:CreateToggle{name='Unlock cursor while open',description=
[[Unlocks the cursor while the menu is open so you can configure in FPS games that lock it.]],value=J.settings.
mouseOverride and not f.secureMode,callback=function(K)J.settings.mouseOverride=K J:SaveSettings()end}if f.secureMode
then K:Lock[[Off in secure mode, since a game can see the cursor being unlocked.]]end J.rfSettings:CreateToggle{name=
'Welcome toast',description=[[Shows a 'Signed in as' toast the first time you open the menu on a new account.]],value=J.
settings.welcomeToast,callback=function(L)J.settings.welcomeToast=L J:SaveSettings()end}J.rfSettings:CreateToggle{name=
'Haptics',description=[[A subtle tap as you interact, on devices that support haptics.]],value=J.settings.haptics,
callback=function(L)J.settings.haptics=L al.setEnabled(L)J:SaveSettings()end}J.rfSettings:CreateSection{name='Window'}if J.layout.mode=='sidebar'and J.
profile then J.rfSettings:CreateToggle{name='Show profile',description=
[[Shows your avatar and name at the base of the sidebar. Turn it off to keep them out of a stream or a screenshot.]],
value=J.settings.showProfile,callback=function(L)e.setProfileEnabled(J,L)J:SaveSettings()end}end J.rfSettings:
CreateToggle{name='Keep window on screen',description=
[[Stops the window being dragged off the edge of the screen and lost.]],value=J.settings.keepOnScreen,callback=function(
L)J.settings.keepOnScreen=L J:SaveSettings()end}J.rfSettings:CreateButton{name='Reset Window Position',callback=function
()f.tweenService:Create(J.main,TweenInfo.new(0.5,Enum.EasingStyle.Exponential,Enum.EasingDirection.Out),{Position=UDim2.
new(0.5,0,0.5,0)}):Play()f.tweenService:Create(J.drag.drag,TweenInfo.new(0.5,Enum.EasingStyle.Exponential,Enum.
EasingDirection.Out),{Position=UDim2.new(0.5,0,0.5,J.size.Y.Offset/2+15)}):Play()end}if next(J.configuration)~=nil then
J.rfSettings:CreateSection{name='Configurations'}local L,M,N=(J:ListConfigs()[1])local function O()local P=J:
ListConfigs()M:Refresh(P)if L and not table.find(P,L)then L=P[1]end if L then M:Set(L,true)end end M=J.rfSettings:
CreateDropdown{name='Saved Configurations',icon=ai.icons.config,options=J:ListConfigs(),value=L,placeholder=
'No saved configurations',callback=function(P)L=P end}N=J.rfSettings:CreateInput{name='Configuration Name',description=
[[Name a new configuration, or leave blank to overwrite the selected one.]],placeholder='e.g. PvP Loadout',clearOnFocus=
false}local P=J.rfSettings:CreateGroup()P:CreateButton{name='Save',icon=ai.icons.config,callback=function()local Q=N.
value if Q==''then Q=L end if not Q or Q==''then J:Toast{title=aj.resolve'Name your configuration first'}return end if J
:Save(Q)then N:Set''L=Q O()J:Toast{title=aj.resolve'Saved configuration',subtitle=Q,icon=ai.icons.config}else J:Toast{
title=aj.resolve"Couldn't save configuration",subtitle=Q}end end}P:CreateButton{name='Load',callback=function()if not L
or L==''then J:Toast{title=aj.resolve'Pick a configuration to load'}return end if J:_applyNamedConfig(L)then J:Toast{
title=aj.resolve'Loaded configuration',subtitle=L}else J:Toast{title=aj.resolve"Couldn't load configuration",subtitle=L}
end end}P:CreateButton{name='Delete',callback=function()local Q=L if not Q or Q==''then J:Toast{title=aj.resolve
'Pick a configuration to delete'}return end if J:DeleteConfig(Q)then O()J:Toast{title=aj.resolve'Deleted configuration',
subtitle=Q}else J:Toast{title=aj.resolve"Couldn't delete configuration",subtitle=Q}end end}end end function h.SetProfile
(J,K)J.profileText=K e.setSubtitle(J,K)end function h.SaveSettings(J)return ah.saveSettings(J)end function h.
LoadSettings(J)return ah.loadSettings(J)end function h._roundCorners(J,K,L)if not L or not y then return J:Create(
'UICorner',{Parent=K},{CornerRadius='CornerRoundness'})end local M,N={Parent=K},{}for O,P in x do M[P]=UDim.new(0,0)end
for O,P in L do M[P]=nil N[P]='CornerRoundness'end return J:Create('UICorner',M,N)end function h._setElementLocked(J,K,L
,M)L=L==true local N=K.locked==true if N==L and not(L and M)then return end K.locked=L if not K.lockScrim then J:
_buildLockScrim(K)end local O=TweenInfo.new(0.25,Enum.EasingStyle.Quint,Enum.EasingDirection.Out)if L then K.lockScrim.
Visible=true end f.tweenService:Create(K.lockScrim,O,{BackgroundTransparency=if L then r else 1}):Play()if not L then
task.delay(O.Time,function()if not K.locked and K.lockScrim then K.lockScrim.Visible=false end end)end local P=K.
descriptor if not P then return end if L then K._descriptionBefore=K._descriptionBefore or P.titleLabel.Text P.
titleLabel.Text=aj.resolve(M or'This element is locked.')elseif K._descriptionBefore then P.titleLabel.Text=K.
_descriptionBefore K._descriptionBefore=nil end f.tweenService:Create(P.titleLabel,O,{TextTransparency=if L then s else
0.7}):Play()end function h._buildLockScrim(J,K)K.lockScrim=J:Create('TextButton',{Name='ElementLock',Active=true,
AutoButtonColor=false,Size=UDim2.fromScale(1,1),BorderSizePixel=0,Text='',TextTransparency=1,ZIndex=ai.zIndex.
elementLock,Visible=false,BackgroundTransparency=1,Parent=K.main},{BackgroundColor3={'WindowColor',C}})J:Create(
'UICorner',{Parent=K.lockScrim},{CornerRadius='ElementCornerRadius'})end function h._setContentVisible(J,K)J.elements.
Visible=K J.tabList.Visible=K if J.sidebar then J.sidebar.Visible=K end end function h._fadeSurfaces(J,K,L)local M={[J.
windowShadow]={Transparency=if K then 0.6 else 1},[J.windowStroke]={Transparency=if K then 0.95 else 1},[J.bottomFade]={
BackgroundTransparency=if K then 0 else 1}}if J.elementsStroke then M[J.elements]={BackgroundTransparency=if K then J.
layout.cardTransparency else 1}M[J.elementsStroke]={Transparency=if K then 0 else 1}end for N,O in M do if L then f.
tweenService:Create(N,L,O):Play()else for P,Q in O do N[P]=Q end end end e.setProfileShown(J,K,L)end function h.
_fadeSelectedElementsOut(J)if J.selectedTab then for K,L in ipairs(J.selectedTab.elements)do L:_setShown(false,true)end
end end function h._revealElements(J,K,L)for M,N in pairs(J.tabs)do if N~=J.selectedTab then for O,P in ipairs(N.
elements)do P:_setShown(true,false)end end end local M=J.selectedTab if not M then return end local N=M.tabPage local O=
N.AbsolutePosition.Y local P,Q,R=O+N.AbsoluteWindowSize.Y,math.floor(L/K),0 for S,T in ipairs(M.elements)do local U=T.
main.AbsolutePosition.Y local V=(U+T.main.AbsoluteSize.Y)>O and U<P if V then T:_setShown(true,true)R+=1 if R<=Q then
task.wait(K)end else T:_setShown(true,false)end end end function h.Show(J)if J.animating or not J.hidden then return end
J.animating=true J._revealing=true if J._sia then J._sia:window(if J._siaShown then'restore'else'open')end J._siaShown=
true if J.configuration.autoLoad and not J._autoLoaded then J._autoLoaded=true local K,L=pcall(J.Load,J)if not K then ak
.warn('Rayfield: Failed to load configuration - '..tostring(L))end end J.hidden=false J.minimised=false if J.
_themeRefreshPending then J._themeRefreshPending=false J:_refreshElementThemes()end J.collapsedInteract.Visible=false if
J._freeMouse then J._freeMouse()end if J.hasShownOnce then J:_quickRestore()else J.hasShownOnce=true J:_firstShow()end
end function h._quickRestore(J)local K=J:_clampedPosition(J._restorePosition or UDim2.new(0.5,0,0.5,0))J.
_restorePosition=K local L,M,N=TweenInfo.new(0.35,Enum.EasingStyle.Exponential,Enum.EasingDirection.InOut),TweenInfo.
new(0.35,Enum.EasingStyle.Exponential,Enum.EasingDirection.InOut),TweenInfo.new(0.28,Enum.EasingStyle.Exponential,Enum.
EasingDirection.Out)c.setCollapsedShown(J,false,TweenInfo.new(0.15,Enum.EasingStyle.Quint,Enum.EasingDirection.Out))
local O=f.tweenService:Create(J.main,L,{Size=J.size,Position=K})O.Completed:Connect(function()if J.hidden or J.unloaded
then return end J._collapsedShown=false D(J,true)end)O:Play()f.tweenService:Create(J.windowCorner,M,{CornerRadius=J.
theme.CornerRoundness}):Play()task.delay(0.22,function()J.topbar.Visible=true J:_setContentVisible(true)J:_fadeSurfaces(
true,N)if J.topbarIcon then f.tweenService:Create(J.topbarIcon,N,{ImageTransparency=0}):Play()end if J.title then f.
tweenService:Create(J.title,N,{TextTransparency=0}):Play()end if J.subtitle then f.tweenService:Create(J.subtitle,N,{
TextTransparency=0.7}):Play()end for P,Q in ipairs(J.actionContainer:GetChildren())do if Q:IsA'Frame'then f.tweenService
:Create(Q.ImageLabel,N,{ImageTransparency=0.6}):Play()end end if J.settingsAction and J.selectedTab==J.rfSettings then f
.tweenService:Create(J.settingsAction.iconLabel,N,{ImageTransparency=0.2}):Play()end for P,Q in J.tags do Q:_setShown(
true,N)end for P,Q in pairs(J.tabs)do if not Q.neglectSelector and Q.topbarItem then Q.topbarItem.Visible=true Q:
_applyVisual(if J.selectedTab==Q then'selected'else'unselected',N)end end J:_setTabSectionsVisible(true)J:
_setTabSectionsShown(true,N)J:_revealElements(0.035,0.4)end)task.delay(0.22,function()J.drag.drag.Position=UDim2.new(K.X
.Scale,K.X.Offset,K.Y.Scale,K.Y.Offset+J.size.Y.Offset/2+15)J.drag.dragCosmetic.Size=UDim2.fromOffset(0,4)J.drag.
dragCosmetic.BackgroundTransparency=1 J.drag.drag.Visible=true f.tweenService:Create(J.drag.dragCosmetic,L,{Size=UDim2.
fromOffset(100,4),BackgroundTransparency=0.7}):Play()end)task.delay(0.6,function()J.animating=false J._revealing=false
end)end function h._firstShow(J)J:_setContentVisible(true)J.drag.drag.Visible=false J.main.Visible=true f.tweenService:
Create(J.main,TweenInfo.new(1,Enum.EasingStyle.Exponential,Enum.EasingDirection.InOut),{BackgroundTransparency=0,Size=J.
size}):Play()task.wait(0.85)J:_fadeSurfaces(true,TweenInfo.new(0.6,Enum.EasingStyle.Exponential,Enum.EasingDirection.Out
))task.wait(0.3)if J.icon then f.tweenService:Create(J.topbarIcon,TweenInfo.new(0.6,Enum.EasingStyle.Exponential,Enum.
EasingDirection.Out),{ImageTransparency=0}):Play()end if J.title then f.tweenService:Create(J.title,TweenInfo.new(0.4,
Enum.EasingStyle.Exponential,Enum.EasingDirection.Out),{TextTransparency=0}):Play()end task.wait(0.1)if J.subtitle then
f.tweenService:Create(J.subtitle,TweenInfo.new(0.4,Enum.EasingStyle.Exponential,Enum.EasingDirection.Out),{
TextTransparency=0.7}):Play()end for K,L in ipairs(J.actionContainer:GetChildren())do if L:IsA'Frame'then task.wait(0.02
)f.tweenService:Create(L.ImageLabel,TweenInfo.new(0.4,Enum.EasingStyle.Exponential,Enum.EasingDirection.Out),{
ImageTransparency=0.6}):Play()end end for K,L in J.tags do L:_setShown(true,TweenInfo.new(0.4,Enum.EasingStyle.
Exponential,Enum.EasingDirection.Out))end task.wait(0.2)task.spawn(function()local K=TweenInfo.new(0.4,Enum.EasingStyle.
Quint,Enum.EasingDirection.Out)J:_setTabSectionsVisible(true)J:_setTabSectionsShown(true,K)local L=0 for M,N in pairs(J.
tabs)do if not N.neglectSelector then N.topbarItem.Visible=true N:_applyVisual(if J.selectedTab==N then'selected'else
'unselected',K)N:_spinGradients()L+=1 if L<=u then task.wait(t)end end end end)J:_revealElements(0.03,2)task.wait(1)J:
_syncDragBar()J.drag.drag.Visible=true f.tweenService:Create(J.drag.dragCosmetic,TweenInfo.new(0.6,Enum.EasingStyle.
Exponential,Enum.EasingDirection.Out),{BackgroundTransparency=0.7}):Play()f.tweenService:Create(J.drag.dragCosmetic,
TweenInfo.new(1,Enum.EasingStyle.Exponential,Enum.EasingDirection.Out),{Size=UDim2.fromOffset(100,4)}):Play()J.animating
=false J._revealing=false local K=f.localPlayer if K and J.settings.welcomeToast and c.isNewUser()then J:Toast{title=K.
DisplayName,subtitle=aj.resolve'Signed in as',subtitleAbove=true,avatar=K.UserId,minWidth=220}end end function h.GetPath
(J)return ah.getPath(J)end function h.Save(J,K)if K~=nil and(type(K)~='string'or K=='')then return false end return ah.
save(J,K)end function h.Load(J,K)if K~=nil and(type(K)~='string'or K=='')then return false end return ah.load(J,K)end
function h._applyNamedConfig(J,K)if not J:Load(K)then return false end local L,M=ah.getPath(J)J._loadedConfigPath=M J:
Save()return true end function h.ListConfigs(J)return ah.list(J)end function h.DeleteConfig(J,K)return ah.delete(J,K)end
function h.Get(J,K)local L=J.controls[K]return L and L.value end function h.Set(J,K,L)local M=J.controls[K]if not M then
return false end M:Set(L)return true end function h._jumpTo(J,K)if K then J.elementsLayout:JumpTo(K)end end function h.
Navigate(J,K)if K==nil then return end local L for M,N in J.tabs do if N==K or N.name==K or N.tabPage==K then L=N break
end end if not L then return end L:Select()end function h.Create(J,K,L,M)assert(typeof(K)=='string',
'Invalid argument #1 (string expected)')local N=Instance.new(K)if M and J.theme then for O,P in M do N[O]=(if typeof(P)
=='table'then P[2](J.theme[P[1] ])else J.theme[P])end J.themeProperties[N]=M end if L then for O,P in L do if aj.
isToken(P)then J:_bindLocale(N,O,aj.sourceOf(P))else af.assign(N,O,P)end end end table.insert(J.instances,N)return N end
function h._bindLocale(J,K,L,M)K[L]=aj.resolve(M)local N=J.localeProperties[K]if not N then N={}J.localeProperties[K]=N
end N[L]=M end function h.SetLocale(J,K)aj.setActive(K)for L,M in J.localeProperties do for N,O in M do L[N]=aj.resolve(
O)end end end function h.SetTranslator(J,K)aj.translator=K end function h.RegisterTranslations(J,K)aj.register(K)J:
SetLocale(aj.current)end function h.CreateGlow(J,K,L,M,N)local O={BlurRadius=UDim.new(0,M),Transparency=N,ZIndex=-1,
Parent=K}if typeof(L)=='string'then return J:Create('UIShadow',O,{Color={L,function(P)return if typeof(P)==
'ColorSequence'then P.Keypoints[1].Value else P end}})end O.Color=L return J:Create('UIShadow',O)end function h.
_flashResult(J,K,L)local M=K.box if not M then return end local N,O,P,Q,R,S=K.glow,K.boxStroke,L and ai.accent.on or J.
theme.ErrorColor,L and ai.accent.onStroke or J.theme.ErrorStrokeColor,TweenInfo.new(0.1,Enum.EasingStyle.Quint,Enum.
EasingDirection.Out),TweenInfo.new(0.45,Enum.EasingStyle.Quint,Enum.EasingDirection.Out)f.tweenService:Create(M,R,{
BackgroundColor3=P}):Play()if O then f.tweenService:Create(O,R,{Color=Q,Transparency=0.4}):Play()end if N then f.
tweenService:Create(N,R,{Color=Q,Transparency=0.6}):Play()end K._flashToken=(K._flashToken or 0)+1 local T=K._flashToken
task.delay(0.22,function()if K._flashToken~=T then return end f.tweenService:Create(M,S,{BackgroundColor3=J.theme.
FieldBackground}):Play()if O then f.tweenService:Create(O,S,{Color=J.theme.SurfaceStroke,Transparency=0.85}):Play()end
if N then f.tweenService:Create(N,S,{Color=J.theme.FieldGlow,Transparency=K._glowIdle or 1}):Play()end end)end function
h.CreateHoverOverlay(J,K)local L=J:Create('Frame',{BackgroundColor3=Color3.fromRGB(255,255,255),BackgroundTransparency=1
,Size=UDim2.fromScale(1,1),BorderSizePixel=0,ZIndex=1,Parent=K})J:Create('UICorner',{Parent=L},{CornerRadius=
'ElementCornerRadius'})return L end function h._wireElementHover(J,K)local L,M=TweenInfo.new(0.25,Enum.EasingStyle.Quint
,Enum.EasingDirection.Out),J.theme J:ConnectFor(K,K.main.MouseEnter,function()if not J:_interactive()then return end f.
tweenService:Create(K.stroke,L,{Transparency=M.ElementStrokeHoverTransparency,Color=M.ElementStrokeHover}):Play()f.
tweenService:Create(K.title,L,{TextColor3=M.ElementTextHoverColor}):Play()if K.hoverOverlay then f.tweenService:Create(K
.hoverOverlay,L,{BackgroundTransparency=0.97}):Play()end end)J:ConnectFor(K,K.main.MouseLeave,function()f.tweenService:
Create(K.stroke,L,{Transparency=M.ElementStrokeTransparency,Color=M.ElementStroke}):Play()f.tweenService:Create(K.title,
L,{TextColor3=M.ContentColor}):Play()if K.hoverOverlay then f.tweenService:Create(K.hoverOverlay,L,{
BackgroundTransparency=1}):Play()end end)end function h._runGuarded(J,K,L,...)if K.locked then J:_siaUsed(K,'dead')
return end local M=table.pack(...)task.spawn(function()local N,O=pcall(function()return L(table.unpack(M,1,M.n))end)if
not N and J._sia then J._sia:error(K._sia)end if N or K._errored then return end K._errored=true local P,Q=K.flashTarget
or K.main,TweenInfo.new(0.25,Enum.EasingStyle.Quint,Enum.EasingDirection.Out)f.tweenService:Create(P,Q,{BackgroundColor3
=J.theme.ErrorColor}):Play()f.tweenService:Create(K.stroke,Q,{Color=J.theme.ErrorStrokeColor}):Play()if K.title then K.
title.Text=aj.resolve'Error, log recorded in console.'end ak.warn(`Rayfield encountered an error, with the callback for a {
K.__type} component named '{K.name}':`)ak.print(O)task.wait(1)if K.title then K.title.Text=aj.resolve(K.name)end f.
tweenService:Create(P,TweenInfo.new(0.4,Enum.EasingStyle.Quint,Enum.EasingDirection.In),{BackgroundColor3=Color3.
fromRGB(255,255,255)}):Play()f.tweenService:Create(K.stroke,TweenInfo.new(0.6,Enum.EasingStyle.Quint,Enum.
EasingDirection.Out),{Color=J.theme.ElementStroke}):Play()K._errored=false end)end function h.StyleElementBody(J,K)J:
Create('UIGradient',{Rotation=270,Parent=K},{Color='ElementGradient'})J:Create('UICorner',{Parent=K},{CornerRadius=
'ElementCornerRadius'})return J:Create('UIStroke',{Transparency=1,Parent=K},{Color='ElementStroke',Transparency=
'ElementStrokeTransparency'})end function h._buildCompactRow(J,K,L,M)local N=J:Create('Frame',{Name=L,Size=UDim2.
fromOffset(0,q),AutomaticSize=Enum.AutomaticSize.X,ClipsDescendants=true,BackgroundColor3=Color3.fromRGB(255,255,255),
BorderSizePixel=0,BackgroundTransparency=1,Parent=K.tabPage},{BackgroundTransparency='ElementTransparency'})local O=J:
StyleElementBody(N)J:Create('UIFlexItem',{FlexMode=Enum.UIFlexMode.Fill,Parent=N})J:Create('UIListLayout',{FillDirection
=Enum.FillDirection.Horizontal,VerticalAlignment=Enum.VerticalAlignment.Center,HorizontalFlex=Enum.UIFlexAlignment.Fill,
Parent=N})local P=J:Create('TextButton',{Text='',BackgroundColor3=Color3.fromRGB(255,255,255),BackgroundTransparency=1,
AutomaticSize=Enum.AutomaticSize.X,Size=UDim2.fromOffset(0,q),BorderSizePixel=0,TextTransparency=1,ZIndex=M or 1,Parent=
N})J:Create('UICorner',{Parent=P},{CornerRadius='ElementCornerRadius'})return N,O,P end function h.StyleElementPanel(J,K
)J:Create('UIGradient',{Rotation=270,Parent=K},{Color='ElementGradient'})J:Create('UICorner',{Parent=K},{CornerRadius=
'ElementCornerRadius'})local L=J:Create('UIStroke',{Color=Color3.fromRGB(255,255,255),Transparency=1,Parent=K})J:Create(
'UIGradient',{Rotation=270,Parent=L},{Color='ElementStrokeGradient'})return L end function h._reveal(J,K,L,M,N)if not K
then return end if M then f.tweenService:Create(K,N or i,L):Play()else for O,P in L do K[O]=P end end end function h.
_revealCommon(J,K,L)J:_reveal(K.stroke,{Transparency=J.theme.ElementStrokeTransparency},L)J:_reveal(K.title,{
TextTransparency=0},L)J:_reveal(K.main,{BackgroundTransparency=J.theme.ElementTransparency or 0},L)if K.iconLabel then J
:_reveal(K.iconLabel,{ImageTransparency=0},L)end if K.descriptor then local M=if K.locked then s else 0.7 J:_reveal(K.
descriptor.titleLabel,{TextTransparency=M},L)end end function h._hideCommon(J,K,L)J:_reveal(K.stroke,{Transparency=1},L)
J:_reveal(K.title,{TextTransparency=1},L)J:_reveal(K.main,{BackgroundTransparency=1},L)if K.iconLabel then J:_reveal(K.
iconLabel,{ImageTransparency=1},L)end if K.descriptor then J:_reveal(K.descriptor.titleLabel,{TextTransparency=1},L)end
end function h._collapsedRect(J)local K=if J.showIconOnly then UDim2.fromOffset(50,50) else j if J._collapsedPosition then return J.
_collapsedPosition,K end local L=UDim2.new(l.X.Scale,l.X.Offset,l.Y.Scale,l.Y.Offset+K.Y.Offset/2)return L,K end
function h._interactive(J)return not J.animating and not J.hidden end function h._settled(J)return not J.hidden and not
J._revealing end function h.Connect(J,K,L)local M=K:Connect(L)table.insert(J.connections,M)return M end function h.
ConnectFor(J,K,L,M)local N=J:Connect(L,M)K.connections=K.connections or{}table.insert(K.connections,N)return N end
function h.Disconnect(J,K)if not K then return end local L=table.find(J.connections,K)if L then table.remove(J.
connections,L)end K:Disconnect()end function h.DestroySubtree(J,K)if not K then return end local L={[K]=true}for M,N in
K:GetDescendants()do L[N]=true end for M=#J.instances,1,-1 do local N=J.instances[M]if L[N]then table.remove(J.instances
,M)J.themeProperties[N]=nil J.localeProperties[N]=nil end end K:Destroy()end function h.DisconnectMany(J,K,L)if not L or
#L==0 then return end local M={}for N,O in L do M[O]=true O:Disconnect()end local function N(O)if not O then return end
local P=0 for Q=1,#O do local R=O[Q]if not M[R]then P+=1 O[P]=R end end for Q=#O,P+1,-1 do O[Q]=nil end end N(J.
connections)if K and K~=J then N(K.connections)end end function h.DestroySubtrees(J,K)if not K or#K==0 then return end
local L={}for M,N in K do L[N]=true for O,P in N:GetDescendants()do L[P]=true end end local M=0 for N=1,#J.instances do
local O=J.instances[N]if L[O]then J.themeProperties[O]=nil J.localeProperties[O]=nil else M+=1 J.instances[M]=O end end
for N=#J.instances,M+1,-1 do J.instances[N]=nil end for N,O in K do O:Destroy()end end function h.Unload(J)J.unloaded=
true if J._sia then J._sia:window'close'end al.teardown()al.releaseContainer(J.screenGui)if J._liveTween then J.
_liveTween:Cancel()J._liveTween=nil end for K=#J.connections,1,-1 do J.connections[K]:Disconnect()end for K=#J.instances
,1,-1 do J.instances[K]:Destroy()end table.clear(J.connections)table.clear(J.instances)table.clear(J.themeProperties)
table.clear(J.localeProperties)table.clear(J.controls)table.clear(J.tabs)end return h end)()end,[32]=function()local aa,
ab,ac=a(32)local ad return(function(...)return{WindowColor=ColorSequence.new{ColorSequenceKeypoint.new(0,Color3.fromRGB(
22,16,32)),ColorSequenceKeypoint.new(1,Color3.fromRGB(30,22,46))},ShadowColor=Color3.fromRGB(12,6,22),ElementStroke=
Color3.fromRGB(54,42,74),ElementGradient=ColorSequence.new{ColorSequenceKeypoint.new(0,Color3.fromRGB(32,24,48)),
ColorSequenceKeypoint.new(1,Color3.fromRGB(36,28,54))},ElementStrokeGradient=ColorSequence.new{ColorSequenceKeypoint.
new(0,Color3.fromRGB(72,58,104)),ColorSequenceKeypoint.new(1,Color3.fromRGB(88,72,124))},ElementStrokeHover=Color3.
fromRGB(84,68,118),TabBackground=ColorSequence.new(Color3.fromRGB(54,42,80),Color3.fromRGB(34,26,52)),TabStroke=
ColorSequence.new(Color3.fromRGB(88,70,128),Color3.fromRGB(54,42,80)),SliderBackground=Color3.fromRGB(46,36,68),
SliderBackgroundHover=Color3.fromRGB(60,48,90),SliderProgress=ColorSequence.new(Color3.fromRGB(170,112,248),Color3.
fromRGB(138,80,224)),AccentColor=Color3.fromRGB(168,110,246),AccentStroke=Color3.fromRGB(200,154,255),ToggleKnobOff=
Color3.fromRGB(224,214,236),StatBackground=Color3.fromRGB(24,18,38),DropdownHighlight=Color3.fromRGB(168,110,246),
NeutralButton=Color3.fromRGB(46,36,68),NeutralButtonHover=Color3.fromRGB(60,48,90),NeutralButtonStroke=Color3.fromRGB(
140,116,190)}end)()end,[33]=function()local aa,ab,ac=a(33)local ad return(function(...)return{WindowColor=ColorSequence.
new{ColorSequenceKeypoint.new(0,Color3.fromRGB(12,16,34)),ColorSequenceKeypoint.new(1,Color3.fromRGB(20,26,50))},
ShadowColor=Color3.fromRGB(6,8,20),ElementStroke=Color3.fromRGB(44,52,82),ElementGradient=ColorSequence.new{
ColorSequenceKeypoint.new(0,Color3.fromRGB(26,32,58)),ColorSequenceKeypoint.new(1,Color3.fromRGB(30,38,66))},
ElementStrokeGradient=ColorSequence.new{ColorSequenceKeypoint.new(0,Color3.fromRGB(56,66,104)),ColorSequenceKeypoint.
new(1,Color3.fromRGB(70,82,124))},ElementStrokeHover=Color3.fromRGB(64,76,116),TabBackground=ColorSequence.new(Color3.
fromRGB(48,58,92),Color3.fromRGB(30,38,64)),TabStroke=ColorSequence.new(Color3.fromRGB(78,92,140),Color3.fromRGB(48,58,
92)),SliderBackground=Color3.fromRGB(40,48,78),SliderBackgroundHover=Color3.fromRGB(54,64,100),SliderProgress=
ColorSequence.new(Color3.fromRGB(64,132,248),Color3.fromRGB(42,104,224)),AccentColor=Color3.fromRGB(48,120,240),
AccentStroke=Color3.fromRGB(96,164,255),ToggleKnobOff=Color3.fromRGB(196,206,232),StatBackground=Color3.fromRGB(20,26,48
),DropdownHighlight=Color3.fromRGB(48,120,240),NeutralButton=Color3.fromRGB(40,48,78),NeutralButtonHover=Color3.fromRGB(
54,64,100),NeutralButtonStroke=Color3.fromRGB(120,138,195)}end)()end,[34]=function()local aa,ab,ac=a(34)local ad return(
function(...)local ae=ac(ab.Parent.Parent.utility.variables)return{CornerRoundness=UDim.new(0,20),WindowColor=
ColorSequence.new{ColorSequenceKeypoint.new(0,Color3.fromRGB(10,10,10)),ColorSequenceKeypoint.new(1,Color3.fromRGB(25,25
,25))},ShadowColor=Color3.fromRGB(20,20,20),ElementStroke=Color3.fromRGB(35,35,35),ElementGradient=ColorSequence.new{
ColorSequenceKeypoint.new(0,Color3.fromRGB(30,30,30)),ColorSequenceKeypoint.new(1,Color3.fromRGB(35,35,35))},
ElementStrokeGradient=ColorSequence.new{ColorSequenceKeypoint.new(0,Color3.fromRGB(48,48,48)),ColorSequenceKeypoint.new(
1,Color3.fromRGB(58,58,58))},TabColor=Color3.fromRGB(255,255,255),TabBackground=ColorSequence.new(Color3.fromRGB(50,50,
50),Color3.fromRGB(35,35,35)),TabStroke=ColorSequence.new(Color3.fromRGB(95,95,95),Color3.fromRGB(50,50,50)),
SliderBackground=Color3.fromRGB(47,47,47),SliderBackgroundHover=Color3.fromRGB(60,60,60),SliderProgress=ColorSequence.
new(Color3.fromRGB(0,170,127),Color3.fromRGB(0,134,98)),SliderStroke=Color3.fromRGB(255,255,255),ActionColor=Color3.
fromRGB(255,255,255),TitleFont=ae.brandFont(Enum.FontWeight.SemiBold),Font=ae.brandFont(Enum.FontWeight.Medium),
ContentColor=Color3.fromRGB(255,255,255),LiveAnimation=false,DarkToggleOverlay=true,ElementTransparency=0,
ElementStrokeTransparency=0,ElementStrokeHoverTransparency=0,ElementStrokeHover=Color3.fromRGB(50,50,50),
ElementCornerRadius=UDim.new(0,12),ElementTextHoverColor=Color3.fromRGB(255,255,255),TitlingColor=Color3.fromRGB(255,255
,255),DropdownHighlight=Color3.fromRGB(255,255,255),AccentColor=Color3.fromRGB(23,153,110),AccentStroke=Color3.fromRGB(
32,201,144),AccentGlow=0.4,StatBackground=Color3.fromRGB(25,25,25),SliderHandle=Color3.fromRGB(255,255,255),
PillCornerRadius=UDim.new(1,0),ToggleTrack=Color3.fromRGB(0,0,0),ToggleTrackTransparency=0.9,ToggleKnobOff=Color3.
fromRGB(255,255,255),ToggleKnobOffTransparency=0.8,FieldBackground=Color3.fromRGB(255,255,255),FieldTransparency=0.9,
FieldGlow=Color3.fromRGB(255,255,255),PlaceholderColor=Color3.fromRGB(178,178,178),SurfaceStroke=Color3.fromRGB(255,255,
255),NeutralButton=Color3.fromRGB(38,38,38),NeutralButtonHover=Color3.fromRGB(54,54,54),NeutralButtonStroke=Color3.
fromRGB(255,255,255),ErrorColor=Color3.fromRGB(185,50,50),ErrorStrokeColor=Color3.fromRGB(240,75,75)}end)()end,[35]=
function()local aa,ab,ac=a(35)local ad return(function(...)return{WindowColor=ColorSequence.new{ColorSequenceKeypoint.
new(0,Color3.fromRGB(22,18,16)),ColorSequenceKeypoint.new(1,Color3.fromRGB(32,27,23))},ShadowColor=Color3.fromRGB(16,12,
8),ElementStroke=Color3.fromRGB(54,46,40),ElementGradient=ColorSequence.new{ColorSequenceKeypoint.new(0,Color3.fromRGB(
32,27,23)),ColorSequenceKeypoint.new(1,Color3.fromRGB(38,32,27))},ElementStrokeGradient=ColorSequence.new{
ColorSequenceKeypoint.new(0,Color3.fromRGB(72,62,52)),ColorSequenceKeypoint.new(1,Color3.fromRGB(88,76,64))},
ElementStrokeHover=Color3.fromRGB(84,72,60),TabBackground=ColorSequence.new(Color3.fromRGB(56,47,40),Color3.fromRGB(36,
30,26)),TabStroke=ColorSequence.new(Color3.fromRGB(92,78,66),Color3.fromRGB(56,47,40)),SliderBackground=Color3.fromRGB(
48,40,34),SliderBackgroundHover=Color3.fromRGB(62,52,44),SliderProgress=ColorSequence.new(Color3.fromRGB(244,152,44),
Color3.fromRGB(220,110,24)),AccentColor=Color3.fromRGB(240,142,40),AccentStroke=Color3.fromRGB(255,182,92),ToggleKnobOff
=Color3.fromRGB(232,224,214),StatBackground=Color3.fromRGB(26,21,18),DropdownHighlight=Color3.fromRGB(240,142,40),
NeutralButton=Color3.fromRGB(48,40,34),NeutralButtonHover=Color3.fromRGB(64,54,46),NeutralButtonStroke=Color3.fromRGB(
150,128,104)}end)()end,[36]=function()local aa,ab,ac=a(36)local ad return(function(...)local ae=ac(ab.Parent.Parent.
utility.variables)return{WindowColor=ColorSequence.new{ColorSequenceKeypoint.new(0,Color3.fromRGB(246,249,251)),
ColorSequenceKeypoint.new(1,Color3.fromRGB(236,241,245))},ShadowColor=Color3.fromRGB(116,124,132),LiveAnimation=false,
ElementTransparency=0,ElementStroke=Color3.fromRGB(218,224,228),ElementGradient=ColorSequence.new(Color3.fromRGB(255,255
,255)),ElementStrokeGradient=ColorSequence.new(Color3.fromRGB(224,230,234),Color3.fromRGB(232,238,242)),
ElementStrokeTransparency=0.1,ElementStrokeHoverTransparency=0,ElementStrokeHover=Color3.fromRGB(0,176,208),
DarkToggleOverlay=false,TabColor=Color3.fromRGB(38,42,46),TabBackground=ColorSequence.new(Color3.fromRGB(0,176,208),
Color3.fromRGB(0,150,184)),TabStroke=ColorSequence.new(Color3.fromRGB(80,206,230),Color3.fromRGB(0,160,196)),
SliderBackground=Color3.fromRGB(224,230,234),SliderBackgroundHover=Color3.fromRGB(212,220,224),SliderProgress=
ColorSequence.new(Color3.fromRGB(0,182,214),Color3.fromRGB(0,146,182)),SliderStroke=Color3.fromRGB(200,206,210),
AccentColor=Color3.fromRGB(0,176,208),AccentStroke=Color3.fromRGB(96,210,232),AccentGlow=0.85,StatBackground=Color3.
fromRGB(255,255,255),SliderHandle=Color3.fromRGB(60,66,72),ToggleTrack=Color3.fromRGB(198,204,210),
ToggleTrackTransparency=0,ToggleKnobOffTransparency=0.05,FieldBackground=Color3.fromRGB(224,230,234),FieldTransparency=0
,FieldGlow=Color3.fromRGB(148,154,160),PlaceholderColor=Color3.fromRGB(138,144,150),SurfaceStroke=Color3.fromRGB(204,210
,214),NeutralButton=Color3.fromRGB(224,230,234),NeutralButtonHover=Color3.fromRGB(212,220,224),NeutralButtonStroke=
Color3.fromRGB(242,246,248),ActionColor=Color3.fromRGB(68,74,80),TitlingColor=Color3.fromRGB(26,30,34),TitleFont=ae.
brandFont(Enum.FontWeight.SemiBold),Font=ae.brandFont(Enum.FontWeight.Medium),ContentColor=Color3.fromRGB(42,46,52),
ElementTextHoverColor=Color3.fromRGB(18,22,26),DropdownHighlight=Color3.fromRGB(0,176,208),ErrorColor=Color3.fromRGB(200
,60,55),ErrorStrokeColor=Color3.fromRGB(240,80,70)}end)()end,[37]=function()local aa,ab,ac=a(37)local ad return(function
(...)return{WindowColor=ColorSequence.new{ColorSequenceKeypoint.new(0,Color3.fromRGB(26,18,22)),ColorSequenceKeypoint.
new(1,Color3.fromRGB(36,26,31))},ShadowColor=Color3.fromRGB(18,10,14),ElementStroke=Color3.fromRGB(58,44,50),
ElementGradient=ColorSequence.new{ColorSequenceKeypoint.new(0,Color3.fromRGB(34,25,29)),ColorSequenceKeypoint.new(1,
Color3.fromRGB(40,30,34))},ElementStrokeGradient=ColorSequence.new{ColorSequenceKeypoint.new(0,Color3.fromRGB(76,58,66))
,ColorSequenceKeypoint.new(1,Color3.fromRGB(92,70,80))},ElementStrokeHover=Color3.fromRGB(88,66,74),TabBackground=
ColorSequence.new(Color3.fromRGB(62,46,53),Color3.fromRGB(38,29,33)),TabStroke=ColorSequence.new(Color3.fromRGB(102,78,
88),Color3.fromRGB(62,46,53)),SliderBackground=Color3.fromRGB(50,38,44),SliderBackgroundHover=Color3.fromRGB(64,50,56),
SliderProgress=ColorSequence.new(Color3.fromRGB(244,88,140),Color3.fromRGB(220,60,116)),AccentColor=Color3.fromRGB(240,
82,138),AccentStroke=Color3.fromRGB(255,134,178),ToggleKnobOff=Color3.fromRGB(236,220,226),StatBackground=Color3.
fromRGB(28,20,24),DropdownHighlight=Color3.fromRGB(240,82,138),NeutralButton=Color3.fromRGB(50,38,44),NeutralButtonHover
=Color3.fromRGB(64,50,56),NeutralButtonStroke=Color3.fromRGB(170,122,140)}end)()end,[38]=function()local aa,ab,ac=a(38)
local ad return(function(...)export type Theme=string|{[string]:any}export type Translator=(source:string,localeId:
string)->string?export type Translations={[string]:{[string]:string}}export type WindowConfiguration={autoSave:boolean?,
autoLoad:boolean?,fileName:string?,customFolder:string?}export type WindowProps={name:string?,subtitle:string?,theme:
Theme?,icon:(string|number)?,showName:string?,showIcon:(string|number)?,showIconOnly:boolean?,sidebarLayout:boolean?,
profile:string?,configuration:WindowConfiguration?,fallbackFont:(Font|Enum.Font)?,locale:string?,translations:
Translations?,translator:Translator?,heartbeat:string?}export type TabProps={name:string?,icon:(string|number)?}export
type TagProps={text:string?,title:string?,icon:(string|number)?,color:Color3?,order:number?}export type SectionProps={
name:string?,icon:(string|number)?}export type TextProps={name:string?,text:string?,icon:(string|number)?}export type
DividerProps={text:string?,spacing:number?,line:boolean?}export type GroupProps={direction:string?}export type
ButtonProps={name:string?,description:string?,icon:(string|number)?,callback:(()->())?}export type ToggleProps={name:
string?,description:string?,icon:(string|number)?,flag:string?,value:boolean?,forgetState:boolean?,callback:((value:
boolean)->())?}export type SliderProps={name:string?,description:string?,icon:(string|number)?,flag:string?,range:{
number}?,increment:number?,value:number?,suffix:string?,minimal:boolean?,forgetState:boolean?,callback:((value:number,
dragging:boolean)->())?}export type DropdownProps={name:string?,description:string?,icon:(string|number)?,flag:string?,
options:{string}?,value:(string|{string})?,multiSelect:boolean?,placeholder:string?,forgetState:boolean?,callback:((
value:any)->())?}export type InputProps={name:string?,description:string?,icon:(string|number)?,flag:string?,value:
string?,placeholder:string?,numeric:boolean?,clearOnFocus:boolean?,forgetState:boolean?,callback:((value:string)->())?}
export type KeybindProps={name:string?,description:string?,icon:(string|number)?,flag:string?,value:(EnumItem|string)?,
forgetState:boolean?,isMenuToggle:boolean?,hold:boolean?,holdThreshold:number?,callback:((value:EnumItem|boolean)->())?,
onChanged:((key:EnumItem)->())?}export type ColorPickerProps={name:string?,description:string?,icon:(string|number)?,
flag:string?,color:Color3?,alpha:number?,forgetState:boolean?,callback:((value:Color3,alpha:number)->())?}export type
StatProps={name:string?,description:string?,icon:(string|number)?,prefix:string?,suffix:string?,value:number?,display:
string?,compact:boolean?,changeMode:string?,changeBaseline:string?,numberEasing:boolean?}export type ProgressProps={name
:string?,description:string?,icon:(string|number)?,range:{number}?,value:number?,steps:number?,text:string?,format:((
value:number,min:number,max:number)->string)?,showValue:boolean?,indeterminate:boolean?}export type ConsoleProps={name:
string?,description:string?,text:string?,height:number?,follow:boolean?,maxLines:number?}export type NotifyProps={title:
string?,content:string?,icon:(string|number)?,duration:number?}export type ToastProps={title:string?,subtitle:string?,
subtitleAbove:boolean?,icon:(string|number)?,avatar:number?,minWidth:number?,duration:number?,position:'Top'|'Bottom'?}
export type PopupBox={title:string?,description:string?,icon:(string|number)?}export type PopupOption={text:string?,
style:string?,callback:(()->())?}export type PopupProps={title:string?,subtitle:string?,icon:(string|number)?,content:
string?,boxes:{PopupBox}?,options:{PopupOption}?,dismissable:boolean?}export type Moveable={MoveTo:(self:any,index:
number)->(),MoveToTop:(self:any)->(),MoveToBottom:(self:any)->(),MoveUp:(self:any)->(),MoveDown:(self:any)->()}export
type Lockable={Lock:(self:any,reason:string?)->(),Unlock:(self:any)->(),IsLocked:(self:any)->boolean}export type Button=
Moveable&Lockable&{}export type Toggle=Moveable&Lockable&{value:boolean,Set:(self:Toggle,value:boolean,skipCallback:
boolean?)->()}export type Slider=Moveable&Lockable&{value:number,Set:(self:Slider,value:number,skipCallback:boolean?)->(
)}export type Dropdown=Moveable&Lockable&{value:{string},Set:(self:Dropdown,value:string|{string},skipCallback:boolean?
)->(),Refresh:(self:Dropdown,options:{string})->(),Add:(self:Dropdown,option:string)->(),Remove:(self:Dropdown,option:
string)->()}export type Input=Moveable&Lockable&{value:string,Set:(self:Input,value:string,skipCallback:boolean?)->()}
export type Keybind=Moveable&Lockable&{value:EnumItem,Set:(self:Keybind,value:EnumItem|string,skipChanged:boolean?)->()}
export type ColorPicker=Moveable&Lockable&{value:Color3,alpha:number,Set:(self:ColorPicker,value:Color3|string,
skipCallback:boolean?)->(),SetAlpha:(self:ColorPicker,alpha:number,skipCallback:boolean?)->()}export type Stat=Moveable&
{value:number,Set:(self:Stat,value:number)->(),ResetBaseline:(self:Stat,value:number?)->()}export type Progress=Moveable
&{value:number,Set:(self:Progress,value:number)->(),Get:(self:Progress)->number,GetPercentage:(self:Progress)->number,
SetRange:(self:Progress,min:number,max:number)->(),SetText:(self:Progress,text:string?)->(),SetIndeterminate:(self:
Progress,state:boolean)->(),Remove:(self:Progress)->()}export type Console=Moveable&{Set:(self:Console,text:string)->(),
Append:(self:Console,line:string)->(),Clear:(self:Console)->(),Get:(self:Console)->string,Copy:(self:Console)->boolean,
SetHeight:(self:Console,height:number)->(),Remove:(self:Console)->()}export type Section=Moveable&{}export type
TabSection={Remove:(self:TabSection)->()}export type Text=Moveable&{name:string,text:string,Set:(self:Text,text:string
)->(),SetTitle:(self:Text,title:string)->()}export type Divider=Moveable&{text:string,Set:(self:Divider,text:string?)->(
)}export type Tag={Set:(self:Tag,props:TagProps)->(),SetColor:(self:Tag,color:Color3)->(),SetText:(self:Tag,text:string?
)->(),SetIcon:(self:Tag,icon:(string|number)?)->(),Remove:(self:Tag)->()}export type Popup={Close:(self:Popup)->()}
export type Group=Moveable&{CreateButton:(self:Group,props:ButtonProps)->Button,CreateToggle:(self:Group,props:
ToggleProps)->Toggle,CreateSwitch:(self:Group,props:ToggleProps)->Toggle,CreateStat:(self:Group,props:StatProps)->Stat,
CreateSlider:(self:Group,props:SliderProps)->Slider,CreateDropdown:(self:Group,props:DropdownProps)->Dropdown?,
CreateSection:(self:Group,props:SectionProps)->Section?,CreateText:(self:Group,props:TextProps)->Text?,CreateDivider:(
self:Group,props:DividerProps?)->Divider?,CreateGroup:(self:Group,props:GroupProps?)->Group}export type Tab={Select:(
self:Tab,noAnimation:boolean?)->(),Deselect:(self:Tab,noAnimation:boolean?)->(),Remove:(self:Tab)->(),CreateButton:(self
:Tab,props:ButtonProps)->Button,CreateToggle:(self:Tab,props:ToggleProps)->Toggle,CreateSwitch:(self:Tab,props:
ToggleProps)->Toggle,CreateSlider:(self:Tab,props:SliderProps)->Slider,CreateDropdown:(self:Tab,props:DropdownProps)->
Dropdown,CreateInput:(self:Tab,props:InputProps)->Input,CreateKeybind:(self:Tab,props:KeybindProps)->Keybind,
CreateColorPicker:(self:Tab,props:ColorPickerProps)->ColorPicker,CreateStat:(self:Tab,props:StatProps)->Stat,
CreateProgress:(self:Tab,props:ProgressProps)->Progress,CreateConsole:(self:Tab,props:ConsoleProps)->Console,
CreateSection:(self:Tab,props:SectionProps)->Section,CreateText:(self:Tab,props:TextProps)->Text,CreateDivider:(self:Tab
,props:DividerProps?)->Divider,CreateGroup:(self:Tab,props:GroupProps?)->Group}export type Window={unloaded:boolean,
Flags:{[string]:any},CreateTab:(self:Window,props:TabProps)->Tab,CreateSection:(self:Window,props:SectionProps)->
TabSection,CreateTag:(self:Window,props:TagProps)->Tag,Notify:(self:Window,props:NotifyProps)->(),Toast:(self:Window,
props:ToastProps)->(),Popup:(self:Window,props:PopupProps)->Popup?,Show:(self:Window)->(),Hide:(self:Window)->(),
ToggleHide:(self:Window)->(),ToggleMinimise:(self:Window)->(),Navigate:(self:Window,tab:string|Tab)->(),ChangeTheme:(
self:Window,theme:Theme)->(),SetLocale:(self:Window,localeId:string)->(),SetTranslator:(self:Window,translator:
Translator?)->(),RegisterTranslations:(self:Window,translations:Translations)->(),Save:(self:Window,name:string?)->
boolean,Load:(self:Window,name:string?)->boolean,ListConfigs:(self:Window)->{string},DeleteConfig:(self:Window,name:
string)->boolean,GetPath:(self:Window)->(string,string),Get:(self:Window,flag:string)->any,Set:(self:Window,flag:string,
value:any)->boolean,Unload:(self:Window)->()}export type Rayfield={CreateWindow:(self:Rayfield,props:WindowProps)->
Window}return{}end)()end,[40]=function()local aa,ab,ac=a(40)local ad return(function(...)local ae,af=ac(ab.Parent.
variables),{}af.enabled=false type HapticTypes={click:Enum.HapticEffectType?,notify:Enum.HapticEffectType?}local ag:
HapticTypes,ah,ai={},pcall(function()Instance.new'HapticEffect':Destroy()return{click=Enum.HapticEffectType.UIHover,
notify=Enum.HapticEffectType.UIClick}end)if ah then ag=ai end local aj:{[Enum.HapticEffectType]:Instance},ak:Instance?={
}function af.setContainer(al:Instance?)ak=al end function af.releaseContainer(al:Instance?)if al==nil or ak==al then ak=
nil end end local function al():Instance if ak and ak.Parent then return ak end return ae.guiContainer end
local function am(b:Enum.HapticEffectType):Instance?local c=aj[b]if c and c.Parent then return c end local d,e=pcall(
Instance.new,'HapticEffect')if not d then return nil end local f=e::any f.Type=b local g=pcall(function()e.Parent=al()
end)if not g then e:Destroy()return nil end aj[b]=e return e end local function b(c:Enum.HapticEffectType?)if not c or
not af.enabled then return end local d=am(c)if d then local e=d::any pcall(e.Play,d)end end function af.click()b(ag.
click)end function af.notify()b(ag.notify)end function af.setEnabled(c:boolean?)af.enabled=c and true or false if not af
.enabled then af.teardown()end end function af.teardown()for c,d in aj do pcall(d.Destroy,d)aj[c]=nil end end return af
end)()end,[41]=function()local aa,ab,ac=a(41)local ad return(function(...)local ae,af=ac(ab.Parent.network),ac(ab.Parent
.log)export type AssetId=number|string export type AssetDownloadUrl=string export type CacheKey=AssetId export type
ResolvedAsset=AssetId export type AssetRequestPayload={Url:string,Method:string}local ag={Enum={AssetDownloadUrl={
RobloxDownloadUrl='https://assetdelivery.roblox.com/v1/asset/?id=%d'::AssetDownloadUrl,RoProxyDownloadUrl=
'https://assetdelivery.roproxy.com/v1/asset?id=%d'::AssetDownloadUrl}}}ag.__index=ag ag.__type='assetResolver'type
AssetResolverState={contentCache:{[CacheKey]:string}?,contentCacheOrder:{CacheKey}?,contentDownloadUrl:AssetDownloadUrl,
pendingRequests:{[CacheKey]:{thread}}}export type AssetResolver=AssetResolverState&{resolve:(self:AssetResolver,value:
unknown)->ResolvedAsset?,getAssetContentFromUrl:(self:AssetResolver,url:string,cacheKey:CacheKey?,forced:boolean?)->
string?,getAssetContentFromId:(self:AssetResolver,id:AssetId,forced:boolean?)->string?}local ah=8 function ag.new(ai:
boolean?,aj:AssetDownloadUrl?):AssetResolver local ak:{[CacheKey]:string}?=if ai then{}else nil local al=setmetatable({
contentCache=ak,contentCacheOrder=if ai then{}::{CacheKey}else nil,contentDownloadUrl=aj or ag.Enum.AssetDownloadUrl.
RobloxDownloadUrl,pendingRequests={}}::AssetResolverState,ag)::any return al end function ag.resolve(ai:AssetResolver,aj
:unknown):ResolvedAsset?if type(aj)=='number'then return aj end if type(aj)~='string'then return nil end if string.sub(
aj,1,11)=='rbxasset://'or string.sub(aj,1,11)=='rbxthumb://'then return aj end local ak=tonumber(string.match(aj,
'^rbxassetid://(%d+)$'))if ak then return ak end return nil end local function ai(aj:unknown):boolean if type(aj)~=
'table'then return false end local ak=aj::{Body:unknown,StatusCode:unknown,Success:unknown}local al=ak.Body if type(al)
~='string'or#al==0 then return false end if type(ak.StatusCode)=='number'then local am=ak.StatusCode::number return am>=
200 and am<300 end if type(ak.Success)=='boolean'then return ak.Success::boolean end return false end function ag.
getAssetContentFromUrl(aj:AssetResolver,ak:string,al:CacheKey?,am:boolean?):string?local b=aj.contentCache if al~=nil
and b and not am then local c=b[al]if c then return c end end local c=aj.pendingRequests if al~=nil then local d=c[al]if
d then table.insert(d,coroutine.running())return coroutine.yield()end c[al]={}end local d,e:string?=(ae.getRequestFn())
if not d then af.warn'No request function available to download asset content.'else local f,g=pcall(d,{Url=ak,Method=
'GET'}::AssetRequestPayload)if f and ai(g)then local h=(g::{Body:string}).Body e=h if al~=nil and b then local i=aj.
contentCacheOrder if i and b[al]==nil then table.insert(i,al)local j=if#i>ah then table.remove(i,1)else nil if j~=nil
then b[j]=nil end end b[al]=h end elseif not am then af.warn('Failed to download asset content for url: '..tostring(ak))
end end if al~=nil then local f=c[al]c[al]=nil if f then for g,h in f do coroutine.resume(h,e)end end end return e end
function ag.getAssetContentFromId(aj:AssetResolver,ak:AssetId,al:boolean?):string?local am=aj:resolve(ak)if not am or
type(am)~='number'then af.warn('Invalid asset id: '..tostring(am))return nil end local b=string.format(aj.
contentDownloadUrl,am)return aj:getAssetContentFromUrl(b,am,al)end return ag end)()end,[42]=function()local aa,ab,ac=a(
42)local ad return(function(...)local ae={}function ae.contrastColor(af:Color3):Color3 local ag=0.299*af.R+0.587*af.G+
0.114*af.B return if ag>0.5 then Color3.fromRGB(0,0,0)else Color3.fromRGB(255,255,255)end function ae.toColorSequence(af
:Color3|ColorSequence):ColorSequence return if typeof(af)=='ColorSequence'then af else ColorSequence.new(af)end function
ae.contrastText(af:Color3):Color3 local ag=0.299*af.R+0.587*af.G+0.114*af.B return if ag>0.6 then Color3.fromRGB(20,20,
20)else Color3.fromRGB(255,255,255)end return ae end)()end,[43]=function()local aa,ab,ac=a(43)local ad return(function(
...)local ae={}ae.fontAsset='rbxassetid://12187365364'ae.version='1.2.6'ae.siaToken=
'sia_rayfield_bd0f30653a58a75bac2987e3'ae.pillResizeInfo=TweenInfo.new(0.4,Enum.EasingStyle.Exponential,Enum.
EasingDirection.Out)ae.icons={close=83277910885129,minimise=108115485663409,maximise=88738500661569,settings=
129180860773723,search=100604009889706,chevron=88479147175134,check=125626312718314,dot=91452555903853,colorpicker=
91452555903853,banner=111263549366178,config=125823673784681,rayfield=80387863064905}ae.accent={on=Color3.fromRGB(23,153
,110),onStroke=Color3.fromRGB(32,201,144)}ae.statAccents={positive={fill=ColorSequence.new(Color3.fromRGB(0,170,127),
Color3.fromRGB(0,134,98)),stroke=ColorSequence.new(Color3.fromRGB(0,213,156),Color3.fromRGB(0,189,135))},negative={fill=
ColorSequence.new(Color3.fromRGB(172,47,47),Color3.fromRGB(135,37,37)),stroke=ColorSequence.new(Color3.fromRGB(255,75,75
),Color3.fromRGB(244,67,67))},neutral={fill=ColorSequence.new(Color3.fromRGB(0,170,127),Color3.fromRGB(0,134,98)),stroke
=ColorSequence.new(Color3.fromRGB(0,213,156),Color3.fromRGB(0,189,135))}}ae.zIndex={elementLock=60,elementLockContent=65
,bottomFade=100,notification=1500,drag=1000,toast=2000,toastContent=2001,restoreContent=100001,restoreInteract=100002}ae
.displayOrder={window=99999,banner=100000,popup=100001}return ae end)()end,[44]=function()local aa,ab,ac=a(44)local ad
return(function(...)local ae={}function ae.itemFromValue(af,ag)local ah,ai=pcall(function()return af:FromValue(ag)end)if
ah and ai then return ai end local aj,ak=pcall(function()return af:GetEnumItems()end)if not aj then return nil end for
al,am in ak do if am.Value==ag then return am end end return nil end return ae end)()end,[45]=function()local aa,ab,ac=
a(45)local ad return(function(...)local ae,af=ac(ab.Parent.services),{}local ag=ae.getService'RunService':IsStudio()
local ah=not ag and typeof(writefile)=='function'and typeof(readfile)=='function'and typeof(isfile)=='function'and
typeof(isfolder)=='function'and typeof(makefolder)=='function'and typeof(listfiles)=='function'and typeof(delfile)==
'function'and typeof(delfolder)=='function'if ah then function af.writefile(ai:string,aj:string)writefile(ai,aj)end
function af.readfile(ai:string):string return readfile(ai)end if typeof(appendfile)=='function'then function af.
appendfile(ai:string,aj:string)appendfile(ai,aj)end end function af.isfile(ai:string):boolean return isfile(ai)end
function af.delfile(ai:string)delfile(ai)end function af.listfiles(ai:string):{string}return listfiles(ai)end function
af.makefolder(ai:string)makefolder(ai)end function af.isfolder(ai:string):boolean return isfolder(ai)end function af.
delfolder(ai:string)delfolder(ai)end elseif ag then local ai=Instance.new'Folder'ai.Name='Filesystem'ai.Parent=ae.
getService'ReplicatedStorage'local function aj(ak:string):{string}local al={}for am in string.gmatch(ak,'[^/]+')do table
.insert(al,am)end return al end local function ak(al:{string},am:boolean):Instance?local b:Instance=ai for c=1,#al-1 do
local d=b:FindFirstChild(al[c])if not d then if not am then return nil end local e=Instance.new'Folder'e.Name=al[c]e.
Parent=b d=e end b=d::Instance end return b end local function al(am:Instance?):StringValue?if am and am:IsA
'StringValue'then return am end return nil end function af.writefile(am:string,b:string)local c=aj(am)assert(#c>0,
'Invalid path')local d=ak(c,true)assert(d,'Invalid path')local e=c[#c]local f=d:FindFirstChild(e)local g=al(f)if g then
g.Value=b else if f then f:Destroy()end local h=Instance.new'StringValue'h.Name=e h.Value=b h.Parent=d end end function
af.readfile(am:string):string local b=aj(am)assert(#b>0,'Invalid path')local c=ak(b,false)assert(c,'File not found: '..
am)local d=c:FindFirstChild(b[#b])local e=al(d)assert(e,'File not found: '..am)return e.Value end function af.isfile(am:
string):boolean local b=aj(am)if#b==0 then return false end local c=ak(b,false)if not c then return false end return al(
c:FindFirstChild(b[#b]))~=nil end function af.listfiles(am:string):{string}local b,c:Instance=aj(am),ai for d,e in b do
local f=c:FindFirstChild(e)if not f or not f:IsA'Folder'then error('Folder not found: '..am)end c=f end local d:{string}
={}for e,f in c:GetChildren()do table.insert(d,am..'/'..f.Name)end return d end function af.delfile(am:string)local b=
aj(am)assert(#b>0,'Invalid path')local c=ak(b,false)assert(c,'File not found: '..am)local d=c:FindFirstChild(b[#b])local
e=al(d)assert(e,'File not found: '..am)e:Destroy()end function af.makefolder(am:string)local b=aj(am)if#b==0 then return
end local c:Instance=ai for d,e in b do local f=c:FindFirstChild(e)if not f then local g=Instance.new'Folder'g.Name=e g.
Parent=c f=g end c=f::Instance end end function af.isfolder(am:string):boolean local b=aj(am)if#b==0 then return false
end local c:Instance=ai for d,e in b do local f=c:FindFirstChild(e)if not f or not f:IsA'Folder'then return false end c=
f end return true end function af.delfolder(am:string)local b=aj(am)assert(#b>0,'Invalid path')local c=ak(b,false)
assert(c,'Folder not found: '..am)local d=c:FindFirstChild(b[#b])assert(d and d:IsA'Folder','Folder not found: '..am)d:
Destroy()end end if af.writefile and not af.appendfile then function af.appendfile(ai:string,aj:string)local ak=if af.
isfile(ai)then af.readfile(ai)else nil af.writefile(ai,if ak then ak..aj else aj)end end function af.ensureFolder(ai:
string)if not af.isfolder(ai)then af.makefolder(ai)end end function af.ensureDir(ai:string)local aj=''for ak in string.
gmatch(ai,'[^/]+')do aj=if aj==''then ak else aj..'/'..ak if not af.isfolder(aj)then af.makefolder(aj)end end end return
af end)()end,[46]=function()local aa,ab,ac=a(46)local ad return(function(...)local ae,af,ag,ah=ac(ab.Parent.filesystem),
ac(ab.Parent.path),'Rayfield',{}ah.__index=ah export type FileSystemManager={root:string,assets:string,getPath:(self:
FileSystemManager,subpath:string?)->string,getAssetsFolder:(self:FileSystemManager,subfolder:string?)->string,
getRootFolder:(self:FileSystemManager)->string}function ah.new(ai:string?):FileSystemManager local aj=ai or ag local ak=
setmetatable({root=aj,assets=aj..'/Assets'},ah)::any pcall(ae.ensureFolder,ak.root)pcall(ae.ensureFolder,ak.assets)
return ak end function ah.getPath(ai,aj:string?):string return af.join(ai.root,aj)end function ah.getAssetsFolder(ai,aj:
string?):string if aj then local ak=af.join(ai.assets,aj)pcall(ae.ensureFolder,ak)return ak end return ai.assets end
function ah.getRootFolder(ai):string return ai.root end return ah end)()end,[47]=function()local aa,ab,ac=a(47)local ad
return(function(...)local ae,af,ag={},2166136261,16777619 local function ah(ai:string):number local aj=af for ak=1,#ai
do aj=bit32.bxor(aj,string.byte(ai,ak))local al=aj%65536 local am=(aj-al)/65536 aj=(((am*ag)%65536)*65536+al*ag)%
4294967296 end return aj end function ae.deriveFlagFromName(ai:string):string local aj=ai:gsub('(%S+)',function(aj:
string):string return aj:sub(1,1):upper()..aj:sub(2,-1)end):gsub('[^%w]','')if aj==''and ai~=''then return string.
format('Flag%08x',ah(ai))end return aj end return ae end)()end,[48]=function()local aa,ab,ac=a(48)local ad return(
function(...)local ae=ac(ab.Parent.services)local af,ag,ah,ai,aj,ak=ae.getService'HttpService',ae.getService'RunService'
,ac(ab.Parent.filesystem),ac(ab.Parent.assetResolver),ac(ab.Parent.log),ac(ab.Parent.path)local function al(am:unknown):
string?local b,c=pcall(function()return af:JSONEncode(am)end)if b and type(c)=='string'then return c else aj.warn(
'Failed to encode JSON:',c)return nil end end local function am(b:string):unknown?local c,d=pcall(function()return af:
JSONDecode(b)end)if c then return d else aj.warn('Failed to decode JSON:',d)return nil end end local b={}b.__type=
'fontManager'export type FontFace={name:string,family:string,weight:number,style:string,assetId:string}export type
FontManifest={name:string,faces:{FontFace}}export type CachedFont={customId:number|string,manifest:FontManifest,
loadedFromDisk:boolean,variants:{[string]:Font}}export type FontCache={[number]:CachedFont}export type
FontResolverOptions={fallbackFont:Font?,saveToDisk:boolean?,skipCache:boolean?}type FontManagerState={_debug:boolean,
_pendingLoads:{[string]:{thread}},rootFolder:string,assetResolver:ai.AssetResolver,defaultOptions:FontResolverOptions,
fontCache:FontCache?}export type FontManager=FontManagerState&{resolve:(self:FontManager,id:number|string)->Font?,
loadFont:(self:FontManager,id:(number|string)?,fontWeight:Enum.FontWeight?,fontStyle:Enum.FontStyle?,saveToDisk:boolean?
,skipCache:boolean?)->Font?,getFontFromId:(self:FontManager,id:number|string)->Font?}export type fontManager=FontManager
local function c(d:unknown):FontManifest?local e=d::any if type(e)~='table'or type(e.name)~='string'or type(e.faces)~=
'table'then return nil end e.name=ak.sanitizeFile(e.name)if#e.name==0 or#e.faces==0 then return nil end for f,g in e.
faces do if type(g)~='table'or type(g.name)~='string'or type(g.assetId)~='string'then return nil end g.name=ak.
sanitizeFile(g.name)if#g.name==0 then return nil end end return e::FontManifest end local d={'\0\1\0\0','OTTO','true',
'ttcf','wOFF','wOF2'}local function e(f:string):boolean for g,h in d do if string.sub(f,1,#h)==h then return true end
end return false end local f=getfenv()local function g(h:Enum.FontWeight,i:Enum.FontStyle):string return tostring(h)..
'|'..tostring(i)end local function h(i:unknown):number?if type(i)=='number'then return i end if type(i)=='string'then
return tonumber(i)end return nil end function b.__index(i:FontManagerState,j:unknown):unknown local k=(b::any)[j]if k~=
nil then return k end local l=h(j)if not l then return nil end local m=i.fontCache if m then local n=m[l]if n then local
o=g(Enum.FontWeight.Regular,Enum.FontStyle.Normal)local p=n.variants and n.variants[o]if p then return p end for q,r in
pairs(n.variants or{})do return r end end end return nil end function b.new(i:string,j:boolean?,k:boolean?,l:ai.
AssetDownloadUrl?,m:FontResolverOptions?):FontManager local n=m or{saveToDisk=true,skipCache=not k or false,fallbackFont
=Font.fromEnum(Enum.Font.SourceSans)}local o=setmetatable({rootFolder=i,fontCache=if k then{}::FontCache else nil,
assetResolver=ai.new(k,l),defaultOptions=n,_debug=j or ag:IsStudio()or false,_pendingLoads={}}::FontManagerState,b)::any
pcall(ah.ensureFolder,i)return o end local function i(j:FontManager,k:number,l:Enum.FontWeight,m:Enum.FontStyle,n:string
):Font?local o=j.rootFolder..'/'..k..'.json'if typeof(ah.isfile)~='function'then return j.defaultOptions.fallbackFont
end local p,q:string?=false if ag:IsStudio()and j._debug then aj.warn
[[Font manifest loading is not supported in Studio. Using default font manifest for testing.]]q=
[[{"name":"Inter","faces":[{"name":"Thin","weight":100,"style":"normal","assetId":"rbxassetid://12187277209"},{"name":"Extra Light","weight":200,"style":"normal","assetId":"rbxassetid://12187293441"},{"name":"Light","weight":300,"style":"normal","assetId":"rbxassetid://12187268450"},{"name":"Regular","weight":400,"style":"normal","assetId":"rbxassetid://12187266066"},{"name":"Medium","weight":500,"style":"normal","assetId":"rbxassetid://12187336822"},{"name":"Semi Bold","weight":600,"style":"normal","assetId":"rbxassetid://12187254443"},{"name":"Bold","weight":700,"style":"normal","assetId":"rbxassetid://12187275575"},{"name":"Extra Bold","weight":800,"style":"normal","assetId":"rbxassetid://12187267750"},{"name":"Black","weight":900,"style":"normal","assetId":"rbxassetid://12187359223"}]}]]
elseif ah.isfile(o)then local r,s=pcall(ah.readfile,o)q=r and s or nil else q=j.assetResolver:getAssetContentFromId(k,
false)p=q~=nil end local r:FontManifest?if q then local s,t=pcall(am,q)if s and t then r=c(t)else if j._debug then aj.
warn('Failed to parse font manifest for font id: '..tostring(k)..'. Error: '..tostring(t))end end else return j.
defaultOptions.fallbackFont end if not r then if j._debug then aj.warn('Font manifest is nil for font id: '..tostring(k)
)end pcall(ah.delfile,o)return j.defaultOptions.fallbackFont end if p and q then pcall(ah.writefile,o,q)end local s,t=j.
rootFolder..'/'..r.name,true if not pcall(ah.ensureFolder,s)then return j.defaultOptions.fallbackFont end for u,v in
ipairs(r.faces)do local w=s..'/'..v.name:gsub(' ','-')..'.ttf'if ah.isfile(w)then local x,y=pcall(ah.readfile,w)if not x
or type(y)~='string'or not e(y)then pcall(ah.delfile,w)end end if not ah.isfile(w)then local x=j.assetResolver:resolve(v
.assetId)local y=if x~=nil then j.assetResolver:getAssetContentFromId(x,false)else nil if not y or not e(y)then t=false
if j._debug then aj.warn('Font face content is missing or not a font for font id: '..tostring(k)..', face: '..v.name)end
continue end pcall(ah.writefile,w,y)end local x,y=pcall(f.getcustomasset,w)if x and type(y)=='string'then r.faces[u].
assetId=y if j._debug then aj.print('Loaded font face for id: '..tostring(k)..', face: '..v.name)end else t=false if j.
_debug then aj.warn('Failed to load font face for id: '..tostring(k)..', face: '..v.name)end end end if not t then
return j.defaultOptions.fallbackFont end local u=al(r)if not u or not pcall(ah.writefile,s..'/manifest.json',u)then
return j.defaultOptions.fallbackFont end local v,w=pcall(f.getcustomasset,s..'/manifest.json')if not v or not w then if
j._debug then aj.warn('Failed to load font manifest for id: '..tostring(k))end return j.defaultOptions.fallbackFont end
local x,y=pcall(Font.new,w::any,l,m)if not x or not y then if j._debug then aj.warn('Failed to load font for id: '..
tostring(k))end return j.defaultOptions.fallbackFont end local z=j.fontCache if z then z[k]={customId=w,manifest=r,
loadedFromDisk=true,variants={[n]=y}}if j._debug then aj.print('Cached font for id: '..tostring(k))end end return y end
function b.loadFont(j:FontManager,k:(number|string)?,l:Enum.FontWeight?,m:Enum.FontStyle?,n:boolean?,o:boolean?):Font?if
n==nil then n=j.defaultOptions.saveToDisk end if o==nil then o=j.defaultOptions.skipCache end local p,q=l or Enum.
FontWeight.Regular,m or Enum.FontStyle.Normal local r,s=g(p,q),j.assetResolver:resolve(k)local t=h(s)if not t then aj.
warn('Invalid font id: '..tostring(k))return j.defaultOptions.fallbackFont end local u=j.fontCache if u and not o then
local v=u[t]if v then local w=v.variants and v.variants[r]if w then if j._debug then aj.print(
'Loaded font from cache for id: '..tostring(t))end return w end local x,y=pcall(Font.new,v.customId::any,p,q)if x and y
then v.variants=v.variants or{}v.variants[r]=y if j._debug then aj.print('Loaded font variant from cache for id: '..
tostring(t))end return y else if j._debug then aj.warn('Failed to load font from cache for id: '..tostring(t))end u[t]=
nil return j.defaultOptions.fallbackFont end end end if not n then if j._debug then aj.warn
[[Font loading without saving to disk can be detected by Anti-cheats.]]end return j.defaultOptions.fallbackFont end
local v,w=j._pendingLoads,tostring(t)..'|'..r local x=v[w]if x then table.insert(x,coroutine.running())return coroutine.
yield()end v[w]={}local y,z=pcall(i,j,t,p,q,r)local A=if y then z else j.defaultOptions.fallbackFont x=v[w]v[w]=nil if x
then for B,C in x do coroutine.resume(C,A)end end return A end function b.resolve(j:FontManager,k:number|string):Font?
local l=h(k)if not l then return nil end local m=j.fontCache if m then local n=m[l]if n then if j._debug then aj.print(
'Resolved font for id: '..tostring(l))end for o,p in pairs(n.variants or{})do return p end end end return nil end
function b.getFontFromId(j:FontManager,k:number|string):Font?return j:resolve(k)end return b end)()end,[49]=function()
local aa,ab,ac=a(49)local ad return(function(...)local ae,af,ag,ah={},ac(ab.Parent.textMetrics),ac(ab.Parent.colors),ac(
ab.Parent.flagNames)ae.textWidth=af.textWidth ae.textHeight=af.textHeight ae.deriveFlagFromName=ah.deriveFlagFromName ae
.contrastColor=ag.contrastColor ae.toColorSequence=ag.toColorSequence ae.contrastText=ag.contrastText return ae end)()
end,[50]=function() return {start=function(...) return false end} end,[51]=function()local aa,ab,ac=a(51)
local ad return(function(...)local ae,af=ac(ab.Parent.imageCache),ac(ab.Parent.variables)type AvatarCallback=ae.
AvatarCallback type PreloadCallback=ae.PreloadCallback local ag={}ag.rewrites=ae.rewrites ag.onBlock=nil::((unknown)->()
)?type PendingProperties={[string]:boolean}ag.pending={}::{[number]:{[Instance]:PendingProperties}}local ah,ai:{[string]
:boolean}=false,{Image=true,HoverImage=true,PressedImage=true}local function aj(ak:unknown):number?if type(ak)=='number'
then return ak elseif type(ak)=='string'then return tonumber(string.match(ak,'^rbxassetid://(%d+)$'))end return nil end
local function ak(al:unknown):string if ag.onBlock then ag.onBlock(al)end return''end function ag.preload(al:
PreloadCallback?):(boolean,number)ah=false return ae.preload(function(am)ah=true table.clear(ag.pending)if al then al(am
)end end)end function ag.avatar(al:number,am:AvatarCallback?):string if not af.secureMode then return`rbxthumb://type=AvatarHeadShot&id={
al}&w=48&h=48`end return ae.avatar(al,am)end function ag.assign(al:Instance,am:string,b:unknown)local c=al::any if not
ai[am]then c[am]=b return end c[am]=ag.resolve(b)if af.secureMode and not ah then local d=aj(b)if d and not ag.rewrites[
d]then local e=ag.pending[d]if not e then e=setmetatable({},{__mode='k'})::any ag.pending[d]=e end local f=e[al]if not f
then f={}e[al]=f end f[am]=true end end end ae.onCached=function(al:number)local am=ag.pending[al]if not am then return
end local b=ag.rewrites[al]if b then for c,d in am do if c.Parent then local e=c::any for f in d do e[f]=b end end end
end ag.pending[al]=nil end function ag.resolve(al:unknown):string if al==nil or al==0 or al==''then return''end if type(
al)=='string'then if string.sub(al,1,11)=='rbxasset://'then return al end if string.sub(al,1,11)=='rbxthumb://'then
return if af.secureMode then ak(al)else al end end local am:number?if type(al)=='number'then am=al elseif type(al)==
'string'then am=tonumber(string.match(al,'^rbxassetid://(%d+)$'))end local b=if am then ag.rewrites[am]else nil if b
then return b end if af.secureMode then return ak(al)end if type(al)=='number'then return'rbxassetid://'..al end if
type(al)=='string'then return al end return ak(al)end return ag end)()end,[52]=function()local aa,ab,ac=a(52)local ad
return(function(...)local ae,af,ag,ah=ac(ab.Parent.filesystem),ac(ab.Parent.path),ac(ab.Parent.variables),ac(ab.Parent.
constants)export type RewriteMap={[number]:string}export type CacheSettledCallback=(failed:number)->()export type
PreloadCallback=CacheSettledCallback export type AvatarCallback=(uri:string)->()export type OnCachedCallback=(id:number
)->()export type ThumbnailEntry={state:string?,imageUrl:string?}export type ThumbnailResponse={data:{ThumbnailEntry}?}
local ai,aj,ak,al,am,b,c,d:{[number]:string}={},ag.fileSystemManager:getRootFolder(),ag.fileSystemManager:
getAssetsFolder(),ag.assetResolver,[[https://raw.githubusercontent.com/SiriusSoftwareLtd/rayfield-gen2/main/assets/]],48
,[[https://thumbnails.roblox.com/v1/users/avatar-headshot?userIds=%d&size=%dx%d&format=Png&isCircular=false]],{}for e,f
in ah.icons do local g=f::number d[g]=am..tostring(g)..'.png'end local e=0 for f in d do e+=1 end ai.rewrites={}::
RewriteMap ai.onCached=nil::OnCachedCallback?local f='\137PNG\r\n\26\n'local function g(h:string,i:string):string?if
type(getfenv().getcustomasset)~='function'or typeof(ae.isfile)~='function'then return nil end if not ae.isfile(h)then
pcall(ae.ensureFolder,aj)pcall(ae.ensureFolder,ak)local j=al:getAssetContentFromUrl(i,h,false)if not j or string.sub(j,1
,8)~=f then return nil end if not pcall(ae.writefile,h,j)then return nil end end local j,k=pcall(getfenv().
getcustomasset,h)return if j and type(k)=='string'then k else nil end local function h(i:number):string return af.join(
ak,'avatar_'..tostring(i)..'.png')end local function i(j:string):string?local k,l=pcall(function()return ag.httpService:
JSONDecode(j)end)if not k or type(l)~='table'then return nil end local m=(l::ThumbnailResponse).data if type(m)~='table'
then return nil end local n=m[1]if type(n)~='table'then return nil end local o=n::ThumbnailEntry if o.state=='Completed'
and type(o.imageUrl)=='string'then return o.imageUrl end return nil end local function j(k:number):string?local l:string
?for m=1,4 do local n=al:getAssetContentFromUrl(string.format(c,k,b,b),'avatar:'..tostring(k),m>1)if n then local o=i(n)
if o then l=o break end end if m<4 then task.wait(0.3)end end if not l then return nil end return g(h(k),l)end local k:{
[number]:{AvatarCallback}},l:{[number]:boolean}={},{}function ai.preload(m:PreloadCallback?):(boolean,number)local n=
getfenv()if type(n.getcustomasset)~='function'or typeof(ae.isfile)~='function'then if m then task.defer(m,e)end return
false,e end local o=ai.rewrites table.clear(o)local function p()if not m then return end local q=0 for r in d do if not
o[r]then q+=1 end end m(q)end local q,r,s=0,0,true for t,u in d do local v,w:string?=(af.join(ak,tostring(t)..'.png'))if
ae.isfile(v)then local x,y=pcall(n.getcustomasset,v)w=if x and type(y)=='string'then y else nil end if w then o[t]=w
else r+=1 q+=1 task.spawn(function()local x=g(v,u)if x then o[t]=x if ai.onCached then pcall(ai.onCached,t)end end q-=1
if q==0 and not s then p()end end)end end s=false if q==0 then p()end return r==0,r end function ai.avatar(m:unknown,n:
AvatarCallback?):string if type(m)~='number'then return''end if typeof(ae.isfile)~='function'then return''end local o=h(
m)if ae.isfile(o)then local p,q=pcall(getfenv().getcustomasset,o)if p and type(q)=='string'then return q end end if l[m]
then return''end local p=k[m]if p then if n then table.insert(p,n)end return''end if n then k[m]={n}task.spawn(function(
)local q,r=j(m),k[m]k[m]=nil if not q then l[m]=true return end if r then for s,t in r do pcall(t,q)end end end)end
return''end return ai end)()end,[53]=function()local aa,ab,ac=a(53)local ad return(function(...)local ae,af={},64 local
ag,ah,ai=af-1,38,3 export type Mode='top'|'sidebar'export type Layout={mode:Mode,topbarHeight:number,chromeHeight:number
,pageDirection:Enum.FillDirection,fadeSize:UDim2,fadeTransparency:NumberSequence,fadeCorners:{string}?,tabStripTop:
number?,tabStripHeight:number?,railWidth:number?,railCollapsedWidth:number?,railCollapseBelow:number?,rowHeight:number?,
rowCornerRadius:number?,rowSpacing:number?,railPadding:number?,rowInset:number?,rowPadding:number?,rowContentSpacing:
number?,rowIconSize:number?,footerHeight:number?,avatarSize:number?,cardTransparency:number?,cardStrokeRotation:number?,
cardStrokeTransparency:NumberSequence?,cardCorners:{string}?}ae.top={mode='top'::Mode,topbarHeight=af,chromeHeight=ag+ah
+ai,tabStripTop=ag,tabStripHeight=ah,pageDirection=Enum.FillDirection.Horizontal,fadeSize=UDim2.new(1,0,-9.3E-2,100),
fadeTransparency=NumberSequence.new{NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(0.4414,0),
NumberSequenceKeypoint.new(0.7007,0.631),NumberSequenceKeypoint.new(1,1)}}::Layout ae.sidebar={mode='sidebar'::Mode,
topbarHeight=af,chromeHeight=af,railWidth=219,railCollapsedWidth=64,railCollapseBelow=589,rowHeight=38,rowCornerRadius=
14,rowSpacing=4,railPadding=17,rowInset=15,rowPadding=10,rowContentSpacing=6,rowIconSize=20,footerHeight=60,avatarSize=
34,pageDirection=Enum.FillDirection.Vertical,cardTransparency=0.98,cardStrokeRotation=55,cardCorners={'TopLeftRadius',
'BottomRightRadius'},cardStrokeTransparency=NumberSequence.new{NumberSequenceKeypoint.new(0,0.9),NumberSequenceKeypoint.
new(0.128,0.95),NumberSequenceKeypoint.new(0.414,0.985),NumberSequenceKeypoint.new(1,1)},fadeSize=UDim2.new(1,0,0,55),
fadeTransparency=NumberSequence.new{NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(0.377,0),
NumberSequenceKeypoint.new(1,1)},fadeCorners={'BottomRightRadius'}}::Layout function ae.get(aj:unknown):Layout?if aj==
'sidebar'then return ae.sidebar elseif aj=='top'then return ae.top end return nil end function ae.railWidthFor(aj:Layout
,ak:number):number if aj.mode~='sidebar'then return 0 end local al=aj.railWidth::number if ak<(aj.railCollapseBelow::
number)then return aj.railCollapsedWidth::number end return al end return ae end)()end,[54]=function()local aa,ab,ac=a(
54)local ad return(function(...)local ae,af,ag=ac(ab.Parent.variables),ac(ab.Parent.log),{}export type LocaleToken={[any
]:string}export type Translator=(source:string,localeId:string)->string?export type TranslationTables={[string]:{[string
]:string}}ag.strings={}::TranslationTables ag.current='en'ag.translator=nil::Translator?local ah={}local function ai(aj:
string):string return string.match(aj,'^(%a+)')or aj end function ag.t(aj:unknown):unknown if type(aj)~='string'or aj==
''then return aj end return{[ah]=aj}end function ag.isToken(aj:unknown):boolean return type(aj)=='table'and type((aj::{[
any]:unknown})[ah])=='string'end function ag.sourceOf(aj:LocaleToken):string return aj[ah]end function ag.resolve(aj:
unknown):any if type(aj)~='string'then return aj end if ag.translator then local ak,al=pcall(ag.translator,aj,ag.current
)if ak and type(al)=='string'and al~=''then return al end end local ak=ag.strings[ag.current]if ak and ak[aj]then return
ak[aj]end local al=ag.strings[ai(ag.current)]if al and al[aj]then return al[aj]end return aj end function ag.register(aj
:TranslationTables?)if type(aj)~='table'then return end for ak,al in aj do if type(ak)=='string'and type(al)=='table'
then ak=string.lower(ak)local am=ag.strings[ak]if not am then am={}ag.strings[ak]=am end for b,c in al do if type(b)==
'string'and type(c)=='string'then am[b]=c else af.warn(`Rayfield: skipping a '{ak}' translation, entries must be string to string.`
)end end end end end function ag.setActive(aj:string?):string ag.current=if type(aj)=='string'and aj~=''then string.
lower(aj)else'en'return ag.current end function ag.detect():string local aj=ae.localizationService.RobloxLocaleId if
type(aj)=='string'and aj~=''then return string.lower(aj)end return'en'end return ag end)()end,[55]=function()local aa,ab
,ac=a(55)local ad return(function(...)local function ae<T>(af:T):T local ag=af::any function ag.Lock(ah,ai:string?)ah.
window:_setElementLocked(ah,true,ai)end function ag.Unlock(ah)ah.window:_setElementLocked(ah,false)end function ag.
IsLocked(ah):boolean return ah.locked==true end return af end return ae end)()end,[56]=function()local aa,ab,ac=a(56)
local ad return(function(...)local ae,af=ac(ab.Parent.runtime),{}type SuppressPredicate=()->boolean local function ag():
boolean return ae.secureMode end local ah:SuppressPredicate,ai:SuppressPredicate?=ag function af.setSecureModeSource(aj:
SuppressPredicate?)ah=if type(aj)=='function'then aj else ag end function af.setSuppressPredicate(aj:SuppressPredicate?)
ai=if type(aj)=='function'then aj else nil end local function aj():boolean if ai and ai()then return true end return ah(
)end function af.warn(...)if aj()then return end warn(...)end function af.print(...)if aj()then return end print(...)end
return af end)()end,[57]=function()local aa,ab,ac=a(57)local ad return(function(...)local function ae<T>(af:T):T local
ag=af::any function ag.MoveTo(ah,ai:number)ah.tab:_moveElement(ah,ai)end function ag.MoveToTop(ah)ah.tab:_moveElement(ah
,1)end function ag.MoveToBottom(ah)ah.tab:_moveElement(ah,#ah.tab.elements)end function ag.MoveUp(ah)local ai=table.
find(ah.tab.elements,ah)if ai then ah.tab:_moveElement(ah,ai-1)end end function ag.MoveDown(ah)local ai=table.find(ah.
tab.elements,ah)if ai then ah.tab:_moveElement(ah,ai+1)end end return af end return ae end)()end,[58]=function()local aa
,ab,ac=a(58)local ad return(function(...)local ae={}ae.__index=ae export type RequestFn=(...any)->any function ae.
getRequestFn(af:any?):RequestFn?af=af or getfenv()return af.request or af.http_request or(af.http and af.http.request)or
(af.syn and af.syn.request)or(af.fluxus and af.fluxus.request)end return ae end)()end,[59]=function()local aa,ab,ac=a(59
)local ad return(function(...)local ae=ac(ab.Parent.variables)local af,ag=ae.textService,{}ag.__index=ag local ah=20
local function ai(aj,ak,al)local am=Instance.new'GetTextBoundsParams'am.Text=al am.Font=aj am.Size=ak am.Width=math.huge
local b,c=pcall(af.GetTextBoundsAsync,af,am)return if b then c else Vector2.new(ak*0.6,ak)end local aj={}local function
ak(al,am)local b=tostring(al.Family)..'|'..tostring(al.Weight)..'|'..tostring(al.Style)..'|'..tostring(am)local c=aj[b]
if c then return c end local d,e={},0 for f=0,9 do local g=math.ceil(ai(al,am,tostring(f)).X)d[f]=g if g>e then e=g end
end c={advance=d,maxWidth=e}aj[b]=c return c end function ag.new(al,am,b)b=b or{}local c=setmetatable({window=al,
container=am,textSize=b.textSize or 16,transparency=b.transparency or 1,duration=b.duration or 0.55,slots={},length=0},
ag)c.roll=TweenInfo.new(c.duration,Enum.EasingStyle.Quint,Enum.EasingDirection.Out)c.zIndex=math.max(am.ZIndex+1,6)c.
height=math.ceil(c.textSize)local d=ak(al.theme.Font,c.textSize)c.advance=d.advance c.maxWidth=d.maxWidth al:Create(
'UIListLayout',{FillDirection=Enum.FillDirection.Horizontal,VerticalAlignment=Enum.VerticalAlignment.Center,
HorizontalAlignment=b.alignment or Enum.HorizontalAlignment.Left,SortOrder=Enum.SortOrder.LayoutOrder,Padding=UDim.new(0
,0),Parent=am})return c end function ag._reel(al,am)local b=al.slots[am]if b.reel then return b.reel end local c=al.
window:Create('Frame',{Name='Reel',Size=UDim2.fromOffset(al.maxWidth,al.height),BackgroundTransparency=1,BorderSizePixel
=0,ClipsDescendants=true,ZIndex=al.zIndex,Parent=al.container})local d=al.window:Create('Frame',{Size=UDim2.fromOffset(
al.maxWidth,al.height),AnchorPoint=Vector2.new(0.5,0),Position=UDim2.new(0.5,0,0,0),BackgroundTransparency=1,
BorderSizePixel=0,ZIndex=al.zIndex,Parent=c})for e=0,ah-1 do al.window:Create('TextLabel',{Text=tostring(e%10),Position=
UDim2.fromOffset(0,e*al.height),Size=UDim2.fromOffset(al.maxWidth,al.height),BackgroundTransparency=1,BorderSizePixel=0,
TextSize=al.textSize,TextXAlignment=Enum.TextXAlignment.Center,TextYAlignment=Enum.TextYAlignment.Center,
TextTransparency=al.transparency,ZIndex=al.zIndex,Parent=d},{TextColor3='ContentColor',FontFace='Font'})end local e={
cell=c,strip=d,digit=0,target=0,stripTween=nil,sizeTween=nil}b.reel=e return e end function ag._static(al,am)local b=al.
slots[am]if b.static then return b.static end local c=al.window:Create('TextLabel',{Name='Static',Size=UDim2.fromOffset(
0,al.height),AutomaticSize=Enum.AutomaticSize.X,BackgroundTransparency=1,BorderSizePixel=0,TextSize=al.textSize,
TextXAlignment=Enum.TextXAlignment.Center,TextYAlignment=Enum.TextYAlignment.Center,TextTransparency=al.transparency,
ZIndex=al.zIndex,Parent=al.container},{TextColor3='ContentColor',FontFace='Font'})b.static=c return c end local function
al(am)if am.stripTween then am.stripTween:Cancel()am.stripTween=nil end if am.sizeTween then am.sizeTween:Cancel()am.
sizeTween=nil end end function ag._reelSnap(am,b,c)al(b)b.cell.Size=UDim2.fromOffset(am.advance[c],am.height)b.strip.
Position=UDim2.new(0.5,0,0,-c*am.height)b.digit=c b.target=c end function ag._reelRoll(am,b,c,d)if b.stripTween or b.
sizeTween then am:_reelSnap(b,b.target)end local e=b.digit if e==c then return end local f,g if d then f=e g=e+(c-e)%10
else f=e+10 g=f-(e-c)%10 end b.strip.Position=UDim2.new(0.5,0,0,-f*am.height)b.target=c local h,i=ae.tweenService:
Create(b.strip,am.roll,{Position=UDim2.new(0.5,0,0,-g*am.height)}),ae.tweenService:Create(b.cell,am.roll,{Size=UDim2.
fromOffset(am.advance[c],am.height)})b.stripTween=h b.sizeTween=i h.Completed:Connect(function(j)if j==Enum.
PlaybackState.Completed and b.stripTween==h then am:_reelSnap(b,c)end end)h:Play()i:Play()b.digit=c end function ag.
_putDigit(am,b,c,d,e)local f=am:_reel(b)local g=not f.cell.Visible f.cell.Visible=true f.cell.LayoutOrder=-b if am.slots
[b].static then am.slots[b].static.Visible=false end if e and not g then am:_reelRoll(f,c,d)else am:_reelSnap(f,c)end
end function ag._putStatic(am,b,c)local d=am:_static(b)if not d.Visible then d.TextTransparency=am.transparency end d.
Text=c d.Visible=true d.LayoutOrder=-b if am.slots[b].reel then am.slots[b].reel.cell.Visible=false end end function ag.
_hide(am,b)local c=am.slots[b]if not c then return end if c.reel then c.reel.cell.Visible=false end if c.static then c.
static.Visible=false end end function ag._render(am,b,c,d)b=tostring(b)if b==am._lastText then return end am._lastText=b
local e={}for f,g in utf8.codes(b)do table.insert(e,utf8.char(g))end local f=#e for g=0,math.max(f,am.length)-1 do am.
slots[g]=am.slots[g]or{}if g<f then local h=e[f-g]if h:match'%d'then am:_putDigit(g,tonumber(h),d,c)else am:_putStatic(g
,h)end else am:_hide(g)end end am.length=f end function ag.to(am,b,c)am:_render(b,true,c)end function ag.snap(am,b)am:
_render(b,false,true)end function ag.reveal(am,b,c,d)am.transparency=b for e,f in am.slots do if f.static and f.static.
Visible then am.window:_reveal(f.static,{TextTransparency=b},c,d)end if f.reel then for g,h in f.reel.strip:GetChildren(
)do if h:IsA'TextLabel'then am.window:_reveal(h,{TextTransparency=b},c,d)end end end end end return ag end)()end,[60]=
function()local aa,ab,ac=a(60)local ad return(function(...)type OrderedElement={main:GuiObject,descriptor:{main:
GuiObject}?}local function ae(af:OrderedElement,ag:number)af.main.LayoutOrder=ag if af.descriptor then af.descriptor.
main.LayoutOrder=ag+1 end end return ae end)()end,[61]=function()local aa,ab,ac=a(61)local ad return(function(...)local
ae={}function ae.join(af:string,ag:string?):string if not ag or ag==''then return af end return af..'/'..ag end
local function af(ag:string):string local ah repeat ah=ag ag=ag:gsub('%.%.','')until ag==ah return ag end function ae.
sanitizeFolder(ag:unknown):string local ah=tostring(ag):gsub('\\','/'):gsub('[:<>"|?*%c]','')ah=af(ah):gsub('/+','/')
return(ah:gsub('^/+',''))end function ae.sanitizeFile(ag:unknown):string local ah=tostring(ag):gsub('[/\\]',''):gsub(
'[:<>"|?*%c]','')return af(ah)end function ae.basename(ag:unknown):string return tostring(ag):match'[^/\\]+$'or
tostring(ag)end function ae.stripExtension(ag:unknown,ah:string?):string if ah and ah~=''then local ai=tostring(ag)if ai
:sub(-#ah)==ah then return ai:sub(1,-#ah-1)end return ai end local ai=tostring(ag):match'^(.+)%.%w+$'return ai or
tostring(ag)end return ae end)()end,[62]=function()local aa,ab,ac=a(62)local ad return(function(...)local ae,af,ag={},
ac(ab.Parent.persistenceConfig),ac(ab.Parent.persistenceSettings)ae.getPath=af.getPath ae.save=af.save ae.load=af.load
ae.applyTo=af.applyTo ae.list=af.list ae.delete=af.delete ae.getSettingsPath=ag.getSettingsPath ae.saveSettings=ag.
saveSettings ae.loadSettings=ag.loadSettings return ae end)()end,[63]=function()local aa,ab,ac=a(63)local ad return(
function(...)local ae,af,ag,ah,ai,aj,ak=ac(ab.Parent.variables),ac(ab.Parent.filesystem),ac(ab.Parent.log),ac(ab.Parent.
path),ac(ab.Parent.persistencePaths),ac(ab.Parent.persistenceWrite),{}type PersistedControl={value:unknown,flag:string?,
_canBeNil:boolean?,_serialize:((PersistedControl)->unknown)?,_deserialize:((PersistedControl,unknown)->())?,Set:(
PersistedControl,unknown)->()}type ConfigWindow={controls:{[string]:PersistedControl},configuration:{fileName:string?,
customFolder:string?},name:string,_loading:boolean?,_loadedConfig:{[string]:unknown}?,_loadedConfigPath:string?}function
ak.getPath(al:ConfigWindow,am:unknown?):(string?,string?)return ai.getConfigPath(al,am)end function ak.save(al:
ConfigWindow,am:unknown?):boolean local b,c=ak.getPath(al,am)if not b or not c then ag.warn(
"Rayfield: configuration name '"..tostring(am).."' has no usable characters")return false end if typeof(af.writefile)~=
'function'then return false end local d:{[string]:unknown}={}for e,f in al.controls do local g,h=pcall(function()local g
=f._serialize if g then return g(f)end return f.value end)if g then d[e]=h else ag.warn(
"Rayfield: Failed to serialize flag '"..tostring(e).."' - "..tostring(h))end end local e=al._loadedConfig if e and al.
_loadedConfigPath==c then for f,g in e do if al.controls[f]==nil then d[f]=g end end end local f,g=pcall(ae.httpService.
JSONEncode,ae.httpService,d)if not f then ag.warn('Rayfield: Failed to encode configuration - '..tostring(g))return
false end local h,i=pcall(function()aj.write(b,c,g)end)if not h then ag.warn('Rayfield: Failed to save configuration - '
..tostring(i))return false end if al._loadedConfigPath==nil or al._loadedConfigPath==c then al._loadedConfig=d al.
_loadedConfigPath=c end return true end local function al(am:string):({[string]:unknown}?,string?)if not af.isfile(am)
then return nil,nil end local b,c=pcall(af.readfile,am)if not b or type(c)~='string'then ag.warn
'Rayfield: Failed to read configuration file'return nil,nil end local d,e=pcall(ae.httpService.JSONDecode,ae.httpService
,c)if not d or type(e)~='table'then return nil,c end return e::{[string]:unknown},c end local function am(b:string):
string local c=ah.stripExtension(b,'.rfld')local d,e=c..' (Incorrect Format).rfld',2 while e<=100 and af.isfile(d)do d=c
..' (Incorrect Format '..e..').rfld'e+=1 end return d end function ak.load(b:ConfigWindow,c:unknown?):boolean local d,e=
ak.getPath(b,c)if not d or not e then ag.warn("Rayfield: configuration name '"..tostring(c)..
"' has no usable characters")return false end if typeof(af.isfile)~='function'then return false end local f,g=al(e)if
not f and af.isfile(e)then local h,i=al(aj.tempPathFor(e))if h and i then f=h pcall(aj.write,d,e,i)end end if not f then
if g then ag.warn[[Rayfield: Configuration file has an invalid format, backing up and resetting]]local h=am(e)pcall(
function()af.ensureDir(d)af.writefile(h,g)af.delfile(e)end)end return false end local h,i=f::{[string]:unknown},b.
_loading b._loading=true local j,k=pcall(function()for j,k in b.controls do ak.applyTo(k,h[j])end end)b._loading=i if
not j then ag.warn('Rayfield: Failed to apply configuration - '..tostring(k))end b._loadedConfig=h b._loadedConfigPath=e
return true end function ak.applyTo(b:PersistedControl,c:unknown)if c==nil and not b._canBeNil then return end local d,e
=pcall(function()local d=b._deserialize if d then d(b,c)else b:Set(c)end end)if not d then ag.warn(
"Rayfield: Failed to restore flag '"..tostring(b.flag).."' - "..tostring(e))end end function ak.list(b:ConfigWindow):{
string}local c,d:{string}=ak.getPath(b),{}if not c then return d end local e,f=pcall(af.listfiles,c)if not e or type(f)
~='table'then return d end for g,h in f do local i=ah.basename(h)if i:sub(-5)=='.rfld'then local j=ah.stripExtension(i,
'.rfld')if j and j~=''and not j:find' %(Incorrect Format[^%)]*%)$'then table.insert(d,j)end end end table.sort(d)return
d end function ak.delete(b:ConfigWindow,c:unknown):boolean if type(c)~='string'or c==''then return false end local d,e=
ak.getPath(b,c)if not e then return false end if typeof(af.isfile)~='function'or not af.isfile(e)then return false end
pcall(af.delfile,aj.tempPathFor(e))return(pcall(af.delfile,e))end return ak end)()end,[64]=function()local aa,ab,ac=a(64
)local ad return(function(...)local ae,af,ag=ac(ab.Parent.variables),ac(ab.Parent.path),{}type ConfigWindow={
configuration:{fileName:string?,customFolder:string?},name:string}function ag.getConfigPath(ah:ConfigWindow,ai:unknown?)
:(string?,string?)local aj=ae.fileSystemManager:getPath'Configurations'if ah.configuration.customFolder then aj=af.join(
aj,af.sanitizeFolder(ah.configuration.customFolder))end if ai~=nil then local ak=af.sanitizeFile(ai)if ak==''then return
nil,nil end return aj,af.join(aj,ak..'.rfld')end local ak=af.sanitizeFile(ah.configuration.fileName or ah.name)if ak==''
then ak=af.sanitizeFile(ah.name)end if ak==''then ak='Configuration'end return aj,af.join(aj,ak..'.rfld')end function ag
.getSettingsPath():(string,string)local ah=ae.fileSystemManager:getPath'Settings'return ah,af.join(ah,'rayfield.rfld')
end return ag end)()end,[65]=function()local aa,ab,ac=a(65)local ad return(function(...)local ae,af,ag,ah,ai,aj=ac(ab.
Parent.variables),ac(ab.Parent.filesystem),ac(ab.Parent.persistencePaths),ac(ab.Parent.persistenceWrite),ac(ab.Parent.
enums),{}type SettingsWindow={settings:{toggleKeybind:EnumItem,mouseOverride:boolean,keepOnScreen:boolean,welcomeToast:
boolean,haptics:boolean,showProfile:boolean,usageAnalytics:boolean}}type DecodedSettings={toggleKeybind:{[number]:
unknown}?,mouseOverride:unknown?,keepOnScreen:unknown?,welcomeToast:unknown?,haptics:unknown?,showProfile:unknown?,
usageAnalytics:unknown?}function aj.getSettingsPath():(string,string)return ag.getSettingsPath()end function aj.
saveSettings(ak:SettingsWindow):boolean local al,am=aj.getSettingsPath()local b:{[string]:unknown}={toggleKeybind={
tostring(ak.settings.toggleKeybind.EnumType),ak.settings.toggleKeybind.Value}::{unknown},mouseOverride=ak.settings.
mouseOverride,keepOnScreen=ak.settings.keepOnScreen,welcomeToast=ak.settings.welcomeToast,haptics=ak.settings.haptics,
showProfile=ak.settings.showProfile,usageAnalytics=ak.settings.usageAnalytics}local c,d=pcall(ae.httpService.JSONEncode,
ae.httpService,b)if not c then return false end local e=pcall(ah.write,al,am,d)if not e then return false end return
true end local function ak(al:string):(DecodedSettings?,string?)local am=false pcall(function()am=af.isfile(al)end)if
not am then return nil,nil end local b,c=pcall(af.readfile,al)if not b or type(c)~='string'then return nil,nil end local
d,e=pcall(ae.httpService.JSONDecode,ae.httpService,c)if not d or type(e)~='table'then return nil,c end return e::
DecodedSettings,c end function aj.loadSettings(al:SettingsWindow):boolean local am,b=aj.getSettingsPath()local c=ak(b)if
not c then local d,e=ak(ah.tempPathFor(b))if d and e then c=d pcall(ah.write,am,b,e)end end if not c then return false
end if c.toggleKeybind then pcall(function()local d=tostring(c.toggleKeybind[1]):gsub('^Enum%.','')local e=(Enum::any)[d
]if e then local f=ai.itemFromValue(e,c.toggleKeybind[2])if f then al.settings.toggleKeybind=f end end end)end if type(c
.mouseOverride)=='boolean'then al.settings.mouseOverride=c.mouseOverride end if type(c.keepOnScreen)=='boolean'then al.
settings.keepOnScreen=c.keepOnScreen end if type(c.welcomeToast)=='boolean'then al.settings.welcomeToast=c.welcomeToast
end if type(c.haptics)=='boolean'then al.settings.haptics=c.haptics end if type(c.showProfile)=='boolean'then al.
settings.showProfile=c.showProfile end al.settings.usageAnalytics=false return true end return aj end)()end,[66]=function()local aa,ab,ac=a(66)local ad return(function(...)
local ae,af,ag=ac(ab.Parent.filesystem),{},'.saving'function af.tempPathFor(ah:string):string return ah..ag end function
af.write(ah:string,ai:string,aj:string)local ak=af.tempPathFor(ai)ae.ensureDir(ah)ae.writefile(ak,aj)if ae.readfile(ak)
~=aj then error'parked copy did not write cleanly'end ae.writefile(ai,aj)pcall(ae.delfile,ak)end return af end)()end,[67
]=function()local aa,ab,ac=a(67)local ad return(function(...)local ae=ac(ab.Parent.services)export type RuntimeState={
secureMode:boolean,coreGui:CoreGui,workspace:Workspace,runService:RunService,userInputService:UserInputService,
guiService:GuiService,localPlayer:Player?,tweenService:TweenService,httpService:HttpService,textService:TextService,
replicatedStorage:ReplicatedStorage,localizationService:LocalizationService,guiContainer:Instance}local af={}::
RuntimeState af.secureMode=false af.coreGui=ae.getService'CoreGui'::CoreGui af.
workspace=ae.getService'Workspace'::Workspace af.runService=ae.getService'RunService'::RunService af.userInputService=ae
.getService'UserInputService'::UserInputService af.guiService=ae.getService'GuiService'::GuiService af.localPlayer=(ae.
getService'Players'::Players).LocalPlayer af.tweenService=ae.getService'TweenService'::TweenService af.httpService=ae.
getService'HttpService'::HttpService af.textService=ae.getService'TextService'::TextService af.replicatedStorage=ae.
getService'ReplicatedStorage'::ReplicatedStorage af.localizationService=ae.getService'LocalizationService'::
LocalizationService af.guiContainer=af.localPlayer:WaitForChild('PlayerGui')return af end)()end,[68]=function()local aa,ab,ac=a(68)local ad return
(function(...)local ae={}function ae.getService(af)local ag=game:GetService(af)return if cloneref then cloneref(ag)else
ag end return ae end)()end,[69]=function() return {} end,[70]=function()local
aa,ab,ac=a(70)local ad return(function(...)local ae=ac(ab.Parent.variables)local af,ag,ah:{[string]:number},ai,aj=ae.
textService,{},{},0,1024 local function ak(al:GetTextBoundsParams):unknown local am,b=pcall(function()return af:
GetTextBoundsAsync(al)end)return if am then b else nil end local function al(am:unknown,b:'X'|'Y'):number?if typeof(am)
=='Vector2'then return if b=='X'then am.X else am.Y end if type(am)=='table'and type((am::any)[b])=='number'then return(
am::any)[b]end return nil end function ag.textWidth(am:Font,b:number,c:any):number c=tostring(c)local d=tostring(am.
Family)..'|'..tostring(am.Weight)..'|'..tostring(am.Style)..'|'..tostring(b)..'|'..c local e=ah[d]if e then return e end
local f=Instance.new'GetTextBoundsParams'f.Text=c f.Font=am f.Size=b f.Width=math.huge local g=al(ak(f),'X')if not g
then local h=utf8.len(c)or#c return math.ceil(b*0.55*h)end local h=math.ceil(g)if ai>=aj then ah={}ai=0 end ah[d]=h ai+=
1 return h end function ag.textHeight(am:Font,b:number,c:any,d:number):number local e=Instance.new'GetTextBoundsParams'e
.Text=tostring(c)e.Font=am e.Size=b e.Width=d local f=al(ak(e),'Y')return if f then math.ceil(f)else b end return ag end
)()end,[71]=function()local aa,ab,ac=a(71)local ad return(function(...)local ae,af,ag,ah,ai,aj=ac(ab.Parent.runtime),ac(
ab.Parent.constants),ac(ab.Parent.log),ac(ab.Parent.filesystemManager),ac(ab.Parent.assetResolver),ac(ab.Parent.
fontManager)type RuntimeState=ae.RuntimeState type FileSystemManager=ah.FileSystemManager type AssetResolver=ai.
AssetResolver type FontManager=aj.FontManager export type VariablesState=RuntimeState&{fallbackFont:Font,
fileSystemManager:FileSystemManager,assetResolver:AssetResolver,fontManager:FontManager,setFallbackFont:(font:Enum.Font|
Font)->(),brandFont:(weight:Enum.FontWeight?)->Font}local ak=table.clone(ae)::VariablesState ag.setSecureModeSource(
function()return ak.secureMode end)ak.fallbackFont=Font.fromEnum(Enum.Font.BuilderSans)ak.fileSystemManager=ah.new()ak.
assetResolver=ai.new(true,ai.Enum.AssetDownloadUrl.RoProxyDownloadUrl)::AssetResolver ak.fontManager=aj.new(ak.
fileSystemManager:getAssetsFolder'fonts',false,true,ai.Enum.AssetDownloadUrl.RoProxyDownloadUrl,{saveToDisk=true,
skipCache=false,fallbackFont=ak.fallbackFont})::FontManager function ak.setFallbackFont(al:Enum.Font|Font)if typeof(al)
=='EnumItem'then al=Font.fromEnum(al)end if typeof(al)=='Font'then ak.fallbackFont=al ak.fontManager.defaultOptions.
fallbackFont=al end end function ak.brandFont(al:Enum.FontWeight?):Font if ak.secureMode then return Font.new(ak.
fallbackFont.Family,al)end return Font.new(af.fontAsset,al)end return ak end)()end,[72]=function()local aa,ab,ac=a(72)
local ad return(function(...)local ae,af=ac(ab.Parent.layouts),{}export type Profile={defaultSize:Vector2,minSize:
Vector2,maxOccupancyX:number,maxOccupancyY:number?,marginFloorX:number,marginFloorY:number,topbarClearance:number?,
maxAspectRatio:number,minAspectRatio:number?,widthCompensation:number?,chromeHeight:number}local ag,ah=200,{top={
defaultSize=Vector2.new(475,500),minSize=Vector2.new(300,285),maxOccupancyX=0.86,topbarClearance=36,marginFloorX=24,
marginFloorY=28,maxAspectRatio=2.3,widthCompensation=130,chromeHeight=ae.top.chromeHeight}::Profile,sidebar={defaultSize
=Vector2.new(685,450),minSize=Vector2.new(560,350),maxOccupancyX=0.92,maxOccupancyY=0.8,marginFloorX=24,marginFloorY=28,
maxAspectRatio=2.6,minAspectRatio=1.2,chromeHeight=ae.sidebar.chromeHeight}::Profile}function af.profile(ai:ae.Mode?):
Profile if ai=='sidebar'then return ah.sidebar end return ah.top end function af.pageHeight(ai:number?,aj:ae.Mode?):
number local ak=af.profile(aj)local al=if ai and ai>0 then ai else ak.minSize.Y return math.max(al-ak.chromeHeight,0)end
local function ai(aj:Profile,ak:number):number local al=ak-aj.marginFloorY if aj.topbarClearance then al=math.min(al,ak-
aj.topbarClearance*2)end if aj.maxOccupancyY then al=math.min(al,ak*aj.maxOccupancyY)end return al end local function aj
(ak:number,al:number,am:number):number return math.clamp((al-ak)/(al-am),0,1)end local function ak(al:Profile,am:number,
b:number):UDim2 local c=math.floor(math.min(math.clamp(b,al.minSize.Y,al.defaultSize.Y),b))local d=aj(c,al.defaultSize.Y
,al.minSize.Y)local e=math.max(al.defaultSize.X+(al.widthCompensation::number)*d,al.minSize.X)return UDim2.fromOffset(
math.floor(math.min(e,am,c*al.maxAspectRatio)),c)end local function al(am:Profile,b:number,c:number):UDim2 local d,e=
math.min(math.clamp(b,am.minSize.X,am.defaultSize.X),b),math.min(math.clamp(c,am.minSize.Y,am.defaultSize.Y),c)e=math.
floor(math.min(e,d/(am.minAspectRatio::number)))d=math.floor(math.min(d,e*am.maxAspectRatio))return UDim2.fromOffset(d,e
)end function af.fit(am:Vector2?,b:ae.Mode?):UDim2 local c=af.profile(b)if not am or am.X<ag or am.Y<ag then return
UDim2.fromOffset(c.defaultSize.X,c.defaultSize.Y)end local d,e=math.min(am.X*c.maxOccupancyX,am.X-c.marginFloorX),ai(c,
am.Y)if c.minAspectRatio then return al(c,d,e)end return ak(c,d,e)end return af end)()end},{{1,2,{'Rayfield'},{{39,1,{
'utility'},{{46,2,{'filesystemManager'}},{50,2,{'heartbeat'}},{53,2,{'layouts'}},{55,2,{'lockable'}},{62,2,{
'persistence'}},{48,2,{'fontManager'}},{63,2,{'persistenceConfig'}},{43,2,{'constants'}},{58,2,{'network'}},{52,2,{
'imageCache'}},{66,2,{'persistenceWrite'}},{57,2,{'moveable'}},{59,2,{'odometer'}},{70,2,{'textMetrics'}},{72,2,{
'windowSizing'}},{54,2,{'locale'}},{49,2,{'functions'}},{71,2,{'variables'}},{40,2,{'HapticEngine'}},{44,2,{'enums'}},{
42,2,{'colors'}},{60,2,{'ordering'}},{47,2,{'flagNames'}},{45,2,{'filesystem'}},{69,2,{'sia'}},{51,2,{'image'}},{61,2,{
'path'}},{56,2,{'log'}},{67,2,{'runtime'}},{65,2,{'persistenceSettings'}},{64,2,{'persistencePaths'}},{68,2,{'services'}
},{41,2,{'assetResolver'}}}},{38,2,{'types'}},{31,1,{'themes'},{{37,2,{'rose'}},{35,2,{'ember'}},{32,2,{'amethyst'}},{34
,2,{'default'}},{33,2,{'cobalt'}},{36,2,{'frost'}}}},{2,1,{'components'},{{13,2,{'input'}},{22,2,{'stat'}},{28,2,{
'toast'}},{12,2,{'group'}},{30,2,{'window'}},{14,2,{'keybind'}},{7,2,{'console'}},{16,2,{'popup'}},{29,2,{'toggle'}},{27
,2,{'text'}},{8,2,{'descriptor'}},{18,2,{'search'}},{21,2,{'slider'}},{4,2,{'button'}},{20,2,{'sidebar'}},{25,2,{
'tabSelector'}},{24,2,{'tabSection'}},{6,2,{'colorpicker'}},{26,2,{'tag'}},{3,2,{'action'}},{23,2,{'tab'}},{15,2,{
'notification'}},{10,2,{'drag'}},{9,2,{'divider'}},{5,2,{'chrome'}},{17,2,{'progress'}},{19,2,{'section'}},{11,2,{
'dropdown'}}}}}}},'0.4.1','Rayfield',string,task,setmetatable,error,next,table,unpack,coroutine,script,type,require,
pcall,xpcall,tostring,tonumber,_VERSION local j,k,l,m,n,o,p=aj.insert,aj.remove,aj.freeze or function(j)return j end,al.
wrap,ae.sub,ae.match,ae.gmatch if h and n(h,1,4)=='Lune'then local q,r=d(c,'@lune/task')if q and r then af=r end end
local q=af and af.defer local r,s,t,u,v,w,x,y,z=q or function(r,...)m(r)(...)end,{[1]='Folder',[2]='ModuleScript',[3]=
'Script',[4]='LocalScript',[5]='StringValue'},{},{},{},{},{},{},{}local A,B={GetFullName={{},function(A)local B,C=A.Name
,A.Parent while C do B=C.Name..'.'..B C=C.Parent end return B end},GetChildren={{},function(A)local B={}for C in ai,z[A]
do j(B,C)end return B end},GetDescendants={{},function(A)local B={}for C in ai,z[A]do j(B,C)for D,E in ai,C:
GetDescendants()do j(B,E)end end return B end},FindFirstChild={{'string','boolean?'},function(A,B,C)local D=z[A]for E in
ai,D do if E.Name==B then return E end end if C then for E in ai,D do return E:FindFirstChild(B,true)end end end},
FindFirstAncestor={{'string'},function(A,B)local C=A.Parent while C do if C.Name==B then return C end C=C.Parent end end
},WaitForChild={{'string','number?'},function(A,B)return A:FindFirstChild(B)end}},{}for C,D in ai,A do local E,F,G=D[1],
D[2],{}for H,I in ai,E do local J,K=o(I,'^([^%?]+)(%??)')G[H]={J,K}end B[C]=function(H,...)if not z[H]then ah(
"Expected ':' not '.' calling member function "..C,2)end local I={...}for J,K in ai,G do local L=I[J]local M,N,O=b(L),K[
1],K[2]if L==nil and not O then ah('Argument '..L..' missing or nil',3)end if N~='any'and M~=N and not(M=='nil'and O)
then ah('Argument '..J..' expects type "'..N..'", got "'..M..'"',2)end end return F(H,...)end end local function C(D,E,F
)local G,H=(ag({},{__mode='k'}))local function I(J)ah(J..' is not a valid (virtual) member of '..D..' "'..E..'"',3)end
local function J(K)ah('Unable to assign (virtual) property '..K..'. Property is read only',3)end local K,L={},{}L.
__metatable=false L.__index=function(M,N)if N=='ClassName'then return D elseif N=='Name'then return E elseif N=='Parent'
then return F elseif D=='StringValue'and N=='Value'then return H else local O=B[N]if O then return O end end for O in ai
,G do if O.Name==N then return O end end I(N)end L.__newindex=function(M,N,O)if N=='ClassName'then J(N)elseif N=='Name'
then E=O elseif N=='Parent'then if O==K then return end if F~=nil then z[F][K]=nil end F=O if O~=nil then z[O][K]=true
end elseif D=='StringValue'and N=='Value'then H=O else I(N)end end L.__tostring=function()return E end ag(K,L)z[K]=G if
F~=nil then z[F][K]=true end return K end local function D(E,F)local G,H,I,J=E[1],E[2],E[3],E[4]local K=s[H]local L=I
and k(I,1)or K local M=C(K,L,F)t[G]=M if I then for N,O in ai,I do M[N]=O end end if J then for N,O in ai,J do D(O,M)end
end return M end local E=C('Folder','['..ad..']')for F,G in ai,ab do D(G,E)end for F,G in ai,aa do local H=t[F]u[H]=G v[
H]=F local I=H.ClassName if I=='LocalScript'or I=='Script'then j(x,H)end end local function F(G)local H,I=G.ClassName,w[
G]if I and H=='ModuleScript'then return ak(I)end local J=u[G]local function K(L)local M,N,O=nil,d(function()return debug
.traceback(nil,2)end)if N then M=O end return{Message=L,Traceback=M}end local function L(M)local N,O=f(M.Message),G:
GetFullName()local P,Q=o(N,'[^:]+:(%d+): (.+)')local R if not P or not i then R=O..':*: '..(Q or N)else P=g(P)local S=v[
G]local T=i[S]local U=P-T+1 if U<0 then U='?'end R=O..':'..U..': '..Q end local S=M.Traceback if S and S~=''then R=R..
'\n'..S end return R end if H=='LocalScript'or H=='Script'then local M,N=e(J,K)if not M then ah(L(N),0)end else local M=
{e(J,K)}local N=k(M,1)if not N then local O=k(M,1)ah(L(O),0)end w[G]=M return ak(M)end end function a(G)local H=t[G]
local function I(J,...)local K={d(J,...)}local L=k(K,1)if not L then ah(K[1],3)end return ak(K)end local J=l(ag({},{
__index=y,__newindex=function(J,K,L)y[K]=L end,__len=function()return#y end,__iter=function()return ai,y end}))local K,L
=l{version=ac,envname=ad,shared=J,script=am,require=c},H local function M(N,...)local O,P,Q=b(N),
'Attempted to call require with a non-ModuleScript','Attempted to call require with self'if O=='table'and z[N]then if N.
ClassName~='ModuleScript'then ah(P,2)elseif N==H then ah(Q,2)end return F(N)elseif O=='string'and n(N,1,1)~='@'then if#N
==0 then ah('Attempted to call require with empty string',2)end local R=H if n(N,1,1)=='/'then R=E elseif n(N,1,2)=='./'
then N=n(N,3)end local S for T in p(N,'([^/]*)/?')do local U=T if T=='..'then U='Parent'end if U~=''then local V=R:
FindFirstChild(U)if not V then local W=R.Parent if W then V=W:FindFirstChild(U)end end if V then R=V elseif T~=S and T~=
'init'and T~='init.server'and T~='init.client'then ah('Virtual script path "'..N..'" not found',2)end end S=T end if R.
ClassName~='ModuleScript'then ah(P,2)elseif R==H then ah(Q,2)end return F(R)end return I(c,N,...)end return K,L,M end
for G,H in ai,x do r(F,H)end return F(E:GetChildren()[1])
end

    local function rayTheme(c)
        return {
            WindowColor=ColorSequence.new(c.Background), ElementGradient=ColorSequence.new(c.Surface),
            ElementStroke=c.Stroke, SurfaceStroke=c.Stroke, ElementStrokeGradient=ColorSequence.new(c.Stroke),
            ElementStrokeHover=c.Accent, ContentColor=c.Text, TitlingColor=c.Text, ActionColor=c.Text,
            ElementTextHoverColor=c.Text, TabColor=c.Text, TabBackground=ColorSequence.new(c.Button),
            TabStroke=ColorSequence.new(c.Stroke), AccentColor=c.Accent, AccentStroke=c.Accent,
            StatBackground=c.Surface, FieldBackground=c.Button, PlaceholderColor=c.Muted,
            SliderBackground=c.Button, SliderProgress=ColorSequence.new(c.Accent), ToggleTrack=c.Button,
            ToggleKnobOff=c.Muted, DropdownHighlight=c.Button, LiveAnimation=false,
        }
    end
    local palette=pawifyTheme("Midnight")
    local prefs={privacy=false,transparency=0,reduced=false,compact=false,sounds=false,remember=false,last="Dashboard",favorites={},recent={},recentFeatures={},notices={},accent=nil,basePalette=palette,ready=false}
    local rf=loadLocalRayfield():CreateWindow({name="Pawify Pet Farm", subtitle="ItsWhiteSpray on discord",
        profile="@" .. LP.Name,theme=rayTheme(palette),sidebarLayout=true,locale="en",
        showName="Open UI",showIconOnly=true,configuration={autoSave=false,autoLoad=false}})
    rf.settings.welcomeToast=false
    local tabs={}
    local tabOrder={Dashboard=1,Farm=2,Pets=3,Shop=4,Rewards=5,Event=6,Transfer=7,Teleport=8,Discord=9,Tools=10,Configs=11,Settings=12,Support=13,Favorites=14}
    local tabIcons={
        Dashboard="rbxassetid://10723424646",
        Farm="rbxassetid://10723345518",
        Pets="rbxassetid://16898613699",
        Shop="rbxassetid://10734952479",
        Rewards="rbxassetid://10723396402",
        Event="rbxassetid://10709789505",
        Transfer="rbxassetid://10709768019",
        Teleport="rbxassetid://10734886004",
        Discord="rbxassetid://10734888000",
        Tools="rbxassetid://10747383470",
        Configs="rbxassetid://10723387563",
        Settings="rbxassetid://10734950309",
        Support="rbxassetid://10734951367",
        Favorites="rbxassetid://10723396402",
    }
    local host=LP:WaitForChild("PlayerGui")
    local previous=host:FindFirstChild("PawifyRayfieldOverlay")
    if previous then previous:Destroy() end
    local overlay=Instance.new("ScreenGui")
    overlay.Name="PawifyRayfieldOverlay"; overlay.ResetOnSpawn=false; overlay.DisplayOrder=100000; overlay.Parent=host
    local mini=Instance.new("TextLabel")
    mini.Name="MiniDashboard"; mini.Size=UDim2.fromOffset(255,60); mini.Position=UDim2.new(0,8,1,-72)
    mini.BackgroundColor3=palette.Surface; mini.TextColor3=palette.Text; mini.TextWrapped=true
    mini.Font=Enum.Font.BuilderSansMedium; mini.TextSize=12; mini.Visible=false; mini.Parent=overlay
    Instance.new("UICorner",mini).CornerRadius=UDim.new(0,10)
    local perf=Instance.new("Frame")
    perf.Name="Performance"; perf.Size=UDim2.fromScale(1,1); perf.BackgroundColor3=Color3.new(0,0,0); perf.Visible=false; perf.Parent=overlay
    local perfText=Instance.new("TextLabel")
    perfText.BackgroundTransparency=1; perfText.TextColor3=Color3.new(1,1,1); perfText.Text="Pawify Pet Farm"
    perfText.TextWrapped=true; perfText.TextSize=18; perfText.Size=UDim2.fromScale(.8,.4); perfText.Position=UDim2.fromScale(.1,.2); perfText.Parent=perf
    local perfExit=Instance.new("TextButton")
    perfExit.Text="Restore display"; perfExit.Size=UDim2.fromOffset(180,44); perfExit.AnchorPoint=Vector2.new(.5,.5)
    perfExit.Position=UDim2.fromScale(.5,.75); perfExit.BackgroundColor3=palette.Accent; perfExit.TextColor3=palette.White
    perfExit.TextSize=14; perfExit.Parent=perf; Instance.new("UICorner",perfExit).CornerRadius=UDim.new(0,8)
    local renderingChanged=false
    local function invoke(fn,...)
        if not fn or not alive() then return end
        local ok,err=pcall(fn,...)
        if not ok then log("Rayfield UI callback: "..tostring(err)); if not rf.unloaded then Window:Notify({Title="Action unavailable",Content="This control could not finish. See Support > Recent activity log.",Duration=4}) end end
    end
    function Window:Notify(o)
        if rf.unloaded then return end
        local title=tostring(o.Title or "Pawify")
        local content=tostring(o.Content or "")
        if prefs.privacy then title="Pawify notification"; content="Details hidden by Privacy Mode." end
        table.insert(prefs.notices,1,os.date("%H:%M:%S").." · "..title.." — "..content:sub(1,240))
        if #prefs.notices>30 then table.remove(prefs.notices) end
        if prefs.noticeView then prefs.noticeView:Set({Title="Recent notifications",Content=table.concat(prefs.notices,"\n")}) end
        rf:Notify({title=title,content=content,duration=o.Duration or 4})
        if prefs.sounds and prefs.sound then pcall(function() prefs.sound:Stop(); prefs.sound:Play() end) end
    end
    function Window:IsVisible() return not rf.unloaded and not rf.hidden end
    function Window:SetVisible(v) if rf.unloaded then return end; if v then rf:Show() else rf:Hide() end end
    function Window.ModifyTheme(c)
        prefs.basePalette=c
        c=table.clone(c)
        if prefs.accent then c.Accent=prefs.accent; local a=c.Accent; c.White=(.299*a.R+.587*a.G+.114*a.B)>.58 and Color3.new(0,0,0) or Color3.new(1,1,1) end
        palette=c; rf:ChangeTheme(rayTheme(c)); mini.BackgroundColor3=c.Surface; mini.TextColor3=c.Text
        perfExit.BackgroundColor3=c.Accent; perfExit.TextColor3=c.White
    end
    function Window:SetLanguage(v) UI.language=v=="Deutsch" and "Deutsch" or "English"; rf:SetLocale(UI.language=="Deutsch" and "de" or "en") end
    local german={Farm="Farm",Pets="Haustiere",Shop="Shop",Dashboard="Übersicht",Rewards="Belohnungen",Tools="Werkzeuge",Configs="Profile",Settings="Einstellungen",Support="Hilfe",["Hide UI"]="Menü ausblenden",["Auto Farm Baby"]="Baby automatisch pflegen",["Auto Farm Pet"]="Haustier automatisch pflegen",["Hatch Eggs"]="Eier ausbrüten",["Search pets"]="Haustiere suchen",["UI colour"]="Menüfarbe",["Copy Problem Report"]="Fehlerbericht kopieren",["Save named config"]="Profil speichern",["Load named config"]="Profil laden",["Saved configs"]="Gespeicherte Profile"}
    german["Baby Farm"]=german["Auto Farm Baby"]; german["Pet Farm"]=german["Auto Farm Pet"]; german["Color Theme"]=german["UI colour"]
    rf:RegisterTranslations({de=german})
    function Window:MiniStats(value) mini.Text=prefs.privacy and "Pawify · Privacy Mode" or tostring(value or ""); mini.Visible=UI.miniEnabled==true and not self:IsVisible() and not perf.Visible end
    function Window:PerformanceStats(value) if perf.Visible then perfText.Text=prefs.privacy and "Pawify · Privacy Mode" or tostring(value) end end
    function Window:SetPerformance(on)
        if on and not perf.Visible then
            renderingChanged=pcall(function() RunService:Set3dRenderingEnabled(false) end)
            if not renderingChanged then self:Notify({Title="Performance mode",Content="3D rendering control unavailable. Overlay only."}) end
            perf.Visible=true; mini.Visible=false
        elseif not on then
            if renderingChanged then pcall(function() RunService:Set3dRenderingEnabled(true) end) end
            renderingChanged=false; perf.Visible=false; self:MiniStats(mini.Text)
        end
    end
    track(perfExit.Activated:Connect(function() if UI.Performance then UI.Performance:Set(false) else Window:SetPerformance(false) end end))
    function Window:Destroy() self:SetPerformance(false); if UI.restoreRayfieldZoom then UI.restoreRayfieldZoom() end; if not rf.unloaded then rf:Unload() end; overlay:Destroy() end
    function Window:SetCategoryIcons(icons)
        local data=icons.Farm
        if data and type(data.image)=="string" and data.image~="" then
            rf.showIcon=data.image
            if rf.collapsedIcon then rf.collapsedIcon.Image=data.image; rf.collapsedIcon.ImageRectOffset=data.rectOffset or Vector2.zero; rf.collapsedIcon.ImageRectSize=data.rectSize or Vector2.zero; rf.collapsedIcon.ImageColor3=Color3.new(1,1,1) end
        end
    end
    local view={mode="Simple", rows={}, sections={}, defaults={}, search=""}
    local basicFlags={BabyFarm=true,PetFarm=true,HatchEggs=true,PetsOut=true,Pet1=true,Pet2=true,KindSearch=true,Theme=true,UILanguage=true,RayfieldSize=true,RayfieldTaskGoal=true,RayfieldGoalAlerts=true,MiniDashboard=true,SaveSettings=true,ShopSearch=true,ShopItem=true,ShopAmount=true,KeepBucks=true,SessionBudget=true,RayPetRarity=true,RayPetAge=true,RayPetVersion=true}
    local advancedSections={Needs=true,["Auto buy"]=true,["Pet recycling"]=true,["Travel settings"]=true,["Trade requests"]=true,["Live notification options"]=true,Other=true}
    local renamed={ ["Auto Farm Baby"]="Baby Farm",["Auto Farm Pet"]="Pet Farm",["Never do these needs"]="Skip Tasks",["Pause between actions"]="Task Delay",["Pets at once"]="Equipped Pet Slots",["Farm only these kinds (your pets — none = all)"]="Preferred Pet Species",["Pause new automatic farm work"]="Pause Farm",["Would release"]="Recycling Preview",["How many to hatch (0 = no limit)"]="Hatch Limit (0 = unlimited)",["Never spend below ($)"]="Minimum Bucks Balance",["Keep Amount of this item in stock"]="Maintain Item Stock",["Black Screen / Performance Mode"]="Performance Mode",["Live task and reward notifications"]="Live Reward Alerts",["Enable periodic Discord summaries"]="Discord Summaries",["UI colour"]="Color Theme" }
    local hints={BabyFarm="Care for baby needs.",PetFarm="Care for equipped pet needs.",HatchEggs="Hatch eligible eggs.",PetsOut="Limited to slots supported by the game.",Pet1="Choose a pet or Auto.",Pet2="Requires a supported second pet slot.",Skip="Select needs to leave unfinished.",Delay="Time between worker actions.",SessionBudget="Limit attempted Bucks shop purchases.",Theme="Change the interface colors.",RayfieldSize="Choose a comfortable window size."}
    local function copyValue(v) return type(v)=="table" and table.clone(v) or v end
    local function displayName(n) return renamed[n] or n end
    local function applyView()
        for _,r in ipairs(view.rows) do
            if r.raw.main and r.raw.main.Parent then
                local privateRow=prefs.privacy and (r.tab.name=="Dashboard" or r.tab.name=="Pets" or r.tab.name=="Transfer" or r.tab.name=="Discord" or r.tab.name=="Rewards" or r.tab.name=="Support") and r.raw.__type~="Button" and r.raw.__type~="Toggle" and r.raw.__type~="Slider"
                local visible=not privateRow and not r.unavailable and (view.mode=="Advanced" or not r.advanced) and not (r.section and r.section.closed)
                r.raw.main.Visible=visible
                if r.raw.descriptor and r.raw.descriptor.main then r.raw.descriptor.main.Visible=visible end
            end
        end
        for _,section in ipairs(view.sections) do
            if section.raw.main and section.raw.main.Parent then
                section.raw.main.Visible=view.mode=="Advanced" or not section.advanced
            end
        end
    end
    local function addRow(tab,raw,name,o,h)
        local section=tab.section
        local advanced=(section and section.advanced) or false
        if o and o.Flag and basicFlags[o.Flag] and not (section and section.advanced) then advanced=false end
        if tab.name=="Transfer" and name~="Advanced category" then advanced=true end
        if tab.name=="Transfer" and section then section.advanced=true end
        if tab.name=="Pets" and o and o.Flag and not basicFlags[o.Flag] and section and section.name~="Favorites and protection" then advanced=true end
        if tab.name=="Shop" and (name:find("Buy as many",1,true) or name:find("Buy every",1,true)) then advanced=true end
        local unavailable=o and o.Flag=="FPSCap" and type(setfpscap or (getgenv and getgenv().setfpscap))~="function"
        local r={tab=tab,raw=raw,name=name,section=section,advanced=advanced,unavailable=unavailable}
        table.insert(view.rows,r)
        if o and o.Flag and h then view.defaults[o.Flag]={tab=tab.name,value=copyValue(h:Get()),handle=h} end
        return raw
    end
    local function register(o,h) if o.Flag then UI.flags[o.Flag]=h end; return h end
    local function confirm(title,content,fn)
        rf:Popup({title=title,content=content,options={{text="Cancel"},{text="Confirm",callback=function() invoke(fn) end}}})
    end
    local function asList(v)
        local out={}
        if type(v)=="table" then for _,x in ipairs(v) do if type(x)=="string" and x~="" and not table.find(out,x) then out[#out+1]=x end end
        elseif type(v)=="string" and v~="" then out[1]=v end
        return out
    end
    local function same(a,b) if #a~=#b then return false end; for i,v in ipairs(a) do if v~=b[i] then return false end end; return true end
    local function recordUse(tab,o) if prefs.recordUse then prefs.recordUse(tab.name.." / "..displayName(o.Name)) end end
    local function makeTab(name)
        local tab={name=name,raw=rf:CreateTab({name=name,icon=tabIcons[name] or tabIcons.Dashboard,customOrder=tabOrder[name] or 100,forgetState=true})}
        local img=tab.raw.topbarItemIcon
        if img then
            img.LayoutOrder=0
            img.Size=UDim2.fromOffset(20,20)
            img.ScaleType=Enum.ScaleType.Fit
            if name=="Pets" then
                img.ImageRectOffset=Vector2.new(771,257)
                img.ImageRectSize=Vector2.new(48,48)
            end
        end
        function tab:CreateSection(s)
            local section={name=s,closed=false,advanced=advancedSections[s]==true or self.name=="Transfer"}
            local raw=self.raw:CreateSection({name="▾  "..s})
            section.raw=raw; self.section=section; table.insert(view.sections,section)
            local hit=Instance.new("TextButton"); hit.Name="PawifySectionToggle"; hit.BackgroundTransparency=1; hit.Text=""; hit.Size=UDim2.fromScale(1,1); hit.ZIndex=10; hit.Parent=raw.title
            rf:Connect(hit.Activated,function()
                section.closed=not section.closed
                raw.title.Text=(section.closed and "▸  " or "▾  ")..s
                applyView()
            end)
            return raw
        end
        function tab:CreateButton(o)
            local name=displayName(o.Name)
            local raw=self.raw:CreateButton({name=name,callback=function()
                recordUse(self,o)
                if o.Name=="Buy Amount" or o.Name=="Buy as many as I can afford" then
                    confirm("Confirm purchase","Review the selected item, amount and Bucks balance. Continue?",o.Callback)
                elseif o.Name=="Stop script + close UI" then confirm("Close Pawify?","This stops the script and closes the interface.",o.Callback)
                else invoke(o.Callback) end
            end})
            return addRow(self,raw,name,o)
        end
        function tab:CreateParagraph(o)
            local lastTitle,lastContent=displayName(tostring(o.Title or "")),tostring(o.Content or "")
            local raw=self.raw:CreateText({name=lastTitle,text=lastContent})
            local h={}
            function h:Set(v)
                local title,content=displayName(tostring(v.Title or "")),tostring(v.Content or "")
                if title~=lastTitle then raw:SetTitle(title); lastTitle=title end
                if content~=lastContent then raw:Set(content); lastContent=content end
            end
            addRow(self,raw,lastTitle,o)
            return h
        end
        function tab:CreateToggle(o)
            local raw=self.raw:CreateToggle({name=displayName(o.Name),description=hints[o.Flag],value=o.CurrentValue==true,forgetState=true,callback=function(v) recordUse(self,o); invoke(o.Callback,v==true) end})
            local h={}
            function h:Get() return raw.value==true end
            function h:Set(v) v=v==true; raw:Set(v,true); invoke(o.Callback,v) end
            addRow(self,raw,displayName(o.Name),o,h)
            return register(o,h)
        end
        function tab:CreateInput(o)
            local raw
            raw=self.raw:CreateInput({name=displayName(o.Name),description=hints[o.Flag],placeholder=o.PlaceholderText or "",value=tostring(o.CurrentValue or ""),forgetState=true,callback=function(v)
                recordUse(self,o)
                if o.RemoveTextAfterFocusLost then raw:Set("",true) end
                invoke(o.Callback,tostring(v or ""))
            end})
            local h={}
            function h:Get() return tostring(raw.value or "") end
            function h:Set(v) raw:Set(o.RemoveTextAfterFocusLost and "" or tostring(v or ""),true); invoke(o.Callback,tostring(v or "")) end
            addRow(self,raw,displayName(o.Name),o,h)
            return register(o,h)
        end
        function tab:CreateSlider(o)
            local raw=self.raw:CreateSlider({name=displayName(o.Name),description=hints[o.Flag],range=o.Range,increment=o.Increment or 1,value=o.CurrentValue,suffix=o.Suffix or "",forgetState=true,callback=function(v) recordUse(self,o); invoke(o.Callback,v) end})
            local h={}
            function h:Get() return raw.value end
            function h:Set(v) if tonumber(v) then local old=raw.value; raw:Set(tonumber(v),true); if raw.value~=old then invoke(o.Callback,raw.value) end end end
            addRow(self,raw,displayName(o.Name),o,h)
            return register(o,h)
        end
        function tab:CreateDropdown(o)
            local opts=asList(o.Options); local initial=asList(o.CurrentOption); local pending=nil
            local raw,chosen=nil,{}
            local images={}
            local function thumbnails()
                for _,data in ipairs(raw._optionFrames or {}) do
                    local asset=images[data.name]
                    local img=data.pawifyThumbnail
                    if type(asset)=="string" and asset~="" then
                        if not img then
                            img=Instance.new("ImageLabel"); img.Name="PawifyThumbnail"; img.BackgroundTransparency=1
                            img.Size=UDim2.fromOffset(26,26); img.ScaleType=Enum.ScaleType.Fit; img.LayoutOrder=1; img.ZIndex=5; img.Parent=data.container
                            data.pawifyThumbnail=img; data.title.LayoutOrder=2
                            local conn=rf:ConnectFor(raw,data.title:GetPropertyChangedSignal("TextTransparency"),function() img.ImageTransparency=data.title.TextTransparency end)
                            if data.connections then table.insert(data.connections,conn) end
                        end
                        img.Image=asset; img.ImageTransparency=data.title.TextTransparency; img.Visible=true
                    elseif img then img.Visible=false end
                end
            end
            local function subset(values)
                local out={}
                for _,v in ipairs(asList(values)) do if table.find(opts,v) then out[#out+1]=v; if not o.MultipleOptions then break end end end
                return out
            end
            chosen=subset(initial); if #opts==0 and #initial>0 then pending=initial end
            raw=self.raw:CreateDropdown({name=displayName(o.Name),description=hints[o.Flag],options=opts,value=chosen,multiSelect=o.MultipleOptions==true,forgetState=true,callback=function(v)
                recordUse(self,o); pending=nil; chosen=subset(raw.value); invoke(o.Callback,table.clone(chosen))
            end})
            local h={}
            function h:Get() return table.clone(pending or chosen) end
            function h:Set(v)
                local list=asList(v); pending=nil
                if #opts==0 and #list>0 then pending=list; return end
                chosen=subset(list); raw:Set(chosen,true); invoke(o.Callback,table.clone(chosen))
            end
            function h:Refresh(values,preserve,optionImages)
                local before=table.clone(chosen); local nextOptions=asList(values)
                if optionImages then images=optionImages end
                local optionsChanged=not same(opts,nextOptions); opts=nextOptions
                local cb=raw.callback
                raw.callback=function() end
                if optionsChanged then raw:Refresh(opts) end
                raw.callback=cb
                if pending and #opts>0 then local v=pending; pending=nil; h:Set(v)
                else
                    chosen=preserve==false and {} or subset(chosen)
                    if optionsChanged or not same(before,chosen) then raw:Set(chosen,true) end
                    if not same(before,chosen) then invoke(o.Callback,table.clone(chosen)) end
                end
                if optionImages or optionsChanged then thumbnails() end
            end
            addRow(self,raw,displayName(o.Name),o,h)
            return register(o,h)
        end
        return tab
    end
    function Window:CreateTab(name)
        if not tabs[name] then tabs[name]=makeTab(name) end
        return tabs[name]
    end
    for _,name in ipairs({"Dashboard","Farm","Pets","Shop","Rewards","Event","Transfer","Teleport","Discord","Tools","Configs","Settings","Support","Favorites"}) do Window:CreateTab(name) end
    local settings=Window:CreateTab("Settings")
    settings:CreateSection("Interface preferences")
    view.modeControl=settings:CreateDropdown({Name="Interface mode",Options={"Simple","Advanced"},CurrentOption={"Simple"},Callback=function(v)
        view.mode=v[1]=="Advanced" and "Advanced" or "Simple"; applyView()
        Window:Notify({Title="Interface mode",Content=view.mode=="Simple" and "Advanced controls hidden. Existing settings are unchanged." or "All controls are visible."})
    end})
    settings:CreateParagraph({Title="Simple or Advanced?",Content="Simple hides advanced controls; enabled actions can continue. Check Dashboard for active features. Switch to Advanced to review all settings. Tap a section heading to collapse or expand it."})
    settings:CreateSection("Rayfield appearance")
    settings:CreateDropdown({Name="Window size",Options={"Automatic","Compact","Comfortable"},CurrentOption={"Automatic"},Flag="RayfieldSize",Callback=function(v)
        rf._pawifySizeFactor=({Automatic=1,Compact=.85,Comfortable=.95})[v[1]] or 1; rf:_applyWindowSize()
    end})
    settings:CreateButton({Name="Hide UI",Callback=function() Window:SetVisible(false) end})
    settings:CreateButton({Name="Reset appearance",Callback=function()
        prefs.accent=nil
        if UI.flags.Theme then UI.flags.Theme:Set({"Midnight"}) end
        if UI.flags.RayfieldSize then UI.flags.RayfieldSize:Set({"Automatic"}) end
    end})
    local dashboard=Window:CreateTab("Dashboard")
    dashboard:CreateSection("Live session")
    UI.RayfieldFPS=dashboard.raw:CreateStat({name="FPS",value=0})
    addRow(dashboard,UI.RayfieldFPS,"FPS")
    UI.RayfieldPlayers=dashboard.raw:CreateStat({name="Players in server",value=#Players:GetPlayers()})
    addRow(dashboard,UI.RayfieldPlayers,"Players in server")
    UI.RayfieldTasks=dashboard.raw:CreateStat({name="Tasks completed",value=0})
    addRow(dashboard,UI.RayfieldTasks,"Tasks completed")
    UI.RayfieldBucks=dashboard.raw:CreateStat({name="Bucks earned",value=0,prefix="$"})
    addRow(dashboard,UI.RayfieldBucks,"Bucks earned")
    UI.RayfieldPotions=dashboard.raw:CreateStat({name="Age-Up Potions gained",value=0})
    addRow(dashboard,UI.RayfieldPotions,"Age-Up Potions gained")
    UI.RayfieldPing=dashboard.raw:CreateStat({name="Network ping estimate",value=0,suffix=" ms"})
    addRow(dashboard,UI.RayfieldPing,"Network ping estimate")
    dashboard:CreateSection("Equipped pet progress")
    UI.RayfieldGrowth1=dashboard.raw:CreateProgress({name="Equipped pet 1 · stage progress",range={0,100},value=0})
    addRow(dashboard,UI.RayfieldGrowth1,"Equipped pet 1 · stage progress")
    UI.RayfieldGrowth2=dashboard.raw:CreateProgress({name="Equipped pet 2 · stage progress",range={0,100},value=0})
    addRow(dashboard,UI.RayfieldGrowth2,"Equipped pet 2 · stage progress")
    dashboard:CreateParagraph({Title="Progress bars",Content="Pet bars show age-stage progress, not exact XP. Egg bars show XP progress when available."})
    dashboard:CreateSection("Session goal")
    local target,alerts,reached=100,false,false
    local progress=dashboard.raw:CreateProgress({name="Session task goal",range={0,100},value=0})
    addRow(dashboard,progress,"Session task goal")
    local goalInfo=dashboard:CreateParagraph({Title="Task goal",Content="0 / 100 tasks"})
    local last={}
    local function stat(control,v) if last[control]~=v then control:Set(v); last[control]=v end end
    local function updateGoal(allowNotify)
        local done=S.petDone+S.babyDone
        stat(progress,math.clamp(done/target*100,0,100))
        goalInfo:Set({Title="Task goal",Content=tostring(done).." / "..tostring(target).." tasks"})
        if done>=target then
            if allowNotify and not reached and alerts then Window:Notify({Title="Task goal reached",Content=tostring(done).." tasks completed this session."}) end
            reached=true
        else reached=false end
    end
    dashboard:CreateSlider({Name="Task goal",Range={10,500},Increment=10,CurrentValue=100,Flag="RayfieldTaskGoal",Callback=function(v) target=v; updateGoal(false) end})
    dashboard:CreateToggle({Name="Local goal completion notification",CurrentValue=false,Flag="RayfieldGoalAlerts",Callback=function(v) alerts=v end})
    local tools=Window:CreateTab("Tools")
    tools:CreateSection("Camera controls")
    local originalMin,originalMax=LP.CameraMinZoomDistance,LP.CameraMaxZoomDistance
    local zoomChanged=false
    function UI.restoreRayfieldZoom()
        if not zoomChanged then return end
        LP.CameraMinZoomDistance=math.min(LP.CameraMinZoomDistance,originalMin)
        LP.CameraMaxZoomDistance=math.max(LP.CameraMaxZoomDistance,originalMax)
        LP.CameraMaxZoomDistance=originalMax; LP.CameraMinZoomDistance=originalMin; zoomChanged=false
    end
    tools:CreateSlider({Name="Camera distance",Range={5,25},Increment=1,CurrentValue=12,Suffix=" studs",Callback=function(v)
        zoomChanged=true
        LP.CameraMinZoomDistance=math.min(LP.CameraMinZoomDistance,v)
        LP.CameraMaxZoomDistance=math.max(LP.CameraMaxZoomDistance,v)
        LP.CameraMaxZoomDistance=v; LP.CameraMinZoomDistance=v
    end})
    function Window:FinishV14()
        local support=Window:CreateTab("Support")
        support:CreateSection("Find a feature")
        local resultRows={}
        local pick
        support:CreateInput({Name="Search all features",PlaceholderText="e.g. pet, webhook, budget",Callback=function(v)
            local q=tostring(v or ""):lower():match("^%s*(.-)%s*$") or ""
            local names={}; table.clear(resultRows)
            if q~="" then
                for _,r in ipairs(view.rows) do
                    local label=r.tab.name.." / "..r.name
                    if not r.unavailable and r.tab.name~="Support" and label:lower():find(q,1,true) and not resultRows[label] then
                        resultRows[label]=r; names[#names+1]=label
                    end
                end
            end
            table.sort(names); if pick then pick:Refresh(names,false) end
        end})
        pick=support:CreateDropdown({Name="Search results — choose to open category",Options={},CurrentOption={},Callback=function(v)
            local r=resultRows[v[1]]; if not r then return end
            if r.advanced and view.modeControl then view.modeControl:Set({"Advanced"}) end
            if r.section then r.section.closed=false; r.section.raw.title.Text="▾  "..r.section.name end
            applyView(); r.tab.raw:Select()
            task.defer(function()
                local page=r.tab.raw.tabPage; local main=r.raw.main
                if page and main and main.Parent and page:IsA("ScrollingFrame") then
                    page.CanvasPosition=Vector2.new(0,math.max(0,main.AbsolutePosition.Y-page.AbsolutePosition.Y+page.CanvasPosition.Y-10))
                end
            end)
        end})
        support:CreateParagraph({Title="Search tips",Content="Search by category or feature name. Selecting an advanced result opens Advanced view automatically. Search does not activate a feature."})
        local settings=Window:CreateTab("Settings")
        settings:CreateSection("Reset preferences")
        local chosen="Settings"
        local resetSafe={Theme=true,RayfieldSize=true,UILanguage=true,RayfieldTaskGoal=true,RayfieldGoalAlerts=true,MiniDashboard=true,RayPetRarity=true,RayPetAge=true,RayPetVersion=true}
        settings:CreateDropdown({Name="Category to reset",Options={"Settings","Dashboard","Pets"},CurrentOption={"Settings"},Callback=function(v) chosen=v[1] or "Settings" end})
        settings:CreateButton({Name="Reset category preferences",Callback=function()
            local category=chosen
            confirm("Reset "..category.."?","Restores interface preferences only. Does not reset farm, purchase, transfer or recycling settings.",function()
                for flag,d in pairs(view.defaults) do if d.tab==category and resetSafe[flag] then d.handle:Set(copyValue(d.value)) end end
                Window:Notify({Title="Preferences restored",Content=category.." interface defaults restored."})
            end)
        end})
        support:CreateSection("What's New")
        support:CreateParagraph({Title="V14 · Easier interface",Content="Simple and Advanced views, collapsible headings, feature search, shorter names, preference resets, larger pet thumbnails and webhook connection status."})
        support:CreateParagraph({Title="Unavailable features",Content="Event remains a placeholder. Reward trackers display information only. FPS limit is hidden when unsupported; other unavailable features show an explanation where possible."})
        self:FinishV15()
        applyView(); tabs.Dashboard.raw:Select(true)
    end
    function Window:FinishV15()
        local settings=Window:CreateTab("Settings")
        local favorites=Window:CreateTab("Favorites")
        local support=Window:CreateTab("Support")
        local function jump(r)
            if not r or r.unavailable then return end
            if r.advanced and view.modeControl then view.modeControl:Set({"Advanced"}) end
            if r.section then r.section.closed=false; r.section.raw.title.Text="▾  "..r.section.name end
            applyView(); r.tab.raw:Select()
            task.defer(function()
                local page,main=r.tab.raw.tabPage,r.raw.main
                if page and main and main.Parent and main.Visible then page.CanvasPosition=Vector2.new(0,math.max(0,main.AbsolutePosition.Y-page.AbsolutePosition.Y+page.CanvasPosition.Y-10)) end
            end)
        end
        local byName,choices={},{}
        for _,r in ipairs(view.rows) do
            if not r.unavailable and r.tab.name~="Favorites" and r.raw.__type~="Text" and r.raw.__type~="Stat" and r.raw.__type~="Progress" then
                local key=r.tab.name.." / "..r.name
                if not byName[key] then byName[key]=r; choices[#choices+1]=key end
            end
        end
        table.sort(choices)
        favorites:CreateSection("Pinned features")
        favorites:CreateParagraph({Title="Quick access",Content="Pin a feature, then open its original location. Shortcuts never activate a feature or change its setting."})
        local selection,pinned
        favorites:CreateDropdown({Name="Choose feature to pin",Options=choices,CurrentOption={},Callback=function(v) selection=v[1] end})
        local list=favorites:CreateDropdown({Name="Pinned features",Options={},CurrentOption={},Callback=function(v) pinned=v[1] end})
        local function refreshPins() list:Refresh(prefs.favorites,true) end
        favorites:CreateButton({Name="Pin selected feature",Callback=function()
            if selection and byName[selection] and not table.find(prefs.favorites,selection) then table.insert(prefs.favorites,selection); refreshPins() end
        end})
        favorites:CreateButton({Name="Open pinned feature",Callback=function() jump(byName[pinned]) end})
        favorites:CreateButton({Name="Remove pinned feature",Callback=function()
            local i=table.find(prefs.favorites,pinned); if i then table.remove(prefs.favorites,i); refreshPins() end
        end})
        UI.flags.RayFavoriteFeatures={Get=function() return table.clone(prefs.favorites) end,Set=function(_,v)
            table.clear(prefs.favorites); for _,key in ipairs(v) do if byName[key] and not table.find(prefs.favorites,key) then table.insert(prefs.favorites,key) end end; refreshPins()
        end}
        favorites:CreateSection("Recently used features")
        local usedPick
        local usedList=favorites:CreateDropdown({Name="Recent features",Options={},CurrentOption={},Callback=function(v) usedPick=v[1] end})
        favorites:CreateButton({Name="Open recent feature",Callback=function() jump(byName[usedPick]) end})
        favorites:CreateButton({Name="Clear recent features",Callback=function() table.clear(prefs.recentFeatures); usedList:Refresh({},false) end})
        prefs.recordUse=function(key)
            if not byName[key] or prefs.privacy then return end
            local at=table.find(prefs.recentFeatures,key)
            if at==1 then return end
            if at then table.remove(prefs.recentFeatures,at) end
            table.insert(prefs.recentFeatures,1,key)
            if #prefs.recentFeatures>12 then table.remove(prefs.recentFeatures) end
            usedList:Refresh(prefs.recentFeatures,true)
        end
        favorites:CreateSection("Recently visited")
        local recentPick
        local recentList=favorites:CreateDropdown({Name="Recent categories",Options={},CurrentOption={},Callback=function(v) recentPick=v[1] end})
        favorites:CreateButton({Name="Open recent category",Callback=function() if tabs[recentPick] then tabs[recentPick].raw:Select() end end})
        favorites:CreateButton({Name="Clear recent categories",Callback=function() table.clear(prefs.recent); recentList:Refresh({},false) end})
        settings:CreateSection("Personalize your interface")
        settings:CreateSlider({Name="Window transparency",Range={0,65},Increment=5,CurrentValue=0,Suffix="%",Flag="RayTransparency",Callback=function(v) prefs.transparency=math.clamp(v/100,0,.65) end})
        settings:CreateToggle({Name="Reduce animations",CurrentValue=false,Flag="RayReducedMotion",Callback=function(v) prefs.reduced=v; rf._pawifyReduced=v; rf.elementsLayout.Animated=not v end})
        settings:CreateToggle({Name="Compact sidebar",CurrentValue=false,Flag="RayCompactSidebar",Callback=function(v) prefs.compact=v; rf._pawifyCompact=v; rf:_applyRailWidth() end})
        settings:CreateToggle({Name="Remember last category",CurrentValue=false,Flag="RayRememberCategory",Callback=function(v) prefs.remember=v end})
        UI.flags.RayLastCategory={Get=function() return prefs.last end,Set=function(_,v) if tabs[v] then prefs.last=v; prefs.restoreCategory=v end end}
        settings:CreateInput({Name="Custom accent (HEX)",PlaceholderText="#9E7ED2",Callback=function(v)
            local hex=tostring(v):match("^#?(%x%x%x%x%x%x)$")
            if not hex then Window:Notify({Title="Accent color",Content="Enter six hexadecimal digits, e.g. #9E7ED2."}); return end
            prefs.accent=Color3.fromHex(hex); Window.ModifyTheme(prefs.basePalette)
        end})
        settings:CreateButton({Name="Reset custom accent",Callback=function() prefs.accent=nil; Window.ModifyTheme(prefs.basePalette) end})
        settings:CreateSection("Privacy and notifications")
        prefs.sound=Instance.new("Sound"); prefs.sound.Name="PawifyNotification"; prefs.sound.SoundId="rbxasset://sounds/electronicpingshort.wav"; prefs.sound.Volume=.25; prefs.sound.Parent=overlay
        settings:CreateToggle({Name="Notification sounds",CurrentValue=false,Flag="RayNotificationSound",Callback=function(v) prefs.sounds=v end})
        settings:CreateButton({Name="Test notification",Callback=function() Window:Notify({Title="Pawify",Content="This is a local notification."}) end})
        settings:CreateToggle({Name="Privacy Mode",CurrentValue=false,Callback=function(v)
            prefs.privacy=v
            if v then
                prefs.oldProfile=rf.settings.showProfile; rf.settings.showProfile=false
                if rf.profile then rf.profile.Visible=false end
                table.clear(prefs.notices)
                if prefs.noticeView then prefs.noticeView:Set({Title="Recent notifications",Content="Hidden by Privacy Mode."}) end
                mini.Text="Pawify · Privacy Mode"; if perf.Visible then perfText.Text="Pawify · Privacy Mode" end
            else
                rf.settings.showProfile=prefs.oldProfile~=false
                if rf.profile then rf.profile.Visible=rf.settings.showProfile end
            end
            if rf.tabList then rf.tabList.Size=UDim2.new(1,0,1,rf.settings.showProfile and -rf.layout.footerHeight or 0) end
            applyView()
        end})
        settings:CreateParagraph({Title="Privacy Mode",Content="Hides the profile, selected information panels and notification details in Pawify. It does not hide Roblox itself or change webhook delivery."})
        support:CreateSection("Notification center")
        prefs.noticeView=support:CreateParagraph({Title="Recent notifications",Content="No notifications in this session."})
        support:CreateButton({Name="Clear notifications",Callback=function() table.clear(prefs.notices); prefs.noticeView:Set({Title="Recent notifications",Content="No notifications in this session."}) end})
        support:CreateParagraph({Title="V15 · Personalization",Content="Pinned features, recent categories, interface transparency, reduced motion, compact sidebar, custom accent, privacy and notification history."})
        if rf.profile then
            local hit=Instance.new("TextButton"); hit.Name="PawifyProfileDetails"; hit.Size=UDim2.fromScale(1,1); hit.BackgroundTransparency=1; hit.Text=""; hit.ZIndex=20; hit.Parent=rf.profile
            rf:Connect(hit.Activated,function()
                if prefs.privacy then return end
                rf:Popup({title="Pawify profile",content=LP.DisplayName.." (@"..LP.Name..")\nAccount age: "..tostring(LP.AccountAge).." days\nPawify Rayfield V15",options={{text="Close"}}})
            end)
        end
        local lastTab=nil
        track(RunService.Heartbeat:Connect(function()
            if rf.unloaded then return end
            if not rf.animating and not rf.hidden and rf.main.BackgroundTransparency~=prefs.transparency then rf.main.BackgroundTransparency=prefs.transparency end
            if prefs.privacy and rf.profile and rf.profile.Visible then rf.profile.Visible=false end
            local current=rf.selectedTab
            if current~=lastTab then
                lastTab=current
                for name,t in pairs(tabs) do
                    if t.raw==current and name~="Favorites" then
                        prefs.last=name
                        local at=table.find(prefs.recent,name); if at then table.remove(prefs.recent,at) end
                        table.insert(prefs.recent,1,name); if #prefs.recent>8 then table.remove(prefs.recent) end
                        recentList:Refresh(prefs.recent,true); break
                    end
                end
            end
        end))
        UI.restoreV15Category=function()
            if prefs.remember and tabs[prefs.restoreCategory] then tabs[prefs.restoreCategory].raw:Select() end
        end
    end
    local frames,elapsed=0,0
    track(RunService.RenderStepped:Connect(function(dt)
        frames+=1; elapsed+=dt
        if elapsed>=1 then
            local fps=math.floor(frames/elapsed+.5); frames,elapsed=0,0
            ui(function()
                if not rf.unloaded then
                    stat(UI.RayfieldFPS,fps); stat(UI.RayfieldPlayers,#Players:GetPlayers()); stat(UI.RayfieldTasks,S.petDone+S.babyDone)
                    stat(UI.RayfieldBucks,UI.Webhook and UI.Webhook.snapshot and UI.Webhook.snapshot.gain or 0)
                    stat(UI.RayfieldPotions,UI.Webhook and UI.Webhook.snapshot and UI.Webhook.snapshot.potGain or 0)
                    local ok,ping=pcall(function() return LP:GetNetworkPing() end)
                    if ok and type(ping)=="number" then stat(UI.RayfieldPing,math.floor(ping*1000+.5)) end
                    updateGoal(true)
                end
            end)
        end
    end))
end
local function notify(title, text)
    ui(function() Window:Notify({Title=title, Content=tostring(text), Duration=4}) end)
end
local function newTab(name) return Window:CreateTab(name) end
local function refreshLists(filter)
    task.spawn(function()
        if Kinds and Kinds.ready then Kinds:build() Kinds:refresh(filter or "") end
        if PetList and PetList.ready then PetList:refresh(filter or "") end
        if Eggs and Eggs.ready then Eggs:build() end
    end)
end

------------------------------------------------------------------------------------------------
-- TAB · FARM — status + the switches you actually touch
------------------------------------------------------------------------------------------------

local TFarm = newTab("Farm", "flower-2")
UI.PNow   = TFarm:CreateParagraph({ Title = "Status", Content = "Loading…" })
UI.PNeeds = TFarm:CreateParagraph({ Title = "Needs", Content = "—" })

TFarm:CreateSection("Farm controls")
TFarm:CreateParagraph({Title="Getting started",Content="Choose your pet in Pets first, then enable Pet Farm or Baby Farm as needed. Status and Needs above show what the farm is doing. Pause stops new farm-worker actions; actions already running may finish."})
    UI.Pause = TFarm:CreateToggle({Name="Pause new automatic farm work",CurrentValue=false,Callback=function(v)
        UI.paused=v
        if v then notify("Paused", "The current action can finish. No new worker action will start until resumed.") end
    end})

TFarm:CreateToggle({ Name = "Auto Farm Baby", CurrentValue = false, Flag = "BabyFarm",
    Callback = function(v) C.BabyFarm = v end })
TFarm:CreateToggle({ Name = "Auto Farm Pet", CurrentValue = false, Flag = "PetFarm",
    Callback = function(v) C.PetFarm = v end })
UI.THatch = TFarm:CreateToggle({ Name = "Hatch Eggs", CurrentValue = false,
    Flag = "HatchEggs", Callback = function(v) C.HatchEggs = v end })
TFarm:CreateToggle({ Name = "Task floor over the map (tasks done on it)", CurrentValue = true, Flag = "TaskFloor",
    Callback = function(v)
        C.TaskFloor = v
        if Floor and Booted.ready then task.spawn(function() Floor:apply() end) end
    end })
-- (sleep / bath / toilet always happen at your house — C.HomeTasks stays on — and the house
-- is set up with the free crib, bath, bowls and litter box by itself when a farm starts)
TFarm:CreateSection("Eggs")
TFarm:CreateParagraph({Title="Egg settings",Content="Choose which eggs are eligible and how many to hatch. Leaving the selection empty means any eligible egg; 0 means no hatch limit. Buying eggs is controlled separately in Shop."})
UI.DHatchList = TFarm:CreateDropdown({ Name = "Hatch these eggs (none = any)", Options = {}, CurrentOption = {},
    MultipleOptions = true, Flag = "HatchList", Callback = function(o) C.HatchList = o end })
TFarm:CreateInput({ Name = "How many to hatch (0 = no limit)", CurrentValue = "0", PlaceholderText = "0",
    RemoveTextAfterFocusLost = false, Flag = "HatchCount", Callback = function(t) C.HatchCount = num(t) end })

TFarm:CreateSection("Needs")
TFarm:CreateParagraph({Title="Food and task preferences",Content="Free bowls can help avoid spending Bucks on food. Choose which needs to skip. Review the purchase switches and price limit before enabling them."})
TFarm:CreateDropdown({ Name = "Pet hunger / thirst", Options = { "Food items first", "Free bowls first", "Free bowls only" },
    CurrentOption = { "Food items first" }, MultipleOptions = false, Flag = "PetFood",
    Callback = function(o) C.PetFood = o[1] or "Food items first" end })
TFarm:CreateToggle({ Name = "Buy the item a pet asks for (toy, food, leash, stroller…)", CurrentValue = false,
    Flag = "PrefBuy", Callback = function(v) C.PrefBuy = v end })
TFarm:CreateInput({ Name = "…but only up to ($)", CurrentValue = "250", PlaceholderText = "250",
    RemoveTextAfterFocusLost = false, Flag = "PrefMax", Callback = function(t) C.PrefMax = num(t) end })
TFarm:CreateToggle({ Name = "Auto buy food when out (cheapest)", CurrentValue = false, Flag = "AutoBuyFood",
    Callback = function(v) C.AutoBuyFood = v end })
TFarm:CreateDropdown({ Name = "Never do these needs", Options = ORDER, CurrentOption = {}, MultipleOptions = true,
    Flag = "Skip", Callback = function(o) C.Skip = o end })
TFarm:CreateSlider({ Name = "Pause between actions", Range = { 0.1, 2 }, Increment = 0.05, Suffix = "s",
    CurrentValue = 0.25, Flag = "Delay", Callback = function(v) C.Delay = v end })
TFarm:CreateSection("Quick actions")
TFarm:CreateButton({ Name = "Go to the task floor", Callback = function()
    task.spawn(function() if Floor then Floor:goManual() end end)
end })
TFarm:CreateButton({ Name = "Become a Baby", Callback = function()
    task.spawn(function() if Baby then Baby:become(true) end end)
end })
TFarm:CreateButton({ Name = "Become a Parent", Callback = function()
    task.spawn(function() if Baby then Baby:become(false) end end)
end })

------------------------------------------------------------------------------------------------
-- TAB · PETS — potions, neon, release
------------------------------------------------------------------------------------------------

local TPets = newTab("Pets", "paw-print")

TPets:CreateSection("Farm pet selection")
TPets:CreateParagraph({Title="Choosing your pets",Content="Pet 1 and Pet 2 select individual pets. Auto uses the preferences below. Two pets require the game's supported second-pet slot. The search and filters narrow the displayed choices."})
-- 2026-10-11: a player with an active Pet Handler Pro Certificate farmed 1 pet — the old default
-- "1 pet" (saved with every config). New flag, so those saved "1 pet" are not put back: as many
-- as the game allows (2 with the certificate / Pets Plus, 1 otherwise) unless you choose 1.
TPets:CreateDropdown({ Name = "Pets at once", Options = { "As many as the game allows", "1 pet only" },
    CurrentOption = { "As many as the game allows" }, MultipleOptions = false, Flag = "PetsOut",
    Callback = function(o) C.PetCount = (o[1] == "1 pet only") and "1 pet" or "2 pets" end })
UI.PetPickerStatus=TPets:CreateParagraph({Title="Pet list",Content="Loading pet choices…"})
UI.DPet1 = TPets:CreateDropdown({ Name = "Pet 1", Options = { "Auto" }, CurrentOption = { "Auto" },
    MultipleOptions = false, Flag = "Pet1", Callback = function(o) C.Pet1 = o[1] or "Auto" end })
UI.DPet2 = TPets:CreateDropdown({ Name = "Pet 2", Options = { "Auto" }, CurrentOption = { "Auto" },
    MultipleOptions = false, Flag = "Pet2", Callback = function(o) C.Pet2 = o[1] or "Auto" end })
-- the kinds you own, picked from a list (no typing): Auto only farms pets of these kinds
UI.DFarmKinds = TPets:CreateDropdown({ Name = "Farm only these kinds (your pets — none = all)", Options = {},
    CurrentOption = {}, MultipleOptions = true, Flag = "FarmKinds",
    Callback = function(o) C.FarmKinds = type(o) == "table" and o or { o } end })
TPets:CreateInput({ Name = "Search pets", CurrentValue = "", PlaceholderText = "e.g. dragon",
    RemoveTextAfterFocusLost = false, Flag = "KindSearch", Callback = function(t) UI.rayPetSearch=t; refreshLists(t) end })
TPets:CreateDropdown({Name="Pet selector rarity",Options={"All","Common","Uncommon","Rare","Ultra-Rare","Legendary"},CurrentOption={"All"},Flag="RayPetRarity",Callback=function(v) UI.rayPetRarity=v[1] or "All"; refreshLists(UI.rayPetSearch or "") end})
TPets:CreateDropdown({Name="Pet selector age",Options={"All","Growing","Full Grown"},CurrentOption={"All"},Flag="RayPetAge",Callback=function(v) UI.rayPetAge=v[1] or "All"; refreshLists(UI.rayPetSearch or "") end})
TPets:CreateDropdown({Name="Pet selector version",Options={"All","Regular","Neon","Mega","Favorites","Protected"},CurrentOption={"All"},Flag="RayPetVersion",Callback=function(v) UI.rayPetVersion=v[1] or "All"; refreshLists(UI.rayPetSearch or "") end})
TPets:CreateToggle({ Name = "Keep the same pet until it's Full Grown", CurrentValue = true, Flag = "StickyPet",
    Callback = function(v) C.StickyPet = v end })
TPets:CreateDropdown({ Name = "When a pet is Full Grown",
    Options = { "Switch to the next pet", "Switch, same kind first", "Switch, prioritized kinds first",
                "Keep farming it (bucks)" },
    CurrentOption = { "Switch to the next pet" }, MultipleOptions = false, Flag = "WhenGrown",
    Callback = function(o) C.WhenGrown = o[1] or "Switch to the next pet" end })

TPets:CreateSection("\"Auto\" pet picks")
TPets:CreateParagraph({Title="Automatic selection preferences",Content="These settings apply when the pet slot is set to Auto. Use the order, species and version filters to describe which pets you prefer."})
TPets:CreateDropdown({ Name = "Order", Options = { "Youngest first", "Oldest first", "Rarest first" },
    CurrentOption = { "Youngest first" }, MultipleOptions = false, Flag = "PetOrder",
    Callback = function(o) C.PetOrder = o[1] or "Youngest first" end })
UI.DPetKind = TPets:CreateDropdown({ Name = "Only this kind", Options = { "Any" }, CurrentOption = { "Any" },
    MultipleOptions = false, Flag = "PetKind", Callback = function(o) C.PetKind = o[1] or "Any" end })
TPets:CreateDropdown({ Name = "Version", Options = { "Any pet", "Regular only", "Neon only" },
    CurrentOption = { "Any pet" }, MultipleOptions = false, Flag = "PetVersion",
    Callback = function(o) C.PetVersion = o[1] or "Any pet" end })
UI.DPriority = TPets:CreateDropdown({ Name = "Prioritized kinds", Options = {},
    CurrentOption = {}, MultipleOptions = true, Flag = "PriorityTypes", Callback = function(o) C.PriorityTypes = o end })
TPets:CreateButton({ Name = "Refresh pet + egg lists", Callback = function() refreshLists("") end })

TPets:CreateSection("Potions")
TPets:CreateParagraph({Title="Before using potions",Content="Potion use changes your real inventory. Review the allowed potion types and target pets before enabling any potion switch. Bonus potions and Age-Up Potions have different purposes."})
TPets:CreateToggle({ Name = "Auto Bonus Bucks potion on the farm pet (x1.2 bucks, kept running)", CurrentValue = false,
    Flag = "BucksPotion", Callback = function(v) C.BucksPotion = v end })
TPets:CreateToggle({ Name = "Auto Bonus Aging potion on the farm pet (grows faster, kept running)", CurrentValue = false,
    Flag = "AgingPotion", Callback = function(v) C.AgingPotion = v end })


TPets:CreateToggle({ Name = "Auto use potions", CurrentValue = false, Flag = "Potion",
    Callback = function(v) C.Potion = v end })
local potionLabels = {}
for _, p in ipairs(POTIONS) do potionLabels[#potionLabels + 1] = p.label end
TPets:CreateDropdown({ Name = "Potions it may use", Options = potionLabels,
    CurrentOption = { "Age-Up Potion", "Tiny Age Potion" }, MultipleOptions = true, Flag = "PotionTypes",
    Callback = function(o) C.PotionTypes = o end })
-- who gets them: the farm pet, the kinds you pick below (the pet of those kinds closest to
-- Full Grown goes first), or the old "smart" rule
TPets:CreateDropdown({ Name = "Use potions on",
    Options = { "Farm pet", "Chosen kinds (below)", "Smart (finish neon sets, then farm pet)" },
    CurrentOption = { "Farm pet" }, MultipleOptions = false, Flag = "PotionTarget",
    Callback = function(o) C.PotionTarget = o[1] or "Farm pet" end })
UI.DPotionKinds = TPets:CreateDropdown({ Name = "Chosen kinds (none = any kind; filter with Pets › Search pets)",
    Options = {}, CurrentOption = {}, MultipleOptions = true, Flag = "PotionKinds",
    Callback = function(o) C.PotionKinds = o end })
TPets:CreateDropdown({ Name = "Only on", Options = { "All pets", "Regular pets only", "Neon pets only" },
    CurrentOption = { "All pets" }, MultipleOptions = false, Flag = "PotionOnly",
    Callback = function(o) C.PotionOnly = o[1] or "All pets" end })
UI.PPotions = TPets:CreateParagraph({ Title = "Potions", Content = "—" })

TPets:CreateSection("Pet pen")
TPets:CreateParagraph({Title="Pet Pen guide",Content="The pen controls manage the game's Pet Pen. Claiming age-ups and filling free spaces are separate options. Review your priority and exclusion lists."})
TPets:CreateToggle({ Name = "Claim pet pen age-ups (as soon as one is ready)", CurrentValue = true,
    Flag = "PenClaim", Callback = function(v) C.PenClaim = v end })
TPets:CreateToggle({ Name = "Auto pet pen (Full Grown out, free places filled)", CurrentValue = false,
    Flag = "AutoPen", Callback = function(v) C.AutoPen = v end })
UI.DPenPriority = TPets:CreateDropdown({ Name = "Pen: put these kinds first", Options = {}, CurrentOption = {},
    MultipleOptions = true, Flag = "PenPriority", Callback = function(o) C.PenPriority = type(o) == "table" and o or { o } end })
UI.DPenExclude = TPets:CreateDropdown({ Name = "Pen: never put these kinds", Options = {}, CurrentOption = {},
    MultipleOptions = true, Flag = "PenExclude", Callback = function(o) C.PenExclude = type(o) == "table" and o or { o } end })
TPets:CreateToggle({ Name = "Pen: eggs too (they hatch in there)", CurrentValue = false,
    Flag = "PenEggs", Callback = function(v) C.PenEggs = v end })

TPets:CreateSection("Auto Neon / Mega")
TPets:CreateParagraph({Title="Fusion warning",Content="A Neon uses four eligible Full Grown regular pets; a Mega uses four eligible Full Grown Neons. Fusion consumes those pets. Review your chosen species. Pawify's protected marks are not a fusion lock."})
TPets:CreateToggle({ Name = "Auto Neon (4 Full Grown)", CurrentValue = false, Flag = "Neon",
    Callback = function(v) C.Neon = v end })
TPets:CreateToggle({ Name = "Auto Mega (4 Full Grown Neon)", CurrentValue = false, Flag = "Mega",
    Callback = function(v) C.Mega = v end })
UI.DNeonKinds = TPets:CreateDropdown({ Name = "Only these kinds (none = all)", Options = {},
    CurrentOption = {}, MultipleOptions = true, Flag = "NeonKinds", Callback = function(o) C.NeonKinds = o end })
UI.PNeon = TPets:CreateParagraph({ Title = "Ready to fuse", Content = "—" })
TPets:CreateSection("Pet goals")
UI.GoalSpecies = TPets:CreateDropdown({Name="Mega Neon goal species",Options={},CurrentOption={},Flag="GoalSpecies",Callback=function(v) UI.goalSpecies=v[1] end})
UI.GoalMega = TPets:CreateParagraph({Title="Mega Neon progress",Content="Choose a pet species."})
UI.GoalFriend = TPets:CreateParagraph({Title="Friendship candidates",Content="Waiting for inventory…"})
TPets:CreateParagraph({Title="Pet goals",Content="Planning only. Does not equip, fuse, buy or consume pets or potions. Inventory progress includes locked and pen pets; those may not be available for fusion."})

TPets:CreateSection("Favorites and protection")
TPets:CreateParagraph({Title="How to mark a pet",Content="Search and select an individual pet, then press Toggle favorite or Toggle protected pet. Press the same button again to remove that mark. Favorites help with sorting; protection is a separate setting."})
UI.MarkPick=TPets:CreateDropdown({Name="Choose individual pet",Options={},CurrentOption={},Callback=function(v) UI.markChoice=v[1] end})
TPets:CreateInput({Name="Search individual pets",CurrentValue="",Callback=function(v) UI.markSearch=v; UI.markSignature=nil end})
TPets:CreateButton({Name="Toggle favorite",Callback=function() if UI.markPet then UI.markPet("favorites") end end})
TPets:CreateButton({Name="Toggle protected pet",Callback=function() if UI.markPet then UI.markPet("protectedPets") end end})
UI.MarkInfo=TPets:CreateParagraph({Title="Pet marks",Content="Loading…"})
TPets:CreateParagraph({Title="Protection scope",Content="Pawify excludes marked pets from its recycling and pet transfer tools. This is not a Roblox inventory lock and does not prevent manual trades, fusion or actions already submitted. Marks are saved locally when file access is available."})
TPets:CreateSection("Pet recycling")
TPets:CreateParagraph({Title="Important: real inventory changes",Content="Recycling removes pets. Review the Would release preview, rarity, age, version and keep-count settings. Do not enable automatic recycling unless you intend to release the selected pets."})
TPets:CreateToggle({ Name = "Auto release pets", CurrentValue = false, Flag = "ReleaseAuto",
    Callback = function(v) C.ReleaseAuto = v end })
TPets:CreateDropdown({ Name = "Release by", Options = { "Rarity", "Kind" }, CurrentOption = { "Rarity" },
    MultipleOptions = false, Flag = "ReleaseBy", Callback = function(o) C.ReleaseBy = o[1] or "Rarity" end })
TPets:CreateDropdown({ Name = "Rarities",
    Options = { "Common", "Uncommon", "Rare", "Ultra-Rare", "Legendary" }, CurrentOption = {},
    MultipleOptions = true, Flag = "ReleaseRarities", Callback = function(o) C.ReleaseRarities = o end })
UI.DReleaseKinds = TPets:CreateDropdown({ Name = "Kinds", Options = {},
    CurrentOption = {}, MultipleOptions = true, Flag = "ReleaseKinds", Callback = function(o) C.ReleaseKinds = o end })
TPets:CreateDropdown({ Name = "Versions", Options = { "Regular", "Neon", "Mega" }, CurrentOption = { "Regular" },
    MultipleOptions = true, Flag = "ReleaseVersions", Callback = function(o) C.ReleaseVersions = o end })
TPets:CreateDropdown({ Name = "Ages (none = any)", Options = AGE_NAME, CurrentOption = {},
    MultipleOptions = true, Flag = "ReleaseAges", Callback = function(o) C.ReleaseAges = o end })
TPets:CreateInput({ Name = "Keep at least N of each kind", CurrentValue = "0", PlaceholderText = "0",
    RemoveTextAfterFocusLost = false, Flag = "ReleaseKeep", Callback = function(t) C.ReleaseKeep = num(t) end })
TPets:CreateToggle({ Name = "Never release fly / ride pets", CurrentValue = true, Flag = "ReleaseKeepFR",
    Callback = function(v) C.ReleaseKeepFR = v end })
TPets:CreateButton({ Name = "Release now (press twice)", Callback = function()
    task.spawn(function() if Release then Release:manual() end end)
end })
UI.PRelease = TPets:CreateParagraph({ Title = "Would release", Content = "—" })





------------------------------------------------------------------------------------------------
-- TAB · SHOP
------------------------------------------------------------------------------------------------

local TShop = newTab("Shop", "shopping-cart")
local function shopRefresh() if Shop then task.spawn(function() Shop:refresh() end) end end
UI.PWallet = TShop:CreateParagraph({ Title = "Wallet", Content = "—" })

TShop:CreateSection("Buy")
TShop:CreateParagraph({Title="Shop guide",Content="Select a category, search for an item and review its price before buying. Bulk purchases can spend many Bucks. The wallet and purchase budget are shown in this tab."})
UI.DShopCat = TShop:CreateDropdown({ Name = "Category", Options = { "All" }, CurrentOption = { "All" },
    MultipleOptions = false, Flag = "ShopCategory",
    Callback = function(o) C.ShopCategory = o[1] or "All" shopRefresh() end })
TShop:CreateInput({ Name = "Search", CurrentValue = "", PlaceholderText = "e.g. egg, bottle",
    RemoveTextAfterFocusLost = false, Flag = "ShopSearch", Callback = function(t) C.ShopSearch = t shopRefresh() end })
UI.DShopItem = TShop:CreateDropdown({ Name = "Item (cheapest first)", Options = {}, CurrentOption = {},
    MultipleOptions = false, Flag = "ShopItem", Callback = function(o)
        C.ShopItem = o[1]
        if Shop then task.spawn(function() Shop:details() end) end
    end })
UI.PItem = TShop:CreateParagraph({ Title = "Item", Content = "Pick an item" })
TShop:CreateSlider({ Name = "Amount", Range = { 1, 99 }, Increment = 1,
    Suffix = "x", CurrentValue = 1, Flag = "ShopAmount", Callback = function(v) C.ShopAmount = v end })
TShop:CreateButton({ Name = "Buy Amount", Callback = function()
    task.spawn(function() if Shop then Shop:buySelected() end end)
end })
TShop:CreateButton({ Name = "Buy as many as I can afford", Callback = function()
    task.spawn(function() if Shop then Shop:buySelected("max") end end)
end })
TShop:CreateButton({ Name = "Buy every item in the list (press twice)", Callback = function()
    task.spawn(function() if Shop then Shop:buyAll() end end)
end })

TShop:CreateSection("Auto buy")
TShop:CreateToggle({ Name = "Keep Amount of this item in stock", CurrentValue = false, Flag = "ShopAuto",
    Callback = function(v) C.ShopAuto = v end })
UI.DBuyEgg = TShop:CreateDropdown({ Name = "Egg to auto buy", Options = {}, CurrentOption = {},
    MultipleOptions = false, Flag = "BuyEgg", Callback = function(o) C.BuyEgg = o[1] end })
TShop:CreateToggle({ Name = "Auto buy + hatch eggs (cheapest egg if none picked above)", CurrentValue = false, Flag = "AutoBuyEggs",
    Callback = function(v) C.AutoBuyEggs = v end })
TShop:CreateInput({ Name = "Never spend below ($)", CurrentValue = "0", PlaceholderText = "0",
    RemoveTextAfterFocusLost = false, Flag = "KeepBucks", Callback = function(t) C.KeepBucks = num(t) end })

    TShop:CreateSection("Purchase protection")
    TShop:CreateInput({Name="Bucks purchase budget per session (0 = unlimited)",CurrentValue="0",Flag="SessionBudget",Callback=function(v) UI.budget=num(v) end})
    UI.Budget=TShop:CreateParagraph({Title="Purchase budget",Content="Counts attempted Bucks shop purchases. Does not cover transfers, manual game purchases or non-Bucks currencies."})

do
local TTransfer = newTab("Transfer", "arrow-left-right")

TTransfer:CreateParagraph({Title="Advanced category",Content="Transfer controls are available in Settings > Interface mode > Advanced. Review recipients and amounts carefully."})
TTransfer:CreateSection("Trading license")
TTransfer:CreateButton({ Name = "Get trading license", Callback = function()
    task.spawn(function() if License then License:get() end end)
end })
UI.PLicense = TTransfer:CreateParagraph({ Title = "License", Content = "—" })

TTransfer:CreateSection("Send bucks (mannequin)")
TTransfer:CreateParagraph({Title="Transfer safety",Content="Transfers move real Bucks. Verify the exact Roblox username and amount. Keep is the balance you want left in your account. Leave automatic sending off unless you explicitly intend to use it."})
TTransfer:CreateInput({ Name = "Player", CurrentValue = "", PlaceholderText = "exact Roblox username",
    RemoveTextAfterFocusLost = false, Flag = "PayTo", Callback = function(t) C.PayTo = t end })
TTransfer:CreateInput({ Name = "Amount ($)", CurrentValue = "0", PlaceholderText = "e.g. 500",
    RemoveTextAfterFocusLost = false, Flag = "PayAmount", Callback = function(t) C.PayAmount = num(t) end })
TTransfer:CreateButton({ Name = "Send now (press twice)", Callback = function()
    task.spawn(function() if Pay then Pay:manual() end end)
end })
TTransfer:CreateToggle({ Name = "Auto send everything above Keep", CurrentValue = false,
    Flag = "PayAuto", Callback = function(v) C.PayAuto = v end })
TTransfer:CreateInput({ Name = "Keep ($)", CurrentValue = "0", PlaceholderText = "0",
    RemoveTextAfterFocusLost = false, Flag = "PayKeep", Callback = function(t) C.PayKeep = num(t) end })
UI.PPay = TTransfer:CreateParagraph({ Title = "Transfer", Content = "—" })

TTransfer:CreateSection("Receive bucks")
TTransfer:CreateButton({ Name = "Put MY mannequin on sale at $100", Callback = function()
    task.spawn(function() if Pay then Pay:sellMine() end end)
end })
TTransfer:CreateParagraph({ Title = "How", Content =
    "The sender buys the outfit on the receiver's mannequin. The game caps it at $100, so $500 = 5 buys. "
    .. "Receiver: own a Mannequin, press the button above. Both in the same server." })

TTransfer:CreateSection("Trade pets to a player")
TTransfer:CreateParagraph({Title="Review before trading",Content="Check the recipient, selected species, version and quantity. Trades can remove pets from your inventory. Protected marks apply only to Pawify's supported transfer and recycling checks, not manual trades."})
TTransfer:CreateInput({ Name = "Player", CurrentValue = "", PlaceholderText = "exact Roblox username",
    RemoveTextAfterFocusLost = false, Flag = "TradeTo", Callback = function(t) C.TradeTo = t end })
UI.DTradeKind = TTransfer:CreateDropdown({ Name = "Pet", Options = {}, CurrentOption = {},
    MultipleOptions = false, Flag = "TradeKind", Callback = function(o) C.TradeKind = o[1] end })
TTransfer:CreateDropdown({ Name = "Version", Options = { "Any", "Regular", "Neon", "Mega" },
    CurrentOption = { "Any" }, MultipleOptions = false, Flag = "TradeVersion",
    Callback = function(o) C.TradeVersion = o[1] or "Any" end })
TTransfer:CreateSlider({ Name = "Pets per trade", Range = { 1, 18 }, Increment = 1, Suffix = " pets",
    CurrentValue = 1, Flag = "TradePer", Callback = function(v) C.TradePer = v end })
TTransfer:CreateInput({ Name = "How many trades", CurrentValue = "1", PlaceholderText = "1",
    RemoveTextAfterFocusLost = false, Flag = "TradeTimes", Callback = function(t) C.TradeTimes = math.max(1, num(t)) end })
TTransfer:CreateButton({ Name = "Start trading (press twice)", Callback = function()
    task.spawn(function() if Trade then Trade:manual() end end)
end })
TTransfer:CreateButton({ Name = "Stop trading", Callback = function()
    if Trade then Trade.stop = true end
end })
UI.PTrade = TTransfer:CreateParagraph({ Title = "Trades", Content = "—" })

TTransfer:CreateSection("Trade requests")
TTransfer:CreateToggle({ Name = "Trade off (nobody can send me trade requests)", CurrentValue = false,
    Flag = "TradeOff", Callback = function(v)
        C.TradeOff = v
        if Trade and Booted.ready then task.spawn(function() Trade:applyOff() end) end
    end })
end

do
    local tab = newTab("Event")
    tab:CreateSection("Event information")
    tab:CreateParagraph({Title="Coming in a future event", Content="This category may be worked on when a new event is released. No event features are active right now."})
end

do
    local TTp = newTab("Teleport", "map-pin")
    -- one tap = there (the game's own door trip, or an instant TP on the main map)
    local function place(tab, label, dest, spot)
        tab:CreateButton({ Name = label, Callback = function()
            task.spawn(function() if Floor and Floor.teleport then Floor.teleport(dest, spot, label) end end)
        end })
    end
    TTp:CreateToggle({ Name = "Pause the farm 3 min after a teleport (so it doesn't walk you away)",
        CurrentValue = true, Flag = "TpPause", Callback = function(v) C.TpPause = v end })
    TTp:CreateSection("Travel settings")
TTp:CreateToggle({ Name = "Glide instead of teleporting (off = instant TP)", CurrentValue = false,
    Flag = "Glide", Callback = function(v) C.Glide = v end })
TTp:CreateSlider({ Name = "Glide speed", Range = { 60, 400 }, Increment = 10, Suffix = " studs/s",
    CurrentValue = 160, Flag = "GlideSpeed", Callback = function(v) C.GlideSpeed = v end })

    TTp:CreateSection("Places")
    for _, p in ipairs({
        { "🏠  My house", "housing" }, { "🌳  Main map", "MainMap" }, { "🏫  School", "School" },
        { "🏥  Hospital", "Hospital" }, { "💇  Salon", "Salon" }, { "🍕  Pizza Shop", "PizzaShop" },
        { "🐱  Cat Café", "CatCafe" }, { "🍼  Nursery", "Nursery" }, { "🐾  Pet Shop", "PetShop" },
    }) do place(TTp, p[1], p[2], nil) end

end



------------------------------------------------------------------------------------------------
-- TAB · SETTINGS — pet picking rules, eggs, needs, other
------------------------------------------------------------------------------------------------

local TSet = newTab("Settings", "settings-2")

TSet:CreateSection("Appearance")
TSet:CreateDropdown({Name="UI colour", Options={"Pink","Lavender","Cloud","Midnight","Graphite","Blue","Green","Red","DarkGreen","DarkRed","Cyan","Gold"}, CurrentOption={"Midnight"}, MultipleOptions=false, Flag="Theme", Callback=function(o) Window.ModifyTheme(pawifyTheme(o[1] or "Midnight")) end})

TSet:CreateSection("Other")
TSet:CreateToggle({ Name = "Hide popups ($10 cheques, promos, age-up banner, party invites)", CurrentValue = true,
    Flag = "NoPopups", Callback = function(v)
        C.NoPopups = v
        if Popups and Booted.ready then task.spawn(function() Popups:apply() end) end
    end })
TSet:CreateToggle({ Name = "Auto rejoin a new server when stuck (restart farm manually)",
    CurrentValue = false, Flag = "AutoRejoin", Callback = function(v) C.AutoRejoin = v end })
TSet:CreateToggle({ Name = "Auto reconnect after disconnect (restart farm manually)", CurrentValue = false,
    Flag = "AutoReconnect", Callback = function(v) C.AutoReconnect = v end })
TSet:CreateToggle({ Name = "Anti-AFK", CurrentValue = true, Flag = "AntiAFK",
    Callback = function(v) C.AntiAFK = v if Floor then Floor:antiAfk(v) end end })
TSet:CreateButton({ Name = "Rejoin this server", Callback = function()
    if Crowd and not Crowd:public() then
        notify("Rejoin", "Private servers can't be rejoined by script — use your server link.")
        return
    end

    pcall(function()
        game:GetService("TeleportService"):TeleportToPlaceInstance(game.PlaceId, game.JobId, LP)
    end)
end })
TSet:CreateButton({ Name = "Stop script + close UI", Callback = function()
    if _G.__PawifyPetFarm then _G.__PawifyPetFarm.destroy() end
end })

do
    TSet:CreateDropdown({Name="Language",Options={"English","Deutsch"},CurrentOption={"English"},Flag="UILanguage",Callback=function(v) Window:SetLanguage(v[1]) end})
    TSet:CreateParagraph({Title="Language",Content="English / Deutsch — category names and selected controls only. Game data and detailed settings remain in English."})
    local tab = newTab("Dashboard")
    tab:CreateSection("Getting started")
    tab:CreateParagraph({Title="Welcome to Pawify",Content="1. Open Pets to view your pet choices. 2. Open Farm to review controls. 3. Check Dashboard for session status. Use Settings for Advanced mode and Support to find features."})
    tab:CreateSection("Session overview")
    UI.DOverview = tab:CreateParagraph({Title="Session overview",Content="Waiting for game data…"})
    UI.DPets = tab:CreateParagraph({Title="Pets and needs",Content="Loading…"})
    UI.DActual = tab:CreateParagraph({Title="Actual equipped pets",Content="Waiting for game data…"})
    UI.DMoney = tab:CreateParagraph({Title="Bucks and potions",Content="Loading…"})
    UI.DSafety = tab:CreateParagraph({Title="Active features",Content="Loading…"})
    UI.InventoryOverview=tab:CreateParagraph({Title="Inventory overview",Content="Loading…"})
    tab:CreateSection("Session history")
    UI.HistoryOverview=tab:CreateParagraph({Title="Local session history",Content="Loading…"})
    tab:CreateToggle({Name="Mini dashboard when hidden",CurrentValue=false,Flag="MiniDashboard",Callback=function(v) UI.miniEnabled=v; Window:MiniStats("") end})
    tab:CreateButton({Name="Save current session snapshot",Callback=function() if UI.saveHistory then UI.saveHistory(true) end end})
    local tools = newTab("Tools")
    tools:CreateSection("Display and performance")
    tools:CreateParagraph({Title="Display tools",Content="Performance mode can hide the game display to reduce rendering work. Use Restore display to exit. FPS caps depend on available device support. Camera reset restores ordinary camera settings."})
tools:CreateToggle({ Name = "Remove other players in public servers (less lag, only on your screen)",
    CurrentValue = true, Flag = "HidePlayers", Callback = function(v)
        C.HidePlayers = v
        if Crowd and Booted.ready then task.spawn(function() Crowd:tick() end) end
    end })
-- Optional FPS cap for many clients at once. "Off" never touches the cap, so a cap you set
-- elsewhere (executor, Bloxstrap) stays. Every wait and time limit in the farm is
-- clock-based, so it behaves the same at 3–5 FPS.
tools:CreateDropdown({ Name = "FPS cap (needs setfpscap)", Options = { "Off", "3", "5", "10", "15", "30", "60" },
    CurrentOption = { "Off" }, MultipleOptions = false, Flag = "FPSCap", Callback = function(o)
        local v = tonumber(o[1])
        if not v then return end
        local cap = setfpscap or (getgenv and getgenv().setfpscap)
        if cap then pcall(cap, v) else notify("FPS cap", "This executor has no setfpscap.") end
    end })


    if type(setfpscap or (getgenv and getgenv().setfpscap))~="function" then tools:CreateParagraph({Title="FPS limit unavailable",Content="This device does not expose an FPS limit control."}) end
    UI.Performance = tools:CreateToggle({Name="Black Screen / Performance Mode",CurrentValue=false,Callback=function(v)
        Window:SetPerformance(v)
    end})
    tools:CreateButton({Name="Restore normal camera",Callback=function()
        if UI.restoreRayfieldZoom then UI.restoreRayfieldZoom() end
        local camera=Workspace.CurrentCamera
        local humanoid=LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
        if camera and humanoid then camera.CameraType=Enum.CameraType.Custom; camera.CameraSubject=humanoid end
    end})
    local configs=newTab("Configs")
    configs:CreateSection("Settings storage")
    configs:CreateParagraph({Title="How to use configurations",Content="Choose a name and Save named config to store your settings locally. Select a saved profile to load or delete it. Review settings after loading; webhook URLs are never stored in profiles."})
configs:CreateToggle({ Name = "Save my settings for this account (restored at every start)", CurrentValue = true,
    Flag = "SaveSettings", Callback = function(v) C.SaveSettings = v end })

    configs:CreateSection("Safe local presets")
    configs:CreateButton({Name="Everything off",Callback=function()
        UI.paused=true
        for _,k in ipairs({"BabyFarm","PetFarm","HatchEggs","AutoBuyEggs","ShopAuto","AutoBuyFood","PrefBuy","AutoPen","PenClaim","PenEggs","Potion","BucksPotion","AgingPotion","Neon","Mega","ReleaseAuto","PayAuto","AutoRejoin","AutoReconnect"}) do
            if UI.flags[k] then UI.flags[k]:Set(false) end
        end
        if UI.Pause then UI.Pause:Set(true) end
        notify("Preset","Automatic farm switches turned off. Review settings before resuming.")
    end})
    UI.ProfileInput=configs:CreateInput({Name="Config name",CurrentValue="",PlaceholderText="My settings",Callback=function(v) UI.profileName=v end})
    UI.ProfileList=configs:CreateDropdown({Name="Saved configs",Options={},CurrentOption={},Callback=function(v) if v[1] then UI.ProfileInput:Set(v[1]) end end})
    configs:CreateButton({Name="Refresh saved configs",Callback=function() UI.refreshProfiles(true) end})
    configs:CreateButton({Name="Save named config",Callback=function() UI.profile("save") end})
    configs:CreateButton({Name="Load named config",Callback=function() UI.profile("load") end})
    configs:CreateButton({Name="Delete named config (press twice)",Callback=function() UI.profile("delete") end})
    configs:CreateParagraph({Title="Local configs",Content="Saved only on this device. Automatic transfers and recycling are never activated by loading a config."})
    local support=newTab("Support")
    support:CreateSection("Getting help")
    support:CreateParagraph({Title="Pawify support",Content="For a UI problem, note the category, control, expected behavior and what actually happened. Include your device type and a screenshot if useful. For community information, see Discord."})
    support:CreateParagraph({Title="Before sharing a report",Content="Review copied reports for private information before sending them. Never share a Discord webhook URL, account password or authentication token."})
    support:CreateSection("Local diagnostics")
    UI.PLog=support:CreateParagraph({Title="Recent activity log",Content="—"})
    support:CreateButton({Name="Copy Problem Report",Callback=function()
        local result={"Pawify Pet Farm — local report", "Status: "..tostring(S.status), "Pet tasks: "..tostring(S.petDone), "Baby tasks: "..tostring(S.babyDone)}
        for i=math.min(120,#S.log),1,-1 do result[#result+1]=S.log[i] end
        for _,v in ipairs(UI.recent) do result[#result+1]=v end
        local report=table.concat(result,"\n")
        local copy=setclipboard or toclipboard
        if type(copy)=="function" and pcall(copy,report) then notify("Problem report","Copied locally. Review before sharing.")
        else UI.Report:Set({Title="Problem report",Content=report}) end
    end})
    UI.Report=support:CreateParagraph({Title="Problem report",Content="Copy or view recent local errors here."})
    support:CreateParagraph({Title="Privacy and safety",Content="No developer telemetry, remote settings, or external UI loader. Optional Discord notifications go only to the webhook you enter. Settings are saved locally. Transfers, recycling, purchases and potion use can change real inventory; review before enabling."})
    do
        local discord=newTab("Discord")
        local W={url="",enabled=false,live=false,liveEpoch=0,liveBase=nil,interval=30,includeName=false,alerts=false,busy=false,lastSend=-math.huge,errorCount=0,reportedErrors=0,nextSummary=math.huge,nextAlert=0}
        UI.Webhook=W
        discord:CreateSection("Pawify community")
        discord:CreateParagraph({Title="Official Discord contact",Content="ItsWhiteSpray on discord"})
        discord:CreateParagraph({Title="Official Pawify Discord server",Content="Join the community for support, announcements and updates.\nhttps://discord.gg/CCYMxjxBXt"})
        discord:CreateButton({Name="Join Discord - Copy Invite",Callback=function()
            local invite="https://discord.gg/CCYMxjxBXt"
            local copy=setclipboard or toclipboard
            if type(copy)=="function" and pcall(copy,invite) then
                notify("Discord","Invite copied. Paste it into Safari or your browser to join.")
            else notify("Discord","Open this invite in your browser: "..invite) end
        end})
        discord:CreateSection("Your Discord notifications")
        discord:CreateParagraph({Title="How to set up a webhook",Content="1. In Discord, open a server and channel you manage.\n2. Open channel settings > Integrations > Webhooks (you may need Manage Webhooks permission).\n3. Create a webhook and copy its URL.\n4. Paste it below, press Send test message, then enable your preferred notifications.\nA server invite is not a webhook URL."})
        discord:CreateParagraph({Title="Privacy",Content="Optional. Sends session totals and opt-in live reward/activity updates only to your own Discord webhook. Your URL is kept in memory for this run, not saved in settings or configs. Keep the URL private. No developer destination, raw logs, inventory lists or account IDs are sent."})
        W.status=discord:CreateParagraph({Title="Webhook status",Content="Off — enter your own webhook URL."})
        W.connection=discord:CreateParagraph({Title="Connection",Content="Not tested — enter your webhook and send a test."})
        function W:show(message)
            ui(function() if alive() then
                self.status:Set({Title="Webhook status",Content=message})
                local state
                if message:find("Delivered",1,true)==1 then state="Connected — last delivery confirmed."
                elseif message:find("Sending",1,true)==1 then state="Sending — waiting for Discord."
                elseif message:find("URL accepted",1,true)==1 then state="Not tested — send a test message."
                elseif message:find("cleared",1,true) or message:find("No valid URL",1,true) then state="Not connected."
                elseif message:find("Delivery failed",1,true) or message:find("Discord returned",1,true) or message:find("rate limited",1,true) or message:find("unavailable",1,true) then state="Delivery problem — see status below." end
                if state then self.connection:Set({Title="Connection",Content=state}) end
            end end)
        end
        function W:valid(url)
            if type(url)~="string" or #url>300 then return false end
            local id,token=url:match("^https://discord%.com/api/webhooks/(%d+)/([%w_%-]+)$")
            return id~=nil and #id>=15 and #id<=22 and #token>=20
        end
        W.input=discord:CreateInput({Name="Discord webhook URL (not saved)",CurrentValue="",PlaceholderText="https://discord.com/api/webhooks/...",RemoveTextAfterFocusLost=true,Callback=function(v)
            v=tostring(v or ""):match("^%s*(.-)%s*$") or ""
            W.url=""
            if W.toggle then W.toggle:Set(false) end
            if W.liveToggle then W.liveToggle:Set(false) end
            if W.alertToggle then W.alertToggle:Set(false) end
            if W:valid(v) then
                W.url=v
                W:show("URL accepted for this session. Send a test, then enable notifications.")
            else W:show("No valid URL set. Enter your own https://discord.com/api/webhooks/... URL.") end
        end})
        W.toggle=discord:CreateToggle({Name="Enable periodic Discord summaries",CurrentValue=false,Callback=function(v)
            W.enabled=v and W:valid(W.url)
            if v and not W.enabled then
                W.toggle:Set(false)
                W:show("Enter a valid Discord webhook URL first.")
                return
            end
            W.nextSummary=W.enabled and (os.clock()+W.interval*60) or math.huge
            W:show(W.enabled and ("Enabled — every "..W.interval.." minutes.") or "Automatic notifications off.")
        end})
        discord:CreateDropdown({Name="Summary interval",Options={"15 minutes","30 minutes","60 minutes"},CurrentOption={"30 minutes"},Callback=function(v)
            W.interval=tonumber(tostring(v[1] or "30"):match("%d+")) or 30
            if W.enabled then W.nextSummary=os.clock()+W.interval*60 end
        end})
        discord:CreateToggle({Name="Include Roblox username (optional)",CurrentValue=false,Callback=function(v) W.includeName=v end})
        W.alertToggle=discord:CreateToggle({Name="Independent error alerts (count only, at most every 5 min)",CurrentValue=false,Callback=function(v)
            W.alerts=v and W:valid(W.url); W.reportedErrors=W.errorCount; W.nextAlert=os.clock()+300
            if v and not W.alerts then W.alertToggle:Set(false); W:show("Enter a valid Discord webhook URL first.") end
        end})
        W.filters={tasks=true,bucks=true,potions=true,growth=true}
        discord:CreateSection("Live notification options")
        discord:CreateParagraph({Title="Choose what to receive",Content="Live notifications report newly observed activity. Category switches control which live changes are included. Periodic summaries and independent error alerts are separate. Messages can be batched to avoid spam."})
        W.delivery={}
        W.deliveryInfo=discord:CreateParagraph({Title="Delivery history",Content="No deliveries yet."})
        function W:recordDelivery(kind,result)
            table.insert(self.delivery,1,os.date("%H:%M:%S").." · "..kind.." · "..result)
            if #self.delivery>8 then table.remove(self.delivery) end
            ui(function() self.deliveryInfo:Set({Title="Delivery history",Content=table.concat(self.delivery,"\n")}) end)
        end
        for _,entry in ipairs({{"tasks","Task completions"},{"bucks","Bucks changes"},{"potions","Potion changes"},{"growth","Pet growth, hatches and fusions"}}) do
            local key,label=entry[1],entry[2]
            discord:CreateToggle({Name="Live: "..label,CurrentValue=true,Callback=function(v) W.filters[key]=v; W.liveEpoch+=1; W.liveBase=W:activitySnapshot() end})
        end
        discord:CreateToggle({Name="Include equipped pet names (optional)",CurrentValue=false,Callback=function(v) W.includePets=v end})
        local function number(v) return tostring(math.max(0,math.floor(tonumber(v) or 0))) end
        local activityFields={
            {"petDone","Pet tasks completed"}, {"babyDone","Baby tasks completed"},
            {"gain","Bucks gained"}, {"spent","Bucks spent"}, {"potGain","Age-Up Potions gained"},
            {"potions","Potions used"}, {"ageUps","Age-ups"}, {"grown","Pets reached Full Grown"},
            {"hatched","Eggs hatched"}, {"neons","Neons made"}, {"megas","Megas made"}
        }
        function W:activitySnapshot()
            local snap=self.snapshot
            if not snap then return nil end
            return {petDone=S.petDone,babyDone=S.babyDone,gain=snap.gain,spent=snap.spent,
                potGain=snap.potGain,potions=S.potions,ageUps=S.ageUps,grown=S.grown,
                hatched=S.hatched,neons=S.neons,megas=S.megas,bucks=snap.bucks,pots=snap.pots}
        end
        function W:activityDelta(sample)
            if not self.liveBase or not sample then return nil end
            local delta={}
            for _,entry in ipairs(activityFields) do
                local k=entry[1]
                local n=math.floor((tonumber(sample[k]) or 0)-(tonumber(self.liveBase[k]) or 0))
                local group=(k=="petDone" or k=="babyDone") and "tasks" or (k=="gain" or k=="spent") and "bucks" or (k=="potGain" or k=="potions") and "potions" or "growth"
                if n>0 and self.filters[group] then delta[k]=n end
            end
            return next(delta) and delta or nil
        end
        discord:CreateSection("Send notifications")
        W.liveToggle=discord:CreateToggle({Name="Live task and reward notifications",CurrentValue=false,Callback=function(v)
            W.liveEpoch+=1
            W.live=v and W:valid(W.url)
            W.liveBase=W.live and W:activitySnapshot() or nil
            if v and not W.live then
                W.liveToggle:Set(false)
                W:show("Enter a valid Discord webhook URL first.")
                return
            end
            W:show(W.live and "Live activity enabled (batched, at least 10 seconds between sends)." or "Live activity off.")
        end})
        discord:CreateParagraph({Title="Live activity",Content="Sends new task completions, Bucks gained/spent, potions gained/used, age-ups, Full Grown pets, hatches and Neon/Mega creation. Changes within the send interval are combined. Balance changes are observed totals, not attributed to a specific task. No historical activity is sent when enabled."})
        function W:canAuto(kind)
            if kind=="activity" then return self.live end
            if kind=="alert" then return self.alerts end
            return self.enabled
        end
        function W:send(kind,automatic,sample,delta)
            if not alive() then return false end
            if automatic and not self:canAuto(kind) then return false end
            if not self:valid(self.url) then self:show("Enter a valid webhook URL first."); return false end
            if self.busy or os.clock()-self.lastSend<10 then
                if not automatic then self:show("Please allow 10 seconds between sends (or wait for the pending request).") end
                return false
            end
            local req=(type(request)=="function" and request) or (type(http_request)=="function" and http_request)
                or (type(syn)=="table" and syn.request) or (type(http)=="table" and http.request)
            if type(req)~="function" then self:show("HTTP requests are unavailable on this executor."); return false end
            local title,fields="Pawify Pet Farm",{}
            local function field(name,value) fields[#fields+1]={name=name,value=tostring(value),inline=true} end
            if kind=="test" then
                title="Pawify Pet Farm — test notification"
                field("Connection","Your webhook received this test.")
            elseif kind=="alert" then
                title="Pawify Pet Farm — error alert"
                field("New client errors",number(self.errorCount-self.reportedErrors))
                field("Details","Open Support > Copy Problem Report locally for details.")
            elseif kind=="activity" then
                if not sample or not delta then return false end
                title="Pawify Pet Farm — live activity"
                for _,entry in ipairs(activityFields) do
                    local k,label=entry[1],entry[2]
                    if delta[k] then
                        local prefix=(k=="gain" or k=="spent") and "$" or ""
                        field(label,(k=="spent" and "-" or "+")..prefix..number(delta[k]))
                    end
                end
                if self.filters.bucks then field("Current Bucks balance","$"..number(sample.bucks)) end
                if self.filters.potions then field("Age-Up Potions owned",number(sample.pots)) end
            else
                title="Pawify Pet Farm — session summary"
                local up=math.max(0,math.floor(os.clock()-S.start))
                field("Runtime",string.format("%dh %02dm %02ds",math.floor(up/3600),math.floor(up/60)%60,up%60))
                field("Farm",UI.paused and "Paused" or ((C.PetFarm or C.BabyFarm) and "Enabled" or "Off"))
                field("Pet tasks",number(S.petDone)); field("Baby tasks",number(S.babyDone))
                if self.snapshot then
                    field("Bucks balance",number(self.snapshot.bucks)); field("Bucks gained",number(self.snapshot.gain))
                    field("Age-Up Potions",number(self.snapshot.pots)); field("Potions gained",number(self.snapshot.potGain))
                end
                field("Age-ups",number(S.ageUps)); field("Full Grown",number(S.grown))
                field("Eggs hatched",number(S.hatched)); field("Neons / Megas",number(S.neons).." / "..number(S.megas))
                field("Client errors this session",number(self.errorCount))
            end
            if self.includeName and kind~="test" then field("Roblox username",LP.Name) end
            if self.includePets and (kind=="summary" or kind=="activity") and self.petNames then field("Equipped pets",self.petNames:sub(1,900)) end
            local hs=game:GetService("HttpService")
            local ok,body=pcall(hs.JSONEncode,hs,{username="Pawify Pet Farm",allowed_mentions={parse={}},embeds={{title=title,color=10840794,fields=fields}}})
            if not ok then self:show("Could not encode notification."); return false end
            local destination=self.url
            local errorSample=self.errorCount
            local liveEpoch=self.liveEpoch
            self.busy=true; self.lastSend=os.clock()
            self:show("Sending "..kind.."…")
            task.spawn(function()
                if not alive() or self.url~=destination or (automatic and not self:canAuto(kind)) or (kind=="activity" and self.liveEpoch~=liveEpoch) then self.busy=false; return end
                local success,response=pcall(req,{Url=destination,Method="POST",Headers={["Content-Type"]="application/json"},Body=body})
                self.busy=false
                if not alive() or self.url~=destination then return end
                local code=success and type(response)=="table" and tonumber(response.StatusCode or response.Status) or nil
                self:recordDelivery(kind,code and ("HTTP "..code) or "Failed")
                if code and code>=200 and code<300 then
                    if kind=="alert" then self.reportedErrors=math.max(self.reportedErrors,errorSample) end
                    if kind=="activity" and self.live and self.liveEpoch==liveEpoch then self.liveBase=sample end
                    self:show("Delivered "..kind.." at "..os.date("%H:%M:%S"))
                elseif code==429 then
                    self.lastSend=os.clock()+60
                    self:show("Discord rate limited the request. Wait at least a minute.")
                else self:show(code and ("Discord returned HTTP "..tostring(code)..". Check your webhook.") or "Delivery failed. Check executor HTTP support and your connection.") end
            end)
            return true
        end
        discord:CreateButton({Name="Send test message",Callback=function() W:send("test",false) end})
        discord:CreateButton({Name="Send summary now",Callback=function() W:send("summary",false) end})
        discord:CreateButton({Name="Clear webhook and disable notifications",Callback=function()
            W.url=""; W.toggle:Set(false); W.liveToggle:Set(false); W.alertToggle:Set(false); W:show("Webhook cleared. Automatic notifications off.")
        end})
        discord:CreateParagraph({Title="Included in summaries",Content="Runtime, farm enabled/paused status, completed pet and baby tasks, Bucks balance and gains, Age-Up Potion totals and gains, age-ups, grown pets, hatched eggs, Neon/Mega counts and client error count. Username only if enabled. No automatic messages until you enable them."})
        function W:tick()
            if not (self.enabled or self.live or self.alerts) or self.busy then return end
            local now=os.clock()
            local sample=self.live and self:activitySnapshot() or nil
            if self.live and not self.liveBase and sample then self.liveBase=sample end
            if now-self.lastSend<10 then return end
            if self.enabled and now>=self.nextSummary then
                if self:send("summary",true) then self.nextSummary=now+self.interval*60 end
            elseif self.alerts and now>=self.nextAlert and self.errorCount>self.reportedErrors then
                if self:send("alert",true) then self.nextAlert=now+300 end
            elseif self.live then
                local delta=self:activityDelta(sample)
                if delta then self:send("activity",true,sample,delta) end
            end
        end
    end
    local rewards=newTab("Rewards")
    rewards:CreateSection("Reward trackers")
    rewards:CreateParagraph({Title="How this page works",Content="This page shows quests, gifts, bait and lure information when game data is available. These are status displays, not automatic claim buttons."})
    UI.RewardQuests=rewards:CreateParagraph({Title="Daily quest progress",Content="Waiting for game data…"})
    UI.RewardLure=rewards:CreateParagraph({Title="Box Lure status",Content="Waiting for game data…"})
    UI.RewardGifts=rewards:CreateParagraph({Title="Gift inventory",Content="Waiting for game data…"})
    UI.RewardBaits=rewards:CreateParagraph({Title="Bait inventory",Content="Waiting for game data…"})
    UI.RewardSummary=rewards:CreateParagraph({Title="Reward overview",Content="Waiting for game data…"})
    rewards:CreateParagraph({Title="Reward information",Content="View available rewards here. Claim rewards in Adopt Me; these trackers do not claim or consume items."})
    Window:FinishV14()
end

------------------------------------------------------------------------------------------------
-- GAME LAYER — filled by boot() on a worker thread
------------------------------------------------------------------------------------------------

local G = { ready = false }

-- A game call that may load game modules the first time (UIManager's app refresh, a trip's
-- interior cleanup) runs on its own thread at the game's identity, 2. From the executor's
-- identity 8 the game's Fsys refuses them: "Cannot require a non-RobloxScript module from a
-- RobloxScript" spam at launch and on trips (reported 2026-10-10), and threads or connections
-- the call starts keep that identity. Same answer as pcall(fn, ...); 10 s at most.
function G.asGame(fn, ...)
    local args = table.pack(...)
    local res
    task.spawn(function()
        pcall(function() (setthreadidentity or set_thread_identity or setidentity)(2) end)
        res = table.pack(pcall(fn, table.unpack(args, 1, args.n)))
    end)
    local t0 = os.clock()
    while not res and os.clock() - t0 < 10 do task.wait() end
    if not res then return false, "timeout" end
    return table.unpack(res, 1, res.n)
end

local function loadGame()
    local load = require(RS:WaitForChild("Fsys")).load
    G.load = load
    G.CD     = load("ClientData")
    G.IM     = load("InteriorsM")
    G.FMT    = load("FurnitureModelTracker")
    G.EP     = load("EquippedPets")
    G.IDB    = load("InventoryDB")
    G.FDB    = load("FurnitureDB")
    G.Pots   = load("PetPotionEffectsDB")
    G.Lock   = load("BackpackLockTracker")
    G.UIM    = load("UIManager")
    local okW, CWC = pcall(load, "CharWrapperClient")
    G.CWC = okW and CWC or nil
    local okE, E = pcall(load, "AdoptMeEnums/PetEntities/PetObjectCreatorType")
    G.FOOD = (okE and E and E.PetFood) or "__Enum_PetObjectCreatorType_2"
    G.TOY  = (okE and E and E.DroppableToy) or "__Enum_PetObjectCreatorType_1"
    G.AFH  = require(RS.new.modules.Ailments.Helpers.AilmentsFurnitureHelper)
    G.ADB  = require(RS.new.modules.Ailments.AilmentsDB)
    G.AC   = require(RS.new.modules.Ailments.AilmentsClient)
    local okR, prc = pcall(function() return require(RS.new.modules.PetRecycler.PetRecyclerCalculator) end)
    G.PRC = okR and prc or nil
    local okL, tlh = pcall(load, "TradeLicenseHelper")
    G.TLH = okL and tlh or nil

    G.HouseClient = load("HouseClient")
    G.TS = game:GetService("TweenService")
    G.PFS = game:GetService("PathfindingService")
    G.FP   = load("FurniturePlacer")
    G.DL   = load("DownloadClient")

    local okP, PIH = pcall(require, RS.new.modules.Ailments.Helpers.PreferenceItemHelper)
    G.PIH  = okP and PIH or nil
    local okM, RMH = pcall(load, "ResourceMultiplierHelper")
    G.RMH  = okM and RMH or nil
    local okH, hot = require(RS.new.modules.HotspotsByInterior).get_client():await()
    G.Hot = (okH and type(hot) == "table") and hot or { ailments = {}, items = {} }
    G.API = RS:WaitForChild("API")
    G.ready = true
end

local function remote(name)
    local r = G.API and G.API:FindFirstChild(name)
    if not r then log("missing remote " .. name) end
    return r
end
local function fire(name, ...)
    local r = remote(name)
    if not r then return false end
    return pcall(r.FireServer, r, ...)
end
local function invoke(name, ...)
    local r = remote(name)
    if not r then return false end
    if name == "ShopAPI/BuyItem" then
        local category, kind, opts = ...
        local item = G.IDB and G.IDB[category] and G.IDB[category][kind]
        local cost = item and tonumber(item.cost)
        local count = type(opts)=="table" and tonumber(opts.buy_count) or 1
        if UI.budget > 0 and (not item or not cost or cost < 0 or not count or count < 1) then
            log("Purchase budget: unknown price — blocked")
            return false,"unknown price"
        end
        if item and cost and cost >= 0 and not item.currency_id and count and count >= 1 then
            local amount = cost * count
            if UI.budget > 0 and UI.reservedBucks + amount > UI.budget then
                log("Purchase budget reached — blocked "..tostring(kind))
                return false,"budget reached"
            end
            UI.reservedBucks += amount
        end
    end
    return pcall(r.InvokeServer, r, ...)
end

local function me()
    if not G.CD then return nil end
    local ok, all = pcall(G.CD.get_data)
    return ok and type(all) == "table" and all[LP.Name] or nil
end
local function team()
    if not G.CD then return "?" end
    local ok, t = pcall(G.CD.get, "team")
    return ok and tostring(t) or "?"
end
local function location()
    if not G.IM then return "?" end
    local ok, l = pcall(G.IM.get_current_location)
    return ok and type(l) == "table" and l.destination_id or "?"
end
local function houseOwner()
    if not G.HouseClient then return nil end
    local ok, o = pcall(G.HouseClient.get_current_house_owner)
    return ok and o or nil
end
-- nil currency = bucks ("money"); tickets and the like are their own ClientData key
local function balance(currency)
    local d = me()
    return d and tonumber(d[currency or "money"]) or 0
end
local function bucks() return balance(nil) end
local function char()
    local c = LP.Character
    return c, c and c:FindFirstChild("HumanoidRootPart"), c and c:FindFirstChildOfClass("Humanoid")
end
local function unseat()
    local _, _, hum = char()
    if hum and hum.Sit then hum.Sit = false hum.Jump = true end
end
local function isLocked(item)
    local ok, r = pcall(G.Lock.is_locked, item)
    return ok and r == true
end

------------------------------------------------------------------------------------------------
-- PETS
------------------------------------------------------------------------------------------------

local function petInfo(e)
    local pr = e.properties or {}
    local db = G.IDB.pets[e.id]
    return {
        unique = e.unique, id = e.id, item = e,
        name = (db and db.name) or e.id,
        age = tonumber(pr.age) or 1,
        xp = tonumber(pr.xp) or 0,
        neon = pr.neon == true, mega = pr.mega_neon == true,
        fly = pr.flyable == true, ride = pr.rideable == true,
        rarity = RARITY_RANK[db and db.rarity or ""] or 0,
        egg = (db and db.is_egg) == true,     -- NOT id:find("egg"): basic_egg_2022_ant is a pet
        hatchAt = db and tonumber(db.xp_to_hatch) or nil,
        temp = (db and db.temporary) == true,              -- the tutorial Practice Dog: no age bar
        noPotion = (db and db.cannot_feed_potions) == true,
    }
end

local function allPets()
    local d, out = me(), {}
    if not d then return out end
    for _, e in pairs(d.inventory.pets or {}) do out[#out + 1] = petInfo(e) end
    return out
end

local function petByUnique(u)
    if not u then return nil end
    local d = me()
    local e = d and d.inventory.pets and d.inventory.pets[u]
    if e then return petInfo(e) end
    for _, x in pairs(d and d.inventory.pets or {}) do
        if x.unique == u then return petInfo(x) end
    end
    return nil
end

function UI.markPath() return "PawifyPetFarm/petmarks_"..tostring(LP.UserId)..".json" end
function UI.loadMarks()
    if type(isfile)~="function" or type(readfile)~="function" then UI.markStorage="Memory only"; UI.petMarksReady=true; return end
    local ok=pcall(function()
        if isfile(UI.markPath()) then
            local data=game:GetService("HttpService"):JSONDecode(readfile(UI.markPath()))
            assert(type(data)=="table" and type(data.favorites)=="table" and type(data.protectedPets)=="table")
            for _,key in ipairs({"favorites","protectedPets"}) do
                for id,v in pairs(data[key]) do if type(id)=="string" and v==true then UI[key][id]=true end end
            end
        end
    end)
    UI.petMarksReady=ok
    UI.markStorage=ok and "Local storage" or "Could not read protection file; recycling and pet transfer blocked"
end
function UI.saveMarks()
    local ok=pcall(function()
        assert(type(writefile)=="function" and type(isfolder)=="function" and type(makefolder)=="function")
        if not isfolder("PawifyPetFarm") then makefolder("PawifyPetFarm") end
        writefile(UI.markPath(),game:GetService("HttpService"):JSONEncode({favorites=UI.favorites,protectedPets=UI.protectedPets}))
    end)
    UI.markStorage=ok and "Saved locally" or "Memory only — changes may not survive restart"
end
function UI.markPet(key)
    if not UI.petMarksReady then notify("Pet marks","Protection file unavailable; no changes made."); return end
    local id=UI.markMap and UI.markMap[UI.markChoice]
    local p=id and petByUnique(id)
    if not p then notify("Pet marks","Select an owned pet first."); return end
    UI[key][id]=not UI[key][id] or nil
    UI.saveMarks(); UI.markSignature=nil
    notify("Pet marks",p.name..(UI[key][id] and " marked" or " unmarked"))
    refreshLists("")
end
function UI.renderMarks()
    local labels,map,rarities={}, {}, {}
    local total,regular,neon,mega,eggs,full,fav,protected=0,0,0,0,0,0,0,0
    local search=tostring(UI.markSearch or ""):lower()
    for _,p in ipairs(allPets()) do
        total+=1; if p.egg then eggs+=1 elseif p.mega then mega+=1 elseif p.neon then neon+=1 else regular+=1 end
        if not p.egg and p.age>=6 then full+=1 end
        local db=G.IDB.pets[p.id]; local rarity=tostring(db and db.rarity or "unknown")
        rarities[rarity]=(rarities[rarity] or 0)+1
        if UI.favorites[p.unique] then fav+=1 end
        if UI.protectedPets[p.unique] then protected+=1 end
        if not p.egg and (search=="" or p.name:lower():find(search,1,true)) then
            local label=p.name.." · "..(p.mega and "Mega" or p.neon and "Neon" or "Regular").." ["..tostring(p.unique).."]"
            labels[#labels+1]=label; map[label]=p.unique
        end
    end
    table.sort(labels,function(a,b) local af,bf=UI.favorites[map[a]]==true,UI.favorites[map[b]]==true; if af~=bf then return af end; return a<b end)
    local signature=table.concat(labels,"\0"); local selected=UI.markChoice and map[UI.markChoice]
    local info=string.format("Favorites: %d | Protected: %d\n%s",fav,protected,UI.markStorage or "Loading")
    if selected then info..="\nSelected: "..(UI.favorites[selected] and "Favorite" or "Not favorite").." / "..(UI.protectedPets[selected] and "Protected" or "Not protected") end
    local rarityLines={}; for k,n in pairs(rarities) do rarityLines[#rarityLines+1]=k..": "..n end; table.sort(rarityLines)
    ui(function()
        UI.markMap=map
        if UI.markSignature~=signature then UI.markSignature=signature; UI.MarkPick:Refresh(labels,true) end
        UI.MarkInfo:Set({Title="Pet marks",Content=info})
        UI.InventoryOverview:Set({Title="Inventory overview",Content=string.format("Total: %d | Eggs: %d\nRegular: %d | Neon: %d | Mega: %d\nFull Grown: %d\n%s",total,eggs,regular,neon,mega,full,table.concat(rarityLines," · "))})
    end)
end
local function equippedPets()
    local d, out = me(), {}
    for _, v in pairs(d and d.equip_manager and d.equip_manager.pets or {}) do
        out[#out + 1] = type(v) == "table" and v.unique or v
    end
    return out
end

local function wrapperOf(u)
    local ok, w = pcall(G.EP.get_wrapper_from_unique, u)
    return ok and w and w.char and w or nil
end

-- How many pets the game lets you have out at once (ClientData equipped_pets_allowed).
local function maxPets()
    local ok, n = pcall(G.EP.get_max_equip_count)
    return ok and tonumber(n) or 1
end

-- Makes exactly `list` the pets you have out. The 2nd one uses the backpack's own
-- "equip as second pet" option; extras are put away first.
local function setEquipped(list)
    local want = {}
    for _, u in ipairs(list) do want[u] = true end
    local eq = equippedPets()
    local same = #eq == #list
    for _, u in ipairs(eq) do if not want[u] then same = false end end
    if same then
        local out = true
        for _, u in ipairs(list) do if not wrapperOf(u) then out = false end end
        if out then return true end
    end
    for _, u in ipairs(eq) do
        if not want[u] then invoke("ToolAPI/Unequip", u) task.wait(0.3) end
    end
    local _, hrp = char()
    for i, u in ipairs(list) do
        if not table.find(equippedPets(), u) then
            invoke("ToolAPI/Equip", u, {
                spawn_cframe = hrp and hrp.CFrame * CFrame.new(i * 3 - 4.5, 0, -4) or nil,
                equip_as_last = i > 1,
            })
            task.wait(0.4)
        end
    end
    for _ = 1, 15 do
        local out = true
        for _, u in ipairs(list) do if not wrapperOf(u) then out = false end end
        if out then return true end
        task.wait(0.2)
    end
    return wrapperOf(list[1]) ~= nil
end

------------------------------------------------------------------------------------------------
-- KIND LISTS + PET LIST — the dropdowns share one index each
------------------------------------------------------------------------------------------------

Kinds = { labelToId = {}, all = {}, ready = false }

function Kinds:build()
    local agg = {}
    for _, p in ipairs(allPets()) do
        if not p.egg then
            local a = agg[p.id]
            if not a then
                a = { id = p.id, name = p.name, n = 0 }
                agg[p.id] = a
            end
            a.n += 1
        end
    end
    local rows, seen = {}, {}
    for _, a in pairs(agg) do rows[#rows + 1] = a end
    table.sort(rows, function(x, y) if x.n ~= y.n then return x.n > y.n end return x.name < y.name end)
    local map = {}
    for _, a in ipairs(rows) do
        local label = a.name
        if seen[label] then label = a.name .. " (" .. a.id .. ")" end
        seen[label] = true
        a.label = label
        map[label] = a.id
    end
    self.all, self.labelToId, self.ready = rows, map, true
end

function Kinds:idOf(label)
    if not label or label == "Any" then return nil end
    return self.labelToId[label]
end

function Kinds:refresh(filter)
    local f = tostring(filter or ""):lower()
    local opts = {}
    for _, a in ipairs(self.all) do
        if f == "" or a.label:lower():find(f, 1, true) or a.id:lower():find(f, 1, true) then
            opts[#opts + 1] = a.label
            if #opts >= 150 then break end
        end
    end
    local withAny = { "Any" }
    for _, o in ipairs(opts) do withAny[#withAny + 1] = o end
    ui(function()
        UI.DPetKind:Refresh(withAny)
        UI.DNeonKinds:Refresh(opts)
        if UI.DPotionKinds then UI.DPotionKinds:Refresh(opts) end
        if UI.DFarmKinds then UI.DFarmKinds:Refresh(opts) end
        if UI.DPenPriority then UI.DPenPriority:Refresh(opts) end
        if UI.DPenExclude then UI.DPenExclude:Refresh(opts) end
        UI.DPriority:Refresh(opts)
        UI.DReleaseKinds:Refresh(opts)
        UI.DTradeKind:Refresh(opts)

    end)
end

-- Individual pets for the Pet 1 / Pet 2 pickers: not Full Grown first, rarest first.
PetList = { labelToUnique = {}, ready = false }

local function versionPrefix(p) return p.mega and "Mega " or (p.neon and "Neon " or "") end

function PetList:refresh(filter)
    local f = tostring(filter or ""):lower()
    local rows = {}
    local rarity=UI.rayPetRarity or "All"; local age=UI.rayPetAge or "All"; local version=UI.rayPetVersion or "All"
    local rarityNames={Common=1,Uncommon=2,Rare=3,["Ultra-Rare"]=4,Legendary=5}
    for _, p in ipairs(allPets()) do
        local rarityOK=rarity=="All" or p.rarity==rarityNames[rarity]
        local ageOK=age=="All" or (age=="Growing" and p.age<6) or (age=="Full Grown" and p.age>=6)
        local versionOK=version=="All" or (version=="Regular" and not p.neon and not p.mega) or (version=="Neon" and p.neon and not p.mega) or (version=="Mega" and p.mega) or (version=="Favorites" and UI.favorites[p.unique]) or (version=="Protected" and UI.protectedPets[p.unique])
        if not p.egg and rarityOK and ageOK and versionOK and (f == "" or p.name:lower():find(f, 1, true) or p.id:lower():find(f, 1, true)) then
            rows[#rows + 1] = p
        end
    end
    table.sort(rows, function(a, b)
        local af,bf=UI.favorites[a.unique]==true,UI.favorites[b.unique]==true
        if af~=bf then return af end
        local ga, gb = a.age >= 6, b.age >= 6
        if ga ~= gb then return gb end
        if a.rarity ~= b.rarity then return a.rarity > b.rarity end
        if a.name ~= b.name then return a.name < b.name end
        if a.age ~= b.age then return a.age > b.age end
        return a.unique < b.unique
    end)
    -- the [tag] is the end of the pet's unique: a saved pick still finds its pet after
    -- it ages up or you rejoin, even though the rest of the label changed
    local opts, map, images = { "Auto" }, {}, {}
    for _, p in ipairs(rows) do
        local label = ("%s%s · %s [%s]"):format(versionPrefix(p), p.name,
            AGE_NAME[p.age] or tostring(p.age), p.unique:sub(-5))
        map[label] = p.unique
        local db=G.IDB.pets[p.id]
        if db then
            local asset=db.image
            if type(asset)=="string" and (asset:match("^rbxassetid://%d+$") or asset:match("^rbxasset://")) then images[label]=asset end
        end
        opts[#opts + 1] = label
        if #opts > 150 then break end
    end
    -- keep the chosen pets findable even when a search hides them
    for _, key in ipairs({ "Pet1", "Pet2" }) do
        local cur = C[key]
        if cur ~= "Auto" and not map[cur] then
            local unique = self:uniqueOf(cur)
            local pet = unique and petByUnique(unique)
            if pet then
                map[cur] = unique
                opts[#opts + 1] = cur
                local db = G.IDB.pets[pet.id]
                if db and type(db.image)=="string" then images[cur]=db.image end
            end
        end
    end
    self.labelToUnique, self.ready = map, true
    ui(function()
        UI.DPet1:Refresh(opts,nil,images)
        UI.DPet2:Refresh(opts,nil,images)
        if UI.PetPickerStatus then UI.PetPickerStatus:Set({Title="Pet list",Content=#opts>1 and (tostring(#opts-1).." matching pets") or "No matching pets. Clear filters or check inventory."}) end
    end)
end

function PetList:uniqueOf(label)
    if not label or label == "Auto" then return nil end
    local u = self.labelToUnique[label]
    if u then return u end
    local tag = tostring(label):match("%[(%w+)%]$")
    if not tag then return nil end
    self.missing = self.missing or {}
    if os.clock() - (self.missing[label] or -1e9) < 30 then return nil end   -- gone: rescan later
    for _, p in ipairs(allPets()) do
        if p.unique:sub(-#tag) == tag then
            self.labelToUnique[label] = p.unique
            return p.unique
        end
    end
    self.missing[label] = os.clock()
    return nil
end

------------------------------------------------------------------------------------------------
-- TASK FLOOR — gray tiles over the whole main map; the farm lives up there
------------------------------------------------------------------------------------------------

local goFloor                     -- defined with the travel helpers below

Floor = { model = nil, tiles = {}, inner = nil, innerTop = nil, lastGood = nil, caught = 0,
          conn = nil, tick = 0, travelling = false }

local function grayTile(name, parent)
    local p = Instance.new("Part")
    p.Name = name
    p.Anchored, p.CanCollide, p.CanTouch, p.CastShadow = true, true, false, false
    p.Size = Vector3.new(FLOOR_TILE, 2, FLOOR_TILE)
    p.Material = Enum.Material.SmoothPlastic
    p.Color = FLOOR_GRAY
    p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
    p.Parent = parent
    return p
end

function Floor:feetY()
    local _, hrp, hum = char()
    if not (hrp and hum) then return nil end
    return hrp.Position.Y - hum.HipHeight - hrp.Size.Y / 2
end

function Floor:build()
    if self.model and self.model.Parent then return end
    local m = Instance.new("Model")
    m.Name = "PawifyFarmFloor"
    self.tiles = {}
    local half = (FLOOR_GRID - 1) / 2
    for i = 0, FLOOR_GRID - 1 do
        for j = 0, FLOOR_GRID - 1 do
            local t = grayTile("Map", m)
            t.CFrame = CFrame.new(MAP_CENTER.X + (i - half) * FLOOR_TILE, FLOOR_TOP - 1,
                MAP_CENTER.Z + (j - half) * FLOOR_TILE)            -- 2 thick: top = FLOOR_TOP
            self.tiles[#self.tiles + 1] = t
        end
    end
    self.inner = grayTile("Interior", m)
    self.inner.CFrame = CFrame.new(0, -4000, 0)                -- parked until you enter somewhere
    m.Parent = Workspace
    self.model = m
end

-- Standing on the task floor right now?
function Floor:onFloor()
    local _, hrp = char()
    if not (self.model and hrp) or location() ~= "MainMap" then return false end
    local y = hrp.Position.Y
    return y > FLOOR_TOP and y < FLOOR_TOP + 15
end

-- A safety tile under the interior you just entered (houses and shops sit far from the map).
function Floor:underInterior()
    if not self.inner then return end
    if location() == "MainMap" then
        self.inner.CFrame = CFrame.new(0, -4000, 0)
        self.innerTop = nil
        return
    end
    local _, hrp = char()
    if not hrp then return end
    local p = hrp.Position
    local best, bestD
    for _, root in ipairs({ Workspace:FindFirstChild("Interiors"), Workspace:FindFirstChild("HouseInteriors") }) do
        for _, m in ipairs(root and root:GetChildren() or {}) do
            if m:IsA("Model") then
                local ok, cf, size = pcall(m.GetBoundingBox, m)
                if ok and size.Magnitude > 1 then
                    local d = Vector3.new(cf.X - p.X, 0, cf.Z - p.Z).Magnitude
                    if not bestD or d < bestD then best, bestD = { cf = cf, size = size }, d end
                end
            end
        end
    end
    local feet = self:feetY() or p.Y
    local top, cx, cz
    if best and bestD < 1500 then
        top = math.min(best.cf.Y - best.size.Y / 2, feet) - 2
        cx, cz = best.cf.X, best.cf.Z
    else
        top, cx, cz = feet - 6, p.X, p.Z
    end
    self.inner.CFrame = CFrame.new(cx, top - 1, cz)
    self.innerTop = top
end

-- Called after every trip.
function Floor:arrived()
    self.lastGood = nil
    if self.model then self:underInterior() end
end

-- Every 0.25 s: remember where you last stood, and if you ever drop into the void
-- (off the map's edge, through a glitchy door), put you back there. No game calls here.
function Floor:step()
    if self.travelling or (G.IM and G.IM.entering) then return end
    local _, hrp, hum = char()
    if not (hrp and hum) or hum.Health <= 0 then return end
    if hum.FloorMaterial ~= Enum.Material.Air and not hrp.Anchored and not hum.Sit then
        self.lastGood = hrp.CFrame
    end
    local y = hrp.Position.Y
    if y < -40 or y < Workspace.FallenPartsDestroyHeight + 50 then
        hrp.AssemblyLinearVelocity = Vector3.zero
        hrp.CFrame = self.lastGood or CFrame.new(hrp.Position.X, FLOOR_TOP + 4, hrp.Position.Z)
        self.caught += 1
        log("fell into the void — put back")
    end
end

function Floor:apply()
    if C.TaskFloor then
        self:build()
        self:arrived()
        if not self.conn then
            self.conn = RunService.Heartbeat:Connect(function(dt)
                self.tick += dt
                if self.tick < 0.25 then return end
                self.tick = 0
                pcall(function() self:step() end)
            end)
        end
    else
        if self.conn then self.conn:Disconnect() self.conn = nil end
        if self.model then self.model:Destroy() self.model, self.inner, self.tiles = nil, nil, {} end
    end
end

function Floor:goManual()
    if not G.ready then notify("Task floor", "Still loading.") return end
    if not C.TaskFloor then notify("Task floor", "Turn \"Task floor over the map\" on first.") return end
    if Lock.held then notify("Task floor", "Waiting for the farm to finish its current step…") end
    Lock:run(function()
        notify("Task floor", goFloor() and "You're on the task floor." or "Couldn't get there — check the log.")
    end)
end

-- Anti-AFK (Settings, on by default) against Roblox's 20-minute idle kick. Adopt Me has no idle
-- check of its own (its "AFK Zone" is a separate server) and nothing in it watches VirtualUser
-- (grep 2026-10-11). Three layers, all on this client (asked 2026-10-11: "a better anti-afk"):
--   1. every handler on LocalPlayer.Idled switched off (getconnections) — and checked again
--      every 30 s, so one connected later (a respawn, Roblox's own kick timer) is caught too;
--   2. our own Idled handler clicks through VirtualUser, which resets the idle clock even where
--      the handlers can't be switched off;
--   3. a VirtualUser click every 8 min anyway: an executor without getconnections and a missed
--      Idled still never reach 20 min.
function Floor:antiAfk(on)
    self.afkOn = on
    local okV, VU = pcall(game.GetService, game, "VirtualUser")
    local function nudge()
        self.afkAt = os.clock()
        if okV and VU then pcall(function() VU:CaptureController() VU:ClickButton2(Vector2.new()) end) end
    end
    local function sweep()
        if typeof(getconnections) ~= "function" then return end
        for _, c in ipairs(getconnections(LP.Idled)) do
            local mine = false
            pcall(function() mine = self.idledFn ~= nil and c.Function == self.idledFn end)
            if not mine then pcall(function() if self.afkOn then c:Disable() else c:Enable() end end) end
        end
    end
    if not self.idledFn then
        self.idledFn = function() if self.afkOn and C.AntiAFK then nudge() end end
        track(LP.Idled:Connect(self.idledFn))
    end
    sweep()
    if on and not self.afkLoop then
        self.afkLoop, self.afkAt = true, os.clock()
        task.spawn(function()
            while alive() and self.afkOn do
                task.wait(30)
                if self.afkOn and C.AntiAFK then
                    sweep()
                    if os.clock() - (self.afkAt or 0) > 480 then nudge() end
                end
            end
            self.afkLoop = false
        end)
    end
end

------------------------------------------------------------------------------------------------
-- TRAVEL
------------------------------------------------------------------------------------------------

local travelFails, lastTrip = 0, 0

local function settle(timeout)
    local t0 = os.clock()
    while os.clock() - t0 < (timeout or 4) do
        local _, hrp, hum = char()
        if hrp and hum and not hrp.Anchored and hum.FloorMaterial ~= Enum.Material.Air then return true end
        task.wait(0.2)
    end
    return false
end

local function atDest(dest, owner)
    if location() ~= dest then return false end
    if dest ~= "housing" then return true end
    local o = houseOwner()
    return o == (owner or LP) or (o == nil and (owner or LP) == LP)
end

-- InteriorsM.enter takes a lock (a CriticalSection, upvalue of enter), sets `entering`,
-- and gives both back only at its very end ON THE CALLING THREAD. Cancel that thread
-- mid-trip and every later trip waits forever — seen live 2026-09-30 ("Travelling to
-- housing" for minutes, entering = true, 4 waiters queued). So a trip always runs on its
-- own thread, and a lock left stuck anyway (40 s+) is released the way enter would have.
local enteringSince = nil
local function unstickTravel()
    local getups = (debug and debug.getupvalues) or getupvalues      -- name differs per executor
    if not getups then return false end
    local okU, ups = pcall(getups, G.IM.enter)
    if not okU or type(ups) ~= "table" then return false end
    for _, v in pairs(ups) do
        if type(v) == "table" and type(rawget(v, "queue")) == "table" and rawget(v, "running") ~= nil then
            pcall(function() v:signal() end)                       -- the trip lock
        elseif type(v) == "table" and type(rawget(v, "disable_table")) == "table" then
            pcall(function() v:enable("entering_interior") end)    -- interactions it turned off
        end
    end
    G.IM.entering = false
    log("travel was stuck — released the game's trip lock")
    -- the lock coming back again and again = the client itself is broken
    local now = os.clock()
    S.unsticks = S.unsticks or {}
    table.insert(S.unsticks, now)
    while S.unsticks[1] and now - S.unsticks[1] > 300 do table.remove(S.unsticks, 1) end
    if #S.unsticks >= 3 and Crowd and Crowd.rejoin then Crowd:rejoin("the game's trip lock jammed 3 times") end
    return true
end

local function travelIdle(maxWait)
    local t = 0
    while G.IM.entering and t < maxWait do
        -- a trip seen again after a gap is a new trip: restart its clock (a stale start from an
        -- older timed-out wait used to "unstick" a perfectly normal trip and jam InteriorsM)
        if os.clock() - (Floor.enterSeen or 0) > 1 then enteringSince = os.clock() end
        Floor.enterSeen = os.clock()
        enteringSince = enteringSince or os.clock()
        if os.clock() - enteringSince > 40 then unstickTravel() enteringSince = nil break end
        t += task.wait(0.2)
    end
    if not G.IM.entering then enteringSince = nil end
end

-- InteriorsM's trip lock held 45 s straight — whoever started the trip (us, the game's invite,
-- a previous run) — is a jam. travelIdle only looked while it was waiting itself and restarted
-- its clock between two waits, so a jam left by an older trip was never freed (seen live
-- 2026-10-11 on ultra: lock running, 1 trip queued, "could not enter housing"). Every second
-- from the status loop.
function Floor.jamWatch()
    if G.IM and G.IM.entering then
        Floor.jamSince = Floor.jamSince or os.clock()
        if os.clock() - Floor.jamSince > 45 then
            Floor.jamSince = nil
            unstickTravel()
        end
    else
        Floor.jamSince = nil
    end
end

-- One trip at a time, >= 1 s apart, unseated first, the switch confirmed, one retry,
-- then a settle and the floor moved under the new place.
local function goTo(dest, owner, extra)

    if atDest(dest, owner) then return true end
    travelIdle(20)
    if atDest(dest, owner) then return true end    -- the trip we waited out went there
    local gap = 0.6 - (os.clock() - lastTrip)
    if gap > 0 then task.wait(gap) end
    local door, opts = "MainDoor", extra or {}
    if dest == "MainMap" then door = "Neighborhood!MainDoor"
    elseif dest == "housing" then opts.house_owner = owner or LP end
    unseat()
    setStatus("Travelling to " .. (owner and owner ~= LP and (owner.Name .. "'s house") or dest))
    Floor.travelling = true
    local ok = false
    for attempt = 1, 2 do
        lastTrip = os.clock()
        local done = false
        task.spawn(function()                  -- its own thread: never cancelled mid-trip
            pcall(function() (setthreadidentity or set_thread_identity or setidentity)(2) end)   -- see G.asGame
            pcall(G.IM.enter, dest, door, opts)
            done = true
        end)
        local t = 0
        while not done and t < 35 do t += task.wait(0.2) end
        travelIdle(10)
        local w = 0
        while not atDest(dest, owner) and w < 4 do w += task.wait(0.25) end   -- big houses register late
        ok = atDest(dest, owner)
        if ok or attempt == 2 then break end
        task.wait(1.5)
    end
    if ok then settle(4) end
    Floor.travelling = false
    if ok then
        Floor:arrived()
        travelFails = 0
    else
        log("could not enter " .. (owner and owner ~= LP and (owner.Name .. "'s house") or dest))
        -- someone else's house refusing us (locked, still loading) says nothing about this client
        if not (owner and owner ~= LP) then
            travelFails += 1
            -- every 3rd failure in a row, so a hop that failed (or was skipped) gets another try
            if travelFails % 3 == 0 then
                notify("Travel is stuck", "Trips keep failing — rejoin the game if it doesn't recover.")
                if Crowd and Crowd.rejoin then
                    Crowd:rejoin(travelFails .. " trips in a row failed", function() return travelFails >= 3 end)
                end
            end
        end
    end
    return ok
end

-- Moves on the streamed main map: stream the spot in first, then an instant TP (the
-- default), or a glide when Settings › Glide is on (a ≤ 2 s tween facing the way you go).
-- The root is anchored only for the glide so physics doesn't fight the tween, and it is
-- always un-anchored again, even if the step gets cut by its watchdog mid-glide.
local function tpTo(pos)

    unseat()                                -- a seated root gets pulled back to its seat
    local _, hrp = char()
    if not hrp then return end
    local goal = pos + Vector3.new(0, 3, 0)
    local dist = (hrp.Position - goal).Magnitude
    if dist > 150 then
        -- RequestStreamAroundAsync ignores its own timeout and can hang for minutes (seen
        -- live 2026-10-04: > 12 s, the cat / beach trip froze until the 260 s watchdog), and
        -- a hung request blocks the next ones. One request out at a time, 1.5 s wait at most;
        -- a late answer still counts (it clears the miss count whenever it comes back)
        if S.streamBusy then
            -- the last trip's request still hasn't answered: a new one would only queue behind it
            S.streamMiss = (S.streamMiss or 0) + 1
            if S.streamMiss % 6 == 0 and Crowd and Crowd.rejoin then
                Crowd:rejoin("map streaming stopped answering", function() return S.streamBusy == true end)
            end
        else
            S.streamBusy = true
            task.spawn(function()
                pcall(function() LP:RequestStreamAroundAsync(pos, 3) end)
                S.streamBusy, S.streamMiss = false, 0
            end)
            local w = 0
            while S.streamBusy and w < 1.5 do w += task.wait(0.1) end
        end
    end
    hrp.AssemblyLinearVelocity = Vector3.zero
    if not (C.Glide and G.TS and dist > 6) then
        hrp.CFrame = CFrame.new(goal)
        return
    end
    local flat = Vector3.new(goal.X - hrp.Position.X, 0, goal.Z - hrp.Position.Z)
    local cf = flat.Magnitude > 1 and CFrame.lookAt(goal, goal + flat) or CFrame.new(goal)
    local dur = math.clamp(dist / math.max(20, tonumber(C.GlideSpeed) or 160), 0.2, 2)
    local okT, tw = pcall(function()
        return G.TS:Create(hrp, TweenInfo.new(dur, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { CFrame = cf })
    end)
    if not okT then hrp.CFrame = CFrame.new(goal) return end
    hrp.Anchored = true
    task.delay(dur + 1, function() if hrp.Parent and hrp.Anchored then hrp.Anchored = false end end)
    tw:Play()
    local t = 0
    while t < dur + 0.3 and tw.PlaybackState == Enum.PlaybackState.Playing do t += task.wait() end
    pcall(function() tw:Cancel() end)
    hrp.CFrame = cf
    hrp.Anchored = false
    hrp.AssemblyLinearVelocity = Vector3.zero
end

local anchorCache = {}
local function anchorPos(key)
    local node = Workspace:FindFirstChild("StaticMap")
    for _, seg in ipairs(ANCHOR_PATH[key]) do node = node and node:FindFirstChild(seg) end
    if node and node:IsA("BasePart") then anchorCache[key] = node.Position end
    return anchorCache[key] or ANCHOR_FALLBACK[key]
end

-- A spot on the task floor straight above an area anchor. The default is the park, so
-- waiting there also counts for "bored".
local function floorSpot(key)
    local a = anchorPos(key or "bored")
    return Vector3.new(a.X, FLOOR_TOP, a.Z)
end

-- Onto the task floor (above `key`'s anchor). Pets left on the ground below are
-- brought back up by re-equipping them next to you.
goFloor = function(key)

    if not (C.TaskFloor and Floor.model) then return false end
    if location() ~= "MainMap" and not goTo("MainMap") then return false end
    local target = floorSpot(key)
    local _, hrp = char()
    if not hrp then return false end
    local p = hrp.Position
    if Floor:onFloor() and Vector3.new(p.X - target.X, 0, p.Z - target.Z).Magnitude < 30 then return true end
    unseat()
    setStatus("Going up to the task floor")
    tpTo(target)
    settle(2)
    task.wait(0.8)                                       -- pets usually follow on their own
    local list = Farm and Farm:uniques() or {}
    local _, me2 = char()
    local moved = false
    for _, u in ipairs(list) do
        local w = wrapperOf(u)
        local root = w and (w.char.PrimaryPart or w.char:FindFirstChild("HumanoidRootPart"))
        if me2 and (not root or (root.Position - me2.Position).Magnitude > 30) then
            invoke("ToolAPI/Unequip", u)
            moved = true
            task.wait(0.3)
        end
    end
    if moved then setEquipped(list) end
    return Floor:onFloor()
end

-- Where the farm waits between jobs: the task floor, else home, else the Neighborhood.
local function goBase()
    if C.TaskFloor and Floor.model then return goFloor() end
    return goTo(C.HomeTasks and "housing" or "Neighborhood")
end

------------------------------------------------------------------------------------------------
-- STEP GUARD — nothing may hang the farm
------------------------------------------------------------------------------------------------

-- Runs fn on its own thread; past `limit` seconds the thread is cancelled and the farm
-- moves on. Returns ok, result.
local function guarded(label, limit, fn, ...)
    local args = table.pack(...)
    local done, ok, res = false, false, nil
    local th = task.spawn(function()
        ok, res = pcall(fn, table.unpack(args, 1, args.n))
        done = true
    end)
    local t0 = os.clock()
    while not done and alive() and os.clock() - t0 < limit do task.wait(0.25) end
    -- script stopped / reloaded: leave the step to finish on its own (cancelling it mid-trip
    -- is what jammed InteriorsM after a reload)
    if not done and not alive() then return false, "stopped" end
    if not done then
        pcall(task.cancel, th)
        Floor.travelling = false
        unseat()
        -- a cut ride / walk must not leave the stroller or leash on (with the pet seated)
        if S.held then pcall(invoke, "ToolAPI/Unequip", S.held, {}) S.held = nil end
        log(label .. " took too long — skipped")
        return false, "timeout"
    end
    if not ok then log(label .. " error: " .. tostring(res)) end
    return ok, res
end

------------------------------------------------------------------------------------------------
-- NEEDS
------------------------------------------------------------------------------------------------

local BABY = { kind = "baby", key = "baby" }
local function petSubject(u) return { kind = "pet", key = u, unique = u } end
local function teamOf(s) return s.kind == "baby" and "Babies" or "Pets" end

local function needTable(subject)
    local d = me()
    local am = d and d.ailments_manager
    if not am then return nil end
    return subject.kind == "baby" and am.baby_ailments or (am.ailments or {})[subject.unique]
end

local function needsOf(subject)
    local out = {}
    for k in pairs(needTable(subject) or {}) do out[#out + 1] = k end
    return out
end

local function hasNeed(subject, need)
    local t = needTable(subject)
    return t ~= nil and t[need] ~= nil
end

local function subjectChar(subject)
    if subject.kind == "baby" then return LP.Character end
    local w = wrapperOf(subject.unique)
    return w and w.char
end

local function waitCleared(subjects, need, timeout)
    local t0 = os.clock()
    while alive() and os.clock() - t0 < timeout do
        local left = false
        for _, s in ipairs(subjects) do
            if hasNeed(s, need) then left = true break end
        end
        if not left then return true end
        task.wait(0.5)
    end
    return false
end

-- A need that failed is retried soon: after 15 s, then 30 s, then every 60 s while it keeps
-- failing (a wish that can't be done is set aside separately by Pref:park, not here).
local backoff, streak = {}, {}
local function blocked(subject, need)
    local u = backoff[subject.key .. "|" .. need]
    if u and os.clock() < u then return true end
    return Pref ~= nil and Pref.parked ~= nil and Pref:parked(subject, need)
end
local function fail(subject, need, why)
    local k = subject.key .. "|" .. need
    streak[k] = (streak[k] or 0) + 1
    local wait = ({ 15, 30, 60 })[math.min(streak[k], 3)]
    backoff[k] = os.clock() + wait
    log(("%s %s: %s (retry in %ds)"):format(subject.kind or "?", need, why or "failed", wait))
end
local function succeed(subject, need)
    local k = subject.key .. "|" .. need
    streak[k], backoff[k] = nil, nil
end

------------------------------------------------------------------------------------------------
-- FURNITURE — cribs, baths, bowls, hydrants, hospital beds
------------------------------------------------------------------------------------------------

local function behaviorsFor(model)
    local kind = model:GetAttribute("furniture_kind")
    if not kind then return {} end
    local ok, list = pcall(G.AFH.get_behaviors_from_kind, kind, model)
    return ok and type(list) == "table" and list or {}
end

-- Same rule the game uses (AilmentsFurnitureHelper), but for babies as well as pets.
local function usableBy(model, need, teamName)
    local fdb = G.FDB[model:GetAttribute("furniture_kind")]
    if fdb and fdb.team_whitelist and not table.find(fdb.team_whitelist, teamName) then return false end
    for _, b in ipairs(behaviorsFor(model)) do
        if type(b) == "table" and type(b.ailment_to_boost) == "table"
           and b.ailment_to_boost[1] == need and not b.interaction_locking then
            if not b.team_whitelist or table.find(b.team_whitelist, teamName) then return true end
        end
    end
    return false
end

-- Nearest free seat (UseBlock) that clears `need` for this team. `skip` holds blocks
-- already given to someone else this round.
local function findFurniture(need, teamName, skip, from)
    local ok, list = pcall(G.FMT.get_furniture_models_list)
    if not ok or type(list) ~= "table" then return nil end
    local _, hrp = char()
    local o = from or (hrp and hrp.Position)              -- nearest to `from` when given
    local best, bestBlock, bestD
    for _, m in ipairs(list) do
        if m.Parent and m:GetAttribute("furniture_unique") and usableBy(m, need, teamName) then
            local ub = m:FindFirstChild("UseBlocks")
            for _, b in ipairs(ub and ub:GetChildren() or {}) do
                if b:IsA("BasePart") and not (skip and skip[b]) then
                    local d = o and (b.Position - o).Magnitude or 0
                    if not bestD or d < bestD then best, bestBlock, bestD = m, b, d end
                end
            end
        end
    end
    return best, bestBlock
end

local function needEntry(subject, need)
    local t = needTable(subject)
    return t and t[need]
end

-- True once the need is gone or its progress rate went above zero (it's being worked).
local function started(subject, need)
    local e = needEntry(subject, need)
    return e == nil or (tonumber(e.rate) or 0) > 0
end

-- Everyone in `assign` ({subject, model, block[, need]}) uses their seat at the same time —
-- each its own need when given (baby in the crib while the pet showers), else `need`.
-- Pets first, so you're still standing (pets only use furniture near their caregiver).
-- Returns the set of subjects whose use actually started.
local function useGroup(assign, need, anchor, during)
    table.sort(assign, function(a, b) return a.subject.kind == "pet" and b.subject.kind ~= "pet" end)
    local owner = location() == "housing" and (houseOwner() or LP) or nil
    tpTo((anchor or assign[1].block.Position) + Vector3.new(3, -2, 3))
    task.wait(0.4)
    for _, a in ipairs(assign) do
        local model = subjectChar(a.subject)
        if model then
            local unique, block = a.model:GetAttribute("furniture_unique"), a.block
            task.spawn(function()
                -- yields for as long as the furniture is in use
                if owner then
                    invoke("HousingAPI/ActivateFurniture", owner, unique, block.Name, { cframe = block.CFrame }, model)
                else
                    invoke("HousingAPI/ActivateInteriorFurniture", unique, block.Name, { cframe = block.CFrame }, model)
                end
            end)
            task.wait(0.35)
        end
    end
    -- a use fired too early (a big house still streaming) silently does nothing: 8 s to start
    local t0 = os.clock()
    local going = {}
    while os.clock() - t0 < 8 do
        going = {}
        for _, a in ipairs(assign) do
            if started(a.subject, a.need or need) then going[#going + 1] = a end
        end
        if #going == #assign then break end
        task.wait(0.5)
    end
    -- wait for every started use to clear its own need (40 s at most); meanwhile whoever isn't
    -- seated does its quick needs (during: food / drink / heal items, mysteries)
    local t1, seated, quickAt = os.clock(), {}, 0
    for _, a in ipairs(assign) do seated[a.subject.key] = true end
    while alive() and os.clock() - t1 < 40 do
        local left = false
        for _, a in ipairs(going) do if hasNeed(a.subject, a.need or need) then left = true break end end
        if not left then break end
        if during and os.clock() - quickAt > 2 then quickAt = os.clock() pcall(during, seated) end
        task.wait(0.5)
    end
    local set = {}
    for _, a in ipairs(going) do set[a.subject] = true end
    for _, a in ipairs(assign) do
        if a.subject.kind == "baby" then
            local _, _, hum = char()
            if hum then hum.Sit = false hum.Jump = true end
        end
    end
    return set
end

------------------------------------------------------------------------------------------------
-- HOME — free task furniture placed in YOUR house
------------------------------------------------------------------------------------------------

Home = { placed = 0, perNeed = {} }
local HOME_CAP = 3          -- at most 3 of one piece placed per session

local function inOwnHouse()
    if location() ~= "housing" then return false end
    local o = houseOwner()
    return o == nil or o == LP
end

-- Where a new piece goes: the house editor's own floor placement, around where you stand.
function Home:placement(kind, index)
    local entry = G.FDB[kind]
    if not entry then return nil end
    local okM, model = pcall(function() return G.DL.download("Furniture", entry.model_name):Clone() end)
    if not okM or not model then return nil end
    local _, hrp = char()
    local base = hrp and hrp.Position or Vector3.zero
    local spread = Vector3.new(((index or 0) % 5) * 5, 0, math.floor((index or 0) / 5) * 5)
    local cf
    for _, off in ipairs({ Vector3.zero, Vector3.new(6, 0, 0), Vector3.new(-6, 0, 0),
                           Vector3.new(0, 0, 6), Vector3.new(0, 0, -6), Vector3.new(10, 0, 10) }) do
        local okP, res = pcall(G.FP.calculate_placement_on_floor, {
            is_first_placement = true, interval = 0.1, house = G.FP.get_house(), furniture = model,
            rotation = CFrame.new(), ray_position = base + spread + off,
        })
        if okP and res then cf = res break end
    end
    pcall(function() model:Destroy() end)
    pcall(G.DL.release, "Furniture", entry.model_name)
    return cf
end

function Home:place(need)
    local spec = HOME_KIND[need]
    if not spec or (self.perNeed[need] or 0) >= HOME_CAP then return false end
    local cf = self:placement(spec.kind, self.placed)
    if not cf then
        log("no floor space found for a " .. spec.name)
        return false
    end
    local ok, res = invoke("HousingAPI/BuyFurnitures", { { kind = spec.kind, properties = { cframe = cf } } })
    local good = ok and type(res) == "table" and res.success == true
    if good then
        self.placed += 1
        self.perNeed[need] = (self.perNeed[need] or 0) + 1
        log("placed a " .. spec.name .. " in your house")
        notify("House", "Placed a " .. spec.name .. " (free)")
        task.wait(1.5)                       -- let the new model register
    else
        log("could not place a " .. spec.name)
        self.perNeed[need] = HOME_CAP        -- don't keep trying this session
    end
    return good
end

-- One seat per subject in `list` for `need` — free pieces placed for whoever has none.
function Home:ensure(need, list)
    local spec = HOME_KIND[need]
    if not (C.HomeTasks and spec) or not inOwnHouse() then return end
    local used = {}
    for _, s in ipairs(list) do
        if not (spec.petsOnly and s.kind == "baby") then
            local _, b = findFurniture(need, teamOf(s), used)
            if not b and self:place(need) then
                _, b = findFurniture(need, teamOf(s), used)
            end
            if b then used[b] = true end
        end
    end
end

-- How many seats of each piece the farm can use at once.
local function seatsWanted(need)
    local pets = (Farm and Farm:count()) or 1
    return HOME_KIND[need].petsOnly and pets or pets + 1
end

function Home:setupAll()
    if not G.ready then notify("House", "Still loading.") return end
    if Lock.held then notify("House", "Waiting for the farm to finish its current step…") end
    Lock:run(function()
        if not goTo("housing") then notify("House", "Couldn't get home.") return end
        task.wait(2)
        local added = {}
        for _, need in ipairs({ "hungry", "thirsty", "sleepy", "dirty", "toilet" }) do
            local have, used = 0, {}
            for _ = 1, 4 do
                local _, b = findFurniture(need, "Pets", used)
                if not b then break end
                used[b] = true
                have += 1
            end
            for _ = have + 1, seatsWanted(need) do
                if self:place(need) then added[#added + 1] = HOME_KIND[need].name else break end
            end
        end
        notify("House", #added > 0 and ("Placed: " .. table.concat(added, ", "))
            or "Your house already has everything the farm needs.")
    end)
end

local function placesFor(need)
    local out = {}
    local function add(p) if not table.find(out, p) then out[#out + 1] = p end end
    if C.HomeTasks and HOME_KIND[need] then add("housing") end
    add(location())
    for _, p in ipairs(PLACES[need] or {}) do add(p) end
    return out
end

-- Everybody in `list` with `need` gets a seat of their own and they all go at once.
-- `onlyPlaces` limits the search (e.g. { "housing" } for the free bowls at home).
local function doFurniture(list, need, onlyPlaces, babyBusy, during)
    local function left()
        local out = {}
        for _, s in ipairs(list) do if hasNeed(s, need) then out[#out + 1] = s end end
        return out
    end
    for _, place in ipairs(onlyPlaces or placesFor(need)) do
        if not alive() or #left() == 0 then return true end
        -- another trip + seat must still fit before the job's guard cuts it mid-trip
        if place ~= location() and os.clock() + 25 > (S.jobEnd or math.huge) then break end
        if goTo(place) then
            if place == "housing" then
                task.wait(1.5)                                   -- let the furniture stream in
                Home:ensure(need, left())
            end
            -- up to 3 rounds: one crib + two sleepers = the second one goes next round.
            -- A seat whose use never started is dropped; a used one is free again.
            local bad = {}
            for _ = 1, 3 do
                local rest = left()
                if #rest == 0 then return true end
                local assign, taken = {}, setmetatable({}, { __index = bad })
                for _, s in ipairs(rest) do
                    local model, block = findFurniture(need, teamOf(s), taken)
                    if model then
                        assign[#assign + 1] = { subject = s, model = model, block = block }
                        taken[block] = true
                    end
                end
                if #assign == 0 then break end
                -- whoever isn't busy and has another furniture need doable right here does it
                -- at the same time (baby in the crib while the pet showers / uses the box)
                local busy, extra = {}, 0
                for _, a in ipairs(assign) do busy[a.subject.key] = true end
                -- everyone is teleported to one spot (pets only use furniture near their
                -- caregiver): the first main pet seat, and extras must be within 20 studs of it
                local anchor
                for _, a in ipairs(assign) do if a.subject.kind == "pet" then anchor = a.block.Position break end end
                anchor = anchor or assign[1].block.Position
                local others = {}
                if C.BabyFarm and team() == "Babies" and not babyBusy then others[#others + 1] = BABY end
                for _, u in ipairs(Farm and Farm:uniques() or {}) do others[#others + 1] = petSubject(u) end
                for _, s in ipairs(others) do
                    for _, n2 in ipairs({ "sleepy", "dirty", "toilet", "hungry", "thirsty" }) do
                        -- bowls: pets only, and only for a pet set to bowls (items are instant)
                        local bowlOk = (n2 ~= "hungry" and n2 ~= "thirsty")
                            or (s.kind == "pet" and C.PetFood ~= "Food items first")
                        if bowlOk and not busy[s.key] and n2 ~= need and hasNeed(s, n2) and not table.find(C.Skip, n2)
                           and not blocked(s, n2) then
                            local model, block = findFurniture(n2, teamOf(s), taken, anchor)
                            if model and (block.Position - anchor).Magnitude <= 20 then
                                assign[#assign + 1] = { subject = s, model = model, block = block, need = n2 }
                                taken[block], busy[s.key], extra = true, true, extra + 1
                            end
                        end
                    end
                end
                setStatus(("%s -> %s in %s (%d at once%s)"):format(need,
                    tostring(assign[1].model:GetAttribute("furniture_kind")), place, #assign,
                    extra > 0 and (", +" .. extra .. " other need") or ""))
                local going = useGroup(assign, need, anchor, during)
                for _, a in ipairs(assign) do
                    if not going[a.subject] then bad[a.block] = true end
                    if a.need and a.need ~= need then
                        if hasNeed(a.subject, a.need) then
                            fail(a.subject, a.need, "couldn't clear it (with " .. need .. ")")
                        else
                            succeed(a.subject, a.need)
                            log(("%s %s done (with %s)"):format(a.subject.kind, a.need, need))
                        end
                    end
                end
            end
        end
    end
    return #left() == 0
end

------------------------------------------------------------------------------------------------
-- FOOD — baby bites, pet feeding, auto-buy
------------------------------------------------------------------------------------------------

-- The game's own food rules (PetActions.can_pet_eat_food_item): who = "baby" | "pet" | "egg"
local function foodOK(e, who)
    if who == "egg" then return not e.cannot_feed_to_egg end
    if who == "pet" then return not e.cannot_feed_to_pet and not e.can_only_feed_to_egg end
    return not e.cannot_feed_to_self and not e.can_only_feed_to_egg
end

-- Baby and pets eat at the same time: an item handed to one of them is held back from
-- the others for 20 s (seen live: both grabbed the same healing apple, one feed failed).
local foodTaken = {}

-- Some needs name the exact item the pet wants — hungry / thirsty: a food, play: a toy,
-- walk: a leash, ride: a stroller or vehicle — as components.preference = {item_category,
-- item_kind} (PreferenceHelper). Only that item clears them, so it is used; bought first
-- when a shop sells it for bucks and it's under the "buy what pets ask for" cap.
Pref = {}

function Pref:of(subject, need)
    local e = needEntry(subject, need)
    local p = e and type(e.components) == "table" and e.components.preference
    if type(p) == "table" and p.item_kind then return p.item_category, p.item_kind end
    return nil
end

function Pref:matches(want, have)
    if G.PIH then
        local ok, r = pcall(G.PIH.is_correct_item, want, have)
        if ok and r ~= nil then return r == true end
    end
    return want == have
end

function Pref:owned(cat, kind)
    local d = me()
    for _, it in pairs(d and d.inventory[cat] or {}) do
        if self:matches(kind, it.kind or it.id) and not isLocked(it)
           and os.clock() - (foodTaken[it.unique] or -1e9) > 20 then
            return it
        end
    end
    return nil
end

function Pref:get(cat, kind)
    local it = self:owned(cat, kind)
    if it or not C.PrefBuy or cat == "pets" then return it end
    local e = G.IDB[cat] and G.IDB[cat][kind]
    local cost = e and tonumber(e.cost)
    -- only what a shop really sells for bucks (unpriced items are a kick)
    if not (cost and cost >= 0 and not e.currency_id and G.Hot.items and G.Hot.items[kind]) then
        log(("a pet wants %s — not sold for bucks"):format(tostring(e and e.name or kind)))
        return nil
    end
    if cost > C.PrefMax or bucks() - cost < C.KeepBucks then
        log(("a pet wants %s ($%d) — over your limit"):format(tostring(e.name or kind), cost))
        return nil
    end
    local ok, res = invoke("ShopAPI/BuyItem", cat, kind, { buy_count = 1 })
    log(("bought %s ($%d) — a pet asked for it: %s"):format(tostring(e.name or kind), cost, tostring(ok and res)))
    task.wait(1)
    return self:owned(cat, kind)
end

-- A need we can't do as asked (the pet wants an item we don't have and can't buy, or one
-- a script can't drive) is set aside until the game gives a new one — keyed by the need's
-- created_timestamp — instead of being retried every 5 min forever.
-- secs: how long (default 10 min); math.huge = until the game gives a new need. Only what can
-- never work (roller skates) is set aside for good — low bucks, a price cap or a slow spawn
-- can change, so those expire.
Pref.parkedNeeds = {}
function Pref.parkKey(subject, need)
    local e = needEntry(subject, need)
    return e and e.created_timestamp and (subject.key .. "|" .. need .. "|" .. tostring(e.created_timestamp)) or nil
end
function Pref:park(subject, need, why, secs)
    local k = Pref.parkKey(subject, need)
    if k and not self:parked(subject, need) then
        secs = secs or 600
        self.parkedNeeds[k] = os.clock() + secs
        log(("%s %s: %s — set aside %s"):format(subject.kind or "pet", need, why,
            secs == math.huge and "until it changes" or ("for " .. math.floor(secs / 60) .. " min")))
    end
end
function Pref:parked(subject, need)
    local k = Pref.parkKey(subject, need)
    return k ~= nil and (self.parkedNeeds[k] or 0) > os.clock()
end

local function foodFor(need, who)
    local d = me()
    if not d then return nil end
    local best, bestCost
    for _, it in pairs(d.inventory.food or {}) do
        local e = G.IDB.food[it.id]
        if e and e.ailment_to_boost == need and foodOK(e, who) and not G.Pots[it.id] and not isLocked(it)
           and os.clock() - (foodTaken[it.unique] or -1e9) > 20 then
            local c = tonumber(e.cost) or 999
            if not best or c < bestCost then best, bestCost = it, c end
        end
    end
    return best
end

-- Items the shop refused ("not for sale": VIP-room water, event stock…) are skipped after.
local refusedFood = {}

local function cheapestShopFood(need, who)
    local best, bestCost
    -- $0 only for sick (the Hospital's healing apple); other $0 foods are VIP-only (seen:
    -- water_vip -> "not for sale")
    local minCost = need == "sick" and 0 or 1
    for id in pairs(G.Hot.items or {}) do
        local e = G.IDB.food[id]
        if e and not refusedFood[id] and e.ailment_to_boost == need and foodOK(e, who)
           and type(e.cost) == "number" and e.cost >= minCost and not e.currency_id and not G.Pots[id] then
            if not best or e.cost < bestCost then best, bestCost = id, e.cost end
        end
    end
    return best
end

local buyingFood = false

local function getFood(need, who, subject)
    local function take(it)
        if it then foodTaken[it.unique] = os.clock() end
        return it
    end
    -- the exact food / drink this need asks for, when it asks for one
    local pcat, pkind = nil, nil
    if subject then pcat, pkind = Pref:of(subject, need) end
    if pkind then
        local it = Pref:get(pcat, pkind)
        if it then return take(it) end
        -- bypass: the wished food isn't owned or sold — try ordinary food ONCE for this need
        -- (it may still count); after that the need waits on the normal retry
        local key = subject and Pref.parkKey(subject, need)
        Pref.triedGeneric = Pref.triedGeneric or {}
        if not key or Pref.triedGeneric[key] then return nil end
        Pref.triedGeneric[key] = true
        log(("%s wants %s — trying ordinary %s instead"):format(subject.kind or "pet", tostring(pkind), need == "thirsty" and "drink" or "food"))
    end
    local item = foodFor(need, who)
    if item or not C.AutoBuyFood then return take(item) end
    -- one purchase at a time; whoever waited uses what the other one bought
    local t = 0
    while buyingFood and t < 10 do t += task.wait(0.2) end
    item = foodFor(need, who)
    if item then return take(item) end
    buyingFood = true
    for _ = 1, 3 do                                       -- next cheapest if one is refused
        local id = cheapestShopFood(need, who)
        if not id then break end
        local ok, res = invoke("ShopAPI/BuyItem", "food", id, { buy_count = 3 })
        log(("bought 3x %s for %s: %s"):format(id, need, tostring(ok and res)))
        if ok and (res == "success" or res == true) then break end
        refusedFood[id] = true
    end
    task.wait(1)
    buyingFood = false
    return take(foodFor(need, who))
end

local function inInventory(cat, unique)
    local d = me()
    return d and d.inventory[cat] and d.inventory[cat][unique] ~= nil
end

local function babyEat(need)
    for _ = 1, 4 do
        if not hasNeed(BABY, need) then return true end
        local item = getFood(need, "baby", BABY)
        if not item then
            if not C.AutoBuyFood and not S.toldNoFood then
                S.toldNoFood = true
                log(("baby %s: nothing to give and \"Auto buy food when out\" is off (Settings) — turn it on"):format(need))
                notify("Out of food", "The baby needs food / drink and \"Auto buy food when out\" is off (Settings).")
            end
            return false
        end
        setStatus("Baby " .. need .. ": " .. item.id)
        invoke("ToolAPI/Equip", item.unique, {})
        task.wait(0.6)
        for _ = 1, 10 do
            invoke("ToolAPI/ServerUseTool", item.unique, "START")
            task.wait(1.2)
            invoke("ToolAPI/ServerUseTool", item.unique, "END")
            task.wait(0.5)
            if not hasNeed(BABY, need) then
                if inInventory("food", item.unique) then invoke("ToolAPI/Unequip", item.unique) end
                return true
            end
            if not inInventory("food", item.unique) then break end   -- used up, next item
        end
    end
    return not hasNeed(BABY, need)
end

local function petRoot(u)
    local w = wrapperOf(u)
    return w and (w.char.PrimaryPart or w.char:FindFirstChild("HumanoidRootPart"))
end

-- Mirrors PetActions.feed_pet: the server spawns the food object and the pet eats it.
-- Spawns the food / potion in front of the pet and has it consumed right away: the server
-- answers with the object's StreamingId, its model (attribute StreamingId) is in the
-- workspace ~50 ms later, and PetAPI/ConsumeFoodObject(model, pet) eats it at once —
-- verified 2026-10-08: 0.3 s instead of the 4.2 s walk-and-eat animation. If the model
-- isn't found the pet still eats it by itself (the old way).
local function feedPet(u, item)
    local root = petRoot(u)
    local ok, obj = invoke("PetObjectAPI/CreatePetObject", G.FOOD, {
        unique_id = item.unique,
        pet_unique = u,
        spawn_cframe = root and root.CFrame * CFrame.new(0, 0, -2) or nil,
        additional_consume_uniques = {},
    })
    if not (ok and obj ~= nil) then return false end
    if type(obj) == "string" then
        for _ = 1, 10 do
            for _, m in ipairs(Workspace:GetDescendants()) do
                if m:IsA("Model") and m:GetAttribute("StreamingId") == obj then
                    fire("PetAPI/ConsumeFoodObject", m, u)
                    return true
                end
            end
            task.wait(0.1)
        end
    end
    return true
end

-- True once `item` has left the inventory (eaten / drunk), within `secs`.
local function consumed(item, secs)
    local t0 = os.clock()
    while os.clock() - t0 < (secs or 8) do
        local d = me()
        local still = false
        for _, it in pairs(d and d.inventory.food or {}) do
            if it.unique == item.unique then still = true break end
        end
        if not still then return true end
        task.wait(0.2)
    end
    return false
end

-- The pet has to be out: a farm pet brings the whole farm set, anything else goes out alone.
local function ensureOut(u)
    if wrapperOf(u) and table.find(equippedPets(), u) then return true end
    if Farm and Farm:has(u) then return setEquipped(Farm:uniques()) end
    return setEquipped({ u })
end

local function feedWithItem(s, need)
    local p = petByUnique(s.unique)
    local item = getFood(need, (p and p.egg) and "egg" or "pet", s)
    if not item or not ensureOut(s.unique) then return false end
    setStatus("Pet " .. need .. ": " .. item.id)
    return feedPet(s.unique, item) and waitCleared({ s }, need, 15)
end

-- Items (and the free bowls at home first, if chosen). Sick = the free healing apple.
-- Whatever is left goes to public bowls / the Hospital from doJob.
-- babyBusy: the baby is eating on another thread right now (together()), so the bowl trip
-- must not also give it a crib / bath as an extra.
local function petsEat(pets, need, babyBusy)
    if need ~= "sick" and C.HomeTasks and C.PetFood ~= "Food items first" then
        doFurniture(pets, need, { "housing" }, babyBusy)
    end
    if need == "sick" or C.PetFood ~= "Free bowls only" then
        for _, s in ipairs(pets) do
            if hasNeed(s, need) then feedWithItem(s, need) end
        end
    end
end

-- Runs a and b at the same time (either may be nil) and returns when both are done.
-- `a` runs on its own thread, tied to the caller: guarded() only cancels the job's thread,
-- so a watcher stops the bites when the job dies, and they stop at 40 s anyway — otherwise
-- an orphaned babyEat kept equipping food and swapped out the next job's stroller / leash.
local function together(a, b)
    local done = a == nil
    local parent = coroutine.running()
    local th = a and task.spawn(function() pcall(a) done = true end)
    if th and not done then
        task.spawn(function()
            while not done and coroutine.status(parent) ~= "dead" do task.wait(0.5) end
            if not done then pcall(task.cancel, th) end
        end)
    end
    if b then pcall(b) end
    local t0 = os.clock()
    while not done and os.clock() - t0 < 40 do task.wait(0.2) end
    if not done and th then pcall(task.cancel, th) done = true end
end

------------------------------------------------------------------------------------------------
-- MYSTERY — pick the easiest of the three needs the game offers
------------------------------------------------------------------------------------------------

-- prefer (optional set of needs): an option doable right where we are wins — at the campsite
-- "camping" or "sleepy" (the bags), in the school "school" / a bed… (asked 2026-10-11: two
-- tasks at once); otherwise the easiest by RANK.
local function doMystery(subject, prefer)
    if not ensureOut(subject.unique) then return false end
    local w = wrapperOf(subject.unique)
    -- game code that loads modules on first use: at the game's identity (G.asGame), or on
    -- some executors it fails at once and mystery was "couldn't clear it" every minute
    local okL, list = G.asGame(G.AC.get_ailments_for_pet, w)
    local m = okL and type(list) == "table" and list.mystery
    if not m then return not hasNeed(subject, "mystery") end
    local action = m.action
    if not action then
        local okA, a = G.asGame(G.ADB.mystery.create_action, m)
        action = okA and a or nil
    end
    if not action then return false end
    local okS, slots = G.asGame(function() return action:_get_ailment_slots(w) end)
    if not okS or type(slots) ~= "table" then return false end
    local bestI, bestR
    for i, kind in pairs(slots) do
        if not UNSUPPORTED[kind] and not table.find(C.Skip, kind) then
            local r = (RANK[kind] or 500) - ((prefer and prefer[kind]) and 1000 or 0)
            if not bestR or r < bestR then bestI, bestR = i, r end
        end
    end
    bestI = bestI or next(slots)     -- all three unworkable: still pick, so the slot moves on
    if not bestI then return false end
    local key = (action.options and action.options.ailment_key) or m.ailment_key or "mystery"
    fire("AilmentsAPI/ChooseMysteryAilment", subject.unique, key, bestI, slots[bestI])
    log("mystery -> " .. tostring(slots[bestI]))
    task.wait(1.2)
    return not hasNeed(subject, "mystery")
end

------------------------------------------------------------------------------------------------
-- PET PLAY + WALK
------------------------------------------------------------------------------------------------

local function toyForPlay()
    local d = me()
    local entry = G.ADB.play
    local fc = entry and entry.filter_callback
    for _, it in pairs(d and d.inventory.toys or {}) do
        local e = G.IDB.toys[it.id]
        if e and not isLocked(it) then
            local okF, pass = true, true
            if fc then okF, pass = pcall(fc, e) end
            if okF and pass then return it end
        end
    end
    return nil
end

-- stay = true: play right where you are (used while waiting in an area).
local function petPlay(subject, stay)
    -- the exact toy this pet asks for ("catch the ball with …"), else any throwable toy
    local pcat, pkind = Pref:of(subject, "play")
    local toy = (pkind and Pref:get(pcat or "toys", pkind)) or toyForPlay()
    if not toy then return false end
    if not stay then
        if C.TaskFloor and Floor.model then goFloor() elseif C.HomeTasks then goTo("housing") end
    end
    if not ensureOut(subject.unique) then return false end
    for _ = 1, 6 do
        if not hasNeed(subject, "play") then break end
        local _, hrp = char()
        invoke("ToolAPI/Equip", toy.unique, {})
        task.wait(0.4)
        invoke("PetObjectAPI/CreatePetObject", G.TOY, {
            unique_id = toy.unique,
            pet_unique = subject.unique,
            spawn_cframe = hrp and hrp.CFrame * CFrame.new(0, 1, -6) or nil,   -- short: house walls
        })
        waitCleared({ subject }, "play", 7)
        -- reported 2026-10-11: "it throws but didn't take it again" — the pet holding the toy
        -- (and you the tool) froze every later throw. The game's own fetch drops it only when
        -- the pet reaches you; do it ourselves before the next throw
        local w = wrapperOf(subject.unique)
        if w and w.char then fire("PetObjectAPI/DropPetObject", w.char) end
        task.wait(0.4)
    end
    invoke("ToolAPI/Unequip", toy.unique)
    return not hasNeed(subject, "play")
end

local function anyNeed(list, need)
    for _, s in ipairs(list) do if hasNeed(s, need) then return true end end
    return false
end

-- Strolls back and forth around where you stand until `stillNeeded()` is false.
-- progressOf (optional): returns the need's progress; if it hasn't moved for 15 s the walk
-- stops early (the ride / walk isn't counting — wrong item, nothing seated). Ride progress
-- comes in steps with rate 0 (seen live), so the rate can't tell; the progress value can.
local function moveUntil(stillNeeded, seconds, radius, progressOf, during)
    local _, hrp, hum = char()
    if not (hrp and hum) then return false end
    local origin, t0, i = hrp.Position, os.clock(), 0
    local lastP, movedAt = progressOf and progressOf() or 0, os.clock()
    radius = radius or 16
    while alive() and os.clock() - t0 < seconds do
        if not stillNeeded() then return true end
        if progressOf then
            local p = progressOf()
            if p > lastP + 0.001 then lastP, movedAt = p, os.clock()
            elseif os.clock() - movedAt > 15 then break end
        end
        i += 1
        hum:MoveTo(origin + Vector3.new((i % 2 == 0) and radius or -radius, 0, (i % 4 < 2) and radius / 2 or -radius / 2))
        if during then pcall(during) end
        task.wait(2)
    end
    return not stillNeeded()
end

-- Progress of a moving need right now (1 when gone = done), for moveUntil's stall check.
function Pref.progress(subject, need)
    local e = needEntry(subject, need)
    if not e then return 1 end
    local p, rate, ts = tonumber(e.progress) or 0, tonumber(e.rate) or 0, tonumber(e.rate_timestamp) or -1
    if rate > 0 and ts > 0 then p += rate * math.max(0, Workspace:GetServerTimeNow() - ts) end
    return p
end

-- One walk clears it for every pet that's out.
local function petWalk(pets, during)
    if C.TaskFloor and Floor.model then goFloor() elseif C.HomeTasks then goTo("housing") end
    ensureOut(pets[1].unique)
    -- a pet may ask for a specific leash ("Can we use …?"): hold it while walking
    local leash
    for _, s in ipairs(pets) do
        local pcat, pkind = Pref:of(s, "walk")
        leash = leash or (pkind and Pref:get(pcat or "toys", pkind))
    end
    if leash then invoke("ToolAPI/Equip", leash.unique, {}) S.held = leash.unique task.wait(0.5) end
    setStatus("Walking " .. #pets .. " pet(s)" .. (leash and (" on " .. tostring(leash.id)) or ""))
    local ok = moveUntil(function() return anyNeed(pets, "walk") end, 90, nil, function()
        local sum = 0              -- each pet capped at 1 (= done): the total only ever goes up
        for _, p in ipairs(pets) do sum += math.min(1, Pref.progress(p, "walk")) end
        return sum
    end, during and function() during(leash and { [BABY.key] = true } or {}) end)
    if leash then invoke("ToolAPI/Unequip", leash.unique, {}) S.held = nil end
    return ok
end

-- Ride = ~60 s of moving with the pet in a stroller or a vehicle (the ailment's own action is
-- "pick a stroller or vehicle"; a pet may name the exact one it wants).
--   Stroller (verified, even as a baby): ToolAPI/Equip(stroller) puts the StrollerTool on
--   you, its seat is tagged "StrollerSeat", AdoptAPI/UseStroller(owner, petModel, seat)
--   sits the pet in it, and walking moved ride 0 -> 13 % in ~8 s.
--   Vehicle (verified): ToolAPI/Equip(vehicle) spawns it (ClientData "vehicle"),
--   VehicleAPI/SitInVehicle(character, seat) seats you at the VehicleSeat and the pet in a
--   Seat. Adopt Me ignores VehicleSeat throttle from scripts, so the vehicle is moved in a
--   slow circle with PivotTo (you and the pet stay seated and move with it).
-- Carrying the pet (AdoptAPI/HoldBaby) does NOT count for pets, and holding one while in
-- an area stopped the area's progress for baby and pet alike (salon stuck at 39 %).
local function firstItem(cat, prefer)
    local d, pick = me(), nil
    for _, it in pairs(d and d.inventory[cat] or {}) do
        if not isLocked(it) then
            pick = pick or it
            if it.id == prefer then return it end
        end
    end
    return pick
end

local function strollerSeats()
    local out = {}
    for _, s in ipairs(CollectionService:GetTagged("StrollerSeat")) do
        if LP.Character and s:IsDescendantOf(LP.Character) then out[#out + 1] = s end
    end
    return out
end

-- Returns true when the pet was really put in the stroller (so a miss can be told apart from
-- a ride that never started: no seat in time, pet not out or left behind).
local function strollerRide(s, st, walkers, during)
    -- the pet must be out and next to you, or UseStroller has nothing to seat
    local w = wrapperOf(s.unique)
    local root = w and (w.char.PrimaryPart or w.char:FindFirstChild("HumanoidRootPart"))
    local _, hrp0 = char()
    if hrp0 and (not root or (root.Position - hrp0.Position).Magnitude > 25) then
        invoke("ToolAPI/Unequip", s.unique)
        task.wait(0.3)
        ensureOut(s.unique)
        task.wait(0.8)
        w = wrapperOf(s.unique)
    end
    invoke("ToolAPI/Equip", st.unique, {})
    S.held = st.unique
    local seats, t = {}, 0
    while #seats == 0 and t < 4 do
        seats = strollerSeats()
        if #seats == 0 then t += task.wait(0.3) end
    end
    local ran = false
    if #seats > 0 and w then
        local ok, res = invoke("AdoptAPI/UseStroller", LP, w.char, seats[1])
        ran = ok and res ~= false
        setStatus("Stroller ride (" .. tostring(st.id) .. ")")
        -- ~60 s from 0 % (13 % in 8 s, verified); stops early if the ride stops counting. A pet
        -- that needs a walk just follows: walking around with the stroller clears its walk too
        -- (asked 2026-10-11: two tasks at once), so it keeps going until both are done.
        walkers = walkers or {}
        moveUntil(function() return hasNeed(s, "ride") or anyNeed(walkers, "walk") end, 90, nil, function()
            local sum = math.min(1, Pref.progress(s, "ride"))
            for _, p in ipairs(walkers) do sum += math.min(1, Pref.progress(p, "walk")) end
            return sum
        end, during and function() during({ [BABY.key] = true, [s.key] = true }) end)
    else
        log(("ride: %s"):format(#seats == 0 and "the stroller's seat never showed up" or "the pet isn't out"))
    end
    invoke("ToolAPI/Unequip", st.unique, {})
    S.held = nil
    return ran
end

local function vehicleRide(s, item, during)
    invoke("ToolAPI/Equip", item.unique, {})
    S.held = item.unique
    local v, t = nil, 0
    while t < 4 do
        v = G.CD.get("vehicle")
        if typeof(v) == "Instance" and v.Parent then break end
        v = nil
        t += task.wait(0.3)
    end
    local w = wrapperOf(s.unique)
    local driver = v and v:FindFirstChildWhichIsA("VehicleSeat", true)
    local seat
    for _, d in ipairs(v and v:GetDescendants() or {}) do
        if d:IsA("Seat") then seat = d break end
    end
    if driver and w then
        invoke("VehicleAPI/SitInVehicle", LP.Character, driver)
        if seat then invoke("VehicleAPI/SitInVehicle", w.char, seat) end
        setStatus("Vehicle ride (" .. tostring(item.id) .. ")")
        local cf0, a, t0 = v:GetPivot(), 0, os.clock()
        local lastP, movedAt, quickAt = Pref.progress(s, "ride"), os.clock(), os.clock()
        while alive() and hasNeed(s, "ride") and os.clock() - t0 < 90 and v.Parent do
            -- you and this pet are seated: the others do their quick needs meanwhile
            if during and os.clock() - quickAt > 2 then quickAt = os.clock() pcall(during, { [BABY.key] = true, [s.key] = true }) end
            a += 0.25
            v:PivotTo(cf0 * CFrame.new(math.sin(a) * 12, 0, math.cos(a) * 12 - 12))
            local p = Pref.progress(s, "ride")
            if p > lastP + 0.001 then lastP, movedAt = p, os.clock()
            elseif os.clock() - movedAt > 15 then break end      -- not counting: don't burn 90 s
            task.wait(0.25)
        end
    end
    unseat()
    task.wait(0.3)
    invoke("ToolAPI/Unequip", item.unique, {})
    S.held = nil
    return driver ~= nil and w ~= nil           -- a seatless vehicle still counts as having run
end

-- Each pet rides in what it asked for, else any stroller, else a vehicle. Only the item a
-- pet names clears its wish, so a wish we can't do is set aside (Pref:park) instead of
-- failing every 5 min: an item we don't have and can't buy, roller skates (verified
-- 2026-10-04: they sit YOU on their own VehicleSeat, there is no seat for the pet, and
-- neither PivotTo, holding the pet nor Humanoid:Move made ride progress), or a ride that
-- didn't move the progress at all.
local function petRide(pets, walkers, during)
    if C.TaskFloor and Floor.model then goFloor() elseif C.HomeTasks then goTo("housing") end
    ensureOut(pets[1].unique)
    for _, s in ipairs(pets) do
        if alive() and hasNeed(s, "ride") then
            local cat, kind = Pref:of(s, "ride")
            local item
            local bypass = false
            if kind then
                local e = G.IDB[cat] and G.IDB[cat][kind]
                local label = tostring(e and e.name or kind)
                if not (cat == "transport" and e and e.is_roller_skates) then item = Pref:get(cat, kind) end
                if not item then
                    -- bypass: the wished item can't be used (roller skates carry no pet, or it isn't
                    -- owned / sold) — ride in a stroller you own anyway; the progress check below
                    -- tells whether the game counts it, and only then is the need set aside
                    cat, item = "strollers", firstItem("strollers", "stroller-default")
                    bypass = item ~= nil
                    if bypass then log(("ride: the pet wants %s — trying %s instead"):format(label, tostring(item.id))) end
                    if not item then Pref:park(s, "ride", "wants " .. label .. " (no stroller to try instead)", 300) end
                end
            else
                cat, item = "strollers", firstItem("strollers", "stroller-default")
                if not item then
                    for _, it in pairs(me() and me().inventory.transport or {}) do
                        local e = G.IDB.transport[it.id]
                        if e and not e.is_roller_skates and not isLocked(it) then cat, item = "transport", it break end
                    end
                end
                if not item then log("ride: no stroller or vehicle in your backpack") break end
            end
            if item then
                local before = tonumber((needEntry(s, "ride") or {}).progress)
                local ran
                if cat == "transport" then ran = vehicleRide(s, item, during) else ran = strollerRide(s, item, walkers, during) end
                local after = needEntry(s, "ride")
                -- set aside only a ride that really ran and didn't count (a wish, or a vehicle);
                -- one that never started, or a plain stroller miss, gets the normal backoff
                if after and ran and (kind or cat == "transport") and tonumber(after.progress) == before then
                    Pref:park(s, "ride", "riding " .. tostring(item.id) .. " didn't count", bypass and 600 or 1200)
                elseif bypass and ran then
                    log("ride: the stroller counted even though the pet wished for something else")
                end
            end
        end
    end
    return not anyNeed(pets, "ride")
end

-- Pet me: firing the petting remotes by hand is ignored by the server (tried twice), so the
-- game's own petting screen does it: FocusPetApp:capture_focus(pet) opens it (and tells the
-- server), petting_handler:start_petting("pet_me") counts petting while the "hand" moves
-- over the pet, and after 3 s the client sends the real completion. The hand is ours: the
-- handler's get_position is swapped for a small circle at screen centre and
-- is_holding_pet_button set. Verified 2026-09-30: pet_me cleared in 4.5 s. The timing is
-- the handler's own (tick-based), so it works at 3–5 FPS too.
local function petMe(subject)
    if not ensureOut(subject.unique) then return false end
    local w = wrapperOf(subject.unique)
    local FPA = G.UIM and G.UIM.apps.FocusPetApp
    local ph = FPA and FPA.petting_handler
    if not (w and ph) then return false end
    setStatus("Petting the pet")
    -- a minigame's results screen left open blocks the petting screen
    if Popups and Popups.clearBlockers then pcall(function() Popups:clearBlockers() end) task.wait(0.4) end
    -- the petting screen is a UI app: opened at the game's identity (G.asGame), or on some
    -- executors UIManager can't load its parts and pet_me failed in under a second
    if not G.asGame(function() FPA:capture_focus(w) end) then return false end
    task.wait(0.8)
    local restored = false
    local function restore()
        if restored then return end
        restored = true
        ph.is_holding_pet_button = false
        rawset(ph, "get_position", nil)
        G.asGame(function() FPA:release_focus() end)
        G.asGame(G.UIM.set_app_visibility, "FocusPetApp", false)
    end
    task.delay(20, restore)                  -- even if this step gets cut short
    local centre, i = Workspace.CurrentCamera.ViewportSize * 0.5, 0
    rawset(ph, "get_position", function()
        i += 1
        return centre + Vector2.new(math.sin(i) * 12, math.cos(i) * 12)
    end)
    ph.is_holding_pet_button = true
    task.spawn(function() G.asGame(function() ph:start_petting("pet_me") end) end)
    waitCleared({ subject }, "pet_me", 10)
    task.wait(0.3)
    restore()
    return not hasNeed(subject, "pet_me")
end

------------------------------------------------------------------------------------------------
-- SIDE JOBS — everything that needs no trip, done while a timed area counts down
------------------------------------------------------------------------------------------------

local function farmPets()
    local out = {}
    if C.PetFarm or Eggs:hatching() then
        for _, u in ipairs(Farm:uniques()) do out[#out + 1] = petSubject(u) end
    end
    return out
end

-- tried (per area visit): a side need that didn't clear isn't tried again on every 1 s tick
-- (that burned food and kept the area's checks waiting) — the main job still gets it after,
-- with its bowls / Hospital fallback. away(): stop the batch as soon as we left the place.
-- busy: subjects seated / in a stroller / holding something right now (left alone); quick:
-- only the instant ones (food, drink, heal items, mysteries) — what runs while another task
-- (a walk, a ride, a seat) is going on.
local function sideJobs(except, tried, away, busy, quick)
    tried = tried or {}
    local function want(s, n)
        return n ~= except and not (busy and busy[s.key]) and hasNeed(s, n) and not table.find(C.Skip, n)
            and not blocked(s, n) and not tried[s.key .. "|" .. n] and not (away and away())
    end
    local function did(s, n)
        if not hasNeed(s, n) then
            succeed(s, n)
            log(("%s %s done (while waiting)"):format(s.kind, n))
        else
            tried[s.key .. "|" .. n] = true
        end
    end
    if C.BabyFarm and team() == "Babies" then
        for _, n in ipairs({ "hungry", "thirsty", "sick" }) do
            if want(BABY, n) then babyEat(n) did(BABY, n) end
        end
    end
    for _, s in ipairs(farmPets()) do
        if want(s, "mystery") then
            -- in an area: an option done right here (the area itself, or a seat it has) wins
            local a, prefer = AREA[except], nil
            if a then
                prefer = { [except] = true }
                for n in pairs(a.room or {}) do prefer[n] = true end
            end
            doMystery(s, prefer)
            did(s, "mystery")
        end
        for _, n in ipairs({ "hungry", "thirsty", "sick" }) do
            if want(s, n) and (n == "sick" or C.PetFood ~= "Free bowls only") then
                feedWithItem(s, n)
                did(s, n)
            end
        end
        if not quick then
            if want(s, "play") then petPlay(s, true) did(s, "play") end
            if want(s, "pet_me") then petMe(s) did(s, "pet_me") end       -- 4.5 s, no moving
        end
    end
    if quick then return end
    -- outdoor areas (beach / park / camp) count by position, so a short walk around the spot
    -- clears walk for every pet at the same time
    local a = AREA[except]
    if a and a.anchor then
        local walkers = {}
        for _, s in ipairs(farmPets()) do
            local _, wish = Pref:of(s, "walk")          -- a leash wish: only petWalk (holding it) clears it
            if want(s, "walk") and not wish and wrapperOf(s.unique) then walkers[#walkers + 1] = s end
        end
        if #walkers > 0 then
            local _, hrp = char()
            local origin = hrp and hrp.Position
            -- stops after 15 s without progress (sum: one pet finishing never looks like a stall)
            moveUntil(function() return anyNeed(walkers, "walk") end, 45, 10, function()
                local sum = 0
                for _, p in ipairs(walkers) do sum += math.min(1, Pref.progress(p, "walk")) end
                return sum
            end)
            for _, s in ipairs(walkers) do did(s, "walk") end
            local _, hrp2, hum = char()                                     -- back to the spot
            if origin and hum then hum:MoveTo(origin) end
        end
    end
end

------------------------------------------------------------------------------------------------
-- AREAS — one trip clears the need for the baby AND every farm pet together
------------------------------------------------------------------------------------------------

local function doArea(need, subjects)
    local a = AREA[need]
    if a.anchor and C.TaskFloor and Floor.model then
        if not goFloor(a.anchor) then return false end       -- the floor above it counts
    else
        if not goTo(a.dest) then return false end
        if a.anchor then tpTo(anchorPos(a.anchor)) end
    end
    setStatus(("%s at %s (≈50 s, %d at once) + small tasks meanwhile"):format(need, a.anchor or a.dest, #subjects))
    -- the area counts down on its own: meanwhile eat, drink, heal, pick mysteries and play
    -- right here. Stand still otherwise: carrying / strolling during an area stopped its
    -- progress for baby and pet (seen live), so walk and ride wait until it's done.
    -- The game's area timer sometimes stops counting mid-way (seen at the Pizza Shop: 24 %
    -- after 70 s, then fine on a retry), so: keep going while progress moves, and if it
    -- stalls 15 s, step out and back in to restart it. Up to 150 s in all.
    local function progress()
        local best, now = 0, Workspace:GetServerTimeNow()
        for _, s in ipairs(subjects) do
            local e = needEntry(s, need)
            if e then
                local p = tonumber(e.progress) or 0
                local rate, ts = tonumber(e.rate) or 0, tonumber(e.rate_timestamp) or -1
                if rate > 0 and ts > 0 then p += rate * math.max(0, now - ts) end
                best = math.max(best, p)
            end
        end
        return best
    end
    local t0, lastP, movedAt, restarts = os.clock(), -1, os.clock(), 0
    local tried = {}
    local function away() return not a.anchor and location() ~= a.dest and not G.IM.entering end
    -- At the same time (asked 2026-10-11: "camping and sleeping at once, school…"): whoever
    -- needs a seat the area has (a.room) uses it here instead of a trip home afterwards — the
    -- campsite's sleeping bags, the beds / bowls inside School, Salon, Cat Café, Pizza Shop.
    -- Only seats that keep the area counting: in the same building, or within 100 studs of the
    -- campsite origin. Everyone at once, one seat each; a seat that didn't clear its need isn't
    -- tried again this visit (the usual job does it after). Food: items first (sideJobs); a
    -- seat here only when items didn't work, or for a pet set to "Free bowls only".
    local origin = a.anchor == "camp" and anchorPos("camp") or nil
    local function roomJobs()
        if not a.room or (a.anchor and not origin) or away() then return end
        if os.clock() + 45 > (S.jobEnd or math.huge) then return end          -- no time for a seat
        local _, hrp = char()
        if not hrp then return end
        local subs = {}
        if C.BabyFarm and team() == "Babies" then subs[#subs + 1] = BABY end
        for _, s in ipairs(farmPets()) do subs[#subs + 1] = s end
        local assign, taken = {}, {}
        for _, s in ipairs(subs) do
            for _, n in ipairs({ "sleepy", "hungry", "thirsty" }) do
                local key = "room|" .. s.key .. "|" .. n
                local food = n == "hungry" or n == "thirsty"
                local foodOk = not food or tried[s.key .. "|" .. n]
                    or (s.kind == "pet" and C.PetFood == "Free bowls only")
                if a.room[n] and n ~= need and foodOk and not tried[key] and hasNeed(s, n)
                   and not table.find(C.Skip, n) and not blocked(s, n) then
                    local model, block = findFurniture(n, teamOf(s), taken, origin or hrp.Position)
                    local inside = block and (origin and (block.Position - origin).Magnitude < 100
                        or (not origin and location() == a.dest and (block.Position - hrp.Position).Magnitude < 400))
                    if model and inside then
                        assign[#assign + 1] = { subject = s, model = model, block = block, need = n, key = key }
                        taken[block] = true
                        break                                                -- one seat each
                    end
                end
            end
        end
        if #assign == 0 then return end
        -- pets only use furniture near their caregiver: everyone within 20 studs of one spot
        local anchor
        for _, x in ipairs(assign) do if x.subject.kind == "pet" then anchor = x.block.Position break end end
        anchor = anchor or assign[1].block.Position
        local near, names = {}, {}
        for _, x in ipairs(assign) do
            if (x.block.Position - anchor).Magnitude <= 20 then
                near[#near + 1] = x
                names[#names + 1] = x.subject.kind .. " " .. x.need
            end
        end
        setStatus(("%s + %s at once (%s)"):format(need, table.concat(names, ", "), a.anchor or a.dest))
        if origin then
            -- from the floor above, down to the bags; a pet left up there is brought along
            tpTo(anchor + Vector3.new(3, -2, 3))
            settle(1.5)
            local _, me2 = char()
            for _, x in ipairs(near) do
                local w = x.subject.kind ~= "baby" and wrapperOf(x.subject.unique)
                local root = w and (w.char.PrimaryPart or w.char:FindFirstChild("HumanoidRootPart"))
                if x.subject.kind ~= "baby" and me2 and (not root or (root.Position - me2.Position).Magnitude > 30) then
                    invoke("ToolAPI/Unequip", x.subject.unique)
                    task.wait(0.3)
                    ensureOut(x.subject.unique)
                end
            end
        end
        useGroup(near, nil, anchor, function(busy) sideJobs(need, tried, away, busy, true) end)
        for _, x in ipairs(near) do
            tried[x.key] = true
            if not hasNeed(x.subject, x.need) then
                succeed(x.subject, x.need)
                log(("%s %s done (during %s)"):format(x.subject.kind, x.need, need))
            end
        end
    end
    while alive() and os.clock() - t0 < 150 do
        if not anyNeed(subjects, need) then break end
        sideJobs(need, tried, away)
        roomJobs()
        -- ended up outside the building (a door touched, a glitch): straight back in
        if away() then
            log(("left the %s by accident — going back in"):format(a.dest))
            goTo(a.dest)
            movedAt = os.clock()
        end
        local p = progress()
        if p > lastP + 0.002 then lastP, movedAt = p, os.clock() end
        if os.clock() - movedAt > 15 and restarts < 3 then
            restarts += 1
            log(("%s stalled at %d%% — stepping out and back in"):format(need, math.floor(p * 100)))
            if a.anchor and C.TaskFloor and Floor.model and restarts == 1 then
                -- the floor above didn't count this time: stand on the ground at the spot
                -- itself (always counts), with the pets brought along
                tpTo(anchorPos(a.anchor))
                settle(2)
                local _, me2 = char()
                for _, s in ipairs(subjects) do
                    local w = s.kind ~= "baby" and wrapperOf(s.unique)
                    local root = w and (w.char.PrimaryPart or w.char:FindFirstChild("HumanoidRootPart"))
                    if s.kind ~= "baby" and me2 and (not root or (root.Position - me2.Position).Magnitude > 30) then
                        invoke("ToolAPI/Unequip", s.unique)      -- left behind: back out next to you
                        task.wait(0.3)
                        ensureOut(s.unique)
                    end
                end
            elseif a.anchor and C.TaskFloor and Floor.model then
                goTo("Neighborhood")
                goTo("MainMap")
                tpTo(anchorPos(a.anchor))
            else
                goTo(a.dest == "MainMap" and "Neighborhood" or "MainMap")
                goTo(a.dest)
                if a.anchor then tpTo(anchorPos(a.anchor)) end
            end
            movedAt = os.clock()
        end
        task.wait(1)
    end
    if anyNeed(subjects, need) then
        log(("%s didn't finish at %s (%d%% after %ds, %d restart(s))"):format(need, a.anchor or a.dest,
            math.floor(progress() * 100), math.floor(os.clock() - t0), restarts))
    end
    return not anyNeed(subjects, need)
end

------------------------------------------------------------------------------------------------
-- BABY
------------------------------------------------------------------------------------------------

Baby = {}

function Baby:become(wantBaby)
    if not G.ready then notify("Loading", "Game data isn't ready yet.") return false end
    local target = wantBaby and "Babies" or "Parents"
    if team() == target then notify("Form", "Already " .. target) return true end
    local ok, res = invoke("TeamAPI/ChooseTeam", target, { dont_respawn = true, source_for_logging = "avatar_editor" })
    task.wait(1.5)
    local now = team()
    log(("team -> %s (%s)"):format(now, tostring(ok and res)))
    notify("Form", now == target and ("You are now " .. target) or ("Refused: " .. tostring(res)))
    return now == target
end

------------------------------------------------------------------------------------------------
-- SHOP — the live catalogue is whatever HotspotsByInterior says a shop sells
------------------------------------------------------------------------------------------------

Shop = { rows = {}, byId = {}, shown = {}, byLabel = {}, confirmAt = 0, autoAt = 0 }

local function currencyName(cur)
    if not cur then return "$" end
    if tostring(cur):find("ticket") then return "tickets" end
    return tostring(cur)
end

local function priceText(r)
    if (tonumber(r.cost) or 0) == 0 then return "free" end    -- priced $0 by the game, e.g. healing apple
    if not r.currency then return "$" .. tostring(r.cost) end
    return tostring(r.cost) .. " " .. currencyName(r.currency)
end

local CAT_LABEL = { food = "Food", toys = "Toys", pets = "Eggs", gifts = "Gifts", strollers = "Strollers",
                    transport = "Vehicles", pet_accessories = "Pet wear", roleplay = "Roleplay",
                    stickers = "Stickers" }
local function catLabel(cat) return CAT_LABEL[cat] or cat end

-- Only what the server sells for bucks / tickets. A shop also DISPLAYS items with no price
-- (Robux pets, signs): buying one of those is a server kick — seen live 2026-09-30, "Vanilla
-- Penguin" (no cost field, shown as "free") -> kicked 0.5 s later. Pets: eggs only.
local function sellable(cat, e)
    if type(e.cost) ~= "number" or e.cost < 0 then return false end
    if cat == "pets" and not e.is_egg then return false end
    return true
end

function Shop:build()
    local rows, cats, byId = {}, {}, {}
    for id, shops in pairs(G.Hot.items or {}) do
        for cat, t in pairs(G.IDB) do
            local e = type(t) == "table" and t[id]
            if type(e) == "table" then
                if sellable(cat, e) then
                    local r = { id = id, cat = cat, name = e.name or id, cost = e.cost,
                                currency = e.currency_id, shop = next(shops) or "?",
                                egg = cat == "pets" and e.is_egg == true }
                    rows[#rows + 1] = r
                    byId[id] = r
                    cats[cat] = true
                end
                break
            end
        end
    end
    local catList = { "All" }
    for c in pairs(cats) do catList[#catList + 1] = catLabel(c) end
    table.sort(catList)
    self.rows, self.byId = rows, byId
    ui(function() UI.DShopCat:Refresh(catList) end)
    self:refresh()
end

function Shop:refresh()
    if not G.ready then return end
    local f = tostring(C.ShopSearch or ""):lower()
    local list = {}
    for _, r in ipairs(self.rows) do
        if (C.ShopCategory == "All" or catLabel(r.cat) == C.ShopCategory or r.cat == C.ShopCategory)
           and (f == "" or r.name:lower():find(f, 1, true) or r.id:lower():find(f, 1, true))
           and (not C.ShopAffordable or self:affordable(r, 0) > 0) then
            list[#list + 1] = r
        end
    end
    table.sort(list, function(a, b)
        if C.ShopSort == "Name A-Z" then return a.name < b.name end
        local ca, cb = tonumber(a.cost) or 0, tonumber(b.cost) or 0
        if ca ~= cb then
            if C.ShopSort == "Most expensive first" then return ca > cb end
            return ca < cb
        end
        return a.name < b.name
    end)
    local labels, map = {}, {}
    for _, r in ipairs(list) do
        local label = ("%s — %s"):format(r.name, priceText(r))
        if map[label] then label = label .. " (" .. r.id .. ")" end
        labels[#labels + 1] = label
        map[label] = r
    end
    self.shown, self.byLabel = list, map
    ui(function() UI.DShopItem:Refresh(labels) end)
    self:details()
end

function Shop:details()
    if not G.ready then return end
    local r = C.ShopItem and self.byLabel[C.ShopItem]
    local text
    if not r then
        text = "Pick an item"
    else
        local e = G.IDB[r.cat] and G.IDB[r.cat][r.id]
        local extra = ""
        if e and e.ailment_to_boost then extra = " · clears " .. tostring(e.ailment_to_boost) end
        if r.egg and e then extra = (" · hatches after %s xp"):format(tostring(e.xp_to_hatch)) end
        text = ("%s — %s\n%s · sold at %s · you own %d · you can buy %d now%s"):format(
            r.name, priceText(r), catLabel(r.cat), tostring(r.shop), self:owned(r), self:affordable(r, 0), extra)
    end
    ui(function() UI.PItem:Set({ Title = "Selected item", Content = text }) end)
end

function Shop:owned(r)
    local d, n = me(), 0
    for _, it in pairs(d and d.inventory[r.cat] or {}) do
        if it.id == r.id then n += 1 end
    end
    return n
end

-- How many of `r` can be bought right now: money (minus a bucks reserve), the game's
-- per-item purchase limit, and the 99-per-purchase cap.
function Shop:affordable(r, reserve)
    local cap = 99
    local okL, plm = pcall(G.CD.get, "purchase_limit_manager")
    local lim = okL and plm and plm.purchase_limits and plm.purchase_limits[r.id]
    if lim then cap = math.min(cap, (tonumber(lim.max_purchases) or 0) - (tonumber(lim.purchases) or 0)) end
    local cost = tonumber(r.cost)
    if not cost or cost <= 0 then return math.max(0, cap) end
    local spendable = balance(r.currency) - (r.currency and 0 or (reserve or 0))
    return math.clamp(math.floor(spendable / cost), 0, math.max(0, cap))
end

function Shop:buy(r, n)
    -- second guard: never ask the server for something it doesn't sell (kick)
    local e = G.IDB[r.cat] and G.IDB[r.cat][r.id]
    if not (e and sellable(r.cat, e)) then
        log("refused to buy " .. tostring(r.id) .. " — not sold for bucks")
        return false, "not for sale"
    end
    n = math.clamp(math.floor(tonumber(n) or 1), 1, 99)
    local before = balance(r.currency)
    local ok, res = invoke("ShopAPI/BuyItem", r.cat, r.id, { buy_count = n })
    task.wait(0.4)
    local spent = before - balance(r.currency)
    local good = ok and (res == "success" or res == true)
    if good then S.bought += n end
    log(("buy %dx %s: %s (-%d %s)"):format(n, r.id, tostring(ok and res or "error"), spent, currencyName(r.currency)))
    return good, res
end

-- n = number, "max" (everything you can afford, 99 per purchase) or nil (the Amount slider).
function Shop:buySelected(n)
    if not G.ready then notify("Shop", "Still loading.") return end
    local r = C.ShopItem and self.byLabel[C.ShopItem]
    if not r then notify("Shop", "Pick an item first.") return end
    local count = n == "max" and self:affordable(r, C.KeepBucks) or (tonumber(n) or C.ShopAmount)
    if count < 1 then notify("Shop", "You can't afford " .. r.name .. " right now.") return end
    local good, res = self:buy(r, count)
    notify("Shop", good and ("Bought %dx %s"):format(count, r.name) or ("Refused: " .. tostring(res)))
    self:details()
end

function Shop:buyAll()
    if not G.ready then notify("Shop", "Still loading.") return end
    if os.clock() - self.confirmAt > 6 then
        self.confirmAt = os.clock()
        notify("Confirm", ("Press again within 6 s to buy %dx of all %d listed items.")
            :format(C.ShopAmount, #self.shown))
        return
    end
    self.confirmAt = 0
    local okN, badN = 0, 0
    for _, r in ipairs(self.shown) do
        if not alive() then break end
        if self:buy(r, C.ShopAmount) then okN += 1 else badN += 1 end
        task.wait(0.25)
    end
    notify("Shop", ("Done: %d bought, %d refused."):format(okN, badN))
    self:refresh()
end

------------------------------------------------------------------------------------------------
-- EGGS — hatch list, egg picker, auto-buy with first call on the bucks
------------------------------------------------------------------------------------------------

Eggs = { hatchLabelToId = {}, buyLabelToId = {}, ready = false, warned = false }

function Eggs:build()
    local ids, owned = {}, {}
    for _, p in ipairs(allPets()) do
        if p.egg then
            ids[p.id] = true
            owned[p.id] = (owned[p.id] or 0) + 1
        end
    end
    for id, r in pairs(Shop.byId) do
        if r.egg then ids[id] = true end
    end
    local hatchLabels, hatchMap, seen, sorted = {}, {}, {}, {}
    for id in pairs(ids) do sorted[#sorted + 1] = id end
    table.sort(sorted, function(a, b) return (owned[a] or 0) > (owned[b] or 0) end)
    for _, id in ipairs(sorted) do
        local db = G.IDB.pets[id]
        local label = (db and db.name) or id
        if seen[label] then label = label .. " (" .. id .. ")" end
        seen[label] = true
        hatchLabels[#hatchLabels + 1] = label
        hatchMap[label] = id
    end
    local buyLabels, buyMap, sold = {}, {}, {}
    for _, r in pairs(Shop.byId) do if r.egg then sold[#sold + 1] = r end end
    table.sort(sold, function(a, b) return (tonumber(a.cost) or 0) < (tonumber(b.cost) or 0) end)
    for _, r in ipairs(sold) do
        local label = ("%s — %s"):format(r.name, priceText(r))
        buyLabels[#buyLabels + 1] = label
        buyMap[label] = r.id
    end
    self.hatchLabelToId, self.buyLabelToId, self.ready = hatchMap, buyMap, true
    ui(function()
        UI.DHatchList:Refresh(hatchLabels)
        UI.DBuyEgg:Refresh(buyLabels)
    end)
end

-- The egg to auto buy; nothing picked = the cheapest egg the shops sell for bucks (before,
-- "Auto buy" with no egg picked silently did nothing).
function Eggs:buyId()
    local id = self.buyLabelToId[C.BuyEgg or ""]
    if id then return id end
    local best, bestCost
    for bid, r in pairs(Shop.byId or {}) do
        local c = tonumber(r.cost)
        if r.egg and not r.currency and c and (not bestCost or c < bestCost) then best, bestCost = bid, c end
    end
    return best
end

-- Egg kinds the farm may hatch; nil = any egg. The egg you auto-buy always counts.
function Eggs:allowed()
    if #C.HatchList == 0 then return nil end
    local set = {}
    for _, label in ipairs(C.HatchList) do
        local id = self.hatchLabelToId[label]
        if id then set[id] = true end
    end
    -- the auto-bought egg counts only when auto buy is on (buyId falls back to the cheapest
    -- egg since v3.3, so this used to add Cracked Eggs to every hatch list)
    local b = C.AutoBuyEggs and self:buyId()
    if b then set[b] = true end
    return set
end

function Eggs:done()
    return C.HatchCount > 0 and S.hatched >= C.HatchCount
end

-- Auto buy eggs means hatching them too (buying eggs nobody hatches did nothing visible).
function Eggs:hatching() return (C.HatchEggs or C.AutoBuyEggs) and not self:done() end

function Eggs:ok(p)
    if not (p and p.egg) then return false end
    local allow = self:allowed()
    return allow == nil or allow[p.id] == true
end

function Eggs:tick()
    if not C.AutoBuyEggs or self:done() then return end
    local id = self:buyId()
    local r = id and Shop.byId[id]
    if not r then return end
    for _, p in ipairs(allPets()) do
        if self:ok(p) then return end          -- still something to hatch
    end
    local n = Shop:affordable(r, C.KeepBucks)
    if n < 1 then
        if not self.warned then
            log("can't afford " .. r.name)
            notify("Eggs", "Not enough to buy " .. r.name)
            self.warned = true
        end
        return
    end
    self.warned = false
    local want = C.HatchCount > 0 and (C.HatchCount - S.hatched) or 3
    n = math.min(n, math.max(1, want), 99)
    setStatus(("Buying %dx %s"):format(n, r.name))
    if Shop:buy(r, n) then
        S.eggsBought += n
        notify("Egg bought", ("%dx %s"):format(n, r.name))
    end
end

function Shop:autoTick()
    if not C.ShopAuto or os.clock() - self.autoAt < 6 then return end
    self.autoAt = os.clock()
    local r = C.ShopItem and self.byLabel[C.ShopItem]
    if not r then return end
    local reserve = C.KeepBucks
    if C.AutoBuyEggs and not Eggs:done() then
        local e = Eggs:buyId() and self.byId[Eggs:buyId()]
        if e and not e.currency then reserve += tonumber(e.cost) or 0 end
    end
    local n = self:affordable(r, reserve)
    if not C.ShopMax then n = math.min(n, C.ShopAmount - self:owned(r)) end
    if n < 1 then return end
    if self:buy(r, n) then notify("Auto buy", ("%dx %s"):format(n, r.name)) end
end

------------------------------------------------------------------------------------------------
-- PET FARM — up to 2 slots; a slot is a pet you chose or "Auto" (rules / eggs)
------------------------------------------------------------------------------------------------

Farm = { slots = {}, wasEgg = {}, readySince = {}, lastKind = {}, lastMark = 0, known = nil, warned = {} }

local function keepGrown() return C.WhenGrown == "Keep farming it (bucks)" end

function Farm:count()
    if C.PetCount ~= "2 pets" then return 1 end
    return math.clamp(maxPets(), 1, 2)
end

function Farm:uniques()
    local out = {}
    for i = 1, 2 do if self.slots[i] then out[#out + 1] = self.slots[i] end end
    return out
end

-- The 2nd pet needs the game's permission (equipped_pets_allowed, from an ACTIVE Pet Handler
-- Pro Certificate / Pets Plus) and the setting; say once which one is missing (2026-10-11:
-- "I have the certificate and it won't equip 2 pets")
function Farm:twoPetsHint()
    if self.hinted then return end
    local want = C.PetCount == "2 pets"
    local can = maxPets() >= 2
    local cert = false
    for _, it in pairs(me() and me().inventory.gifts or {}) do
        if tostring(it.id):find("2x_pet_certificate", 1, true) then cert = true end
    end
    local msg
    if want and not can and cert then
        msg = "A Pet Handler Pro Certificate is in your backpack but not used: use it in the game (Backpack › Gifts) to unlock 2 pets."
    elseif can and not want then
        msg = "This account can have 2 pets out: set \"Pets at once\" to \"As many as the game allows\" (Farm tab)."
    end
    if msg then self.hinted = true log(msg) notify("2 pets", msg) end
end

function Farm:has(u)
    return u ~= nil and (self.slots[1] == u or self.slots[2] == u)
end

-- Session age-up counter for the dashboard: called for the farm pets every second, before a
-- slot changes pet, and around every age potion — one place, so nothing is counted twice
-- and a pet's first age-up isn't lost to a slot switch.
function Farm:seeAge(u)
    S.ageSeen = S.ageSeen or {}
    local p = petByUnique(u)
    if not p or p.egg then return end
    local was = S.ageSeen[u]
    if was and p.age > was then
        S.ageUps += p.age - was
        if p.age >= 6 then S.grown += 1 end
        if Farm.Pen and Farm.Pen.note then Farm.Pen.note(p.name, was, p.age, "farm") end
    end
    S.ageSeen[u] = p.age
end

-- The "Auto" rules for a pet (eggs while hatching).
-- petRules: judge by the pet rules even while hatching (the no-egg-left fallback below).
function Farm:valid(p, petRules)
    if not p then return false end
    if Eggs:hatching() and not petRules then return Eggs:ok(p) end
    if not C.PetFarm or p.egg or p.temp then return false end
    if p.age >= 6 and not keepGrown() then return false end
    local kid = Kinds:idOf(C.PetKind)
    if kid and p.id ~= kid then return false end
    -- Farm tab › "Farm only these kinds" (labels from your own pets; none ticked = every kind)
    if type(C.FarmKinds) == "table" and #C.FarmKinds > 0 then
        local okKind = false
        for _, label in ipairs(C.FarmKinds) do
            if Kinds:idOf(label) == p.id or label == p.id then okKind = true break end
        end
        if not okKind then return false end
    end
    if C.PetVersion == "Regular only" and (p.neon or p.mega) then return false end
    if C.PetVersion == "Neon only" and not p.neon then return false end
    return true
end

function Farm:rank(p, i)
    if C.WhenGrown == "Switch, prioritized kinds first" and #C.PriorityTypes > 0 then
        for n, label in ipairs(C.PriorityTypes) do
            if Kinds:idOf(label) == p.id then return n end
        end
        return 1000
    end
    if C.WhenGrown == "Switch, same kind first" and self.lastKind[i] and p.id == self.lastKind[i] then return 0 end
    return 1
end

-- The pet each slot farms, remembered per account: in getgenv (survives a reload, any
-- executor) and in a small file when the executor has writefile (survives a rejoin).
function Farm:memFile() return "PawifyPetFarm/AdoptMe_farm_" .. LP.Name .. ".json" end

function Farm:memory()
    if self.mem then return self.mem end
    local mem
    pcall(function() mem = getgenv().__PawifyFarmPets and getgenv().__PawifyFarmPets[LP.Name] end)
    if type(mem) ~= "table" then
        pcall(function()
            if isfile and readfile and isfile(self:memFile()) then
                mem = game:GetService("HttpService"):JSONDecode(readfile(self:memFile()))
            end
        end)
    end
    self.mem = type(mem) == "table" and mem or {}
    return self.mem
end

function Farm:remember(i, u)
    local mem = self:memory()
    if mem[tostring(i)] == u then return end
    mem[tostring(i)] = u
    pcall(function()
        local g = getgenv()
        g.__PawifyFarmPets = g.__PawifyFarmPets or {}
        g.__PawifyFarmPets[LP.Name] = mem
    end)
    pcall(function()
        if not writefile then return end
        if makefolder and isfolder and not isfolder("PawifyPetFarm") then makefolder("PawifyPetFarm") end
        writefile(self:memFile(), game:GetService("HttpService"):JSONEncode(mem))
    end)
end

function Farm:pickFor(i, blockedSet)
    -- a pet you picked by hand, while it still has growing to do
    local u = PetList:uniqueOf(C["Pet" .. i])
    if u and C.PetFarm then
        local p = petByUnique(u)
        if p and not blockedSet[u] and not p.egg and (p.age < 6 or keepGrown()) then return p end
        if p and not self.warned[u] then
            self.warned[u] = true
            notify("Pet " .. i, p.name .. (blockedSet[u] and " is in the pet pen or used by the other slot"
                or " is Full Grown") .. " — the slot goes back to Auto")
        end
    end
    local cur = self.slots[i] and petByUnique(self.slots[i])
    -- fresh start (reload, rejoin, farm toggled off and on): carry on with the pet this slot
    -- was farming, else the pet you already have out — never a new one while it's growing
    if not cur and C.StickyPet then
        local mu = self:memory()[tostring(i)]
        local mp = mu and petByUnique(mu)
        if mp and not blockedSet[mu] and self:valid(mp) then cur = mp end
        if not cur then
            for _, eu in ipairs(equippedPets()) do
                local ep = petByUnique(eu)
                if ep and not blockedSet[eu] and self:valid(ep) then cur = ep break end
            end
        end
    end
    if cur and not blockedSet[cur.unique] and PetList:uniqueOf(C["Pet" .. i]) ~= cur.unique and self:valid(cur) then
        return cur
    end
    if cur and not cur.egg then self.lastKind[i] = cur.id end
    local pool = {}
    for _, p in ipairs(allPets()) do
        if not blockedSet[p.unique] and self:valid(p) then pool[#pool + 1] = p end
    end
    -- hatching with no allowed egg owned (all hatched, can't afford one): farm a pet
    -- meanwhile instead of stopping — no needs done means no bucks for the next egg either.
    -- The pet is swapped for an egg on the next ensure after Eggs:tick buys one.
    if not pool[1] and Eggs:hatching() and C.PetFarm then
        if cur and not cur.egg and not blockedSet[cur.unique] and self:valid(cur, true) then return cur end
        for _, p in ipairs(allPets()) do
            if not blockedSet[p.unique] and self:valid(p, true) then pool[#pool + 1] = p end
        end
    end
    local order = C.PetOrder
    table.sort(pool, function(a, b)
        local ra, rb = self:rank(a, i), self:rank(b, i)
        if ra ~= rb then return ra < rb end
        if a.egg and b.egg and a.xp ~= b.xp then return a.xp > b.xp end   -- closest to hatching
        if order == "Rarest first" and a.rarity ~= b.rarity then return a.rarity > b.rarity end
        if a.age ~= b.age then
            if order == "Oldest first" then return a.age > b.age end
            return a.age < b.age
        end
        return a.unique < b.unique
    end)
    return pool[1]
end

-- A farmed egg turned into a pet (or vanished): count it. If it is ready but the hatch
-- animation never confirmed (window hidden…), confirm it ourselves.
function Farm:checkHatch()
    for i = 1, 2 do
        local u = self.slots[i]
        if u and self.wasEgg[i] then
            local cur = petByUnique(u)
            if cur and cur.egg then
                if cur.hatchAt and cur.xp >= cur.hatchAt then
                    self.readySince[i] = self.readySince[i] or os.clock()
                    if os.clock() - self.readySince[i] > 8 and os.clock() - self.lastMark > 15 then
                        self.lastMark = os.clock()
                        local _, hrp = char()
                        fire("PetAPI/MarkHatched", cur.unique, hrp and hrp.CFrame * CFrame.new(0, 0, -4) or CFrame.new())
                        log("egg ready — confirmed the hatch")
                    end
                end
            else
                self.wasEgg[i], self.readySince[i], self.slots[i] = false, nil, nil
                S.hatched += 1
                -- the hatched pet gets a NEW unique: name it by diffing the snapshot
                local name
                for _, q in ipairs(self.known and allPets() or {}) do
                    if not self.known[q.unique] and not q.egg then name = q.name break end
                end
                name = name or "a pet"
                log("egg hatched: " .. name)
                notify("Egg hatched!", name)
                self.known = nil
                if Eggs:done() then
                    ui(function() UI.THatch:Set(false) end)
                    C.HatchEggs = false
                    notify("Hatching done", ("%d eggs hatched."):format(S.hatched))
                end
            end
        end
    end
end

function Farm:ensure()
    self:checkHatch()
    for _, u in ipairs(self:uniques()) do self:seeAge(u) end     -- before any slot changes pet
    local n = self:count()
    local reserved = {}
    for i = 1, n do
        local u = PetList:uniqueOf(C["Pet" .. i])
        if u then reserved[u] = i end
    end
    local taken, list, anyEgg = {}, {}, false
    -- pets sitting in the pet pen are never farmed: equipping one either fails (a dead slot
    -- StickyPet would keep forever) or pulls it out of your pen
    local d = me()
    local pen = d and d.idle_progression_manager and d.idle_progression_manager.active_pets or {}
    for i = 1, n do
        local blockedSet = {}
        for u, j in pairs(reserved) do if j ~= i then blockedSet[u] = true end end
        for u in pairs(taken) do blockedSet[u] = true end
        for u in pairs(pen) do blockedSet[u] = true end
        local p = self:pickFor(i, blockedSet)
        if p then
            if p.unique ~= self.slots[i] then
                self.readySince[i] = nil
                log(("pet %d: %s%s (%s)"):format(i, versionPrefix(p), p.name,
                    p.egg and "egg" or (AGE_NAME[p.age] or p.age)))
            end
            self.slots[i], self.wasEgg[i] = p.unique, p.egg
            self:remember(i, p.unique)
            taken[p.unique] = true
            list[#list + 1] = p.unique
            anyEgg = anyEgg or p.egg
        else
            if self.slots[i] then log(("pet %d: nothing left to farm with these settings"):format(i)) end
            self.slots[i], self.wasEgg[i] = nil, false
        end
    end
    for i = n + 1, 2 do self.slots[i], self.wasEgg[i] = nil, false end
    if anyEgg and not self.known then
        self.known = {}
        for _, q in ipairs(allPets()) do self.known[q.unique] = true end
    elseif not anyEgg then
        self.known = nil
    end
    if #list > 0 then setEquipped(list) end
end

local function farming() return C.PetFarm or Eggs:hatching() end

------------------------------------------------------------------------------------------------
-- JOBS — needs grouped so everyone with the same need is done in one go
------------------------------------------------------------------------------------------------

local function subjects()
    local list = {}
    if C.BabyFarm and team() == "Babies" then list[#list + 1] = BABY end
    if farming() then
        for _, u in ipairs(Farm:uniques()) do list[#list + 1] = petSubject(u) end
    end
    return list
end

local function workable(s, need)
    return RANK[need] and not table.find(C.Skip, need) and not blocked(s, need) and not UNSUPPORTED[need]
end

-- Can this job start without a trip?
local function isHere(need, list, loc)
    local onFloor = C.TaskFloor and Floor:onFloor()
    local a = AREA[need]
    if a then
        if a.anchor then return onFloor end                  -- a short hop along the floor
        return loc == a.dest
    end
    if need == "mystery" or need == "pet_me" then return true end
    local allBaby = true
    for _, s in ipairs(list) do if s.kind ~= "baby" then allBaby = false end end
    if (need == "hungry" or need == "thirsty") and (allBaby or C.PetFood == "Food items first") then
        return true                                          -- eaten right where you stand
    end
    if need == "sick" then return C.AutoBuyFood end         -- the free healing apple
    if need == "play" or need == "walk" or need == "ride" then
        if C.TaskFloor then return onFloor end
        return not C.HomeTasks or loc == "housing"
    end
    if need == "hungry" or need == "thirsty" then
        return not C.HomeTasks or loc == "housing"
    end
    if C.HomeTasks and HOME_KIND[need] then return loc == "housing" end
    return findFurniture(need, teamOf(list[1])) ~= nil
end

local function collectJobs()
    local byNeed, order = {}, {}
    for _, s in ipairs(subjects()) do
        for _, need in ipairs(needsOf(s)) do
            if workable(s, need) then
                if not byNeed[need] then byNeed[need] = {} order[#order + 1] = need end
                table.insert(byNeed[need], s)
            end
        end
    end
    local loc, jobs = location(), {}
    for _, need in ipairs(order) do
        local list = byNeed[need]
        jobs[#jobs + 1] = { need = need, subjects = list, here = isHere(need, list, loc) and 0 or 1 }
    end
    -- Timed areas first: their ~50 s countdown is when every quick need (eat, drink, heal,
    -- play, mystery, walk, ride) gets done too — and sleep / bowls where the area has them, so
    -- of two areas the one covering more of the other needs goes first (sleep at school instead
    -- of a trip home after). Then whatever needs no trip, then the rest.
    local cover = {}
    for _, j in ipairs(jobs) do
        local room, n = AREA[j.need] and AREA[j.need].room, 0
        for _, j2 in ipairs(room and jobs or {}) do
            if j2 ~= j and room[j2.need] then n += #j2.subjects end
        end
        cover[j] = n
    end
    -- a ride goes just before a walk when both are pending: the walk rides along (strollerRide)
    local hasWalk = false
    for _, j in ipairs(jobs) do if j.need == "walk" then hasWalk = true end end
    local function rank(j)
        if j.need == "ride" and hasWalk then return math.min(RANK.ride, RANK.walk - 0.5) end
        return RANK[j.need]
    end
    table.sort(jobs, function(x, y)
        local ax, ay = AREA[x.need] and 0 or 1, AREA[y.need] and 0 or 1
        if ax ~= ay then return ax < ay end
        if cover[x] ~= cover[y] then return cover[x] > cover[y] end
        if x.here ~= y.here then return x.here < y.here end
        return rank(x) < rank(y)
    end)
    return jobs
end

local function doJob(job)
    local need, list = job.need, job.subjects
    local babies, pets = {}, {}
    for _, s in ipairs(list) do
        if s.kind == "baby" then babies[#babies + 1] = s else pets[#pets + 1] = s end
    end
    -- Two tasks at once (asked 2026-10-11): while this job walks, rides or sits, everyone else
    -- does their instant needs (food, drink, heal items, mysteries) — sideJobs' quick mode,
    -- leaving alone whoever is seated / in the stroller / when the baby holds a leash.
    local quickTried = {}
    local function during(busy) sideJobs(need, quickTried, nil, busy, true) end
    if AREA[need] then
        doArea(need, list)
    elseif need == "hungry" or need == "thirsty" or need == "sick" then
        -- baby bites and pet feeding at the same time
        together(babies[1] and function() babyEat(need) end or nil,
                 pets[1] and function() petsEat(pets, need, babies[1] ~= nil) end or nil)
        local rest = {}
        for _, s in ipairs(list) do
            -- a pet wishing for one exact drink / food can't be cleared by a bowl: no tour
            local _, wish = Pref:of(s, need)
            if hasNeed(s, need) and (need == "sick" or (s.kind == "pet" and not wish)) then rest[#rest + 1] = s end
        end
        if #rest > 0 then doFurniture(rest, need, nil, nil, during) end    -- public bowls / the Hospital
    elseif need == "mystery" then
        for _, s in ipairs(pets) do doMystery(s) end
    elseif need == "play" then
        for _, s in ipairs(pets) do petPlay(s) end
    elseif need == "walk" then
        if pets[1] then petWalk(pets, during) end
    elseif need == "ride" then
        -- farm pets that need a walk (and don't wish for a leash) come along on the ride
        local walkers = {}
        for _, s in ipairs(farmPets()) do
            local _, wish = Pref:of(s, "walk")
            local riding = false
            for _, p in ipairs(pets) do if p.key == s.key then riding = true end end
            if not riding and not wish and hasNeed(s, "walk") and not blocked(s, "walk")
               and not table.find(C.Skip, "walk") then
                walkers[#walkers + 1] = s
            end
        end
        if pets[1] then petRide(pets, walkers, during) end
        for _, s in ipairs(walkers) do
            if not hasNeed(s, "walk") then succeed(s, "walk") log(("pet walk done (with ride)")) end
        end
    elseif need == "pet_me" then
        for _, s in ipairs(pets) do petMe(s) end
    else
        doFurniture(list, need, nil, nil, during)
    end
end

local function runJob(job, cap)
    -- areas: up to 150 s + a restart trip; a ride is ~60 s of moving per pet, a walk ~60 s
    local limit = AREA[job.need] and 210 or (job.need == "ride" and 40 + 95 * #job.subjects)
        or (job.need == "walk" and 130) or 100
    if cap and cap < limit then limit = math.max(20, cap) end
    S.jobEnd = os.clock() + limit
    guarded(job.need, limit, doJob, job)
    S.jobEnd = nil
    for _, s in ipairs(job.subjects) do
        if hasNeed(s, job.need) then
            fail(s, job.need, "couldn't clear it")
        else
            succeed(s, job.need)
            log(("%s %s done"):format(s.kind, job.need))
        end
    end
end

------------------------------------------------------------------------------------------------
-- POTIONS — smart targets, the game's own validate() on every use
------------------------------------------------------------------------------------------------

Potion = { at = 0, fedAt = {} }

local function potionVersionOK(p)
    if C.PotionOnly == "Regular pets only" then return not p.neon and not p.mega end
    if C.PotionOnly == "Neon pets only" then return p.neon end
    return true
end

function Potion:owned()
    local d, first, n = me(), {}, {}
    for _, it in pairs(d and d.inventory.food or {}) do
        if not isLocked(it) then
            n[it.id] = (n[it.id] or 0) + 1
            first[it.id] = first[it.id] or it
        end
    end
    return first, n
end

function Potion:total()
    local d, n = me(), 0
    for _, it in pairs(d and d.inventory.food or {}) do
        if it.id == "pet_age_potion" then n += 1 end
    end
    return n
end

-- true / false, or nil when the boost timer can't be read (helper missing after an update):
-- then a 900 s timer per pet stands in, so a stack of potions isn't fed one per tick.
local function boostRunning(p, flag)
    if not G.RMH then return nil end
    local ok, m = pcall(G.RMH.get_timed_multiplier_for_pet, p.item, flag)
    m = ok and tonumber(m)
    if not m then return nil end
    return m > 1
end

-- Why a potion can't go to `p` right now (nil = it can). Shared by the chosen-pet rule and
-- the "nothing done" messages, so the log says exactly what blocks it.
function Potion:unfit(def, p)
    if not p then return "the pet isn't in your inventory any more" end
    if def.kind == "egg" then return (not p.egg) and "it's not an egg" or nil end
    if p.egg then return "it's still an egg" end
    if p.noPotion then return "this pet can't drink potions (" .. tostring(p.name) .. ")" end
    if isLocked(p.item) then return "it's locked in the backpack" end
    if not potionVersionOK(p) then return "\"Only on\" (" .. tostring(C.PotionOnly) .. ") rules it out" end
    if def.kind == "age" then
        if p.age >= 6 then return "it's already Full Grown" end
        if def.rareOnly and p.rarity < 4 then return "the Super potion needs Ultra-Rare or better" end
    elseif def.kind == "boost" then
        if def.flag == "aging" and p.age >= 6 then return "it's already Full Grown" end
    elseif def.kind == "fly" and p.fly then return "it can already fly"
    elseif def.kind == "ride" and p.ride then return "it can already be ridden" end
    return nil
end

-- Is this timed boost already running on p (a 900 s timer stands in when it can't be read)?
function Potion:boostOn(p, def)
    local running = boostRunning(p, def.flag)
    if running == nil then running = os.clock() - (self.fedAt[p.unique .. "|" .. def.flag] or -1e9) < 900 end
    return running
end

-- Age potions: the chosen kinds, or the farm pets, or (old "smart" rule) the pet that
-- completes a neon / mega set first.
function Potion:ageTarget(def)
    local all = allPets()
    local function eligible(p)
        return not p.egg and p.age < 6 and not isLocked(p.item) and potionVersionOK(p)
           and (not def.rareOnly or p.rarity >= 4)
    end
    if C.PotionTarget == "Smart (finish neon sets, then farm pet)" then
        local grown = {}
        for _, p in ipairs(all) do
            if not p.egg and p.age >= 6 and not p.mega then
                local k = p.id .. (p.neon and "|n" or "|r")
                grown[k] = (grown[k] or 0) + 1
            end
        end
        local best
        for _, p in ipairs(all) do
            if eligible(p) and (grown[p.id .. (p.neon and "|n" or "|r")] or 0) >= 3 then
                if not best or p.age > best.age or (p.age == best.age and p.xp > best.xp) then best = p end
            end
        end
        if best then return best, "finishes a neon set" end
    end
    for _, u in ipairs(Farm:uniques()) do
        local p = petByUnique(u)
        if p and eligible(p) then return p, "farm pet" end
    end
    return nil
end

function Potion:targetFor(def)
    -- "Chosen kinds": among the pets of those kinds (any kind when the list is empty), the one
    -- closest to Full Grown first, so potions finish a pet instead of spreading. The Bonus
    -- Bucks / Aging switches of the Farm tab keep going to the farm pet (the farm's own boosts).
    if C.PotionTarget == "Chosen kinds (below)" and not (def.kind == "boost" and not C.Potion) then
        local want, named = {}, 0
        for _, label in ipairs(C.PotionKinds) do
            named += 1
            local id = Kinds:idOf(label)
            if id then want[id] = true end
        end
        if named > 0 and next(want) == nil then return nil, nil, "none of the chosen kinds is a pet you own" end
        local best, reasons, seen = nil, {}, 0
        for _, p in ipairs(allPets()) do
            if named == 0 or want[p.id] then
                seen += 1
                local why = self:unfit(def, p)
                    or (def.kind == "boost" and self:boostOn(p, def) and "that boost is still running")
                    or (blocked({ key = p.unique }, "potion:" .. def.id) and "refused a moment ago, retrying later")
                if why then reasons[why] = (reasons[why] or 0) + 1
                elseif not best or p.age > best.age or (p.age == best.age and (p.xp or 0) > (best.xp or 0)) then best = p end
            end
        end
        if best then return best, "chosen kind" end
        if seen == 0 then return nil, nil, "no pet of the chosen kinds in your inventory" end
        local parts = {}
        for why, n in pairs(reasons) do parts[#parts + 1] = n .. " × " .. why end
        table.sort(parts)
        return nil, nil, ("all %d pets of the chosen kinds are done or unfit: %s"):format(seen, table.concat(parts, ", "))
    end
    if def.kind == "age" then
        local p, why = self:ageTarget(def)
        if p then return p, why end
        -- say why nothing happens (the usual one: the farm pet is an egg or Full Grown)
        local fu = Farm:uniques()[1]
        local fp = fu and petByUnique(fu)
        return nil, nil, fp and ("farm pet " .. fp.name .. ": " .. tostring(self:unfit(def, fp)))
            or "no farm pet out (turn on Auto Farm Pet, or pick kinds under \"Use potions on\")"
    end
    if def.kind == "boost" then
        if not farming() then return nil, nil, "no farm running" end
        -- Bucks and Aging can run together (verified 2026-10-04: Aging accepted while Bucks ran;
        -- a refusal came from the pet being in the shower). Bucks comes first in POTIONS.
        for _, u in ipairs(Farm:uniques()) do
            local p = petByUnique(u)
            local running = p and boostRunning(p, def.flag)
            if running == nil and p then                              -- unreadable: 900 s timer
                if not self.warned then
                    self.warned = true
                    log("potion: can't read boost timers — feeding on a 900 s timer instead")
                end
                running = os.clock() - (self.fedAt[p.unique .. "|" .. def.flag] or -1e9) < 900
            end
            if p and not p.egg and potionVersionOK(p) and not running
               and (def.flag ~= "aging" or p.age < 6) then
                return p, "farm pet"
            end
        end
        return nil
    end
    if def.kind == "egg" then
        if not Eggs:hatching() then return nil end
        for _, u in ipairs(Farm:uniques()) do
            local p = petByUnique(u)
            if p and p.egg and not (p.hatchAt and p.xp >= p.hatchAt) then return p, "farmed egg" end
        end
        return nil
    end
    -- fly / ride: the rarest pet that doesn't have it yet
    local best
    for _, p in ipairs(allPets()) do
        local has = (def.kind == "fly" and p.fly) or (def.kind == "ride" and p.ride)
        if not p.egg and not has and not isLocked(p.item) and potionVersionOK(p) then
            if not best or p.rarity > best.rarity
               or (p.rarity == best.rarity and (p.mega and 2 or p.neon and 1 or 0) > (best.mega and 2 or best.neon and 1 or 0))
               or (p.rarity == best.rarity and p.neon == best.neon and p.mega == best.mega and p.age > best.age) then
                best = p
            end
        end
    end
    return best, "rarest without it"
end

function Potion:give(def, item, pet, why)
    if not ensureOut(pet.unique) then
        fail({ kind = "potion", key = pet.unique }, "potion:" .. def.id,
            pet.name .. " couldn't be equipped (in the pet pen? locked?)")
        return false
    end
    local w = wrapperOf(pet.unique)
    local eff = G.Pots[item.id]
    if eff and type(eff.validate) == "function" then
        local okV, can, msg = pcall(eff.validate, w, pet.item)
        if okV and can == false then
            fail({ kind = "potion", key = pet.unique }, "potion:" .. def.id, tostring(msg))
            return false
        end
    end
    setStatus(("%s -> %s (%s)"):format(def.label, pet.name, why or ""))
    local before = pet.age
    if def.kind == "age" then Farm:seeAge(pet.unique) end           -- starting age for the counter
    local t0 = os.clock()
    local fed = feedPet(pet.unique, item)
    if not fed then
        -- the server refuses a potion sent right after the previous one was drunk (seen
        -- live: every 2nd one at 0.3 s); a second try 1 s later goes through
        task.wait(1)
        fed = feedPet(pet.unique, item)
    end
    if not fed then
        fail({ kind = "potion", key = pet.unique }, "potion:" .. def.id, "server refused " .. item.id)
        return false
    end
    -- one at a time: the next potion only once this one is really drunk (it used to count
    -- the spawn as used and pile a new potion on the ground every tick)
    if not consumed(item, 8) then
        fail({ kind = "potion", key = pet.unique }, "potion:" .. def.id, pet.name .. " didn't drink it (left on the ground)")
        return false
    end
    local after = petByUnique(pet.unique)
    S.potions += 1
    if def.kind == "age" then Farm:seeAge(pet.unique) end
    if def.kind == "boost" then self.fedAt[pet.unique .. "|" .. def.flag] = os.clock() end
    local aged = def.kind == "age" and after and after.age > before
    local msg = ("%s -> %s (%s, %.1f s)"):format(def.label, pet.name,
        aged and ((AGE_NAME[before] or before) .. " -> " .. (AGE_NAME[after.age] or after.age))
            or (after and (AGE_NAME[after.age] or tostring(after.age)) or "?"),
        os.clock() - t0)
    log("potion " .. msg .. " (" .. tostring(why) .. ")")
    if aged then notify("Age up!", pet.name .. " is now " .. (AGE_NAME[after.age] or after.age)) end
    return true
end

-- The Farm tab's two boost switches work on their own, without "Auto use potions": they keep
-- a Bonus Bucks / Bonus Aging potion running on the farm pet (fed only when its boost isn't
-- running — re-feeding a running one just wastes it).
function Potion:tick()
    if not (C.Potion or C.BucksPotion or C.AgingPotion) or os.clock() - self.at < 1 then return end
    self.at = os.clock()
    local first = self:owned()
    local given = 0
    for _, def in ipairs(POTIONS) do
        local item = first[def.id]
        local wanted = (C.Potion and table.find(C.PotionTypes, def.label))
            or (C.BucksPotion and def.id == "pet_bonus_bucks_potion")
            or (C.AgingPotion and def.id == "pet_bonus_aging_potion")
        if item and wanted then
            local pet, why, none = self:targetFor(def)
            if pet and not blocked({ key = pet.unique }, "potion:" .. def.id) then
                -- one potion after another (each confirmed drunk), up to 5 per pass
                while pet and given < 5 and self:give(def, item, pet, why) do
                    given += 1
                    task.wait(1)                    -- the server refuses one sent any sooner
                    first = self:owned()
                    item = first[def.id]
                    if not item then break end
                    pet, why = self:targetFor(def)
                    if pet and blocked({ key = pet.unique }, "potion:" .. def.id) then pet = nil end
                end
                if given > 0 then return end
            elseif not pet and none then
                -- once per reason, so "auto potion does nothing" always has a line in the log
                self.noneWhy = self.noneWhy or {}
                if self.noneWhy[def.id] ~= none then
                    self.noneWhy[def.id] = none
                    log(("potion %s not used — %s"):format(def.label, none))
                end
            end
        end
    end
end

------------------------------------------------------------------------------------------------
-- NEON / MEGA
------------------------------------------------------------------------------------------------

Neon = {}

function Neon:groups()
    local kinds = {}
    for _, label in ipairs(C.NeonKinds) do
        local id = Kinds:idOf(label)
        if id then kinds[id] = true end
    end
    local anyKind = next(kinds) == nil
    local g = {}
    for _, p in ipairs(allPets()) do
        if not p.egg and p.age >= 6 and not p.mega and not Farm:has(p.unique)
           and not isLocked(p.item) and (anyKind or kinds[p.id]) then
            local ver = p.neon and "neon" or "regular"
            if (ver == "regular" and C.Neon) or (ver == "neon" and C.Mega) then
                local k = p.id .. "|" .. ver
                g[k] = g[k] or {}
                table.insert(g[k], p)
            end
        end
    end
    return g
end

function Neon:ready()
    local out = {}
    for k, list in pairs(self:groups()) do
        if #list >= 4 then out[#out + 1] = ("%s %s x%d"):format(list[1].name, k:match("|(.+)$"), #list) end
    end
    table.sort(out)
    return out
end

function Neon:fuse(list)
    local uniques = { list[1].unique, list[2].unique, list[3].unique, list[4].unique }
    local eq = equippedPets()
    for _, u in ipairs(uniques) do
        if table.find(eq, u) then fire("ToolAPI/UnequipAll") task.wait(0.8) break end
    end
    local ok, newU, kind = invoke("PetAPI/DoNeonFusion", uniques)
    if not (ok and newU) and goTo("Cave") then       -- the fusion normally happens in the Neon Cave
        ok, newU, kind = invoke("PetAPI/DoNeonFusion", uniques)
    end
    return ok and newU ~= nil, kind
end

function Neon:tick()
    if not (C.Neon or C.Mega) then return end
    for k, list in pairs(self:groups()) do
        if #list >= 4 and not blocked({ key = k }, "fuse") then
            local mega = list[1].neon
            setStatus(("Fusing 4 %s into %s"):format(list[1].name, mega and "Mega" or "Neon"))
            local ok, kind = self:fuse(list)
            if ok then
                if mega then S.megas += 1 else S.neons += 1 end
                log(("%s made: %s"):format(mega and "MEGA" or "NEON", tostring(kind or list[1].id)))
                notify(mega and "Mega Neon!" or "Neon!", list[1].name)
            else
                fail({ key = k }, "fuse", "fusion refused for " .. list[1].name)
            end
            return   -- inventory changed, regroup next tick
        end
    end
end


------------------------------------------------------------------------------------------------
do
-- AUTO RELEASE — the Pet Recycler NPC (furniture kind pet_recycler) in the Nursery
------------------------------------------------------------------------------------------------

Release = { confirmAt = 0, lastAt = 0, previewAt = 0, preview = "—" }

local RARITY_LABEL = { common = "Common", uncommon = "Uncommon", rare = "Rare",
                       ultra_rare = "Ultra-Rare", legendary = "Legendary" }
local VRANK = { Regular = 1, Neon = 2, Mega = 3 }
local BATCH = 25

local function versionOf(p) return p.mega and "Mega" or (p.neon and "Neon" or "Regular") end

function Release:protected()
    local d, set = me(), {}
    for id in pairs(UI.protectedPets) do set[id]=true end
    if not UI.petMarksReady then for _,p in ipairs(allPets()) do set[p.unique]=true end end
    for _, u in ipairs(equippedPets()) do set[u] = true end
    for _, u in ipairs(Farm:uniques()) do set[u] = true end
    for _, key in ipairs({ "Pet1", "Pet2" }) do
        local u = PetList:uniqueOf(C[key])
        if u then set[u] = true end
    end
    local pen = d and d.idle_progression_manager and d.idle_progression_manager.active_pets
    for u in pairs(pen or {}) do set[u] = true end                  -- keyed BY unique
    local prm = d and d.pet_recycler_manager
    for u in pairs(prm and prm.uniques or {}) do set[u] = true end  -- already pending
    return set
end

function Release:matches(p, protected, kinds)
    local db = G.IDB.pets[p.item.kind or p.id]
    if not db or db.is_egg or db.temporary or db.disallow_recycling then return false end
    local pr = p.item.properties or {}
    if pr.temporary or protected[p.unique] or isLocked(p.item) then return false end
    if C.ReleaseKeepFR and (pr.flyable or pr.rideable) then return false end
    if not table.find(C.ReleaseVersions, versionOf(p)) then return false end
    if #C.ReleaseAges > 0 and not table.find(C.ReleaseAges, AGE_NAME[p.age] or "") then return false end
    if C.ReleaseBy == "Kind" then return kinds[p.id] == true end
    return table.find(C.ReleaseRarities, RARITY_LABEL[db.rarity] or tostring(db.rarity)) ~= nil
end

function Release:candidates()
    if C.ReleaseBy == "Kind" and #C.ReleaseKinds == 0 then return {} end
    if C.ReleaseBy ~= "Kind" and #C.ReleaseRarities == 0 then return {} end
    local kinds = {}
    for _, label in ipairs(C.ReleaseKinds) do
        local id = Kinds:idOf(label)
        if id then kinds[id] = true end
    end
    local protected = self:protected()
    local all = allPets()
    local keep = {}
    if C.ReleaseKeep > 0 then
        local byKind = {}
        for _, p in ipairs(all) do
            if not p.egg then
                byKind[p.id] = byKind[p.id] or {}
                table.insert(byKind[p.id], p)
            end
        end
        for _, list in pairs(byKind) do
            table.sort(list, function(a, b)
                local va, vb = VRANK[versionOf(a)], VRANK[versionOf(b)]
                if va ~= vb then return va > vb end
                return a.age > b.age
            end)
            for i = 1, math.min(C.ReleaseKeep, #list) do keep[list[i].unique] = true end
        end
    end
    local out = {}
    for _, p in ipairs(all) do
        if not keep[p.unique] and self:matches(p, protected, kinds) then out[#out + 1] = p end
    end
    return out
end

function Release:value(p)
    if not G.PRC then return 0 end
    local ok, v = pcall(G.PRC.get_pet_value, p.item)
    return ok and tonumber(v) or 0
end

function Release:summary(list)
    local tickets, byName = 0, {}
    for _, p in ipairs(list) do
        tickets += math.floor(self:value(p))       -- %d in the preview rejects fractions
        byName[p.name] = (byName[p.name] or 0) + 1
    end
    local rows = {}
    for name, n in pairs(byName) do rows[#rows + 1] = { name = name, n = n } end
    table.sort(rows, function(a, b) return a.n > b.n end)
    local top = {}
    for i = 1, math.min(5, #rows) do top[i] = ("%s x%d"):format(rows[i].name, rows[i].n) end
    return tickets, top
end

function Release:recycler()
    local ok, list = pcall(G.FMT.get_furniture_models_list)
    for _, m in ipairs(ok and list or {}) do
        if m.Parent and m:GetAttribute("furniture_kind") == "pet_recycler" then
            local ub = m:FindFirstChild("UseBlocks")
            local block = ub and ub:FindFirstChild("UseBlock")
            if block then return m, block end
        end
    end
    return nil
end

function Release:run(list)
    if #list == 0 then return 0 end
    if not goTo("Nursery") then return 0 end
    local model, block = self:recycler()
    if not model then
        task.wait(2)
        model, block = self:recycler()
    end
    if not model then log("pet recycler not found in the Nursery") return 0 end
    local set, batch, allowed = {}, {}, {}
    for _, p in ipairs(self:candidates()) do allowed[p.unique] = true end
    for _, p in ipairs(list) do
        if allowed[p.unique] and #batch < BATCH then
            set[p.unique] = true
            batch[#batch + 1] = p
        end
    end
    if #batch == 0 then return 0 end
    local tickets = self:summary(batch)
    setStatus(("Releasing %d pets (~%d tickets)"):format(#batch, tickets))
    tpTo(block.Position + Vector3.new(3, -2, 3))
    task.wait(0.4)
    task.spawn(function()
        for id in pairs(set) do if not UI.petMarksReady or UI.protectedPets[id] then return end end
        invoke("HousingAPI/ActivateInteriorFurniture", model:GetAttribute("furniture_unique"),
            block.Name, { uniques = set }, LP.Character)
    end)
    local gone, t0 = 0, os.clock()
    while os.clock() - t0 < 15 do
        gone = 0
        for _, p in ipairs(batch) do
            if not petByUnique(p.unique) then gone += 1 end
        end
        if gone == #batch then break end
        task.wait(0.5)
    end
    unseat()
    S.released = (S.released or 0) + gone
    log(("released %d/%d pets (~%d tickets on the way)"):format(gone, #batch, tickets))
    if gone > 0 then
        notify("Pets released", ("%d pets — ~%d tickets arrive in about a minute"):format(gone, tickets))
    else
        fail({ kind = "release", key = "recycler" }, "release", "the recycler took nothing")
    end
    return gone
end

function Release:collect()
    if os.clock() - (self.collectAt or 0) < 10 then return end
    self.collectAt = os.clock()
    local d = me()
    local saved = d and d.pet_recycler_manager and tonumber(d.pet_recycler_manager.saved_tickets) or 0
    if saved <= 0 then return end
    local ok, res = invoke("PetRecyclerAPI/TicketsCollected")
    if ok and res then
        S.tickets = (S.tickets or 0) + saved
        log(("collected %d recycler tickets"):format(saved))
        notify("Tickets collected", ("+%d recycler tickets"):format(saved))
    end
end

function Release:tick()
    if not C.ReleaseAuto or os.clock() - self.lastAt < 20 then return end
    if blocked({ key = "recycler" }, "release") then return end
    self.lastAt = os.clock()
    local list = self:candidates()
    if #list > 0 then self:run(list) end
end

function Release:manual()
    if not G.ready then notify("Release", "Still loading.") return end
    local list = self:candidates()
    if #list == 0 then notify("Release", "Nothing matches your filters.") return end
    local ids = {}
    for _, p in ipairs(list) do ids[#ids + 1] = p.unique end
    table.sort(ids)
    local signature = table.concat(ids, "|")
    if self.confirmAt == 0 or os.clock() - self.confirmAt > 6 or self.signature ~= signature then
        self.confirmAt, self.signature = os.clock(), signature
        local tickets = self:summary(list)
        notify("Confirm release", ("Press again within 6 s to release %d pets (~%d tickets). "
            .. "This cannot be undone."):format(#list, tickets))
        return
    end
    self.confirmAt = 0
    if Lock.held then notify("Release", "Waiting for the farm to finish its current step…") end
    Lock:run(function()
        while alive() and #list > 0 do
            local ok, n = guarded("release", 60, function() return self:run(list) end)
            if not ok or (n or 0) == 0 then break end
            local remaining = {}
            for _, p in ipairs(list) do if petByUnique(p.unique) then remaining[#remaining + 1] = p end end
            list = remaining
        end
    end)
end

function Release:refreshPreview()
    if os.clock() - self.previewAt < 10 then return self.preview end
    self.previewAt = os.clock()
    local list = self:candidates()
    if #list == 0 then
        self.preview = "nothing with these filters"
    else
        local tickets, top = self:summary(list)
        self.preview = ("%d pets -> ~%d tickets\n%s"):format(#list, tickets, table.concat(top, ", "))
    end
    return self.preview
end

------------------------------------------------------------------------------------------------
-- TRADING LICENSE — the Safety Hub quiz, answered from the quiz's own data
------------------------------------------------------------------------------------------------

License = { running = false }

function License:has()
    if not G.TLH then return false end
    local ok, r = pcall(G.TLH.player_has_trade_license)
    return ok and r == true
end

function License:get()
    if not G.ready then notify("License", "Still loading.") return end
    if self:has() then notify("License", "You already have a trading license.") return end
    if self.running then return end
    self.running = true
    if Lock.held then notify("License", "Waiting for the farm to finish its current step…") end
    Lock:run(function()
        guarded("license", 120, function()
            local rep = G.API:FindFirstChild("TradeAPI/QuizAnswerReported")
            local last
            local conn = rep and rep.OnClientEvent:Connect(function(correct, finished)
                last = { correct = correct, finished = finished }
            end)
            for _ = 1, 3 do
                if self:has() then break end
                if not goTo("TradeLicenseZone") then notify("License", "Couldn't reach the license room.") break end
                task.wait(1.5)
                fire("TradeAPI/BeginQuiz")
                local w = 0
                while not G.CD.get("trade_license_quiz_manager") and w < 8 do w += task.wait(0.25) end
                local done = false
                for _ = 1, 12 do
                    local qm = G.CD.get("trade_license_quiz_manager")
                    local q = qm and qm.quiz and qm.quiz[qm.question_index]
                    if not q then break end
                    setStatus(("License quiz: question %d/%d"):format(qm.question_index, #qm.quiz))
                    last = nil
                    task.wait(1)
                    fire("TradeAPI/AnswerQuizQuestion", q.answer)
                    local t = 0
                    while not last and t < 8 do t += task.wait(0.2) end
                    if not (last and last.correct) then break end
                    if last.finished then done = true break end
                end
                if done then
                    local t = 0
                    while not self:has() and t < 8 do t += task.wait(0.5) end
                    break
                end
            end
            if conn then conn:Disconnect() end
        end)
        if self:has() then
            log("trading license obtained")
            notify("Trading license", "Done — you can trade now.")
        else
            notify("Trading license", "Didn't get it this time — check the log.")
        end
        goBase()
    end)
    self.running = false
end

------------------------------------------------------------------------------------------------
-- PAY — send bucks by buying a player's mannequin outfit (the game caps it at $100)
------------------------------------------------------------------------------------------------

Pay = { confirmAt = 0, autoAt = 0, last = "—" }
local MANNEQUIN_KIND = "mannequins_2024_mannequin"

local function findPlayer(name)
    name = tostring(name or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
    if name == "" then return nil end
    for _, p in ipairs(Players:GetPlayers()) do
        if p.Name:lower() == name then return p end
    end
    return nil
end

-- Mannequins loaded right now that belong to `owner`, best price first.
function Pay:mannequins(owner)
    local out = {}
    for _, fm in ipairs(CollectionService:GetTagged("FurnitureMannequin")) do
        local m = fm:FindFirstChild("Mannequin")
        local o = m and m:FindFirstChild("Owner")
        if m and o and o.Value == owner then
            out[#out + 1] = {
                id = fm:GetAttribute("furniture_unique"), model = fm,
                version = m:GetAttribute("outfit_version"),
                price = tonumber(m:GetAttribute("price")) or 0,
                forSale = m:GetAttribute("for_sale") == true,
            }
        end
    end
    table.sort(out, function(a, b) return a.price > b.price end)
    return out
end

-- The copy you get from a buy blocks buying the same version again: remove it.
function Pay:dropCopy(version)
    local ok, list = pcall(G.CD.get, "outfits")
    for _, o in pairs(ok and list or {}) do
        if type(o) == "table" and o.source_outfit_version == version then
            fire("AvatarAPI/DeleteOutfit", "player", o.name, nil)
            task.wait(0.5)
            return true
        end
    end
    return false
end

-- Pays `owner` up to `amount` bucks. Returns what was spent and why it stopped.
function Pay:send(owner, amount)
    if owner == LP then return 0, "you can't pay yourself" end
    if not goTo("housing", owner) then return 0, "couldn't enter " .. owner.Name .. "'s house" end
    local m, t = nil, 0
    while t < 10 do
        for _, x in ipairs(self:mannequins(owner)) do
            if x.forSale and x.price > 0 then m = x break end
        end
        if m then break end
        t += task.wait(0.5)
    end
    if not m then return 0, owner.Name .. " has no mannequin on sale" end
    local spent, why = 0, "done"
    while alive() and spent + m.price <= amount do
        if bucks() < m.price then why = "out of bucks" break end
        self:dropCopy(m.version)
        setStatus(("Paying %s: $%d / $%d"):format(owner.Name, spent, amount))
        local before = bucks()
        local ok, res = invoke("AvatarAPI/BuyMannequinOutfit", owner, m.id, m.version, m.price)
        task.wait(0.8)
        local paid = before - bucks()
        if not (ok and res) or paid <= 0 then why = "the buy was refused (" .. tostring(ok and res) .. ")" break end
        spent += paid
        S.paid += paid
        self:dropCopy(m.version)
        -- the owner may have changed the outfit or price meanwhile
        local fresh = self:mannequins(owner)
        for _, x in ipairs(fresh) do if x.id == m.id then m = x end end
        if not m.forSale or m.price <= 0 then why = "their mannequin went off sale" break end
        task.wait(0.4)
    end
    if spent + m.price > amount and why == "done" and spent < amount then
        why = ("the rest ($%d) is under one buy ($%d)"):format(amount - spent, m.price)
    end
    return spent, why
end

function Pay:run(amount, selectedOwner)
    local owner = selectedOwner or findPlayer(C.PayTo)
    if not owner then notify("Pay", "\"" .. tostring(C.PayTo) .. "\" isn't in this server.") return end
    local spent, why = 0, "?"
    guarded("pay", 180, function() spent, why = self:send(owner, amount) end)
    self.last = ("Paid %s $%d — %s"):format(owner.Name, spent, why)
    log(self.last)
    notify("Pay", self.last)
end

function Pay:manual()
    if not G.ready then notify("Pay", "Still loading.") return end
    if C.PayAmount <= 0 then notify("Pay", "Set an amount first.") return end
    local owner = findPlayer(C.PayTo)
    if not owner then notify("Pay", "\"" .. tostring(C.PayTo) .. "\" isn't in this server.") return end
    local signature = tostring(owner.UserId) .. ":" .. tostring(C.PayAmount)
    if self.confirmAt == 0 or os.clock() - self.confirmAt > 6 or self.signature ~= signature then
        self.confirmAt, self.signature = os.clock(), signature
        notify("Confirm payment", ("Press again within 6 s to send up to $%d to %s."):format(C.PayAmount, owner.Name))
        return
    end
    self.confirmAt = 0
    if Lock.held then notify("Pay", "Waiting for the farm to finish its current step…") end
    Lock:run(function()
        if self.signature == signature and findPlayer(C.PayTo) == owner and tostring(owner.UserId) .. ":" .. tostring(C.PayAmount) == signature then
            self:run(C.PayAmount, owner)
            goBase()
        end
    end)
end

-- Worker hook: auto pay everything above "Keep for myself", checked every minute.
function Pay:tick()
    if not C.PayAuto or os.clock() - self.autoAt < 60 then return end
    self.autoAt = os.clock()
    local spare = bucks() - C.PayKeep
    if spare < 100 or not findPlayer(C.PayTo) then return end
    self:run(spare)
end

-- Receiving account: every mannequin in YOUR house goes on sale at $100.
function Pay:sellMine()
    if not G.ready then notify("Pay", "Still loading.") return end
    Lock:run(function()
        if not goTo("housing") then notify("Pay", "Couldn't get home.") return end
        task.wait(2)
        local list = self:mannequins(LP)
        if #list == 0 then
            notify("Pay", "No mannequin in your house. Buy one ($750, furniture \"Mannequin\") and place it.")
            return
        end
        local n = 0
        for _, m in ipairs(list) do
            local ub = m.model:FindFirstChild("UseBlocks")
            local block
            for _, b in ipairs(ub and ub:GetChildren() or {}) do
                if b:IsA("BasePart") then block = b break end
            end
            if block and m.id then
                tpTo(block.Position + Vector3.new(3, -2, 3))
                task.wait(0.4)
                invoke("HousingAPI/ActivateFurniture", LP, m.id, block.Name, { set_price = true, price = 100 }, LP.Character)
                task.wait(1.5)
                local fresh = self:mannequins(LP)
                for _, x in ipairs(fresh) do
                    if x.id == m.id and x.forSale and x.price == 100 then n += 1 end
                end
            end
        end
        notify("Pay", n > 0 and ("%d mannequin(s) on sale at $100 — others can pay you now."):format(n)
            or "The game didn't accept the price (outfits with exclusive items can't be sold).")
    end)
end

------------------------------------------------------------------------------------------------
-- TRADE — send pets to a player: N pets per trade, M trades
--
--   TradeAPI/SendTradeRequest(player) → the partner accepts → TradeApp's local state
--   ({current_stage, sender, recipient, sender_offer, recipient_offer}) appears →
--   AddItemToOffer(unique) per pet (18 slots max, SharedConstants.max_trade_offer_slots) →
--   AcceptNegotiation, then ConfirmTrade. Each stage has a lock countdown and pressing during
--   it restarts it (verified on house trades): so wait the lock out, refresh the lock UI, and
--   press every 4 s; the state going away = the trade ended. Our own negotiated/confirmed
--   flags are set optimistically by the client, so they're never trusted.
------------------------------------------------------------------------------------------------

Trade = { running = false, stop = false, confirmAt = 0, last = "—", pets = 0, trades = 0 }
local TRADE_SLOTS = 18

function Trade:app() return G.UIM and G.UIM.apps.TradeApp end

function Trade:state()
    local TA = self:app()
    if not TA then return nil end
    local ok, st = pcall(function() return TA:_get_local_trade_state() end)
    return ok and type(st) == "table" and st or nil
end

-- Pets of the chosen kind you can give: never locked, out, farmed, picked, in the pen or
-- pending release. Youngest first, so the grown ones stay.
function Trade:candidates()
    local kid = Kinds:idOf(C.TradeKind)
    if not kid then return {} end
    local protected = Release:protected()
    local out = {}
    for _, p in ipairs(allPets()) do
        if p.id == kid and not p.egg and not protected[p.unique] and not isLocked(p.item)
           and (C.TradeVersion == "Any" or versionOf(p) == C.TradeVersion) then
            out[#out + 1] = p
        end
    end
    table.sort(out, function(a, b)
        if a.age ~= b.age then return a.age < b.age end
        return a.unique < b.unique
    end)
    return out
end

-- One trade with `partner` giving `batch`. Returns how many pets actually left you.
function Trade:matchesPartner(st, partner)
    if not st then return false end
    local function matches(v, player)
        return v == player or v == player.UserId or v == tostring(player.UserId) or v == player.Name
    end
    return (matches(st.sender, LP) and matches(st.recipient, partner)) or (matches(st.recipient, LP) and matches(st.sender, partner))
end

function Trade:once(partner, batch)
    if self:state() then return 0, "finish your open trade first" end
    fire("TradeAPI/SendTradeRequest", partner)
    setStatus(("Trade: waiting for %s to accept"):format(partner.Name))
    local t0 = os.clock()
    while not self:state() and os.clock() - t0 < 30 and not self.stop do task.wait(0.5) end
    if not self:matchesPartner(self:state(), partner) then return 0, "expected trade partner not verified" end
    setStatus(("Trade: adding %d pet(s)"):format(#batch))
    for _, p in ipairs(batch) do
        if self.stop or not alive() or not self:matchesPartner(self:state(), partner) then break end
        if not UI.petMarksReady or UI.protectedPets[p.unique] then fire("TradeAPI/DeclineTrade"); return 0,"protected pet" end
        fire("TradeAPI/AddItemToOffer", p.unique)
        task.wait(0.35)
    end
    task.wait(5.5)                                   -- sit out the negotiation lock first
    local t1 = os.clock()
    while alive() and self:state() and not self.stop and os.clock() - t1 < 120 do
        local st = self:state()
        if not self:matchesPartner(st, partner) then return 0, "trade partner changed" end
        for _,p in ipairs(batch) do if not UI.petMarksReady or UI.protectedPets[p.unique] then fire("TradeAPI/DeclineTrade"); return 0,"protected pet" end end
        local TA = self:app()
        G.asGame(function() TA:_refresh_lock_related_ui() end)
        if st.current_stage == "confirmation" then
            setStatus("Trade: confirming")
            fire("TradeAPI/ConfirmTrade")
        else
            setStatus("Trade: accepting (waiting for " .. partner.Name .. ")")
            fire("TradeAPI/AcceptNegotiation")
        end
        task.wait(4)
    end
    if self:matchesPartner(self:state(), partner) then
        fire("TradeAPI/DeclineTrade")
        return 0, self.stop and "stopped" or "the trade didn't finish in 2 min"
    end
    task.wait(1.5)
    local gone = 0
    for _, p in ipairs(batch) do if not petByUnique(p.unique) then gone += 1 end end
    return gone, gone > 0 and "done" or "the trade was cancelled"
end

function Trade:run(selectedPartner)
    local partner = selectedPartner or findPlayer(C.TradeTo)
    if not partner or partner == LP then return "\"" .. tostring(C.TradeTo) .. "\" isn't in this server" end
    if not License:has() then return "you need a trading license first (button above)" end
    local per = math.clamp(math.floor(C.TradePer or 1), 1, TRADE_SLOTS)
    local why = "done"
    for n = 1, math.max(1, C.TradeTimes or 1) do
        if self.stop or not alive() or findPlayer(C.TradeTo) ~= partner or self.signature ~= table.concat({tostring(partner.UserId), tostring(C.TradeKind), C.TradeVersion, tostring(C.TradePer), tostring(C.TradeTimes)}, ":") then why = "stopped" break end
        local list = self:candidates()
        if #list == 0 then why = "no more matching pets" break end
        local batch = {}
        for i = 1, math.min(per, #list) do batch[i] = list[i] end
        local gone, res = self:once(partner, batch)
        self.pets += gone
        if gone > 0 then self.trades += 1 end
        self.last = ("Trade %d/%d with %s: %d pet(s) — %s"):format(n, C.TradeTimes, partner.Name, gone, res)
        log(self.last)
        if gone == 0 then why = res break end
        task.wait(3)
    end
    return why
end

function Trade:manual()
    if not G.ready then notify("Trade", "Still loading.") return end
    if self.running then notify("Trade", "Already trading — press Stop first.") return end
    local partner = findPlayer(C.TradeTo)
    if not partner then notify("Trade", "\"" .. tostring(C.TradeTo) .. "\" isn't in this server.") return end
    local have = #self:candidates()
    if have == 0 then notify("Trade", "No matching pet to give (pick a pet and version).") return end
    local total = math.min(have, (C.TradePer or 1) * (C.TradeTimes or 1))
    local signature = table.concat({tostring(partner.UserId), tostring(C.TradeKind), C.TradeVersion, tostring(C.TradePer), tostring(C.TradeTimes)}, ":")
    if self.confirmAt == 0 or os.clock() - self.confirmAt > 6 or self.signature ~= signature then
        self.confirmAt, self.signature = os.clock(), signature
        notify("Confirm trade", ("Press again within 6 s to give %s up to %d x %s in %d trade(s). This can't be undone.")
            :format(partner.Name, total, tostring(C.TradeKind), C.TradeTimes))
        return
    end
    self.confirmAt, self.running, self.stop = 0, true, false
    if Lock.held then notify("Trade", "Waiting for the farm to finish its current step…") end
    Lock:run(function()
        local why = "?"
        if signature ~= table.concat({tostring(partner.UserId), tostring(C.TradeKind), C.TradeVersion, tostring(C.TradePer), tostring(C.TradeTimes)}, ":") or findPlayer(C.TradeTo) ~= partner then return end
        guarded("trade", 60 + 150 * math.max(1, C.TradeTimes or 1), function() why = self:run(partner) end)
        notify("Trade", ("Gave %d pet(s) in %d trade(s) — %s"):format(self.pets, self.trades, tostring(why)))
    end)
    self.running = false
end

-- Trade off: the game's own setting, SettingsAPI/SetSetting("trade_requests", index) —
-- 1 Everyone, 2 Friends, 3 No One (SettingsDB dropdown values are indexes).
function Trade:applyOff()
    fire("SettingsAPI/SetSetting", "trade_requests", C.TradeOff and 3 or 1)
    log("trade requests: " .. (C.TradeOff and "nobody" or "everyone"))
end

    Pay.findPlayer = findPlayer
end

-- POPUPS — the $10 playtime cheque, promo windows, the age-up banner, party prompts
--
--   The cheque (PlaytimePayoutsApp) is what CASH OUT does: PayAPI/Collect, and with "do not
--   show again" ticked PayAPI/DisablePopups — after which the game banks every payout by
--   itself (PlaytimePayoutsClientService). Verified: +$10, window gone.
------------------------------------------------------------------------------------------------

Popups = { patched = false }
local PROMO_APPS = { "EventPopupApp", "MerchPopUpApp", "NewSpotlightApp", "SubscriptionsPopUpApp",
                     "ExperimentalNewsApp", "PartyInvitationApp" }

local function appOpen(name)
    local ok, closed = pcall(G.UIM.is_closed, { name })
    return ok and closed == false
end

function Popups:patch(on)
    local DA=G.UIM and G.UIM.apps.DialogApp
    if not DA then return end
    if on and not self.patched then
        local orig=DA.dialog
        self.own=rawget(DA,"dialog")
        DA.dialog=function(this,opts,...)
            if alive() and C.NoPopups and type(opts)=="table" then
                local text=tostring(opts.text or ""):lower()
                if text:find("adoption party",1,true) or opts.dialog_type=="FriendAfterTradeDialog" then return opts.left or "No" end
            end
            return orig(this,opts,...)
        end
        self.patched=true
    elseif not on and self.patched then
        rawset(DA,"dialog",self.own)
        self.patched=false
    end
end

function Popups:apply()
    if C.NoPopups then
        fire("PayAPI/Collect")              -- bank a cheque already waiting
        fire("PayAPI/DisablePopups")        -- and let the game bank the next ones silently
    end
    self:patch(true)                        -- each hook checks its own option when it fires
    self:tick()
end

-- Screens that stop FocusPetApp from opening (its can_display() is false while they're up),
-- so pet_me fails after a minigame. The results screen closes the way its NICE! button
-- does (close_display), the rest are hidden.
Popups.BLOCKERS = { "MinigameNewsPaperApp", "JackboxRewardApp" }
function Popups:clearBlockers()
    if not G.UIM then return end
    local RA = G.UIM.apps.MinigameRewardsApp
    if RA and appOpen("MinigameRewardsApp") then
        G.asGame(function() RA:close_display() end)
        task.delay(1.5, function()
            if appOpen("MinigameRewardsApp") then G.asGame(G.UIM.set_app_visibility, "MinigameRewardsApp", false) end
        end)
    end
    for _, name in ipairs(Popups.BLOCKERS) do
        if appOpen(name) then G.asGame(G.UIM.set_app_visibility, name, false) end
    end
end

-- Every second from the status loop.
function Popups:tick()
    if not G.UIM then return end
    if C.NoPopups then self:clearBlockers() end
    if not C.NoPopups then return end
    if appOpen("PlaytimePayoutsApp") then
        G.asGame(G.UIM.set_app_visibility, "PlaytimePayoutsApp", false)
        fire("PayAPI/Collect")
        fire("PayAPI/DisablePopups")
    end
    for _, name in ipairs(PROMO_APPS) do
        if appOpen(name) then G.asGame(G.UIM.set_app_visibility, name, false) end
    end
    -- the big "Pre-Teen" / "Full Grown" banner is a SurfaceGui on a Part in PlayerGui
    local part = LP.PlayerGui:FindFirstChild("Part")
    local sg = part and part:FindFirstChildWhichIsA("SurfaceGui")
    if sg and sg.Enabled and sg:FindFirstChild("AgeBar", true) then sg.Enabled = false end
end


-- Teleport tab: any place in one tap. dest = an interior (the game's own door trip), spot =
-- a TeleportLocations marker on the main map (instant TP). Holds the lock like any manual
-- button, never during a minigame round, and pauses the farm for 3 min (Teleport tab toggle)
-- so the next task doesn't walk you straight back.
function Floor.teleport(dest, spot, label)

    Lock:run(function()
        setStatus("Teleport: " .. tostring(label))
        S.tpPauseUntil = C.TpPause and (os.clock() + 180) or nil
        local ok = true
        if dest then ok = goTo(dest) end
        if ok and spot then
            if location() ~= "MainMap" then ok = goTo("MainMap") end
            local tl = Workspace:FindFirstChild("StaticMap") and Workspace.StaticMap:FindFirstChild("TeleportLocations")
            local p = tl and tl:FindFirstChild(spot)
            if ok and p then tpTo(p.Position) elseif ok then ok = false end
        end
        log(("teleport to %s: %s"):format((tostring(label):gsub("^%S+%s+", "")), ok and "done" or "failed"))
        if not ok then notify("Teleport", "Couldn't get there — try again in a moment.") end
    end)
end


------------------------------------------------------------------------------------------------
-- PET PEN — claims its XP, keeps it full, logs every age-up (asked 2026-10-11)
--
--   IdleProgressionAPI, read live 2026-10-11: 4 places (CloudValues idle_progression
--   maxTotalPets) + 1 with the "pet_pen_extra_slot" gamepass. A pet in the pen earns 200 XP/h,
--   +600/h while you're online; a Full Grown earns nothing (maxAgePetsEarnXP false). A claim —
--   CommitAllProgression(true), what the game's own level-up screen sends — moves each pet by at
--   most ONE age and drops the XP past it, so it is claimed as soon as a pet can age
--   (age_up_pending) instead of piling up, and every 20 min anyway for the pen's bucks.
--   AddPet(unique) / RemovePet(unique) fill and empty a place.
--   Settings: PenClaim (on by default), AutoPen (Full Grown out, free places filled: PenPriority
--   kinds first, then the rarest and the closest to Full Grown; never PenExclude kinds, the
--   farm's pets, pets out with you or locked ones; eggs only with PenEggs). Every age-up — pen
--   or farm — goes to the board's age-up feed (stats.feed) and the log.
------------------------------------------------------------------------------------------------

do
    local Pen = { at = 0, claimAt = 0, feed = {}, cap = 4, claims = 0, refused = {} }
    Farm.Pen = Pen

    -- a line in the board's age-up feed, newest first (a / b: ages 1-6, 0 = egg)
    function Pen.note(name, from, to, src)
        table.insert(Pen.feed, 1, { t = os.time(), n = tostring(name), a = from, b = to, s = src })
        while #Pen.feed > 25 do table.remove(Pen.feed) end
    end

    function Pen:manager()
        local d = me()
        return d and d.idle_progression_manager
    end

    function Pen:active()
        local ipm = self:manager()
        return ipm and type(ipm.active_pets) == "table" and ipm.active_pets or {}
    end

    -- places: the cloud value + every extra-slot gamepass you own (game code: at its identity)
    function Pen:capacity()
        if os.clock() - (self.capAt or -1e9) < 300 then return self.cap end
        self.capAt = os.clock()
        local ok, n = G.asGame(function()
            local CV = G.load("CloudValues")
            local base = tonumber(CV:getValue("idle_progression", "maxTotalPets")) or 4
            local ids = CV:getValue("idle_progression", "extraSlotGamepassIds")
            local okG, GH = pcall(G.load, "ClientGamepassHelper")
            local extra = 0
            for _, id in ipairs(type(ids) == "table" and ids or {}) do
                if okG and GH.owns_gamepass(id) then extra += 1 end
            end
            return base + extra
        end)
        if ok and tonumber(n) then self.cap = tonumber(n) end
        return self.cap
    end

    local function listed(list, p)
        for i, label in ipairs(type(list) == "table" and list or {}) do
            if Kinds:idOf(label) == p.id or label == p.id or label == p.name then return i end
        end
        return nil
    end

    -- who may go in, best first: PenPriority order, pets before eggs, rarest, closest to grown
    function Pen:candidates(active)
        local out, busy = {}, {}
        for _, u in ipairs(Farm:uniques()) do busy[u] = true end
        for _, u in ipairs(equippedPets()) do busy[u] = true end
        for _, p in ipairs(allPets()) do
            if not active[p.unique] and not busy[p.unique] and not p.temp and (p.egg or p.age < 6)
               and (not p.egg or C.PenEggs) and not isLocked(p.item) and not listed(C.PenExclude, p)
               and os.clock() - (self.refused[p.unique] or -1e9) > 600 then
                out[#out + 1] = p
            end
        end
        table.sort(out, function(a, b)
            local pa, pb = listed(C.PenPriority, a) or 1000, listed(C.PenPriority, b) or 1000
            if pa ~= pb then return pa < pb end
            if a.egg ~= b.egg then return not a.egg end
            if a.rarity ~= b.rarity then return a.rarity > b.rarity end
            if a.age ~= b.age then return a.age > b.age end
            return tostring(a.unique) < tostring(b.unique)
        end)
        return out
    end

    -- ages before the claim, compared after: every step goes to the feed, the log and the
    -- session's age-up count (pen pets aren't farm pets: nothing counted twice)
    function Pen:claim()
        local before = {}
        for u in pairs(self:active()) do before[u] = petByUnique(u) end
        fire("IdleProgressionAPI/CommitAllProgression", true)
        self.claimAt, self.claims = os.clock(), self.claims + 1
        task.wait(2)
        local ups = 0
        for u, was in pairs(before) do
            local p = petByUnique(u)
            if p and not p.egg and not was.egg and p.age > was.age then
                ups += 1
                Pen.note(p.name, was.age, p.age, "pen")
                log(("pet pen: %s %s → %s"):format(p.name, AGE_NAME[was.age] or "?", AGE_NAME[p.age] or "?"))
                S.ageUps += p.age - was.age
                if p.age >= 6 then S.grown += 1 end
            elseif was.egg and (not p or not p.egg) then
                ups += 1
                Pen.note(was.name, 0, 1, "pen")
                log("pet pen: " .. was.name .. " hatched")
            end
        end
        return ups
    end

    -- Full Grown pets out (they earn nothing there), the free places filled
    function Pen:fill()
        local n = 0
        for u in pairs(self:active()) do
            local p = petByUnique(u)
            if p and not p.egg and p.age >= 6 then
                fire("IdleProgressionAPI/RemovePet", u)
                log("pet pen: " .. p.name .. " is Full Grown — taken out")
                task.wait(0.6)
            else
                n += 1
            end
        end
        local cap = self:capacity()
        if n >= cap then return end
        for _, p in ipairs(self:candidates(self:active())) do
            if n >= cap or not alive() then break end
            fire("IdleProgressionAPI/AddPet", p.unique)
            local t = 0
            while not self:active()[p.unique] and t < 3 do t += task.wait(0.25) end
            if self:active()[p.unique] then
                n += 1
                log(("pet pen: %s put in (%s)"):format(p.name, p.egg and "egg" or (AGE_NAME[p.age] or "?")))
            else
                self.refused[p.unique] = os.clock()            -- not taken: leave it 10 min
            end
        end
    end

    -- every 30 s from the worker
    function Pen:tick()
        if not (C.PenClaim or C.AutoPen) or os.clock() - self.at < 30 then return end
        self.at = os.clock()
        local ipm = self:manager()
        if not ipm then return end
        if C.PenClaim and next(self:active()) and (ipm.age_up_pending or os.clock() - self.claimAt > 1200) then
            self:claim()
        end
        if C.AutoPen then self:fill() end
    end

    -- each pen pet's way to its next age (committed xp + what the pen earned since, through the
    -- game's own calculator) for the board's progress bars
    function Pen:details()
        local ipm = self:manager()
        local active = ipm and type(ipm.active_pets) == "table" and ipm.active_pets or {}
        if not next(active) then return {} end
        if not self.calc then
            local okC, Calc = pcall(require, RS.new.modules.IdleProgression.IdleProgressionCalculator)
            local okD, PDB = pcall(G.load, "PetProgressionDB")
            self.calc = { okC and Calc or nil, okD and PDB or nil }
        end
        local Calc, PDB = self.calc[1], self.calc[2]
        local now, out = Workspace:GetServerTimeNow(), {}
        for u, meta in pairs(active) do
            local p = petByUnique(u)
            if p then
                local row = { n = p.name, id = p.id, a = p.egg and 0 or p.age, x = p.xp }
                if p.neon then row.neon = true end
                if p.mega then row.mega = true end
                if Calc and type(meta) == "table" then
                    local ok, got = G.asGame(Calc.get_xp, now, meta, ipm.online_periods or {}, ipm.last_login or now)
                    if ok and tonumber(got) then row.x = math.floor(p.xp + tonumber(got)) end
                end
                if p.egg then
                    row.need = p.hatchAt
                elseif p.age < 6 and PDB then
                    local ok, per = G.asGame(PDB.get_xp_per_age, G.IDB.pets[p.id])
                    if ok and type(per) == "table" then row.need = tonumber(per[p.age]) end
                end
                out[#out + 1] = row
            end
        end
        table.sort(out, function(x, y) return x.n < y.n end)
        return out
    end
end

Saver = {last=nil}
function Saver:file() return "PawifyPetFarm/rayfield_settings_" .. LP.Name:gsub("[^%w_]", "") .. ".json" end
function Saver:save()
    if not (writefile and makefolder and isfolder) then return end
    local t={SaveSettings=C.SaveSettings}
    if C.SaveSettings then
        for flag,handle in pairs(UI.flags) do
            if handle.Get then t[flag]=handle:Get() end
        end
    end
    local hs=game:GetService("HttpService")
    local ok,body=pcall(hs.JSONEncode,hs,t)
    if not ok or body==self.last then return end
    local wrote=pcall(function()
        if not isfolder("PawifyPetFarm") then makefolder("PawifyPetFarm") end
        writefile(self:file(),body)
    end)
    if wrote then self.last=body end
end
function Saver:load()
    if not (readfile and isfile) then return end
    local ok,body=pcall(function() if isfile(self:file()) then return readfile(self:file()) end end)
    if not ok or type(body)~="string" then return end
    local hs=game:GetService("HttpService")
    local good,t=pcall(hs.JSONDecode,hs,body)
    if not good or type(t)~="table" then return end
    self.last=body
    local done=false
    ui(function()
        for flag,handle in pairs(UI.flags) do
            if t[flag]~=nil and (t.SaveSettings~=false or flag=="SaveSettings") then
                local v=t[flag]
                local current=handle:Get()
                if ({ReleaseAuto=true,PayAuto=true,ShopAuto=true,AutoBuyEggs=true,Neon=true,Mega=true,Potion=true,BucksPotion=true,AgingPotion=true,AutoBuyFood=true,PrefBuy=true,PenEggs=true})[flag] then v = false end
                if flag == "Theme" then v = {"Midnight"} end
                if type(v)==type(current) then pcall(handle.Set,handle,v) end
            end
        end
        if UI.restoreV15Category then UI.restoreV15Category() end
        done=true
    end)
    local untilAt=os.clock()+2
    while alive() and not done and os.clock()<untilAt do task.wait() end
end
function UI.refreshProfiles(show)
    if type(listfiles)~="function" or type(isfolder)~="function" then
        if show then notify("Configs","File listing unavailable. Enter a saved profile name manually.") end
        return
    end
    local ok, files=pcall(function() return isfolder("PawifyPetFarm") and listfiles("PawifyPetFarm") or {} end)
    if not ok or type(files)~="table" then if show then notify("Configs","Could not list profiles.") end; return end
    local names,seen={},{}
    local prefix="profile_"..tostring(LP.UserId).."_"
    for _,path in ipairs(files) do
        local base=tostring(path):gsub("\\","/"):match("([^/]+)$") or ""
        local name=base:sub(1,#prefix)==prefix and base:sub(#prefix+1):match("^([%w_ %-]+)%.json$")
        if name and #name<=48 and not seen[name] then seen[name]=true; names[#names+1]=name end
    end
    table.sort(names)
    UI.ProfileList:Refresh(names,true)
    if show then notify("Configs",tostring(#names).." local profiles found.") end
end
function UI.profile(mode)
    local name=tostring(UI.profileName or ""):match("^%s*(.-)%s*$")
    if name=="" or #name>48 or not name:match("^[%w_ %-]+$") then notify("Configs","Choose a name using letters, numbers, spaces or hyphens."); return end
    local path="PawifyPetFarm/profile_"..tostring(LP.UserId).."_"..name..".json"
    if mode=="delete" then
        if UI.deleteName~=name or os.clock()>(UI.deleteUntil or 0) then
            UI.deleteName=name; UI.deleteUntil=os.clock()+8
            notify("Configs","Press Delete again within 8 seconds to remove "..name.."."); return
        end
        UI.deleteName=nil; UI.deleteUntil=nil
        local ok,err=pcall(function()
            assert(type(delfile)=="function" and type(isfile)=="function","Delete unavailable")
            assert(isfile(path),"Config not found")
            delfile(path)
        end)
        notify("Configs",ok and "Profile deleted." or tostring(err))
        if ok then UI.refreshProfiles(false) end
        return
    end
    local hs=game:GetService("HttpService")
    local unsafe={ReleaseAuto=true,PayAuto=true,TradeTo=true,PayTo=true,ShopAuto=true,AutoBuyEggs=true,Neon=true,Mega=true,Potion=true,BucksPotion=true,AgingPotion=true,AutoBuyFood=true,PrefBuy=true,PenEggs=true}
    local ok,err=pcall(function()
        if mode=="save" then
            assert(writefile and isfolder and makefolder,"File API unavailable")
            if not isfolder("PawifyPetFarm") then makefolder("PawifyPetFarm") end
            local data={}
            for k,h in pairs(UI.flags) do if not unsafe[k] and h.Get then data[k]=h:Get() end end
            writefile(path,hs:JSONEncode(data))
        else
            assert(readfile and isfile and isfile(path),"Config not found")
            local data=hs:JSONDecode(readfile(path)); assert(type(data)=="table","Invalid config")
            for k,h in pairs(UI.flags) do
                local value=data[k]
                if not unsafe[k] and value~=nil and h.Get and type(value)==type(h:Get()) then h:Set(value) end
            end
            for _,k in ipairs({"ReleaseAuto","PayAuto"}) do if UI.flags[k] then UI.flags[k]:Set(false) end end
        end
    end)
    notify("Configs",ok and (mode=="save" and "Saved locally." or "Loaded local config.") or tostring(err))
    if ok and mode=="save" then UI.refreshProfiles(false) end
end
function Saver:start()
    task.spawn(function()
        while alive() do
            task.wait(5)
            if alive() then ui(function() pcall(self.save,self) end) end
        end
    end)
end

------------------------------------------------------------------------------------------------
-- CROWD — other players out of the world in public servers (less lag at 3–5 FPS)
--
--   Characters live in workspace.PlayerCharacters, every pet in workspace.Pets; a pet's
--   owner is CharWrapperClient.get(model).player. Other players' characters and pets are
--   parented to nil on this client only — nothing goes to the server, and turning the option
--   off (or closing the hub) puts back the ones still in the game. Verified 2026-10-04: no
--   errors, and the game doesn't put them back itself; a respawn or a newly streamed pet
--   is caught on the next 1 s sweep. Your own pets are never touched.
------------------------------------------------------------------------------------------------

Crowd = { hidden = {} }

-- Public server or private (VIP)? game.PrivateServerId reads "" on the client now ("cannot be
-- checked on the client", seen 2026-10-11), so the old test called every VIP "public" and a
-- stuck account was hopped out of its VIP into a public server. Adopt Me's own client checks:
-- ReplicatedStorage.PlaceSubtype = "private" (ThemedServersHelper.is_private_server) and
-- ClientData is_vip_server (ServerType). Read once the answer is known; never touches the
-- PrivateServer properties (each read logs a warning).
function Crowd:public()
    if self.isPublic ~= nil then return self.isPublic end
    local ps = game:GetService("ReplicatedStorage"):FindFirstChild("PlaceSubtype")
    local sub = ps and tostring(ps.Value) or ""
    local okV, vip = pcall(function() return G.CD and G.CD.get("is_vip_server") end)
    if sub == "private" or (okV and vip == true) then
        self.isPublic = false
    elseif sub ~= "" then
        self.isPublic = true
    else
        return true                                 -- not replicated yet: ask again next time
    end
    return self.isPublic
end

-- Last resort when the client itself is broken (seen live 2026-10-04: RequestStreamAroundAsync
-- stopped answering for good, the game's trip lock kept jamming, and the server placed the
-- character somewhere else — "too_far" right next to the cat): hop to a fresh public server
-- workspace). Private servers can't be rejoined by script (Unauthorized), so only a notice.
-- still (optional): returns true while the problem is still there; checked again after the
-- wait, so a client that recovered meanwhile doesn't hop for nothing.
function Crowd:rejoin(why, still)
    if self.rejoining or not C.AutoRejoin or not alive() then return end
    if not self:public() then
        -- a private server can't be rejoined by script (Unauthorized): repair in place instead —
        -- the game's trip lock, when a trip is what hangs (at most once a minute; it calls back here)
        if G.IM and G.IM.entering and os.clock() - (self.unstuckAt or 0) > 60 then
            self.unstuckAt = os.clock()
            log("stuck in a private server (" .. why .. ") — freeing the trip lock in place")
            pcall(unstickTravel)
        end
        if not self.warnedPrivate then
            self.warnedPrivate = true
            notify("Stuck", why .. " — repaired in place where it can (a private server can't be rejoined by script)")
        end
        return
    end
    self.rejoining = true
    log("rejoining a new server in 10 s: " .. why)
    notify("Rejoining", why .. " — hopping to a new server in 10 s (turn Auto rejoin off to cancel)")
    task.delay(10, function()
        local okB, broken = true, true
        if still then okB, broken = pcall(still) end
        if not (alive() and C.AutoRejoin) or (okB and not broken) then
            if alive() and okB and not broken then log("rejoin cancelled — it recovered: " .. why) end
            self.rejoining = false
            return
        end
        self:hop(why)
        task.delay(60, function() self.rejoining = false end)
    end)
end


function Crowd:hop(why, same)
    -- never out of a private (VIP) server: a script can't come back to it, so "rejoin" would
    -- land every account in a public server (reported by a user running 8 accounts in a VIP)
    if not self:public() then
        if not self.toldPrivateHop then
            self.toldPrivateHop = true
            log("not leaving the private server (" .. tostring(why) .. ") — rejoin it by hand if the client is stuck")
            notify("Private server", "Not leaving your VIP server (" .. tostring(why) .. "). Rejoin by hand if this account is stuck.")
        end
        return
    end

    -- same = back into this very server (a kick, a lost connection), else a fresh one
    log((same and "rejoining this server: " or "hopping to a new server: ") .. tostring(why))
    pcall(function()
        local TS = game:GetService("TeleportService")
        if same then TS:TeleportToPlaceInstance(game.PlaceId, game.JobId, LP) else TS:Teleport(game.PlaceId, LP) end
    end)
end

-- Roblox's own Reconnect button on the disconnected screen (a lost connection): the only way a
-- script can get back into a PRIVATE server. Pressed like a real click (VirtualInputManager at
-- its centre) and through its connections as a fallback. True when there was one to press.
function Crowd:pressReconnect()
    local okC, CG = pcall(game.GetService, game, "CoreGui")
    local rpg = okC and CG:FindFirstChild("RobloxPromptGui")
    local po = rpg and rpg:FindFirstChild("promptOverlay")
    if not po then return false end
    -- its words follow the client's language (French: "ReconnexionButton" / "Reconnexion"):
    -- known words first; else, of exactly two buttons, the one that isn't "leave"
    local RECON = { "reconnect", "reconnex", "reconect", "verbind", "riconnet", "rejoin", "переподключ" }
    local LEAVE = { "leave", "quit", "salir", "sair", "verlass", "esci", "выйти" }
    local btn, others = nil, {}
    for _, d in ipairs(po:GetDescendants()) do
        if d:IsA("GuiButton") and d.Visible then
            local t = d:FindFirstChildWhichIsA("TextLabel", true)
            local label = (d.Name .. " " .. (t and t.Text or "")):lower()
            local isLeave = false
            for _, w in ipairs(LEAVE) do if label:find(w, 1, true) then isLeave = true end end
            for _, w in ipairs(RECON) do if not btn and label:find(w, 1, true) then btn = d end end
            if not isLeave then others[#others + 1] = d end
        end
    end
    if not btn and #others == 1 then btn = others[1] end
    if not btn then return false end
    log("pressing Roblox's Reconnect")
    local inset = Vector2.zero
    if not rpg.IgnoreGuiInset then
        local okI, v = pcall(function() return game:GetService("GuiService"):GetGuiInset() end)
        if okI and typeof(v) == "Vector2" then inset = v end
    end
    local p = btn.AbsolutePosition + btn.AbsoluteSize / 2 + inset
    pcall(function()
        local VIM = game:GetService("VirtualInputManager")
        VIM:SendMouseButtonEvent(p.X, p.Y, 0, true, game, 1)
        task.wait(0.05)
        VIM:SendMouseButtonEvent(p.X, p.Y, 0, false, game, 1)
    end)
    if typeof(getconnections) == "function" then
        for _, sig in ipairs({ btn.Activated, btn.MouseButton1Click }) do
            for _, c in ipairs(getconnections(sig)) do pcall(function() c:Fire() end) end
        end
    end
    return true
end

-- The kick / "disconnected" screen (Settings › Auto reconnect): come back, the hub with it (the
-- Roblox's own Reconnect when it offers one (a lost connection — back into the same server,
-- private ones included), else in a public server a teleport: into the same server first, then
-- a fresh one. A kick in a private server has no Reconnect and can't be rejoined by script.
function Crowd:watchErrors()
    local okG, GS = pcall(game.GetService, game, "GuiService")
    if not okG then return end
    track(GS.ErrorMessageChanged:Connect(function(msg)
        if not (alive() and C.AutoReconnect) or tostring(msg) == "" or self.reconnecting then return end
        -- a failed teleport (ConnectionError 768-775) is only a notice: still connected
        local okE, code = pcall(GS.GetErrorCode, GS)
        if okE and typeof(code) == "EnumItem" and code.Value >= 768 and code.Value <= 775 then return end
        -- "joined from another device" (DisconnectEvicted / Duplicate…): the account is open
        -- somewhere else — that's you; reconnecting would kick that session (seen 2026-10-11)
        if okE and typeof(code) == "EnumItem" and (code.Name:find("Evicted") or code.Name:find("Duplicate")) then
            log("disconnected: " .. tostring(msg) .. " — the account is open somewhere else, not reconnecting")
            return
        end
        self.reconnecting = true
        log("disconnected: " .. tostring(msg) .. " — reconnecting")
        task.spawn(function()
            local told = false
            for i = 1, 30 do
                task.wait(i == 1 and 5 or 20)
                if not (alive() and C.AutoReconnect) then break end
                local okM, m = pcall(GS.GetErrorMessage, GS)
                if okM and m == "" then break end                      -- prompt gone
                local okN, nc = pcall(game.FindFirstChildOfClass, game, "NetworkClient")
                if okN and nc and nc:FindFirstChildOfClass("ClientReplicator") then break end   -- still connected

                if not self:pressReconnect() then
                    if self:public() then
                        self:hop("reconnect, try " .. i, i == 1)
                    elseif not told then
                        told = true
                        log("kicked from a private server: no Reconnect offered — it can't be rejoined by script")
                    end
                end
            end
            self.reconnecting = false
        end)
    end))
end

function Crowd:hide(m, owner, isChar)
    -- the game itself moves characters in and out of the world when players change place:
    -- one it brought back gets hidden again
    if Crowd.hidden[m] and m.Parent == nil then return end
    local parent = m.Parent
    if parent and pcall(function() m.Parent = nil end) then
        Crowd.hidden[m] = { parent = parent, owner = owner, char = isChar }
    end
end

-- Still worth putting back: the owner is in the server and it's still their character /
-- an equipped pet (old characters and put-away pets are gone server-side).
function Crowd:still(m, h)
    if not h.owner.Parent then return false end
    if h.char then return h.owner.Character == m end
    local ok, w = pcall(G.CWC.get, m)
    return ok and type(w) == "table" and w.player == h.owner
end

function Crowd:restore()
    for m, h in pairs(self.hidden) do
        pcall(function() if Crowd:still(m, h) and h.parent.Parent then m.Parent = h.parent end end)
    end
    self.hidden = {}
end

-- From the status loop, every second.
function Crowd:tick()
    if not (alive() and C.HidePlayers and self:public()) then
        if next(self.hidden) then self:restore() end
        return
    end
    local chars = Workspace:FindFirstChild("PlayerCharacters")
    for _, m in ipairs(chars and chars:GetChildren() or {}) do
        local p = Players:GetPlayerFromCharacter(m)
        if p and p ~= LP then Crowd:hide(m, p, true) end
    end
    local pets = Workspace:FindFirstChild("Pets")
    local CWC = G.CWC
    if pets and CWC then
        for _, m in ipairs(pets:GetChildren()) do
            local ok, w = pcall(CWC.get, m)
            local owner = ok and type(w) == "table" and w.player
            if typeof(owner) == "Instance" and owner:IsA("Player") and owner ~= LP then Crowd:hide(m, owner, false) end
        end
    end
    -- forget what the game has thrown away (player left, respawned, pet put away)
    if os.clock() - (self.pruneAt or 0) > 30 then
        self.pruneAt = os.clock()
        for m, h in pairs(self.hidden) do
            local ok, live = pcall(Crowd.still, Crowd, m, h)
            if not (ok and live) then self.hidden[m] = nil end
        end
    end
end

------------------------------------------------------------------------------------------------
-- STATUS RENDER — collect on the worker, write on Heartbeat
------------------------------------------------------------------------------------------------

local NEED_LABEL = {
    hungry = "Hungry", thirsty = "Thirsty", sick = "Sick", sleepy = "Sleepy", dirty = "Dirty",
    toilet = "Toilet", play = "Play", walk = "Walk", ride = "Ride", mystery = "Mystery",
    school = "School", pizza_party = "Pizza party", salon = "Salon", cat_cafe = "Cat café",
    beach_party = "Beach party", bored = "Bored", camping = "Camping", pet_me = "Pet me",
    at_work = "At work", party_zone = "Party zone",
}

local function commas(n)
    local s = tostring(math.floor(tonumber(n) or 0))
    local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
    return (out:gsub("^,", ""):gsub("^%-,", "-"))
end

-- Live progress of a need: progress + rate × (server time − rate_timestamp).
local function needPct(subject, k)
    local e = needEntry(subject, k)
    if not e then return nil end
    local p = tonumber(e.progress) or 0
    local rate, ts = tonumber(e.rate) or 0, tonumber(e.rate_timestamp) or -1
    if rate > 0 and ts > 0 then p += rate * math.max(0, Workspace:GetServerTimeNow() - ts) end
    return math.clamp(p, 0, 1)
end

local function listNeeds(subject)
    local t = needsOf(subject)
    table.sort(t, function(a, b) return (RANK[a] or 99) < (RANK[b] or 99) end)
    for i, k in ipairs(t) do
        local label = NEED_LABEL[k] or k
        local pct = needPct(subject, k)
        if UNSUPPORTED[k] then label ..= " (by hand)"
        elseif blocked(subject, k) then label ..= " (parked)"
        elseif pct and pct > 0.005 then label ..= (" %d%%"):format(math.floor(pct * 100)) end
        t[i] = label
    end
    return #t > 0 and table.concat(t, " · ") or "all done ✔"
end

local function petLine(u)
    local p = petByUnique(u)
    if not p then return "—" end
    local stage = p.egg and ("egg %d/%s xp"):format(math.floor(p.xp), tostring(p.hatchAt or "?"))
        or (AGE_NAME[p.age] or tostring(p.age))
    return ("%s%s (%s)\n   %s"):format(versionPrefix(p), p.name, stage, listNeeds(petSubject(u)))
end

function UI.historyPath() return "PawifyPetFarm/history_"..tostring(LP.UserId)..".json" end
function UI.loadHistory()
    UI.history={}; UI.historyId=tostring(os.time())..":"..tostring(math.floor(os.clock()*1000))
    local ok=pcall(function()
        assert(type(isfile)=="function" and type(readfile)=="function")
        if isfile(UI.historyPath()) then
            local data=game:GetService("HttpService"):JSONDecode(readfile(UI.historyPath()))
            assert(type(data)=="table")
            for _,r in ipairs(data) do if type(r)=="table" and type(r.id)=="string" then UI.history[#UI.history+1]=r end; if #UI.history>=12 then break end end
        end
    end)
    UI.historyReady=ok
end
function UI.saveHistory(manual)
    if not UI.historyReady or not S.moneyTally or not S.moneyTally.start then if manual then notify("History","Local history storage or session data unavailable.") end; return end
    local row={id=UI.historyId,date=S.startedAt or "?",seconds=math.floor(os.clock()-S.start),tasks=S.petDone+S.babyDone,bucks=S.moneyTally.gain or 0,pots=S.potTally.gain or 0}
    local rows={row}; for _,r in ipairs(UI.history) do if r.id~=row.id and #rows<12 then rows[#rows+1]=r end end
    local ok=pcall(function()
        assert(type(writefile)=="function" and type(makefolder)=="function" and type(isfolder)=="function")
        if not isfolder("PawifyPetFarm") then makefolder("PawifyPetFarm") end
        writefile(UI.historyPath(),game:GetService("HttpService"):JSONEncode(rows))
    end)
    if ok then UI.history=rows end
    if manual then notify("History",ok and "Session saved locally." or "Could not save history.") end
end
function UI.renderHistory()
    local lines={}
    for _,r in ipairs(UI.history or {}) do lines[#lines+1]=tostring(r.date):sub(1,32).." · "..tostring(math.floor((tonumber(r.seconds) or 0)/60)).." min · "..tostring(r.tasks or 0).." tasks · +$"..tostring(r.bucks or 0).." · +"..tostring(r.pots or 0).." potions" end
    ui(function() UI.HistoryOverview:Set({Title="Local session history",Content=#lines>0 and table.concat(lines,"\n") or "No saved sessions. Checkpoints every minute when local files are supported."}) end)
end
function UI.renderGoals(d)
    local groups, candidates, labels = {}, {}, {}
    local pen = d.idle_progression_manager and d.idle_progression_manager.active_pets or {}
    if type(pen)~="table" then pen={} end
    for _,p in ipairs(allPets()) do
        if not p.egg and not p.temp then
            local label=p.name.." ["..p.id.."]"
            local g=groups[label]
            if not g then
                g={regular=0,grown=0,neon=0,neonGrown=0,mega=0}
                groups[label]=g
                labels[#labels+1]=label
            end
            if p.mega then g.mega+=1
            elseif p.neon then
                g.neon+=1
                if p.age>=6 then g.neonGrown+=1 end
            else
                g.regular+=1
                if p.age>=6 then g.grown+=1 end
            end
            local pr=p.item.properties or {}
            if p.age>=6 and not p.noPotion and not pen[p.unique] and tonumber(pr.friendship_level) then
                candidates[#candidates+1]={name=versionPrefix(p)..p.name,level=tonumber(pr.friendship_level),xp=p.xp}
            end
        end
    end
    table.sort(labels)
    table.sort(candidates,function(a,b)
        if a.level~=b.level then return a.level>b.level end
        if a.xp~=b.xp then return a.xp>b.xp end
        return a.name<b.name
    end)
    local signature=table.concat(labels,"\0")
    local changed=signature~=UI.goalSignature
    UI.goalSignature=signature
    local friends={}
    for i=1,math.min(8,#candidates) do
        local p=candidates[i]
        friends[#friends+1]=string.format("%d. %s · Friendship %d · XP %d",i,p.name,math.floor(p.level),math.floor(p.xp))
    end
    local friendText=#friends>0 and table.concat(friends,"\n") or "No Full Grown pet with readable friendship data outside the Pet Pen."
    ui(function()
        if changed then UI.GoalSpecies:Refresh(labels,true) end
        local g=groups[UI.goalSpecies]
        local goalText="Choose an owned species above."
        if g then
            local remaining=math.max(0,16-g.regular-4*g.neon)
            goalText=string.format("Regular pets: %d (%d Full Grown)\nNeons: %d (%d Full Grown)\nExisting Megas: %d\nRegular-equivalent stock: %d / 16\nAdditional regular-equivalent pets needed for another Mega: %d\nFull Grown Neons toward fusion: %d / 4",g.regular,g.grown,g.neon,g.neonGrown,g.mega,math.min(16,g.regular+4*g.neon),remaining,math.min(4,g.neonGrown))
        end
        UI.GoalMega:Set({Title="Mega Neon progress",Content=goalText})
        UI.GoalFriend:Set({Title="Friendship candidates",Content=friendText})
    end)
end

local function renderStatus()
    -- Status: what it's doing, for how long, and where
    local where = location()
    if C.TaskFloor and Floor:onFloor() then where = "on the task floor"
    elseif where == "housing" and inOwnHouse() then where = "at home"
    else where = "at " .. where end
    local since = math.floor(os.clock() - (S.statusAt or os.clock()))
    local status = ("▶ %s%s\n%s · %s · $%s"):format(S.status, since >= 3 and ("  (" .. since .. " s)") or "",
        team() == "Babies" and "Baby" or team(), where, commas(bucks()))

    -- Needs: the baby and each farm pet, with live progress
    local lines = {}
    if C.BabyFarm then
        lines[#lines + 1] = "Baby — " .. (team() == "Babies" and listNeeds(BABY) or "switching to baby…")
    end
    for i, u in ipairs(Farm:uniques()) do lines[#lines + 1] = ("Pet %d — %s"):format(i, petLine(u)) end
    if not (C.BabyFarm or farming()) then lines[#lines + 1] = "Turn on Auto Farm Baby or Pet above." end
    if C.PetCount == "2 pets" and maxPets() < 2 then
        lines[#lines + 1] = "(the game lets this account have 1 pet out — farming 1)"
    end
    local needsText = table.concat(lines, "\n")
    local actual={}
    local stageBars={}
    for _,u in ipairs(equippedPets()) do
        local p=petByUnique(u)
        if p then
            local pr=p.item.properties or {}
            local stage=p.egg and ("Egg XP "..tostring(p.xp).." / "..tostring(p.hatchAt or "?")) or (AGE_NAME[p.age] or "Unknown age")
            if not p.egg and p.age>=6 and tonumber(pr.friendship_level) then stage..=" · Friendship "..tostring(pr.friendship_level) end
            actual[#actual+1]=versionPrefix(p)..p.name.." · "..stage
            stageBars[#stageBars+1]=p.egg and (p.hatchAt and p.hatchAt>0 and math.clamp((tonumber(p.xp) or 0)/p.hatchAt*100,0,100) or 0) or math.clamp(((tonumber(p.age) or 1)-1)/5*100,0,100)
        end
    end
    if UI.Webhook then UI.Webhook.petNames=#actual>0 and table.concat(actual,"; ") or "None" end
    local actualText=("Game reports %d equipped / %d allowed\nFarm slots: %d\n%s"):format(#actual,maxPets(),#Farm:uniques(),#actual>0 and table.concat(actual,"\n") or "No equipped pet resolved.")

    -- Session: when it started, how long it runs, money and potions = start + gained
    local up = math.floor(os.clock() - S.start)          -- whole seconds: %d rejects fractions
    local hours = math.max(up / 3600, 1 / 60)
    local done = S.babyDone + S.petDone
    -- gains and spending are summed separately (checked every second), so buying food
    -- or using a potion never hides what came in
    local function tally(t, now)
        if not t.start then t.start, t.last, t.gain, t.lost = now, now, 0, 0 return t end
        local d = now - t.last
        if d > 0 then t.gain += d elseif d < 0 then t.lost -= d end
        t.last = now
        return t
    end
    local money = tally(S.moneyTally, bucks())
    local potT = tally(S.potTally, Potion:total())
    if UI.Webhook then UI.Webhook.snapshot={bucks=money.last,gain=money.gain,spent=money.lost,pots=potT.last,potGain=potT.gain} end
    local function line(label, t, prefix)
        local s = ("%s: %s%s + %s%s"):format(label, prefix, commas(t.start), prefix, commas(t.gain))
        if t.lost > 0 then s ..= (" − %s%s"):format(prefix, commas(t.lost)) end
        return s .. (" = %s%s"):format(prefix, commas(t.last))
    end
    local runFor = up >= 3600 and ("%dh %02dm %02ds"):format(up // 3600, (up % 3600) // 60, up % 60)
        or ("%dm %02ds"):format(up // 60, up % 60)
    -- age-ups on the farm pets this session (a pet seen for the first time only sets its
    -- starting age; age potions on other pets are counted where they're used)
    for _, u in ipairs(Farm:uniques()) do Farm:seeAge(u) end
    local session = ("Executed %s · running %s\nTotal bucks gained: $%s (+$%s/h) · age-ups gained: %d (Full Grown %d)\n%s\n%s   (+%d/h)\nTasks done %d (%d/h) · hatched %d · potions used %d · neon %d · mega %d")
        :format(S.startedAt or "?", runFor, commas(money.gain), commas(money.gain / hours), S.ageUps, S.grown,
            line("Money", money, "$"),
            line("Potions", potT, ""), math.floor(potT.gain / hours),
            done, math.floor(done / hours), S.hatched, S.potions, S.neons, S.megas)
    if Floor.caught > 0 then session ..= (" · falls caught %d"):format(Floor.caught) end

    local _, counts = Potion:owned()
    local pots = {}
    for _, def in ipairs(POTIONS) do
        if (counts[def.id] or 0) > 0 then pots[#pots + 1] = def.label .. ": " .. counts[def.id] end
    end
    if not Neon.readyAt or os.clock() - Neon.readyAt > 5 then
        Neon.readyCache, Neon.readyAt = Neon:ready(), os.clock()
    end
    local ready = Neon.readyCache
    local wallet = ("Bucks: $%s · Recycler tickets: %s"):format(commas(bucks()), commas(balance("pet_recycler_tickets_2026")))
    local releasePreview = Release:refreshPreview()
    local licenseText = License:has() and "You have a trading license" or "No trading license yet."
    local target = Pay.findPlayer(C.PayTo)
    local tradeTarget = Pay.findPlayer(C.TradeTo)
    local tradeText = ("%s\nTo: %s · pets given: %d in %d trades%s"):format(Trade.last, tradeTarget and tradeTarget.Name or "—", Trade.pets, Trade.trades, Trade.running and " · trading now" or "")
    local payText = ("%s\nTo: %s"):format(Pay.last, target and target.Name or "—")
    local logText = #S.log > 0 and table.concat(S.log, "\n", 1, math.min(10,#S.log)) or "—"
    if not UI.rewardAt or os.clock()-UI.rewardAt>=5 then
        UI.rewardAt=os.clock()
        local d=me() or {}
        UI.renderGoals(d)
        UI.renderMarks()
        UI.renderHistory()
        local daily=d.dailies_manager
        local tabs=type(daily)=="table" and daily.serialized_tabs
        local vanilla=type(tabs)=="table" and tabs.vanilla
        local quests={}
        local completed=0
        if type(vanilla)=="table" and type(vanilla.active_dailies)=="table" then
            for kind,item in pairs(vanilla.active_dailies) do
                local st=type(item)=="table" and item.state
                if type(st)=="table" then
                    local done,total=tonumber(st.steps_completed),tonumber(st.steps_to_complete)
                    local label=tostring(kind):gsub("_"," "):gsub("^%l",string.upper)
                    if done and total and done>=total then completed+=1 end
                    quests[#quests+1]=label..": "..tostring(done or "?").." / "..tostring(total or "?")..(done and total and done>=total and " · Completed" or "")
                end
            end
        end
        table.sort(quests)
        local lure=d.lures_2023_lure_manager
        local lures,readyLures={},0
        if type(lure)=="table" and type(lure.lures_map)=="table" then
            for _,entry in pairs(lure.lures_map) do
                if type(entry)=="table" then
                    local bait=tostring(entry.bait_kind or "")
                    local started=tonumber(entry.lure_start_timestamp)
                    local elapsed=started and math.max(0,Workspace:GetServerTimeNow()-started) or nil
                    local detail=entry.finished==true and "Reward ready" or (bait~="" and ("Bait: "..bait) or "No bait")
                    if elapsed and bait~="" then detail..=string.format(" · %dh %02dm elapsed",math.floor(elapsed/3600),math.floor(elapsed/60)%60) end
                    if entry.finished==true then readyLures+=1 end
                    lures[#lures+1]=tostring(entry.lure_kind or "Lure")..": "..detail
                end
            end
        end
        table.sort(lures)
        local baitCounts,baits={},{}
        for category,items in pairs(d.inventory or {}) do
            if category~="pets" and type(items)=="table" then
                for _,item in pairs(items) do
                    local id=type(item)=="table" and tostring(item.id or item.kind or "") or ""
                    if id:lower():find("bait",1,true) then
                        local db=G.IDB[category] and G.IDB[category][id]
                        local name=(db and db.name) or id
                        baitCounts[name]=(baitCounts[name] or 0)+1
                    end
                end
            end
        end
        for name,n in pairs(baitCounts) do baits[#baits+1]=name.." × "..tostring(n) end
        table.sort(baits)
        local count, groups, gifts=0, {}, {}
        for _,item in pairs(d.inventory and d.inventory.gifts or {}) do
            count+=1
            if type(item)=="table" and type(item.id)=="string" then
                local db=G.IDB.gifts and G.IDB.gifts[item.id]
                local name=(db and db.name) or item.id
                groups[name]=(groups[name] or 0)+1
            end
        end
        for name,n in pairs(groups) do gifts[#gifts+1]=name.." × "..tostring(n) end
        table.sort(gifts)
        local giftText=tostring(count).." gift-category items (not all openable)."
        if #gifts>0 then giftText..="\n"..table.concat(gifts,"\n",1,math.min(30,#gifts)) end
        if #gifts>30 then giftText..="\n… more kinds in backpack" end
        ui(function()
            UI.RewardQuests:Set({Title="Daily quest progress",Content=#quests>0 and table.concat(quests,"\n") or "No normal quest data available."})
            UI.RewardLure:Set({Title="Box Lure status",Content=#lures>0 and table.concat(lures,"\n") or "No active lure data available."})
            UI.RewardGifts:Set({Title="Gift inventory",Content=giftText})
            UI.RewardBaits:Set({Title="Bait inventory",Content=#baits>0 and table.concat(baits,"\n",1,math.min(30,#baits)) or "No bait-named items detected (or inventory not available)."})
            UI.RewardSummary:Set({Title="Reward overview",Content=("Completed quest steps: %d of %d listed quests\nLures marked ready: %d\nGift-category items: %d\nBait kinds detected: %d\nCheck the game to claim or use rewards."):format(completed,#quests,readyLures,count,#baits)})
        end)
    end
    local bigBucks = ("+$%s bucks this session"):format(commas(money.gain))
    local bucksText = ("Now $%s · started with $%s · $%s/h%s · running %s"):format(commas(money.last),
        commas(money.start), commas(money.gain / hours), money.lost > 0 and (" · spent $" .. commas(money.lost)) or "", runFor)
    local bigPots = ("+%d Age-Up potions this session"):format(potT.gain)
    local potsText = ("Age-Up owned now %d · potions used %d · age-ups %d (Full Grown %d)"):format(potT.last, S.potions, S.ageUps, S.grown)
    ui(function()
        UI.DOverview:Set({Title="Session overview",Content=status.."\n"..session})
        UI.DPets:Set({Title="Pets and needs",Content=needsText})
        UI.DActual:Set({Title="Actual equipped pets",Content=actualText})
        if UI.RayfieldGrowth1 and UI.lastStage1~=(stageBars[1] or 0) then UI.lastStage1=stageBars[1] or 0; UI.RayfieldGrowth1:Set(UI.lastStage1) end
        if UI.RayfieldGrowth2 and UI.lastStage2~=(stageBars[2] or 0) then UI.lastStage2=stageBars[2] or 0; UI.RayfieldGrowth2:Set(UI.lastStage2) end
        UI.DMoney:Set({Title=bigBucks,Content=bucksText.."\n"..potsText})
        UI.Budget:Set({Title="Purchase budget",Content=("Attempted Bucks shop purchases: $%s / %s\nTransfers, other currencies and direct game purchases are not included."):format(commas(UI.reservedBucks),UI.budget>0 and ("$"..commas(UI.budget)) or "unlimited")})
        UI.DSafety:Set({Title="Active features",Content=("Pet farm: %s | Baby farm: %s | Purchases: %s\nAuto payment: %s | Recycling: %s | Paused: %s"):format(tostring(C.PetFarm),tostring(C.BabyFarm),tostring(C.ShopAuto or C.AutoBuyEggs or C.AutoBuyFood or C.PrefBuy),tostring(C.PayAuto),tostring(C.ReleaseAuto),tostring(UI.paused))})
        Window:MiniStats(runFor.." | "..done.." tasks\n"..bigBucks.." | "..bigPots)
        Window:PerformanceStats("Pawify Pet Farm\n"..status.."\n"..runFor.." | "..done.." tasks\n"..bigBucks.."\n"..bigPots)
        UI.PNow:Set({ Title = "Status", Content = status })
        UI.PNeeds:Set({ Title = "Needs", Content = needsText })
        UI.PLog:Set({ Title = "Log", Content = logText })
        UI.PPotions:Set({ Title = "Potions", Content = #pots > 0 and table.concat(pots, " · ") or "none" })
        UI.PNeon:Set({ Title = "Ready to fuse", Content = #ready > 0 and table.concat(ready, "\n") or "nothing yet" })

        UI.PWallet:Set({ Title = "Wallet", Content = wallet })
        UI.PRelease:Set({ Title = "Would release", Content = releasePreview })
        UI.PLicense:Set({ Title = "License", Content = licenseText })
        UI.PPay:Set({ Title = "Transfer", Content = payText })
        UI.PTrade:Set({ Title = "Trades", Content = tradeText })




    end)
end

------------------------------------------------------------------------------------------------
-- BOOT + LOOPS
------------------------------------------------------------------------------------------------

_G.__PawifyPetFarm = {
    C=C, S=S, G=G, Farm=Farm, Shop=Shop, Eggs=Eggs, Floor=Floor,
    Home=Home, Potion=Potion, PetList=PetList, Popups=Popups, Crowd=Crowd, Window=Window,
    Release=Release, License=License, Pay=Pay, Trade=Trade,
    destroy = function()
        SESSION.dead = true
        if UI.Webhook then UI.Webhook.enabled=false; UI.Webhook.alerts=false; UI.Webhook.live=false; UI.Webhook.liveEpoch+=1; UI.Webhook.liveBase=nil; UI.Webhook.url="" end
        Trade.stop = true
        C.ReleaseAuto, C.PayAuto = false, false
        for _, c in ipairs(SESSION.conns) do pcall(function() c:Disconnect() end) end
        -- GUI first: Crowd:restore touches a game module, after which this thread may no
        -- longer write GUI (capability split) — so it runs on its own thread
        pcall(function() Window:Destroy() end)
        -- only OUR button: an old run's late destroy used to remove the new run's one by name

        if Floor.conn then pcall(function() Floor.conn:Disconnect() end) end
        if Floor.model then pcall(function() Floor.model:Destroy() end) end
        pcall(function() Popups:patch(false) end)
        task.spawn(function() pcall(Crowd.restore, Crowd) end)

        if _G.__PawifyPetFarm == SESSION.handle then _G.__PawifyPetFarm = nil end   -- never a newer run's handle
    end,
}
SESSION.handle = _G.__PawifyPetFarm

-- Restores saved toggles; their callbacks only set flags until the game layer is up.


task.spawn(function()
    local ok, err = pcall(loadGame)
    if not ok then
        local msg = "Failed to read the game: " .. tostring(err)
            .. "\n(your executor must support require() on game modules)"
        ui(function() UI.PNow:Set({ Title = "Now", Content = msg }) end)
        return
    end

    -- Fresh join: the spawn sequence waits on the news screen's Play button.
    local news = G.UIM.apps.NewsApp
    if news and news.instance and news.instance.Enabled and news.cont then
        pcall(news.cont.continue)
        log("pressed Play on the join screen")
    end
    local waited = 0
    while not (LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")) and waited < 30 do
        waited += task.wait(0.5)
    end
    for k in pairs(ANCHOR_PATH) do anchorPos(k) end

    task.spawn(function()
        for attempt=1,5 do
            if not alive() then return end
            local icons={}
            local ok, buttons=pcall(function() return G.UIM.apps.BackpackApp.instance.Frame.Body.Categories.Buttons end)
            if ok and buttons then
                for name, category in pairs({Farm="pets",Shop="food",Rewards="gifts",Teleport="transport"}) do
                    local source=buttons:FindFirstChild(category)
                    local icon=source and source:FindFirstChild("Icon",true)
                    if icon and icon:IsA("ImageLabel") and icon.Image~="" then
                        icons[name]={image=icon.Image,rectOffset=icon.ImageRectOffset,rectSize=icon.ImageRectSize}
                    end
                end
            end
            ui(function() Window:SetCategoryIcons(icons) end)
            if icons.Farm and icons.Teleport then break end
            task.wait(2)
        end
    end)
    Booted.ready = true
    task.wait(1)
    if not alive() then return end         -- stopped / re-executed while we were starting
    Floor:apply()
    pcall(function() Popups:apply() end)
    pcall(function() Crowd:watchErrors() end)


    local rb = G.API:FindFirstChild("AilmentsAPI/BabyAilmentCompleted")
    local rp = G.API:FindFirstChild("AilmentsAPI/PetAilmentCompleted")
    if rb then track(rb.OnClientEvent:Connect(function() S.babyDone += 1 end)) end
    if rp then track(rp.OnClientEvent:Connect(function() S.petDone += 1 end)) end

    track(game:GetService("LogService").MessageOut:Connect(function(message,kind)
        if kind==Enum.MessageType.MessageError and UI.Webhook then UI.Webhook.errorCount+=1 end
        if kind==Enum.MessageType.MessageError or kind==Enum.MessageType.MessageWarning then
            UI.recent[#UI.recent+1]=tostring(message):sub(1,700)
            if #UI.recent>30 then table.remove(UI.recent,1) end
        end
    end))
    Floor:antiAfk(C.AntiAFK)
    Kinds:build()
    Kinds:refresh("")
    UI.loadMarks()
    UI.loadHistory()
    PetList:refresh("")
    Shop:build()
    Eggs:build()
    S.startBucks = bucks()
    S.startedAt = os.date("%d/%m/%Y %H:%M:%S")
    S.moneyTally, S.potTally = {}, {}
    Saver:load()
    ui(function() UI.refreshProfiles(false) end)

    task.delay(20, function() pcall(function() Farm:twoPetsHint() end) end)
    task.spawn(function()                     -- the game's trip lock: freed after 45 s held
        while alive() do pcall(Floor.jamWatch) task.wait(1) end
    end)
    Saver:start()
    task.spawn(function() while alive() do task.wait(60); if alive() then pcall(UI.saveHistory,false) end end end)
    task.spawn(function()
        while alive() do
            if UI.Webhook then pcall(function() UI.Webhook:tick() end) end
            task.wait(2)
        end
    end)
    setStatus("Idle")
    log(("ready — %d pets, %d shop items, %d pet slot(s)"):format(#allPets(), #Shop.rows, maxPets()))

    task.spawn(function()
        while alive() do
            pcall(renderStatus)
            pcall(function() Popups:tick() end)
            pcall(function() Crowd:tick() end)
            task.wait(1)
        end
    end)

    -- the worker: one action at a time so nothing fights over equips or teleports
    while alive() do
        -- the house gets the free crib, bath, bowls and litter box by itself, once a session,
        -- as soon as a farm runs (its own thread: setupAll takes the lock between two steps)
        if not UI.paused and not Home.autoDone and (C.BabyFarm or farming()) then
            Home.autoDone = true
            task.spawn(function() pcall(function() Home:setupAll() end) end)
        end
        Lock:run(function()
            Lock.byWorker = true
            if UI.paused then setStatus("Paused — no new farm work"); return end
            if (S.tpPauseUntil or 0) > os.clock() then
                setStatus(("Paused after your teleport (%ds) — Teleport tab"):format(math.ceil(S.tpPauseUntil - os.clock())))
                return
            end
            if C.BabyFarm and team() ~= "Babies" and os.clock() - (S.babyAt or 0) > 15 then
                S.babyAt = os.clock()
                Baby:become(true)
            end
            if farming() then guarded("equip", 20, function() Farm:ensure() end) end

            local jobs = collectJobs()
            local budget = math.huge
            local function fits(secs) return not UI.paused end
            if jobs[1] then
                runJob(jobs[1], budget)
            else
                local working = C.BabyFarm or farming()
                -- wait for the next need on the task floor (or at home), so most need no trip
                if working and C.TaskFloor and Floor.model then
                    if not Floor:onFloor() and fits(45) then guarded("going to the floor", 45, goFloor) end
                elseif working and C.HomeTasks and not inOwnHouse() and os.clock() - (S.homeAt or 0) > 60 and fits(45) then
                    S.homeAt = os.clock()
                    guarded("going home", 45, goTo, "housing")
                end
                setStatus(working and "Waiting for new needs" or "Idle — turn on a farm")
            end
            if UI.paused then return end
            if fits(20) then guarded("eggs", 20, function() Eggs:tick() end) end        -- eggs first on the bucks…
            if fits(20) then guarded("auto buy", 20, function() Shop:autoTick() end) end -- …then the auto-bought item
            if fits(30) then guarded("potion", 30, function() Potion:tick() end) end
            if fits(60) then guarded("neon", 60, function() Neon:tick() end) end

            if fits(25) then guarded("pet pen", 25, function() Farm.Pen:tick() end) end
            if not UI.paused and C.ReleaseAuto then guarded("release", 60, function() Release:tick() end) end
            if not UI.paused then guarded("tickets", 15, function() Release:collect() end) end
            if not UI.paused and C.PayAuto then guarded("pay", 200, function() Pay:tick() end) end

        end)
        task.wait(C.Delay)
    end
end)
