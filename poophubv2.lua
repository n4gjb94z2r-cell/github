local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")

-- Kill Aura設定
local auraRadius = 20
local skipFriends = false
local auraActive = false
local auraConn

-- Anti-Grab設定
local antiGrabActive = false
local renderConn, heartbeatConn, heldConn

-- Remotes
local grabEvents = ReplicatedStorage:FindFirstChild("GrabEvents")
local setOwner = grabEvents and grabEvents:FindFirstChild("SetNetworkOwner")

local ce = ReplicatedStorage:FindFirstChild("CharacterEvents")
local struggleEvent = ce and ce:FindFirstChild("Struggle")

local gce = ReplicatedStorage:FindFirstChild("GameCorrectionEvents")
local stopAllVelocity = gce and gce:FindFirstChild("StopAllVelocity")

-- Kill Aura Functions
local function getRoot()
    local char = player.Character
    return char and (char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Torso") or char.PrimaryPart)
end

local function claimPart(part)
    if setOwner and part then
        pcall(setOwner.FireServer, setOwner, part, getRoot() and getRoot().CFrame)
    end
end

local function toggleAura()
    if auraActive then
        if auraConn then auraConn:Disconnect() end
        auraActive = false
    else
        auraActive = true
        auraConn = RunService.Heartbeat:Connect(function()
            local root = getRoot()
            if not root then return end
            for _, p in Players:GetPlayers() do
                if p ~= player and p.Character then
                    local target = p.Character:FindFirstChild("HumanoidRootPart") or p.Character:FindFirstChild("Torso")
                    if target and (target.Position - root.Position).Magnitude <= auraRadius then
                        if not (skipFriends and player:IsFriendsWith(p.UserId)) then
                            claimPart(target)
                            task.delay(0.02, function()
                                pcall(function()
                                    if p.Character then p.Character:BreakJoints() end
                                end)
                            end)
                        end
                    end
                end
            end
        end)
    end
end

-- Anti-Grab Functions
local function safeFire(ev, ...)
    if ev then pcall(ev.FireServer, ev, ...) end
end

local function onCharacter(char)
    if renderConn then renderConn:Disconnect(); renderConn = nil end
    if heartbeatConn then heartbeatConn:Disconnect(); heartbeatConn = nil end
    if heldConn then heldConn:Disconnect(); heldConn = nil end

    local isHeld = player:WaitForChild("IsHeld", 5)
    if not isHeld then return end

    heldConn = isHeld.Changed:Connect(function(v)
        if v == true and antiGrabActive then
            renderConn = RunService.RenderStepped:Connect(function()
                local c = player.Character
                local hrp = c and c:FindFirstChild("HumanoidRootPart")
                if not hrp then return end
                pcall(function() hrp.AssemblyLinearVelocity = Vector3.new(0,0,0) end)
                safeFire(struggleEvent, player)
            end)
        else
            if renderConn then renderConn:Disconnect(); renderConn = nil end
        end
    end)

    heartbeatConn = RunService.Heartbeat:Connect(function()
        if not antiGrabActive then return end
        local c = player.Character
        local head = c and c:FindFirstChild("Head")
        if not head then return end

        local partOwner = head:FindFirstChild("PartOwner")
        local held = (isHeld and isHeld.Value) or (partOwner ~= nil)

        if held then
            safeFire(struggleEvent, player)
            if stopAllVelocity then safeFire(stopAllVelocity) end

            for _, v in c:GetChildren() do
                if v:IsA("BasePart") then
                    if v:GetAttribute("__ag_prev") == nil then
                        v:SetAttribute("__ag_prev", v.Anchored and true or false)
                    end
                    v.Anchored = true
                end
            end
        else
            for _, v in c:GetChildren() do
                if v:IsA("BasePart") then
                    local prev = v:GetAttribute("__ag_prev")
                    if prev ~= nil then
                        v.Anchored = (prev == true)
                        v:SetAttribute("__ag_prev", nil)
                    end
                end
            end
        end
    end)
end

if player.Character then onCharacter(player.Character) end
player.CharacterAdded:Connect(onCharacter)

-- UI
local sg = Instance.new("ScreenGui")
sg.Name = "PoopHub"
sg.ResetOnSpawn = false
sg.Parent = pg

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 260, 0, 240)
frame.Position = UDim2.new(0.5, -130, 0.5, -120)
frame.BackgroundColor3 = Color3.fromRGB(25, 25, 30)
frame.Parent = sg

Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 12)

-- Title
local title = Instance.new("Frame")
title.Size = UDim2.new(1, 0, 0, 40)
title.BackgroundColor3 = Color3.fromRGB(40, 40, 50)
title.Parent = frame
Instance.new("UICorner", title).CornerRadius = UDim.new(0, 12)

local titleText = Instance.new("TextLabel")
titleText.Size = UDim2.new(1, -50, 1, 0)
titleText.Position = UDim2.new(0, 12, 0, 0)
titleText.BackgroundTransparency = 1
titleText.Text = "💩 PoopHub"
titleText.TextColor3 = Color3.fromRGB(255, 100, 100)
titleText.Font = Enum.Font.GothamBold
titleText.TextSize = 20
titleText.TextXAlignment = Enum.TextXAlignment.Left
titleText.Parent = title

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 32, 0, 32)
closeBtn.Position = UDim2.new(1, -38, 0, 4)
closeBtn.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
closeBtn.Text = "×"
closeBtn.TextColor3 = Color3.new(1,1,1)
closeBtn.Font
