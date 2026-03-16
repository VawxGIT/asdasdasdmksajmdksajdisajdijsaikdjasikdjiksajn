-- Attempt to clear the executor console (best-effort for various exploit environments)
local function tryClearConsole()
    pcall(function()
        if rconsoleclear then rconsoleclear() end
    end)
    pcall(function()
        if rconsoleclr then rconsoleclr() end
    end)
    pcall(function()
        if rconsole and rconsole.clear then rconsole.clear() end
    end)
    -- Fallback: print several blank lines to push old output out of view
    for i = 1, 60 do
        print("")
    end
end

tryClearConsole()

local OrionLib = nil
do
    local ok, lib = pcall(function()
        return loadstring(game:HttpGet(('https://pastebin.com/raw/RXMqmMBa')))()
    end)
    if ok and lib then
        OrionLib = lib
        _G.OrionLib = OrionLib
        print("[DEBUG] OrionLib loaded successfully.")
    else
        warn("[DEBUG] Failed to load OrionLib:", lib)
        OrionLib = nil
        _G.OrionLib = nil
    end
end

local Window = nil
if OrionLib and type(OrionLib.MakeWindow) == "function" then
    Window = OrionLib:MakeWindow({Name = "Portable AntiCheat😎", HidePremium = false, SaveConfig = false})
    print("[DEBUG] Window created")
else
    warn("[DEBUG] OrionLib or MakeWindow missing; GUI may not initialize")
end

local Tab = nil
if Window and type(Window.MakeTab) == "function" then
    Tab = Window:MakeTab({Name = "Main Tab", Icon = "rbxassetid://4483362458"})
    print("[DEBUG] Main Tab created")
else
    warn("[DEBUG] Window or MakeTab missing; cannot create Main Tab")
end

_G.Players = game:GetService("Players")
_G.RunService = game:GetService("RunService")
_G.UserInputService = game:GetService("UserInputService")
_G.TweenService = game:GetService("TweenService")
_G.Workspace = game:GetService("Workspace")

_G.Player = _G.Players.LocalPlayer
-- Automatically reload script logic on respawn/rejoin/teleport
local function reloadScript()
    tryClearConsole()
    -- Optionally reload OrionLib and reinitialize GUI/features
    -- ...existing code...
end

_G.Player.CharacterAdded:Connect(function()
    reloadScript()
end)

if _G.Player.OnTeleport then
    _G.Player.OnTeleport:Connect(function()
        reloadScript()
    end)
end

local function updateCharacter(character)
    local activeCharacter = character or _G.Player.Character or _G.Player.CharacterAdded:Wait()
    _G.Character = activeCharacter
    _G.Humanoid = activeCharacter and activeCharacter:FindFirstChildOfClass("Humanoid")
    _G.HumanoidRootPart = activeCharacter and activeCharacter:FindFirstChild("HumanoidRootPart")
    return _G.Character, _G.Humanoid, _G.HumanoidRootPart
end

local function shouldPersistGui(screenGui)
    if not screenGui or not screenGui:IsA("ScreenGui") then
        return false
    end

    local lowerName = string.lower(screenGui.Name or "")
    if string.find(lowerName, "orion", 1, true) or string.find(lowerName, "commandbar", 1, true) then
        return true
    end

    for _, obj in ipairs(screenGui:GetDescendants()) do
        if obj:IsA("TextLabel") or obj:IsA("TextButton") then
            local text = string.lower(tostring(obj.Text or ""))
            if string.find(text, "portable anticheat", 1, true) then
                return true
            end
        end
    end

    return false
end

local function keepScriptGuiOnRespawn()
    local playerGui = _G.Player and _G.Player:FindFirstChildOfClass("PlayerGui")
    if not playerGui then
        return
    end

    for _, gui in ipairs(playerGui:GetChildren()) do
        if shouldPersistGui(gui) then
            gui.ResetOnSpawn = false
        end
    end
end

repeat wait() until _G.Player.Character -- Wait for character to load

updateCharacter(_G.Player.Character)
task.defer(keepScriptGuiOnRespawn)
task.delay(2, keepScriptGuiOnRespawn)

print("Global variables initialized.")


-- Shared silent move state so it survives respawns.
local SilentMoveEnabled = false
local SilentMoveSpeed = 100
local JumpPowerEnabled = false
local JumpPowerValue = 50
local InfiniteJumpEnabled = false
local InfiniteJumpConnection = nil
local NoProximityLimitEnabled = false
local NoProximityPromptConnection = nil
local NoProximityDistance = 1000000
local ProximityPromptStates = {}
local DefaultJumpPower = 50
local applyJumpPower


-- Store settings to auto-enable features after respawn
_G.Settings = _G.Settings or {
    noclipEnabled = false,
    flying = false,
    stateChangeEnabled = false,
    selectedState = "None",
    silentMoveEnabled = false,
    silentMoveSpeed = 100,
    jumpPowerEnabled = false,
    jumpPowerValue = 50,
    infiniteJumpEnabled = false,
    noProximityLimitEnabled = false,
    staminaLockEnabled = false
}

_G.Settings.silentMoveEnabled = _G.Settings.silentMoveEnabled == true
_G.Settings.silentMoveSpeed = tonumber(_G.Settings.silentMoveSpeed) or SilentMoveSpeed
_G.Settings.jumpPowerEnabled = _G.Settings.jumpPowerEnabled == true
_G.Settings.jumpPowerValue = tonumber(_G.Settings.jumpPowerValue) or JumpPowerValue
_G.Settings.infiniteJumpEnabled = _G.Settings.infiniteJumpEnabled == true
_G.Settings.noProximityLimitEnabled = _G.Settings.noProximityLimitEnabled == true
_G.Settings.staminaLockEnabled = _G.Settings.staminaLockEnabled == true

SilentMoveEnabled = _G.Settings.silentMoveEnabled == true
SilentMoveSpeed = _G.Settings.silentMoveSpeed
JumpPowerEnabled = _G.Settings.jumpPowerEnabled
JumpPowerValue = _G.Settings.jumpPowerValue
InfiniteJumpEnabled = _G.Settings.infiniteJumpEnabled
NoProximityLimitEnabled = _G.Settings.noProximityLimitEnabled

if _G.Humanoid and tonumber(_G.Humanoid.JumpPower) then
    DefaultJumpPower = _G.Humanoid.JumpPower
end

-- Automatically apply saved settings after respawn
local function applySettings()
    task.wait(1) -- Ensure character is fully loaded before applying settings

    if _G.Settings.noclipEnabled and type(enableNoclip) == "function" then
        pcall(enableNoclip)
    end
    if _G.Settings.flying and type(enableFly) == "function" then
        pcall(enableFly)
    end
    if _G.Settings.stateChangeEnabled and _G.Humanoid and type(_G.Humanoid.ChangeState) == "function" then
        pcall(function()
            _G.Humanoid:ChangeState(Enum.HumanoidStateType[_G.Settings.selectedState])
        end)
    end
    SilentMoveEnabled = _G.Settings.silentMoveEnabled == true
    SilentMoveSpeed = tonumber(_G.Settings.silentMoveSpeed) or SilentMoveSpeed

    JumpPowerEnabled = _G.Settings.jumpPowerEnabled == true
    JumpPowerValue = tonumber(_G.Settings.jumpPowerValue) or JumpPowerValue
    InfiniteJumpEnabled = _G.Settings.infiniteJumpEnabled == true
    NoProximityLimitEnabled = _G.Settings.noProximityLimitEnabled == true
    if type(applyJumpPower) == "function" then
        pcall(applyJumpPower)
    end

    if type(_G.setNoProximityLimit) == "function" then
        pcall(_G.setNoProximityLimit, NoProximityLimitEnabled, true)
    end

    if type(_G.toggleInfiniteStamina) == "function" then
        task.spawn(function()
            pcall(_G.toggleInfiniteStamina, _G.Settings.staminaLockEnabled, true)
        end)
    end

    print("[INFO] Settings reapplied after respawn.")
end

_G.Player.CharacterAdded:Connect(function(character)
    pcall(function()
        updateCharacter(character)
        keepScriptGuiOnRespawn()
    end)
    pcall(applySettings) -- Restore previous settings (guarded)
end)


--Silent Move--
local runService = _G.RunService
local LocalPlayer = _G.Players.LocalPlayer

local function GetCharacter()
    return LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
end

local function GetHumanoidRootPart()
    local Character = GetCharacter()
    return Character and Character:FindFirstChild("HumanoidRootPart")
end

local function GetHumanoid()
    local Character = GetCharacter()
    return Character and Character:FindFirstChild("Humanoid")
end

local function isStaminaValueName(name)
    local lowerName = string.lower(tostring(name or ""))
    return string.find(lowerName, "stamina", 1, true)
        or string.find(lowerName, "energy", 1, true)
        or string.find(lowerName, "sprint", 1, true)
end

local function getMaxNumericSibling(valueObj)
    local parent = valueObj and valueObj.Parent
    if not parent then
        return nil
    end

    local candidates = {
        "Max" .. valueObj.Name,
        "Maximum" .. valueObj.Name,
        valueObj.Name .. "Max",
        valueObj.Name .. "Maximum",
        "MaxValue",
        "Maximum"
    }

    for _, candidateName in ipairs(candidates) do
        local candidate = parent:FindFirstChild(candidateName)
        if candidate and (candidate:IsA("NumberValue") or candidate:IsA("IntValue")) then
            return candidate.Value
        end
    end

    return nil
end

applyJumpPower = function()
    local humanoid = GetHumanoid()
    if not humanoid then
        return
    end

    humanoid.UseJumpPower = true

    if not JumpPowerEnabled then
        DefaultJumpPower = tonumber(humanoid.JumpPower) or DefaultJumpPower
        return
    end

    humanoid.JumpPower = JumpPowerValue
end

function _G.SetJumpPower(value)
    local numericValue = tonumber(value)
    if not numericValue then
        return false
    end

    JumpPowerEnabled = true
    _G.Settings.jumpPowerEnabled = true

    JumpPowerValue = math.clamp(numericValue, 20, 250)
    _G.Settings.jumpPowerValue = JumpPowerValue

    pcall(applyJumpPower)
    return true
end

local function maintainRobloxBaseStamina()
    local player = LocalPlayer
    local character = player and player.Character

    local function refillAttributes(holder)
        if not holder then
            return
        end

        local stamina = holder:GetAttribute("Stamina")
        if type(stamina) == "number" then
            local maxStamina = holder:GetAttribute("MaxStamina")
                or holder:GetAttribute("MaximumStamina")
                or holder:GetAttribute("StaminaMax")
            if type(maxStamina) ~= "number" then
                maxStamina = math.max(stamina, 100)
            end
            holder:SetAttribute("Stamina", maxStamina)
        end

        local energy = holder:GetAttribute("Energy")
        if type(energy) == "number" then
            local maxEnergy = holder:GetAttribute("MaxEnergy")
                or holder:GetAttribute("MaximumEnergy")
                or holder:GetAttribute("EnergyMax")
            if type(maxEnergy) ~= "number" then
                maxEnergy = math.max(energy, 100)
            end
            holder:SetAttribute("Energy", maxEnergy)
        end
    end

    refillAttributes(player)
    refillAttributes(character)

    local scanRoots = {player, character}
    for _, root in ipairs(scanRoots) do
        if root then
            for _, obj in ipairs(root:GetDescendants()) do
                if (obj:IsA("NumberValue") or obj:IsA("IntValue")) and isStaminaValueName(obj.Name) then
                    local maxValue = getMaxNumericSibling(obj)
                    if type(maxValue) ~= "number" then
                        maxValue = math.max(obj.Value, 100)
                    end
                    obj.Value = maxValue
                end
            end
        end
    end
end

-- Silent Move Variables
SilentMoveEnabled = _G.Settings.silentMoveEnabled == true
SilentMoveSpeed = tonumber(_G.Settings.silentMoveSpeed) or SilentMoveSpeed
JumpPowerEnabled = _G.Settings.jumpPowerEnabled == true
JumpPowerValue = tonumber(_G.Settings.jumpPowerValue) or JumpPowerValue
InfiniteJumpEnabled = _G.Settings.infiniteJumpEnabled == true
NoProximityLimitEnabled = _G.Settings.noProximityLimitEnabled == true

local function storePromptState(prompt)
    if not prompt or ProximityPromptStates[prompt] then
        return
    end

    ProximityPromptStates[prompt] = {
        MaxActivationDistance = prompt.MaxActivationDistance,
        RequiresLineOfSight = prompt.RequiresLineOfSight,
    }
end

local function applyNoProximityPrompt(prompt)
    if not prompt or not prompt:IsA("ProximityPrompt") then
        return
    end

    storePromptState(prompt)
    prompt.MaxActivationDistance = NoProximityDistance
    prompt.RequiresLineOfSight = false
end

local function restoreNoProximityPrompt(prompt)
    local state = ProximityPromptStates[prompt]
    if prompt and prompt.Parent and state then
        prompt.MaxActivationDistance = state.MaxActivationDistance
        prompt.RequiresLineOfSight = state.RequiresLineOfSight
    end
    ProximityPromptStates[prompt] = nil
end

function _G.setNoProximityLimit(state, suppressNotification)
    local enabled = state == true
    NoProximityLimitEnabled = enabled
    _G.Settings.noProximityLimitEnabled = enabled

    if enabled then
        if not NoProximityPromptConnection then
            NoProximityPromptConnection = _G.Workspace.DescendantAdded:Connect(function(descendant)
                if descendant:IsA("ProximityPrompt") then
                    applyNoProximityPrompt(descendant)
                end
            end)
        end

        for _, obj in ipairs(_G.Workspace:GetDescendants()) do
            if obj:IsA("ProximityPrompt") then
                applyNoProximityPrompt(obj)
            end
        end

        if not suppressNotification then
            OrionLib:MakeNotification({
                Name = "No Proximity Limit",
                Content = "Proximity prompt range limit removed.",
                Image = "rbxassetid://4483345998",
                Time = 5
            })
        end
    else
        if NoProximityPromptConnection then
            NoProximityPromptConnection:Disconnect()
            NoProximityPromptConnection = nil
        end

        for prompt, _ in pairs(ProximityPromptStates) do
            restoreNoProximityPrompt(prompt)
        end

        if not suppressNotification then
            OrionLib:MakeNotification({
                Name = "No Proximity Limit",
                Content = "Proximity prompt range restored.",
                Image = "rbxassetid://4483345998",
                Time = 5
            })
        end
    end
end

local function setupInfiniteJumpConnection()
    if InfiniteJumpConnection then
        return
    end

    InfiniteJumpConnection = _G.UserInputService.JumpRequest:Connect(function()
        if not InfiniteJumpEnabled then
            return
        end

        local humanoid = GetHumanoid()
        if humanoid and humanoid.Parent then
            humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
        end
    end)
end

setupInfiniteJumpConnection()

-- Silent Move Toggle
Tab:AddToggle({
    Name = "Enable Silent Move",
    Default = SilentMoveEnabled,
    Save = true,
    Flag = "SilentMoveToggle",
    Callback = function(Value)
        SilentMoveEnabled = Value
        _G.Settings.silentMoveEnabled = Value

        if not Value then
            SilentMoveSpeed = 25
            _G.Settings.silentMoveSpeed = 25

            local humanoid = GetHumanoid()
            if humanoid then
                humanoid.WalkSpeed = 25
            end
        end
    end
})

Tab:AddSlider({
    Name = "Silent Move Speed",
    Min = 10,
    Max = 300,
    Default = SilentMoveSpeed,
    Increment = 1,
    ValueName = "speed",
    Callback = function(Value)
        SilentMoveSpeed = tonumber(Value) or SilentMoveSpeed
        _G.Settings.silentMoveSpeed = SilentMoveSpeed
    end
})

Tab:AddToggle({
    Name = "Enable Jump Power",
    Default = JumpPowerEnabled,
    Save = true,
    Flag = "JumpPowerToggle",
    Callback = function(Value)
        JumpPowerEnabled = Value
        _G.Settings.jumpPowerEnabled = Value

        if not Value then
            local humanoid = GetHumanoid()
            if humanoid then
                humanoid.UseJumpPower = true
                humanoid.JumpPower = DefaultJumpPower
            end
        end

        pcall(applyJumpPower)
    end
})

Tab:AddSlider({
    Name = "Jump Power",
    Min = 20,
    Max = 250,
    Default = JumpPowerValue,
    Increment = 1,
    ValueName = "power",
    Callback = function(Value)
        JumpPowerValue = tonumber(Value) or JumpPowerValue
        _G.Settings.jumpPowerValue = JumpPowerValue

        if JumpPowerEnabled then
            pcall(applyJumpPower)
        end
    end
})

Tab:AddToggle({
    Name = "Infinite Jump",
    Default = InfiniteJumpEnabled,
    Save = true,
    Flag = "InfiniteJumpToggle",
    Callback = function(Value)
        InfiniteJumpEnabled = Value
        _G.Settings.infiniteJumpEnabled = Value
    end
})

Tab:AddToggle({
    Name = "No Proximity Limit",
    Default = NoProximityLimitEnabled,
    Save = true,
    Flag = "NoProximityLimitToggle",
    Callback = function(Value)
        _G.setNoProximityLimit(Value)
    end
})

if NoProximityLimitEnabled then
    task.defer(function()
        pcall(_G.setNoProximityLimit, true, true)
    end)
end

Tab:AddButton({
    Name = "Load Islam1.lua",
    Callback = function()
        local link = "https://raw.githubusercontent.com/VawxGIT/asdasdasdmksajmdksajdisajdijsaikdjasikdjiksajn/main/Islam./islam.lua"
        local success, err = pcall(function()
            loadstring(game:HttpGet(link))()
        end)
        if success then
            OrionLib:MakeNotification({Name = "Success", Content = "Loaded Islam1.lua", Time = 3})
        else
            OrionLib:MakeNotification({Name = "Error", Content = "Failed to load: " .. tostring(err), Time = 5})
        end
    end
})

Tab:AddButton({
    Name = "Load Islam2.lua",
    Callback = function()
        local link = "https://raw.githubusercontent.com/VawxGIT/asdasdasdmksajmdksajdisajdijsaikdjasikdjiksajn/main/Islam./islam2.lua"
        local success, err = pcall(function()
            loadstring(game:HttpGet(link))()
        end)
        if success then
            OrionLib:MakeNotification({Name = "Success", Content = "Loaded Islam2.lua", Time = 3})
        else
            OrionLib:MakeNotification({Name = "Error", Content = "Failed to load: " .. tostring(err), Time = 5})
        end
    end
})

_G.RunService.RenderStepped:Connect(function()
    local HumanoidRootPart = GetHumanoidRootPart()
    local Humanoid = GetHumanoid()
    
    if SilentMoveEnabled and HumanoidRootPart and Humanoid then
        local MoveDirection = Humanoid.MoveDirection
        if MoveDirection.Magnitude > 0 then
            -- Adjust velocity for silent move
            HumanoidRootPart.Velocity = MoveDirection * SilentMoveSpeed
        end
    end
end)

_G.RunService.Heartbeat:Connect(function()
    if JumpPowerEnabled then
        pcall(applyJumpPower)
    end
end)

_G.infiniteStaminaEnabled = _G.Settings.staminaLockEnabled == true
_G.infiniteStaminaLoop = nil

-- Define the infinite stamina function
function _G.toggleInfiniteStamina(state, suppressNotification)
    local enabled = state == true
    _G.infiniteStaminaEnabled = enabled
    _G.Settings.staminaLockEnabled = enabled

    if enabled then
        if not suppressNotification then
            OrionLib:MakeNotification({
                Name = "Infinite Stamina",
                Content = "Roblox-base stamina lock started.",
                Image = "rbxassetid://4483345998",
                Time = 5
            })
        end

        if _G.infiniteStaminaLoop then
            return
        end

        _G.infiniteStaminaLoop = task.spawn(function()
            while _G.infiniteStaminaEnabled do
                pcall(maintainRobloxBaseStamina)
                task.wait(0.1)
            end
            _G.infiniteStaminaLoop = nil
        end)
    else
        if not suppressNotification then
            OrionLib:MakeNotification({
                Name = "Infinite Stamina",
                Content = "Roblox-base stamina lock stopped.",
                Image = "rbxassetid://4483345998",
                Time = 5
            })
        end
    end
end

if _G.Settings.staminaLockEnabled then
    task.defer(function()
        pcall(_G.toggleInfiniteStamina, true, true)
    end)
end

-- Toggle UI
Tab:AddToggle({
    Name = "Infinite Stamina (Roblox Base)",
    Default = _G.Settings.staminaLockEnabled,
    Save = true,
    Flag = "infiniteStaminaToggle",
    Callback = function(value)
        _G.toggleInfiniteStamina(value)
    end
})

Tab:AddToggle({
    Name = "Pulse Anchor Fly",
    Default = false,
    Flag = "pulseAnchorFly",
    Save = true,
    Callback = function(Value)
        _G.pulseAnchorFly = Value

        local player = game.Players.LocalPlayer
        local character = player.Character or player.CharacterAdded:Wait()
        local rootPart = character:WaitForChild("HumanoidRootPart")
        local humanoid = character:FindFirstChild("Humanoid")
        local UIS = game:GetService("UserInputService")

        if Value then
            spawn(function()

                local moveSpeed = 5

                while _G.pulseAnchorFly do
                    local camera = workspace.CurrentCamera
                    local anchorInterval = math.random(0.1, 0.5) -- quick random intervals for rapid toggling like enabling/disabling anchor player

                    if camera and rootPart then

                        local forward = camera.CFrame.LookVector
                        local right = camera.CFrame.RightVector
                        local up = Vector3.new(0,1,0)

                        local moveDirection = Vector3.new(0,0,0)

                        if UIS:IsKeyDown(Enum.KeyCode.W) then
                            moveDirection += forward
                        end

                        if UIS:IsKeyDown(Enum.KeyCode.S) then
                            moveDirection -= forward
                        end

                        if UIS:IsKeyDown(Enum.KeyCode.A) then
                            moveDirection -= right
                        end

                        if UIS:IsKeyDown(Enum.KeyCode.D) then
                            moveDirection += right
                        end

                        if UIS:IsKeyDown(Enum.KeyCode.Space) then
                            moveDirection += up
                        end

                        if UIS:IsKeyDown(Enum.KeyCode.LeftShift) then
                            moveDirection -= up
                        end

                        if moveDirection.Magnitude > 0 then
                            moveDirection = moveDirection.Unit

                            -- detect straight lines and add variations to stop it
                            local frequency = 2
                            local amplitude = 5
                            local perp1 = moveDirection:Cross(up).Unit
                            if perp1.Magnitude == 0 then
                                perp1 = moveDirection:Cross(right).Unit
                            end
                            local perp2 = moveDirection:Cross(perp1).Unit
                            local time = tick()
                            local variation = perp1 * math.sin(time * frequency) * amplitude + perp2 * math.cos(time * frequency) * amplitude

                            -- anchor pulse like toggling anchor player on
                            rootPart.Anchored = true

                            local newCFrame = rootPart.CFrame + (moveDirection * moveSpeed) + variation
                            rootPart.CFrame = newCFrame

                            if humanoid then
                                humanoid:ChangeState(Enum.HumanoidStateType.Flying)
                            end

                            task.wait(anchorInterval)

                            -- unanchor like toggling anchor player off
                            rootPart.Anchored = false
                        else
                            -- when not moving, still pulse for quick toggles
                            rootPart.Anchored = true
                            task.wait(anchorInterval)
                            rootPart.Anchored = false
                        end
                    end

                    task.wait(0.01)
                end

                rootPart.Anchored = false
            end)

            OrionLib:MakeNotification({
                Name = "Pulse Anchor Fly",
                Content = "Rapid toggling enabled: quick anchor on/off cycles like enabling/disabling Anchor Player.",
                Image = "rbxassetid://4483345998",
                Time = 5
            })

        else
            if rootPart then
                rootPart.Anchored = false
            end

            if humanoid then
                humanoid:ChangeState(Enum.HumanoidStateType.Running)
            end

            OrionLib:MakeNotification({
                Name = "Pulse Anchor Fly",
                Content = "Pulse anchor disabled.",
                Image = "rbxassetid://4483345998",
                Time = 3
            })
        end
    end
})

Tab:AddToggle({
    Name = "Anchor Player",
    Default = false,
    Flag = "playerAnchorEnabled",
    Save = true,
    Callback = function(Value)
        _G.playerAnchorEnabled = Value
        local character = game.Players.LocalPlayer.Character
        if character and character:FindFirstChild("HumanoidRootPart") then
            local rootPart = character.HumanoidRootPart
            local humanoid = character:FindFirstChild("Humanoid")
            
            if Value then
                rootPart.Anchored = true
                -- Start camera-based movement thread
                spawn(function()
                    while _G.playerAnchorEnabled do
                        local camera = workspace.CurrentCamera
                        if camera then
                            local forward = camera.CFrame.LookVector
                            local right = camera.CFrame.RightVector
                            local up = Vector3.new(0, 1, 0)
                            
                            -- Get input state
                            local moveSpeed = 5 -- Adjust this value to control movement speed
                            local moveDirection = Vector3.new(0, 0, 0)
                            
                            if game:GetService("UserInputService"):IsKeyDown(Enum.KeyCode.W) then
                                moveDirection = moveDirection + forward
                            end
                            if game:GetService("UserInputService"):IsKeyDown(Enum.KeyCode.S) then
                                moveDirection = moveDirection - forward
                            end
                            if game:GetService("UserInputService"):IsKeyDown(Enum.KeyCode.A) then
                                moveDirection = moveDirection - right
                            end
                            if game:GetService("UserInputService"):IsKeyDown(Enum.KeyCode.D) then
                                moveDirection = moveDirection + right
                            end
                            if game:GetService("UserInputService"):IsKeyDown(Enum.KeyCode.Space) then
                                moveDirection = moveDirection + up
                            end
                            if game:GetService("UserInputService"):IsKeyDown(Enum.KeyCode.LeftShift) then
                                moveDirection = moveDirection - up
                            end
                            
                            -- Apply movement if any direction is pressed
                            if moveDirection.Magnitude > 0 then
                                moveDirection = moveDirection.Unit
                                -- Use CFrame to maintain character orientation
                                local newCFrame = rootPart.CFrame + moveDirection * moveSpeed
                                rootPart.CFrame = newCFrame
                                
                                -- Update character state to appear as flying to others
                                if humanoid then
                                    humanoid:ChangeState(Enum.HumanoidStateType.Flying)
                                end
                            end
                        end
                        wait(0.01) -- Small delay to prevent overwhelming the game loop
                    end
                end)
                
                OrionLib:MakeNotification({
                    Name = "Player Anchor",
                    Content = "You are now anchored and can fly. Use WASD to move relative to camera, Space/Shift for up/down.",
                    Image = "rbxassetid://4483345998",
                    Time = 5
                })
            else
                rootPart.Anchored = false
                -- Reset character state when unanchoring
                if humanoid then
                    humanoid:ChangeState(Enum.HumanoidStateType.Running)
                end
                OrionLib:MakeNotification({
                    Name = "Player Anchor",
                    Content = "You can move normally again.",
                    Image = "rbxassetid://4483345998",
                    Time = 3
                })
            end
        end
    end
})

-- Attach and control the nearest unanchored humanoid target
local humanoidControlEnabled = false
local humanoidControlConnection = nil
local humanoidControlCharacterConnection = nil
local humanoidControlTargetModel = nil
local humanoidControlTargetHumanoid = nil
local humanoidControlTargetRoot = nil
local humanoidControlWeld = nil
local humanoidControlSearchStamp = 0
local humanoidControlMoveSpeed = 85
local humanoidControlFlySpeed = 85
local humanoidControlLocalAutoRotate = nil
local humanoidControlLocalCanCollide = nil
local humanoidControlLocalMassless = nil
local humanoidControlLocalNoclipStates = {}
local humanoidControlTargetNoclipStates = {}
local humanoidControlNoClipStamp = 0

local function getLocalCharacterParts()
    local character = _G.Player and _G.Player.Character
    if not character then
        return nil, nil, nil
    end

    local humanoid = character:FindFirstChildOfClass("Humanoid")
    local root = character:FindFirstChild("HumanoidRootPart")
    return character, humanoid, root
end

local function setModelNoClip(model, stateTable, enabled)
    if enabled then
        if not model then
            return
        end

        for _, obj in ipairs(model:GetDescendants()) do
            if obj:IsA("BasePart") then
                if stateTable[obj] == nil then
                    stateTable[obj] = obj.CanCollide
                end
                obj.CanCollide = false
            end
        end
    else
        for part, oldCanCollide in pairs(stateTable) do
            if part and part.Parent then
                part.CanCollide = oldCanCollide
            end
            stateTable[part] = nil
        end
    end
end

local function clearHumanoidControlTarget()
    setModelNoClip(nil, humanoidControlTargetNoclipStates, false)

    if humanoidControlWeld then
        humanoidControlWeld:Destroy()
        humanoidControlWeld = nil
    end

    humanoidControlTargetModel = nil
    humanoidControlTargetHumanoid = nil
    humanoidControlTargetRoot = nil
end

local function restoreLocalHumanoidControlState()
    local _, humanoid, root = getLocalCharacterParts()
    setModelNoClip(nil, humanoidControlLocalNoclipStates, false)

    if humanoid then
        humanoid.PlatformStand = false
        if humanoidControlLocalAutoRotate ~= nil then
            humanoid.AutoRotate = humanoidControlLocalAutoRotate
        end
    end

    if root then
        if humanoidControlLocalCanCollide ~= nil then
            root.CanCollide = humanoidControlLocalCanCollide
        end
        if humanoidControlLocalMassless ~= nil then
            root.Massless = humanoidControlLocalMassless
        end
    end

    local camera = workspace.CurrentCamera
    if camera and humanoid then
        camera.CameraSubject = humanoid
    end
end

local function isValidHumanoidControlTarget(model, humanoid, root)
    if not model or not humanoid or not root then
        return false
    end
    if not model:IsDescendantOf(workspace) then
        return false
    end
    if humanoid.Health <= 0 then
        return false
    end
    if root.Anchored then
        return false
    end
    if _G.Players and _G.Players:GetPlayerFromCharacter(model) then
        return false
    end
    if _G.Player and _G.Player.Character and model == _G.Player.Character then
        return false
    end
    return true
end

local function findUnanchoredHumanoidTarget()
    local localCharacter, _, localRoot = getLocalCharacterParts()
    local nearestModel = nil
    local nearestHumanoid = nil
    local nearestRoot = nil
    local nearestDistance = math.huge

    for _, obj in ipairs(workspace:GetDescendants()) do
        if obj:IsA("Humanoid") then
            local model = obj.Parent
            if model and model:IsA("Model") and model ~= localCharacter then
                local root = model:FindFirstChild("HumanoidRootPart") or model:FindFirstChild("UpperTorso") or model:FindFirstChild("Torso")
                if root and root:IsA("BasePart") and isValidHumanoidControlTarget(model, obj, root) then
                    local distance = localRoot and (localRoot.Position - root.Position).Magnitude or 0
                    if distance < nearestDistance then
                        nearestDistance = distance
                        nearestModel = model
                        nearestHumanoid = obj
                        nearestRoot = root
                    end
                end
            end
        end
    end

    return nearestModel, nearestHumanoid, nearestRoot
end

local function attachToHumanoidTarget(targetModel, targetHumanoid, targetRoot)
    local _, localHumanoid, localRoot = getLocalCharacterParts()
    if not localHumanoid or not localRoot then
        return false, "Local humanoid or root part not found"
    end
    if not isValidHumanoidControlTarget(targetModel, targetHumanoid, targetRoot) then
        return false, "Target humanoid is invalid"
    end

    clearHumanoidControlTarget()

    humanoidControlLocalAutoRotate = localHumanoid.AutoRotate
    humanoidControlLocalCanCollide = localRoot.CanCollide
    humanoidControlLocalMassless = localRoot.Massless

    localRoot.CanCollide = false
    localRoot.Massless = true
    localRoot.CFrame = targetRoot.CFrame * CFrame.new(0, 0, -2)

    localHumanoid.AutoRotate = false
    localHumanoid.PlatformStand = true

    local weld = Instance.new("WeldConstraint")
    weld.Name = "HumanoidControlWeld"
    weld.Part0 = localRoot
    weld.Part1 = targetRoot
    weld.Parent = localRoot

    humanoidControlWeld = weld
    humanoidControlTargetModel = targetModel
    humanoidControlTargetHumanoid = targetHumanoid
    humanoidControlTargetRoot = targetRoot

    local localCharacter = _G.Player and _G.Player.Character
    setModelNoClip(localCharacter, humanoidControlLocalNoclipStates, true)
    setModelNoClip(targetModel, humanoidControlTargetNoclipStates, true)

    local camera = workspace.CurrentCamera
    if camera then
        camera.CameraSubject = targetHumanoid
    end

    return true
end

local function ensureHumanoidControlTarget()
    if isValidHumanoidControlTarget(humanoidControlTargetModel, humanoidControlTargetHumanoid, humanoidControlTargetRoot) then
        return true
    end

    local now = tick()
    if now - humanoidControlSearchStamp < 0.35 then
        return false
    end
    humanoidControlSearchStamp = now

    local model, humanoid, root = findUnanchoredHumanoidTarget()
    if not model then
        return false
    end

    local ok = attachToHumanoidTarget(model, humanoid, root)
    return ok
end

local function stopHumanoidControl()
    if humanoidControlConnection then
        humanoidControlConnection:Disconnect()
        humanoidControlConnection = nil
    end
    if humanoidControlCharacterConnection then
        humanoidControlCharacterConnection:Disconnect()
        humanoidControlCharacterConnection = nil
    end

    clearHumanoidControlTarget()
    restoreLocalHumanoidControlState()
end

local function startHumanoidControl()
    if humanoidControlConnection then
        humanoidControlConnection:Disconnect()
        humanoidControlConnection = nil
    end

    humanoidControlConnection = _G.RunService.Heartbeat:Connect(function()
        if not humanoidControlEnabled then
            return
        end
        if not ensureHumanoidControlTarget() then
            return
        end

        local camera = workspace.CurrentCamera
        if not camera or not humanoidControlTargetRoot then
            return
        end

        local now = tick()
        if now - humanoidControlNoClipStamp > 0.15 then
            local localCharacter = _G.Player and _G.Player.Character
            setModelNoClip(localCharacter, humanoidControlLocalNoclipStates, true)
            setModelNoClip(humanoidControlTargetModel, humanoidControlTargetNoclipStates, true)
            humanoidControlNoClipStamp = now
        end

        local lookVector = camera.CFrame.LookVector
        local rightVector = camera.CFrame.RightVector

        local directionalMove = Vector3.new(0, 0, 0)
        if _G.UserInputService:IsKeyDown(Enum.KeyCode.W) then
            directionalMove = directionalMove + lookVector
        end
        if _G.UserInputService:IsKeyDown(Enum.KeyCode.S) then
            directionalMove = directionalMove - lookVector
        end
        if _G.UserInputService:IsKeyDown(Enum.KeyCode.A) then
            directionalMove = directionalMove - rightVector
        end
        if _G.UserInputService:IsKeyDown(Enum.KeyCode.D) then
            directionalMove = directionalMove + rightVector
        end

        if directionalMove.Magnitude > 1 then
            directionalMove = directionalMove.Unit
        end

        local verticalMove = 0
        if _G.UserInputService:IsKeyDown(Enum.KeyCode.Space) then
            verticalMove = verticalMove + 1
        end
        if _G.UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) or _G.UserInputService:IsKeyDown(Enum.KeyCode.RightShift) then
            verticalMove = verticalMove - 1
        end

        local velocity = (directionalMove * humanoidControlMoveSpeed) + Vector3.new(0, verticalMove * humanoidControlFlySpeed, 0)
        humanoidControlTargetRoot.AssemblyLinearVelocity = velocity

        if lookVector.Magnitude > 0.05 then
            local p = humanoidControlTargetRoot.Position
            humanoidControlTargetRoot.CFrame = CFrame.new(p, p + lookVector)
        end

        if humanoidControlTargetHumanoid then
            humanoidControlTargetHumanoid:ChangeState(Enum.HumanoidStateType.Physics)
        end
    end)
end

Tab:AddToggle({
    Name = "Attach + Control Unanchored Humanoid",
    Default = false,
    Flag = "attachControlHumanoid",
    Save = true,
    Callback = function(Value)
        humanoidControlEnabled = Value

        if Value then
            startHumanoidControl()
            humanoidControlNoClipStamp = 0

            if humanoidControlCharacterConnection then
                humanoidControlCharacterConnection:Disconnect()
            end
            humanoidControlCharacterConnection = _G.Player.CharacterAdded:Connect(function()
                task.wait(1)
                if humanoidControlEnabled then
                    clearHumanoidControlTarget()
                    ensureHumanoidControlTarget()
                end
            end)

            if ensureHumanoidControlTarget() then
                OrionLib:MakeNotification({
                    Name = "Humanoid Control",
                    Content = "Attached to non-player humanoid. Free-fly with WASD + Space/Shift.",
                    Image = "rbxassetid://4483345998",
                    Time = 5
                })
            else
                OrionLib:MakeNotification({
                    Name = "Humanoid Control",
                    Content = "Enabled. Waiting for an unanchored non-player humanoid target.",
                    Image = "rbxassetid://4483345998",
                    Time = 5
                })
            end
        else
            stopHumanoidControl()
            OrionLib:MakeNotification({
                Name = "Humanoid Control",
                Content = "Detached from target humanoid.",
                Image = "rbxassetaddid://4483345998",
                Time = 4
            })
        end
    end
})

local isRagdolling = false
local ragdollConnection = nil

Tab:AddToggle({
    Name = "Ragdoll Fall Back",
    Default = false,
    Callback = function(Value)
        isRagdolling = Value
        
        if Value then
            -- Start the ragdoll loop
            ragdollConnection = game:GetService("RunService").Heartbeat:Connect(function()
                local character = game.Players.LocalPlayer.Character
                if character and character:FindFirstChild("HumanoidRootPart") and character:FindFirstChild("Humanoid") then
                    local humanoid = character.Humanoid
                    local rootPart = character.HumanoidRootPart
                    
                    -- Change humanoid state to ragdoll
                    humanoid:ChangeState(Enum.HumanoidStateType.Physics)
                    
                    -- Apply backward force and slight upward tilt
                    rootPart.CFrame = rootPart.CFrame * CFrame.new(0, 1, 0) * CFrame.Angles(0.2, 0, 0)
                    rootPart.Velocity = rootPart.CFrame.LookVector * -30 + Vector3.new(0, 15, 0)
                end
            end)
            
            OrionLib:MakeNotification({
                Name = "Ragdoll",
                Content = "Ragdoll mode enabled",
                Image = "rbxassetid://4483345998",
                Time = 3
            })
        else
            -- Stop the ragdoll loop
            if ragdollConnection then
                ragdollConnection:Disconnect()
                ragdollConnection = nil
            end
            
            -- Reset character state
            local character = game.Players.LocalPlayer.Character
            if character and character:FindFirstChild("Humanoid") then
                character.Humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
            end
            
            OrionLib:MakeNotification({
                Name = "Ragdoll",
                Content = "Ragdoll mode disabled",
                Image = "rbxassetid://4483345998",
                Time = 3
            })
        end
    end
})

-- State Loop Feature
local StateLoop = false
local StateLoopConnection = nil

Tab:AddDropdown({
    Name = "State Loop",
    Default = "None",
    Options = {
        "None",
        "GettingUp",
        "FallingDown",
        "Ragdoll",
        "Running",
        "Swimming",
        "Climbing",
        "Strafing",
        "Jumping",
        "Freefall",
        "Flying",
        "Landed",
        "Seated",
        "Physics",
        "Dead"
    },
    Callback = function(Value)
        -- Stop previous loop if it exists
        if StateLoopConnection then
            StateLoopConnection:Disconnect()
            StateLoopConnection = nil
        end
        
        local character = game.Players.LocalPlayer.Character
        local humanoid = character and character:FindFirstChild("Humanoid")

        if Value == "None" then
            StateLoop = false
            -- Optional: Reset character state to neutral
            if humanoid then
                humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
            end
            return
        end

        if humanoid then
            StateLoop = true
            StateLoopConnection = game:GetService("RunService").Heartbeat:Connect(function()
                if StateLoop and humanoid then
                    humanoid:ChangeState(Enum.HumanoidStateType[Value])
                end
            end)
        end
    end
})
 

local Tab = Window:MakeTab({
    Name = "Misc",
    Icon = "rbxassetid://4483345998"
})
print("[DEBUG] Misc Tab created")

-- Drag Unanchored Parts UI
do
    local dragTargetName = ""

    Tab:AddTextbox({
        Name = "Target Player Name (for dragging parts)",
        Default = "",
        Placeholder = "Exact or partial player name",
        Flag = "DragTargetPlayer",
        Save = false,
        Callback = function(value)
            dragTargetName = tostring(value or "")
        end
    })

    Tab:AddButton({
        Name = "Drag All Unanchored Parts To Player",
        Callback = function()
            local name = (dragTargetName or "")
            if name == "" then
                if OrionLib and OrionLib.MakeNotification then
                    OrionLib:MakeNotification({Name = "Error", Content = "Enter a player name first.", Time = 4})
                else
                    print("[ERROR] Enter a player name first.")
                end
                return
            end

            -- Find player by case-insensitive partial match
            local targetPlayer = nil
            for _, pl in ipairs(game.Players:GetPlayers()) do
                if string.find(string.lower(pl.Name), string.lower(name), 1, true) then
                    targetPlayer = pl
                    break
                end
            end

            if not targetPlayer then
                if OrionLib and OrionLib.MakeNotification then
                    OrionLib:MakeNotification({Name = "Error", Content = "Player not found: " .. name, Time = 4})
                else
                    print("[ERROR] Player not found: " .. name)
                end
                return
            end

            local char = targetPlayer.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            if not hrp then
                if OrionLib and OrionLib.MakeNotification then
                    OrionLib:MakeNotification({Name = "Error", Content = "Target player has no character or HumanoidRootPart.", Time = 4})
                else
                    print("[ERROR] Target player has no character or HumanoidRootPart.")
                end
                return
            end

            -- Iterate workspace and move unanchored BaseParts (skip target player's character parts)
            local moved, skipped, i = 0, 0, 0
            for _, obj in ipairs(workspace:GetDescendants()) do
                if obj:IsA("BasePart") and not obj.Anchored then
                    local humanoid = obj.Parent and obj.Parent:FindFirstChildOfClass("Humanoid")
                    local isPlayer = humanoid and _G.Players:GetPlayerFromCharacter(obj.Parent)
                    local hasPedestal = false
                    if humanoid and not isPlayer then
                        -- Check if Pedestal exists in parent or ancestors
                        local ancestor = obj.Parent
                        while ancestor do
                            if ancestor:FindFirstChild("Pedestal") then
                                hasPedestal = true
                                break
                            end
                            ancestor = ancestor.Parent
                        end
                        if not hasPedestal then
                            i = i + 1
                            -- Arrange parts in a small grid beside the target player to avoid stacking exactly on top
                            local offset = Vector3.new((i % 10) * 3, 5 + math.floor(i / 10) * 3, 0)
                            local targetCFrame = hrp.CFrame + offset
                            local ok, err = pcall(function() obj.CFrame = targetCFrame end)
                            if ok then
                                moved = moved + 1
                            else
                                skipped = skipped + 1
                                warn("[DEBUG] Failed to move part:", obj, err)
                            end
                            task.wait(0.001)
                        end
                    end
                end
            end

            if OrionLib and OrionLib.MakeNotification then
                OrionLib:MakeNotification({Name = "Drag Complete", Content = string.format("Moved %d parts, skipped %d.", moved, skipped), Time = 5})
            end
            print(string.format("[DEBUG] Draged parts to %s: moved=%d skipped=%d", targetPlayer.Name, moved, skipped))
        end
    })
end





--GUI Controller--
_G.UserInputService = game:GetService("UserInputService")
_G.Players = game:GetService("Players")
_G.LocalPlayer = _G.Players.LocalPlayer
do
    local ok, pg = pcall(function()
        if _G.LocalPlayer then
            return _G.LocalPlayer:WaitForChild("PlayerGui", 5)
        end
    end)
    if ok and pg then
        _G.PlayerGui = pg
        print("[DEBUG] PlayerGui obtained.")
    else
        warn("[DEBUG] Failed to get PlayerGui:", pg)
        _G.PlayerGui = nil
    end
end
_G.CoreGui = game:GetService("CoreGui")
print("[DEBUG] CoreGui obtained: ", tostring(_G.CoreGui))

_G.guiHiderEnabled = false
_G.guiHidden = false
print("[DEBUG] GUI Controller variables set. guiHiderEnabled=", tostring(_G.guiHiderEnabled), "guiHidden=", tostring(_G.guiHidden))
_G.vKeyConnection = nil
_G.guiOriginalStates = {}

_G.snapshotGUIs = function()
	_G.guiOriginalStates = {}

	-- PlayerGui
	for _, obj in ipairs(_G.PlayerGui:GetDescendants()) do
		if obj:IsA("GuiObject") and obj.Visible then
			_G.guiOriginalStates[obj] = true
		end
	end

	-- CoreGui
	for _, obj in ipairs(_G.CoreGui:GetChildren()) do
		if obj:IsA("ScreenGui") and obj.Enabled then
			_G.guiOriginalStates[obj] = true
		end
	end

	-- CoreGui.HiddenUI
	local hiddenUI = _G.CoreGui:FindFirstChild("HiddenUI")
	if hiddenUI then
		for _, obj in ipairs(hiddenUI:GetChildren()) do
			if obj:IsA("ScreenGui") and obj.Enabled then
				_G.guiOriginalStates[obj] = true
			end
		end
	end
end

_G.hideGUIs = function()
	for obj, _ in pairs(_G.guiOriginalStates) do
		if obj then
			if obj:IsA("GuiObject") then
				obj.Visible = false
			elseif obj:IsA("ScreenGui") then
				obj.Enabled = false
			end
		end
	end
end

_G.showGUIs = function()
	for obj, _ in pairs(_G.guiOriginalStates) do
		if obj then
			if obj:IsA("GuiObject") then
				obj.Visible = true
			elseif obj:IsA("ScreenGui") then
				obj.Enabled = true
			end
		end
	end
end

_G.updateGUIs = function()
	if _G.guiHidden then
		_G.hideGUIs()
	else
		_G.showGUIs()
	end
end

_G.setupVKey = function()
	if _G.vKeyConnection then
		_G.vKeyConnection:Disconnect()
	end

	_G.vKeyConnection = _G.UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if gameProcessed then return end
		if input.KeyCode == Enum.KeyCode.V and _G.guiHiderEnabled then
			_G.guiHidden = not _G.guiHidden
			_G.updateGUIs()
			OrionLib:MakeNotification({
				Name = "GUI Visibility",
				Content = _G.guiHidden and "GUIs Hidden" or "GUIs Visible",
				Image = "rbxassetid://4483345998",
				Time = 3
			})
		end
	end)
end

Tab:AddToggle({
	Name = "Enable GUI Hider (V key)",
	Default = false,
	Flag = "guiHider",
	Save = true,
	Callback = function(Value)
		_G.guiHiderEnabled = Value
		if Value then
			_G.snapshotGUIs()
			_G.setupVKey()
			_G.guiHidden = false
			OrionLib:MakeNotification({
				Name = "GUI Hider",
				Content = "Press V to hide/show GUIs.",
				Image = "rbxassetid://4483345998",
				Time = 5
			})
		else
			if _G.vKeyConnection then
				_G.vKeyConnection:Disconnect()
				_G.vKeyConnection = nil
			end
			_G.guiHidden = false
			_G.showGUIs()
			_G.guiOriginalStates = {}
			OrionLib:MakeNotification({
				Name = "GUI Hider",
				Content = "GUI hider disabled, GUIs restored.",
				Image = "rbxassetid://4483345998",
				Time = 5
			})
		end
	end
})
--GUI Controllor-


local LocalPlayer = _G.Players.LocalPlayer
local SetClipboard = setclipboard or toclipboard or set_clipboard or (Clipboard and Clipboard.set)

-- Function to get rotation angles from CFrame
local function getRotation(cframe)
    local _, _, _, R00, R01, R02, _, R11, R12, _, R21, R22 = cframe:GetComponents()

    -- Calculate yaw (Y-axis rotation), pitch (X-axis rotation), and roll (Z-axis rotation)
    local yaw = math.deg(math.atan2(-R02, R00))
    local pitch = math.deg(math.asin(R01))
    local roll = math.deg(math.atan2(-R21, R22))

    return Vector3.new(yaw, pitch, roll) -- Return as Vector3
end

-- Function to copy CFrame and Rotation to clipboard
local function copyCurrentCFrame()
    if not SetClipboard then
        print("⚠️ Clipboard function not available!")
        return
    end

    if LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart") then
        local hrp = LocalPlayer.Character.HumanoidRootPart
        local cframe = hrp.CFrame
        local rotation = getRotation(cframe)

        -- Get camera information
        local camera = game.Workspace.CurrentCamera
        local camPosition = camera.CFrame.Position
        local camRotation = getRotation(camera.CFrame)

        local output = string.format(
            "CFrame: %s\nRotation: %s\nCamera Position: %s\nCamera Rotation: %s",
            tostring(cframe), tostring(rotation), tostring(camPosition), tostring(camRotation)
        )

        SetClipboard(output)
        print("📋 Copied CFrame, Rotation, and Camera Info:")
        print(output)
    else
        print("⚠️ Character or HumanoidRootPart not found!")
    end
end

-- Add button to UI
local button = Tab:AddButton({
    Name = "Copy CFrame + Rotation",
    Callback = copyCurrentCFrame
})



local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local spamToggle = false
local player = Players.LocalPlayer

local function spamLoop()
    while spamToggle and player and player.Character do
        local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
        if humanoid then
            humanoid:ChangeState(Enum.HumanoidStateType.Dead)
            task.wait(0.00000005) -- Add delay between state changes
            humanoid:ChangeState(Enum.HumanoidStateType.Running)
            task.wait(0.00000005) -- Add delay between state changes
        end
    end
end

Tab:AddToggle({
    Name = "Spam Loop Dead/Normal",
    Default = false,
    Callback = function(Value)
        spamToggle = Value
        if spamToggle then
            spawn(spamLoop)
        end
    end
})

Tab:AddToggle({
    Name = "X-Ray Vision",
    Default = false,
    Flag = "xrayEnabled",
    Save = true,
    Callback = function(Value)
        _G.xrayEnabled = Value

        local function setTransparency(state)
            for _, v in pairs(game.Workspace:GetDescendants()) do
                if v:IsA("BasePart") and not v:IsDescendantOf(game.Players.LocalPlayer.Character) then
                    v.LocalTransparencyModifier = state and 0.5 or 0
                end
            end
        end

        if Value then
            setTransparency(true)
            OrionLib:MakeNotification({
                Name = "X-Ray Vision",
                Content = "X-Ray enabled! You can now see through walls.",
                Image = "rbxassetid://4483345998",
                Time = 5
            })
        else
            setTransparency(false)
            OrionLib:MakeNotification({
                Name = "X-Ray Vision",
                Content = "X-Ray disabled! Normal vision restored.",
                Image = "rbxassetid://4483345998",
                Time = 5
            })
        end
    end
})


--Cheater Tab Detection--
local Tab = Window:MakeTab({
    Name = "Cheater Detections",
    Icon = "rbxassetid://4483345998"
})


----





--Speed Detection--
local velocitySamples = {}
local sampleSize = 10 -- Number of samples to average
local lastSpeed = 0
local speedIncreaseStartTime = nil
local increaseDuration = 0
local speedThreshold = 0.1 -- Minimum speed threshold to consider speed increase

local function createStateDisplay()
    local screenGui = Instance.new("ScreenGui")
    screenGui.Parent = _G.Players.LocalPlayer:WaitForChild("PlayerGui")

    local stateLabel = Instance.new("TextLabel")
    stateLabel.Size = UDim2.new(0, 300, 0, 50)
    stateLabel.Position = UDim2.new(0, 10, 0, 10)
    stateLabel.BackgroundTransparency = 0.5
    stateLabel.TextScaled = true
    stateLabel.TextColor3 = Color3.new(1, 1, 1) -- Ensure text is visible
    stateLabel.Parent = screenGui

    return screenGui, stateLabel
end

local function updateStateDisplay(stateLabel)
    local player = _G.Players.LocalPlayer
    local character = player.Character
    if not character then return end

    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if not humanoid then return end

    local currentState = humanoid:GetState()
    local currentSpeed = humanoid.WalkSpeed

    -- Get the HumanoidRootPart to calculate velocity
    local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
    local velocity = humanoidRootPart and humanoidRootPart.Velocity or Vector3.new(0, 0, 0)

    -- Add the current velocity to the samples
    table.insert(velocitySamples, velocity.Magnitude)
    if #velocitySamples > sampleSize then
        table.remove(velocitySamples, 1) -- Remove the oldest sample if we exceed the sample size
    end

    -- Calculate the average velocity
    local totalVelocity = 0
    for _, v in ipairs(velocitySamples) do
        totalVelocity = totalVelocity + v
    end
    local averageVelocity = totalVelocity / #velocitySamples

    -- Detect speed increase based on velocity (not WalkSpeed)
    if velocity.Magnitude > speedThreshold then
        if lastSpeed <= speedThreshold then
            -- Start timer when the speed increases above the threshold
            speedIncreaseStartTime = tick()
        end
    elseif velocity.Magnitude < speedThreshold and speedIncreaseStartTime then
        -- If velocity decreases but is still above threshold, calculate duration
        increaseDuration = tick() - speedIncreaseStartTime
        speedIncreaseStartTime = nil
    end

    -- If still increasing, calculate how long it's been increasing
    if velocity.Magnitude > speedThreshold and speedIncreaseStartTime then
        increaseDuration = tick() - speedIncreaseStartTime
    end

    -- Update the display with the current information
    local increaseDurationText = speedIncreaseStartTime and "Increasing..." or string.format("Increased for %.2f seconds", increaseDuration)

    stateLabel.Text = "Name: " .. player.Name ..
                      "\nState: " .. tostring(currentState) ..
                      "\nSpeed: " .. tostring(currentSpeed) ..
                      "\nAvg Velocity: " .. string.format("%.2f", averageVelocity) ..
                      "\nSpeed Change: " .. increaseDurationText

    -- Save the last speed for next frame comparison
    lastSpeed = velocity.Magnitude
end

local displayEnabled = false
local screenGui, stateLabel

Tab:AddToggle({
    Name = "Display State and Speed",
    Default = false,
    Callback = function(value)
        displayEnabled = value
        if displayEnabled then
            screenGui, stateLabel = createStateDisplay()
            while displayEnabled do
                updateStateDisplay(stateLabel)
                task.wait(0.5)
            end
        else
            if screenGui then
                screenGui:Destroy()
                screenGui = nil
                stateLabel = nil
            end
        end
    end
})


--

--ESP--

local Tab = Window:MakeTab({ Name = "ESP", Icon = "rbxassetid://4483345998", PremiumOnly = false })
print("[DEBUG] ESP Tab created")


-- Store active connections and tags for cleanup
local espConnections = {}
local originalVisibility = {}

-- Name ESP creation function
local function createNameESP(player)
    local function onCharacterAdded(character)
        local head = character:WaitForChild("Head", 5)
        if not head then
            warn("Head not found for player:", player.Name)
            return
        end

        -- Prevent duplicate
        if head:FindFirstChild("NameTagESP") then return end

        -- BillboardGui setup
        local nameTag = Instance.new("BillboardGui")
        nameTag.Name = "NameTagESP"
        nameTag.Size = UDim2.new(0, 100, 0, 50)
        nameTag.Adornee = head
        nameTag.AlwaysOnTop = true
        nameTag.StudsOffset = Vector3.new(0, 1, 0)

        local nameLabel = Instance.new("TextLabel")
        nameLabel.Size = UDim2.new(1, 0, 1, 0)
        nameLabel.BackgroundTransparency = 1
        nameLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
        nameLabel.TextSize = 14
        nameLabel.Font = Enum.Font.SourceSansBold
        nameLabel.Parent = nameTag

        -- Update label function
        local function updateNameLabel()
            local humanoid = character:FindFirstChildOfClass("Humanoid")
            local tool = player.Backpack:FindFirstChildOfClass("Tool") or character:FindFirstChildOfClass("Tool")
            local health = humanoid and humanoid.Health or 0
            local maxHealth = humanoid and humanoid.MaxHealth or 0
            local toolName = tool and tool.Name or "No Tool"
            nameLabel.Text = string.format("Name: %s\nTool: %s\nHealth: %d/%d", player.Name, toolName, health, maxHealth)
        end

        -- Connect events
        espConnections[player] = espConnections[player] or {}
        local humanoid = character:FindFirstChildOfClass("Humanoid")
        if humanoid then
            table.insert(espConnections[player], humanoid.HealthChanged:Connect(updateNameLabel))
        end
        table.insert(espConnections[player], player.Backpack.ChildAdded:Connect(updateNameLabel))
        table.insert(espConnections[player], player.Backpack.ChildRemoved:Connect(updateNameLabel))
        table.insert(espConnections[player], player.CharacterRemoving:Connect(function(char)
            local head = char:FindFirstChild("Head")
            if head and head:FindFirstChild("NameTagESP") then
                head.NameTagESP:Destroy()
            end
        end))

        updateNameLabel()
        nameTag.Parent = head

        -- Handle LevelImage visibility
        local hrp = character:FindFirstChild("HumanoidRootPart")
        if hrp then
            local gui = hrp:FindFirstChild("CharacterBillboardGui")
            if gui then
                local nameNode = gui:FindFirstChild("PlayerName")
                if nameNode then
                    local levelImage = nameNode:FindFirstChild("LevelImage")
                    if levelImage then
                        -- Save original visibility if not already saved
                        if originalVisibility[player] == nil then
                            originalVisibility[player] = levelImage.Visible
                        end
                        levelImage.Visible = true
                    end
                end
            end
        end
    end

    -- Cleanup previous if any
    if espConnections[player] then
        removeNameESP(player)
    end
    espConnections[player] = {}

    if player.Character then
        onCharacterAdded(player.Character)
    end
    table.insert(espConnections[player], player.CharacterAdded:Connect(onCharacterAdded))
end

-- Name ESP removal function
local function removeNameESP(player)
    if espConnections[player] then
        for _, conn in ipairs(espConnections[player]) do
            if conn.Disconnect then conn:Disconnect() end
        end
        espConnections[player] = nil
    end

    -- Remove custom ESP tag
    if player.Character and player.Character:FindFirstChild("Head") then
        local tag = player.Character.Head:FindFirstChild("NameTagESP")
        if tag then tag:Destroy() end
    end

    -- Restore LevelImage visibility
    if originalVisibility[player] ~= nil then
        local char = player.Character
        if char then
            local hrp = char:FindFirstChild("HumanoidRootPart")
            if hrp then
                local gui = hrp:FindFirstChild("CharacterBillboardGui")
                if gui then
                    local nameNode = gui:FindFirstChild("PlayerName")
                    if nameNode then
                        local levelImage = nameNode:FindFirstChild("LevelImage")
                        if levelImage then
                            levelImage.Visible = originalVisibility[player]
                        end
                    end
                end
            end
        end
        originalVisibility[player] = nil
    end
end

-- Toggle setup
Tab:AddToggle({
    Name = "Name ESP",
    Default = false,
    Callback = function(value)
        if value then
            print("Name ESP Enabled")
            for _, player in pairs(game.Players:GetPlayers()) do
                if player ~= game.Players.LocalPlayer then
                    createNameESP(player)
                end
            end

            -- PlayerAdded connection
            espConnections["_PlayerAdded"] = game.Players.PlayerAdded:Connect(function(player)
                if player ~= game.Players.LocalPlayer then
                    createNameESP(player)
                end
            end)
        else
            print("Name ESP Disabled")
            for _, player in pairs(game.Players:GetPlayers()) do
                if player ~= game.Players.LocalPlayer then
                    removeNameESP(player)
                end
            end

            if espConnections["_PlayerAdded"] then
                espConnections["_PlayerAdded"]:Disconnect()
                espConnections["_PlayerAdded"] = nil
            end
        end
    end
})



--Rejoin Server--
local Tab = Window:MakeTab({Name = "Server Manager", Icon = "rbxassetid://4483362458"})
print("[DEBUG] Server Manager Tab created")
local function rejoinServer()
    
    local teleportService = game:GetService("TeleportService")
    local placeId = game.PlaceId
    local jobId = game.JobId

    teleportService:TeleportToPlaceInstance(placeId, jobId, player) -- Use TeleportToPlaceInstance
end

Tab:AddButton({
    Name = "Rejoin Server",
    Callback = function()
        rejoinServer()
    end
})

-- Store services and values in _G
_G.Player = game.Players.LocalPlayer    
_G.Http = game:GetService("HttpService")
_G.TPS = game:GetService("TeleportService")
_G.Api = "https://games.roblox.com/v1/games/"

-- Fetch current game ID and place ID
_G._place = game.PlaceId
_G._id = game.JobId

-- Asc for lowest player count, Desc for highest player count
_G._servers = _G.Api.._G._place.."/servers/Public?sortOrder=Asc&limit=10"

-- Function to list servers
function _G.ListServers(cursor)
    local Raw = game:HttpGet(_G._servers .. ((cursor and "&cursor="..cursor) or ""))
    return _G.Http:JSONDecode(Raw)
end

-- Function for teleportation when button is pressed
function _G.teleportToRandomServer()
    -- Freeze player before teleporting to prevent synapse crash
    _G.Player.Character.HumanoidRootPart.Anchored = true
    local Servers = _G.ListServers()
    local Server = Servers.data[math.random(1, #Servers.data)]
    _G.TPS:TeleportToPlaceInstance(_G._place, Server.id, _G.Player)

    -- Notification for teleportation
    OrionLib:MakeNotification({
        Name = "Teleportation",
        Content = "Teleporting you to a random server...",
        Image = "rbxassetid://4483345998",
        Time = 5
    })
end

-- Add the teleportation button to the tab
Tab:AddButton({
    Name = "Teleport to Random Server",
    Callback = function()
        _G.teleportToRandomServer()
    end
})


Tab:AddButton({
    Name = "Print Huge Blank Line Block",
    Callback = function()
        for i = 1, 100 do  -- Adjust the number for the size of the block
            print("")  -- Print a blank line
        end
        print("Huge blank line block printed!")  -- Optional notification
    end
})

--




--
_G.ReplicatedStorage = game:GetService("ReplicatedStorage")
_G.RunService = game:GetService("RunService")
_G.Players = game:GetService("Players")

_G.hiddenfling = false
_G.flingThread = nil

if not _G.ReplicatedStorage:FindFirstChild("juisdfj0i32i0eidsuf0iok") then
    local detection = Instance.new("Decal")
    detection.Name = "juisdfj0i32i0eidsuf0iok"
    detection.Parent = _G.ReplicatedStorage
end

local function fling()
    local lp = _G.Players.LocalPlayer
    local c, hrp, vel, movel = nil, nil, nil, 0.1

    while _G.hiddenfling do
        _G.RunService.Heartbeat:Wait()
        c = lp.Character
        hrp = c and c:FindFirstChild("HumanoidRootPart")

        if hrp then
            vel = hrp.Velocity
            hrp.Velocity = vel * 10000 + Vector3.new(0, 10000, 0)
            _G.RunService.RenderStepped:Wait()
            hrp.Velocity = vel
            _G.RunService.Stepped:Wait()
            hrp.Velocity = vel + Vector3.new(0, movel, 0)
            movel = -movel
        end
    end
end

Tab:AddToggle({
    Name = "Fling",
    Default = false,
    Flag = "flingEnabled",
    Save = true,
    Callback = function(Value)
        _G.hiddenfling = Value

        if Value then
            _G.flingThread = coroutine.create(fling)
            coroutine.resume(_G.flingThread)
            OrionLib:MakeNotification({
                Name = "Fling",
                Content = "Fling enabled!",
                Image = "rbxassetid://4483345998",
                Time = 5
            })
        else
            _G.hiddenfling = false
            OrionLib:MakeNotification({
                Name = "Fling",
                Content = "Fling disabled!",
                Image = "rbxassetid://4483345998",
                Time = 5
            })
        end
    end
})



local Tab = Window:MakeTab({Name = "Monitoring Tab", Icon = "rbxassetid://4483362458"})
print("[DEBUG] Monitoring Tab created")
Tab:AddToggle({
    Name = "Enable Combat Logger",
    Default = false,
    Flag = "combatLoggerEnabled",
    Save = true,
    Callback = function(Value)
        _G.combatLoggerEnabled = Value

        if Value then
            _G.loggedDeaths = {} -- Track logged deaths
            _G.lastHealth = {} -- Track last recorded health

            _G.combatLoggerConnection = game:GetService("RunService").RenderStepped:Connect(function()
                for _, player in pairs(game.Players:GetPlayers()) do
                    if player.Character and player.Character:FindFirstChild("Humanoid") then
                        local humanoid = player.Character.Humanoid
                        local attributes = humanoid:GetAttributes()
                        local currentHealth = humanoid.Health

                        -- Get previous health
                        local lastHealth = _G.lastHealth[player.UserId] or currentHealth
                        local damageTaken = lastHealth - currentHealth -- Calculate damage

                        -- Check if the player's health has dropped (took damage)
                        if damageTaken > 0 then
                            if attributes.LastDamageBy then
                                local attacker = game.Players:GetPlayerByUserId(attributes.LastDamageBy)
                                local lastDamageSource = attributes.LastDamageSource or "Unknown"

                                OrionLib:MakeNotification({
                                    Name = "Combat Logger",
                                    Content = player.Name .. " took " .. math.floor(damageTaken) .. " damage from " .. (attacker and attacker.Name or "Unknown") .. " using " .. lastDamageSource,
                                    Image = "rbxassetid://4483345998",
                                    Time = 3
                                })
                            end
                        end

                        -- Check if the player has died
                        if currentHealth <= 0 and attributes.KilledBy and not _G.loggedDeaths[player.UserId] then
                            _G.loggedDeaths[player.UserId] = true -- Mark as logged

                            local killer = game.Players:GetPlayerByUserId(attributes.KilledBy)
                            local lastDamageSource = attributes.LastDamageSource or "Unknown"

                            OrionLib:MakeNotification({
                                Name = "Combat Logger",
                                Content = player.Name .. " was killed by " .. (killer and killer.Name or "Unknown") .. " using " .. lastDamageSource,
                                Image = "rbxassetid://4483345998",
                                Time = 5
                            })
                        end

                        -- Update last health value
                        _G.lastHealth[player.UserId] = currentHealth
                    end
                end
            end)
        else
            if _G.combatLoggerConnection then
                _G.combatLoggerConnection:Disconnect()
                _G.combatLoggerConnection = nil
            end
            _G.loggedDeaths = {} -- Reset tracked deaths
            _G.lastHealth = {} -- Reset health tracking
        end
    end
})

_G.notifyJoinLeave = false

-- File logging function
local function logToFile(message)
    local debugMode = true -- Set to false to disable debug output
    local scriptPath = debug.getinfo(1).source:match("@?(.*/)") or ""
    local logFileName = scriptPath .. "PlayerJoinLeaveLog.txt"
    
    -- Create file if it doesn't exist
    if not isfile(logFileName) then
        writefile(logFileName, "Player Join/Leave Log - Created: " .. os.date() .. "\n\n")
        if debugMode then
            print("[DEBUG] Created log file at: " .. logFileName)
        end
    end
    
    -- Format the log entry
    local logEntry = "[" .. os.date("%Y-%m-%d %H:%M:%S") .. "] " .. message .. "\n"
    
    -- Append to file
    appendfile(logFileName, logEntry)
    
    if debugMode then
        print("[DEBUG] Logged to " .. logFileName .. ": " .. message)
    end
end

Tab:AddToggle({
    Name = "Enable Join/Leave Notifications",
    Default = true,
    Flag = "joinLeaveNotify",
    Save = true,
    Callback = function(Value)
        _G.notifyJoinLeave = Value

        if Value then
            OrionLib:MakeNotification({
                Name = "Join/Leave Notifications",
                Content = "Notifications enabled.",
                Image = "rbxassetid://4483345998",
                Time = 5
            })

            -- Player Join Event
            _G.playerJoinConnection = game.Players.PlayerAdded:Connect(function(player)
                if _G.notifyJoinLeave then
                    local message = player.DisplayName .. " (" .. player.Name .. ") has joined."
                    OrionLib:MakeNotification({
                        Name = "Player Joined",
                        Content = message,
                        Image = "rbxassetid://4483345998",
                        Time = 5
                    })
                    logToFile("JOIN: " .. message)
                end
            end)

            -- Player Leave Event
            _G.playerLeaveConnection = game.Players.PlayerRemoving:Connect(function(player)
                if _G.notifyJoinLeave then
                    local message = player.DisplayName .. " (" .. player.Name .. ") has left."
                    OrionLib:MakeNotification({
                        Name = "Player Left",
                        Content = message,
                        Image = "rbxassetid://4483345998",
                        Time = 5
                    })
                    logToFile("LEAVE: " .. message)
                end
            end)

        else
            OrionLib:MakeNotification({
                Name = "Join/Leave Notifications",
                Content = "Notifications disabled.",
                Image = "rbxassetid://4483345998",
                Time = 5
            })

            -- Disconnect Events
            if _G.playerJoinConnection then
                _G.playerJoinConnection:Disconnect()
                _G.playerJoinConnection = nil
            end

            if _G.playerLeaveConnection then
                _G.playerLeaveConnection:Disconnect()
                _G.playerLeaveConnection = nil
            end
        end
    end
})

--


-- Commands
local Tab = Window:MakeTab({
    Name = "Commands",
    Icon = "rbxassetid://4483345998",
    PremiumOnly = false
    })
print("[DEBUG] Commands Tab created")
    
    function Rejoin()
        -- Check if TeleportService and LocalPlayer are available
        local TeleportService = game:GetService("TeleportService")
        local LocalPlayer = game.Players.LocalPlayer
    
        if not TeleportService or not LocalPlayer then
            OrionLib:MakeNotification({
                Name = "Rejoin Failed",
                Content = "Unable to find the required services or LocalPlayer.",
                Image = "rbxassetid://4483345998",
                Time = 5
            })
            return
        end
    
        -- Show Rejoining notification
        OrionLib:MakeNotification({
            Name = "Rejoining...",
            Content = "Teleporting back to the game.",
            Image = "rbxassetid://4483345998",
            Time = 3
        })
    
        -- Attempt to teleport
        local success, err = pcall(function()
            TeleportService:Teleport(game.PlaceId, LocalPlayer)
        end)
    
        -- If teleport fails, display the error message
        if not success then
            OrionLib:MakeNotification({
                Name = "Rejoin Failed",
                Content = "Failed to teleport: " .. tostring(err),
                Image = "rbxassetid://4483345998",
                Time = 4
            })
        end
    end

    

--BAN COMMAND--
local presetReasons = {
    [1] = "Exploits-Autofarm(Vawx)",
    [2] = "Exploits-SpeedHack(Vawx)",
    [3] = "Exploits-AntiKill(Vawx)",
    [4] = "Exploits-KillAura(Vawx)",
    [5] = "Encouraging Exploits (Vawx)",
    [6] = "Cross Trading/BlackMarket (Vawx)",
    [7] = "Aimbot/Gun Exploits(Vawx)",
}

_G.GenerateBanCommand = function(targetPlayer, reason)
    if not targetPlayer or not reason then
        return nil
    end

    local userId = targetPlayer.UserId
    local duration = "permanent"
    local private = "GG"

    return string.format("/game-ban username-id:%d duration:%s display:%s private:%s", userId, duration, reason, private)
end

function _G.BanPlayer(arg)
    if not arg or arg == "" then
        OrionLib:MakeNotification({
            Name = "Ban Command Error",
            Content = "Usage: ban [playername]",
            Image = "rbxassetid://4483345998",
            Time = 5
        })
        return
    end

    local searchName = arg:lower()
    local matchingPlayers = {}

    for _, player in ipairs(game.Players:GetPlayers()) do
        if player.Name:lower():find(searchName) or player.DisplayName:lower():find(searchName) then
            table.insert(matchingPlayers, player)
        end
    end

    if #matchingPlayers == 0 then
        OrionLib:MakeNotification({
            Name = "Player Not Found",
            Content = "No players found matching: " .. arg,
            Image = "rbxassetid://4483345998",
            Time = 5
        })
        return
    elseif #matchingPlayers > 1 then
        local names = {}
        for _, p in ipairs(matchingPlayers) do
            table.insert(names, p.Name)
        end

        OrionLib:MakeNotification({
            Name = "Multiple Matches Found",
            Content = "Matches: " .. table.concat(names, ", "),
            Image = "rbxassetid://4483345998",
            Time = 6
        })
        return
    end

    local targetPlayer = matchingPlayers[1]

    -- Build numbered reason list
    local reasonText = "Choose a Ban Reason:\n"
    for k, v in ipairs(presetReasons) do
        reasonText = reasonText .. string.format("[%d] %s\n", k, v)
    end

    OrionLib:MakeNotification({
        Name = "Select Reason",
        Content = reasonText,
        Image = "rbxassetid://4483345998",
        Time = 6 -- Adjust as needed
    })

    local UIS = game:GetService("UserInputService")
    local connection

    connection = UIS.InputBegan:Connect(function(input, gameProcessed)
        if gameProcessed then return end
        local key = input.KeyCode.Value - Enum.KeyCode.One.Value + 1
        local selectedReason = presetReasons[key]

        if selectedReason then
            connection:Disconnect()

            local command = _G.GenerateBanCommand(targetPlayer, selectedReason)
            if command then
                setclipboard(command)
                OrionLib:MakeNotification({
                    Name = "Ban Command Copied",
                    Content = string.format("User: %s\nReason: %s\nCommand copied to clipboard!", targetPlayer.Name, selectedReason),
                    Image = "rbxassetid://4483345998",
                    Time = 6
                })
                print("Ban Command:", command)
            else
                OrionLib:MakeNotification({
                    Name = "Ban Command Error",
                    Content = "Failed to generate ban command.",
                    Image = "rbxassetid://4483345998",
                    Time = 5
                })
            end
        end
    end)
end


--BAN COMMAND END--


-- Global variables
_G.commandBarEnabled = false
_G.currentlySpectating = nil
_G.commandBarGui = nil
_G.commandBarConnection = nil
_G.spectateCharConn = nil
_G.spectateLeaveConn = nil

-- First one = Shortcut/Command -- Second one EQUAL function call
_G.commandList = {
    spectate = "SpectatePlayer",
    unspectate = "Unspectate",
    cpyid = "CopyUserId",
    rejoin = "Rejoin",
    rejoing = "Rejoin",
    rj = "RJ",
    setjump = "SetJumpPower",
    jp = "SetJumpPower",
    jumppower = "SetJumpPower",
    ban = "BanPlayer",
    tp = "TeleportPlayer",
    teleport = "TeleportPlayer",
    createesp = "createNameESP",
    hop = "Hop",
    removeesp = "removeNameESP",
}

-- Function for copying UserId with warning for multiple matches
function _G.copyUserId(playerName)
    local searchName = playerName:lower()
    local matchingPlayers = {}
    
    -- Check for players matching the search term
    for _, player in pairs(game.Players:GetPlayers()) do
        if player.Name:lower():find(searchName) or player.DisplayName:lower():find(searchName) then
            table.insert(matchingPlayers, player)
        end
    end
    
    -- If no players are found
    if #matchingPlayers == 0 then
        print("Player not found")
        OrionLib:MakeNotification({
            Name = "Player Not Found",
            Content = "No players found with the name: " .. playerName,
            Image = "rbxassetid://4483345998",
            Time = 5
        })
        return
    end
    
    -- If multiple players are found
    if #matchingPlayers > 1 then
        print("Multiple players found, please enter more specific input.")
        local playerNames = {}
        for _, player in ipairs(matchingPlayers) do
            table.insert(playerNames, player.Name)
        end
        local message = "Multiple players found: " .. table.concat(playerNames, ", ") .. ". Please provide more specific input."
        
        OrionLib:MakeNotification({
            Name = "Multiple Matches Found",
            Content = message,
            Image = "rbxassetid://4483345998",
            Time = 5
        })
        return
    end
    
    -- If exactly one match is found, copy the UserId
    local player = matchingPlayers[1]
    if setclipboard then
        setclipboard(tostring(player.UserId))
        print("Copied UserId of " .. player.Name .. ": " .. player.UserId)
        
        OrionLib:MakeNotification({
            Name = "UserId Copied",
            Content = "Copied UserId of " .. player.Name .. ": " .. player.UserId,
            Image = "rbxassetid://4483345998",
            Time = 5
        })
    else
        warn("setclipboard not available")
    end
end

function _G.TeleportPlayer(arg)
    if not arg or arg == "" then
        OrionLib:MakeNotification({
            Name = "Teleport Error",
            Content = "Usage: tp [player]",
            Image = "rbxassetid://4483345998",
            Time = 5
        })
        return
    end

    local searchName = arg:lower()
    local matchingPlayers = {}

    for _, player in ipairs(game.Players:GetPlayers()) do
        if player.Name:lower():find(searchName) or player.DisplayName:lower():find(searchName) then
            if player ~= game.Players.LocalPlayer then
                table.insert(matchingPlayers, player)
            end
        end
    end

    if #matchingPlayers == 0 then
        OrionLib:MakeNotification({
            Name = "Player Not Found",
            Content = "No players found matching: " .. arg,
            Image = "rbxassetid://4483345998",
            Time = 5
        })
        return
    end

    local function doTeleport(target)
        local localChar = game.Players.LocalPlayer.Character
        if not localChar then
            OrionLib:MakeNotification({
                Name = "Teleport Error",
                Content = "Local character not found.",
                Image = "rbxassetid://4483345998",
                Time = 5
            })
            return
        end

        local localHRP = localChar:FindFirstChild("HumanoidRootPart") or localChar:FindFirstChild("Torso")
        if not localHRP then
            OrionLib:MakeNotification({
                Name = "Teleport Error",
                Content = "Local HumanoidRootPart not found.",
                Image = "rbxassetid://4483345998",
                Time = 5
            })
            return
        end

        local function getTargetRootPart()
            local targetChar = target.Character
            return targetChar and (targetChar:FindFirstChild("HumanoidRootPart") or targetChar:FindFirstChild("Torso"))
        end

        local targetHRP = getTargetRootPart()
        if not targetHRP then
            OrionLib:MakeNotification({
                Name = "Teleport Error",
                Content = "Target player's character is not available.",
                Image = "rbxassetid://4483345998",
                Time = 5
            })
            return
        end

        local function getGoalPos()
            local liveTargetRoot = getTargetRootPart()
            if not liveTargetRoot then return nil end
            return liveTargetRoot.Position + Vector3.new(0, 5, 0)
        end

        local goalPos = getGoalPos()
        if not goalPos then
            OrionLib:MakeNotification({
                Name = "Teleport Error",
                Content = "Target player's character is not available.",
                Image = "rbxassetid://4483345998",
                Time = 5
            })
            return
        end

        local wasAnchored = localHRP.Anchored
        local stepCount = 14
        local startPos = localHRP.Position

        local rayParams = RaycastParams.new()
        rayParams.FilterType = Enum.RaycastFilterType.Exclude
        rayParams.FilterDescendantsInstances = {localChar}

        for i = 1, stepCount do
            goalPos = getGoalPos() or goalPos

            local t = i / stepCount
            local interpPos = startPos:Lerp(goalPos, t)

            -- Find ground at this XZ so we stay above terrain
            local rayOrigin = Vector3.new(interpPos.X, interpPos.Y + 100, interpPos.Z)
            local rayResult = workspace:Raycast(rayOrigin, Vector3.new(0, -300, 0), rayParams)
            local safeY = rayResult and (rayResult.Position.Y + 4) or interpPos.Y
            safeY = math.max(safeY, interpPos.Y)

            local nextPos = Vector3.new(interpPos.X, safeY, interpPos.Z)

            -- Anchor → move → brief hold → unanchor
            -- The unanchor window is so short AC physics can't push us back
            localHRP.Anchored = true
            localHRP.CFrame = CFrame.new(nextPos)
            task.wait(0.04)   -- hold anchored so the server registers the new position
            localHRP.Anchored = false
            task.wait(0.01)   -- tiny unanchor window before next anchor pulse
        end

        -- Final pulse onto the exact target position
        goalPos = getGoalPos() or goalPos
        localHRP.Anchored = true
        localHRP.CFrame = CFrame.new(goalPos)
        task.wait(0.04)
        localHRP.Anchored = wasAnchored

        OrionLib:MakeNotification({
            Name = "Teleported",
            Content = "Teleported to " .. target.Name,
            Image = "rbxassetid://4483345998",
            Time = 4
        })
    end

    if #matchingPlayers == 1 then
        doTeleport(matchingPlayers[1])
        return
    end

    -- Multiple matches: ask the user to choose
    local names = {}
    for i, p in ipairs(matchingPlayers) do
        table.insert(names, string.format("[%d] %s", i, p.Name))
    end

    OrionLib:MakeNotification({
        Name = "Multiple Matches Found",
        Content = "Matches: " .. table.concat(names, ", ") .. "\nPress number key to select.",
        Image = "rbxassetid://4483345998",
        Time = 7
    })

    local UIS = game:GetService("UserInputService")
    local connection
    connection = UIS.InputBegan:Connect(function(input, gameProcessed)
        if gameProcessed then return end
        local key = input.KeyCode.Value - Enum.KeyCode.One.Value + 1
        local selection = tonumber(key)
        if selection and selection >= 1 and selection <= #matchingPlayers then
            connection:Disconnect()
            doTeleport(matchingPlayers[selection])
        end
    end)
end

function _G.spectatePlayer(arg)
    local searchName = arg:lower()
    local matchingPlayers = {}

    for _, player in pairs(game.Players:GetPlayers()) do
        if player.Name:lower():find(searchName) or player.DisplayName:lower():find(searchName) then
            table.insert(matchingPlayers, player)
        end
    end

    -- No matches found
    if #matchingPlayers == 0 then
        print("Player not found")
        OrionLib:MakeNotification({
            Name = "Player Not Found",
            Content = "No players found with the name: " .. arg,
            Image = "rbxassetid://4483345998",
            Time = 5
        })
        return
    end

    -- Multiple matches found
    if #matchingPlayers > 1 then
        local playerNames = {}
        for _, player in ipairs(matchingPlayers) do
            table.insert(playerNames, player.Name)
        end
        local message = "Multiple players found: " .. table.concat(playerNames, ", ") .. ". Please provide more specific input."

        print(message)
        OrionLib:MakeNotification({
            Name = "Multiple Matches Found",
            Content = message,
            Image = "rbxassetid://4483345998",
            Time = 5
        })
        return
    end

    -- Exactly one match: spectate
    local player = matchingPlayers[1]

    if _G.currentlySpectating then
        game.Workspace.CurrentCamera.CameraSubject = game.Players.LocalPlayer.Character
    end

    local function attachCamera()
        if player.Character and player.Character:FindFirstChild("Humanoid") then
            game.Workspace.CurrentCamera.CameraSubject = player.Character.Humanoid
            print("Now spectating " .. player.Name)
            OrionLib:MakeNotification({
                Name = "Now Spectating",
                Content = "Now spectating " .. player.Name,
                Image = "rbxassetid://4483345998",
                Time = 5
            })
        end
    end

    attachCamera()
    _G.currentlySpectating = player

    if _G.spectateCharConn then _G.spectateCharConn:Disconnect() end
    if _G.spectateLeaveConn then _G.spectateLeaveConn:Disconnect() end

    _G.spectateCharConn = player.CharacterAdded:Connect(function()
        task.wait(1)
        attachCamera()
    end)

    _G.spectateLeaveConn = player.AncestryChanged:Connect(function(_, parent)
        if not parent then
            game.Workspace.CurrentCamera.CameraSubject = game.Players.LocalPlayer.Character
            _G.currentlySpectating = nil
            print(player.Name .. " left the game, stopped spectating.")
            OrionLib:MakeNotification({
                Name = "Player Left",
                Content = player.Name .. " left the game. Stopped spectating.",
                Image = "rbxassetid://4483345998",
                Time = 5
            })
            if _G.spectateCharConn then _G.spectateCharConn:Disconnect() end
            if _G.spectateLeaveConn then _G.spectateLeaveConn:Disconnect() end
        end
    end)
end


function _G.unspectatePlayer()
    -- Check if currently spectating someone
    if _G.currentlySpectating then
        -- Change camera subject back to local player's character
        game.Workspace.CurrentCamera.CameraSubject = game.Players.LocalPlayer.Character
        print("Stopped spectating " .. _G.currentlySpectating.Name)
        
        -- Show notification
        OrionLib:MakeNotification({
            Name = "Stopped Spectating",
            Content = "Stopped spectating " .. _G.currentlySpectating.Name,
            Image = "rbxassetid://4483345998",
            Time = 5
        })

        -- Clear the currently spectated player
        _G.currentlySpectating = nil

        -- Disconnect event listeners if they exist
        if _G.spectateCharConn then
            _G.spectateCharConn:Disconnect()
            _G.spectateCharConn = nil
        end

        if _G.spectateLeaveConn then
            _G.spectateLeaveConn:Disconnect()
            _G.spectateLeaveConn = nil
        end
    else
        -- No player is currently being spectated
        print("Not spectating anyone")
        OrionLib:MakeNotification({
            Name = "Not Spectating",
            Content = "You're not currently spectating anyone.",
            Image = "rbxassetid://4483345998",
            Time = 5
        })
    end
end


-- Command execution handler
function _G.executeCommandFunction(command, arg)
    if command == "RejoinServer" then
        game:GetService("TeleportService"):TeleportToPlaceInstance(game.PlaceId, game.JobId)
    elseif command == "jp" or command == "SetJumpPower" then
        local success = _G.SetJumpPower(arg)
        if not success then
            OrionLib:MakeNotification({
                Name = "Jump Command Error",
                Content = "Usage: jp [number]",
                Image = "rbxassetid://4483345998",
                Time = 4
            })
        end
    elseif command == "BanPlayer" then
        _G.BanPlayer(arg)
    elseif command == "TeleportPlayer" then
        _G.TeleportPlayer(arg)
    elseif command == "SpectatePlayer" then
        _G.spectatePlayer(arg)
    elseif command == "Hop" then
        _G.teleportToRandomServer()
    elseif command == "Unspectate" then
        _G.unspectatePlayer()
    elseif command == "CopyUserId" then
        _G.copyUserId(arg)
    elseif command == "Rejoin" or command == "RJ" then 
        Rejoin()
    end
end

-- Command bar UI
function _G.createCommandBar()
    if _G.commandBarGui then return end

    _G.commandBarGui = Instance.new("ScreenGui")
    _G.commandBarGui.Name = "CommandBarGui"
    _G.commandBarGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    _G.commandBarGui.ResetOnSpawn = false
    _G.commandBarGui.Enabled = false

    local commandBar = Instance.new("TextBox")
    commandBar.Name = "CommandBar"
    commandBar.Size = UDim2.new(0, 300, 0, 30)
    commandBar.Position = UDim2.new(0.5, -150, 0.9, 0)
    commandBar.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
    commandBar.TextColor3 = Color3.fromRGB(255, 255, 255)
    commandBar.PlaceholderText = "Type commands here..."
    commandBar.ClearTextOnFocus = false
    commandBar.Font = Enum.Font.SourceSansBold
    commandBar.TextSize = 16
    commandBar.Parent = _G.commandBarGui

    if syn and syn.protect_gui then
        syn.protect_gui(_G.commandBarGui)
        _G.commandBarGui.Parent = game.CoreGui
    elseif gethui then
        _G.commandBarGui.Parent = gethui()
    else
        _G.commandBarGui.Parent = game.CoreGui
    end

    commandBar.FocusLost:Connect(function(enterPressed)
        if enterPressed then
            local commandText = commandBar.Text
            commandBar.Text = ""
            _G.commandBarGui.Enabled = false

            local spaceIndex = commandText:find(" ")
            local cmd, arg

            if spaceIndex then
                cmd = commandText:sub(1, spaceIndex - 1):lower()
                arg = commandText:sub(spaceIndex + 1)
            else
                cmd = commandText:lower()
                arg = ""
            end

            if _G.commandList[cmd] then
                _G.executeCommandFunction(_G.commandList[cmd], arg)
            else
                OrionLib:MakeNotification({
                    Name = "Unknown Command",
                    Content = "The command '" .. cmd .. "' is not recognized.",
                    Image = "rbxassetid://4483345998",
                    Time = 5
                })
            end
        else
            _G.commandBarGui.Enabled = false
        end
    end)
end

-- Toggle to enable/disable command system
Tab:AddToggle({
    Name = "Enable Command Bar",
    Default = true,
    Flag = "commandBarEnabled",
    Save = true,
    Callback = function(Value)
        _G.commandBarEnabled = Value

        if Value then
            _G.createCommandBar()

            -- Always hide it initially, even if it already existed
            if _G.commandBarGui then
                _G.commandBarGui.Enabled = false
            end

            OrionLib:MakeNotification({
                Name = "Command System",
                Content = "Command bar enabled. Press ; to open it.",
                Image = "rbxassetid://4483345998",
                Time = 5
            })

            -- Prevent duplicate connections
            if _G.commandBarConnection then
                _G.commandBarConnection:Disconnect()
            end

            _G.commandBarConnection = game:GetService("UserInputService").InputBegan:Connect(function(input, gameProcessed)
                if not gameProcessed and input.KeyCode == Enum.KeyCode.Semicolon and _G.commandBarEnabled then
                    if _G.commandBarGui then
                        _G.commandBarGui.Enabled = true
                        _G.commandBarGui.CommandBar:CaptureFocus()
                        _G.commandBarGui.CommandBar.Text = ""
                    end
                end
            end)
        else
            if _G.commandBarGui then
                _G.commandBarGui.Enabled = false
            end
            if _G.commandBarConnection then
                _G.commandBarConnection:Disconnect()
                _G.commandBarConnection = nil
            end
            if _G.currentlySpectating then
                game.Workspace.CurrentCamera.CameraSubject = game.Players.LocalPlayer.Character
                _G.currentlySpectating = nil
            end
            OrionLib:MakeNotification({
                Name = "Command System",
                Content = "Command bar disabled",
                Image = "rbxassetid://4483345998",
                Time = 5
            })
        end
    end
})


-- Command info section
Tab:AddSection({
    Name = "Command List"
})
Tab:AddParagraph("Available Commands:", [[
spectate [player]
unspectate
cpyid [player]
tp [player]
teleport [player]
rj
jp [number]
esp
espoff
Hop
]])

-- Teleport UI
local teleportTargetName = ""
Tab:AddTextbox({
    Name = "Teleport Target Player",
    Default = "",
    Placeholder = "Exact or partial player name",
    Flag = "TeleportTargetPlayer",
    Save = false,
    Callback = function(value)
        teleportTargetName = tostring(value or "")
    end
})

Tab:AddButton({
    Name = "Teleport To Player",
    Callback = function()
        _G.TeleportPlayer(teleportTargetName)
    end
})

function ClearOrionFrames()
    local coreGui = game:GetService("CoreGui")
    local children = coreGui:GetChildren()

    local targetGui = children[71]
    if not targetGui then
        warn("71st child not found in CoreGui.")
        return
    end

    local orion = targetGui:FindFirstChild("Orion")
    if not orion then
        warn("Orion not found.")
        return
    end

    local frame = orion:FindFirstChild("Frame")
    if not frame then
        warn("Orion.Frame not found.")
        return
    end

    local count = 0
    for _, child in ipairs(frame:GetChildren()) do
        if child:IsA("Frame") then
            child:Destroy()
            count += 1
        end
    end

    OrionLib:MakeNotification({
        Name = "Frames Cleared",
        Content = string.format("Deleted %d Frame(s) under Orion.Frame.", count),
        Image = "rbxassetid://4483345998",
        Time = 5
    })
end


-- Add a button to a tab (assuming 'Tab' is already defined)
Tab:AddButton({
    Name = "Clear Orion.Frame Children",
    Callback = ClearOrionFrames
})



-- Translation Module --
-- Services
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")

-- Globals
_G.isTranslationEnabled = false
_G.targetTranslationLang = "en" -- Default language
local SERVER_URL = "https://a580-172-111-185-37.ngrok-free.app/translate"  -- Replace with your ngrok URL

-- Function to get supported languages from the external server (instead of LibreTranslate)
function GetSupportedLanguages()
    -- Try to fetch, but fallback to static if blocked
    local url = "https://libretranslate.com/languages"
    local success, response = pcall(function()
        return game:GetService("HttpService"):GetAsync(url)
    end)
    if success then
        local data = game:GetService("HttpService"):JSONDecode(response)
        return data
    else
        warn("Failed to fetch supported languages, using static fallback.")
        return {
            { code = "en", name = "English" },
            { code = "es", name = "Spanish" },
            { code = "fr", name = "French" },
            { code = "de", name = "German" },
            { code = "ru", name = "Russian" },
            { code = "zh", name = "Chinese" },
            { code = "ja", name = "Japanese" },
            { code = "ko", name = "Korean" },
        }
    end
end

-- Function to detect the source language using your external server (via ngrok)
function DetectLanguage(message)
    local detectUrl = "https://libretranslate.com/detect"
    local requestData = { q = message }
    local jsonData = HttpService:JSONEncode(requestData)

    local success, response = pcall(function()
        return HttpService:PostAsync(detectUrl, jsonData, Enum.HttpContentType.ApplicationJson)
    end)

    if success then
        local responseData = HttpService:JSONDecode(response)
        if responseData[1] and responseData[1].language then
            return responseData[1].language
        end
    else
        warn("Language detection failed:", response)
    end

    return "auto"
end

-- Function to translate the message using the external translation server
function TranslateMessage(message, targetLang)
    local sourceLang = DetectLanguage(message)
    if sourceLang == targetLang then
        return message -- Skip translation if already in target language
    end

    local requestData = {
        q = message,
        source = sourceLang,
        target = targetLang,
        format = "text"
    }

    local jsonData = HttpService:JSONEncode(requestData)

    -- Use the external translation server via ngrok
    local success, response = pcall(function()
        return HttpService:PostAsync(SERVER_URL, jsonData, Enum.HttpContentType.ApplicationJson)
    end)

    if success then
        local responseData = HttpService:JSONDecode(response)
        return responseData.translation or message  -- Use translation or fallback to original message
    else
        warn("Translation failed:", response)
        return message
    end
end

-- Setup toggle in UI
Tab:AddToggle({
    Name = "Enable Chat Translator",
    Default = false,
    Callback = function(value)
        _G.isTranslationEnabled = value
        OrionLib:MakeNotification({
            Name = value and "Chat Translator Enabled" or "Chat Translator Disabled",
            Content = value and "Chat translation is now active." or "Chat translation is now inactive.",
            Image = "rbxassetid://4483345998",
            Time = 5
        })
    end
})

-- Add dropdown to select target language
local languages = GetSupportedLanguages()
local languageOptions = {}
for _, lang in ipairs(languages) do
    table.insert(languageOptions, lang.name)
end

Tab:AddDropdown({
    Name = "Translation Target Language",
    Default = "English",
    Options = languageOptions,
    Callback = function(selectedName)
        for _, lang in ipairs(languages) do
            if lang.name == selectedName then
                _G.targetTranslationLang = lang.code
                OrionLib:MakeNotification({
                    Name = "Target Language Updated",
                    Content = "Now translating to: " .. lang.name,
                    Image = "rbxassetid://4483345998",
                    Time = 5
                })
                break
            end
        end
    end
})

-- Chat listener for each player
Players.PlayerAdded:Connect(function(player)
    player.Chatted:Connect(function(message)
        if _G.isTranslationEnabled then
            task.spawn(function()
                local translated = TranslateMessage(message, _G.targetTranslationLang or "en")

                OrionLib:MakeNotification({
                    Name = "Chat Translation",
                    Content = "Translated: " .. translated,
                    Image = "rbxassetid://4483345998",
                    Time = 5
                })
            end)
        end
    end)
end)

--MERGED ESP TEST XD--
-- Store active connections and tags for cleanup
local espConnections = {}
local originalVisibility = {}

-- Preload tool descriptions from ReplicatedStorage.Items
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Items = ReplicatedStorage:FindFirstChild("Items")
if not Items then
    warn("Items not found in ReplicatedStorage")
else
    -- ...existing code that uses Items...
end

-- Name ESP creation function (includes tool)
local function createNameESP(player)
    local function onCharacterAdded(character)
        local head = character:WaitForChild("Head", 5)
        if not head then
            warn("Head not found for player:", player.Name)
            return
        end

        -- Prevent duplicate
        if head:FindFirstChild("NameTagESP") then return end

        -- Create BillboardGui
        local nameTag = Instance.new("BillboardGui")
        nameTag.Name = "NameTagESP"
        nameTag.Size = UDim2.new(0, 150, 0, 60)
        nameTag.Adornee = head
        nameTag.AlwaysOnTop = true
        nameTag.StudsOffset = Vector3.new(0, 1.5, 0)

        -- TextLabel setup
        local nameLabel = Instance.new("TextLabel")
        nameLabel.Size = UDim2.new(1, 0, 1, 0)
        nameLabel.BackgroundTransparency = 1
        nameLabel.TextColor3 = Color3.new(1, 1, 1)
        nameLabel.TextSize = 14
        nameLabel.Font = Enum.Font.SourceSansBold
        nameLabel.TextWrapped = true
        nameLabel.TextYAlignment = Enum.TextYAlignment.Top
        nameLabel.Parent = nameTag

        -- Dynamic content update
        local function updateNameLabel()
            local humanoid = character:FindFirstChildOfClass("Humanoid")
            local health = humanoid and humanoid.Health or 0
            local maxHealth = humanoid and humanoid.MaxHealth or 0

            local tool = player.Backpack:FindFirstChildOfClass("Tool") or character:FindFirstChildOfClass("Tool")
            local toolName = "No Tool"
            if tool then
                local desc = tool:GetAttribute("Description")
                if desc and toolLookupTable[desc] then
                    toolName = toolLookupTable[desc]
                else
                    toolName = tool.Name
                end
            end

            nameLabel.Text = string.format("Name: %s\nTool: %s\nHealth: %d/%d", player.Name, toolName, health, maxHealth)
        end

        -- Hook updates
        espConnections[player] = espConnections[player] or {}
        local humanoid = character:FindFirstChildOfClass("Humanoid")
        if humanoid then
            table.insert(espConnections[player], humanoid.HealthChanged:Connect(updateNameLabel))
        end
        table.insert(espConnections[player], player.Backpack.ChildAdded:Connect(updateNameLabel))
        table.insert(espConnections[player], player.Backpack.ChildRemoved:Connect(updateNameLabel))
        table.insert(espConnections[player], player.CharacterRemoving:Connect(function(char)
            local head = char:FindFirstChild("Head")
            if head and head:FindFirstChild("NameTagESP") then
                head.NameTagESP:Destroy()
            end
        end))

        updateNameLabel()
        nameTag.Parent = head

        -- Optional: Modify visibility of existing elements
        local hrp = character:FindFirstChild("HumanoidRootPart")
        if hrp then
            local gui = hrp:FindFirstChild("CharacterBillboardGui")
            if gui then
                local nameNode = gui:FindFirstChild("PlayerName")
                if nameNode then
                    local levelImage = nameNode:FindFirstChild("LevelImage")
                    if levelImage then
                        if originalVisibility[player] == nil then
                            originalVisibility[player] = levelImage.Visible
                        end
                        levelImage.Visible = true
                    end
                end
            end
        end
    end

    -- Cleanup previous
    if espConnections[player] then
        removeNameESP(player)
    end
    espConnections[player] = {}

    if player.Character then
        onCharacterAdded(player.Character)
    end
    table.insert(espConnections[player], player.CharacterAdded:Connect(onCharacterAdded))
end

-- Name ESP removal
local function removeNameESP(player)
    if espConnections[player] then
        for _, conn in ipairs(espConnections[player]) do
            if conn.Disconnect then conn:Disconnect() end
        end
        espConnections[player] = nil
    end

    if player.Character and player.Character:FindFirstChild("Head") then
        local tag = player.Character.Head:FindFirstChild("NameTagESP")
        if tag then tag:Destroy() end
    end

    if originalVisibility[player] ~= nil then
        local char = player.Character
        if char then
            local hrp = char:FindFirstChild("HumanoidRootPart")
            if hrp then
                local gui = hrp:FindFirstChild("CharacterBillboardGui")
                if gui then
                    local nameNode = gui:FindFirstChild("PlayerName")
                    if nameNode then
                        local levelImage = nameNode:FindFirstChild("LevelImage")
                        if levelImage then
                            levelImage.Visible = originalVisibility[player]
                        end
                    end
                end
            end
        end
        originalVisibility[player] = nil
    end
end

-- Toggle setup
Tab:AddToggle({
    Name = "merged ESP",
    Default = false,
    Callback = function(value)
        if value then
            print("Name ESP Enabled")
            for _, player in pairs(game.Players:GetPlayers()) do
                if player ~= game.Players.LocalPlayer then
                    createNameESP(player)
                end
            end
            espConnections["_PlayerAdded"] = game.Players.PlayerAdded:Connect(function(player)
                if player ~= game.Players.LocalPlayer then
                    createNameESP(player)
                end
            end)
        else
            print("Name ESP Disabled")
            for _, player in pairs(game.Players:GetPlayers()) do
                if player ~= game.Players.LocalPlayer then
                    removeNameESP(player)
                end
            end
            if espConnections["_PlayerAdded"] then
                espConnections["_PlayerAdded"]:Disconnect()
                espConnections["_PlayerAdded"] = nil
            end
        end
    end
})


-- Auto Block All Players Feature (Monitoring Tab)
local AutoBlockEnabled = false
local AutoBlockConnection = nil
local BlockedPlayers = {}

local function blockPlayer(player)
    if player and player:IsA("Player") and player ~= _G.Player then
        local success, err = pcall(function()
            -- Try UI automation: open context menu and click block button
            local playerGui = _G.Player:FindFirstChild("PlayerGui") or _G.PlayerGui
            local coreGui = _G.CoreGui
            local blockButton = nil
            -- Search PlayerGui for block button
            if playerGui then
                for _, gui in ipairs(playerGui:GetDescendants()) do
                    if gui:IsA("TextButton") and string.lower(gui.Name):find("block") then
                        blockButton = gui
                        break
                    end
                end
            end
            -- Search CoreGui for block button if not found
            if not blockButton and coreGui then
                for _, gui in ipairs(coreGui:GetDescendants()) do
                    if gui:IsA("TextButton") and string.lower(gui.Name):find("block") then
                        blockButton = gui
                        break
                    end
                end
            end
            if blockButton then
                pcall(function()
                    blockButton:Activate()
                end)
                BlockedPlayers[player.UserId] = true
            else
                warn("Block button not found for player: " .. player.Name)
            end
        end)
        if not success then
            warn("Failed to block ", player.Name, err)
        end
    end
end

local function blockAllPlayers()
    for _, player in ipairs(_G.Players:GetPlayers()) do
        if player ~= _G.Player and not BlockedPlayers[player.UserId] then
            blockPlayer(player)
        end
    end
end

local function setupAutoBlock()
    if AutoBlockConnection then AutoBlockConnection:Disconnect() end
    AutoBlockConnection = _G.Players.PlayerAdded:Connect(function(player)
        task.wait(0.5)
        blockPlayer(player)
    end)
    blockAllPlayers()
end

local function disableAutoBlock()
    if AutoBlockConnection then AutoBlockConnection:Disconnect() end
    AutoBlockConnection = nil
end

if Tab and Tab.AddToggle then
    Tab:AddToggle({
        Name = "Auto Block All Players",
        Default = false,
        Flag = "AutoBlockAllPlayers",
        Save = true,
        Callback = function(value)
            AutoBlockEnabled = value
            if value then
                setupAutoBlock()
                OrionLib:MakeNotification({
                    Name = "Auto Block Enabled",
                    Content = "Blocking all players in lobby and new joins.",
                    Time = 5
                })
            else
                disableAutoBlock()
                OrionLib:MakeNotification({
                    Name = "Auto Block Disabled",
                    Content = "Auto block feature turned off.",
                    Time = 5
                })
            end
        end
    })
end

_G.Player.CharacterAdded:Connect(function()
    if AutoBlockEnabled then setupAutoBlock() end
end)

print("[DEBUG] Calling OrionLib:Init() to finish GUI setup")
pcall(function()
    if OrionLib and type(OrionLib.Init) == "function" then
        OrionLib:Init()
    else
        warn("[DEBUG] OrionLib.Init not available; skipped init call")
    end
end)
print("[DEBUG] Script finished loading (post-init)")
