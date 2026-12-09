local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local VirtualInputManager = game:GetService("VirtualInputManager")
local Workspace = game:GetService("Workspace")

local LocalPlayer = Players.LocalPlayer or Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local MINIGAME_ID = "prophunt_2026"
local TRIGGER_AT_OR_BELOW_SECONDS = 50 -- 00:50 or below: stop skating & join Prop Hunt
local RESUME_SKATE_AT_OR_BELOW_SECONDS = 369 -- 06:09 (6*60 + 9): always watch <= 369s to exit ToyShop & skate
local POST_MINIGAME_FALSE_WAIT = 3.0 -- 3s threshold wait after minigame ends before returning to MainMap
local POST_CYCLE_LOAD_BUFFER = 25.0 -- Hold queue lock up to 25s past targetTs while round loads
local TP_OFFSET = Vector3.new(0, 1.5, 0)
local TOUCH_HOLD = 0.05
local SKATE_STEP_DELAY = 0.25
local SKATE_IDLE_WAIT = 0.35
local RERENDER_CHECK_COOLDOWN = 5.0
local HIDER_GINGERBREAD_ARRIVAL_DIST = 3.5
local HIDER_GINGERBREAD_MAX_WALK_TIME = 10.0
local SET_LOC_COOLDOWN = 4.0
local PILE_CLAIM_INTERVAL = 10.0
local ANTI_AFK_PULSE_INTERVAL = 90
local ADVENT_RETRY_COOLDOWN = 5.0

local MAINMAP_SPAWN_CFRAME = CFrame.new(
	-275.9091491699219, 25.812084197998047, -1548.145751953125,
	-0.9798217415809631, 0.0000227206928684609, 0.19986890256404877,
	-0.000003862579433189239, 1, -0.00013261348067317158,
	-0.19986890256404877, -0.00013070966815575957, -0.9798217415809631
)

-- Prop Hunt Seeker (workspace.PropHuntCandy only) & Prop (Hider) constants
local AUTO_SEEKER_ENABLED = true
local AUTO_HIDER_ENABLED = true
local NOCLIP_ENABLED = true
local CANDY_ARRIVAL_DIST = 3.5
local STEP_REFRESH = 0.2
local MAX_WALK_TIME = 18
local STUCK_CHECK_WINDOW = 1.5
local STUCK_MIN_PROGRESS = 0.45
local HIDER_LOOP_INTERVAL = 0.25

-- Lure & Dailies / Payouts config
local LURE_CONFIG = {
	AutoLureEnabled = true,
	TargetBaitKind = "ice_dimension_2025_ice_soup_bait",
	DefaultBaitDuration = 14400,
	MaintenanceTimeout = 15,
	LoopInterval = 3.0,
}

local FsysModule = ReplicatedStorage:FindFirstChild("Fsys")
local FsysLoad = nil
if FsysModule then
	local okFsys, fsysTbl = pcall(require, FsysModule)
	if okFsys and type(fsysTbl) == "table" and type(fsysTbl.load) == "function" then
		FsysLoad = fsysTbl.load
	end
end

local function loadFsys(name)
	if not FsysLoad or type(name) ~= "string" or name == "" then
		return nil
	end
	local ok, mod = pcall(FsysLoad, name)
	return ok and mod or nil
end

local function requireDirect(pathTbl)
	local cur = ReplicatedStorage
	for _, seg in ipairs(pathTbl) do
		cur = cur and cur:FindFirstChild(seg)
		if not cur then
			return nil
		end
	end
	if not cur:IsA("ModuleScript") then
		return nil
	end
	local ok, mod = pcall(require, cur)
	return ok and mod or nil
end

local InteriorsM = requireDirect({ "ClientModules", "Core", "InteriorsM", "InteriorsM" }) or loadFsys("InteriorsM")
local ClientData = loadFsys("ClientData")
local LiveOpsTime = loadFsys("LiveOpsTime")
local UIManager = loadFsys("UIManager")
local RouterClient = loadFsys("RouterClient")
local DailiesNetService = loadFsys("new:DailiesNetService")
local LuresNet = loadFsys("new:LuresNet")
local IceSkatingClient = loadFsys("IceSkatingClient")
local MinigameForcedState = loadFsys("MinigameForcedState")
local TransitionsApp = loadFsys("TransitionsApp")
local CharWrapperClient = requireDirect({ "ClientModules", "Game", "CharWrapperClient" }) or loadFsys("CharWrapperClient")

local MinigameClientManager = requireDirect({ "ClientModules", "Game", "MinigameClientManager" }) or loadFsys("MinigameClientManager")
local MinigameRegistry = requireDirect({ "new", "modules", "Minigame", "MinigameRegistry" })
local PropHuntConfig = requireDirect({ "SharedModules", "ContentPacks", "Prophunt2026", "Game", "PropHuntConfig" }) or loadFsys("PropHuntConfig")
local PropHuntStateClient = requireDirect({ "SharedModules", "ContentPacks", "Prophunt2026", "Game", "PropHuntStateClient" }) or loadFsys("PropHuntStateClient")
local ProphuntCharacterController = requireDirect({ "SharedModules", "ContentPacks", "Prophunt2026", "Game", "ProphuntCharacterController" }) or loadFsys("ProphuntCharacterController")

local Mods = {
	ClientData = ClientData,
	UIManager = UIManager,
	RouterClient = RouterClient,
	DailiesNetService = DailiesNetService,
	LuresNet = LuresNet,
	TransitionsApp = TransitionsApp,
	CharWrapperClient = CharWrapperClient,
}

local function neutralize(tbl)
	if not tbl or typeof(tbl) ~= "table" then
		return
	end
	for _, methodName in ipairs({ "show", "transition", "transition_with_key", "sudden_fill", "manual_fill", "set_blur" }) do
		if type(tbl[methodName]) == "function" then
			tbl[methodName] = function() end
		end
	end
	if type(tbl.lock_transitions) == "function" then
		tbl.lock_transitions = function()
			return function() end
		end
	end
	if type(tbl.can_set_app_visibility) == "function" then
		tbl.can_set_app_visibility = function()
			return true
		end
	end
end

do
	pcall(function()
		if Mods.TransitionsApp then
			neutralize(Mods.TransitionsApp)
		end
		if Mods.UIManager and Mods.UIManager.apps then
			neutralize(Mods.UIManager.apps.TransitionsApp)
		end
	end)
end

local IceSkatingConstants = requireDirect({ "SharedModules", "ContentPacks", "Winter2026", "Game", "IceSkating", "IceSkatingConstants" })
local IceSkatingNet = requireDirect({ "SharedModules", "ContentPacks", "Winter2026", "Game", "IceSkating", "IceSkatingNet" })

-- All toggles start OFF by default
local skatingEnabled = false
local minigameAllInOneEnabled = false
local adventAutoClaimEnabled = false

local isJoiningMinigame = false
local waitingForMinigameStart = false
local queuedForTargetTs = nil
local isReturningToMainMap = false
local returningLockClock = 0
local wasInGame = false
local sawMinigameEnabled = false
local waitingAfterFalse = false
local falseWaitRemaining = 0
local lastJoinAttemptClock = 0
local lastSetLocTime = 0
local lastRerenderCheckClock = 0

local lastTargetTs = nil
local cycleNumber = 0
local notifiedResumeForTs = nil
local loggedSkateSessionStart = false
local heartbeatConn = nil
local appEnabledConn = nil
local childAddedConn = nil
local rigAddedConn = nil
local rigRemovingConn = nil
local transitionThread = nil
local running = true

local AppState = {
	scriptRunning = true,
	isManagingLure = false,
	lureLockTimestamp = 0,
}

-- Pile claim countdown & counter state
local pileClaimCount = 0
local nextPileClaimClock = nil

-- Advent Calendar state (RouterClient door claiming)
local lastClaimedByDoor = {}
local lastAdventAttemptTimeByDoor = {}
local isClaimingAdventDoor = false
local adventStatusText = "Advent: OFF"

local screenGui = nil
local mainFrame = nil
local openUiButton = nil
local UIRefs = {
	guiParent = PlayerGui,
	notifGui = nil,
	notifFrame = nil,
	notifTemplate = nil,
}

local function isAlive()
	return running and screenGui ~= nil and screenGui.Parent ~= nil
end

local function safeFireRemote(router, routeName, ...)
	if not router or type(router.get) ~= "function" then
		return false
	end
	local args = { ... }
	local ok, res = pcall(function()
		local remote = router.get(routeName)
		if not remote then
			return false
		end
		if type(remote.FireServer) == "function" then
			remote:FireServer(table.unpack(args))
			return true
		elseif type(remote.InvokeServer) == "function" then
			remote:InvokeServer(table.unpack(args))
			return true
		end
		return false
	end)
	return ok and res == true
end

local function getInventoryCategory(categoryName)
	if not Mods.ClientData then
		return {}
	end
	local okInv, inv = pcall(Mods.ClientData.get, "inventory")
	if okInv and type(inv) == "table" and type(inv[categoryName]) == "table" then
		return inv[categoryName]
	end
	if type(Mods.ClientData.get_data) == "function" then
		local okData, data = pcall(Mods.ClientData.get_data)
		if okData and type(data) == "table" then
			local playerRoot = LocalPlayer and data[LocalPlayer.Name]
			if type(playerRoot) == "table" and type(playerRoot.inventory) == "table" and type(playerRoot.inventory[categoryName]) == "table" then
				return playerRoot.inventory[categoryName]
			end
		end
	end
	return {}
end

--------------------------------------------------------------------------------
-- PLAYTIME PAYOUTS, AUTO LURE & AUTO DAILIES (VIA FSYS)
--------------------------------------------------------------------------------
pcall(function()
	if Mods.ClientData and Mods.RouterClient then
		local function claimPayout(p11)
			if not isAlive() then
				return
			end
			if p11 and p11.last_amount and p11.last_amount > 0 then
				safeFireRemote(Mods.RouterClient, "PayAPI/Collect")
				print("[Playtime Payouts] Collected payout of amount:", p11.last_amount)
				pcall(function()
					if Mods.UIManager and type(Mods.UIManager.set_app_visibility) == "function" then
						Mods.UIManager.set_app_visibility("PlaytimePayoutsApp", false)
					end
				end)
			end
		end
		local okC, currentData = pcall(Mods.ClientData.get, "playtime_payouts_manager")
		if okC and currentData then
			claimPayout(currentData)
		end
		if type(Mods.ClientData.register_callback) == "function" then
			Mods.ClientData.register_callback("playtime_payouts_manager", function(_, p11)
				claimPayout(p11)
			end)
		end
	end
end)

local function resolveLureNetKey(lureIdentifier)
	if not Mods.LuresNet or type(Mods.LuresNet.LURE_KINDS) ~= "table" then
		return "BasicLure"
	end
	if Mods.LuresNet.LURE_KINDS[lureIdentifier] then
		return lureIdentifier
	end
	for netKey, dbString in pairs(Mods.LuresNet.LURE_KINDS) do
		if dbString == lureIdentifier then
			return netKey
		end
	end
	return "BasicLure"
end

local function findConfiguredBait()
	local foodInventory = getInventoryCategory("food")
	local fallbackId = nil
	for uniqueId, itemData in pairs(foodInventory) do
		if type(itemData) == "table" then
			local kind = tostring(itemData.kind or itemData.id or "")
			if kind == LURE_CONFIG.TargetBaitKind then
				return tostring(uniqueId)
			end
			if not fallbackId and (kind:find("cake", 1, true) or kind:find("bait", 1, true)) then
				fallbackId = tostring(uniqueId)
			end
		end
	end
	return fallbackId
end

local function extractLuresMap(container)
	if type(container) ~= "table" then
		return nil
	end
	local lureMgr = container.lures_2023_lure_manager
	if type(lureMgr) == "table" and type(lureMgr.lures_map) == "table" then
		return lureMgr.lures_map
	end
	return nil
end

local function getLuresMap()
	if not Mods.ClientData or type(Mods.ClientData.get_data) ~= "function" then
		return nil
	end
	local ok, data = pcall(Mods.ClientData.get_data)
	if not ok or type(data) ~= "table" then
		return nil
	end
	local directMap = extractLuresMap(LocalPlayer and data[LocalPlayer.Name])
	if directMap then
		return directMap
	end
	for _, rootValue in pairs(data) do
		local foundMap = extractLuresMap(rootValue)
		if foundMap then
			return foundMap
		end
	end
	return nil
end

local function handleLureMaintenance(rawLureKey, isReadyToClaim, needsBait)
	local now = os.clock()
	if AppState.isManagingLure then
		if (now - AppState.lureLockTimestamp) > LURE_CONFIG.MaintenanceTimeout then
			AppState.isManagingLure = false
		else
			return
		end
	end
	AppState.isManagingLure = true
	AppState.lureLockTimestamp = now

	task.spawn(function()
		local ok, err = pcall(function()
			local targetNetKey = resolveLureNetKey(rawLureKey)
			if isReadyToClaim and Mods.LuresNet and type(Mods.LuresNet.ClaimLure) == "table" then
				local claimRemote = Mods.LuresNet.ClaimLure
				local keyToUse = rawLureKey or targetNetKey
				if type(claimRemote.invoke_server_async) == "function" then
					claimRemote:invoke_server_async(keyToUse)
				elseif type(claimRemote.InvokeServer) == "function" then
					claimRemote:InvokeServer(keyToUse)
				end
				task.wait(2.0)
			end
			if needsBait and Mods.LuresNet and type(Mods.LuresNet.BaitLure) == "table" then
				local baitUniqueId = findConfiguredBait()
				if baitUniqueId then
					local baitRemote = Mods.LuresNet.BaitLure
					if type(baitRemote.fire_server) == "function" then
						baitRemote:fire_server({ lure_type = rawLureKey, bait_unique = baitUniqueId })
					elseif type(baitRemote.FireServer) == "function" then
						baitRemote:FireServer({ lure_type = targetNetKey, bait_unique = baitUniqueId })
					end
					task.wait(1.5)
				end
			end
		end)
		if not ok then
			warn("[AutoLure] Maintenance error:", err)
		end
		AppState.isManagingLure = false
	end)
end

local function stepAutoLure()
	if not isAlive() or not AppState.scriptRunning or not LURE_CONFIG.AutoLureEnabled then
		return
	end
	local ok, err = pcall(function()
		local luresMap = getLuresMap()
		if not luresMap then
			return
		end
		local lureKey, lureData = next(luresMap)
		if not lureKey or type(lureData) ~= "table" then
			handleLureMaintenance("BasicLure", false, true)
			return
		end
		local remainingSeconds = (type(lureData.lure_start_timestamp) == "number")
			and ((lureData.lure_start_timestamp + LURE_CONFIG.DefaultBaitDuration) - Workspace:GetServerTimeNow())
			or nil
		local isExpired = (type(remainingSeconds) == "number" and remainingSeconds <= 0)
		local isFinishedState = (lureData.finished == true) or (lureData.reward ~= nil) or isExpired
		if isFinishedState then
			handleLureMaintenance(lureKey, true, true)
		elseif type(lureData.bait_kind) == "string" and lureData.bait_kind ~= "" then
			return
		else
			handleLureMaintenance(lureKey, false, true)
		end
	end)
	if not ok then
		warn("[AutoLure] Loop error:", err)
	end
end

-- Auto Lure loop
task.spawn(function()
	while isAlive() and AppState.scriptRunning do
		stepAutoLure()
		task.wait(LURE_CONFIG.LoopInterval)
	end
end)

-- Auto Dailies loop
task.spawn(function()
	while isAlive() and AppState.scriptRunning do
		pcall(function()
			if not Mods.ClientData or not Mods.DailiesNetService then
				return
			end
			local okD, dailiesData = pcall(Mods.ClientData.get, "dailies_manager")
			if okD and type(dailiesData) == "table" and type(dailiesData.serialized_tabs) == "table" then
				for tabKey, tabData in pairs(dailiesData.serialized_tabs) do
					if not isAlive() or not AppState.scriptRunning then
						break
					end
					local categoryId = (type(tabData) == "table" and (tabData.tab_id or tabData.id)) or tabKey
					if type(categoryId) == "string" then
						if type(Mods.DailiesNetService.try_to_claim_tab_reward) == "function" then
							pcall(Mods.DailiesNetService.try_to_claim_tab_reward, categoryId)
						end
						task.wait(1.5)
						if type(Mods.DailiesNetService.try_to_claim_daily_rewards) == "function" then
							pcall(Mods.DailiesNetService.try_to_claim_daily_rewards, categoryId)
						end
						task.wait(1)
					end
				end
			end
		end)
		task.wait(10)
	end
end)

--------------------------------------------------------------------------------
-- ALWAYS-ON ANTI-AFK (LocalPlayer.Idled + VirtualInputManager QuotedDouble)
--------------------------------------------------------------------------------
local function pulseQuotedKey()
	if not isAlive() then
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
	local env = (type(getgenv) == "function" and getgenv()) or _G
	local getConns = (type(getconnections) == "function" and getconnections) or (env and env.getconnections)
	if type(getConns) == "function" then
		for _, conn in ipairs(getConns(LocalPlayer.Idled)) do
			pcall(function() conn:Disable() end)
			pcall(function() conn:Disconnect() end)
		end
	end
	LocalPlayer.Idled:Connect(pulseQuotedKey)
end)

local afkAccum = 0
RunService.Heartbeat:Connect(function(dt)
	if not isAlive() then
		return
	end
	afkAccum += dt
	if afkAccum >= ANTI_AFK_PULSE_INTERVAL then
		afkAccum = 0
		pulseQuotedKey()
	end
end)

--------------------------------------------------------------------------------
-- JOIN ZONE DESTINATION RESOLVER (MinigameRegistry + MinigameClientManager)
--------------------------------------------------------------------------------
local function getJoinZoneDestinationId(minigameId)
	if MinigameRegistry and type(MinigameRegistry.entries) == "table" then
		for _, entry in pairs(MinigameRegistry.entries) do
			if entry.definition and entry.definition.id == minigameId then
				if entry.launcher and entry.launcher.join_zone and entry.launcher.join_zone.destination_id then
					return entry.launcher.join_zone.destination_id
				end
			end
		end
	end

	if MinigameClientManager and type(MinigameClientManager.get_all) == "function" then
		local ok, allItems = pcall(MinigameClientManager.get_all)
		if ok and type(allItems) == "table" then
			for _, item in ipairs(allItems) do
				if item.minigame_id == minigameId and item.join_zone_destination_id then
					return item.join_zone_destination_id
				end
			end
		end
	end

	return nil
end

local function getJoinZoneTeleportPart(minigameId)
	local staticMap = Workspace:FindFirstChild("StaticMap")
	local tpLocations = staticMap and staticMap:FindFirstChild("TeleportLocations")
	return tpLocations and tpLocations:FindFirstChild(minigameId) or nil
end

--------------------------------------------------------------------------------
-- LOCATION & IN-GAME HELPERS
--------------------------------------------------------------------------------
local function getMinigameInGameApp()
	local app = PlayerGui:FindFirstChild("MinigameInGameApp")
	return (app and app:IsA("ScreenGui")) and app or nil
end

local function isMinigameAppEnabled()
	local app = getMinigameInGameApp()
	return app ~= nil and app.Enabled == true
end

local function getCurrentLocationSafe()
	if not InteriorsM or type(InteriorsM.get_current_location) ~= "function" then
		return nil
	end
	local ok, loc = pcall(InteriorsM.get_current_location)
	if not ok then
		ok, loc = pcall(InteriorsM.get_current_location, InteriorsM)
	end
	return (ok and type(loc) == "table") and loc or nil
end

local function getCurrentLocationName()
	local loc = getCurrentLocationSafe()
	if not loc then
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

local function isOnMainMap()
	local locName = getCurrentLocationName()
	return locName ~= nil and string.find(string.lower(locName), "mainmap", 1, true) ~= nil
end

local function isInToyShop()
	local locName = getCurrentLocationName()
	if not locName then
		return false
	end
	local lowerLoc = string.lower(locName)
	local joinDestId = getJoinZoneDestinationId(MINIGAME_ID)
	if joinDestId and lowerLoc == string.lower(tostring(joinDestId)) then
		return true
	end
	return string.find(lowerLoc, "christmas2026toyshop", 1, true) ~= nil
end

local function getNow()
	if LiveOpsTime and type(LiveOpsTime.now) == "function" then
		local ok, nowVal = pcall(LiveOpsTime.now)
		if ok and type(nowVal) == "number" then
			return nowVal
		end
	end
	return os.time()
end

local function formatMMSS(totalSeconds)
	local clamped = math.max(0, math.floor(tonumber(totalSeconds) or 0))
	local mins = math.floor(clamped / 60)
	local secs = clamped % 60
	return string.format("%02d:%02d", mins, secs)
end

local function getPropHuntCycleData()
	local targetTs = nil
	local identifier = nil

	pcall(function()
		if ClientData and type(ClientData.get) == "function" then
			local cycleObj = ClientData.get("prophunt_2026_cycle_timestamp")
			if type(cycleObj) == "table" then
				targetTs = tonumber(cycleObj.timestamp)
				identifier = cycleObj.identifier
			elseif type(cycleObj) == "number" then
				targetTs = cycleObj
			end
		end
	end)

	return targetTs, identifier
end

local function getCycleRemainingSeconds()
	local targetTs = select(1, getPropHuntCycleData())
	if not targetTs then
		return nil
	end
	return math.max(0, math.floor(targetTs - getNow()))
end

local function isInResumeSkateWindow()
	local rem = getCycleRemainingSeconds()
	return rem ~= nil and rem <= RESUME_SKATE_AT_OR_BELOW_SECONDS and rem > TRIGGER_AT_OR_BELOW_SECONDS
end

local function isInJoinMinigameWindow()
	local rem = getCycleRemainingSeconds()
	return rem ~= nil and rem <= TRIGGER_AT_OR_BELOW_SECONDS
end

local function getMinigameTitleState()
	local app = getMinigameInGameApp()
	if not app then
		return false, ""
	end

	local body = app:FindFirstChild("Body")
	local middle = body and body:FindFirstChild("Middle")
	local container = middle and middle:FindFirstChild("Container")
	local titleLabel = container and container:FindFirstChild("TitleLabel")

	local isVisible = false
	local current = app
	while current and current ~= PlayerGui do
		if current:IsA("ScreenGui") then
			if not current.Enabled then
				break
			end
		elseif current:IsA("GuiObject") then
			if not current.Visible then
				break
			end
		end
		current = current.Parent
	end
	local ancestorsVisible = (current == PlayerGui)

	local text = ""
	if titleLabel and (titleLabel:IsA("TextLabel") or titleLabel:IsA("TextBox")) then
		text = tostring(titleLabel.Text or "")
		isVisible = ancestorsVisible and titleLabel.Visible and text ~= ""
	end

	return isVisible, text
end

local function getPropHuntPhase()
	if not PropHuntStateClient or type(PropHuntStateClient.get) ~= "function" then
		return ""
	end
	local ok, phase = pcall(function()
		local state = PropHuntStateClient.get()
		return state and tostring(state.phase or "") or ""
	end)
	return ok and phase or ""
end

local function hasActivePropHuntRound()
	local phase = getPropHuntPhase()
	return phase ~= "" and phase ~= "Intermission" and phase ~= "Lobby" and phase ~= "Starting"
end

local function isInPropHuntLobbyOrIntermission()
	if not minigameAllInOneEnabled then
		return false
	end

	if wasInGame and not hasActivePropHuntRound() then
		return false
	end

	if isInResumeSkateWindow() and not hasActivePropHuntRound() then
		return false
	end

	local phase = getPropHuntPhase()
	if phase == "Intermission" or phase == "Lobby" or phase == "Starting" then
		return true
	end

	if isInToyShop() then
		if waitingForMinigameStart or isInJoinMinigameWindow() then
			return true
		end
	end

	return false
end

local function isActuallyInGame()
	local titleActive, titleText = getMinigameTitleState()
	local activeRound = hasActivePropHuntRound()
	local locName = getCurrentLocationName()
	local inPropHuntMap = locName ~= nil and string.find(string.lower(locName), "prophunt", 1, true) ~= nil

	if activeRound or inPropHuntMap then
		return true, titleActive, titleText
	end

	if isInToyShop() or isInResumeSkateWindow() then
		return false, false, ""
	end

	return titleActive or (isMinigameAppEnabled() and not isInPropHuntLobbyOrIntermission()), titleActive, titleText
end

local function isGingerbreadTpActive()
	if not skatingEnabled then
		return false
	end
	if waitingAfterFalse or isReturningToMainMap then
		return false
	end
	if minigameAllInOneEnabled then
		if isInJoinMinigameWindow() then
			return false
		end
		if isJoiningMinigame or waitingForMinigameStart or isInPropHuntLobbyOrIntermission() or select(1, isActuallyInGame()) then
			return false
		end
	end
	return true
end

local function ensureIceSkatingClientEnabled()
	if IceSkatingClient and type(IceSkatingClient.set_enabled) == "function" then
		pcall(IceSkatingClient.set_enabled, true)
	end
end

local function claimIceSkatingPile()
	local invoked = false
	pcall(function()
		local args = {
			[1] = "winter_2026_ice_skating_pile"
		}
		local netFolder = ReplicatedStorage:FindFirstChild("adoptme_new_net")
		local claimRemote = netFolder and netFolder["CurrencyPiles/Claim"]
		if claimRemote and claimRemote:IsA("RemoteFunction") then
			claimRemote:InvokeServer(unpack(args))
			invoked = true
		elseif claimRemote and claimRemote:IsA("RemoteEvent") then
			claimRemote:FireServer(unpack(args))
			invoked = true
		end
	end)
	if invoked then
		pileClaimCount += 1
	end
	return invoked
end

local function getPileCurrencyAmountText()
	local ok, val = pcall(function()
		local streamed = Workspace:FindFirstChild("InteriorsStreamed")
		local outer = streamed and streamed["MainMap!Winter26"]
		local inner = outer and outer["MainMap!Winter26"]
		local iceSkating = inner and inner:FindFirstChild("Winter2026IceSkating")
		local raceScriptable = iceSkating and iceSkating:FindFirstChild("RaceScriptable")
		local collection = raceScriptable and raceScriptable:FindFirstChild("Collection")
		local pile = collection and collection:FindFirstChild("Winter2026IceSkatingPile")
		local billboard = pile and pile:FindFirstChild("BillboardGui")
		local currency = billboard and billboard:FindFirstChild("currency")
		local lbl = currency and currency:FindFirstChild("textLabel")
		if lbl and (lbl:IsA("TextLabel") or lbl:IsA("TextBox")) then
			local txt = tostring(lbl.Text or "")
			if txt ~= "" then
				return txt
			end
		end
		return nil
	end)
	return (ok and val) or "N/A"
end

--------------------------------------------------------------------------------
-- NOTIFICATIONS BANNER SYSTEM (WITH SIDE-TO-SIDE PROGRESS LINE TO CLOSE)
--------------------------------------------------------------------------------
local Notifications = {}
do
	local BANNER_WIDTH = 280
	local BANNER_HEIGHT = 54
	local TARGET_SIZE = UDim2.new(0, BANNER_WIDTH, 0, BANNER_HEIGHT)
	local COLLAPSED_SIZE = UDim2.new(0, BANNER_WIDTH, 0, 0)

	local function buildFallbackTemplate()
		local btn = Instance.new("TextButton")
		btn.Name = "NotificationFrame"
		btn.Size = TARGET_SIZE
		btn.BackgroundColor3 = Color3.fromRGB(23, 24, 28)
		btn.BorderSizePixel = 0
		btn.AutoButtonColor = false
		btn.Text = ""

		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 5)
		corner.Parent = btn

		local stroke = Instance.new("UIStroke")
		stroke.Color = Color3.fromRGB(70, 74, 84)
		stroke.Thickness = 1
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Parent = btn

		local colorBar = Instance.new("Frame")
		colorBar.Name = "Color"
		colorBar.Size = UDim2.new(0, 6, 1, 0)
		colorBar.BackgroundColor3 = Color3.fromRGB(24, 178, 214)
		colorBar.BorderSizePixel = 0
		colorBar.Parent = btn

		local titleLabel = Instance.new("TextLabel")
		titleLabel.Name = "Title"
		titleLabel.BackgroundTransparency = 1
		titleLabel.TextColor3 = Color3.fromRGB(236, 239, 244)
		titleLabel.TextSize = 11.5
		titleLabel.Font = Enum.Font.GothamMedium
		titleLabel.Parent = btn

		local progressLine = Instance.new("Frame")
		progressLine.Name = "ProgressLine"
		progressLine.AnchorPoint = Vector2.new(0, 1)
		progressLine.Position = UDim2.new(0, 0, 1, 0)
		progressLine.Size = UDim2.new(1, 0, 0, 3)
		progressLine.BackgroundColor3 = Color3.fromRGB(24, 178, 214)
		progressLine.BorderSizePixel = 0
		progressLine.Parent = btn

		return btn
	end

	function Notifications.setup()
		local parentContainer = UIRefs.guiParent or LocalPlayer:WaitForChild("PlayerGui")
		local bannerGui = UIRefs.notifGui
		if not bannerGui then
			bannerGui = Instance.new("ScreenGui")
			bannerGui.Name = "IceHubNotificationsGui"
			bannerGui.ResetOnSpawn = false
			bannerGui.DisplayOrder = 999999
			bannerGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
			local ok = pcall(function()
				bannerGui.Parent = parentContainer
			end)
			if not ok or not bannerGui.Parent then
				pcall(function()
					bannerGui.Parent = LocalPlayer:WaitForChild("PlayerGui")
				end)
			end
			UIRefs.notifGui = bannerGui
		end

		local frame = UIRefs.notifFrame
		if not frame then
			frame = Instance.new("Frame")
			frame.Name = "Notifications"
			frame.ZIndex = 100
			frame.Parent = bannerGui
			UIRefs.notifFrame = frame
		end

		frame.AnchorPoint = Vector2.new(0, 1)
		frame.Position = UDim2.new(0, 16, 1, -16)
		frame.Size = UDim2.new(0, BANNER_WIDTH + 10, 0, 240)
		frame.BackgroundTransparency = 1
		frame.ClipsDescendants = false
		frame.Visible = true

		local listLayout = frame:FindFirstChildOfClass("UIListLayout")
		if not listLayout then
			listLayout = Instance.new("UIListLayout")
			listLayout.Parent = frame
		end
		listLayout.FillDirection = Enum.FillDirection.Vertical
		listLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
		listLayout.VerticalAlignment = Enum.VerticalAlignment.Bottom
		listLayout.SortOrder = Enum.SortOrder.LayoutOrder
		listLayout.Padding = UDim.new(0, 6)

		if not UIRefs.notifTemplate then
			local existingTpl = script and script:FindFirstChild("NotificationFrame")
			if existingTpl and existingTpl:IsA("GuiObject") then
				UIRefs.notifTemplate = existingTpl
			else
				UIRefs.notifTemplate = buildFallbackTemplate()
			end
		end
	end

	function Notifications.new(Title, Time, Color)
		Notifications.setup()
		local frame = UIRefs.notifFrame
		local tpl = UIRefs.notifTemplate
		if not (frame and tpl) then
			return nil
		end

		local closed = false
		local tasks = {}
		local function track(item)
			table.insert(tasks, item)
		end
		local function cleanupAll()
			if closed then
				return
			end
			closed = true
			for i = #tasks, 1, -1 do
				local entry = tasks[i]
				pcall(function()
					if typeof(entry) == "RBXScriptConnection" then
						entry:Disconnect()
					elseif type(entry) == "thread" then
						task.cancel(entry)
					elseif typeof(entry) == "Tween" then
						entry:Cancel()
					elseif typeof(entry) == "Instance" then
						entry:Destroy()
					end
				end)
				tasks[i] = nil
			end
		end

		local resolvedColor = Color3.fromRGB(24, 178, 214)
		if typeof(Color) == "Color3" then
			resolvedColor = Color
		elseif type(Color) == "string" then
			local success, parsed = pcall(Color3.fromHex, Color)
			if success then
				resolvedColor = parsed
			end
		end

		local Notification = tpl:Clone()
		Notification.AnchorPoint = Vector2.new(0, 0)
		Notification.Size = COLLAPSED_SIZE
		Notification.ClipsDescendants = true
		Notification.ZIndex = 105
		Notification.Visible = true

		local titleLabel = Notification:FindFirstChild("Title")
		if titleLabel and titleLabel:IsA("TextLabel") then
			titleLabel.Text = tostring(Title or "Notification")
			titleLabel.TextWrapped = true
			titleLabel.TextXAlignment = Enum.TextXAlignment.Left
			titleLabel.TextYAlignment = Enum.TextYAlignment.Center
			titleLabel.AnchorPoint = Vector2.new(0, 0.5)
			titleLabel.Position = UDim2.new(0, 16, 0.5, -2)
			titleLabel.Size = UDim2.new(1, -24, 1, -10)
			titleLabel.ZIndex = 106
		end

		local colorBar = Notification:FindFirstChild("Color")
		if colorBar and colorBar:IsA("GuiObject") then
			colorBar.AnchorPoint = Vector2.new(0, 0)
			colorBar.Position = UDim2.new(0, 0, 0, 0)
			colorBar.Size = UDim2.new(0, 6, 1, 0)
			colorBar.ZIndex = 106
			colorBar.BackgroundColor3 = resolvedColor
		end

		local progressLine = Notification:FindFirstChild("ProgressLine")
		if not progressLine then
			progressLine = Instance.new("Frame")
			progressLine.Name = "ProgressLine"
			progressLine.BorderSizePixel = 0
			progressLine.Parent = Notification
		end
		progressLine.AnchorPoint = Vector2.new(0, 1)
		progressLine.Position = UDim2.new(0, 6, 1, 0)
		progressLine.Size = UDim2.new(1, -6, 0, 3)
		progressLine.BackgroundColor3 = resolvedColor
		progressLine.ZIndex = 107

		Notification.Parent = frame
		track(Notification)

		if Notification:IsA("GuiButton") then
			track(Notification.MouseButton1Click:Connect(function()
				cleanupAll()
			end))
		end

		local duration = tonumber(Time) or 3.5

		local openTween = TweenService:Create(
			Notification,
			TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Size = TARGET_SIZE }
		)
		track(openTween)
		openTween:Play()

		local lineTween = TweenService:Create(
			progressLine,
			TweenInfo.new(duration, Enum.EasingStyle.Linear, Enum.EasingDirection.Out),
			{ Size = UDim2.new(0, 0, 0, 3) }
		)
		track(lineTween)
		lineTween:Play()

		local lineConn
		lineConn = lineTween.Completed:Connect(function()
			if lineConn then
				lineConn:Disconnect()
				lineConn = nil
			end
			if closed or not Notification.Parent then
				return
			end
			local closeTween = TweenService:Create(
				Notification,
				TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
				{ Size = COLLAPSED_SIZE }
			)
			track(closeTween)
			closeTween:Play()
			closeTween.Completed:Wait()
			cleanupAll()
		end)
		track(lineConn)

		return Notification, cleanupAll
	end
end

--------------------------------------------------------------------------------
-- ADVENT CALENDAR DOOR CLAIMING (VIA RouterClient.get)
--------------------------------------------------------------------------------
local function isAdventDoorClaimed(manager, doorId)
	if type(manager) ~= "table" or type(manager.rewards_claimed) ~= "table" then
		return false
	end
	local claimed = manager.rewards_claimed
	local numId = tonumber(doorId)
	return (numId and table.find(claimed, numId) ~= nil)
		or table.find(claimed, doorId) ~= nil
		or (numId and claimed[numId] ~= nil)
		or claimed[doorId] ~= nil
		or claimed[tostring(doorId)] ~= nil
end

local function getDoorRewardName(manager, doorId)
	if type(manager) ~= "table" or type(manager.replicated_rewards) ~= "table" then
		return "Unknown"
	end
	local numId = tonumber(doorId)
	local doorRewards = (numId and manager.replicated_rewards[numId])
		or manager.replicated_rewards[doorId]
		or manager.replicated_rewards[tostring(doorId)]
	if type(doorRewards) == "table" and type(doorRewards[1]) == "table" then
		return tostring(doorRewards[1].kind or "Unknown")
	end
	return "Unknown"
end

local function invokeAdventTakeReward(doorId)
	local targetDoor = tonumber(doorId) or doorId
	local ok, res = pcall(function()
		local remote = RouterClient and RouterClient.get("WinterEventAPI/AdventCalendarTryTakeReward")
		if not remote then
			error("RouterClient.get('WinterEventAPI/AdventCalendarTryTakeReward') returned nil")
		end
		if type(remote.InvokeServer) == "function" then
			return remote:InvokeServer(targetDoor)
		elseif type(remote.FireServer) == "function" then
			remote:FireServer(targetDoor)
			return true
		end
		error("Remote has neither InvokeServer nor FireServer")
	end)
	return ok, res
end

local function attemptClaimAdventDoor(doorId, sourceTag, showToast)
	local numDoor = tonumber(doorId)
	if not numDoor or numDoor < 1 or numDoor > 25 then
		return
	end
	if isClaimingAdventDoor then
		return
	end

	local now = os.clock()
	local lastTry = lastAdventAttemptTimeByDoor[numDoor] or 0
	if (now - lastTry) < ADVENT_RETRY_COOLDOWN then
		return
	end

	isClaimingAdventDoor = true
	lastAdventAttemptTimeByDoor[numDoor] = now
	adventStatusText = string.format("Advent: Day %d | Claiming...", numDoor)

	task.spawn(function()
		local invokeOk, res = invokeAdventTakeReward(numDoor)
		if invokeOk and res ~= false then
			lastAdventAttemptTimeByDoor[numDoor] = os.clock()
			adventStatusText = string.format("Advent: Day %d | Claimed (%s)", numDoor, tostring(res))
			print(string.format("[IceHub:%s] Claimed Door %d -> %s", sourceTag, numDoor, tostring(res)))
			if showToast then
				Notifications.new(
					string.format("Claimed Day %d -> %s", numDoor, tostring(res)),
					3.5,
					Color3.fromRGB(46, 160, 95)
				)
			end
		else
			adventStatusText = string.format("Advent: Day %d | Claim Failed", numDoor)
			warn(string.format("[IceHub:%s] Claim failed for Door %d: %s", sourceTag, numDoor, tostring(res)))
			if showToast then
				Notifications.new(
					string.format("Claim Failed: Day %d", numDoor),
					3.5,
					Color3.fromRGB(214, 65, 65)
				)
			end
		end
		isClaimingAdventDoor = false
	end)
end

local render = {}

function render.Unclaimed(modeName, doorId, rewardName)
	local tag = tostring(modeName or "SendNotificationToClient")
	local doorStr = doorId and ("Day " .. tostring(doorId)) or "Advent Door"
	local rewardStr = tostring(rewardName or "Unknown")

	Notifications.new(
		string.format("%s: %s Unclaimed (%s)", tag, doorStr, rewardStr),
		4.0,
		Color3.fromRGB(24, 178, 214)
	)

	if doorId and adventAutoClaimEnabled then
		local numDoor = tonumber(doorId)
		if numDoor then
			lastAdventAttemptTimeByDoor[numDoor] = 0
		end
		attemptClaimAdventDoor(doorId, tag, true)
	end
end

local function updateAdventStatus()
	if not adventAutoClaimEnabled then
		adventStatusText = "Advent: OFF"
		return
	end

	if not ClientData or type(ClientData.get) ~= "function" then
		adventStatusText = "Advent: Door Claim ON (No ClientData)"
		return
	end

	local ok = pcall(function()
		local cycle = ClientData.get("advent_calendar_cycle")
		local manager = ClientData.get("winter_2026_advent_manager")
		local activeDoor = (type(cycle) == "table" and tonumber(cycle.identifier)) or 0

		if activeDoor >= 1 and activeDoor <= 25 then
			local claimed = isAdventDoorClaimed(manager, activeDoor)
			local rewardName = getDoorRewardName(manager, activeDoor)

			local prevClaimed = lastClaimedByDoor[activeDoor]
			if prevClaimed == true and claimed == false then
				render.Unclaimed("SendNotificationToClient", activeDoor, rewardName)
			end
			lastClaimedByDoor[activeDoor] = claimed

			if not claimed then
				attemptClaimAdventDoor(activeDoor, "Enforcer", false)
			elseif not isClaimingAdventDoor then
				adventStatusText = string.format(
					"Advent: Day %d | Claimed | %s",
					activeDoor,
					rewardName
				)
			end
		else
			adventStatusText = "Advent: No Active Day"
		end
	end)

	if not ok then
		adventStatusText = "Advent: Status Error"
	end
end

--------------------------------------------------------------------------------
-- InteriorsM.enter WRAPPER & workspace.GingerbreadRig CACHE (ACTIVE RIGS ONLY)
--------------------------------------------------------------------------------
local trackedGingerbreadRigs = {}
local trackedRigCount = 0

local function isGingerbreadRigActiveAndCollectible(inst)
	if not inst or not inst.Parent then
		return false
	end
	if not (inst:IsA("Model") or inst:IsA("BasePart") or inst:IsA("Attachment")) then
		return false
	end
	local lowerName = string.lower(inst.Name)
	if lowerName ~= "gingerbreadrig" and string.find(lowerName, "gingerbreadrig", 1, true) == nil then
		return false
	end
	if inst:IsA("BasePart") then
		if inst.Transparency >= 0.4 then
			return false
		end
	elseif inst:IsA("Model") then
		local part = inst.PrimaryPart or inst:FindFirstChildWhichIsA("BasePart", true)
		if part and part.Transparency >= 0.4 then
			return false
		end
	end
	return true
end

local function registerGingerbreadRig(inst)
	if not trackedGingerbreadRigs[inst] and isGingerbreadRigActiveAndCollectible(inst) then
		trackedGingerbreadRigs[inst] = true
		trackedRigCount += 1
	end
end

local function unregisterGingerbreadRig(inst)
	if trackedGingerbreadRigs[inst] then
		trackedGingerbreadRigs[inst] = nil
		trackedRigCount = math.max(0, trackedRigCount - 1)
	end
end

local function rebuildGingerbreadRigCache()
	table.clear(trackedGingerbreadRigs)
	trackedRigCount = 0
	for _, desc in ipairs(Workspace:GetDescendants()) do
		if isGingerbreadRigActiveAndCollectible(desc) then
			trackedGingerbreadRigs[desc] = true
			trackedRigCount += 1
		end
	end
end

rebuildGingerbreadRigCache()
rigAddedConn = Workspace.DescendantAdded:Connect(registerGingerbreadRig)
rigRemovingConn = Workspace.DescendantRemoving:Connect(unregisterGingerbreadRig)

local function getSkatingTargets()
	local targets = {}
	for rig in pairs(trackedGingerbreadRigs) do
		if isGingerbreadRigActiveAndCollectible(rig) then
			table.insert(targets, rig)
		else
			unregisterGingerbreadRig(rig)
		end
	end
	return targets
end

local function enterSafe(destination_id, door_id, teleportSettings)
	if not InteriorsM or type(InteriorsM.enter) ~= "function" then
		warn("[InteriorsM] InteriorsM.enter not found")
		return false
	end

	local ok, err = pcall(function()
		InteriorsM.enter(destination_id, door_id, teleportSettings, nil)
	end)
	if not ok then
		warn("[InteriorsM] enter error:", tostring(err))
		return false
	end
	return true
end

local function waitUntilSafeToEnter()
	local startWait = os.clock()
	while isAlive() and (os.clock() - startWait) < 6 do
		local entering = InteriorsM and InteriorsM.entering == true
		local forced = false
		if MinigameForcedState and type(MinigameForcedState.is_enabled) == "function" then
			local okF, resF = pcall(MinigameForcedState.is_enabled)
			forced = okF and resF == true
		end
		if not entering and not forced then
			break
		end
		task.wait(0.15)
	end
end

local function checkForGingerbreadRigRerender(forceCycle)
	if not isAlive() then
		return 0
	end

	rebuildGingerbreadRigCache()
	ensureIceSkatingClientEnabled()

	local targets = getSkatingTargets()
	if #targets > 0 and not forceCycle then
		return #targets
	end

	local nowClock = os.clock()
	if not forceCycle and (nowClock - lastRerenderCheckClock) < RERENDER_CHECK_COOLDOWN then
		return #targets
	end
	lastRerenderCheckClock = nowClock

	pcall(function()
		LocalPlayer:RequestStreamAroundAsync(MAINMAP_SPAWN_CFRAME.Position, 3)
	end)

	rebuildGingerbreadRigCache()
	return #getSkatingTargets()
end

local function waitForGingerbreadStream(maxSeconds)
	local deadline = os.clock() + (maxSeconds or 8)
	while isAlive() and os.clock() < deadline do
		if not isGingerbreadTpActive() then
			return false
		end
		ensureIceSkatingClientEnabled()
		pcall(function()
			LocalPlayer:RequestStreamAroundAsync(MAINMAP_SPAWN_CFRAME.Position, 2)
		end)
		if trackedRigCount > 0 then
			return true
		end
		task.wait(0.2)
	end
	return checkForGingerbreadRigRerender(false) > 0
end

local function triggerMainMapEnter(ignoreCooldown)
	local nowClock = os.clock()
	if isReturningToMainMap then
		if (nowClock - returningLockClock) > 12 then
			isReturningToMainMap = false
		else
			return false
		end
	end
	if isJoiningMinigame or waitingForMinigameStart or isInPropHuntLobbyOrIntermission() or select(1, isActuallyInGame()) then
		return false
	end
	if not ignoreCooldown and (nowClock - lastSetLocTime) < SET_LOC_COOLDOWN then
		return false
	end

	lastSetLocTime = nowClock
	isReturningToMainMap = true
	returningLockClock = nowClock

	local okOuter, entered = pcall(function()
		print(string.format("[IceHub:MainMap] Returning to MainMap from '%s' to begin skate TP...", tostring(getCurrentLocationName() or "Unknown")))
		waitUntilSafeToEnter()

		if not isAlive()
			or waitingForMinigameStart
			or isJoiningMinigame
			or isInPropHuntLobbyOrIntermission()
			or select(1, isActuallyInGame())
		then
			return false
		end

		local teleportSettings = {
			house_owner = LocalPlayer,
			spawn_cframe = MAINMAP_SPAWN_CFRAME,
		}
		local didEnter = enterSafe("MainMap", "MainDoor", teleportSettings)
		if didEnter and isGingerbreadTpActive() then
			print("[IceHub:MainMap] Entered MainMap! Streaming GingerbreadRig targets & starting skate TP...")
			ensureIceSkatingClientEnabled()
			waitForGingerbreadStream(8)
			checkForGingerbreadRigRerender(false)
		end
		return didEnter
	end)

	isReturningToMainMap = false
	return okOuter and entered == true
end

local function cancelPendingFalseWait()
	waitingAfterFalse = false
	falseWaitRemaining = 0
	if transitionThread then
		pcall(task.cancel, transitionThread)
		transitionThread = nil
	end
end

local function scheduleReturnToMainMapAfterMinigame()
	cancelPendingFalseWait()
	if not skatingEnabled then
		return
	end
	if isJoiningMinigame or waitingForMinigameStart or isInPropHuntLobbyOrIntermission() or select(1, isActuallyInGame()) then
		return
	end

	waitingAfterFalse = true
	falseWaitRemaining = POST_MINIGAME_FALSE_WAIT
	transitionThread = task.spawn(function()
		local startClock = os.clock()
		while isAlive() and skatingEnabled do
			if isJoiningMinigame or waitingForMinigameStart or isInPropHuntLobbyOrIntermission() or select(1, isActuallyInGame()) then
				waitingAfterFalse = false
				falseWaitRemaining = 0
				transitionThread = nil
				return
			end
			local elapsed = os.clock() - startClock
			falseWaitRemaining = math.max(0, POST_MINIGAME_FALSE_WAIT - elapsed)
			if elapsed >= POST_MINIGAME_FALSE_WAIT then
				break
			end
			task.wait(0.1)
		end

		waitingAfterFalse = false
		falseWaitRemaining = 0
		transitionThread = nil

		if isAlive()
			and skatingEnabled
			and not isJoiningMinigame
			and not waitingForMinigameStart
			and not isInPropHuntLobbyOrIntermission()
			and not select(1, isActuallyInGame())
		then
			if not nextPileClaimClock then
				nextPileClaimClock = os.clock() + PILE_CLAIM_INTERVAL
			end
			if not isOnMainMap() then
				triggerMainMapEnter(true)
			else
				ensureIceSkatingClientEnabled()
				waitForGingerbreadStream(6)
				checkForGingerbreadRigRerender(false)
			end
		end
	end)
end

-- Unlock any stale lobby/minigame locks and force return from ToyShop when timer <= 06:09 (369s)
local function resumeSkatingForNewCycle(ignoreCooldown)
	waitingForMinigameStart = false
	queuedForTargetTs = nil
	wasInGame = false
	sawMinigameEnabled = false
	loggedSkateSessionStart = false
	cancelPendingFalseWait()

	if not skatingEnabled then
		return
	end

	if not nextPileClaimClock then
		nextPileClaimClock = os.clock() + PILE_CLAIM_INTERVAL
	end

	task.spawn(function()
		if not isAlive() or not skatingEnabled then
			return
		end
		if not isOnMainMap() then
			triggerMainMapEnter(ignoreCooldown == true)
		else
			ensureIceSkatingClientEnabled()
			waitForGingerbreadStream(6)
			checkForGingerbreadRigRerender(false)
		end
	end)
end

local function onMinigameAppEnabledChanged()
	if not isAlive() then
		return
	end
	local enabledNow = isMinigameAppEnabled()
	if enabledNow then
		cancelPendingFalseWait()
		sawMinigameEnabled = true
		if not isInPropHuntLobbyOrIntermission() and not isInResumeSkateWindow() then
			waitingForMinigameStart = false
			queuedForTargetTs = nil
			wasInGame = true
		end
		nextPileClaimClock = nil
	elseif sawMinigameEnabled and not enabledNow then
		sawMinigameEnabled = false
		wasInGame = false
		waitingForMinigameStart = false
		queuedForTargetTs = nil
		scheduleReturnToMainMapAfterMinigame()
	end
end

local function bindMinigameAppListener()
	if appEnabledConn then
		appEnabledConn:Disconnect()
		appEnabledConn = nil
	end
	local app = getMinigameInGameApp()
	if app then
		if app.Enabled then
			sawMinigameEnabled = true
		end
		appEnabledConn = app:GetPropertyChangedSignal("Enabled"):Connect(onMinigameAppEnabledChanged)
	end
end

bindMinigameAppListener()
childAddedConn = PlayerGui.ChildAdded:Connect(function(child)
	if child.Name == "MinigameInGameApp" and child:IsA("ScreenGui") then
		bindMinigameAppListener()
		onMinigameAppEnabledChanged()
	end
end)

local function epochToReadable(ts, useLocal)
	if type(ts) ~= "number" then
		return "N/A"
	end

	local whole = math.floor(ts)
	local frac = ts - whole
	local ms = math.floor(frac * 1000 + 0.5)
	if ms >= 1000 then
		whole += 1
		ms -= 1000
	end

	local fmt = useLocal and "%Y-%m-%d %H:%M:%S" or "!%Y-%m-%d %H:%M:%S"
	local base = os.date(fmt, whole)
	local tz = useLocal and "LOCAL" or "UTC"

	return string.format("%s.%03d %s", base, ms, tz)
end

-- Checks CharWrapperClient validity without touching Humanoid.Health or calling WaitForChild
local function hasValidCharWrapper(char)
	if not CharWrapperClient or typeof(CharWrapperClient.get) ~= "function" then
		return true
	end
	local ok, wrapper = pcall(CharWrapperClient.get, char)
	if not ok or type(wrapper) ~= "table" then
		return false
	end
	if wrapper.char and wrapper.char ~= char then
		return false
	end
	return true
end

local function getCharacterParts(char)
	if not char or typeof(char) ~= "Instance" or not char.Parent then
		return nil, nil, nil
	end
	if not hasValidCharWrapper(char) then
		return nil, nil, nil
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local hrp = char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart
	if not hum or not hrp or not hrp:IsA("BasePart") or not hrp.Parent then
		return nil, nil, nil
	end
	return char, hum, hrp
end

local function normalizeHumanoidState(hum, hrp)
	if not hum or not hum.Parent then
		return
	end
	pcall(function()
		if hum.Sit then
			hum.Sit = false
		end
		if hum.PlatformStand then
			hum.PlatformStand = false
		end
		if hrp and hrp.Parent then
			hrp.Anchored = false
		end
	end)
end

local function getBodyBaseParts(char)
	local bodyParts = {}
	if not char then
		return bodyParts
	end
	for _, desc in ipairs(char:GetDescendants()) do
		if desc:IsA("BasePart") then
			table.insert(bodyParts, desc)
		end
	end
	return bodyParts
end

local function getCircleCFrameAndPart(target)
	if not target or not target.Parent then
		return nil, nil
	end
	if target:IsA("BasePart") then
		return target.CFrame, target
	elseif target:IsA("Model") then
		local part = target.PrimaryPart or target:FindFirstChildWhichIsA("BasePart", true)
		return target:GetPivot(), part
	elseif target:IsA("Attachment") then
		return target.WorldCFrame, target.Parent:IsA("BasePart") and target.Parent or nil
	else
		local part = target:FindFirstChildWhichIsA("BasePart", true)
		if part then
			return part.CFrame, part
		end
	end
	return nil, nil
end

local function touchCircleParts(bodyParts, targetPart)
	if typeof(firetouchinterest) ~= "function" or not targetPart then
		return false, "no_firetouchinterest"
	end
	local actualPart = targetPart:IsA("BasePart") and targetPart or targetPart:FindFirstChildWhichIsA("BasePart", true)
	if not actualPart then
		return false, "no_basepart"
	end

	local fired = false
	for _, limb in ipairs(bodyParts) do
		if limb.Parent and actualPart.Parent then
			pcall(firetouchinterest, limb, actualPart, 0)
			fired = true
		end
	end
	task.wait(TOUCH_HOLD)
	for _, limb in ipairs(bodyParts) do
		if limb.Parent and actualPart.Parent then
			pcall(firetouchinterest, limb, actualPart, 1)
		end
	end
	return fired, fired and "fired" or "no_parts"
end

--------------------------------------------------------------------------------
-- PROP HUNT SEEKER (workspace.PropHuntCandy ONLY) & PROP (HIDER: GINGERBREAD + PANIC + TAUNT)
--------------------------------------------------------------------------------
local function getHotbarApp()
	if not UIManager then
		return nil
	end
	if typeof(UIManager.get_app_instance) == "function" then
		local ok, inst = pcall(UIManager.get_app_instance, "MinigameHotbarApp")
		if ok and inst then
			return inst
		end
	end
	return UIManager.apps and UIManager.apps.MinigameHotbarApp or nil
end

local function getLocalParticipant(state)
	if PropHuntStateClient and typeof(PropHuntStateClient.get_local) == "function" then
		local ok, me = pcall(PropHuntStateClient.get_local)
		if ok and me then
			return me
		end
	end
	if state and typeof(state.participants) == "table" then
		return state.participants[tostring(LocalPlayer.UserId)]
	end
	return nil
end

local function getPropHuntActiveRole()
	if not minigameAllInOneEnabled or not PropHuntStateClient or typeof(PropHuntStateClient.get) ~= "function" then
		return nil
	end
	local ok, role = pcall(function()
		local state = PropHuntStateClient.get()
		local me = getLocalParticipant(state)
		if not state or not me or me.found_at ~= nil then
			return nil
		end
		if state.phase == "Seeking" or me.role == "Seeker" or me.role == "Prop" then
			return me.role
		end
		return nil
	end)
	return ok and role or nil
end

local function setNoclip(char, enabled, savedCollide)
	if enabled then
		local cache = savedCollide or {}
		for _, part in ipairs(char:GetDescendants()) do
			if part:IsA("BasePart") then
				if cache[part] == nil then
					cache[part] = part.CanCollide
				end
				part.CanCollide = false
			end
		end
		return cache
	end

	if savedCollide then
		for part, origCollide in pairs(savedCollide) do
			if part and part.Parent then
				part.CanCollide = origCollide
			end
		end
	end
	return nil
end

local function triggerHotbarButton(buttonKey, allowWhenHidden)
	local ok, fired = pcall(function()
		local hotbarApp = getHotbarApp()
		if hotbarApp then
			local btn = nil
			if typeof(hotbarApp.get_button) == "function" then
				btn = hotbarApp:get_button(buttonKey)
			end
			if not btn and typeof(hotbarApp.hotbar_buttons) == "table" then
				btn = hotbarApp.hotbar_buttons[buttonKey]
			end

			if btn and (btn.visible or allowWhenHidden) and not btn.using then
				local canUse = true
				if typeof(btn.get_can_use) == "function" then
					local okUse, resUse = pcall(btn.get_can_use)
					canUse = okUse and (resUse == true)
				end

				if canUse then
					if typeof(btn.use) == "function" then
						btn:use()
						return true
					elseif typeof(btn.get_use_promise) == "function" then
						btn.get_use_promise()
						return true
					end
				end
			end
		end
		return false
	end)
	return ok and fired == true
end

local function getCandyTargetPartAndPos(candyInst)
	if not candyInst or not candyInst.Parent then
		return nil, nil
	end
	if candyInst:IsA("BasePart") then
		return candyInst, candyInst.Position
	end
	local collider = candyInst:FindFirstChild("Collider")
	if collider and collider:IsA("BasePart") then
		return collider, collider.Position
	end
	local rootPart = candyInst:FindFirstChild("RootPart")
	if rootPart and rootPart:IsA("BasePart") then
		return rootPart, rootPart.Position
	end
	local cf, part = getCircleCFrameAndPart(candyInst)
	return part, cf and cf.Position or nil
end

local function getPropHuntCandies(hrpPos)
	local list = {}
	local candyFolder = Workspace:FindFirstChild("PropHuntCandy")
	if not candyFolder then
		return list
	end

	for _, child in ipairs(candyFolder:GetChildren()) do
		if child and child.Parent then
			local touchPart, pos = getCandyTargetPartAndPos(child)
			if pos then
				table.insert(list, {
					id = child.Name,
					pos = pos,
					instance = child,
					touchPart = touchPart or child,
					dist = (pos - hrpPos).Magnitude,
				})
			end
		end
	end

	table.sort(list, function(a, b)
		return a.dist < b.dist
	end)
	return list
end

local function walkToCandyTarget(candy)
	local char, hum, hrp = getCharacterParts(LocalPlayer.Character)
	if not char or not hum or not hrp then
		return false
	end

	local savedCollide = nil
	local noclipConn = nil
	if NOCLIP_ENABLED then
		savedCollide = setNoclip(char, true, nil)
		noclipConn = RunService.Stepped:Connect(function()
			local currentChar = LocalPlayer.Character
			if currentChar and currentChar.Parent and hasValidCharWrapper(currentChar) then
				savedCollide = setNoclip(currentChar, true, savedCollide)
			end
		end)
	end

	local function cleanupNoclip()
		if noclipConn then
			noclipConn:Disconnect()
			noclipConn = nil
		end
		local currentChar = LocalPlayer.Character
		if currentChar then
			setNoclip(currentChar, false, savedCollide)
		end
	end

	local startTime = os.clock()
	local lastProgClock = startTime
	local lastProgPos = hrp.Position
	local toggleJitter = false

	while isAlive() and minigameAllInOneEnabled and AUTO_SEEKER_ENABLED and getPropHuntActiveRole() == "Seeker" do
		if not candy.instance or not candy.instance.Parent then
			cleanupNoclip()
			return true
		end

		char, hum, hrp = getCharacterParts(LocalPlayer.Character)
		if not char or not hum or not hrp then
			cleanupNoclip()
			return false
		end

		normalizeHumanoidState(hum, hrp)

		local touchPart, livePos = getCandyTargetPartAndPos(candy.instance)
		local targetPos = livePos or candy.pos

		local delta = targetPos - hrp.Position
		local horizDist = Vector3.new(delta.X, 0, delta.Z).Magnitude
		if horizDist <= CANDY_ARRIVAL_DIST and math.abs(delta.Y) <= 8.0 then
			if touchPart and touchPart.Parent then
				touchCircleParts(getBodyBaseParts(char), touchPart)
			end
			cleanupNoclip()
			return true
		end

		local nowClock = os.clock()
		if (nowClock - startTime) >= MAX_WALK_TIME then
			cleanupNoclip()
			return false
		end

		if (nowClock - lastProgClock) >= STUCK_CHECK_WINDOW then
			if (hrp.Position - lastProgPos).Magnitude < STUCK_MIN_PROGRESS then
				pcall(function()
					hum.Jump = true
					local dir = horizDist > 0.01 and Vector3.new(delta.X, 0, delta.Z).Unit or hrp.CFrame.LookVector
					hrp.AssemblyLinearVelocity = Vector3.zero
					hrp.CFrame = hrp.CFrame + (dir * math.min(3.5, horizDist)) + Vector3.new(0, 1.5, 0)
				end)
			end
			lastProgClock = nowClock
			lastProgPos = hrp.Position
		end

		toggleJitter = not toggleJitter
		local moveGoal = targetPos + (toggleJitter and Vector3.new(0.15, 0, 0) or Vector3.new(-0.15, 0, 0))
		pcall(function()
			hum:MoveTo(moveGoal)
		end)
		task.wait(STEP_REFRESH)
	end

	cleanupNoclip()
	return false
end

local function hiderWalkToGingerbreadRigs()
	local char, hum, hrp = getCharacterParts(LocalPlayer.Character)
	if not char or not hum or not hrp then
		return
	end

	local rigs = getSkatingTargets()
	if #rigs == 0 then
		checkForGingerbreadRigRerender(false)
		rigs = getSkatingTargets()
	end
	if #rigs == 0 then
		return
	end

	table.sort(rigs, function(a, b)
		local cfA = getCircleCFrameAndPart(a)
		local cfB = getCircleCFrameAndPart(b)
		local dA = cfA and (cfA.Position - hrp.Position).Magnitude or math.huge
		local dB = cfB and (cfB.Position - hrp.Position).Magnitude or math.huge
		return dA < dB
	end)

	local savedCollide = nil
	local noclipConn = nil
	if NOCLIP_ENABLED then
		savedCollide = setNoclip(char, true, nil)
		noclipConn = RunService.Stepped:Connect(function()
			local currentChar = LocalPlayer.Character
			if currentChar and currentChar.Parent and hasValidCharWrapper(currentChar) then
				savedCollide = setNoclip(currentChar, true, savedCollide)
			end
		end)
	end

	local function cleanupNoclip()
		if noclipConn then
			noclipConn:Disconnect()
			noclipConn = nil
		end
		local currentChar = LocalPlayer.Character
		if currentChar then
			setNoclip(currentChar, false, savedCollide)
		end
	end

	for _, rig in ipairs(rigs) do
		if not isAlive() or not minigameAllInOneEnabled or not AUTO_HIDER_ENABLED or getPropHuntActiveRole() ~= "Prop" then
			break
		end
		if not isGingerbreadRigActiveAndCollectible(rig) then
			continue
		end

		local startWalk = os.clock()
		local lastProgClock = startWalk
		local lastProgPos = hrp.Position
		local toggleJitter = false

		while isAlive() and minigameAllInOneEnabled and AUTO_HIDER_ENABLED and getPropHuntActiveRole() == "Prop" do
			if not isGingerbreadRigActiveAndCollectible(rig) then
				break
			end
			char, hum, hrp = getCharacterParts(LocalPlayer.Character)
			if not char or not hum or not hrp then
				cleanupNoclip()
				return
			end
			normalizeHumanoidState(hum, hrp)

			local targetCF, touchPart = getCircleCFrameAndPart(rig)
			if not targetCF then
				break
			end

			local delta = targetCF.Position - hrp.Position
			local horizDist = Vector3.new(delta.X, 0, delta.Z).Magnitude
			if horizDist <= HIDER_GINGERBREAD_ARRIVAL_DIST and math.abs(delta.Y) <= 7.5 then
				if touchPart then
					touchCircleParts(getBodyBaseParts(char), touchPart)
				end
				break
			end

			local nowClock = os.clock()
			if (nowClock - startWalk) >= HIDER_GINGERBREAD_MAX_WALK_TIME then
				break
			end

			if (nowClock - lastProgClock) >= STUCK_CHECK_WINDOW then
				if (hrp.Position - lastProgPos).Magnitude < STUCK_MIN_PROGRESS then
					pcall(function()
						hum.Jump = true
						local dir = horizDist > 0.01 and Vector3.new(delta.X, 0, delta.Z).Unit or hrp.CFrame.LookVector
						hrp.AssemblyLinearVelocity = Vector3.zero
						hrp.CFrame = hrp.CFrame + (dir * math.min(3.5, horizDist)) + Vector3.new(0, 1.5, 0)
					end)
				end
				lastProgClock = nowClock
				lastProgPos = hrp.Position
			end

			toggleJitter = not toggleJitter
			local moveGoal = targetCF.Position + (toggleJitter and Vector3.new(0.15, 0, 0) or Vector3.new(-0.15, 0, 0))
			pcall(function()
				hum:MoveTo(moveGoal)
			end)
			task.wait(STEP_REFRESH)
		end
	end

	cleanupNoclip()
end

--------------------------------------------------------------------------------
-- GingerbreadRig TP & MINIGAME JOIN / IN-GAME FLOW
--------------------------------------------------------------------------------
local function tpIntoCircleTarget(target)
	if not isGingerbreadTpActive() then
		return false
	end
	if not isGingerbreadRigActiveAndCollectible(target) then
		unregisterGingerbreadRig(target)
		return false
	end
	local char, _, hrp = getCharacterParts(LocalPlayer.Character)
	local circleCFrame, touchPart = getCircleCFrameAndPart(target)
	if not circleCFrame or not hrp then
		return false
	end
	ensureIceSkatingClientEnabled()
	local centerPos = circleCFrame.Position + Vector3.new(0, 1, 0)
	local alignedCFrame = CFrame.lookAt(centerPos + TP_OFFSET, centerPos + circleCFrame.LookVector)
	local bodyParts = getBodyBaseParts(char)
	hrp.AssemblyLinearVelocity = Vector3.zero
	hrp.CFrame = alignedCFrame
	if touchPart then
		touchCircleParts(bodyParts, touchPart)
	end
	if IceSkatingNet and IceSkatingNet.PickUpGingerbread and type(IceSkatingNet.PickUpGingerbread.fire_server) == "function" then
		local gbId = target and tostring(target.Name or "")
		if gbId ~= "" then
			pcall(function()
				IceSkatingNet.PickUpGingerbread:fire_server({
					["interior_name"] = getCurrentLocationName() or "MainMap!Winter26",
					["gingerbread_id"] = gbId,
				})
			end)
		end
	end
	return true
end

local function runGingerbreadPassOnce()
	if not isGingerbreadTpActive() then
		return 0
	end
	ensureIceSkatingClientEnabled()
	local circles = getSkatingTargets()
	if #circles == 0 then
		waitForGingerbreadStream(4)
		checkForGingerbreadRigRerender(false)
		circles = getSkatingTargets()
	end
	for _, circle in ipairs(circles) do
		if not isAlive() or not isGingerbreadTpActive() then
			break
		end
		tpIntoCircleTarget(circle)
		task.wait(SKATE_STEP_DELAY)
	end
	return #circles
end

local function getJoinZoneTarget()
	local interiors = Workspace:FindFirstChild("Interiors")
	local joinDestId = getJoinZoneDestinationId(MINIGAME_ID)
	local toyShop = (interiors and joinDestId and interiors:FindFirstChild(joinDestId))
		or (interiors and interiors:FindFirstChild("Christmas2026ToyShop"))
	local joinZone = toyShop and toyShop:FindFirstChild("prophunt_2026_join_zone", true)
	return joinZone, toyShop
end

local function tpToPropHuntJoinZone(forceBypassToggle)
	if (not minigameAllInOneEnabled and not forceBypassToggle) or isJoiningMinigame then
		return false
	end
	if not forceBypassToggle and (os.clock() - lastJoinAttemptClock) < 3.5 and not select(1, isActuallyInGame()) then
		return false
	end

	lastJoinAttemptClock = os.clock()
	isJoiningMinigame = true
	isReturningToMainMap = false
	waitingForMinigameStart = true
	queuedForTargetTs = select(1, getPropHuntCycleData())
	nextPileClaimClock = nil
	cancelPendingFalseWait()

	local success = false
	pcall(function()
		local joinZoneDestinationId = getJoinZoneDestinationId(MINIGAME_ID) or "Christmas2026ToyShop"
		local tpPart = getJoinZoneTeleportPart(MINIGAME_ID)

		print(string.format("[PropHunt:Join] Entering '%s' via InteriorsM.enter (tpPart: %s)...", tostring(joinZoneDestinationId), tostring(tpPart)))
		waitUntilSafeToEnter()

		if tpPart then
			enterSafe(joinZoneDestinationId, "MainDoor", {
				["spawn_cframe"] = tpPart.CFrame
			})
		else
			enterSafe(joinZoneDestinationId, "MainDoor", {
				house_owner = LocalPlayer,
			})
		end

		for _ = 1, 20 do
			task.wait(0.25)
			if getJoinZoneTarget() or isInToyShop() then
				break
			end
		end

		local joinZone = getJoinZoneTarget()
		local char, _, hrp = getCharacterParts(LocalPlayer.Character)
		if joinZone and hrp then
			local targetCFrame, touchPart = getCircleCFrameAndPart(joinZone)
			if targetCFrame then
				hrp.AssemblyLinearVelocity = Vector3.zero
				hrp.CFrame = targetCFrame + TP_OFFSET
				touchCircleParts(getBodyBaseParts(char), touchPart or joinZone)
			end
		end

		if isInToyShop() or joinZone ~= nil or select(1, isActuallyInGame()) then
			queuedForTargetTs = select(1, getPropHuntCycleData()) or queuedForTargetTs
			success = true
			print("[PropHunt:Join] Successfully positioned in ToyShop / join circle!")
		else
			waitingForMinigameStart = false
			queuedForTargetTs = nil
			warn("[PropHunt:Join] Did not reach ToyShop yet — will retry automatically.")
		end
	end)

	isJoiningMinigame = false
	return success
end

local function GotoPropHuntOnceTimerSays(info)
	local isManual = type(info) == "table" and info.manual == true
	if not minigameAllInOneEnabled and not isManual then
		return false
	end
	return tpToPropHuntJoinZone(isManual)
end

local function getIceSkatingInfo()
	local iceCycleId = nil
	local storeKey = (IceSkatingConstants and IceSkatingConstants.store_key) or "winter_2026_ice_skating_manager"
	pcall(function()
		if ClientData and type(ClientData.get) == "function" then
			local mgrData = ClientData.get(storeKey)
			if type(mgrData) == "table" then
				iceCycleId = mgrData.gingerbread_cycle_identifier
			end
		end
	end)

	if not isGingerbreadTpActive() then
		return false, iceCycleId
	end

	local isSkating = (trackedRigCount > 0)

	if not isSkating then
		pcall(function()
			if ClientData and type(ClientData.get) == "function" then
				local mgrData = ClientData.get(storeKey)
				if type(mgrData) == "table" and type(mgrData.race_quest_stages_by_interior) == "table" then
					for _, stage in pairs(mgrData.race_quest_stages_by_interior) do
						if stage ~= nil and tostring(stage) ~= "" and tostring(stage) ~= "none" then
							isSkating = true
							break
						end
					end
				end
			end
		end)
	end

	return isSkating, iceCycleId
end

-- Build UI
local existingGui = PlayerGui:FindFirstChild("PropHuntCycleUI")
if existingGui then
	existingGui:Destroy()
end

screenGui = Instance.new("ScreenGui")
screenGui.Name = "PropHuntCycleUI"
screenGui.ResetOnSpawn = false
screenGui.Parent = PlayerGui

mainFrame = Instance.new("Frame")
mainFrame.Name = "MainFrame"
mainFrame.Size = UDim2.new(0, 410, 0, 446)
mainFrame.Position = UDim2.new(0.5, -205, 0.16, 0)
mainFrame.BackgroundColor3 = Color3.fromRGB(22, 24, 30)
mainFrame.BorderSizePixel = 0
mainFrame.Active = true
mainFrame.Draggable = true
mainFrame.Parent = screenGui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 8)
corner.Parent = mainFrame

local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(65, 72, 88)
stroke.Thickness = 1
stroke.Parent = mainFrame

local titleLabel = Instance.new("TextLabel")
titleLabel.Name = "TitleLabel"
titleLabel.Size = UDim2.new(1, -74, 0, 24)
titleLabel.Position = UDim2.new(0, 8, 0, 6)
titleLabel.BackgroundTransparency = 1
titleLabel.Font = Enum.Font.GothamBold
titleLabel.TextSize = 13
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.TextColor3 = Color3.fromRGB(255, 215, 110)
titleLabel.Text = "WIP - WORK IN PROGRESS EXPECT BUGS!"
titleLabel.Parent = mainFrame

local minimizeBtn = Instance.new("TextButton")
minimizeBtn.Name = "MinimizeBtn"
minimizeBtn.Size = UDim2.new(0, 24, 0, 22)
minimizeBtn.Position = UDim2.new(1, -60, 0, 7)
minimizeBtn.BackgroundColor3 = Color3.fromRGB(58, 66, 84)
minimizeBtn.BorderSizePixel = 0
minimizeBtn.Font = Enum.Font.GothamBold
minimizeBtn.TextSize = 14
minimizeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
minimizeBtn.Text = "-"
minimizeBtn.Parent = mainFrame

local minCorner = Instance.new("UICorner")
minCorner.CornerRadius = UDim.new(0, 5)
minCorner.Parent = minimizeBtn

local closeBtn = Instance.new("TextButton")
closeBtn.Name = "CloseBtn"
closeBtn.Size = UDim2.new(0, 24, 0, 22)
closeBtn.Position = UDim2.new(1, -32, 0, 7)
closeBtn.BackgroundColor3 = Color3.fromRGB(165, 52, 52)
closeBtn.BorderSizePixel = 0
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 12
closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
closeBtn.Text = "X"
closeBtn.Parent = mainFrame

local closeCorner = Instance.new("UICorner")
closeCorner.CornerRadius = UDim.new(0, 5)
closeCorner.Parent = closeBtn

openUiButton = Instance.new("TextButton")
openUiButton.Name = "OpenUiButton"
openUiButton.Size = UDim2.new(0, 120, 0, 32)
openUiButton.Position = UDim2.new(0, 16, 0.5, -16)
openUiButton.BackgroundColor3 = Color3.fromRGB(32, 36, 46)
openUiButton.BorderSizePixel = 0
openUiButton.Font = Enum.Font.GothamBold
openUiButton.TextSize = 12
openUiButton.TextColor3 = Color3.fromRGB(255, 215, 110)
openUiButton.Text = "OPEN UI (WIP)"
openUiButton.Visible = false
openUiButton.Active = true
openUiButton.Draggable = true
openUiButton.Parent = screenGui

local openCorner = Instance.new("UICorner")
openCorner.CornerRadius = UDim.new(0, 7)
openCorner.Parent = openUiButton

local openStroke = Instance.new("UIStroke")
openStroke.Color = Color3.fromRGB(75, 120, 195)
openStroke.Thickness = 1
openStroke.Parent = openUiButton

local function setMinimized(minimized)
	if not isAlive() then
		return
	end
	mainFrame.Visible = not minimized
	openUiButton.Visible = minimized
end

minimizeBtn.MouseButton1Click:Connect(function()
	setMinimized(true)
end)

openUiButton.MouseButton1Click:Connect(function()
	setMinimized(false)
end)

closeBtn.MouseButton1Click:Connect(function()
	running = false
	AppState.scriptRunning = false
	skatingEnabled = false
	minigameAllInOneEnabled = false
	adventAutoClaimEnabled = false
	waitingForMinigameStart = false
	queuedForTargetTs = nil
	cancelPendingFalseWait()
	if rigAddedConn then
		rigAddedConn:Disconnect()
		rigAddedConn = nil
	end
	if rigRemovingConn then
		rigRemovingConn:Disconnect()
		rigRemovingConn = nil
	end
	if appEnabledConn then
		appEnabledConn:Disconnect()
		appEnabledConn = nil
	end
	if childAddedConn then
		childAddedConn:Disconnect()
		childAddedConn = nil
	end
	if heartbeatConn then
		heartbeatConn:Disconnect()
		heartbeatConn = nil
	end
	if screenGui then
		screenGui:Destroy()
		screenGui = nil
	end
end)

local nowTimeLabel = Instance.new("TextLabel")
nowTimeLabel.Name = "NowTimeLabel"
nowTimeLabel.Size = UDim2.new(1, -16, 0, 20)
nowTimeLabel.Position = UDim2.new(0, 8, 0, 32)
nowTimeLabel.BackgroundTransparency = 1
nowTimeLabel.Font = Enum.Font.GothamMedium
nowTimeLabel.TextSize = 11
nowTimeLabel.TextXAlignment = Enum.TextXAlignment.Left
nowTimeLabel.TextColor3 = Color3.fromRGB(185, 200, 225)
nowTimeLabel.Text = "Now: Loading..."
nowTimeLabel.Parent = mainFrame

local timerLabel = Instance.new("TextLabel")
timerLabel.Name = "TimerLabel"
timerLabel.Size = UDim2.new(1, -16, 0, 22)
timerLabel.Position = UDim2.new(0, 8, 0, 54)
timerLabel.BackgroundTransparency = 1
timerLabel.Font = Enum.Font.GothamSemibold
timerLabel.TextSize = 12
timerLabel.TextXAlignment = Enum.TextXAlignment.Left
timerLabel.TextColor3 = Color3.fromRGB(190, 245, 200)
timerLabel.Text = "Prop Hunt Cycle: Waiting..."
timerLabel.Parent = mainFrame

local targetTimeLabel = Instance.new("TextLabel")
targetTimeLabel.Name = "TargetTimeLabel"
targetTimeLabel.Size = UDim2.new(1, -16, 0, 20)
targetTimeLabel.Position = UDim2.new(0, 8, 0, 76)
targetTimeLabel.BackgroundTransparency = 1
targetTimeLabel.Font = Enum.Font.GothamMedium
targetTimeLabel.TextSize = 11
targetTimeLabel.TextXAlignment = Enum.TextXAlignment.Left
targetTimeLabel.TextColor3 = Color3.fromRGB(175, 185, 205)
targetTimeLabel.Text = "Cycle Target: N/A"
targetTimeLabel.Parent = mainFrame

local cycleIdLabel = Instance.new("TextLabel")
cycleIdLabel.Name = "CycleIdLabel"
cycleIdLabel.Size = UDim2.new(1, -16, 0, 20)
cycleIdLabel.Position = UDim2.new(0, 8, 0, 98)
cycleIdLabel.BackgroundTransparency = 1
cycleIdLabel.Font = Enum.Font.GothamMedium
cycleIdLabel.TextSize = 12
cycleIdLabel.TextXAlignment = Enum.TextXAlignment.Left
cycleIdLabel.TextColor3 = Color3.fromRGB(210, 215, 230)
cycleIdLabel.Text = "PropHunt ID: N/A | Ice ID: N/A"
cycleIdLabel.Parent = mainFrame

local iceFlagLabel = Instance.new("TextLabel")
iceFlagLabel.Name = "IceSkatingFlagLabel"
iceFlagLabel.Size = UDim2.new(1, -16, 0, 20)
iceFlagLabel.Position = UDim2.new(0, 8, 0, 120)
iceFlagLabel.BackgroundTransparency = 1
iceFlagLabel.Font = Enum.Font.GothamMedium
iceFlagLabel.TextSize = 12
iceFlagLabel.TextXAlignment = Enum.TextXAlignment.Left
iceFlagLabel.TextColor3 = Color3.fromRGB(165, 215, 255)
iceFlagLabel.Text = "IS Skating Flag: FALSE | GingerbreadRigs: 0"
iceFlagLabel.Parent = mainFrame

local pileCountdownLabel = Instance.new("TextLabel")
pileCountdownLabel.Name = "PileCountdownLabel"
pileCountdownLabel.Size = UDim2.new(1, -16, 0, 20)
pileCountdownLabel.Position = UDim2.new(0, 8, 0, 142)
pileCountdownLabel.BackgroundTransparency = 1
pileCountdownLabel.Font = Enum.Font.GothamSemibold
pileCountdownLabel.TextSize = 12
pileCountdownLabel.TextXAlignment = Enum.TextXAlignment.Left
pileCountdownLabel.TextColor3 = Color3.fromRGB(140, 240, 195)
pileCountdownLabel.Text = "Pile Redeem: #0 | Next in 10.0s | Pile GB: N/A"
pileCountdownLabel.Parent = mainFrame

local watchStatusLabel = Instance.new("TextLabel")
watchStatusLabel.Name = "WatchStatusLabel"
watchStatusLabel.Size = UDim2.new(1, -16, 0, 20)
watchStatusLabel.Position = UDim2.new(0, 8, 0, 164)
watchStatusLabel.BackgroundTransparency = 1
watchStatusLabel.Font = Enum.Font.GothamMedium
watchStatusLabel.TextSize = 11
watchStatusLabel.TextXAlignment = Enum.TextXAlignment.Left
watchStatusLabel.TextColor3 = Color3.fromRGB(220, 195, 130)
watchStatusLabel.Text = "Location: None | Title: (none)"
watchStatusLabel.Parent = mainFrame

local adventStatusLabel = Instance.new("TextLabel")
adventStatusLabel.Name = "AdventStatusLabel"
adventStatusLabel.Size = UDim2.new(1, -16, 0, 20)
adventStatusLabel.Position = UDim2.new(0, 8, 0, 186)
adventStatusLabel.BackgroundTransparency = 1
adventStatusLabel.Font = Enum.Font.GothamMedium
adventStatusLabel.TextSize = 11
adventStatusLabel.TextXAlignment = Enum.TextXAlignment.Left
adventStatusLabel.TextColor3 = Color3.fromRGB(255, 190, 145)
adventStatusLabel.Text = "Advent: OFF"
adventStatusLabel.Parent = mainFrame

local skatingToggleBtn = Instance.new("TextButton")
skatingToggleBtn.Name = "SkatingToggleBtn"
skatingToggleBtn.Size = UDim2.new(1, -16, 0, 28)
skatingToggleBtn.Position = UDim2.new(0, 8, 0, 214)
skatingToggleBtn.BorderSizePixel = 0
skatingToggleBtn.Font = Enum.Font.GothamBold
skatingToggleBtn.TextSize = 12
skatingToggleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
skatingToggleBtn.Parent = mainFrame

local skateBtnCorner = Instance.new("UICorner")
skateBtnCorner.CornerRadius = UDim.new(0, 6)
skateBtnCorner.Parent = skatingToggleBtn

local enableMinigameBtn = Instance.new("TextButton")
enableMinigameBtn.Name = "EnableMinigameBtn"
enableMinigameBtn.Size = UDim2.new(1, -16, 0, 28)
enableMinigameBtn.Position = UDim2.new(0, 8, 0, 248)
enableMinigameBtn.BorderSizePixel = 0
enableMinigameBtn.Font = Enum.Font.GothamBold
enableMinigameBtn.TextSize = 12
enableMinigameBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
enableMinigameBtn.Parent = mainFrame

local minigameBtnCorner = Instance.new("UICorner")
minigameBtnCorner.CornerRadius = UDim.new(0, 6)
minigameBtnCorner.Parent = enableMinigameBtn

local adventToggleBtn = Instance.new("TextButton")
adventToggleBtn.Name = "AdventToggleBtn"
adventToggleBtn.Size = UDim2.new(1, -16, 0, 28)
adventToggleBtn.Position = UDim2.new(0, 8, 0, 282)
adventToggleBtn.BorderSizePixel = 0
adventToggleBtn.Font = Enum.Font.GothamBold
adventToggleBtn.TextSize = 12
adventToggleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
adventToggleBtn.Parent = mainFrame

local adventBtnCorner = Instance.new("UICorner")
adventBtnCorner.CornerRadius = UDim.new(0, 6)
adventBtnCorner.Parent = adventToggleBtn

local tpGingerbreadBtn = Instance.new("TextButton")
tpGingerbreadBtn.Name = "TpGingerbreadOnceBtn"
tpGingerbreadBtn.Size = UDim2.new(1, -16, 0, 28)
tpGingerbreadBtn.Position = UDim2.new(0, 8, 0, 316)
tpGingerbreadBtn.BackgroundColor3 = Color3.fromRGB(48, 120, 110)
tpGingerbreadBtn.BorderSizePixel = 0
tpGingerbreadBtn.Font = Enum.Font.GothamBold
tpGingerbreadBtn.TextSize = 12
tpGingerbreadBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
tpGingerbreadBtn.Text = "TP Gingerbread Once (Test)"
tpGingerbreadBtn.Parent = mainFrame

local gbBtnCorner = Instance.new("UICorner")
gbBtnCorner.CornerRadius = UDim.new(0, 6)
gbBtnCorner.Parent = tpGingerbreadBtn

local gotoButton = Instance.new("TextButton")
gotoButton.Name = "GotoPropHuntOnceTimerSaysBtn"
gotoButton.Size = UDim2.new(1, -16, 0, 30)
gotoButton.Position = UDim2.new(0, 8, 0, 350)
gotoButton.BackgroundColor3 = Color3.fromRGB(45, 95, 175)
gotoButton.BorderSizePixel = 0
gotoButton.Font = Enum.Font.GothamBold
gotoButton.TextSize = 12
gotoButton.TextColor3 = Color3.fromRGB(255, 255, 255)
gotoButton.Text = "GotoPropHuntOnceTimerSays (.enter)"
gotoButton.Parent = mainFrame

local btnCorner = Instance.new("UICorner")
btnCorner.CornerRadius = UDim.new(0, 6)
btnCorner.Parent = gotoButton

local wipBannerLabel = Instance.new("TextLabel")
wipBannerLabel.Name = "WipBannerLabel"
wipBannerLabel.Size = UDim2.new(1, -16, 0, 24)
wipBannerLabel.Position = UDim2.new(0, 8, 0, 388)
wipBannerLabel.BackgroundColor3 = Color3.fromRGB(55, 42, 18)
wipBannerLabel.BorderSizePixel = 0
wipBannerLabel.Font = Enum.Font.GothamBold
wipBannerLabel.TextSize = 12
wipBannerLabel.TextColor3 = Color3.fromRGB(255, 215, 100)
wipBannerLabel.Text = 'WIP ("WORK IN PROGRESS EXPECT BUGS!")'
wipBannerLabel.Parent = mainFrame

local wipCorner = Instance.new("UICorner")
wipCorner.CornerRadius = UDim.new(0, 6)
wipCorner.Parent = wipBannerLabel

local function refreshToggleVisuals()
	if skatingEnabled then
		skatingToggleBtn.Text = "Gingerbread Skating: ON"
		skatingToggleBtn.BackgroundColor3 = Color3.fromRGB(38, 130, 95)
	else
		skatingToggleBtn.Text = "Gingerbread Skating: OFF"
		skatingToggleBtn.BackgroundColor3 = Color3.fromRGB(90, 95, 108)
	end

	if minigameAllInOneEnabled then
		enableMinigameBtn.Text = "Enable Minigame (All-in-One): ON"
		enableMinigameBtn.BackgroundColor3 = Color3.fromRGB(45, 115, 175)
	else
		enableMinigameBtn.Text = "Enable Minigame (All-in-One): OFF"
		enableMinigameBtn.BackgroundColor3 = Color3.fromRGB(90, 95, 108)
	end

	if adventAutoClaimEnabled then
		adventToggleBtn.Text = "Advent Calendar Claim: ON"
		adventToggleBtn.BackgroundColor3 = Color3.fromRGB(165, 85, 45)
	else
		adventToggleBtn.Text = "Advent Calendar Claim: OFF"
		adventToggleBtn.BackgroundColor3 = Color3.fromRGB(90, 95, 108)
	end
end

skatingToggleBtn.MouseButton1Click:Connect(function()
	skatingEnabled = not skatingEnabled
	loggedSkateSessionStart = false
	if skatingEnabled then
		ensureIceSkatingClientEnabled()
		if not nextPileClaimClock then
			nextPileClaimClock = os.clock() + PILE_CLAIM_INTERVAL
		end
		if isGingerbreadTpActive() then
			task.spawn(function()
				if not isOnMainMap() then
					triggerMainMapEnter(true)
				end
				checkForGingerbreadRigRerender(false)
				runGingerbreadPassOnce()
			end)
		end
	else
		cancelPendingFalseWait()
		nextPileClaimClock = nil
	end
	refreshToggleVisuals()
end)

enableMinigameBtn.MouseButton1Click:Connect(function()
	minigameAllInOneEnabled = not minigameAllInOneEnabled
	if not minigameAllInOneEnabled then
		wasInGame = false
		isJoiningMinigame = false
		waitingForMinigameStart = false
		queuedForTargetTs = nil
		if skatingEnabled then
			if not nextPileClaimClock then
				nextPileClaimClock = os.clock() + PILE_CLAIM_INTERVAL
			end
			if not isOnMainMap() then
				task.spawn(function()
					triggerMainMapEnter(true)
				end)
			end
		end
	end
	refreshToggleVisuals()
end)

adventToggleBtn.MouseButton1Click:Connect(function()
	adventAutoClaimEnabled = not adventAutoClaimEnabled
	table.clear(lastAdventAttemptTimeByDoor)
	isClaimingAdventDoor = false
	refreshToggleVisuals()
	updateAdventStatus()
end)

tpGingerbreadBtn.MouseButton1Click:Connect(function()
	task.spawn(function()
		ensureIceSkatingClientEnabled()
		checkForGingerbreadRigRerender(false)
		local circles = getSkatingTargets()
		if #circles == 0 then
			triggerMainMapEnter(true)
			checkForGingerbreadRigRerender(false)
			circles = getSkatingTargets()
		end
		for _, circle in ipairs(circles) do
			local char, _, hrp = getCharacterParts(LocalPlayer.Character)
			local circleCFrame, touchPart = getCircleCFrameAndPart(circle)
			if circleCFrame and hrp then
				local centerPos = circleCFrame.Position + Vector3.new(0, 1, 0)
				hrp.AssemblyLinearVelocity = Vector3.zero
				hrp.CFrame = CFrame.lookAt(centerPos + TP_OFFSET, centerPos + circleCFrame.LookVector)
				if touchPart then
					touchCircleParts(getBodyBaseParts(char), touchPart)
				end
			end
			task.wait(SKATE_STEP_DELAY)
		end
	end)
end)

refreshToggleVisuals()

gotoButton.MouseButton1Click:Connect(function()
	local targetTs, identifier = getPropHuntCycleData()
	local isSkating, iceCycleId = getIceSkatingInfo()
	local now = getNow()
	local remaining = targetTs and math.max(0, math.floor(targetTs - now)) or nil

	task.spawn(GotoPropHuntOnceTimerSays, {
		source = "manual",
		remaining = remaining,
		targetTimestamp = targetTs,
		readableTime = targetTs and epochToReadable(targetTs, true) or "N/A",
		identifier = identifier,
		cycleNumber = cycleNumber,
		iceSkating = isSkating,
		iceCycleId = iceCycleId,
		manual = true
	})
end)

-- Claim winter_2026_ice_skating_pile every 10s while gingerbread skating is active
task.spawn(function()
	while isAlive() do
		if isGingerbreadTpActive() then
			if not nextPileClaimClock then
				nextPileClaimClock = os.clock() + PILE_CLAIM_INTERVAL
			end
			if os.clock() >= nextPileClaimClock then
				claimIceSkatingPile()
				nextPileClaimClock = os.clock() + PILE_CLAIM_INTERVAL
			end
			task.wait(0.1)
		else
			nextPileClaimClock = nil
			task.wait(0.25)
		end
	end
end)

-- Prop Hunt Seeker loop: ONLY walks to workspace.PropHuntCandy
task.spawn(function()
	while isAlive() do
		if not minigameAllInOneEnabled or not AUTO_SEEKER_ENABLED or getPropHuntActiveRole() ~= "Seeker" then
			task.wait(0.35)
			continue
		end

		local _, _, hrp = getCharacterParts(LocalPlayer.Character)
		if not hrp then
			task.wait(0.2)
			continue
		end

		local candies = getPropHuntCandies(hrp.Position)
		if #candies == 0 then
			task.wait(0.25)
			continue
		end

		for _, candy in ipairs(candies) do
			if not isAlive() or not minigameAllInOneEnabled or not AUTO_SEEKER_ENABLED or getPropHuntActiveRole() ~= "Seeker" then
				break
			end
			if candy.instance and candy.instance.Parent then
				print(string.format("[PropHunt:Seeker] Walking to PropHuntCandy %s | Dist: %.1f", candy.id, candy.dist))
				walkToCandyTarget(candy)
			end
		end

		task.wait(0.15)
	end
end)

-- Prop Hunt Hider (Prop) loop: ONLY walks to GingerbreadRigs and triggers PANIC ("panic") & TAUNT ("taunt")
task.spawn(function()
	local lastPanicClock = -math.huge
	local lastTauntClock = -math.huge
	local tauntCooldown = math.max((PropHuntConfig and tonumber(PropHuntConfig.TAUNT_COOLDOWN)) or 5, 1)

	while isAlive() do
		if not minigameAllInOneEnabled or not AUTO_HIDER_ENABLED or getPropHuntActiveRole() ~= "Prop" then
			task.wait(0.35)
			continue
		end

		local nowClock = os.clock()

		if (nowClock - lastPanicClock) >= 1.0 then
			if triggerHotbarButton("panic", true) then
				lastPanicClock = nowClock
				print("[PropHunt:Prop] Triggered PANIC")
			end
		end

		if (nowClock - lastTauntClock) >= tauntCooldown then
			local fired = triggerHotbarButton("taunt", true)
			if not fired and ProphuntCharacterController and typeof(ProphuntCharacterController.request_taunt) == "function" then
				pcall(ProphuntCharacterController.request_taunt)
				fired = true
			end
			if fired then
				lastTauntClock = nowClock
				print("[PropHunt:Prop] Triggered TAUNT")
			end
		end

		hiderWalkToGingerbreadRigs()
		task.wait(HIDER_LOOP_INTERVAL)
	end
end)

-- Continuous GingerbreadRig Skating Loop (strictly yields during <= 00:50 join window, ToyShop join zone, intermission, active round, and post-round wait)
task.spawn(function()
	while isAlive() do
		if isGingerbreadTpActive() then
			if not isOnMainMap() then
				loggedSkateSessionStart = false
				triggerMainMapEnter(false)
				task.wait(0.5)
				continue
			end
			ensureIceSkatingClientEnabled()
			local circles = getSkatingTargets()
			if #circles == 0 then
				checkForGingerbreadRigRerender(false)
				circles = getSkatingTargets()
			end
			if #circles > 0 then
				if not loggedSkateSessionStart then
					loggedSkateSessionStart = true
					local remNow = getCycleRemainingSeconds()
					print(string.format(
						"[IceHub:SkateTP] Began MainMap GingerbreadRig Skate TP (%d targets | Timer: %s)",
						#circles,
						remNow and formatMMSS(remNow) or "N/A"
					))
				end
				local teleportedAny = false
				for _, circle in ipairs(circles) do
					if not isAlive() or not isGingerbreadTpActive() then
						break
					end
					if tpIntoCircleTarget(circle) then
						teleportedAny = true
					end
					task.wait(SKATE_STEP_DELAY)
				end
				if not teleportedAny and isGingerbreadTpActive() then
					checkForGingerbreadRigRerender(false)
				end
			else
				pcall(function()
					LocalPlayer:RequestStreamAroundAsync(MAINMAP_SPAWN_CFRAME.Position, 2)
				end)
				task.wait(SKATE_IDLE_WAIT)
			end
		else
			loggedSkateSessionStart = false
			task.wait(0.25)
		end
	end
end)

-- Cycle Timer, Pile Redeem Countdown, Minigame Watch, Advent Door Claim & IS Skating Flag Monitor
heartbeatConn = RunService.Heartbeat:Connect(function()
	if not isAlive() then
		running = false
		AppState.scriptRunning = false
		cancelPendingFalseWait()
		if rigAddedConn then
			rigAddedConn:Disconnect()
			rigAddedConn = nil
		end
		if rigRemovingConn then
			rigRemovingConn:Disconnect()
			rigRemovingConn = nil
		end
		if appEnabledConn then
			appEnabledConn:Disconnect()
			appEnabledConn = nil
		end
		if childAddedConn then
			childAddedConn:Disconnect()
			childAddedConn = nil
		end
		if heartbeatConn then
			heartbeatConn:Disconnect()
			heartbeatConn = nil
		end
		return
	end

	local titleActive, titleText = getMinigameTitleState()
	local locName = getCurrentLocationName()
	local now = getNow()
	local targetTs, identifier = getPropHuntCycleData()
	local remaining = targetTs and math.max(0, math.floor(targetTs - now)) or nil

	local inLobbyOrIntermission = isInPropHuntLobbyOrIntermission()
	local inGameNow = select(1, isActuallyInGame())

	if targetTs then
		if lastTargetTs == nil then
			cycleNumber = 1
		elseif targetTs ~= lastTargetTs then
			cycleNumber += 1
			notifiedResumeForTs = nil
		end
		lastTargetTs = targetTs

		if remaining ~= nil
			and remaining <= RESUME_SKATE_AT_OR_BELOW_SECONDS
			and remaining > TRIGGER_AT_OR_BELOW_SECONDS
			and not hasActivePropHuntRound()
			and not isJoiningMinigame
		then
			local stuckInToyShop = isInToyShop()
			local needsRecovery = waitingForMinigameStart
				or waitingAfterFalse
				or inLobbyOrIntermission
				or stuckInToyShop
				or (skatingEnabled and not isOnMainMap())

			if notifiedResumeForTs ~= targetTs then
				notifiedResumeForTs = targetTs
				print(string.format(
					"[IceHub:Cycle] Cycle #%d reached %s (<= 06:09 / 369s) — Beginning MainMap Skate TP!",
					cycleNumber,
					formatMMSS(remaining)
				))
				if skatingEnabled then
					Notifications.new(
						string.format("Cycle #%d (%s) — Beginning Ice Skating!", cycleNumber, formatMMSS(remaining)),
						4.0,
						Color3.fromRGB(38, 200, 145)
					)
				end
			end

			if needsRecovery then
				resumeSkatingForNewCycle(stuckInToyShop)
				inLobbyOrIntermission = isInPropHuntLobbyOrIntermission()
				inGameNow = select(1, isActuallyInGame())
			end
		end
	end

	if waitingForMinigameStart then
		if inGameNow then
			waitingForMinigameStart = false
			queuedForTargetTs = nil
		elseif not inLobbyOrIntermission then
			if (queuedForTargetTs and now > (queuedForTargetTs + POST_CYCLE_LOAD_BUFFER)) or not targetTs then
				waitingForMinigameStart = false
				queuedForTargetTs = nil
			end
		end
	end

	if minigameAllInOneEnabled then
		if inGameNow then
			wasInGame = true
			waitingForMinigameStart = false
			queuedForTargetTs = nil
			nextPileClaimClock = nil
		else
			if wasInGame then
				wasInGame = false
				waitingForMinigameStart = false
				queuedForTargetTs = nil
				if skatingEnabled and not waitingAfterFalse then
					scheduleReturnToMainMapAfterMinigame()
				end
			end

			if skatingEnabled
				and not isJoiningMinigame
				and not waitingAfterFalse
				and not waitingForMinigameStart
				and not inLobbyOrIntermission
				and not nextPileClaimClock
			then
				nextPileClaimClock = os.clock() + PILE_CLAIM_INTERVAL
			end
		end

		if (waitingForMinigameStart or inLobbyOrIntermission) and not inGameNow and not isJoiningMinigame then
			local joinZone = getJoinZoneTarget()
			local _, _, hrp = getCharacterParts(LocalPlayer.Character)
			if joinZone and hrp then
				local targetCFrame = getCircleCFrameAndPart(joinZone)
				if targetCFrame and (hrp.Position - targetCFrame.Position).Magnitude > 6 then
					hrp.AssemblyLinearVelocity = Vector3.zero
					hrp.CFrame = targetCFrame + TP_OFFSET
				end
			end
		end
	else
		wasInGame = false
		waitingForMinigameStart = false
		queuedForTargetTs = nil
		if skatingEnabled and not waitingAfterFalse and not nextPileClaimClock then
			nextPileClaimClock = os.clock() + PILE_CLAIM_INTERVAL
		end
	end

	local displayedLoc = locName or "None"
	local activeTitleStr = titleActive and (titleText ~= "" and titleText or "Active") or "(none)"
	if waitingAfterFalse then
		watchStatusLabel.Text = string.format("Location: %s | Wait %.1fs", displayedLoc, falseWaitRemaining)
		watchStatusLabel.TextColor3 = Color3.fromRGB(245, 215, 120)
	elseif waitingForMinigameStart or inLobbyOrIntermission then
		watchStatusLabel.Text = string.format("Location: %s | In Join Zone / Intermission", displayedLoc)
		watchStatusLabel.TextColor3 = Color3.fromRGB(245, 215, 120)
	else
		watchStatusLabel.Text = string.format("Location: %s | Title: %s", displayedLoc, activeTitleStr)
		watchStatusLabel.TextColor3 = inGameNow and Color3.fromRGB(255, 175, 110) or Color3.fromRGB(165, 225, 185)
	end

	updateAdventStatus()
	adventStatusLabel.Text = adventStatusText

	nowTimeLabel.Text = "Now: " .. epochToReadable(now, true)

	local isSkating, iceCycleId = getIceSkatingInfo()
	local targetCount = trackedRigCount
	if isSkating then
		iceFlagLabel.Text = string.format("IS Skating Flag: TRUE | GingerbreadRigs: %d", targetCount)
		iceFlagLabel.TextColor3 = Color3.fromRGB(110, 235, 255)
	else
		iceFlagLabel.Text = string.format("IS Skating Flag: FALSE | GingerbreadRigs: %d", targetCount)
		iceFlagLabel.TextColor3 = Color3.fromRGB(160, 170, 185)
	end

	local pileGbText = getPileCurrencyAmountText()
	if isGingerbreadTpActive() and nextPileClaimClock then
		local pileRemaining = math.max(0, nextPileClaimClock - os.clock())
		pileCountdownLabel.Text = string.format("Pile Redeem: #%d | Next in %.1fs | Pile GB: %s", pileClaimCount, pileRemaining, pileGbText)
		pileCountdownLabel.TextColor3 = Color3.fromRGB(140, 240, 195)
	else
		pileCountdownLabel.Text = string.format("Pile Redeem: #%d | Paused | Pile GB: %s", pileClaimCount, pileGbText)
		pileCountdownLabel.TextColor3 = Color3.fromRGB(160, 170, 185)
	end

	cycleIdLabel.Text = string.format("PropHunt ID: %s | Ice ID: %s", tostring(identifier or "N/A"), tostring(iceCycleId or "N/A"))

	if targetTs then
		targetTimeLabel.Text = "Cycle Target: " .. epochToReadable(targetTs, true)

		if minigameAllInOneEnabled and remaining <= TRIGGER_AT_OR_BELOW_SECONDS then
			timerLabel.Text = string.format("Cycle #%d: %s (JOIN MINIGAME)", cycleNumber, formatMMSS(remaining))
			timerLabel.TextColor3 = Color3.fromRGB(100, 255, 130)
			if not isJoiningMinigame and not inGameNow and not isInToyShop() then
				task.spawn(GotoPropHuntOnceTimerSays, {
					source = "timer_50s",
					remaining = remaining,
					targetTimestamp = targetTs,
					readableTime = epochToReadable(targetTs, true),
					identifier = identifier,
					cycleNumber = cycleNumber,
					iceSkating = isSkating,
					iceCycleId = iceCycleId,
					manual = false
				})
			end
		else
			local suffix = minigameAllInOneEnabled and "" or " (Minigame OFF)"
			timerLabel.Text = string.format("Cycle #%d: Next in %s%s", cycleNumber, formatMMSS(remaining), suffix)
			timerLabel.TextColor3 = Color3.fromRGB(210, 255, 215)
		end
	else
		targetTimeLabel.Text = "Cycle Target: Waiting for prophunt_2026_cycle_timestamp..."
		timerLabel.Text = "Prop Hunt Cycle: Waiting..."
		timerLabel.TextColor3 = Color3.fromRGB(220, 210, 140)
	end
end)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then return end
	if input.KeyCode == Enum.KeyCode.RightShift and isAlive() and mainFrame and openUiButton then
		setMinimized(mainFrame.Visible)
	end
end)
