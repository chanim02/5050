--[[
	UI (LocalScript)
	Plassering: StarterPlayer > StarterPlayerScripts

	Bygger hele brukergrensesnittet med kode, så du slipper å tegne det i
	Studio: myntteller, stor klikk-knapp, butikk, egg og rebirth.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local ClickEvent = remotes:WaitForChild("Click")
local DataUpdated = remotes:WaitForChild("DataUpdated")
local BuyUpgrade = remotes:WaitForChild("BuyUpgrade")
local HatchEgg = remotes:WaitForChild("HatchEgg")
local Rebirth = remotes:WaitForChild("Rebirth")

local player = Players.LocalPlayer
local currentData = nil

---------------------------------------------------------------------------
-- Farger og hjelpefunksjoner
---------------------------------------------------------------------------
local COLORS = {
	Background = Color3.fromRGB(30, 32, 48),
	Panel = Color3.fromRGB(44, 47, 70),
	Row = Color3.fromRGB(58, 62, 92),
	Text = Color3.fromRGB(255, 255, 255),
	SubText = Color3.fromRGB(190, 195, 220),
	Gold = Color3.fromRGB(255, 200, 50),
	Green = Color3.fromRGB(70, 200, 110),
	Blue = Color3.fromRGB(70, 140, 255),
	Purple = Color3.fromRGB(160, 90, 240),
	Red = Color3.fromRGB(230, 70, 80),
	Disabled = Color3.fromRGB(100, 100, 115),
}

local FONT = Enum.Font.FredokaOne

local function new(className, props, children)
	local inst = Instance.new(className)
	local parent = nil
	for key, value in props or {} do
		if key == "Parent" then
			parent = value
		else
			inst[key] = value
		end
	end
	for _, child in children or {} do
		child.Parent = inst
	end
	inst.Parent = parent
	return inst
end

local function corner(radius)
	return new("UICorner", { CornerRadius = UDim.new(0, radius or 12) })
end

local function padding(px)
	local p = UDim.new(0, px)
	return new("UIPadding", { PaddingTop = p, PaddingBottom = p, PaddingLeft = p, PaddingRight = p })
end

local function label(props)
	props.BackgroundTransparency = props.BackgroundTransparency or 1
	props.Font = props.Font or FONT
	props.TextColor3 = props.TextColor3 or COLORS.Text
	props.TextScaled = if props.TextScaled == nil then true else props.TextScaled
	return new("TextLabel", props)
end

local function button(props)
	props.Font = props.Font or FONT
	props.TextColor3 = props.TextColor3 or COLORS.Text
	props.TextScaled = true
	props.AutoButtonColor = true
	return new("TextButton", props, { corner(10), padding(6) })
end

---------------------------------------------------------------------------
-- Hoved-GUI
---------------------------------------------------------------------------
local gui = new("ScreenGui", {
	Name = "SimulatorUI",
	ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = player:WaitForChild("PlayerGui"),
})

-- Toppfelt med mynter og statistikk
local topBar = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 10),
	Size = UDim2.new(0.5, 0, 0, 80),
	BackgroundColor3 = COLORS.Background,
	BackgroundTransparency = 0.15,
	Parent = gui,
}, {
	corner(16),
	padding(8),
	new("UISizeConstraint", { MinSize = Vector2.new(300, 0), MaxSize = Vector2.new(560, math.huge) }),
})

local coinsLabel = label({
	Size = UDim2.new(1, 0, 0.6, 0),
	Text = "💰 0",
	TextColor3 = COLORS.Gold,
	Parent = topBar,
})

local statsLabel = label({
	Position = UDim2.new(0, 0, 0.62, 0),
	Size = UDim2.new(1, 0, 0.38, 0),
	Text = "",
	TextColor3 = COLORS.SubText,
	Parent = topBar,
})

-- Melding som dukker opp og forsvinner
local toast = label({
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 100),
	Size = UDim2.new(0.4, 0, 0, 36),
	BackgroundColor3 = COLORS.Background,
	BackgroundTransparency = 0.1,
	Text = "",
	Visible = false,
	ZIndex = 10,
	Parent = gui,
})
corner(10).Parent = toast
padding(6).Parent = toast

local toastToken = 0
local function showToast(text, color)
	toastToken += 1
	local myToken = toastToken
	toast.Text = text
	toast.TextColor3 = color or COLORS.Text
	toast.Visible = true
	task.delay(2.5, function()
		if toastToken == myToken then
			toast.Visible = false
		end
	end)
end

---------------------------------------------------------------------------
-- Stor klikk-knapp
---------------------------------------------------------------------------
local clickButton = new("TextButton", {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -30),
	Size = UDim2.new(0, 170, 0, 170),
	BackgroundColor3 = COLORS.Gold,
	Text = "KLIKK!",
	Font = FONT,
	TextScaled = true,
	TextColor3 = Color3.fromRGB(80, 50, 0),
	AutoButtonColor = true,
	Parent = gui,
}, {
	new("UICorner", { CornerRadius = UDim.new(1, 0) }),
	new("UIStroke", { Color = Color3.fromRGB(255, 240, 180), Thickness = 4, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
	padding(30),
})
local clickScale = new("UIScale", { Parent = clickButton })

local function popButton()
	clickScale.Scale = 0.9
	TweenService:Create(clickScale, TweenInfo.new(0.15, Enum.EasingStyle.Back), { Scale = 1 }):Play()
end

local function floatingText(text)
	local offsetX = math.random(-80, 80)
	local float = label({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, offsetX, 1, -210),
		Size = UDim2.new(0, 140, 0, 40),
		Text = text,
		TextColor3 = COLORS.Gold,
		TextStrokeTransparency = 0.3,
		ZIndex = 5,
		Parent = gui,
	})
	TweenService:Create(float, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = float.Position - UDim2.new(0, 0, 0, 80),
		TextTransparency = 1,
		TextStrokeTransparency = 1,
	}):Play()
	Debris:AddItem(float, 0.9)
end

local lastClicks = {}
clickButton.Activated:Connect(function()
	-- Ikke send flere klikk enn serveren godtar
	local now = os.clock()
	while lastClicks[1] and now - lastClicks[1] > 1 do
		table.remove(lastClicks, 1)
	end
	if #lastClicks >= Config.ClickRateLimit then
		return
	end
	table.insert(lastClicks, now)

	ClickEvent:FireServer()
	popButton()
	if currentData then
		floatingText("+" .. Config.FormatNumber(Config.GetCoinsPerClick(currentData)))
	end
end)

---------------------------------------------------------------------------
-- Paneler (butikk, egg, rebirth)
---------------------------------------------------------------------------
local panels = {}

local function makePanel(title, accent)
	local panel = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.48),
		Size = UDim2.fromScale(0.5, 0.55),
		BackgroundColor3 = COLORS.Panel,
		Visible = false,
		ZIndex = 2,
		Parent = gui,
	}, {
		corner(16),
		new("UIStroke", { Color = accent, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
		new("UISizeConstraint", { MinSize = Vector2.new(320, 300), MaxSize = Vector2.new(520, 420) }),
	})

	label({
		Position = UDim2.new(0, 16, 0, 10),
		Size = UDim2.new(1, -80, 0, 36),
		Text = title,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = accent,
		ZIndex = 2,
		Parent = panel,
	})

	local close = button({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 10),
		Size = UDim2.new(0, 36, 0, 36),
		BackgroundColor3 = COLORS.Red,
		Text = "X",
		ZIndex = 3,
		Parent = panel,
	})
	close.Activated:Connect(function()
		panel.Visible = false
	end)

	local content = new("Frame", {
		Position = UDim2.new(0, 0, 0, 56),
		Size = UDim2.new(1, 0, 1, -56),
		BackgroundTransparency = 1,
		ZIndex = 2,
		Parent = panel,
	}, {
		new("UIPadding", {
			PaddingLeft = UDim.new(0, 14),
			PaddingRight = UDim.new(0, 14),
			PaddingBottom = UDim.new(0, 14),
		}),
		new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
	})

	table.insert(panels, panel)
	return panel, content
end

local function togglePanel(panel)
	local show = not panel.Visible
	for _, other in panels do
		other.Visible = false
	end
	panel.Visible = show
end

-- Butikk ------------------------------------------------------------------
local shopPanel, shopContent = makePanel("🛒 Butikk", COLORS.Green)
local upgradeRows = {}

for index, upgrade in Config.Upgrades do
	local row = new("Frame", {
		Size = UDim2.new(1, 0, 0, 70),
		BackgroundColor3 = COLORS.Row,
		LayoutOrder = index,
		ZIndex = 2,
		Parent = shopContent,
	}, { corner(12), padding(8) })

	label({
		Size = UDim2.new(0.62, 0, 0.55, 0),
		Text = upgrade.Name,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 2,
		Parent = row,
	})
	local info = label({
		Position = UDim2.new(0, 0, 0.58, 0),
		Size = UDim2.new(0.62, 0, 0.42, 0),
		Text = upgrade.Description,
		TextColor3 = COLORS.SubText,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 2,
		Parent = row,
	})
	local buy = button({
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 0, 0.5, 0),
		Size = UDim2.new(0.35, 0, 1, 0),
		BackgroundColor3 = COLORS.Green,
		Text = "Kjøp",
		ZIndex = 3,
		Parent = row,
	})
	buy.Activated:Connect(function()
		local ok, message = BuyUpgrade:InvokeServer(upgrade.Id)
		showToast(message, if ok then COLORS.Green else COLORS.Red)
	end)

	upgradeRows[upgrade.Id] = { Info = info, Buy = buy, Upgrade = upgrade }
end

-- Egg ---------------------------------------------------------------------
local eggPanel, eggContent = makePanel("🥚 Egg", COLORS.Purple)

local hatchButton = button({
	Size = UDim2.new(1, 0, 0, 48),
	BackgroundColor3 = COLORS.Purple,
	Text = ("Åpne egg (%s mynter)"):format(Config.FormatNumber(Config.EggCost)),
	LayoutOrder = 1,
	ZIndex = 3,
	Parent = eggContent,
})

local chances = {}
local totalWeight = Config.GetTotalPetWeight()
for _, pet in Config.Pets do
	table.insert(chances, ("%s %s%%"):format(pet.Name, tostring(math.floor(pet.Weight / totalWeight * 1000) / 10)))
end
label({
	Size = UDim2.new(1, 0, 0, 22),
	Text = table.concat(chances, "  •  "),
	TextColor3 = COLORS.SubText,
	LayoutOrder = 2,
	ZIndex = 2,
	Parent = eggContent,
})

local petCountLabel = label({
	Size = UDim2.new(1, 0, 0, 24),
	Text = "",
	TextXAlignment = Enum.TextXAlignment.Left,
	LayoutOrder = 3,
	ZIndex = 2,
	Parent = eggContent,
})

local petGrid = new("ScrollingFrame", {
	Size = UDim2.new(1, 0, 1, -126),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 6,
	CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	LayoutOrder = 4,
	ZIndex = 2,
	Parent = eggContent,
}, {
	new("UIGridLayout", {
		CellSize = UDim2.new(0, 84, 0, 50),
		CellPadding = UDim2.new(0, 6, 0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}),
})

hatchButton.Activated:Connect(function()
	local ok, result = HatchEgg:InvokeServer()
	if ok then
		local pet = Config.GetPet(result)
		showToast(("Du fikk: %s (%s)!"):format(pet.Name, pet.Rarity), pet.Color)
	else
		showToast(result, COLORS.Red)
	end
end)

-- Rebirth -----------------------------------------------------------------
local rebirthPanel, rebirthContent = makePanel("♻️ Rebirth", COLORS.Blue)

local rebirthInfo = label({
	Size = UDim2.new(1, 0, 1, -64),
	Text = "",
	TextScaled = false,
	TextSize = 20,
	TextWrapped = true,
	TextYAlignment = Enum.TextYAlignment.Top,
	TextXAlignment = Enum.TextXAlignment.Left,
	Font = Enum.Font.GothamMedium,
	LayoutOrder = 1,
	ZIndex = 2,
	Parent = rebirthContent,
})

local rebirthButton = button({
	Size = UDim2.new(1, 0, 0, 52),
	BackgroundColor3 = COLORS.Blue,
	Text = "Rebirth",
	LayoutOrder = 2,
	ZIndex = 3,
	Parent = rebirthContent,
})
rebirthButton.Activated:Connect(function()
	local ok, message = Rebirth:InvokeServer()
	showToast(message, if ok then COLORS.Blue else COLORS.Red)
end)

-- Menyknapper til venstre ---------------------------------------------------
local menu = new("Frame", {
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(0, 12, 0.5, 0),
	Size = UDim2.new(0, 140, 0, 3 * 56),
	BackgroundTransparency = 1,
	Parent = gui,
}, {
	new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
})

for index, entry in { { "🛒 Butikk", COLORS.Green, shopPanel }, { "🥚 Egg", COLORS.Purple, eggPanel }, { "♻️ Rebirth", COLORS.Blue, rebirthPanel } } do
	local menuButton = button({
		Size = UDim2.new(1, 0, 0, 48),
		BackgroundColor3 = entry[2],
		Text = entry[1],
		LayoutOrder = index,
		Parent = menu,
	})
	menuButton.Activated:Connect(function()
		togglePanel(entry[3])
	end)
end

---------------------------------------------------------------------------
-- Oppdater alt når serveren sender ny data
---------------------------------------------------------------------------
local function refreshPets(data)
	for _, child in petGrid:GetChildren() do
		if child:IsA("TextLabel") then
			child:Destroy()
		end
	end

	-- Sorter: beste først
	local sorted = table.clone(data.Pets)
	table.sort(sorted, function(a, b)
		return Config.GetPet(a).Multiplier > Config.GetPet(b).Multiplier
	end)

	for index, name in sorted do
		local pet = Config.GetPet(name)
		local equipped = index <= Config.EquippedPets
		local cell = label({
			BackgroundTransparency = 0,
			BackgroundColor3 = pet.Color,
			Text = ("%s\n%s"):format(pet.Name, Config.FormatMultiplier(pet.Multiplier)),
			TextColor3 = Color3.fromRGB(20, 20, 30),
			LayoutOrder = index,
			ZIndex = 2,
			Parent = petGrid,
		})
		corner(8).Parent = cell
		if equipped then
			new("UIStroke", { Color = COLORS.Gold, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = cell })
		end
	end

	petCountLabel.Text = ("Kjæledyr: %d/%d  •  De %d beste gir bonus (gul kant)"):format(
		#data.Pets,
		Config.MaxPets,
		Config.EquippedPets
	)
end

local lastPetCount = -1

local function refresh(data)
	currentData = data

	coinsLabel.Text = "💰 " .. Config.FormatNumber(data.Coins)
	statsLabel.Text = ("+%s per klikk  •  +%s/sek  •  Kjæledyr %s  •  Rebirth %s"):format(
		Config.FormatNumber(Config.GetCoinsPerClick(data)),
		Config.FormatNumber(Config.GetCoinsPerSecond(data)),
		Config.FormatMultiplier(Config.GetPetMultiplier(data.Pets)),
		Config.FormatMultiplier(Config.GetRebirthMultiplier(data.Rebirths))
	)

	for id, row in upgradeRows do
		local level = data.Upgrades[id] or 0
		local cost = Config.GetUpgradeCost(row.Upgrade, level)
		row.Info.Text = ("%s  (nivå %d)"):format(row.Upgrade.Description, level)
		row.Buy.Text = "💰 " .. Config.FormatNumber(cost)
		row.Buy.BackgroundColor3 = if data.Coins >= cost then COLORS.Green else COLORS.Disabled
	end

	hatchButton.BackgroundColor3 = if data.Coins >= Config.EggCost then COLORS.Purple else COLORS.Disabled

	-- Bygg kjæledyr-rutenettet bare på nytt når antallet endrer seg
	if #data.Pets ~= lastPetCount then
		lastPetCount = #data.Pets
		refreshPets(data)
	end

	local rebirthCost = Config.GetRebirthCost(data.Rebirths)
	rebirthInfo.Text = table.concat({
		("Du har %d rebirths."):format(data.Rebirths),
		("Bonus nå: %s  →  etter rebirth: %s"):format(
			Config.FormatMultiplier(Config.GetRebirthMultiplier(data.Rebirths)),
			Config.FormatMultiplier(Config.GetRebirthMultiplier(data.Rebirths + 1))
		),
		("Pris: %s mynter"):format(Config.FormatNumber(rebirthCost)),
		"",
		"Du mister mynter og oppgraderinger, men beholder kjæledyrene dine.",
	}, "\n")
	rebirthButton.BackgroundColor3 = if data.Coins >= rebirthCost then COLORS.Blue else COLORS.Disabled
end

DataUpdated.OnClientEvent:Connect(refresh)
