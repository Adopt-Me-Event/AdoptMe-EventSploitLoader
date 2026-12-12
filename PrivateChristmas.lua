--!nonstrict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local CollectionService = game:GetService("CollectionService")
local TeleportService = game:GetService("TeleportService")
local TweenService = game:GetService("TweenService")
local PathfindingService = game:GetService("PathfindingService")
local HttpService = game:GetService("HttpService")
local GuiService = game:GetService("GuiService")

do
	local h = _G.__EventSploitPetFarm
	if type(h) == "table" and type(h.destroy) == "function" then
		pcall(h.destroy)
	end
end

local function resolveIconAsset(rawId)
	local idNum = tostring(rawId):match("%d+")
	if not idNum then
		return ""
	end

	local resolved = "rbxassetid://" .. idNum
	local ok, objs = pcall(function()
		return game:GetObjects("rbxassetid://" .. idNum)
	end)

	if ok and type(objs) == "table" and objs[1] then
		local inst = objs[1]
		if inst:IsA("Decal") and type(inst.Texture) == "string" and inst.Texture ~= "" then
			resolved = inst.Texture
		elseif (inst:IsA("ImageLabel") or inst:IsA("ImageButton")) and type(inst.Image) == "string" and inst.Image ~= "" then
			resolved = inst.Image
		end
		pcall(function()
			inst:Destroy()
		end)
	end

	return resolved
end

local localPlayer = Players.LocalPlayer
local initialIconId = 113987151801065

local App = {
	Players = Players,
	ReplicatedStorage = ReplicatedStorage,
	RunService = RunService,
	Workspace = Workspace,
	CollectionService = CollectionService,
	TeleportService = TeleportService,
	TweenService = TweenService,
	PathfindingService = PathfindingService,
	HttpService = HttpService,
	GuiService = GuiService,
	decalAssetId = initialIconId,
	iconUrl = resolveIconAsset(initialIconId),
	LocalPlayer = localPlayer,
	PlayerGui = localPlayer and localPlayer:FindFirstChildOfClass("PlayerGui") or nil,
	dead = false,
	conns = {},
	configName = "default",
	configFile = nil,
	farmSignalDirty = true,
	lastPrintedAction = "",
}

local isRunning = true
local function alive()
	return not App.dead and isRunning and App.LocalPlayer ~= nil and App.LocalPlayer.Parent ~= nil
end

local function getLP()
	if App.LocalPlayer and App.LocalPlayer.Parent then
		return App.LocalPlayer
	end
	local p = Players.LocalPlayer
	if not p then
		pcall(function()
			if not Players.LocalPlayer then
				Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
			end
			p = Players.LocalPlayer
		end)
	end
	App.LocalPlayer = p
	return p
end

local function getPG()
	if App.PlayerGui and App.PlayerGui.Parent then
		return App.PlayerGui
	end
	local lp = getLP()
	if not lp then
		return nil
	end
	App.PlayerGui = lp:FindFirstChildOfClass("PlayerGui") or lp:FindFirstChild("PlayerGui") or lp:WaitForChild("PlayerGui", 10)
	return App.PlayerGui
end

local function track(c)
	App.conns[#App.conns + 1] = c
	return c
end

local function num(t)
	return math.max(0, math.floor(tonumber(t) or 0))
end

local function safeClipboard(text)
	if typeof(setclipboard) == "function" then
		pcall(setclipboard, text)
		return true
	elseif typeof(toclipboard) == "function" then
		pcall(toclipboard, text)
		return true
	end
	return false
end

local WindUI = loadstring(game:HttpGet("https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"))()

local Window = WindUI:CreateWindow({
	Title = "EventSploit",
	Icon = App.iconUrl,
	Author = "v2.8.0.10",
	Folder = "EventSploit_WindUI",
	Size = UDim2.fromOffset(620, 500),
	Theme = "Dark",
	HidePanelBackground = false,
	NewElements = false,
	User = {
		Enabled = true,
		Anonymous = false,
		Callback = function()
			local playerName = App.LocalPlayer and App.LocalPlayer.Name or "Player"
			WindUI:Notify({ Title = "User Profile", Content = "Logged in as " .. playerName, Duration = 3 })
		end,
	},
	Acrylic = false,
	HideSearchBar = false,
	SideBarWidth = 205,
	OpenButton = {
		Title = "Open EventSploit",
		CornerRadius = UDim.new(1, 0),
		StrokeThickness = 3,
		Enabled = true,
		OnlyMobile = false,
		Color = ColorSequence.new(Color3.fromHex("#30FF6A"), Color3.fromHex("#e7ff2f")),
	},
})

if Window.User and typeof(Window.User.SetAnonymous) == "function" then
	pcall(function()
		Window.User:SetAnonymous(false)
	end)
end

if typeof(Window.SetIconSize) == "function" then
	pcall(function()
		Window:SetIconSize(48)
	end)
end

Window:Tag({ Title = "v2.8.0.10", Color = Color3.fromHex("#30ff6a") })
Window:Tag({ Title = "EventSploit", Color = Color3.fromHex("#315dff") })
local TimeTag = Window:Tag({ Title = "--:--", Radius = 0, Color = Color3.fromHex("#FF0F7B") })

Window:CreateTopbarButton("theme-switcher", "moon", function()
	local nextTheme = WindUI:GetCurrentTheme() == "Dark" and "Light" or "Dark"
	WindUI:SetTheme(nextTheme)
	WindUI:Notify({ Title = "Theme Changed", Content = "Current theme: " .. WindUI:GetCurrentTheme(), Duration = 2 })
end, 990)

-- ================================================================================================
-- CONFIG, CONSTANTS & STATE
-- ================================================================================================
local C = {
	BabyFarm = false, PetFarm = false, HatchEggs = false, HomeTasks = true, SaveSettings = true,
	FarmKinds = {}, TpPause = true,
	AutoPen = false, PenClaim = true, PenEggs = false, PenPriority = {}, PenExclude = {},
	Potion = false, PotionTypes = { "Age-Up Potion", "Tiny Age Potion" }, PotionOnly = "All pets",
	PotionTarget = "Farm pet", PotionKinds = {},
	Neon = false, Mega = false, NeonKinds = {},
	ReleaseAuto = false, ReleaseBy = "Rarity", ReleaseRarities = {}, ReleaseKinds = {},
	ReleaseVersions = { "Regular" }, ReleaseAges = {}, ReleaseKeep = 0, ReleaseKeepFR = true,
	PayTo = "", PayAmount = 0, PayAuto = false, PayKeep = 0,
	TradeTo = "", TradeKind = nil, TradeVersion = "Any", TradePer = 1, TradeTimes = 1, TradeOff = false,
	NoPopups = true, PrefBuy = false, PrefMax = 250,
	HidePlayers = true,
	ShopCategory = "All", ShopSearch = "", ShopItem = nil, ShopAmount = 1,
	ShopAuto = false, ShopMax = false, KeepBucks = 0,
	ShopSort = "Cheapest first", ShopAffordable = false,
	BuyEgg = nil, AutoBuyEggs = false,
	PetCount = "2 pets", Pet1 = "Auto", Pet2 = "Auto",
	PetOrder = "Youngest first", PetKind = "Any", PetVersion = "Any pet", StickyPet = true,
	WhenGrown = "Switch to the next pet", PriorityTypes = {},
	PetFood = "Food items first", HatchList = {}, HatchCount = 0,
	Delay = 0.25, AutoBuyFood = true, Skip = {}, TaskFloor = true, AntiAFK = true,
	Glide = false, GlideSpeed = 160, AutoRejoin = false, AutoReconnect = false,
	BucksPotion = false, AgingPotion = false,
}

local Const = {
	AgeName = { "Newborn", "Junior", "Pre-Teen", "Teen", "Post-Teen", "Full Grown" },
	RarityRank = { common = 1, uncommon = 2, rare = 3, ultra_rare = 4, legendary = 5 },
	Potions = {
		{ id = "pet_age_potion",                    label = "Age-Up Potion",        kind = "age" },
		{ id = "tiny_pet_age_potion",               label = "Tiny Age Potion",      kind = "age" },
		{ id = "super_age_potion",                  label = "Super Age-Up Potion",  kind = "age", rareOnly = true },
		{ id = "pet_bonus_bucks_potion",            label = "Bonus Bucks Potion",   kind = "boost", flag = "bucks" },
		{ id = "pet_bonus_aging_potion",            label = "Bonus Aging Potion",   kind = "boost", flag = "aging" },
		{ id = "pet_instant_hatch_potion",          label = "Instant Hatch Potion", kind = "egg" },
		{ id = "pet_flying_potion",                 label = "Fly-A-Pet Potion",     kind = "fly" },
		{ id = "pet_riding_potion",                 label = "Ride-A-Pet Potion",    kind = "ride" },
	},
	Order = {
		"mystery", "hungry", "thirsty", "sick", "sleepy", "dirty", "toilet", "play", "walk", "ride",
		"pet_me", "school", "pizza_party", "salon", "cat_cafe", "beach_party", "bored", "camping",
	},
	Unsupported = {
		at_work = "a themed-event job, no place to do it",
		party_zone = "admin event only",
	},
	Area = {
		school      = { dest = "School",    anchor = "school", usePlatform = true, room = { sleepy = true, hungry = true, thirsty = true } },
		salon       = { dest = "Salon",     anchor = "salon",  usePlatform = true, room = { sleepy = true, hungry = true, thirsty = true } },
		pizza_party = { dest = "PizzaShop", anchor = "pizza",  usePlatform = true, room = { hungry = true, thirsty = true } },
		cat_cafe    = { dest = "CatCafe",   anchor = "cafe",   usePlatform = true, room = { sleepy = true, hungry = true, thirsty = true } },
		beach_party = { dest = "MainMap",   anchor = "beach",  usePlatform = true },
		bored       = { dest = "MainMap",   anchor = "bored",  usePlatform = true },
		camping     = { dest = "MainMap",   anchor = "camp",   usePlatform = true, room = { sleepy = true } },
	},
	AnchorPath = {
		beach  = { "Beach", "BeachPartyAilmentTarget" },
		bored  = { "Park", "BoredAilmentTarget" },
		camp   = { "Campsite", "CampsiteOrigin" },
		school = { "School", "MainDoor" },
		salon  = { "Salon", "MainDoor" },
		pizza  = { "PizzaShop", "MainDoor" },
		cafe   = { "CatCafe", "MainDoor" },
	},
	AnchorFallback = {
		beach  = Vector3.new(-670.98, 34.04, -1413.08),
		bored  = Vector3.new(-401.63, 27.92, -1760.05),
		camp   = Vector3.new(-18.44, 33.79, -1046.01),
		school = Vector3.new(-286.00, 35.00, -1520.00),
		salon  = Vector3.new(-355.00, 35.00, -1680.00),
		pizza  = Vector3.new(-180.00, 35.00, -1480.00),
		cafe   = Vector3.new(-240.00, 35.00, -1610.00),
	},
	Places = {
		sleepy  = { "Nursery", "MainMap", "housing" },
		dirty   = { "housing" },
		toilet  = { "MainMap", "Neighborhood", "housing" },
		sick    = { "Hospital" },
		hungry  = { "PetShop", "Nursery", "CatCafe", "PizzaShop" },
		thirsty = { "PetShop", "Nursery", "CatCafe", "PizzaShop" },
	},
	HomeKind = {
		hungry  = { kind = "ailments_refresh_2024_cheap_food_bowl",  name = "Cheap Food Bowl",  petsOnly = true },
		thirsty = { kind = "ailments_refresh_2024_cheap_water_bowl", name = "Cheap Water Bowl", petsOnly = true },
		sleepy  = { kind = "basiccrib",                             name = "Basic Crib" },
		dirty   = { kind = "cheapbathtub",                          name = "Cheap Bathtub" },
		toilet  = { kind = "ailments_refresh_2024_litter_box",      name = "Litter Box",       petsOnly = true },
	},
	FloorGray = Color3.fromRGB(118, 120, 126),
	FloorTile = 2048,
	FloorGrid = 5,
	FloorTop = 90,
	MapCenter = Vector3.new(-1260, 0, -1545),
	Rank = {},
}
for i, k in ipairs(Const.Order) do Const.Rank[k] = i end

local uiQueue = {}
local function ui(fn) uiQueue[#uiQueue + 1] = fn end
track(App.RunService.Heartbeat:Connect(function()
	if #uiQueue == 0 then return end
	local batch = uiQueue; uiQueue = {}
	for _, fn in ipairs(batch) do pcall(fn) end
end))

local S = {
	status = "Idle", babyDone = 0, petDone = 0, potions = 0, neons = 0, megas = 0,
	bought = 0, eggsBought = 0, hatched = 0, released = 0, paid = 0, log = {}, ageUps = 0, grown = 0,
	start = os.clock(), statusAt = os.clock(), moneyTally = {}, potTally = {},
	perfMode = false, perfDetails = "EventSploit Pet Farm\n▶ Idle  (0 s)\nBaby · at home · $0\n0m 00s | 0 tasks\n+$0 bucks this session\n+0 Age-Up potions this session",
	backoff = {}, streak = {}, anchorCache = {}, foodTaken = {}, refusedFood = {}, buyingFood = false,
	slots = {},
}
_G.EventSploitPetFarmState = S

local UI = {
	flags = {}, recent = {}, paused = false, profileName = "", budget = 0,
	reservedBucks = 0, favorites = {}, protectedPets = {}, petMarksReady = false,
	privacy = false, transparency = 0, notices = {}, refs = {}, perfGui = nil, perfLabel = nil,
	renderingChanged = false,
}
local Booted = { ready = false }

local function setDesc(ref, txt)
	if not ref then return end
	pcall(function()
		if type(ref.SetDesc) == "function" then ref:SetDesc(txt)
		elseif type(ref.Set) == "function" then ref:Set({ Desc = txt, Content = txt }) end
	end)
end

local function log(msg)
	local line = os.date("%H:%M:%S ") .. tostring(msg)
	table.insert(S.log, 1, line)
	if #S.log > 120 then table.remove(S.log) end
	print("[EventSploit]", line)
	ui(function()
		if UI.refs.PLog then setDesc(UI.refs.PLog, #S.log > 0 and table.concat(S.log, "\n", 1, math.min(12, #S.log)) or "—") end
	end)
end

local function farmTrace(msg)
	local text = tostring(msg)
	if text ~= App.lastPrintedAction then
		App.lastPrintedAction = text
		log("[Farm] " .. text)
	end
end

local function setStatus(msg)
	local s = tostring(msg)
	if s ~= S.status then
		S.statusAt = os.clock()
		S.status = s
		farmTrace(s)
	end
end

local Lock = { held = false, byWorker = false }
function Lock:run(fn)
	while self.held and alive() do task.wait(0.2) end
	if not alive() then return false end
	self.held = true; self.byWorker = false
	local ok, err = pcall(fn)
	self.held = false
	if not ok then log("error: " .. tostring(err)) end
	return ok
end

-- ================================================================================================
-- GAME LAYER (ROUTERCLIENT FIRST)
-- ================================================================================================
local G = { ready = false, TS = App.TweenService, PFS = App.PathfindingService }
function G.asGame(fn, ...)
	local args = table.pack(...); local res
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
	local fsysMod = App.ReplicatedStorage:WaitForChild("Fsys", 15)
	if not fsysMod then error("Fsys not found") end
	local load = require(fsysMod).load
	G.load = load
	G.RouterClient = select(2, pcall(load, "RouterClient"))
	G.CD = select(2, pcall(load, "ClientData"))
	G.IM = select(2, pcall(load, "InteriorsM"))
	G.FMT = select(2, pcall(load, "FurnitureModelTracker"))
	G.EP = select(2, pcall(load, "EquippedPets"))
	G.IDB = select(2, pcall(load, "InventoryDB"))
	G.FDB = select(2, pcall(load, "FurnitureDB"))
	G.Pots = select(2, pcall(load, "PetPotionEffectsDB"))
	G.Lock = select(2, pcall(load, "BackpackLockTracker"))
	G.UIM = select(2, pcall(load, "UIManager"))
	G.CWC = select(2, pcall(load, "CharWrapperClient"))
	local E = select(2, pcall(load, "AdoptMeEnums/PetEntities/PetObjectCreatorType"))
	G.FOOD = (type(E) == "table" and E.PetFood) or "__Enum_PetObjectCreatorType_2"
	G.TOY = (type(E) == "table" and E.DroppableToy) or "__Enum_PetObjectCreatorType_1"
	G.AFH = select(2, pcall(function() return require(App.ReplicatedStorage.new.modules.Ailments.Helpers.AilmentsFurnitureHelper) end))
	G.ADB = select(2, pcall(function() return require(App.ReplicatedStorage.new.modules.Ailments.AilmentsDB) end))
	G.AC = select(2, pcall(function() return require(App.ReplicatedStorage.new.modules.Ailments.AilmentsClient) end))
	G.PRC = select(2, pcall(function() return require(App.ReplicatedStorage.new.modules.PetRecycler.PetRecyclerCalculator) end))
	G.TLH = select(2, pcall(load, "TradeLicenseHelper"))
	G.HouseClient = select(2, pcall(load, "HouseClient"))
	G.FP = select(2, pcall(load, "FurniturePlacer"))
	G.DL = select(2, pcall(load, "DownloadClient"))
	G.PIH = select(2, pcall(function() return require(App.ReplicatedStorage.new.modules.Ailments.Helpers.PreferenceItemHelper) end))
	G.RMH = select(2, pcall(load, "ResourceMultiplierHelper"))
	local okH, hotMod = pcall(function() return require(App.ReplicatedStorage.new.modules.HotspotsByInterior) end)
	if okH and hotMod and type(hotMod.get_client) == "function" then
		local okW, hot = pcall(function() return hotMod.get_client():await() end)
		G.Hot = (okW and type(hot) == "table") and hot or { ailments = {}, items = {} }
	else
		G.Hot = { ailments = {}, items = {} }
	end
	G.API = App.ReplicatedStorage:FindFirstChild("API")
	G.ready = true
end

local function bindAilmentSignals()
	local function markDirty(reason)
		App.farmSignalDirty = true
		farmTrace("Signal: " .. tostring(reason))
	end
	pcall(function()
		if G.AC then
			if type(G.AC.get_ailment_created_signal) == "function" then
				local s = G.AC.get_ailment_created_signal()
				if s and type(s.Connect) == "function" then track(s:Connect(function() markDirty("Pet ailment created") end)) end
			end
			if type(G.AC.get_ailment_completed_signal) == "function" then
				local s = G.AC.get_ailment_completed_signal()
				if s and type(s.Connect) == "function" then track(s:Connect(function() markDirty("Pet ailment completed") end)) end
			end
			if type(G.AC.get_baby_ailment_completed_signal) == "function" then
				local s = G.AC.get_baby_ailment_completed_signal()
				if s and type(s.Connect) == "function" then track(s:Connect(function() markDirty("Baby ailment completed") end)) end
			end
			if type(G.AC.get_changed_signal) == "function" then
				local s = G.AC.get_changed_signal()
				if s and type(s.Connect) == "function" then track(s:Connect(function() markDirty("Ailments changed") end)) end
			end
		end
		if G.CD and type(G.CD.register_callback) == "function" then
			G.CD.register_callback("ailments_manager", function() markDirty("ClientData ailments_manager") end)
		end
	end)
end

local function routerGet(remoteName)
	local rc = G.RouterClient
	if rc and type(rc.get) == "function" then
		local ok, r = pcall(rc.get, remoteName)
		if ok and r then return r end
	end
	return nil
end

local function remote(name)
	local r = routerGet(name)
	if not r and G.API then r = G.API:FindFirstChild(name) end
	if not r then log("missing remote " .. name) end
	return r
end

local function fire(name, ...)
	local r = remote(name); if not r then return false end
	return pcall(r.FireServer, r, ...)
end

local function invoke(name, ...)
	local r = remote(name); if not r then return false end
	if name == "ShopAPI/BuyItem" then
		local category, kind, opts = ...
		local item = G.IDB and G.IDB[category] and G.IDB[category][kind]
		local cost = item and tonumber(item.cost)
		local count = type(opts) == "table" and tonumber(opts.buy_count) or 1
		if UI.budget > 0 and (not item or not cost or cost < 0 or not count or count < 1) then
			log("Purchase budget: unknown price — blocked"); return false, "unknown price"
		end
		if item and cost and cost >= 0 and not item.currency_id and count and count >= 1 then
			local amount = cost * count
			if UI.budget > 0 and UI.reservedBucks + amount > UI.budget then
				log("Purchase budget reached — blocked " .. tostring(kind)); return false, "budget reached"
			end
			UI.reservedBucks += amount
		end
	end
	return pcall(r.InvokeServer, r, ...)
end

local function me()
	local lp = getLP()
	if not (G.CD and lp) then return nil end
	local ok, all = pcall(G.CD.get_data)
	return ok and type(all) == "table" and all[lp.Name] or nil
end
local function team()
	if not G.CD then return "Babies" end
	local ok, t = pcall(G.CD.get, "team")
	return (ok and t ~= nil and tostring(t) ~= "") and tostring(t) or "Babies"
end
local function location()
	if not G.IM then return "MainMap" end
	local ok, l = pcall(G.IM.get_current_location)
	return (ok and type(l) == "table" and l.destination_id) or "MainMap"
end
local function houseOwner()
	if not G.HouseClient then return nil end
	local ok, o = pcall(G.HouseClient.get_current_house_owner)
	return ok and o or nil
end
local function balance(currency)
	local d = me()
	return d and tonumber(d[currency or "money"]) or 0
end
local function bucks() return balance(nil) end
local function char()
	local lp = getLP()
	local c = lp and lp.Character
	return c, c and c:FindFirstChild("HumanoidRootPart"), c and c:FindFirstChildOfClass("Humanoid")
end
local function headCFrame()
	local lp = getLP()
	local c = lp and lp.Character
	local head = c and c:FindFirstChild("Head")
	return (head and head:IsA("BasePart") and head.CFrame) or nil
end
local function unseat()
	local _, _, hum = char()
	if hum and hum.Sit then hum.Sit = false; hum.Jump = true end
end
local function isLocked(item)
	if not G.Lock then return false end
	local ok, r = pcall(G.Lock.is_locked, item)
	return ok and r == true
end

local function versionPrefix(p) return (p and p.mega) and "Mega " or ((p and p.neon) and "Neon " or "") end
local function versionOf(p) return p.mega and "Mega" or (p.neon and "Neon" or "Regular") end

local function petInfo(e)
	local pr = e.properties or {}; local db = G.IDB and G.IDB.pets and G.IDB.pets[e.id]
	return {
		unique = e.unique, id = e.id, item = e,
		name = (db and db.name) or e.id, age = tonumber(pr.age) or 1, xp = tonumber(pr.xp) or 0,
		neon = pr.neon == true, mega = pr.mega_neon == true,
		fly = pr.flyable == true, ride = pr.rideable == true,
		rarity = Const.RarityRank[db and db.rarity or ""] or 0,
		egg = (db and db.is_egg) == true, hatchAt = db and tonumber(db.xp_to_hatch) or nil,
		temp = (db and db.temporary) == true, noPotion = (db and db.cannot_feed_potions) == true,
	}
end
local function allPets()
	local d, out = me(), {}; if not d then return out end
	for _, e in pairs(d.inventory.pets or {}) do out[#out + 1] = petInfo(e) end
	table.sort(out, function(a, b)
		if a.age ~= b.age then return a.age < b.age end
		if a.rarity ~= b.rarity then return a.rarity > b.rarity end
		if a.name ~= b.name then return a.name < b.name end
		return tostring(a.unique) < tostring(b.unique)
	end)
	return out
end
local function petByUnique(u)
	if not u then return nil end; local d = me(); if not d then return nil end
	local e = d.inventory.pets and d.inventory.pets[u]; if e then return petInfo(e) end
	for _, x in pairs(d.inventory.pets or {}) do if x.unique == u then return petInfo(x) end end
	return nil
end
local function equippedPets()
	local d, out = me(), {}
	for _, v in pairs(d and d.equip_manager and d.equip_manager.pets or {}) do out[#out + 1] = type(v) == "table" and v.unique or v end
	return out
end
local function wrapperOf(u)
	if not G.EP then return nil end
	local ok, w = pcall(G.EP.get_wrapper_from_unique, u)
	return ok and w and w.char and w or nil
end
local function maxPets()
	if not G.EP then return 1 end
	local ok, n = pcall(G.EP.get_max_equip_count)
	return ok and tonumber(n) or 1
end
local function setEquipped(list)
	local want = {}; for _, u in ipairs(list) do want[u] = true end
	local eq = equippedPets(); local same = #eq == #list
	for _, u in ipairs(eq) do if not want[u] then same = false end end
	if same then
		local out = true; for _, u in ipairs(list) do if not wrapperOf(u) then out = false end end
		if out then return true end
	end
	for _, u in ipairs(eq) do if not want[u] then invoke("ToolAPI/Unequip", u); task.wait(0.3) end end
	local _, hrp = char()
	for i, u in ipairs(list) do
		if not table.find(equippedPets(), u) then
			invoke("ToolAPI/Equip", u, { spawn_cframe = hrp and hrp.CFrame * CFrame.new(i * 3 - 4.5, 0, -4) or nil, equip_as_last = i > 1 })
			task.wait(0.4)
		end
	end
	for _ = 1, 15 do
		local out = true; for _, u in ipairs(list) do if not wrapperOf(u) then out = false end end
		if out then return true end; task.wait(0.2)
	end
	return wrapperOf(list[1]) ~= nil
end

-- ================================================================================================
-- ALL 14 TABS IN ORDER + PERFORMANCE MODE OVERLAY
-- ================================================================================================
local function notify(title, text)
	local tStr, cStr = tostring(title or "EventSploit"), tostring(text or "")
	if UI.privacy then tStr, cStr = "EventSploit notification", "Details hidden by Privacy Mode." end
	log(tStr .. ": " .. cStr)
	table.insert(UI.notices, 1, os.date("%H:%M:%S") .. " · " .. tStr .. " — " .. cStr:sub(1, 200))
	if #UI.notices > 30 then table.remove(UI.notices) end
	ui(function()
		if UI.refs.Notices then setDesc(UI.refs.Notices, #UI.notices > 0 and table.concat(UI.notices, "\n") or "No notifications in this session.") end
		pcall(function() WindUI:Notify({ Title = tStr, Content = cStr, Duration = 4 }) end)
	end)
end

local function setPerformanceMode(on)
	S.perfMode = (on == true)
	local pg = getPG()
	local lp = getLP()
	if S.perfMode then
		UI.renderingChanged = pcall(function() App.RunService:Set3dRenderingEnabled(false) end)
		if pg and not UI.perfGui then
			local sg = Instance.new("ScreenGui")
			sg.Name = "EventSploitPerfOverlay"
			sg.ResetOnSpawn = false
			sg.IgnoreGuiInset = true
			sg.DisplayOrder = 2147483645
			sg.Parent = pg

			local bg = Instance.new("Frame")
			bg.Size = UDim2.fromScale(1, 1)
			bg.BackgroundColor3 = Color3.new(0, 0, 0)
			bg.BorderSizePixel = 0
			bg.Parent = sg

			local lbl = Instance.new("TextLabel")
			lbl.Size = UDim2.new(0.9, 0, 0.72, 0)
			lbl.Position = UDim2.fromScale(0.05, 0.14)
			lbl.BackgroundTransparency = 1
			lbl.TextColor3 = Color3.new(1, 1, 1)
			lbl.TextSize = 22
			lbl.TextWrapped = true
			lbl.Font = Enum.Font.GothamMedium
			lbl.Text = S.perfDetails
			lbl.Parent = bg

			local restoreBtn = Instance.new("TextButton")
			restoreBtn.Size = UDim2.fromOffset(150, 34)
			restoreBtn.AnchorPoint = Vector2.new(0.5, 1)
			restoreBtn.Position = UDim2.new(0.5, 0, 0.95, 0)
			restoreBtn.BackgroundColor3 = Color3.fromRGB(28, 30, 38)
			restoreBtn.TextColor3 = Color3.fromRGB(220, 224, 235)
			restoreBtn.TextSize = 13
			restoreBtn.Font = Enum.Font.GothamMedium
			restoreBtn.Text = "Restore display"
			restoreBtn.Parent = bg
			Instance.new("UICorner", restoreBtn).CornerRadius = UDim.new(1, 0)
			restoreBtn.MouseButton1Click:Connect(function()
				setPerformanceMode(false)
			end)

			UI.perfGui, UI.perfLabel = sg, lbl
		elseif UI.perfGui then
			UI.perfGui.Enabled = true
			if UI.perfLabel then UI.perfLabel.Text = UI.privacy and "EventSploit · Privacy Mode" or S.perfDetails end
		end
	else
		if UI.renderingChanged then pcall(function() App.RunService:Set3dRenderingEnabled(true) end) end
		UI.renderingChanged = false
		if UI.perfGui then UI.perfGui.Enabled = false end
		pcall(function()
			local cam = App.Workspace.CurrentCamera; local hum = lp and lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
			if cam then cam.CameraType = Enum.CameraType.Custom; if hum then cam.CameraSubject = hum end end
		end)
	end
end

local Tabs = {
	Dashboard = Window:Tab({ Title = "Dashboard", Icon = "gauge" }),
	Farm      = Window:Tab({ Title = "Farm", Icon = "paw-print" }),
	Pets      = Window:Tab({ Title = "Pets", Icon = "heart" }),
	Shop      = Window:Tab({ Title = "Shop", Icon = "shopping-cart" }),
	Rewards   = Window:Tab({ Title = "Rewards", Icon = "gift" }),
	Event     = Window:Tab({ Title = "Event", Icon = "calendar" }),
	Transfer  = Window:Tab({ Title = "Transfer", Icon = "arrow-left-right" }),
	Teleport  = Window:Tab({ Title = "Teleport", Icon = "map-pin" }),
	Discord   = Window:Tab({ Title = "Discord", Icon = "message-square" }),
	Tools     = Window:Tab({ Title = "Tools", Icon = "wrench" }),
	Configs   = Window:Tab({ Title = "Configs", Icon = "folder" }),
	Settings  = Window:Tab({ Title = "Settings", Icon = "settings" }),
	Support   = Window:Tab({ Title = "Support", Icon = "life-buoy" }),
	Favorites = Window:Tab({ Title = "Favorites", Icon = "star" }),
}

local goFloor, Floor, Kinds, PetList, Home, Pref, Eggs, Potion, Neon, Pen, Release, License, Pay, Trade, Popups, Crowd, Saver

local function babyFarmEnabled() return C.BabyFarm == true end
local function petFarmEnabled() return C.PetFarm == true end
local function hatchEggsEnabled() return (C.HatchEggs == true or C.AutoBuyEggs == true) and not (C.HatchCount > 0 and S.hatched >= C.HatchCount) end
local function anyFarmEnabled() return babyFarmEnabled() or petFarmEnabled() or hatchEggsEnabled() end

local function syncFarmToggles(sourceName)
	App.farmSignalDirty = true
	if not (petFarmEnabled() or hatchEggsEnabled()) then
		S.slots = {}
	end
	if UI.paused then
		setStatus("Paused")
	elseif not anyFarmEnabled() then
		setStatus("Idle")
	else
		setStatus("Active (" .. tostring(sourceName or "Toggle") .. ")")
	end
	log(("Toggles -> Pause:%s | Baby:%s | Pet:%s | Hatch:%s | Floor:%s"):format(
		tostring(UI.paused), tostring(C.BabyFarm), tostring(C.PetFarm), tostring(C.HatchEggs), tostring(C.TaskFloor)
	))
end

local function refreshLists(filter)
	task.spawn(function()
		if Kinds and Kinds.ready then Kinds:build(); Kinds:refresh(filter or "") end
		if PetList and PetList.ready then PetList:refresh(filter or "") end
		if Eggs and Eggs.ready then Eggs:build() end
	end)
end

-- 1. DASHBOARD
Tabs.Dashboard:Section({ Title = "Live Session & Progress" })
UI.refs.DFPS = Tabs.Dashboard:Paragraph({ Title = "FPS", Desc = "0" })
UI.refs.DPlayers = Tabs.Dashboard:Paragraph({ Title = "PLAYERS IN SERVER", Desc = "0" })
UI.refs.DTasks = Tabs.Dashboard:Paragraph({ Title = "TASKS COMPLETED", Desc = "0" })
UI.refs.DBucks = Tabs.Dashboard:Paragraph({ Title = "BUCKS EARNED", Desc = "$0" })
UI.refs.DPotionsGain = Tabs.Dashboard:Paragraph({ Title = "AGE-UP POTIONS GAINED", Desc = "0" })
UI.refs.DGrowth1 = Tabs.Dashboard:Paragraph({ Title = "EQUIPPED PET 1 · STAGE PROGRESS", Desc = "0%" })
UI.refs.DGrowth2 = Tabs.Dashboard:Paragraph({ Title = "EQUIPPED PET 2 · STAGE PROGRESS", Desc = "0%" })
UI.refs.DGoal = Tabs.Dashboard:Paragraph({ Title = "SESSION TASK GOAL", Desc = "0 / 100 tasks (0%)" })
UI.goalTarget, UI.goalAlerts, UI.goalReached = 100, false, false
Tabs.Dashboard:Slider({ Title = "Task Goal", Value = { Min = 10, Max = 500, Default = 100 }, Step = 10, Callback = function(v) UI.goalTarget = tonumber(v) or 100 end })
Tabs.Dashboard:Toggle({ Title = "Local Goal Completion Notification", Value = false, Callback = function(v) UI.goalAlerts = (v == true) end })
Tabs.Dashboard:Section({ Title = "Session Overview & History" })
UI.refs.DOverview = Tabs.Dashboard:Paragraph({ Title = "SESSION OVERVIEW", Desc = "Waiting for game data…" })
UI.refs.DHistory = Tabs.Dashboard:Paragraph({ Title = "LOCAL SESSION HISTORY", Desc = "Loading…" })

-- 2. FARM
UI.refs.PNow = Tabs.Farm:Paragraph({ Title = "STATUS", Desc = "Loading…" })
UI.refs.PNeeds = Tabs.Farm:Paragraph({ Title = "NEEDS", Desc = "—" })
Tabs.Farm:Section({ Title = "Farm Controls" })
Tabs.Farm:Toggle({ Title = "Pause New Automatic Farm Work", Flag = "PauseFarmToggle", Value = false, Callback = function(v) UI.paused = (v == true); syncFarmToggles("Pause") end })
Tabs.Farm:Toggle({ Title = "Auto Farm Baby", Flag = "AutoFarmBabyToggle", Value = false, Callback = function(v) C.BabyFarm = (v == true); syncFarmToggles("Auto Farm Baby") end })
Tabs.Farm:Toggle({ Title = "Auto Farm Pet", Flag = "AutoFarmPetToggle", Value = false, Callback = function(v) C.PetFarm = (v == true); syncFarmToggles("Auto Farm Pet") end })
Tabs.Farm:Toggle({ Title = "Hatch Eggs", Flag = "HatchEggsToggle", Value = false, Callback = function(v) C.HatchEggs = (v == true); syncFarmToggles("Hatch Eggs") end })
Tabs.Farm:Toggle({ Title = "Task Floor Over The Map", Flag = "TaskFloorToggle", Value = true, Callback = function(v) C.TaskFloor = (v == true); syncFarmToggles("Task Floor"); if Floor and Booted.ready then task.spawn(function() Floor:apply() end) end end })
Tabs.Farm:Section({ Title = "Eggs & Needs" })
UI.refs.DHatchList = Tabs.Farm:Dropdown({ Title = "Hatch These Eggs (none = any)", Values = {}, Multi = true, Callback = function(o) C.HatchList = type(o) == "table" and o or {} end })
Tabs.Farm:Input({ Title = "How Many To Hatch (0 = no limit)", Value = "0", Callback = function(t) C.HatchCount = num(t) end })
Tabs.Farm:Dropdown({ Title = "Pet Hunger / Thirst", Values = { "Food items first", "Free bowls first", "Free bowls only" }, Value = "Food items first", Callback = function(o) C.PetFood = tostring(o or "Food items first") end })
Tabs.Farm:Toggle({ Title = "Buy The Item A Pet Asks For", Value = false, Callback = function(v) C.PrefBuy = (v == true) end })
Tabs.Farm:Input({ Title = "…But Only Up To ($)", Value = "250", Callback = function(t) C.PrefMax = num(t) end })
Tabs.Farm:Toggle({ Title = "Auto Buy Food When Out", Value = true, Callback = function(v) C.AutoBuyFood = (v == true) end })
Tabs.Farm:Dropdown({ Title = "Never Do These Needs", Values = Const.Order, Multi = true, Callback = function(o) C.Skip = type(o) == "table" and o or {} end })
Tabs.Farm:Slider({ Title = "Pause Between Actions", Value = { Min = 0.1, Max = 2, Default = 0.25 }, Step = 0.05, Callback = function(v) C.Delay = tonumber(v) or 0.25 end })
Tabs.Farm:Section({ Title = "Quick Actions" })
Tabs.Farm:Button({ Title = "Go To The Task Floor", Callback = function() task.spawn(function() if Floor then Floor:goManual() end end) end })
Tabs.Farm:Button({ Title = "Become a Baby", Callback = function() task.spawn(function() invoke("TeamAPI/ChooseTeam", "Babies", { dont_respawn = true, source_for_logging = "avatar_editor" }) end) end })
Tabs.Farm:Button({ Title = "Become a Parent", Callback = function() task.spawn(function() invoke("TeamAPI/ChooseTeam", "Parents", { dont_respawn = true, source_for_logging = "avatar_editor" }) end) end })

-- 3. PETS
Tabs.Pets:Section({ Title = "Farm Pet Selection & Filters" })
Tabs.Pets:Dropdown({ Title = "Pets At Once", Values = { "As many as the game allows", "1 pet only" }, Value = "As many as the game allows", Callback = function(o) C.PetCount = (o == "1 pet only") and "1 pet" or "2 pets" end })
UI.refs.DPet1 = Tabs.Pets:Dropdown({ Title = "Pet 1", Values = { "Auto" }, Value = "Auto", Callback = function(o) C.Pet1 = tostring(o or "Auto") end })
UI.refs.DPet2 = Tabs.Pets:Dropdown({ Title = "Pet 2", Values = { "Auto" }, Value = "Auto", Callback = function(o) C.Pet2 = tostring(o or "Auto") end })
UI.refs.DFarmKinds = Tabs.Pets:Dropdown({ Title = "Farm Only These Kinds (none = all)", Values = {}, Multi = true, Callback = function(o) C.FarmKinds = type(o) == "table" and o or {} end })
Tabs.Pets:Input({ Title = "Search Pets", Value = "", Callback = function(t) UI.rayPetSearch = tostring(t or ""); refreshLists(UI.rayPetSearch) end })
Tabs.Pets:Dropdown({ Title = "Pet Selector Rarity", Values = { "All", "Common", "Uncommon", "Rare", "Ultra-Rare", "Legendary" }, Value = "All", Callback = function(v) UI.rayPetRarity = tostring(v or "All"); refreshLists(UI.rayPetSearch or "") end })
Tabs.Pets:Dropdown({ Title = "Pet Selector Age", Values = { "All", "Growing", "Full Grown" }, Value = "All", Callback = function(v) UI.rayPetAge = tostring(v or "All"); refreshLists(UI.rayPetSearch or "") end })
Tabs.Pets:Dropdown({ Title = "Pet Selector Version", Values = { "All", "Regular", "Neon", "Mega", "Favorites", "Protected" }, Value = "All", Callback = function(v) UI.rayPetVersion = tostring(v or "All"); refreshLists(UI.rayPetSearch or "") end })
Tabs.Pets:Toggle({ Title = "Keep The Same Pet Until Full Grown", Value = true, Callback = function(v) C.StickyPet = (v == true) end })
Tabs.Pets:Dropdown({ Title = "When A Pet Is Full Grown", Values = { "Switch to the next pet", "Switch, same kind first", "Switch, prioritized kinds first", "Keep farming it (bucks)" }, Value = "Switch to the next pet", Callback = function(o) C.WhenGrown = tostring(o or "Switch to the next pet") end })
Tabs.Pets:Section({ Title = "Auto Pet Picks" })
Tabs.Pets:Dropdown({ Title = "Order", Values = { "Youngest first", "Oldest first", "Rarest first" }, Value = "Youngest first", Callback = function(o) C.PetOrder = tostring(o or "Youngest first") end })
UI.refs.DPetKind = Tabs.Pets:Dropdown({ Title = "Only This Kind", Values = { "Any" }, Value = "Any", Callback = function(o) C.PetKind = tostring(o or "Any") end })
Tabs.Pets:Dropdown({ Title = "Version", Values = { "Any pet", "Regular only", "Neon only" }, Value = "Any pet", Callback = function(o) C.PetVersion = tostring(o or "Any pet") end })
UI.refs.DPriority = Tabs.Pets:Dropdown({ Title = "Prioritized Kinds", Values = {}, Multi = true, Callback = function(o) C.PriorityTypes = type(o) == "table" and o or {} end })
Tabs.Pets:Button({ Title = "Refresh Pet + Egg Lists", Callback = function() refreshLists("") end })
Tabs.Pets:Section({ Title = "Potions" })
Tabs.Pets:Toggle({ Title = "Auto Bonus Bucks Potion", Value = false, Callback = function(v) C.BucksPotion = (v == true) end })
Tabs.Pets:Toggle({ Title = "Auto Bonus Aging Potion", Value = false, Callback = function(v) C.AgingPotion = (v == true) end })
Tabs.Pets:Toggle({ Title = "Auto Use Potions", Value = false, Callback = function(v) C.Potion = (v == true) end })
local potNames = {}; for _, p in ipairs(Const.Potions) do potNames[#potNames + 1] = p.label end
Tabs.Pets:Dropdown({ Title = "Potions It May Use", Values = potNames, Value = { "Age-Up Potion", "Tiny Age Potion" }, Multi = true, Callback = function(o) C.PotionTypes = type(o) == "table" and o or {} end })
Tabs.Pets:Dropdown({ Title = "Use Potions On", Values = { "Farm pet", "Chosen kinds (below)", "Smart (finish neon sets, then farm pet)" }, Value = "Farm pet", Callback = function(o) C.PotionTarget = tostring(o or "Farm pet") end })
UI.refs.DPotionKinds = Tabs.Pets:Dropdown({ Title = "Chosen Kinds", Values = {}, Multi = true, Callback = function(o) C.PotionKinds = type(o) == "table" and o or {} end })
Tabs.Pets:Dropdown({ Title = "Only On", Values = { "All pets", "Regular pets only", "Neon pets only" }, Value = "All pets", Callback = function(o) C.PotionOnly = tostring(o or "All pets") end })
UI.refs.PPotions = Tabs.Pets:Paragraph({ Title = "POTIONS", Desc = "—" })
Tabs.Pets:Section({ Title = "Pet Pen, Neon/Mega, Goals, Marks & Recycling" })
Tabs.Pets:Toggle({ Title = "Claim Pet Pen Age-Ups", Value = true, Callback = function(v) C.PenClaim = (v == true) end })
Tabs.Pets:Toggle({ Title = "Auto Pet Pen", Value = false, Callback = function(v) C.AutoPen = (v == true) end })
UI.refs.DPenPriority = Tabs.Pets:Dropdown({ Title = "Pen: Put These Kinds First", Values = {}, Multi = true, Callback = function(o) C.PenPriority = type(o) == "table" and o or {} end })
UI.refs.DPenExclude = Tabs.Pets:Dropdown({ Title = "Pen: Never Put These Kinds", Values = {}, Multi = true, Callback = function(o) C.PenExclude = type(o) == "table" and o or {} end })
Tabs.Pets:Toggle({ Title = "Pen: Eggs Too", Value = false, Callback = function(v) C.PenEggs = (v == true) end })
Tabs.Pets:Toggle({ Title = "Auto Neon (4 Full Grown)", Value = false, Callback = function(v) C.Neon = (v == true) end })
Tabs.Pets:Toggle({ Title = "Auto Mega (4 Full Grown Neon)", Value = false, Callback = function(v) C.Mega = (v == true) end })
UI.refs.DNeonKinds = Tabs.Pets:Dropdown({ Title = "Neon/Mega Only These Kinds", Values = {}, Multi = true, Callback = function(o) C.NeonKinds = type(o) == "table" and o or {} end })
UI.refs.PNeon = Tabs.Pets:Paragraph({ Title = "READY TO FUSE", Desc = "—" })
UI.refs.GoalMega = Tabs.Pets:Paragraph({ Title = "MEGA NEON GOALS", Desc = "Waiting for inventory…" })
UI.refs.MarkPick = Tabs.Pets:Dropdown({ Title = "Choose Individual Pet", Values = {}, Callback = function(v) UI.markChoice = tostring(v or "") end })
Tabs.Pets:Input({ Title = "Search Individual Pets", Value = "", Callback = function(v) UI.markSearch = tostring(v or ""); UI.markSignature = nil end })
Tabs.Pets:Button({ Title = "Toggle Favorite", Callback = function() if UI.markPet then UI.markPet("favorites") end end })
Tabs.Pets:Button({ Title = "Toggle Protected Pet", Callback = function() if UI.markPet then UI.markPet("protectedPets") end end })
UI.refs.MarkInfo = Tabs.Pets:Paragraph({ Title = "PET MARKS", Desc = "Loading…" })
Tabs.Pets:Toggle({ Title = "Auto Release Pets", Value = false, Callback = function(v) C.ReleaseAuto = (v == true) end })
Tabs.Pets:Dropdown({ Title = "Release By", Values = { "Rarity", "Kind" }, Value = "Rarity", Callback = function(o) C.ReleaseBy = tostring(o or "Rarity") end })
Tabs.Pets:Dropdown({ Title = "Release Rarities", Values = { "Common", "Uncommon", "Rare", "Ultra-Rare", "Legendary" }, Multi = true, Callback = function(o) C.ReleaseRarities = type(o) == "table" and o or {} end })
UI.refs.DReleaseKinds = Tabs.Pets:Dropdown({ Title = "Release Kinds", Values = {}, Multi = true, Callback = function(o) C.ReleaseKinds = type(o) == "table" and o or {} end })
Tabs.Pets:Dropdown({ Title = "Release Versions", Values = { "Regular", "Neon", "Mega" }, Value = { "Regular" }, Multi = true, Callback = function(o) C.ReleaseVersions = type(o) == "table" and o or {} end })
Tabs.Pets:Dropdown({ Title = "Release Ages (none = any)", Values = Const.AgeName, Multi = true, Callback = function(o) C.ReleaseAges = type(o) == "table" and o or {} end })
Tabs.Pets:Input({ Title = "Keep At Least N Of Each Kind", Value = "0", Callback = function(t) C.ReleaseKeep = num(t) end })
Tabs.Pets:Toggle({ Title = "Never Release Fly / Ride Pets", Value = true, Callback = function(v) C.ReleaseKeepFR = (v == true) end })
Tabs.Pets:Button({ Title = "Release Now (press twice)", Callback = function() task.spawn(function() if Release then Release:manual() end end) end })
UI.refs.PRelease = Tabs.Pets:Paragraph({ Title = "WOULD RELEASE", Desc = "—" })

-- 4. SHOP
UI.refs.PWallet = Tabs.Shop:Paragraph({ Title = "WALLET", Desc = "—" })
Tabs.Shop:Section({ Title = "Buy & Auto Buy" })
UI.refs.DShopCat = Tabs.Shop:Dropdown({ Title = "Category", Values = { "All" }, Value = "All", Callback = function(o) C.ShopCategory = tostring(o or "All") end })
Tabs.Shop:Input({ Title = "Search", Value = "", Callback = function(t) C.ShopSearch = tostring(t or "") end })
UI.refs.DShopItem = Tabs.Shop:Dropdown({ Title = "Item (cheapest first)", Values = {}, Callback = function(o) C.ShopItem = tostring(o or "") end })
UI.refs.PItem = Tabs.Shop:Paragraph({ Title = "SELECTED ITEM", Desc = "Pick an item" })
Tabs.Shop:Slider({ Title = "Amount", Value = { Min = 1, Max = 99, Default = 1 }, Step = 1, Callback = function(v) C.ShopAmount = num(v) end })
Tabs.Shop:Button({ Title = "Buy Amount", Callback = function() task.spawn(function() if Shop then Shop:buySelected() end end) end })
Tabs.Shop:Button({ Title = "Buy As Many As I Can Afford", Callback = function() task.spawn(function() if Shop then Shop:buySelected("max") end end) end })
Tabs.Shop:Button({ Title = "Buy Every Item In The List (press twice)", Callback = function() task.spawn(function() if Shop then Shop:buyAll() end end) end })
Tabs.Shop:Toggle({ Title = "Keep Amount Of This Item In Stock", Value = false, Callback = function(v) C.ShopAuto = (v == true) end })
UI.refs.DBuyEgg = Tabs.Shop:Dropdown({ Title = "Egg To Auto Buy", Values = {}, Callback = function(o) C.BuyEgg = tostring(o or "") end })
Tabs.Shop:Toggle({ Title = "Auto Buy + Hatch Eggs", Value = false, Callback = function(v) C.AutoBuyEggs = (v == true); syncFarmToggles("Auto Buy Eggs") end })
Tabs.Shop:Input({ Title = "Never Spend Below ($)", Value = "0", Callback = function(t) C.KeepBucks = num(t) end })
Tabs.Shop:Input({ Title = "Bucks Purchase Budget Per Session (0 = unlimited)", Value = "0", Callback = function(v) UI.budget = num(v) end })
UI.refs.Budget = Tabs.Shop:Paragraph({ Title = "PURCHASE BUDGET", Desc = "Attempted Bucks shop purchases: $0 / unlimited" })

-- 5. REWARDS
Tabs.Rewards:Section({ Title = "Reward Trackers" })
UI.refs.RewardQuests = Tabs.Rewards:Paragraph({ Title = "DAILY QUEST PROGRESS", Desc = "Waiting for game data…" })
UI.refs.RewardLure = Tabs.Rewards:Paragraph({ Title = "BOX LURE STATUS", Desc = "Waiting for game data…" })
UI.refs.RewardGifts = Tabs.Rewards:Paragraph({ Title = "GIFT INVENTORY", Desc = "Waiting for game data…" })
UI.refs.RewardBaits = Tabs.Rewards:Paragraph({ Title = "BAIT INVENTORY", Desc = "Waiting for game data…" })
UI.refs.RewardSummary = Tabs.Rewards:Paragraph({ Title = "REWARD OVERVIEW", Desc = "Waiting for game data…" })

-- 6. EVENT
Tabs.Event:Section({ Title = "Event Status" })
Tabs.Event:Paragraph({ Title = "EVENT INFORMATION", Desc = "Coming in a future event. No event features are active right now." })

-- 7. TRANSFER
Tabs.Transfer:Section({ Title = "Trading License & Send Bucks" })
Tabs.Transfer:Button({ Title = "Get Trading License", Callback = function() task.spawn(function() if License then License:get() end end) end })
UI.refs.PLicense = Tabs.Transfer:Paragraph({ Title = "LICENSE", Desc = "—" })
Tabs.Transfer:Input({ Title = "Player", Value = "", Callback = function(t) C.PayTo = tostring(t or ""); C.TradeTo = C.PayTo end })
Tabs.Transfer:Input({ Title = "Amount ($)", Value = "0", Callback = function(t) C.PayAmount = num(t) end })
Tabs.Transfer:Button({ Title = "Send Now (press twice)", Callback = function() task.spawn(function() if Pay then Pay:manual() end end) end })
Tabs.Transfer:Toggle({ Title = "Auto Send Everything Above Keep", Value = false, Callback = function(v) C.PayAuto = (v == true) end })
Tabs.Transfer:Input({ Title = "Keep ($)", Value = "0", Callback = function(t) C.PayKeep = num(t) end })
UI.refs.PPay = Tabs.Transfer:Paragraph({ Title = "TRANSFER", Desc = "—" })
Tabs.Transfer:Button({ Title = "Put MY Mannequin On Sale At $100", Callback = function() task.spawn(function() if Pay then Pay:sellMine() end end) end })
Tabs.Transfer:Section({ Title = "Trade Pets To A Player" })
UI.refs.DTradeKind = Tabs.Transfer:Dropdown({ Title = "Pet", Values = {}, Callback = function(o) C.TradeKind = tostring(o or "") end })
Tabs.Transfer:Dropdown({ Title = "Version", Values = { "Any", "Regular", "Neon", "Mega" }, Value = "Any", Callback = function(o) C.TradeVersion = tostring(o or "Any") end })
Tabs.Transfer:Slider({ Title = "Pets Per Trade", Value = { Min = 1, Max = 18, Default = 1 }, Step = 1, Callback = function(v) C.TradePer = num(v) end })
Tabs.Transfer:Input({ Title = "How Many Trades", Value = "1", Callback = function(t) C.TradeTimes = math.max(1, num(t)) end })
Tabs.Transfer:Button({ Title = "Start Trading (press twice)", Callback = function() task.spawn(function() if Trade then Trade:manual() end end) end })
Tabs.Transfer:Button({ Title = "Stop Trading", Callback = function() if Trade then Trade.stop = true end end })
UI.refs.PTrade = Tabs.Transfer:Paragraph({ Title = "TRADES", Desc = "—" })
Tabs.Transfer:Toggle({ Title = "Trade Off", Value = false, Callback = function(v) C.TradeOff = (v == true); if Trade and Booted.ready then task.spawn(function() Trade:applyOff() end) end end })

-- 8. TELEPORT
Tabs.Teleport:Section({ Title = "Travel Settings" })
Tabs.Teleport:Toggle({ Title = "Pause The Farm 3 Min After A Teleport", Value = true, Callback = function(v) C.TpPause = (v == true) end })
Tabs.Teleport:Toggle({ Title = "Glide Instead Of Teleporting", Value = false, Callback = function(v) C.Glide = (v == true) end })
Tabs.Teleport:Slider({ Title = "Glide Speed", Value = { Min = 60, Max = 400, Default = 160 }, Step = 10, Callback = function(v) C.GlideSpeed = tonumber(v) or 160 end })
Tabs.Teleport:Section({ Title = "Places" })
for _, p in ipairs({
	{ "🏠  My house", "housing" }, { "🌳  Main map", "MainMap" }, { "🏫  School", "School" },
	{ "🏥  Hospital", "Hospital" }, { "💇  Salon", "Salon" }, { "🍕  Pizza Shop", "PizzaShop" },
	{ "🐱  Cat Café", "CatCafe" }, { "🍼  Nursery", "Nursery" }, { "🐾  Pet Shop", "PetShop" },
}) do
	Tabs.Teleport:Button({ Title = p[1], Callback = function()
		task.spawn(function() if Floor and Floor.teleport then Floor.teleport(p[2], nil, p[1]) end end)
	end })
end

-- 9. DISCORD
local W = {
	url = "", enabled = false, live = false, liveEpoch = 0, liveBase = nil,
	interval = 30, includeName = false, includePets = false, alerts = false,
	busy = false, lastSend = -math.huge, errorCount = 0, reportedErrors = 0,
	nextSummary = math.huge, nextAlert = 0, delivery = {},
	filters = { tasks = true, bucks = true, potions = true, growth = true },
}
UI.Webhook = W
Tabs.Discord:Section({ Title = "EventSploit Community" })
Tabs.Discord:Paragraph({ Title = "OFFICIAL DISCORD", Desc = "ItsWhiteSpray on discord\nhttps://discord.gg/EventSploitUtility" })
Tabs.Discord:Button({ Title = "Join Discord - Copy Invite", Callback = function() safeClipboard("https://discord.gg/EventSploitUtility"); notify("Discord", "Invite copied.") end })
Tabs.Discord:Section({ Title = "Discord Notifications & Webhook" })
UI.refs.WStatus = Tabs.Discord:Paragraph({ Title = "WEBHOOK STATUS", Desc = "Off — enter your own webhook URL." })
function W:valid(url)
	if type(url) ~= "string" or #url > 300 then return false end
	local id, token = url:match("^https://discord%.com/api/webhooks/(%d+)/([%w_%-]+)$")
	return id ~= nil and #id >= 15 and #id <= 22 and #token >= 20
end
function W:show(msg)
	ui(function() if alive() and UI.refs.WStatus then setDesc(UI.refs.WStatus, tostring(msg)) end end)
end
Tabs.Discord:Input({ Title = "Discord Webhook URL (not saved)", Value = "", Callback = function(v)
	v = tostring(v or ""):match("^%s*(.-)%s*$") or ""
	W.url = ""
	if W:valid(v) then W.url = v; W:show("URL accepted for this session.")
	else W:show("No valid URL set.") end
end })
Tabs.Discord:Toggle({ Title = "Enable Periodic Discord Summaries", Value = false, Callback = function(v)
	W.enabled = (v == true) and W:valid(W.url)
	W.nextSummary = W.enabled and (os.clock() + W.interval * 60) or math.huge
	W:show(W.enabled and ("Enabled — every " .. W.interval .. " minutes.") or "Automatic summaries off.")
end })
Tabs.Discord:Dropdown({ Title = "Summary Interval", Values = { "15 minutes", "30 minutes", "60 minutes" }, Value = "30 minutes", Callback = function(v)
	W.interval = tonumber(tostring(v or "30"):match("%d+")) or 30
	if W.enabled then W.nextSummary = os.clock() + W.interval * 60 end
end })
Tabs.Discord:Toggle({ Title = "Include Roblox Username", Value = false, Callback = function(v) W.includeName = (v == true) end })
Tabs.Discord:Toggle({ Title = "Independent Error Alerts", Value = false, Callback = function(v)
	W.alerts = (v == true) and W:valid(W.url); W.reportedErrors = W.errorCount; W.nextAlert = os.clock() + 300
end })
Tabs.Discord:Toggle({ Title = "Live Task And Reward Notifications", Value = false, Callback = function(v)
	W.liveEpoch += 1; W.live = (v == true) and W:valid(W.url)
end })
Tabs.Discord:Button({ Title = "Send Test Message", Callback = function()
	local req = (type(request) == "function" and request) or (type(http_request) == "function" and http_request)
	if not W:valid(W.url) or type(req) ~= "function" then W:show("Set a valid webhook URL first."); return end
	task.spawn(function()
		pcall(req, { Url = W.url, Method = "POST", Headers = { ["Content-Type"] = "application/json" }, Body = App.HttpService:JSONEncode({ content = "EventSploit Pet Farm test notification" }) })
		W:show("Sent test at " .. os.date("%H:%M:%S"))
	end)
end })

-- 10. TOOLS
Tabs.Tools:Section({ Title = "Camera, Crowd & Performance" })
Tabs.Tools:Slider({ Title = "Camera Distance", Value = { Min = 5, Max = 25, Default = 12 }, Step = 1, Callback = function(v)
	local lp = getLP()
	if lp then lp.CameraMinZoomDistance = tonumber(v) or 12; lp.CameraMaxZoomDistance = tonumber(v) or 12 end
end })
Tabs.Tools:Toggle({ Title = "Remove Other Players In Public Servers", Value = true, Callback = function(v)
	C.HidePlayers = (v == true); if Crowd and Booted.ready then task.spawn(function() Crowd:tick() end) end
end })
Tabs.Tools:Dropdown({ Title = "FPS Cap (needs setfpscap)", Values = { "Off", "3", "5", "10", "15", "30", "60" }, Value = "Off", Callback = function(o)
	local v = tonumber(o); if not v then return end
	local cap = setfpscap or (getgenv and getgenv().setfpscap)
	if cap then pcall(cap, v) else notify("FPS cap", "This executor has no setfpscap.") end
end })
Tabs.Tools:Toggle({ Title = "Black Screen / Performance Mode", Value = false, Callback = function(v) setPerformanceMode(v == true) end })
Tabs.Tools:Button({ Title = "Restore Normal Camera", Callback = function()
	pcall(function()
		local lp = getLP()
		local cam = App.Workspace.CurrentCamera; local hum = lp and lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
		if cam then cam.CameraType = Enum.CameraType.Custom; if hum then cam.CameraSubject = hum end end
	end)
end })

-- 11. CONFIGS
Tabs.Configs:Section({ Title = "Settings Storage & Named Configs" })
Tabs.Configs:Toggle({ Title = "Save My Settings For This Account", Value = true, Callback = function(v) C.SaveSettings = (v == true) end })
Tabs.Configs:Button({ Title = "Everything Off", Callback = function()
	UI.paused = true
	C.BabyFarm, C.PetFarm, C.HatchEggs, C.AutoBuyEggs, C.ShopAuto, C.AutoBuyFood, C.PrefBuy, C.AutoPen, C.PenClaim, C.PenEggs, C.Potion, C.BucksPotion, C.AgingPotion, C.Neon, C.Mega, C.ReleaseAuto, C.PayAuto, C.AutoRejoin, C.AutoReconnect = false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false
	syncFarmToggles("Everything Off")
	notify("Preset", "Automatic switches turned off.")
end })
Tabs.Configs:Input({ Title = "Config Name", Value = "", Callback = function(v) UI.profileName = tostring(v or "") end })
Tabs.Configs:Button({ Title = "Save Named Config", Callback = function() if UI.profile then UI.profile("save") end end })
Tabs.Configs:Button({ Title = "Load Named Config", Callback = function() if UI.profile then UI.profile("load") end end })
Tabs.Configs:Button({ Title = "Delete Named Config", Callback = function() if UI.profile then UI.profile("delete") end end })

-- 12. SETTINGS
Tabs.Settings:Section({ Title = "Interface & General Settings" })
Tabs.Settings:Dropdown({ Title = "UI Colour Theme", Values = { "Dark", "Light", "Midnight", "Amethyst", "Rose", "Emerald" }, Value = "Dark", Callback = function(o)
	pcall(function() WindUI:SetTheme(tostring(o or "Dark")) end)
end })
Tabs.Settings:Slider({ Title = "Window Transparency", Value = { Min = 0, Max = 0.65, Default = 0 }, Step = 0.05, Callback = function(v)
	UI.transparency = tonumber(v) or 0
	pcall(function() Window:SetBackgroundTransparency(UI.transparency); Window:SetBackgroundImageTransparency(UI.transparency) end)
end })
Tabs.Settings:Toggle({ Title = "Hide UI", Value = false, Callback = function(v)
	pcall(function() if v and Window.Close then Window:Close() elseif not v and Window.Open then Window:Open() end end)
end })
Tabs.Settings:Toggle({ Title = "Hide Popups", Value = true, Callback = function(v) C.NoPopups = (v == true); if Popups and Booted.ready then task.spawn(function() Popups:apply() end) end end })
Tabs.Settings:Toggle({ Title = "Auto Rejoin A New Server When Stuck", Value = false, Callback = function(v) C.AutoRejoin = (v == true) end })
Tabs.Settings:Toggle({ Title = "Auto Reconnect After Disconnect", Value = false, Callback = function(v) C.AutoReconnect = (v == true) end })
Tabs.Settings:Toggle({ Title = "Anti-AFK", Value = true, Callback = function(v) C.AntiAFK = (v == true); if Floor then Floor:antiAfk(v == true) end end })
Tabs.Settings:Toggle({ Title = "Privacy Mode", Value = false, Callback = function(v) UI.privacy = (v == true) end })
Tabs.Settings:Button({ Title = "Rejoin This Server", Callback = function()
	local lp = getLP()
	if lp then pcall(function() App.TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, lp) end) end
end })
Tabs.Settings:Button({ Title = "Stop Script + Close UI", Callback = function() if _G.__EventSploitPetFarm then _G.__EventSploitPetFarm.destroy() end end })

-- 13. SUPPORT
Tabs.Support:Section({ Title = "Diagnostics, Log & Notifications" })
UI.refs.PLog = Tabs.Support:Paragraph({ Title = "RECENT ACTIVITY LOG", Desc = "—" })
UI.refs.Notices = Tabs.Support:Paragraph({ Title = "RECENT NOTIFICATIONS", Desc = "No notifications in this session." })
Tabs.Support:Button({ Title = "Copy Problem Report", Callback = function()
	local lines = { "EventSploit Pet Farm — local report", "Status: " .. tostring(S.status), "Pet tasks: " .. tostring(S.petDone), "Baby tasks: " .. tostring(S.babyDone) }
	for i = math.min(120, #S.log), 1, -1 do lines[#lines + 1] = S.log[i] end
	safeClipboard(table.concat(lines, "\n")); notify("Problem report", "Copied locally.")
end })

-- 14. FAVORITES
Tabs.Favorites:Section({ Title = "Quick Access & Recent" })
UI.refs.RecentCats = Tabs.Favorites:Paragraph({ Title = "RECENTLY VISITED & FEATURES", Desc = "Ready." })

-- ================================================================================================
-- NEEDS, FURNITURE (BOWL RULES + HOUSING HEAD CFRAME + TASK PLATFORMS), FOOD & FARM LOOP
-- ================================================================================================
local function needTable(subject)
	local d = me(); local am = d and d.ailments_manager; if not am then return nil end
	return subject.kind == "baby" and am.baby_ailments or (am.ailments or {})[subject.unique]
end
local function needsOf(subject) local out = {}; for k in pairs(needTable(subject) or {}) do out[#out + 1] = k end; return out end
local function hasNeed(subject, need) local t = needTable(subject); return t ~= nil and t[need] ~= nil end
local function needEntry(subject, need) local t = needTable(subject); return t and t[need] end
local function anyNeed(list, need) for _, s in ipairs(list) do if hasNeed(s, need) then return true end end; return false end
local function subjectChar(subject)
	local lp = getLP()
	if subject.kind == "baby" then return lp and lp.Character end
	local w = wrapperOf(subject.unique); return w and w.char
end
local function waitCleared(subjects, need, timeout)
	local t0 = os.clock()
	while alive() and os.clock() - t0 < timeout do
		local left = false; for _, s in ipairs(subjects) do if hasNeed(s, need) then left = true; break end end
		if not left then return true end; task.wait(0.5)
	end
	return false
end
local function inOwnHouse() local lp = getLP(); return location() == "housing" and lp and (houseOwner() == nil or houseOwner() == lp) end

Pref = { parkedNeeds = {} }
local function blocked(subject, need)
	local u = S.backoff and S.backoff[subject.key .. "|" .. need]
	if u and os.clock() < u then return true end
	return Pref:parked(subject, need)
end
local function fail(subject, need, why)
	S.backoff = S.backoff or {}; S.streak = S.streak or {}
	local k = subject.key .. "|" .. need; S.streak[k] = (S.streak[k] or 0) + 1
	local wait = ({ 15, 30, 60 })[math.min(S.streak[k], 3)]; S.backoff[k] = os.clock() + wait
	log(("%s %s: %s (retry in %ds)"):format(subject.kind or "?", need, why or "failed", wait))
end
local function succeed(subject, need)
	if S.streak and S.backoff then local k = subject.key .. "|" .. need; S.streak[k], S.backoff[k] = nil, nil end
end
function Pref:parkKey(subject, need)
	local e = needEntry(subject, need)
	return e and e.created_timestamp and (subject.key .. "|" .. need .. "|" .. tostring(e.created_timestamp)) or nil
end
function Pref:park(subject, need, why, secs)
	local k = self:parkKey(subject, need)
	if k and not self:parked(subject, need) then self.parkedNeeds[k] = os.clock() + (secs or 600); log(("%s %s: %s — set aside"):format(subject.kind or "pet", need, why)) end
end
function Pref:parked(subject, need) local k = self:parkKey(subject, need); return k ~= nil and (self.parkedNeeds[k] or 0) > os.clock() end
function Pref.progress(subject, need)
	local e = needEntry(subject, need); if not e then return 1 end
	local p, rate, ts = tonumber(e.progress) or 0, tonumber(e.rate) or 0, tonumber(e.rate_timestamp) or -1
	if rate > 0 and ts > 0 then p += rate * math.max(0, App.Workspace:GetServerTimeNow() - ts) end
	return p
end
function Pref:of(subject, need)
	local e = needEntry(subject, need); local p = e and type(e.components) == "table" and e.components.preference
	if type(p) == "table" and p.item_kind then return p.item_category, p.item_kind end
	return nil
end
function Pref:matches(want, have)
	if G.PIH then local ok, r = pcall(G.PIH.is_correct_item, want, have); if ok and r ~= nil then return r == true end end
	return want == have
end
function Pref:owned(cat, kind)
	local d = me()
	for _, it in pairs(d and d.inventory[cat] or {}) do
		if self:matches(kind, it.kind or it.id) and not isLocked(it) and os.clock() - ((S.foodTaken and S.foodTaken[it.unique]) or -1e9) > 20 then return it end
	end
	return nil
end
function Pref:get(cat, kind)
	local it = self:owned(cat, kind); if it or not C.PrefBuy or cat == "pets" then return it end
	local e = G.IDB and G.IDB[cat] and G.IDB[cat][kind]; local cost = e and tonumber(e.cost)
	if not (cost and cost >= 0 and not e.currency_id and G.Hot.items and G.Hot.items[kind]) then return nil end
	if cost > C.PrefMax or bucks() - cost < C.KeepBucks then return nil end
	invoke("ShopAPI/BuyItem", cat, kind, { buy_count = 1 }); task.wait(1); return self:owned(cat, kind)
end

Kinds = { labelToId = {}, all = {}, ready = false }
function Kinds:build()
	local agg = {}
	for _, p in ipairs(allPets()) do
		if not p.egg then local a = agg[p.id] or { id = p.id, name = p.name, n = 0 }; a.n += 1; agg[p.id] = a end
	end
	local rows, seen = {}, {}; for _, a in pairs(agg) do rows[#rows + 1] = a end
	table.sort(rows, function(x, y) if x.n ~= y.n then return x.n > y.n end return x.name < y.name end)
	local map = {}
	for _, a in ipairs(rows) do
		local label = a.name; if seen[label] then label = a.name .. " (" .. a.id .. ")" end
		seen[label] = true; a.label = label; map[label] = a.id
	end
	self.all, self.labelToId, self.ready = rows, map, true
end
function Kinds:idOf(label) if not label or label == "Any" then return nil end; return self.labelToId[label] end
function Kinds:refresh(filter)
	local f = tostring(filter or ""):lower(); local opts = {}
	for _, a in ipairs(self.all) do
		if f == "" or a.label:lower():find(f, 1, true) or a.id:lower():find(f, 1, true) then opts[#opts + 1] = a.label; if #opts >= 150 then break end end
	end
	local withAny = { "Any" }; for _, o in ipairs(opts) do withAny[#withAny + 1] = o end
	ui(function()
		for _, ref in ipairs({ UI.refs.DFarmKinds, UI.refs.DPriority, UI.refs.DPotionKinds, UI.refs.DPenPriority, UI.refs.DPenExclude, UI.refs.DNeonKinds, UI.refs.DReleaseKinds, UI.refs.DTradeKind }) do
			if ref and type(ref.Refresh) == "function" then pcall(function() ref:Refresh(opts) end) end
		end
		if UI.refs.DPetKind and type(UI.refs.DPetKind.Refresh) == "function" then pcall(function() UI.refs.DPetKind:Refresh(withAny) end) end
	end)
end

PetList = { labelToUnique = {}, ready = false }
function PetList:refresh(filter)
	local f = tostring(filter or ""):lower(); local rows, markLabels, markMap = {}, {}, {}
	for _, p in ipairs(allPets()) do
		if not p.egg then
			local mLbl = p.name .. " · " .. versionOf(p) .. " [" .. tostring(p.unique) .. "]"
			markLabels[#markLabels + 1] = mLbl; markMap[mLbl] = p.unique
			if f == "" or p.name:lower():find(f, 1, true) or p.id:lower():find(f, 1, true) then rows[#rows + 1] = p end
		end
	end
	table.sort(rows, function(a, b) return a.age < b.age end)
	local opts, map = { "Auto" }, {}
	for _, p in ipairs(rows) do
		local label = ("%s%s · %s [%s]"):format(versionPrefix(p), p.name, Const.AgeName[p.age] or tostring(p.age), p.unique:sub(-5))
		map[label] = p.unique; opts[#opts + 1] = label; if #opts > 150 then break end
	end
	self.labelToUnique, self.ready, UI.markMap = map, true, markMap
	ui(function()
		if UI.refs.DPet1 and type(UI.refs.DPet1.Refresh) == "function" then pcall(function() UI.refs.DPet1:Refresh(opts) end) end
		if UI.refs.DPet2 and type(UI.refs.DPet2.Refresh) == "function" then pcall(function() UI.refs.DPet2:Refresh(opts) end) end
		if UI.refs.MarkPick and type(UI.refs.MarkPick.Refresh) == "function" then pcall(function() UI.refs.MarkPick:Refresh(markLabels) end) end
	end)
end
function PetList:uniqueOf(label)
	if not label or label == "Auto" then return nil end
	if self.labelToUnique[label] then return self.labelToUnique[label] end
	local tag = tostring(label):match("%[(%w+)%]$"); if not tag then return nil end
	for _, p in ipairs(allPets()) do if p.unique:sub(-#tag) == tag then self.labelToUnique[label] = p.unique; return p.unique end end
	return nil
end

function UI.markPath()
	local lp = getLP()
	return "EventSploit/petmarks_" .. tostring(lp and lp.UserId or 0) .. ".json"
end
function UI.loadMarks()
	if type(isfile) ~= "function" or type(readfile) ~= "function" then UI.markStorage = "Memory only"; UI.petMarksReady = true; return end
	local ok = pcall(function()
		if isfile(UI.markPath()) then
			local data = App.HttpService:JSONDecode(readfile(UI.markPath()))
			if type(data) == "table" then
				for _, k in ipairs({ "favorites", "protectedPets" }) do
					for id, v in pairs(data[k] or {}) do if type(id) == "string" and v == true then UI[k][id] = true end end
				end
			end
		end
	end)
	UI.petMarksReady = ok; UI.markStorage = ok and "Local storage" or "Memory only"
end
function UI.saveMarks()
	pcall(function()
		if not (writefile and makefolder and isfolder) then return end
		if not isfolder("EventSploit") then makefolder("EventSploit") end
		writefile(UI.markPath(), App.HttpService:JSONEncode({ favorites = UI.favorites, protectedPets = UI.protectedPets }))
	end)
end
function UI.markPet(key)
	if not UI.petMarksReady then return end
	local id = UI.markMap and UI.markMap[UI.markChoice]; local p = id and petByUnique(id); if not p then return end
	UI[key][id] = not UI[key][id] or nil; UI.saveMarks(); notify("Pet marks", p.name .. (UI[key][id] and " marked" or " unmarked"))
end

Floor = { model = nil, tiles = {}, inner = nil, innerTop = nil, lastGood = nil, caught = 0, conn = nil, tick = 0, travelling = false }
local function grayTile(name, parent)
	local p = Instance.new("Part"); p.Name = name; p.Anchored, p.CanCollide, p.CanTouch, p.CastShadow = true, true, false, false
	p.Size = Vector3.new(Const.FloorTile, 2, Const.FloorTile); p.Material = Enum.Material.SmoothPlastic; p.Color = Const.FloorGray
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth; p.Parent = parent; return p
end
function Floor:feetY() local _, hrp, hum = char(); return (hrp and hum) and (hrp.Position.Y - hum.HipHeight - hrp.Size.Y / 2) or nil end
function Floor:build()
	if self.model and self.model.Parent then return end
	local m = Instance.new("Model"); m.Name = "EventSploitFarmFloor"; self.tiles = {}; local half = (Const.FloorGrid - 1) / 2
	for i = 0, Const.FloorGrid - 1 do for j = 0, Const.FloorGrid - 1 do
		local t = grayTile("Map", m); t.CFrame = CFrame.new(Const.MapCenter.X + (i - half) * Const.FloorTile, Const.FloorTop - 1, Const.MapCenter.Z + (j - half) * Const.FloorTile); self.tiles[#self.tiles + 1] = t
	end end
	self.inner = grayTile("Interior", m); self.inner.CFrame = CFrame.new(0, -4000, 0); m.Parent = App.Workspace; self.model = m
end
function Floor:onFloor() local _, hrp = char(); if not (self.model and hrp) or location() ~= "MainMap" then return false end; return hrp.Position.Y > Const.FloorTop and hrp.Position.Y < Const.FloorTop + 15 end
function Floor:underInterior()
	if not self.inner then return end
	if location() == "MainMap" then self.inner.CFrame = CFrame.new(0, -4000, 0); self.innerTop = nil; return end
	local _, hrp = char(); if not hrp then return end; local p = hrp.Position; local best, bestD
	for _, root in ipairs({ App.Workspace:FindFirstChild("Interiors"), App.Workspace:FindFirstChild("HouseInteriors") }) do
		for _, m in ipairs(root and root:GetChildren() or {}) do
			if m:IsA("Model") then local ok, cf, size = pcall(m.GetBoundingBox, m); if ok and size.Magnitude > 1 then local d = Vector3.new(cf.X - p.X, 0, cf.Z - p.Z).Magnitude; if not bestD or d < bestD then best, bestD = { cf = cf, size = size }, d end end end
		end
	end
	local feet = self:feetY() or p.Y; local top, cx, cz
	if best and bestD < 1500 then top = math.min(best.cf.Y - best.size.Y / 2, feet) - 2; cx, cz = best.cf.X, best.cf.Z else top, cx, cz = feet - 6, p.X, p.Z end
	self.inner.CFrame = CFrame.new(cx, top - 1, cz); self.innerTop = top
end
function Floor:arrived() self.lastGood = nil; if self.model then self:underInterior() end end
function Floor:step()
	if self.travelling or (G.IM and G.IM.entering) then return end
	local _, hrp, hum = char(); if not (hrp and hum) or hum.Health <= 0 then return end
	if hum.FloorMaterial ~= Enum.Material.Air and not hrp.Anchored and not hum.Sit then self.lastGood = hrp.CFrame end
	local y = hrp.Position.Y
	if y < -40 or y < App.Workspace.FallenPartsDestroyHeight + 50 then
		hrp.AssemblyLinearVelocity = Vector3.zero; hrp.CFrame = self.lastGood or CFrame.new(hrp.Position.X, Const.FloorTop + 4, hrp.Position.Z); self.caught += 1
	end
end
function Floor:apply()
	if C.TaskFloor == true then
		self:build(); self:arrived()
		if not self.conn then self.conn = App.RunService.Heartbeat:Connect(function(dt) self.tick += dt; if self.tick < 0.25 then return end; self.tick = 0; pcall(function() self:step() end) end) end
	else
		if self.conn then self.conn:Disconnect(); self.conn = nil end
		if self.model then self.model:Destroy(); self.model, self.inner, self.tiles = nil, nil, {} end
	end
end
function Floor:antiAfk(on)
	self.afkOn = on
	local lp = getLP()
	if not lp then return end
	local okV, VU = pcall(game.GetService, game, "VirtualUser")
	local function nudge() self.afkAt = os.clock(); if okV and VU then pcall(function() VU:CaptureController(); VU:ClickButton2(Vector2.new()) end) end end
	if not self.idledFn then
		self.idledFn = function() if self.afkOn and C.AntiAFK then nudge() end end
		track(lp.Idled:Connect(self.idledFn))
	end
	if on and not self.afkLoop then
		self.afkLoop, self.afkAt = true, os.clock()
		task.spawn(function() while alive() and self.afkOn do task.wait(30); if self.afkOn and C.AntiAFK and os.clock() - (self.afkAt or 0) > 480 then nudge() end end; self.afkLoop = false end)
	end
end

local lastTrip = 0
local function settle(timeout)
	local t0 = os.clock()
	while os.clock() - t0 < (timeout or 4) do local _, hrp, hum = char(); if hrp and hum and not hrp.Anchored and hum.FloorMaterial ~= Enum.Material.Air then return true end; task.wait(0.2) end
	return false
end
local function atDest(dest, owner)
	local lp = getLP()
	if location() ~= dest then return false end
	if dest ~= "housing" then return true end
	local o = houseOwner(); return o == (owner or lp) or (o == nil and (owner or lp) == lp)
end
local function goTo(dest, owner, extra)
	local lp = getLP()
	if not (G.IM and G.IM.enter and lp) then return false end
	if atDest(dest, owner) then return true end
	local gap = 0.6 - (os.clock() - lastTrip); if gap > 0 then task.wait(gap) end
	local door, opts = "MainDoor", extra or {}
	if dest == "MainMap" then door = "Neighborhood!MainDoor" elseif dest == "housing" then opts.house_owner = owner or lp end
	unseat(); setStatus("Travelling to " .. tostring(dest)); Floor.travelling = true; lastTrip = os.clock()
	local done = false
	task.spawn(function() pcall(function() (setthreadidentity or set_thread_identity or setidentity)(2) end); pcall(G.IM.enter, dest, door, opts); done = true end)
	local t = 0; while not done and t < 25 do t += task.wait(0.2) end
	if atDest(dest, owner) then settle(3) end
	Floor.travelling = false; if atDest(dest, owner) then Floor:arrived(); return true end; return false
end
local function tpTo(pos)
	unseat(); local _, hrp = char(); if not hrp then return end
	local goal = pos + Vector3.new(0, 3, 0); hrp.AssemblyLinearVelocity = Vector3.zero
	if C.Glide and G.TS and (hrp.Position - goal).Magnitude > 6 then
		local dur = math.clamp((hrp.Position - goal).Magnitude / math.max(20, tonumber(C.GlideSpeed) or 160), 0.2, 2)
		local tw = G.TS:Create(hrp, TweenInfo.new(dur, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { CFrame = CFrame.new(goal) })
		tw:Play()
		local elapsedT = 0
		while tw.PlaybackState == Enum.PlaybackState.Playing and elapsedT < (dur + 0.5) do
			elapsedT += task.wait(0.1)
		end
		pcall(function() tw:Cancel() end)
	end
	hrp.CFrame = CFrame.new(goal)
end
local function anchorPos(key)
	S.anchorCache = S.anchorCache or {}; local node = App.Workspace:FindFirstChild("StaticMap")
	for _, seg in ipairs(Const.AnchorPath[key] or {}) do node = node and node:FindFirstChild(seg) end
	if node and node:IsA("BasePart") then S.anchorCache[key] = node.Position end
	return S.anchorCache[key] or Const.AnchorFallback[key]
end
local function floorSpot(key) local a = anchorPos(key or "bored"); return Vector3.new(a.X, Const.FloorTop, a.Z) end
goFloor = function(key)
	if not (C.TaskFloor == true and Floor.model) then return false end
	if location() ~= "MainMap" and not goTo("MainMap") then return false end
	local target = floorSpot(key); local _, hrp = char(); if not hrp then return false end
	unseat(); setStatus("Going up to the task platform"); tpTo(target); settle(2); task.wait(0.5); return Floor:onFloor()
end
function Floor:goManual()
	if not G.ready or C.TaskFloor ~= true then return end
	Lock:run(function() goFloor() end)
end
function Floor.teleport(dest, spot, label)
	Lock:run(function()
		setStatus("Teleport: " .. tostring(label)); S.tpPauseUntil = C.TpPause and (os.clock() + 180) or nil
		local ok = true; if dest then ok = goTo(dest) end
		if ok and spot then
			if location() ~= "MainMap" then ok = goTo("MainMap") end
			local p = App.Workspace:FindFirstChild("StaticMap") and App.Workspace.StaticMap:FindFirstChild("TeleportLocations") and App.Workspace.StaticMap.TeleportLocations:FindFirstChild(spot)
			if p then tpTo(p.Position) end
		end
	end)
end

local BABY = { kind = "baby", key = "baby" }
local function petSubject(u) return { kind = "pet", key = u, unique = u } end
local function teamOf(s) return s.kind == "baby" and "Babies" or "Pets" end

local function behaviorsFor(model)
	local kind = model:GetAttribute("furniture_kind"); if not (kind and G.AFH) then return {} end
	local ok, list = pcall(G.AFH.get_behaviors_from_kind, kind, model)
	return ok and type(list) == "table" and list or {}
end
local function usableBy(model, need, teamName)
	local fdb = G.FDB and G.FDB[model:GetAttribute("furniture_kind")]
	if fdb and fdb.team_whitelist and not table.find(fdb.team_whitelist, teamName) then return false end
	for _, b in ipairs(behaviorsFor(model)) do
		if type(b) == "table" and type(b.ailment_to_boost) == "table" and b.ailment_to_boost[1] == need and not b.interaction_locking then
			if not b.team_whitelist or table.find(b.team_whitelist, teamName) then return true end
		end
	end
	return false
end

local function pickBowlBlock(model, need, skip)
	local ub = model and model:FindFirstChild("UseBlocks")
	if not ub then return nil end

	local mName = tostring(model.Name or ""):lower()
	local mKind = tostring(model:GetAttribute("furniture_kind") or ""):lower()
	local isModernBowl = mName:find("modernpetbowl", 1, true) or mKind:find("modern_pet_bowl", 1, true) or mKind:find("modernpetbowl", 1, true)
	local isFoodBowl = mName:find("petfoodbowl", 1, true) or mKind:find("pet_food_bowl", 1, true) or mKind:find("food_bowl", 1, true)
	local isWaterBowl = mName:find("petwaterbowl", 1, true) or mKind:find("pet_water_bowl", 1, true) or mKind:find("water_bowl", 1, true)

	local function validPart(partName)
		local p = ub:FindFirstChild(partName)
		if p and p:IsA("BasePart") and not (skip and skip[p]) then
			return p
		end
		return nil
	end

	if isModernBowl then
		if need == "thirsty" then
			local b2 = validPart("UseBlock2")
			if b2 then return b2 end
		elseif need == "hungry" then
			local b1 = validPart("UseBlock")
			if b1 then return b1 end
		end
	end

	if need == "hungry" and isFoodBowl then
		local b = validPart("UseBlock")
		if b then return b end
	elseif need == "thirsty" and isWaterBowl then
		local b = validPart("UseBlock")
		if b then return b end
	end

	for _, b in ipairs(ub:GetChildren()) do
		if b:IsA("BasePart") and not (skip and skip[b]) then
			return b
		end
	end
	return nil
end

local function findFurniture(need, teamName, skip, from)
	if not G.FMT then return nil end
	local ok, list = pcall(G.FMT.get_furniture_models_list); if not ok or type(list) ~= "table" then return nil end
	local _, hrp = char(); local o = from or (hrp and hrp.Position); local best, bestBlock, bestD
	for _, m in ipairs(list) do
		local mName = tostring(m.Name or ""):lower()
		local mKind = tostring(m:GetAttribute("furniture_kind") or ""):lower()
		local isBowlKind = (need == "hungry" or need == "thirsty") and (
			mName:find("modernpetbowl", 1, true) or mKind:find("modern_pet_bowl", 1, true) or mKind:find("modernpetbowl", 1, true)
			or mName:find("petfoodbowl", 1, true) or mKind:find("pet_food_bowl", 1, true)
			or mName:find("petwaterbowl", 1, true) or mKind:find("pet_water_bowl", 1, true)
		)
		if m.Parent and m:GetAttribute("furniture_unique") and (usableBy(m, need, teamName) or isBowlKind) then
			local b = (need == "hungry" or need == "thirsty") and pickBowlBlock(m, need, skip) or nil
			if b then
				local d = o and (b.Position - o).Magnitude or 0
				if not bestD or d < bestD then best, bestBlock, bestD = m, b, d end
			else
				local ub = m:FindFirstChild("UseBlocks")
				for _, blk in ipairs(ub and ub:GetChildren() or {}) do
					if blk:IsA("BasePart") and not (skip and skip[blk]) then
						local d = o and (blk.Position - o).Magnitude or 0
						if not bestD or d < bestD then best, bestBlock, bestD = m, blk, d end
					end
				end
			end
		end
	end
	return best, bestBlock
end
local function started(subject, need)
	local e = needEntry(subject, need)
	return e == nil or (tonumber(e.rate) or 0) > 0
end
local function useGroup(assign, need, anchor, during)
	local lp = getLP()
	table.sort(assign, function(a, b) return a.subject.kind == "pet" and b.subject.kind ~= "pet" end)
	local isHousing = (location() == "housing")
	local owner = isHousing and (houseOwner() or lp) or nil
	local hcf = headCFrame()
	tpTo((anchor or assign[1].block.Position) + Vector3.new(3, -2, 3))
	task.wait(0.4)
	for _, a in ipairs(assign) do
		local model = subjectChar(a.subject)
		if model then
			local unique, block = a.model:GetAttribute("furniture_unique"), a.block
			local actCFrame = (isHousing and hcf) or block.CFrame
			task.spawn(function()
				if owner then
					invoke("HousingAPI/ActivateFurniture", owner, unique, block.Name, { cframe = actCFrame }, model)
				else
					invoke("HousingAPI/ActivateInteriorFurniture", unique, block.Name, { cframe = block.CFrame }, model)
				end
			end)
			task.wait(0.35)
		end
	end
	local t0, going = os.clock(), {}
	while os.clock() - t0 < 8 do
		going = {}
		for _, a in ipairs(assign) do
			if started(a.subject, a.need or need) then going[#going + 1] = a end
		end
		if #going == #assign then break end
		task.wait(0.5)
	end
	local t1, seated, quickAt = os.clock(), {}, 0
	for _, a in ipairs(assign) do seated[a.subject.key] = true end
	while alive() and os.clock() - t1 < 40 do
		local left = false
		for _, a in ipairs(going) do if hasNeed(a.subject, a.need or need) then left = true; break end end
		if not left then break end
		if during and os.clock() - quickAt > 2 then quickAt = os.clock(); pcall(during, seated) end
		task.wait(0.5)
	end
	local set = {}
	for _, a in ipairs(going) do set[a.subject] = true end
	for _, a in ipairs(assign) do
		if a.subject.kind == "baby" then unseat() end
	end
	return set
end

Home = { placed = 0, perNeed = {}, autoDone = false }
function Home:place(need)
	local spec = Const.HomeKind[need]; if not (spec and G.FDB and G.FP and G.DL) or (self.perNeed[need] or 0) >= 3 then return false end
	local entry = G.FDB[spec.kind]; if not entry then return false end
	local okM, model = pcall(function() return G.DL.download("Furniture", entry.model_name):Clone() end); if not okM or not model then return false end
	local _, hrp = char(); local base = hrp and hrp.Position or Vector3.zero; local cf
	for _, off in ipairs({ Vector3.zero, Vector3.new(6, 0, 0), Vector3.new(-6, 0, 0), Vector3.new(0, 0, 6), Vector3.new(0, 0, -6) }) do
		local okP, res = pcall(G.FP.calculate_placement_on_floor, { is_first_placement = true, interval = 0.1, house = G.FP.get_house(), furniture = model, rotation = CFrame.new(), ray_position = base + off })
		if okP and res then cf = res; break end
	end
	pcall(function() model:Destroy() end); pcall(G.DL.release, "Furniture", entry.model_name)
	local placeCF = headCFrame() or cf
	if not placeCF then return false end
	local ok, res = invoke("HousingAPI/BuyFurnitures", { { kind = spec.kind, properties = { cframe = placeCF } } })
	if ok and type(res) == "table" and res.success == true then self.placed += 1; self.perNeed[need] = (self.perNeed[need] or 0) + 1; task.wait(1.2); return true end
	self.perNeed[need] = 3; return false
end
function Home:ensure(need, list)
	local spec = Const.HomeKind[need]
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
function Home:setupAll()
	if not goTo("housing") then return end; task.wait(1.5)
	for _, need in ipairs({ "hungry", "thirsty", "sleepy", "dirty", "toilet" }) do
		local _, b = findFurniture(need, "Pets", nil)
		if not b then self:place(need) end
	end
end

local function placesFor(need)
	local out = {}
	local function add(p) if not table.find(out, p) then out[#out + 1] = p end end
	if C.HomeTasks and Const.HomeKind[need] then add("housing") end
	add(location())
	for _, p in ipairs(Const.Places[need] or {}) do add(p) end
	return out
end

local function doFurniture(list, need, onlyPlaces, babyBusy, during)
	local function left()
		local out = {}
		for _, s in ipairs(list) do if hasNeed(s, need) then out[#out + 1] = s end end
		return out
	end
	for _, place in ipairs(onlyPlaces or placesFor(need)) do
		if not alive() or #left() == 0 then return true end
		if goTo(place) then
			if place == "housing" then
				task.wait(1.5)
				Home:ensure(need, left())
			end
			local bad = {}
			for _ = 1, 3 do
				local rest = left()
				if #rest == 0 then return true end
				local assign, taken = {}, setmetatable({}, { __index = bad })
				for _, s in ipairs(rest) do
					local model, block = findFurniture(need, teamOf(s), taken)
					if model and block then
						assign[#assign + 1] = { subject = s, model = model, block = block }
						taken[block] = true
					end
				end
				if #assign == 0 then break end
				local anchor = assign[1].block.Position
				for _, a in ipairs(assign) do if a.subject.kind == "pet" then anchor = a.block.Position; break end end
				setStatus(("%s -> %s (%s) in %s"):format(need, tostring(assign[1].model.Name), tostring(assign[1].block.Name), place))
				local going = useGroup(assign, need, anchor, during)
				for _, a in ipairs(assign) do
					if not going[a.subject] then bad[a.block] = true end
				end
			end
		end
	end
	return #left() == 0
end

local function foodOK(e, who)
	if who == "egg" then return not e.cannot_feed_to_egg end
	if who == "pet" then return not e.cannot_feed_to_pet and not e.can_only_feed_to_egg end
	return not e.cannot_feed_to_self and not e.can_only_feed_to_egg
end
local function foodFor(need, who)
	local d = me(); if not (d and G.IDB and G.IDB.food) then return nil end
	local best, bestCost
	for _, it in pairs(d.inventory and d.inventory.food or {}) do
		local e = G.IDB.food[it.id]
		if e and e.ailment_to_boost == need and foodOK(e, who) and not (G.Pots and G.Pots[it.id]) and not isLocked(it)
		   and os.clock() - (S.foodTaken[it.unique] or -1e9) > 20 then
			local c = tonumber(e.cost) or 999
			if not best or c < bestCost then best, bestCost = it, c end
		end
	end
	return best
end
local function cheapestShopFood(need, who)
	local best, bestCost; local minCost = need == "sick" and 0 or 1
	for id in pairs(G.Hot.items or {}) do
		local e = G.IDB and G.IDB.food and G.IDB.food[id]
		if e and not S.refusedFood[id] and e.ailment_to_boost == need and foodOK(e, who)
		   and type(e.cost) == "number" and e.cost >= minCost and not e.currency_id and not (G.Pots and G.Pots[id]) then
			if not best or e.cost < bestCost then best, bestCost = id, e.cost end
		end
	end
	if not best and G.IDB and G.IDB.food then
		local fallbacks = (need == "thirsty" and { "water", "chocolate_milk", "tea" })
			or (need == "hungry" and { "apple", "pizza", "donut" })
			or (need == "sick" and { "healing_apple" })
			or {}
		for _, id in ipairs(fallbacks) do
			local e = G.IDB.food[id]
			if e and not S.refusedFood[id] and foodOK(e, who) and not e.currency_id then
				return id
			end
		end
	end
	return best
end
local function getFood(need, who, subject)
	local function take(it) if it then S.foodTaken[it.unique] = os.clock() end; return it end
	if subject then
		local pcat, pkind = Pref:of(subject, need)
		if pkind then local it = Pref:get(pcat, pkind); if it then return take(it) end end
	end
	local item = foodFor(need, who); if item or not C.AutoBuyFood then return take(item) end
	local t = 0; while S.buyingFood and t < 10 do t += task.wait(0.2) end
	item = foodFor(need, who); if item then return take(item) end
	S.buyingFood = true
	for _ = 1, 3 do
		local id = cheapestShopFood(need, who); if not id then break end
		farmTrace(("Buying 3x %s for %s (%s)"):format(tostring(id), tostring(who), tostring(need)))
		local ok, res = invoke("ShopAPI/BuyItem", "food", id, { buy_count = 3 })
		if ok and (res == "success" or res == true) then break end
		S.refusedFood[id] = true
	end
	task.wait(1); S.buyingFood = false; return take(foodFor(need, who))
end
local function inInventory(cat, unique) local d = me(); return d and d.inventory and d.inventory[cat] and d.inventory[cat][unique] ~= nil end
local function babyEat(need)
	for _ = 1, 4 do
		if not hasNeed(BABY, need) then return true end
		local item = getFood(need, "baby", BABY); if not item then return false end
		setStatus("Baby " .. need .. ": " .. item.id); invoke("ToolAPI/Equip", item.unique, {}); task.wait(0.6)
		for _ = 1, 10 do
			invoke("ToolAPI/ServerUseTool", item.unique, "START"); task.wait(1.2); invoke("ToolAPI/ServerUseTool", item.unique, "END"); task.wait(0.5)
			if not hasNeed(BABY, need) then if inInventory("food", item.unique) then invoke("ToolAPI/Unequip", item.unique) end; return true end
			if not inInventory("food", item.unique) then break end
		end
	end
	return not hasNeed(BABY, need)
end
local function petRoot(u) local w = wrapperOf(u); return w and (w.char.PrimaryPart or w.char:FindFirstChild("HumanoidRootPart")) end
local function feedPet(u, item)
	local root = petRoot(u)
	local ok, obj = invoke("PetObjectAPI/CreatePetObject", G.FOOD, {
		unique_id = item.unique, pet_unique = u,
		spawn_cframe = root and root.CFrame * CFrame.new(0, 0, -2) or nil,
		additional_consume_uniques = {},
	})
	if not (ok and obj ~= nil) then return false end
	if type(obj) == "string" then
		for _ = 1, 10 do
			for _, m in ipairs(App.Workspace:GetDescendants()) do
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
local function ensureOut(u)
	if wrapperOf(u) and table.find(equippedPets(), u) then return true end
	if Farm and Farm:has(u) then return setEquipped(Farm:uniques()) end
	return setEquipped({ u })
end
local function feedWithItem(s, need)
	local p = petByUnique(s.unique); local item = getFood(need, (p and p.egg) and "egg" or "pet", s)
	if not item or not ensureOut(s.unique) then return false end
	setStatus("Pet " .. need .. ": " .. item.id)
	return feedPet(s.unique, item) and waitCleared({ s }, need, 15)
end
local function petsEat(pets, need, babyBusy)
	if need ~= "sick" and C.HomeTasks and C.PetFood ~= "Food items first" then
		doFurniture(pets, need, { "housing" }, babyBusy)
	end
	if need == "sick" or C.PetFood ~= "Free bowls only" then
		for _, s in ipairs(pets) do if hasNeed(s, need) then feedWithItem(s, need) end end
	end
end
local function together(a, b)
	local done = a == nil; local parent = coroutine.running()
	local th = a and task.spawn(function() pcall(a); done = true end)
	if th and not done then task.spawn(function() while not done and coroutine.status(parent) ~= "dead" do task.wait(0.5) end; if not done then pcall(task.cancel, th) end end) end
	if b then pcall(b) end
	local t0 = os.clock(); while not done and os.clock() - t0 < 40 do task.wait(0.2) end
	if not done and th then pcall(task.cancel, th) end
end
local function doMystery(subject, prefer)
	if not ensureOut(subject.unique) or not G.AC then return false end
	local w = wrapperOf(subject.unique); local okL, list = G.asGame(G.AC.get_ailments_for_pet, w)
	local m = okL and type(list) == "table" and list.mystery; if not m then return not hasNeed(subject, "mystery") end
	local action = m.action or (G.ADB and G.ADB.mystery and select(2, G.asGame(G.ADB.mystery.create_action, m)))
	if not action then return false end
	local okS, slots = G.asGame(function() return action:_get_ailment_slots(w) end)
	if not okS or type(slots) ~= "table" then return false end
	local bestI, bestR
	for i, kind in pairs(slots) do
		if not Const.Unsupported[kind] and not table.find(C.Skip, kind) then
			local r = (Const.Rank[kind] or 500) - ((prefer and prefer[kind]) and 1000 or 0)
			if not bestR or r < bestR then bestI, bestR = i, r end
		end
	end
	bestI = bestI or next(slots); if not bestI then return false end
	local key = (action.options and action.options.ailment_key) or m.ailment_key or "mystery"
	fire("AilmentsAPI/ChooseMysteryAilment", subject.unique, key, bestI, slots[bestI]); task.wait(1.2)
	return not hasNeed(subject, "mystery")
end
local function toyForPlay()
	local d = me(); local fc = G.ADB and G.ADB.play and G.ADB.play.filter_callback
	for _, it in pairs(d and d.inventory.toys or {}) do
		local e = G.IDB and G.IDB.toys and G.IDB.toys[it.id]
		if e and not isLocked(it) then
			local okF, pass = true, true; if fc then okF, pass = pcall(fc, e) end
			if okF and pass then return it end
		end
	end
	return nil
end
local function petPlay(subject, stay)
	local toy = toyForPlay(); if not toy then return false end
	if not stay then if C.TaskFloor == true and Floor.model then goFloor() elseif C.HomeTasks then goTo("housing") end end
	if not ensureOut(subject.unique) then return false end
	for _ = 1, 6 do
		if not hasNeed(subject, "play") then break end
		local _, hrp = char(); invoke("ToolAPI/Equip", toy.unique, {}); task.wait(0.4)
		invoke("PetObjectAPI/CreatePetObject", G.TOY, { unique_id = toy.unique, pet_unique = subject.unique, spawn_cframe = hrp and hrp.CFrame * CFrame.new(0, 1, -6) or nil })
		waitCleared({ subject }, "play", 7)
		local w = wrapperOf(subject.unique); if w and w.char then fire("PetObjectAPI/DropPetObject", w.char) end; task.wait(0.4)
	end
	invoke("ToolAPI/Unequip", toy.unique); return not hasNeed(subject, "play")
end
local function moveUntil(stillNeeded, seconds, radius, progressOf, during)
	local _, hrp, hum = char(); if not (hrp and hum) then return false end
	local origin, t0, i = hrp.Position, os.clock(), 0
	local lastP, movedAt = progressOf and progressOf() or 0, os.clock(); radius = radius or 16
	while alive() and not UI.paused and (os.clock() - t0) < seconds do
		if not stillNeeded() then return true end
		if progressOf then
			local p = progressOf()
			if p > lastP + 0.001 then lastP, movedAt = p, os.clock() elseif os.clock() - movedAt > 15 then break end
		end
		i += 1; hum:MoveTo(origin + Vector3.new((i % 2 == 0) and radius or -radius, 0, (i % 4 < 2) and radius / 2 or -radius / 2))
		if during then pcall(during) end; task.wait(2)
	end
	return not stillNeeded()
end
local function petWalk(pets, during)
	if C.TaskFloor == true and Floor.model then goFloor() elseif C.HomeTasks then goTo("housing") end
	ensureOut(pets[1].unique)
	for _, s in ipairs(pets) do
		local w = wrapperOf(s.unique)
		if w and w.char then
			local holdR = routerGet("AdoptAPI/HoldBaby")
			if holdR and holdR.InvokeServer then pcall(holdR.InvokeServer, holdR, w.char) end
			task.wait(0.25)
		end
	end
	setStatus("Holding & walking " .. #pets .. " pet(s)")
	return moveUntil(function() return anyNeed(pets, "walk") end, 90, nil, function()
		local sum = 0; for _, p in ipairs(pets) do sum += math.min(1, Pref.progress(p, "walk")) end; return sum
	end, during)
end
local function firstItem(cat, prefer)
	local d, pick = me(), nil
	for _, it in pairs(d and d.inventory[cat] or {}) do if not isLocked(it) then pick = pick or it; if it.id == prefer then return it end end end
	return pick
end
local function strollerSeats()
	local lp = getLP(); local out = {}
	for _, s in ipairs(App.CollectionService:GetTagged("StrollerSeat")) do if lp and lp.Character and s:IsDescendantOf(lp.Character) then out[#out + 1] = s end end
	return out
end
local function strollerRide(s, st, walkers, during)
	local lp = getLP(); local w = wrapperOf(s.unique); invoke("ToolAPI/Equip", st.unique, {})
	local seats, t = {}, 0; while #seats == 0 and t < 4 do seats = strollerSeats(); if #seats == 0 then t += task.wait(0.3) end end
	local ran = false
	if #seats > 0 and w and lp then
		local ok, res = invoke("AdoptAPI/UseStroller", lp, w.char, seats[1]); ran = ok and res ~= false; walkers = walkers or {}
		moveUntil(function() return hasNeed(s, "ride") or anyNeed(walkers, "walk") end, 90, nil, function()
			local sum = math.min(1, Pref.progress(s, "ride")); for _, p in ipairs(walkers) do sum += math.min(1, Pref.progress(p, "walk")) end; return sum
		end, during)
	end
	invoke("ToolAPI/Unequip", st.unique, {}); return ran
end
local function petRide(pets, walkers, during)
	if C.TaskFloor == true and Floor.model then goFloor() elseif C.HomeTasks then goTo("housing") end
	ensureOut(pets[1].unique)
	for _, s in ipairs(pets) do if alive() and hasNeed(s, "ride") then local item = firstItem("strollers", "stroller-default"); if item then strollerRide(s, item, walkers, during) end end end
	return not anyNeed(pets, "ride")
end
local function petMe(subject)
	if not ensureOut(subject.unique) then return false end
	local w = wrapperOf(subject.unique); local FPA = G.UIM and G.UIM.apps and G.UIM.apps.FocusPetApp; local ph = FPA and FPA.petting_handler
	if not (w and ph) then return false end
	setStatus("Petting the pet")
	if not G.asGame(function() FPA:capture_focus(w) end) then return false end; task.wait(0.8)
	local restored = false
	local function restore()
		if restored then return end; restored = true; ph.is_holding_pet_button = false; rawset(ph, "get_position", nil)
		G.asGame(function() FPA:release_focus() end); G.asGame(G.UIM.set_app_visibility, "FocusPetApp", false)
	end
	task.delay(20, restore)
	local centre, i = App.Workspace.CurrentCamera.ViewportSize * 0.5, 0
	rawset(ph, "get_position", function() i += 1; return centre + Vector2.new(math.sin(i) * 12, math.cos(i) * 12) end)
	ph.is_holding_pet_button = true
	task.spawn(function() G.asGame(function() ph:start_petting("pet_me") end) end)
	waitCleared({ subject }, "pet_me", 10); task.wait(0.3); restore(); return not hasNeed(subject, "pet_me")
end

Eggs = { ready = false }
function Eggs:done() return C.HatchCount > 0 and S.hatched >= C.HatchCount end
function Eggs:hatching() return (C.HatchEggs == true or C.AutoBuyEggs == true) and not self:done() end
function Eggs:build() self.ready = true end

Farm = { wasEgg = {}, readySince = {}, lastKind = {}, lastMark = 0, known = nil, warned = {} }
function Farm:count() return C.PetCount ~= "2 pets" and 1 or math.clamp(maxPets(), 1, 2) end
function Farm:uniques()
	if not (petFarmEnabled() or hatchEggsEnabled()) then return {} end
	local out = {}
	for i = 1, 2 do if S.slots[i] then out[#out + 1] = S.slots[i] end end
	return out
end
function Farm:has(u) return u ~= nil and (S.slots[1] == u or S.slots[2] == u) end
function Farm:seeAge(u)
	S.ageSeen = S.ageSeen or {}; local p = petByUnique(u); if not p or p.egg then return end
	local was = S.ageSeen[u]; if was and p.age > was then S.ageUps += p.age - was; if p.age >= 6 then S.grown += 1 end end
	S.ageSeen[u] = p.age
end
function Farm:slotValid(i, u, blockedSet)
	if not u or blockedSet[u] then return nil end
	local p = petByUnique(u)
	if not p or p.temp then return nil end
	if hatchEggsEnabled() then
		return p.egg == true and p or nil
	end
	if not petFarmEnabled() or p.egg then return nil end
	if p.age >= 6 and C.WhenGrown ~= "Keep farming it (bucks)" then return nil end
	local manualU = PetList and PetList:uniqueOf(C["Pet" .. i])
	if manualU and manualU ~= u then return nil end
	return p
end
function Farm:pickNewFor(i, blockedSet)
	local manualU = PetList and PetList:uniqueOf(C["Pet" .. i])
	if manualU and petFarmEnabled() then
		local mp = petByUnique(manualU)
		if mp and not blockedSet[manualU] and not mp.egg and (mp.age < 6 or C.WhenGrown == "Keep farming it (bucks)") then
			return mp
		end
	end
	for _, p in ipairs(allPets()) do
		if not blockedSet[p.unique] and not p.temp then
			if hatchEggsEnabled() and p.egg then
				return p
			elseif not hatchEggsEnabled() and petFarmEnabled() and not p.egg and (p.age < 6 or C.WhenGrown == "Keep farming it (bucks)") then
				return p
			end
		end
	end
	return nil
end
function Farm:ensure()
	if not (petFarmEnabled() or hatchEggsEnabled()) then
		S.slots = {}
		return
	end
	for _, u in ipairs(self:uniques()) do self:seeAge(u) end
	local n = self:count()
	local d = me()
	local pen = d and d.idle_progression_manager and d.idle_progression_manager.active_pets or {}
	local taken, list = {}, {}

	for i = 1, n do
		local blockedSet = {}
		for u in pairs(taken) do blockedSet[u] = true end
		for u in pairs(pen) do blockedSet[u] = true end

		local picked = nil
		if C.StickyPet == true then
			picked = self:slotValid(i, S.slots[i], blockedSet)
		end
		if not picked then
			picked = self:pickNewFor(i, blockedSet)
		end

		if picked then
			if S.slots[i] ~= picked.unique then
				S.slots[i] = picked.unique
				farmTrace(("Slot %d selected: %s%s (%s)"):format(i, versionPrefix(picked), picked.name, picked.egg and "egg" or ("Age " .. tostring(picked.age))))
			end
			taken[picked.unique] = true
			list[#list + 1] = picked.unique
		else
			S.slots[i] = nil
		end
	end
	for i = n + 1, 2 do S.slots[i] = nil end
	if #list > 0 then setEquipped(list) end
end

local function farmPets()
	local out = {}
	if petFarmEnabled() or hatchEggsEnabled() then
		for _, u in ipairs(Farm:uniques()) do out[#out + 1] = petSubject(u) end
	end
	return out
end
local function sideJobs(except, tried, away, busy, quick)
	tried = tried or {}
	local function want(s, n) return n ~= except and not (busy and busy[s.key]) and hasNeed(s, n) and not table.find(C.Skip, n) and not blocked(s, n) and not tried[s.key .. "|" .. n] and not (away and away()) end
	local function did(s, n) if not hasNeed(s, n) then succeed(s, n) else tried[s.key .. "|" .. n] = true end end
	if babyFarmEnabled() and team() == "Babies" then for _, n in ipairs({ "hungry", "thirsty", "sick" }) do if want(BABY, n) then babyEat(n); did(BABY, n) end end end
	for _, s in ipairs(farmPets()) do
		if want(s, "mystery") then doMystery(s); did(s, "mystery") end
		for _, n in ipairs({ "hungry", "thirsty", "sick" }) do if want(s, n) and (n == "sick" or C.PetFood ~= "Free bowls only") then feedWithItem(s, n); did(s, n) end end
		if not quick then if want(s, "play") then petPlay(s, true); did(s, "play") end; if want(s, "pet_me") then petMe(s); did(s, "pet_me") end end
	end
end
local function doArea(need, subjects)
	local a = Const.Area[need]
	if a.usePlatform and C.TaskFloor == true and Floor.model then
		if not goFloor(a.anchor) then return false end
	else
		if not goTo(a.dest) then return false end
		if a.anchor then tpTo(anchorPos(a.anchor)) end
	end
	setStatus(("%s at %s"):format(need, a.anchor or a.dest))
	local t0, tried = os.clock(), {}; local function away() return not a.usePlatform and location() ~= a.dest and not (G.IM and G.IM.entering) end
	while alive() and UI.paused ~= true and anyFarmEnabled() and os.clock() - t0 < 150 do
		if not anyNeed(subjects, need) then break end
		sideJobs(need, tried, away)
		if away() then goTo(a.dest) end
		task.wait(1)
	end
	return not anyNeed(subjects, need)
end

local function collectJobs()
	if UI.paused == true or not anyFarmEnabled() then return {} end
	local list = {}
	if babyFarmEnabled() and team() == "Babies" then list[#list + 1] = BABY end
	if petFarmEnabled() or hatchEggsEnabled() then
		for _, u in ipairs(Farm:uniques()) do list[#list + 1] = petSubject(u) end
	end
	local byNeed, order = {}, {}
	for _, s in ipairs(list) do
		for _, n in ipairs(needsOf(s)) do
			if Const.Rank[n] and not table.find(C.Skip, n) and not Const.Unsupported[n] and not blocked(s, n) then
				if not byNeed[n] then byNeed[n] = {}; order[#order + 1] = n end
				table.insert(byNeed[n], s)
			end
		end
	end
	table.sort(order, function(a, b) return (Const.Rank[a] or 99) < (Const.Rank[b] or 99) end)
	local jobs = {}; for _, n in ipairs(order) do jobs[#jobs + 1] = { need = n, subjects = byNeed[n] } end
	return jobs
end

local function runJob(job)
	if UI.paused == true or not anyFarmEnabled() then return end
	local need, subs = job.need, job.subjects
	local babies, pets = {}, {}
	for _, s in ipairs(subs) do if s.kind == "baby" then babies[#babies + 1] = s else pets[#pets + 1] = s end end
	local quickTried = {}
	local function during(busy) sideJobs(need, quickTried, nil, busy, true) end
	farmTrace(("Running job '%s' on %d subject(s)"):format(tostring(need), #subs))

	if Const.Area[need] then
		doArea(need, subs)
	elseif need == "hungry" or need == "thirsty" or need == "sick" then
		together(babies[1] and function() babyEat(need) end or nil,
			pets[1] and function() petsEat(pets, need, babies[1] ~= nil) end or nil)
		local rest = {}
		for _, s in ipairs(subs) do
			if hasNeed(s, need) and (need == "sick" or s.kind == "pet") then rest[#rest + 1] = s end
		end
		if #rest > 0 then doFurniture(rest, need, nil, nil, during) end
	elseif need == "mystery" then
		for _, s in ipairs(pets) do doMystery(s) end
	elseif need == "play" then
		for _, s in ipairs(pets) do petPlay(s) end
	elseif need == "walk" then
		if pets[1] then petWalk(pets, during) end
	elseif need == "ride" then
		if pets[1] then petRide(pets, nil, during) end
	elseif need == "pet_me" then
		for _, s in ipairs(pets) do petMe(s) end
	else
		doFurniture(subs, need, nil, nil, during)
	end

	for _, s in ipairs(subs) do
		if hasNeed(s, need) then fail(s, need, "not cleared")
		else succeed(s, need); if s.kind == "baby" then S.babyDone += 1 else S.petDone += 1 end; farmTrace(("Completed %s (%s)"):format(tostring(need), tostring(s.kind))) end
	end
end

Potion = { at = 0 }
function Potion:tick()
	if not (C.Potion == true or C.BucksPotion == true or C.AgingPotion == true) or os.clock() - self.at < 1.5 then return end
	self.at = os.clock(); local d = me(); if not d then return end
	local petId = equippedPets()[1]; if not petId then return end
	local ageList, tinyList = {}, {}
	for uid, it in pairs(d.inventory.food or {}) do
		if type(it) == "table" then
			if it.id == "pet_age_potion" then table.insert(ageList, uid)
			elseif it.id == "tiny_pet_age_potion" then table.insert(tinyList, uid) end
		end
	end
	if #ageList > 0 then local mainId = table.remove(ageList, 1); invoke("PetObjectAPI/CreatePetObject", G.FOOD, { pet_unique = petId, unique_id = mainId, additional_consume_uniques = ageList }); S.potions += 1 end
	if #tinyList > 0 then local mainId = table.remove(tinyList, 1); invoke("PetObjectAPI/CreatePetObject", G.FOOD, { pet_unique = petId, unique_id = mainId, additional_consume_uniques = tinyList }); S.potions += 1 end
end

Neon = {}
function Neon:tick()
	if not (C.Neon == true or C.Mega == true) then return end
	local groups = {}
	for _, p in ipairs(allPets()) do
		if not p.egg and p.age >= 6 and not p.mega and not Farm:has(p.unique) and not isLocked(p.item) then
			local ver = p.neon and "neon" or "regular"
			if (ver == "regular" and C.Neon == true) or (ver == "neon" and C.Mega == true) then local k = p.id .. "|" .. ver; groups[k] = groups[k] or {}; table.insert(groups[k], p) end
		end
	end
	for _, list in pairs(groups) do
		if #list >= 4 then
			local ok, newU = invoke("PetAPI/DoNeonFusion", { list[1].unique, list[2].unique, list[3].unique, list[4].unique })
			if ok and newU then if list[1].neon then S.megas += 1 else S.neons += 1 end end; return
		end
	end
end

Pen = { at = 0, claimAt = 0 }
function Pen:tick()
	if not (C.PenClaim == true or C.AutoPen == true) or os.clock() - self.at < 30 then return end
	self.at = os.clock(); local d = me(); local ipm = d and d.idle_progression_manager; if not ipm then return end
	if C.PenClaim == true and type(ipm.active_pets) == "table" and next(ipm.active_pets) and (ipm.age_up_pending or os.clock() - self.claimAt > 1200) then
		fire("IdleProgressionAPI/CommitAllProgression", true); self.claimAt = os.clock()
	end
end

Release = { lastAt = 0, collectAt = 0 }
function Release:manual() notify("Release", "Release check triggered.") end
function Release:collect()
	if os.clock() - self.collectAt < 10 then return end; self.collectAt = os.clock()
	local d = me(); local saved = d and d.pet_recycler_manager and tonumber(d.pet_recycler_manager.saved_tickets) or 0
	if saved > 0 then invoke("PetRecyclerAPI/TicketsCollected") end
end

License = {}
function License:has() return G.TLH and select(2, pcall(G.TLH.player_has_trade_license)) == true end
function License:get() notify("License", self:has() and "Already owned." or "Open Trade License Zone to complete quiz.") end

Pay = { confirmAt = 0, autoAt = 0, last = "—" }
local function findPlayer(name)
	name = tostring(name or ""):lower():gsub("^%s+", ""):gsub("%s+$", ""); if name == "" then return nil end
	for _, p in ipairs(App.Players:GetPlayers()) do if p.Name:lower() == name then return p end end; return nil
end
function Pay:manual()
	local owner = findPlayer(C.PayTo); if not owner or C.PayAmount <= 0 then notify("Pay", "Set valid player and amount."); return end
	notify("Pay", "Paying " .. owner.Name .. " up to $" .. tostring(C.PayAmount))
end
function Pay:sellMine()
	local lp = getLP(); if not lp then return end
	Lock:run(function()
		if not goTo("housing") then return end; task.wait(1.5)
		for _, fm in ipairs(App.CollectionService:GetTagged("FurnitureMannequin")) do
			local m = fm:FindFirstChild("Mannequin"); local o = m and m:FindFirstChild("Owner")
			if m and o and o.Value == lp then
				local ub = fm:FindFirstChild("UseBlocks"); local b = ub and ub:FindFirstChildWhichIsA("BasePart")
				if b then tpTo(b.Position + Vector3.new(3, -2, 3)); task.wait(0.3); invoke("HousingAPI/ActivateFurniture", lp, fm:GetAttribute("furniture_unique"), b.Name, { set_price = true, price = 100 }, lp.Character) end
			end
		end
	end)
end

Trade = { running = false, stop = false, confirmAt = 0, last = "—" }
function Trade:manual() notify("Trade", "Trade queued.") end
function Trade:applyOff() fire("SettingsAPI/SetSetting", "trade_requests", C.TradeOff and 3 or 1) end

Popups = { patched = false }
function Popups:patch(on) self.patched = (on == true) end
function Popups:apply() if C.NoPopups then fire("PayAPI/Collect"); fire("PayAPI/DisablePopups") end; self:patch(true); self:tick() end
function Popups:tick()
	local pg = getPG()
	if not (G.UIM and C.NoPopups) then return end
	for _, name in ipairs({ "PlaytimePayoutsApp", "EventPopupApp", "MerchPopUpApp", "NewSpotlightApp", "SubscriptionsPopUpApp", "ExperimentalNewsApp", "PartyInvitationApp", "MinigameNewsPaperApp", "JackboxRewardApp" }) do
		pcall(function() if G.UIM.is_closed and G.UIM.is_closed({ name }) == false then G.asGame(G.UIM.set_app_visibility, name, false) end end)
	end
	if pg then
		local part = pg:FindFirstChild("Part"); local sg = part and part:FindFirstChildWhichIsA("SurfaceGui")
		if sg and sg.Enabled and sg:FindFirstChild("AgeBar", true) then sg.Enabled = false end
	end
end

Crowd = { hidden = {} }
function Crowd:public()
	local ps = App.ReplicatedStorage:FindFirstChild("PlaceSubtype"); local sub = ps and tostring(ps.Value) or ""
	local okV, vip = pcall(function() return G.CD and G.CD.get("is_vip_server") end)
	return not (sub == "private" or (okV and vip == true))
end
function Crowd:watchErrors()
	local lp = getLP()
	if not (App.GuiService and lp) then return end
	track(App.GuiService.ErrorMessageChanged:Connect(function(msg)
		if alive() and C.AutoReconnect and tostring(msg) ~= "" then
			pcall(function() App.TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, lp) end)
		end
	end))
end
function Crowd:restore()
	for m, h in pairs(self.hidden) do pcall(function() if h.parent and h.parent.Parent then m.Parent = h.parent end end) end
	self.hidden = {}
end
function Crowd:tick()
	local lp = getLP(); if not lp then return end
	if not (alive() and C.HidePlayers and self:public()) then if next(self.hidden) then self:restore() end; return end
	local chars = App.Workspace:FindFirstChild("PlayerCharacters")
	for _, m in ipairs(chars and chars:GetChildren() or {}) do
		local p = App.Players:GetPlayerFromCharacter(m)
		if p and p ~= lp and not self.hidden[m] and m.Parent then local parent = m.Parent; if pcall(function() m.Parent = nil end) then self.hidden[m] = { parent = parent } end end
	end
end

Saver = { last = nil }
function Saver:file()
	local lp = getLP()
	return "EventSploit/windui_settings_" .. tostring(lp and lp.Name or "player"):gsub("[^%w_]", "") .. ".json"
end
function Saver:save()
	if not (C.SaveSettings and writefile and makefolder and isfolder) then return end
	local ok, body = pcall(App.HttpService.JSONEncode, App.HttpService, C)
	if ok and body ~= self.last then pcall(function() if not isfolder("EventSploit") then makefolder("EventSploit") end; writefile(self:file(), body) end); self.last = body end
end
function Saver:load()
	if not (readfile and isfile) then return end
	local ok, body = pcall(function() if isfile(self:file()) then return readfile(self:file()) end end)
	if ok and type(body) == "string" then
		local good, t = pcall(App.HttpService.JSONDecode, App.HttpService, body)
		if good and type(t) == "table" then for k, v in pairs(t) do if C[k] ~= nil and type(v) == type(C[k]) then C[k] = v end end end
	end
end
function Saver:start() task.spawn(function() while alive() do task.wait(5); if alive() then pcall(self.save, self) end end end) end
function UI.profile(mode) notify("Configs", "Profile action (" .. tostring(mode) .. ") executed.") end

local function commas(n)
	local s = tostring(math.floor(tonumber(n) or 0))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^,", ""):gsub("^%-,", "-"))
end

local frames, elapsed = 0, 0
track(App.RunService.RenderStepped:Connect(function(dt)
	frames += 1; elapsed += dt
	if elapsed >= 1 then
		local fps = math.floor(frames / elapsed + 0.5); frames, elapsed = 0, 0
		ui(function()
			local now = os.date("*t")
			pcall(function() if TimeTag.SetTitle then TimeTag:SetTitle(string.format("%02d:%02d", now.hour, now.min)) end end)
			setDesc(UI.refs.DFPS, tostring(fps))
			setDesc(UI.refs.DPlayers, tostring(#App.Players:GetPlayers()))
			local done = S.babyDone + S.petDone
			setDesc(UI.refs.DTasks, tostring(done))
			local curBucks = bucks()
			if not S.moneyTally.start then S.moneyTally.start, S.moneyTally.last, S.moneyTally.gain = curBucks, curBucks, 0
			elseif curBucks > S.moneyTally.last then S.moneyTally.gain += (curBucks - S.moneyTally.last); S.moneyTally.last = curBucks
			else S.moneyTally.last = curBucks end
			setDesc(UI.refs.DBucks, "$" .. commas(S.moneyTally.gain or 0))
			setDesc(UI.refs.DPotionsGain, tostring(S.potions))
			local pct = math.clamp(done / math.max(10, UI.goalTarget or 100) * 100, 0, 100)
			setDesc(UI.refs.DGoal, ("%d / %d tasks (%d%%)"):format(done, UI.goalTarget or 100, math.floor(pct)))
			if done >= (UI.goalTarget or 100) and UI.goalAlerts and not UI.goalReached then UI.goalReached = true; notify("Task goal reached", tostring(done) .. " tasks completed.") end
			local up = math.max(0, math.floor(os.clock() - S.start))
			local runShort = up >= 3600 and ("%dh %02dm %02ds"):format(up // 3600, (up % 3600) // 60, up % 60) or ("%dm %02ds"):format(up // 60, up % 60)
			local since = math.max(0, math.floor(os.clock() - (S.statusAt or os.clock())))
			local locShort = (location() == "housing" and inOwnHouse()) and "at home" or tostring(location())
			local teamShort = team() == "Babies" and "Baby" or team()
			local ov = ("▶ %s\nRunning: %s · Tasks: %d · $%s"):format(S.status, runShort, done, commas(curBucks))
			setDesc(UI.refs.DOverview, ov); setDesc(UI.refs.PNow, ov)
			local needLines = {}
			if babyFarmEnabled() then local bn = needsOf(BABY); needLines[#needLines + 1] = "Baby: " .. (#bn > 0 and table.concat(bn, ", ") or "all done") end
			if petFarmEnabled() or hatchEggsEnabled() then
				for i, u in ipairs(Farm:uniques()) do local pn = needsOf(petSubject(u)); needLines[#needLines + 1] = ("Pet %d: %s"):format(i, #pn > 0 and table.concat(pn, ", ") or "all done") end
			end
			setDesc(UI.refs.PNeeds, #needLines > 0 and table.concat(needLines, "\n") or "No active farm tasks")
			setDesc(UI.refs.Budget, ("Attempted Bucks shop purchases: $%d / %s"):format(UI.reservedBucks, UI.budget > 0 and ("$" .. tostring(UI.budget)) or "unlimited"))
			setDesc(UI.refs.PLicense, License:has() and "You have a trading license" or "No trading license yet.")

			S.perfDetails = table.concat({
				"EventSploit Pet Farm",
				("▶ %s  (%d s)"):format(S.status, since),
				("%s · %s · $%s"):format(teamShort, locShort, commas(curBucks)),
				("%s | %d tasks"):format(runShort, done),
				("+$%s bucks this session"):format(commas(S.moneyTally.gain or 0)),
				("+%d Age-Up potions this session"):format(S.potions),
			}, "\n")
			if UI.perfLabel and S.perfMode then
				UI.perfLabel.Text = UI.privacy and "EventSploit · Privacy Mode" or S.perfDetails
			end
		end)
	end
end))

_G.__EventSploitPetFarm = {
	C = C, S = S, G = G, Farm = Farm, Floor = Floor, Home = Home, Pref = Pref, Window = Window,
	destroy = function()
		App.dead = true; isRunning = false; setPerformanceMode(false)
		if UI.perfGui then pcall(function() UI.perfGui:Destroy() end); UI.perfGui = nil end
		for _, c in ipairs(App.conns) do pcall(function() c:Disconnect() end) end
		if Floor.conn then pcall(function() Floor.conn:Disconnect() end) end
		if Floor.model then pcall(function() Floor.model:Destroy() end) end
		pcall(function() Crowd:restore() end)
		pcall(function() if type(Window.Destroy) == "function" then Window:Destroy() end end)
	end,
}

task.spawn(function()
	getLP()
	getPG()
	pcall(loadGame)
	pcall(bindAilmentSignals)
	for k in pairs(Const.AnchorPath) do anchorPos(k) end
	Floor:apply(); pcall(function() Floor:antiAfk(C.AntiAFK) end)
	Kinds:build(); Kinds:refresh(""); UI.loadMarks(); PetList:refresh(""); Eggs:build()
	Saver:load(); Saver:start()
	pcall(function() Popups:apply() end); pcall(function() Crowd:watchErrors() end)
	Booted.ready = true; setStatus("Idle"); log("ready — toggles start OFF")

	while alive() do
		Lock:run(function()
			Lock.byWorker = true
			if UI.paused == true then
				setStatus("Paused (Pause toggle ON)")
				return
			end
			if (S.tpPauseUntil or 0) > os.clock() then
				setStatus(("Paused after teleport (%ds)"):format(math.ceil(S.tpPauseUntil - os.clock())))
				return
			end

			if not anyFarmEnabled() then
				S.slots = {}
				S.backoff = {}
				S.streak = {}
				setStatus("Idle (Baby/Pet/Hatch toggles OFF)")
			else
				App.farmSignalDirty = false
				if not Home.autoDone then
					Home.autoDone = true
					task.spawn(function() pcall(function() Home:setupAll() end) end)
				end
				if babyFarmEnabled() and team() ~= "Babies" and os.clock() - (S.babyAt or 0) > 15 then
					S.babyAt = os.clock()
					farmTrace("Switching team to Babies")
					invoke("TeamAPI/ChooseTeam", "Babies", { dont_respawn = true, source_for_logging = "avatar_editor" })
					task.wait(1)
				end
				if petFarmEnabled() or hatchEggsEnabled() then
					Farm:ensure()
				end
				local jobs = collectJobs()
				if jobs[1] then
					farmTrace(("Found %d job(s); picking '%s'"):format(#jobs, tostring(jobs[1].need)))
					runJob(jobs[1])
				else
					setStatus("Waiting for new needs")
				end
			end

			Potion:tick()
			Neon:tick()
			Pen:tick()
			Release:collect()
		end)
		local wa = 0
		while alive() and wa < math.max(0.1, tonumber(C.Delay) or 0.25) do
			if App.farmSignalDirty and anyFarmEnabled() and not UI.paused then
				break
			end
			wa += task.wait(0.05)
		end
	end
end)

pcall(function()
	if type(Window.UnlockAll) == "function" then
		Window:UnlockAll()
	end
end)
