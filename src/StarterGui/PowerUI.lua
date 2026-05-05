--[[
	PowerUI (LocalScript)
	Place in: StarterGui > PowerUI

	Displays the player's current power, cooldown bar,
	and a large "USE POWER" button / keybind hint.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local PowersConfig = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("PowersConfig"))

local Events = ReplicatedStorage:WaitForChild("Events")
local PowerChanged   = Events:WaitForChild("PowerChanged")
local UsePower       = Events:WaitForChild("UsePower")
local CooldownUpdate = Events:WaitForChild("CooldownUpdate")

local player = Players.LocalPlayer

---------------------------------------------------------------------------
-- Build the UI
---------------------------------------------------------------------------
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "PowerHUD"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = player:WaitForChild("PlayerGui")

-- Main container (bottom center)
local container = Instance.new("Frame")
container.Name = "PowerContainer"
container.Size = UDim2.new(0, 260, 0, 120)
container.Position = UDim2.new(0.5, -130, 1, -140)
container.BackgroundColor3 = Color3.fromRGB(20, 20, 30)
container.BackgroundTransparency = 0.2
container.BorderSizePixel = 0
container.Parent = screenGui

local containerCorner = Instance.new("UICorner")
containerCorner.CornerRadius = UDim.new(0, 16)
containerCorner.Parent = container

local containerStroke = Instance.new("UIStroke")
containerStroke.Thickness = 2
containerStroke.Color = Color3.fromRGB(100, 100, 255)
containerStroke.Parent = container

-- Power name label
local powerName = Instance.new("TextLabel")
powerName.Name = "PowerName"
powerName.Size = UDim2.new(1, -20, 0, 30)
powerName.Position = UDim2.new(0, 10, 0, 8)
powerName.BackgroundTransparency = 1
powerName.Font = Enum.Font.GothamBold
powerName.TextSize = 22
powerName.TextColor3 = Color3.fromRGB(255, 255, 255)
powerName.Text = "No Power"
powerName.TextXAlignment = Enum.TextXAlignment.Center
powerName.Parent = container

-- Rarity label
local rarityLabel = Instance.new("TextLabel")
rarityLabel.Name = "Rarity"
rarityLabel.Size = UDim2.new(1, -20, 0, 16)
rarityLabel.Position = UDim2.new(0, 10, 0, 36)
rarityLabel.BackgroundTransparency = 1
rarityLabel.Font = Enum.Font.Gotham
rarityLabel.TextSize = 14
rarityLabel.TextColor3 = Color3.fromRGB(180, 180, 180)
rarityLabel.Text = ""
rarityLabel.TextXAlignment = Enum.TextXAlignment.Center
rarityLabel.Parent = container

-- Cooldown bar background
local cooldownBg = Instance.new("Frame")
cooldownBg.Name = "CooldownBg"
cooldownBg.Size = UDim2.new(1, -30, 0, 10)
cooldownBg.Position = UDim2.new(0, 15, 0, 58)
cooldownBg.BackgroundColor3 = Color3.fromRGB(40, 40, 50)
cooldownBg.BorderSizePixel = 0
cooldownBg.Parent = container

local cooldownBgCorner = Instance.new("UICorner")
cooldownBgCorner.CornerRadius = UDim.new(0, 5)
cooldownBgCorner.Parent = cooldownBg

-- Cooldown bar fill
local cooldownFill = Instance.new("Frame")
cooldownFill.Name = "CooldownFill"
cooldownFill.Size = UDim2.new(1, 0, 1, 0)
cooldownFill.BackgroundColor3 = Color3.fromRGB(0, 200, 100)
cooldownFill.BorderSizePixel = 0
cooldownFill.Parent = cooldownBg

local cooldownFillCorner = Instance.new("UICorner")
cooldownFillCorner.CornerRadius = UDim.new(0, 5)
cooldownFillCorner.Parent = cooldownFill

-- Use Power button
local useButton = Instance.new("TextButton")
useButton.Name = "UseButton"
useButton.Size = UDim2.new(1, -30, 0, 32)
useButton.Position = UDim2.new(0, 15, 0, 76)
useButton.BackgroundColor3 = Color3.fromRGB(80, 80, 200)
useButton.Font = Enum.Font.GothamBold
useButton.TextSize = 16
useButton.TextColor3 = Color3.fromRGB(255, 255, 255)
useButton.Text = "USE POWER [Q]"
useButton.Parent = container

local useButtonCorner = Instance.new("UICorner")
useButtonCorner.CornerRadius = UDim.new(0, 8)
useButtonCorner.Parent = useButton

---------------------------------------------------------------------------
-- State
---------------------------------------------------------------------------
local currentPowerKey = nil
local cooldownEndTime = 0
local cooldownDuration = 0

---------------------------------------------------------------------------
-- Update display
---------------------------------------------------------------------------
local function updatePowerDisplay(powerKey)
	currentPowerKey = powerKey
	if not powerKey then
		powerName.Text = "No Power"
		rarityLabel.Text = ""
		containerStroke.Color = Color3.fromRGB(100, 100, 100)
		return
	end

	local cfg = PowersConfig.GetPower(powerKey)
	if cfg then
		powerName.Text = (cfg.Emoji or "") .. " " .. cfg.Name
		rarityLabel.Text = cfg.Rarity .. " | " .. cfg.Description
		containerStroke.Color = PowersConfig.GetRarityColor(powerKey)

		-- Flash effect
		local flash = TweenService:Create(container, TweenInfo.new(0.3, Enum.EasingStyle.Quad), {
			BackgroundColor3 = PowersConfig.GetRarityColor(powerKey)
		})
		flash:Play()
		flash.Completed:Connect(function()
			TweenService:Create(container, TweenInfo.new(0.5, Enum.EasingStyle.Quad), {
				BackgroundColor3 = Color3.fromRGB(20, 20, 30)
			}):Play()
		end)
	end
end

---------------------------------------------------------------------------
-- Cooldown animation
---------------------------------------------------------------------------
local function startCooldownAnimation(duration)
	cooldownDuration = duration
	cooldownEndTime = tick() + duration
	cooldownFill.Size = UDim2.new(0, 0, 1, 0)
	cooldownFill.BackgroundColor3 = Color3.fromRGB(255, 80, 80)
	useButton.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
	useButton.Text = "COOLING DOWN..."
end

game:GetService("RunService").RenderStepped:Connect(function()
	if cooldownDuration > 0 and tick() < cooldownEndTime then
		local elapsed = cooldownDuration - (cooldownEndTime - tick())
		local ratio = math.clamp(elapsed / cooldownDuration, 0, 1)
		cooldownFill.Size = UDim2.new(ratio, 0, 1, 0)

		-- Shift color from red to green
		cooldownFill.BackgroundColor3 = Color3.fromRGB(
			255 * (1 - ratio),
			200 * ratio,
			100 * ratio
		)
	elseif cooldownDuration > 0 and tick() >= cooldownEndTime then
		cooldownFill.Size = UDim2.new(1, 0, 1, 0)
		cooldownFill.BackgroundColor3 = Color3.fromRGB(0, 200, 100)
		cooldownDuration = 0
		useButton.BackgroundColor3 = Color3.fromRGB(80, 80, 200)
		useButton.Text = "USE POWER [Q]"
	end
end)

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------
PowerChanged.OnClientEvent:Connect(function(playerOrKey, maybeKey)
	-- PowerChanged fires as (player, key) for all-client broadcast
	-- and (key) for direct single-client fire
	if typeof(playerOrKey) == "string" then
		updatePowerDisplay(playerOrKey)
	elseif typeof(playerOrKey) == "Instance" and playerOrKey == player then
		updatePowerDisplay(maybeKey)
	end
end)

CooldownUpdate.OnClientEvent:Connect(function(duration)
	startCooldownAnimation(duration)
end)

---------------------------------------------------------------------------
-- Input
---------------------------------------------------------------------------
local function firePower()
	if cooldownDuration > 0 and tick() < cooldownEndTime then return end
	UsePower:FireServer()
end

useButton.MouseButton1Click:Connect(firePower)

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then return end
	if input.KeyCode == Enum.KeyCode.Q then
		firePower()
	end
end)

-- Fetch initial power
task.spawn(function()
	local GetPower = Events:WaitForChild("GetPower")
	local key = GetPower:InvokeServer()
	if key then
		updatePowerDisplay(key)
	end
end)
