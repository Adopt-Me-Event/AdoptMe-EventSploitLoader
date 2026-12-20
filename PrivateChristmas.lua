do
	local old = _G.__PawifyFullRenderScreen
	if type(old) == "table" and type(old.destroy) == "function" then
		pcall(old.destroy)
	end
end

local VERSION = "v1.76 | ADDED FURNITURE FRENZY"

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local CollectionService = game:GetService("CollectionService")
local VirtualInputManager = game:GetService("VirtualInputManager")
local UIS = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local CoreGui = game:GetService("CoreGui")
local LP = Players.LocalPlayer

local SESSION = { dead = false, conns = {} }
local function alive()
	return not SESSION.dead
end
local function track(c)
	SESSION.conns[#SESSION.conns + 1] = c
	return c
end

local uiQueue = {}
local function ui(fn)
	uiQueue[#uiQueue + 1] = fn
end
track(RunService.Heartbeat:Connect(function()
	if #uiQueue == 0 then
		return
	end
	local batch = uiQueue
	uiQueue = {}
	for i = 1, #batch do
		pcall(batch[i])
	end
end))

local gui = Instance.new("ScreenGui")
gui.Name = "PawifyFullScreenRender"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 2147483647
gui.ZIndexBehavior = Enum.ZIndexBehavior.Global

do
	local parentTarget = LP:WaitForChild("PlayerGui")
	pcall(function()
		local f = Instance.new("Folder")
		f.Name = "PawifyGuiProbe"
		f.Parent = CoreGui
		f:Destroy()
		parentTarget = CoreGui
	end)
	gui.Parent = parentTarget
end

local function addCorner(inst, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = inst
	return inst
end

local function addStroke(inst, col, th)
	local s = Instance.new("UIStroke")
	s.Color = col
	s.Thickness = th or 1.5
	s.Parent = inst
	return s
end

local S = _G.PawifyPetFarmState or {
	status = "Idle",
	statusAt = os.clock(),
	babyDone = 0,
	petDone = 0,
	potions = 0,
	paid = 0,
	rides = 0,
	log = {},
	start = os.clock(),
	moneyTally = {},
	potTally = {},
	gingerbreadTally = {},
}
_G.PawifyPetFarmState = S
S.start = S.start or os.clock()
S.paid = S.paid or 0
S.rides = S.rides or 0
S.moneyTally = S.moneyTally or {}
S.potTally = S.potTally or {}
S.gingerbreadTally = S.gingerbreadTally or {}
S.log = S.log or {}

local function log(msg)
	table.insert(S.log, 1, os.date("%H:%M:%S ") .. tostring(msg))
	if #S.log > 120 then
		table.remove(S.log)
	end
end

local function setStatus(msg)
	if msg ~= S.status then
		S.statusAt = os.clock()
	end
	S.status = msg
end

local C = (_G.__PawifyPetFarm and _G.__PawifyPetFarm.C) or {
	PetFarm = false,
	BabyFarm = false,
	PetAndBabyFarm = false,
	AutoMinigames = true,
	AutoKiosk = false,
	AutoLure = true,
	AutoDailies = true,
	HidePlayers = true,
	AntiAFK = true,
	AutoShopRefresh = false,
	AutoBuySelected = false,
	AutoBuyOpenStickerPacks = false,
	PayAuto = false,
	PayTo = "",
	PayAmount = 0,
	PayKeep = 0,
	BgTransparency = 0.05,
	TweenSpeed = 52,
}
C.PetAndBabyFarm = C.PetAndBabyFarm == true
C.AutoMinigames = C.AutoMinigames ~= false
C.AutoKiosk = C.AutoKiosk == true
C.AutoLure = C.AutoLure ~= false
C.AutoDailies = C.AutoDailies ~= false
C.AntiAFK = C.AntiAFK ~= false
C.AutoBuyOpenStickerPacks = C.AutoBuyOpenStickerPacks == true
C.PayAuto = C.PayAuto == true
C.PayTo = C.PayTo or ""
C.PayAmount = tonumber(C.PayAmount) or 0
C.PayKeep = tonumber(C.PayKeep) or 0
C.BgTransparency = math.clamp(tonumber(C.BgTransparency) or 0.05, 0, 1)
C.TweenSpeed = math.clamp(tonumber(C.TweenSpeed) or 52, 16, 180)

local backdrop = Instance.new("Frame")
backdrop.Name = "FullScreenBackdrop"
backdrop.Size = UDim2.fromScale(1, 1)
backdrop.BackgroundColor3 = Color3.fromRGB(10, 14, 22)
backdrop.BackgroundTransparency = C.BgTransparency
backdrop.BorderSizePixel = 0
backdrop.ZIndex = 1000001
backdrop.Parent = gui

local openCenterBtn = Instance.new("TextButton")
openCenterBtn.Name = "OpenCenterButton"
openCenterBtn.Size = UDim2.fromOffset(180, 48)
openCenterBtn.Position = (typeof(C.OpenBtnPos) == "UDim2") and C.OpenBtnPos or UDim2.new(0, 16, 0, 62)
openCenterBtn.AnchorPoint = Vector2.new(0, 0)
openCenterBtn.BackgroundColor3 = Color3.fromRGB(24, 36, 58)
openCenterBtn.BackgroundTransparency = 0.05
openCenterBtn.TextColor3 = Color3.fromRGB(239, 244, 255)
openCenterBtn.Font = Enum.Font.BuilderSansBold
openCenterBtn.TextSize = 16
openCenterBtn.Text = "OPEN"
openCenterBtn.AutoButtonColor = false
openCenterBtn.Active = true
openCenterBtn.Visible = false
openCenterBtn.ZIndex = 1000040
openCenterBtn.Parent = gui
addCorner(openCenterBtn, 10)
addStroke(openCenterBtn, Color3.fromRGB(142, 158, 255), 1.5)

do
	local draggingBtn = false
	local wasDragged = false
	local activeInput = nil
	local dragStart = Vector2.zero
	local originPos = Vector2.zero

	local function clampBtnPosition(x, y)
		local vp = Workspace.CurrentCamera and Workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
		local sz = openCenterBtn.AbsoluteSize
		local maxX = math.max(0, vp.X - sz.X)
		local maxY = math.max(0, vp.Y - sz.Y)
		return UDim2.fromOffset(math.clamp(x, 0, maxX), math.clamp(y, 0, maxY))
	end

	track(openCenterBtn.InputBegan:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
			if activeInput ~= nil then
				return
			end
			draggingBtn = true
			wasDragged = false
			activeInput = inp
			dragStart = Vector2.new(inp.Position.X, inp.Position.Y)
			local absPos = openCenterBtn.AbsolutePosition
			originPos = Vector2.new(absPos.X, absPos.Y)
		end
	end))

	track(UIS.InputChanged:Connect(function(inp)
		if not draggingBtn or inp ~= activeInput then
			return
		end
		local delta = Vector2.new(inp.Position.X, inp.Position.Y) - dragStart
		if delta.Magnitude > 8 then
			wasDragged = true
		end
		if wasDragged then
			local nextPos = clampBtnPosition(originPos.X + delta.X, originPos.Y + delta.Y)
			openCenterBtn.Position = nextPos
			C.OpenBtnPos = nextPos
		end
	end))

	local function finishDrag(inp)
		if not draggingBtn or (inp ~= nil and inp ~= activeInput) then
			return
		end
		local didDrag = wasDragged
		draggingBtn = false
		activeInput = nil
		if not didDrag and openCenterBtn.Visible then
			openCenterBtn.Visible = false
			backdrop.Visible = true
		end
		task.defer(function()
			wasDragged = false
		end)
	end

	track(openCenterBtn.InputEnded:Connect(finishDrag))
	track(UIS.InputEnded:Connect(finishDrag))
end

local minimizeBtn = Instance.new("TextButton")
minimizeBtn.Name = "MinimizeButton"
minimizeBtn.Size = UDim2.fromOffset(140, 42)
minimizeBtn.Position = UDim2.new(1, -24, 0, 24)
minimizeBtn.AnchorPoint = Vector2.new(1, 0)
minimizeBtn.BackgroundColor3 = Color3.fromRGB(58, 66, 84)
minimizeBtn.BackgroundTransparency = 0.05
minimizeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
minimizeBtn.Font = Enum.Font.BuilderSansBold
minimizeBtn.TextSize = 13
minimizeBtn.Text = "Minimize"
minimizeBtn.ZIndex = 1000020
minimizeBtn.Parent = backdrop
addCorner(minimizeBtn, 10)

local centerStack = Instance.new("Frame")
centerStack.Name = "CenterHud"
centerStack.Size = UDim2.new(0.68, 0, 0, 385)
centerStack.Position = UDim2.new(0.42, 0, 0.52, 0)
centerStack.AnchorPoint = Vector2.new(0.5, 0.5)
centerStack.BackgroundTransparency = 1
centerStack.ZIndex = 1000005
centerStack.Parent = backdrop

do
	local stackLayout = Instance.new("UIListLayout")
	stackLayout.FillDirection = Enum.FillDirection.Vertical
	stackLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	stackLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	stackLayout.SortOrder = Enum.SortOrder.LayoutOrder
	stackLayout.Padding = UDim.new(0, 8)
	stackLayout.Parent = centerStack
end

local topRow = Instance.new("Frame")
topRow.Size = UDim2.new(1, 0, 0, 34)
topRow.BackgroundTransparency = 1
topRow.LayoutOrder = 1
topRow.ZIndex = 1000006
topRow.Parent = centerStack

do
	local topLayout = Instance.new("UIListLayout")
	topLayout.FillDirection = Enum.FillDirection.Horizontal
	topLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	topLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	topLayout.SortOrder = Enum.SortOrder.LayoutOrder
	topLayout.Padding = UDim.new(0, 10)
	topLayout.Parent = topRow
end

local dot = Instance.new("Frame")
dot.Size = UDim2.fromOffset(20, 20)
dot.BackgroundColor3 = Color3.fromRGB(115, 185, 72)
dot.BorderSizePixel = 0
dot.LayoutOrder = 1
dot.ZIndex = 1000007
dot.Parent = topRow
addCorner(dot, 10)

local titleLbl = Instance.new("TextLabel")
titleLbl.Size = UDim2.fromOffset(0, 32)
titleLbl.AutomaticSize = Enum.AutomaticSize.X
titleLbl.BackgroundTransparency = 1
titleLbl.Text = LP.Name .. " | EVENTGROUP HUB " .. VERSION
titleLbl.TextColor3 = Color3.fromRGB(198, 208, 224)
titleLbl.Font = Enum.Font.BuilderSansBold
titleLbl.TextSize = 28
titleLbl.LayoutOrder = 2
titleLbl.ZIndex = 1000007
titleLbl.Parent = topRow

local function mkHudLbl(order, h, sz, col, txt)
	local l = Instance.new("TextLabel")
	l.Size = UDim2.new(1, 0, 0, h)
	l.BackgroundTransparency = 1
	l.Text = txt
	l.TextColor3 = col
	l.Font = Enum.Font.BuilderSansMedium
	l.TextSize = sz
	l.LayoutOrder = order
	l.ZIndex = 1000006
	l.Parent = centerStack
	return l
end

local taskLbl = mkHudLbl(2, 28, 22, Color3.fromRGB(245, 248, 255), "📈 Idle")
local statsRow1 = mkHudLbl(3, 28, 22, Color3.fromRGB(245, 248, 255), "🧪 0 (+0)   💵 0 (+0)   🍪 0 (+0)")
local bonusGbLbl = mkHudLbl(4, 26, 19, Color3.fromRGB(255, 220, 155), "🍪 Bonus Gingerbread Pending: 0")
local lureLbl = mkHudLbl(5, 26, 19, Color3.fromRGB(245, 248, 255), "🪝 Lure: waiting for data...")
local rewardsLbl = mkHudLbl(6, 26, 19, Color3.fromRGB(245, 248, 255), "🎁 Rewards: waiting for data...")
local adventLbl = mkHudLbl(7, 26, 19, Color3.fromRGB(255, 205, 155), "🎄 Advent: Active")
local minigameTimersLbl = mkHudLbl(8, 26, 19, Color3.fromRGB(165, 215, 255), "🎮 Prop Hunt: N/A · Wildlife Tour: N/A · Furniture Frenzy: N/A [AUTO ON]")
local ridesLbl = mkHudLbl(9, 26, 19, Color3.fromRGB(190, 245, 200), "📸 Rides: 0")
local timerLbl = mkHudLbl(10, 26, 20, Color3.fromRGB(245, 248, 255), "⏱️ 0:00:00:00")

local rightPanel = Instance.new("ScrollingFrame")
rightPanel.Name = "RightControlsPanel"
rightPanel.Size = UDim2.fromOffset(310, 440)
rightPanel.Position = UDim2.new(1, -24, 0.52, 0)
rightPanel.AnchorPoint = Vector2.new(1, 0.5)
rightPanel.BackgroundColor3 = Color3.fromRGB(16, 22, 34)
rightPanel.BackgroundTransparency = 0.25
rightPanel.BorderSizePixel = 0
rightPanel.CanvasSize = UDim2.fromOffset(0, 0)
rightPanel.AutomaticCanvasSize = Enum.AutomaticSize.Y
rightPanel.ScrollBarThickness = 4
rightPanel.ZIndex = 1000015
rightPanel.Parent = backdrop
addCorner(rightPanel, 12)
addStroke(rightPanel, Color3.fromRGB(68, 86, 124), 1.2)

do
	local rpLayout = Instance.new("UIListLayout")
	rpLayout.SortOrder = Enum.SortOrder.LayoutOrder
	rpLayout.Padding = UDim.new(0, 6)
	rpLayout.Parent = rightPanel

	local rpPad = Instance.new("UIPadding")
	rpPad.PaddingTop = UDim.new(0, 10)
	rpPad.PaddingBottom = UDim.new(0, 10)
	rpPad.PaddingLeft = UDim.new(0, 10)
	rpPad.PaddingRight = UDim.new(0, 10)
	rpPad.Parent = rightPanel
end

local Cfg = {
	MINIGAME_ID = "prophunt_2026",
	WILDLIFE_ID = "wildlife_tour",
	FURNITURE_ID = "furniture_frenzy",
	TRIGGER_SEC = 50,
	PRE_JOIN_BUFFER_SEC = 10,
	LOAD_BUF = 25.0,
	INTERMISSION_HOLD_SEC = 60.0,
	POST_MG_INTERIOR_WAIT_SEC = 35.0,
	INTERIOR_RESUME_COUNTDOWN_SEC = 5,
	WARNING_THRESHOLD_SECONDS = 120,
	AFK_INT = 90,
	ADVENT_CD = 5.0,
	KIOSK_INT = 18.0,
	TAB_CLAIM_WAIT = 1.5,
	DAILY_CLAIM_WAIT = 1.0,
	DAILIES_LOOP_INT = 12.0,
	STICKER_CATEGORY = "gifts",
	STICKER_KIND = "winter_2026_sticker_pack",
	STICKER_BUY_COUNT = 1,
	GINGERBREAD_PILE_ID = "winter_2026_gingerbread_pile",
	MYSTERY_SLOT = 1,
	MYSTERY_DEBOUNCE = 3,
	TP_OFFSET = Vector3.new(0, 1.5, 0),
	TOUCH_HOLD = 0.05,
	NOCLIP = true,
	TWEEN_SPEED = C.TweenSpeed,
	TWEEN_MIN_DUR = 0.1,
	TWEEN_MAX_DUR = 3.2,
	CANDY_DIST = 3.5,
	HIDER_INT = 0.35,
	AUTO_SEEKER = true,
	AUTO_HIDER = true,
	TARGET_BAIT = "lightning_dimension_2026_cake_bait",
	BAIT_DUR = 7200,
	LURE_TIMEOUT = 15,
	LURE_INT = 4.0,
	HOME_CAP = 3,
	FLOOR_GRAY = Color3.fromRGB(118, 120, 126),
	FLOOR_TILE = 2048,
	FLOOR_GRID = 5,
	FLOOR_TOP = 90,
	MAP_CENTER = Vector3.new(-1260, 0, -1545),
}

local EXCLUDED_AILMENTS = {
	ice_skating = true,
}

local MAINMAP_FALLBACK_POSITIONS = {
	main = Vector3.new(0, 100, 0),
	_camp = Vector3.new(-25, 30, -1054),
	_playground = Vector3.new(-387, 31, -1750),
	_beach = Vector3.new(-670, 37, -1413),
}

local MAINMAP_AILMENT_SPOTS = {
	camping = {
		targetPath = { "StaticMap", "Campsite", "CampsiteOrigin" },
		fallbackPlatform = "_camp",
		platformName = "Pawify_SpotPlatform_Camping",
		place = "MainMap",
		subdest = "Default",
	},
	bored = {
		targetPath = { "StaticMap", "Park", "BoredAilmentTarget" },
		fallbackPlatform = "_playground",
		platformName = "Pawify_SpotPlatform_Bored",
		place = "MainMap",
		subdest = "Default",
	},
	beach_party = {
		targetPath = { "StaticMap", "Beach", "BeachPartyAilmentTarget" },
		fallbackPlatform = "_beach",
		platformName = "Pawify_SpotPlatform_BeachParty",
		place = "MainMap",
		subdest = "Default",
	},
}

local MAINMAP_SPOT_PLATFORMS = {
	beach_party = { modelName = "Pawify_SpotPlatform_BeachParty", size = Vector3.new(96, 4, 96), color = Color3.fromRGB(28, 46, 56) },
	bored       = { modelName = "Pawify_SpotPlatform_Bored",      size = Vector3.new(96, 4, 96), color = Color3.fromRGB(32, 48, 36) },
	camping     = { modelName = "Pawify_SpotPlatform_Camping",    size = Vector3.new(96, 4, 96), color = Color3.fromRGB(52, 38, 28) },
}

local INTERIOR_PLATFORMS = {
	PizzaShop = {
		modelName = "Pawify_StudioPlatform_PizzaShop",
		center    = Vector3.new(12500, 3200, 12500),
		size      = Vector3.new(128, 4, 128),
		color     = Color3.fromRGB(32, 24, 48),
	},
	Salon = {
		modelName = "Pawify_StudioPlatform_Salon",
		center    = Vector3.new(13500, 3200, 12500),
		size      = Vector3.new(128, 4, 128),
		color     = Color3.fromRGB(40, 22, 54),
	},
	School = {
		modelName = "Pawify_StudioPlatform_School",
		center    = Vector3.new(14500, 3200, 12500),
		size      = Vector3.new(128, 4, 128),
		color     = Color3.fromRGB(24, 30, 52),
	},
}

local HOME_KIND = {
	hungry  = { kind = "ailments_refresh_2024_cheap_food_bowl",  name = "Cheap Food Bowl",  petsOnly = true },
	thirsty = { kind = "ailments_refresh_2024_cheap_water_bowl", name = "Cheap Water Bowl", petsOnly = true },
	sleepy  = { kind = "basiccrib",                             name = "Basic Crib" },
	dirty   = { kind = "cheapbathtub",                          name = "Cheap Bathtub" },
	toilet  = { kind = "ailments_refresh_2024_litter_box",      name = "Litter Box",       petsOnly = true },
}

local PLACES = {
	sleepy  = { "Nursery", "MainMap", "housing" },
	dirty   = { "housing" },
	toilet  = { "MainMap", "Neighborhood", "housing" },
	sick    = { "Hospital" },
	hungry  = { "PetShop", "Nursery", "CatCafe", "PizzaShop" },
	thirsty = { "PetShop", "Nursery", "CatCafe", "PizzaShop" },
}

local WATCHED_INTERIORS = {
	Christmas2026ToyShop = true,
	WinterWildernessInterior = true,
	CandyShoppeInterior = true,
}

local RESUME_INTERIORS = {
	Christmas2026ToyShop     = "prophunt_2026_join_zone",
	WinterWildernessInterior = "wildlife_tour_join_zone",
	CandyShoppeInterior      = "furniture_frenzy_join_zone",
}

local JOIN_ZONE_NAMES = {
	"prophunt_2026_join_zone",
	"wildlife_tour_join_zone",
	"furniture_frenzy_join_zone",
	"JoinCircle",
	"JoinZone",
}

local function normalizeAilmentId(raw)
	local s = string.lower(tostring(raw or ""))
	if s == "shower" or s == "bathing" or s == "bath" then
		return "dirty"
	end
	if s == "sleep" or s == "nap" then
		return "sleepy"
	end
	if s == "food" or s == "eat" then
		return "hungry"
	end
	if s == "drink" or s == "water" then
		return "thirsty"
	end
	return s
end

local function isAilmentEntryActive(entry)
	if entry == nil or entry == false then
		return false
	end
	if type(entry) == "table" then
		if entry.completed == true or entry.is_completed == true then
			return false
		end
		if type(entry.is_active) == "function" then
			local okA, act = pcall(entry.is_active, entry)
			if okA and act == false then
				return false
			end
		end
		local prog = tonumber(entry.progress)
		if prog ~= nil and prog >= 1 then
			return false
		end
	end
	return true
end

local function isSafeModuleScript(inst)
	if typeof(inst) ~= "Instance" or not inst:IsA("ModuleScript") then
		return false
	end
	local nameLow = string.lower(inst.Name)
	if nameLow == "checkbox" or inst:FindFirstAncestor("SettingsApp") then
		return false
	end
	return true
end

local function isBlockedModuleName(name)
	local low = string.lower(tostring(name or ""))
	return low:find("settingsapp", 1, true) ~= nil or low:find("checkbox", 1, true) ~= nil
end

local function setIdentitySafe(id)
	local fn = (type(setthreadidentity) == "function" and setthreadidentity)
		or (type(set_thread_identity) == "function" and set_thread_identity)
		or (type(setidentity) == "function" and setidentity)
	if fn then
		pcall(fn, id)
	end
end

local function asGameCall(fn, ...)
	if type(fn) ~= "function" then
		return false, "not a function"
	end
	local args = table.pack(...)
	local res = nil
	task.spawn(function()
		setIdentitySafe(2)
		res = table.pack(pcall(fn, table.unpack(args, 1, args.n)))
	end)
	local t0 = os.clock()
	while not res and (os.clock() - t0) < 2 do
		task.wait()
	end
	if not res then
		return false, "timeout"
	end
	return table.unpack(res, 1, res.n)
end

local fsysLoadFn = nil
do
	pcall(function()
		local inst = RS:FindFirstChild("Fsys")
		if isSafeModuleScript(inst) then
			local ok, t = asGameCall(require, inst)
			if ok and type(t) == "table" and type(t.load) == "function" then
				fsysLoadFn = t.load
			end
		end
	end)
end

local function loadMod(name, labelKey)
	if type(name) ~= "string" or name == "" or type(fsysLoadFn) ~= "function" then
		return nil
	end
	if isBlockedModuleName(name) or isBlockedModuleName(labelKey) then
		return nil
	end
	local ok, mod = asGameCall(fsysLoadFn, name)
	if ok and mod ~= nil then
		return mod
	end
	if not ok then
		warn(("[LoadModError] key=%s name=%s err=%s"):format(tostring(labelKey or "?"), tostring(name), tostring(mod)))
	end
	return nil
end

local function requireDirect(pathTbl)
	local cur = RS
	for i = 1, #pathTbl do
		if isBlockedModuleName(pathTbl[i]) then
			return nil
		end
		cur = cur and cur:FindFirstChild(pathTbl[i])
		if not cur then
			return nil
		end
	end
	if not isSafeModuleScript(cur) then
		return nil
	end
	local ok, mod = pcall(require, cur)
	return ok and mod or nil
end

local Mod = {}
local MODULE_NAMES = {
	InteriorsM = "InteriorsM",
	ClientData = "ClientData",
	LiveOpsTime = "LiveOpsTime",
	UIManager = "UIManager",
	RouterClient = "RouterClient",
	InteractionsEngine = "InteractionsEngine",
	AilmentsClient = "new:AilmentsClient",
	PreferenceItemHelper = "new:PreferenceItemHelper",
	PetActions = "PetActions",
	EquippedPets = "EquippedPets",
	InventoryDB = "InventoryDB",
	FurnitureDB = "FurnitureDB",
	FurnitureModelTracker = "FurnitureModelTracker",
	FurniturePlacer = "FurniturePlacer",
	DownloadClient = "DownloadClient",
	HouseClient = "HouseClient",
	HouseInteriorsClient = "new:HouseInteriorsClient",
	PetPotionEffectsDB = "PetPotionEffectsDB",
	BackpackLockTracker = "BackpackLockTracker",
	AilmentsDB = "new:AilmentsDB",
	AilmentsFurnitureHelper = "new:AilmentsFurnitureHelper",
	CurrencyPiles = "new:CurrencyPiles",
	CurrencyPilesNet = "new:CurrencyPilesNet",
	StreamingHelper = "new:StreamingHelper",
	StreamedInteriors = "new:StreamedInteriors",
	HouseFurnitureData = "new:HouseFurnitureData",
	DailiesNet = "new:DailiesNetService",
	LuresNet = "new:LuresNet",
	ForcedState = "MinigameForcedState",
	TransitionsApp = "TransitionsApp",
	CharWrapper = "CharWrapperClient",
	MinigameMgr = "MinigameClientManager",
	MinigameReg = "new:MinigameRegistry",
	WildAlbum = "WildlifeTourAlbum",
	WildAlbumBook = "WildlifeTourAlbumBook",
	WildPostGame = "WildlifeTourPostGame",
	GiftNet = "new:ChristmasGiftingNet",
	GiftRules = "new:ChristmasGiftingRules",
	GiftConst = "new:ChristmasGiftingConstants",
}

task.spawn(function()
	for key, modName in pairs(MODULE_NAMES) do
		pcall(function()
			Mod[key] = loadMod(modName, key)
		end)
	end
	pcall(function()
		Mod.PreferenceItemHelper = Mod.PreferenceItemHelper
			or requireDirect({ "new", "modules", "Ailments", "Helpers", "PreferenceItemHelper" })
		Mod.CurrencyPilesNet = Mod.CurrencyPilesNet or requireDirect({ "new", "modules", "CurrencyPiles", "CurrencyPilesNet" })
		Mod.DailiesNet = Mod.DailiesNet or requireDirect({ "new", "modules", "Dailies", "DailiesNetService" })
		local wildSubs = {
			WildGameClient = "WildlifeTourGameClient",
			WildSceneMod = "WildlifeTourWildlifeScene",
			WildOverrides = "WildlifeTourTestOverrides",
			WildGreeter = "WildlifeTourGreeter",
			WildMotions = "WildlifeTourMotions",
			WildPet = "WildlifeTourWildPet",
			WildDef = "WildlifeTourDefinition",
			WildScoring = "WildlifeTourScoring",
			WildAlbum = "WildlifeTourAlbum",
			WildPostGame = "WildlifeTourPostGame",
		}
		for k, sub in pairs(wildSubs) do
			Mod[k] = Mod[k] or requireDirect({ "SharedModules", "ContentPacks", "Winter2026", "Game", "WildlifeTour", sub })
		end
		Mod.WildPhotoDebug = Mod.WildPhotoDebug
			or requireDirect({ "SharedModules", "ContentPacks", "Winter2026", "Game", "WildlifeTour", "WildlifeTourPhotoDebug" })
			or loadMod("WildlifeTourPhotoDebug", "WildPhotoDebug")
		local ffPath = RS:FindFirstChild("SharedModules")
			and RS.SharedModules:FindFirstChild("ContentPacks")
			and RS.SharedModules.ContentPacks:FindFirstChild("Winter2026")
			and RS.SharedModules.ContentPacks.Winter2026:FindFirstChild("Game")
			and RS.SharedModules.ContentPacks.Winter2026.Game:FindFirstChild("FurnitureFrenzy")
		if ffPath then
			Mod.FurnitureFrenzyShared = Mod.FurnitureFrenzyShared or requireDirect({ "SharedModules", "ContentPacks", "Winter2026", "Game", "FurnitureFrenzy", "FurnitureFrenzyShared" })
		end
		Mod.FOOD = "__Enum_PetObjectCreatorType_2"
		Mod.TOY = "__Enum_PetObjectCreatorType_1"
	end)
end)

local G = { load = loadMod, API = RS:FindFirstChild("API") }
function G.asGame(fn, ...)
	if type(fn) ~= "function" then
		return false, "not a function"
	end
	return asGameCall(fn, ...)
end

do
	local function pulse()
		if not alive() or not C.AntiAFK then
			return
		end
		pcall(function()
			if VirtualInputManager and type(VirtualInputManager.SendKeyEvent) == "function" then
				VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.QuotedDouble, false, game)
				task.wait(0.05)
				VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.QuotedDouble, false, game)
			end
		end)
	end

	pcall(function()
		local env = type(getgenv) == "function" and getgenv() or _G
		local getConns = type(getconnections) == "function" and getconnections or (env and env.getconnections)
		if type(getConns) == "function" and LP and LP.Idled then
			for _, c in ipairs(getConns(LP.Idled)) do
				pcall(function()
					c:Disable()
				end)
				pcall(function()
					c:Disconnect()
				end)
			end
		end
		if LP and LP.Idled then
			track(LP.Idled:Connect(pulse))
		end
	end)

	local acc = 0
	track(RunService.Heartbeat:Connect(function(dt)
		if not alive() or not C.AntiAFK then
			return
		end
		acc = acc + dt
		if acc >= Cfg.AFK_INT then
			acc = 0
			pulse()
		end
	end))
end

local function readClientData(key)
	local cd = Mod.ClientData
	if cd and type(cd.get) == "function" then
		local ok, v = pcall(cd.get, key)
		if ok and v ~= nil then
			return v
		end
	end
	if cd and type(cd.get_data) == "function" then
		local okD, all = pcall(cd.get_data)
		if okD and type(all) == "table" and type(all[LP.Name]) == "table" then
			return all[LP.Name][key]
		end
	end
	return nil
end

local function callRoute(isInvoke, name, ...)
	if type(name) ~= "string" or name == "" then
		return false, "invalid route name"
	end
	local method = isInvoke and "InvokeServer" or "FireServer"
	local asyncMethod = isInvoke and "invoke_server_async" or "fire_server"
	local rc = Mod.RouterClient
	if rc and type(rc.get) == "function" then
		local okR, rem = pcall(rc.get, name)
		if okR and rem then
			if type(rem[method]) == "function" then
				return pcall(rem[method], rem, ...)
			end
			if type(rem[asyncMethod]) == "function" then
				return pcall(rem[asyncMethod], rem, ...)
			end
		end
	end
	local r = G.API and G.API:FindFirstChild(name)
	if r and type(r[method]) == "function" then
		return pcall(r[method], r, ...)
	end
	return false, "missing route: " .. tostring(name)
end

local function fireRoute(name, ...)
	return callRoute(false, name, ...)
end

local function invokeRoute(name, ...)
	return callRoute(true, name, ...)
end

local function formatCommas(num)
	local n = tonumber(num) or 0
	local sign = n < 0 and "-" or ""
	local s = tostring(math.floor(math.abs(n))):reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return sign .. (s:gsub("^,", ""))
end

local function getGingerbreadPileState()
	local manager = readClientData("currency_piles_manager")
	local pile = type(manager) == "table" and manager[Cfg.GINGERBREAD_PILE_ID] or nil
	if type(pile) ~= "table" then
		return nil, nil
	end
	return pile.pending, pile.total_claimed
end

local function claimGingerbreadPile()
	pcall(function()
		local pileId = Cfg.GINGERBREAD_PILE_ID
		local pendingBefore, claimedBefore = getGingerbreadPileState()
		print("Before -> pending:", pendingBefore, "total_claimed:", claimedBefore)

		local ok, result = false, nil
		local netMod = Mod.CurrencyPilesNet or requireDirect({ "new", "modules", "CurrencyPiles", "CurrencyPilesNet" })
		if netMod and type(netMod.Claim) == "table" and type(netMod.Claim.invoke_server_async) == "function" then
			ok, result = pcall(function()
				return netMod.Claim:invoke_server_async(pileId)
			end)
		else
			ok, result = invokeRoute("CurrencyPiles/Claim", pileId)
		end
		print(pileId, "-> ok:", ok, "result:", result)

		local pendingAfter, claimedAfter = getGingerbreadPileState()
		print("After -> pending:", pendingAfter, "total_claimed:", claimedAfter)
	end)
end

local function getBonusGingerbreadPending()
	local pending = select(1, getGingerbreadPileState())
	return tonumber(pending) or 0
end

local function is_set_location_async(fn)
	if type(fn) ~= "function" or (type(islclosure) == "function" and not islclosure(fn)) then
		return false
	end
	if type(getconstants) ~= "function" then
		return true
	end
	local ok, consts = pcall(getconstants, fn)
	if not ok or type(consts) ~= "table" then
		return false
	end
	return table.find(consts, "interior_%*") ~= nil
		or table.find(consts, "exit_furniture_states_if_setting_enabled") ~= nil
		or table.find(consts, "LocationAPI/SetLocation") ~= nil
end

local function find_set_location_async()
	local im = Mod.InteriorsM
	if type(getupvalues) ~= "function" or type(im) ~= "table" or type(im.enter) ~= "function" then
		return nil
	end
	local visited = {}
	local function scan(val, depth)
		if val == nil or depth > 5 then
			return nil
		end
		local t = type(val)
		if t == "function" then
			if visited[val] then
				return nil
			end
			visited[val] = true
			if depth > 0 and is_set_location_async(val) then
				return val
			end
			local ok, ups = pcall(getupvalues, val)
			if ok and type(ups) == "table" then
				for _, uv in next, ups do
					local hit = scan(uv, depth + 1)
					if hit then
						return hit
					end
				end
			end
		elseif t == "table" then
			if visited[val] then
				return nil
			end
			visited[val] = true
			for _, tv in next, val do
				local hit = scan(tv, depth + 1)
				if hit then
					return hit
				end
			end
		end
		return nil
	end
	return scan(im.enter, 0)
end

local set_location_async_cached = nil
local function get_char_wrapper_location()
	local wrapper = readClientData("char_wrapper")
	if type(wrapper) ~= "table" then
		return nil
	end
	local loc = wrapper.location
	return type(loc) == "table" and loc.destination_id or nil
end

local function go_to_housing(timeout)
	if type(set_location_async_cached) ~= "function" then
		set_location_async_cached = find_set_location_async()
	end
	if type(set_location_async_cached) ~= "function" then
		return false
	end
	local ok, loc = pcall(set_location_async_cached, "housing", "MainDoor", { house_owner = LP })
	if not ok or not loc then
		return false
	end
	local deadline = os.clock() + (timeout or 10)
	while alive() and os.clock() < deadline do
		if get_char_wrapper_location() == "housing" then
			return true
		end
		task.wait(0.5)
	end
	return get_char_wrapper_location() == "housing"
end

local function close_dialog_app()
	pcall(function()
		local mgr = Mod.UIManager
		local app = mgr and (
			(type(mgr.get_app_instance) == "function" and select(2, pcall(mgr.get_app_instance, "DialogApp")))
			or (mgr.apps and mgr.apps.DialogApp)
		)
		if app then
			if type(app.close) == "function" then
				pcall(app.close, app)
			end
			if type(app.hide) == "function" then
				pcall(app.hide, app)
			end
		end
		if mgr then
			if type(mgr.set_app_visibility) == "function" then
				pcall(mgr.set_app_visibility, "DialogApp", false)
			end
			if type(mgr.close_app) == "function" then
				pcall(mgr.close_app, "DialogApp")
			end
		end
		local pg = LP and LP:FindFirstChildOfClass("PlayerGui")
		local dlgGui = pg and pg:FindFirstChild("DialogApp")
		if dlgGui and dlgGui:IsA("ScreenGui") then
			dlgGui.Enabled = false
		end
	end)
end

local function close_focus_pet_app()
	pcall(function()
		local mgr = Mod.UIManager
		local fpa = mgr and (
			(type(mgr.get_app_instance) == "function" and select(2, pcall(mgr.get_app_instance, "FocusPetApp")))
			or (mgr.apps and mgr.apps.FocusPetApp)
		)
		local ph = fpa and fpa.petting_handler
		if ph then
			ph.is_holding_pet_button = false
			if type(ph.stop_petting) == "function" then
				pcall(ph.stop_petting, ph)
			end
			if type(ph.cancel_petting) == "function" then
				pcall(ph.cancel_petting, ph)
			end
			pcall(rawset, ph, "get_position", nil)
		end
		if fpa then
			if type(fpa.release_focus) == "function" then
				pcall(fpa.release_focus, fpa)
			end
			if type(fpa.hide) == "function" then
				pcall(fpa.hide, fpa)
			end
			if type(fpa.close) == "function" then
				pcall(fpa.close, fpa)
			end
		end
		if mgr then
			if type(mgr.set_app_visibility) == "function" then
				pcall(mgr.set_app_visibility, "FocusPetApp", false)
			end
			if type(mgr.close_app) == "function" then
				pcall(mgr.close_app, "FocusPetApp")
			end
		end
		local pg = LP and LP:FindFirstChildOfClass("PlayerGui")
		local appGui = pg and pg:FindFirstChild("FocusPetApp")
		if appGui and appGui:IsA("ScreenGui") then
			appGui.Enabled = false
		end
	end)
end

local function close_wildlife_album()
	pcall(function()
		if Mod.WildAlbumBook and typeof(Mod.WildAlbumBook.close) == "function" then
			Mod.WildAlbumBook.close()
		end
	end)
end

local function close_minigame_rewards()
	pcall(function()
		local mgr = Mod.UIManager
		local app = mgr and mgr.apps and mgr.apps.MinigameRewardsApp
		if app then
			if app.close_request and type(app.close_request.Fire) == "function" then
				app.close_request:Fire()
			elseif type(app.close_display) == "function" then
				app:close_display()
			elseif type(mgr.set_app_visibility) == "function" then
				mgr.set_app_visibility("MinigameRewardsApp", false)
			end
		end
	end)
end

local MgState = {
	nextIsPropHunt = true,
	lastPropTs = nil,
	lastWildTs = nil,
	triggeredWindows = {},
	activeAutoGame = nil,
	isJoining = false,
	waitingStart = false,
	waitingClock = 0,
	intermissionHoldUntil = 0,
	awaitingInteriorSince = 0,
	inIntermission = false,
	withinJoinWindow = false,
	awaitingInteriorAfterMinigame = false,
	completedMinigameNeedsInterior = false,
	watchedInteriorName = nil,
	lastReAddedInterior = nil,
	queuedTs = nil,
	wasInGame = false,
	hadActiveRide = false,
	isRunningKiosk = false,
	isRunningDailies = false,
	isRunningStickerPacks = false,
	lastJoinClock = 0,
	managingLure = false,
	lureLock = 0,
	adventTries = {},
	claimingAdvent = false,
	adventStatus = "Advent: Active",
	candyFolder = nil,
	candyTargets = {},
	candyDirty = false,
	activeCandyTween = nil,
	candyConns = {},
	interiorsConns = {},
}

local CircleLock = {
	active = false,
	minigameId = nil,
	interiorName = nil,
	zoneRef = nil,
	lockedAt = 0,
	lastTpAt = 0,
	holdConn = nil,
}

local interiorResumeToken = 0
local FarmModule

-- ============================================================================
-- FURNITURE FRENZY MAINSCRIPT LOGIC (0 GC, EXACT LOGIC)
-- ============================================================================
local FurnitureFrenzyScript = {}
do
	local ffPath = RS:FindFirstChild("SharedModules")
		and RS.SharedModules:FindFirstChild("ContentPacks")
		and RS.SharedModules.ContentPacks:FindFirstChild("Winter2026")
		and RS.SharedModules.ContentPacks.Winter2026:FindFirstChild("Game")
		and RS.SharedModules.ContentPacks.Winter2026.Game:FindFirstChild("FurnitureFrenzy")

	local FurnitureFrenzyShared = (ffPath and requireDirect({ "SharedModules", "ContentPacks", "Winter2026", "Game", "FurnitureFrenzy", "FurnitureFrenzyShared" })) or {}

	local DEBUG = true
	local SCAN_LOG_INTERVAL = 5.0
	local SEARCH_POLL_INTERVAL = 0.75
	local ACTIVE_POLL_INTERVAL = 0.35
	local EMPTY_BACKOFF_SECONDS = 5.0
	local DEFAULT_TWEEN_SPEED = 48
	local DEFAULT_HOVER_OFFSET = 2.5
	local DEFAULT_STEP_DELAY = 0.08
	local EQUIP_TIMEOUT = 1.4

	local MINIGAME_ID = tostring(FurnitureFrenzyShared.MINIGAME_ID or "furniture_frenzy")
	local DESTINATION_ID = "CandyShoppeInterior"
	local JOIN_ZONE_DESTINATION_ID = "furniture_frenzy"

	local MainScript = FurnitureFrenzyScript
	MainScript.state = "idle"
	MainScript.activeSession = nil
	MainScript.lastPickUpAt = 0
	MainScript.lastPlaceAt = 0
	MainScript.onRoundEnded = nil
	MainScript.autoRunCycleOnReady = true
	MainScript.autoEnterOnSearch = false

	local loopRunning, sessionGeneration, cycleRunning = false, 0, false
	local activeTween, cachedInterior, lastInteriorScanAt, emptyCycleStreak = nil, nil, 0, 0
	local lastScanPrintAt, lastEnterAttemptAt = 0, 0
	local enteredOnStart = false
	local capturedController = nil

	local function logInfo(...)
		if DEBUG then
			print("[FurnitureFrenzy]", ...)
		end
	end

	local function logWarn(...)
		warn("[FurnitureFrenzy]", ...)
	end

	local function setState(newState, detail)
		if MainScript.state ~= newState then
			MainScript.state = newState
			if detail ~= nil then
				print(("[FurnitureFrenzy] state -> %s | %s"):format(tostring(newState), tostring(detail)))
			else
				print(("[FurnitureFrenzy] state -> %s"):format(tostring(newState)))
			end
		end
	end

	local function getRootPart()
		local char = LP and LP.Character
		return char and (char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart) or nil
	end

	local function isInstanceAlive(inst)
		return typeof(inst) == "Instance" and inst.Parent ~= nil and inst:IsDescendantOf(Workspace)
	end

	local function getPivotCFrame(target)
		if typeof(target) == "Instance" then
			if not isInstanceAlive(target) then return nil end
			if target:IsA("BasePart") then return target.CFrame end
			if target:IsA("Model") then
				local ok, cf = pcall(target.GetPivot, target)
				return ok and cf or nil
			end
			if target:IsA("Attachment") then
				return target.WorldCFrame
			end
		elseif typeof(target) == "CFrame" then
			return target
		elseif typeof(target) == "Vector3" then
			return CFrame.new(target)
		end
		return nil
	end

	local function findJoinCirclePart()
		local staticMap = Workspace:FindFirstChild("StaticMap")
		if staticMap then
			local teleports = staticMap:FindFirstChild("TeleportLocations")
			local node = teleports and teleports:FindFirstChild(MINIGAME_ID)
			if node then
				return node
			end
			for _, desc in ipairs(staticMap:GetDescendants()) do
				if desc:IsA("BasePart") and (desc.Name:lower():find("furniture_frenzy") or desc.Name:lower():find("furniturefrenzy")) then
					return desc
				end
			end
		end
		return nil
	end

	local function getTeleportLocationCFrame()
		local node = findJoinCirclePart()
		if not node then
			return nil
		end
		return getPivotCFrame(node)
	end

	local function isFurnitureInteriorInstance(inst)
		if not isInstanceAlive(inst) then return false end
		local occupants = Workspace:FindFirstChild("interior_occupants")
		if occupants and inst:IsDescendantOf(occupants) then return false end
		if inst.Name:match("^FurnitureFrenzyInterior::") then return true end
		if inst.Name == "FurnitureFrenzyInterior" then
			for _, child in ipairs(inst:GetChildren()) do
				if child:FindFirstChild("Furniture") then return true end
			end
		end
		return false
	end

	local function findFurnitureInterior()
		local now = os.clock()
		if isFurnitureInteriorInstance(cachedInterior) and (now - lastInteriorScanAt) < 1.5 then
			return cachedInterior
		end
		lastInteriorScanAt = now

		local interiorsFolder = Workspace:FindFirstChild("Interiors")
		if not interiorsFolder then
			cachedInterior = nil
			if (now - lastScanPrintAt) >= SCAN_LOG_INTERVAL then
				lastScanPrintAt = now
				logInfo("scan: Workspace.Interiors missing")
			end
			return nil
		end

		local root = getRootPart()
		local children = interiorsFolder:GetChildren()
		local best, matches = nil, 0

		for _, child in ipairs(children) do
			if isFurnitureInteriorInstance(child) then
				matches += 1
				if root and root:IsDescendantOf(child) then
					cachedInterior = child
					return child
				end
				if child.Name:match("^FurnitureFrenzyInterior::") then
					best = child
				elseif not best then
					best = child
				end
			end
		end

		cachedInterior = best
		if (now - lastScanPrintAt) >= SCAN_LOG_INTERVAL then
			lastScanPrintAt = now
			if best then
				logInfo(("scan: found %s (controller=%s)"):format(best.Name, tostring(capturedController ~= nil)))
			else
				logInfo(("scan: %d interiors checked, 0 FurnitureFrenzy matches"):format(#children))
			end
		end
		return best
	end

	function MainScript.enterCandyShoppe(destinationId, joinZoneDestinationId)
		local destId = destinationId or DESTINATION_ID
		local zoneId = joinZoneDestinationId or JOIN_ZONE_DESTINATION_ID
		local destinationCFrame = getTeleportLocationCFrame()
		local options = destinationCFrame and {
			destination_cframe = destinationCFrame,
			spawn_cframe = destinationCFrame,
		} or nil

		local im = Mod.InteriorsM
		if not im or type(im.enter) ~= "function" then
			return false
		end

		local ok, res = pcall(function()
			if options then
				return im.enter(destId, zoneId, options)
			end
			return im.enter(destId, zoneId)
		end)

		if not ok then
			logWarn("InteriorsM.enter failed:", res)
			return false
		end

		if destinationCFrame then
			task.defer(function()
				local root = getRootPart()
				if root and isInstanceAlive(root) then
					pcall(function()
						root.CFrame = destinationCFrame * CFrame.new(0, DEFAULT_HOVER_OFFSET, 0)
					end)
				end
			end)
		end

		cachedInterior = nil
		logInfo("entered", destId, "via", zoneId, "| cframe =", tostring(destinationCFrame ~= nil))
		return res
	end

	function MainScript.enterJoinCircle()
		local circle = findJoinCirclePart()
		local root = getRootPart()
		if circle and root and isInstanceAlive(root) then
			local cf = getPivotCFrame(circle)
			if cf then
				pcall(function()
					root.CFrame = cf * CFrame.new(0, DEFAULT_HOVER_OFFSET, 0)
				end)
				logInfo("moved to join circle:", circle:GetFullName())
			end
		end
		return MainScript.enterCandyShoppe(DESTINATION_ID, JOIN_ZONE_DESTINATION_ID)
	end

	function MainScript.setController(controller)
		if type(controller) == "table" and type(controller.messages) == "table" then
			capturedController = controller
			print("[FurnitureFrenzy] controller captured")
			return true
		end
		return false
	end

	local function getControllerPhase()
		local phase = capturedController and rawget(capturedController, "phase")
		if type(phase) == "table" and type(phase.get) == "function" then
			local ok, val = pcall(phase.get, phase)
			return ok and val or nil
		elseif type(phase) == "string" then
			return phase
		end
		return nil
	end

	local function fireControllerMessage(messageKey, ...)
		local msgs = capturedController and rawget(capturedController, "messages")
		local binding = msgs and rawget(msgs, messageKey)
		if type(binding) ~= "table" or type(binding.fire_server) ~= "function" then
			return false
		end
		local args = { ... }
		local ok, err = pcall(function()
			binding:fire_server(table.unpack(args))
		end)
		if not ok then
			logWarn("controller fire_server failed:", messageKey, err)
			return false
		end
		return true
	end

	local function isRewardsScreenVisible()
		local guiObj = LP and LP:FindFirstChildOfClass("PlayerGui")
		local rewardsApp = guiObj and guiObj:FindFirstChild("MinigameRewardsApp")
		return rewardsApp ~= nil and rewardsApp:IsA("GuiObject") and rewardsApp.Visible
	end

	local function isStaticGameInactive()
		local stateNode = Workspace:FindFirstChild("StaticMap")
			and Workspace.StaticMap:FindFirstChild(MINIGAME_ID .. "_minigame_state")
		if not stateNode then return false end
		local activeAttr = stateNode:GetAttribute("is_game_active")
		if activeAttr == nil then
			local val = stateNode:FindFirstChild("is_game_active")
			if val and val:IsA("BoolValue") then activeAttr = val.Value end
		end
		return activeAttr == false
	end

	local function isSessionActive(session)
		if type(session) ~= "table" then return false end
		if isRewardsScreenVisible() or isStaticGameInactive() then return false end
		return isFurnitureInteriorInstance(session.interior) or findFurnitureInterior() ~= nil
	end

	local function cancelActiveTween()
		if activeTween then
			pcall(activeTween.Cancel, activeTween)
			activeTween = nil
		end
	end

	local function fireRouterMessage(messageName, ...)
		local rc = Mod.RouterClient
		if not rc or type(rc.get) ~= "function" then return false end
		local ok, remote = pcall(rc.get, rc, "MinigameAPI/MessageServer")
		if not ok or not remote or type(remote.FireServer) ~= "function" then
			ok, remote = pcall(function() return rc.get("MinigameAPI/MessageServer") end)
			if not ok or not remote or type(remote.FireServer) ~= "function" then return false end
		end
		local args = { ... }
		return pcall(function()
			remote:FireServer(MINIGAME_ID, messageName, table.unpack(args))
		end)
	end

	local function isInteractionEligible(entry)
		if type(entry) ~= "table" then return false end
		if type(entry.is_disabled) == "function" then
			local ok, disabled = pcall(entry.is_disabled, entry)
			if ok and disabled then return false end
		end
		local vis = rawget(entry, "is_visible")
		if type(vis) == "function" then
			local ok, res = pcall(vis, entry)
			if ok then return res == true end
		elseif type(vis) == "boolean" then
			return vis
		end
		if type(entry.get_visibility) == "function" then
			local ok, res = pcall(entry.get_visibility, entry)
			if ok then return res == true end
		end
		return true
	end

	local function tryTriggerRegisteredInteraction(expectedText, nearInstance)
		local ie = Mod.InteractionsEngine
		if not ie or type(ie.get_interactions) ~= "function" then return false end
		local ok, list = pcall(ie.get_interactions, ie)
		if not ok or type(list) ~= "table" then return false end

		local bestEntry, bestCb, bestDist = nil, nil, math.huge
		local origin = (getRootPart() and getRootPart().Position) or nil
		local nearPivot = nearInstance and getPivotCFrame(nearInstance) or nil

		for _, entry in ipairs(list) do
			if type(entry) == "table" and entry.text == expectedText and isInteractionEligible(entry) then
				local part = entry.part
				local cb = entry.on_selected or entry.callback
				if type(cb) == "function" then
					local dist = math.huge
					if nearPivot and isInstanceAlive(part) then
						local p2 = getPivotCFrame(part)
						if p2 then dist = (nearPivot.Position - p2.Position).Magnitude end
					elseif origin and isInstanceAlive(part) then
						local p2 = getPivotCFrame(part)
						if p2 then dist = (p2.Position - origin).Magnitude end
					else
						dist = 1e6
					end
					if dist < bestDist then
						bestDist, bestEntry, bestCb = dist, entry, cb
					end
				end
			end
		end

		if not bestCb then return false end
		local callOk = pcall(bestCb, bestEntry)
		if not callOk then
			callOk = pcall(bestCb)
		end
		return callOk
	end

	function MainScript.safeGetInteractionPart(piece)
		if not isInstanceAlive(piece) then return nil end
		if type(FurnitureFrenzyShared.get_interaction_part) == "function" then
			local ok, part = pcall(FurnitureFrenzyShared.get_interaction_part, piece)
			if ok and isInstanceAlive(part) and part:IsA("BasePart") then return part end
		end
		if piece:IsA("BasePart") then return piece end
		if piece:IsA("Model") then
			if isInstanceAlive(piece.PrimaryPart) then return piece.PrimaryPart end
			local childPart = piece:FindFirstChildWhichIsA("BasePart", true)
			if isInstanceAlive(childPart) then return childPart end
		end
		return nil
	end

	function MainScript.getEquippedFurnitureName()
		local cd = Mod.ClientData
		if not cd or type(cd.get) ~= "function" then return nil end
		local equipManager = cd.get("equip_manager")
		local toys = equipManager and equipManager.toys
		if type(toys) == "table" then
			for _, toy in pairs(toys) do
				if type(toy) == "table" and toy.kind == FurnitureFrenzyShared.HOLDABLE_KIND and toy.properties then
					return toy.properties.furniture_name
				end
			end
		end
		return nil
	end

	function MainScript.waitForEquippedFurniture(expectedName, timeoutSeconds)
		local deadline = os.clock() + (timeoutSeconds or EQUIP_TIMEOUT)
		while os.clock() < deadline do
			if not isSessionActive(MainScript.activeSession) then return false end
			local equipped = MainScript.getEquippedFurnitureName()
			if (expectedName == nil and equipped ~= nil) or equipped == expectedName then
				return true
			end
			task.wait(0.05)
		end
		return false
	end

	function MainScript.tweenToTarget(target, speedStudsPerSec, hoverOffset)
		local root = getRootPart()
		local pivot = getPivotCFrame(target)
		if not root or not isInstanceAlive(root) or not pivot then return false end

		local goalCFrame = pivot * CFrame.new(0, hoverOffset or DEFAULT_HOVER_OFFSET, 0)
		local dist = (root.Position - goalCFrame.Position).Magnitude
		local speed = speedStudsPerSec or C.TweenSpeed or DEFAULT_TWEEN_SPEED
		local duration = math.clamp(dist / math.max(speed, 1), 0.04, 1.5)

		cancelActiveTween()
		local tween = TweenService:Create(root, TweenInfo.new(duration, Enum.EasingStyle.Linear), { CFrame = goalCFrame })
		activeTween = tween

		local completed = false
		local conn = tween.Completed:Connect(function() completed = true end)
		tween:Play()

		local t0 = os.clock()
		while not completed and (os.clock() - t0) < duration + 0.6 do
			if not isSessionActive(MainScript.activeSession)
				or not isInstanceAlive(root)
				or (typeof(target) == "Instance" and not isInstanceAlive(target))
			then
				tween:Cancel()
				if activeTween == tween then activeTween = nil end
				conn:Disconnect()
				return false
			end
			task.wait(0.05)
		end

		if activeTween == tween then activeTween = nil end
		conn:Disconnect()
		return completed
	end

	function MainScript.tryPickUpFurniture(session, piece, furnitureName)
		if not isSessionActive(session) then return false end
		local now = os.clock()
		if now - MainScript.lastPickUpAt < 0.14 then return false end

		local phase = getControllerPhase()
		if phase ~= nil and phase ~= "Placing" then
			logInfo("pickup skipped: phase =", tostring(phase))
			return false
		end

		local resolvedName = furnitureName
			or (typeof(piece) == "Instance" and (piece:GetAttribute(FurnitureFrenzyShared.FURNITURE_NAME_ATTRIBUTE) or piece.Name))

		if type(resolvedName) == "string" and resolvedName ~= "" then
			if fireControllerMessage("pick_up_furniture", resolvedName) then
				MainScript.lastPickUpAt = now
				logInfo("pickup fired via controller ->", resolvedName)
				return true
			end
		end

		if tryTriggerRegisteredInteraction("Pick Up Furniture", piece) then
			MainScript.lastPickUpAt = now
			logInfo("pickup fired via interaction ->", tostring(resolvedName))
			return true
		end

		if type(resolvedName) == "string" and resolvedName ~= "" and fireRouterMessage("pick_up_furniture", resolvedName) then
			MainScript.lastPickUpAt = now
			logInfo("pickup fired via router fallback ->", resolvedName)
			return true
		end

		logWarn("pickup failed for", tostring(resolvedName))
		return false
	end

	function MainScript.tryPlaceFurniture(session, placementPiece, placementId)
		if not isSessionActive(session) or type(placementId) ~= "string" or placementId == "" then return false end
		local now = os.clock()
		if now - MainScript.lastPlaceAt < 0.14 then return false end
		if typeof(placementPiece) == "Instance" and not isInstanceAlive(placementPiece) then return false end

		if fireControllerMessage("place_furniture", placementId) then
			MainScript.lastPlaceAt = now
			logInfo("place fired via controller ->", placementId)
			return true
		end

		if tryTriggerRegisteredInteraction("Place Furniture", placementPiece) then
			MainScript.lastPlaceAt = now
			logInfo("place fired via interaction ->", placementId)
			return true
		end

		if fireRouterMessage("place_furniture", placementId) then
			MainScript.lastPlaceAt = now
			logInfo("place fired via router fallback ->", placementId)
			return true
		end

		logWarn("place failed for", placementId)
		return false
	end

	local function isHologramTarget(inst)
		if not isInstanceAlive(inst) then return false end
		if inst:GetAttribute("FurnitureFrenzyGhosted") == true then return true end
		local attrName = inst:GetAttribute(FurnitureFrenzyShared.FURNITURE_NAME_ATTRIBUTE)
		if type(attrName) == "string" and attrName ~= "" then return true end
		local parent = inst.Parent
		return parent ~= nil and parent.Name == "Furniture" and inst.Name:match("^%x+%-%x+%-%x+%-%x+%-%x+$") ~= nil
	end

	function MainScript.getPendingPlacements(session)
		if not isSessionActive(session) then return {} end
		local interior = isFurnitureInteriorInstance(session.interior) and session.interior or findFurnitureInterior()
		if not interior then return {} end

		local placedSet = capturedController and rawget(capturedController, "placed")
		local hiddenId = capturedController and rawget(capturedController, "hidden_placement_id")
		local pending, seen = {}, {}

		for _, child in ipairs(interior:GetChildren()) do
			local furnitureFolder = child:FindFirstChild("Furniture")
			if furnitureFolder then
				for _, piece in ipairs(furnitureFolder:GetChildren()) do
					if (piece:IsA("Model") or piece:IsA("BasePart")) and not seen[piece.Name] and isHologramTarget(piece) then
						local alreadyPlaced = type(placedSet) == "table" and placedSet[piece.Name] == true and piece.Name ~= hiddenId
						if not alreadyPlaced then
							local part = MainScript.safeGetInteractionPart(piece)
							local targetObj = part or piece
							local cf = getPivotCFrame(targetObj)
							if cf then
								seen[piece.Name] = true
								local fname = piece:GetAttribute(FurnitureFrenzyShared.FURNITURE_NAME_ATTRIBUTE)
								table.insert(pending, {
									placementId = piece.Name,
									model = piece,
									furnitureName = (type(fname) == "string" and fname ~= "") and fname or nil,
									part = part,
									target = targetObj,
									position = cf.Position,
								})
							end
						end
					end
				end
			end
		end

		local root = getRootPart()
		if root and #pending > 1 then
			local origin = root.Position
			table.sort(pending, function(a, b)
				return (a.position - origin).Magnitude < (b.position - origin).Magnitude
			end)
		end
		return pending
	end

	local function resolveDepotTarget(session, furnitureName)
		if type(furnitureName) ~= "string" or furnitureName == "" then return nil end
		local interior = isFurnitureInteriorInstance(session.interior) and session.interior or findFurnitureInterior()
		if not interior then return nil end

		local view = capturedController and rawget(capturedController, "view")
		local depotPieces = view and rawget(view, "depot_pieces")
		if type(depotPieces) == "table" then
			local entry = depotPieces[furnitureName]
			if type(entry) == "table" and typeof(entry.position) == "Vector3" then
				return entry.position
			end
		end

		local named = interior:FindFirstChild(furnitureName)
		if isInstanceAlive(named) then return MainScript.safeGetInteractionPart(named) or named end
		local depotFolder = interior:FindFirstChild("Depot")
		if depotFolder then
			local spot = depotFolder:FindFirstChild(furnitureName, true)
			if isInstanceAlive(spot) then return MainScript.safeGetInteractionPart(spot) or spot end
		end
		return nil
	end

	function MainScript.tweenPickAndPlaceCycle(session, opts)
		opts = opts or {}
		local targetSession = session or MainScript.activeSession
		if not isSessionActive(targetSession) or cycleRunning then return false end

		cycleRunning = true
		setState("running", "tweening pick up -> place cycle")
		setStatus("Furniture Frenzy: placing furniture...")

		local pending = MainScript.getPendingPlacements(targetSession)
		logInfo("pending placements:", #pending)
		if #pending == 0 then
			emptyCycleStreak += 1
			cycleRunning = false
			if isSessionActive(targetSession) then setState("ready", "no pending placements") end
			return false
		end
		emptyCycleStreak = 0

		local speed = opts.speed or C.TweenSpeed or DEFAULT_TWEEN_SPEED
		local hoverOffset = opts.hoverOffset or DEFAULT_HOVER_OFFSET
		local stepDelay = opts.stepDelay or DEFAULT_STEP_DELAY

		for _, slot in ipairs(pending) do
			if not isSessionActive(targetSession) or not alive() or not C.AutoMinigames then break end
			local furnitureName = slot.furnitureName
			local placeTarget = slot.part or slot.target
			local depotTarget = resolveDepotTarget(targetSession, furnitureName)

			if depotTarget and placeTarget then
				local pickedUp = (furnitureName ~= nil and MainScript.getEquippedFurnitureName() == furnitureName)
				if not pickedUp then
					MainScript.tweenToTarget(depotTarget, speed, hoverOffset)
					if not isSessionActive(targetSession) then break end
					pickedUp = MainScript.tryPickUpFurniture(targetSession, typeof(depotTarget) == "Instance" and depotTarget or nil, furnitureName)
					if pickedUp then
						pickedUp = MainScript.waitForEquippedFurniture(furnitureName, EQUIP_TIMEOUT)
					end
				end
				if pickedUp and isSessionActive(targetSession) and MainScript.tweenToTarget(placeTarget, speed, hoverOffset) then
					MainScript.tryPlaceFurniture(targetSession, slot.model, slot.placementId)
				end
				task.wait(stepDelay)
			elseif placeTarget and MainScript.getEquippedFurnitureName() ~= nil then
				if MainScript.tweenToTarget(placeTarget, speed, hoverOffset) and isSessionActive(targetSession) then
					MainScript.tryPlaceFurniture(targetSession, slot.model, slot.placementId)
				end
				task.wait(stepDelay)
			end
		end

		cancelActiveTween()
		cycleRunning = false
		if isSessionActive(targetSession) then setState("ready", "cycle complete") end
		return true
	end

	local function resetToSearching(reason)
		local previous = MainScript.activeSession
		cancelActiveTween()
		MainScript.activeSession = nil
		cachedInterior = nil
		capturedController = nil
		cycleRunning = false
		emptyCycleStreak = 0
		enteredOnStart = false
		setState("searching", reason or "round ended")
		if previous and type(MainScript.onRoundEnded) == "function" then
			pcall(MainScript.onRoundEnded, previous, MainScript)
		end
	end

	local function monitorSessionUntilEnd(session, gen)
		local lastCycleAt = 0
		while alive() and gen == sessionGeneration and isSessionActive(session) do
			if C.AutoMinigames and not cycleRunning then
				setState("ready", "immediate logic active")
				local cooldown = emptyCycleStreak > 0 and EMPTY_BACKOFF_SECONDS or 0.75
				if MainScript.autoRunCycleOnReady and (os.clock() - lastCycleAt) >= cooldown then
					lastCycleAt = os.clock()
					task.spawn(MainScript.tweenPickAndPlaceCycle, session)
				end
			end
			task.wait(ACTIVE_POLL_INTERVAL)
		end
		if gen == sessionGeneration then resetToSearching("round ended") end
	end

	local function startSupervisorLoop()
		if loopRunning then return end
		loopRunning = true
		task.spawn(function()
			while alive() do
				if C.AutoMinigames and not isSessionActive(MainScript.activeSession) then
					if MainScript.activeSession ~= nil then
						resetToSearching("active session lost")
					else
						setState("searching", "waiting for live session")
					end
					if not isRewardsScreenVisible() and not isStaticGameInactive() then
						local interior = findFurnitureInterior()
						if interior then
							sessionGeneration += 1
							local gen = sessionGeneration
							local session = { minigame_id = MINIGAME_ID, interior = interior }
							MainScript.activeSession = session
							setState("found", interior:GetFullName())
							task.spawn(monitorSessionUntilEnd, session, gen)
						elseif not enteredOnStart and MainScript.autoEnterOnSearch and (os.clock() - lastEnterAttemptAt) >= 1.0 then
							enteredOnStart = true
							lastEnterAttemptAt = os.clock()
							task.spawn(MainScript.enterJoinCircle)
						end
					end
				end
				task.wait(MainScript.activeSession and ACTIVE_POLL_INTERVAL or SEARCH_POLL_INTERVAL)
			end
			loopRunning = false
		end)
	end

	function MainScript.runAuto()
		print("=== FurnitureFrenzy MainScript (0 GC) ===")
		print("MINIGAME_ID:", MINIGAME_ID, "| controller:", tostring(capturedController ~= nil))
		startSupervisorLoop()
		return true
	end

	function MainScript.stop()
		sessionGeneration += 1
		cancelActiveTween()
		MainScript.activeSession = nil
		cachedInterior = nil
		capturedController = nil
		cycleRunning = false
		emptyCycleStreak = 0
		enteredOnStart = false
		setState("stopped", "session destroyed")
	end

	task.defer(function()
		local ok, err = pcall(MainScript.runAuto)
		if not ok then warn("[FurnitureFrenzy] auto-run error:", err) end
	end)
end

-- ============================================================================
-- WILDLIFE TOUR LOGIC (0 GC + CAMERA AIM LOCK + PHOTODEBUG)
-- ============================================================================
local WildlifeTourScript = {}
do
	local WildlifeTourWildlifeScene = requireDirect({ "SharedModules", "ContentPacks", "Winter2026", "Game", "WildlifeTour", "WildlifeTourWildlifeScene" })
	local WildlifeTourTestOverrides = requireDirect({ "SharedModules", "ContentPacks", "Winter2026", "Game", "WildlifeTour", "WildlifeTourTestOverrides" })
	local WildlifeTourGreeter = requireDirect({ "SharedModules", "ContentPacks", "Winter2026", "Game", "WildlifeTour", "WildlifeTourGreeter" })
	local WildlifeTourMotions = requireDirect({ "SharedModules", "ContentPacks", "Winter2026", "Game", "WildlifeTour", "WildlifeTourMotions" })
	local WildlifeTourWildPet = requireDirect({ "SharedModules", "ContentPacks", "Winter2026", "Game", "WildlifeTour", "WildlifeTourWildPet" })
	local WildlifeTourDefinition = requireDirect({ "SharedModules", "ContentPacks", "Winter2026", "Game", "WildlifeTour", "WildlifeTourDefinition" })
	local WildlifeTourPhotoDebug = requireDirect({ "SharedModules", "ContentPacks", "Winter2026", "Game", "WildlifeTour", "WildlifeTourPhotoDebug" }) or loadMod("WildlifeTourPhotoDebug", "WildPhotoDebug")
	local WildlifeTourAlbum = requireDirect({ "SharedModules", "ContentPacks", "Winter2026", "Game", "WildlifeTour", "WildlifeTourAlbum" })
	local WildlifeTourPostGame = requireDirect({ "SharedModules", "ContentPacks", "Winter2026", "Game", "WildlifeTour", "WildlifeTourPostGame" })

	local activeProbe = nil
	local cachedScene = nil
	local cachedShutterBtn = nil
	local lastUiScan = 0
	local lastStateSig = nil
	local lastShotAt = 0
	local lastSubmitAt = 0
	local photoDebugWrapped = false

	local shotCountByEnc = {}
	local shotCountByKind = {}
	local photographedKinds = {}

	local function safe_rawget(tbl, key)
		if type(tbl) ~= "table" then
			return nil
		end
		local ok, val = pcall(rawget, tbl, key)
		return ok and val or nil
	end

	local function resolve_fn(tbl, name)
		if type(tbl) ~= "table" then
			return nil
		end
		local direct = safe_rawget(tbl, name)
		if type(direct) == "function" then
			return direct
		end
		local okMt, mt = pcall(getmetatable, tbl)
		if okMt and type(mt) == "table" then
			local idx = safe_rawget(mt, "__index")
			if type(idx) == "table" and type(idx[name]) == "function" then
				return idx[name]
			end
			if type(mt[name]) == "function" then
				return mt[name]
			end
		end
		local okIdx, val = pcall(function()
			return tbl[name]
		end)
		if okIdx and type(val) == "function" then
			return val
		end
		return nil
	end

	local function is_scene_valid(scene)
		if type(scene) ~= "table" then
			return false
		end
		if safe_rawget(scene, "is_destroyed") == true then
			return false
		end
		local folder = safe_rawget(scene, "folder")
		return typeof(folder) == "Instance" and folder.Parent == Workspace
	end

	pcall(function()
		if type(WildlifeTourTestOverrides) == "table" then
			local probeFn = resolve_fn(WildlifeTourTestOverrides, "probe")
			if probeFn then
				local okP, p = pcall(probeFn)
				if okP and type(p) == "table" then
					activeProbe = p
				end
			end
			local origSetProbe = rawget(WildlifeTourTestOverrides, "set_probe")
			if type(origSetProbe) == "function" then
				WildlifeTourTestOverrides.set_probe = function(p, ...)
					activeProbe = (type(p) == "table") and p or nil
					cachedScene = nil
					return origSetProbe(p, ...)
				end
			end
		end
	end)

	pcall(function()
		if type(WildlifeTourWildlifeScene) == "table" then
			local origNew = rawget(WildlifeTourWildlifeScene, "new")
			if type(origNew) == "function" then
				WildlifeTourWildlifeScene.new = function(...)
					local sceneObj = origNew(...)
					if type(sceneObj) == "table" then
						cachedScene = sceneObj
					end
					return sceneObj
				end
			end
		end
	end)

	local function get_live_probe_and_scene()
		if type(WildlifeTourTestOverrides) == "table" then
			local probeFn = resolve_fn(WildlifeTourTestOverrides, "probe")
			if probeFn then
				local okP, p = pcall(probeFn)
				if okP and type(p) == "table" then
					activeProbe = p
				end
			end
		end

		local probe = activeProbe
		local scene = nil

		if type(probe) == "table" then
			local sceneGetter = resolve_fn(probe, "scene")
			if sceneGetter then
				local okS, s = pcall(sceneGetter)
				if okS and is_scene_valid(s) then
					scene = s
					cachedScene = s
				end
			else
				local rawScene = safe_rawget(probe, "scene")
				if is_scene_valid(rawScene) then
					scene = rawScene
					cachedScene = rawScene
				end
			end
		end

		if not scene and is_scene_valid(cachedScene) then
			scene = cachedScene
		end

		return probe, scene
	end

	local function get_shots_taken(probe)
		if type(probe) ~= "table" then
			return 0
		end
		local fn = resolve_fn(probe, "shots_taken")
		if fn then
			local ok, val = pcall(fn)
			if ok and type(val) == "number" then
				return val
			end
		end
		local rawVal = safe_rawget(probe, "shots_taken")
		return type(rawVal) == "number" and rawVal or 0
	end

	local function is_probe_locked(probe)
		if type(probe) ~= "table" then
			return false
		end
		local lockKeys = { "are_photos_locked", "is_touch_shutter_locked", "is_frame_held", "is_capture_pending" }
		for i = 1, #lockKeys do
			local key = lockKeys[i]
			local fn = resolve_fn(probe, key)
			if fn then
				local ok, res = pcall(fn)
				if ok and res == true then
					return true
				end
			elseif safe_rawget(probe, key) == true then
				return true
			end
		end
		return false
	end

	local function clear_camera_aim()
		local setAimFn = resolve_fn(WildlifeTourTestOverrides, "set_aim")
		if setAimFn then
			pcall(setAimFn, nil)
		end
	end

	local function reset_round_tracking()
		table.clear(shotCountByEnc)
		table.clear(shotCountByKind)
		table.clear(photographedKinds)
		cachedScene = nil
		cachedShutterBtn = nil
		clear_camera_aim()
	end

	local function check_minigame_state()
		local wsFolder = Workspace:FindFirstChild("WildlifeTourWildlifeScene")
		local inFolder = wsFolder ~= nil and wsFolder:IsA("Folder")

		if not inFolder then
			if lastStateSig ~= "IDLE" then
				lastStateSig = "IDLE"
				reset_round_tracking()
				print("[Wildlife] in_game=false (idle)")
			end
			return false, nil, nil
		end

		local probe, scene = get_live_probe_and_scene()
		local shotsVal = get_shots_taken(probe)
		local locked = is_probe_locked(probe)

		local kindCount = 0
		for _ in pairs(photographedKinds) do
			kindCount = kindCount + 1
		end

		local sig = table.concat({
			tostring(inFolder),
			tostring(probe ~= nil),
			tostring(scene ~= nil),
			tostring(shotsVal),
			tostring(kindCount),
			tostring(locked),
		}, "|")

		if sig ~= lastStateSig then
			lastStateSig = sig
			print(string.format(
				"[Wildlife] in_game=true | probe=%s | scene=%s | shots=%s | species=%d | locked=%s",
				tostring(probe ~= nil),
				tostring(scene ~= nil),
				tostring(shotsVal),
				kindCount,
				tostring(locked)
			))
		end

		return inFolder and scene ~= nil and not locked, probe, scene
	end

	local function is_new_or_under_cap(kind, encId)
		if kind == nil then
			return false
		end
		local isGreeterFn = resolve_fn(WildlifeTourGreeter, "is_greeter")
		if isGreeterFn then
			local okG, isGr = pcall(isGreeterFn, kind)
			if okG and isGr == true then
				return false
			end
		end
		if photographedKinds[kind] == true then
			return false
		end
		local kindKey = tostring(kind)
		if (shotCountByKind[kindKey] or 0) >= 2 then
			return false
		end
		if encId ~= nil then
			local encKey = tostring(encId)
			if (shotCountByEnc[encKey] or 0) >= 2 then
				return false
			end
		end
		return true
	end

	local function get_pet_target_position(pet)
		if type(pet) ~= "table" then
			return nil
		end
		local shape = safe_rawget(pet, "shape")
		local poseBoxFn = resolve_fn(WildlifeTourWildPet, "pose_box")
		if shape and poseBoxFn then
			local okBox, cf, bMin, bMax = pcall(poseBoxFn, shape)
			if okBox and typeof(cf) == "CFrame" and typeof(bMin) == "Vector3" and typeof(bMax) == "Vector3" then
				return cf * ((bMin + bMax) / 2)
			end
		end
		local anchor = shape and safe_rawget(shape, "anchor")
		if typeof(anchor) == "Instance" and anchor:IsA("BasePart") then
			return anchor.Position
		end
		local model = safe_rawget(pet, "model")
		if typeof(model) == "Instance" and model:IsA("Model") then
			local okP, piv = pcall(model.GetPivot, model)
			if okP and typeof(piv) == "CFrame" then
				return piv.Position
			end
		end
		return nil
	end

	local function find_best_visible_pet(probe, scene)
		local cam = Workspace.CurrentCamera
		if not cam or type(scene) ~= "table" then
			return nil
		end

		local aimedFn = resolve_fn(scene, "aimed")
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		local excludeList = { safe_rawget(scene, "folder") }
		if LP and LP.Character then
			table.insert(excludeList, LP.Character)
		end
		local sleighObj = nil
		if type(probe) == "table" then
			local slFn = resolve_fn(probe, "sleigh")
			if slFn then
				local okSl, sl = pcall(slFn)
				if okSl and typeof(sl) == "Instance" then
					sleighObj = sl
					table.insert(excludeList, sl)
				end
			end
		end
		params.FilterDescendantsInstances = excludeList

		if aimedFn then
			local ok, target = pcall(aimedFn, scene, cam, 0.85, 220, params)
			if ok and type(target) == "table" then
				local spawn = safe_rawget(target, "spawn")
				local kind = spawn and safe_rawget(spawn, "kind") or safe_rawget(target, "kind")
				local encId = spawn and safe_rawget(spawn, "encounter_id") or nil
				if is_new_or_under_cap(kind, encId) then
					return target, kind, encId, sleighObj
				end
			end
		end

		local pets = safe_rawget(scene, "pets")
		if type(pets) == "table" then
			local camPos = cam.CFrame.Position
			local bestPet, bestKind, bestEnc, bestDist = nil, nil, nil, 180
			for i = 1, #pets do
				local pet = pets[i]
				local model = safe_rawget(pet, "model")
				if typeof(model) == "Instance" and model.Parent ~= nil then
					local spawn = safe_rawget(pet, "spawn")
					local kind = spawn and safe_rawget(spawn, "kind") or safe_rawget(pet, "kind")
					local encId = spawn and safe_rawget(spawn, "encounter_id") or nil
					if is_new_or_under_cap(kind, encId) then
						local pos = get_pet_target_position(pet)
						if pos then
							local d = (pos - camPos).Magnitude
							if d >= 12 and d < bestDist then
								bestDist, bestPet, bestKind, bestEnc = d, pet, kind, encId
							end
						end
					end
				end
			end
			if bestPet then
				return bestPet, bestKind, bestEnc, sleighObj
			end
		end
		return nil
	end

	local function aim_camera_at_pet(pet, sleighObj)
		local cam = Workspace.CurrentCamera
		local setAimFn = resolve_fn(WildlifeTourTestOverrides, "set_aim")
		local yawOfFn = resolve_fn(WildlifeTourMotions, "yaw_of")
		local yawDeltaFn = resolve_fn(WildlifeTourMotions, "yaw_delta")
		if not cam or not setAimFn or not yawOfFn or not yawDeltaFn then
			return false
		end

		local targetPos = get_pet_target_position(pet)
		if not targetPos then
			return false
		end

		local eyePos = cam.CFrame.Position
		local headingLook = cam.CFrame.LookVector
		if typeof(sleighObj) == "Instance" and sleighObj:IsA("Model") and sleighObj.PrimaryPart then
			headingLook = sleighObj.PrimaryPart.CFrame.LookVector
			local eyeOffset = safe_rawget(WildlifeTourDefinition, "EYE_OFFSET")
			if typeof(eyeOffset) == "Vector3" then
				eyePos = sleighObj.PrimaryPart.CFrame * eyeOffset
			end
		end

		local delta = targetPos - eyePos
		if delta.Magnitude < 1 then
			return false
		end
		local dir = delta.Unit
		local relYaw = yawDeltaFn(yawOfFn(headingLook), yawOfFn(dir))
		local pitch = math.asin(math.clamp(dir.Y, -0.999, 0.999))
		local zoomVal = math.clamp(delta.Magnitude / 35, 1.6, 3.0)

		pcall(setAimFn, { yaw = relYaw, pitch = pitch, zoom = zoomVal })
		RunService.RenderStepped:Wait()
		RunService.RenderStepped:Wait()
		return true
	end

	local function get_shutter_button(now)
		if cachedShutterBtn and cachedShutterBtn.Parent and cachedShutterBtn:IsDescendantOf(game) then
			if cachedShutterBtn:IsA("GuiButton") and cachedShutterBtn.Visible and cachedShutterBtn.Active then
				return cachedShutterBtn
			end
		end
		if (now - lastUiScan) < 8.0 or not LP then
			return nil
		end
		lastUiScan = now
		local pGui = LP:FindFirstChildOfClass("PlayerGui")
		if not pGui then
			return nil
		end
		for _, desc in ipairs(pGui:GetDescendants()) do
			if desc:IsA("GuiButton") then
				local nLower = string.lower(desc.Name)
				if string.find(nLower, "shutter", 1, true)
					or string.find(nLower, "camera", 1, true)
					or string.find(nLower, "photo", 1, true)
					or string.find(nLower, "snap", 1, true)
					or string.find(nLower, "capture", 1, true)
				then
					cachedShutterBtn = desc
					if desc.Visible and desc.Active then
						return desc
					end
				end
			end
		end
		return nil
	end

	local function trigger_shot(now)
		local didRequest = false
		local reqFn = resolve_fn(WildlifeTourTestOverrides, "request_shot")
		if reqFn and pcall(reqFn) then
			didRequest = true
		end
		local didUi = false
		if typeof(firesignal) == "function" then
			local btn = get_shutter_button(now)
			if btn and btn.Visible and btn.Active then
				pcall(firesignal, btn.Activated)
				didUi = true
			end
		end
		return didRequest or didUi, didRequest, didUi
	end

	local function try_submit_round(probe, now)
		if (now - lastSubmitAt) < 2.5 then
			return
		end
		local did = false
		if type(probe) == "table" then
			for _, key in ipairs({ "submit", "finish", "submit_ride" }) do
				local fn = resolve_fn(probe, key)
				if fn then
					pcall(fn)
					did = true
				end
			end
		end
		local shotsVal = get_shots_taken(probe)
		local getRideFn = resolve_fn(WildlifeTourAlbum, "get_ride")
		local queueFn = resolve_fn(WildlifeTourPostGame, "queue")
		if shotsVal > 0 and getRideFn and not getRideFn() and queueFn then
			pcall(queueFn)
			did = true
		end
		local pGui = LP and LP:FindFirstChildOfClass("PlayerGui")
		if pGui and typeof(firesignal) == "function" then
			for _, desc in ipairs(pGui:GetDescendants()) do
				if desc:IsA("GuiButton") and desc.Visible and desc.Active then
					local nLower = string.lower(desc.Name)
					local tLower = ""
					for _, sub in ipairs(desc:GetDescendants()) do
						if sub:IsA("TextLabel") and sub.Visible then
							tLower = tLower .. " " .. string.lower(tostring(sub.Text or ""))
						end
					end
					if string.find(nLower, "submit", 1, true) or string.find(tLower, "submit", 1, true) then
						pcall(firesignal, desc.Activated)
						pcall(firesignal, desc.MouseButton1Click)
						did = true
					end
				end
			end
		end
		if did then
			lastSubmitAt = now
		end
	end

	if not photoDebugWrapped then
		photoDebugWrapped = true
		pcall(function()
			if type(WildlifeTourPhotoDebug) == "table" then
				local function wrap_method(tbl, name)
					local orig = rawget(tbl, name)
					if type(orig) ~= "function" then return end
					tbl[name] = function(...)
						local n = select("#", ...)
						local firstArg = (n >= 1) and select(1, ...) or nil
						print(string.format("[PhotoDebug:%s] called with %d arg(s)", tostring(name), n))
						if type(firstArg) == "table" then
							print(string.format("  arg1.index=%s | arg1.ride_seconds=%s", tostring(rawget(firstArg, "index")), tostring(rawget(firstArg, "ride_seconds"))))
						elseif n >= 1 then
							print("  arg1=", tostring(firstArg))
						end
						return orig(...)
					end
				end
				wrap_method(WildlifeTourPhotoDebug, "record")
				wrap_method(WildlifeTourPhotoDebug, "add_capture")
				wrap_method(WildlifeTourPhotoDebug, "show")
				wrap_method(WildlifeTourPhotoDebug, "save")
				print("[PhotoDebug] Monitor attached")
			end
		end)
	end

	function WildlifeTourScript.step()
		if not alive() or not C.AutoMinigames then
			clear_camera_aim()
			return
		end
		local now = os.clock()
		local canShoot, probe, scene = check_minigame_state()
		if probe or Workspace:FindFirstChild("WildlifeTourWildlifeScene") then
			try_submit_round(probe, now)
		end
		if canShoot and scene then
			setStatus("Wildlife Tour: shooting photos...")
			local target, kind, encId, sleighObj = find_best_visible_pet(probe, scene)
			if target and (now - lastShotAt) >= 1.2 then
				lastShotAt = now
				local aimed = aim_camera_at_pet(target, sleighObj)
				local kindKey = tostring(kind)
				shotCountByKind[kindKey] = (shotCountByKind[kindKey] or 0) + 1
				if shotCountByKind[kindKey] >= 2 then
					photographedKinds[kind] = true
				end
				if encId ~= nil then
					local encKey = tostring(encId)
					shotCountByEnc[encKey] = (shotCountByEnc[encKey] or 0) + 1
				end
				local fired, didReq, didUi = trigger_shot(os.clock())
				task.delay(0.15, clear_camera_aim)
				print(string.format("[AutoPhoto] kind=%s | enc=%s | aimed=%s | fired=%s (req=%s, ui=%s)", kindKey, tostring(encId), tostring(aimed), tostring(fired), tostring(didReq), tostring(didUi)))
			end
		end
	end

	function WildlifeTourScript.stop()
		clear_camera_aim()
		reset_round_tracking()
	end

	task.spawn(function()
		while alive() do
			if C.AutoMinigames and Workspace:FindFirstChild("WildlifeTourWildlifeScene") then
				pcall(WildlifeTourScript.step)
				task.wait(0.4)
			else
				task.wait(1.2)
			end
		end
	end)
end

local function clearJoinHold()
	MgState.isJoining = false
	MgState.waitingStart = false
	MgState.waitingClock = 0
	MgState.intermissionHoldUntil = 0
	MgState.inIntermission = false
	MgState.queuedTs = nil
	MgState.activeAutoGame = nil
end

local function awaitVal(val)
	if typeof(val) == "table" and typeof(val.await) == "function" then
		return val:await()
	end
	if typeof(val) == "table" and typeof(val.andThen) == "function" then
		local done, ok, out = false, false, nil
		val:andThen(function(r)
			ok = true
			out = r
			done = true
		end):catch(function(e)
			ok = false
			out = e
			done = true
		end)
		local s = os.clock()
		while alive() and not done and (os.clock() - s) < 10 do
			task.wait(0.05)
		end
		if not done then
			return false, "timeout"
		end
		return ok, out
	end
	return true, val
end

local function getInvCat(cat)
	local inv = readClientData("inventory")
	return (type(inv) == "table" and type(inv[cat]) == "table") and inv[cat] or {}
end

local function normalizeSeconds(ts)
	local n = tonumber(ts)
	if not n or n <= 0 then
		return nil
	end
	return n > 1e11 and (n / 1000) or n
end

local function friendlyItemName(id)
	if type(id) ~= "string" or id == "" then
		return "Unknown"
	end
	if Mod.InventoryDB then
		for _, cat in pairs(Mod.InventoryDB) do
			if type(cat) == "table" and type(cat[id]) == "table" and cat[id].name then
				return tostring(cat[id].name)
			end
		end
	end
	if Mod.FurnitureDB and type(Mod.FurnitureDB[id]) == "table" and Mod.FurnitureDB[id].name then
		return tostring(Mod.FurnitureDB[id].name)
	end
	return (id:gsub("^lures_%d+_", ""):gsub("_", " "):gsub("(%a)([%w']*)", function(a, b)
		return a:upper() .. b:lower()
	end))
end

local function formatRemainingHMS(sec)
	local total = math.max(0, math.floor(sec))
	return string.format("%02d:%02d:%02d", math.floor(total / 3600), math.floor((total % 3600) / 60), total % 60)
end

local function getLiveNow()
	if Mod.LiveOpsTime and type(Mod.LiveOpsTime.now) == "function" then
		local ok, v = pcall(Mod.LiveOpsTime.now)
		if ok and type(v) == "number" then
			return v
		end
	end
	return os.time()
end

local function fmtMMSS(sec)
	local c = math.max(0, math.floor(tonumber(sec) or 0))
	return string.format("%02d:%02d", math.floor(c / 60), c % 60)
end

local function getCycle(key)
	local ts, id = nil, nil
	pcall(function()
		local obj = readClientData(key)
		if type(obj) == "table" then
			ts = tonumber(obj.timestamp or obj.next_timestamp)
			id = obj.identifier
		elseif type(obj) == "number" then
			ts = obj
		end
	end)
	return ts, id
end

local function getRemForCycle(key)
	local ts = select(1, getCycle(key))
	return ts and math.max(0, math.floor(ts - getLiveNow())) or nil
end

local function getClosestMinigame()
	local now = getLiveNow()
	local candidates = {
		{ id = Cfg.MINIGAME_ID,  key = "prophunt_2026_cycle_timestamp" },
		{ id = Cfg.WILDLIFE_ID,  key = "wildlife_tour_cycle_timestamp" },
		{ id = Cfg.FURNITURE_ID, key = "furniture_frenzy_cycle_timestamp" },
	}
	local bestId, bestRem, bestTs = nil, nil, nil
	for i = 1, #candidates do
		local ts = select(1, getCycle(candidates[i].key))
		if ts then
			local rem = math.max(0, math.floor(ts - now))
			if bestRem == nil or rem < bestRem then
				bestId, bestRem, bestTs = candidates[i].id, rem, ts
			end
		end
	end
	return bestId, bestRem, bestTs
end

local function isAnyMinigameAboutToStart()
	local now = getLiveNow()
	local guard = (Cfg.TRIGGER_SEC or 50) + (Cfg.PRE_JOIN_BUFFER_SEC or 10)
	for _, key in ipairs({ "prophunt_2026_cycle_timestamp", "wildlife_tour_cycle_timestamp", "furniture_frenzy_cycle_timestamp" }) do
		local ts = select(1, getCycle(key))
		if ts and (ts - now) <= guard then
			return true
		end
	end
	return false
end

local function cancelActiveFarmMovement()
	pcall(function()
		close_focus_pet_app()
		close_dialog_app()
		local char = LP.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if hum then
			hum.Sit = false
			hum.Jump = true
			if hrp then
				hum:MoveTo(hrp.Position)
			end
		end
		if FarmModule and FarmModule.heldToolUnique then
			invokeRoute("ToolAPI/Unequip", FarmModule.heldToolUnique, {})
			FarmModule.heldToolUnique = nil
		end
		if FarmModule then
			FarmModule.farmTaskLock = false
			FarmModule.farmSubjectKey = nil
			FarmModule.farmNeedName = nil
		end
	end)
end

local function getLocName()
	local im = Mod.InteriorsM
	if not im or type(im.get_current_location) ~= "function" then
		return nil
	end
	local ok, loc = pcall(im.get_current_location)
	if not ok then
		ok, loc = pcall(im.get_current_location, im)
	end
	if not ok or type(loc) ~= "table" then
		return nil
	end
	if type(loc.destination_id) == "string" and loc.destination_id ~= "" then
		return loc.destination_id
	end
	if type(loc.location_name) == "string" and loc.location_name ~= "" then
		return loc.location_name
	end
	if typeof(loc.container) == "Instance" and loc.container.Name ~= "" then
		return loc.container.Name
	end
	return nil
end

local function getJoinDest(mgId)
	if Mod.MinigameReg and type(Mod.MinigameReg.entries) == "table" then
		for _, entry in pairs(Mod.MinigameReg.entries) do
			if entry.definition and entry.definition.id == mgId
				and entry.launcher and entry.launcher.join_zone and entry.launcher.join_zone.destination_id then
				return entry.launcher.join_zone.destination_id
			end
		end
	end
	if Mod.MinigameMgr and type(Mod.MinigameMgr.get_all) == "function" then
		local ok, all = pcall(Mod.MinigameMgr.get_all)
		if ok and type(all) == "table" then
			for i = 1, #all do
				if all[i].minigame_id == mgId and all[i].join_zone_destination_id then
					return all[i].join_zone_destination_id
				end
			end
		end
	end
	return nil
end

local function getJoinPart(mgId)
	local sm = Workspace:FindFirstChild("StaticMap")
	local tl = sm and sm:FindFirstChild("TeleportLocations")
	return tl and tl:FindFirstChild(mgId) or nil
end

local function getActiveInteriorGameMode()
	local ints = Workspace:FindFirstChild("Interiors")
	if ints then
		for _, child in ipairs(ints:GetChildren()) do
			local name = child.Name
			if string.sub(name, 1, 18) == "ProphuntInterior::" then
				return "prophunt", child
			end
			if string.sub(name, 1, 21) == "WildlifeTourInterior::" then
				return "wildlife", child
			end
			if string.sub(name, 1, 23) == "FurnitureFrenzyInterior" then
				return "furniture_frenzy", child
			end
		end
	end
	local wildScene = Workspace:FindFirstChild("WildlifeTourWildlifeScene")
	if wildScene and wildScene:IsA("Folder") then
		return "wildlife", wildScene
	end
	return nil, nil
end

local function isInToyShop()
	local ints = Workspace:FindFirstChild("Interiors")
	if ints and ints:FindFirstChild("Christmas2026ToyShop") then
		return true
	end
	local n = getLocName()
	if not n then
		return false
	end
	local low = string.lower(n)
	local jd = getJoinDest(Cfg.MINIGAME_ID)
	return (jd and low == string.lower(tostring(jd))) or string.find(low, "christmas2026toyshop", 1, true) ~= nil
end

local function isInWildInt()
	return getActiveInteriorGameMode() == "wildlife"
end

local function isInPropHuntWorkspace()
	return getActiveInteriorGameMode() == "prophunt"
end

local function isAnyMinigameInteriorActive()
	return getActiveInteriorGameMode() ~= nil
end

local function hasWatchedInteriorPresent()
	local ints = Workspace:FindFirstChild("Interiors")
	if not ints then
		return nil
	end
	for name in pairs(WATCHED_INTERIORS) do
		if ints:FindFirstChild(name) then
			return name
		end
	end
	return nil
end

local function findInteriorJoinZone(interiorName)
	if not interiorName then
		return nil
	end
	local ints = Workspace:FindFirstChild("Interiors")
	local intModel = ints and ints:FindFirstChild(interiorName)
	if not intModel then
		return nil
	end
	if interiorName == "Christmas2026ToyShop" then
		local jz = intModel:FindFirstChild("prophunt_2026_join_zone", true)
		return (jz and jz:FindFirstChild("Ring", true)) or jz
	elseif interiorName == "WinterWildernessInterior" then
		return intModel:FindFirstChild("JoinCircle", true)
			or intModel:FindFirstChild("wildlife_tour_join_zone", true)
			or intModel:FindFirstChild("JoinZone", true)
	elseif interiorName == "CandyShoppeInterior" then
		local jz = intModel:FindFirstChild("furniture_frenzy_join_zone", true)
		return (jz and jz:FindFirstChild("Ring", true)) or jz or intModel:FindFirstChild("JoinZone", true) or intModel:FindFirstChild("JoinCircle", true)
	end
	return nil
end

local function isResumeInteriorReady()
	return hasWatchedInteriorPresent() ~= nil and not isAnyMinigameInteriorActive()
end

local function is_inside(joinZoneModel, worldPos)
	if not (joinZoneModel and typeof(worldPos) == "Vector3") then
		return false
	end
	local collider = joinZoneModel:IsA("BasePart") and joinZoneModel or joinZoneModel:FindFirstChild("Collider", true)
	if not (collider and collider:IsA("BasePart")) then
		return false
	end
	local cf = collider.CFrame
	local sz = collider.Size
	local invZoneCf = CFrame.fromMatrix(
		cf.Position,
		cf.XVector / math.max(sz.X, 1e-4),
		cf.YVector / math.max(sz.Y, 1e-4),
		cf.ZVector / math.max(sz.Z, 1e-4)
	):Inverse()
	local localPos = invZoneCf * worldPos
	local radialSq = (localPos.Z * localPos.Z) + (localPos.Y * localPos.Y)
	return math.abs(localPos.X) <= 0.5 and radialSq <= 0.25
end

local function getCharParts(char)
	if not char or typeof(char) ~= "Instance" or not char.Parent then
		return nil, nil, nil
	end
	if Mod.CharWrapper and typeof(Mod.CharWrapper.get) == "function" then
		local ok, w = pcall(Mod.CharWrapper.get, char)
		if not ok or type(w) ~= "table" or (w.char and w.char ~= char) then
			return nil, nil, nil
		end
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local hrp = char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart
	if not hum or not hrp or not hrp:IsA("BasePart") or not hrp.Parent then
		return nil, nil, nil
	end
	return char, hum, hrp
end

local function getTargetCF(target)
	if not target or not target.Parent then
		return nil, nil
	end
	if target:IsA("BasePart") then
		return target.CFrame, target
	elseif target:IsA("Model") then
		return target:GetPivot(), target.PrimaryPart or target:FindFirstChildWhichIsA("BasePart", true)
	elseif target:IsA("Attachment") then
		return target.WorldCFrame, (target.Parent and target.Parent:IsA("BasePart")) and target.Parent or nil
	end
	local p = target:FindFirstChildWhichIsA("BasePart", true)
	return p and p.CFrame or nil, p
end

local function touchParts(char, targetPart)
	if typeof(firetouchinterest) ~= "function" or not char or not targetPart then
		return
	end
	local part = targetPart:IsA("BasePart") and targetPart or targetPart:FindFirstChildWhichIsA("BasePart", true)
	local hrp = part and (char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart)
	if hrp and hrp:IsA("BasePart") and hrp.Parent and part.Parent then
		pcall(firetouchinterest, hrp, part, 0)
		task.wait(Cfg.TOUCH_HOLD)
		if hrp.Parent and part.Parent then
			pcall(firetouchinterest, hrp, part, 1)
		end
	end
end

local function getPropPhase()
	if not Mod.PropState or type(Mod.PropState.get) ~= "function" then
		return ""
	end
	local ok, p = pcall(function()
		local s = Mod.PropState.get()
		return s and tostring(s.phase or "") or ""
	end)
	return ok and p or ""
end

local function hasActiveProp()
	if isInPropHuntWorkspace() then
		return true
	end
	local p = getPropPhase()
	return p ~= "" and p ~= "Idle" and p ~= "Intermission" and p ~= "Lobby" and p ~= "Starting"
end

local function isBlockedByMinigameGate()
	if getActiveInteriorGameMode() ~= nil then
		return true
	end
	if CircleLock.active or MgState.isJoining or MgState.waitingStart or MgState.inIntermission or MgState.withinJoinWindow then
		return true
	end
	if isAnyMinigameAboutToStart() then
		return true
	end
	if MgState.awaitingInteriorAfterMinigame and not isResumeInteriorReady() then
		return true
	end
	return false
end

local function isHoldingIntermission()
	return isBlockedByMinigameGate()
end

local function getTitleState()
	local pg = LP:FindFirstChildOfClass("PlayerGui")
	local app = pg and pg:FindFirstChild("MinigameInGameApp")
	if not app or not app:IsA("ScreenGui") or not app.Enabled then
		return false, ""
	end
	local b = app:FindFirstChild("Body")
	local m = b and b:FindFirstChild("Middle")
	local c = m and m:FindFirstChild("Container")
	local l = c and c:FindFirstChild("TitleLabel")
	if l and (l:IsA("TextLabel") or l:IsA("TextBox")) and l.Visible then
		local t = tostring(l.Text or "")
		return t ~= "", t
	end
	return false, ""
end

local function isInMinigame()
	local tAct, tTxt = getTitleState()
	local loc = getLocName()
	local inPropMap = loc ~= nil and string.find(string.lower(loc), "prophunt", 1, true) ~= nil
	local inWild = Workspace:FindFirstChild("WildlifeTourWildlifeScene") ~= nil
	local inFurniture = getActiveInteriorGameMode() == "furniture_frenzy"
	if hasActiveProp() or inPropMap or inWild or inFurniture then
		return true, tAct, tTxt
	end
	if isInToyShop() then
		return false, false, ""
	end
	local pg = LP:FindFirstChildOfClass("PlayerGui")
	local app = pg and pg:FindFirstChild("MinigameInGameApp")
	local appEn = app and app:IsA("ScreenGui") and app.Enabled
	return tAct or (appEn and not isHoldingIntermission()), tAct, tTxt
end

local function syncWildlifeRideCount()
	pcall(function()
		local active = isInWildInt()
		if not active and type(Mod.WildAlbum) == "table" and type(Mod.WildAlbum.get_ride) == "function" then
			local ok, ride = pcall(Mod.WildAlbum.get_ride)
			active = ok and ride ~= nil
		end
		if active then
			MgState.hadActiveRide = true
		elseif MgState.hadActiveRide then
			MgState.hadActiveRide = false
			S.rides = (tonumber(S.rides) or 0) + 1
			log("Wildlife Tour ride completed (#" .. tostring(S.rides) .. ")")
		end
	end)
	return tonumber(S.rides) or 0
end

local function enterSafe(dest, door, opts)
	local im = Mod.InteriorsM
	if not im or type(im.enter) ~= "function" then
		return false
	end
	local settings = type(opts) == "table" and opts or {}
	if settings.house_owner == nil then
		settings.house_owner = LP
	end
	if pcall(im.enter, dest, door, settings, nil) then
		return true
	end
	setIdentitySafe(2)
	return pcall(im.enter, dest, door, settings, nil)
end

local function waitSafeEnter()
	local s, im = os.clock(), Mod.InteriorsM
	while alive() and (os.clock() - s) < 6 do
		local ent = im and im.entering == true
		local f = Mod.ForcedState and type(Mod.ForcedState.is_enabled) == "function" and select(2, pcall(Mod.ForcedState.is_enabled)) == true
		if not ent and not f then
			break
		end
		task.wait(0.15)
	end
end

local function releaseCircleLock()
	CircleLock.active = false
	CircleLock.minigameId = nil
	CircleLock.interiorName = nil
	CircleLock.zoneRef = nil
	CircleLock.lockedAt = 0
	if CircleLock.holdConn then
		pcall(function()
			CircleLock.holdConn:Disconnect()
		end)
		CircleLock.holdConn = nil
	end
end

local function enforceCircleAnchor(forceTouch)
	if not CircleLock.active or not alive() or isAnyMinigameInteriorActive() then
		releaseCircleLock()
		return
	end
	local interiorName = CircleLock.interiorName or hasWatchedInteriorPresent()
	local jz = findInteriorJoinZone(interiorName)
	if not jz then
		return
	end
	CircleLock.zoneRef = jz
	local char, hum, hrp = getCharParts(LP.Character)
	if not (char and hum and hrp) then
		return
	end
	local cf, tp = getTargetCF(jz)
	if not cf then
		return
	end
	if not is_inside(jz, hrp.Position) or (os.clock() - CircleLock.lastTpAt) >= 1.25 then
		CircleLock.lastTpAt = os.clock()
		pcall(function()
			hum.Sit = false
			hrp.Anchored = false
			hrp.AssemblyLinearVelocity = Vector3.zero
			hrp.CFrame = cf + Cfg.TP_OFFSET
		end)
		if forceTouch or typeof(firetouchinterest) == "function" then
			touchParts(char, tp or jz)
		end
	end
end

local function engageCircleLock(mgId, interiorName)
	if isAnyMinigameInteriorActive() then
		releaseCircleLock()
		return
	end
	cancelActiveFarmMovement()
	CircleLock.active = true
	CircleLock.minigameId = mgId or CircleLock.minigameId
	CircleLock.interiorName = interiorName or CircleLock.interiorName
	CircleLock.lockedAt = os.clock()
	if not CircleLock.holdConn then
		CircleLock.holdConn = track(RunService.Heartbeat:Connect(function()
			if not alive() or not CircleLock.active then
				return
			end
			if isAnyMinigameInteriorActive() then
				releaseCircleLock()
				return
			end
			enforceCircleAnchor(false)
		end))
	end
	enforceCircleAnchor(true)
end

local function getCandyTargets()
	local folder = Workspace:FindFirstChild("PropHuntCandy")
	if not folder then
		return {}
	end
	local targets = {}
	for _, inst in ipairs(folder:GetDescendants()) do
		if inst:IsA("BasePart") then
			targets[#targets + 1] = inst
		elseif inst:IsA("Model") then
			local part = inst.PrimaryPart or inst:FindFirstChildWhichIsA("BasePart", true)
			if part then
				targets[#targets + 1] = part
			end
		end
	end
	return targets
end

local function runPropHuntCandyStep()
	if not alive() or not C.AutoMinigames or not isInPropHuntWorkspace() then
		return false
	end
	local targets = getCandyTargets()
	if #targets == 0 then
		setStatus("Prop Hunt: in-game (no candy parts)")
		return false
	end
	for i = 1, #targets do
		if not alive() or not C.AutoMinigames or not isInPropHuntWorkspace() then
			break
		end
		local part = targets[i]
		local char, hum, hrp = getCharParts(LP.Character)
		if part and part.Parent and char and hum and hrp then
			setStatus("Prop Hunt: tweening candy...")
			local goalCf = part.CFrame + Vector3.new(0, 2.2, 0)
			local dist = (hrp.Position - goalCf.Position).Magnitude
			local speed = tonumber(C.TweenSpeed) or Cfg.TWEEN_SPEED or 52
			local dur = math.clamp(dist / math.max(speed, 1), Cfg.TWEEN_MIN_DUR, Cfg.TWEEN_MAX_DUR)
			if MgState.activeCandyTween then
				pcall(function()
					MgState.activeCandyTween:Cancel()
				end)
			end
			pcall(function()
				hum.Sit = false
				hrp.Anchored = false
			end)
			local tw = TweenService:Create(hrp, TweenInfo.new(dur, Enum.EasingStyle.Linear), { CFrame = goalCf })
			MgState.activeCandyTween = tw
			tw:Play()
			local t0 = os.clock()
			while alive() and tw.PlaybackState == Enum.PlaybackState.Playing and (os.clock() - t0) < (dur + 0.5) do
				if not isInPropHuntWorkspace() then
					break
				end
				task.wait(0.05)
			end
			if MgState.activeCandyTween == tw then
				pcall(function()
					tw:Cancel()
				end)
				MgState.activeCandyTween = nil
			end
			touchParts(char, part)
			task.wait(Cfg.HIDER_INT or 0.35)
		end
	end
	return true
end

local function ensureStudioPlatform(destinationId)
	local cfg = INTERIOR_PLATFORMS[destinationId]
	if not cfg then
		return nil
	end
	local existing = Workspace:FindFirstChild(cfg.modelName)
	if existing and existing:IsA("Model") and existing.PrimaryPart then
		return existing.PrimaryPart
	end
	local model = Instance.new("Model")
	model.Name = cfg.modelName

	local floor = Instance.new("Part")
	floor.Name = "StudioFloor"
	floor.Anchored = true
	floor.CanCollide = true
	floor.CanTouch = false
	floor.CastShadow = false
	floor.Material = Enum.Material.SmoothPlastic
	floor.Color = cfg.color
	floor.Size = cfg.size
	floor.CFrame = CFrame.new(cfg.center)
	floor.Parent = model

	model.PrimaryPart = floor
	model.Parent = Workspace
	return floor
end

local function teleportToStudioPlatform(destinationId)
	local part = ensureStudioPlatform(destinationId)
	if not part then
		return false
	end
	local c = LP.Character
	local hrp = c and c:FindFirstChild("HumanoidRootPart")
	if not hrp then
		return false
	end
	local targetPos = part.Position + Vector3.new(0, (part.Size.Y * 0.5) + 3.5, 0)
	pcall(function()
		LP:RequestStreamAroundAsync(targetPos, 2)
	end)
	hrp.AssemblyLinearVelocity = Vector3.zero
	hrp.CFrame = CFrame.new(targetPos)
	return true
end

local function ensureSpotPlatform(need, anchorPos)
	local cfg = MAINMAP_SPOT_PLATFORMS[need]
	if not cfg then return nil end
	local existing = Workspace:FindFirstChild(cfg.modelName)
	if existing and existing:IsA("Model") and existing.PrimaryPart then
		existing.PrimaryPart.CFrame = CFrame.new(anchorPos.X, anchorPos.Y - 3.5, anchorPos.Z)
		return existing.PrimaryPart
	end
	local model = Instance.new("Model")
	model.Name = cfg.modelName
	local floor = Instance.new("Part")
	floor.Name = "SpotFloor"
	floor.Anchored = true
	floor.CanCollide = true
	floor.CanTouch = false
	floor.CastShadow = false
	floor.Material = Enum.Material.SmoothPlastic
	floor.Color = cfg.color
	floor.Size = cfg.size
	floor.CFrame = CFrame.new(anchorPos.X, anchorPos.Y - 3.5, anchorPos.Z)
	floor.Parent = model
	model.PrimaryPart = floor
	model.Parent = Workspace
	return floor
end

local function ensureMainMapFloor()
	local existing = Workspace:FindFirstChild("PawifyMainMapFloor")
	if existing and existing:IsA("Model") then
		return true
	end
	local m = Instance.new("Model")
	m.Name = "PawifyMainMapFloor"
	local half = (Cfg.FLOOR_GRID - 1) / 2
	for i = 0, Cfg.FLOOR_GRID - 1 do
		for j = 0, Cfg.FLOOR_GRID - 1 do
			local p = Instance.new("Part")
			p.Name = "Map"
			p.Anchored = true
			p.CanCollide = true
			p.CanTouch = false
			p.CastShadow = false
			p.Size = Vector3.new(Cfg.FLOOR_TILE, 2, Cfg.FLOOR_TILE)
			p.Material = Enum.Material.SmoothPlastic
			p.Color = Cfg.FLOOR_GRAY
			p.TopSurface = Enum.SurfaceType.Smooth
			p.BottomSurface = Enum.SurfaceType.Smooth
			p.CFrame = CFrame.new(
				Cfg.MAP_CENTER.X + (i - half) * Cfg.FLOOR_TILE,
				Cfg.FLOOR_TOP - 1,
				Cfg.MAP_CENTER.Z + (j - half) * Cfg.FLOOR_TILE
			)
			p.Parent = m
		end
	end
	m.Parent = Workspace
	return true
end

local function cleanupStudioPlatforms()
	for _, cfg in pairs(INTERIOR_PLATFORMS) do
		local m = Workspace:FindFirstChild(cfg.modelName)
		if m then
			pcall(function()
				m:Destroy()
			end)
		end
	end
	for _, cfg in pairs(MAINMAP_SPOT_PLATFORMS) do
		local m = Workspace:FindFirstChild(cfg.modelName)
		if m then
			pcall(function()
				m:Destroy()
			end)
		end
	end
	local mf = Workspace:FindFirstChild("PawifyMainMapFloor")
	if mf then
		pcall(function()
			mf:Destroy()
		end)
	end
end

-- ============================================================================
-- FARM MODULE (STAY-PUT WALK & RIDE, MAINMAP SPOT TELEPORT, STUDIO PLATFORMS)
-- ============================================================================
FarmModule = {
	farmTaskLock = false,
	farmSubjectKey = nil,
	farmNeedName = nil,
	heldToolUnique = nil,
	failedTaskCooldowns = {},
	lastPrefetchAt = 0,
	lastStreamHouseTry = 0,
	lastTeamTry = 0,
	lastTripClock = 0,
	homePlacedCount = 0,
	homePerNeedPlaced = {},
	homeAutoSetupDone = false,
	mysteryDebounce = {},
	foodTaken = {},
	refusedFood = {},
	buyingFood = false,
	ailmentSignalConns = {},
	activeAilmentRecords = {},
	impendingAilments = {},
	lastImpendingScan = 0,
}

do
	local PREFERRED_FOOD_IDS = { sick = "healing_apple", thirsty = "water", hungry = "apple" }
	local AREA_DESTINATIONS = { cat_cafe = "CatCafe", salon = "Salon", school = "School", pizza_party = "PizzaShop" }
	local BABY = { kind = "baby", key = tostring(LP.UserId), is_pet = false, pet_unique = nil }

	local function createEntityReference(isPet, petUniqueId)
		return {
			player = LP,
			is_pet = isPet == true,
			pet_unique = petUniqueId,
			unique = petUniqueId,
		}
	end

	local function petSubject(u)
		return { kind = "pet", key = u, unique = u, is_pet = true, pet_unique = u }
	end

	local function getAilmentIdFromInstance(ailmentInstance, fallbackKey)
		if type(ailmentInstance) == "table" then
			if ailmentInstance.kind then
				return normalizeAilmentId(ailmentInstance.kind)
			end
			if ailmentInstance.ailment_key then
				return normalizeAilmentId(ailmentInstance.ailment_key)
			end
		end
		if fallbackKey ~= nil then
			return normalizeAilmentId(fallbackKey)
		end
		return "unknown_ailment"
	end

	local function resolveMainMapTargetCFrame(pathList)
		if type(pathList) ~= "table" then
			return nil
		end
		local cur = Workspace
		for i = 1, #pathList do
			if not cur then
				return nil
			end
			cur = cur:FindFirstChild(pathList[i])
		end
		if not cur then
			return nil
		end
		if cur:IsA("BasePart") then
			return cur.CFrame + Vector3.new(0, 4, 0)
		end
		if cur:IsA("Attachment") then
			return cur.WorldCFrame + Vector3.new(0, 4, 0)
		end
		if cur:IsA("Model") then
			local ok, cf = pcall(function()
				return cur:GetPivot()
			end)
			if ok and typeof(cf) == "CFrame" then
				return cf + Vector3.new(0, 4, 0)
			end
		end
		return nil
	end

	local function ensureMainMapPlatform(name)
		local pos = MAINMAP_FALLBACK_POSITIONS[name]
		if not pos then
			return nil
		end
		local existing = Workspace:FindFirstChild(name)
		if existing and existing:IsA("BasePart") then
			return existing
		end
		local part = Instance.new("Part")
		part.Name = name
		part.Size = Vector3.new(150, 1, 150)
		part.Position = pos
		part.Anchored = true
		part.Transparency = 1
		part.CanCollide = true
		part.Parent = Workspace
		return part
	end

	local function fireMainMapLocation(destination, subdestination)
		local ok = fireRoute("LocationAPI/SetLocation", destination, LP, subdestination)
		return ok == true
	end

	local function getMainMapWrapperLocation()
		local wrapper = readClientData("char_wrapper")
		if type(wrapper) ~= "table" then
			return nil
		end
		local loc = wrapper.location
		return type(loc) == "table" and loc.destination_id or nil
	end

	local function teleportToMainMapSpot(need, spot)
		local char = LP.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if not hrp then
			return false
		end
		local cf = resolveMainMapTargetCFrame(spot.targetPath)
		local anchorPos = cf and cf.Position or (spot.fallbackPlatform and MAINMAP_FALLBACK_POSITIONS[spot.fallbackPlatform]) or MAINMAP_FALLBACK_POSITIONS.main
		local plat = ensureSpotPlatform(need, anchorPos)
		pcall(function()
			LP:RequestStreamAroundAsync(anchorPos, 2)
		end)
		hrp.AssemblyLinearVelocity = Vector3.zero
		if plat then
			hrp.CFrame = CFrame.new(plat.Position.X, plat.Position.Y + (plat.Size.Y * 0.5) + 3.5, plat.Position.Z)
			return true
		end
		if cf then
			hrp.CFrame = cf
			return true
		end
		if spot.fallbackPlatform then
			local part = ensureMainMapPlatform(spot.fallbackPlatform)
			if part then
				hrp.CFrame = CFrame.new(part.Position + Vector3.new(0, 5, 0))
				return true
			end
		end
		return false
	end

	function FarmModule:unseatBaby()
		local c = LP.Character
		local hum = c and c:FindFirstChildOfClass("Humanoid")
		if hum and hum.Sit then
			hum.Sit = false
			hum.Jump = true
		end
	end

	function FarmModule:canRun()
		if not alive() or not C.PetAndBabyFarm then
			return false
		end
		if isBlockedByMinigameGate() or select(1, isInMinigame()) then
			return false
		end
		return true
	end

	local function getCurrentLocationId()
		local im = Mod.InteriorsM
		if not im or type(im.get_current_location) ~= "function" then
			return "?"
		end
		local ok, loc = pcall(im.get_current_location)
		return (ok and type(loc) == "table" and loc.destination_id) or "?"
	end

	local function getHouseOwner()
		local hc = Mod.HouseClient
		if not hc or type(hc.get_current_house_owner) ~= "function" then
			return nil
		end
		local ok, owner = pcall(hc.get_current_house_owner)
		return ok and owner or nil
	end

	local function isInOwnHouse()
		if getCurrentLocationId() ~= "housing" then
			return false
		end
		local owner = getHouseOwner()
		return owner == nil or owner == LP
	end

	local function atDest(dest, owner)
		if getCurrentLocationId() ~= dest then
			return false
		end
		if dest ~= "housing" then
			return true
		end
		local o = getHouseOwner()
		return o == (owner or LP) or (o == nil and (owner or LP) == LP)
	end

	function FarmModule:goToLocation(dest, owner, extra)
		if atDest(dest, owner) then
			return true
		end
		if isBlockedByMinigameGate() or select(1, isInMinigame()) then
			cancelActiveFarmMovement()
			return false
		end
		local gap = 0.6 - (os.clock() - self.lastTripClock)
		if gap > 0 then
			task.wait(gap)
		end
		self:unseatBaby()
		self.lastTripClock = os.clock()
		if dest == "housing" then
			return go_to_housing(10)
		end
		if dest == "MainMap" then
			ensureMainMapFloor()
			local hrp = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
			local target = Vector3.new(Cfg.MAP_CENTER.X, Cfg.FLOOR_TOP + 3, Cfg.MAP_CENTER.Z)
			if hrp then
				pcall(function() LP:RequestStreamAroundAsync(target, 2) end)
				hrp.AssemblyLinearVelocity = Vector3.zero
				hrp.CFrame = CFrame.new(target)
			end
			fireMainMapLocation("MainMap", "Default")
			return true
		elseif INTERIOR_PLATFORMS[dest] then
			fireMainMapLocation(dest, "Default")
			teleportToStudioPlatform(dest)
			return true
		end
		fireMainMapLocation(dest, "Default")
		return true
	end

	local function tpOntoPlatform(pos)
		FarmModule:unseatBaby()
		local c = LP.Character
		local hrp = c and c:FindFirstChild("HumanoidRootPart")
		if not hrp then
			return
		end
		local goal = pos + Vector3.new(0, 3, 0)
		if (hrp.Position - goal).Magnitude > 150 then
			pcall(function()
				LP:RequestStreamAroundAsync(pos, 3)
			end)
		end
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.CFrame = CFrame.new(goal)
	end

	local function getHeadOrRootCFrame(fallbackCf)
		local c = LP.Character
		local head = c and c:FindFirstChild("Head")
		if head and head:IsA("BasePart") then
			return head.CFrame
		end
		local hrp = c and c:FindFirstChild("HumanoidRootPart")
		if hrp and hrp:IsA("BasePart") then
			return hrp.CFrame
		end
		return fallbackCf
	end

	local function behaviorsForModel(model)
		local kind = model:GetAttribute("furniture_kind")
		local afh = Mod.AilmentsFurnitureHelper
		if not kind or not afh or type(afh.get_behaviors_from_kind) ~= "function" then
			return {}
		end
		local ok, list = pcall(afh.get_behaviors_from_kind, kind, model)
		return ok and type(list) == "table" and list or {}
	end

	local function usableByTeam(model, need, teamName)
		local fdb = Mod.FurnitureDB and Mod.FurnitureDB[model:GetAttribute("furniture_kind")]
		if fdb and fdb.team_whitelist and not table.find(fdb.team_whitelist, teamName) then
			return false
		end
		local behaviors = behaviorsForModel(model)
		for i = 1, #behaviors do
			local b = behaviors[i]
			if type(b) == "table" and type(b.ailment_to_boost) == "table"
				and b.ailment_to_boost[1] == need and not b.interaction_locking then
				if not b.team_whitelist or table.find(b.team_whitelist, teamName) then
					return true
				end
			end
		end
		return false
	end

	local function findFreeFurniture(need, teamName, skipBlocks, fromPos, maxRadius)
		local fmt = Mod.FurnitureModelTracker
		if not (fmt and type(fmt.get_furniture_models_list) == "function") then
			return nil, nil
		end
		local ok, list = pcall(fmt.get_furniture_models_list)
		if not ok or type(list) ~= "table" then
			return nil, nil
		end
		local c = LP.Character
		local hrp = c and c:FindFirstChild("HumanoidRootPart")
		local origin = fromPos or (hrp and hrp.Position)
		local bestModel, bestBlock, bestDist = nil, nil, nil
		for i = 1, #list do
			local m = list[i]
			if m.Parent and m:GetAttribute("furniture_unique") and usableByTeam(m, need, teamName) then
				local ub = m:FindFirstChild("UseBlocks")
				for _, b in ipairs(ub and ub:GetChildren() or {}) do
					if b:IsA("BasePart") and not (skipBlocks and skipBlocks[b]) then
						local d = origin and (b.Position - origin).Magnitude or 0
						if not maxRadius or d <= maxRadius then
							if not bestDist or d < bestDist then
								bestModel = m
								bestBlock = b
								bestDist = d
							end
						end
					end
				end
			end
		end
		return bestModel, bestBlock
	end

	function FarmModule:computeHomePlacement(kind, index)
		local entry = Mod.FurnitureDB and Mod.FurnitureDB[kind]
		local dl = Mod.DownloadClient
		local fp = Mod.FurniturePlacer
		if not entry or not dl or not fp then
			return nil
		end
		local okM, model = pcall(function()
			return dl.download("Furniture", entry.model_name):Clone()
		end)
		if not okM or not model then
			return nil
		end
		local c = LP.Character
		local hrp = c and c:FindFirstChild("HumanoidRootPart")
		local base = hrp and hrp.Position or Vector3.zero
		local spread = Vector3.new(((index or 0) % 5) * 5, 0, math.floor((index or 0) / 5) * 5)
		local cf = nil
		local offsets = {
			Vector3.zero, Vector3.new(6, 0, 0), Vector3.new(-6, 0, 0),
			Vector3.new(0, 0, 6), Vector3.new(0, 0, -6), Vector3.new(10, 0, 10),
		}
		for i = 1, #offsets do
			local okP, res = pcall(fp.calculate_placement_on_floor, {
				is_first_placement = true,
				interval = 0.1,
				house = fp.get_house(),
				furniture = model,
				rotation = CFrame.new(),
				ray_position = base + spread + offsets[i],
			})
			if okP and res then
				cf = res
				break
			end
		end
		pcall(function()
			model:Destroy()
		end)
		pcall(dl.release, "Furniture", entry.model_name)
		return cf
	end

	function FarmModule:placeHomeFurnitureForNeed(need)
		local spec = HOME_KIND[need]
		if not spec or (self.homePerNeedPlaced[need] or 0) >= Cfg.HOME_CAP then
			return false
		end
		local cf = self:computeHomePlacement(spec.kind, self.homePlacedCount)
		if not cf then
			return false
		end
		local ok, res = invokeRoute("HousingAPI/BuyFurnitures", { { kind = spec.kind, properties = { cframe = cf } } })
		local good = ok and type(res) == "table" and res.success == true
		if good then
			self.homePlacedCount = self.homePlacedCount + 1
			self.homePerNeedPlaced[need] = (self.homePerNeedPlaced[need] or 0) + 1
			task.wait(1.5)
		else
			self.homePerNeedPlaced[need] = Cfg.HOME_CAP
		end
		return good
	end

	function FarmModule:ensureHomeFurnitureForSubjects(need, list)
		local spec = HOME_KIND[need]
		if not spec or not isInOwnHouse() then
			return
		end
		local used = {}
		for i = 1, #list do
			local s = list[i]
			if not (spec.petsOnly and s.kind == "baby") then
				local teamName = (s.kind == "baby") and "Babies" or "Pets"
				local _, b = findFreeFurniture(need, teamName, used)
				if not b and self:placeHomeFurnitureForNeed(need) then
					_, b = findFreeFurniture(need, teamName, used)
				end
				if b then
					used[b] = true
				end
			end
		end
	end

	function FarmModule:setupAllHomeFurnitureOnce()
		if self.homeAutoSetupDone or not self:canRun() then
			return
		end
		self.homeAutoSetupDone = true
		if not self:goToLocation("housing") then
			return
		end
		task.wait(2)
		local pets = {}
		local em = readClientData("equip_manager")
		for _, v in pairs(em and em.pets or {}) do
			local u = type(v) == "table" and v.unique or v
			if type(u) == "string" and u ~= "" and not table.find(pets, u) then
				pets[#pets + 1] = u
			end
		end
		local desiredCount = math.clamp(#pets, 1, 2)
		local order = { "hungry", "thirsty", "sleepy", "dirty", "toilet" }
		for i = 1, #order do
			local need = order[i]
			if not self:canRun() then
				break
			end
			local have, used = 0, {}
			for _ = 1, 4 do
				local _, b = findFreeFurniture(need, "Pets", used)
				if not b then
					break
				end
				used[b] = true
				have = have + 1
			end
			local wanted = HOME_KIND[need].petsOnly and desiredCount or (desiredCount + 1)
			for _ = have + 1, wanted do
				if not self:placeHomeFurnitureForNeed(need) then
					break
				end
			end
		end
	end

	local function getFarmPlayerData()
		local am = readClientData("ailments_manager")
		local em = readClientData("equip_manager")
		local inv = readClientData("inventory")
		if am == nil and em == nil and inv == nil then
			return nil
		end
		return { ailments_manager = am, equip_manager = em, inventory = inv }
	end

	local function getTeam()
		local t = readClientData("team")
		return t ~= nil and tostring(t) or "?"
	end

	function FarmModule:ensureBabiesTeam()
		if not self:canRun() then
			return false
		end
		if getTeam() == "Babies" then
			return true
		end
		if (os.clock() - self.lastTeamTry) < 6 then
			return false
		end
		self.lastTeamTry = os.clock()
		setStatus("Farm: switching to Babies...")
		invokeRoute("TeamAPI/ChooseTeam", "Babies", { dont_respawn = true, source_for_logging = "avatar_editor" })
		task.wait(1.0)
		return getTeam() == "Babies"
	end

	function FarmModule:recordAilment(ailmentInstance, entityUniqueKey, entityRef, fallbackKey)
		if not isAilmentEntryActive(ailmentInstance) then
			return
		end
		local key = tostring(entityUniqueKey or LP.UserId)
		local id = getAilmentIdFromInstance(ailmentInstance, fallbackKey)
		if EXCLUDED_AILMENTS[id] then
			return
		end
		if not self.activeAilmentRecords[key] then
			self.activeAilmentRecords[key] = {}
		end
		local ref = entityRef or createEntityReference(string.len(key) > 10, string.len(key) > 10 and key or nil)
		self.activeAilmentRecords[key][id] = {
			AilmentInstance = ailmentInstance,
			EntityRef = ref,
			StoredAilmentId = id,
		}
	end

	function FarmModule:removeAilmentRecord(ailmentInstance, entityUniqueKey)
		local key = tostring(entityUniqueKey or LP.UserId)
		local bucket = self.activeAilmentRecords[key]
		if not bucket then
			return
		end
		local id = getAilmentIdFromInstance(ailmentInstance, nil)
		if not bucket[id] then
			for k, rec in pairs(bucket) do
				if rec.AilmentInstance == ailmentInstance then
					id = k
					break
				end
			end
		end
		bucket[id] = nil
		if next(bucket) == nil then
			self.activeAilmentRecords[key] = nil
		end
		if self.impendingAilments[key] then
			self.impendingAilments[key][id] = nil
			if next(self.impendingAilments[key]) == nil then
				self.impendingAilments[key] = nil
			end
		end
	end

	function FarmModule:refreshAilmentsScan()
		table.clear(self.activeAilmentRecords)

		local babyKey = tostring(LP.UserId)
		local babyRef = createEntityReference(false, nil)
		local ac = Mod.AilmentsClient
		local am = readClientData("ailments_manager")
		local babyRawMap = (type(am) == "table" and type(am.baby_ailments) == "table") and am.baby_ailments or nil

		if babyRawMap ~= nil and next(babyRawMap) ~= nil then
			for k, inst in pairs(babyRawMap) do
				if isAilmentEntryActive(inst) then
					local id = getAilmentIdFromInstance(inst, k)
					if not EXCLUDED_AILMENTS[id] then
						self:recordAilment(inst, babyKey, babyRef, id)
					end
				end
			end
		elseif ac and type(ac.get_ailments_for_pet) == "function" then
			local okB, babyAilments = pcall(ac.get_ailments_for_pet, babyRef)
			if okB and type(babyAilments) == "table" then
				for k, inst in pairs(babyAilments) do
					if isAilmentEntryActive(inst) then
						self:recordAilment(inst, babyKey, babyRef, k)
					end
				end
			end
		end

		local inv = readClientData("inventory")
		if type(inv) == "table" and type(inv.pets) == "table" then
			for petUniqueId in pairs(inv.pets) do
				local petRef = createEntityReference(true, petUniqueId)
				if ac and type(ac.get_ailments_for_pet) == "function" then
					local okP, petAilments = pcall(ac.get_ailments_for_pet, petRef)
					if okP and type(petAilments) == "table" then
						for k, inst in pairs(petAilments) do
							if isAilmentEntryActive(inst) then
								self:recordAilment(inst, petUniqueId, petRef, k)
							end
						end
					end
				end
				local petMap = type(am) == "table" and type(am.ailments) == "table" and am.ailments[petUniqueId]
				if type(petMap) == "table" then
					for k, inst in pairs(petMap) do
						if isAilmentEntryActive(inst) then
							local id = getAilmentIdFromInstance(inst, k)
							if not EXCLUDED_AILMENTS[id] then
								self.activeAilmentRecords[petUniqueId] = self.activeAilmentRecords[petUniqueId] or {}
								if not self.activeAilmentRecords[petUniqueId][id] then
									self:recordAilment(inst, petUniqueId, petRef, id)
								end
							end
						end
					end
				end
			end
		end
	end

	function FarmModule:scanImpendingAilments()
		local nowClock = os.clock()
		if (nowClock - self.lastImpendingScan) < 1.0 then
			return
		end
		self.lastImpendingScan = nowClock
		table.clear(self.impendingAilments)
		local serverNow = Workspace:GetServerTimeNow()
		if serverNow <= 0 then
			serverNow = os.time()
		end

		for entityKey, bucket in pairs(self.activeAilmentRecords) do
			for ailmentId, rec in pairs(bucket) do
				local inst = rec.AilmentInstance
				if type(inst) == "table" and type(inst.get_rate_finished_timestamp) == "function" then
					local okTs, ts = pcall(inst.get_rate_finished_timestamp, inst)
					if okTs and type(ts) == "number" then
						local left = ts - serverNow
						if left > 0 and left <= Cfg.WARNING_THRESHOLD_SECONDS then
							if not self.impendingAilments[entityKey] then
								self.impendingAilments[entityKey] = {}
							end
							self.impendingAilments[entityKey][ailmentId] = left
						end
					end
				end
			end
		end
	end

	local function listSubjectTasks(subject)
		local key = (subject.kind == "baby") and tostring(LP.UserId) or tostring(subject.unique)
		local found = {}
		local bucket = FarmModule.activeAilmentRecords[key]
		if type(bucket) == "table" then
			for id, rec in pairs(bucket) do
				local norm = normalizeAilmentId(id)
				if not EXCLUDED_AILMENTS[norm] and isAilmentEntryActive(rec and rec.AilmentInstance) and not table.find(found, norm) then
					found[#found + 1] = norm
				end
			end
		end
		return found
	end

	local function hasNeed(subject, need)
		local target = normalizeAilmentId(need)
		if EXCLUDED_AILMENTS[target] then
			return false
		end
		local key = (subject.kind == "baby") and tostring(LP.UserId) or tostring(subject.unique)
		local bucket = FarmModule.activeAilmentRecords[key]
		if type(bucket) ~= "table" then
			return false
		end
		local rec = bucket[target]
		if not rec then
			return false
		end
		return isAilmentEntryActive(rec.AilmentInstance)
	end

	local function needEntry(subject, need)
		local key = (subject.kind == "baby") and tostring(LP.UserId) or tostring(subject.unique)
		local bucket = FarmModule.activeAilmentRecords[key]
		if type(bucket) ~= "table" then
			return nil
		end
		local rec = bucket[normalizeAilmentId(need)]
		return (rec and type(rec.AilmentInstance) == "table") and rec.AilmentInstance or nil
	end

	local function needProgress(subject, need)
		local e = needEntry(subject, need)
		if not e then
			return 1
		end
		local p = tonumber(e.progress) or 0
		local rate = tonumber(e.rate) or 0
		local ts = tonumber(e.rate_timestamp) or -1
		if rate > 0 and ts > 0 then
			p = p + rate * math.max(0, Workspace:GetServerTimeNow() - ts)
		end
		return p
	end

	local function isTaskOnCooldown(subjKey, needName)
		local k = tostring(subjKey) .. ":" .. tostring(needName)
		local untilClock = FarmModule.failedTaskCooldowns[k]
		return untilClock ~= nil and os.clock() < untilClock
	end

	local function setTaskCooldown(subjKey, needName, sec)
		local k = tostring(subjKey) .. ":" .. tostring(needName)
		FarmModule.failedTaskCooldowns[k] = os.clock() + (sec or 6)
	end

	local function equippedPetList()
		local d, out = getFarmPlayerData(), {}
		for _, v in pairs(d and d.equip_manager and d.equip_manager.pets or {}) do
			local u = type(v) == "table" and v.unique or v
			if type(u) == "string" and u ~= "" and not table.find(out, u) then
				out[#out + 1] = u
			end
		end
		return out
	end

	local function petWrapper(u)
		if not Mod.EquippedPets or type(Mod.EquippedPets.get_wrapper_from_unique) ~= "function" then
			return nil
		end
		local ok, w = pcall(Mod.EquippedPets.get_wrapper_from_unique, u)
		return ok and w and w.char and w or nil
	end

	local function petRootPart(u)
		local w = petWrapper(u)
		if w and w.char then
			return w.char.PrimaryPart or w.char:FindFirstChild("HumanoidRootPart")
		end
		return LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
	end

	local function petNameOf(u)
		local d = getFarmPlayerData()
		local invPet = d and d.inventory and d.inventory.pets and d.inventory.pets[u]
		local id = invPet and invPet.id or u
		local db = Mod.InventoryDB and Mod.InventoryDB.pets and Mod.InventoryDB.pets[id]
		return (db and db.name) or tostring(id)
	end

	local function buildPendingTasksSummary(pets)
		local parts = {}
		local bTasks = listSubjectTasks(BABY)
		if #bTasks > 0 then
			parts[#parts + 1] = "Baby: " .. table.concat(bTasks, ", ")
		end
		for i = 1, #pets do
			local pTasks = listSubjectTasks(petSubject(pets[i]))
			if #pTasks > 0 then
				parts[#parts + 1] = petNameOf(pets[i]) .. ": " .. table.concat(pTasks, ", ")
			end
		end
		return #parts > 0 and table.concat(parts, " | ") or nil
	end

	local function waitCleared(subject, need, timeout)
		local t0, limit = os.clock(), timeout or 10
		while FarmModule:canRun() and (os.clock() - t0) < limit do
			if not hasNeed(subject, need) then
				return true
			end
			task.wait(0.2)
		end
		return not hasNeed(subject, need)
	end

	local function findMysteryAilmentEntry(subject)
		local key = (subject.kind == "baby") and tostring(LP.UserId) or tostring(subject.unique)
		local bucket = FarmModule.activeAilmentRecords[key]
		if type(bucket) == "table" and bucket.mystery then
			return "mystery", bucket.mystery.AilmentInstance
		end
		return nil, nil
	end

	function FarmModule:runMainMapSpotTask(subject, need, statusLabel, timeout)
		local normNeed = normalizeAilmentId(need)
		setStatus(statusLabel)
		if not self:canRun() then
			return false
		end
		if not hasNeed(subject, normNeed) then
			return true
		end
		local spot = MAINMAP_AILMENT_SPOTS[normNeed]
		if not spot then
			return false
		end

		self:unseatBaby()
		teleportToMainMapSpot(normNeed, spot)
		if not fireMainMapLocation(spot.place, spot.subdest) then
			return false
		end

		local deadline = os.clock() + math.min(timeout or 10, 10)
		while self:canRun() and os.clock() < deadline do
			if getMainMapWrapperLocation() == spot.place then
				break
			end
			task.wait(0.5)
		end

		local done = waitCleared(subject, normNeed, 25)
		self:unseatBaby()
		return done
	end

	function FarmModule:runMysteryTask(subject, statusLabel)
		setStatus(statusLabel)
		if not self:canRun() then
			return false
		end
		if not hasNeed(subject, "mystery") then
			return true
		end

		local ailmentKey, ailment = findMysteryAilmentEntry(subject)
		local entityKey = (subject.kind == "baby") and LP.Name or subject.unique
		local mysteryKey = (type(ailment) == "table" and type(ailment.components) == "table" and ailment.components.mystery and ailment.components.mystery.ailment_key)
			or ailmentKey or "mystery"
		local debounceKey = tostring(entityKey) .. "_" .. tostring(mysteryKey)
		if self.mysteryDebounce[debounceKey] then
			task.wait(0.4)
			return not hasNeed(subject, "mystery")
		end

		local action, options = nil, nil
		if type(ailment) == "table" then
			if type(ailment.action) == "table" and (type(ailment.action._get_ailment_slots) == "function"
				or (type(ailment.action.options) == "table" and type(ailment.action.options.get_ailment_slots) == "function")) then
				action = ailment.action
				options = ailment.action.options
			else
				for _, val in pairs(ailment) do
					if type(val) == "table" and (type(val._get_ailment_slots) == "function"
						or (type(val.options) == "table" and type(val.options.get_ailment_slots) == "function")) then
						action = val
						options = val.options
						break
					end
				end
			end
		end

		local slots = nil
		if action and subject.kind == "pet" then
			local d = getFarmPlayerData()
			local invPet = d and d.inventory and d.inventory.pets and d.inventory.pets[subject.unique]
			local petArg = {}
			if type(invPet) == "table" then
				for k, v in pairs(invPet) do
					petArg[k] = v
				end
			end
			petArg.is_pet = true
			petArg.pet_id = (invPet and (invPet.id or invPet.kind)) or subject.unique
			petArg.pet_unique = subject.unique
			petArg.unique = subject.unique
			petArg.player = LP

			local serialized = {}
			if Mod.AilmentsClient and type(Mod.AilmentsClient.get_ailments_for_pet_serialized) == "function" then
				local okSer, resSer = pcall(Mod.AilmentsClient.get_ailments_for_pet_serialized, petArg)
				if okSer and type(resSer) == "table" then
					serialized = resSer
				end
			end
			local okS, resS = pcall(function()
				if type(action._get_ailment_slots) == "function" then
					return action:_get_ailment_slots(petArg)
				elseif type(options) == "table" and type(options.get_ailment_slots) == "function" then
					return options.get_ailment_slots(options.random_seed, serialized, petArg)
				end
				return nil
			end)
			if okS and type(resS) == "table" and #resS > 0 then
				slots = resS
			end
			if type(options) == "table" and options.ailment_key then
				mysteryKey = options.ailment_key
			end
		end

		if not slots or #slots == 0 then
			slots = { "sleepy", "hungry", "thirsty", "dirty", "toilet", "bored", "play", "ride", "walk", "pet_me" }
		end
		local slotIndex = math.clamp(Cfg.MYSTERY_SLOT or 1, 1, #slots)
		local chosenAilment = slots[slotIndex]
		if chosenAilment ~= nil then
			self.mysteryDebounce[debounceKey] = true
			fireRoute("AilmentsAPI/ChooseMysteryAilment", entityKey, mysteryKey, slotIndex, chosenAilment)
			task.delay(Cfg.MYSTERY_DEBOUNCE, function()
				self.mysteryDebounce[debounceKey] = nil
			end)
			waitCleared(subject, "mystery", 2.5)
		end
		return not hasNeed(subject, "mystery")
	end

	local function inFoodInv(unique)
		local d = getFarmPlayerData()
		return d and d.inventory and d.inventory.food and d.inventory.food[unique] ~= nil
	end

	local function isLocked(item)
		if not Mod.BackpackLockTracker or type(Mod.BackpackLockTracker.is_locked) ~= "function" then
			return false
		end
		return select(2, pcall(Mod.BackpackLockTracker.is_locked, item)) == true
	end

	local function foodOKForBaby(e)
		return type(e) == "table" and not e.cannot_feed_to_self and not e.can_only_feed_to_egg
	end

	function FarmModule:findInvFoodForBaby(need)
		local d = getFarmPlayerData()
		if not d or not d.inventory or not d.inventory.food or not Mod.InventoryDB or not Mod.InventoryDB.food then
			return nil
		end
		local prefId, best, bestScore = PREFERRED_FOOD_IDS[need], nil, nil
		for _, it in pairs(d.inventory.food) do
			if type(it) == "table" and it.unique and it.id then
				local e = Mod.InventoryDB.food[it.id]
				if e and e.ailment_to_boost == need and foodOKForBaby(e)
					and not (Mod.PetPotionEffectsDB and Mod.PetPotionEffectsDB[it.id]) and not isLocked(it)
					and (os.clock() - (self.foodTaken[it.unique] or -1e9)) > 10 then
					local score = (it.id == prefId) and -100 or (tonumber(e.cost) or 999)
					if not best or score < bestScore then
						best = it
						bestScore = score
					end
				end
			end
		end
		return best
	end

	function FarmModule:cheapestShopFoodForBaby(need)
		if not Mod.InventoryDB or not Mod.InventoryDB.food then
			return nil
		end
		local prefId = PREFERRED_FOOD_IDS[need]
		if prefId and not self.refusedFood[prefId] then
			local pe = Mod.InventoryDB.food[prefId]
			if pe and pe.ailment_to_boost == need and foodOKForBaby(pe) and type(pe.cost) == "number" and pe.cost >= 0 and not pe.currency_id then
				return prefId
			end
		end
		local minCost, bestId, bestCost = (need == "sick") and 0 or 1, nil, nil
		for id, e in pairs(Mod.InventoryDB.food) do
			if type(id) == "string" and type(e) == "table" and not self.refusedFood[id]
				and e.ailment_to_boost == need and foodOKForBaby(e)
				and type(e.cost) == "number" and e.cost >= minCost and not e.currency_id
				and not (Mod.PetPotionEffectsDB and Mod.PetPotionEffectsDB[id]) then
				if not bestCost or e.cost < bestCost then
					bestId = id
					bestCost = e.cost
				end
			end
		end
		return bestId
	end

	function FarmModule:getFoodItemForBaby(need)
		local function take(it)
			if it then
				self.foodTaken[it.unique] = os.clock()
			end
			return it
		end
		local item = self:findInvFoodForBaby(need)
		if item then
			return take(item)
		end
		if not self:canRun() then
			return nil
		end
		local t = 0
		while self.buyingFood and t < 10 do
			t = t + task.wait(0.2)
		end
		item = self:findInvFoodForBaby(need)
		if item then
			return take(item)
		end

		self.buyingFood = true
		for _ = 1, 4 do
			if not self:canRun() then
				break
			end
			local id = self:cheapestShopFoodForBaby(need)
			if not id then
				break
			end
			local ok, res = invokeRoute("ShopAPI/BuyItem", "food", id, { buy_count = 3 })
			if ok and (res == "success" or res == true) then
				break
			end
			self.refusedFood[id] = true
		end
		task.wait(0.8)
		self.buyingFood = false
		return take(self:findInvFoodForBaby(need))
	end

	local function useEquippedToolOnce(unique)
		invokeRoute("ToolAPI/ServerUseTool", unique, "START")
		task.wait(1.2)
		invokeRoute("ToolAPI/ServerUseTool", unique, "END")
		task.wait(0.5)
	end

	function FarmModule:runBabyFoodOrDrink(need, statusLabel)
		setStatus(statusLabel)
		for _ = 1, 3 do
			self:refreshAilmentsScan()
			if not self:canRun() or not hasNeed(BABY, need) then
				self:unseatBaby()
				return not hasNeed(BABY, need)
			end
			local item = self:getFoodItemForBaby(need)
			if not item then
				task.wait(0.4)
			else
				self:refreshAilmentsScan()
				if not self:canRun() or not hasNeed(BABY, need) then
					self:unseatBaby()
					return not hasNeed(BABY, need)
				end
				invokeRoute("ToolAPI/Equip", item.unique, {})
				task.wait(0.5)
				for _ = 1, 6 do
					self:refreshAilmentsScan()
					if not self:canRun() or not hasNeed(BABY, need) then
						if inFoodInv(item.unique) then
							invokeRoute("ToolAPI/Unequip", item.unique)
						end
						self:unseatBaby()
						return not hasNeed(BABY, need)
					end
					useEquippedToolOnce(item.unique)
					self:refreshAilmentsScan()
					if not hasNeed(BABY, need) then
						if inFoodInv(item.unique) then
							invokeRoute("ToolAPI/Unequip", item.unique)
						end
						self:unseatBaby()
						return true
					end
					if not inFoodInv(item.unique) then
						break
					end
				end
				if inFoodInv(item.unique) then
					invokeRoute("ToolAPI/Unequip", item.unique)
				end
			end
		end
		self:refreshAilmentsScan()
		self:unseatBaby()
		return not hasNeed(BABY, need)
	end

	local function getEquippedFoodEntry(targetItemId)
		local em = readClientData("equip_manager")
		if type(em) ~= "table" or type(em.food) ~= "table" then
			return nil
		end
		for slot, entry in pairs(em.food) do
			if type(entry) == "table" and tostring(entry.id or entry.kind) == tostring(targetItemId) and entry.unique then
				return { slot = slot, unique = entry.unique, id = entry.id or entry.kind, kind = entry.kind or entry.id }
			end
		end
		return nil
	end

	function FarmModule:ensureEquippedHealingApple()
		local eq = getEquippedFoodEntry("healing_apple")
		if eq then
			return eq
		end
		local invItem = self:findInvFoodForBaby("sick")
		if not invItem and Mod.InventoryDB and Mod.InventoryDB.food and Mod.InventoryDB.food.healing_apple and not self.refusedFood["healing_apple"] then
			local okBuy, resBuy = invokeRoute("ShopAPI/BuyItem", "food", "healing_apple", { buy_count = 3 })
			if okBuy and (resBuy == "success" or resBuy == true) then
				task.wait(0.5)
				invItem = self:findInvFoodForBaby("sick")
			else
				self.refusedFood["healing_apple"] = true
			end
		end
		if not invItem then
			return nil
		end
		invokeRoute("ToolAPI/Equip", invItem.unique, {})
		local t0 = os.clock()
		while (os.clock() - t0) < 2 do
			eq = getEquippedFoodEntry("healing_apple")
			if eq then
				return eq
			end
			task.wait(0.1)
		end
		return eq or { unique = invItem.unique, id = "healing_apple", kind = "healing_apple" }
	end

	local function findStreamingPetObject(streamingId)
		local roots = {
			Workspace:FindFirstChild("PetObjects"),
			Workspace:FindFirstChild("Interiors"),
			LP and LP.Character,
		}
		for _, root in ipairs(roots) do
			if root then
				for _, m in ipairs(root:GetDescendants()) do
					if m:IsA("Model") and m:GetAttribute("StreamingId") == streamingId then
						return m
					end
				end
			end
		end
		return nil
	end

	function FarmModule:runPetSick(u, statusLabel)
		local subj = petSubject(u)
		setStatus(statusLabel)
		if not self:canRun() then
			return false
		end
		if not hasNeed(subj, "sick") then
			return true
		end
		local w = petWrapper(u)
		if not (w and w.char) then
			return false
		end
		local eqApple = self:ensureEquippedHealingApple()
		if not eqApple or not eqApple.unique then
			return false
		end

		local ok, obj = invokeRoute("PetObjectAPI/CreatePetObject", Mod.FOOD, {
			additional_consume_uniques = {},
			pet_unique = u,
			unique_id = eqApple.unique,
		})
		if ok and obj ~= nil then
			if type(obj) == "string" then
				for _ = 1, 10 do
					local m = findStreamingPetObject(obj)
					if m then
						fireRoute("PetAPI/ConsumeFoodObject", m, u)
						break
					end
					task.wait(0.1)
				end
			elseif typeof(obj) == "Instance" then
				fireRoute("PetAPI/ConsumeFoodObject", obj, u)
			end
			if waitCleared(subj, "sick", 5) then
				if inFoodInv(eqApple.unique) then
					invokeRoute("ToolAPI/Unequip", eqApple.unique)
				end
				return true
			end
		end

		invokeRoute("ToolAPI/Equip", eqApple.unique, {})
		task.wait(0.4)
		for _ = 1, 4 do
			if not self:canRun() then
				if inFoodInv(eqApple.unique) then
					invokeRoute("ToolAPI/Unequip", eqApple.unique)
				end
				return false
			end
			useEquippedToolOnce(eqApple.unique)
			if not hasNeed(subj, "sick") then
				if inFoodInv(eqApple.unique) then
					invokeRoute("ToolAPI/Unequip", eqApple.unique)
				end
				return true
			end
			if not inFoodInv(eqApple.unique) then
				break
			end
		end
		if inFoodInv(eqApple.unique) then
			invokeRoute("ToolAPI/Unequip", eqApple.unique)
		end
		return not hasNeed(subj, "sick")
	end

	local function placesForNeed(need)
		local out = {}
		local function add(p)
			if p and p ~= "" and p ~= "?" and not table.find(out, p) then
				out[#out + 1] = p
			end
		end
		if HOME_KIND[need] then
			add("housing")
		end
		add(getCurrentLocationId())
		for _, p in ipairs(PLACES[need] or {}) do
			add(p)
		end
		return out
	end

	local function isNeedStarted(subject, need)
		local key = (subject.kind == "baby") and tostring(LP.UserId) or tostring(subject.unique)
		local bucket = FarmModule.activeAilmentRecords[key]
		local rec = bucket and bucket[normalizeAilmentId(need)]
		local e = rec and rec.AilmentInstance
		if type(e) ~= "table" then
			return true
		end
		return (tonumber(e.rate) or 0) > 0
	end

	function FarmModule:activateFurnitureGroup(assign, need, anchorPos)
		table.sort(assign, function(a, b)
			return a.subject.kind == "pet" and b.subject.kind ~= "pet"
		end)
		local owner = (getCurrentLocationId() == "housing") and (getHouseOwner() or LP) or nil
		local platPos = anchorPos or assign[1].block.Position
		tpOntoPlatform(platPos)
		task.wait(0.4)

		for i = 1, #assign do
			local a = assign[i]
			local model = (a.subject.kind == "baby") and LP.Character or (petWrapper(a.subject.unique) and petWrapper(a.subject.unique).char)
			if model then
				local unique, block = a.model:GetAttribute("furniture_unique"), a.block
				local headCf = getHeadOrRootCFrame(block.CFrame)
				task.spawn(function()
					if owner then
						invokeRoute("HousingAPI/ActivateFurniture", owner, unique, block.Name, { cframe = headCf }, model)
					else
						invokeRoute("HousingAPI/ActivateInteriorFurniture", unique, block.Name, { cframe = headCf }, model)
					end
				end)
				task.wait(0.35)
			end
		end

		local t0 = os.clock()
		local going = {}
		while self:canRun() and (os.clock() - t0) < 8 do
			going = {}
			for i = 1, #assign do
				local a = assign[i]
				if isNeedStarted(a.subject, a.need or need) then
					going[#going + 1] = a
				end
			end
			if #going == #assign then
				break
			end
			task.wait(0.5)
		end

		local t1 = os.clock()
		while self:canRun() and (os.clock() - t1) < 40 do
			self:refreshAilmentsScan()
			local left = false
			for i = 1, #going do
				local a = going[i]
				if hasNeed(a.subject, a.need or need) then
					left = true
					break
				end
			end
			if not left then
				break
			end
			task.wait(0.5)
		end

		self:unseatBaby()
	end

	function FarmModule:runFurnitureInPlace(subject, need, statusLabel)
		local normNeed = normalizeAilmentId(need)
		setStatus(statusLabel)
		self:refreshAilmentsScan()
		if not self:canRun() or not hasNeed(subject, normNeed) then
			self:unseatBaby()
			return not hasNeed(subject, normNeed)
		end
		local hc = Mod.HouseClient
		if hc and type(hc.is_edit_mode_active) == "function" and select(2, pcall(hc.is_edit_mode_active)) == true then
			return false
		end

		if not self.homeAutoSetupDone and HOME_KIND[normNeed] then
			self:setupAllHomeFurnitureOnce()
		end

		local list = { subject }
		local places = placesForNeed(normNeed)
		local activatedAny = false
		for pIdx = 1, #places do
			local place = places[pIdx]
			self:refreshAilmentsScan()
			if not self:canRun() or not hasNeed(subject, normNeed) then
				break
			end
			if self:goToLocation(place) then
				self:refreshAilmentsScan()
				if not self:canRun() or not hasNeed(subject, normNeed) then
					break
				end
				if place == "housing" then
					task.wait(1.5)
					self:ensureHomeFurnitureForSubjects(normNeed, list)
				end
				local bad = {}
				for _ = 1, 3 do
					self:refreshAilmentsScan()
					if not self:canRun() or not hasNeed(subject, normNeed) then
						break
					end
					local teamName = (subject.kind == "baby") and "Babies" or "Pets"
					local model, block = findFreeFurniture(normNeed, teamName, bad)
					if not model then
						break
					end
					activatedAny = true
					self:activateFurnitureGroup({ { subject = subject, model = model, block = block } }, normNeed, block.Position)
					self:refreshAilmentsScan()
					if not hasNeed(subject, normNeed) then
						break
					end
					bad[block] = true
				end
			end
		end

		self:unseatBaby()
		return (not hasNeed(subject, normNeed)) or activatedAny
	end

	function FarmModule:runAreaLocationTask(subject, need, destinationId, statusLabel)
		setStatus(statusLabel)
		if not self:canRun() then
			return false
		end
		if not hasNeed(subject, need) then
			return true
		end

		self:unseatBaby()
		fireRoute("LocationAPI/SetLocation", destinationId)
		task.wait(0.35)
		if INTERIOR_PLATFORMS[destinationId] then
			teleportToStudioPlatform(destinationId)
		end

		local done = waitCleared(subject, need, 20)
		local restoreDest = "MainMap"
		if Mod.InteriorsM and type(Mod.InteriorsM.get_current_location) == "function" then
			local okLoc, loc = pcall(Mod.InteriorsM.get_current_location)
			if okLoc and type(loc) == "table" and type(loc.destination_id) == "string" and loc.destination_id ~= "" then
				restoreDest = loc.destination_id
			end
		end
		fireRoute("LocationAPI/SetLocation", restoreDest)
		self:unseatBaby()
		return done
	end

	function FarmModule:toyForPlay()
		local d = getFarmPlayerData()
		local fc = Mod.AilmentsDB and Mod.AilmentsDB.play and Mod.AilmentsDB.play.filter_callback
		if d and d.inventory and d.inventory.toys and Mod.InventoryDB and Mod.InventoryDB.toys then
			for _, it in pairs(d.inventory.toys) do
				if type(it) == "table" and it.unique and it.id then
					local e = Mod.InventoryDB.toys[it.id]
					if e and not isLocked(it) and (type(fc) ~= "function" or select(2, pcall(fc, e)) == true) then
						return it
					end
				end
			end
		end
		if Mod.InventoryDB and Mod.InventoryDB.toys and self:canRun() then
			local bestId, bestCost = nil, nil
			for id, e in pairs(Mod.InventoryDB.toys) do
				if type(e) == "table" and type(e.cost) == "number" and e.cost >= 0 and not e.currency_id
					and (type(fc) ~= "function" or select(2, pcall(fc, e)) == true)
					and (not bestCost or e.cost < bestCost) then
					bestId = id
					bestCost = e.cost
				end
			end
			if bestId then
				invokeRoute("ShopAPI/BuyItem", "toys", bestId, { buy_count = 1 })
				task.wait(0.6)
				local d2 = getFarmPlayerData()
				for _, it in pairs(d2 and d2.inventory and d2.inventory.toys or {}) do
					if type(it) == "table" and it.id == bestId and not isLocked(it) then
						return it
					end
				end
			end
		end
		return nil
	end

	function FarmModule:runPetPlay(u, statusLabel)
		local subj = petSubject(u)
		setStatus(statusLabel)
		if not self:canRun() then
			return false
		end
		if not hasNeed(subj, "play") then
			return true
		end
		local w = petWrapper(u)
		if not (w and w.char) then
			return false
		end
		if Mod.PetActions and type(Mod.PetActions.can_interact_with_pet) == "function"
			and select(2, pcall(Mod.PetActions.can_interact_with_pet, w.char)) == false then
			return false
		end
		local toy = self:toyForPlay()
		if not toy then
			return false
		end

		for _ = 1, 6 do
			if not self:canRun() then
				invokeRoute("ToolAPI/Unequip", toy.unique)
				return false
			end
			if not hasNeed(subj, "play") then
				invokeRoute("ToolAPI/Unequip", toy.unique)
				return true
			end
			local root = petRootPart(u)
			invokeRoute("ToolAPI/Equip", toy.unique, {})
			task.wait(0.45)
			invokeRoute("PetObjectAPI/CreatePetObject", Mod.TOY, {
				unique_id = toy.unique,
				pet_unique = u,
				spawn_cframe = root and (root.CFrame * CFrame.new(0, 0.5, -4)) or nil,
			})
			waitCleared(subj, "play", 7)
			local curW = petWrapper(u)
			if curW and curW.char then
				fireRoute("PetObjectAPI/DropPetObject", curW.char)
			end
			task.wait(0.4)
			if not hasNeed(subj, "play") then
				invokeRoute("ToolAPI/Unequip", toy.unique)
				return true
			end
		end
		invokeRoute("ToolAPI/Unequip", toy.unique)
		return not hasNeed(subj, "play")
	end

	local function goMainMapFloor()
		if not FarmModule:canRun() then
			return false
		end
		ensureMainMapFloor()
		FarmModule:unseatBaby()
		local c = LP.Character
		local hrp = c and c:FindFirstChild("HumanoidRootPart")
		if not hrp then
			return false
		end
		local target = Vector3.new(Cfg.MAP_CENTER.X, Cfg.FLOOR_TOP + 3, Cfg.MAP_CENTER.Z)
		if (hrp.Position - target).Magnitude > 150 then
			pcall(function()
				LP:RequestStreamAroundAsync(target, 3)
			end)
		end
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.CFrame = CFrame.new(target)
		if getCurrentLocationId() ~= "MainMap" then
			fireMainMapLocation("MainMap", "Default")
		end
		task.wait(0.4)
		return true
	end

	local function prefOf(subject, need)
		local e = needEntry(subject, need)
		local p = e and type(e.components) == "table" and e.components.preference
		if type(p) == "table" and p.item_kind then
			return p.item_category, p.item_kind
		end
		return nil, nil
	end

	local function prefMatches(want, have)
		local pih = Mod.PreferenceItemHelper
		if pih and type(pih.is_correct_item) == "function" then
			local ok, r = pcall(pih.is_correct_item, want, have)
			if ok and r ~= nil then
				return r == true
			end
		end
		return want == have
	end

	local function findPrefOwned(cat, kind)
		local d = getFarmPlayerData()
		local inv = d and d.inventory and d.inventory[cat]
		if type(inv) ~= "table" then
			return nil
		end
		for _, it in pairs(inv) do
			if type(it) == "table" and it.unique and prefMatches(kind, it.kind or it.id) and not isLocked(it) then
				return it
			end
		end
		return nil
	end

	local function anyNeedInList(list, need)
		for i = 1, #list do
			if hasNeed(list[i], need) then
				return true
			end
		end
		return false
	end

	local function moveUntil(stillNeeded, seconds, radius, progressOf)
		local c = LP.Character
		local hrp = c and c:FindFirstChild("HumanoidRootPart")
		local hum = c and c:FindFirstChildOfClass("Humanoid")
		if not (hrp and hum) then
			return false
		end
		local origin, t0, i = hrp.Position, os.clock(), 0
		local lastP, movedAt = progressOf and progressOf() or 0, os.clock()
		radius = radius or 16
		while FarmModule:canRun() and (os.clock() - t0) < seconds do
			if not stillNeeded() then
				return true
			end
			if progressOf then
				local p = progressOf()
				if p > lastP + 0.001 then
					lastP, movedAt = p, os.clock()
				elseif (os.clock() - movedAt) > 15 then
					break
				end
			end
			i = i + 1
			hum:MoveTo(origin + Vector3.new((i % 2 == 0) and radius or -radius, 0, (i % 4 < 2) and radius / 2 or -radius / 2))
			task.wait(2)
		end
		return not stillNeeded()
	end

	local function findFirstItem(cat, prefer)
		local d = getFarmPlayerData()
		local pick = nil
		for _, it in pairs(d and d.inventory and d.inventory[cat] or {}) do
			if type(it) == "table" and it.unique and not isLocked(it) then
				pick = pick or it
				if it.id == prefer then
					return it
				end
			end
		end
		return pick
	end

	local function strollerSeats()
		local out = {}
		for _, s in ipairs(CollectionService:GetTagged("StrollerSeat")) do
			if LP.Character and s:IsDescendantOf(LP.Character) then
				out[#out + 1] = s
			end
		end
		return out
	end

	local function strollerRide(s, st, walkers)
		local w = petWrapper(s.unique)
		local root = w and (w.char.PrimaryPart or w.char:FindFirstChild("HumanoidRootPart"))
		local hrp0 = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
		if hrp0 and (not root or (root.Position - hrp0.Position).Magnitude > 25) then
			invokeRoute("ToolAPI/Unequip", s.unique)
			task.wait(0.3)
			invokeRoute("ToolAPI/Equip", s.unique, {})
			task.wait(0.8)
			w = petWrapper(s.unique)
		end
		invokeRoute("ToolAPI/Equip", st.unique, {})
		FarmModule.heldToolUnique = st.unique
		local seats, t = {}, 0
		while #seats == 0 and t < 4 and FarmModule:canRun() do
			seats = strollerSeats()
			if #seats == 0 then
				t = t + task.wait(0.3)
			end
		end
		local ran = false
		if #seats > 0 and w and FarmModule:canRun() then
			local ok, res = invokeRoute("AdoptAPI/UseStroller", LP, w.char, seats[1])
			ran = ok and res ~= false
			walkers = walkers or {}
			moveUntil(function()
				return hasNeed(s, "ride") or anyNeedInList(walkers, "walk")
			end, 90, nil, function()
				local sum = math.min(1, needProgress(s, "ride"))
				for i = 1, #walkers do
					sum = sum + math.min(1, needProgress(walkers[i], "walk"))
				end
				return sum
			end)
		end
		invokeRoute("ToolAPI/Unequip", st.unique, {})
		FarmModule.heldToolUnique = nil
		return ran
	end

	local function vehicleRide(s, item)
		invokeRoute("ToolAPI/Equip", item.unique, {})
		FarmModule.heldToolUnique = item.unique
		local v, t = nil, 0
		while t < 4 and FarmModule:canRun() do
			v = readClientData("vehicle")
			if typeof(v) == "Instance" and v.Parent then
				break
			end
			v = nil
			t = t + task.wait(0.3)
		end
		local w = petWrapper(s.unique)
		local driver = v and v:FindFirstChildWhichIsA("VehicleSeat", true)
		local seat = nil
		for _, d in ipairs(v and v:GetDescendants() or {}) do
			if d:IsA("Seat") then
				seat = d
				break
			end
		end
		if driver and w and FarmModule:canRun() then
			invokeRoute("VehicleAPI/SitInVehicle", LP.Character, driver)
			if seat then
				invokeRoute("VehicleAPI/SitInVehicle", w.char, seat)
			end
			local cf0, a, t0 = v:GetPivot(), 0, os.clock()
			local lastP, movedAt = needProgress(s, "ride"), os.clock()
			while FarmModule:canRun() and hasNeed(s, "ride") and (os.clock() - t0) < 90 and v.Parent do
				a = a + 0.25
				v:PivotTo(cf0 * CFrame.new(math.sin(a) * 12, 0, math.cos(a) * 12 - 12))
				local p = needProgress(s, "ride")
				if p > lastP + 0.001 then
					lastP, movedAt = p, os.clock()
				elseif (os.clock() - movedAt) > 15 then
					break
				end
				task.wait(0.25)
			end
		end
		FarmModule:unseatBaby()
		task.wait(0.3)
		invokeRoute("ToolAPI/Unequip", item.unique, {})
		FarmModule.heldToolUnique = nil
		return driver ~= nil and w ~= nil
	end

	function FarmModule:runPetRide(u, statusLabel)
		local subj = petSubject(u)
		setStatus(statusLabel)
		if not self:canRun() then
			return false
		end
		if not hasNeed(subj, "ride") then
			return true
		end
		if not goMainMapFloor() then
			return false
		end
		local pets = { subj }
		local walkers = {}
		for _, pu in ipairs(equippedPetList()) do
			if pu ~= u then
				local ps = petSubject(pu)
				if hasNeed(ps, "walk") then
					walkers[#walkers + 1] = ps
				end
			end
		end
		for i = 1, #pets do
			local s = pets[i]
			if self:canRun() and hasNeed(s, "ride") then
				local cat, kind = prefOf(s, "ride")
				local item = nil
				if kind then
					local e = Mod.InventoryDB and Mod.InventoryDB[cat] and Mod.InventoryDB[cat][kind]
					if not (cat == "transport" and e and e.is_roller_skates) then
						item = findPrefOwned(cat, kind)
					end
					if not item then
						cat, item = "strollers", findFirstItem("strollers", "stroller-default")
					end
				else
					cat, item = "strollers", findFirstItem("strollers", "stroller-default")
					if not item then
						local d = getFarmPlayerData()
						for _, it in pairs(d and d.inventory and d.inventory.transport or {}) do
							local e = Mod.InventoryDB and Mod.InventoryDB.transport and Mod.InventoryDB.transport[it.id]
							if e and not e.is_roller_skates and not isLocked(it) then
								cat, item = "transport", it
								break
							end
						end
					end
				end
				if item then
					if cat == "transport" then
						vehicleRide(s, item)
					else
						strollerRide(s, item, walkers)
					end
				end
			end
		end
		return not hasNeed(subj, "ride")
	end

	function FarmModule:runPetWalk(u, statusLabel)
		local subj = petSubject(u)
		setStatus(statusLabel)
		if not self:canRun() then
			return false
		end
		if not hasNeed(subj, "walk") then
			return true
		end
		if not goMainMapFloor() then
			return false
		end
		local w = petWrapper(u)
		local targetModel = w and w.char
		if not targetModel then
			return false
		end
		local leash = nil
		local pcat, pkind = prefOf(subj, "walk")
		if pkind then
			leash = findPrefOwned(pcat or "toys", pkind)
		end
		if leash then
			invokeRoute("ToolAPI/Equip", leash.unique, {})
			self.heldToolUnique = leash.unique
			task.wait(0.5)
		end
		invokeRoute("AdoptAPI/HoldBaby", targetModel)
		local pets = { subj }
		local ok = moveUntil(function()
			return anyNeedInList(pets, "walk")
		end, 90, nil, function()
			local sum = 0
			for i = 1, #pets do
				sum = sum + math.min(1, needProgress(pets[i], "walk"))
			end
			return sum
		end)
		fireRoute("AdoptAPI/EjectBaby", targetModel)
		if leash then
			invokeRoute("ToolAPI/Unequip", leash.unique, {})
			self.heldToolUnique = nil
		end
		return ok and (not hasNeed(subj, "walk"))
	end

	function FarmModule:runPetMe(u, statusLabel)
		local subj = petSubject(u)
		setStatus(statusLabel)
		if not self:canRun() then
			close_focus_pet_app()
			close_dialog_app()
			return false
		end
		if not hasNeed(subj, "pet_me") then
			close_focus_pet_app()
			close_dialog_app()
			return true
		end
		local w = petWrapper(u)
		local mgr = Mod.UIManager
		local FPA = mgr and (
			(type(mgr.get_app_instance) == "function" and select(2, pcall(mgr.get_app_instance, "FocusPetApp")))
			or (mgr.apps and mgr.apps.FocusPetApp)
		)
		local ph = FPA and FPA.petting_handler
		if not (w and w.char and ph) then
			close_focus_pet_app()
			close_dialog_app()
			return false
		end
		if Mod.PetActions and type(Mod.PetActions.can_focus_pet) == "function"
			and select(2, pcall(Mod.PetActions.can_focus_pet, w.char)) == false then
			close_focus_pet_app()
			close_dialog_app()
			return false
		end

		pcall(function()
			FPA:capture_focus(w)
		end)
		task.wait(0.6)
		local restored = false
		local function restore()
			if restored then
				return
			end
			restored = true
			close_focus_pet_app()
			close_dialog_app()
		end
		task.delay(15, restore)

		local cam = Workspace.CurrentCamera
		local centre = cam and (cam.ViewportSize * 0.5) or Vector2.new(500, 500)
		local i = 0
		pcall(function()
			rawset(ph, "get_position", function()
				i = i + 1
				return centre + Vector2.new(math.sin(i) * 12, math.cos(i) * 12)
			end)
		end)
		pcall(function()
			ph.is_holding_pet_button = true
		end)
		task.spawn(function()
			pcall(function()
				ph:start_petting("pet_me")
			end)
		end)

		local done = waitCleared(subj, "pet_me", 10)
		task.wait(0.25)
		restore()
		task.wait(0.1)
		close_focus_pet_app()
		close_dialog_app()
		return done
	end

	function FarmModule:getOneActiveTask(pets)
		if not self:canRun() then
			return nil, nil, nil, nil
		end

		self:ensureBabiesTeam()
		if not self:canRun() then
			return nil, nil, nil, nil
		end

		local babyTasks = listSubjectTasks(BABY)
		if #babyTasks > 0 then
			local babyOrder = { "mystery", "sick", "hungry", "thirsty", "sleepy", "dirty", "toilet", "bored", "camping", "beach_party", "cat_cafe", "salon", "school", "pizza_party" }
			for i = 1, #babyOrder do
				local n = babyOrder[i]
				if hasNeed(BABY, n) and not isTaskOnCooldown("baby", n) then
					local lbl = "Baby " .. n
					if n == "mystery" then
						return lbl, "baby", n, function()
							return self:runMysteryTask(BABY, lbl)
						end
					elseif n == "sick" or n == "hungry" or n == "thirsty" then
						return lbl, "baby", n, function()
							return self:runBabyFoodOrDrink(n, lbl)
						end
					elseif MAINMAP_AILMENT_SPOTS[n] then
						return lbl, "baby", n, function()
							return self:runMainMapSpotTask(BABY, n, lbl, 10)
						end
					elseif AREA_DESTINATIONS[n] then
						local destId = AREA_DESTINATIONS[n]
						return lbl, "baby", n, function()
							return self:runAreaLocationTask(BABY, n, destId, lbl)
						end
					else
						return lbl, "baby", n, function()
							return self:runFurnitureInPlace(BABY, n, lbl)
						end
					end
				end
			end
		end

		for i = 1, #pets do
			local u = pets[i]
			if hasNeed(petSubject(u), "mystery") and not isTaskOnCooldown(u, "mystery") then
				local lbl = petNameOf(u) .. " mystery"
				return lbl, u, "mystery", function()
					return self:runMysteryTask(petSubject(u), lbl)
				end
			end
		end
		for i = 1, #pets do
			local u = pets[i]
			if hasNeed(petSubject(u), "sick") and not isTaskOnCooldown(u, "sick") then
				local lbl = petNameOf(u) .. " sick"
				return lbl, u, "sick", function()
					return self:runPetSick(u, lbl)
				end
			end
		end

		local furnNeeds = { "hungry", "thirsty", "sleepy", "dirty", "toilet", "bored" }
		for i = 1, #furnNeeds do
			local n = furnNeeds[i]
			for pIdx = 1, #pets do
				local u = pets[pIdx]
				if hasNeed(petSubject(u), n) and not isTaskOnCooldown(u, n) then
					local lbl = petNameOf(u) .. " " .. n
					return lbl, u, n, function()
						return self:runFurnitureInPlace(petSubject(u), n, lbl)
					end
				end
			end
		end

		local mainMapNeeds = { "camping", "beach_party" }
		for i = 1, #mainMapNeeds do
			local n = mainMapNeeds[i]
			for pIdx = 1, #pets do
				local u = pets[pIdx]
				if hasNeed(petSubject(u), n) and not isTaskOnCooldown(u, n) then
					local lbl = petNameOf(u) .. " " .. n
					return lbl, u, n, function()
						return self:runMainMapSpotTask(petSubject(u), n, lbl, 10)
					end
				end
			end
		end

		local areaNeeds = { "cat_cafe", "salon", "school", "pizza_party" }
		for i = 1, #areaNeeds do
			local n = areaNeeds[i]
			local destId = AREA_DESTINATIONS[n]
			for pIdx = 1, #pets do
				local u = pets[pIdx]
				if hasNeed(petSubject(u), n) and not isTaskOnCooldown(u, n) then
					local lbl = petNameOf(u) .. " " .. n
					return lbl, u, n, function()
						return self:runAreaLocationTask(petSubject(u), n, destId, lbl)
					end
				end
			end
		end

		local petSoloNeeds = {
			play = function(u, lbl)
				return self:runPetPlay(u, lbl)
			end,
			ride = function(u, lbl)
				return self:runPetRide(u, lbl)
			end,
			walk = function(u, lbl)
				return self:runPetWalk(u, lbl)
			end,
			pet_me = function(u, lbl)
				return self:runPetMe(u, lbl)
			end,
		}
		local soloOrder = { "play", "ride", "walk", "pet_me" }
		for i = 1, #soloOrder do
			local n = soloOrder[i]
			for pIdx = 1, #pets do
				local u = pets[pIdx]
				if hasNeed(petSubject(u), n) and not isTaskOnCooldown(u, n) then
					local lbl = petNameOf(u) .. " " .. n
					return lbl, u, n, function()
						return petSoloNeeds[n](u, lbl)
					end
				end
			end
		end
		return nil, nil, nil, nil
	end

	function FarmModule:step()
		if not alive() then
			return
		end
		if isBlockedByMinigameGate() or select(1, isInMinigame()) then
			cancelActiveFarmMovement()
			if CircleLock.active then
				setStatus("Locked in circle — waiting for minigame...")
			elseif MgState.completedMinigameNeedsInterior or MgState.awaitingInteriorAfterMinigame then
				setStatus("Waiting for watched interior re-add...")
			else
				setStatus("Holding intermission / minigame...")
			end
			return
		end

		self:refreshAilmentsScan()
		self:scanImpendingAilments()
		local d, pets = getFarmPlayerData(), equippedPetList()
		local summary = buildPendingTasksSummary(pets)

		if not C.PetAndBabyFarm then
			setStatus(summary and ("Tasks: " .. summary .. " (Auto Farm OFF)") or "Idle — no pending tasks")
			return
		end
		if self.farmTaskLock then
			return
		end
		if not d then
			setStatus("Idle — waiting for ClientData")
			return
		end

		local taskLabel, subjKey, needName, actionFn = self:getOneActiveTask(pets)
		if actionFn and self:canRun() then
			self.farmTaskLock = true
			self.farmSubjectKey = subjKey
			self.farmNeedName = needName
			setStatus(taskLabel)
			local ok, didWork = pcall(actionFn)
			close_focus_pet_app()
			close_dialog_app()
			self:unseatBaby()
			if not ok or didWork == false then
				setTaskCooldown(subjKey, needName, 6)
			end
			self.farmTaskLock = false
			self.farmSubjectKey = nil
			self.farmNeedName = nil
		else
			self:unseatBaby()
			setStatus(summary and ("Tasks: " .. summary) or "All tasks done ✔")
		end
	end

	function FarmModule:onBabyAilmentCompleted(player, ailmentId, completionReason)
		if not alive() or not player then
			return
		end
		local userKey = tostring(player.UserId)
		if userKey ~= tostring(LP.UserId) then
			return
		end

		local normId = normalizeAilmentId(ailmentId)
		local bucket = self.activeAilmentRecords[userKey]
		local entry = bucket and (bucket[normId] or bucket[tostring(ailmentId)]) or nil
		local firedInstance = entry and entry.AilmentInstance or ailmentId

		self:removeAilmentRecord(firedInstance, userKey)
		self:unseatBaby()

		local ac = Mod.AilmentsClient
		if ac and type(ac.get_baby_ailment_completed_signal) == "function" then
			local okSig, sig = pcall(ac.get_baby_ailment_completed_signal)
			if okSig and sig and type(sig.Fire) == "function" and entry then
				pcall(function()
					sig:Fire(firedInstance, player, completionReason)
				end)
			end
		end

		if self.farmSubjectKey == "baby" then
			if normId == "" or normId == normalizeAilmentId(self.farmNeedName) then
				self.farmSubjectKey = nil
				self.farmNeedName = nil
			end
		end

		if self:canRun() then
			task.defer(function()
				if FarmModule:canRun() then
					FarmModule:step()
				end
			end)
		end
	end

	local function attachBabyAilmentCompletedHandler()
		local ac = Mod.AilmentsClient
		if not ac then
			return
		end
		local orig = rawget(ac, "on_baby_ailment_completed")
		pcall(function()
			ac.on_baby_ailment_completed = function(player, ailmentId, completionReason)
				if type(orig) == "function" then
					pcall(orig, player, ailmentId, completionReason)
				end
				FarmModule:onBabyAilmentCompleted(player, ailmentId, completionReason)
			end
		end)
	end

	function FarmModule:bindAilmentSignals()
		for i = 1, #self.ailmentSignalConns do
			pcall(function()
				self.ailmentSignalConns[i]:Disconnect()
			end)
		end
		table.clear(self.ailmentSignalConns)
		local ac = Mod.AilmentsClient
		if not ac then
			return
		end

		attachBabyAilmentCompletedHandler()
		self:refreshAilmentsScan()

		if type(ac.get_baby_ailment_completed_signal) == "function" then
			local okB, sigB = pcall(ac.get_baby_ailment_completed_signal)
			if okB and sigB and type(sigB.Connect) == "function" then
				table.insert(self.ailmentSignalConns, sigB:Connect(function(ailmentInstance, player)
					if not alive() then
						return
					end
					if player == LP or (type(player) == "table" and tostring(player.UserId) == tostring(LP.UserId)) then
						local key = tostring(LP.UserId)
						self:removeAilmentRecord(ailmentInstance, key)
						self:unseatBaby()
						if self.farmSubjectKey == "baby" then
							local completedKind = (type(ailmentInstance) == "table" and (ailmentInstance.kind or ailmentInstance.ailment_key)) or ailmentInstance
							local completedLower = completedKind and normalizeAilmentId(completedKind) or ""
							if completedLower == "" or completedLower == normalizeAilmentId(self.farmNeedName) then
								self.farmSubjectKey = nil
								self.farmNeedName = nil
							end
						end
						if self:canRun() then
							task.defer(function()
								if FarmModule:canRun() then
									FarmModule:step()
								end
							end)
						end
					end
				end))
			end
		end

		if type(ac.get_ailment_created_signal) == "function" then
			local okC, sigC = pcall(ac.get_ailment_created_signal)
			if okC and sigC and type(sigC.Connect) == "function" then
				table.insert(self.ailmentSignalConns, sigC:Connect(function(ailmentInstance, entityUniqueKey)
					if not alive() or isBlockedByMinigameGate() then
						return
					end
					local key = tostring(entityUniqueKey or LP.UserId)
					local isPet = string.len(key) > 10
					self:recordAilment(ailmentInstance, key, createEntityReference(isPet, isPet and key or nil), nil)
					if self:canRun() then
						task.defer(function()
							if FarmModule:canRun() then
								FarmModule:step()
							end
						end)
					end
				end))
			end
		end
		if type(ac.get_ailment_completed_signal) == "function" then
			local okD, sigD = pcall(ac.get_ailment_completed_signal)
			if okD and sigD and type(sigD.Connect) == "function" then
				table.insert(self.ailmentSignalConns, sigD:Connect(function(ailmentInstance, entityUniqueKey)
					if not alive() then
						return
					end
					local key = tostring(entityUniqueKey or LP.UserId)
					self:removeAilmentRecord(ailmentInstance, key)
					local completedKind = (type(ailmentInstance) == "table" and (ailmentInstance.kind or ailmentInstance.ailment_key)) or ailmentInstance
					local completedLower = completedKind and normalizeAilmentId(completedKind) or ""
					local isBabyEvent = (key == tostring(LP.Name) or key == tostring(LP.UserId))
					if isBabyEvent then
						self:unseatBaby()
					end
					local matchesActive = (isBabyEvent and self.farmSubjectKey == "baby")
						or (key == tostring(self.farmSubjectKey))
					if matchesActive and (completedLower == "" or completedLower == normalizeAilmentId(self.farmNeedName)) then
						self.farmSubjectKey = nil
						self.farmNeedName = nil
					end
					if self:canRun() then
						task.defer(function()
							if FarmModule:canRun() then
								FarmModule:step()
							end
						end)
					end
				end))
			end
		end
	end

	function FarmModule:cleanup()
		close_focus_pet_app()
		close_dialog_app()
		self:unseatBaby()
		cleanupStudioPlatforms()
		if self.heldToolUnique then
			pcall(invokeRoute, "ToolAPI/Unequip", self.heldToolUnique, {})
			self.heldToolUnique = nil
		end
		self.farmTaskLock = false
		self.farmSubjectKey = nil
		self.farmNeedName = nil
		table.clear(self.failedTaskCooldowns)
		table.clear(self.activeAilmentRecords)
		table.clear(self.impendingAilments)
		for i = 1, #self.ailmentSignalConns do
			pcall(function()
				self.ailmentSignalConns[i]:Disconnect()
			end)
		end
		table.clear(self.ailmentSignalConns)
	end

	FarmModule:bindAilmentSignals()
end

local function resumeFarmAfterInteriorReAdd(interiorName)
	if not alive() or isAnyMinigameInteriorActive() or MgState.withinJoinWindow or MgState.isJoining then
		return
	end
	interiorResumeToken = interiorResumeToken + 1
	local myToken = interiorResumeToken

	releaseCircleLock()
	MgState.wasInGame = false
	MgState.inIntermission = false
	MgState.awaitingInteriorAfterMinigame = false
	MgState.completedMinigameNeedsInterior = false
	MgState.awaitingInteriorSince = 0
	MgState.lastReAddedInterior = interiorName
	clearJoinHold()
	close_focus_pet_app()
	close_dialog_app()
	FarmModule:unseatBaby()
	FarmModule.farmTaskLock = false
	FarmModule.farmSubjectKey = nil
	FarmModule.farmNeedName = nil
	FarmModule.lastTeamTry = 0

	task.spawn(function()
		for rem = Cfg.INTERIOR_RESUME_COUNTDOWN_SEC, 1, -1 do
			if not alive() or myToken ~= interiorResumeToken or isAnyMinigameInteriorActive() then
				return
			end
			setStatus(("Found minigameinteriorJoinzone... starting pet and baby logic %ds"):format(rem))
			task.wait(1)
		end
		if not alive() or myToken ~= interiorResumeToken or isAnyMinigameInteriorActive() then
			return
		end
		if C.PetAndBabyFarm then
			setStatus("Starting pet and baby logic...")
			task.defer(function()
				if FarmModule:canRun() then
					FarmModule:step()
				end
			end)
		else
			setStatus("Idle")
		end
	end)
end

local function awaitResumeInteriorAfterMinigame()
	if not alive() then
		return
	end
	if isAnyMinigameInteriorActive() then
		MgState.completedMinigameNeedsInterior = true
		MgState.awaitingInteriorAfterMinigame = true
		if MgState.awaitingInteriorSince == 0 then
			MgState.awaitingInteriorSince = os.clock()
		end
		return
	end
	local present = hasWatchedInteriorPresent()
	if present then
		resumeFarmAfterInteriorReAdd(present)
		return
	end
	MgState.completedMinigameNeedsInterior = true
	MgState.awaitingInteriorAfterMinigame = true
	if MgState.awaitingInteriorSince == 0 then
		MgState.awaitingInteriorSince = os.clock()
	end
	setStatus("Waiting for watched interior re-add...")
end

local lastBoundInteriorsFolder = nil
local function bindMinigameInteriorsWatcher(force)
	local existing = Workspace:FindFirstChild("Interiors")
	if not force and existing == lastBoundInteriorsFolder and #MgState.interiorsConns > 0 then
		return
	end
	lastBoundInteriorsFolder = existing

	for i = 1, #MgState.interiorsConns do
		pcall(function()
			MgState.interiorsConns[i]:Disconnect()
		end)
	end
	table.clear(MgState.interiorsConns)

	local function attachResumeWatch(interiorsFolder, interiorName)
		local intModel = interiorsFolder and interiorsFolder:FindFirstChild(interiorName)
		if not intModel then
			return
		end
		MgState.watchedInteriorName = interiorName
		table.insert(MgState.interiorsConns, intModel.AncestryChanged:Connect(function(_, newParent)
			if not alive() then
				return
			end
			if newParent == interiorsFolder and MgState.awaitingInteriorAfterMinigame and isResumeInteriorReady() and not MgState.withinJoinWindow and not MgState.isJoining then
				resumeFarmAfterInteriorReAdd(interiorName)
			end
		end))
	end

	local function attachToInteriors(interiorsFolder)
		if not interiorsFolder then
			return
		end
		for resumeName in pairs(WATCHED_INTERIORS) do
			attachResumeWatch(interiorsFolder, resumeName)
		end
		table.insert(MgState.interiorsConns, interiorsFolder.ChildAdded:Connect(function(child)
			if not alive() or not child then
				return
			end
			if WATCHED_INTERIORS[child.Name] then
				attachResumeWatch(interiorsFolder, child.Name)
				if not isAnyMinigameInteriorActive() and not MgState.withinJoinWindow and not MgState.isJoining then
					resumeFarmAfterInteriorReAdd(child.Name)
				end
			elseif string.sub(child.Name, 1, 18) == "ProphuntInterior::" or string.sub(child.Name, 1, 21) == "WildlifeTourInterior::" or string.sub(child.Name, 1, 23) == "FurnitureFrenzyInterior" then
				interiorResumeToken = interiorResumeToken + 1
				releaseCircleLock()
				MgState.wasInGame = true
				MgState.inIntermission = true
				MgState.completedMinigameNeedsInterior = true
				MgState.awaitingInteriorAfterMinigame = true
				MgState.awaitingInteriorSince = os.clock()
				close_focus_pet_app()
				close_dialog_app()
				FarmModule:unseatBaby()
				FarmModule.farmTaskLock = false
				FarmModule.farmSubjectKey = nil
				FarmModule.farmNeedName = nil
			end
		end))
		table.insert(MgState.interiorsConns, interiorsFolder.ChildRemoved:Connect(function(child)
			if not alive() or not child then
				return
			end
			if string.sub(child.Name, 1, 18) == "ProphuntInterior::" or string.sub(child.Name, 1, 21) == "WildlifeTourInterior::" or string.sub(child.Name, 1, 23) == "FurnitureFrenzyInterior" then
				if not isAnyMinigameInteriorActive() then
					awaitResumeInteriorAfterMinigame()
				end
			end
		end))
	end

	if existing then
		attachToInteriors(existing)
	end
	table.insert(MgState.interiorsConns, Workspace.ChildAdded:Connect(function(child)
		if alive() and child and child.Name == "Interiors" then
			lastBoundInteriorsFolder = child
			attachToInteriors(child)
		end
	end))
end
bindMinigameInteriorsWatcher(true)

local function gotoMinigameInterior(mgId, fallbackDest, joinZoneNames, forceNow)
	if not alive() or (not C.AutoMinigames and not forceNow) or MgState.isJoining then
		return false
	end
	if not forceNow and (os.clock() - MgState.lastJoinClock) < 3.5 then
		return false
	end
	cancelActiveFarmMovement()
	MgState.lastJoinClock = os.clock()
	MgState.isJoining = true
	MgState.waitingStart = true
	MgState.waitingClock = os.clock()
	MgState.intermissionHoldUntil = os.clock() + Cfg.INTERMISSION_HOLD_SEC
	MgState.inIntermission = true
	MgState.withinJoinWindow = true
	MgState.completedMinigameNeedsInterior = true
	MgState.awaitingInteriorAfterMinigame = true
	MgState.awaitingInteriorSince = os.clock()
	MgState.activeAutoGame = mgId
	MgState.queuedTs = select(1, getCycle(mgId == Cfg.MINIGAME_ID and "prophunt_2026_cycle_timestamp" or (mgId == Cfg.FURNITURE_ID and "furniture_frenzy_cycle_timestamp" or "wildlife_tour_cycle_timestamp")))
	engageCircleLock(mgId, fallbackDest)
	setStatus(mgId == Cfg.MINIGAME_ID and "Joining Prop Hunt (Intermission)..." or (mgId == Cfg.FURNITURE_ID and "Joining Furniture Frenzy (Intermission)..." or "Joining Wildlife Tour (Intermission)..."))

	local ok = false
	pcall(function()
		local dest = getJoinDest(mgId) or fallbackDest
		CircleLock.interiorName = dest
		local tpPart = getJoinPart(mgId)
		waitSafeEnter()
		if not alive() then
			return
		end
		local opts = tpPart and { house_owner = LP, spawn_cframe = tpPart.CFrame } or { house_owner = LP }
		enterSafe(dest, "MainDoor", opts)
		if mgId == Cfg.MINIGAME_ID then
			for _ = 1, 20 do
				if not alive() or isInToyShop() then
					break
				end
				task.wait(0.25)
			end
		else
			task.wait(0.4)
		end
		bindMinigameInteriorsWatcher(true)

		local jz = findInteriorJoinZone(dest)
		if not jz then
			local ints = Workspace:FindFirstChild("Interiors")
			local intModel = ints and ints:FindFirstChild(dest)
			if intModel then
				for i = 1, #joinZoneNames do
					jz = intModel:FindFirstChild(joinZoneNames[i], true)
					if jz then
						break
					end
				end
			end
		end

		local char, _, hrp = getCharParts(LP.Character)
		if jz and hrp then
			local cf, tp = getTargetCF(jz)
			if cf then
				hrp.AssemblyLinearVelocity = Vector3.zero
				hrp.CFrame = cf + Cfg.TP_OFFSET
				touchParts(char, tp or jz)
			end
		end

		fireRoute("MinigameAPI/AttemptJoin", mgId, true, {})
		task.wait(0.3)
		if jz and hrp and not is_inside(jz, hrp.Position) then
			local cf, tp = getTargetCF(jz)
			if cf then
				hrp.CFrame = cf + Cfg.TP_OFFSET
				touchParts(char, tp or jz)
			end
			fireRoute("MinigameAPI/AttemptJoin", mgId, true, {})
		end

		if mgId == Cfg.MINIGAME_ID then
			if isInToyShop() or jz ~= nil or select(1, isInMinigame()) then
				ok = true
			else
				releaseCircleLock()
				clearJoinHold()
			end
		else
			ok = true
		end
	end)
	MgState.isJoining = false
	return ok
end

local function gotoPropHunt(forceNow)
	return gotoMinigameInterior(Cfg.MINIGAME_ID, "Christmas2026ToyShop", { "prophunt_2026_join_zone" }, forceNow)
end

local function gotoWildLife(forceNow)
	return gotoMinigameInterior(Cfg.WILDLIFE_ID, "WinterWildernessInterior", { "wildlife_tour_join_zone", "JoinCircle", "JoinZone" }, forceNow)
end

local function gotoFurnitureFrenzy(forceNow)
	return gotoMinigameInterior(Cfg.FURNITURE_ID, "CandyShoppeInterior", { "furniture_frenzy_join_zone", "JoinCircle", "JoinZone" }, forceNow)
end

local function tpToClosestMinigameOnce(onlyIfDue)
	if not alive() or not C.AutoMinigames or MgState.isJoining then
		return false
	end
	local closestId, remSec, ts = getClosestMinigame()
	local guard = (Cfg.TRIGGER_SEC or 50) + (Cfg.PRE_JOIN_BUFFER_SEC or 10)
	if not closestId then
		return false
	end
	if onlyIfDue and (remSec == nil or remSec > guard) then
		return false
	end
	cancelActiveFarmMovement()
	local winKey = tostring(closestId) .. "_" .. tostring(ts or "now")
	if not onlyIfDue or not MgState.triggeredWindows[winKey] then
		MgState.triggeredWindows[winKey] = true
		MgState.withinJoinWindow = true
		MgState.inIntermission = true
		MgState.completedMinigameNeedsInterior = true
		MgState.awaitingInteriorAfterMinigame = true
		MgState.awaitingInteriorSince = os.clock()
		engageCircleLock(closestId, closestId == Cfg.MINIGAME_ID and "Christmas2026ToyShop" or (closestId == Cfg.FURNITURE_ID and "CandyShoppeInterior" or "WinterWildernessInterior"))

		if closestId == Cfg.MINIGAME_ID then
			if ts then
				MgState.lastPropTs = ts
			end
			task.spawn(gotoPropHunt, true)
			return true
		elseif closestId == Cfg.FURNITURE_ID then
			task.spawn(gotoFurnitureFrenzy, true)
			return true
		elseif closestId == Cfg.WILDLIFE_ID then
			if ts then
				MgState.lastWildTs = ts
			end
			task.spawn(gotoWildLife, true)
			return true
		end
	end
	return false
end

local function runAutoDailies()
	if not alive() or not C.AutoDailies or MgState.isRunningDailies then
		return
	end
	if not Mod.ClientData or not Mod.DailiesNet then
		return
	end
	MgState.isRunningDailies = true
	pcall(function()
		local dData = readClientData("dailies_manager")
		if type(dData) == "table" and type(dData.serialized_tabs) == "table" then
			for tabKey, tabData in pairs(dData.serialized_tabs) do
				if not alive() or not C.AutoDailies then
					break
				end
				local catId = type(tabData) == "table" and (tabData.tab_id or tabData.id) or tabKey
				if type(catId) == "string" then
					if type(Mod.DailiesNet.try_to_claim_tab_reward) == "function" then
						pcall(Mod.DailiesNet.try_to_claim_tab_reward, catId)
					end
					task.wait(Cfg.TAB_CLAIM_WAIT)
					if not alive() or not C.AutoDailies then
						break
					end
					if type(Mod.DailiesNet.try_to_claim_daily_rewards) == "function" then
						pcall(Mod.DailiesNet.try_to_claim_daily_rewards, catId)
					end
					task.wait(Cfg.DAILY_CLAIM_WAIT)
				end
			end
		end
	end)
	MgState.isRunningDailies = false
end

local function runAutoBuyOpenStickerPacks()
	if not alive() or not C.AutoBuyOpenStickerPacks or MgState.isRunningStickerPacks then
		return
	end
	MgState.isRunningStickerPacks = true
	pcall(function()
		local buyCount = math.max(1, math.floor(tonumber(Cfg.STICKER_BUY_COUNT) or 1))
		local buyOk, buyRes = invokeRoute("ShopAPI/BuyItem", Cfg.STICKER_CATEGORY, Cfg.STICKER_KIND, { buy_count = buyCount })
		if not alive() or not C.AutoBuyOpenStickerPacks then
			return
		end
		if not buyOk then
			warn("ShopAPI/BuyItem error:", tostring(buyRes))
			return
		end
		task.wait(0.35)
		local gifts = getInvCat(Cfg.STICKER_CATEGORY)
		local seen, queue = {}, {}
		for key, entry in pairs(gifts) do
			if type(entry) == "table" then
				local kind = entry.kind or entry.id or (type(entry.item_data) == "table" and entry.item_data.kind)
				if tostring(kind) == Cfg.STICKER_KIND then
					local uid = (type(entry.unique) == "string" and entry.unique)
						or (type(entry.item_data) == "table" and type(entry.item_data.unique) == "string" and entry.item_data.unique)
						or tostring(key)
					if not seen[uid] then
						seen[uid] = true
						table.insert(queue, { kind = Cfg.STICKER_KIND, unique = uid })
					end
				end
			end
		end
		for i = 1, #queue do
			if not alive() or not C.AutoBuyOpenStickerPacks then
				break
			end
			invokeRoute("LootBoxAPI/ExchangeItemForReward", queue[i].kind, queue[i].unique)
			if i < #queue then
				task.wait(0.35)
			end
		end
	end)
	MgState.isRunningStickerPacks = false
end

local function runKiosk()
	if not alive() or not C.AutoKiosk or MgState.isRunningKiosk then
		return
	end
	if not Mod.GiftNet or not Mod.GiftNet.GiveGift then
		return
	end
	MgState.isRunningKiosk = true
	pcall(function()
		if Mod.GiftNet.BuyKioskGift then
			local maxP = (Mod.GiftConst and tonumber(Mod.GiftConst.KIOSK_DAILY_PURCHASE_LIMIT)) or 3
			for _ = 1, maxP do
				if not alive() or not C.AutoKiosk then
					break
				end
				local okC, raw = pcall(function()
					return Mod.GiftNet.BuyKioskGift:invoke_server_async(1)
				end)
				if not okC then
					break
				end
				local okR, b = awaitVal(raw)
				if not (okR and b == true) then
					break
				end
				task.wait(0.5)
			end
		end
	end)
	MgState.isRunningKiosk = false
end

local payoutHooked = false
local function claimPayout(p11)
	if type(p11) == "table" and tonumber(p11.last_amount) and tonumber(p11.last_amount) > 0 then
		fireRoute("PayAPI/Collect")
		pcall(function()
			if Mod.UIManager and type(Mod.UIManager.set_app_visibility) == "function" then
				Mod.UIManager.set_app_visibility("PlaytimePayoutsApp", false)
			end
		end)
	end
end

local function initAutoPayout()
	pcall(function()
		local cd = Mod.ClientData
		if cd and Mod.RouterClient then
			local cur = readClientData("playtime_payouts_manager")
			if cur then
				claimPayout(cur)
			end
			if not payoutHooked and type(cd.register_callback) == "function" then
				payoutHooked = true
				cd.register_callback("playtime_payouts_manager", function(_, p11)
					if alive() then
						claimPayout(p11)
					end
				end)
			end
		end
	end)
end

local function claimAndBaitLures()
	if not C.AutoLure then
		return
	end
	pcall(function()
		local lureMgr = readClientData("lures_2023_lure_manager")
		local map = type(lureMgr) == "table" and lureMgr.lures_map
		if type(map) ~= "table" then
			return
		end
		local now = Workspace:GetServerTimeNow()
		if now <= 0 then
			now = os.time()
		end
		local k, ld = next(map)
		if not k or type(ld) ~= "table" then
			return
		end
		local rem = type(ld.lure_start_timestamp) == "number" and ((ld.lure_start_timestamp + Cfg.BAIT_DUR) - now) or nil
		local expired = type(rem) == "number" and rem <= 0
		if (ld.finished == true or ld.reward ~= nil or expired) and Mod.LuresNet and type(Mod.LuresNet.ClaimLure) == "table" then
			local cNow = os.clock()
			if MgState.managingLure and (cNow - MgState.lureLock) <= Cfg.LURE_TIMEOUT then
				return
			end
			MgState.managingLure = true
			MgState.lureLock = cNow
			task.spawn(function()
				pcall(function()
					if not alive() or not C.AutoLure then
						return
					end
					local remObj = Mod.LuresNet.ClaimLure
					if type(remObj.invoke_server_async) == "function" then
						remObj:invoke_server_async(k)
					elseif type(remObj.InvokeServer) == "function" then
						remObj:InvokeServer(k)
					end
				end)
				MgState.managingLure = false
			end)
		end
	end)
end

local function updateAdventStatusAndClaim()
	if not Mod.ClientData then
		MgState.adventStatus = "Advent: Waiting for ClientData"
		return MgState.adventStatus
	end
	pcall(function()
		local cyc = readClientData("advent_calendar_cycle")
		local mgr = readClientData("winter_2026_advent_manager")
		local day = type(cyc) == "table" and tonumber(cyc.identifier) or 0
		if day >= 1 and day <= 25 then
			local cl = type(mgr) == "table" and type(mgr.rewards_claimed) == "table" and mgr.rewards_claimed or {}
			local claimed = table.find(cl, day) ~= nil or cl[day] ~= nil or cl[tostring(day)] ~= nil
			local rw = "Unknown"
			if type(mgr) == "table" and type(mgr.replicated_rewards) == "table" then
				local dr = mgr.replicated_rewards[day] or mgr.replicated_rewards[tostring(day)]
				if type(dr) == "table" and type(dr[1]) == "table" then
					rw = friendlyItemName(tostring(dr[1].kind or "Unknown"))
				end
			end
			if not claimed then
				local cNow = os.clock()
				if not MgState.claimingAdvent and (cNow - (MgState.adventTries[day] or 0)) >= Cfg.ADVENT_CD then
					MgState.claimingAdvent = true
					MgState.adventTries[day] = cNow
					MgState.adventStatus = string.format("🎄 Advent: Day %d | Claiming...", day)
					task.spawn(function()
						pcall(function()
							if not alive() then
								return
							end
							local rem = (Mod.RouterClient and type(Mod.RouterClient.get) == "function" and Mod.RouterClient.get("WinterEventAPI/AdventCalendarTryTakeReward"))
								or (G.API and G.API:FindFirstChild("WinterEventAPI/AdventCalendarTryTakeReward"))
							if rem and rem:IsA("RemoteFunction") then
								rem:InvokeServer(day)
							elseif rem and rem:IsA("RemoteEvent") then
								rem:FireServer(day)
							end
						end)
						MgState.claimingAdvent = false
					end)
				elseif not MgState.claimingAdvent then
					MgState.adventStatus = string.format("🎄 Advent: Day %d | Unclaimed (%s)", day, rw)
				end
			elseif not MgState.claimingAdvent then
				MgState.adventStatus = string.format("🎄 Advent: Day %d | Claimed (%s)", day, rw)
			end
		else
			MgState.adventStatus = "🎄 Advent: No Active Day"
		end
	end)
	return MgState.adventStatus
end

local function getLureAndRewardsSummary()
	local lureMgr = readClientData("lures_2023_lure_manager")
	local daily = readClientData("dailies_manager")
	local inv = readClientData("inventory")
	if lureMgr == nil and daily == nil and inv == nil then
		return "🪝 Lure: waiting for data...", "🎁 Rewards: waiting for data..."
	end
	local lureParts = {}
	if type(lureMgr) == "table" and type(lureMgr.lures_map) == "table" then
		local now = Workspace:GetServerTimeNow()
		if now <= 0 then
			now = os.time()
		end
		for _, entry in pairs(lureMgr.lures_map) do
			if type(entry) == "table" then
				local kindName = friendlyItemName(tostring(entry.lure_kind or "Box Lure"))
				local bait = tostring(entry.bait_kind or "")
				local baitName = bait ~= "" and friendlyItemName(bait) or ""
				local finishTs = normalizeSeconds(entry.finish_timestamp or entry.lure_finish_timestamp or entry.end_timestamp)
				local startTs = normalizeSeconds(entry.lure_start_timestamp or entry.start_timestamp)
				local durSec = tonumber(entry.duration or entry.lure_duration)
				if durSec and durSec > 1e8 then
					durSec = durSec / 1000
				end
				if not durSec and startTs then
					durSec = Cfg.BAIT_DUR
				end
				local targetFinish = finishTs or (startTs and durSec and (startTs + durSec) or nil)
				if entry.finished == true or (targetFinish and now >= targetFinish) then
					lureParts[#lureParts + 1] = kindName .. " (Ready)"
				elseif targetFinish and targetFinish > now then
					local leftStr = formatRemainingHMS(targetFinish - now)
					lureParts[#lureParts + 1] = baitName ~= ""
						and string.format("%s [%s · %s]", kindName, baitName, leftStr)
						or string.format("%s [%s]", kindName, leftStr)
				else
					lureParts[#lureParts + 1] = kindName .. " (Empty)"
				end
			end
		end
	end
	table.sort(lureParts)
	local lureText = "🪝 Lure: " .. (#lureParts > 0 and table.concat(lureParts, " · ") or "None active") .. (C.AutoLure and "" or " [OFF]")

	local vanilla = type(daily) == "table" and type(daily.serialized_tabs) == "table" and daily.serialized_tabs.vanilla
	local questDone, questTotal = 0, 0
	if type(vanilla) == "table" and type(vanilla.active_dailies) == "table" then
		for _, item in pairs(vanilla.active_dailies) do
			local st = type(item) == "table" and item.state
			if type(st) == "table" then
				local stepsDone = tonumber(st.steps_completed) or 0
				local stepsNeed = tonumber(st.steps_to_complete) or 0
				questTotal = questTotal + 1
				if stepsNeed > 0 and stepsDone >= stepsNeed then
					questDone = questDone + 1
				end
			end
		end
	end
	local giftCount = 0
	for _ in pairs((type(inv) == "table" and inv.gifts) or {}) do
		giftCount = giftCount + 1
	end
	return lureText, string.format("🎁 Rewards: %d/%d quests · %d gifts%s", questDone, questTotal, giftCount, C.AutoDailies and "" or " [Dailies OFF]")
end

local function bucks()
	return tonumber(readClientData("money")) or 0
end

local function gingerbread()
	return tonumber(readClientData("gingerbread_2026")) or 0
end

local function agePotionsCount()
	local inv, n = readClientData("inventory"), 0
	for _, it in pairs((type(inv) == "table" and inv.food) or {}) do
		if type(it) == "table" and it.id == "pet_age_potion" then
			n = n + 1
		end
	end
	return n
end

local function getMinigameTimersText()
	local pRem = getRemForCycle("prophunt_2026_cycle_timestamp")
	local wRem = getRemForCycle("wildlife_tour_cycle_timestamp")
	local fRem = getRemForCycle("furniture_frenzy_cycle_timestamp")
	local closestId = getClosestMinigame()
	local closestLabel = "Closest: None"
	if closestId == Cfg.MINIGAME_ID then
		closestLabel = "Closest: Prop Hunt"
	elseif closestId == Cfg.WILDLIFE_ID then
		closestLabel = "Closest: Wildlife Tour"
	elseif closestId == Cfg.FURNITURE_ID then
		closestLabel = "Closest: Furniture Frenzy"
	end
	local holdTag = isHoldingIntermission() and " · HOLD" or ""
	return string.format("🎮 Prop Hunt: %s · Wildlife Tour: %s · Furniture Frenzy: %s · %s [%s%s]",
		pRem and fmtMMSS(pRem) or "N/A",
		wRem and fmtMMSS(wRem) or "N/A",
		fRem and fmtMMSS(fRem) or "N/A",
		closestLabel,
		C.AutoMinigames and "AUTO ON" or "OFF",
		holdTag)
end

local Pay = { autoAt = 0, busy = false, last = "—" }
local function findPlayer(name)
	name = tostring(name or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
	if name == "" then
		return nil
	end
	for _, p in ipairs(Players:GetPlayers()) do
		if p.Name:lower() == name then
			return p
		end
	end
	return nil
end

function Pay:tick()
	if not (C.PayAuto and Mod.ClientData) or self.busy or os.clock() - self.autoAt < 60 then
		return
	end
	self.autoAt = os.clock()
	local spare, target = bucks() - (tonumber(C.PayKeep) or 0), findPlayer(C.PayTo)
	if spare < 100 or not target then
		return
	end
	self.busy = true
	pcall(function()
		fireRoute("PayAPI/Collect")
	end)
	self.busy = false
end

local commaState, watchedLabels = { bucks = true, gingerbread = true }, {}
local function detectCommasFromLabel(lbl, fallback)
	if not lbl or not lbl:IsA("TextLabel") then
		return fallback
	end
	local digitsOnly = tostring(lbl.Text or ""):gsub("[^%d,]", "")
	if digitsOnly:find("%d,%d%d%d") then
		return true
	end
	if digitsOnly:match("^%d+$") and #digitsOnly >= 4 then
		return false
	end
	return fallback
end

local function watchCommaIndicator(appName, key)
	local function bind()
		local pg = LP:FindFirstChild("PlayerGui")
		local app = pg and pg:FindFirstChild(appName)
		local ind = app and app:FindFirstChild("CurrencyIndicator")
		local cont = ind and ind:FindFirstChild("Container")
		local amt = cont and cont:FindFirstChild("Amount")
		local lbl = (amt and amt:IsA("TextLabel")) and amt or nil
		commaState[key] = detectCommasFromLabel(lbl, commaState[key])
		if lbl and not watchedLabels[lbl] then
			watchedLabels[lbl] = true
			track(lbl:GetPropertyChangedSignal("Text"):Connect(function()
				commaState[key] = detectCommasFromLabel(lbl, commaState[key])
			end))
		end
	end
	bind()
	task.spawn(function()
		while alive() do
			bind()
			task.wait(5)
		end
	end)
end
watchCommaIndicator("BucksIndicatorApp", "bucks")
watchCommaIndicator("AltCurrencyIndicatorApp", "gingerbread")

local function formatByLayout(n, useCommas)
	local val = math.floor(tonumber(n) or 0)
	if not useCommas then
		return tostring(val)
	end
	return (tostring(val):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""):gsub("^%-,", "-"))
end

local function tally(t, now)
	if not t.start then
		t.start = now
		t.last = now
		t.gain = 0
		t.lost = 0
		return t
	end
	local delta = now - t.last
	if delta > 0 then
		t.gain = t.gain + delta
	elseif delta < 0 then
		t.lost = t.lost - delta
	end
	t.last = now
	return t
end

local function formatClock(sec)
	local total = math.max(0, sec)
	return string.format(
		"%d:%02d:%02d:%02d",
		math.floor(total / 3600),
		math.floor((total % 3600) / 60),
		math.floor(total % 60),
		math.floor((total - math.floor(total)) * 100)
	)
end

local function addActionButton(parent, btnText, onClick)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(1, 0, 0, 34)
	b.BackgroundColor3 = Color3.fromRGB(42, 62, 102)
	b.BorderSizePixel = 0
	b.Font = Enum.Font.BuilderSansBold
	b.TextSize = 13
	b.TextColor3 = Color3.fromRGB(255, 255, 255)
	b.Text = btnText
	b.ZIndex = 1000018
	b.Parent = parent
	addCorner(b, 8)
	addStroke(b, Color3.fromRGB(110, 134, 196), 1)
	track(b.Activated:Connect(function()
		pcall(onClick)
	end))
	return b
end

local function addSwitchToggle(parent, labelText, initialState, onToggle)
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, 0, 0, 38)
	row.BackgroundTransparency = 1
	row.BorderSizePixel = 0
	row.ZIndex = 1000016
	row.Parent = parent

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, -112, 1, 0)
	lbl.Position = UDim2.fromOffset(4, 0)
	lbl.BackgroundTransparency = 1
	lbl.Text = labelText
	lbl.TextColor3 = Color3.fromRGB(245, 248, 255)
	lbl.Font = Enum.Font.BuilderSansMedium
	lbl.TextSize = 14
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.ZIndex = 1000017
	lbl.Parent = row

	local hitZone = Instance.new("TextButton")
	hitZone.Size = UDim2.fromOffset(104, 32)
	hitZone.Position = UDim2.new(1, -2, 0.5, 0)
	hitZone.AnchorPoint = Vector2.new(1, 0.5)
	hitZone.BackgroundTransparency = 1
	hitZone.Text = ""
	hitZone.ZIndex = 1000019
	hitZone.Parent = row

	local trackFrame = addCorner(Instance.new("Frame"), 13)
	trackFrame.Size = UDim2.fromOffset(52, 26)
	trackFrame.Position = UDim2.new(1, -38, 0.5, 0)
	trackFrame.AnchorPoint = Vector2.new(1, 0.5)
	trackFrame.BorderSizePixel = 0
	trackFrame.ZIndex = 1000017
	trackFrame.Parent = row

	local knob = addCorner(Instance.new("Frame"), 10)
	knob.Size = UDim2.fromOffset(20, 20)
	knob.AnchorPoint = Vector2.new(0, 0.5)
	knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	knob.BorderSizePixel = 0
	knob.ZIndex = 1000018
	knob.Parent = trackFrame

	local stateLbl = Instance.new("TextLabel")
	stateLbl.Size = UDim2.fromOffset(34, 26)
	stateLbl.Position = UDim2.new(1, 0, 0.5, 0)
	stateLbl.AnchorPoint = Vector2.new(1, 0.5)
	stateLbl.BackgroundTransparency = 1
	stateLbl.Font = Enum.Font.BuilderSansBold
	stateLbl.TextSize = 11
	stateLbl.TextXAlignment = Enum.TextXAlignment.Right
	stateLbl.ZIndex = 1000018
	stateLbl.Parent = row

	local state = initialState == true
	local tweenInfo = TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local function applyVisual(animate)
		local targetPos = state and UDim2.new(1, -23, 0.5, 0) or UDim2.new(0, 3, 0.5, 0)
		local targetCol = state and Color3.fromRGB(63, 151, 104) or Color3.fromRGB(54, 66, 92)
		stateLbl.Text = state and "ON" or "OFF"
		stateLbl.TextColor3 = state and Color3.fromRGB(122, 224, 162) or Color3.fromRGB(165, 178, 200)
		if animate then
			TweenService:Create(knob, tweenInfo, { Position = targetPos }):Play()
			TweenService:Create(trackFrame, tweenInfo, { BackgroundColor3 = targetCol }):Play()
		else
			knob.Position = targetPos
			trackFrame.BackgroundColor3 = targetCol
		end
	end
	applyVisual(false)
	track(hitZone.Activated:Connect(function()
		state = not state
		applyVisual(true)
		pcall(onToggle, state)
	end))
end

local function addSlider(parent, labelPrefix, minVal, maxVal, stepVal, initialVal, fmtStr, onSlide)
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, 0, 0, 52)
	row.BackgroundTransparency = 1
	row.BorderSizePixel = 0
	row.ZIndex = 1000016
	row.Parent = parent

	local topLbl = Instance.new("TextLabel")
	topLbl.Size = UDim2.new(1, -8, 0, 20)
	topLbl.Position = UDim2.fromOffset(4, 0)
	topLbl.BackgroundTransparency = 1
	topLbl.TextColor3 = Color3.fromRGB(245, 248, 255)
	topLbl.Font = Enum.Font.BuilderSansMedium
	topLbl.TextSize = 13
	topLbl.TextXAlignment = Enum.TextXAlignment.Left
	topLbl.ZIndex = 1000017
	topLbl.Parent = row

	local barBg = addCorner(Instance.new("Frame"), 5)
	barBg.Size = UDim2.new(1, -8, 0, 12)
	barBg.Position = UDim2.new(0, 4, 0, 28)
	barBg.BackgroundColor3 = Color3.fromRGB(45, 58, 86)
	barBg.BorderSizePixel = 0
	barBg.ZIndex = 1000017
	barBg.Parent = row

	local fill = addCorner(Instance.new("Frame"), 5)
	fill.Size = UDim2.fromScale(0, 1)
	fill.BackgroundColor3 = Color3.fromRGB(142, 158, 255)
	fill.BorderSizePixel = 0
	fill.ZIndex = 1000018
	fill.Parent = barBg

	local knob = addCorner(Instance.new("Frame"), 8)
	knob.Size = UDim2.fromOffset(16, 16)
	knob.AnchorPoint = Vector2.new(0.5, 0.5)
	knob.Position = UDim2.new(0, 0, 0.5, 0)
	knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	knob.BorderSizePixel = 0
	knob.ZIndex = 1000019
	knob.Parent = barBg

	local dragBtn = Instance.new("TextButton")
	dragBtn.Size = UDim2.new(1, 0, 0, 28)
	dragBtn.Position = UDim2.new(0, 0, 0, 20)
	dragBtn.BackgroundTransparency = 1
	dragBtn.Text = ""
	dragBtn.ZIndex = 1000020
	dragBtn.Parent = row

	local step = stepVal or 1
	local val = math.clamp(tonumber(initialVal) or minVal, minVal, maxVal)
	local dragging = false
	local activeSliderInput = nil

	local function setVal(v)
		local raw = math.clamp(tonumber(v) or minVal, minVal, maxVal)
		val = math.clamp(math.floor(raw / step + 0.5) * step, minVal, maxVal)
		local alpha = (maxVal > minVal) and ((val - minVal) / (maxVal - minVal)) or 0
		topLbl.Text = string.format(fmtStr or "%s: %.2f", labelPrefix, val)
		fill.Size = UDim2.fromScale(alpha, 1)
		knob.Position = UDim2.new(alpha, 0, 0.5, 0)
		pcall(onSlide, val)
	end

	local function updateFromX(xPos)
		local absX, absW = barBg.AbsolutePosition.X, barBg.AbsoluteSize.X
		if absW > 0 then
			local alpha = math.clamp((xPos - absX) / absW, 0, 1)
			setVal(minVal + alpha * (maxVal - minVal))
		end
	end

	setVal(val)
	track(dragBtn.InputBegan:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			activeSliderInput = inp
			updateFromX(inp.Position.X)
		end
	end))
	track(UIS.InputChanged:Connect(function(inp)
		if dragging and inp == activeSliderInput and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
			updateFromX(inp.Position.X)
		end
	end))
	track(UIS.InputEnded:Connect(function(inp)
		if inp == activeSliderInput then
			dragging = false
			activeSliderInput = nil
		end
	end))
end

addSwitchToggle(rightPanel, "Auto Pet & Baby Farm", C.PetAndBabyFarm == true, function(v)
	C.PetAndBabyFarm = v
	C.PetFarm = v
	C.BabyFarm = v
	if v then
		FarmModule.lastTeamTry = 0
		table.clear(FarmModule.failedTaskCooldowns)
		FarmModule:bindAilmentSignals()
		task.defer(function()
			if FarmModule:canRun() then
				FarmModule:step()
			end
		end)
	else
		close_focus_pet_app()
		close_dialog_app()
		FarmModule:unseatBaby()
		FarmModule.farmTaskLock = false
		FarmModule.farmSubjectKey = nil
		FarmModule.farmNeedName = nil
	end
end)

addSwitchToggle(rightPanel, "Auto Minigames", C.AutoMinigames ~= false, function(v)
	C.AutoMinigames = v
	if v then
		table.clear(MgState.triggeredWindows)
		if not isAnyMinigameInteriorActive() then
			task.spawn(function()
				tpToClosestMinigameOnce(false)
			end)
		end
	else
		interiorResumeToken = interiorResumeToken + 1
		releaseCircleLock()
		pcall(WildlifeTourScript.stop)
		MgState.wasInGame = false
		MgState.awaitingInteriorAfterMinigame = false
		MgState.completedMinigameNeedsInterior = false
		MgState.awaitingInteriorSince = 0
		if MgState.activeCandyTween then
			pcall(function()
				MgState.activeCandyTween:Cancel()
			end)
			MgState.activeCandyTween = nil
		end
		local hrp = LP and LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
		if hrp and hrp:IsA("BasePart") then
			hrp.Anchored = false
		end
		clearJoinHold()
	end
end)

addSwitchToggle(rightPanel, "Auto Lure", C.AutoLure ~= false, function(v)
	C.AutoLure = v
	if v then
		task.spawn(claimAndBaitLures)
	end
end)

addSwitchToggle(rightPanel, "Auto Dailies", C.AutoDailies ~= false, function(v)
	C.AutoDailies = v
	if v then
		task.spawn(runAutoDailies)
	end
end)

addSwitchToggle(rightPanel, "Hide Other Players", C.HidePlayers ~= false, function(v)
	C.HidePlayers = v
	local hub = _G.__PawifyPetFarm
	if hub and hub.Crowd and hub.Crowd.tick then
		pcall(hub.Crowd.tick, hub.Crowd)
	end
end)

addSwitchToggle(rightPanel, "Anti-AFK", C.AntiAFK ~= false, function(v)
	C.AntiAFK = v
	local hub = _G.__PawifyPetFarm
	if hub and hub.Floor and hub.Floor.antiAfk then
		pcall(hub.Floor.antiAfk, hub.Floor, v)
	end
end)

addSwitchToggle(rightPanel, "Auto Kiosk", C.AutoKiosk == true, function(v)
	C.AutoKiosk = v
	if v then
		task.spawn(runKiosk)
	end
end)

addSwitchToggle(rightPanel, "Auto Pay Bucks", C.PayAuto == true, function(v)
	C.PayAuto = v
end)

addSwitchToggle(rightPanel, "Auto Buy & Open Stickers", C.AutoBuyOpenStickerPacks == true, function(v)
	C.AutoBuyOpenStickerPacks = v
	if v then
		task.spawn(runAutoBuyOpenStickerPacks)
	end
end)

addSwitchToggle(rightPanel, "Auto Refresh Shop", C.AutoShopRefresh == true, function(v)
	C.AutoShopRefresh = v
	local hub = _G.__PawifyPetFarm
	if v and hub and hub.Shop and hub.Shop.refresh then
		pcall(hub.Shop.refresh, hub.Shop)
	end
end)

addSwitchToggle(rightPanel, "Auto Buy Selected", C.AutoBuySelected == true, function(v)
	C.AutoBuySelected = v
end)

addActionButton(rightPanel, "Claim Gingerbread Pile", claimGingerbreadPile)

addSlider(rightPanel, "Tween Speed", 16, 180, 2, C.TweenSpeed, "%s: %d", function(v)
	C.TweenSpeed = v
	Cfg.TWEEN_SPEED = v
end)

addSlider(rightPanel, "BG Transparency", 0, 1, 0.01, C.BgTransparency, "%s: %.2f", function(v)
	C.BgTransparency = v
	backdrop.BackgroundTransparency = v
end)

task.spawn(function()
	while alive() and gui.Parent do
		pcall(close_minigame_rewards)
		pcall(close_wildlife_album)
		if isBlockedByMinigameGate() then
			pcall(close_focus_pet_app)
			pcall(close_dialog_app)
		end
		task.wait(1.5)
	end
end)

task.spawn(function()
	while alive() and gui.Parent do
		if C.AutoLure and not isBlockedByMinigameGate() then
			pcall(claimAndBaitLures)
		end
		task.wait(Cfg.LURE_INT)
	end
end)

task.spawn(function()
	while alive() and gui.Parent do
		if C.AutoDailies and not isBlockedByMinigameGate() then
			pcall(runAutoDailies)
		end
		task.wait(Cfg.DAILIES_LOOP_INT)
	end
end)

task.spawn(function()
	while alive() and gui.Parent do
		if C.AutoBuyOpenStickerPacks and not isBlockedByMinigameGate() then
			pcall(runAutoBuyOpenStickerPacks)
			task.wait(0.5)
		else
			task.wait(1.0)
		end
	end
end)

task.spawn(function()
	while alive() and gui.Parent do
		if #FarmModule.ailmentSignalConns == 0 then
			FarmModule:bindAilmentSignals()
		end
		local ok, err = pcall(function()
			FarmModule:step()
		end)
		if not ok then
			close_focus_pet_app()
			close_dialog_app()
			FarmModule:unseatBaby()
			FarmModule.farmTaskLock = false
			FarmModule.farmSubjectKey = nil
			FarmModule.farmNeedName = nil
			log("FarmModule error: " .. tostring(err))
		end
		task.wait(0.4)
	end
end)

task.spawn(function()
	while alive() and gui.Parent do
		if C.AutoKiosk and not isBlockedByMinigameGate() then
			pcall(runKiosk)
			task.wait(Cfg.KIOSK_INT)
		else
			task.wait(1.0)
		end
	end
end)

task.spawn(function()
	while alive() and gui.Parent do
		initAutoPayout()
		pcall(function()
			local pData = readClientData("playtime_payouts_manager")
			if pData then
				claimPayout(pData)
			end
		end)
		pcall(updateAdventStatusAndClaim)
		pcall(syncWildlifeRideCount)

		if C.AutoMinigames then
			pcall(function()
				bindMinigameInteriorsWatcher(false)
				local now, cNow = getLiveNow(), os.clock()
				local pTs = select(1, getCycle("prophunt_2026_cycle_timestamp"))
				local wTs = select(1, getCycle("wildlife_tour_cycle_timestamp"))
				local fTs = select(1, getCycle("furniture_frenzy_cycle_timestamp"))
				local guard = (Cfg.TRIGGER_SEC or 50) + (Cfg.PRE_JOIN_BUFFER_SEC or 10)
				local pRem = pTs and math.max(0, math.floor(pTs - now)) or nil
				local wRem = wTs and math.max(0, math.floor(wTs - now)) or nil
				local fRem = fTs and math.max(0, math.floor(fTs - now)) or nil

				local mode = getActiveInteriorGameMode()
				local inActiveGameplay = mode ~= nil
				local withinJoinWindow = (pRem ~= nil and pRem <= guard)
					or (wRem ~= nil and wRem <= guard)
					or (fRem ~= nil and fRem <= guard)
				MgState.withinJoinWindow = withinJoinWindow

				if inActiveGameplay then
					interiorResumeToken = interiorResumeToken + 1
					releaseCircleLock()
					MgState.wasInGame = true
					MgState.inIntermission = true
					MgState.completedMinigameNeedsInterior = true
					MgState.awaitingInteriorAfterMinigame = true
					if MgState.awaitingInteriorSince == 0 then
						MgState.awaitingInteriorSince = cNow
					end
					cancelActiveFarmMovement()
					if mode == "prophunt" then
						pcall(runPropHuntCandyStep)
					elseif mode == "furniture_frenzy" then
						setStatus("Furniture Frenzy: " .. tostring(FurnitureFrenzyScript.state))
					else
						setStatus("Wildlife Tour: in-game")
					end
				else
					if withinJoinWindow then
						cancelActiveFarmMovement()
					end
					if MgState.waitingStart then
						local timedOut = (MgState.queuedTs and now > MgState.queuedTs + Cfg.LOAD_BUF)
							or (MgState.waitingClock > 0 and (cNow - MgState.waitingClock) > Cfg.LOAD_BUF)
						if timedOut and not withinJoinWindow then
							clearJoinHold()
						end
					end
					if MgState.awaitingInteriorAfterMinigame and not MgState.isJoining then
						local present = hasWatchedInteriorPresent()
						if present and not withinJoinWindow then
							resumeFarmAfterInteriorReAdd(present)
						elseif MgState.awaitingInteriorSince > 0 and (cNow - MgState.awaitingInteriorSince) >= Cfg.POST_MG_INTERIOR_WAIT_SEC then
							resumeFarmAfterInteriorReAdd("Timeout")
						end
					end
				end

				if withinJoinWindow and not MgState.isJoining and not inActiveGameplay then
					tpToClosestMinigameOnce(true)
				end
			end)
		else
			interiorResumeToken = interiorResumeToken + 1
			releaseCircleLock()
			pcall(WildlifeTourScript.stop)
			MgState.wasInGame = false
			MgState.awaitingInteriorAfterMinigame = false
			MgState.completedMinigameNeedsInterior = false
			MgState.awaitingInteriorSince = 0
			clearJoinHold()
		end

		local hub = _G.__PawifyPetFarm
		if not isBlockedByMinigameGate() then
			if C.AutoShopRefresh and hub and hub.Shop and hub.Shop.refresh then
				pcall(hub.Shop.refresh, hub.Shop)
			end
			if C.AutoBuySelected and hub and hub.Shop and hub.Shop.buySelected then
				pcall(hub.Shop.buySelected, hub.Shop)
			end
			pcall(function()
				Pay:tick()
			end)
		end
		task.wait(1)
	end
end)

local function setMinimized(minimized)
	if not alive() then
		return
	end
	pcall(function()
		backdrop.Visible = not minimized
		openCenterBtn.Visible = minimized
	end)
end

track(minimizeBtn.Activated:Connect(function()
	setMinimized(true)
end))
setMinimized(false)

task.spawn(function()
	while alive() and gui.Parent do
		local up = math.max(0, os.clock() - S.start)
		local money = tally(S.moneyTally, bucks())
		local pots = tally(S.potTally, agePotionsCount())
		local gb = tally(S.gingerbreadTally, gingerbread())
		local bonusPending = getBonusGingerbreadPending()
		local lureText, rewardsText = getLureAndRewardsSummary()
		local adventText = updateAdventStatusAndClaim()
		local mgTimersText = getMinigameTimersText()
		local ridesCount = syncWildlifeRideCount()
		local currentTaskText = (S.status and S.status ~= "") and tostring(S.status) or "Idle"
		local row1Text = ("🧪 %s (+%s)   💵 %s (+%s)   🍪 %s (+%s)"):format(
			tostring(pots.last),
			tostring(pots.gain),
			formatByLayout(money.last, commaState.bucks),
			formatByLayout(money.gain, commaState.bucks),
			formatByLayout(gb.last, commaState.gingerbread),
			formatByLayout(gb.gain, commaState.gingerbread)
		)

		ui(function()
			if not alive() or not gui.Parent then
				return
			end
			titleLbl.Text = LP.Name .. " | EVENTGROUP HUB " .. VERSION
			taskLbl.Text = "📈 " .. currentTaskText
			statsRow1.Text = row1Text
			bonusGbLbl.Text = "🍪 Bonus Gingerbread Pending: " .. formatCommas(bonusPending)
			lureLbl.Text = lureText
			rewardsLbl.Text = rewardsText
			adventLbl.Text = adventText
			minigameTimersLbl.Text = mgTimersText
			ridesLbl.Text = "📸 Rides: " .. tostring(ridesCount)
			timerLbl.Text = "⏱️ " .. formatClock(up)
		end)
		task.wait(0.25)
	end
end)

_G.__PawifyFullRenderScreen = {
	version = VERSION,
	G = G,
	Mod = Mod,
	Pay = Pay,
	FarmModule = FarmModule,
	FurnitureFrenzy = FurnitureFrenzyScript,
	WildlifeTour = WildlifeTourScript,
	CircleLock = CircleLock,
	go_to_housing = go_to_housing,
	claim_gingerbread_pile = claimGingerbreadPile,
	close_minigame_rewards = close_minigame_rewards,
	close_wildlife_album = close_wildlife_album,
	close_focus_pet_app = close_focus_pet_app,
	close_dialog_app = close_dialog_app,
	goto_furniture_frenzy = gotoFurnitureFrenzy,
	run_kiosk = runKiosk,
	run_lure = claimAndBaitLures,
	run_dailies = runAutoDailies,
	run_sticker_packs = runAutoBuyOpenStickerPacks,
	destroy = function()
		SESSION.dead = true
		interiorResumeToken = interiorResumeToken + 1
		releaseCircleLock()
		pcall(function()
			WildlifeTourScript.stop()
		end)
		pcall(function()
			FurnitureFrenzyScript.stop()
		end)
		FarmModule:cleanup()
		cleanupStudioPlatforms()
		for i = 1, #MgState.interiorsConns do
			if MgState.interiorsConns[i] then
				pcall(function()
					MgState.interiorsConns[i]:Disconnect()
				end)
			end
		end
		table.clear(MgState.interiorsConns)
		if MgState.activeCandyTween then
			pcall(function()
				MgState.activeCandyTween:Cancel()
			end)
			MgState.activeCandyTween = nil
		end
		for i = 1, #MgState.candyConns do
			if MgState.candyConns[i] then
				pcall(function()
					MgState.candyConns[i]:Disconnect()
				end)
			end
		end
		table.clear(MgState.candyConns)
		for _, c in ipairs(SESSION.conns) do
			pcall(function()
				c:Disconnect()
			end)
		end
		table.clear(SESSION.conns)
		pcall(function()
			gui:Destroy()
		end)
		if _G.__PawifyFullRenderScreen then
			_G.__PawifyFullRenderScreen = nil
		end
	end,
}
