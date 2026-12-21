--[[
	Main (Script)
	Plassering: ServerScriptService

	Serveren bestemmer alt: mynter, kjøp, egg og rebirth. Klienten ber bare
	om ting via RemoteEvents/RemoteFunctions, så spillere ikke kan jukse.
]]

local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local DATASTORE_NAME = "KlikkSimulator_v1"
local AUTOSAVE_INTERVAL = 60

local store = DataStoreService:GetDataStore(DATASTORE_NAME)
local rng = Random.new()

---------------------------------------------------------------------------
-- Remotes (lages her, så du slipper å lage dem for hånd i Studio)
---------------------------------------------------------------------------
local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
remotes.Parent = ReplicatedStorage

local function makeRemote(className, name)
	local remote = Instance.new(className)
	remote.Name = name
	remote.Parent = remotes
	return remote
end

local ClickEvent = makeRemote("RemoteEvent", "Click")
local DataUpdated = makeRemote("RemoteEvent", "DataUpdated")
local BuyUpgrade = makeRemote("RemoteFunction", "BuyUpgrade")
local HatchEgg = makeRemote("RemoteFunction", "HatchEgg")
local Rebirth = makeRemote("RemoteFunction", "Rebirth")

---------------------------------------------------------------------------
-- Spillerdata
---------------------------------------------------------------------------
local profiles = {} -- [Player] = data
local canSave = {} -- [Player] = true hvis lasting gikk bra
local clicksThisSecond = {} -- [Player] = antall

local function defaultData()
	local upgrades = {}
	for _, upgrade in Config.Upgrades do
		upgrades[upgrade.Id] = 0
	end
	return {
		Coins = 0,
		TotalCoins = 0,
		Rebirths = 0,
		Upgrades = upgrades,
		Pets = {},
	}
end

-- Gjør lagret data trygg å bruke, selv om den er gammel eller ødelagt
local function reconcile(saved)
	local data = defaultData()
	if type(saved) ~= "table" then
		return data
	end

	data.Coins = tonumber(saved.Coins) or 0
	data.TotalCoins = tonumber(saved.TotalCoins) or data.Coins
	data.Rebirths = math.floor(tonumber(saved.Rebirths) or 0)

	if type(saved.Upgrades) == "table" then
		for _, upgrade in Config.Upgrades do
			data.Upgrades[upgrade.Id] = math.floor(tonumber(saved.Upgrades[upgrade.Id]) or 0)
		end
	end

	if type(saved.Pets) == "table" then
		for _, name in saved.Pets do
			if Config.GetPet(name) and #data.Pets < Config.MaxPets then
				table.insert(data.Pets, name)
			end
		end
	end

	return data
end

local function dataKey(player)
	return "player_" .. player.UserId
end

local function loadData(player)
	local ok, result = pcall(function()
		return store:GetAsync(dataKey(player))
	end)
	if not ok then
		warn(("Kunne ikke laste data for %s: %s"):format(player.Name, tostring(result)))
		return defaultData(), false
	end
	return reconcile(result), true
end

local function saveData(player)
	local data = profiles[player]
	if not data or not canSave[player] then
		return
	end
	local ok, err = pcall(function()
		store:SetAsync(dataKey(player), data)
	end)
	if not ok then
		warn(("Kunne ikke lagre data for %s: %s"):format(player.Name, tostring(err)))
	end
end

---------------------------------------------------------------------------
-- Leaderstats (vises i spillerlisten øverst til høyre)
---------------------------------------------------------------------------
local function createLeaderstats(player)
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"

	local coins = Instance.new("NumberValue")
	coins.Name = "Mynter"
	coins.Parent = leaderstats

	local rebirths = Instance.new("IntValue")
	rebirths.Name = "Rebirths"
	rebirths.Parent = leaderstats

	leaderstats.Parent = player
end

-- Sender oppdatert data til klienten og oppdaterer leaderstats
local function sync(player)
	local data = profiles[player]
	if not data then
		return
	end
	local leaderstats = player:FindFirstChild("leaderstats")
	if leaderstats then
		leaderstats.Mynter.Value = math.floor(data.Coins)
		leaderstats.Rebirths.Value = data.Rebirths
	end
	DataUpdated:FireClient(player, data)
end

local function addCoins(data, amount)
	data.Coins += amount
	data.TotalCoins += amount
end

---------------------------------------------------------------------------
-- Handlinger fra klienten
---------------------------------------------------------------------------
ClickEvent.OnServerEvent:Connect(function(player)
	local data = profiles[player]
	if not data then
		return
	end
	local count = (clicksThisSecond[player] or 0) + 1
	clicksThisSecond[player] = count
	if count > Config.ClickRateLimit then
		return -- for mange klikk, ignorer
	end
	addCoins(data, Config.GetCoinsPerClick(data))
	sync(player)
end)

BuyUpgrade.OnServerInvoke = function(player, upgradeId)
	local data = profiles[player]
	if not data or type(upgradeId) ~= "string" then
		return false, "Ugyldig kjøp"
	end
	local upgrade = Config.GetUpgrade(upgradeId)
	if not upgrade then
		return false, "Finnes ikke"
	end

	local level = data.Upgrades[upgrade.Id] or 0
	local cost = Config.GetUpgradeCost(upgrade, level)
	if data.Coins < cost then
		return false, "Ikke nok mynter"
	end

	data.Coins -= cost
	data.Upgrades[upgrade.Id] = level + 1
	sync(player)
	return true, ("%s er nå nivå %d!"):format(upgrade.Name, level + 1)
end

HatchEgg.OnServerInvoke = function(player)
	local data = profiles[player]
	if not data then
		return false, "Ikke klar ennå"
	end
	if #data.Pets >= Config.MaxPets then
		return false, "Inventaret er fullt"
	end
	if data.Coins < Config.EggCost then
		return false, "Ikke nok mynter"
	end

	data.Coins -= Config.EggCost
	local pet = Config.RollPet(rng)
	table.insert(data.Pets, pet.Name)
	sync(player)
	return true, pet.Name
end

Rebirth.OnServerInvoke = function(player)
	local data = profiles[player]
	if not data then
		return false, "Ikke klar ennå"
	end
	local cost = Config.GetRebirthCost(data.Rebirths)
	if data.Coins < cost then
		return false, "Ikke nok mynter"
	end

	data.Coins = 0
	for id in data.Upgrades do
		data.Upgrades[id] = 0
	end
	data.Rebirths += 1
	sync(player)
	return true, ("Rebirth %d! Nå får du %s mynter."):format(
		data.Rebirths,
		Config.FormatMultiplier(Config.GetRebirthMultiplier(data.Rebirths))
	)
end

---------------------------------------------------------------------------
-- Spillere inn og ut
---------------------------------------------------------------------------
local function onPlayerAdded(player)
	local data, ok = loadData(player)
	if not player.Parent then
		return -- spilleren gikk mens vi lastet
	end
	profiles[player] = data
	canSave[player] = ok
	createLeaderstats(player)
	sync(player)
end

local function onPlayerRemoving(player)
	saveData(player)
	profiles[player] = nil
	canSave[player] = nil
	clicksThisSecond[player] = nil
end

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(onPlayerRemoving)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end

game:BindToClose(function()
	local pending = 0
	for _, player in Players:GetPlayers() do
		pending += 1
		task.spawn(function()
			saveData(player)
			pending -= 1
		end)
	end
	while pending > 0 do
		task.wait()
	end
end)

---------------------------------------------------------------------------
-- Løkker: auto-inntekt hvert sekund og autolagring
---------------------------------------------------------------------------
task.spawn(function()
	while true do
		task.wait(1)
		for player, data in profiles do
			clicksThisSecond[player] = 0
			local perSecond = Config.GetCoinsPerSecond(data)
			if perSecond > 0 then
				addCoins(data, perSecond)
				sync(player)
			end
		end
	end
end)

task.spawn(function()
	while true do
		task.wait(AUTOSAVE_INTERVAL)
		for player in profiles do
			task.spawn(saveData, player)
		end
	end
end)
