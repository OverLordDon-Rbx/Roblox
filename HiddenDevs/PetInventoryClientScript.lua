-- Connected Discord-GitHub | Discord: overlord_don | Roblox: OverLordDon
local players=game:GetService("Players")
local replicatedStorage=game:GetService("ReplicatedStorage")
local localPlayer=players.LocalPlayer
local playerPets=game.Workspace.PlayerPets
local Pets=replicatedStorage.Pets
local Templates=replicatedStorage.Templates
local PetFrameTemplate=Templates.PetFrameTemplate
local SoundService = game:GetService("SoundService")
local KeyboardClick1 = SoundService:WaitForChild("KeyboardClick1")
local KeyboardClick2 = SoundService:WaitForChild("KeyboardClick2")
local EquipPetEvent=replicatedStorage.EquipPet
local UnequipPetEvent=replicatedStorage.UnequipPet
local SellPetEvent=replicatedStorage.SellPet
local screenGui=localPlayer.PlayerGui:WaitForChild("ScreenGui")
local mainFrame=screenGui:WaitForChild("PetInventory")
local petInfoFrame=mainFrame:WaitForChild("PetInfoFrame")
local petInventoryFrame=mainFrame:WaitForChild("PetInventoryFrame")
local petInfo=petInfoFrame:WaitForChild("PetInfo")
local petImageFrame=petInfo:WaitForChild("PetImageFrame")
local petImage=petImageFrame:WaitForChild("PetImage")
local equipButton=petInfo:WaitForChild("EquipButton")
local sellButton=petInfo:WaitForChild("SellButton")
local petPriceLabel=petInfo:WaitForChild("PetPriceLabel")
local scrollingFrame=petInventoryFrame:WaitForChild("PetInventoryScrollingFrame")
local selectedNumberedName=nil
local selectedBaseName=nil
local petInventory=localPlayer:WaitForChild("PetInventory")
local inventoryValueLabel = mainFrame:WaitForChild("InventoryValueLabel")
local inventoryValue = localPlayer:WaitForChild("InventoryValue")
local UnequipAllEvent = replicatedStorage:WaitForChild("UnequipAll")
local unequipAllButton = mainFrame:WaitForChild("UnequipAllButton")
local EquipBestEvent = replicatedStorage:WaitForChild("EquipBest")
local equipBestButton = mainFrame:WaitForChild("EquipBestButton")
local TweenService = game:GetService("TweenService")
local errorMsgLabel = screenGui:WaitForChild("ErrorMsgLabel")
errorMsgLabel.Visible = false
local sellConfirmationLabel = petInfoFrame:WaitForChild("SellConfirmationLabel")
local petSellText = sellConfirmationLabel:WaitForChild("PetSellText")
local yesSellButton = sellConfirmationLabel:WaitForChild("YesButton")
local noSellButton = sellConfirmationLabel:WaitForChild("NoButton")
sellConfirmationLabel.Visible = false
local NotificationSound = SoundService:WaitForChild("NotificationSound")
local PetSellSound = SoundService:WaitForChild("PetSellSound")

local function applyButtonEffects(button)
	local originalSize = button.Size
	local hoveredSize = UDim2.new(
		originalSize.X.Scale * 1.05,
		originalSize.X.Offset * 1.05,
		originalSize.Y.Scale * 1.05,
		originalSize.Y.Offset * 1.05
	)
	button.MouseEnter:Connect(function()
		KeyboardClick1:Play()
		button.Size = hoveredSize
	end)
	button.MouseLeave:Connect(function()
		button.Size = originalSize
	end)
	return originalSize, hoveredSize
end

local equipOriginal, equipHovered = applyButtonEffects(equipButton)
local sellOriginal, sellHovered = applyButtonEffects(sellButton)
local unequipAllOriginal, unequipAllHovered = applyButtonEffects(unequipAllButton)
local equipBestOriginal, equipBestHovered = applyButtonEffects(equipBestButton)

-- Strips trailing digits from a pet instance name (e.g. "Dragon3" -> "Dragon")
-- to map a player's uniquely-numbered pet entry back to its base pet definition.
local function getBaseName(numberedName)
	return numberedName:match("^(.-)%d*$")
end

local function updateEquipButton()
	if not selectedNumberedName then return end
	local playerPetFolder=playerPets:FindFirstChild(localPlayer.Name)
	if playerPetFolder and playerPetFolder:FindFirstChild(selectedNumberedName) then
		equipButton.Text="Unequip"
	else
		equipButton.Text="Equip"
	end
end

local suffixes = {"K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc"}

-- Compacts large numbers into suffixed shorthand (1000 -> "1.00K", 1500000 -> "1.50M", etc).
local function formatValue(amount)
	if amount < 1000 then
		return tostring(math.floor(amount))
	end
	local suffixIndex = 0
	local value = amount
	while value >= 1000 and suffixIndex < #suffixes do
		value = value / 1000
		suffixIndex += 1
	end
	return string.format("%.2f", value) .. suffixes[suffixIndex]
end

local function showPetInfo(numberedName,baseName)
	selectedNumberedName=numberedName
	selectedBaseName=baseName
	local pet=Pets:FindFirstChild(baseName)
	if not pet then return end
	local imageUrl=pet:FindFirstChild("PetImageUrl")
	if imageUrl then
		petImage.Image=imageUrl.Value
	end
	local petPrice=pet:FindFirstChild("PetPrice")
	if petPrice then
		petPriceLabel.Text="Cost: "..formatValue(petPrice.Value)
	end
	updateEquipButton()
end

local function updateInventoryValueLabel()
	inventoryValueLabel.Text = "Inventory Value: " .. formatValue(inventoryValue.Value)
end
updateInventoryValueLabel()
inventoryValue:GetPropertyChangedSignal("Value"):Connect(updateInventoryValueLabel)

local function updatePetHighlights()
	local playerPetFolder = playerPets:FindFirstChild(localPlayer.Name)
	for _, frame in scrollingFrame:GetChildren() do
		if not frame:IsA("Frame") then continue end
		local highlight = frame:FindFirstChild("PetHighlightFrame")
		if not highlight then continue end
		local imageButton = frame:FindFirstChild("ImageButton")
		if not imageButton then continue end
		-- frame.Name is the numberedName assigned in populateInventory, so this
		-- checks whether this specific pet instance is currently equipped.
		if playerPetFolder and playerPetFolder:FindFirstChild(frame.Name) then
			highlight.Visible = true
		else
			highlight.Visible = false
		end
	end
end

local CurrentPet = localPlayer:WaitForChild("CurrentPet")
CurrentPet:GetPropertyChangedSignal("Value"):Connect(function()
	updatePetHighlights()
	updateEquipButton()
end)

local playerPetFolder = playerPets:WaitForChild(localPlayer.Name)
playerPetFolder.ChildAdded:Connect(function()
	updatePetHighlights()
end)
playerPetFolder.ChildRemoved:Connect(function()
	updatePetHighlights()
end)

local rarityOrder = {
	Divine = 1,
	Celestial = 2,
	Mythic = 3,
	Legendary = 4,
	Dark = 5,
	Epic = 6,
	Rare = 7,
	Uncommon = 8,
	Common = 9,
}

local rarityColors = {
	Common = Color3.fromRGB(255, 255, 255),
	Uncommon = Color3.fromRGB(37, 255, 255),
	Rare = Color3.fromRGB(255, 170, 0),
	Epic = Color3.fromRGB(170, 0, 255),
	Mythic = Color3.fromRGB(255, 0, 0),
	Legendary = Color3.fromRGB(255, 215, 0),
	Dark = Color3.fromRGB(0, 0, 0),
	Celestial = Color3.fromRGB(255, 255, 255),
	Divine = Color3.fromRGB(255, 255, 143),
}

local function populateInventory()
	for _,child in scrollingFrame:GetChildren() do
		if child:IsA("Frame") and child.Name~="UIGridLayout" then
			child:Destroy()
		end
	end

	-- Sort by rarity first (rarest on top), then by multiplier within the same rarity,
	-- before creating any frames, so pets render in final display order.
	local sortedPets = {}
	for _, petEntry in petInventory:GetChildren() do
		if not petEntry:IsA("StringValue") then continue end
		local pet = Pets:FindFirstChild(petEntry.Value)
		local rarity = pet and pet:FindFirstChild("Rarity")
		local rarityValue = rarity and rarity.Value or "Common"
		local petMultiplier = pet and pet:FindFirstChild("PetMultiplier")
		table.insert(sortedPets, {
			entry = petEntry,
			rarityOrder = rarityOrder[rarityValue] or 99,
			multiplier = petMultiplier and petMultiplier.Value or 0
		})
	end

	table.sort(sortedPets, function(a, b)
		if a.rarityOrder == b.rarityOrder then
			return a.multiplier > b.multiplier
		end
		return a.rarityOrder < b.rarityOrder
	end)

	for _, petData in sortedPets do
		local petEntry = petData.entry
		if not petEntry:IsA("StringValue") then continue end
		local numberedName=petEntry.Name
		local baseName=petEntry.Value
		local pet=Pets:FindFirstChild(baseName)
		if not pet then continue end
		local frame=PetFrameTemplate:Clone()
		frame.Parent=scrollingFrame
		frame.Name = numberedName
		local imageUrl=pet:FindFirstChild("PetImageUrl")
		if imageUrl then
			frame.ImageButton.Image=imageUrl.Value
		end
		local petNameLabel = frame:FindFirstChild("PetNameLabel")
		if petNameLabel then
			petNameLabel.Text = baseName
		end
		local petMultiplierLabel = frame:FindFirstChild("PetMultiplierLabel")
		if petMultiplierLabel then
			local petMultiplier = pet:FindFirstChild("PetMultiplier")
			petMultiplierLabel.Text = "Multiplier: " .. (petMultiplier and petMultiplier.Value or 1) .. "X"
		end

		local rarityLabel = frame:FindFirstChild("RarityLabel")
		if rarityLabel then
			local rarity = pet:FindFirstChild("Rarity")
			local rarityValue = rarity and rarity.Value or "Common"
			rarityLabel.Text = rarityValue
			rarityLabel.TextColor3 = rarityColors[rarityValue] or rarityColors.Common
			local rarityStroke = rarityLabel:FindFirstChildOfClass("UIStroke")
			if rarityStroke then
				if rarityValue == "Dark" then
					rarityStroke.Color = Color3.fromRGB(128, 0, 128)
				elseif rarityValue == "Celestial" then
					rarityStroke.Color = Color3.fromRGB(237, 99, 255)
				elseif rarityValue == "Divine" then
					rarityStroke.Color = Color3.fromRGB(255, 170, 0)
				else
					rarityStroke.Color = Color3.fromRGB(0, 0, 0)
				end
			end
		end
		local imgOriginal, imgHovered = applyButtonEffects(frame.ImageButton)
		frame.ImageButton.MouseButton1Click:Connect(function()
			showPetInfo(numberedName, baseName)
			KeyboardClick2:Play()
			frame.ImageButton.Size = imgOriginal
			task.wait(0.1)
			frame.ImageButton.Size = imgHovered
		end)
	end
	updatePetHighlights()
end

-- Hex-string version of rarity colors, used for RichText tags below (separate from
-- the Color3 table above, which UI properties like TextColor3 require).
local rarityHexColors = {
	Common = "ffffff",
	Uncommon = "25ffff",
	Rare = "ffaa00",
	Epic = "aa00ff",
	Mythic = "ff0000",
	Legendary = "ffd700",
	Dark = "383838",
	Celestial = "ffffff",
	Divine = "ffff8f",
}

local function colorPetName(petName)
	local pet = Pets:FindFirstChild(petName)
	local rarity = pet and pet:FindFirstChild("Rarity")
	local rarityValue = rarity and rarity.Value or "Common"
	local color = rarityHexColors[rarityValue] or "ffffff"
	return '<font color="#' .. color .. '">' .. petName .. '</font>'
end

local errorShowing = false

-- Drops the error label in with a bounce, holds it, then tweens it back off screen.
-- Guarded by errorShowing so overlapping calls don't stack animations.
local function showError(message)
	if errorShowing then return end
	errorShowing = true

	local uiStroke = errorMsgLabel:FindFirstChildOfClass("UIStroke")
	errorMsgLabel.Text = message
	errorMsgLabel.Visible = true
	errorMsgLabel.TextTransparency = 0
	if uiStroke then uiStroke.Transparency = 0 end

	local hiddenPosition = UDim2.new(errorMsgLabel.Position.X.Scale, errorMsgLabel.Position.X.Offset, -0.1, 0)
	local shownPosition = UDim2.new(0.5, 0, 0.281, 0)

	errorMsgLabel.Position = hiddenPosition

	local dropTween = TweenService:Create(errorMsgLabel, TweenInfo.new(0.6, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out), {
		Position = shownPosition
	})
	dropTween:Play()
	dropTween.Completed:Wait()

	task.wait(1.5)

	local riseTween = TweenService:Create(errorMsgLabel, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.In), {
		Position = hiddenPosition
	})
	riseTween:Play()
	riseTween.Completed:Wait()

	errorMsgLabel.Visible = false
	errorMsgLabel.Position = shownPosition
	errorShowing = false
end

petInventory.ChildAdded:Connect(function(child)
	if child:IsA("StringValue") then
		populateInventory()
	end
end)
petInventory.ChildRemoved:Connect(function()
	populateInventory()
	if not selectedNumberedName or not petInventory:FindFirstChild(selectedNumberedName) then
		selectedNumberedName = nil
		selectedBaseName = nil
		petImage.Image = ""
		petPriceLabel.Text = "Cost: "
		equipButton.Text = "Equip"
	end
end)

equipButton.MouseButton1Click:Connect(function()
	if not selectedNumberedName or not selectedBaseName then return end
	local playerPetFolder = playerPets:FindFirstChild(localPlayer.Name)
	if playerPetFolder and playerPetFolder:FindFirstChild(selectedNumberedName) then
		UnequipPetEvent:FireServer(selectedNumberedName)
	else
		local MaxPet = localPlayer:WaitForChild("MaxPet")
		local CurrentPet = localPlayer:WaitForChild("CurrentPet")
		if CurrentPet.Value >= MaxPet.Value then
			showError("Max Pets Reached!!!!")
			return
		end
		EquipPetEvent:FireServer(selectedNumberedName, selectedBaseName)
	end
	KeyboardClick2:Play()
	equipButton.Size = equipOriginal
	task.wait(0.1)
	equipButton.Size = equipHovered
	task.wait(0.1)
	updateEquipButton()
end)

sellButton.MouseButton1Click:Connect(function()
	if not selectedNumberedName or not selectedBaseName then return end
	petSellText.RichText = true
	petSellText.Text = "Do You Want To Sell Your " .. colorPetName(selectedBaseName) .. "?"
	sellConfirmationLabel.Visible = true
	NotificationSound:Play()

	-- :Once() so re-opening the confirmation dialog for a different pet doesn't
	-- stack duplicate Yes/No listeners from previous sell attempts.
	yesSellButton.MouseButton1Click:Once(function()
		sellConfirmationLabel.Visible = false
		PetSellSound:Play()
		SellPetEvent:FireServer(selectedNumberedName, selectedBaseName)
		selectedNumberedName = nil
		selectedBaseName = nil
		petImage.Image = ""
		petPriceLabel.Text = "Cost: "
		equipButton.Text = "Equip"
		KeyboardClick2:Play()
		sellButton.Size = sellOriginal
		task.wait(0.1)
		sellButton.Size = sellHovered
	end)

	noSellButton.MouseButton1Click:Once(function()
		sellConfirmationLabel.Visible = false
		KeyboardClick2:Play()
	end)

	KeyboardClick2:Play()
	sellButton.Size = sellOriginal
	task.wait(0.1)
	sellButton.Size = sellHovered
end)

unequipAllButton.MouseButton1Click:Connect(function()
	UnequipAllEvent:FireServer()
	KeyboardClick2:Play()
	unequipAllButton.Size = unequipAllOriginal
	task.wait(0.1)
	unequipAllButton.Size = unequipAllHovered
end)

equipBestButton.MouseButton1Click:Connect(function()
	EquipBestEvent:FireServer()
	KeyboardClick2:Play()
	equipBestButton.Size = equipBestOriginal
	task.wait(0.1)
	equipBestButton.Size = equipBestHovered
	task.wait(0.1)
	updateEquipButton()
end)

populateInventory()