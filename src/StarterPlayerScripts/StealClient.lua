--[[
	StealClient (LocalScript)
	Place in: StarterPlayerScripts > StealClient

	Handles the client-side steal targeting:
	- Click / tap on another player to attempt a steal
	- Highlights the nearest player in range
	- Sends StealAttempt to server
]]

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("GameConfig"))

local Events = ReplicatedStorage:WaitForChild("Events")
local StealAttempt = Events:WaitForChild("StealAttempt")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

---------------------------------------------------------------------------
-- Highlight system: show who you can steal from
---------------------------------------------------------------------------
local currentHighlight = nil
local highlightedPlayer = nil

local function clearHighlight()
	if currentHighlight then
		currentHighlight:Destroy()
		currentHighlight = nil
	end
	highlightedPlayer = nil
end

local function setHighlight(targetChar)
	if currentHighlight and currentHighlight.Parent == targetChar then
		return -- already highlighted
	end
	clearHighlight()

	local hl = Instance.new("Highlight")
	hl.Name = "StealHighlight"
	hl.Adornee = targetChar
	hl.FillColor = Color3.fromRGB(255, 50, 50)
	hl.FillTransparency = 0.7
	hl.OutlineColor = Color3.fromRGB(255, 100, 100)
	hl.OutlineTransparency = 0.3
	hl.Parent = targetChar

	currentHighlight = hl
end

---------------------------------------------------------------------------
-- Find nearest player in range
---------------------------------------------------------------------------
local function getNearestTarget()
	local char = player.Character
	if not char then return nil end
	local root = char:FindFirstChild("HumanoidRootPart")
	if not root then return nil end

	local bestPlayer = nil
	local bestDist = GameConfig.STEAL_RANGE

	for _, other in ipairs(Players:GetPlayers()) do
		if other ~= player and other.Character then
			local otherRoot = other.Character:FindFirstChild("HumanoidRootPart")
			local otherHum = other.Character:FindFirstChildOfClass("Humanoid")
			if otherRoot and otherHum and otherHum.Health > 0 then
				local dist = (otherRoot.Position - root.Position).Magnitude
				if dist < bestDist then
					bestDist = dist
					bestPlayer = other
				end
			end
		end
	end

	return bestPlayer
end

---------------------------------------------------------------------------
-- Update highlight every frame
---------------------------------------------------------------------------
RunService.RenderStepped:Connect(function()
	local target = getNearestTarget()
	if target and target.Character then
		setHighlight(target.Character)
		highlightedPlayer = target
	else
		clearHighlight()
	end
end)

---------------------------------------------------------------------------
-- Click / Tap to steal
---------------------------------------------------------------------------
local function attemptSteal()
	if highlightedPlayer then
		StealAttempt:FireServer(highlightedPlayer)
	end
end

-- Mouse click
UserInputService.InputBegan:Connect(function(input, processed)
	if processed then return end

	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		-- Check if clicking on a player
		local mousePos = input.Position
		local ray = camera:ViewportPointToRay(mousePos.X, mousePos.Y)

		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		if player.Character then
			params.FilterDescendantsInstances = { player.Character }
		end

		local result = workspace:Raycast(ray.Origin, ray.Direction * 100, params)
		if result and result.Instance then
			local hitChar = result.Instance:FindFirstAncestorOfClass("Model")
			if hitChar then
				local hitPlayer = Players:GetPlayerFromCharacter(hitChar)
				if hitPlayer and hitPlayer ~= player then
					StealAttempt:FireServer(hitPlayer)
					return
				end
			end
		end

		-- Fallback: steal from nearest highlighted player
		attemptSteal()

	elseif input.KeyCode == Enum.KeyCode.E then
		-- E key as quick-steal
		attemptSteal()
	end
end)

-- Touch tap (mobile)
UserInputService.TouchTap:Connect(function(positions, processed)
	if processed then return end
	attemptSteal()
end)
