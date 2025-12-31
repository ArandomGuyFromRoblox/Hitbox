--// SERVICES
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local CoreGui = game:GetService("CoreGui")
local UIS = game:GetService("UserInputService")

--// GUI
local gui = Instance.new("ScreenGui", CoreGui)
gui.Name = "SafeHitboxGUI"
gui.ResetOnSpawn = false

-- Main frame (moves together with button + slider)
local frame = Instance.new("Frame", gui)
frame.Size = UDim2.new(0, 200, 0, 120)
frame.Position = UDim2.new(0.05, 0, 0.55, 0)
frame.BackgroundColor3 = Color3.fromRGB(30,30,30)
frame.BorderSizePixel = 0
Instance.new("UICorner", frame).CornerRadius = UDim.new(0,16)

-- Toggle Button
local button = Instance.new("TextButton", frame)
button.Size = UDim2.new(1, -20, 0, 45)
button.Position = UDim2.new(0, 10, 0, 10)
button.Text = "HITBOX: OFF"
button.Font = Enum.Font.GothamBold
button.TextSize = 16
button.TextColor3 = Color3.new(1,1,1)
button.BackgroundColor3 = Color3.fromRGB(35,35,35)
button.BorderSizePixel = 0
button.AutoButtonColor = false
Instance.new("UICorner", button).CornerRadius = UDim.new(0,12)

-- Slider Bar
local sliderBar = Instance.new("Frame", frame)
sliderBar.Size = UDim2.new(1, -20, 0, 8)
sliderBar.Position = UDim2.new(0, 10, 0, 75)
sliderBar.BackgroundColor3 = Color3.fromRGB(60,60,60)
sliderBar.BorderSizePixel = 0
Instance.new("UICorner", sliderBar).CornerRadius = UDim.new(1,0)

local sliderKnob = Instance.new("Frame", sliderBar)
sliderKnob.Size = UDim2.new(0, 14, 0, 14)
sliderKnob.Position = UDim2.new(0.5, -7, -0.4, 0)
sliderKnob.BackgroundColor3 = Color3.fromRGB(200,50,50)
sliderKnob.BorderSizePixel = 0
Instance.new("UICorner", sliderKnob).CornerRadius = UDim.new(1,0)

--// Variables
local enabled = false
local hitboxes = {}
local MIN_SIZE, MAX_SIZE = 10, 60
local currentSize = 30
local draggingFrame, dragStart, startPos = false, nil, nil
local slidingKnob = false

-- Update hitbox sizes live
local function updateSizes()
	for _, data in pairs(hitboxes) do
		if data.part then
			data.part.Size = Vector3.new(currentSize, currentSize + 2, currentSize)
		end
	end
end

-- Create hitbox for a player
local function createHitbox(player)
	if player == LocalPlayer then return end
	if not player.Character then return end
	local hrp = player.Character:FindFirstChild("HumanoidRootPart")
	if not hrp then return end

	-- Safe anchored invisible part
	local part = Instance.new("Part")
	part.Size = Vector3.new(currentSize, currentSize + 2, currentSize)
	part.Transparency = 1
	part.Anchored = true -- safe
	part.CanCollide = false
	part.CFrame = hrp.CFrame
	part.Parent = workspace

	-- SelectionBox outline
	local box = Instance.new("SelectionBox")
	box.Adornee = part
	box.Color3 = Color3.fromRGB(255,0,0)
	box.LineThickness = 0.15
	box.SurfaceTransparency = 1
	box.Parent = CoreGui

	hitboxes[player] = {part = part, box = box}

	-- Update position continuously
	task.spawn(function()
		while enabled and hitboxes[player] and hitboxes[player].part do
			if hrp.Parent then
				hitboxes[player].part.CFrame = hrp.CFrame
			end
			task.wait()
		end
	end)
end

-- Remove all hitboxes
local function removeAll()
	for _, data in pairs(hitboxes) do
		if data.box then data.box:Destroy() end
		if data.part then data.part:Destroy() end
	end
	hitboxes = {}
end

-- Toggle button
button.MouseButton1Click:Connect(function()
	enabled = not enabled
	button.Text = enabled and "HITBOX: ON" or "HITBOX: OFF"
	button.BackgroundColor3 = enabled and Color3.fromRGB(180,0,0) or Color3.fromRGB(35,35,35)
	if enabled then
		for _, p in pairs(Players:GetPlayers()) do
			createHitbox(p)
		end
	else
		removeAll()
	end
end)

-- Slider logic
sliderKnob.InputBegan:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 then
		slidingKnob = true
	end
end)

sliderKnob.InputEnded:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 then
		slidingKnob = false
	end
end)

UIS.InputChanged:Connect(function(i)
	if slidingKnob and i.UserInputType == Enum.UserInputType.MouseMovement then
		local x = math.clamp(
			(i.Position.X - sliderBar.AbsolutePosition.X) / sliderBar.AbsoluteSize.X,
			0, 1
		)
		sliderKnob.Position = UDim2.new(x, -7, -0.4, 0)
		currentSize = MIN_SIZE + (MAX_SIZE - MIN_SIZE) * x
		updateSizes()
	end
end)

-- Drag frame (disabled if slider is being dragged)
frame.InputBegan:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 and not slidingKnob then
		draggingFrame = true
		dragStart = i.Position
		startPos = frame.Position
	end
end)

frame.InputEnded:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 then
		draggingFrame = false
	end
end)

UIS.InputChanged:Connect(function(i)
	if draggingFrame and i.UserInputType == Enum.UserInputType.MouseMovement then
		local delta = i.Position - dragStart
		frame.Position = UDim2.new(
			startPos.X.Scale, startPos.X.Offset + delta.X,
			startPos.Y.Scale, startPos.Y.Offset + delta.Y
		)
	end
end)

-- Handle respawns
Players.PlayerAdded:Connect(function(p)
	p.CharacterAdded:Connect(function()
		if enabled then
			task.wait(1)
			createHitbox(p)
		end
	end)
end)
