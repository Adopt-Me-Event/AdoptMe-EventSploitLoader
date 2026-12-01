--[[
	Fluent Toggle block included as requested.
	Never remove Sick/Play/Pet Me logic.
	Always include the Fluent Toggle block in every script.
]]

local envRoot = (type(getgenv) == "function" and getgenv()) or _G
envRoot._IceHubAilmentsActive = true

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local CoreGui = game:GetService("CoreGui")
local UserInputService = game:GetService("UserInputService")
local VirtualInputManager = game:GetService("VirtualInputManager")

local LocalPlayer = Players.LocalPlayer or Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
if not LocalPlayer.Character then
	pcall(function()
		LocalPlayer.CharacterAdded:Wait()
	end)
end

--------------------------------------------------------------------------------
-- UNIVERSAL EXECUTOR COMPATIBILITY HELPERS (PC + MOBILE)
--------------------------------------------------------------------------------
local function safeGetFullName(inst)
	if typeof(inst) ~= "Instance" then
		return "nil"
	end
	local ok, name = pcall(function()
		return inst:GetFullName()
	end)
	return ok and tostring(name) or "restricted_instance"
end

local function safeCall(fn, ...)
	if type(fn) ~= "function" then
		return false, nil
	end
	local args = { ... }
	return pcall(function()
		return fn(unpack(args))
	end)
end

local function getGuiParent()
	local env = (type(getgenv) == "function" and getgenv()) or _G

	if type(gethui) == "function" then
		local ok, hui = pcall(gethui)
		if ok and typeof(hui) == "Instance" then
			return hui
		end
	end

	if env and type(env.gethui) == "function" then
		local ok, hui = pcall(env.gethui)
		if ok and typeof(hui) == "Instance" then
			return hui
		end
	end

	local okCore = pcall(function()
		local _ = CoreGui:GetChildren()
	end)
	if okCore then
		return CoreGui
	end

	return LocalPlayer:WaitForChild("PlayerGui")
end

local function safeSendKey(keyCode, isDown)
	if type(keyCode) ~= "EnumItem" then return end
	if VirtualInputManager and type(VirtualInputManager.SendKeyEvent) == "function" then
		local ok = pcall(function()
			VirtualInputManager:SendKeyEvent(isDown == true, keyCode, false, game)
		end)
		if ok then return end
	end
	local env = (type(getgenv) == "function" and getgenv()) or _G
	if env and type(env.keypress) == "function" and type(env.keyrelease) == "function" then
		pcall(function()
			if isDown then
				env.keypress(keyCode)
			else
				env.keyrelease(keyCode)
			end
		end)
	end
end

local function safeFireRemote(routerObj, remoteName, ...)
	if not routerObj or type(routerObj.get) ~= "function" then return false end
	local args = { ... }
	local ok = pcall(function()
		local remote = routerObj.get(remoteName)
		if remote and type(remote.FireServer) == "function" then
			remote:FireServer(unpack(args))
		end
	end)
	return ok
end

local function safeInvokeRemote(routerObj, remoteName, ...)
	if not routerObj or type(routerObj.get) ~= "function" then return false, nil end
	local args = { ... }
	local ok, res = pcall(function()
		local remote = routerObj.get(remoteName)
		if remote and type(remote.InvokeServer) == "function" then
			return remote:InvokeServer(unpack(args))
		end
		return nil
	end)
	return ok, res
end

local guiParent = getGuiParent()

local function cleanupOldGui(name)
	for _, container in ipairs({ guiParent, CoreGui, LocalPlayer:FindFirstChild("PlayerGui") }) do
		pcall(function()
			if typeof(container) == "Instance" then
				local old = container:FindFirstChild(name)
				if old then
					old:Destroy()
				end
			end
		end)
	end
end

cleanupOldGui("IceHubAdoptMeUI")
cleanupOldGui("IceHubAreaCountdownUI")
cleanupOldGui("AdoptMeAilmentsUI")

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "IceHubAdoptMeUI"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local attachedGui = pcall(function()
	screenGui.Parent = guiParent
end)
if not attachedGui or not screenGui.Parent then
	pcall(function()
		screenGui.Parent = LocalPlayer:WaitForChild("PlayerGui")
	end)
end

-- Compact dark palette
local C_FRAME_BG = Color3.fromRGB(15, 16, 18)
local C_HEADER_BG = Color3.fromRGB(18, 19, 22)
local C_SIDEBAR_BG = Color3.fromRGB(13, 14, 16)
local C_CONTENT_BG = Color3.fromRGB(19, 20, 23)
local C_CARD_BG = Color3.fromRGB(23, 24, 28)
local C_CARD_HOVER = Color3.fromRGB(29, 31, 36)
local C_BORDER = Color3.fromRGB(45, 48, 55)
local C_BORDER_BRIGHT = Color3.fromRGB(70, 74, 84)
local C_CYAN = Color3.fromRGB(24, 178, 214)
local C_WHITE = Color3.fromRGB(236, 239, 244)
local C_MUTED = Color3.fromRGB(122, 128, 138)
local C_ACTIVE_FILL = Color3.fromRGB(92, 97, 107)

-- --- REQUIRED MODULES (VIA ReplicatedStorage.Fsys.load) ---
print("[Init] Starting Ailments Automation Script...")

local moduleSyncStartClock = os.clock()

local fsysInstance = ReplicatedStorage:FindFirstChild("Fsys") or ReplicatedStorage:WaitForChild("Fsys", 10)
local success, Fsys = pcall(function()
	return fsysInstance and require(fsysInstance) or nil
end)

if not success or not Fsys or type(Fsys.load) ~= "function" then
	warn("Failed to load Fsys.")
	envRoot._IceHubAilmentsActive = false
	return
end

local loadedModuleNames = {}
local RouterClient = nil
local AilmentsManager = nil
local ClientDataModule = nil
local ailmentsDB = nil
local NavigationAction = nil
local PetEntityManager = nil
local UIManager = nil
local TransitionsApp = nil
local InteriorsM = nil
local ClientStoreModule = nil
local LuresNet = nil
local DailiesNetService = nil
local StateManagerClient = nil

local function safeLoadModule(modName)
	if type(modName) ~= "string" or modName == "" then
		return nil
	end
	local ok, loadedMod = pcall(function()
		return Fsys.load(modName)
	end)
	if ok and loadedMod ~= nil then
		table.insert(loadedModuleNames, modName)
		if modName == "RouterClient" then
			RouterClient = loadedMod
		elseif modName == "new:AilmentsClient" then
			AilmentsManager = loadedMod
		elseif modName == "ClientData" then
			ClientDataModule = loadedMod
		elseif modName == "new:AilmentsDB" then
			ailmentsDB = loadedMod
		elseif modName == "new:NavigationAction" then
			NavigationAction = loadedMod
		elseif modName == "PetEntityManager" then
			PetEntityManager = loadedMod
		elseif modName == "UIManager" then
			UIManager = loadedMod
		elseif modName == "TransitionsApp" then
			TransitionsApp = loadedMod
		elseif modName == "InteriorsM" then
			InteriorsM = loadedMod
		elseif modName == "ClientStore" then
			ClientStoreModule = loadedMod
		elseif modName == "new:LuresNet" then
			LuresNet = loadedMod
		elseif modName == "DailiesNetService" then
			DailiesNetService = loadedMod
		elseif modName == "StateManagerClient" then
			StateManagerClient = loadedMod
		end
		return loadedMod
	end
	return nil
end

safeLoadModule("RouterClient")
local Router = RouterClient
safeLoadModule("new:AilmentsClient")
safeLoadModule("ClientData")
safeLoadModule("new:AilmentsDB")
safeLoadModule("new:NavigationAction")
safeLoadModule("PetEntityManager")
safeLoadModule("UIManager")
safeLoadModule("TransitionsApp")
safeLoadModule("InteriorsM")
safeLoadModule("ClientStore")
safeLoadModule("new:LuresNet")
safeLoadModule("DailiesNetService")
safeLoadModule("StateManagerClient")

if not DailiesNetService then
	pcall(function()
		local newFolder = ReplicatedStorage:FindFirstChild("new")
		local modulesFolder = newFolder and newFolder:FindFirstChild("modules")
		local dailiesFolder = modulesFolder and modulesFolder:FindFirstChild("Dailies")
		local netMod = dailiesFolder and dailiesFolder:FindFirstChild("DailiesNetService")
		if netMod and netMod:IsA("ModuleScript") then
			DailiesNetService = require(netMod)
			table.insert(loadedModuleNames, "DailiesNetService")
		end
	end)
end

local moduleSyncElapsedSec = os.clock() - moduleSyncStartClock

if not RouterClient then
	warn("Failed to load critical module (RouterClient).")
	envRoot._IceHubAilmentsActive = false
	return
end

local ClientData = ClientDataModule
local DynamicLocationDB = nil
pcall(function()
	local clientDb = ReplicatedStorage:FindFirstChild("ClientDB")
	local dynLoc = clientDb and clientDb:FindFirstChild("DynamicLocationDB")
	if dynLoc and dynLoc:IsA("ModuleScript") then
		DynamicLocationDB = require(dynLoc)
	end
end)
print(string.format("[Init] Loaded %d modules via Fsys.load in %.3fs!", #loadedModuleNames, moduleSyncElapsedSec))

-- --- SAFE GC LOCATION CLOSURE LOOKUP (NO Plugin-CAPABILITY Instance TOUCHES) ---
local cachedLocationFn = nil
local fsysFullNameCached = safeGetFullName(fsysInstance)

local function isSafeUserClosure(fn)
	if type(fn) ~= "function" then
		return false
	end
	if type(islclosure) == "function" then
		local okL, isL = pcall(islclosure, fn)
		if not okL or not isL then
			return false
		end
	end
	if type(debug) == "table" and type(debug.info) == "function" then
		local okSrc, src = pcall(debug.info, fn, "s")
		if not okSrc or type(src) ~= "string" then
			return false
		end
		if src == "" or src == "[C]" or src:find("Fsys", 1, true) or src:find("CoreGui", 1, true) or src:find("CorePackages", 1, true) or src == fsysFullNameCached then
			return false
		end
	end
	return true
end

local function get_location_fn_via_gc()
	if type(cachedLocationFn) == "function" then
		return cachedLocationFn
	end
	if type(getgc) ~= "function" or type(islclosure) ~= "function" or type(getconstants) ~= "function" then
		return nil
	end

	local okScan, foundFn = pcall(function()
		local gcItems = getgc()
		for i = 1, #gcItems do
			local obj = gcItems[i]
			if type(obj) == "function" and isSafeUserClosure(obj) then
				local ok, consts = pcall(getconstants, obj)
				if ok and type(consts) == "table" then
					local hasRemote = false
					local hasSetLoc = false
					for _, c in pairs(consts) do
						if c == "LocationAPI/SetLocation" then
							hasSetLoc = true
						elseif c == "get" then
							hasRemote = true
						end
					end
					if hasSetLoc and hasRemote then
						return obj
					end
				end
			end
		end
		return nil
	end)

	if okScan and type(foundFn) == "function" then
		cachedLocationFn = foundFn
		return foundFn
	end

	return nil
end

local function callSetLocationAsync(destination_id, door_id, settings)
	local set_location_async = get_location_fn_via_gc()
	if type(set_location_async) ~= "function" then
		warn("Location function not found!")
		return false, nil
	end
	local ok, res = pcall(function()
		return set_location_async(destination_id, door_id, settings)
	end)
	if not ok then
		cachedLocationFn = nil
		warn("[Location] set_location_async call failed:", tostring(res))
	end
	return ok, res
end

-- --- NEUTRALIZE TRANSITION & LOADING SCREENS ---
local function neutralize(tbl)
	if not tbl or typeof(tbl) ~= "table" then return end
	local methodsToDisable = {
		"show", "transition", "transition_with_key",
		"sudden_fill", "manual_fill", "set_blur"
	}
	for _, methodName in ipairs(methodsToDisable) do
		if type(tbl[methodName]) == "function" then
			tbl[methodName] = function() return end
		end
	end
	if type(tbl.lock_transitions) == "function" then
		tbl.lock_transitions = function() return end
	end
	if type(tbl.can_set_app_visibility) == "function" then
		tbl.can_set_app_visibility = function() return true end
	end
end

pcall(function()
	if TransitionsApp then
		neutralize(TransitionsApp)
	end
	if UIManager and UIManager.apps then
		if UIManager.apps.TransitionsApp then
			neutralize(UIManager.apps.TransitionsApp)
		end
		if UIManager.apps.LoadingApp then
			neutralize(UIManager.apps.LoadingApp)
		end
	end
end)

-- --- CONTROL STATE ---
local scriptRunning = true
local petFarmEnabled = false
local babyFarmEnabled = false
local autoAdventEnabled = false
local SelectedPetUniqueId = nil
local activeProtectedFoodUid = nil

local areaCountdownChoices = { 0, 5, 10, 15, 20, 30 }
local areaCountdownIndex = 3 -- defaults to 10s
local areaLocationCountdownSec = areaCountdownChoices[areaCountdownIndex]

local activePlatforms = {}
local isProcessingTask = false
local taskStartedClock = 0
local currentActiveTaskKey = nil
local currentActiveAilment = nil
local completedActiveTask = false
local TASK_DEBOUNCE_DELAY = 0.25

local MYSTERY_PREFERRED_SLOT = 1 -- 1, 2, or 3 (nil for random)
local MYSTERY_DEBOUNCE_SECONDS = 3
local mysteryDebounce = {}

local PLATFORM_SIZE = Vector3.new(240, 8, 240)
local HOUSE_PLATFORM_NAME = "HouseEmojiPlatform"
local FAR_PLATFORM_BASE_POS = Vector3.new(-6200, 4800, -9200)
local FAR_OFFSET_XZ = 900
local FAR_OFFSET_Y_MIN = -150
local FAR_OFFSET_Y_MAX = 350
local rng = Random.new()

-- --- IGNORED AILMENTS (swim = true so beach_party keeps its platform; mystery enabled) ---
local IgnoredAilments = {
	rain_puddle = true,
	cloud = true,
	sunburn = true,
	snow = true,
	leaf_pile = true,
	swim = true
}

-- --- USER FURNITURE MAPPING FOR HOUSING AILMENTS (PETS) ---
local UserFurniture = {
	dirty = {"CheapPetBathtub", "Shower", "ModernShower", "PowerWash", "CampingShower"},
	sleepy = {"BasicCrib", "Crib", "PetBed", "SleepingBag", "ThreeFurn2025ComfyPetBed"},
	hungry = {"PetFoodBowl", "FoodBowl", "ModernPetBowls", block = "UseBlock"},
	thirsty = {"PetWaterBowl", "WaterBowl", "ModernPetBowls", block = "UseBlock2", "AilmentsRefresh2024CheapWaterBowl"},
	toilet = {"Toilet", "PetToilet", "ModernToilet", block = "Seat1"}
}

-- --- BABY FURNITURE ONLY (LOCALPLAYER BABY ONLY) ---
local BabyFurnitureONLY = {
	dirty = {"CheapPetBathtub", "Shower", "ModernShower", "PowerWash", "CampingShower"},
	sleepy = {"BasicCrib", "Crib", "PetBed", "SleepingBag", "ThreeFurn2025ComfyPetBed"},
	bored = {"Piano", "GrandPiano"},
	toilet = {"Toilet", "PetToilet", "ModernToilet", block = "Seat1"}
}

-- --- 2026 ADVENT CALENDAR BACKGROUND CLAIMER ---
local adventLastCheck = 0
local adventCheckInterval = 0.25
local adventLastAttemptedDoor = -1
local adventWatcherConnection = nil
local adventDayParagraphLabel = nil

local function isAdventDoorClaimed(manager, doorId)
	local claimed = manager and manager.rewards_claimed
	if type(claimed) ~= "table" then
		return false
	end
	return table.find(claimed, doorId) ~= nil or claimed[doorId] ~= nil
end

local function formatAdventDaySummary()
	if not ClientData or type(ClientData.get) ~= "function" then
		return "Current Advent Day: Loading..."
	end
	local ok, cycle, manager = pcall(function()
		return ClientData.get("advent_calendar_cycle"), ClientData.get("winter_2026_advent_manager")
	end)
	if not ok or type(cycle) ~= "table" then
		return "Current Advent Day: Not active yet"
	end
	local activeDoor = tonumber(cycle.identifier) or 0
	if activeDoor < 1 or activeDoor > 25 then
		return string.format("Current Advent Day: None (ID: %s)", tostring(cycle.identifier))
	end
	local claimed = isAdventDoorClaimed(manager, activeDoor)
	return string.format("Current Advent Day: Day %d / 25 (%s)", activeDoor, claimed and "Claimed" or "Ready to Claim")
end

local function refreshAdventDayParagraph()
	pcall(function()
		if adventDayParagraphLabel and adventDayParagraphLabel.Parent then
			adventDayParagraphLabel.Text = formatAdventDaySummary()
		end
	end)
end

local function startAdventEnforcer()
	if adventWatcherConnection then return end
	print("--- [2026 ADVENT BACKGROUND CLAIM ACTIVE] ---")
	adventLastAttemptedDoor = -1
	adventWatcherConnection = RunService.Heartbeat:Connect(function()
		if not scriptRunning or not autoAdventEnabled then return end
		local nowClock = os.clock()
		if nowClock - adventLastCheck < adventCheckInterval then
			return
		end
		adventLastCheck = nowClock

		pcall(function()
			refreshAdventDayParagraph()

			local cycle = ClientData.get("advent_calendar_cycle")
			local manager = ClientData.get("winter_2026_advent_manager")
			if type(cycle) ~= "table" then
				return
			end

			local activeDoor = tonumber(cycle.identifier) or 0
			if activeDoor < 1 or activeDoor > 25 then
				return
			end

			if not isAdventDoorClaimed(manager, activeDoor) and adventLastAttemptedDoor ~= activeDoor then
				adventLastAttemptedDoor = activeDoor
				print("[Advent Background] Claiming active door: " .. activeDoor)

				local ok, result = safeInvokeRemote(RouterClient, "WinterEventAPI/AdventCalendarTryTakeReward", activeDoor)

				if ok then
					print("[+] CLAIM INVOKED FOR DOOR " .. activeDoor .. " | Response: " .. tostring(result))
					refreshAdventDayParagraph()
				else
					warn("[-] CLAIM FAILED: " .. tostring(result))
					adventLastAttemptedDoor = -1
				end
			end
		end)
	end)
end

local function stopAdventEnforcer()
	if adventWatcherConnection then
		pcall(function() adventWatcherConnection:Disconnect() end)
		adventWatcherConnection = nil
	end
	adventLastAttemptedDoor = -1
end

-- --- NOTIFICATION COUNTDOWN UI (AFTER TELEPORT TO BEACH PARTY / CAMPING / BORED) ---
local notifGui = Instance.new("ScreenGui")
notifGui.Name = "IceHubAreaCountdownUI"
notifGui.ResetOnSpawn = false
notifGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
pcall(function() notifGui.Parent = guiParent end)
if not notifGui.Parent then
	pcall(function() notifGui.Parent = LocalPlayer:WaitForChild("PlayerGui") end)
end

local notifCard = Instance.new("Frame")
notifCard.Name = "CountdownCard"
notifCard.Size = UDim2.new(0, 260, 0, 46)
notifCard.Position = UDim2.new(0.5, -130, 0, 18)
notifCard.BackgroundColor3 = C_FRAME_BG
notifCard.BorderSizePixel = 0
notifCard.Visible = false
notifCard.Parent = notifGui

local notifCorner = Instance.new("UICorner")
notifCorner.CornerRadius = UDim.new(0, 5)
notifCorner.Parent = notifCard

local notifStroke = Instance.new("UIStroke")
notifStroke.Color = C_CYAN
notifStroke.Thickness = 1
notifStroke.Parent = notifCard

local notifTitle = Instance.new("TextLabel")
notifTitle.Size = UDim2.new(1, -16, 0, 18)
notifTitle.Position = UDim2.new(0, 8, 0, 4)
notifTitle.BackgroundTransparency = 1
notifTitle.Text = "Teleported"
notifTitle.TextColor3 = C_CYAN
notifTitle.TextSize = 12
notifTitle.Font = Enum.Font.GothamMedium
notifTitle.TextXAlignment = Enum.TextXAlignment.Left
notifTitle.Parent = notifCard

local notifSub = Instance.new("TextLabel")
notifSub.Size = UDim2.new(1, -16, 0, 18)
notifSub.Position = UDim2.new(0, 8, 0, 22)
notifSub.BackgroundTransparency = 1
notifSub.Text = "set_location_async in 0s"
notifSub.TextColor3 = C_WHITE
notifSub.TextSize = 11
notifSub.Font = Enum.Font.Gotham
notifSub.TextXAlignment = Enum.TextXAlignment.Left
notifSub.Parent = notifCard

local function formatAreaLabel(aid)
	local lower = string.lower(tostring(aid or ""))
	if lower == "beach_party" then return "Beach Party" end
	if lower == "camping" then return "Camping" end
	if lower == "bored" or lower == "park" then return "Bored" end
	return tostring(aid)
end

local function showTeleportCountdownAndSetLocation(aid, isPet)
	local areaTitle = formatAreaLabel(aid)
	local remaining = math.max(0, tonumber(areaLocationCountdownSec) or 0)
	notifTitle.Text = "Teleported to " .. areaTitle
	notifCard.Visible = true

	while scriptRunning and remaining > 0 do
		if isPet and not petFarmEnabled then
			notifCard.Visible = false
			return false
		end
		if (not isPet) and (not babyFarmEnabled and not petFarmEnabled) then
			notifCard.Visible = false
			return false
		end
		notifSub.Text = string.format("set_location_async in %ds...", math.ceil(remaining))
		task.wait(0.25)
		remaining -= 0.25
	end

	notifSub.Text = "Calling set_location_async..."
	callSetLocationAsync("MainMap", "MainDoor", {})
	task.delay(1.2, function()
		if notifCard and notifCard.Parent then
			notifCard.Visible = false
		end
	end)
	return true
end

local function exitBabyFurniture()
	pcall(function()
		local char = LocalPlayer.Character
		if StateManagerClient and type(StateManagerClient.exit_seat_states) == "function" then
			pcall(StateManagerClient.exit_seat_states, { yield = true })
			pcall(StateManagerClient.exit_seat_states, { yield = false })
		end
		if Router then
			safeInvokeRemote(Router, "AdoptAPI/ExitSeatStatesYield")
			safeFireRemote(Router, "AdoptAPI/ExitSeatStates")
		end
		if char then
			local stateConn = char:FindFirstChild("StateConnection")
			if stateConn then
				stateConn:Destroy()
			end
			local hum = char:FindFirstChildOfClass("Humanoid")
			local hrp = char:FindFirstChild("HumanoidRootPart")
			if hum then
				hum.PlatformStand = false
				hum.Sit = false
				hum:ChangeState(Enum.HumanoidStateType.Jumping)
			end
			if hrp then
				hrp.Anchored = false
				hrp.Velocity = Vector3.new(0, 0, 0)
			end
		end
	end)
end

local function setBabyTeamSelection(enabled)
	pcall(function()
		if not Router then return end
		if enabled then
			safeInvokeRemote(Router, "TeamAPI/ChooseTeam", "Babies", {
				["dont_respawn"] = true,
				["source_for_logging"] = "avatar_editor"
			})
		else
			safeInvokeRemote(Router, "TeamAPI/ChooseTeam", "Parents", {
				["dont_respawn"] = true,
				["source_for_logging"] = "avatar_editor"
			})
		end
	end)
end

local function ensureToolEquippedInCharacter(targetUid)
	local uidStr = tostring(targetUid)
	local char = LocalPlayer.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not (char and hum) then return false end

	for _, child in ipairs(char:GetChildren()) do
		if child:IsA("Tool") then
			local u = child:FindFirstChild("unique")
			if u and u:IsA("StringValue") and u.Value == uidStr then
				return true
			end
		end
	end

	local backpack = LocalPlayer:FindFirstChild("Backpack")
	if backpack then
		for _, child in ipairs(backpack:GetChildren()) do
			if child:IsA("Tool") then
				local u = child:FindFirstChild("unique")
				if u and u:IsA("StringValue") and u.Value == uidStr then
					pcall(function()
						hum:EquipTool(child)
					end)
					return true
				end
			end
		end
	end

	return false
end

local function invokeServerUseTool(targetUid)
	ensureToolEquippedInCharacter(targetUid)
	safeInvokeRemote(RouterClient, "ToolAPI/ServerUseTool", targetUid, "START")
	task.wait(0.1)
	safeInvokeRemote(RouterClient, "ToolAPI/ServerUseTool", targetUid, "END")
end

-- --- AUTOMATIC BACKGROUND ANTI-AFK ---
local antiAfkCon = nil
local accumAFK = 0
pcall(function()
	local env = (type(getgenv) == "function" and getgenv()) or _G
	local getConns = (type(getconnections) == "function" and getconnections) or (env and env.getconnections)
	if type(getConns) == "function" then
		for _, c in getConns(LocalPlayer.Idled) do
			pcall(function() c:Disable() end)
			pcall(function() c:Disconnect() end)
		end
	end

	antiAfkCon = LocalPlayer.Idled:Connect(function()
		if not scriptRunning then return end
		pcall(function()
			local vim = Instance.new("VirtualInputManager")
			vim:SendMouseButtonEvent(0, 0, 0, true, game, 0)
			vim:SendMouseButtonEvent(0, 0, 0, false, game, 0)
			vim:Destroy()
		end)
	end)
	print("[Anti-AFK] Background Anti-AFK enabled automatically.")
end)

-- --- BACKGROUND EQUIP MANAGER (UNEQUIPS UNNECESSARY TOOLS) ---
local EquipManager = {}
do
	local LOOP_INTERVAL = 2.5
	local ERROR_BACKOFF = 5
	local UNEQUIP_DEBOUNCE_SECONDS = 2
	local MAX_UNEQUIPS_PER_TICK = 4

	local unequipDebounce = {}
	local loopRunning = false
	local tickBusy = false

	local EXCLUDED_LIST = {
		{
			category = "strollers",
			id = "stroller-default",
		},
		{
			category = "toys",
			id = "squeaky_bone_default",
		},
	}

	local excludedExact = {}
	local excludedIds = {}
	local excludedCategories = {}

	for _, rule in ipairs(EXCLUDED_LIST) do
		if typeof(rule) == "table" then
			if rule.category and rule.id then
				excludedExact[tostring(rule.category) .. "\0" .. tostring(rule.id)] = true
			elseif rule.id then
				excludedIds[tostring(rule.id)] = true
			elseif rule.category then
				excludedCategories[tostring(rule.category)] = true
			end
		end
	end

	local function isExcluded(item)
		if typeof(item) ~= "table" then
			return false
		end

		local nested = typeof(item.item_data) == "table" and item.item_data or nil
		local cat = item.category or (nested and nested.category)
		local id = item.id or item.kind or (nested and (nested.id or nested.kind))

		if cat and id and excludedExact[tostring(cat) .. "\0" .. tostring(id)] then
			return true
		end
		if id and excludedIds[tostring(id)] then
			return true
		end
		if cat and excludedCategories[tostring(cat)] then
			return true
		end

		return false
	end

	local function getItemUnique(key, item)
		if typeof(item) == "table" then
			return item.unique or item.pet_unique or item.tool_unique or tostring(key)
		end
		return tostring(key)
	end

	function EquipManager.getEquipManager()
		if not ClientData or type(ClientData.get) ~= "function" then
			return nil
		end
		local ok, em = pcall(ClientData.get, "equip_manager")
		return ok and em or nil
	end

	function EquipManager.getEquippedPets()
		local equipManager = EquipManager.getEquipManager()
		local pets = equipManager and equipManager.pets
		if typeof(pets) ~= "table" then
			return {}
		end
		return pets
	end

	function EquipManager.getEquippedPetByUnique(uniqueId)
		for _, petEntry in pairs(EquipManager.getEquippedPets()) do
			if typeof(petEntry) == "table" and petEntry.unique == uniqueId then
				return petEntry
			end
		end
		return nil
	end

	function EquipManager.isPetEquipped(uniqueId)
		return EquipManager.getEquippedPetByUnique(uniqueId) ~= nil
	end

	function EquipManager.equipPet(petEntry, equipArgs)
		if typeof(petEntry) ~= "table" or not petEntry.unique then
			return false
		end

		local args = equipArgs or {
			use_sound_delay = true,
			equip_as_last = false,
		}

		pcall(function()
			local remote = RouterClient and RouterClient.get and RouterClient.get("ToolAPI/Equip")
			if remote and remote.InvokeServer then
				remote:InvokeServer(petEntry.unique, args)
			end
		end)
		return true
	end

	function EquipManager.unequipByUnique(uniqueId)
		if not uniqueId or uniqueId == "" then
			return false
		end

		local key = tostring(uniqueId)
		if activeProtectedFoodUid and key == tostring(activeProtectedFoodUid) then
			return false
		end
		if unequipDebounce[key] then
			return false
		end

		unequipDebounce[key] = true
		local ok = pcall(function()
			local remote = RouterClient and RouterClient.get and RouterClient.get("ToolAPI/Unequip")
			if remote and remote.InvokeServer then
				remote:InvokeServer(uniqueId)
			end
		end)

		task.delay(UNEQUIP_DEBOUNCE_SECONDS, function()
			unequipDebounce[key] = nil
		end)

		return ok
	end

	function EquipManager.shouldUnequipItem(item)
		if typeof(item) ~= "table" then
			return false
		end
		if item.is_pet == true then
			return false
		end
		if isExcluded(item) then
			return false
		end
		return true
	end

	function EquipManager.cleanupEquippedTools()
		local equipManager = EquipManager.getEquipManager()
		if typeof(equipManager) ~= "table" then
			return
		end

		local unequippedThisTick = 0

		for sectionKey, sectionVal in pairs(equipManager) do
			if sectionKey ~= "pets" and typeof(sectionVal) == "table" then
				for itemKey, itemEntry in pairs(sectionVal) do
					if EquipManager.shouldUnequipItem(itemEntry) then
						local uniqueId = getItemUnique(itemKey, itemEntry)
						if EquipManager.unequipByUnique(uniqueId) then
							unequippedThisTick += 1
							if unequippedThisTick >= MAX_UNEQUIPS_PER_TICK then
								unequippedThisTick = 0
								task.wait()
							end
						end
					end
				end
			end
		end
	end

	function EquipManager.forEachEquippedPet(callback)
		if type(callback) ~= "function" then return end
		for key, petEntry in pairs(EquipManager.getEquippedPets()) do
			if typeof(petEntry) == "table" and petEntry.unique then
				safeCall(callback, petEntry, key)
			end
		end
	end

	local function runTick()
		if tickBusy then
			return true
		end
		tickBusy = true

		local ok = pcall(function()
			EquipManager.cleanupEquippedTools()
		end)

		tickBusy = false
		return ok
	end

	function EquipManager.startLoop(interval)
		if loopRunning then
			return
		end
		loopRunning = true

		local stepDelay = (typeof(interval) == "number" and interval > 0) and interval or LOOP_INTERVAL

		task.spawn(function()
			while scriptRunning and loopRunning do
				local healthy = runTick()
				task.wait(healthy and stepDelay or ERROR_BACKOFF)
			end
		end)
	end

	function EquipManager.stopLoop()
		loopRunning = false
	end

	EquipManager.startLoop(LOOP_INTERVAL)
end

-- --- PLAYTIME PAYOUTS LISTENER & INITIAL CHECK ---
pcall(function()
	if ClientData and Router then
		local function claimPayout(p11)
			if p11 and p11.last_amount and p11.last_amount > 0 then
				local payApi = Router.get("PayAPI/Collect")
				if payApi then
					payApi:FireServer()
					print("[Playtime Payouts] Collected payout of amount:", p11.last_amount)
				end
				pcall(function()
					if UIManager and UIManager.set_app_visibility then
						UIManager.set_app_visibility("PlaytimePayoutsApp", false)
					end
				end)
			end
		end

		local currentData = ClientData.get("playtime_payouts_manager")
		if currentData then
			claimPayout(currentData)
		end

		if type(ClientData.register_callback) == "function" then
			ClientData.register_callback("playtime_payouts_manager", function(_, p11)
				claimPayout(p11)
			end)
		end
	end
end)

-- --- AUTOMATED DAILIES CLAIM LOOP ---
task.spawn(function()
	while scriptRunning do
		pcall(function()
			if not ClientData or not DailiesNetService then return end
			local dailiesData = ClientData.get("dailies_manager")

			if type(dailiesData) == "table" and type(dailiesData.serialized_tabs) == "table" then
				for tabKey, tabData in pairs(dailiesData.serialized_tabs) do
					if not scriptRunning then break end
					local categoryId = tabKey

					if type(tabData) == "table" and tabData.tab_id then
						categoryId = tabData.tab_id
					elseif type(tabData) == "table" and tabData.id then
						categoryId = tabData.id
					end

					if type(categoryId) == "string" then
						if type(DailiesNetService.try_to_claim_tab_reward) == "function" then
							pcall(DailiesNetService.try_to_claim_tab_reward, categoryId)
						end
						task.wait(1.5)

						if type(DailiesNetService.try_to_claim_daily_rewards) == "function" then
							pcall(DailiesNetService.try_to_claim_daily_rewards, categoryId)
						end
						task.wait(1)
					end
				end
			end
		end)

		task.wait(10)
	end
end)

-- --- LURE MAINTENANCE CONFIG & LOGIC ---
local LURE_CONFIG = {
	AutoLureEnabled = false,
	DefaultBaitDuration = 7200,
	TargetBaitKind = "lightning_dimension_2026_cake_bait",
	MaintenanceTimeout = 8,
	PollInterval = 1.0,
}

local isManagingLure = false
local lureLockTimestamp = 0
local lureAccum = 0

local function updateLureStatus(statusText, timeText)
end

local function resolveLureNetKey(lureIdentifier)
	if not LuresNet or type(LuresNet.LURE_KINDS) ~= "table" then
		return "BasicLure"
	end
	if LuresNet.LURE_KINDS[lureIdentifier] then
		return lureIdentifier
	end
	for netKey, dbString in pairs(LuresNet.LURE_KINDS) do
		if dbString == lureIdentifier then
			return netKey
		end
	end
	return "BasicLure"
end

local function getInventoryCategory(category)
	if not ClientData then return {} end
	local okInv, inv = pcall(ClientData.get, "inventory")
	if okInv and type(inv) == "table" and type(inv[category]) == "table" then
		return inv[category]
	end
	local okEm, em = pcall(ClientData.get, "equip_manager")
	if okEm and type(em) == "table" and type(em[category]) == "table" then
		return em[category]
	end
	return {}
end

local function GetServerAilmentsData()
	local data = nil
	pcall(function()
		if ClientDataModule and type(ClientDataModule.get_server) == "function" then
			data = ClientDataModule.get_server(LocalPlayer, "ailments_manager")
		elseif ClientDataModule and type(ClientDataModule.get) == "function" then
			data = ClientDataModule.get("ailments_manager")
		end
	end)
	return data
end

local function GetBabyAilments()
	local serverData = GetServerAilmentsData()
	if serverData and type(serverData.baby_ailments) == "table" then
		return serverData.baby_ailments
	end
	if AilmentsManager and type(AilmentsManager.get_ailments_for_pet) == "function" then
		local ok, res = pcall(function()
			return AilmentsManager.get_ailments_for_pet({ is_pet = false, player = LocalPlayer })
		end)
		if ok and type(res) == "table" then
			return res
		end
	end
	return {}
end

local function findFoodUniqueId(targetKind)
	local targetLower = tostring(targetKind):lower()
	local okEm, em = pcall(function()
		return ClientData and ClientData.get("equip_manager")
	end)
	if okEm and type(em) == "table" and type(em.food) == "table" then
		for uId, item in pairs(em.food) do
			if type(item) == "table" then
				local itemId = tostring(item.id or item.kind or item.food_id or uId):lower()
				if itemId == targetLower then
					return tostring(item.unique or uId)
				end
			elseif tostring(item):lower() == targetLower then
				return tostring(uId)
			end
		end
	end

	local foodTable = getInventoryCategory("food")
	for uId, item in pairs(foodTable) do
		local itemId = type(item) == "table" and tostring(item.id or item.kind or "") or tostring(item)
		itemId = itemId:lower()
		if itemId == targetLower then
			return type(item) == "table" and tostring(item.unique or uId) or tostring(uId)
		end
	end
	return nil
end

local function findStrollerId(explicitId)
	local strollers = getInventoryCategory("strollers")

	if type(explicitId) == "string" and explicitId ~= "" then
		if strollers[explicitId] ~= nil then
			return explicitId
		end
		for key, item in pairs(strollers) do
			if tostring(key) == explicitId or (type(item) == "table" and (item.id == explicitId or item.unique == explicitId or item.kind == explicitId)) then
				return tostring(key)
			end
		end
	end

	for key, item in pairs(strollers) do
		if type(item) == "table" then
			if type(item.unique) == "string" and item.unique ~= "" then
				return item.unique
			end
			if type(item.id) == "string" and item.id ~= "" then
				return item.id
			end
		end
		if type(key) == "string" and key ~= "" then
			return key
		end
	end

	return type(explicitId) == "string" and explicitId ~= "" and explicitId or nil
end

local function findAutoTarget()
	local myChar = LocalPlayer.Character
	local petsFolder = Workspace:FindFirstChild("Pets")
	if petsFolder then
		for _, child in ipairs(petsFolder:GetChildren()) do
			if child ~= myChar and child:IsA("Model") and child:FindFirstChild("HumanoidRootPart") then
				return child
			end
		end
	end

	for _, child in ipairs(Workspace:GetChildren()) do
		if child ~= myChar and child:IsA("Model") and child:FindFirstChild("HumanoidRootPart") then
			return child
		end
	end

	return nil
end

local function getTouchToSit()
	local character = LocalPlayer.Character
	if not character then
		return nil
	end
	local tool = character:FindFirstChild("StrollerTool")
	local handle = tool and tool:FindFirstChild("ModelHandle")
	local sits = handle and handle:FindFirstChild("TouchToSits")
	return sits and sits:FindFirstChild("TouchToSit")
end

local function findConfiguredBait()
	local foodInventory = getInventoryCategory("food")
	local fallbackId, fallbackKind = nil, nil

	for uniqueId, itemData in pairs(foodInventory) do
		if type(itemData) == "table" then
			local kind = tostring(itemData.kind or itemData.id or "")
			if kind == LURE_CONFIG.TargetBaitKind then
				return tostring(uniqueId), kind
			end
			if not fallbackId and (kind:find("cake", 1, true) or kind:find("bait", 1, true)) then
				fallbackId = tostring(uniqueId)
				fallbackKind = kind
			end
		end
	end

	return fallbackId, fallbackKind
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
	if not ClientData or type(ClientData.get_data) ~= "function" then
		return nil
	end

	local ok, data = pcall(function()
		return ClientData.get_data()
	end)
	if not ok or type(data) ~= "table" then
		return nil
	end

	local playerProfile = LocalPlayer and data[LocalPlayer.Name]
	local directMap = extractLuresMap(playerProfile)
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

local function claimLure(rawLureKey, targetNetKey)
	if not LuresNet or type(LuresNet.ClaimLure) ~= "table" then
		return
	end

	local claimRemote = LuresNet.ClaimLure
	local keyToUse = rawLureKey or targetNetKey

	pcall(function()
		if type(claimRemote.invoke_server_async) == "function" then
			claimRemote:invoke_server_async(keyToUse)
		elseif type(claimRemote.InvokeServer) == "function" then
			claimRemote:InvokeServer(keyToUse)
		end
	end)
end

local function baitLure(rawLureKey, targetNetKey, baitUniqueId)
	if not LuresNet or type(LuresNet.BaitLure) ~= "table" or not baitUniqueId then
		return
	end

	local baitRemote = LuresNet.BaitLure

	pcall(function()
		if type(baitRemote.fire_server) == "function" then
			baitRemote:fire_server({
				lure_type = rawLureKey,
				bait_unique = baitUniqueId,
			})
		elseif type(baitRemote.FireServer) == "function" then
			baitRemote:FireServer({
				lure_type = targetNetKey,
				bait_unique = baitUniqueId,
			})
		end
	end)
end

local function handleLureMaintenance(rawLureKey, isReadyToClaim, needsBait)
	local now = os.clock()
	if isManagingLure then
		if (now - lureLockTimestamp) > LURE_CONFIG.MaintenanceTimeout then
			isManagingLure = false
		else
			return
		end
	end

	isManagingLure = true
	lureLockTimestamp = now

	task.spawn(function()
		local ok, err = pcall(function()
			local targetNetKey = resolveLureNetKey(rawLureKey)

			if isReadyToClaim then
				updateLureStatus("Claiming...", "0s")
				claimLure(rawLureKey, targetNetKey)
				task.wait(2.0)
			end

			if needsBait then
				updateLureStatus("Applying Bait...", "0s")
				local baitUniqueId = findConfiguredBait()
				if baitUniqueId then
					baitLure(rawLureKey, targetNetKey, baitUniqueId)
					task.wait(1.5)
				end
			end
		end)

		if not ok then
			warn("[AutoLure] Maintenance error:", err)
		end

		isManagingLure = false
	end)
end

local function formatRemainingTime(remainingSeconds)
	if type(remainingSeconds) ~= "number" or remainingSeconds <= 0 then
		return "0s"
	end
	local mins = math.floor(remainingSeconds / 60)
	local secs = math.floor(remainingSeconds % 60)
	return string.format("%dm %ds", mins, secs)
end

local function stepAutoLure()
	if not scriptRunning or not LURE_CONFIG.AutoLureEnabled then
		return
	end

	local ok, err = pcall(function()
		local luresMap = getLuresMap()
		if not luresMap then
			updateLureStatus("Waiting for Lures Map...", "N/A")
			return
		end

		local lureKey, lureData = next(luresMap)
		if not lureKey or type(lureData) ~= "table" then
			updateLureStatus("Setting up BasicLure...", "0s")
			handleLureMaintenance("BasicLure", false, true)
			return
		end

		local currentTime = Workspace:GetServerTimeNow()
		local startTimestamp = lureData.lure_start_timestamp
		local finished = lureData.finished
		local baitKind = lureData.bait_kind
		local remainingSeconds = nil

		if type(startTimestamp) == "number" then
			remainingSeconds = (startTimestamp + LURE_CONFIG.DefaultBaitDuration) - currentTime
		end

		local timeStr = formatRemainingTime(remainingSeconds)
		local isExpired = (type(remainingSeconds) == "number" and remainingSeconds <= 0)
		local isFinishedState = (finished == true) or (lureData.reward ~= nil) or isExpired

		if isFinishedState then
			updateLureStatus("Ready to Claim", timeStr)
			handleLureMaintenance(lureKey, true, true)
		elseif type(baitKind) == "string" and baitKind ~= "" then
			updateLureStatus("Active (Baited)", timeStr)
		else
			updateLureStatus("Needs Bait", timeStr)
			handleLureMaintenance(lureKey, false, true)
		end
	end)

	if not ok then
		warn("[AutoLure] Loop error:", err)
	end
end

local eventTabRefreshAccum = 0

RunService.Heartbeat:Connect(function(dt)
	if not scriptRunning then return end

	accumAFK += dt
	if accumAFK >= 120 then
		accumAFK = 0
		task.spawn(function()
			pcall(function()
				local key = Enum.KeyCode.QuotedDouble
				VirtualInputManager:SendKeyEvent(true, key, false, game)
				task.wait(0.1)
				VirtualInputManager:SendKeyEvent(false, key, false, game)
			end)
		end)
	end

	eventTabRefreshAccum += dt
	if eventTabRefreshAccum >= 1.0 then
		eventTabRefreshAccum = 0
		refreshAdventDayParagraph()
	end

	if LURE_CONFIG.AutoLureEnabled then
		lureAccum += dt
		if lureAccum >= LURE_CONFIG.PollInterval then
			lureAccum = 0
			stepAutoLure()
		end
	end
end)

-- --- CAMERA & MOVEMENT HELPERS ---
local activeHeldKeys = {}

local function stopWalkRoutine()
	pcall(function()
		LocalPlayer:Move(Vector3.zero, true)
		local char = LocalPlayer.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hum then
			hum:Move(Vector3.zero, false)
			local hrp = char:FindFirstChild("HumanoidRootPart")
			if hrp then
				hum:MoveTo(hrp.Position)
			end
		end
		for _, key in ipairs({Enum.KeyCode.W, Enum.KeyCode.S, Enum.KeyCode.A, Enum.KeyCode.D}) do
			safeSendKey(key, false)
			activeHeldKeys[key] = nil
		end
	end)
end

-- --- PLATFORM MEMORY CLEANUP ---
local function clearAllPlatforms()
	for i = #activePlatforms, 1, -1 do
		local platform = activePlatforms[i]
		pcall(function()
			if platform and platform.Parent then
				platform:Destroy()
			end
		end)
		activePlatforms[i] = nil
	end
	pcall(function()
		for _, obj in ipairs(Workspace:GetChildren()) do
			if obj:IsA("BasePart") and (string.find(obj.Name, "StudioPlatform_", 1, true) or obj.Name == HOUSE_PLATFORM_NAME) then
				obj:Destroy()
			end
		end
	end)
end

local function resetCamera()
	pcall(function()
		local cam = Workspace.CurrentCamera
		if cam then
			cam.CameraType = Enum.CameraType.Custom
			local char = LocalPlayer.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if hum then
				cam.CameraSubject = hum
			end
		end
	end)
end

-- --- HOUSE UI AND EDIT MODE CLEANER & NEUTRALIZER ---
local function clearHouseUI()
	task.spawn(function()
		pcall(function()
			local cs = ClientStoreModule or safeLoadModule("ClientStore")
			if cs and cs.store and type(cs.store.getState) == "function" then
				local state = cs.store:getState()
				local editState = state and state.house_editor_state

				if (editState == "Edit" or editState == "Sandbox" or editState == "Main") and type(cs.store.dispatch) == "function" then
					cs.store:dispatch({
						["type"] = "set_house_edit_mode",
						["value"] = "Disabled"
					})
				end
			end

			if TransitionsApp then neutralize(TransitionsApp) end
			if UIManager and UIManager.apps then
				if UIManager.apps.TransitionsApp then
					neutralize(UIManager.apps.TransitionsApp)
					if type(UIManager.apps.TransitionsApp.hide) == "function" then
						UIManager.apps.TransitionsApp:hide()
					end
				end

				if UIManager.apps.LoadingApp then
					neutralize(UIManager.apps.LoadingApp)
					if type(UIManager.apps.LoadingApp.hide) == "function" then
						UIManager.apps.LoadingApp:hide()
					end
				end

				if UIManager.apps.HouseEditorWrapperApp then
					if type(UIManager.apps.HouseEditorWrapperApp.clear_drawer) == "function" then
						UIManager.apps.HouseEditorWrapperApp:clear_drawer()
					end
					if type(UIManager.apps.HouseEditorWrapperApp.hide) == "function" then
						UIManager.apps.HouseEditorWrapperApp:hide()
					end
				end

				if UIManager.apps.ExtraButtonsApp then
					if type(UIManager.apps.ExtraButtonsApp.clear_drawer) == "function" then
						UIManager.apps.ExtraButtonsApp:clear_drawer()
					end
					if type(UIManager.apps.ExtraButtonsApp.hide) == "function" then
						UIManager.apps.ExtraButtonsApp:hide()
					end
				end

				if type(UIManager.set_app_visibility) == "function" then
					pcall(function()
						UIManager.set_app_visibility("TransitionsApp", false)
						UIManager.set_app_visibility("LoadingApp", false)
						UIManager.set_app_visibility("HouseEditorWrapperApp", false)
					end)
				end
			end
		end)
	end)
end

-- --- TRANSPARENT STUD PLATFORM BUILDER ---
local function createStudPlatform(platformName)
	clearAllPlatforms()
	local platform = Instance.new("Part")
	platform.Name = platformName
	platform.Size = Vector3.new(2048, 1, 2048)
	platform.Anchored = true
	platform.Transparency = 0.7
	platform.BrickColor = BrickColor.new("Neon green")
	platform.Material = Enum.Material.Plastic
	platform.TopSurface = Enum.SurfaceType.Studs
	platform.BottomSurface = Enum.SurfaceType.Studs
	platform.FrontSurface = Enum.SurfaceType.Studs
	platform.BackSurface = Enum.SurfaceType.Studs
	platform.LeftSurface = Enum.SurfaceType.Studs
	platform.RightSurface = Enum.SurfaceType.Studs

	local studTexture = Instance.new("Texture")
	studTexture.Name = "StudOverlay"
	studTexture.Texture = "rbxassetid://1088928208"
	studTexture.Face = Enum.NormalId.Top
	studTexture.StudsPerTileU = 2
	studTexture.StudsPerTileV = 2
	studTexture.Transparency = 0.35
	studTexture.Parent = platform

	platform.Parent = Workspace
	table.insert(activePlatforms, platform)
	return platform
end

local function nextFarPlatformPosition()
	local rx = rng:NextNumber(-FAR_OFFSET_XZ, FAR_OFFSET_XZ)
	local ry = rng:NextNumber(FAR_OFFSET_Y_MIN, FAR_OFFSET_Y_MAX)
	local rz = rng:NextNumber(-FAR_OFFSET_XZ, FAR_OFFSET_XZ)
	return FAR_PLATFORM_BASE_POS + Vector3.new(rx, ry, rz)
end

local function placeCharacterOnPlatform(platform)
	local char = LocalPlayer.Character
	if not char or not char.Parent or not platform then return end
	local topY = platform.Position.Y + (platform.Size.Y * 0.5) + 3.5
	local targetCf = CFrame.new(platform.Position.X, topY, platform.Position.Z)
	pcall(function()
		char:PivotTo(targetCf)
	end)
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if hrp and hrp:IsA("BasePart") then
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
		hrp.CFrame = targetCf
	end
end

-- --- TRANSFER SAFETY PLATFORM HELPER ---
local function spawnTransferSafetyPlatform()
	if not scriptRunning or (not petFarmEnabled and not babyFarmEnabled) then return nil end
	local char = LocalPlayer.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local platform = createStudPlatform("StudioPlatform_TransferSafety")
	if hrp then
		local pos = hrp.Position
		platform.Position = Vector3.new(pos.X, pos.Y - 3, pos.Z)
		hrp.CFrame = CFrame.new(pos.X, pos.Y + 1, pos.Z)
		print(string.format("[Transfer Safety] Placed safety platform at (%.1f, %.1f, %.1f) while loading location.", platform.Position.X, platform.Position.Y, platform.Position.Z))
	else
		platform.Position = nextFarPlatformPosition()
		placeCharacterOnPlatform(platform)
	end
	return platform
end

-- --- SAFE LOCATION & STATIC MAP HELPERS (get_location_fn_via_gc ONLY) ---
local function isStaticMapLoaded()
	local staticMap = Workspace:FindFirstChild("StaticMap")
	return staticMap ~= nil and #staticMap:GetChildren() > 0
end

local function setLocationSafe(destination, secondArg, doorId)
	local safetyPlatform = spawnTransferSafetyPlatform()
	if safetyPlatform then
		placeCharacterOnPlatform(safetyPlatform)
	end
	local destination_id = tostring(destination)
	local door_id = doorId or "MainDoor"
	local settings = secondArg or {}
	print(string.format("[Location] Setting location via set_location_async to [%s] (Door: %s)...", destination_id, tostring(door_id)))

	callSetLocationAsync(destination_id, door_id, settings)

	local startWait = tick()
	while scriptRunning and (petFarmEnabled or babyFarmEnabled) and (tick() - startWait < 6) do
		local cdLoc = ClientDataModule and ClientDataModule.get and ClientDataModule.get("location")
		local locMatch = (type(cdLoc) == "table" and cdLoc.destination_id == destination_id)
			or (tostring(cdLoc) == destination_id)

		if destination_id == "MainMap" then
			if locMatch or isStaticMapLoaded() then
				break
			end
		else
			local interiors = Workspace:FindFirstChild("Interiors")
			if locMatch or (interiors and #interiors:GetChildren() > 0) then
				break
			end
		end
		task.wait(0.15)
	end
	resetCamera()
	task.wait(0.35)
end

local function goToMainMapDirectly(doorId)
	local safetyPlatform = spawnTransferSafetyPlatform()
	if safetyPlatform then
		placeCharacterOnPlatform(safetyPlatform)
	end
	task.wait(0.15)
	if safetyPlatform then
		placeCharacterOnPlatform(safetyPlatform)
	end

	local destination_id = "MainMap"
	local door_id = doorId or "MainDoor"
	local settings = {}
	print(string.format("[MainMap] Entering MainMap via set_location_async (Door: %s)...", tostring(door_id)))

	callSetLocationAsync(destination_id, door_id, settings)

	local startWait = tick()
	while scriptRunning and (petFarmEnabled or babyFarmEnabled) and (tick() - startWait < 6) do
		if isStaticMapLoaded() then
			break
		end
		task.wait(0.15)
	end

	resetCamera()
	task.wait(0.35)
end

local function teleportMainMapToCampsiteThenHousing()
	local safetyPlatform = spawnTransferSafetyPlatform()
	if safetyPlatform then
		placeCharacterOnPlatform(safetyPlatform)
	end

	print("[Teleport] Entering MainMap via set_location_async...")
	callSetLocationAsync("MainMap", "MainDoor", {})

	local startWait = tick()
	while scriptRunning and (tick() - startWait < 6) do
		if isStaticMapLoaded() then
			break
		end
		task.wait(0.15)
	end

	pcall(function()
		local staticMap = Workspace:FindFirstChild("StaticMap")
		local campFolder = staticMap and staticMap:FindFirstChild("Campsite")
		local targetPart = campFolder and (campFolder:FindFirstChild("AilmentTarget") or campFolder:FindFirstChild("CampsiteOrigin") or campFolder:FindFirstChildWhichIsA("BasePart", true))
		local char = LocalPlayer.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if hrp and targetPart then
			local targetPos = targetPart:IsA("BasePart") and targetPart.Position or (targetPart.PrimaryPart and targetPart.PrimaryPart.Position)
			if targetPos then
				hrp.AssemblyLinearVelocity = Vector3.zero
				hrp.AssemblyAngularVelocity = Vector3.zero
				hrp.CFrame = CFrame.new(targetPos.X, targetPos.Y + 4, targetPos.Z)
				print("[Teleport] Teleported to Campsite.")
			end
		end
	end)

	resetCamera()
	task.wait(3)

	local destination_id = "housing"
	local door_id = "MainDoor"
	local settings = {
		house_owner = LocalPlayer,
	}

	print("[Teleport] Calling set_location_async to housing...")
	callSetLocationAsync(destination_id, door_id, settings)
end

local function findHealingAppleId()
	local okEm, em = pcall(function()
		return ClientData and ClientData.get("equip_manager")
	end)
	if okEm and type(em) == "table" and type(em.food) == "table" then
		for uId, item in pairs(em.food) do
			if type(item) == "table" and (item.id == "healing_apple" or item.kind == "healing_apple") then
				return tostring(item.unique or uId)
			end
		end
	end

	local foods = getInventoryCategory("food")
	for uId, item in pairs(foods) do
		if type(item) == "table" and item.id == "healing_apple" then
			return tostring(item.unique or uId)
		end
	end
	return nil
end

-- --- PET / EQUIP MANAGER RESOLUTION HELPERS ---
local function getEquipManagerData()
	if not ClientData or type(ClientData.get) ~= "function" then
		return nil
	end
	local ok, data = pcall(function()
		return ClientData.get("equip_manager")
	end)
	if not ok or type(data) ~= "table" then
		return nil
	end
	return data
end

local function getPetsTable()
	local equipData = getEquipManagerData()
	if equipData and type(equipData.pets) == "table" then
		return equipData.pets
	end
	return {}
end

local function findPetEntry(pets, targetUid)
	if type(pets) ~= "table" then
		return nil
	end

	if targetUid and type(pets[targetUid]) == "table" then
		return pets[targetUid]
	end

	if targetUid then
		for _, entry in pairs(pets) do
			if type(entry) == "table" and entry.unique == targetUid then
				return entry
			end
		end
	end

	for _, entry in pairs(pets) do
		if type(entry) == "table" and entry.kind then
			return entry
		end
	end

	return nil
end

local function matchesPetModel(model, petEntry)
	if typeof(model) ~= "Instance" or not petEntry then
		return false
	end

	local kind = petEntry.kind and tostring(petEntry.kind) or ""
	local id = petEntry.id and tostring(petEntry.id) or ""
	local unique = petEntry.unique and tostring(petEntry.unique) or ""

	local modelNameLower = model.Name:lower()
	local kindLower = kind:lower()
	local kindSpaced = kindLower:gsub("[_%-]", " ")
	local kindCompact = kindLower:gsub("[_%-%s]", "")
	local modelCompact = modelNameLower:gsub("[_%-%s]", "")

	if kind ~= "" and (model.Name == kind or modelNameLower == kindSpaced or modelCompact == kindCompact) then
		return true
	end

	local shortName = kindLower:match("([^_]+)$")
	if shortName and #shortName >= 3 and modelNameLower:find(shortName, 1, true) then
		return true
	end

	for _, attrName in ipairs({ "kind", "id", "unique", "PetKind", "UniqueId" }) do
		local okAttr, attrVal = pcall(model.GetAttribute, model, attrName)
		if okAttr and type(attrVal) == "string" and (attrVal == kind or attrVal == id or attrVal == unique) then
			return true
		end
	end

	for _, child in ipairs(model:GetDescendants()) do
		if child:IsA("ValueBase") and type(child.Value) == "string" then
			if child.Value == kind or child.Value == id or child.Value == unique then
				return true
			end
		end
	end

	return false
end

-- --- MYSTERY AILMENT RESOLVER ---
local function makePetArg(petEntry)
	local petArg = {}
	if typeof(petEntry) == "table" then
		for k, v in pairs(petEntry) do
			petArg[k] = v
		end
	end

	local petId = petEntry.id or petEntry.kind
	petArg.is_pet = true
	petArg.pet_id = petId
	petArg.pet_unique = petEntry.unique
	petArg.unique = petEntry.unique
	petArg.player = LocalPlayer
	return petArg
end

local function findMysteryAction(ailment)
	if typeof(ailment) ~= "table" then
		return nil, nil
	end

	if typeof(ailment.action) == "table" then
		local act = ailment.action
		local opts = act.options
		if typeof(act._get_ailment_slots) == "function" or (typeof(opts) == "table" and typeof(opts.get_ailment_slots) == "function") then
			return act, opts
		end
	end

	for _, val in pairs(ailment) do
		if typeof(val) == "table" then
			local opts = val.options
			if typeof(val._get_ailment_slots) == "function" or (typeof(opts) == "table" and typeof(opts.get_ailment_slots) == "function") then
				return val, opts
			end
		end
	end

	return nil, nil
end

local function tryChooseMysteryAilment(petEntry, ailmentKey, ailment)
	if typeof(petEntry) ~= "table" or not petEntry.unique then
		return nil
	end
	if not AilmentsManager then
		return nil
	end

	local action, options = findMysteryAction(ailment)
	if not action then
		return nil
	end

	local petArg = makePetArg(petEntry)
	local serialized = {}
	if type(AilmentsManager.get_ailments_for_pet_serialized) == "function" then
		local okSer, resSer = pcall(function()
			return AilmentsManager.get_ailments_for_pet_serialized(petArg)
		end)
		if okSer and typeof(resSer) == "table" then
			serialized = resSer
		end
	end

	local ok, slots = pcall(function()
		if typeof(action._get_ailment_slots) == "function" then
			return action:_get_ailment_slots(petArg)
		elseif typeof(options) == "table" and typeof(options.get_ailment_slots) == "function" then
			return options.get_ailment_slots(options.random_seed, serialized, petArg)
		end
		return nil
	end)

	local mysteryKey = (typeof(options) == "table" and options.ailment_key) or ailmentKey
	if ok and typeof(slots) == "table" and #slots > 0 and mysteryKey then
		local debounceKey = tostring(petEntry.unique) .. "_" .. tostring(mysteryKey)
		if not mysteryDebounce[debounceKey] then
			local slotIndex = MYSTERY_PREFERRED_SLOT or math.random(1, #slots)
			if slotIndex < 1 or slotIndex > #slots then
				slotIndex = 1
			end

			local chosenAilment = slots[slotIndex]
			if chosenAilment ~= nil then
				mysteryDebounce[debounceKey] = true
				safeFireRemote(RouterClient, "AilmentsAPI/ChooseMysteryAilment", petEntry.unique, mysteryKey, slotIndex, chosenAilment)
				print(string.format("[Mystery] Chose slot %d ('%s') for pet %s", slotIndex, tostring(chosenAilment), tostring(petEntry.unique)))

				task.delay(MYSTERY_DEBOUNCE_SECONDS, function()
					mysteryDebounce[debounceKey] = nil
				end)

				return tostring(chosenAilment)
			end
		end
	end

	return nil
end

-- --- ENTITY REFERENCE & DISPLAY HELPERS ---
local function createEntityReference(playerObj, isPet, petUniqueKey)
	if isPet then
		return {
			["is_pet"] = true,
			["pet_unique"] = petUniqueKey,
			["player"] = playerObj
		}
	else
		return {
			["is_pet"] = false,
			["player"] = playerObj
		}
	end
end

local function getEntityDisplayInfo(entityRef)
	if entityRef.is_pet then
		return "Pet", tostring(entityRef.pet_unique)
	else
		return "Baby / LocalPlayer", tostring(entityRef.player.Name)
	end
end

local function removeAilmentFromUI(ailmentInstance, entityUniqueKey, entityRef)
	pcall(function()
		if AilmentsManager and type(AilmentsManager.remove_ailment_from_ui) == "function" then
			AilmentsManager.remove_ailment_from_ui(ailmentInstance, entityUniqueKey, entityRef)
		end
	end)
end

-- --- PET UNEQUIP & RE-EQUIP HELPER FOR PLATFORM TELEPORT ---
local function reequipPetOnPlatform(pUid)
	if not pUid or string.len(tostring(pUid)) <= 10 then return end
	pcall(function()
		print(string.format("[Pet Re-equip] Unequipping and re-equipping pet unique ID: %s", tostring(pUid)))
		safeInvokeRemote(RouterClient, "ToolAPI/Unequip", pUid)
		task.wait(0.4)
		safeInvokeRemote(RouterClient, "ToolAPI/Equip", pUid, {
			["equip_as_last"] = false,
			["use_sound_delay"] = false
		})
		task.wait(0.6)
	end)
end

-- --- PLATFORM SPAWNER HELPERS (TARGET / PLAYER FOR NON-HOUSING; FAR PLATFORM FOR HOUSING & WALK/RIDE) ---
local function spawnPlatformUnderTarget(ailmentName, targetPart, pUid)
	if not scriptRunning or (not petFarmEnabled and not babyFarmEnabled) then return end
	local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
	if hrp then
		local platform = createStudPlatform("StudioPlatform_" .. ailmentName)

		if targetPart then
			local targetPos
			if targetPart:IsA("BasePart") then
				targetPos = targetPart.Position
			elseif targetPart:IsA("Model") and targetPart.PrimaryPart then
				targetPos = targetPart.PrimaryPart.Position
			else
				targetPos = hrp.Position
			end
			platform.Position = Vector3.new(targetPos.X, targetPos.Y + 2, targetPos.Z)
			hrp.CFrame = CFrame.new(targetPos.X, targetPos.Y + 5, targetPos.Z)
			print(string.format("Successfully placed transparent stud platform inside area zone and teleported on top for [%s]!", ailmentName))
		end

		if pUid then
			reequipPetOnPlatform(pUid)
		end
	end
end

local function spawnPlatformUnderPlayer(ailmentName, pUid)
	if not scriptRunning or (not petFarmEnabled and not babyFarmEnabled) then return end
	local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
	if hrp then
		local currentPos = hrp.Position
		local platform = createStudPlatform("StudioPlatform_" .. ailmentName)
		platform.Position = Vector3.new(currentPos.X, currentPos.Y - 3, currentPos.Z)
		hrp.CFrame = CFrame.new(currentPos.X, currentPos.Y, currentPos.Z) + Vector3.new(0, 3, 0)
		print(string.format("Successfully placed transparent stud platform and teleported on top for [%s]!", ailmentName))

		if pUid then
			reequipPetOnPlatform(pUid)
		end
	end
end

local function spawnFarPlatformForHousingOrMovement(ailmentName, pUid)
	if not scriptRunning or (not petFarmEnabled and not babyFarmEnabled) then return nil end
	local platform = createStudPlatform("StudioPlatform_" .. ailmentName)
	platform.Position = nextFarPlatformPosition()
	placeCharacterOnPlatform(platform)
	print(string.format("[Platform] Placed far-away platform at (%.1f, %.1f, %.1f) and teleported on top for [%s]!", platform.Position.X, platform.Position.Y, platform.Position.Z, ailmentName))
	if pUid then
		reequipPetOnPlatform(pUid)
	end
	return platform
end

-- --- RESOLVE PET ENTITY MODEL HELPER ---
local function getPetModelByUid(pUid)
	if not pUid then return nil end
	local petModel = nil
	pcall(function()
		local wrappers = ClientDataModule.get_server and ClientDataModule.get_server(LocalPlayer, "pet_char_wrappers") or {}
		for _, wrapper in pairs(wrappers) do
			if type(wrapper) == "table" and (wrapper.pet_unique == pUid or wrapper.unique_id == pUid) then
				local candidate = wrapper.char or wrapper.model or wrapper.instance
				if typeof(candidate) == "Instance" then
					petModel = candidate
				end
				break
			end
		end
		if not petModel or typeof(petModel) ~= "Instance" then
			local petFolder = Workspace:FindFirstChild("Pets")
			if petFolder then
				for _, model in ipairs(petFolder:GetChildren()) do
					if model:IsA("Model") and (model:GetAttribute("pet_unique") == pUid or model.Name == pUid) then
						petModel = model
						break
					end
				end
			end
		end
	end)
	return typeof(petModel) == "Instance" and petModel or nil
end

local function getPetModel(petUnique)
	local targetUid = petUnique or SelectedPetUniqueId
	if targetUid then
		local okW, petCharWrappers = pcall(ClientDataModule.get, "pet_char_wrappers")
		if okW and petCharWrappers and type(petCharWrappers) == "table" then
			for _, wrapper in pairs(petCharWrappers) do
				if type(wrapper) == "table" and wrapper.pet_unique == targetUid and typeof(wrapper.char) == "Instance" then
					return wrapper.char
				end
			end
		end
		local entities = PetEntityManager and PetEntityManager.get_pet_entities and PetEntityManager.get_pet_entities() or {}
		for _, entity in pairs(entities) do
			if entity and entity.unique_id and string.find(tostring(entity.unique_id), tostring(targetUid)) then
				if entity.base and typeof(entity.base.char) == "Instance" then
					return entity.base.char
				end
			end
		end
		local byUid = getPetModelByUid(targetUid)
		if typeof(byUid) == "Instance" then
			return byUid
		end
	end

	local petsFolder = Workspace:FindFirstChild("Pets")
	local okMatch, matchedModel = pcall(function()
		local pets = getPetsTable()
		local petEntry = findPetEntry(pets, targetUid)
		if petEntry and petsFolder then
			for _, m in ipairs(petsFolder:GetChildren()) do
				if m:IsA("Model") and matchesPetModel(m, petEntry) then
					return m
				end
			end
		end
		return nil
	end)
	if okMatch and typeof(matchedModel) == "Instance" then
		return matchedModel
	end

	for _, obj in ipairs(Workspace:GetChildren()) do
		if obj:IsA("Model") and obj.Name == LocalPlayer.Name .. "_Pet" then
			return obj
		end
	end

	return petsFolder and petsFolder:FindFirstChildOfClass("Model")
end

local function getPetEntity(petUnique)
	local targetUid = petUnique or SelectedPetUniqueId
	local entities = PetEntityManager and PetEntityManager.get_pet_entities and PetEntityManager.get_pet_entities() or {}
	if targetUid then
		for _, entity in pairs(entities) do
			if entity and entity.unique_id and string.find(tostring(entity.unique_id), tostring(targetUid)) then
				return entity
			end
		end
	end
	local owned = PetEntityManager and PetEntityManager.get_local_owned_pet_entities and PetEntityManager.get_local_owned_pet_entities() or {}
	return owned[1]
end

local function getAilmentIdFromInstance(ailmentInstance)
	if not ailmentInstance then
		return "UNKNOWN_INSTANCE"
	end
	if type(ailmentInstance) == "string" then
		return ailmentInstance
	end
	if type(ailmentInstance) ~= "table" then
		return "UNKNOWN_INSTANCE"
	end
	if ailmentInstance.kind then
		return tostring(ailmentInstance.kind)
	elseif ailmentInstance.ailment_key then
		return tostring(ailmentInstance.ailment_key)
	end
	return "UNKNOWN_AILMENT_NAME_FALLBACK"
end

-- --- STRICT HOUSEINTERIORS FURNITURE CHECK ---
local function isNonHouseFurnitureName(nameStr)
	return string.find(nameStr, "/School/", 1, true) ~= nil
		or string.find(nameStr, "/PizzaShop/", 1, true) ~= nil
		or string.find(nameStr, "/Salon/", 1, true) ~= nil
		or string.find(nameStr, "/CatCafe/", 1, true) ~= nil
end

local function getWorkspaceHouseInteriors()
	return Workspace:FindFirstChild("HouseInteriors")
end

local function isHouseFurnitureLoaded()
	local houseInteriors = getWorkspaceHouseInteriors()
	if not houseInteriors then
		return false
	end
	local furnitureFolder = houseInteriors:FindFirstChild("furniture")
	if furnitureFolder and #furnitureFolder:GetChildren() > 0 then
		for _, item in ipairs(furnitureFolder:GetChildren()) do
			if not isNonHouseFurnitureName(item.Name) then
				return true
			end
		end
	end
	for _, desc in ipairs(houseInteriors:GetDescendants()) do
		if desc:IsA("Model") and not isNonHouseFurnitureName(safeGetFullName(desc)) then
			return true
		end
	end
	return false
end

local function isHousingTaskAilment(aid, isPet)
	local lowerId = string.lower(tostring(aid or ""))
	if isPet then
		return UserFurniture[aid] ~= nil or lowerId == "play" or lowerId == "sick"
	end
	return BabyFurnitureONLY[aid] ~= nil or lowerId == "sick"
end

-- --- RETURN TO HOUSING LOGIC (set_location_async VIA GC) ---
local function returnToHouseDirectly(ailmentName, pUid)
	if not scriptRunning then return false end
	clearHouseUI()
	spawnTransferSafetyPlatform()
	print(string.format("[Housing Routine] Returning to house for [%s]...", ailmentName))

	local destination_id = "housing"
	local door_id = "MainDoor"
	local settings = {
		house_owner = LocalPlayer,
	}

	local ok, result = callSetLocationAsync(destination_id, door_id, settings)
	if ok then
		print("[Housing Routine] set_location_async completed for " .. LocalPlayer.Name .. ". Result:", tostring(result))
	else
		warn("[Housing Routine] set_location_async failed:", tostring(result))
	end

	for _ = 1, 15 do
		if not scriptRunning then return false end
		if isHouseFurnitureLoaded() then
			break
		end
		task.wait(0.2)
	end

	spawnFarPlatformForHousingOrMovement(ailmentName, pUid)

	return true
end

local function getLoadedHouseOwner()
	local houseInteriors = getWorkspaceHouseInteriors()
	local blueprint = houseInteriors and houseInteriors:FindFirstChild("blueprint")
	if blueprint then
		for _, child in ipairs(blueprint:GetChildren()) do
			local ownerAttr = child:GetAttribute("house_owner") or child:GetAttribute("owner")
			if ownerAttr then
				local plr = Players:FindFirstChild(tostring(ownerAttr))
				if plr then return plr end
			end
		end
	end
	return LocalPlayer
end

local function findMatchingFurnitureInContainer(container, fName)
	local targetLower = fName:lower()
	local exactModel = nil
	local partialModel = nil

	for _, desc in ipairs(container:GetDescendants()) do
		local dName = desc.Name:lower()
		local dKind = tostring(desc:GetAttribute("kind") or ""):lower()
		local dId = tostring(desc:GetAttribute("id") or ""):lower()

		if dName == targetLower or dKind == targetLower or dId == targetLower then
			exactModel = desc:IsA("Model") and desc or desc:FindFirstAncestorOfClass("Model") or container
			break
		elseif not partialModel and (dName:find(targetLower, 1, true) or dKind:find(targetLower, 1, true) or dId:find(targetLower, 1, true)) then
			partialModel = desc:IsA("Model") and desc or desc:FindFirstAncestorOfClass("Model") or container
		end
	end

	return exactModel or partialModel
end

local function tryActivateFurnitureOnce(furnitureNames, specificBlock, petDisplayName, targetUnique, aid, pUid, isPet)
	local currentPetModel = isPet and getPetModel(pUid) or LocalPlayer.Character
	local head = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Head")
	local houseInteriors = getWorkspaceHouseInteriors()
	if not (houseInteriors and currentPetModel and head) then
		return false, nil, nil
	end

	local searchRoots = {}
	local furnitureFolder = houseInteriors:FindFirstChild("furniture")
	if furnitureFolder then
		for _, container in ipairs(furnitureFolder:GetChildren()) do
			if not isNonHouseFurnitureName(container.Name) then
				table.insert(searchRoots, container)
			end
		end
	end
	for _, child in ipairs(houseInteriors:GetChildren()) do
		if child.Name ~= "furniture" and not isNonHouseFurnitureName(child.Name) then
			table.insert(searchRoots, child)
		end
	end

	if #searchRoots == 0 then
		return false, nil, nil
	end

	local headTopCFrame = head.CFrame + Vector3.new(0, 3, 0)
	for _, fName in ipairs(furnitureNames) do
		if type(fName) == "string" then
			for _, container in ipairs(searchRoots) do
				local foundModel = findMatchingFurnitureInContainer(container, fName)
				if foundModel then
					local useBlocks = foundModel:FindFirstChild("UseBlocks", true) or container:FindFirstChild("UseBlocks", true)
					local inter = useBlocks and (
						(specificBlock and useBlocks:FindFirstChild(specificBlock, true))
						or useBlocks:FindFirstChild("Seat1", true)
						or useBlocks:FindFirstChild("UseBlock", true)
						or useBlocks:FindFirstChildWhichIsA("BasePart", true)
					) or foundModel:FindFirstChildWhichIsA("BasePart", true)

					if inter then
						local houseOwnerPlayer = getLoadedHouseOwner()
						local rawIdSource = container.Name .. " " .. tostring(foundModel.Name)
						local cleanFId = container:GetAttribute("id")
							or container:GetAttribute("furniture_id")
							or string.match(rawIdSource, "f%-%d+")
							or "f-1"

						print(string.format("[Activation Stage] Firing ActivateFurniture for %s (Clean ID: %s | Block: %s) on [%s : %s] (Ailment: %s)", fName, tostring(cleanFId), inter.Name, petDisplayName, targetUnique, aid))

						local okAct = safeInvokeRemote(RouterClient, "HousingAPI/ActivateFurniture", houseOwnerPlayer, tostring(cleanFId), tostring(inter.Name), { ["cframe"] = headTopCFrame }, currentPetModel)
						if not okAct then
							safeInvokeRemote(RouterClient, "HousingAPI/ActivateInteriorFurniture", houseOwnerPlayer, tostring(cleanFId), tostring(inter.Name), { ["cframe"] = headTopCFrame }, currentPetModel)
						end

						return true, tostring(cleanFId), tostring(inter.Name)
					end
				end
			end
		end
	end

	return false, nil, nil
end

local function isTaskEnabledForEntity(isPet)
	if isPet then
		return scriptRunning and petFarmEnabled
	end
	return scriptRunning and babyFarmEnabled
end

-- --- SINGLE-TASK EXECUTION PROCESSOR ---
local function processSingleAilment(aid, entityRef, ailmentInstance)
	local isPet = (entityRef and entityRef.is_pet == true)
	if not isTaskEnabledForEntity(isPet) then return end
	if IgnoredAilments[aid] then return end

	stopWalkRoutine()
	isProcessingTask = true
	taskStartedClock = tick()
	completedActiveTask = false
	local pUid = isPet and (entityRef.pet_unique or "unknown_pet") or tostring(LocalPlayer.UserId)
	currentActiveTaskKey = tostring(pUid) .. "_" .. tostring(aid)
	currentActiveAilment = tostring(aid)

	print(string.format("Processing ailment triggered: [%s] (%s)", aid, isPet and "Pet" or "Baby/LocalPlayer"))

	local function checktask()
		if completedActiveTask or not isTaskEnabledForEntity(isPet) then
			return nil
		end
		local activeId = nil
		pcall(function()
			if isPet then
				if AilmentsManager and type(AilmentsManager.get_ailments_for_pet) == "function" then
					local ailments = AilmentsManager.get_ailments_for_pet({ is_pet = true, pet_unique = pUid, player = LocalPlayer })
					if ailments then
						for _, inst in pairs(ailments) do
							local foundId = string.lower(getAilmentIdFromInstance(inst))
							if foundId == string.lower(aid) then
								activeId = foundId
								return
							end
						end
					end
				end
			else
				local babyAilments = GetBabyAilments()
				if type(babyAilments) == "table" then
					for k, v in pairs(babyAilments) do
						local foundId = string.lower(tostring((type(v) == "table" and (v.kind or v.ailment_key)) or k))
						if foundId == string.lower(aid) then
							activeId = foundId
							return
						end
					end
				end
			end
		end)
		return activeId
	end

	local function isStillActive()
		return checktask() == string.lower(tostring(aid))
	end

	local execOk, execErr = pcall(function()
		local startTime = tick()
		local targetModel = isPet and getPetModel(pUid) or LocalPlayer.Character
		local hConfig = isPet and UserFurniture[aid] or BabyFurnitureONLY[aid]
		local housingTask = isHousingTaskAilment(aid, isPet)

		if string.lower(tostring(aid)) == "mystery" and isPet then
			local petEntry = findPetEntry(getPetsTable(), pUid)
			local chosenSubAilment = tryChooseMysteryAilment(petEntry or { unique = pUid }, ailmentInstance and ailmentInstance.ailment_key or aid, ailmentInstance)
			task.wait(0.8)
			if chosenSubAilment and not IgnoredAilments[chosenSubAilment] then
				isProcessingTask = false
				currentActiveTaskKey = nil
				currentActiveAilment = nil
				completedActiveTask = false
				taskStartedClock = 0
				processSingleAilment(chosenSubAilment, entityRef, nil)
				return
			end

		elseif not isPet and (aid == "hungry" or aid == "thirsty") then
			local foodKind = (aid == "hungry") and "apple" or "chocolate_milk"
			local targetUid = findFoodUniqueId(foodKind)
			if not targetUid and aid == "hungry" then
				targetUid = findHealingAppleId()
			end
			if not targetUid and Router then
				safeInvokeRemote(RouterClient, "ShopAPI/BuyItem", "food", foodKind, { buy_count = 1 })
				task.wait(1.5)
				targetUid = findFoodUniqueId(foodKind)
			end
			if targetUid and Router then
				activeProtectedFoodUid = targetUid
				safeInvokeRemote(RouterClient, "ToolAPI/Equip", targetUid)
				task.wait(0.4)
				while currentActiveAilment == aid and babyFarmEnabled and scriptRunning and isStillActive() do
					if tick() - startTime > 25 then break end
					invokeServerUseTool(targetUid)
					task.wait(0.8)
				end
				activeProtectedFoodUid = nil
				safeInvokeRemote(RouterClient, "ToolAPI/Unequip", targetUid)
			end

		elseif aid == "walk" then
			local platform = spawnFarPlatformForHousingOrMovement("walk", isPet and pUid or nil)
			local holdLoopStart = os.clock()

			repeat
				task.wait(0.15)
				if platform then
					placeCharacterOnPlatform(platform)
				end
				local currentPetModel = isPet and (getPetModel(pUid) or targetModel) or LocalPlayer.Character
				if currentPetModel then
					safeInvokeRemote(RouterClient, "AdoptAPI/HoldBaby", currentPetModel)
				end
			until not isTaskEnabledForEntity(isPet) or not isStillActive() or (os.clock() - holdLoopStart >= 6)

			local walkDeadline = os.clock() + 90
			repeat
				RunService.RenderStepped:Wait()
				local activeChar = LocalPlayer.Character
				local activeRoot = activeChar and activeChar:FindFirstChild("HumanoidRootPart")
				if activeRoot then
					activeRoot.CFrame = activeRoot.CFrame * CFrame.new(0, 0.05, 0)
				end
			until not isTaskEnabledForEntity(isPet) or not isStillActive() or os.clock() >= walkDeadline

			resetCamera()
			local finalPetModel = isPet and (getPetModel(pUid) or targetModel) or LocalPlayer.Character
			if finalPetModel then
				safeFireRemote(RouterClient, "AdoptAPI/EjectBaby", finalPetModel)
			end

		elseif aid == "ride" then
			local activeStrollerId = findStrollerId(nil)
			if not activeStrollerId then
				warn("[ride] No stroller found in inventory")
				return
			end

			local chosen = (isPet and (getPetModel(pUid) or targetModel)) or findAutoTarget() or LocalPlayer.Character
			if not chosen then
				warn("[ride] No target with HumanoidRootPart found in Workspace")
				return
			end

			local touchToSit = getTouchToSit()
			local equipDeadline = os.clock() + 10

			while not touchToSit and os.clock() < equipDeadline and isTaskEnabledForEntity(isPet) and isStillActive() do
				local equipArgs = {
					["equip_as_last"] = false,
					["use_sound_delay"] = true,
				}
				safeInvokeRemote(RouterClient, "ToolAPI/Equip", activeStrollerId, equipArgs)
				task.wait(0.2)
				touchToSit = getTouchToSit()
			end

			task.wait(0.5)
			touchToSit = getTouchToSit()

			local targetRoot = chosen:WaitForChild("HumanoidRootPart", 5)
			if targetRoot and touchToSit then
				local useDeadline = os.clock() + 10
				repeat
					safeInvokeRemote(RouterClient, "AdoptAPI/UseStroller", LocalPlayer, chosen, touchToSit)
					task.wait(0.1)
					touchToSit = getTouchToSit()
				until not chosen.Parent
					or not touchToSit
					or (targetRoot.Position - touchToSit.Position).Magnitude < 2
					or os.clock() >= useDeadline
					or not isTaskEnabledForEntity(isPet)
					or not isStillActive()
			end

			local createdPlatform = false
			local platform = Workspace:FindFirstChild("RideTestPlatform")
			if not platform then
				local part = Instance.new("Part")
				part.Name = "RideTestPlatform"
				part.Size = Vector3.new(8, 1, 8)
				part.Anchored = true
				part.CanCollide = true
				part.Transparency = 0.5
				part.Parent = Workspace
				platform = part
				table.insert(activePlatforms, platform)
				createdPlatform = true
			end

			local char = LocalPlayer.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			if root and platform and platform:IsA("BasePart") then
				platform.Position = root.Position - Vector3.new(0, 4, 0)
			end

			local rideDeadline = os.clock() + 90
			repeat
				RunService.RenderStepped:Wait()
				local activeChar = LocalPlayer.Character
				local activeRoot = activeChar and activeChar:FindFirstChild("HumanoidRootPart")
				if activeRoot then
					activeRoot.CFrame = activeRoot.CFrame * CFrame.new(0, 0.05, 0)
				end
			until not isTaskEnabledForEntity(isPet) or not isStillActive() or os.clock() >= rideDeadline

			resetCamera()

			safeInvokeRemote(RouterClient, "ToolAPI/Unequip", activeStrollerId)

			if createdPlatform and platform and platform.Parent then
				platform:Destroy()
			end

			print("[ride] Finished using stroller:", activeStrollerId, "on target:", chosen.Name)

		elseif housingTask and aid == "play" then
			returnToHouseDirectly(aid, isPet and pUid or nil)
			task.wait(0.3)

			local toyTable = getInventoryCategory("toys")
			for uId, item in pairs(toyTable) do
				if type(item) == "table" and item.id == "squeaky_bone_default" then
					safeInvokeRemote(RouterClient, "ToolAPI/Equip", uId)
					task.wait(1.2)
					while scriptRunning and petFarmEnabled and isStillActive() and (tick() - startTime < 60) do
						safeInvokeRemote(RouterClient, "ToolAPI/ServerUseTool", uId, "START")
						safeInvokeRemote(RouterClient, "PetObjectAPI/CreatePetObject", "__Enum_PetObjectCreatorType_1", {reaction_name = "ThrowToyReaction", unique_id = uId})
						safeInvokeRemote(RouterClient, "PetObjectAPI/CreatePetObject", "__Enum_PetObjectCreatorType_2", {additional_consume_uniques = {uId}, pet_unique = pUid, unique_id = uId})
						task.wait(12)
					end
					safeInvokeRemote(RouterClient, "ToolAPI/ServerUseTool", uId, "END")
					task.wait(0.5)
					safeInvokeRemote(RouterClient, "ToolAPI/Unequip", uId)
					break
				end
			end

		elseif housingTask and aid == "sick" then
			returnToHouseDirectly(aid, isPet and pUid or nil)
			task.wait(0.3)

			local targetUid = findHealingAppleId()
			if not targetUid and Router then
				safeInvokeRemote(RouterClient, "ShopAPI/BuyItem", "food", "healing_apple", {buy_count = 1})
				task.wait(1.5)
				targetUid = findHealingAppleId()
			end
			if targetUid and Router then
				activeProtectedFoodUid = targetUid
				safeInvokeRemote(RouterClient, "ToolAPI/Equip", targetUid)
				task.wait(0.8)
				while scriptRunning and isTaskEnabledForEntity(isPet) and isStillActive() and (tick() - startTime < 60) do
					if isPet then
						safeInvokeRemote(RouterClient, "PetObjectAPI/CreatePetObject", "__Enum_PetObjectCreatorType_2", {
							additional_consume_uniques = {},
							pet_unique = pUid,
							unique_id = targetUid
						})
					end
					invokeServerUseTool(targetUid)
					task.wait(isPet and 12 or 0.8)
				end
				activeProtectedFoodUid = nil
				safeInvokeRemote(RouterClient, "ToolAPI/Unequip", targetUid)
			end

		elseif hConfig then
			local successReturn = returnToHouseDirectly(aid, isPet and pUid or nil)
			if successReturn then
				local furnitureNames = hConfig
				local specificBlock = hConfig.block
				local petDisplayName = isPet and "Pet" or (LocalPlayer.Name .. "'s Baby")
				local targetUnique = tostring(pUid)
				local activationCycles = 0
				local furnitureRetryCount = 0
				local lastActivatedKey = nil
				local sameFurnitureStreak = 0

				while scriptRunning and isTaskEnabledForEntity(isPet) and isStillActive() and (tick() - startTime < 120) do
					clearHouseUI()

					if not isHouseFurnitureLoaded() then
						furnitureRetryCount += 1
						if furnitureRetryCount <= 3 then
							print(string.format("[Housing Routine] Furniture not loaded yet for [%s] (attempt %d/3), retrying...", aid, furnitureRetryCount))
							returnToHouseDirectly(aid, isPet and pUid or nil)
						end
						task.wait(1.5)
						continue
					end

					activationCycles += 1
					if activationCycles % 4 == 0 then
						safeInvokeRemote(RouterClient, "PetAPI/ExitFurnitureUseStates")
						task.wait(0.3)
					end

					local activated, cleanFId, interName = tryActivateFurnitureOnce(
						furnitureNames,
						specificBlock,
						petDisplayName,
						targetUnique,
						aid,
						pUid,
						isPet
					)

					if not activated and scriptRunning and isTaskEnabledForEntity(isPet) and isStillActive() then
						print(string.format("[Activation Retry] Furniture not found yet for [%s], retrying...", aid))
						task.wait(1.2)
						activated, cleanFId, interName = tryActivateFurnitureOnce(
							furnitureNames,
							specificBlock,
							petDisplayName,
							targetUnique,
							aid,
							pUid,
							isPet
						)
					end

					if activated and cleanFId and interName then
						local attemptKey = cleanFId .. ":" .. interName
						if lastActivatedKey == attemptKey then
							sameFurnitureStreak += 1
						else
							lastActivatedKey = attemptKey
							sameFurnitureStreak = 1
						end

						if sameFurnitureStreak > 3 then
							safeInvokeRemote(RouterClient, "PetAPI/ExitFurnitureUseStates")
							task.wait(0.4)
							sameFurnitureStreak = 1
						end

						task.wait(1.8)
						if scriptRunning and isTaskEnabledForEntity(isPet) and isStillActive() then
							print(string.format("[Activation Retry] Re-checking furniture activation for [%s]...", aid))
							tryActivateFurnitureOnce(
								furnitureNames,
								specificBlock,
								petDisplayName,
								targetUnique,
								aid,
								pUid,
								isPet
							)
						end
					end

					task.wait(4.2)
				end

				if not isPet then
					exitBabyFurniture()
				end
			end
		elseif aid == "beach_party" then
			goToMainMapDirectly("MainDoor")
			local beachFolder = Workspace:WaitForChild("StaticMap"):WaitForChild("Beach")
			local targetPart = beachFolder:FindFirstChild("AilmentTarget") or beachFolder:WaitForChild("BeachPartyAilmentTarget")
			spawnPlatformUnderTarget(aid, targetPart, isPet and pUid or nil)
			showTeleportCountdownAndSetLocation(aid, isPet)

			while scriptRunning and isTaskEnabledForEntity(isPet) and isStillActive() and (tick() - startTime < 60) do
				task.wait(0.5)
			end
		elseif aid == "camping" then
			goToMainMapDirectly("MainDoor")
			local campFolder = Workspace:WaitForChild("StaticMap"):WaitForChild("Campsite")
			local targetPart = campFolder:FindFirstChild("AilmentTarget") or campFolder:WaitForChild("CampsiteOrigin")
			spawnPlatformUnderTarget(aid, targetPart, isPet and pUid or nil)
			showTeleportCountdownAndSetLocation(aid, isPet)

			while scriptRunning and isTaskEnabledForEntity(isPet) and isStillActive() and (tick() - startTime < 60) do
				task.wait(0.5)
			end
		elseif aid == "bored" or aid == "park" then
			goToMainMapDirectly("MainDoor")
			local parkFolder = Workspace:WaitForChild("StaticMap"):WaitForChild("Park")
			local targetPart = parkFolder:FindFirstChild("AilmentTarget") or parkFolder:WaitForChild("BoredAilmentTarget")
			spawnPlatformUnderTarget(aid, targetPart, isPet and pUid or nil)
			showTeleportCountdownAndSetLocation(aid, isPet)

			while scriptRunning and isTaskEnabledForEntity(isPet) and isStillActive() and (tick() - startTime < 60) do
				task.wait(0.5)
			end
		elseif aid == "cat_cafe" then
			setLocationSafe("CatCafe", {}, "MainDoor")
			spawnPlatformUnderPlayer(aid, isPet and pUid or nil)

			while scriptRunning and isTaskEnabledForEntity(isPet) and isStillActive() and (tick() - startTime < 60) do
				task.wait(0.5)
			end
		elseif aid == "pet_me" then
			spawnPlatformUnderPlayer(aid, isPet and pUid or nil)
			task.wait(0.3)

			pcall(function()
				local targetPet = getPetEntity(pUid)
				targetModel = getPetModel(pUid)
				if targetPet and targetPet.base and targetPet.base.char_wrapper and UIManager and UIManager.apps and UIManager.apps["FocusPetApp"] then
					local successFocus = pcall(function()
						UIManager.apps["FocusPetApp"]:capture_focus(targetPet.base.char_wrapper)
					end)
					if successFocus then
						safeFireRemote(RouterClient, "PetAPI/ReplicateActivePerformances", targetModel, { FocusPet = true })
						task.wait(0.1)
						safeFireRemote(RouterClient, "AilmentsAPI/ProgressPetMeAilment", pUid)
						task.wait(0.1)
						safeFireRemote(RouterClient, "PetAPI/ReplicateActivePerformances", targetModel, { FocusPet = false })
						pcall(function()
							UIManager.apps["FocusPetApp"]:release_focus()
						end)
					end
				end
			end)
			task.wait(2)
		else
			local destId = aid == "pizza_party" and "PizzaShop" or (aid == "school" and "School" or (aid == "salon" and "Salon" or "MainMap"))
			if destId == "MainMap" then
				goToMainMapDirectly("MainDoor")
			else
				setLocationSafe(destId, {}, "MainDoor")
			end
			spawnPlatformUnderPlayer(aid, isPet and pUid or nil)

			while scriptRunning and isTaskEnabledForEntity(isPet) and isStillActive() and (tick() - startTime < 60) do
				task.wait(0.5)
			end
		end
	end)

	if not execOk then
		warn(string.format("[Task Error] Failed while processing [%s]: %s", tostring(aid), tostring(execErr)))
	end

	activeProtectedFoodUid = nil
	if not isPet then
		exitBabyFurniture()
	end
	stopWalkRoutine()
	clearHouseUI()
	task.wait(TASK_DEBOUNCE_DELAY)
	currentActiveTaskKey = nil
	currentActiveAilment = nil
	completedActiveTask = false
	taskStartedClock = 0
	isProcessingTask = false
end

-- --- CONNECT AILMENT COMPLETED SIGNALS ---
pcall(function()
	if AilmentsManager and type(AilmentsManager.get_ailment_completed_signal) == "function" then
		local sig = AilmentsManager.get_ailment_completed_signal()
		if sig and type(sig.Connect) == "function" then
			sig:Connect(function(ailmentInstance, entityUniqueKey, completionReason)
				pcall(function()
					local isPet = string.len(tostring(entityUniqueKey or "")) > 10
					local entityRef = createEntityReference(LocalPlayer, isPet, entityUniqueKey)
					removeAilmentFromUI(ailmentInstance, entityUniqueKey, entityRef)

					local entityDisplayName, entityUniqueIdForDisplay = getEntityDisplayInfo(entityRef)
					print(string.format("[Event] Ailment COMPLETED for %s ('%s'): '%s' (Reason: %s)",
						entityDisplayName,
						entityUniqueIdForDisplay,
						getAilmentIdFromInstance(ailmentInstance),
						tostring(completionReason)
					))

					if not scriptRunning or (not petFarmEnabled and not babyFarmEnabled) then return end
					clearHouseUI()

					local completedAilmentId = string.lower(tostring(getAilmentIdFromInstance(ailmentInstance)))
					local matchedKey = tostring(entityUniqueKey or tostring(LocalPlayer.UserId)) .. "_" .. completedAilmentId
					local isCurrentTask = (currentActiveTaskKey == matchedKey)

					if isCurrentTask then
						completedActiveTask = true
						activeProtectedFoodUid = nil
						if not isPet then
							exitBabyFurniture()
						end
						stopWalkRoutine()
					end

					task.spawn(function()
						safeInvokeRemote(RouterClient, "PetAPI/ExitFurnitureUseStates")
					end)
				end)
			end)
		end
	end

	if AilmentsManager and type(AilmentsManager.get_baby_ailment_completed_signal) == "function" then
		local bSig = AilmentsManager.get_baby_ailment_completed_signal()
		if bSig and type(bSig.Connect) == "function" then
			bSig:Connect(function(ailmentInstance, targetPlayer, completionReason)
				pcall(function()
					if not scriptRunning then return end
					if targetPlayer == nil or targetPlayer == LocalPlayer then
						local aidStr = string.lower(tostring(getAilmentIdFromInstance(ailmentInstance)))
						local matchedKey = tostring(LocalPlayer.UserId) .. "_" .. aidStr
						if currentActiveTaskKey == matchedKey or string.lower(tostring(currentActiveAilment or "")) == aidStr then
							completedActiveTask = true
							activeProtectedFoodUid = nil
						end
						exitBabyFurniture()
						stopWalkRoutine()
					end
				end)
			end)
		end
	end
end)

-- --- RESILIENT 1-AT-A-TIME QUEUE POLLER (NEVER HALTS) ---
local function pollOnce()
	if not scriptRunning or (not petFarmEnabled and not babyFarmEnabled) then return end

	if isProcessingTask and taskStartedClock > 0 and (tick() - taskStartedClock > 150) then
		warn("[Watchdog] Task exceeded 150s; resetting lock so polling never halts.")
		completedActiveTask = true
		activeProtectedFoodUid = nil
		exitBabyFurniture()
		stopWalkRoutine()
		isProcessingTask = false
		currentActiveTaskKey = nil
		currentActiveAilment = nil
		taskStartedClock = 0
	end

	if petFarmEnabled then
		pcall(function()
			local pets = getPetsTable()
			if AilmentsManager and type(AilmentsManager.get_ailments_for_pet) == "function" then
				for _, petEntry in pairs(pets) do
					if type(petEntry) == "table" and petEntry.unique then
						local petRef = { player = LocalPlayer, is_pet = true, pet_unique = petEntry.unique }
						local okA, petAilments = pcall(function()
							return AilmentsManager.get_ailments_for_pet(petRef)
						end)
						if okA and type(petAilments) == "table" then
							for aKey, inst in pairs(petAilments) do
								local aid = string.lower(getAilmentIdFromInstance(inst))
								if aid == "mystery" or string.lower(tostring(aKey)) == "mystery" then
									tryChooseMysteryAilment(petEntry, aKey, inst)
								end
							end
						end
					end
				end
			end
		end)
	end

	if isProcessingTask then return end

	local nextAilmentToProcess = nil

	if babyFarmEnabled then
		local babyAilments = GetBabyAilments()
		if type(babyAilments) == "table" then
			local babyRef = { player = LocalPlayer, is_pet = false, pet_unique = nil }
			for k, inst in pairs(babyAilments) do
				local aid = tostring((type(inst) == "table" and (inst.kind or inst.ailment_key)) or k)
				if not IgnoredAilments[aid] then
					nextAilmentToProcess = { aid = aid, ref = babyRef, instance = inst }
					break
				end
			end
		end
	end

	if not nextAilmentToProcess and petFarmEnabled and AilmentsManager and type(AilmentsManager.get_ailments_for_pet) == "function" then
		local pets = getPetsTable()
		local orderedEntries = {}
		local preferredEntry = SelectedPetUniqueId and findPetEntry(pets, SelectedPetUniqueId) or nil
		if preferredEntry and preferredEntry.unique then
			table.insert(orderedEntries, preferredEntry)
		end
		for _, petData in pairs(pets) do
			if type(petData) == "table" and petData.unique and (not preferredEntry or petData.unique ~= preferredEntry.unique) then
				table.insert(orderedEntries, petData)
			end
		end

		for _, petData in ipairs(orderedEntries) do
			local petUniqueUid = petData.unique
			local petRef = { player = LocalPlayer, is_pet = true, pet_unique = petUniqueUid }
			local successPet, petAilments = pcall(function()
				return AilmentsManager.get_ailments_for_pet(petRef)
			end)

			if successPet and petAilments and type(petAilments) == "table" then
				for _, inst in pairs(petAilments) do
					local aid = getAilmentIdFromInstance(inst)
					if not IgnoredAilments[aid] then
						nextAilmentToProcess = { aid = aid, ref = petRef, instance = inst }
						break
					end
				end
			end
			if nextAilmentToProcess then break end
		end
	end

	if nextAilmentToProcess then
		processSingleAilment(nextAilmentToProcess.aid, nextAilmentToProcess.ref, nextAilmentToProcess.instance)
	end
end

pcall(function()
	if AilmentsManager and type(AilmentsManager.get_changed_signal) == "function" then
		local sig = AilmentsManager.get_changed_signal()
		if sig and type(sig.Connect) == "function" then
			sig:Connect(function()
				if scriptRunning and (petFarmEnabled or babyFarmEnabled) and not isProcessingTask then
					task.defer(function()
						pcall(pollOnce)
					end)
				end
			end)
		end
	end
end)

task.spawn(function()
	print("Ailments Manager Polling Watcher: Strictly processing 1 active ailment at a time.")

	while scriptRunning do
		local ok = pcall(pollOnce)
		if not ok then
			isProcessingTask = false
			currentActiveTaskKey = nil
			currentActiveAilment = nil
			completedActiveTask = false
			taskStartedClock = 0
		end
		task.wait(0.35)
	end
end)

local function setPetFarmActive(enabled)
	petFarmEnabled = (enabled == true)
	print("[Pet Farm Toggle]:", petFarmEnabled and "ENABLED" or "DISABLED")
	if not petFarmEnabled and not babyFarmEnabled then
		completedActiveTask = true
		isProcessingTask = false
		taskStartedClock = 0
		currentActiveTaskKey = nil
		currentActiveAilment = nil
		stopWalkRoutine()
		clearAllPlatforms()
		clearHouseUI()
		safeInvokeRemote(RouterClient, "PetAPI/ExitFurnitureUseStates")
	end
end

local function terminateSystem()
	scriptRunning = false
	petFarmEnabled = false
	babyFarmEnabled = false
	autoAdventEnabled = false
	LURE_CONFIG.AutoLureEnabled = false
	isProcessingTask = false
	taskStartedClock = 0
	currentActiveTaskKey = nil
	currentActiveAilment = nil
	completedActiveTask = false
	activeProtectedFoodUid = nil
	envRoot._IceHubAilmentsActive = false
	stopAdventEnforcer()
	EquipManager.stopLoop()
	if antiAfkCon then
		pcall(function() antiAfkCon:Disconnect() end)
		antiAfkCon = nil
	end
	exitBabyFurniture()
	stopWalkRoutine()
	clearAllPlatforms()
	if notifGui then
		pcall(function() notifGui:Destroy() end)
	end
	if screenGui then
		pcall(function()
			screenGui:Destroy()
		end)
	end
	print("[Ailments System] Stopped process, cleared platforms, and removed UI.")
end

-- --- COMPACT ICEHUB UI ---
local WIN_W = 390
local WIN_H = 216
local TOP_H = 23
local SIDE_W = 98

local mainFrame = Instance.new("Frame")
mainFrame.Name = "MainFrame"
mainFrame.Size = UDim2.new(0, WIN_W, 0, WIN_H)
mainFrame.Position = UDim2.new(0.5, -math.floor(WIN_W / 2), 0.5, -math.floor(WIN_H / 2))
mainFrame.BackgroundColor3 = C_FRAME_BG
mainFrame.BorderSizePixel = 0
mainFrame.Active = true
mainFrame.Parent = screenGui

local mainCorner = Instance.new("UICorner")
mainCorner.CornerRadius = UDim.new(0, 5)
mainCorner.Parent = mainFrame

local mainStroke = Instance.new("UIStroke")
mainStroke.Color = C_BORDER_BRIGHT
mainStroke.Thickness = 1
mainStroke.Parent = mainFrame

local topBar = Instance.new("Frame")
topBar.Name = "TopBar"
topBar.Size = UDim2.new(1, 0, 0, TOP_H)
topBar.BackgroundColor3 = C_HEADER_BG
topBar.BorderSizePixel = 0
topBar.Parent = mainFrame

local topLine = Instance.new("Frame")
topLine.Size = UDim2.new(1, 0, 0, 1)
topLine.Position = UDim2.new(0, 0, 1, -1)
topLine.BackgroundColor3 = C_BORDER
topLine.BorderSizePixel = 0
topBar.Parent = mainFrame

local titleLabel = Instance.new("TextLabel")
titleLabel.Name = "TitleLabel"
titleLabel.Size = UDim2.new(1, -56, 1, -1)
titleLabel.Position = UDim2.new(0, 8, 0, 0)
titleLabel.BackgroundTransparency = 1
titleLabel.Text = "IceHub - Adopt Me"
titleLabel.TextColor3 = C_WHITE
titleLabel.TextSize = 13
titleLabel.Font = Enum.Font.SourceSans
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.TextYAlignment = Enum.TextYAlignment.Center
titleLabel.Parent = topBar

local minBtn = Instance.new("TextButton")
minBtn.Name = "MinimizeBtn"
minBtn.Size = UDim2.new(0, 20, 1, -1)
minBtn.Position = UDim2.new(1, -42, 0, 0)
minBtn.BackgroundTransparency = 1
minBtn.Text = "-"
minBtn.TextColor3 = C_WHITE
minBtn.TextSize = 13
minBtn.Font = Enum.Font.SourceSans
minBtn.Parent = topBar

local closeBtn = Instance.new("TextButton")
closeBtn.Name = "CloseBtn"
closeBtn.Size = UDim2.new(0, 20, 1, -1)
closeBtn.Position = UDim2.new(1, -22, 0, 0)
closeBtn.BackgroundTransparency = 1
closeBtn.Text = "X"
closeBtn.TextColor3 = C_WHITE
closeBtn.TextSize = 12
closeBtn.Font = Enum.Font.SourceSans
closeBtn.Parent = topBar

do
	local dragging, dragInput, dragStart, startPos
	topBar.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = mainFrame.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
				end
			end)
		end
	end)
	topBar.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			dragInput = input
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if input == dragInput and dragging then
			local delta = input.Position - dragStart
			mainFrame.Position = UDim2.new(
				startPos.X.Scale,
				startPos.X.Offset + delta.X,
				startPos.Y.Scale,
				startPos.Y.Offset + delta.Y
			)
		end
	end)
end

local bodyFrame = Instance.new("Frame")
bodyFrame.Name = "BodyFrame"
bodyFrame.Size = UDim2.new(1, 0, 1, -TOP_H)
bodyFrame.Position = UDim2.new(0, 0, 0, TOP_H)
bodyFrame.BackgroundTransparency = 1
bodyFrame.Parent = mainFrame

local minimized = false
minBtn.MouseButton1Click:Connect(function()
	minimized = not minimized
	bodyFrame.Visible = not minimized
	mainFrame.Size = minimized and UDim2.new(0, WIN_W, 0, TOP_H) or UDim2.new(0, WIN_W, 0, WIN_H)
end)

closeBtn.MouseButton1Click:Connect(function()
	terminateSystem()
end)

local sidebar = Instance.new("Frame")
sidebar.Name = "Sidebar"
sidebar.Size = UDim2.new(0, SIDE_W, 1, 0)
sidebar.BackgroundColor3 = C_SIDEBAR_BG
sidebar.BorderSizePixel = 0
sidebar.Parent = bodyFrame

local sidebarDivider = Instance.new("Frame")
sidebarDivider.Size = UDim2.new(0, 1, 1, 0)
sidebarDivider.Position = UDim2.new(1, -1, 0, 0)
sidebarDivider.BackgroundColor3 = C_BORDER
sidebarDivider.BorderSizePixel = 0
sidebar.Parent = bodyFrame

local gearHolder = Instance.new("Frame")
gearHolder.Name = "SettingsGear"
gearHolder.Size = UDim2.new(0, 16, 0, 16)
gearHolder.Position = UDim2.new(0, 7, 1, -21)
gearHolder.BackgroundTransparency = 1
gearHolder.Parent = sidebar

local gearRing = Instance.new("Frame")
gearRing.Size = UDim2.new(0, 11, 0, 11)
gearRing.Position = UDim2.new(0.5, -5.5, 0.5, -5.5)
gearRing.BackgroundColor3 = C_MUTED
gearRing.BorderSizePixel = 0
gearRing.Parent = gearHolder

local gearRingCorner = Instance.new("UICorner")
gearRingCorner.CornerRadius = UDim.new(1, 0)
gearRingCorner.Parent = gearRing

local gearHole = Instance.new("Frame")
gearHole.Size = UDim2.new(0, 4.5, 0, 4.5)
gearHole.Position = UDim2.new(0.5, -2.25, 0.5, -2.25)
gearHole.BackgroundColor3 = C_SIDEBAR_BG
gearHole.BorderSizePixel = 0
gearHole.Parent = gearRing

local gearHoleCorner = Instance.new("UICorner")
gearHoleCorner.CornerRadius = UDim.new(1, 0)
gearHoleCorner.Parent = gearHole

for deg = 0, 315, 45 do
	local tooth = Instance.new("Frame")
	tooth.Size = UDim2.new(0, 2.2, 0, 14.5)
	tooth.Position = UDim2.new(0.5, -1.1, 0.5, -7.25)
	tooth.BackgroundColor3 = C_MUTED
	tooth.BorderSizePixel = 0
	tooth.Rotation = deg
	tooth.ZIndex = gearRing.ZIndex - 1
	tooth.Parent = gearHolder
end

local contentArea = Instance.new("Frame")
contentArea.Name = "ContentArea"
contentArea.Size = UDim2.new(1, -SIDE_W, 1, 0)
contentArea.Position = UDim2.new(0, SIDE_W, 0, 0)
contentArea.BackgroundColor3 = C_CONTENT_BG
contentArea.BorderSizePixel = 0
contentArea.Parent = bodyFrame

local pages = {}
local navButtons = {}
local navStrokes = {}

local function createPage(name)
	local sf = Instance.new("ScrollingFrame")
	sf.Name = name .. "Page"
	sf.Size = UDim2.new(1, -12, 1, -8)
	sf.Position = UDim2.new(0, 6, 0, 4)
	sf.BackgroundTransparency = 1
	sf.BorderSizePixel = 0
	sf.ScrollBarThickness = 2
	sf.ScrollBarImageColor3 = C_BORDER_BRIGHT
	sf.CanvasSize = UDim2.new(0, 0, 0, 0)
	sf.AutomaticCanvasSize = Enum.AutomaticSize.Y
	sf.Visible = false
	sf.Parent = contentArea

	local list = Instance.new("UIListLayout")
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, 3.5)
	list.Parent = sf

	pages[name] = sf
	return sf
end

local function selectTab(name)
	for tabName, page in pairs(pages) do
		page.Visible = (tabName == name)
	end
	for tabName, btn in pairs(navButtons) do
		local active = (tabName == name)
		btn.TextColor3 = active and C_CYAN or C_WHITE
		navStrokes[tabName].Enabled = active
	end
	if name == "Event" then
		refreshAdventDayParagraph()
	end
end

local tabList = {"Menu", "Farm", "Event", "Info", "Avatar", "Teleport"}
for i, tabName in ipairs(tabList) do
	local btn = Instance.new("TextButton")
	btn.Name = tabName .. "Tab"
	btn.Size = UDim2.new(1, -14, 0, 22)
	btn.Position = UDim2.new(0, 7, 0, 4 + (i - 1) * 25)
	btn.BackgroundColor3 = C_SIDEBAR_BG
	btn.BackgroundTransparency = 1
	btn.Text = tabName
	btn.TextColor3 = (tabName == "Farm") and C_CYAN or C_WHITE
	btn.TextSize = 11.5
	btn.Font = Enum.Font.GothamMedium
	btn.Parent = sidebar

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 4)
	corner.Parent = btn

	local stroke = Instance.new("UIStroke")
	stroke.Color = C_BORDER
	stroke.Thickness = 1
	stroke.Enabled = (tabName == "Farm")
	stroke.Parent = btn

	navButtons[tabName] = btn
	navStrokes[tabName] = stroke
	createPage(tabName)

	btn.MouseButton1Click:Connect(function()
		selectTab(tabName)
	end)
end

local function addRowStroke(frame)
	local stroke = Instance.new("UIStroke")
	stroke.Color = C_BORDER
	stroke.Thickness = 1
	stroke.Parent = frame
	return stroke
end

local function createSectionBanner(parent, titleText, order)
	local box = Instance.new("Frame")
	box.Name = titleText .. "Section"
	box.Size = UDim2.new(1, 0, 0, 25)
	box.BackgroundColor3 = C_CARD_BG
	box.BorderSizePixel = 0
	box.LayoutOrder = order
	box.Parent = parent

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 4)
	corner.Parent = box
	addRowStroke(box)

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, -16, 1, 0)
	label.Position = UDim2.new(0, 8, 0, 0)
	label.BackgroundTransparency = 1
	label.Text = titleText
	label.TextColor3 = C_CYAN
	label.TextSize = 11.5
	label.Font = Enum.Font.GothamMedium
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = box

	return box
end

local function createInfoTextCard(parent, textValue, order, valueColor)
	local box = Instance.new("Frame")
	box.Name = "InfoTextCard_" .. tostring(order)
	box.Size = UDim2.new(1, 0, 0, 22)
	box.BackgroundColor3 = C_CARD_BG
	box.BorderSizePixel = 0
	box.LayoutOrder = order
	box.Parent = parent

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 4)
	corner.Parent = box
	addRowStroke(box)

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, -16, 1, 0)
	label.Position = UDim2.new(0, 8, 0, 0)
	label.BackgroundTransparency = 1
	label.Text = tostring(textValue)
	label.TextColor3 = valueColor or C_WHITE
	label.TextSize = 11
	label.Font = Enum.Font.Gotham
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextTruncate = Enum.TextTruncate.AtEnd
	label.Parent = box

	return label
end

local function createParagraphCard(parent, textValue, order, valueColor)
	local box = Instance.new("Frame")
	box.Name = "ParagraphCard_" .. tostring(order)
	box.Size = UDim2.new(1, 0, 0, 38)
	box.BackgroundColor3 = C_CARD_BG
	box.BorderSizePixel = 0
	box.LayoutOrder = order
	box.Parent = parent

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 4)
	corner.Parent = box
	addRowStroke(box)

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, -16, 1, -8)
	label.Position = UDim2.new(0, 8, 0, 4)
	label.BackgroundTransparency = 1
	label.Text = tostring(textValue)
	label.TextColor3 = valueColor or C_WHITE
	label.TextSize = 11
	label.Font = Enum.Font.Gotham
	label.TextWrapped = true
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextYAlignment = Enum.TextYAlignment.Center
	label.Parent = box

	return label
end

local function createDots(parent)
	local holder = Instance.new("Frame")
	holder.Name = "Dots"
	holder.Size = UDim2.new(0, 10, 0, 16)
	holder.Position = UDim2.new(1, -13, 0.5, -8)
	holder.BackgroundTransparency = 1
	holder.Parent = parent

	for idx = 0, 2 do
		local d = Instance.new("Frame")
		d.Size = UDim2.new(0, 2.2, 0, 2.2)
		d.Position = UDim2.new(0.5, -1.1, 0, 2 + idx * 4.5)
		d.BackgroundColor3 = C_MUTED
		d.BorderSizePixel = 0
		d.Parent = holder

		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(1, 0)
		c.Parent = d
	end

	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(1, 0, 1, 0)
	btn.BackgroundTransparency = 1
	btn.Text = ""
	btn.Parent = holder

	return btn
end

local function createListLines(parent)
	local holder = Instance.new("Frame")
	holder.Name = "ListIcon"
	holder.Size = UDim2.new(0, 13, 0, 10)
	holder.Position = UDim2.new(0, 9, 0.5, -5)
	holder.BackgroundTransparency = 1
	holder.Parent = parent

	for r = 0, 2 do
		local line = Instance.new("Frame")
		line.Size = UDim2.new(1, 0, 0, 1.6)
		line.Position = UDim2.new(0, 0, 0, 0.5 + r * 3.5)
		line.BackgroundColor3 = C_MUTED
		line.BorderSizePixel = 0
		line.Parent = holder

		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(1, 0)
		c.Parent = line
	end
end

local function createCircleToggle(parent, text, order, defaultOn, callback)
	local enabled = (defaultOn == true)

	local row = Instance.new("Frame")
	row.Name = text .. "Row"
	row.Size = UDim2.new(1, 0, 0, 25.5)
	row.BackgroundColor3 = C_CARD_BG
	row.BorderSizePixel = 0
	row.LayoutOrder = order
	row.Parent = parent

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 4)
	corner.Parent = row
	addRowStroke(row)

	local ring = Instance.new("Frame")
	ring.Name = "CircleRing"
	ring.Size = UDim2.new(0, 13.5, 0, 13.5)
	ring.Position = UDim2.new(0, 8.5, 0.5, -6.75)
	ring.BackgroundColor3 = C_CARD_BG
	ring.BorderSizePixel = 0
	ring.Parent = row

	local ringCorner = Instance.new("UICorner")
	ringCorner.CornerRadius = UDim.new(1, 0)
	ringCorner.Parent = ring

	local ringStroke = Instance.new("UIStroke")
	ringStroke.Color = C_BORDER_BRIGHT
	ringStroke.Thickness = 1.4
	ringStroke.Parent = ring

	local innerDot = Instance.new("Frame")
	innerDot.Name = "InnerDot"
	innerDot.Size = UDim2.new(0, 7, 0, 7)
	innerDot.Position = UDim2.new(0.5, -3.5, 0.5, -3.5)
	innerDot.BackgroundColor3 = C_ACTIVE_FILL
	innerDot.BorderSizePixel = 0
	innerDot.Visible = enabled
	innerDot.Parent = ring

	local dotCorner = Instance.new("UICorner")
	dotCorner.CornerRadius = UDim.new(1, 0)
	dotCorner.Parent = innerDot

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, -50, 1, 0)
	label.Position = UDim2.new(0, 28, 0, 0)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextColor3 = C_WHITE
	label.TextSize = 11.5
	label.Font = Enum.Font.Gotham
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = row

	local hit = Instance.new("TextButton")
	hit.Size = UDim2.new(1, -20, 1, 0)
	hit.BackgroundTransparency = 1
	hit.Text = ""
	hit.Parent = row

	local function refresh()
		innerDot.Visible = enabled
		ringStroke.Color = enabled and C_CYAN or C_BORDER_BRIGHT
	end

	hit.MouseEnter:Connect(function()
		row.BackgroundColor3 = C_CARD_HOVER
	end)
	hit.MouseLeave:Connect(function()
		row.BackgroundColor3 = C_CARD_BG
	end)
	hit.MouseButton1Click:Connect(function()
		enabled = not enabled
		refresh()
		if type(callback) == "function" then
			safeCall(callback, enabled)
		end
	end)

	local dotsBtn = createDots(row)

	return {
		Row = row,
		DotsButton = dotsBtn,
		GetState = function() return enabled end,
		SetState = function(v)
			enabled = (v == true)
			refresh()
		end
	}
end

local function createListAction(parent, text, order, onClick)
	local row = Instance.new("Frame")
	row.Name = text .. "Row"
	row.Size = UDim2.new(1, 0, 0, 25.5)
	row.BackgroundColor3 = C_CARD_BG
	row.BorderSizePixel = 0
	row.LayoutOrder = order
	row.Parent = parent

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 4)
	corner.Parent = row
	addRowStroke(row)

	createListLines(row)

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, -50, 1, 0)
	label.Position = UDim2.new(0, 28, 0, 0)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextColor3 = C_WHITE
	label.TextSize = 11.5
	label.Font = Enum.Font.Gotham
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = row

	local hit = Instance.new("TextButton")
	hit.Size = UDim2.new(1, -20, 1, 0)
	hit.BackgroundTransparency = 1
	hit.Text = ""
	hit.Parent = row

	hit.MouseEnter:Connect(function()
		row.BackgroundColor3 = C_CARD_HOVER
	end)
	hit.MouseLeave:Connect(function()
		row.BackgroundColor3 = C_CARD_BG
	end)
	if type(onClick) == "function" then
		hit.MouseButton1Click:Connect(function()
			safeCall(onClick)
		end)
	end

	local dotsBtn = createDots(row)

	return {
		Row = row,
		DotsButton = dotsBtn,
		SetText = function(newText)
			label.Text = tostring(newText)
		end
	}
end

-- Populate Farm tab
local farmPage = pages["Farm"]
createSectionBanner(farmPage, "Baby Farm", 1)
createCircleToggle(farmPage, "Baby Farm", 2, false, function(state)
	babyFarmEnabled = state
	setBabyTeamSelection(state)
	print("Baby Farm:", state)
	if not petFarmEnabled and not babyFarmEnabled then
		completedActiveTask = true
		isProcessingTask = false
		taskStartedClock = 0
		currentActiveTaskKey = nil
		currentActiveAilment = nil
		exitBabyFurniture()
		stopWalkRoutine()
		clearAllPlatforms()
		clearHouseUI()
		safeInvokeRemote(RouterClient, "PetAPI/ExitFurnitureUseStates")
	end
end)
createSectionBanner(farmPage, "Pet Farm", 3)
createListAction(farmPage, "Pets List", 4, function()
	local petsTable = getPetsTable()
	local activePetEntry = findPetEntry(petsTable, SelectedPetUniqueId)
	local activePetModel = getPetModel(SelectedPetUniqueId)
	print("Equipped pets count:", #petsTable)
	if activePetEntry then
		print("Target pet kind:", activePetEntry.kind, "| unique:", activePetEntry.unique)
	else
		print("Target pet entry: nil")
	end
	print("Resolved pet model:", safeGetFullName(activePetModel))
end)
createCircleToggle(farmPage, "Pet Farm", 5, false, function(state)
	setPetFarmActive(state)
end)
createCircleToggle(farmPage, "Change pet when full grown", 6, false, function(state)
	print("Change pet when full grown:", state)
end)
createCircleToggle(farmPage, "Lure Maintenance", 7, false, function(state)
	LURE_CONFIG.AutoLureEnabled = state
	lureAccum = 0
	print("Lure Maintenance:", state)
end)

-- Populate Event tab
local eventPage = pages["Event"]
createSectionBanner(eventPage, "Winter 2026 Advent", 1)
adventDayParagraphLabel = createParagraphCard(eventPage, formatAdventDaySummary(), 2, C_WHITE)
createCircleToggle(eventPage, "Auto Advent Calendar", 3, false, function(state)
	autoAdventEnabled = state
	print("[2026 Advent Background Claim]:", autoAdventEnabled and "ENABLED" or "DISABLED")
	if autoAdventEnabled then
		startAdventEnforcer()
	else
		stopAdventEnforcer()
	end
end)

-- Populate Info tab
local infoPage = pages["Info"]
local infoOrder = 1
createSectionBanner(infoPage, "Information", infoOrder)
infoOrder += 1
createInfoTextCard(infoPage, "This script is Ran By: " .. LocalPlayer.Name .. " (" .. LocalPlayer.DisplayName .. ")", infoOrder, C_WHITE)
infoOrder += 1
createInfoTextCard(infoPage, string.format("Sync Modules Uptime: %.3fs (%d modules via Fsys.load)", moduleSyncElapsedSec, #loadedModuleNames), infoOrder, C_CYAN)
infoOrder += 1
createInfoTextCard(infoPage, "Location: get_location_fn_via_gc() -> set_location_async", infoOrder, C_MUTED)
infoOrder += 1
createSectionBanner(infoPage, "Loaded Modules (" .. tostring(#loadedModuleNames) .. ")", infoOrder)
infoOrder += 1
for idx, modName in ipairs(loadedModuleNames) do
	createInfoTextCard(infoPage, string.format("%d. %s", idx, modName), infoOrder, C_WHITE)
	infoOrder += 1
end

-- Populate other tabs
createSectionBanner(pages["Menu"], "Menu", 1)
createListAction(pages["Menu"], "General", 2, function() end)

createSectionBanner(pages["Avatar"], "Avatar", 1)
createInfoTextCard(pages["Avatar"], "Anti-AFK: Active automatically in background", 2, C_CYAN)

local teleportPage = pages["Teleport"]
createSectionBanner(teleportPage, "Teleport", 1)
createListAction(teleportPage, "Main Map", 2, function()
	teleportMainMapToCampsiteThenHousing()
end)
local countdownSettingRow = createListAction(
	teleportPage,
	"Area Countdown: " .. tostring(areaLocationCountdownSec) .. "s",
	3,
	function()
		areaCountdownIndex += 1
		if areaCountdownIndex > #areaCountdownChoices then
			areaCountdownIndex = 1
		end
		areaLocationCountdownSec = areaCountdownChoices[areaCountdownIndex]
		countdownSettingRow.SetText("Area Countdown: " .. tostring(areaLocationCountdownSec) .. "s")
		print("[Teleport] Area countdown set to:", areaLocationCountdownSec .. "s")
	end
)

selectTab("Farm")
