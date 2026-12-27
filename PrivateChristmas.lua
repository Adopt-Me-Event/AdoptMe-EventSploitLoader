do
	local old = _G.__PawifyFullRenderScreen
	if type(old) == "table" and type(old.destroy) == "function" then
		pcall(old.destroy)
	end
end

local VERSION = "v1.98 | SAFE COLOR3 & OBFUSCATOR FRIENDLY"

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local VirtualInputManager = game:GetService("VirtualInputManager")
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

local _fromRGB = Color3 and Color3.fromRGB
local _colorNew = Color3 and Color3.new
local function rgb(r, g, b)
	local rr = tonumber(r) or 255
	local gg = tonumber(g) or 255
	local bb = tonumber(b) or 255
	if type(_fromRGB) == "function" then
		return _fromRGB(rr, gg, bb)
	end
	if type(_colorNew) == "function" then
		return _colorNew(rr / 255, gg / 255, bb / 255)
	end
	return Color3.new(rr / 255, gg / 255, bb / 255)
end

local function tclear(tbl)
	if type(tbl) ~= "table" then
		return
	end
	for k in pairs(tbl) do
		tbl[k] = nil
	end
end

local function tpack(...)
	local n = select("#", ...)
	local out = { ... }
	out.n = n
	return out
end

local function tunpack(t, i, j)
	local startIdx = i or 1
	local endIdx = j or t.n or #t
	if startIdx > endIdx then
		return
	end
	return t[startIdx], tunpack(t, startIdx + 1, endIdx)
end

local function tfind(tbl, val)
	if type(tbl) ~= "table" then
		return nil
	end
	for i = 1, #tbl do
		if tbl[i] == val then
			return i
		end
	end
	return nil
end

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
	s.Color = col or rgb(110, 134, 196)
	s.Thickness = th or 1.5
	s.Parent = inst
	return s
end

local S = _G.PawifyPetFarmState or {
	status = "Idle",
	statusAt = os.clock(),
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

local DebugLog = {
	entries = {},
	warnEntries = {},
	errorEntries = {},
	maxEntries = 180,
	filter = "ALL",
	activeTab = "CONTROLS",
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
	if low:find("charinteractions", 1, true) then return true end
	if low:find("charwrapper", 1, true) then return true end
	if low:find("soundeffects", 1, true) then return true end
	if low:find("stack begin", 1, true) then return true end
	if low:find("stack end", 1, true) then return true end
	return false
end

local function pushDebugLog(tag, msg)
	local cleanTag = string.upper(tostring(tag or "SCRIPT"))
	if cleanTag == "ERR" then
		cleanTag = "ERROR"
	elseif cleanTag == "WARNING" then
		cleanTag = "WARN"
	end
	local rawMsg = tostring(msg)
	if DebugLog.ignoreGameNavNoise and isGameNavNoise(rawMsg) then
		return
	end
	local line = string.format("%s [%s] %s", os.date("%H:%M:%S"), cleanTag, rawMsg)
	local rec = { tag = cleanTag, text = line }

	table.insert(DebugLog.entries, 1, rec)
	while #DebugLog.entries > DebugLog.maxEntries do
		table.remove(DebugLog.entries)
	end

	if cleanTag == "WARN" then
		table.insert(DebugLog.warnEntries, 1, rec)
		while #DebugLog.warnEntries > DebugLog.maxEntries do
			table.remove(DebugLog.warnEntries)
		end
	elseif cleanTag == "ERROR" then
		table.insert(DebugLog.errorEntries, 1, rec)
		while #DebugLog.errorEntries > DebugLog.maxEntries do
			table.remove(DebugLog.errorEntries)
		end
	end

	if type(DebugLog.uiRefresh) == "function" then
		pcall(DebugLog.uiRefresh)
	end
	if type(DebugLog.warnErrorRefresh) == "function" then
		pcall(DebugLog.warnErrorRefresh)
	end
end

local function log(msg)
	table.insert(S.log, 1, os.date("%H:%M:%S ") .. tostring(msg))
	if #S.log > 120 then
		table.remove(S.log)
	end
	pushDebugLog("SCRIPT", msg)
end

local function setStatus(msg)
	if msg ~= S.status then
		S.statusAt = os.clock()
	end
	S.status = msg
end

track(LogService.MessageOut:Connect(function(message, msgType)
	if not alive() then
		return
	end
	local s = tostring(message or "")
	if isGameNavNoise(s) then
		return
	end
	if msgType == Enum.MessageType.MessageError then
		pushDebugLog("ERROR", s)
		return
	elseif msgType == Enum.MessageType.MessageWarning then
		pushDebugLog("WARN", s)
		return
	end
	local low = string.lower(s)
	if low:find("pawify", 1, true) or low:find("eventsploit", 1, true) then
		pushDebugLog("SCRIPT", s)
	end
end))

local C = (_G.__PawifyPetFarm and _G.__PawifyPetFarm.C) or {
	AutoMinigames = true,
	AutoNewsPlay = true,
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
C.AutoMinigames = C.AutoMinigames ~= false
C.AutoNewsPlay = C.AutoNewsPlay ~= false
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
backdrop.BackgroundColor3 = rgb(10, 14, 22)
backdrop.BackgroundTransparency = C.BgTransparency
backdrop.BorderSizePixel = 0
backdrop.ZIndex = 1000001
backdrop.Parent = gui

local openCenterBtn = Instance.new("TextButton")
openCenterBtn.Name = "OpenCenterButton"
openCenterBtn.Size = UDim2.fromOffset(180, 48)
openCenterBtn.Position = (typeof(C.OpenBtnPos) == "UDim2") and C.OpenBtnPos or UDim2.new(0, 16, 0, 62)
openCenterBtn.AnchorPoint = Vector2.new(0, 0)
openCenterBtn.BackgroundColor3 = rgb(24, 36, 58)
openCenterBtn.BackgroundTransparency = 0.05
openCenterBtn.TextColor3 = rgb(239, 244, 255)
openCenterBtn.Font = Enum.Font.BuilderSansBold
openCenterBtn.TextSize = 16
openCenterBtn.Text = "OPEN"
openCenterBtn.AutoButtonColor = false
openCenterBtn.Active = true
openCenterBtn.Visible = false
openCenterBtn.ZIndex = 1000040
openCenterBtn.Parent = gui
addCorner(openCenterBtn, 10)
addStroke(openCenterBtn, rgb(142, 158, 255), 1.5)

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
minimizeBtn.BackgroundColor3 = rgb(58, 66, 84)
minimizeBtn.BackgroundTransparency = 0.05
minimizeBtn.TextColor3 = rgb(255, 255, 255)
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
dot.BackgroundColor3 = rgb(115, 185, 72)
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
titleLbl.TextColor3 = rgb(198, 208, 224)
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
	l.TextColor3 = col or rgb(245, 248, 255)
	l.Font = Enum.Font.BuilderSansMedium
	l.TextSize = sz
	l.LayoutOrder = order
	l.ZIndex = 1000006
	l.Parent = centerStack
	return l
end

local taskLbl = mkHudLbl(2, 28, 22, rgb(245, 248, 255), "[STATUS] Idle")
local statsRow1 = mkHudLbl(3, 28, 22, rgb(245, 248, 255), "[POT] 0 (+0)   [CASH] 0 (+0)   [GB] 0 (+0)")
local bonusGbLbl = mkHudLbl(4, 26, 19, rgb(255, 220, 155), "[GB] Bonus Pending: 0")
local lureLbl = mkHudLbl(5, 26, 19, rgb(245, 248, 255), "[LURE] waiting for data...")
local rewardsLbl = mkHudLbl(6, 26, 19, rgb(245, 248, 255), "[REWARDS] waiting for data...")
local adventLbl = mkHudLbl(7, 26, 19, rgb(255, 205, 155), "[ADVENT] Active")
local minigameTimersLbl = mkHudLbl(8, 26, 19, rgb(165, 215, 255), "[MG] PH:N/A WT:N/A FF:N/A [AUTO ON]")
local ridesLbl = mkHudLbl(9, 26, 19, rgb(190, 245, 200), "[RIDES] 0")
local timerLbl = mkHudLbl(10, 26, 20, rgb(245, 248, 255), "[UP] 0:00:00:00")

local rightPanel = Instance.new("ScrollingFrame")
rightPanel.Name = "RightControlsPanel"
rightPanel.Size = UDim2.fromOffset(310, 440)
rightPanel.Position = UDim2.new(1, -24, 0.52, 0)
rightPanel.AnchorPoint = Vector2.new(1, 0.5)
rightPanel.BackgroundColor3 = rgb(16, 22, 34)
rightPanel.BackgroundTransparency = 0.25
rightPanel.BorderSizePixel = 0
rightPanel.CanvasSize = UDim2.fromOffset(0, 0)
rightPanel.AutomaticCanvasSize = Enum.AutomaticSize.Y
rightPanel.ScrollBarThickness = 4
rightPanel.ZIndex = 1000015
rightPanel.Parent = backdrop
addCorner(rightPanel, 12)
addStroke(rightPanel, rgb(68, 86, 124), 1.2)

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

local tabBar = Instance.new("Frame")
tabBar.Name = "TabBar"
tabBar.Size = UDim2.new(1, 0, 0, 32)
tabBar.BackgroundTransparency = 1
tabBar.LayoutOrder = -10
tabBar.ZIndex = 1000018
tabBar.Parent = rightPanel

do
	local tabLayout = Instance.new("UIListLayout")
	tabLayout.FillDirection = Enum.FillDirection.Horizontal
	tabLayout.Padding = UDim.new(0, 4)
	tabLayout.Parent = tabBar
end

local function mkTabBtn(txt, wScale, col)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(wScale, -3, 1, 0)
	b.BackgroundColor3 = rgb(42, 62, 102)
	b.BorderSizePixel = 0
	b.Font = Enum.Font.BuilderSansBold
	b.TextSize = 11
	b.TextColor3 = col or rgb(255, 255, 255)
	b.Text = txt
	b.ZIndex = 1000019
	b.Parent = tabBar
	addCorner(b, 7)
	return b
end

local controlsTabBtn = mkTabBtn("Controls", 0.34, rgb(255, 255, 255))
local consoleTabBtn = mkTabBtn("Console", 0.32, rgb(220, 236, 255))
local warnErrTabBtn = mkTabBtn("Warn/Err", 0.34, rgb(255, 204, 120))

local consoleFrame = Instance.new("Frame")
consoleFrame.Name = "ConsoleDebugTab"
consoleFrame.Size = UDim2.new(1, 0, 0, 385)
consoleFrame.BackgroundColor3 = rgb(10, 14, 22)
consoleFrame.BackgroundTransparency = 0.15
consoleFrame.BorderSizePixel = 0
consoleFrame.Visible = false
consoleFrame.LayoutOrder = 1
consoleFrame.ZIndex = 1000017
consoleFrame.Parent = rightPanel
addCorner(consoleFrame, 8)
addStroke(consoleFrame, rgb(68, 86, 124), 1)

local filterRow = Instance.new("Frame")
filterRow.Size = UDim2.new(1, -12, 0, 26)
filterRow.Position = UDim2.fromOffset(6, 6)
filterRow.BackgroundTransparency = 1
filterRow.ZIndex = 1000018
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
	b.BackgroundColor3 = rgb(34, 46, 72)
	b.BorderSizePixel = 0
	b.Font = Enum.Font.BuilderSansBold
	b.TextSize = 10
	b.TextColor3 = rgb(235, 242, 255)
	b.Text = label
	b.ZIndex = 1000019
	b.Parent = filterRow
	addCorner(b, 5)
	track(b.Activated:Connect(function()
		DebugLog.filter = mode
		if type(DebugLog.uiRefresh) == "function" then
			DebugLog.uiRefresh()
		end
	end))
	return b
end

mkFilterBtn("ALL", "ALL")
mkFilterBtn("CHAR", "CHAR")
mkFilterBtn("SCRIPT", "SCRIPT")
mkFilterBtn("WARN", "WARN")

local logScroll = Instance.new("ScrollingFrame")
logScroll.Size = UDim2.new(1, -12, 1, -72)
logScroll.Position = UDim2.fromOffset(6, 36)
logScroll.BackgroundColor3 = rgb(7, 10, 16)
logScroll.BackgroundTransparency = 0.2
logScroll.BorderSizePixel = 0
logScroll.CanvasSize = UDim2.fromOffset(0, 0)
logScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
logScroll.ScrollBarThickness = 4
logScroll.ZIndex = 1000018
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
clearBtn.BackgroundColor3 = rgb(78, 38, 48)
clearBtn.BorderSizePixel = 0
clearBtn.Font = Enum.Font.BuilderSansBold
clearBtn.TextSize = 11
clearBtn.TextColor3 = rgb(255, 255, 255)
clearBtn.Text = "Clear"
clearBtn.ZIndex = 1000019
clearBtn.Parent = consoleFrame
addCorner(clearBtn, 6)

local copyBtn = Instance.new("TextButton")
copyBtn.Size = UDim2.new(0.5, -9, 0, 26)
copyBtn.Position = UDim2.new(0.5, 3, 1, -32)
copyBtn.BackgroundColor3 = rgb(42, 62, 102)
copyBtn.BorderSizePixel = 0
copyBtn.Font = Enum.Font.BuilderSansBold
copyBtn.TextSize = 11
copyBtn.TextColor3 = rgb(255, 255, 255)
copyBtn.Text = "Copy Log"
copyBtn.ZIndex = 1000019
copyBtn.Parent = consoleFrame
addCorner(copyBtn, 6)

local warnErrFrame = Instance.new("Frame")
warnErrFrame.Name = "WarnErrorTab"
warnErrFrame.Size = UDim2.new(1, 0, 0, 385)
warnErrFrame.BackgroundColor3 = rgb(10, 14, 22)
warnErrFrame.BackgroundTransparency = 0.15
warnErrFrame.BorderSizePixel = 0
warnErrFrame.Visible = false
warnErrFrame.LayoutOrder = 2
warnErrFrame.ZIndex = 1000017
warnErrFrame.Parent = rightPanel
addCorner(warnErrFrame, 8)
addStroke(warnErrFrame, rgb(155, 76, 76), 1)

local copyWarnBtn = Instance.new("TextButton")
copyWarnBtn.Size = UDim2.new(0.5, -9, 0, 26)
copyWarnBtn.Position = UDim2.fromOffset(6, 6)
copyWarnBtn.BackgroundColor3 = rgb(132, 88, 22)
copyWarnBtn.BorderSizePixel = 0
copyWarnBtn.Font = Enum.Font.BuilderSansBold
copyWarnBtn.TextSize = 11
copyWarnBtn.TextColor3 = rgb(255, 244, 214)
copyWarnBtn.Text = "Copy Warn Log"
copyWarnBtn.ZIndex = 1000019
copyWarnBtn.Parent = warnErrFrame
addCorner(copyWarnBtn, 6)

local copyErrBtn = Instance.new("TextButton")
copyErrBtn.Size = UDim2.new(0.5, -9, 0, 26)
copyErrBtn.Position = UDim2.new(0.5, 3, 0, 6)
copyErrBtn.BackgroundColor3 = rgb(142, 34, 46)
copyErrBtn.BorderSizePixel = 0
copyErrBtn.Font = Enum.Font.BuilderSansBold
copyErrBtn.TextSize = 11
copyErrBtn.TextColor3 = rgb(255, 232, 236)
copyErrBtn.Text = "Copy Error Log"
copyErrBtn.ZIndex = 1000019
copyErrBtn.Parent = warnErrFrame
addCorner(copyErrBtn, 6)

local warnErrScroll = Instance.new("ScrollingFrame")
warnErrScroll.Size = UDim2.new(1, -12, 1, -72)
warnErrScroll.Position = UDim2.fromOffset(6, 38)
warnErrScroll.BackgroundColor3 = rgb(7, 10, 16)
warnErrScroll.BackgroundTransparency = 0.2
warnErrScroll.BorderSizePixel = 0
warnErrScroll.CanvasSize = UDim2.fromOffset(0, 0)
warnErrScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
warnErrScroll.ScrollBarThickness = 4
warnErrScroll.ZIndex = 1000018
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
clearWarnErrBtn.Position = UDim2.new(0, 6, 1, -31)
clearWarnErrBtn.BackgroundColor3 = rgb(58, 42, 54)
clearWarnErrBtn.BorderSizePixel = 0
clearWarnErrBtn.Font = Enum.Font.BuilderSansBold
clearWarnErrBtn.TextSize = 11
clearWarnErrBtn.TextColor3 = rgb(255, 255, 255)
clearWarnErrBtn.Text = "Clear Warn & Error Logs"
clearWarnErrBtn.ZIndex = 1000019
clearWarnErrBtn.Parent = warnErrFrame
addCorner(clearWarnErrBtn, 6)

local Cfg = {
	MINIGAME_ID = "prophunt_2026",
	WILDLIFE_ID = "wildlife_tour",
	FURNITURE_ID = "furniture_frenzy",
	TRIGGER_SEC = 50,
	PRE_JOIN_BUFFER_SEC = 10,
	LOAD_BUF = 25.0,
	INTERMISSION_HOLD_SEC = 60.0,
	POST_MG_INTERIOR_WAIT_SEC = 35.0,
	AFK_INT = 90,
	ADVENT_CD = 5.0,
	KIOSK_INT = 18.0,
	TAB_CLAIM_WAIT = 1.5,
	DAILY_CLAIM_WAIT = 1.0,
	DAILIES_LOOP_INT = 12.0,
	STICKER_CATEGORY = "gifts",
	STICKER_KIND = "winter_2026_sticker_pack",
	STICKER_BUY_COUNT = 1,
	KIOSK_BUY_ITEMS = {
		{ category = "gifts", kind = "winter_2026_gift", count = 1 },
	},
	GINGERBREAD_PILE_ID = "winter_2026_gingerbread_pile",
	TP_OFFSET = Vector3.new(0, 1.5, 0),
	TOUCH_HOLD = 0.05,
	TWEEN_SPEED = C.TweenSpeed,
	TWEEN_MIN_DUR = 0.1,
	TWEEN_MAX_DUR = 3.2,
	HIDER_INT = 0.35,
	TARGET_BAIT = "lightning_dimension_2026_cake_bait",
	BAIT_DUR = 7200,
	LURE_TIMEOUT = 15,
	LURE_INT = 4.0,
	SAFETY_FLOOR_SIZE = Vector3.new(28, 1, 28),
	SAFETY_FLOOR_OFFSET_Y = 3.5,
	NEWS_PLAY_COOLDOWN = 2.0,
}

local WATCHED_INTERIORS = {
	Christmas2026ToyShop = true,
	WinterWildernessInterior = true,
	CandyShoppeInterior = true,
}

local function isMinigameInteriorName(name)
	if type(name) ~= "string" then
		return false
	end
	if string.sub(name, 1, 18) == "ProphuntInterior::" then return true end
	if string.sub(name, 1, 21) == "WildlifeTourInterior::" then return true end
	if string.sub(name, 1, 23) == "FurnitureFrenzyInterior" then return true end
	return false
end

local function getPlayerCharModel()
	local pc = Workspace:FindFirstChild("PlayerCharacters")
	local pcChar = pc and LP and pc:FindFirstChild(LP.Name)
	if pcChar and pcChar:IsA("Model") and pcChar.Parent then
		return pcChar
	end
	return LP and LP.Character
end

local function getSafeRootPart()
	local char = getPlayerCharModel()
	if not char or not char.Parent then
		return nil
	end
	local hrp = char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart
	if not hrp or not hrp:IsA("BasePart") or not hrp.Parent then
		return nil
	end
	return hrp
end

local SafetyFloor = {
	part = nil,
	lastPos = nil,
	anchorY = nil,
}

local function ensureSafetyFloor()
	if SafetyFloor.part and SafetyFloor.part.Parent == Workspace then
		return SafetyFloor.part
	end
	local p = Instance.new("Part")
	p.Name = "Pawify_SafetyPlatform"
	p.Anchored = true
	p.CanCollide = true
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic
	p.Color = rgb(28, 38, 56)
	p.Transparency = 0.85
	p.Size = Cfg.SAFETY_FLOOR_SIZE
	p.Parent = Workspace
	SafetyFloor.part = p
	return p
end

local function destroySafetyFloor()
	if SafetyFloor.part then
		pcall(SafetyFloor.part.Destroy, SafetyFloor.part)
		SafetyFloor.part = nil
	end
	SafetyFloor.lastPos = nil
	SafetyFloor.anchorY = nil
end

local function isInAnyMinigameInterior()
	if Workspace:FindFirstChild("WildlifeTourWildlifeScene") ~= nil then
		return true
	end
	local ints = Workspace:FindFirstChild("Interiors")
	if ints then
		for _, child in ipairs(ints:GetChildren()) do
			if isMinigameInteriorName(child.Name) then
				return true
			end
		end
	end
	return false
end

local function isExternalMinigameBusy()
	local ints = Workspace:FindFirstChild("Interiors")
	if ints then
		for _, child in ipairs(ints:GetChildren()) do
			local n = child.Name
			if string.sub(n, 1, 18) == "ProphuntInterior::" or string.sub(n, 1, 21) == "WildlifeTourInterior::" then
				return true
			end
		end
	end
	return false
end

local function updateSafetyFloor(hrp)
	if not alive() or not hrp or not hrp.Parent then
		return
	end

	local p = ensureSafetyFloor()
	local inGame = isInAnyMinigameInterior()
	if inGame then
		p.CanCollide = false
		return
	end

	local pos = hrp.Position
	local char = getPlayerCharModel()
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local hipOffset = (hum and hum.HipHeight or 2.0) + (hrp.Size.Y * 0.5)
	local footY = pos.Y - hipOffset
	local halfThick = p.Size.Y * 0.5
	local velY = hrp.AssemblyLinearVelocity.Y
	local isJumping = (hum and hum:GetState() == Enum.HumanoidStateType.Jumping) or (velY > 2)

	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	rayParams.FilterDescendantsInstances = { char, p }
	local hit = Workspace:Raycast(pos, Vector3.new(0, -(hipOffset + 12), 0), rayParams)

	if hit then
		local hitTop = hit.Position.Y
		if (footY - hitTop) <= 6.0 and (not isJumping) then
			SafetyFloor.anchorY = hitTop - halfThick
		end
	elseif SafetyFloor.anchorY == nil then
		SafetyFloor.anchorY = footY - halfThick
	elseif (not isJumping) and velY >= -2 and footY > (SafetyFloor.anchorY + halfThick + 0.5) then
		SafetyFloor.anchorY = footY - halfThick
	end

	local targetY = SafetyFloor.anchorY or (footY - halfThick)
	local nextPos = Vector3.new(pos.X, targetY, pos.Z)
	if (not SafetyFloor.lastPos) or (nextPos - SafetyFloor.lastPos).Magnitude > 0.1 then
		SafetyFloor.lastPos = nextPos
		p.CFrame = CFrame.new(nextPos)
	end

	local topFaceY = targetY + halfThick
	p.CanCollide = not (isJumping and footY < topFaceY)
end

track(RunService.Heartbeat:Connect(function()
	if not alive() then
		return
	end
	local hrp = getSafeRootPart()
	if hrp then
		pcall(updateSafetyFloor, hrp)
	end
end))

local function disableCollisionsOnModel(model)
	if not model or model.Name == LP.Name then
		return
	end
	for _, desc in ipairs(model:GetDescendants()) do
		if desc:IsA("BasePart") then
			desc.CanCollide = false
		end
	end
end

local function applyNoPlayerCollisions()
	pcall(function()
		local pc = Workspace:FindFirstChild("PlayerCharacters")
		if pc then
			for _, char in ipairs(pc:GetChildren()) do
				if char:IsA("Model") and char.Name ~= LP.Name then
					disableCollisionsOnModel(char)
				end
			end
		end
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= LP and plr.Character then
				disableCollisionsOnModel(plr.Character)
			end
		end
	end)
end

track(RunService.Stepped:Connect(function()
	if not alive() then
		return
	end
	applyNoPlayerCollisions()
end))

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
	local args = tpack(...)
	local res = nil
	task.spawn(function()
		setIdentitySafe(2)
		res = tpack(pcall(fn, tunpack(args, 1, args.n)))
	end)
	local t0 = os.clock()
	while not res and (os.clock() - t0) < 2 do
		task.wait()
	end
	if not res then
		return false, "timeout"
	end
	return tunpack(res, 1, res.n)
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
	InventoryDB = "InventoryDB",
	FurnitureDB = "FurnitureDB",
	CurrencyPiles = "new:CurrencyPiles",
	CurrencyPilesNet = "new:CurrencyPilesNet",
	DailiesNet = "new:DailiesNetService",
	LuresNet = "new:LuresNet",
	ForcedState = "MinigameForcedState",
	CharWrapper = "CharWrapperClient",
	MinigameMgr = "MinigameClientManager",
	MinigameReg = "new:MinigameRegistry",
	MinigameJoinPopups = "MinigameJoinPopups",
	Promise = "package:Promise",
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
	end)
end)

local G = { load = loadMod, API = RS:FindFirstChild("API") }
function G.asGame(fn, ...)
	if type(fn) ~= "function" then
		return false, "not a function"
	end
	return asGameCall(fn, ...)
end

local DialogHookState = {
	installed = false,
	origQueueWithOverride = nil,
	hookedDialogApp = nil,
	origJoinPopupsFns = {},
	hookedJoinPopups = nil,
}

local function make_suppressed_dialog_tuple()
	local noop = function() end
	local prom = Mod.Promise or loadMod("package:Promise", "Promise")
	if type(prom) == "table" and type(prom.resolve) == "function" then
		local ok, p = pcall(prom.resolve, "No", false)
		if ok and p ~= nil then
			return p, noop
		end
	end
	local stub = {
		andThen = function(self) return self end,
		catch = function(self) return self end,
		finally = function(self, cb)
			if type(cb) == "function" then
				pcall(cb)
			end
			return self
		end,
		cancel = noop,
		await = function() return false, "No", false end,
	}
	return stub, noop
end

local function close_dialog_app()
	pcall(function()
		local mgr = Mod.UIManager
		local app = mgr and (
			(type(mgr.get_app_instance) == "function" and select(2, pcall(mgr.get_app_instance, "DialogApp")))
			or (mgr.apps and mgr.apps.DialogApp)
		)
		if app then
			if type(app.close) == "function" then pcall(app.close, app) end
			if type(app.hide) == "function" then pcall(app.hide, app) end
		end
		if mgr then
			if type(mgr.set_app_visibility) == "function" then pcall(mgr.set_app_visibility, "DialogApp", false) end
			if type(mgr.close_app) == "function" then pcall(mgr.close_app, "DialogApp") end
		end
		local pg = LP and LP:FindFirstChildOfClass("PlayerGui")
		if pg then
			for _, child in ipairs(pg:GetChildren()) do
				if child:IsA("ScreenGui") and child.Enabled then
					local n = string.lower(child.Name)
					if n == "dialogapp"
						or (n:find("minigame", 1, true) and n:find("popup", 1, true))
						or n:find("joinpopup", 1, true)
						or n:find("checkboxdialog", 1, true)
					then
						child.Enabled = false
					end
				end
			end
		end
	end)
end

local function install_dialog_suppressor()
	pcall(function()
		local mgr = Mod.UIManager
		local app = mgr and (
			(type(mgr.get_app_instance) == "function" and select(2, pcall(mgr.get_app_instance, "DialogApp")))
			or (mgr.apps and mgr.apps.DialogApp)
		)
		if app and type(app.queue_with_override) == "function" and app ~= DialogHookState.hookedDialogApp then
			DialogHookState.hookedDialogApp = app
			DialogHookState.origQueueWithOverride = app.queue_with_override
			app.queue_with_override = function(self, opts, ...)
				if alive() and C.AutoMinigames and type(opts) == "table" then
					local kind = string.lower(tostring(opts.dialog_type or opts.kind or ""))
					local txt = string.lower(tostring(opts.text or ""))
					if kind:find("checkbox", 1, true) or txt:find("minigame", 1, true) or txt:find("teleport", 1, true) then
						close_dialog_app()
						return make_suppressed_dialog_tuple()
					end
				end
				local ok, p, cancelFn = pcall(DialogHookState.origQueueWithOverride, self, opts, ...)
				if not ok then
					return make_suppressed_dialog_tuple()
				end
				return p, (type(cancelFn) == "function" and cancelFn or function() end)
			end
		end

		local jp = Mod.MinigameJoinPopups or loadMod("MinigameJoinPopups", "MinigameJoinPopups")
		if jp then Mod.MinigameJoinPopups = jp end
		if type(jp) == "table" and jp ~= DialogHookState.hookedJoinPopups then
			DialogHookState.hookedJoinPopups = jp
			tclear(DialogHookState.origJoinPopupsFns)
			for _, fnName in ipairs({ "queue_minigame_prompt", "start_showing_popups", "try_show_invited_lobby_popup" }) do
				local orig = rawget(jp, fnName)
				if type(orig) == "function" then
					DialogHookState.origJoinPopupsFns[fnName] = orig
					jp[fnName] = function(...)
						if alive() and C.AutoMinigames then
							close_dialog_app()
							return
						end
						return orig(...)
					end
				end
			end
		end
		DialogHookState.installed = true
	end)
end

local function restore_dialog_suppressor()
	pcall(function()
		if DialogHookState.hookedDialogApp and DialogHookState.origQueueWithOverride then
			DialogHookState.hookedDialogApp.queue_with_override = DialogHookState.origQueueWithOverride
		end
		if DialogHookState.hookedJoinPopups then
			for fnName, orig in pairs(DialogHookState.origJoinPopupsFns) do
				if type(orig) == "function" then
					DialogHookState.hookedJoinPopups[fnName] = orig
				end
			end
		end
		tclear(DialogHookState.origJoinPopupsFns)
		DialogHookState.hookedDialogApp = nil
		DialogHookState.origQueueWithOverride = nil
		DialogHookState.hookedJoinPopups = nil
		DialogHookState.installed = false
	end)
end

local function safeDisconnect(conn)
	if conn and type(conn.Disconnect) == "function" then
		pcall(conn.Disconnect, conn)
	end
end

local function disconnectList(list)
	if type(list) ~= "table" then
		return
	end
	for i = 1, #list do
		safeDisconnect(list[i])
	end
	tclear(list)
end

do
	local function pulse()
		if not alive() or not C.AntiAFK then return end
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
				pcall(c.Disable, c)
				safeDisconnect(c)
			end
		end
		if LP and LP.Idled then
			track(LP.Idled:Connect(pulse))
		end
	end)

	local acc = 0
	track(RunService.Heartbeat:Connect(function(dt)
		if not alive() or not C.AntiAFK then return end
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
		if ok and v ~= nil then return v end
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
			if type(rem[method]) == "function" then return pcall(rem[method], rem, ...) end
			if type(rem[asyncMethod]) == "function" then return pcall(rem[asyncMethod], rem, ...) end
		end
	end
	local r = G.API and G.API:FindFirstChild(name)
	if r and type(r[method]) == "function" then return pcall(r[method], r, ...) end
	return false, "missing route: " .. tostring(name)
end

local function fireRoute(name, ...) return callRoute(false, name, ...) end
local function invokeRoute(name, ...) return callRoute(true, name, ...) end

local NewsPlayState = { busy = false, lastAt = 0, hookedInst = nil, enabledConn = nil }

local function triggerNewsAutoPlay(reason)
	if not alive() or not C.AutoNewsPlay then return false end
	if NewsPlayState.busy or (os.clock() - NewsPlayState.lastAt) < Cfg.NEWS_PLAY_COOLDOWN then return false end
	local mgr = Mod.UIManager
	local app = mgr and mgr.apps and mgr.apps.NewsApp
	local inst = app and app.instance
	if not app or not inst or inst.Enabled ~= true then return false end

	NewsPlayState.busy = true
	NewsPlayState.lastAt = os.clock()
	local ok = pcall(function()
		fireRoute("MainMenuAPI/AcceptTermsOfServiceAndPrivacyPolicy")
		task.wait(0.15)
		if type(app.hide) == "function" then
			pcall(app.hide, app)
		elseif mgr and type(mgr.set_app_visibility) == "function" then
			pcall(mgr.set_app_visibility, "NewsApp", false)
		else
			inst.Enabled = false
		end
	end)
	NewsPlayState.busy = false
	if ok then log("Auto Play News dismissed (" .. tostring(reason or "event") .. ")") end
	return ok
end

local function bindNewsAppWatcher()
	if not alive() then return end
	local mgr = Mod.UIManager
	local app = mgr and mgr.apps and mgr.apps.NewsApp
	local inst = app and app.instance
	if inst and inst ~= NewsPlayState.hookedInst then
		safeDisconnect(NewsPlayState.enabledConn)
		NewsPlayState.enabledConn = nil
		NewsPlayState.hookedInst = inst
		NewsPlayState.enabledConn = track(inst:GetPropertyChangedSignal("Enabled"):Connect(function()
			if alive() and C.AutoNewsPlay and inst.Enabled == true then
				task.defer(function() triggerNewsAutoPlay("EnabledChanged") end)
			end
		end))
		if inst.Enabled == true and C.AutoNewsPlay then
			task.defer(function() triggerNewsAutoPlay("initial") end)
		end
	end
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
	if type(pile) ~= "table" then return nil, nil end
	return pile.pending, pile.total_claimed
end

local function claimGingerbreadPile()
	pcall(function()
		local pileId = Cfg.GINGERBREAD_PILE_ID
		local ok = false
		local netMod = Mod.CurrencyPilesNet or requireDirect({ "new", "modules", "CurrencyPiles", "CurrencyPilesNet" })
		if netMod and type(netMod.Claim) == "table" and type(netMod.Claim.invoke_server_async) == "function" then
			ok = pcall(function() netMod.Claim:invoke_server_async(pileId) end)
		else
			ok = invokeRoute("CurrencyPiles/Claim", pileId)
		end
		log("Pile claim -> ok=" .. tostring(ok))
	end)
end

local function getBonusGingerbreadPending()
	local pending = select(1, getGingerbreadPileState())
	return tonumber(pending) or 0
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
	inIntermission = false,
	withinJoinWindow = false,
	watchedInteriorName = nil,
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
	adventStatus = "[ADVENT] Active",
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

local FurnitureFrenzyScript = {}
do
	local ffPath = RS:FindFirstChild("SharedModules")
		and RS.SharedModules:FindFirstChild("ContentPacks")
		and RS.SharedModules.ContentPacks:FindFirstChild("Winter2026")
		and RS.SharedModules.ContentPacks.Winter2026:FindFirstChild("Game")
		and RS.SharedModules.ContentPacks.Winter2026.Game:FindFirstChild("FurnitureFrenzy")

	local FurnitureFrenzyShared = (ffPath and requireDirect({ "SharedModules", "ContentPacks", "Winter2026", "Game", "FurnitureFrenzy", "FurnitureFrenzyShared" })) or {}

	local DEBUG = false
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
	MainScript.autoEnterOnSearch = true

	local loopRunning, sessionGeneration, cycleRunning = false, 0, false
	local activeTween, cachedInterior, lastInteriorScanAt, emptyCycleStreak = nil, nil, 0, 0
	local lastScanPrintAt, lastEnterAttemptAt = 0, 0
	local enteredOnStart = false
	local capturedController = nil

	local function logInfo(...)
		if DEBUG then
			local parts = {}
			for i = 1, select("#", ...) do parts[i] = tostring(select(i, ...)) end
			pushDebugLog("SCRIPT", "[FF] " .. table.concat(parts, " "))
		end
	end

	local function logWarn(...)
		local parts = {}
		for i = 1, select("#", ...) do parts[i] = tostring(select(i, ...)) end
		pushDebugLog("WARN", "[FF] " .. table.concat(parts, " "))
	end

	local function setState(newState, detail)
		if MainScript.state ~= newState then
			MainScript.state = newState
			if DEBUG then
				if detail ~= nil then
					pushDebugLog("SCRIPT", ("[FF] state -> %s | %s"):format(tostring(newState), tostring(detail)))
				else
					pushDebugLog("SCRIPT", ("[FF] state -> %s"):format(tostring(newState)))
				end
			end
		end
	end

	local function getRootPart() return getSafeRootPart() end
	local function isInstanceAlive(inst) return typeof(inst) == "Instance" and inst.Parent ~= nil and inst:IsDescendantOf(Workspace) end

	local function getPivotCFrame(target)
		if typeof(target) == "Instance" then
			if not isInstanceAlive(target) then return nil end
			if target:IsA("BasePart") then return target.CFrame end
			if target:IsA("Model") then
				local ok, cf = pcall(target.GetPivot, target)
				return ok and cf or nil
			end
			if target:IsA("Attachment") then return target.WorldCFrame end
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
			if node then return node end
			for _, desc in ipairs(staticMap:GetDescendants()) do
				if desc:IsA("BasePart") then
					local low = string.lower(desc.Name)
					if low:find("furniture_frenzy", 1, true) or low:find("furniturefrenzy", 1, true) then
						return desc
					end
				end
			end
		end
		return nil
	end

	local function getTeleportLocationCFrame()
		local node = findJoinCirclePart()
		return node and getPivotCFrame(node) or nil
	end

	local function isFurnitureInteriorMatch(inst)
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
		if isFurnitureInteriorMatch(cachedInterior) and (now - lastInteriorScanAt) < 1.5 then
			return cachedInterior
		end
		lastInteriorScanAt = now

		local interiorsFolder = Workspace:FindFirstChild("Interiors")
		if not interiorsFolder then
			cachedInterior = nil
			return nil
		end

		local root = getRootPart()
		local children = interiorsFolder:GetChildren()
		local best = nil

		for _, child in ipairs(children) do
			if isFurnitureInteriorMatch(child) then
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
		if best and (now - lastScanPrintAt) >= SCAN_LOG_INTERVAL then
			lastScanPrintAt = now
			logInfo(("scan: found %s"):format(best.Name))
		end
		return best
	end

	function MainScript.enterCandyShoppe(destinationId, joinZoneDestinationId)
		local im = Mod.InteriorsM
		if im and im.entering == true then return false end
		local destId = destinationId or DESTINATION_ID
		local zoneId = joinZoneDestinationId or JOIN_ZONE_DESTINATION_ID
		local destinationCFrame = getTeleportLocationCFrame()
		local options = destinationCFrame and { destination_cframe = destinationCFrame, spawn_cframe = destinationCFrame } or nil
		if not im or type(im.enter) ~= "function" then return false end

		local ok, res = pcall(function()
			if options then return im.enter(destId, zoneId, options) end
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
					pcall(function() root.CFrame = destinationCFrame * CFrame.new(0, DEFAULT_HOVER_OFFSET, 0) end)
				end
			end)
		end
		cachedInterior = nil
		return res
	end

	function MainScript.enterJoinCircle()
		local circle = findJoinCirclePart()
		local root = getRootPart()
		if circle and root and isInstanceAlive(root) then
			local cf = getPivotCFrame(circle)
			if cf then
				pcall(function() root.CFrame = cf * CFrame.new(0, DEFAULT_HOVER_OFFSET, 0) end)
			end
		end
		return MainScript.enterCandyShoppe(DESTINATION_ID, JOIN_ZONE_DESTINATION_ID)
	end

	function MainScript.setController(controller)
		if type(controller) == "table" and type(controller.messages) == "table" then
			capturedController = controller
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
		if type(binding) ~= "table" or type(binding.fire_server) ~= "function" then return false end
		local args = tpack(...)
		local ok, err = pcall(function() binding:fire_server(tunpack(args, 1, args.n)) end)
		if not ok then logWarn("controller fire_server failed:", messageKey, err) end
		return ok
	end

	local function isRewardsScreenVisible()
		local guiObj = LP and LP:FindFirstChildOfClass("PlayerGui")
		local rewardsApp = guiObj and guiObj:FindFirstChild("MinigameRewardsApp")
		return rewardsApp ~= nil and rewardsApp:IsA("GuiObject") and rewardsApp.Visible
	end

	local function isStaticGameInactive()
		local stateNode = Workspace:FindFirstChild("StaticMap") and Workspace.StaticMap:FindFirstChild(MINIGAME_ID .. "_minigame_state")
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
		return isFurnitureInteriorMatch(session.interior) or findFurnitureInterior() ~= nil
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
		local ok, remote = pcall(rc.get, "MinigameAPI/MessageServer")
		if not ok or not remote or type(remote.FireServer) ~= "function" then return false end
		local args = tpack(...)
		return pcall(function() remote:FireServer(MINIGAME_ID, messageName, tunpack(args, 1, args.n)) end)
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
					local dist = 1e6
					if nearPivot and isInstanceAlive(part) then
						local p2 = getPivotCFrame(part)
						if p2 then dist = (nearPivot.Position - p2.Position).Magnitude end
					elseif origin and isInstanceAlive(part) then
						local p2 = getPivotCFrame(part)
						if p2 then dist = (p2.Position - origin).Magnitude end
					end
					if dist < bestDist then
						bestDist, bestEntry, bestCb = dist, entry, cb
					end
				end
			end
		end
		if not bestCb then return false end
		if pcall(bestCb, bestEntry) then return true end
		return pcall(bestCb)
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
			if (expectedName == nil and equipped ~= nil) or equipped == expectedName then return true end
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
			if not isSessionActive(MainScript.activeSession) or not isInstanceAlive(root) then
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
		if (now - MainScript.lastPickUpAt) < 0.14 then return false end
		local phase = getControllerPhase()
		if phase ~= nil and phase ~= "Placing" then return false end
		local resolvedName = furnitureName or (typeof(piece) == "Instance" and (piece:GetAttribute(FurnitureFrenzyShared.FURNITURE_NAME_ATTRIBUTE) or piece.Name))
		if type(resolvedName) == "string" and resolvedName ~= "" then
			if fireControllerMessage("pick_up_furniture", resolvedName) then
				MainScript.lastPickUpAt = now
				return true
			end
		end
		if tryTriggerRegisteredInteraction("Pick Up Furniture", piece) then
			MainScript.lastPickUpAt = now
			return true
		end
		if type(resolvedName) == "string" and resolvedName ~= "" and fireRouterMessage("pick_up_furniture", resolvedName) then
			MainScript.lastPickUpAt = now
			return true
		end
		return false
	end

	function MainScript.tryPlaceFurniture(session, placementPiece, placementId)
		if not isSessionActive(session) or type(placementId) ~= "string" or placementId == "" then return false end
		local now = os.clock()
		if (now - MainScript.lastPlaceAt) < 0.14 then return false end
		if typeof(placementPiece) == "Instance" and not isInstanceAlive(placementPiece) then return false end
		if fireControllerMessage("place_furniture", placementId) then
			MainScript.lastPlaceAt = now
			return true
		end
		if tryTriggerRegisteredInteraction("Place Furniture", placementPiece) then
			MainScript.lastPlaceAt = now
			return true
		end
		if fireRouterMessage("place_furniture", placementId) then
			MainScript.lastPlaceAt = now
			return true
		end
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
		local interior = isFurnitureInteriorMatch(session.interior) and session.interior or findFurnitureInterior()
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
								pending[#pending + 1] = {
									placementId = piece.Name,
									model = piece,
									furnitureName = (type(fname) == "string" and fname ~= "") and fname or nil,
									part = part,
									target = targetObj,
									position = cf.Position,
								}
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
		local interior = isFurnitureInteriorMatch(session.interior) and session.interior or findFurnitureInterior()
		if not interior then return nil end
		local view = capturedController and rawget(capturedController, "view")
		local depotPieces = view and rawget(view, "depot_pieces")
		if type(depotPieces) == "table" then
			local entry = depotPieces[furnitureName]
			if type(entry) == "table" and typeof(entry.position) == "Vector3" then return entry.position end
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
		if #pending == 0 then
			emptyCycleStreak = emptyCycleStreak + 1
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
					if pickedUp then pickedUp = MainScript.waitForEquippedFurniture(furnitureName, EQUIP_TIMEOUT) end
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
				local cooldown = (emptyCycleStreak > 0) and EMPTY_BACKOFF_SECONDS or 0.75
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
					if not isExternalMinigameBusy() and not isRewardsScreenVisible() and not isStaticGameInactive() then
						local interior = findFurnitureInterior()
						if interior then
							sessionGeneration = sessionGeneration + 1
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
		startSupervisorLoop()
		return true
	end

	function MainScript.stop()
		sessionGeneration = sessionGeneration + 1
		cancelActiveTween()
		MainScript.activeSession = nil
		cachedInterior = nil
		capturedController = nil
		cycleRunning = false
		emptyCycleStreak = 0
		enteredOnStart = false
		setState("stopped", "session destroyed")
	end

	task.defer(function() pcall(MainScript.runAuto) end)
end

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

	local activeProbe, cachedScene, cachedShutterBtn = nil, nil, nil
	local lastUiScan, lastStateSig, lastShotAt, lastSubmitAt = 0, nil, 0, 0
	local photoDebugWrapped = false
	local shotCountByEnc, shotCountByKind, photographedKinds = {}, {}, {}

	local function safe_rawget(tbl, key)
		if type(tbl) ~= "table" then return nil end
		local ok, val = pcall(rawget, tbl, key)
		return ok and val or nil
	end

	local function resolve_fn(tbl, name)
		if type(tbl) ~= "table" then return nil end
		local direct = safe_rawget(tbl, name)
		if type(direct) == "function" then return direct end
		local okMt, mt = pcall(getmetatable, tbl)
		if okMt and type(mt) == "table" then
			local idx = safe_rawget(mt, "__index")
			if type(idx) == "table" and type(idx[name]) == "function" then return idx[name] end
			if type(mt[name]) == "function" then return mt[name] end
		end
		return nil
	end

	local function is_scene_valid(scene)
		if type(scene) ~= "table" or safe_rawget(scene, "is_destroyed") == true then return false end
		local folder = safe_rawget(scene, "folder")
		return typeof(folder) == "Instance" and folder.Parent == Workspace
	end

	pcall(function()
		if type(WildlifeTourTestOverrides) == "table" then
			local probeFn = resolve_fn(WildlifeTourTestOverrides, "probe")
			if probeFn then
				local okP, p = pcall(probeFn)
				if okP and type(p) == "table" then activeProbe = p end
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
					if type(sceneObj) == "table" then cachedScene = sceneObj end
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
				if okP and type(p) == "table" then activeProbe = p end
			end
		end
		local probe = activeProbe
		local scene = nil
		if type(probe) == "table" then
			local sceneGetter = resolve_fn(probe, "scene")
			if sceneGetter then
				local okS, s = pcall(sceneGetter)
				if okS and is_scene_valid(s) then scene = s; cachedScene = s end
			else
				local rawScene = safe_rawget(probe, "scene")
				if is_scene_valid(rawScene) then scene = rawScene; cachedScene = rawScene end
			end
		end
		if not scene and is_scene_valid(cachedScene) then scene = cachedScene end
		return probe, scene
	end

	local function get_shots_taken(probe)
		if type(probe) ~= "table" then return 0 end
		local fn = resolve_fn(probe, "shots_taken")
		if fn then
			local ok, val = pcall(fn)
			if ok and type(val) == "number" then return val end
		end
		local rawVal = safe_rawget(probe, "shots_taken")
		return type(rawVal) == "number" and rawVal or 0
	end

	local function is_probe_locked(probe)
		if type(probe) ~= "table" then return false end
		for _, key in ipairs({ "are_photos_locked", "is_touch_shutter_locked", "is_frame_held", "is_capture_pending" }) do
			local fn = resolve_fn(probe, key)
			if fn then
				local ok, res = pcall(fn)
				if ok and res == true then return true end
			elseif safe_rawget(probe, key) == true then
				return true
			end
		end
		return false
	end

	local function clear_camera_aim()
		local setAimFn = resolve_fn(WildlifeTourTestOverrides, "set_aim")
		if setAimFn then pcall(setAimFn, nil) end
	end

	local function reset_round_tracking()
		tclear(shotCountByEnc)
		tclear(shotCountByKind)
		tclear(photographedKinds)
		cachedScene = nil
		cachedShutterBtn = nil
		clear_camera_aim()
	end

	local function check_minigame_state()
		local wsFolder = Workspace:FindFirstChild("WildlifeTourWildlifeScene")
		local inFolder = wsFolder ~= nil and wsFolder:IsA("Folder")
		if not inFolder then
			if lastStateSig ~= "IDLE" then lastStateSig = "IDLE"; reset_round_tracking() end
			return false, nil, nil
		end
		local probe, scene = get_live_probe_and_scene()
		local shotsVal = get_shots_taken(probe)
		local locked = is_probe_locked(probe)
		local kindCount = 0
		for _ in pairs(photographedKinds) do kindCount = kindCount + 1 end
		local sig = tostring(inFolder) .. "|" .. tostring(probe ~= nil) .. "|" .. tostring(scene ~= nil) .. "|" .. tostring(shotsVal) .. "|" .. tostring(kindCount) .. "|" .. tostring(locked)
		if sig ~= lastStateSig then lastStateSig = sig end
		return inFolder and scene ~= nil and not locked, probe, scene
	end

	local function is_new_or_under_cap(kind, encId)
		if kind == nil then return false end
		local isGreeterFn = resolve_fn(WildlifeTourGreeter, "is_greeter")
		if isGreeterFn then
			local okG, isGr = pcall(isGreeterFn, kind)
			if okG and isGr == true then return false end
		end
		if photographedKinds[kind] == true then return false end
		local kindKey = tostring(kind)
		if (shotCountByKind[kindKey] or 0) >= 2 then return false end
		if encId ~= nil and (shotCountByEnc[tostring(encId)] or 0) >= 2 then return false end
		return true
	end

	local function get_pet_target_position(pet)
		if type(pet) ~= "table" then return nil end
		local shape = safe_rawget(pet, "shape")
		local poseBoxFn = resolve_fn(WildlifeTourWildPet, "pose_box")
		if shape and poseBoxFn then
			local okBox, cf, bMin, bMax = pcall(poseBoxFn, shape)
			if okBox and typeof(cf) == "CFrame" and typeof(bMin) == "Vector3" and typeof(bMax) == "Vector3" then
				return cf * ((bMin + bMax) / 2)
			end
		end
		local anchor = shape and safe_rawget(shape, "anchor")
		if typeof(anchor) == "Instance" and anchor:IsA("BasePart") then return anchor.Position end
		local model = safe_rawget(pet, "model")
		if typeof(model) == "Instance" and model:IsA("Model") then
			local okP, piv = pcall(model.GetPivot, model)
			if okP and typeof(piv) == "CFrame" then return piv.Position end
		end
		return nil
	end

	local function find_best_visible_pet(probe, scene)
		local cam = Workspace.CurrentCamera
		if not cam or type(scene) ~= "table" then return nil end
		local aimedFn = resolve_fn(scene, "aimed")
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		local excludeList = { safe_rawget(scene, "folder") }
		local myChar = getPlayerCharModel()
		if myChar then excludeList[#excludeList + 1] = myChar end
		local sleighObj = nil
		if type(probe) == "table" then
			local slFn = resolve_fn(probe, "sleigh")
			if slFn then
				local okSl, sl = pcall(slFn)
				if okSl and typeof(sl) == "Instance" then
					sleighObj = sl
					excludeList[#excludeList + 1] = sl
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
				if is_new_or_under_cap(kind, encId) then return target, kind, encId, sleighObj end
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
			if bestPet then return bestPet, bestKind, bestEnc, sleighObj end
		end
		return nil
	end

	local function aim_camera_at_pet(pet, sleighObj)
		local cam = Workspace.CurrentCamera
		local setAimFn = resolve_fn(WildlifeTourTestOverrides, "set_aim")
		local yawOfFn = resolve_fn(WildlifeTourMotions, "yaw_of")
		local yawDeltaFn = resolve_fn(WildlifeTourMotions, "yaw_delta")
		if not cam or not setAimFn or not yawOfFn or not yawDeltaFn then return false end
		local targetPos = get_pet_target_position(pet)
		if not targetPos then return false end
		local eyePos = cam.CFrame.Position
		local headingLook = cam.CFrame.LookVector
		if typeof(sleighObj) == "Instance" and sleighObj:IsA("Model") and sleighObj.PrimaryPart then
			headingLook = sleighObj.PrimaryPart.CFrame.LookVector
			local eyeOffset = safe_rawget(WildlifeTourDefinition, "EYE_OFFSET")
			if typeof(eyeOffset) == "Vector3" then eyePos = sleighObj.PrimaryPart.CFrame * eyeOffset end
		end
		local delta = targetPos - eyePos
		if delta.Magnitude < 1 then return false end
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
			if cachedShutterBtn:IsA("GuiButton") and cachedShutterBtn.Visible and cachedShutterBtn.Active then return cachedShutterBtn end
		end
		if (now - lastUiScan) < 8.0 or not LP then return nil end
		lastUiScan = now
		local pGui = LP:FindFirstChildOfClass("PlayerGui")
		if not pGui then return nil end
		for _, desc in ipairs(pGui:GetDescendants()) do
			if desc:IsA("GuiButton") then
				local nLower = string.lower(desc.Name)
				if nLower:find("shutter", 1, true) or nLower:find("camera", 1, true) or nLower:find("photo", 1, true) or nLower:find("snap", 1, true) or nLower:find("capture", 1, true) then
					cachedShutterBtn = desc
					if desc.Visible and desc.Active then return desc end
				end
			end
		end
		return nil
	end

	local function trigger_shot(now)
		local didRequest = false
		local reqFn = resolve_fn(WildlifeTourTestOverrides, "request_shot")
		if reqFn and pcall(reqFn) then didRequest = true end
		local didUi = false
		if typeof(firesignal) == "function" then
			local btn = get_shutter_button(now)
			if btn and btn.Visible and btn.Active then
				pcall(firesignal, btn.Activated)
				didUi = true
			end
		end
		return didRequest or didUi
	end

	local function try_submit_round(probe, now)
		if (now - lastSubmitAt) < 2.5 then return end
		local did = false
		if type(probe) == "table" then
			for _, key in ipairs({ "submit", "finish", "submit_ride" }) do
				local fn = resolve_fn(probe, key)
				if fn then pcall(fn); did = true end
			end
		end
		local shotsVal = get_shots_taken(probe)
		local getRideFn = resolve_fn(WildlifeTourAlbum, "get_ride")
		local queueFn = resolve_fn(WildlifeTourPostGame, "queue")
		if shotsVal > 0 and getRideFn and not getRideFn() and queueFn then pcall(queueFn); did = true end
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
					if nLower:find("submit", 1, true) or tLower:find("submit", 1, true) then
						pcall(firesignal, desc.Activated)
						pcall(firesignal, desc.MouseButton1Click)
						did = true
					end
				end
			end
		end
		if did then lastSubmitAt = now end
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
						pushDebugLog("SCRIPT", string.format("[PhotoDebug:%s] args=%d", tostring(name), n))
						return orig(...)
					end
				end
				wrap_method(WildlifeTourPhotoDebug, "record")
				wrap_method(WildlifeTourPhotoDebug, "add_capture")
				wrap_method(WildlifeTourPhotoDebug, "show")
				wrap_method(WildlifeTourPhotoDebug, "save")
			end
		end)
	end

	function WildlifeTourScript.step()
		if not alive() or not C.AutoMinigames then clear_camera_aim(); return end
		local now = os.clock()
		local canShoot, probe, scene = check_minigame_state()
		if probe or Workspace:FindFirstChild("WildlifeTourWildlifeScene") then try_submit_round(probe, now) end
		if canShoot and scene then
			setStatus("Wildlife Tour: shooting photos...")
			local target, kind, encId, sleighObj = find_best_visible_pet(probe, scene)
			if target and (now - lastShotAt) >= 1.2 then
				lastShotAt = now
				aim_camera_at_pet(target, sleighObj)
				local kindKey = tostring(kind)
				shotCountByKind[kindKey] = (shotCountByKind[kindKey] or 0) + 1
				if shotCountByKind[kindKey] >= 2 then photographedKinds[kind] = true end
				if encId ~= nil then shotCountByEnc[tostring(encId)] = (shotCountByEnc[tostring(encId)] or 0) + 1 end
				trigger_shot(os.clock())
				task.delay(0.15, clear_camera_aim)
			end
		end
	end

	function WildlifeTourScript.stop()
		clear_camera_aim()
		reset_round_tracking()
	end

	task.spawn(function()
		while alive() do
			if not C.AutoMinigames then
				task.wait(1.0)
			else
				pcall(WildlifeTourScript.step)
				task.wait(0.45)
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

local function getInvCat(cat)
	local inv = readClientData("inventory")
	return (type(inv) == "table" and type(inv[cat]) == "table") and inv[cat] or {}
end

local function normalizeSeconds(ts)
	local n = tonumber(ts)
	if not n or n <= 0 then return nil end
	return (n > 1e11) and (n / 1000) or n
end

local function friendlyItemName(id)
	if type(id) ~= "string" or id == "" then return "Unknown" end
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
	return (id:gsub("^lures_%d+_", ""):gsub("_", " "))
end

local function formatRemainingHMS(sec)
	local total = math.max(0, math.floor(sec))
	return string.format("%02d:%02d:%02d", math.floor(total / 3600), math.floor((total % 3600) / 60), total % 60)
end

local function getLiveNow()
	if Mod.LiveOpsTime and type(Mod.LiveOpsTime.now) == "function" then
		local ok, v = pcall(Mod.LiveOpsTime.now)
		if ok and type(v) == "number" then return v end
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
		{ id = Cfg.MINIGAME_ID, key = "prophunt_2026_cycle_timestamp" },
		{ id = Cfg.WILDLIFE_ID, key = "wildlife_tour_cycle_timestamp" },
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
		if ts and (ts - now) <= guard then return true end
	end
	return false
end

local function getLocName()
	local im = Mod.InteriorsM
	if not im or type(im.get_current_location) ~= "function" then return nil end
	local ok, loc = pcall(im.get_current_location)
	if not ok or type(loc) ~= "table" then return nil end
	if type(loc.destination_id) == "string" and loc.destination_id ~= "" then return loc.destination_id end
	if type(loc.location_name) == "string" and loc.location_name ~= "" then return loc.location_name end
	return nil
end

local function getActiveInteriorGameMode()
	local ints = Workspace:FindFirstChild("Interiors")
	if ints then
		for _, child in ipairs(ints:GetChildren()) do
			local name = child.Name
			if string.sub(name, 1, 18) == "ProphuntInterior::" then return "prophunt", child end
			if string.sub(name, 1, 21) == "WildlifeTourInterior::" then return "wildlife", child end
			if string.sub(name, 1, 23) == "FurnitureFrenzyInterior" then return "furniture_frenzy", child end
		end
	end
	if Workspace:FindFirstChild("WildlifeTourWildlifeScene") then return "wildlife", Workspace.WildlifeTourWildlifeScene end
	return nil, nil
end

local function isAnyMinigameInteriorActive() return getActiveInteriorGameMode() ~= nil end
local function isInPropHuntWorkspace() return getActiveInteriorGameMode() == "prophunt" end
local function isInWildInt() return getActiveInteriorGameMode() == "wildlife" end

local function hasWatchedInteriorPresent()
	local ints = Workspace:FindFirstChild("Interiors")
	if not ints then return nil end
	for name in pairs(WATCHED_INTERIORS) do
		if ints:FindFirstChild(name) then return name end
	end
	return nil
end

local function findInteriorJoinZone(interiorName)
	if not interiorName then return nil end
	local ints = Workspace:FindFirstChild("Interiors")
	local intModel = ints and ints:FindFirstChild(interiorName)
	if not intModel then return nil end
	if interiorName == "Christmas2026ToyShop" then
		local jz = intModel:FindFirstChild("prophunt_2026_join_zone", true)
		return (jz and jz:FindFirstChild("Ring", true)) or jz
	elseif interiorName == "WinterWildernessInterior" then
		return intModel:FindFirstChild("JoinCircle", true) or intModel:FindFirstChild("wildlife_tour_join_zone", true)
	elseif interiorName == "CandyShoppeInterior" then
		return intModel:FindFirstChild("furniture_frenzy_join_zone", true) or intModel:FindFirstChild("JoinCircle", true)
	end
	return nil
end

local function getCharParts(char)
	if not char or typeof(char) ~= "Instance" or not char.Parent then return nil, nil, nil end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local hrp = char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart
	if not hum or not hrp or not hrp:IsA("BasePart") or not hrp.Parent then return nil, nil, nil end
	return char, hum, hrp
end

local function getTargetCF(target)
	if not target or not target.Parent then return nil, nil end
	if target:IsA("BasePart") then return target.CFrame, target end
	if target:IsA("Model") then return target:GetPivot(), target.PrimaryPart end
	local p = target:FindFirstChildWhichIsA("BasePart", true)
	return p and p.CFrame or nil, p
end

local function touchParts(char, targetPart)
	if typeof(firetouchinterest) ~= "function" or not char or not targetPart then return end
	local part = targetPart:IsA("BasePart") and targetPart or targetPart:FindFirstChildWhichIsA("BasePart", true)
	local hrp = part and (char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart)
	if hrp and hrp:IsA("BasePart") and hrp.Parent and part.Parent then
		pcall(firetouchinterest, hrp, part, 0)
		task.wait(Cfg.TOUCH_HOLD)
		if hrp.Parent and part.Parent then pcall(firetouchinterest, hrp, part, 1) end
	end
end

local function isBlockedByMinigameGate()
	if isAnyMinigameInteriorActive() then return true end
	if CircleLock.active or MgState.isJoining or MgState.waitingStart or MgState.inIntermission or MgState.withinJoinWindow then return true end
	return isAnyMinigameAboutToStart()
end

local function syncWildlifeRideCount()
	pcall(function()
		local active = isInWildInt()
		if (not active) and type(Mod.WildAlbum) == "table" and type(Mod.WildAlbum.get_ride) == "function" then
			local ok, ride = pcall(Mod.WildAlbum.get_ride)
			active = ok and (ride ~= nil)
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
	if not im or type(im.enter) ~= "function" or im.entering == true then return false end
	local settings = type(opts) == "table" and opts or {}
	if pcall(im.enter, dest, door, settings, nil) then return true end
	setIdentitySafe(2)
	return pcall(im.enter, dest, door, settings, nil)
end

local function releaseCircleLock()
	CircleLock.active = false
	CircleLock.minigameId = nil
	CircleLock.interiorName = nil
	CircleLock.zoneRef = nil
	CircleLock.lockedAt = 0
	safeDisconnect(CircleLock.holdConn)
	CircleLock.holdConn = nil
end

local function enforceCircleAnchor(forceTouch)
	if not CircleLock.active or not alive() or isAnyMinigameInteriorActive() then
		releaseCircleLock()
		return
	end
	local interiorName = CircleLock.interiorName or hasWatchedInteriorPresent()
	local jz = findInteriorJoinZone(interiorName)
	if not jz then return end
	CircleLock.zoneRef = jz
	local char, hum, hrp = getCharParts(getPlayerCharModel())
	if not (char and hum and hrp) then return end
	local cf, tp = getTargetCF(jz)
	if not cf then return end
	if (os.clock() - CircleLock.lastTpAt) >= 1.25 then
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
	if isAnyMinigameInteriorActive() then releaseCircleLock(); return end
	CircleLock.active = true
	CircleLock.minigameId = mgId or CircleLock.minigameId
	CircleLock.interiorName = interiorName or CircleLock.interiorName
	CircleLock.lockedAt = os.clock()
	if not CircleLock.holdConn then
		CircleLock.holdConn = track(RunService.Heartbeat:Connect(function()
			if not alive() or not CircleLock.active then return end
			if isAnyMinigameInteriorActive() then releaseCircleLock(); return end
			enforceCircleAnchor(false)
		end))
	end
	enforceCircleAnchor(true)
end

local function cancelCandyTween()
	if MgState.activeCandyTween then
		pcall(MgState.activeCandyTween.Cancel, MgState.activeCandyTween)
		MgState.activeCandyTween = nil
	end
end

local function runPropHuntCandyStep()
	if not alive() or not C.AutoMinigames or not isInPropHuntWorkspace() then return false end
	local folder = Workspace:FindFirstChild("PropHuntCandy")
	if not folder then
		setStatus("Prop Hunt: in-game (no candy parts)")
		return false
	end
	for _, inst in ipairs(folder:GetDescendants()) do
		if not alive() or not C.AutoMinigames or not isInPropHuntWorkspace() then break end
		if inst:IsA("BasePart") then
			local char, hum, hrp = getCharParts(getPlayerCharModel())
			if char and hum and hrp then
				setStatus("Prop Hunt: tweening candy...")
				local goalCf = inst.CFrame + Vector3.new(0, 2.2, 0)
				local dist = (hrp.Position - goalCf.Position).Magnitude
				local speed = math.max(tonumber(C.TweenSpeed) or 52, 1)
				local dur = math.clamp(dist / speed, Cfg.TWEEN_MIN_DUR, Cfg.TWEEN_MAX_DUR)
				cancelCandyTween()
				pcall(function()
					hum.Sit = false
					hrp.Anchored = false
				end)
				local tw = TweenService:Create(hrp, TweenInfo.new(dur, Enum.EasingStyle.Linear), { CFrame = goalCf })
				MgState.activeCandyTween = tw
				tw:Play()
				local t0 = os.clock()
				while alive() and tw.PlaybackState == Enum.PlaybackState.Playing and (os.clock() - t0) < (dur + 0.5) do
					if not isInPropHuntWorkspace() then break end
					task.wait(0.05)
				end
				cancelCandyTween()
				touchParts(char, inst)
				task.wait(Cfg.HIDER_INT)
			end
		end
	end
	return true
end

local lastBoundInteriorsFolder = nil
local function bindMinigameInteriorsWatcher(force)
	local existing = Workspace:FindFirstChild("Interiors")
	if not force and existing == lastBoundInteriorsFolder and #MgState.interiorsConns > 0 then return end
	lastBoundInteriorsFolder = existing
	disconnectList(MgState.interiorsConns)
	local function attach(folder)
		if not folder then return end
		MgState.interiorsConns[#MgState.interiorsConns + 1] = folder.ChildAdded:Connect(function(child)
			if not alive() or not child then return end
			if isMinigameInteriorName(child.Name) then
				releaseCircleLock()
				if SafetyFloor.part then SafetyFloor.part.CanCollide = false end
				MgState.wasInGame = true
				MgState.inIntermission = true
				close_dialog_app()
			end
		end)
	end
	if existing then attach(existing) end
end
bindMinigameInteriorsWatcher(true)

local function gotoMinigameInterior(mgId, fallbackDest, forceNow)
	if not alive() or (not C.AutoMinigames and not forceNow) or MgState.isJoining or isExternalMinigameBusy() then return false end
	if Mod.InteriorsM and Mod.InteriorsM.entering == true then return false end
	if not forceNow and (os.clock() - MgState.lastJoinClock) < 3.5 then return false end
	MgState.lastJoinClock = os.clock()
	MgState.isJoining = true
	MgState.waitingStart = true
	MgState.waitingClock = os.clock()
	MgState.withinJoinWindow = true
	MgState.activeAutoGame = mgId
	local cycleKey = (mgId == Cfg.MINIGAME_ID) and "prophunt_2026_cycle_timestamp" or ((mgId == Cfg.FURNITURE_ID) and "furniture_frenzy_cycle_timestamp" or "wildlife_tour_cycle_timestamp")
	MgState.queuedTs = select(1, getCycle(cycleKey))
	engageCircleLock(mgId, fallbackDest)
	enterSafe(fallbackDest, "MainDoor", {})
	fireRoute("MinigameAPI/AttemptJoin", mgId, true, {})
	MgState.isJoining = false
	return true
end

local function gotoFurnitureFrenzy(forceNow)
	return gotoMinigameInterior(Cfg.FURNITURE_ID, "CandyShoppeInterior", forceNow)
end

local function tpToClosestMinigameOnce(onlyIfDue)
	if not alive() or not C.AutoMinigames or MgState.isJoining or isExternalMinigameBusy() then return false end
	local closestId, remSec, ts = getClosestMinigame()
	local guard = (Cfg.TRIGGER_SEC or 50) + (Cfg.PRE_JOIN_BUFFER_SEC or 10)
	if not closestId then return false end
	if onlyIfDue and (remSec == nil or remSec > guard) then return false end
	local winKey = tostring(closestId) .. "_" .. tostring(ts or "now")
	if not onlyIfDue or not MgState.triggeredWindows[winKey] then
		MgState.triggeredWindows[winKey] = true
		MgState.withinJoinWindow = true
		if closestId == Cfg.MINIGAME_ID then
			task.spawn(gotoMinigameInterior, Cfg.MINIGAME_ID, "Christmas2026ToyShop", true)
		elseif closestId == Cfg.FURNITURE_ID then
			task.spawn(gotoFurnitureFrenzy, true)
		else
			task.spawn(gotoMinigameInterior, Cfg.WILDLIFE_ID, "WinterWildernessInterior", true)
		end
		return true
	end
	return false
end

local function runAutoDailies()
	if not alive() or not C.AutoDailies or MgState.isRunningDailies or not Mod.ClientData or not Mod.DailiesNet then return end
	MgState.isRunningDailies = true
	pcall(function()
		local dData = readClientData("dailies_manager")
		if type(dData) == "table" and type(dData.serialized_tabs) == "table" then
			for tabKey, tabData in pairs(dData.serialized_tabs) do
				if not alive() or not C.AutoDailies then break end
				local catId = type(tabData) == "table" and (tabData.tab_id or tabData.id) or tabKey
				if type(catId) == "string" then
					if type(Mod.DailiesNet.try_to_claim_tab_reward) == "function" then pcall(Mod.DailiesNet.try_to_claim_tab_reward, catId) end
					task.wait(Cfg.TAB_CLAIM_WAIT)
					if type(Mod.DailiesNet.try_to_claim_daily_rewards) == "function" then pcall(Mod.DailiesNet.try_to_claim_daily_rewards, catId) end
					task.wait(Cfg.DAILY_CLAIM_WAIT)
				end
			end
		end
	end)
	MgState.isRunningDailies = false
end

local function runAutoBuyOpenStickerPacks()
	if not alive() or not C.AutoBuyOpenStickerPacks or MgState.isRunningStickerPacks then return end
	MgState.isRunningStickerPacks = true
	pcall(function()
		local buyOk, buyRes = invokeRoute("ShopAPI/BuyItem", Cfg.STICKER_CATEGORY, Cfg.STICKER_KIND, { buy_count = Cfg.STICKER_BUY_COUNT })
		if not buyOk then pushDebugLog("WARN", "ShopAPI/BuyItem error: " .. tostring(buyRes)); return end
		task.wait(0.35)
		local gifts = getInvCat(Cfg.STICKER_CATEGORY)
		for key, entry in pairs(gifts) do
			if not alive() or not C.AutoBuyOpenStickerPacks then break end
			if type(entry) == "table" and tostring(entry.kind or entry.id or "") == Cfg.STICKER_KIND then
				local uid = (type(entry.unique) == "string" and entry.unique) or tostring(key)
				invokeRoute("LootBoxAPI/ExchangeItemForReward", Cfg.STICKER_KIND, uid)
				task.wait(0.35)
			end
		end
	end)
	MgState.isRunningStickerPacks = false
end

local function runKiosk()
	if not alive() or not C.AutoKiosk or MgState.isRunningKiosk then return end
	MgState.isRunningKiosk = true
	pcall(function()
		if Mod.GiftNet and Mod.GiftNet.BuyKioskGift then
			local maxP = (Mod.GiftConst and tonumber(Mod.GiftConst.KIOSK_DAILY_PURCHASE_LIMIT)) or 3
			for _ = 1, maxP do
				if not alive() or not C.AutoKiosk then break end
				pcall(function() Mod.GiftNet.BuyKioskGift:invoke_server_async(1) end)
				task.wait(0.5)
			end
		end
		local gifts = getInvCat("gifts")
		for key, entry in pairs(gifts) do
			if not alive() or not C.AutoKiosk then break end
			if type(entry) == "table" then
				local kind = tostring(entry.kind or entry.id or "")
				local low = string.lower(kind)
				if (low:find("winter", 1, true) or low:find("gift", 1, true)) and not low:find("sticker", 1, true) then
					invokeRoute("LootBoxAPI/ExchangeItemForReward", kind, tostring(entry.unique or key))
					task.wait(0.35)
				end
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
			if cur then claimPayout(cur) end
			if not payoutHooked and type(cd.register_callback) == "function" then
				payoutHooked = true
				cd.register_callback("playtime_payouts_manager", function(_, p11)
					if alive() then claimPayout(p11) end
				end)
			end
		end
	end)
end

local function claimAndBaitLures()
	if not C.AutoLure then return end
	pcall(function()
		local lureMgr = readClientData("lures_2023_lure_manager")
		local map = type(lureMgr) == "table" and lureMgr.lures_map
		if type(map) ~= "table" then return end
		local now = Workspace:GetServerTimeNow()
		if now <= 0 then now = os.time() end
		local k, ld = next(map)
		if not k or type(ld) ~= "table" then return end
		local rem = type(ld.lure_start_timestamp) == "number" and ((ld.lure_start_timestamp + Cfg.BAIT_DUR) - now) or nil
		local expired = type(rem) == "number" and rem <= 0
		if (ld.finished == true or ld.reward ~= nil or expired) and Mod.LuresNet and type(Mod.LuresNet.ClaimLure) == "table" then
			local cNow = os.clock()
			if MgState.managingLure and (cNow - MgState.lureLock) <= Cfg.LURE_TIMEOUT then return end
			MgState.managingLure = true
			MgState.lureLock = cNow
			task.spawn(function()
				pcall(function()
					local remObj = Mod.LuresNet.ClaimLure
					if type(remObj.invoke_server_async) == "function" then remObj:invoke_server_async(k) end
				end)
				MgState.managingLure = false
			end)
		end
	end)
end

local function updateAdventStatusAndClaim()
	if not Mod.ClientData then
		MgState.adventStatus = "[ADVENT] Waiting for ClientData"
		return MgState.adventStatus
	end
	pcall(function()
		local cyc = readClientData("advent_calendar_cycle")
		local mgr = readClientData("winter_2026_advent_manager")
		local day = type(cyc) == "table" and tonumber(cyc.identifier) or 0
		if day >= 1 and day <= 25 then
			local cl = type(mgr) == "table" and type(mgr.rewards_claimed) == "table" and mgr.rewards_claimed or {}
			local claimed = (tfind(cl, day) ~= nil) or (cl[day] ~= nil) or (cl[tostring(day)] ~= nil)
			if not claimed then
				local cNow = os.clock()
				if not MgState.claimingAdvent and (cNow - (MgState.adventTries[day] or 0)) >= Cfg.ADVENT_CD then
					MgState.claimingAdvent = true
					MgState.adventTries[day] = cNow
					MgState.adventStatus = string.format("[ADVENT] Day %d | Claiming...", day)
					task.spawn(function()
						pcall(function()
							local rem = Mod.RouterClient and type(Mod.RouterClient.get) == "function" and Mod.RouterClient.get("WinterEventAPI/AdventCalendarTryTakeReward")
							if rem and rem:IsA("RemoteFunction") then rem:InvokeServer(day) end
						end)
						MgState.claimingAdvent = false
					end)
				end
			else
				MgState.adventStatus = string.format("[ADVENT] Day %d | Claimed", day)
			end
		else
			MgState.adventStatus = "[ADVENT] No Active Day"
		end
	end)
	return MgState.adventStatus
end

local function getLureAndRewardsSummary()
	local lureMgr = readClientData("lures_2023_lure_manager")
	local daily = readClientData("dailies_manager")
	local inv = readClientData("inventory")
	if lureMgr == nil and daily == nil and inv == nil then
		return "[LURE] waiting for data...", "[REWARDS] waiting for data..."
	end
	local lureParts = {}
	if type(lureMgr) == "table" and type(lureMgr.lures_map) == "table" then
		local now = Workspace:GetServerTimeNow()
		if now <= 0 then now = os.time() end
		for _, entry in pairs(lureMgr.lures_map) do
			if type(entry) == "table" then
				local kindName = friendlyItemName(tostring(entry.lure_kind or "Box Lure"))
				local finishTs = normalizeSeconds(entry.finish_timestamp or entry.lure_finish_timestamp or entry.end_timestamp)
				local startTs = normalizeSeconds(entry.lure_start_timestamp or entry.start_timestamp)
				local targetFinish = finishTs or (startTs and (startTs + Cfg.BAIT_DUR) or nil)
				if entry.finished == true or (targetFinish and now >= targetFinish) then
					lureParts[#lureParts + 1] = kindName .. " (Ready)"
				elseif targetFinish and targetFinish > now then
					lureParts[#lureParts + 1] = kindName .. " [" .. formatRemainingHMS(targetFinish - now) .. "]"
				else
					lureParts[#lureParts + 1] = kindName .. " (Empty)"
				end
			end
		end
	end
	table.sort(lureParts)
	local lureText = "[LURE] " .. (#lureParts > 0 and table.concat(lureParts, " | ") or "None active")
	local giftCount = 0
	for _ in pairs((type(inv) == "table" and inv.gifts) or {}) do giftCount = giftCount + 1 end
	return lureText, string.format("[REWARDS] %d gifts", giftCount)
end

local function bucks() return tonumber(readClientData("money")) or 0 end
local function gingerbread() return tonumber(readClientData("gingerbread_2026")) or 0 end
local function agePotionsCount()
	local inv, n = readClientData("inventory"), 0
	for _, it in pairs((type(inv) == "table" and inv.food) or {}) do
		if type(it) == "table" and it.id == "pet_age_potion" then n = n + 1 end
	end
	return n
end

local function getMinigameTimersText()
	local pRem = getRemForCycle("prophunt_2026_cycle_timestamp")
	local wRem = getRemForCycle("wildlife_tour_cycle_timestamp")
	local fRem = getRemForCycle("furniture_frenzy_cycle_timestamp")
	return string.format("[MG] PH:%s WT:%s FF:%s [%s]",
		pRem and fmtMMSS(pRem) or "N/A",
		wRem and fmtMMSS(wRem) or "N/A",
		fRem and fmtMMSS(fRem) or "N/A",
		C.AutoMinigames and "AUTO ON" or "OFF")
end

local Pay = { autoAt = 0, busy = false, last = "-" }
function Pay:tick()
	if not (C.PayAuto and Mod.ClientData) or self.busy or (os.clock() - self.autoAt) < 60 then return end
	self.autoAt = os.clock()
	if (bucks() - (tonumber(C.PayKeep) or 0)) < 100 then return end
	self.busy = true
	pcall(function() fireRoute("PayAPI/Collect") end)
	self.busy = false
end

local commaState = { bucks = true, gingerbread = true }
local function formatByLayout(n, useCommas)
	local val = math.floor(tonumber(n) or 0)
	if not useCommas then return tostring(val) end
	return (tostring(val):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""):gsub("^%-,", "-"))
end

local function tally(t, now)
	if not t.start then t.start = now; t.last = now; t.gain = 0; t.lost = 0; return t end
	local delta = now - t.last
	if delta > 0 then t.gain = t.gain + delta elseif delta < 0 then t.lost = t.lost - delta end
	t.last = now
	return t
end

local function formatClock(sec)
	local total = math.max(0, sec)
	return string.format("%d:%02d:%02d:%02d", math.floor(total / 3600), math.floor((total % 3600) / 60), math.floor(total % 60), math.floor((total - math.floor(total)) * 100))
end

local function addActionButton(parent, btnText, onClick)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(1, 0, 0, 34)
	b.BackgroundColor3 = rgb(42, 62, 102)
	b.BorderSizePixel = 0
	b.Font = Enum.Font.BuilderSansBold
	b.TextSize = 13
	b.TextColor3 = rgb(255, 255, 255)
	b.Text = btnText
	b.ZIndex = 1000018
	b.Parent = parent
	addCorner(b, 8)
	addStroke(b, rgb(110, 134, 196), 1)
	track(b.Activated:Connect(function() pcall(onClick) end))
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
	lbl.TextColor3 = rgb(245, 248, 255)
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
	knob.BackgroundColor3 = rgb(255, 255, 255)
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
		local targetCol = state and rgb(63, 151, 104) or rgb(54, 66, 92)
		stateLbl.Text = state and "ON" or "OFF"
		stateLbl.TextColor3 = state and rgb(122, 224, 162) or rgb(165, 178, 200)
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
	topLbl.TextColor3 = rgb(245, 248, 255)
	topLbl.Font = Enum.Font.BuilderSansMedium
	topLbl.TextSize = 13
	topLbl.TextXAlignment = Enum.TextXAlignment.Left
	topLbl.ZIndex = 1000017
	topLbl.Parent = row

	local barBg = addCorner(Instance.new("Frame"), 5)
	barBg.Size = UDim2.new(1, -8, 0, 12)
	barBg.Position = UDim2.new(0, 4, 0, 28)
	barBg.BackgroundColor3 = rgb(45, 58, 86)
	barBg.BorderSizePixel = 0
	barBg.ZIndex = 1000017
	barBg.Parent = row

	local fill = addCorner(Instance.new("Frame"), 5)
	fill.Size = UDim2.fromScale(0, 1)
	fill.BackgroundColor3 = rgb(142, 158, 255)
	fill.BorderSizePixel = 0
	fill.ZIndex = 1000018
	fill.Parent = barBg

	local knob = addCorner(Instance.new("Frame"), 8)
	knob.Size = UDim2.fromOffset(16, 16)
	knob.AnchorPoint = Vector2.new(0.5, 0.5)
	knob.Position = UDim2.new(0, 0, 0.5, 0)
	knob.BackgroundColor3 = rgb(255, 255, 255)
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
			dragging = true; activeSliderInput = inp; updateFromX(inp.Position.X)
		end
	end))
	track(UIS.InputChanged:Connect(function(inp)
		if dragging and inp == activeSliderInput then updateFromX(inp.Position.X) end
	end))
	track(UIS.InputEnded:Connect(function(inp)
		if inp == activeSliderInput then dragging = false; activeSliderInput = nil end
	end))
end

addSwitchToggle(rightPanel, "Auto Minigames", C.AutoMinigames ~= false, function(v)
	C.AutoMinigames = v
	if v then
		install_dialog_suppressor()
		tclear(MgState.triggeredWindows)
		if not isAnyMinigameInteriorActive() and not isExternalMinigameBusy() then
			task.spawn(tpToClosestMinigameOnce, false)
		end
	else
		releaseCircleLock()
		pcall(WildlifeTourScript.stop)
		clearJoinHold()
	end
end)

addSwitchToggle(rightPanel, "Auto Play News", C.AutoNewsPlay ~= false, function(v)
	C.AutoNewsPlay = v
	if v then bindNewsAppWatcher(); task.defer(triggerNewsAutoPlay, "toggle") end
end)

addSwitchToggle(rightPanel, "Auto Lure", C.AutoLure ~= false, function(v) C.AutoLure = v end)
addSwitchToggle(rightPanel, "Auto Dailies", C.AutoDailies ~= false, function(v) C.AutoDailies = v end)
addSwitchToggle(rightPanel, "Hide Other Players", C.HidePlayers ~= false, function(v) C.HidePlayers = v end)
addSwitchToggle(rightPanel, "Anti-AFK", C.AntiAFK ~= false, function(v) C.AntiAFK = v end)
addSwitchToggle(rightPanel, "Auto Kiosk", C.AutoKiosk == true, function(v) C.AutoKiosk = v end)
addSwitchToggle(rightPanel, "Auto Pay Bucks", C.PayAuto == true, function(v) C.PayAuto = v end)
addSwitchToggle(rightPanel, "Auto Buy & Open Stickers", C.AutoBuyOpenStickerPacks == true, function(v) C.AutoBuyOpenStickerPacks = v end)
addSwitchToggle(rightPanel, "Auto Refresh Shop", C.AutoShopRefresh == true, function(v) C.AutoShopRefresh = v end)
addSwitchToggle(rightPanel, "Auto Buy Selected", C.AutoBuySelected == true, function(v) C.AutoBuySelected = v end)
addActionButton(rightPanel, "Claim Gingerbread Pile", claimGingerbreadPile)
addSlider(rightPanel, "Tween Speed", 16, 180, 2, C.TweenSpeed, "%s: %d", function(v) C.TweenSpeed = v; Cfg.TWEEN_SPEED = v end)
addSlider(rightPanel, "BG Transparency", 0, 1, 0.01, C.BgTransparency, "%s: %.2f", function(v) C.BgTransparency = v; backdrop.BackgroundTransparency = v end)

local function getTagColor(tag)
	if tag == "ERROR" then return rgb(255, 86, 102) end
	if tag == "WARN" then return rgb(255, 206, 76) end
	if tag == "CHAR" then return rgb(112, 224, 255) end
	return rgb(198, 220, 255)
end

local function copyLogList(list, label)
	local setClip = (type(setclipboard) == "function" and setclipboard) or (type(toclipboard) == "function" and toclipboard)
	if not setClip then pushDebugLog("WARN", "Clipboard unavailable"); return end
	local out = {}
	for i = #list, 1, -1 do out[#out + 1] = list[i].text end
	pcall(setClip, table.concat(out, "\n"))
	pushDebugLog("SCRIPT", "Copied " .. tostring(#out) .. " " .. label .. " lines")
end

DebugLog.uiRefresh = function()
	ui(function()
		if not alive() or not logScroll.Parent then return end
		for _, child in ipairs(logScroll:GetChildren()) do
			if child:IsA("TextLabel") then child:Destroy() end
		end
		local count = 0
		for i = 1, #DebugLog.entries do
			local e = DebugLog.entries[i]
			if DebugLog.filter == "ALL" or e.tag == DebugLog.filter then
				count = count + 1
				local rowLbl = Instance.new("TextLabel")
				rowLbl.Size = UDim2.new(1, -8, 0, 0)
				rowLbl.AutomaticSize = Enum.AutomaticSize.Y
				rowLbl.BackgroundTransparency = 1
				rowLbl.TextXAlignment = Enum.TextXAlignment.Left
				rowLbl.TextYAlignment = Enum.TextYAlignment.Top
				rowLbl.TextWrapped = true
				rowLbl.Font = Enum.Font.Code
				rowLbl.TextSize = 11
				rowLbl.TextColor3 = getTagColor(e.tag)
				rowLbl.Text = e.text
				rowLbl.LayoutOrder = count
				rowLbl.ZIndex = 1000019
				rowLbl.Parent = logScroll
				if count >= 60 then break end
			end
		end
	end)
end

local function rebuildColoredWarnErrList()
	ui(function()
		if not alive() or not warnErrScroll.Parent then return end
		for _, child in ipairs(warnErrScroll:GetChildren()) do
			if child:IsA("TextLabel") then child:Destroy() end
		end
		local combined = {}
		for i = 1, math.min(45, #DebugLog.errorEntries) do combined[#combined + 1] = DebugLog.errorEntries[i] end
		for i = 1, math.min(45, #DebugLog.warnEntries) do combined[#combined + 1] = DebugLog.warnEntries[i] end
		table.sort(combined, function(a, b) return tostring(a.text) > tostring(b.text) end)
		if #combined == 0 then
			local emptyLbl = Instance.new("TextLabel")
			emptyLbl.Size = UDim2.new(1, -8, 0, 24)
			emptyLbl.BackgroundTransparency = 1
			emptyLbl.TextXAlignment = Enum.TextXAlignment.Left
			emptyLbl.Font = Enum.Font.Code
			emptyLbl.TextSize = 11
			emptyLbl.TextColor3 = rgb(132, 224, 162)
			emptyLbl.Text = "No warnings or errors captured."
			emptyLbl.LayoutOrder = 1
			emptyLbl.ZIndex = 1000019
			emptyLbl.Parent = warnErrScroll
			return
		end
		for i = 1, math.min(60, #combined) do
			local item = combined[i]
			local rowLbl = Instance.new("TextLabel")
			rowLbl.Size = UDim2.new(1, -8, 0, 0)
			rowLbl.AutomaticSize = Enum.AutomaticSize.Y
			rowLbl.BackgroundColor3 = (item.tag == "ERROR") and rgb(46, 14, 20) or rgb(44, 34, 12)
			rowLbl.BackgroundTransparency = 0.35
			rowLbl.BorderSizePixel = 0
			rowLbl.TextXAlignment = Enum.TextXAlignment.Left
			rowLbl.TextYAlignment = Enum.TextYAlignment.Top
			rowLbl.TextWrapped = true
			rowLbl.Font = Enum.Font.Code
			rowLbl.TextSize = 11
			rowLbl.TextColor3 = getTagColor(item.tag)
			rowLbl.Text = item.text
			rowLbl.LayoutOrder = i
			rowLbl.ZIndex = 1000019
			rowLbl.Parent = warnErrScroll
			addCorner(rowLbl, 4)
		end
	end)
end
DebugLog.warnErrorRefresh = rebuildColoredWarnErrList

local controlChildren = {}
for _, child in ipairs(rightPanel:GetChildren()) do
	if child ~= tabBar and child ~= consoleFrame and child ~= warnErrFrame and child:IsA("GuiObject") then
		controlChildren[#controlChildren + 1] = child
	end
end

local function selectRightTab(tabName)
	DebugLog.activeTab = tabName
	local isConsole = (tabName == "CONSOLE")
	local isWarnErr = (tabName == "WARNERR")
	local isControls = (not isConsole) and (not isWarnErr)
	consoleFrame.Visible = isConsole
	warnErrFrame.Visible = isWarnErr
	for _, item in ipairs(controlChildren) do item.Visible = isControls end
	controlsTabBtn.BackgroundColor3 = isControls and rgb(63, 151, 104) or rgb(34, 46, 72)
	consoleTabBtn.BackgroundColor3 = isConsole and rgb(63, 151, 104) or rgb(34, 46, 72)
	warnErrTabBtn.BackgroundColor3 = isWarnErr and rgb(168, 76, 48) or rgb(34, 46, 72)
	if isConsole then DebugLog.uiRefresh() elseif isWarnErr then rebuildColoredWarnErrList() end
end

track(controlsTabBtn.Activated:Connect(function() selectRightTab("CONTROLS") end))
track(consoleTabBtn.Activated:Connect(function() selectRightTab("CONSOLE") end))
track(warnErrTabBtn.Activated:Connect(function() selectRightTab("WARNERR") end))
selectRightTab("CONTROLS")

track(clearBtn.Activated:Connect(function() tclear(DebugLog.entries); DebugLog.uiRefresh() end))
track(copyBtn.Activated:Connect(function() copyLogList(DebugLog.entries, "console") end))
track(copyWarnBtn.Activated:Connect(function() copyLogList(DebugLog.warnEntries, "warn") end))
track(copyErrBtn.Activated:Connect(function() copyLogList(DebugLog.errorEntries, "error") end))
track(clearWarnErrBtn.Activated:Connect(function() tclear(DebugLog.warnEntries); tclear(DebugLog.errorEntries); rebuildColoredWarnErrList() end))

task.spawn(function()
	while alive() and gui.Parent do
		bindNewsAppWatcher()
		install_dialog_suppressor()
		pcall(close_minigame_rewards)
		pcall(close_wildlife_album)
		if isBlockedByMinigameGate() then pcall(close_dialog_app) end
		task.wait(1.5)
	end
end)

task.spawn(function()
	while alive() and gui.Parent do
		if C.AutoLure and not isBlockedByMinigameGate() then pcall(claimAndBaitLures) end
		task.wait(Cfg.LURE_INT)
	end
end)

task.spawn(function()
	while alive() and gui.Parent do
		if C.AutoDailies and not isBlockedByMinigameGate() then pcall(runAutoDailies) end
		task.wait(Cfg.DAILIES_LOOP_INT)
	end
end)

task.spawn(function()
	while alive() and gui.Parent do
		if C.AutoBuyOpenStickerPacks and not isBlockedByMinigameGate() then pcall(runAutoBuyOpenStickerPacks); task.wait(0.5) else task.wait(1.0) end
	end
end)

task.spawn(function()
	while alive() and gui.Parent do
		if C.AutoKiosk and not isBlockedByMinigameGate() then pcall(runKiosk); task.wait(Cfg.KIOSK_INT) else task.wait(1.0) end
	end
end)

task.spawn(function()
	while alive() and gui.Parent do
		initAutoPayout()
		pcall(function()
			local pData = readClientData("playtime_payouts_manager")
			if pData then claimPayout(pData) end
		end)
		pcall(updateAdventStatusAndClaim)
		pcall(syncWildlifeRideCount)

		if C.AutoMinigames then
			pcall(function()
				bindMinigameInteriorsWatcher(false)
				local now = getLiveNow()
				local cNow = os.clock()
				local guard = (Cfg.TRIGGER_SEC or 50) + (Cfg.PRE_JOIN_BUFFER_SEC or 10)
				local pTs = select(1, getCycle("prophunt_2026_cycle_timestamp"))
				local wTs = select(1, getCycle("wildlife_tour_cycle_timestamp"))
				local fTs = select(1, getCycle("furniture_frenzy_cycle_timestamp"))
				local pDue = (pTs ~= nil) and ((pTs - now) <= guard)
				local wDue = (wTs ~= nil) and ((wTs - now) <= guard)
				local fDue = (fTs ~= nil) and ((fTs - now) <= guard)
				local withinJoinWindow = pDue or wDue or fDue
				MgState.withinJoinWindow = withinJoinWindow

				local mode = getActiveInteriorGameMode()
				local inActiveGameplay = (mode ~= nil)
				if inActiveGameplay then
					releaseCircleLock()
					MgState.withinJoinWindow = false
					MgState.isJoining = false
					MgState.wasInGame = true
					MgState.inIntermission = true
					if mode == "prophunt" then
						pcall(runPropHuntCandyStep)
					elseif mode == "furniture_frenzy" then
						setStatus("Furniture Frenzy: " .. tostring(FurnitureFrenzyScript.state))
					else
						setStatus("Wildlife Tour: in-game")
					end
				elseif MgState.waitingStart then
					local buf = Cfg.LOAD_BUF
					local hitTs = (MgState.queuedTs ~= nil) and (now > (MgState.queuedTs + buf))
					local hitClk = (MgState.waitingClock > 0) and ((cNow - MgState.waitingClock) > buf)
					if (hitTs or hitClk) and (not withinJoinWindow) then
						clearJoinHold()
					end
				end

				if withinJoinWindow and (not MgState.isJoining) and (not inActiveGameplay) and (not isExternalMinigameBusy()) then
					tpToClosestMinigameOnce(true)
				end
			end)
		else
			releaseCircleLock()
			pcall(WildlifeTourScript.stop)
			clearJoinHold()
		end

		if not isBlockedByMinigameGate() then
			pcall(function() Pay:tick() end)
		end
		task.wait(1)
	end
end)

local function setMinimized(minimized)
	if not alive() then return end
	pcall(function()
		backdrop.Visible = not minimized
		openCenterBtn.Visible = minimized
	end)
end

track(minimizeBtn.Activated:Connect(function() setMinimized(true) end))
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
		local row1Text = ("[POT] %s (+%s)   [CASH] %s (+%s)   [GB] %s (+%s)"):format(
			tostring(pots.last), tostring(pots.gain),
			formatByLayout(money.last, commaState.bucks), formatByLayout(money.gain, commaState.bucks),
			formatByLayout(gb.last, commaState.gingerbread), formatByLayout(gb.gain, commaState.gingerbread)
		)

		ui(function()
			if not alive() or not gui.Parent then return end
			titleLbl.Text = LP.Name .. " | EVENTGROUP HUB " .. VERSION
			taskLbl.Text = "[STATUS] " .. currentTaskText
			statsRow1.Text = row1Text
			bonusGbLbl.Text = "[GB] Bonus Pending: " .. formatCommas(bonusPending)
			lureLbl.Text = lureText
			rewardsLbl.Text = rewardsText
			adventLbl.Text = adventText
			minigameTimersLbl.Text = mgTimersText
			ridesLbl.Text = "[RIDES] " .. tostring(ridesCount)
			timerLbl.Text = "[UP] " .. formatClock(up)
		end)
		task.wait(0.25)
	end
end)

local function cleanupSession()
	SESSION.dead = true
	restore_dialog_suppressor()
	releaseCircleLock()
	destroySafetyFloor()
	pcall(WildlifeTourScript.stop)
	pcall(FurnitureFrenzyScript.stop)
	disconnectList(MgState.interiorsConns)
	disconnectList(MgState.candyConns)
	cancelCandyTween()
	disconnectList(SESSION.conns)
	pcall(gui.Destroy, gui)
	_G.__PawifyFullRenderScreen = nil
end

_G.__PawifyFullRenderScreen = {
	version = VERSION,
	G = G,
	Mod = Mod,
	Pay = Pay,
	FurnitureFrenzy = FurnitureFrenzyScript,
	WildlifeTour = WildlifeTourScript,
	CircleLock = CircleLock,
	SafetyFloor = SafetyFloor,
	DebugLog = DebugLog,
	auto_play_news = triggerNewsAutoPlay,
	claim_gingerbread_pile = claimGingerbreadPile,
	close_minigame_rewards = close_minigame_rewards,
	close_wildlife_album = close_wildlife_album,
	close_dialog_app = close_dialog_app,
	goto_furniture_frenzy = gotoFurnitureFrenzy,
	run_kiosk = runKiosk,
	run_lure = claimAndBaitLures,
	run_dailies = runAutoDailies,
	run_sticker_packs = runAutoBuyOpenStickerPacks,
	destroy = cleanupSession,
}
