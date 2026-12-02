local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local FsysModule = ReplicatedStorage:WaitForChild("Fsys", 10)
local Fsys = FsysModule and require(FsysModule).load or nil

local ClientData = Fsys and Fsys("ClientData") or nil
local InteriorsM = Fsys and Fsys("InteriorsM") or nil
local Router = Fsys and Fsys("RouterClient") or nil

-- Load LuresNet safely
local LuresNet = nil
if Fsys then
	local okFsys, fsysLures = pcall(function()
		return Fsys("new:LuresNet")
	end)
	if okFsys and fsysLures then
		LuresNet = fsysLures
	end
end

if not LuresNet then
	for _, obj in ipairs(ReplicatedStorage:GetDescendants()) do
		if obj.Name == "LuresNet" and obj:IsA("ModuleScript") then
			local okReq, reqMod = pcall(require, obj)
			if okReq and reqMod then
				LuresNet = reqMod
				break
			end
		end
	end
end

-- === CONFIGURATION ===
local CONFIG = {
	-- Lure settings
	AutoLureEnabled = true,
	DefaultBaitDuration = 7200,
	TargetBaitKind = "lightning_dimension_2026_cake_bait",
	LurePollInterval = 1.0,
	MaintenanceTimeout = 8,

	-- Advent 2026 settings
	AdventAutoClaim = true,
	ForceChristmasMap = true,
	TargetDest = "MainMap!Christmas",
	AdventCheckInterval = 0.25,
}

-- === STATE ===
local isManagingLure = false
local lureLockTimestamp = 0
local lureAccum = 0

local lastAdventCheck = 0
local lastAttemptedDoor = -1

-- === NATIVE ROBLOX UI (NO FLUENT) ===
local function createUI()
	local existing = PlayerGui:FindFirstChild("LureAndAdventUI")
	if existing then
		existing:Destroy()
	end

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "LureAndAdventUI"
	screenGui.ResetOnSpawn = false
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screenGui.Parent = PlayerGui

	local mainFrame = Instance.new("Frame")
	mainFrame.Name = "MainFrame"
	mainFrame.Size = UDim2.fromOffset(320, 345)
	mainFrame.Position = UDim2.new(0.03, 0, 0.2, 0)
	mainFrame.BackgroundColor3 = Color3.fromRGB(24, 26, 32)
	mainFrame.BorderSizePixel = 0
	mainFrame.Active = true
	mainFrame.Draggable = true
	mainFrame.Parent = screenGui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = mainFrame

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(55, 60, 75)
	stroke.Thickness = 1
	stroke.Parent = mainFrame

	local titleLabel = Instance.new("TextLabel")
	titleLabel.Size = UDim2.new(1, -20, 0, 34)
	titleLabel.Position = UDim2.fromOffset(10, 6)
	titleLabel.BackgroundTransparency = 1
	titleLabel.Text = "Lure & 2026 Advent Controller"
	titleLabel.TextColor3 = Color3.fromRGB(240, 244, 255)
	titleLabel.TextSize = 15
	titleLabel.Font = Enum.Font.GothamBold
	titleLabel.TextXAlignment = Enum.TextXAlignment.Left
	titleLabel.Parent = mainFrame

	local listHolder = Instance.new("Frame")
	listHolder.Size = UDim2.new(1, -20, 1, -46)
	listHolder.Position = UDim2.fromOffset(10, 42)
	listHolder.BackgroundTransparency = 1
	listHolder.Parent = mainFrame

	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = listHolder

	local function addParagraph(name, titleText, initialBody, order)
		local card = Instance.new("Frame")
		card.Name = name
		card.Size = UDim2.new(1, 0, 0, 66)
		card.BackgroundColor3 = Color3.fromRGB(34, 37, 46)
		card.BorderSizePixel = 0
		card.LayoutOrder = order
		card.Parent = listHolder

		local cardCorner = Instance.new("UICorner")
		cardCorner.CornerRadius = UDim.new(0, 8)
		cardCorner.Parent = card

		local heading = Instance.new("TextLabel")
		heading.Size = UDim2.new(1, -16, 0, 20)
		heading.Position = UDim2.fromOffset(8, 6)
		heading.BackgroundTransparency = 1
		heading.Text = titleText
		heading.TextColor3 = Color3.fromRGB(160, 195, 255)
		heading.TextSize = 12
		heading.Font = Enum.Font.GothamBold
		heading.TextXAlignment = Enum.TextXAlignment.Left
		heading.Parent = card

		local body = Instance.new("TextLabel")
		body.Size = UDim2.new(1, -16, 0, 34)
		body.Position = UDim2.fromOffset(8, 26)
		body.BackgroundTransparency = 1
		body.Text = initialBody
		body.TextColor3 = Color3.fromRGB(225, 228, 235)
		body.TextSize = 12
		body.Font = Enum.Font.Gotham
		body.TextWrapped = true
		body.TextXAlignment = Enum.TextXAlignment.Left
		body.TextYAlignment = Enum.TextYAlignment.Top
		body.Parent = card

		return body
	end

	local function addToggle(name, labelText, defaultState, order, onChanged)
		local row = Instance.new("Frame")
		row.Name = name
		row.Size = UDim2.new(1, 0, 0, 34)
		row.BackgroundColor3 = Color3.fromRGB(34, 37, 46)
		row.BorderSizePixel = 0
		row.LayoutOrder = order
		row.Parent = listHolder

		local rowCorner = Instance.new("UICorner")
		rowCorner.CornerRadius = UDim.new(0, 8)
		rowCorner.Parent = row

		local label = Instance.new("TextLabel")
		label.Size = UDim2.new(1, -74, 1, 0)
		label.Position = UDim2.fromOffset(10, 0)
		label.BackgroundTransparency = 1
		label.Text = labelText
		label.TextColor3 = Color3.fromRGB(235, 238, 245)
		label.TextSize = 12
		label.Font = Enum.Font.GothamMedium
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.Parent = row

		local btn = Instance.new("TextButton")
		btn.Size = UDim2.fromOffset(56, 22)
		btn.Position = UDim2.new(1, -64, 0.5, -11)
		btn.BorderSizePixel = 0
		btn.TextSize = 11
		btn.Font = Enum.Font.GothamBold
		btn.TextColor3 = Color3.fromRGB(255, 255, 255)
		btn.Parent = row

		local btnCorner = Instance.new("UICorner")
		btnCorner.CornerRadius = UDim.new(0, 6)
		btnCorner.Parent = btn

		local state = defaultState
		local function refreshVisual()
			if state then
				btn.Text = "ON"
				btn.BackgroundColor3 = Color3.fromRGB(46, 160, 95)
			else
				btn.Text = "OFF"
				btn.BackgroundColor3 = Color3.fromRGB(115, 55, 65)
			end
		end

		refreshVisual()
		btn.MouseButton1Click:Connect(function()
			state = not state
			refreshVisual()
			if onChanged then
				onChanged(state)
			end
		end)
	end

	local lureParagraph = addParagraph(
		"LureParagraph",
		"LURE STATUS",
		"Status: Idle\nTime Remaining: 0s",
		1
	)

	local adventParagraph = addParagraph(
		"AdventParagraph",
		"2026 ADVENT CALENDAR",
		"Current Day: --\nClaim State: Idle | Dest: --",
		2
	)

	addToggle("ToggleAutoLure", "Auto Lure", CONFIG.AutoLureEnabled, 3, function(val)
		CONFIG.AutoLureEnabled = val
	end)

	addToggle("ToggleAdventClaim", "Advent Auto-Claim", CONFIG.AdventAutoClaim, 4, function(val)
		CONFIG.AdventAutoClaim = val
	end)

	addToggle("ToggleChristmasMap", "Force Christmas Map", CONFIG.ForceChristmasMap, 5, function(val)
		CONFIG.ForceChristmasMap = val
	end)

	return {
		setLureText = function(statusText, timeText)
			lureParagraph.Text = string.format("Status: %s\nTime Remaining: %s", tostring(statusText), tostring(timeText))
		end,
		setAdventText = function(dayText, claimText, destText)
			adventParagraph.Text = string.format("Current Day: %s\nClaim State: %s | Dest: %s", tostring(dayText), tostring(claimText), tostring(destText))
		end,
	}
end

local UI = createUI()

-- === LURE HELPERS ===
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

local function findConfiguredBait()
	if not ClientData or type(ClientData.get) ~= "function" then
		return nil, nil
	end

	local inv = ClientData.get("inventory")
	local foodInventory = (type(inv) == "table" and type(inv.food) == "table") and inv.food or nil
	if not foodInventory then
		return nil, nil
	end

	local fallbackId, fallbackKind = nil, nil

	for uniqueId, itemData in pairs(foodInventory) do
		if type(itemData) == "table" then
			local kind = tostring(itemData.kind or itemData.id or "")
			if kind == CONFIG.TargetBaitKind then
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
		if (now - lureLockTimestamp) > CONFIG.MaintenanceTimeout then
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
				UI.setLureText("Claiming...", "0s")
				claimLure(rawLureKey, targetNetKey)
				task.wait(2.0)
			end

			if needsBait then
				UI.setLureText("Applying Bait...", "0s")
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
	if not CONFIG.AutoLureEnabled then
		UI.setLureText("Paused", "0s")
		return
	end

	local ok, err = pcall(function()
		local luresMap = getLuresMap()
		if not luresMap then
			UI.setLureText("Waiting for Lures Map...", "N/A")
			return
		end

		local lureKey, lureData = next(luresMap)
		if not lureKey or type(lureData) ~= "table" then
			UI.setLureText("Setting up BasicLure...", "0s")
			handleLureMaintenance("BasicLure", false, true)
			return
		end

		local currentTime = Workspace:GetServerTimeNow()
		local startTimestamp = lureData.lure_start_timestamp
		local finished = lureData.finished
		local baitKind = lureData.bait_kind
		local remainingSeconds = nil

		if type(startTimestamp) == "number" then
			remainingSeconds = (startTimestamp + CONFIG.DefaultBaitDuration) - currentTime
		end

		local timeStr = formatRemainingTime(remainingSeconds)
		local isExpired = (type(remainingSeconds) == "number" and remainingSeconds <= 0)
		local isFinishedState = (finished == true) or (lureData.reward ~= nil) or isExpired

		if isFinishedState then
			UI.setLureText("Ready to Claim", timeStr)
			handleLureMaintenance(lureKey, true, true)
		elseif type(baitKind) == "string" and baitKind ~= "" then
			UI.setLureText("Active (Baited)", timeStr)
		else
			UI.setLureText("Needs Bait", timeStr)
			handleLureMaintenance(lureKey, false, true)
		end
	end)

	if not ok then
		warn("[AutoLure] Loop error:", err)
	end
end

-- === 2026 ADVENT ENFORCER HELPERS ===
local function isDoorClaimed(manager, doorId)
	local claimed = manager and manager.rewards_claimed
	if type(claimed) ~= "table" then
		return false
	end
	return table.find(claimed, doorId) ~= nil or claimed[doorId] ~= nil
end

local function enforceDestination(destId)
	if not CONFIG.ForceChristmasMap then
		return
	end
	if destId == "housing" and InteriorsM and type(InteriorsM.enter_smooth) == "function" then
		pcall(function()
			InteriorsM.enter_smooth(CONFIG.TargetDest, "MainDoor", {})
		end)
	end
end

local function stepAdventEnforcer()
	if not ClientData or type(ClientData.get) ~= "function" then
		UI.setAdventText("--", "ClientData Missing", "--")
		return
	end

	local ok, err = pcall(function()
		local destId = tostring(ClientData.get("full_destination_id") or "Unknown")
		enforceDestination(destId)

		local cycle = ClientData.get("advent_calendar_cycle")
		local manager = ClientData.get("winter_2026_advent_manager")

		if type(cycle) ~= "table" then
			UI.setAdventText("None", "No Cycle", destId)
			return
		end

		local activeDoor = tonumber(cycle.identifier) or 0
		if activeDoor < 1 or activeDoor > 25 then
			UI.setAdventText(tostring(activeDoor), "Out of Range", destId)
			return
		end

		local claimed = isDoorClaimed(manager, activeDoor)
		local claimStatusText = claimed and "Claimed" or "Unclaimed"

		if CONFIG.AdventAutoClaim and not claimed and lastAttemptedDoor ~= activeDoor then
			lastAttemptedDoor = activeDoor
			claimStatusText = "Claiming..."

			local invokeOk, result = pcall(function()
				local remote = Router and Router.get("WinterEventAPI/AdventCalendarTryTakeReward")
				return remote and remote:InvokeServer(activeDoor)
			end)

			if invokeOk then
				claimStatusText = "Claimed"
				print("[+] CLAIM INVOKED FOR DOOR " .. activeDoor .. " | Response: " .. tostring(result))
			else
				claimStatusText = "Retry Needed"
				warn("[-] CLAIM FAILED: " .. tostring(result))
				lastAttemptedDoor = -1
			end
		elseif not CONFIG.AdventAutoClaim then
			claimStatusText = claimed and "Claimed" or "Paused"
		end

		UI.setAdventText("Day " .. tostring(activeDoor), claimStatusText, destId)
	end)

	if not ok then
		warn("[AdventEnforcer] Loop error:", err)
	end
end

-- === MAIN LOOP ===
RunService.Heartbeat:Connect(function(dt)
	local nowClock = os.clock()

	lureAccum += dt
	if lureAccum >= CONFIG.LurePollInterval then
		lureAccum = 0
		stepAutoLure()
	end

	if (nowClock - lastAdventCheck) >= CONFIG.AdventCheckInterval then
		lastAdventCheck = nowClock
		stepAdventEnforcer()
	end
end)
