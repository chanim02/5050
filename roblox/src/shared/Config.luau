--[[
	Config (ModuleScript)
	Plassering: ReplicatedStorage > Shared > Config

	All balansering av spillet ligger her. Både server og klient bruker denne
	filen, så endrer du et tall her gjelder det overalt.
]]

local Config = {}

-- Maks antall klikk serveren godtar per sekund (stopper autoklikkere/juks)
Config.ClickRateLimit = 15

---------------------------------------------------------------------------
-- Oppgraderinger
---------------------------------------------------------------------------
Config.Upgrades = {
	{
		Id = "ClickPower",
		Name = "Sterkere klikk",
		Description = "+1 mynt per klikk",
		BaseCost = 10,
		CostGrowth = 1.5,
	},
	{
		Id = "AutoClick",
		Name = "Auto-klikker",
		Description = "+1 mynt per sekund",
		BaseCost = 50,
		CostGrowth = 1.6,
	},
}

function Config.GetUpgrade(id)
	for _, upgrade in Config.Upgrades do
		if upgrade.Id == id then
			return upgrade
		end
	end
	return nil
end

function Config.GetUpgradeCost(upgrade, level)
	return math.floor(upgrade.BaseCost * upgrade.CostGrowth ^ level)
end

---------------------------------------------------------------------------
-- Egg og kjæledyr
---------------------------------------------------------------------------
Config.EggCost = 250
Config.MaxPets = 50 -- maks antall kjæledyr i inventaret
Config.EquippedPets = 3 -- de N beste kjæledyrene gir bonus

-- Weight = hvor ofte kjæledyret kommer (høyere = vanligere)
Config.Pets = {
	{ Name = "Hund", Rarity = "Vanlig", Multiplier = 1.1, Weight = 60, Color = Color3.fromRGB(190, 190, 190) },
	{ Name = "Katt", Rarity = "Uvanlig", Multiplier = 1.25, Weight = 25, Color = Color3.fromRGB(90, 200, 90) },
	{ Name = "Rev", Rarity = "Sjelden", Multiplier = 1.5, Weight = 10, Color = Color3.fromRGB(70, 140, 255) },
	{ Name = "Drage", Rarity = "Episk", Multiplier = 2.5, Weight = 4, Color = Color3.fromRGB(170, 80, 255) },
	{ Name = "Enhjørning", Rarity = "Legendarisk", Multiplier = 5, Weight = 1, Color = Color3.fromRGB(255, 190, 40) },
}

function Config.GetPet(name)
	for _, pet in Config.Pets do
		if pet.Name == name then
			return pet
		end
	end
	return nil
end

function Config.GetTotalPetWeight()
	local total = 0
	for _, pet in Config.Pets do
		total += pet.Weight
	end
	return total
end

-- rng er et Random-objekt (Random.new())
function Config.RollPet(rng)
	local roll = rng:NextNumber(0, Config.GetTotalPetWeight())
	for _, pet in Config.Pets do
		roll -= pet.Weight
		if roll <= 0 then
			return pet
		end
	end
	return Config.Pets[1]
end

-- Bonusen fra de beste kjæledyrene: 1 + summen av (multiplier - 1)
function Config.GetPetMultiplier(petNames)
	local multipliers = {}
	for _, name in petNames do
		local pet = Config.GetPet(name)
		if pet then
			table.insert(multipliers, pet.Multiplier)
		end
	end
	table.sort(multipliers, function(a, b)
		return a > b
	end)

	local total = 1
	for i = 1, math.min(Config.EquippedPets, #multipliers) do
		total += multipliers[i] - 1
	end
	return total
end

---------------------------------------------------------------------------
-- Rebirth
---------------------------------------------------------------------------
Config.RebirthBaseCost = 1000
Config.RebirthCostGrowth = 3
Config.RebirthBonus = 0.5 -- +50 % mynter per rebirth

function Config.GetRebirthCost(rebirths)
	return math.floor(Config.RebirthBaseCost * Config.RebirthCostGrowth ^ rebirths)
end

function Config.GetRebirthMultiplier(rebirths)
	return 1 + rebirths * Config.RebirthBonus
end

---------------------------------------------------------------------------
-- Inntekt
---------------------------------------------------------------------------
local function totalMultiplier(data)
	return Config.GetPetMultiplier(data.Pets) * Config.GetRebirthMultiplier(data.Rebirths)
end

function Config.GetCoinsPerClick(data)
	return (1 + (data.Upgrades.ClickPower or 0)) * totalMultiplier(data)
end

function Config.GetCoinsPerSecond(data)
	return (data.Upgrades.AutoClick or 0) * totalMultiplier(data)
end

---------------------------------------------------------------------------
-- Visning av store tall: 1500 -> 1.5K
---------------------------------------------------------------------------
local SUFFIXES = { "", "K", "M", "B", "T", "Qa", "Qi" }

function Config.FormatNumber(n)
	n = math.floor(n)
	local index = 1
	local value = n
	while math.abs(value) >= 1000 and index < #SUFFIXES do
		value /= 1000
		index += 1
	end
	if index == 1 then
		return tostring(n)
	end
	local text = string.format("%.2f", value):gsub("%.?0+$", "")
	return text .. SUFFIXES[index]
end

function Config.FormatMultiplier(m)
	local text = string.format("%.2f", m):gsub("%.?0+$", "")
	return "x" .. text
end

return Config
