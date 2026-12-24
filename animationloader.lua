-- ANIMATION LOADER (ANY RIG WHATSOEVER)
-- thx gemini i dont really wanna code this for 3485798723486729346 years
-- upd: i finally fixed bullshit

pcall(function()
    game:GetService("StarterGui"):SetCore("SendNotification", {
        Title = "ANIMATION LOADER LOADED",
        Text = "yeah lets go",
        Duration = 10
    })
end)
local gs = function(s) return game:GetService(s) end
local runs = gs("RunService")
local currentTrack = nil
local currentAnimData = nil

local rigmap = {
    ["Head"]      = "Head",
    ["Left Arm"]  = "Left Shoulder",
    ["Right Arm"] = "Right Shoulder",
    ["Left Leg"]  = "Left Hip",
    ["Right Leg"] = "Right Hip",
    ["Torso"]     = "RootJoint",
    ["HumanoidRootPart"] = "RootJoint"
}
local motorCache = {}

local function getRigMotors(rig)
	local cached = motorCache[rig]
	if cached then
		return cached
	end

	cached = {}
	for _, motorName in pairs(rigmap) do
		if not cached[motorName] then
			local found = rig:FindFirstChild(motorName, true)
			if found and found:IsA("Motor6D") then
				cached[motorName] = {
					Motor = found,
					BaseC0 = found.C0,
				}
			end
		end
	end
	motorCache[rig] = cached
	return cached
end

local function resetRigMotors(rig)
	local motors = motorCache[rig]
	if not motors then
		return
	end
	for _, entry in pairs(motors) do
		if motorName == "RootJoint" then
			entry.Motor.C0 = entry.BaseC0 * cf:Inverse()
		else
	    	entry.Motor.C0 = entry.BaseC0 * cf
		end
    end
end

local function normalizePoseName(name)
	if name == "HumanoidRootPart" or name == "Root" then
		return "Torso"
	end
	return name
end

getgenv().loadanim = function(assetId, animName)
	local success, result = pcall(function()
		return game:GetObjects("rbxassetid://" .. assetId)
	end)
	if not success or not result or not result[1] then
		warn("Loader: Failed to fetch asset ID:", assetId)
		return nil
	end

	local root = result[1]
	local animSavesObj = root:FindFirstChild("AnimSaves", true)
	local container = root
	if animSavesObj then
		if animSavesObj:IsA("ObjectValue") and animSavesObj.Value then
			container = animSavesObj.Value
		elseif animSavesObj:IsA("Folder") or animSavesObj:IsA("Model") or animSavesObj:IsA("KeyframeSequence") then
			container = animSavesObj:IsA("KeyframeSequence") and animSavesObj.Parent or animSavesObj
		end
	end

	local keyframeSeq = container:FindFirstChild(animName, true) or root:FindFirstChild(animName, true)
	if keyframeSeq and keyframeSeq:IsA("ObjectValue") then
		keyframeSeq = keyframeSeq.Value
	end
	if not keyframeSeq or not keyframeSeq:IsA("KeyframeSequence") then
		warn("Loader: Could not find valid KeyframeSequence for:", animName)
		return nil
	end

	local keyframes = {}
	local maxDuration = 0

	local function extractPoses(parent, outPoses)
		for _, child in ipairs(parent:GetChildren()) do
			if child:IsA("Pose") then
				local key = normalizePoseName(child.Name)
				if child.Weight ~= 0 then
					outPoses[key] = {
						CFrame = child.CFrame,
						Weight = child.Weight,
					}
				end
				extractPoses(child, outPoses)
			end
		end
	end

	local function scanForFrames(parent)
		for _, child in ipairs(parent:GetChildren()) do
			if child:IsA("Keyframe") then
				local poses = {}
				extractPoses(child, poses)
				table.insert(keyframes, { Time = child.Time, Poses = poses })
				maxDuration = math.max(maxDuration, child.Time)
			else
				scanForFrames(child)
			end
		end
	end

	scanForFrames(keyframeSeq)
	if #keyframes == 0 then
		return nil
	end

	table.sort(keyframes, function(a, b)
		return math.min(a.Time, b.Time) == a.Time and a.Time ~= b.Time
	end)

	if maxDuration == 0 then
		maxDuration = keyframes[#keyframes].Time
	end

	return { Keyframes = keyframes, Duration = maxDuration }
end

local function applyUniversalPoses(rig, poses, prevPoses, alpha, elapsed)
	local motors = getRigMotors(rig)
	local hasTorsoPose = poses["Torso"] ~= nil

	for poseName, nextData in pairs(poses) do
		local normalized = normalizePoseName(poseName)
		local motorName = rigmap[normalized]
		local entry = motorName and motors[motorName]
		if entry and entry.Motor then
			local prevData = prevPoses and prevPoses[normalized]
			local fromCF = prevData and prevData.CFrame or CFrame.identity
			local toCF = nextData.CFrame
			local cf = fromCF:Lerp(toCF, math.clamp(alpha or 1, 0, 1))

			local weight = nextData.Weight or 1
			if weight ~= 1 then
				cf = CFrame.identity:Lerp(cf, math.clamp(weight, 0, 1))
			end

			entry.Motor.C0 = entry.BaseC0 * cf
		end
	end

	if not hasTorsoPose then
		local rootEntry = motors["RootJoint"]
		if rootEntry and rootEntry.Motor then
			local t = elapsed or 0
			local sway = CFrame.Angles(0, math.sin(t * 6) * 0.08, math.cos(t * 3) * 0.04)
			rootEntry.Motor.C0 = rootEntry.BaseC0 * sway
		end
	end

	if not poses["Head"] then
		local neckEntry = motors["Neck"]
		if neckEntry and neckEntry.Motor then
			local t = elapsed or 0
			local nod = CFrame.Angles(math.sin(t * 6) * 0.04, math.cos(t * 3) * 0.06, 0)
			neckEntry.Motor.C0 = neckEntry.BaseC0 * nod
		end
	end
end
getgenv().playanim = function(rig, animData, isLooped)
    if not animData or not animData.Keyframes then return end
    if currentTrack then
        currentTrack:Disconnect()
        currentTrack = nil
        currentAnimData = nil
    end

    currentAnimData = animData
    local startTime = tick()
    local keyframes = animData.Keyframes
    local totalDuration = animData.Duration

    currentTrack = runs.RenderStepped:Connect(function()
        local elapsed = tick() - startTime
        if elapsed >= totalDuration then
            if isLooped then
                startTime = tick()
                elapsed = 0
            else
                currentTrack:Disconnect()
                currentTrack = nil
                currentAnimData = nil
                return
            end
        end

        local prevKey, nextKey
        for i = 1, #keyframes - 1 do
            if elapsed >= keyframes[i].Time and elapsed <= keyframes[i+1].Time then
                prevKey = keyframes[i]
                nextKey = keyframes[i+1]
                break
            end
        end
        if not prevKey and #keyframes > 0 then
            prevKey = keyframes[#keyframes]
            nextKey = keyframes[1]
        end
        if prevKey and nextKey then
            applyUniversalPoses(rig, nextKey.Poses)
        end
    end)
end