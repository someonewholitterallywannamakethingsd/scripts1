local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local character = LocalPlayer.Character
local humanoid = character:WaitForChild("Humanoid")

if humanoid.RigType ~= Enum.HumanoidRigType.R15 then
	game:GetService("StarterGui"):SetCore("SendNotification", {
	Title = "SUPER PLATFORMER 64 BETA: ERROR!!",
	Text = "Use R15 to make the magic work!", 
	})
end
local function load(char)
	loadstring(game:HttpGet("https://raw.githubusercontent.com/someonewholitterallywannamakethingsd/scripts1/refs/heads/main/obfuscatedbetamario.lua"))()
end

if character then
    load(character)
end

LocalPlayer.CharacterAdded:Connect(load)

local RunService = game:GetService("RunService")
local camera = game.Workspace.CurrentCamera

local CAMERA_DELAY = 0.1
local CAMERA_OFFSET = Vector3.new(0, 1, 0)

local currentRootPart = nil

local function updateCharacter(newChar)
	currentRootPart = newChar:WaitForChild("HumanoidRootPart", 5)
end

LocalPlayer.CharacterAdded:Connect(updateCharacter)

if LocalPlayer.Character then
	updateCharacter(character)
end

local previousPosition = Vector3.new()

if getgenv().CameraMode == "Follow" then
	RunService.RenderStepped:Connect(function(deltaTime)
		if not currentRootPart or not currentRootPart.Parent then return end
		if previousPosition == Vector3.new() then
			previousPosition = currentRootPart.Position
		end
		local currentPosition = currentRootPart.Position
		local targetPosition = currentPosition + CAMERA_OFFSET
		local newCameraPosition = previousPosition:Lerp(targetPosition, deltaTime / CAMERA_DELAY)
		local zoomLevel = (camera.CFrame.Position - camera.Focus.Position).Magnitude
		local cameraRotation = camera.CFrame - camera.CFrame.Position
		camera.CFrame = CFrame.new(newCameraPosition - cameraRotation.LookVector * zoomLevel) * cameraRotation
		previousPosition = newCameraPosition
	end)
elseif getgenv().CameraMode == "Accurate" then
	game:GetService("StarterGui"):SetCore("SendNotification", {
		Title = "SUPER PLATFORMER 64: Heads Up!",
		Text = "CONTROLS: left or right arrow keys/dpad buttons to look around!", 
	})
	-- random crap go
	-- Universal Third-Person Camera + 90° Snap Rotation
	-- Supports: Mouse, Controller, Mobile, Keyboard
	-- Includes: Smooth camera collision (raycast-based)

	local Players = game:GetService("Players")
	local UserInputService = game:GetService("UserInputService")

	local player = Players.LocalPlayer
	local camera = workspace.CurrentCamera

	local character, root, humanoid
	local cameraOffset = Vector3.new(0, 1.5, 0)

	local trackedY = nil
	local jumpDeadzone = 6
	local groundLerpSpeed = 6 
	local airTiltStrength = 1.6

	-- === SETTINGS ===
	local distance = 15
	local minDistance = 5
	local maxDistance = 50

	local yaw = 0
	local pitch = 15
	local minPitch = -40
	local maxPitch = 70

	local sensitivityMouse = 0.3
	local sensitivityController = 3
	local sensitivityTouch = 0.2
	local zoomSpeed = 2
	local smoothSpeed = 8

	local controllerDeadzone = 0.15

	-- Snap rotation
	local SNAP_ANGLE = 90

	-- Camera collision
	local CAMERA_PADDING = 0.5
	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Blacklist
	rayParams.IgnoreWater = true

	-- === SOUND SETUP ===
	local soundIds = {
		"rbxassetid://5005396033",
		"rbxassetid://5005396674",
		"rbxassetid://5005397921",
	}

	local rotateSounds = {}
	for _, id in ipairs(soundIds) do
		local s = Instance.new("Sound")
		s.SoundId = id
		s.Volume = 1.75
		s.Parent = camera
		table.insert(rotateSounds, s)
	end

	local function playRandomSound()
		rotateSounds[math.random(#rotateSounds)]:Play()
	end

	-- === HELPERS ===
	local function clamp(v, min, max)
		return math.max(min, math.min(max, v))
	end

	local function onCharacterAdded(char)
		character = char
		root = char:WaitForChild("HumanoidRootPart")
		humanoid = char:WaitForChild("Humanoid")
		trackedY = root.Position.Y

		rayParams.FilterDescendantsInstances = { character }
	end

	player.CharacterAdded:Connect(onCharacterAdded)
	if player.Character then
		onCharacterAdded(player.Character)
	end

	-- === INPUT ===
	local isRotating = false
	local touchInput, lastTouchPos

	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then return end

			if input.UserInputType == Enum.UserInputType.MouseButton2 then
			isRotating = true
			UserInputService.MouseBehavior = Enum.MouseBehavior.LockCurrentPosition
		end

		if input.KeyCode == Enum.KeyCode.Left then
			yaw -= SNAP_ANGLE
			playRandomSound()
		elseif input.KeyCode == Enum.KeyCode.Right then
			yaw += SNAP_ANGLE
			playRandomSound()
		end

		if input.KeyCode == Enum.KeyCode.DPadLeft then
			yaw -= SNAP_ANGLE
			playRandomSound()
		elseif input.KeyCode == Enum.KeyCode.DPadRight then
			yaw += SNAP_ANGLE
			playRandomSound()
		end
	end)

	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton2 then
			isRotating = false
			UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		end
	end)

	-- === MOBILE TOUCH ===
	UserInputService.TouchStarted:Connect(function(input)
		touchInput = input
		lastTouchPos = input.Position
	end)

	UserInputService.TouchEnded:Connect(function(input)
		if input == touchInput then
			touchInput = nil
			lastTouchPos = nil
		end
	end)

	UserInputService.TouchMoved:Connect(function(input)
		if input == touchInput and lastTouchPos then
			local delta = input.Position - lastTouchPos
			yaw += delta.X * sensitivityTouch
			pitch = clamp(pitch - delta.Y * sensitivityTouch, minPitch, maxPitch)
			lastTouchPos = input.Position
		end
	end)

	-- === ZOOM ===
	UserInputService.InputChanged:Connect(function(input, processed)
		if processed then return end
		if input.UserInputType == Enum.UserInputType.MouseWheel then
			distance = clamp(distance - input.Position.Z * zoomSpeed, minDistance, maxDistance)
		end
	end)

	-- === MAIN LOOP ===
	RunService.RenderStepped:Connect(function(dt)
		if not (character and root and humanoid) then return end

		camera.CameraType = Enum.CameraType.Scriptable
		if isRotating then
			local delta = UserInputService:GetMouseDelta()
			yaw += delta.X * sensitivityMouse
			pitch = clamp(pitch - delta.Y * sensitivityMouse, minPitch, maxPitch)
		end
		for _, inputObj in ipairs(UserInputService:GetGamepadState(Enum.UserInputType.Gamepad1)) do
			if inputObj.KeyCode == Enum.KeyCode.Thumbstick2 then
				local pos = inputObj.Position
				if math.abs(pos.X) > controllerDeadzone or math.abs(pos.Y) > controllerDeadzone then
					yaw += pos.X * sensitivityController
					pitch = clamp(pitch + pos.Y * sensitivityController, minPitch, maxPitch)
				end
			end
		end

		local currentY = root.Position.Y
		if trackedY == nil then
			trackedY = currentY
		end

		local isGrounded = humanoid.FloorMaterial ~= Enum.Material.Air
		local heightDiff = currentY - trackedY
		local dynamicLookOffsetY = 0

		if isGrounded then
			trackedY = trackedY + (currentY - trackedY) * clamp(dt * groundLerpSpeed, 0, 1)
		else
			if heightDiff > jumpDeadzone then
				local excess = heightDiff - jumpDeadzone
				trackedY += excess * clamp(dt * 3, 0, 1)
				dynamicLookOffsetY = excess * airTiltStrength
			elseif heightDiff < -2 then
				trackedY = trackedY + (currentY - trackedY) * clamp(dt * groundLerpSpeed, 0, 1)
			end
		end

		local anchorPos = Vector3.new(root.Position.X, trackedY, root.Position.Z) + cameraOffset
		local lookTarget = anchorPos + Vector3.new(0, dynamicLookOffsetY, 0)

		local yawRad = math.rad(yaw)
		local pitchRad = math.rad(pitch)

		local offset = Vector3.new(
			math.cos(yawRad) * math.cos(pitchRad),
			math.sin(pitchRad),
			math.sin(yawRad) * math.cos(pitchRad)
		) * -distance

		local desiredPos = anchorPos + offset
		local direction = desiredPos - anchorPos
		local result = workspace:Raycast(anchorPos, direction, rayParams)
		local finalPos = desiredPos

		if result then
			finalPos = result.Position - direction.Unit * CAMERA_PADDING
		end

		local targetCFrame = CFrame.new(finalPos, lookTarget)
		camera.CFrame = camera.CFrame:Lerp(targetCFrame, clamp(dt * smoothSpeed, 0, 1))
	end)
else
	return
end

game:GetService("StarterGui"):SetCore("SendNotification", {
	Title = "SUPER PLATFORMER 64: BETA LOADED",
	Text = "Credits to GildedCore127/AbsoluteManiac. no CurrentAngle used", 
})