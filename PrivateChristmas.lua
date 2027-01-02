do
	local old = _G.__PawifyFullRenderScreen
	if type(old) == "table" and type(old.destroy) == "function" then
		pcall(old.destroy)
	end
end

local VERSION = "v2.41 | SHOP + POTION + FUSION + PER-LOOT MODE"

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local CoreGui = game:GetService("CoreGui")
local LogService = game:GetService("LogService")

local LP = Players.LocalPlayer
if not LP then
	repeat
		LP = Players.LocalPlayer
		task.wait(0.05)
	until LP
end

local BATCH_CHUNK_SIZE = 20
local BATCH_DELAY_SEC = 0.15
local BATCH_MAX_RETRIES = 1
local LOG_REFRESH_DEBOUNCE = 0.15
local ROW_REFRESH_DEBOUNCE = 0.12
local ROW_BUILD_CHUNK = 45

local SESSION = { dead = false, conns = {} }
local function alive()
	return not SESSION.dead
end
local function track(c)
	SESSION.conns[#SESSION.conns + 1] = c
	return c
end

local function setIdentitySafe(id)
	local fn = nil
	if type(setthreadidentity) == "function" then
		fn = setthreadidentity
	elseif type(set_thread_identity) == "function" then
		fn = set_thread_identity
	elseif type(setidentity) == "function" then
		fn = setidentity
	end
	if fn then
		pcall(fn, id)
	end
end

local function asGameCall(fn, a1, a2, a3, a4)
	if type(fn) ~= "function" then
		return false, "not a function"
	end
	local done = false
	local okCall = false
	local r1, r2 = nil, nil
	task.spawn(function()
		setIdentitySafe(2)
		local ok, res1, res2 = pcall(fn, a1, a2, a3, a4)
		okCall = ok
		r1 = res1
		r2 = res2
		done = true
	end)
	local t0 = os.clock()
	while not done and (os.clock() - t0) < 2 do
		task.wait()
	end
	if not done then
		return false, "timeout"
	end
	return okCall, r1, r2
end

local function bindClick(btn, fn)
	if not btn then
		return
	end
	pcall(function()
		btn.Active = true
	end)
	local lastFire = 0
	local function fire()
		local now = os.clock()
		if (now - lastFire) < 0.12 then
			return
		end
		lastFire = now
		fn()
	end
	if btn:IsA("GuiButton") then
		track(btn.MouseButton1Click:Connect(fire))
		track(btn.Activated:Connect(fire))
	end
end

local function safeGet(tbl, key)
	if type(tbl) ~= "table" then
		return nil
	end
	local ok, val = pcall(function()
		return rawget(tbl, key)
	end)
	if ok and val ~= nil and typeof(val) ~= "Instance" then
		return val
	end
	ok, val = pcall(function()
		return tbl[key]
	end)
	if not ok or typeof(val) == "Instance" then
		return nil
	end
	return val
end

local function snapshotPairs(tbl, maxItems)
	local out = {}
	if type(tbl) ~= "table" then
		return out
	end
	local limit = maxItems or 4096
	local k = nil
	while #out < limit do
		local stepOk, nk, nv = pcall(next, tbl, k)
		if not stepOk then
			break
		end
		k = nk
		if nk == nil then
			break
		end
		if type(nk) == "string" and typeof(nv) ~= "Instance" then
			out[#out + 1] = { nk, nv }
		end
	end
	return out
end

local function countMap(t)
	local n = 0
	if type(t) ~= "table" then
		return 0
	end
	for _ in pairs(t) do
		n = n + 1
	end
	return n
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
	s.Color = col or Color3.fromRGB(110, 134, 196)
	s.Thickness = th or 1.5
	s.Parent = inst
	return s
end

local function formatCommas(n)
	local num = tonumber(n)
	if not num then
		return tostring(n)
	end
	local sign = num < 0 and "-" or ""
	local absStr = tostring(math.floor(math.abs(num)))
	local formatted = absStr:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
	return sign .. formatted
end

local function formatShort(n)
	local num = tonumber(n) or 0
	if num >= 1000000 then
		return string.format("%.1fM", num / 1000000):gsub("%.0M", "M")
	elseif num >= 1000 then
		return string.format("%.1fk", num / 1000):gsub("%.0k", "k")
	end
	return tostring(math.floor(num))
end

local S = _G.PawifyShopState or {
	status = "Idle",
	statusAt = os.clock(),
	paid = 0,
	log = {},
	start = os.clock(),
	lastResult = nil,
	fusedNeon = 0,
	fusedMega = 0,
	lastNeon = "None",
	lastMega = "None",
}
_G.PawifyShopState = S
S.start = S.start or os.clock()
S.paid = S.paid or 0
S.log = S.log or {}
S.fusedNeon = S.fusedNeon or 0
S.fusedMega = S.fusedMega or 0
S.lastNeon = S.lastNeon or "None"
S.lastMega = S.lastMega or "None"

local LOOT_OPENERS = {
	box = {
		key = "box",
		modeKey = "BoxLootMode",
		label = "Snowy Box",
		short = "Boxes",
		category = "gifts",
		kind = "winter_2026_snowy_box",
		buy_count = 1,
		open_delay = 0.35,
		loop_delay = 0.8,
	},
	sticker = {
		key = "sticker",
		modeKey = "StickerLootMode",
		label = "Sticker Pack",
		short = "Sticker Packs",
		category = "gifts",
		kind = "winter_2026_sticker_pack",
		buy_count = 1,
		open_delay = 0.35,
		loop_delay = 0.8,
	},
	week4 = {
		key = "week4",
		modeKey = "Week4LootMode",
		label = "Week 4 Sticker Pack",
		short = "Week 4 Packs",
		category = "gifts",
		kind = "winter_2026_week_4_sticker_pack",
		buy_count = 1,
		open_delay = 0.35,
		loop_delay = 0.8,
	},
}

local DebugLog = {
	entries = {},
	warnEntries = {},
	errorEntries = {},
	maxEntries = 180,
	filter = "ALL",
	activeTab = "SHOP",
	ignoreGameNavNoise = true,
	uiRefresh = nil,
	warnErrorRefresh = nil,
}

local function isGameNavNoise(s)
	local low = string.lower(tostring(s or ""))
	if low:find("navigationtargetprovider", 1, true) then return true end
	if low:find("utilities.graph", 1, true) then return true end
	if low:find("depth_first_search", 1, true) then return true end
	if low:find("statemanagerclient", 1, true) then return true end
	if low:find("infinite yield possible", 1, true) then return true end
	if low:find("waitforchild", 1, true) then return true end
	if low:find("stack begin", 1, true) then return true end
	if low:find("stack end", 1, true) then return true end
	return false
end

local logDirty = false
local warnErrDirty = false

local function scheduleLogRefresh()
	if logDirty then return end
	logDirty = true
	task.delay(LOG_REFRESH_DEBOUNCE, function()
		logDirty = false
		if alive() and type(DebugLog.uiRefresh) == "function" then pcall(DebugLog.uiRefresh) end
	end)
end

local function scheduleWarnErrRefresh()
	if warnErrDirty then return end
	warnErrDirty = true
	task.delay(LOG_REFRESH_DEBOUNCE, function()
		warnErrDirty = false
		if alive() and type(DebugLog.warnErrorRefresh) == "function" then pcall(DebugLog.warnErrorRefresh) end
	end)
end

local function pushDebugLog(tag, msg)
	local cleanTag = string.upper(tostring(tag or "SCRIPT"))
	if cleanTag == "ERR" then cleanTag = "ERROR" elseif cleanTag == "WARNING" then cleanTag = "WARN" end
	local rawMsg = tostring(msg)
	if DebugLog.ignoreGameNavNoise and isGameNavNoise(rawMsg) then return end
	local line = string.format("%s [%s] %s", os.date("%H:%M:%S"), cleanTag, rawMsg)
	local rec = { tag = cleanTag, text = line }

	table.insert(DebugLog.entries, 1, rec)
	while #DebugLog.entries > DebugLog.maxEntries do table.remove(DebugLog.entries) end

	if cleanTag == "WARN" then
		table.insert(DebugLog.warnEntries, 1, rec)
		while #DebugLog.warnEntries > DebugLog.maxEntries do table.remove(DebugLog.warnEntries) end
		scheduleWarnErrRefresh()
	elseif cleanTag == "ERROR" then
		table.insert(DebugLog.errorEntries, 1, rec)
		while #DebugLog.errorEntries > DebugLog.maxEntries do table.remove(DebugLog.errorEntries) end
		scheduleWarnErrRefresh()
	end

	scheduleLogRefresh()
end

local function log(msg)
	table.insert(S.log, 1, os.date("%H:%M:%S ") .. tostring(msg))
	if #S.log > 120 then table.remove(S.log) end
	pushDebugLog("SCRIPT", msg)
end

local function setStatus(msg)
	if msg ~= S.status then S.statusAt = os.clock() end
	S.status = msg
end

track(LogService.MessageOut:Connect(function(message, msgType)
	if not alive() then return end
	local s = tostring(message or "")
	if isGameNavNoise(s) then return end
	if msgType == Enum.MessageType.MessageError then
		pushDebugLog("ERROR", s)
		return
	elseif msgType == Enum.MessageType.MessageWarning then
		pushDebugLog("WARN", s)
		return
	end
	local low = string.lower(s)
	if low:find("pawify", 1, true) or low:find("shop", 1, true) then
		pushDebugLog("SCRIPT", s)
	end
end))

local function normalizeLootMode(val)
	return (val == "BUY_AND_OPEN") and "BUY_AND_OPEN" or "OPEN_ONLY"
end

local C = (_G.__PawifyShopConfig and _G.__PawifyShopConfig.C) or {
	CurrencyScope = "ACTIVE",
	CurrencyOverride = "",
	ShowZeroCost = false,
	IgnoreCostFilter = false,
	BgTransparency = 0.05,
	AutoPotion = false,
	PotionScope = "EQUIPPED",
	AutoNeon = false,
	AutoMega = false,
	BoxLootMode = "OPEN_ONLY",
	StickerLootMode = "OPEN_ONLY",
	Week4LootMode = "OPEN_ONLY",
	AutoBox = false,
	AutoSticker = false,
	AutoWeek4 = false,
}
_G.__PawifyShopConfig = { C = C }
C.CurrencyScope = C.CurrencyScope or "ACTIVE"
C.CurrencyOverride = tostring(C.CurrencyOverride or "")
C.ShowZeroCost = C.ShowZeroCost == true
C.IgnoreCostFilter = C.IgnoreCostFilter == true
C.BgTransparency = math.clamp(tonumber(C.BgTransparency) or 0.05, 0, 1)
C.AutoPotion = C.AutoPotion == true
C.PotionScope = (C.PotionScope == "SPECIES") and "SPECIES" or "EQUIPPED"
C.AutoNeon = C.AutoNeon == true
C.AutoMega = C.AutoMega == true
C.BoxLootMode = normalizeLootMode(C.BoxLootMode)
C.StickerLootMode = normalizeLootMode(C.StickerLootMode)
C.Week4LootMode = normalizeLootMode(C.Week4LootMode)
C.AutoBox = C.AutoBox == true
C.AutoSticker = C.AutoSticker == true
C.AutoWeek4 = C.AutoWeek4 == true

local backdrop = Instance.new("Frame")
backdrop.Name = "FullScreenBackdrop"
backdrop.Size = UDim2.fromScale(1, 1)
backdrop.BackgroundColor3 = Color3.fromRGB(10, 14, 22)
backdrop.BackgroundTransparency = C.BgTransparency
backdrop.BorderSizePixel = 0
backdrop.Active = false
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
			if activeInput ~= nil then return end
			draggingBtn = true
			wasDragged = false
			activeInput = inp
			dragStart = Vector2.new(inp.Position.X, inp.Position.Y)
			local absPos = openCenterBtn.AbsolutePosition
			originPos = Vector2.new(absPos.X, absPos.Y)
		end
	end))

	track(UIS.InputChanged:Connect(function(inp)
		if not draggingBtn or inp ~= activeInput then return end
		local delta = Vector2.new(inp.Position.X, inp.Position.Y) - dragStart
		if delta.Magnitude > 8 then wasDragged = true end
		if wasDragged then
			local nextPos = clampBtnPosition(originPos.X + delta.X, originPos.Y + delta.Y)
			openCenterBtn.Position = nextPos
			C.OpenBtnPos = nextPos
		end
	end))

	local function finishDrag(inp)
		if not draggingBtn or (inp ~= nil and inp ~= activeInput) then return end
		local didDrag = wasDragged
		draggingBtn = false
		activeInput = nil
		if not didDrag and openCenterBtn.Visible then
			openCenterBtn.Visible = false
			backdrop.Visible = true
		end
		task.defer(function() wasDragged = false end)
	end

	track(openCenterBtn.InputEnded:Connect(finishDrag))
	track(UIS.InputEnded:Connect(finishDrag))
end

local minimizeBtn = Instance.new("TextButton")
minimizeBtn.Name = "MinimizeButton"
minimizeBtn.Size = UDim2.fromOffset(124, 34)
minimizeBtn.Position = UDim2.new(1, -16, 0, 10)
minimizeBtn.AnchorPoint = Vector2.new(1, 0)
minimizeBtn.BackgroundColor3 = Color3.fromRGB(58, 66, 84)
minimizeBtn.BackgroundTransparency = 0.05
minimizeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
minimizeBtn.Font = Enum.Font.BuilderSansBold
minimizeBtn.TextSize = 12
minimizeBtn.Text = "Minimize"
minimizeBtn.ZIndex = 1000035
minimizeBtn.Parent = backdrop
addCorner(minimizeBtn, 8)

bindClick(minimizeBtn, function()
	backdrop.Visible = false
	openCenterBtn.Visible = true
end)

local centerStack = Instance.new("Frame")
centerStack.Name = "CenterHud"
centerStack.Size = UDim2.new(0.48, 0, 0, 290)
centerStack.Position = UDim2.new(0.25, 0, 0.5, 0)
centerStack.AnchorPoint = Vector2.new(0.5, 0.5)
centerStack.BackgroundTransparency = 1
centerStack.Active = false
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
topRow.Active = false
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
titleLbl.Text = LP.Name .. " | SHOP HUB " .. VERSION
titleLbl.TextColor3 = Color3.fromRGB(198, 208, 224)
titleLbl.Font = Enum.Font.BuilderSansBold
titleLbl.TextSize = 20
titleLbl.LayoutOrder = 2
titleLbl.ZIndex = 1000007
titleLbl.Parent = topRow

local function mkHudLbl(order, h, sz, col, txt)
	local l = Instance.new("TextLabel")
	l.Size = UDim2.new(1, 0, 0, h)
	l.BackgroundTransparency = 1
	l.Text = txt
	l.TextColor3 = col or Color3.fromRGB(245, 248, 255)
	l.Font = Enum.Font.BuilderSansMedium
	l.TextSize = sz
	l.TextTruncate = Enum.TextTruncate.AtEnd
	l.LayoutOrder = order
	l.ZIndex = 1000006
	l.Parent = centerStack
	return l
end

local statusLbl = mkHudLbl(2, 28, 21, Color3.fromRGB(245, 248, 255), "[STATUS] Idle")
local balanceLbl = mkHudLbl(3, 28, 21, Color3.fromRGB(255, 220, 155), "[BALANCE] N/A")
local lastBuyLbl = mkHudLbl(4, 26, 18, Color3.fromRGB(185, 235, 205), "[LAST] None")
local fuseHudLbl = mkHudLbl(5, 26, 17, Color3.fromRGB(195, 180, 255), "[FUSE] 0N · 0M | Pot: OFF")
local uptimeLbl = mkHudLbl(6, 26, 19, Color3.fromRGB(195, 210, 235), "[UP] 00:00:00")

local rightPanel = Instance.new("Frame")
rightPanel.Name = "RightPanel"
rightPanel.Size = UDim2.fromOffset(480, 520)
rightPanel.Position = UDim2.new(1, -16, 0, 52)
rightPanel.AnchorPoint = Vector2.new(1, 0)
rightPanel.BackgroundColor3 = Color3.fromRGB(16, 22, 34)
rightPanel.BackgroundTransparency = 0.12
rightPanel.BorderSizePixel = 0
rightPanel.Active = false
rightPanel.ZIndex = 1000015
rightPanel.Parent = backdrop
addCorner(rightPanel, 12)
addStroke(rightPanel, Color3.fromRGB(68, 86, 124), 1.2)

local function syncPanelLayout()
	local cam = Workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
	local topPad = 52
	local bottomPad = 14
	local panelH = math.max(240, vp.Y - topPad - bottomPad)
	local panelW = math.clamp(vp.X * 0.48, 360, 520)
	rightPanel.Position = UDim2.new(1, -16, 0, topPad)
	rightPanel.Size = UDim2.fromOffset(panelW, panelH)
end
syncPanelLayout()
if Workspace.CurrentCamera then
	track(Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(syncPanelLayout))
end

local tabBar = Instance.new("Frame")
tabBar.Name = "TabBar"
tabBar.Size = UDim2.new(1, -20, 0, 34)
tabBar.Position = UDim2.fromOffset(10, 10)
tabBar.BackgroundTransparency = 1
tabBar.Active = false
tabBar.ZIndex = 1000018
tabBar.Parent = rightPanel

do
	local tabLayout = Instance.new("UIListLayout")
	tabLayout.FillDirection = Enum.FillDirection.Horizontal
	tabLayout.Padding = UDim.new(0, 6)
	tabLayout.Parent = tabBar
end

local function mkTabBtn(txt, wScale, col)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(wScale, -5, 1, 0)
	b.BackgroundColor3 = Color3.fromRGB(42, 62, 102)
	b.BorderSizePixel = 0
	b.Font = Enum.Font.BuilderSansBold
	b.TextSize = 12
	b.TextColor3 = col or Color3.fromRGB(255, 255, 255)
	b.Text = txt
	b.Active = true
	b.ZIndex = 1000019
	b.Parent = tabBar
	addCorner(b, 7)
	return b
end

local shopTabBtn = mkTabBtn("Shop", 0.26, Color3.fromRGB(255, 255, 255))
local controlsTabBtn = mkTabBtn("Controls", 0.25, Color3.fromRGB(220, 236, 255))
local consoleTabBtn = mkTabBtn("Console", 0.24, Color3.fromRGB(220, 236, 255))
local warnErrTabBtn = mkTabBtn("Warn/Err", 0.25, Color3.fromRGB(255, 204, 120))

local bodyContainer = Instance.new("Frame")
bodyContainer.Name = "BodyContainer"
bodyContainer.Size = UDim2.new(1, -20, 1, -58)
bodyContainer.Position = UDim2.fromOffset(10, 50)
bodyContainer.BackgroundTransparency = 1
bodyContainer.Active = false
bodyContainer.ZIndex = 1000017
bodyContainer.Parent = rightPanel

local shopTab = Instance.new("Frame")
shopTab.Name = "ShopTab"
shopTab.Size = UDim2.fromScale(1, 1)
shopTab.BackgroundTransparency = 1
shopTab.Visible = true
shopTab.Active = false
shopTab.ZIndex = 1000018
shopTab.Parent = bodyContainer

local shopFilterRow = Instance.new("Frame")
shopFilterRow.Size = UDim2.new(1, 0, 0, 32)
shopFilterRow.BackgroundTransparency = 1
shopFilterRow.Active = false
shopFilterRow.ZIndex = 1000019
shopFilterRow.Parent = shopTab

local searchBox = Instance.new("TextBox")
searchBox.Size = UDim2.new(0.46, -4, 1, 0)
searchBox.BackgroundColor3 = Color3.fromRGB(24, 29, 42)
searchBox.PlaceholderText = "Search name or kind..."
searchBox.Text = ""
searchBox.TextColor3 = Color3.fromRGB(255, 255, 255)
searchBox.PlaceholderColor3 = Color3.fromRGB(130, 145, 175)
searchBox.Font = Enum.Font.Gotham
searchBox.TextSize = 12
searchBox.ClearTextOnFocus = false
searchBox.BorderSizePixel = 0
searchBox.ZIndex = 1000020
searchBox.Parent = shopFilterRow
addCorner(searchBox, 6)

local catBtn = Instance.new("TextButton")
catBtn.Size = UDim2.new(0.32, -4, 1, 0)
catBtn.Position = UDim2.new(0.46, 2, 0, 0)
catBtn.BackgroundColor3 = Color3.fromRGB(48, 56, 76)
catBtn.Text = "ALL"
catBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
catBtn.Font = Enum.Font.GothamBold
catBtn.TextSize = 11
catBtn.BorderSizePixel = 0
catBtn.ZIndex = 1000020
catBtn.Parent = shopFilterRow
addCorner(catBtn, 6)

local scopeBtn = Instance.new("TextButton")
scopeBtn.Size = UDim2.new(0.22, -2, 1, 0)
scopeBtn.Position = UDim2.new(0.78, 2, 0, 0)
scopeBtn.BackgroundColor3 = Color3.fromRGB(36, 74, 112)
scopeBtn.Text = C.CurrencyScope
scopeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
scopeBtn.Font = Enum.Font.GothamBold
scopeBtn.TextSize = 11
scopeBtn.BorderSizePixel = 0
scopeBtn.ZIndex = 1000020
scopeBtn.Parent = shopFilterRow
addCorner(scopeBtn, 6)

local shopScroll = Instance.new("ScrollingFrame")
shopScroll.Size = UDim2.new(1, 0, 1, -40)
shopScroll.Position = UDim2.fromOffset(0, 40)
shopScroll.BackgroundTransparency = 1
shopScroll.BorderSizePixel = 0
shopScroll.ScrollBarThickness = 5
shopScroll.CanvasSize = UDim2.fromOffset(0, 0)
shopScroll.ZIndex = 1000019
shopScroll.Parent = shopTab

local shopLayout = Instance.new("UIListLayout")
shopLayout.Padding = UDim.new(0, 6)
shopLayout.SortOrder = Enum.SortOrder.LayoutOrder
shopLayout.Parent = shopScroll

local shopPad = Instance.new("UIPadding")
shopPad.PaddingTop = UDim.new(0, 2)
shopPad.PaddingBottom = UDim.new(0, 6)
shopPad.PaddingLeft = UDim.new(0, 2)
shopPad.PaddingRight = UDim.new(0, 4)
shopPad.Parent = shopScroll

local emptyNotice = Instance.new("Frame")
emptyNotice.Name = "EmptyNotice"
emptyNotice.LayoutOrder = 0
emptyNotice.Size = UDim2.new(1, -8, 0, 128)
emptyNotice.BackgroundColor3 = Color3.fromRGB(24, 30, 44)
emptyNotice.BorderSizePixel = 0
emptyNotice.Visible = false
emptyNotice.ZIndex = 1000020
emptyNotice.Parent = shopScroll
addCorner(emptyNotice, 8)
addStroke(emptyNotice, Color3.fromRGB(92, 112, 152), 1)

local emptyText = Instance.new("TextLabel")
emptyText.Size = UDim2.new(1, -16, 0, 72)
emptyText.Position = UDim2.fromOffset(8, 8)
emptyText.BackgroundTransparency = 1
emptyText.TextWrapped = true
emptyText.TextXAlignment = Enum.TextXAlignment.Left
emptyText.TextYAlignment = Enum.TextYAlignment.Top
emptyText.Font = Enum.Font.Code
emptyText.TextSize = 11
emptyText.TextColor3 = Color3.fromRGB(215, 228, 248)
emptyText.Text = "No items loaded."
emptyText.ZIndex = 1000021
emptyText.Parent = emptyNotice

local retryLoadBtn = Instance.new("TextButton")
retryLoadBtn.Size = UDim2.new(0.48, -10, 0, 32)
retryLoadBtn.Position = UDim2.fromOffset(8, 86)
retryLoadBtn.BackgroundColor3 = Color3.fromRGB(54, 98, 162)
retryLoadBtn.Text = "Retry Load"
retryLoadBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
retryLoadBtn.Font = Enum.Font.GothamBold
retryLoadBtn.TextSize = 12
retryLoadBtn.BorderSizePixel = 0
retryLoadBtn.ZIndex = 1000021
retryLoadBtn.Parent = emptyNotice
addCorner(retryLoadBtn, 6)

local openConsoleNoticeBtn = Instance.new("TextButton")
openConsoleNoticeBtn.Size = UDim2.new(0.48, -10, 0, 32)
openConsoleNoticeBtn.Position = UDim2.new(0.5, 2, 0, 86)
openConsoleNoticeBtn.BackgroundColor3 = Color3.fromRGB(42, 62, 102)
openConsoleNoticeBtn.Text = "Open Console"
openConsoleNoticeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
openConsoleNoticeBtn.Font = Enum.Font.GothamBold
openConsoleNoticeBtn.TextSize = 12
openConsoleNoticeBtn.BorderSizePixel = 0
openConsoleNoticeBtn.ZIndex = 1000021
openConsoleNoticeBtn.Parent = emptyNotice
addCorner(openConsoleNoticeBtn, 6)

local controlsTab = Instance.new("ScrollingFrame")
controlsTab.Name = "ControlsTab"
controlsTab.Size = UDim2.fromScale(1, 1)
controlsTab.BackgroundTransparency = 1
controlsTab.BorderSizePixel = 0
controlsTab.ScrollBarThickness = 5
controlsTab.CanvasSize = UDim2.fromOffset(0, 0)
controlsTab.AutomaticCanvasSize = Enum.AutomaticSize.Y
controlsTab.Visible = false
controlsTab.ZIndex = 1000018
controlsTab.Parent = bodyContainer

do
	local cl = Instance.new("UIListLayout")
	cl.Padding = UDim.new(0, 8)
	cl.SortOrder = Enum.SortOrder.LayoutOrder
	cl.Parent = controlsTab
end

local function mkControlBtn(order, label, onClick, col)
	local b = Instance.new("TextButton")
	b.LayoutOrder = order
	b.Size = UDim2.new(1, 0, 0, 36)
	b.BackgroundColor3 = col or Color3.fromRGB(38, 48, 68)
	b.BorderSizePixel = 0
	b.Font = Enum.Font.GothamBold
	b.TextSize = 12
	b.TextColor3 = Color3.fromRGB(255, 255, 255)
	b.Text = label
	b.ZIndex = 1000019
	b.Parent = controlsTab
	addCorner(b, 7)
	bindClick(b, onClick)
	return b
end

local currencyOverrideBox = Instance.new("TextBox")
currencyOverrideBox.LayoutOrder = 1
currencyOverrideBox.Size = UDim2.new(1, 0, 0, 34)
currencyOverrideBox.BackgroundColor3 = Color3.fromRGB(24, 29, 42)
currencyOverrideBox.PlaceholderText = "Currency override (blank = auto from AltCurrencyData)"
currencyOverrideBox.Text = C.CurrencyOverride
currencyOverrideBox.TextColor3 = Color3.fromRGB(255, 255, 255)
currencyOverrideBox.PlaceholderColor3 = Color3.fromRGB(130, 145, 175)
currencyOverrideBox.Font = Enum.Font.Gotham
currencyOverrideBox.TextSize = 12
currencyOverrideBox.ClearTextOnFocus = false
currencyOverrideBox.BorderSizePixel = 0
currencyOverrideBox.ZIndex = 1000019
currencyOverrideBox.Parent = controlsTab
addCorner(currencyOverrideBox, 7)

local consoleFrame = Instance.new("Frame")
consoleFrame.Name = "ConsoleDebugTab"
consoleFrame.Size = UDim2.fromScale(1, 1)
consoleFrame.BackgroundColor3 = Color3.fromRGB(10, 14, 22)
consoleFrame.BackgroundTransparency = 0.15
consoleFrame.BorderSizePixel = 0
consoleFrame.Visible = false
consoleFrame.ZIndex = 1000018
consoleFrame.Parent = bodyContainer
addCorner(consoleFrame, 8)
addStroke(consoleFrame, Color3.fromRGB(68, 86, 124), 1)

local filterRow = Instance.new("Frame")
filterRow.Size = UDim2.new(1, -12, 0, 26)
filterRow.Position = UDim2.fromOffset(6, 6)
filterRow.BackgroundTransparency = 1
filterRow.ZIndex = 1000019
filterRow.Parent = consoleFrame

do
	local filterLayout = Instance.new("UIListLayout")
	filterLayout.FillDirection = Enum.FillDirection.Horizontal
	filterLayout.Padding = UDim.new(0, 4)
	filterLayout.Parent = filterRow
end

local function mkFilterBtn(label, mode)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(0.25, -3, 1, 0)
	b.BackgroundColor3 = Color3.fromRGB(34, 46, 72)
	b.BorderSizePixel = 0
	b.Font = Enum.Font.BuilderSansBold
	b.TextSize = 10
	b.TextColor3 = Color3.fromRGB(235, 242, 255)
	b.Text = label
	b.ZIndex = 1000020
	b.Parent = filterRow
	addCorner(b, 5)
	bindClick(b, function()
		DebugLog.filter = mode
		scheduleLogRefresh()
	end)
	return b
end

mkFilterBtn("ALL", "ALL")
mkFilterBtn("SCRIPT", "SCRIPT")
mkFilterBtn("WARN", "WARN")
mkFilterBtn("ERROR", "ERROR")

local logScroll = Instance.new("ScrollingFrame")
logScroll.Size = UDim2.new(1, -12, 1, -72)
logScroll.Position = UDim2.fromOffset(6, 36)
logScroll.BackgroundColor3 = Color3.fromRGB(7, 10, 16)
logScroll.BackgroundTransparency = 0.2
logScroll.BorderSizePixel = 0
logScroll.CanvasSize = UDim2.fromOffset(0, 0)
logScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
logScroll.ScrollBarThickness = 4
logScroll.ZIndex = 1000019
logScroll.Parent = consoleFrame
addCorner(logScroll, 6)

do
	local cl = Instance.new("UIListLayout")
	cl.SortOrder = Enum.SortOrder.LayoutOrder
	cl.Padding = UDim.new(0, 2)
	cl.Parent = logScroll
end

local clearBtn = Instance.new("TextButton")
clearBtn.Size = UDim2.new(0.5, -9, 0, 26)
clearBtn.Position = UDim2.new(0, 6, 1, -32)
clearBtn.BackgroundColor3 = Color3.fromRGB(78, 38, 48)
clearBtn.BorderSizePixel = 0
clearBtn.Font = Enum.Font.BuilderSansBold
clearBtn.TextSize = 11
clearBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
clearBtn.Text = "Clear"
clearBtn.ZIndex = 1000020
clearBtn.Parent = consoleFrame
addCorner(clearBtn, 6)

local copyBtn = Instance.new("TextButton")
copyBtn.Size = UDim2.new(0.5, -9, 0, 26)
copyBtn.Position = UDim2.new(0.5, 3, 1, -32)
copyBtn.BackgroundColor3 = Color3.fromRGB(42, 62, 102)
copyBtn.BorderSizePixel = 0
copyBtn.Font = Enum.Font.BuilderSansBold
copyBtn.TextSize = 11
copyBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
copyBtn.Text = "Copy Log"
copyBtn.ZIndex = 1000020
copyBtn.Parent = consoleFrame
addCorner(copyBtn, 6)

local warnErrFrame = Instance.new("Frame")
warnErrFrame.Name = "WarnErrorTab"
warnErrFrame.Size = UDim2.fromScale(1, 1)
warnErrFrame.BackgroundColor3 = Color3.fromRGB(10, 14, 22)
warnErrFrame.BackgroundTransparency = 0.15
warnErrFrame.BorderSizePixel = 0
warnErrFrame.Visible = false
warnErrFrame.ZIndex = 1000018
warnErrFrame.Parent = bodyContainer
addCorner(warnErrFrame, 8)
addStroke(warnErrFrame, Color3.fromRGB(155, 76, 76), 1)

local copyWarnBtn = Instance.new("TextButton")
copyWarnBtn.Size = UDim2.new(0.5, -9, 0, 26)
copyWarnBtn.Position = UDim2.fromOffset(6, 6)
copyWarnBtn.BackgroundColor3 = Color3.fromRGB(132, 88, 22)
copyWarnBtn.BorderSizePixel = 0
copyWarnBtn.Font = Enum.Font.BuilderSansBold
copyWarnBtn.TextSize = 11
copyWarnBtn.TextColor3 = Color3.fromRGB(255, 244, 214)
copyWarnBtn.Text = "Copy Warn Log"
copyWarnBtn.ZIndex = 1000020
copyWarnBtn.Parent = warnErrFrame
addCorner(copyWarnBtn, 6)

local copyErrBtn = Instance.new("TextButton")
copyErrBtn.Size = UDim2.new(0.5, -9, 0, 26)
copyErrBtn.Position = UDim2.new(0.5, 3, 0, 6)
copyErrBtn.BackgroundColor3 = Color3.fromRGB(142, 34, 46)
copyErrBtn.BorderSizePixel = 0
copyErrBtn.Font = Enum.Font.BuilderSansBold
copyErrBtn.TextSize = 11
copyErrBtn.TextColor3 = Color3.fromRGB(255, 232, 236)
copyErrBtn.Text = "Copy Error Log"
copyErrBtn.ZIndex = 1000020
copyErrBtn.Parent = warnErrFrame
addCorner(copyErrBtn, 6)

local warnErrScroll = Instance.new("ScrollingFrame")
warnErrScroll.Size = UDim2.new(1, -12, 1, -72)
warnErrScroll.Position = UDim2.fromOffset(6, 38)
warnErrScroll.BackgroundColor3 = Color3.fromRGB(7, 10, 16)
warnErrScroll.BackgroundTransparency = 0.2
warnErrScroll.BorderSizePixel = 0
warnErrScroll.CanvasSize = UDim2.fromOffset(0, 0)
warnErrScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
warnErrScroll.ScrollBarThickness = 4
warnErrScroll.ZIndex = 1000019
warnErrScroll.Parent = warnErrFrame
addCorner(warnErrScroll, 6)

do
	local wl = Instance.new("UIListLayout")
	wl.SortOrder = Enum.SortOrder.LayoutOrder
	wl.Padding = UDim.new(0, 3)
	wl.Parent = warnErrScroll
end

local clearWarnErrBtn = Instance.new("TextButton")
clearWarnErrBtn.Size = UDim2.new(1, -12, 0, 26)
clearWarnErrBtn.Position = UDim2.fromOffset(6, 1, -31)
clearWarnErrBtn.BackgroundColor3 = Color3.fromRGB(58, 42, 54)
clearWarnErrBtn.BorderSizePixel = 0
clearWarnErrBtn.Font = Enum.Font.BuilderSansBold
clearWarnErrBtn.TextSize = 11
clearWarnErrBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
clearWarnErrBtn.Text = "Clear Warn & Error Logs"
clearWarnErrBtn.ZIndex = 1000020
clearWarnErrBtn.Parent = warnErrFrame
addCorner(clearWarnErrBtn, 6)

local function setActiveTab(tabName)
	DebugLog.activeTab = tabName
	shopTab.Visible = (tabName == "SHOP")
	controlsTab.Visible = (tabName == "CONTROLS")
	consoleFrame.Visible = (tabName == "CONSOLE")
	warnErrFrame.Visible = (tabName == "WARNERR")

	shopTabBtn.BackgroundColor3 = (tabName == "SHOP") and Color3.fromRGB(74, 114, 184) or Color3.fromRGB(42, 62, 102)
	controlsTabBtn.BackgroundColor3 = (tabName == "CONTROLS") and Color3.fromRGB(74, 114, 184) or Color3.fromRGB(42, 62, 102)
	consoleTabBtn.BackgroundColor3 = (tabName == "CONSOLE") and Color3.fromRGB(74, 114, 184) or Color3.fromRGB(42, 62, 102)
	warnErrTabBtn.BackgroundColor3 = (tabName == "WARNERR") and Color3.fromRGB(165, 86, 52) or Color3.fromRGB(42, 62, 102)
end

bindClick(shopTabBtn, function() setActiveTab("SHOP") end)
bindClick(controlsTabBtn, function() setActiveTab("CONTROLS") end)
bindClick(consoleTabBtn, function() setActiveTab("CONSOLE") end)
bindClick(warnErrTabBtn, function() setActiveTab("WARNERR") end)
bindClick(openConsoleNoticeBtn, function() setActiveTab("CONSOLE") end)

local function isSafeModuleScript(inst)
	if typeof(inst) ~= "Instance" or not inst:IsA("ModuleScript") then return false end
	local nameLow = string.lower(inst.Name)
	if nameLow == "checkbox" or inst:FindFirstAncestor("SettingsApp") then return false end
	return true
end

local fsysLoadFn = nil
local ContentPackEntryUtil = nil
local InventoryDB = nil
local AltCurrencyData = nil
local ClientData = nil
local RouterClient = nil
local BackpackLockTracker = nil

local function discoverModules()
	if type(fsysLoadFn) ~= "function" then
		pcall(function()
			local inst = RS:FindFirstChild("Fsys")
			if isSafeModuleScript(inst) then
				local ok, t = asGameCall(require, inst)
				if ok and type(t) == "table" and type(t.load) == "function" then fsysLoadFn = t.load end
			end
		end)
	end

	local function loadMod(name)
		if type(fsysLoadFn) ~= "function" then return nil end
		local ok, mod = asGameCall(fsysLoadFn, name)
		return ok and mod or nil
	end

	if not ContentPackEntryUtil then
		pcall(function()
			local mod = RS:FindFirstChild("new")
				and RS.new:FindFirstChild("modules")
				and RS.new.modules:FindFirstChild("ContentPacks")
				and RS.new.modules.ContentPacks:FindFirstChild("ContentPackEntryUtil")
			if isSafeModuleScript(mod) then
				local ok, t = asGameCall(require, mod)
				if ok and type(t) == "table" then ContentPackEntryUtil = t end
			end
		end)
	end

	if not InventoryDB then
		InventoryDB = loadMod("InventoryDB")
		if type(InventoryDB) == "table" and type(safeGet(InventoryDB, "InventoryDB")) == "table" then
			InventoryDB = safeGet(InventoryDB, "InventoryDB")
		end
		if not InventoryDB and ContentPackEntryUtil then
			InventoryDB = safeGet(ContentPackEntryUtil, "InventoryDB")
		end
		if not InventoryDB then
			pcall(function()
				local mod = RS:FindFirstChild("ClientDB")
					and RS.ClientDB:FindFirstChild("Inventory")
					and RS.ClientDB.Inventory:FindFirstChild("InventoryDB")
				if isSafeModuleScript(mod) then
					local ok, t = asGameCall(require, mod)
					if ok and type(t) == "table" then InventoryDB = safeGet(t, "InventoryDB") or t end
				end
			end)
		end
	end

	AltCurrencyData = AltCurrencyData or loadMod("AltCurrencyData")
	ClientData = ClientData or loadMod("ClientData")
	RouterClient = RouterClient or loadMod("RouterClient")
	BackpackLockTracker = BackpackLockTracker or loadMod("BackpackLockTracker")
end

discoverModules()

local function callClientDataGet(key)
	if not ClientData or type(ClientData.get) ~= "function" then return false, nil end
	local ok, val = asGameCall(ClientData.get, key)
	if ok then return true, val end
	return false, nil
end

local function getPlayerDataTable()
	if ClientData and type(ClientData.get_data) == "function" then
		local ok, all = asGameCall(ClientData.get_data)
		if ok and type(all) == "table" then return all[LP.Name] end
	end
	return nil
end

local function getRouterRemote(name)
	if RouterClient and type(RouterClient.get) == "function" then
		local ok, rem = asGameCall(RouterClient.get, name)
		if ok and rem ~= nil then return rem end
	end
	local api = RS:FindFirstChild("API")
	return api and api:FindFirstChild(name) or nil
end

local function invokeRouter(name, a1, a2, a3)
	local rem = getRouterRemote(name)
	if not rem then return false, "missing remote: " .. tostring(name) end
	if type(rem) == "table" then
		if type(rem.InvokeServer) == "function" then return asGameCall(rem.InvokeServer, rem, a1, a2, a3) end
		if type(rem.invoke) == "function" then return asGameCall(rem.invoke, rem, a1, a2, a3) end
	end
	if typeof(rem) == "Instance" and rem:IsA("RemoteFunction") then
		return asGameCall(function() return rem:InvokeServer(a1, a2, a3) end)
	end
	return false, "unsupported remote"
end

local function fireRouter(name, a1, a2)
	local rem = getRouterRemote(name)
	if not rem then return false, "missing remote: " .. tostring(name) end
	if type(rem) == "table" and type(rem.FireServer) == "function" then return asGameCall(rem.FireServer, rem, a1, a2) end
	if typeof(rem) == "Instance" and rem:IsA("RemoteEvent") then
		return asGameCall(function() rem:FireServer(a1, a2) end)
	end
	return false, "unsupported remote"
end

local function extractNumericBalance(val, depth)
	if (depth or 0) > 3 or val == nil or typeof(val) == "Instance" then return nil end
	if type(val) == "number" then return val end
	if type(val) == "table" then
		for _, k in ipairs({ "money", "balance", "amount", "currency", "count", "value" }) do
			local n = extractNumericBalance(safeGet(val, k), (depth or 0) + 1)
			if type(n) == "number" then return n end
		end
	end
	return nil
end

local function getActiveCurrency()
	if C.CurrencyOverride ~= "" then return C.CurrencyOverride end
	local nameVal = safeGet(AltCurrencyData, "name")
		or safeGet(AltCurrencyData, "currency_name")
		or safeGet(AltCurrencyData, "currency")
		or safeGet(AltCurrencyData, "key")
	if type(nameVal) == "string" and nameVal ~= "" then return nameVal end
	return "money"
end

local lastBalanceSource = "N/A"

local function readCurrencyBalance(currencyKey)
	local candidates = {}
	local function addCand(k)
		if type(k) == "string" and k ~= "" then
			for _, existing in ipairs(candidates) do
				if existing == k then return end
			end
			candidates[#candidates + 1] = k
		end
	end
	addCand(C.CurrencyOverride)
	addCand(currencyKey)
	addCand(getActiveCurrency())
	addCand("money")
	addCand("alt_currency_data")

	for _, k in ipairs(candidates) do
		local ok, val = callClientDataGet(k)
		if ok and val ~= nil then
			local num = extractNumericBalance(val, 0)
			if type(num) == "number" then
				lastBalanceSource = k
				return num
			end
		end
	end

	lastBalanceSource = "N/A"
	return nil
end

local ownedCache = {}
local ownedCacheAt = 0

local function extractStackQty(itemData)
	if type(itemData) ~= "table" then return 1 end
	for _, k in ipairs({ "count", "amount", "quantity", "stack" }) do
		local n = tonumber(safeGet(itemData, k))
		if n and n > 0 then return math.floor(n) end
	end
	return 1
end

local function rebuildOwnedCache()
	table.clear(ownedCache)
	ownedCacheAt = os.clock()
	local ok, res = callClientDataGet("inventory")
	if not ok or type(res) ~= "table" then return end
	for _, catPair in ipairs(snapshotPairs(res, 64)) do
		local catKey, bucket = catPair[1], catPair[2]
		if type(bucket) == "table" then
			for _, itemPair in ipairs(snapshotPairs(bucket, 2048)) do
				local itemData = itemPair[2]
				if type(itemData) == "table" then
					local kind = safeGet(itemData, "kind")
					if type(kind) == "string" then
						local key = catKey .. ":" .. kind
						ownedCache[key] = (ownedCache[key] or 0) + extractStackQty(itemData)
					end
				end
			end
		end
	end
end

local function getOwnedCount(category, kind, forceRefresh)
	if forceRefresh or (os.clock() - ownedCacheAt) > 2.0 then rebuildOwnedCache() end
	local key = tostring(category) .. ":" .. tostring(kind)
	if ownedCache[key] ~= nil then return ownedCache[key] end
	local altCat = tostring(category):gsub("_", "")
	return ownedCache[altCat .. ":" .. tostring(kind)] or 0
end

local POTION_XP = {
	common = { 200, 500, 900, 1500, 2500 },
	uncommon = { 300, 800, 1500, 2400, 3600 },
	rare = { 500, 1200, 2100, 3400, 5400 },
	ultra_rare = { 700, 1700, 3400, 6100, 10700 },
	legendary = { 1000, 2700, 5600, 10400, 18300 },
}
local POTION_TASKS = { common = 25, uncommon = 36, rare = 54, ultra_rare = 107, legendary = 183 }

local fusionBusy = false
local potionBusy = false
local openerBusy = false
local fusionCooldown = {}
local lastSpecies = nil

local function isEggName(name)
	return tostring(name or ""):lower():find("egg", 1, true) ~= nil
end

local function getEquippedWrapper()
	local ok, wrappers = callClientDataGet("pet_char_wrappers")
	if ok and type(wrappers) == "table" then return wrappers[1] end
	return nil
end

local function getInventoryBucket(bucketName)
	local ok, inv = callClientDataGet("inventory")
	if ok and type(inv) == "table" and type(inv[bucketName]) == "table" then return inv[bucketName] end
	local d = getPlayerDataTable()
	return d and d.inventory and d.inventory[bucketName] or nil
end

local function getPetsInventory() return getInventoryBucket("pets") end
local function getFoodInventory() return getInventoryBucket("food") end
local function getGiftsInventory() return getInventoryBucket("gifts") end

local function isPetLocked(unique, entry)
	if not entry then return false end
	if entry.locked == true or (entry.properties and entry.properties.locked == true) then return true end
	if BackpackLockTracker and type(BackpackLockTracker.is_locked) == "function" then
		local ok, res = asGameCall(BackpackLockTracker.is_locked, entry)
		if ok and res == true then return true end
	end
	return false
end

local function getPetInfo(unique)
	local pets = getPetsInventory()
	local entry = unique and pets and pets[unique]
	if not entry then return nil end
	local dbPets = InventoryDB and InventoryDB.pets
	local info = dbPets and dbPets[entry.id]
	if not info then return nil end
	local props = entry.properties or {}
	return {
		unique = unique, id = entry.id,
		age = tonumber(props.age or entry.age) or 1,
		name = info.name or entry.id,
		rarity = info.rarity or "common",
		neon = (props.neon or entry.neon) == true,
		mega_neon = (props.mega_neon or entry.mega_neon) == true,
		xp = tonumber(props.xp) or 0,
	}
end

local function getPotionsMap()
	local age, tiny = {}, {}
	local food = getFoodInventory()
	if type(food) ~= "table" then return { age = nil, tiny = nil } end
	for unique, entry in pairs(food) do
		local r = tostring(entry and entry.id or ""):lower()
		if r:find("tiny_pet_age_potion", 1, true) then tiny[unique] = true
		elseif r:find("pet_age_potion", 1, true) then age[unique] = true end
	end
	return { age = countMap(age) > 0 and age or nil, tiny = countMap(tiny) > 0 and tiny or nil }
end

local function calcStage(rarity, xp)
	local t = POTION_XP[rarity]
	if not t then return 1 end
	for i = 1, #t do
		if xp < t[i] then return i end
	end
	return 6
end

local function takeN(src, n)
	local out, k = {}, 0
	for id, v in pairs(src or {}) do
		if k >= n then break end
		out[id] = v
		k = k + 1
	end
	return out
end

local function calcPotionsForPet(xp, rarity, potions)
	local total = POTION_TASKS[rarity] or 25
	local rem = total - math.floor(xp / 100)
	if rem <= 0 then return {}, {}, 1, 1 end
	local ageAvail, tinyAvail = potions.age or {}, potions.tiny or {}
	local ageN, tinyN = countMap(ageAvail), countMap(tinyAvail)
	local useAge = math.min(math.floor(rem / 30), ageN)
	local afterAge = rem - useAge * 30
	local useTiny = 0
	if afterAge > 0 then
		local tinyNeed = math.ceil(afterAge / 3)
		if (tinyNeed <= tinyN and afterAge <= 9) or useAge >= ageN then
			useTiny = math.min(tinyNeed, tinyN)
		elseif useAge < ageN then
			useAge = useAge + 1
		else
			useTiny = tinyN
		end
	end
	local selAge = takeN(ageAvail, useAge)
	local selTiny = takeN(tinyAvail, useTiny)
	return selAge, selTiny, calcStage(rarity, xp + countMap(selAge) * 3000), calcStage(rarity, xp + countMap(selTiny) * 300)
end

local function consumePotions(petUnique, potionSet, expectedStage)
	if countMap(potionSet) == 0 then return end
	local main, others = nil, {}
	for u in pairs(potionSet) do
		if not main then main = u else table.insert(others, u) end
	end
	invokeRouter("PetObjectAPI/CreatePetObject", "__Enum_PetObjectCreatorType_2", {
		additional_consume_uniques = others,
		pet_unique = petUnique,
		unique_id = main,
	})
	task.wait(2.5)
	local deadline = os.clock() + 4
	repeat
		task.wait(0.6)
		local p = getPetInfo(petUnique)
		if p and p.age == expectedStage then break end
	until os.clock() >= deadline
end

local function equipPetUnique(unique)
	if not unique then return false end
	local ok = invokeRouter("ToolAPI/Equip", unique, { use_sound_delay = true, equip_as_last = false })
	if ok then task.wait(0.25) end
	return ok
end

local function runPotionStep()
	if not C.AutoPotion or potionBusy or fusionBusy then return end
	potionBusy = true
	local okRun, errRun = pcall(function()
		discoverModules()
		local potions = getPotionsMap()
		if not potions.age and not potions.tiny then return end
		local wrapper = getEquippedWrapper()
		local eqUnique = wrapper and wrapper.pet_unique
		local eqPet = eqUnique and getPetInfo(eqUnique) or nil
		if eqPet and not isEggName(eqPet.name) and eqPet.id ~= "practice_dog" then lastSpecies = eqPet.id end

		if eqPet and not isEggName(eqPet.name) and eqPet.id ~= "practice_dog" and eqPet.age < 6 then
			local selAge, selTiny, expAge, expTiny = calcPotionsForPet(eqPet.xp, eqPet.rarity, potions)
			if countMap(selAge) > 0 or countMap(selTiny) > 0 then
				log("Potion -> " .. eqPet.name)
				consumePotions(eqPet.unique, selAge, expAge)
				consumePotions(eqPet.unique, selTiny, expTiny)
			end
		end

		if C.PotionScope == "SPECIES" and lastSpecies then
			local pets = getPetsInventory()
			if type(pets) == "table" then
				local candidates = {}
				for u, entry in pairs(pets) do
					if entry and entry.id == lastSpecies and not isPetLocked(u, entry) then
						local p = getPetInfo(u)
						if p and not isEggName(p.name) and p.age < 6 then table.insert(candidates, p) end
					end
				end
				table.sort(candidates, function(a, b)
					if a.unique == eqUnique then return true end
					if b.unique == eqUnique then return false end
					return a.age > b.age
				end)
				for _, p in ipairs(candidates) do
					if not C.AutoPotion or not alive() then break end
					local latest = getPotionsMap()
					if not latest.age and not latest.tiny then break end
					local selAge, selTiny, expAge, expTiny = calcPotionsForPet(p.xp, p.rarity, latest)
					if countMap(selAge) > 0 or countMap(selTiny) > 0 then
						equipPetUnique(p.unique)
						log("Potion -> " .. p.name)
						consumePotions(p.unique, selAge, expAge)
						consumePotions(p.unique, selTiny, expTiny)
					end
				end
				if eqUnique and getPetInfo(eqUnique) then equipPetUnique(eqUnique) end
			end
		end
	end)
	if not okRun then log("Potion error: " .. tostring(errRun)) end
	potionBusy = false
end

local function waitBatchConsumed(batch, timeout)
	local deadline = os.clock() + (timeout or 2.2)
	repeat
		local pets = getPetsInventory()
		if not pets then return false end
		local gone = 0
		for _, u in ipairs(batch) do
			if not pets[u] then gone = gone + 1 end
		end
		if gone >= 3 then return true end
		task.wait(0.2)
	until os.clock() >= deadline
	return false
end

local function runFusionStep(protectedUnique)
	if fusionBusy or not alive() then return end
	if not C.AutoNeon and not C.AutoMega then return end
	fusionBusy = true
	local okRun, errRun = pcall(function()
		discoverModules()
		local pets = getPetsInventory()
		if type(pets) ~= "table" then return end
		local d = getPlayerDataTable()
		local pen = (d and d.idle_progression_manager and d.idle_progression_manager.active_pets) or {}
		local now = os.clock()
		local queue = {}

		local function buildModeQueue(mode, allowProtected)
			local groups = {}
			for uId, entry in pairs(pets) do
				local skipProt = (not allowProtected) and (uId == protectedUnique)
				if entry and not skipProt and entry.id ~= "practice_dog" and not pen[uId] and not isPetLocked(uId, entry) then
					local props = entry.properties or {}
					local age = tonumber(props.age or entry.age) or 1
					local isNeon = (props.neon or entry.neon) == true
					local isMega = (props.mega_neon or entry.mega_neon) == true
					local valid = (mode == "Neon" and age >= 6 and not isNeon and not isMega)
						or (mode == "Mega" and age >= 6 and isNeon and not isMega)
					if valid then
						local key = mode .. ":" .. tostring(entry.id)
						if not fusionCooldown[key] or now >= fusionCooldown[key] then
							local info = InventoryDB and InventoryDB.pets and InventoryDB.pets[entry.id]
							groups[key] = groups[key] or { name = (info and info.name) or entry.id, ids = {} }
							table.insert(groups[key].ids, uId)
						end
					end
				end
			end
			for key, grp in pairs(groups) do
				local ids = grp.ids
				while #ids >= 4 and #queue < 12 do
					table.insert(queue, { key = key, mode = mode, name = grp.name, list = { ids[1], ids[2], ids[3], ids[4] } })
					for _ = 1, 4 do table.remove(ids, 1) end
				end
			end
		end

		if C.AutoNeon then buildModeQueue("Neon", false) end
		if C.AutoMega then buildModeQueue("Mega", false) end
		if #queue == 0 and not C.AutoPotion then
			if C.AutoNeon then buildModeQueue("Neon", true) end
			if C.AutoMega then buildModeQueue("Mega", true) end
		end
		if #queue == 0 then return end

		local prev = getEquippedWrapper()
		local prevUnique = prev and prev.pet_unique or protectedUnique
		if prevUnique then
			fireRouter("ToolAPI/UnequipAll")
			task.wait(0.25)
		end

		for i = 1, #queue do
			if not alive() then break end
			local cur = queue[i]
			setStatus("Fusing " .. cur.mode .. ": " .. cur.name)
			local ok, res = invokeRouter("PetAPI/DoNeonFusion", cur.list)
			local done = (ok and res ~= nil) or waitBatchConsumed(cur.list, 2.2)
			if done then
				if cur.mode == "Mega" then
					S.fusedMega = S.fusedMega + 1
					S.lastMega = cur.name .. " (DONE)"
				else
					S.fusedNeon = S.fusedNeon + 1
					S.lastNeon = cur.name .. " (DONE)"
				end
				log(cur.mode .. " DONE: " .. cur.name)
			else
				fusionCooldown[cur.key] = os.clock() + 180
				log("Fusion cooldown (" .. cur.mode .. "): " .. cur.name)
			end
			task.wait(1.5)
		end

		if prevUnique and getPetInfo(prevUnique) and alive() then equipPetUnique(prevUnique) end
	end)
	if not okRun then log("Fusion error: " .. tostring(errRun)) end
	fusionBusy = false
	setStatus("Idle")
end

local function isHardStopError(msg)
	local low = string.lower(tostring(msg or ""))
	return low:find("not for sale", 1, true) ~= nil
		or low:find("purchase limit", 1, true) ~= nil
		or low:find("too many purchased", 1, true) ~= nil
		or low:find("inactive currency", 1, true) ~= nil
		or low:find("all purchases disabled", 1, true) ~= nil
		or low:find("item purchase disabled", 1, true) ~= nil
end

local function resolveBuyRemote()
	if RouterClient and type(RouterClient.get) == "function" then
		for _, path in ipairs({ "ShopAPI/BuyItem", "ShopAPI:BuyItem", "BuyItem" }) do
			local ok, remote = asGameCall(RouterClient.get, path)
			if ok and remote ~= nil then return remote, nil end
		end
	end
	local api = RS:FindFirstChild("API")
	if api then
		local direct = api:FindFirstChild("ShopAPI/BuyItem") or api:FindFirstChild("BuyItem")
		if direct then return direct, nil end
	end
	return nil, "ShopAPI/BuyItem missing"
end

local function invokeBuyRemote(remote, category, kind, count)
	local payload = { buy_count = count }
	if type(remote) == "table" then
		if type(remote.InvokeServer) == "function" then return asGameCall(remote.InvokeServer, remote, category, kind, payload) end
		if type(remote.invoke) == "function" then return asGameCall(remote.invoke, remote, category, kind, payload) end
	end
	if typeof(remote) == "Instance" and remote:IsA("RemoteFunction") then
		return asGameCall(function() return remote:InvokeServer(category, kind, payload) end)
	end
	return false, "unsupported remote"
end

local function collectGiftUniques(kind)
	local gifts = getGiftsInventory()
	if type(gifts) ~= "table" then return {} end
	local seen, queue = {}, {}
	for k, e in pairs(gifts) do
		if type(e) == "table" and tostring(e.kind or e.id) == kind then
			local uid = tostring(e.unique or k)
			if not seen[uid] then
				seen[uid] = true
				queue[#queue + 1] = uid
			end
		end
	end
	return queue
end

local function getLootMode(cfg)
	local mode = cfg and cfg.modeKey and C[cfg.modeKey]
	return normalizeLootMode(mode)
end

local function runLootOpenerStep(cfg)
	if openerBusy or not alive() then return end
	openerBusy = true
	pcall(function()
		discoverModules()
		local mode = getLootMode(cfg)
		local queue = collectGiftUniques(cfg.kind)

		if #queue == 0 and mode == "BUY_AND_OPEN" then
			local remote = resolveBuyRemote()
			if remote then
				invokeBuyRemote(remote, cfg.category, cfg.kind, cfg.buy_count)
				task.wait(cfg.open_delay)
			end
			queue = collectGiftUniques(cfg.kind)
		end

		if #queue == 0 then return end

		local opened = 0
		for i = 1, #queue do
			if not alive() then break end
			local ok = invokeRouter("LootBoxAPI/ExchangeItemForReward", cfg.kind, queue[i])
			if ok then opened = opened + 1 end
			if i < #queue then task.wait(cfg.open_delay) end
		end

		if opened > 0 then
			S.lastResult = string.format("Opened %d/%d %s", opened, #queue, cfg.label)
			setStatus(S.lastResult)
			log(S.lastResult)
			rebuildOwnedCache()
		end
	end)
	openerBusy = false
end

local function isBuySuccess(ok, res)
	if not ok then return false end
	if res == true or res == "success" or res == nil then return true end
	if type(res) == "table" then
		if res.error or res.err or res.failed then return false end
		if res.ok == true or res.success == true then return true end
		local st = res.status or res.result
		if st == "success" or st == true then return true end
		if st ~= nil then return false end
		return true
	end
	if type(res) == "string" then
		local low = string.lower(res)
		if isHardStopError(low) or low:find("error", 1, true) or low:find("fail", 1, true) or low:find("cancel", 1, true) then
			return false
		end
		return true
	end
	return false
end

local CATEGORIES = {
	"pets", "pet_accessories", "strollers", "transport",
	"toys", "food", "gifts", "roleplay", "stickers"
}

local CATEGORY_GLYPHS = {
	pets = "P", pet_accessories = "A", strollers = "S", transport = "V",
	toys = "T", food = "F", gifts = "G", roleplay = "R", stickers = "K"
}

local function normalizeAssetId(value)
	if type(value) == "number" and value > 0 then return "rbxassetid://" .. tostring(value) end
	if type(value) == "string" and value ~= "" then
		if value:match("^rbxassetid://") or value:match("^rbxthumb://") then return value end
		if value:match("^%d+$") then return "rbxassetid://" .. value end
	end
	return nil
end

local function resolveItemImageFast(entry)
	if type(entry) ~= "table" then return nil end
	for _, k in ipairs({ "image", "icon", "image_id", "thumbnail", "viewport_icon" }) do
		local asset = normalizeAssetId(safeGet(entry, k))
		if asset then return asset end
	end
	return nil
end

local function formatBuyResult(result)
	if result == nil then return "ok" end
	if type(result) == "table" then
		local status = result.status or result.result or result.reason or result.message
		if status ~= nil then return tostring(status) end
		local parts = {}
		for _, pair in ipairs(snapshotPairs(result, 32)) do
			table.insert(parts, tostring(pair[1]) .. "=" .. tostring(pair[2]))
		end
		return #parts > 0 and ("{" .. table.concat(parts, ", ") .. "}") or "{}"
	end
	return tostring(result)
end

local shopRows = {}
local activeRefreshToken = 0
local catalogBuildGen = 0
local rowRefreshPending = false
local catalogCacheKey = nil
local catalogCacheItems = nil

local function refreshVisibleRowStates(forceOwned)
	if forceOwned then pcall(rebuildOwnedCache) end
	for _, rec in ipairs(shopRows) do
		if rec.frame and type(rec.updateAfford) == "function" then
			local vis = false
			pcall(function() vis = rec.frame.Visible == true end)
			if vis then pcall(rec.updateAfford) end
		end
	end
end

local function scheduleRowRefresh()
	if rowRefreshPending then return end
	rowRefreshPending = true
	task.delay(ROW_REFRESH_DEBOUNCE, function()
		rowRefreshPending = false
		if alive() then refreshVisibleRowStates(false) end
	end)
end

local function refreshBalanceHud(immediateRows)
	pcall(function()
		local curr = getActiveCurrency()
		local bal = readCurrencyBalance(curr)
		if bal ~= nil then
			balanceLbl.Text = string.format("[BALANCE] %s %s", formatCommas(bal), lastBalanceSource)
		else
			balanceLbl.Text = string.format("[BALANCE] N/A (%s)", curr)
		end
		statusLbl.Text = string.format("[STATUS] %s", tostring(S.status))
		lastBuyLbl.Text = string.format("[LAST] %s", tostring(S.lastResult or "None"))
		fuseHudLbl.Text = string.format(
			"[FUSE] %dN · %dM | Pot: %s (%s)",
			S.fusedNeon, S.fusedMega,
			C.AutoPotion and "ON" or "OFF",
			C.PotionScope == "SPECIES" and "SPECIES" or "EQUIPPED"
		)
	end)
	if immediateRows then refreshVisibleRowStates(true) else scheduleRowRefresh() end
end

local function clearShopRows()
	for _, rec in ipairs(shopRows) do
		if rec.frame then pcall(function() rec.frame:Destroy() end) end
	end
	table.clear(shopRows)
end

local ROW_HEIGHT = 60
local ROW_PADDING = 6
local filterModes = { "ALL" }
for _, cat in ipairs(CATEGORIES) do table.insert(filterModes, cat) end
local filterIndex = 1

local function applyShopFilters()
	local okFilter, errFilter = pcall(function()
		local mode = filterModes[filterIndex]
		local rawSearch = ""
		pcall(function() rawSearch = tostring(searchBox.Text or "") end)
		local q = rawSearch:lower():gsub("^%s+", ""):gsub("%s+$", "")
		local visibleCount = 0

		for _, rec in ipairs(shopRows) do
			local item = rec.item
			local matchesCat = (mode == "ALL") or (item.category == mode)
			local matchesQuery = (q == "")
				or item.name:lower():find(q, 1, true) ~= nil
				or item.kind:lower():find(q, 1, true) ~= nil
				or item.category:lower():find(q, 1, true) ~= nil
			local show = matchesCat and matchesQuery
			if rec.frame then pcall(function() rec.frame.Visible = show end) end
			if show then visibleCount = visibleCount + 1 end
		end

		if emptyNotice then pcall(function() emptyNotice.Visible = (visibleCount == 0) end) end
		if visibleCount == 0 and emptyText then
			pcall(function()
				emptyText.Text = string.format(
					"0 items in %s (scope=%s, ignoreCost=%s)\nFsys=%s InvDB=%s ClientData=%s Router=%s",
					mode, C.CurrencyScope, tostring(C.IgnoreCostFilter),
					tostring(type(fsysLoadFn) == "function"), tostring(type(InventoryDB) == "table"),
					tostring(type(ClientData) == "table"), tostring(type(RouterClient) == "table")
				)
			end)
		end

		local contentH = 0
		pcall(function() contentH = shopLayout.AbsoluteContentSize.Y end)
		local totalHeight = visibleCount > 0
			and math.max(contentH + 12, visibleCount * ROW_HEIGHT + (visibleCount - 1) * ROW_PADDING + 12)
			or 136
		pcall(function()
			shopScroll.CanvasSize = UDim2.fromOffset(0, totalHeight)
			catBtn.Text = string.format("%s (%d)", mode, visibleCount)
		end)
		pcall(refreshVisibleRowStates, false)
	end)
	if not okFilter then log("applyShopFilters guarded error: " .. tostring(errFilter)) end
end

local function scanCatalogItems(activeCurr)
	local items = {}
	local skippedBuckets = 0
	local bucketSummary = {}

	for _, category in ipairs(CATEGORIES) do
		local okCat, errCat = pcall(function()
			local entries = safeGet(InventoryDB, category)
			if type(entries) ~= "table" then
				skippedBuckets = skippedBuckets + 1
				return
			end
			local catCount = 0
			for _, pair in ipairs(snapshotPairs(entries, 4096)) do
				local kind, data = pair[1], pair[2]
				if type(data) == "table" then
					local costRaw = safeGet(data, "cost")
					if costRaw ~= nil or C.IgnoreCostFilter then
						local curr = safeGet(data, "currency_id") or "money"
						local costNum = tonumber(costRaw) or 0
						local include = false
						if C.IgnoreCostFilter or C.CurrencyScope == "ALL" then include = true
						elseif C.CurrencyScope == "MONEY" then include = (curr == "money")
						else include = (curr == activeCurr) end
						if include and (C.IgnoreCostFilter or C.ShowZeroCost or costNum > 0) then
							local rawName = safeGet(data, "name")
							local itemName = (type(rawName) == "string" and rawName ~= "") and rawName or kind
							table.insert(items, {
								category = category, kind = kind, name = itemName,
								cost = costNum, currency = tostring(curr),
								image = resolveItemImageFast(data),
							})
							catCount = catCount + 1
						end
					end
				end
			end
			if catCount > 0 then bucketSummary[#bucketSummary + 1] = category .. ":" .. tostring(catCount) end
		end)
		if not okCat then
			skippedBuckets = skippedBuckets + 1
			log(string.format("Bucket %s skipped: %s", category, tostring(errCat)))
		end
	end

	table.sort(items, function(a, b)
		if a.category ~= b.category then return a.category < b.category end
		if a.cost ~= b.cost then return a.cost < b.cost end
		return a.name < b.name
	end)
	return items, skippedBuckets, bucketSummary
end

local function buildRowFrame(i, item)
	local row = Instance.new("Frame")
	row.LayoutOrder = i
	row.Size = UDim2.new(1, -8, 0, ROW_HEIGHT)
	row.BackgroundColor3 = Color3.fromRGB(34, 41, 56)
	row.BorderSizePixel = 0
	row.Active = false
	row.ZIndex = 1000020
	row.Parent = shopScroll
	addCorner(row, 8)

	local iconFrame = Instance.new("Frame")
	iconFrame.Size = UDim2.fromOffset(44, 44)
	iconFrame.Position = UDim2.new(0, 7, 0.5, -22)
	iconFrame.BackgroundColor3 = Color3.fromRGB(22, 27, 38)
	iconFrame.BorderSizePixel = 0
	iconFrame.Active = false
	iconFrame.ZIndex = 1000021
	iconFrame.Parent = row
	addCorner(iconFrame, 6)

	if item.image then
		local img = Instance.new("ImageLabel")
		img.Size = UDim2.new(1, -4, 1, -4)
		img.Position = UDim2.fromOffset(2, 2)
		img.BackgroundTransparency = 1
		img.Image = item.image
		img.ScaleType = Enum.ScaleType.Fit
		img.ZIndex = 1000022
		img.Parent = iconFrame
	else
		local glyph = Instance.new("TextLabel")
		glyph.Size = UDim2.fromScale(1, 1)
		glyph.BackgroundTransparency = 1
		glyph.Text = CATEGORY_GLYPHS[item.category] or "?"
		glyph.TextColor3 = Color3.fromRGB(165, 180, 210)
		glyph.Font = Enum.Font.GothamBold
		glyph.TextSize = 15
		glyph.ZIndex = 1000022
		glyph.Parent = iconFrame
	end

	local nameLbl = Instance.new("TextLabel")
	nameLbl.Size = UDim2.new(1, -252, 0, 19)
	nameLbl.Position = UDim2.fromOffset(60, 6)
	nameLbl.BackgroundTransparency = 1
	nameLbl.Text = string.format("[%s] %s", item.category, item.name)
	nameLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
	nameLbl.Font = Enum.Font.GothamBold
	nameLbl.TextSize = 12
	nameLbl.TextXAlignment = Enum.TextXAlignment.Left
	nameLbl.TextTruncate = Enum.TextTruncate.AtEnd
	nameLbl.ZIndex = 1000021
	nameLbl.Parent = row

	local ownedBadge = Instance.new("TextLabel")
	ownedBadge.Size = UDim2.new(1, -252, 0, 15)
	ownedBadge.Position = UDim2.fromOffset(60, 23)
	ownedBadge.BackgroundTransparency = 1
	ownedBadge.TextColor3 = Color3.fromRGB(145, 215, 255)
	ownedBadge.Font = Enum.Font.GothamMedium
	ownedBadge.TextSize = 10
	ownedBadge.TextXAlignment = Enum.TextXAlignment.Left
	ownedBadge.TextTruncate = Enum.TextTruncate.AtEnd
	ownedBadge.ZIndex = 1000021
	ownedBadge.Parent = row

	local subLbl = Instance.new("TextLabel")
	subLbl.Size = UDim2.new(1, -252, 0, 16)
	subLbl.Position = UDim2.fromOffset(60, 38)
	subLbl.BackgroundTransparency = 1
	subLbl.Text = string.format("%s %s", formatCommas(item.cost), item.currency)
	subLbl.TextColor3 = Color3.fromRGB(255, 205, 125)
	subLbl.Font = Enum.Font.Gotham
	subLbl.TextSize = 10
	subLbl.TextXAlignment = Enum.TextXAlignment.Left
	subLbl.TextTruncate = Enum.TextTruncate.AtEnd
	subLbl.ZIndex = 1000021
	subLbl.Parent = row

	local maxBtn = Instance.new("TextButton")
	maxBtn.Size = UDim2.fromOffset(36, 30)
	maxBtn.Position = UDim2.new(1, -180, 0.5, -15)
	maxBtn.BackgroundColor3 = Color3.fromRGB(48, 62, 92)
	maxBtn.Text = "Max"
	maxBtn.TextColor3 = Color3.fromRGB(225, 238, 255)
	maxBtn.Font = Enum.Font.GothamBold
	maxBtn.TextSize = 11
	maxBtn.BorderSizePixel = 0
	maxBtn.ZIndex = 1000021
	maxBtn.Parent = row
	addCorner(maxBtn, 6)

	local qtyBox = Instance.new("TextBox")
	qtyBox.Size = UDim2.fromOffset(48, 30)
	qtyBox.Position = UDim2.new(1, -140, 0.5, -15)
	qtyBox.BackgroundColor3 = Color3.fromRGB(20, 24, 34)
	qtyBox.Text = "1"
	qtyBox.TextColor3 = Color3.fromRGB(255, 255, 255)
	qtyBox.Font = Enum.Font.GothamBold
	qtyBox.TextSize = 12
	qtyBox.ClearTextOnFocus = false
	qtyBox.BorderSizePixel = 0
	qtyBox.ZIndex = 1000021
	qtyBox.Parent = row
	addCorner(qtyBox, 6)

	local buyBtn = Instance.new("TextButton")
	buyBtn.Size = UDim2.fromOffset(82, 30)
	buyBtn.Position = UDim2.new(1, -88, 0.5, -15)
	buyBtn.BackgroundColor3 = Color3.fromRGB(60, 160, 90)
	buyBtn.Text = "Buy"
	buyBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	buyBtn.Font = Enum.Font.GothamBold
	buyBtn.TextSize = 11
	buyBtn.BorderSizePixel = 0
	buyBtn.ZIndex = 1000021
	buyBtn.Parent = row
	addCorner(buyBtn, 6)

	local busy = false

	local function updateAfford()
		pcall(function()
			local owned = getOwnedCount(item.category, item.kind, false)
			ownedBadge.Text = string.format("Owned: %d  •  %s", owned, item.kind)
			if busy then return end
			local qty = math.floor(tonumber(qtyBox.Text) or 0)
			if qty < 1 then
				buyBtn.Text = "Qty?"
				buyBtn.BackgroundColor3 = Color3.fromRGB(92, 98, 112)
				return
			end
			local total = item.cost * qty
			local bal = readCurrencyBalance(item.currency)
			subLbl.Text = string.format("%s %s%s", formatCommas(item.cost), item.currency, bal ~= nil and (" | bal " .. formatShort(bal)) or "")
			if item.cost > 0 and bal ~= nil and total > bal then
				buyBtn.Text = "Low (" .. formatShort(total) .. ")"
				buyBtn.BackgroundColor3 = Color3.fromRGB(168, 56, 62)
			else
				buyBtn.Text = (item.cost > 0) and ("Buy " .. formatShort(total)) or "Take"
				buyBtn.BackgroundColor3 = Color3.fromRGB(60, 160, 90)
			end
		end)
	end

	table.insert(shopRows, { frame = row, item = item, updateAfford = updateAfford })

	track(qtyBox:GetPropertyChangedSignal("Text"):Connect(function() pcall(updateAfford) end))

	bindClick(maxBtn, function()
		setStatus("Max clicked: " .. item.name)
		refreshBalanceHud(false)
		task.spawn(function()
			local okMax, errMax = pcall(function()
				if item.cost <= 0 then
					qtyBox.Text = "1"
					updateAfford()
					return
				end
				local bal = readCurrencyBalance(item.currency)
				if type(bal) ~= "number" or bal <= 0 then
					qtyBox.Text = "1"
					S.lastResult = "Max: bal N/A (" .. tostring(item.currency) .. ")"
					setStatus(S.lastResult)
					updateAfford()
					refreshBalanceHud(false)
					return
				end
				local maxQty = math.max(1, math.floor(bal / item.cost))
				qtyBox.Text = tostring(maxQty)
				S.lastResult = string.format("Max %s = %d", item.name, maxQty)
				setStatus(S.lastResult)
				updateAfford()
				refreshBalanceHud(false)
			end)
			if not okMax then log("Max failed: " .. tostring(errMax)) end
		end)
	end)

	bindClick(buyBtn, function()
		setStatus("Buy clicked: " .. item.name)
		refreshBalanceHud(false)
		if busy then return end
		busy = true
		buyBtn.BackgroundColor3 = Color3.fromRGB(100, 105, 118)

		task.spawn(function()
			local okBuy, errBuy = pcall(function()
				local qty = math.floor(tonumber(qtyBox.Text) or 0)
				if qty < 1 then
					setStatus("Enter qty >= 1")
					refreshBalanceHud(true)
					return
				end
				discoverModules()
				local remote, remoteErr = resolveBuyRemote()
				if not remote then
					S.lastResult = remoteErr
					setStatus(tostring(remoteErr))
					refreshBalanceHud(true)
					return
				end
				local remaining = qty
				local bought = 0
				local lastMsg = "ok"
				while remaining > 0 and alive() do
					local chunk = math.min(remaining, BATCH_CHUNK_SIZE)
					buyBtn.Text = string.format("%d/%d", bought, qty)
					setStatus(string.format("Buying %s (%d/%d)...", item.name, bought + chunk, qty))
					statusLbl.Text = "[STATUS] " .. tostring(S.status)
					local ok, res
					for attempt = 0, BATCH_MAX_RETRIES do
						ok, res = invokeBuyRemote(remote, item.category, item.kind, chunk)
						if ok then break end
						if attempt < BATCH_MAX_RETRIES then task.wait(0.25) end
					end
					lastMsg = ok and formatBuyResult(res) or ("Error: " .. tostring(res))
					if isBuySuccess(ok, res) then
						bought = bought + chunk
						remaining = remaining - chunk
					else
						log(string.format("Batch stopped on %s: %s", item.name, lastMsg))
						break
					end
					if remaining > 0 then task.wait(BATCH_DELAY_SEC) end
				end
				S.lastResult = string.format("%s x%d/%d -> %s", item.name, bought, qty, lastMsg)
				S.paid = S.paid + bought
				log(S.lastResult)
				setStatus(lastMsg)
				busy = false
				refreshBalanceHud(true)
			end)
			busy = false
			if not okBuy then
				S.lastResult = "Buy err: " .. tostring(errBuy)
				setStatus(S.lastResult)
			end
			pcall(updateAfford)
		end)
	end)
end

local function rebuildShopCatalog(forceRescan)
	catalogBuildGen = catalogBuildGen + 1
	local myGen = catalogBuildGen
	clearShopRows()
	discoverModules()
	if not InventoryDB then
		log("InventoryDB unavailable")
		applyShopFilters()
		return
	end
	local activeCurr = getActiveCurrency()
	local cacheKey = table.concat({
		tostring(C.CurrencyScope), tostring(activeCurr),
		tostring(C.ShowZeroCost), tostring(C.IgnoreCostFilter),
	}, "|")
	local items = catalogCacheItems
	local skippedBuckets, bucketSummary = 0, {}
	if forceRescan or cacheKey ~= catalogCacheKey or not items then
		items, skippedBuckets, bucketSummary = scanCatalogItems(activeCurr)
		catalogCacheKey = cacheKey
		catalogCacheItems = items
		log(string.format("Shop scanned: %d items (skipped=%d) [%s]", #items, skippedBuckets, table.concat(bucketSummary, ", ")))
	end
	pcall(rebuildOwnedCache)
	task.spawn(function()
		for i = 1, #items do
			if not alive() or myGen ~= catalogBuildGen then return end
			pcall(buildRowFrame, i, items[i])
			if i == ROW_BUILD_CHUNK or (i % ROW_BUILD_CHUNK == 0) then
				applyShopFilters()
				RunService.Heartbeat:Wait()
			end
		end
		if alive() and myGen == catalogBuildGen then
			applyShopFilters()
			refreshBalanceHud(false)
		end
	end)
end

bindClick(retryLoadBtn, function()
	InventoryDB = nil
	ClientData = nil
	RouterClient = nil
	catalogCacheItems = nil
	rebuildShopCatalog(true)
	refreshBalanceHud(true)
end)

bindClick(catBtn, function()
	filterIndex = (filterIndex % #filterModes) + 1
	applyShopFilters()
end)

bindClick(scopeBtn, function()
	if C.CurrencyScope == "ACTIVE" then C.CurrencyScope = "MONEY"
	elseif C.CurrencyScope == "MONEY" then C.CurrencyScope = "ALL"
	else C.CurrencyScope = "ACTIVE" end
	scopeBtn.Text = C.CurrencyScope
	rebuildShopCatalog(false)
end)

track(searchBox:GetPropertyChangedSignal("Text"):Connect(applyShopFilters))

local function lootModeLabel(cfg)
	local mode = getLootMode(cfg)
	if mode == "BUY_AND_OPEN" then
		return "Buy & Open " .. cfg.short
	end
	return "Open Backpack " .. cfg.short
end

local function lootModeColor(cfg)
	if getLootMode(cfg) == "BUY_AND_OPEN" then
		return Color3.fromRGB(112, 86, 44)
	end
	return Color3.fromRGB(44, 72, 118)
end

local potionBtn
potionBtn = mkControlBtn(2, "Auto Potion: " .. (C.AutoPotion and "ON" or "OFF"), function()
	C.AutoPotion = not C.AutoPotion
	potionBtn.Text = "Auto Potion: " .. (C.AutoPotion and "ON" or "OFF")
	refreshBalanceHud(false)
end, C.AutoPotion and Color3.fromRGB(54, 138, 92) or Color3.fromRGB(38, 48, 68))

local potionScopeBtn
potionScopeBtn = mkControlBtn(3, "Potion Target: " .. (C.PotionScope == "SPECIES" and "SAME SPECIES" or "EQUIPPED ONLY"), function()
	C.PotionScope = (C.PotionScope == "EQUIPPED") and "SPECIES" or "EQUIPPED"
	potionScopeBtn.Text = "Potion Target: " .. (C.PotionScope == "SPECIES" and "SAME SPECIES" or "EQUIPPED ONLY")
	refreshBalanceHud(false)
end, Color3.fromRGB(44, 72, 118))

local neonBtn
neonBtn = mkControlBtn(4, "Auto Neon Fusion: " .. (C.AutoNeon and "ON" or "OFF"), function()
	C.AutoNeon = not C.AutoNeon
	neonBtn.Text = "Auto Neon Fusion: " .. (C.AutoNeon and "ON" or "OFF")
	neonBtn.BackgroundColor3 = C.AutoNeon and Color3.fromRGB(92, 76, 156) or Color3.fromRGB(38, 48, 68)
end, C.AutoNeon and Color3.fromRGB(92, 76, 156) or Color3.fromRGB(38, 48, 68))

local megaBtn
megaBtn = mkControlBtn(5, "Auto Mega Fusion: " .. (C.AutoMega and "ON" or "OFF"), function()
	C.AutoMega = not C.AutoMega
	megaBtn.Text = "Auto Mega Fusion: " .. (C.AutoMega and "ON" or "OFF")
	megaBtn.BackgroundColor3 = C.AutoMega and Color3.fromRGB(156, 76, 128) or Color3.fromRGB(38, 48, 68)
end, C.AutoMega and Color3.fromRGB(156, 76, 128) or Color3.fromRGB(38, 48, 68))

local boxModeBtn
boxModeBtn = mkControlBtn(6, lootModeLabel(LOOT_OPENERS.box), function()
	C.BoxLootMode = (getLootMode(LOOT_OPENERS.box) == "OPEN_ONLY") and "BUY_AND_OPEN" or "OPEN_ONLY"
	boxModeBtn.Text = lootModeLabel(LOOT_OPENERS.box)
	boxModeBtn.BackgroundColor3 = lootModeColor(LOOT_OPENERS.box)
end, lootModeColor(LOOT_OPENERS.box))

local stickerModeBtn
stickerModeBtn = mkControlBtn(7, lootModeLabel(LOOT_OPENERS.sticker), function()
	C.StickerLootMode = (getLootMode(LOOT_OPENERS.sticker) == "OPEN_ONLY") and "BUY_AND_OPEN" or "OPEN_ONLY"
	stickerModeBtn.Text = lootModeLabel(LOOT_OPENERS.sticker)
	stickerModeBtn.BackgroundColor3 = lootModeColor(LOOT_OPENERS.sticker)
end, lootModeColor(LOOT_OPENERS.sticker))

local week4ModeBtn
week4ModeBtn = mkControlBtn(8, lootModeLabel(LOOT_OPENERS.week4), function()
	C.Week4LootMode = (getLootMode(LOOT_OPENERS.week4) == "OPEN_ONLY") and "BUY_AND_OPEN" or "OPEN_ONLY"
	week4ModeBtn.Text = lootModeLabel(LOOT_OPENERS.week4)
	week4ModeBtn.BackgroundColor3 = lootModeColor(LOOT_OPENERS.week4)
end, lootModeColor(LOOT_OPENERS.week4))

local boxOpenerBtn
boxOpenerBtn = mkControlBtn(9, "Auto Box Opener: " .. (C.AutoBox and "ON" or "OFF"), function()
	C.AutoBox = not C.AutoBox
	boxOpenerBtn.Text = "Auto Box Opener: " .. (C.AutoBox and "ON" or "OFF")
	boxOpenerBtn.BackgroundColor3 = C.AutoBox and Color3.fromRGB(54, 128, 146) or Color3.fromRGB(38, 48, 68)
end, C.AutoBox and Color3.fromRGB(54, 128, 146) or Color3.fromRGB(38, 48, 68))

local stickerOpenerBtn
stickerOpenerBtn = mkControlBtn(10, "Auto Sticker Pack Opener: " .. (C.AutoSticker and "ON" or "OFF"), function()
	C.AutoSticker = not C.AutoSticker
	stickerOpenerBtn.Text = "Auto Sticker Pack Opener: " .. (C.AutoSticker and "ON" or "OFF")
	stickerOpenerBtn.BackgroundColor3 = C.AutoSticker and Color3.fromRGB(54, 128, 146) or Color3.fromRGB(38, 48, 68)
end, C.AutoSticker and Color3.fromRGB(54, 128, 146) or Color3.fromRGB(38, 48, 68))

local week4OpenerBtn
week4OpenerBtn = mkControlBtn(11, "Auto Week 4 Sticker Pack: " .. (C.AutoWeek4 and "ON" or "OFF"), function()
	C.AutoWeek4 = not C.AutoWeek4
	week4OpenerBtn.Text = "Auto Week 4 Sticker Pack: " .. (C.AutoWeek4 and "ON" or "OFF")
	week4OpenerBtn.BackgroundColor3 = C.AutoWeek4 and Color3.fromRGB(54, 128, 146) or Color3.fromRGB(38, 48, 68)
end, C.AutoWeek4 and Color3.fromRGB(54, 128, 146) or Color3.fromRGB(38, 48, 68))

mkControlBtn(12, "Run Fusion Now", function()
	task.spawn(function()
		local w = getEquippedWrapper()
		runFusionStep(w and w.pet_unique)
		refreshBalanceHud(false)
	end)
end, Color3.fromRGB(58, 92, 148))

local zeroBtn
zeroBtn = mkControlBtn(13, "Zero-Cost Items: " .. (C.ShowZeroCost and "ON" or "OFF"), function()
	C.ShowZeroCost = not C.ShowZeroCost
	zeroBtn.Text = "Zero-Cost Items: " .. (C.ShowZeroCost and "ON" or "OFF")
	rebuildShopCatalog(false)
end)

local ignoreCostBtn
ignoreCostBtn = mkControlBtn(14, "Ignore Cost Filter: " .. (C.IgnoreCostFilter and "ON" or "OFF"), function()
	C.IgnoreCostFilter = not C.IgnoreCostFilter
	ignoreCostBtn.Text = "Ignore Cost Filter: " .. (C.IgnoreCostFilter and "ON" or "OFF")
	rebuildShopCatalog(false)
end)

mkControlBtn(15, "Apply Currency Override & Reload", function()
	C.CurrencyOverride = currencyOverrideBox.Text:gsub("^%s+", ""):gsub("%s+$", "")
	rebuildShopCatalog(true)
	refreshBalanceHud(true)
end)

mkControlBtn(16, "Refresh Balance Now", function()
	refreshBalanceHud(true)
	log("Balance refreshed: " .. balanceLbl.Text)
end)

local function rebuildLogList(scrollFrame, listData, tagFilter)
	for _, child in ipairs(scrollFrame:GetChildren()) do
		if child:IsA("TextLabel") then child:Destroy() end
	end
	for i, rec in ipairs(listData) do
		if not tagFilter or tagFilter == "ALL" or rec.tag == tagFilter then
			local l = Instance.new("TextLabel")
			l.LayoutOrder = i
			l.Size = UDim2.new(1, -6, 0, 0)
			l.AutomaticSize = Enum.AutomaticSize.Y
			l.BackgroundTransparency = 1
			l.TextWrapped = true
			l.TextXAlignment = Enum.TextXAlignment.Left
			l.Font = Enum.Font.Code
			l.TextSize = 10
			l.TextColor3 = (rec.tag == "ERROR") and Color3.fromRGB(255, 130, 140)
				or (rec.tag == "WARN") and Color3.fromRGB(255, 215, 125)
				or Color3.fromRGB(215, 228, 248)
			l.Text = rec.text
			l.ZIndex = 1000020
			l.Parent = scrollFrame
		end
	end
end

DebugLog.uiRefresh = function() ui(function() rebuildLogList(logScroll, DebugLog.entries, DebugLog.filter) end) end
DebugLog.warnErrorRefresh = function()
	ui(function()
		local combined = {}
		for _, r in ipairs(DebugLog.errorEntries) do table.insert(combined, r) end
		for _, r in ipairs(DebugLog.warnEntries) do table.insert(combined, r) end
		rebuildLogList(warnErrScroll, combined, "ALL")
	end)
end

local function copyLines(records)
	local lines = {}
	for i = #records, 1, -1 do table.insert(lines, records[i].text) end
	if type(setclipboard) == "function" then pcall(setclipboard, table.concat(lines, "\n")) end
end

bindClick(clearBtn, function() table.clear(DebugLog.entries); scheduleLogRefresh() end)
bindClick(copyBtn, function() copyLines(DebugLog.entries) end)
bindClick(copyWarnBtn, function() copyLines(DebugLog.warnEntries) end)
bindClick(copyErrBtn, function() copyLines(DebugLog.errorEntries) end)
bindClick(clearWarnErrBtn, function()
	table.clear(DebugLog.warnEntries)
	table.clear(DebugLog.errorEntries)
	scheduleWarnErrRefresh()
end)

task.spawn(function()
	while alive() do
		if C.AutoPotion then runPotionStep() end
		if (C.AutoNeon or C.AutoMega) and not fusionBusy then
			local w = getEquippedWrapper()
			runFusionStep(w and w.pet_unique)
		end
		refreshBalanceHud(false)
		task.wait(8)
	end
end)

task.spawn(function()
	while alive() do
		if C.AutoBox then
			runLootOpenerStep(LOOT_OPENERS.box)
			task.wait(LOOT_OPENERS.box.loop_delay)
		elseif C.AutoSticker then
			runLootOpenerStep(LOOT_OPENERS.sticker)
			task.wait(LOOT_OPENERS.sticker.loop_delay)
		elseif C.AutoWeek4 then
			runLootOpenerStep(LOOT_OPENERS.week4)
			task.wait(LOOT_OPENERS.week4.loop_delay)
		else
			task.wait(1)
		end
	end
end)

task.spawn(function()
	while alive() do
		local elapsed = math.max(0, math.floor(os.clock() - S.start))
		local h = math.floor(elapsed / 3600)
		local m = math.floor((elapsed % 3600) / 60)
		local sec = elapsed % 60
		uptimeLbl.Text = string.format("[UP] %02d:%02d:%02d", h, m, sec)
		task.wait(1)
	end
end)

setActiveTab("SHOP")
rebuildShopCatalog(true)
refreshBalanceHud(true)

_G.__PawifyFullRenderScreen = {
	destroy = function()
		SESSION.dead = true
		catalogBuildGen = catalogBuildGen + 1
		activeRefreshToken = activeRefreshToken + 1
		for _, c in ipairs(SESSION.conns) do pcall(function() c:Disconnect() end) end
		table.clear(SESSION.conns)
		pcall(function() gui:Destroy() end)
	end,
}
