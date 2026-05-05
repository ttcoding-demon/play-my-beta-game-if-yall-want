--[[
	GameUI (LocalScript)
	Place in: StarterGui > GameUI

	Displays:
	- Round timer
	- Game mode indicator
	- Random event banner
	- Floating notifications (steal alerts, power changes)
	- Intermission countdown
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Events = ReplicatedStorage:WaitForChild("Events")
local RoundInfo    = Events:WaitForChild("RoundInfo")
local RandomEvent  = Events:WaitForChild("RandomEvent")
local Notification = Events:WaitForChild("Notification")
local StealSuccess = Events:WaitForChild("StealSuccess")
local GameModeChanged = Events:WaitForChild("GameModeChanged")

local PowersConfig = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("PowersConfig"))

local player = Players.LocalPlayer

---------------------------------------------------------------------------
-- Screen GUI
---------------------------------------------------------------------------
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "GameHUD"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = player:WaitForChild("PlayerGui")

---------------------------------------------------------------------------
-- Top Bar: Timer + Mode
---------------------------------------------------------------------------
local topBar = Instance.new("Frame")
topBar.Name = "TopBar"
topBar.Size = UDim2.new(0, 400, 0, 50)
topBar.Position = UDim2.new(0.5, -200, 0, 10)
topBar.BackgroundColor3 = Color3.fromRGB(15, 15, 25)
topBar.BackgroundTransparency = 0.3
topBar.BorderSizePixel = 0
topBar.Parent = screenGui

Instance.new("UICorner", topBar).CornerRadius = UDim.new(0, 12)

local timerLabel = Instance.new("TextLabel")
timerLabel.Name = "Timer"
timerLabel.Size = UDim2.new(0.5, 0, 1, 0)
timerLabel.Position = UDim2.new(0, 0, 0, 0)
timerLabel.BackgroundTransparency = 1
timerLabel.Font = Enum.Font.GothamBold
timerLabel.TextSize = 28
timerLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
timerLabel.Text = "3:00"
timerLabel.Parent = topBar

local modeLabel = Instance.new("TextLabel")
modeLabel.Name = "Mode"
modeLabel.Size = UDim2.new(0.5, 0, 1, 0)
modeLabel.Position = UDim2.new(0.5, 0, 0, 0)
modeLabel.BackgroundTransparency = 1
modeLabel.Font = Enum.Font.GothamBold
modeLabel.TextSize = 18
modeLabel.TextColor3 = Color3.fromRGB(200, 200, 255)
modeLabel.Text = "FREE FOR ALL"
modeLabel.Parent = topBar

---------------------------------------------------------------------------
-- Event Banner (shown when random event is active)
---------------------------------------------------------------------------
local eventBanner = Instance.new("Frame")
eventBanner.Name = "EventBanner"
eventBanner.Size = UDim2.new(0, 350, 0, 45)
eventBanner.Position = UDim2.new(0.5, -175, 0, 70)
eventBanner.BackgroundColor3 = Color3.fromRGB(255, 180, 0)
eventBanner.BackgroundTransparency = 0.2
eventBanner.BorderSizePixel = 0
eventBanner.Visible = false
eventBanner.Parent = screenGui

Instance.new("UICorner", eventBanner).CornerRadius = UDim.new(0, 10)

local eventLabel = Instance.new("TextLabel")
eventLabel.Name = "EventText"
eventLabel.Size = UDim2.new(1, 0, 1, 0)
eventLabel.BackgroundTransparency = 1
eventLabel.Font = Enum.Font.GothamBold
eventLabel.TextSize = 22
eventLabel.TextColor3 = Color3.fromRGB(30, 30, 30)
eventLabel.Text = ""
eventLabel.Parent = eventBanner

---------------------------------------------------------------------------
-- Notification feed (right side)
---------------------------------------------------------------------------
local notifContainer = Instance.new("Frame")
notifContainer.Name = "NotificationContainer"
notifContainer.Size = UDim2.new(0, 320, 0, 400)
notifContainer.Position = UDim2.new(1, -330, 0.5, -200)
notifContainer.BackgroundTransparency = 1
notifContainer.Parent = screenGui

local notifLayout = Instance.new("UIListLayout")
notifLayout.SortOrder = Enum.SortOrder.LayoutOrder
notifLayout.VerticalAlignment = Enum.VerticalAlignment.Bottom
notifLayout.Padding = UDim.new(0, 4)
notifLayout.Parent = notifContainer

local notifCount = 0

local function showNotification(text, color)
	notifCount = notifCount + 1
	local notif = Instance.new("TextLabel")
	notif.Name = "Notif_" .. notifCount
	notif.Size = UDim2.new(1, 0, 0, 30)
	notif.BackgroundColor3 = Color3.fromRGB(20, 20, 30)
	notif.BackgroundTransparency = 0.3
	notif.BorderSizePixel = 0
	notif.Font = Enum.Font.GothamBold
	notif.TextSize = 14
	notif.TextColor3 = color or Color3.fromRGB(255, 255, 255)
	notif.Text = text
	notif.TextXAlignment = Enum.TextXAlignment.Right
	notif.LayoutOrder = notifCount
	notif.Parent = notifContainer

	Instance.new("UICorner", notif).CornerRadius = UDim.new(0, 6)
	Instance.new("UIPadding", notif).PaddingRight = UDim.new(0, 8)

	-- Slide in
	notif.Position = UDim2.new(1, 0, 0, 0)
	TweenService:Create(notif, TweenInfo.new(0.3, Enum.EasingStyle.Back), {
		Position = UDim2.new(0, 0, 0, 0)
	}):Play()

	-- Fade out after 4 seconds
	task.delay(4, function()
		local fadeOut = TweenService:Create(notif, TweenInfo.new(0.5, Enum.EasingStyle.Quad), {
			BackgroundTransparency = 1,
			TextTransparency = 1,
		})
		fadeOut:Play()
		fadeOut.Completed:Connect(function()
			notif:Destroy()
		end)
	end)

	-- Limit visible notifications
	local children = notifContainer:GetChildren()
	local labels = {}
	for _, c in ipairs(children) do
		if c:IsA("TextLabel") then
			table.insert(labels, c)
		end
	end
	if #labels > 8 then
		labels[1]:Destroy()
	end
end

---------------------------------------------------------------------------
-- Steal feed (center kill-feed style)
---------------------------------------------------------------------------
local stealFeed = Instance.new("Frame")
stealFeed.Name = "StealFeed"
stealFeed.Size = UDim2.new(0, 350, 0, 200)
stealFeed.Position = UDim2.new(0.5, -175, 0, 120)
stealFeed.BackgroundTransparency = 1
stealFeed.Parent = screenGui

local stealLayout = Instance.new("UIListLayout")
stealLayout.SortOrder = Enum.SortOrder.LayoutOrder
stealLayout.Padding = UDim.new(0, 2)
stealLayout.Parent = stealFeed

local stealCount = 0

local function showStealFeed(attackerName, victimName, powerKey)
	stealCount = stealCount + 1
	local cfg = PowersConfig.GetPower(powerKey)
	local powerName = cfg and cfg.Name or powerKey

	local entry = Instance.new("TextLabel")
	entry.Name = "Steal_" .. stealCount
	entry.Size = UDim2.new(1, 0, 0, 22)
	entry.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
	entry.BackgroundTransparency = 0.5
	entry.BorderSizePixel = 0
	entry.Font = Enum.Font.GothamBold
	entry.TextSize = 14
	entry.TextColor3 = Color3.fromRGB(255, 255, 255)
	entry.Text = attackerName .. " stole " .. powerName .. " from " .. victimName
	entry.LayoutOrder = stealCount
	entry.Parent = stealFeed

	Instance.new("UICorner", entry).CornerRadius = UDim.new(0, 4)

	task.delay(5, function()
		local fade = TweenService:Create(entry, TweenInfo.new(0.5), {
			BackgroundTransparency = 1, TextTransparency = 1
		})
		fade:Play()
		fade.Completed:Connect(function() entry:Destroy() end)
	end)

	-- Limit
	local children = stealFeed:GetChildren()
	local labels = {}
	for _, c in ipairs(children) do
		if c:IsA("TextLabel") then table.insert(labels, c) end
	end
	if #labels > 6 then labels[1]:Destroy() end
end

---------------------------------------------------------------------------
-- Big center announcement
---------------------------------------------------------------------------
local centerAnnounce = Instance.new("TextLabel")
centerAnnounce.Name = "CenterAnnounce"
centerAnnounce.Size = UDim2.new(0, 600, 0, 80)
centerAnnounce.Position = UDim2.new(0.5, -300, 0.3, 0)
centerAnnounce.BackgroundTransparency = 1
centerAnnounce.Font = Enum.Font.GothamBlack
centerAnnounce.TextSize = 42
centerAnnounce.TextColor3 = Color3.fromRGB(255, 255, 255)
centerAnnounce.TextStrokeTransparency = 0.5
centerAnnounce.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
centerAnnounce.Text = ""
centerAnnounce.Visible = false
centerAnnounce.Parent = screenGui

local function showCenterAnnouncement(text, color, duration)
	centerAnnounce.Text = text
	centerAnnounce.TextColor3 = color or Color3.fromRGB(255, 255, 255)
	centerAnnounce.Visible = true
	centerAnnounce.TextTransparency = 0

	-- Scale in
	centerAnnounce.TextSize = 10
	TweenService:Create(centerAnnounce, TweenInfo.new(0.4, Enum.EasingStyle.Back), {
		TextSize = 42
	}):Play()

	task.delay(duration or 3, function()
		local fade = TweenService:Create(centerAnnounce, TweenInfo.new(0.5), {
			TextTransparency = 1
		})
		fade:Play()
		fade.Completed:Connect(function()
			centerAnnounce.Visible = false
		end)
	end)
end

---------------------------------------------------------------------------
-- Event Handlers
---------------------------------------------------------------------------
local modeDisplayNames = {
	FreeForAll = "FREE FOR ALL",
	LastPowerStanding = "LAST POWER STANDING",
	Teams = "TEAM MODE",
	BossMode = "BOSS MODE",
}

RoundInfo.OnClientEvent:Connect(function(eventType, mode, timeLeft)
	if eventType == "Timer" then
		local mins = math.floor(timeLeft / 60)
		local secs = timeLeft % 60
		timerLabel.Text = string.format("%d:%02d", mins, secs)

		-- Flash red when low
		if timeLeft <= 10 then
			timerLabel.TextColor3 = Color3.fromRGB(255, 80, 80)
		else
			timerLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
		end

	elseif eventType == "RoundStart" then
		local displayMode = modeDisplayNames[mode] or mode
		modeLabel.Text = displayMode
		showCenterAnnouncement("ROUND START!\n" .. displayMode, Color3.fromRGB(100, 255, 100), 3)

	elseif eventType == "RoundEnd" then
		showCenterAnnouncement("ROUND OVER!", Color3.fromRGB(255, 100, 100), 3)

	elseif eventType == "Intermission" then
		timerLabel.Text = tostring(timeLeft)
		modeLabel.Text = "INTERMISSION"
		showCenterAnnouncement("INTERMISSION", Color3.fromRGB(200, 200, 255), 2)
	end
end)

RandomEvent.OnClientEvent:Connect(function(eventName, duration)
	if eventName == "" then
		eventBanner.Visible = false
	else
		eventLabel.Text = eventName
		eventBanner.Visible = true
		showCenterAnnouncement(eventName, Color3.fromRGB(255, 200, 0), 3)

		-- Auto-hide after duration
		if duration and duration > 0 then
			task.delay(duration, function()
				eventBanner.Visible = false
			end)
		end
	end
end)

GameModeChanged.OnClientEvent:Connect(function(mode)
	local display = modeDisplayNames[mode] or mode
	modeLabel.Text = display
end)

Notification.OnClientEvent:Connect(function(text, color)
	showNotification(text, color)
end)

StealSuccess.OnClientEvent:Connect(function(attacker, victim, powerKey)
	if attacker and victim then
		showStealFeed(attacker.Name, victim.Name, powerKey)
	end
end)
