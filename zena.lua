-- UNIVERSAL TESTING MENU V13 - FIXED
local UserInputService = game:GetService("UserInputService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local TeleportService = game:GetService("TeleportService")
local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera

local Flags = {
	Fly = false,
	InfJump = false,
	Noclip = false,
	Headsit = false,
	Freecam = false,
	ESP = false,
	ESP_Box = true,
	ESP_Tracer = true,
	ESP_Name = true,
	ESP_Dist = true,
	WalkSpeed = 16,
	FlySpeed = 50,
	FreecamSpeed = 100,
	FakeLag = false,
	FakeLagMode = "Freeze",
	FakeLagIntensity = 5,
	FakeLagInterval = 3,
	FOV = 70,
}
local currentSearch = ""
local currentView = "VISUALS"
local ESP_Cache = {}
local NavButtons = {}

-- --- KOLORY MOTYWU ---
local Theme = {
	BG         = Color3.fromRGB(8, 8, 14),
	Surface    = Color3.fromRGB(5, 5, 10),
	SurfaceAlt = Color3.fromRGB(18, 18, 28),
	Border     = Color3.fromRGB(50, 50, 80),
	Accent     = Color3.fromRGB(130, 110, 255),
	AccentDim  = Color3.fromRGB(60, 50, 120),
	AccentGlow = Color3.fromRGB(160, 140, 255),
	Text       = Color3.fromRGB(230, 230, 245),
	TextMuted  = Color3.fromRGB(110, 110, 150),
	Success    = Color3.fromRGB(100, 255, 180),
	SuccessDim = Color3.fromRGB(30, 100, 70),
	Danger     = Color3.fromRGB(255, 70, 90),
	NavActive  = Color3.fromRGB(35, 30, 65),
	NavHover   = Color3.fromRGB(28, 24, 52),
}

-- =============================================
-- ESP SYSTEM
-- =============================================
local function CreateESP(player)
	if player == LocalPlayer then return end
	local drawings = {
		Box    = Drawing.new("Square"),
		Tracer = Drawing.new("Line"),
		Name   = Drawing.new("Text"),
	}
	drawings.Box.Color     = Color3.fromRGB(99, 88, 255)
	drawings.Box.Thickness = 1.5
	drawings.Box.Filled    = false

	drawings.Tracer.Color     = Color3.fromRGB(99, 88, 255)
	drawings.Tracer.Thickness = 1.2

	drawings.Name.Color   = player.TeamColor.Color
	drawings.Name.Size    = 14
	drawings.Name.Center  = true
	drawings.Name.Outline = true
	drawings.Name.OutlineColor = Color3.fromRGB(0, 0, 0)

	ESP_Cache[player] = drawings
end

RunService.RenderStepped:Connect(function()
	for player, gui in pairs(ESP_Cache) do
		local hide = function()
			gui.Box.Visible    = false
			gui.Tracer.Visible = false
			gui.Name.Visible   = false
		end

		if not Flags.ESP
			or not player.Character
			or not player.Character:FindFirstChild("HumanoidRootPart")
			or not player.Character:FindFirstChild("Head")
			or not LocalPlayer.Character
			or not LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
		then
			hide()
			continue
		end

		local hrp  = player.Character.HumanoidRootPart
		local head = player.Character.Head

		local headTopWorld = head.Position + Vector3.new(0, head.Size.Y / 2 + 0.3, 0)
		local headTopScreen, headOnScreen = Camera:WorldToViewportPoint(headTopWorld)

		local feetWorld  = hrp.Position - Vector3.new(0, 3.2, 0)
		local feetScreen = Camera:WorldToViewportPoint(feetWorld)

		local bodyPos, onScreen = Camera:WorldToViewportPoint(hrp.Position)

		if not onScreen then
			hide()
			continue
		end

		local boxH   = math.abs(headTopScreen.Y - feetScreen.Y)
		local boxW   = boxH * 0.55
		local boxX   = bodyPos.X - boxW / 2
		local boxTop = headTopScreen.Y

		gui.Box.Visible  = Flags.ESP_Box
		gui.Box.Size     = Vector2.new(boxW, boxH)
		gui.Box.Position = Vector2.new(boxX, boxTop)

		gui.Tracer.Visible = Flags.ESP_Tracer
		gui.Tracer.From    = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y)
		gui.Tracer.To      = Vector2.new(bodyPos.X, bodyPos.Y)

		if Flags.ESP_Name and headOnScreen then
			local dist = math.floor((hrp.Position - LocalPlayer.Character.HumanoidRootPart.Position).Magnitude)
			gui.Name.Color     = player.TeamColor.Color
			gui.Name.Visible   = true
			gui.Name.Text      = player.DisplayName .. (Flags.ESP_Dist and "  [" .. dist .. "m]" or "")
			gui.Name.Position  = Vector2.new(headTopScreen.X, headTopScreen.Y - 18)
		else
			gui.Name.Visible = false
		end
	end
end)

Players.PlayerAdded:Connect(CreateESP)
Players.PlayerRemoving:Connect(function(p)
	if ESP_Cache[p] then
		for _, d in pairs(ESP_Cache[p]) do d:Remove() end
		ESP_Cache[p] = nil
	end
end)
for _, p in pairs(Players:GetPlayers()) do CreateESP(p) end

-- =============================================
-- FLY SYSTEM
-- =============================================
local flyConn
local function StartFly()
	local char = LocalPlayer.Character
	if not char then return end
	local hrp = char:FindFirstChild("HumanoidRootPart")
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hrp or not hum then return end

	hum.PlatformStand = true

	local bodyVel = Instance.new("BodyVelocity", hrp)
	bodyVel.MaxForce = Vector3.new(1e9, 1e9, 1e9)
	bodyVel.Velocity = Vector3.zero

	local bodyGyro = Instance.new("BodyGyro", hrp)
	bodyGyro.MaxTorque = Vector3.new(1e9, 1e9, 1e9)
	bodyGyro.P = 1e6

	flyConn = RunService.Heartbeat:Connect(function()
		if not Flags.Fly then
			bodyVel:Destroy()
			bodyGyro:Destroy()
			hum.PlatformStand = false
			flyConn:Disconnect()
			return
		end

		local camCF  = Camera.CFrame
		local speed  = Flags.FlySpeed
		local moveVec = Vector3.zero

		if UserInputService:IsKeyDown(Enum.KeyCode.W) then
			moveVec = moveVec + camCF.LookVector
		end
		if UserInputService:IsKeyDown(Enum.KeyCode.S) then
			moveVec = moveVec - camCF.LookVector
		end
		if UserInputService:IsKeyDown(Enum.KeyCode.A) then
			moveVec = moveVec - camCF.RightVector
		end
		if UserInputService:IsKeyDown(Enum.KeyCode.D) then
			moveVec = moveVec + camCF.RightVector
		end
		if UserInputService:IsKeyDown(Enum.KeyCode.Space) then
			moveVec = moveVec + Vector3.new(0, 1, 0)
		end
		if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then
			moveVec = moveVec - Vector3.new(0, 1, 0)
		end

		if moveVec.Magnitude > 0 then
			moveVec = moveVec.Unit * speed
		end

		bodyVel.Velocity  = moveVec
		bodyGyro.CFrame   = camCF
	end)
end

local function StopFly()
	local char = LocalPlayer.Character
	if char then
		local hum = char:FindFirstChildOfClass("Humanoid")
		if hum then hum.PlatformStand = false end
		local hrp = char:FindFirstChild("HumanoidRootPart")
		if hrp then
			local bv = hrp:FindFirstChildOfClass("BodyVelocity")
			local bg = hrp:FindFirstChildOfClass("BodyGyro")
			if bv then bv:Destroy() end
			if bg then bg:Destroy() end
		end
	end
end

-- =============================================
-- FAKELAG SYSTEM
-- =============================================
local fakeLagConn
local fakeLagTimer = 0
local fakeLagSavedPos = nil

local function StartFakeLag()
	if fakeLagConn then fakeLagConn:Disconnect() end
	fakeLagSavedPos = nil
	fakeLagTimer = 0

	fakeLagConn = RunService.Stepped:Connect(function(_, dt)
		if not Flags.FakeLag then return end
		local char = LocalPlayer.Character
		if not char then return end
		local hrp = char:FindFirstChild("HumanoidRootPart")
		if not hrp then return end

		local mode      = Flags.FakeLagMode
		local intensity = Flags.FakeLagIntensity

		if mode == "Freeze" then
			-- Zero out velocity completely (original behavior)
			hrp.Velocity    = Vector3.zero
			hrp.RotVelocity = Vector3.zero

		elseif mode == "Rubber" then
			-- Save position, let player move, then snap back
			if not fakeLagSavedPos then
				fakeLagSavedPos = hrp.CFrame
			end
			fakeLagTimer = fakeLagTimer + dt
			local snapEvery = math.max(0.08, 1.1 - intensity * 0.1)
			if fakeLagTimer >= snapEvery then
				fakeLagTimer = 0
				local pull = 40 * (intensity / 5)
				local dir = (fakeLagSavedPos.Position - hrp.Position)
				if dir.Magnitude > 0.5 then
					hrp.Velocity = dir.Unit * pull
				end
				fakeLagSavedPos = hrp.CFrame
			end

		elseif mode == "Stutter" then
			-- Freeze intermittently in rapid bursts
			fakeLagTimer = fakeLagTimer + dt
			local cycle  = math.max(0.04, 0.55 - intensity * 0.05)
			local frozen = (fakeLagTimer % (cycle * 2)) < cycle
			if frozen then
				hrp.Velocity    = Vector3.zero
				hrp.RotVelocity = Vector3.zero
			end

		elseif mode == "Teleport" then
			-- Let player walk freely, then teleport them back after interval
			if not fakeLagSavedPos then
				fakeLagSavedPos = hrp.CFrame
			end
			fakeLagTimer = fakeLagTimer + dt
			local interval = math.max(0.5, Flags.FakeLagInterval * (1.1 - intensity * 0.08))
			if fakeLagTimer >= interval then
				fakeLagTimer    = 0
				hrp.CFrame      = fakeLagSavedPos
				hrp.Velocity    = Vector3.zero
				fakeLagSavedPos = hrp.CFrame
			end
		end
	end)
end

local function StopFakeLag()
	if fakeLagConn then
		fakeLagConn:Disconnect()
		fakeLagConn = nil
	end
	fakeLagSavedPos = nil
	fakeLagTimer    = 0
end

-- =============================================
-- INFINITE JUMP
-- =============================================
UserInputService.JumpRequest:Connect(function()
	if Flags.InfJump and LocalPlayer.Character then
		local hum = LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
		if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
	end
end)

-- =============================================
-- NOCLIP SYSTEM
-- =============================================
RunService.Stepped:Connect(function()
	if Flags.Noclip and LocalPlayer.Character then
		for _, part in pairs(LocalPlayer.Character:GetDescendants()) do
			if part:IsA("BasePart") and part.CanCollide then
				part.CanCollide = false
			end
		end
	end
end)

-- =============================================
-- HEADSIT SYSTEM
-- =============================================
local headsitConn
local function StartHeadsit(target)
	if headsitConn then headsitConn:Disconnect() end
	headsitConn = RunService.Heartbeat:Connect(function()
		if not Flags.Headsit then
			headsitConn:Disconnect()
			return
		end
		if target.Character and target.Character:FindFirstChild("Head")
			and LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
		then
			LocalPlayer.Character.HumanoidRootPart.CFrame =
				target.Character.Head.CFrame * CFrame.new(0, 1.8, 0)
		end
	end)
end

local freecamConn
local freecamPosition = Vector3.new()
local freecamYaw = 0
local freecamPitch = 0
local lastMouseLocked = Enum.MouseBehavior.Default
local previousWalkSpeed = nil
local previousJumpPower = nil
local previousAutoRotate = nil
local previousAnchored = nil
local MinimizeShortcut = Enum.KeyCode.RightShift
local bindingKey = false
local MinimizeKeyLabel = nil

local function StartFreecam()
	if freecamConn then freecamConn:Disconnect() end
	freecamPosition = Camera.CFrame.Position
	local pitch, yaw, _ = Camera.CFrame:ToOrientation()
	freecamYaw = math.deg(yaw)
	freecamPitch = math.deg(pitch)
	lastMouseLocked = UserInputService.MouseBehavior

	local char = LocalPlayer.Character
	if char then
		local hum = char:FindFirstChildOfClass("Humanoid")
		local hrp = char:FindFirstChild("HumanoidRootPart")
		if hum then
			previousWalkSpeed = hum.WalkSpeed
			previousJumpPower = hum.JumpPower
			previousAutoRotate = hum.AutoRotate
			hum.WalkSpeed = 0
			hum.JumpPower = 0
			hum.AutoRotate = false
		end
		if hrp then
			previousAnchored = hrp.Anchored
			hrp.Anchored = true
		end
	end

	Camera.CameraType = Enum.CameraType.Scriptable
	UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
	UserInputService.MouseIconEnabled = false

	freecamConn = RunService.RenderStepped:Connect(function(dt)
		if not Flags.Freecam then
			Camera.CameraType = Enum.CameraType.Custom
			UserInputService.MouseBehavior = lastMouseLocked
			UserInputService.MouseIconEnabled = true
			freecamConn:Disconnect()
			freecamConn = nil
			return
		end

		local delta = UserInputService:GetMouseDelta()
		freecamYaw = freecamYaw - delta.X * 0.12
		freecamPitch = math.clamp(freecamPitch - delta.Y * 0.12, -89, 89)

		local rotation = CFrame.Angles(0, math.rad(freecamYaw), 0) * CFrame.Angles(math.rad(freecamPitch), 0, 0)
		local move = Vector3.new()
		if UserInputService:IsKeyDown(Enum.KeyCode.W) then move = move + Vector3.new(0, 0, -1) end
		if UserInputService:IsKeyDown(Enum.KeyCode.S) then move = move + Vector3.new(0, 0, 1) end
		if UserInputService:IsKeyDown(Enum.KeyCode.A) then move = move + Vector3.new(-1, 0, 0) end
		if UserInputService:IsKeyDown(Enum.KeyCode.D) then move = move + Vector3.new(1, 0, 0) end
		if UserInputService:IsKeyDown(Enum.KeyCode.Space) then move = move + Vector3.new(0, 1, 0) end
		if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then move = move + Vector3.new(0, -1, 0) end

		if move.Magnitude > 0 then
			move = move.Unit * Flags.FreecamSpeed * dt
			freecamPosition = freecamPosition + (rotation:VectorToWorldSpace(move))
		end

		Camera.CFrame = CFrame.new(freecamPosition) * rotation
	end)
end

local function StopFreecam()
	if freecamConn then
		freecamConn:Disconnect()
		freecamConn = nil
	end

	local char = LocalPlayer.Character
	if char then
		local hum = char:FindFirstChildOfClass("Humanoid")
		local hrp = char:FindFirstChild("HumanoidRootPart")
		if hum then
			if previousWalkSpeed ~= nil then hum.WalkSpeed = previousWalkSpeed end
			if previousJumpPower ~= nil then hum.JumpPower = previousJumpPower end
			if previousAutoRotate ~= nil then hum.AutoRotate = previousAutoRotate end
		end
		if hrp and previousAnchored ~= nil then
			hrp.Anchored = previousAnchored
		end
	end

	previousWalkSpeed = nil
	previousJumpPower = nil
	previousAutoRotate = nil
	previousAnchored = nil

	Camera.CameraType = Enum.CameraType.Custom
	UserInputService.MouseBehavior = lastMouseLocked
	UserInputService.MouseIconEnabled = true
end

-- =============================================
-- MAIN GUI
-- =============================================
local old = game:GetService("CoreGui"):FindFirstChild("PermanentMenuV13")
if old then old:Destroy() end

local ScreenGui = Instance.new("ScreenGui", game:GetService("CoreGui"))
ScreenGui.Name           = "PermanentMenuV13"
ScreenGui.ResetOnSpawn   = false
ScreenGui.DisplayOrder   = 9999
ScreenGui.IgnoreGuiInset = true

local MainFrame = Instance.new("Frame", ScreenGui)
MainFrame.Size             = UDim2.new(0, 720, 0, 560)
MainFrame.Position         = UDim2.new(0.5, -360, 0.5, -300)
MainFrame.BackgroundColor3 = Theme.BG
MainFrame.Active           = true
MainFrame.Draggable        = true
MainFrame.BorderSizePixel  = 0
MainFrame.ClipsDescendants = true
MainFrame.BackgroundTransparency = 1
Instance.new("UICorner", MainFrame).CornerRadius = UDim.new(0, 18)
local MainBorder = Instance.new("UIStroke", MainFrame)
MainBorder.Color     = Theme.Accent
MainBorder.Thickness = 1.5
MainBorder.Transparency = 0.5

task.delay(0.01, function()
	TweenService:Create(MainFrame, TweenInfo.new(0.5, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
		BackgroundTransparency = 0,
		Position = UDim2.new(0.5, -360, 0.5, -280),
	}):Play()
end)
local isMinimized = false
local normalSize = UDim2.new(0, 720, 0, 560)
local normalPosition = UDim2.new(0.5, -360, 0.5, -280)
local minimizedSize = UDim2.new(0, 42, 0, 42)
local minimizedPosition = UDim2.new(0.5, -21, 0.5, -21)
local function ToggleMinimize()
    isMinimized = not isMinimized
    if isMinimized then
        local shrinkTween = TweenService:Create(MainFrame, TweenInfo.new(0.3, Enum.EasingStyle.Quint, Enum.EasingDirection.InOut), {
            Size = minimizedSize,
            Position = minimizedPosition,
            BackgroundTransparency = 0.5,
        })
        local borderTween = TweenService:Create(MainBorder, TweenInfo.new(0.3, Enum.EasingStyle.Quint, Enum.EasingDirection.InOut), {
            Transparency = 0.85,
        })
        shrinkTween:Play()
        borderTween:Play()
        shrinkTween.Completed:Connect(function()
            if isMinimized then
                MainFrame.Visible = false
            end
        end)
    else
        MainFrame.Visible = true
        MainFrame.Position = UDim2.new(normalPosition.X.Scale, normalPosition.X.Offset, normalPosition.Y.Scale, normalPosition.Y.Offset - 12)
        TweenService:Create(MainFrame, TweenInfo.new(0.4, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
            Size = normalSize,
            Position = normalPosition,
            BackgroundTransparency = 0,
        }):Play()
        TweenService:Create(MainBorder, TweenInfo.new(0.4, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
            Transparency = 0.5,
        }):Play()
    end
end

-- --- TITLE BAR ---
local TitleBar = Instance.new("Frame", MainFrame)
TitleBar.Size             = UDim2.new(1, 0, 0, 52)
TitleBar.BackgroundColor3 = Theme.Surface
TitleBar.BorderSizePixel  = 0
Instance.new("UICorner", TitleBar).CornerRadius = UDim.new(0, 18)
local TitleBarFix = Instance.new("Frame", TitleBar)
TitleBarFix.Size             = UDim2.new(1, 0, 0.5, 0)
TitleBarFix.Position         = UDim2.new(0, 0, 0.5, 0)
TitleBarFix.BackgroundColor3 = Theme.Surface
TitleBarFix.BorderSizePixel  = 0
local TitleAccent = Instance.new("Frame", TitleBar)
TitleAccent.Size             = UDim2.new(1, 0, 0, 1)
TitleAccent.Position         = UDim2.new(0, 0, 1, -1)
TitleAccent.BackgroundColor3 = Theme.Accent
TitleAccent.BorderSizePixel  = 0
TitleAccent.BackgroundTransparency = 0.6

local AccentDot = Instance.new("Frame", TitleBar)
AccentDot.Size             = UDim2.new(0, 8, 0, 8)
AccentDot.Position         = UDim2.new(0, 18, 0.5, -4)
AccentDot.BackgroundColor3 = Theme.Accent
AccentDot.BorderSizePixel  = 0
Instance.new("UICorner", AccentDot).CornerRadius = UDim.new(1, 0)

local dotPulse = true
task.spawn(function()
	while dotPulse do
		TweenService:Create(AccentDot, TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
			BackgroundTransparency = 0.7,
			Size = UDim2.new(0, 5, 0, 5),
			Position = UDim2.new(0, 19.5, 0.5, -2.5),
		}):Play()
		task.wait(1.1)
		TweenService:Create(AccentDot, TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
			BackgroundTransparency = 0,
			Size = UDim2.new(0, 8, 0, 8),
			Position = UDim2.new(0, 18, 0.5, -4),
		}):Play()
		task.wait(1.1)
	end
end)

local TitleLabel = Instance.new("TextLabel", TitleBar)
TitleLabel.Size              = UDim2.new(1, -120, 1, 0)
TitleLabel.Position          = UDim2.new(0, 36, 0, 0)
TitleLabel.BackgroundTransparency = 1
TitleLabel.Text              = "ZENA · Universal Menu"
TitleLabel.TextColor3        = Theme.Text
TitleLabel.Font              = Enum.Font.GothamBold
TitleLabel.TextSize          = 15
TitleLabel.TextXAlignment    = Enum.TextXAlignment.Left

local CloseBtn = Instance.new("TextButton", TitleBar)
CloseBtn.Size             = UDim2.new(0, 32, 0, 32)
CloseBtn.Position         = UDim2.new(1, -46, 0.5, -16)
CloseBtn.BackgroundColor3 = Color3.fromRGB(40, 16, 20)
CloseBtn.Text             = "X"
CloseBtn.TextColor3       = Theme.Danger
CloseBtn.Font             = Enum.Font.GothamBold
CloseBtn.TextSize         = 14
CloseBtn.BorderSizePixel  = 0
Instance.new("UICorner", CloseBtn).CornerRadius = UDim.new(0, 8)
local CloseBtnStroke = Instance.new("UIStroke", CloseBtn)
CloseBtnStroke.Color       = Theme.Danger
CloseBtnStroke.Thickness   = 1
CloseBtnStroke.Transparency = 0.7
CloseBtn.MouseEnter:Connect(function()
	TweenService:Create(CloseBtn, TweenInfo.new(0.15, Enum.EasingStyle.Quint), { BackgroundColor3 = Theme.Danger, TextColor3 = Color3.new(1,1,1), Size = UDim2.new(0, 34, 0, 34), Position = UDim2.new(1, -47, 0.5, -17) }):Play()
	TweenService:Create(CloseBtnStroke, TweenInfo.new(0.15), { Transparency = 0 }):Play()
end)
CloseBtn.MouseLeave:Connect(function()
	TweenService:Create(CloseBtn, TweenInfo.new(0.15, Enum.EasingStyle.Quint), { BackgroundColor3 = Color3.fromRGB(40,16,20), TextColor3 = Theme.Danger, Size = UDim2.new(0, 32, 0, 32), Position = UDim2.new(1, -46, 0.5, -16) }):Play()
	TweenService:Create(CloseBtnStroke, TweenInfo.new(0.15), { Transparency = 0.7 }):Play()
end)
CloseBtn.MouseButton1Click:Connect(function()
	TweenService:Create(MainFrame, TweenInfo.new(0.3, Enum.EasingStyle.Quint, Enum.EasingDirection.In), {
		Size = UDim2.new(0, 720, 0, 0),
		Position = UDim2.new(0.5, -360, 0.5, -280),
		BackgroundTransparency = 1,
	}):Play()
	task.delay(0.32, function() ScreenGui:Destroy() end)
end)

-- --- SIDEBAR ---
local Sidebar = Instance.new("Frame", MainFrame)
Sidebar.Position          = UDim2.new(0, 0, 0, 52)
Sidebar.Size              = UDim2.new(0, 190, 1, -52)
Sidebar.BackgroundColor3  = Theme.Surface
Sidebar.BorderSizePixel   = 0
Instance.new("UICorner", Sidebar).CornerRadius = UDim.new(0, 18)
local SidebarCornerFix = Instance.new("Frame", Sidebar)
SidebarCornerFix.Size             = UDim2.new(1, 0, 0.5, 0)
SidebarCornerFix.BackgroundColor3 = Theme.Surface
SidebarCornerFix.BorderSizePixel  = 0
local SidebarBorder = Instance.new("Frame", Sidebar)
SidebarBorder.Size             = UDim2.new(0, 1, 1, 0)
SidebarBorder.Position         = UDim2.new(1, -1, 0, 0)
SidebarBorder.BackgroundColor3 = Theme.Accent
SidebarBorder.BackgroundTransparency = 0.7
SidebarBorder.BorderSizePixel  = 0
local SideLabel = Instance.new("TextLabel", Sidebar)
SideLabel.Size              = UDim2.new(1, -20, 0, 24)
SideLabel.Position          = UDim2.new(0, 14, 0, 14)
SideLabel.BackgroundTransparency = 1
SideLabel.Text              = "NAVIGATION"
SideLabel.TextColor3        = Theme.Accent
SideLabel.Font              = Enum.Font.GothamBold
SideLabel.TextSize          = 10
SideLabel.TextXAlignment    = Enum.TextXAlignment.Left

-- --- CONTENT AREA ---
local Content = Instance.new("Frame", MainFrame)
Content.Position          = UDim2.new(0, 200, 0, 64)
Content.Size              = UDim2.new(1, -210, 1, -76)
Content.BackgroundTransparency = 1

local SearchBox = Instance.new("TextBox", Content)
SearchBox.Size              = UDim2.new(1, 0, 0, 42)
SearchBox.PlaceholderText   = "🔍  Find players or options..."
SearchBox.Text              = ""
SearchBox.BackgroundColor3  = Theme.SurfaceAlt
SearchBox.TextColor3        = Theme.Text
SearchBox.PlaceholderColor3 = Theme.TextMuted
SearchBox.Font              = Enum.Font.Gotham
SearchBox.TextSize          = 14
SearchBox.BorderSizePixel   = 0
SearchBox.ClearTextOnFocus  = false
Instance.new("UICorner", SearchBox).CornerRadius = UDim.new(0, 10)
local SearchStroke = Instance.new("UIStroke", SearchBox)
SearchStroke.Color     = Theme.Border
SearchStroke.Thickness = 1

local SuggestionLabel = Instance.new("TextLabel", SearchBox)
SuggestionLabel.Size = UDim2.new(1, -12, 1, 0)
SuggestionLabel.Position = UDim2.new(0, 10, 0, 0)
SuggestionLabel.BackgroundTransparency = 1
SuggestionLabel.Text = ""
SuggestionLabel.TextColor3 = Color3.fromRGB(120,120,120)
SuggestionLabel.Font = Enum.Font.Gotham
SuggestionLabel.TextSize = 14
SuggestionLabel.TextXAlignment = Enum.TextXAlignment.Left
SuggestionLabel.ZIndex = SearchBox.ZIndex - 1

SearchBox.Focused:Connect(function()
	TweenService:Create(SearchStroke, TweenInfo.new(0.2, Enum.EasingStyle.Quint), { Color = Theme.Accent, Transparency = 0 }):Play()
end)
SearchBox.FocusLost:Connect(function()
	TweenService:Create(SearchStroke, TweenInfo.new(0.2), { Color = Theme.Border, Transparency = 0 }):Play()
end)

local Container = Instance.new("ScrollingFrame", Content)
Container.Position             = UDim2.new(0, 0, 0, 52)
Container.Size                 = UDim2.new(1, 0, 1, -52)
Container.BackgroundTransparency = 1
Container.ScrollBarThickness   = 4
Container.ScrollBarImageColor3 = Theme.Accent
Container.CanvasSize           = UDim2.new(0, 0, 0, 0)
Container.AutomaticCanvasSize  = Enum.AutomaticSize.Y
local ListLayout = Instance.new("UIListLayout", Container)
ListLayout.Padding = UDim.new(0, 8)
Instance.new("UIPadding", Container).PaddingRight = UDim.new(0, 6)

-- =============================================
-- UI HELPER FUNCTIONS
-- =============================================
local function Clear()
	for _, v in pairs(Container:GetChildren()) do
		if not v:IsA("UIListLayout") and not v:IsA("UIPadding") then v:Destroy() end
	end
end

local function HighlightTab(selectedBtn)
	for name, btn in pairs(NavButtons) do
		local indicator = btn:FindFirstChild("ActiveIndicator")
		local stroke = btn:FindFirstChild("UIStroke")
		if btn == selectedBtn then
			TweenService:Create(btn, TweenInfo.new(0.2, Enum.EasingStyle.Quint), { BackgroundColor3 = Theme.NavActive, TextColor3 = Theme.AccentGlow }):Play()
			if indicator then
				TweenService:Create(indicator, TweenInfo.new(0.2, Enum.EasingStyle.Quint), { BackgroundTransparency = 0 }):Play()
			end
			if stroke then
				TweenService:Create(stroke, TweenInfo.new(0.2), { Transparency = 0.5 }):Play()
			end
		else
			TweenService:Create(btn, TweenInfo.new(0.2, Enum.EasingStyle.Quint), { BackgroundColor3 = Theme.SurfaceAlt, TextColor3 = Theme.TextMuted }):Play()
			if indicator then
				TweenService:Create(indicator, TweenInfo.new(0.2, Enum.EasingStyle.Quint), { BackgroundTransparency = 1 }):Play()
			end
			if stroke then
				TweenService:Create(stroke, TweenInfo.new(0.2), { Transparency = 1 }):Play()
			end
		end
	end
end

local function CreateToggle(text, flag)
	local row = Instance.new("Frame", Container)
	row.Size             = UDim2.new(1, -10, 0, 54)
	row.BackgroundColor3 = Theme.SurfaceAlt
	row.BorderSizePixel  = 0
	row.BackgroundTransparency = 0.1
	Instance.new("UICorner", row).CornerRadius = UDim.new(0, 12)
	local rowStroke = Instance.new("UIStroke", row)
	rowStroke.Color     = Theme.Border
	rowStroke.Thickness = 1

	local lbl = Instance.new("TextLabel", row)
	lbl.Size              = UDim2.new(0.65, 0, 1, 0)
	lbl.Position          = UDim2.new(0, 14, 0, 0)
	lbl.BackgroundTransparency = 1
	lbl.Text              = text
	lbl.TextColor3        = Theme.Text
	lbl.Font              = Enum.Font.GothamBold
	lbl.TextSize          = 14
	lbl.TextXAlignment    = Enum.TextXAlignment.Left

	local pill = Instance.new("Frame", row)
	pill.Size             = UDim2.new(0, 64, 0, 28)
	pill.Position         = UDim2.new(1, -78, 0.5, -14)
	pill.BackgroundColor3 = Flags[flag] and Theme.SuccessDim or Color3.fromRGB(20, 18, 32)
	pill.BorderSizePixel  = 0
	Instance.new("UICorner", pill).CornerRadius = UDim.new(1, 0)
	local pillStroke = Instance.new("UIStroke", pill)
	pillStroke.Color       = Flags[flag] and Theme.Success or Theme.Border
	pillStroke.Thickness   = 1
	pillStroke.Transparency = 0.5

	local pillDot = Instance.new("Frame", pill)
	pillDot.Size             = UDim2.new(0, 20, 0, 20)
	pillDot.Position         = Flags[flag] and UDim2.new(1, -24, 0.5, -10) or UDim2.new(0, 4, 0.5, -10)
	pillDot.BackgroundColor3 = Flags[flag] and Theme.Success or Theme.TextMuted
	pillDot.BorderSizePixel  = 0
	Instance.new("UICorner", pillDot).CornerRadius = UDim.new(1, 0)

	local pillLabel = Instance.new("TextLabel", pill)
	pillLabel.Size              = UDim2.new(1, 0, 1, 0)
	pillLabel.BackgroundTransparency = 1
	pillLabel.Text              = Flags[flag] and "ON" or "OFF"
	pillLabel.TextColor3        = Flags[flag] and Theme.Success or Theme.TextMuted
	pillLabel.Font              = Enum.Font.GothamBold
	pillLabel.TextSize          = 11
	pillLabel.TextXAlignment    = Flags[flag] and Enum.TextXAlignment.Left or Enum.TextXAlignment.Right
	local pillPad = Instance.new("UIPadding", pill)
	pillPad.PaddingLeft  = UDim.new(0, 8)
	pillPad.PaddingRight = UDim.new(0, 8)

	row.MouseEnter:Connect(function()
		TweenService:Create(rowStroke, TweenInfo.new(0.18, Enum.EasingStyle.Quint), { Color = Theme.Accent, Transparency = 0.3 }):Play()
		TweenService:Create(row, TweenInfo.new(0.18), { BackgroundTransparency = 0 }):Play()
	end)
	row.MouseLeave:Connect(function()
		TweenService:Create(rowStroke, TweenInfo.new(0.18, Enum.EasingStyle.Quint), { Color = Theme.Border, Transparency = 0 }):Play()
		TweenService:Create(row, TweenInfo.new(0.18), { BackgroundTransparency = 0.1 }):Play()
	end)

	local btn = Instance.new("TextButton", row)
	btn.Size              = UDim2.new(1, 0, 1, 0)
	btn.BackgroundTransparency = 1
	btn.Text              = ""
	btn.MouseButton1Click:Connect(function()
		Flags[flag] = not Flags[flag]
		local on = Flags[flag]

		if flag == "Fly" then
			if on then StartFly() else StopFly() end
		elseif flag == "Freecam" then
			if on then StartFreecam() else StopFreecam() end
		elseif flag == "FakeLag" then
			if on then StartFakeLag() else StopFakeLag() end
		end

		TweenService:Create(pill, TweenInfo.new(0.08), { Size = UDim2.new(0, 58, 0, 24) }):Play()
		task.delay(0.08, function()
			TweenService:Create(pill, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = UDim2.new(0, 64, 0, 28) }):Play()
		end)

		TweenService:Create(pill, TweenInfo.new(0.22, Enum.EasingStyle.Quint), {
			BackgroundColor3 = on and Theme.SuccessDim or Color3.fromRGB(20, 18, 32)
		}):Play()
		TweenService:Create(pillStroke, TweenInfo.new(0.22), {
			Color = on and Theme.Success or Theme.Border
		}):Play()
		TweenService:Create(pillDot, TweenInfo.new(0.22, Enum.EasingStyle.Quint), {
			Position         = on and UDim2.new(1, -24, 0.5, -10) or UDim2.new(0, 4, 0.5, -10),
			BackgroundColor3 = on and Theme.Success or Theme.TextMuted
		}):Play()
		pillLabel.Text           = on and "ON" or "OFF"
		pillLabel.TextColor3     = on and Theme.Success or Theme.TextMuted
		pillLabel.TextXAlignment = on and Enum.TextXAlignment.Left or Enum.TextXAlignment.Right
	end)
end

local function CreateSectionLabel(text)
	local lbl = Instance.new("TextLabel", Container)
	lbl.Size              = UDim2.new(1, -10, 0, 28)
	lbl.BackgroundTransparency = 1
	lbl.Text              = text
	lbl.TextColor3        = Theme.TextMuted
	lbl.Font              = Enum.Font.GothamBold
	lbl.TextSize          = 10
	lbl.TextXAlignment    = Enum.TextXAlignment.Left
	Instance.new("UIPadding", lbl).PaddingLeft = UDim.new(0, 4)
end

local function CreateActionButton(text, color, callback)
	local btn = Instance.new("TextButton", Container)
	btn.Size              = UDim2.new(1, -10, 0, 54)
	btn.BackgroundColor3  = Color3.fromRGB(
		math.floor(color.R * 255 * 0.14),
		math.floor(color.G * 255 * 0.14),
		math.floor(color.B * 255 * 0.14)
	)
	btn.Text              = text
	btn.TextColor3        = color
	btn.Font              = Enum.Font.GothamBold
	btn.TextSize          = 14
	btn.BorderSizePixel   = 0
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 12)
	local s = Instance.new("UIStroke", btn)
	s.Color       = color
	s.Thickness   = 1
	s.Transparency = 0.65
	btn.MouseEnter:Connect(function()
		TweenService:Create(s, TweenInfo.new(0.15), { Transparency = 0 }):Play()
		TweenService:Create(btn, TweenInfo.new(0.15), {
			BackgroundColor3 = Color3.fromRGB(
				math.floor(color.R * 255 * 0.22),
				math.floor(color.G * 255 * 0.22),
				math.floor(color.B * 255 * 0.22)
			)
		}):Play()
	end)
	btn.MouseLeave:Connect(function()
		TweenService:Create(s, TweenInfo.new(0.15), { Transparency = 0.65 }):Play()
		TweenService:Create(btn, TweenInfo.new(0.15), {
			BackgroundColor3 = Color3.fromRGB(
				math.floor(color.R * 255 * 0.14),
				math.floor(color.G * 255 * 0.14),
				math.floor(color.B * 255 * 0.14)
			)
		}):Play()
	end)
	btn.MouseButton1Down:Connect(function()
		TweenService:Create(btn, TweenInfo.new(0.08), { Size = UDim2.new(1, -18, 0, 50) }):Play()
	end)
	btn.MouseButton1Up:Connect(function()
		TweenService:Create(btn, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = UDim2.new(1, -10, 0, 54) }):Play()
	end)
	btn.MouseButton1Click:Connect(callback)
end

local function CreateNumberControl(text, flag, minVal, maxVal, step)
	local row = Instance.new("Frame", Container)
	row.Size             = UDim2.new(1, -10, 0, 54)
	row.BackgroundColor3 = Theme.SurfaceAlt
	row.BorderSizePixel  = 0
	row.BackgroundTransparency = 0.1
	Instance.new("UICorner", row).CornerRadius = UDim.new(0, 12)
	local rowStroke = Instance.new("UIStroke", row)
	rowStroke.Color     = Theme.Border
	rowStroke.Thickness = 1

	local lbl = Instance.new("TextLabel", row)
	lbl.Size              = UDim2.new(0.55, 0, 1, 0)
	lbl.Position          = UDim2.new(0, 14, 0, 0)
	lbl.BackgroundTransparency = 1
	lbl.Text              = text
	lbl.TextColor3        = Theme.Text
	lbl.Font              = Enum.Font.GothamBold
	lbl.TextSize          = 14
	lbl.TextXAlignment    = Enum.TextXAlignment.Left

	local valueLabel = Instance.new("TextLabel", row)
	valueLabel.Size              = UDim2.new(0, 52, 0, 28)
	valueLabel.Position          = UDim2.new(1, -100, 0.5, -14)
	valueLabel.BackgroundColor3  = Theme.Surface
	valueLabel.BorderSizePixel   = 0
	valueLabel.Text              = tostring(Flags[flag])
	valueLabel.TextColor3        = Theme.Text
	valueLabel.Font              = Enum.Font.GothamBold
	valueLabel.TextSize          = 14
	valueLabel.TextXAlignment    = Enum.TextXAlignment.Center
	Instance.new("UICorner", valueLabel).CornerRadius = UDim.new(0, 10)

	local function updateValue(delta)
		Flags[flag] = math.clamp(Flags[flag] + delta, minVal, maxVal)
		valueLabel.Text = tostring(Flags[flag])
		if flag == "FOV" then
			Camera.FieldOfView = Flags[flag]
		elseif flag == "WalkSpeed" then
			local char = LocalPlayer.Character
			if char then
				local hum = char:FindFirstChildOfClass("Humanoid")
				if hum then
					hum.WalkSpeed = Flags[flag]
				end
			end
		end
	end

	local decBtn = Instance.new("TextButton", row)
	decBtn.Size             = UDim2.new(0, 28, 0, 28)
	decBtn.Position         = UDim2.new(1, -148, 0.5, -14)
	decBtn.BackgroundColor3 = Theme.AccentDim
	decBtn.Text             = "-"
	decBtn.TextColor3       = Theme.Text
	decBtn.Font             = Enum.Font.GothamBold
	decBtn.TextSize         = 18
	decBtn.BorderSizePixel  = 0
	Instance.new("UICorner", decBtn).CornerRadius = UDim.new(0, 8)
	decBtn.MouseButton1Click:Connect(function()
		updateValue(-step)
	end)

	local incBtn = Instance.new("TextButton", row)
	incBtn.Size             = UDim2.new(0, 28, 0, 28)
	incBtn.Position         = UDim2.new(1, -40, 0.5, -14)
	incBtn.BackgroundColor3 = Theme.AccentDim
	incBtn.Text             = "+"
	incBtn.TextColor3       = Theme.Text
	incBtn.Font             = Enum.Font.GothamBold
	incBtn.TextSize         = 18
	incBtn.BorderSizePixel  = 0
	Instance.new("UICorner", incBtn).CornerRadius = UDim.new(0, 8)
	incBtn.MouseButton1Click:Connect(function()
		updateValue(step)
	end)

	row.MouseEnter:Connect(function()
		TweenService:Create(rowStroke, TweenInfo.new(0.18, Enum.EasingStyle.Quint), { Color = Theme.Accent, Transparency = 0.3 }):Play()
		TweenService:Create(row, TweenInfo.new(0.18), { BackgroundTransparency = 0 }):Play()
	end)
	row.MouseLeave:Connect(function()
		TweenService:Create(rowStroke, TweenInfo.new(0.18, Enum.EasingStyle.Quint), { Color = Theme.Border, Transparency = 0 }):Play()
		TweenService:Create(row, TweenInfo.new(0.18), { BackgroundTransparency = 0.1 }):Play()
	end)
end

-- =============================================
-- MODE SELECTOR WIDGET (used for FakeLag mode)
-- =============================================
local function CreateModeSelector(text, flag, modes)
	local row = Instance.new("Frame", Container)
	row.Size             = UDim2.new(1, -10, 0, 54)
	row.BackgroundColor3 = Theme.SurfaceAlt
	row.BorderSizePixel  = 0
	row.BackgroundTransparency = 0.1
	Instance.new("UICorner", row).CornerRadius = UDim.new(0, 12)
	local rowStroke = Instance.new("UIStroke", row)
	rowStroke.Color     = Theme.Border
	rowStroke.Thickness = 1

	local lbl = Instance.new("TextLabel", row)
	lbl.Size              = UDim2.new(0.4, 0, 1, 0)
	lbl.Position          = UDim2.new(0, 14, 0, 0)
	lbl.BackgroundTransparency = 1
	lbl.Text              = text
	lbl.TextColor3        = Theme.Text
	lbl.Font              = Enum.Font.GothamBold
	lbl.TextSize          = 14
	lbl.TextXAlignment    = Enum.TextXAlignment.Left

	local modeValLbl = Instance.new("TextLabel", row)
	modeValLbl.Size              = UDim2.new(0, 90, 0, 28)
	modeValLbl.Position          = UDim2.new(1, -184, 0.5, -14)
	modeValLbl.BackgroundColor3  = Theme.Surface
	modeValLbl.BorderSizePixel   = 0
	modeValLbl.Text              = Flags[flag]
	modeValLbl.TextColor3        = Theme.Accent
	modeValLbl.Font              = Enum.Font.GothamBold
	modeValLbl.TextSize          = 13
	modeValLbl.TextXAlignment    = Enum.TextXAlignment.Center
	Instance.new("UICorner", modeValLbl).CornerRadius = UDim.new(0, 8)

	local modeIdx = 1
	for i, m in ipairs(modes) do
		if m == Flags[flag] then modeIdx = i end
	end

	local prevBtn = Instance.new("TextButton", row)
	prevBtn.Size             = UDim2.new(0, 28, 0, 28)
	prevBtn.Position         = UDim2.new(1, -230, 0.5, -14)
	prevBtn.BackgroundColor3 = Theme.AccentDim
	prevBtn.Text             = "<"
	prevBtn.TextColor3       = Theme.Text
	prevBtn.Font             = Enum.Font.GothamBold
	prevBtn.TextSize         = 16
	prevBtn.BorderSizePixel  = 0
	Instance.new("UICorner", prevBtn).CornerRadius = UDim.new(0, 8)
	prevBtn.MouseButton1Click:Connect(function()
		modeIdx = ((modeIdx - 2) % #modes) + 1
		Flags[flag] = modes[modeIdx]
		modeValLbl.Text = Flags[flag]
		fakeLagSavedPos = nil
		fakeLagTimer    = 0
	end)

	local nextBtn = Instance.new("TextButton", row)
	nextBtn.Size             = UDim2.new(0, 28, 0, 28)
	nextBtn.Position         = UDim2.new(1, -82, 0.5, -14)
	nextBtn.BackgroundColor3 = Theme.AccentDim
	nextBtn.Text             = ">"
	nextBtn.TextColor3       = Theme.Text
	nextBtn.Font             = Enum.Font.GothamBold
	nextBtn.TextSize         = 16
	nextBtn.BorderSizePixel  = 0
	Instance.new("UICorner", nextBtn).CornerRadius = UDim.new(0, 8)
	nextBtn.MouseButton1Click:Connect(function()
		modeIdx = (modeIdx % #modes) + 1
		Flags[flag] = modes[modeIdx]
		modeValLbl.Text = Flags[flag]
		fakeLagSavedPos = nil
		fakeLagTimer    = 0
	end)

	row.MouseEnter:Connect(function()
		TweenService:Create(rowStroke, TweenInfo.new(0.18, Enum.EasingStyle.Quint), { Color = Theme.Accent, Transparency = 0.3 }):Play()
		TweenService:Create(row, TweenInfo.new(0.18), { BackgroundTransparency = 0 }):Play()
	end)
	row.MouseLeave:Connect(function()
		TweenService:Create(rowStroke, TweenInfo.new(0.18, Enum.EasingStyle.Quint), { Color = Theme.Border, Transparency = 0 }):Play()
		TweenService:Create(row, TweenInfo.new(0.18), { BackgroundTransparency = 0.1 }):Play()
	end)
end

local function UpdateMinimizeShortcut(key)
	MinimizeShortcut = key
	if MinimizeKeyLabel then
		MinimizeKeyLabel.Text = MinimizeShortcut.Name
		MinimizeKeyLabel.TextColor3 = Theme.Text
	end
end

local function CreateKeybindControl(text, getKey)
	local row = Instance.new("Frame", Container)
	row.Size             = UDim2.new(1, -10, 0, 54)
	row.BackgroundColor3 = Theme.SurfaceAlt
	row.BorderSizePixel  = 0
	Instance.new("UICorner", row).CornerRadius = UDim.new(0, 10)
	local rowStroke = Instance.new("UIStroke", row)
	rowStroke.Color     = Theme.Border
	rowStroke.Thickness = 1

	local lbl = Instance.new("TextLabel", row)
	lbl.Size              = UDim2.new(0.55, 0, 1, 0)
	lbl.Position          = UDim2.new(0, 14, 0, 0)
	lbl.BackgroundTransparency = 1
	lbl.Text              = text
	lbl.TextColor3        = Theme.Text
	lbl.Font              = Enum.Font.GothamBold
	lbl.TextSize          = 14
	lbl.TextXAlignment    = Enum.TextXAlignment.Left

	MinimizeKeyLabel = Instance.new("TextLabel", row)
	MinimizeKeyLabel.Size              = UDim2.new(0, 110, 0, 28)
	MinimizeKeyLabel.Position          = UDim2.new(1, -195, 0.5, -14)
	MinimizeKeyLabel.BackgroundColor3  = Theme.Surface
	MinimizeKeyLabel.BorderSizePixel   = 0
	MinimizeKeyLabel.Text              = getKey().Name
	MinimizeKeyLabel.TextColor3        = Theme.Text
	MinimizeKeyLabel.Font              = Enum.Font.GothamBold
	MinimizeKeyLabel.TextSize          = 14
	MinimizeKeyLabel.TextXAlignment    = Enum.TextXAlignment.Center
	Instance.new("UICorner", MinimizeKeyLabel).CornerRadius = UDim.new(0, 10)

	local bindBtn = Instance.new("TextButton", row)
	bindBtn.Size             = UDim2.new(0, 64, 0, 28)
	bindBtn.Position         = UDim2.new(1, -75, 0.5, -14)
	bindBtn.BackgroundColor3 = Theme.AccentDim
	bindBtn.Text             = "SET"
	bindBtn.TextColor3       = Theme.Text
	bindBtn.Font             = Enum.Font.GothamBold
	bindBtn.TextSize         = 14
	bindBtn.BorderSizePixel  = 0
	Instance.new("UICorner", bindBtn).CornerRadius = UDim.new(0, 8)

	bindBtn.MouseButton1Click:Connect(function()
		if bindingKey then return end
		bindingKey = true
		MinimizeKeyLabel.Text = "PRESS KEY"
		MinimizeKeyLabel.TextColor3 = Theme.TextMuted
	end)

	row.MouseEnter:Connect(function()
		TweenService:Create(rowStroke, TweenInfo.new(0.18, Enum.EasingStyle.Quint), { Color = Theme.Accent, Transparency = 0.3 }):Play()
	end)
	row.MouseLeave:Connect(function()
		TweenService:Create(rowStroke, TweenInfo.new(0.18, Enum.EasingStyle.Quint), { Color = Theme.Border, Transparency = 0 }):Play()
	end)
end

-- =============================================
-- SCRIPT HUB DATA
-- =============================================
local ScriptHubScripts = {
	{
		name    = "Infinite Yield",
		desc    = "Feature-rich admin commands",
		color   = Color3.fromRGB(203, 0, 222),
		source  = "https://raw.githubusercontent.com/EdgeIY/infiniteyield/master/source",
	},
	{
		name    = "Dark Dex",
		desc    = "Explorer & properties viewer",
		color   = Color3.fromRGB(80, 200, 255),
		source  = "https://raw.githubusercontent.com/infyiff/backup/main/dex.lua",
	},
	{
		name    = "Novoline",
		desc    = "Novoline is a menu with many options | https://novoline.pro/",
		color   = Color3.fromRGB(255, 160, 60),
		source  = "https://raw.githubusercontent.com/exxtremestuffs/SimpleSpySource/master/SimpleSpy.lua",
	},
	{
		name    = "Ertis Hub",
		desc    = "Menu made for Polski Voice game | https://discord.gg/Vf8G8TbB43",
		color   = Color3.fromRGB(100, 255, 180),
		source  = "https://raw.githubusercontent.com/R2c2k/ErtisHub/refs/heads/main/ErtisHub.txt",
	},
	{
		name    = "FE Object Control panel",
		desc    = "Control unanchored object in game ",
		color   = Color3.fromRGB(255, 100, 130),
		source  = "https://rawscripts.net/raw/Universal-Script-Fe-Control-Object-panel-161063"
	},
}

-- =============================================
-- VIEWS
-- =============================================
local function ShowVisuals()
	currentView = "VISUALS"
	Clear()
	SearchBox.Visible = false
	Container.Position = UDim2.new(0, 0, 0, 0)
	Container.Size = UDim2.new(1, 0, 1, -12)
	HighlightTab(NavButtons["VISUALS"])
	CreateToggle("ESP", "ESP")
	CreateToggle("Outlines", "ESP_Box")
	CreateToggle("Tracers", "ESP_Tracer")
	CreateToggle("Nicknames", "ESP_Name")
	CreateToggle("Distance[m]", "ESP_Dist")
end

local function FindPlayerBySearch()
	if currentSearch == "" then return nil end
	local query = currentSearch:lower()
	for _, p in pairs(Players:GetPlayers()) do
		if p ~= LocalPlayer then
			if p.Name:lower():find(query, 1, true)
				or p.DisplayName:lower():find(query, 1, true)
			then
				return p
			end
		end
	end
	return nil
end

local function ShowCommands()
	currentView = "COMMANDS"
	Clear()
	SearchBox.Visible = true
	Container.Position = UDim2.new(0, 0, 0, 52)
	Container.Size = UDim2.new(1, 0, 1, -52)
	HighlightTab(NavButtons["COMMANDS"])

	-- ── FAKELAG ─────────────────────────────────────────────
	CreateSectionLabel("  FAKELAG")
	CreateToggle("FakeLag", "FakeLag")
	CreateModeSelector("Mode", "FakeLagMode", {"Freeze", "Rubber", "Stutter", "Teleport"})
	CreateNumberControl("Intensity", "FakeLagIntensity", 1, 10, 1)
	CreateNumberControl("Teleport Interval (s)", "FakeLagInterval", 1, 15, 1)

	-- ── SELF ────────────────────────────────────────────────

	CreateActionButton("Serverhop", Theme.Accent, function()
		TeleportService:Teleport(game.PlaceId, LocalPlayer)
	end)

	CreateActionButton("Rejoin", Color3.fromRGB(100, 180, 255), function()
		TeleportService:Teleport(game.PlaceId, LocalPlayer)
	end)

	CreateActionButton("Reset Character", Theme.Danger, function()
		local char = LocalPlayer.Character
		if char then
			local hum = char:FindFirstChildOfClass("Humanoid")
			if hum then hum.Health = 0 end
		end
	end)

	CreateActionButton("Float (Anti-Gravity)", Color3.fromRGB(180, 130, 255), function()
		local char = LocalPlayer.Character
		if not char then return end
		local hrp = char:FindFirstChild("HumanoidRootPart")
		if not hrp then return end
		local bv = Instance.new("BodyVelocity")
		bv.MaxForce = Vector3.new(0, 1e5, 0)
		bv.Velocity = Vector3.new(0, 0, 0)
		bv.P = 1e4
		bv.Parent = hrp
		game:GetService("Debris"):AddItem(bv, 6)
	end)

	CreateActionButton("Fling Self", Color3.fromRGB(255, 140, 60), function()
		local char = LocalPlayer.Character
		if not char then return end
		local hrp = char:FindFirstChild("HumanoidRootPart")
		if not hrp then return end
		local bv = Instance.new("BodyVelocity")
		bv.MaxForce = Vector3.new(1e6, 1e6, 1e6)
		bv.Velocity = Vector3.new(math.random(-200,200), 300, math.random(-200,200))
		bv.Parent = hrp
		game:GetService("Debris"):AddItem(bv, 0.3)
	end)

	CreateActionButton("Spin Self", Color3.fromRGB(255, 200, 80), function()
		local char = LocalPlayer.Character
		if not char then return end
		local hrp = char:FindFirstChild("HumanoidRootPart")
		if not hrp then return end
		local bg = Instance.new("BodyAngularVelocity")
		bg.MaxTorque = Vector3.new(0, 1e6, 0)
		bg.AngularVelocity = Vector3.new(0, 120, 0)
		bg.P = 1e5
		bg.Parent = hrp
		game:GetService("Debris"):AddItem(bg, 4)
	end)

	CreateActionButton("Ghost (No Collide 5s)", Color3.fromRGB(160, 160, 220), function()
		local char = LocalPlayer.Character
		if not char then return end
		local parts = {}
		for _, p in pairs(char:GetDescendants()) do
			if p:IsA("BasePart") and p.CanCollide then
				p.CanCollide = false
				table.insert(parts, p)
			end
		end
		task.delay(5, function()
			for _, p in pairs(parts) do
				if p and p.Parent then p.CanCollide = true end
			end
		end)
	end)

	-- ── TARGET (uses search box) ─────────────────────────────
	-- FE note: you can only control YOUR OWN character.
	-- All commands below move/affect YOU relative to the target.
	CreateSectionLabel("  TARGET  (type name in search box)")

	-- Live target indicator card
	local targetCard = Instance.new("Frame", Container)
	targetCard.Size             = UDim2.new(1, -10, 0, 44)
	targetCard.BackgroundColor3 = Theme.Surface
	targetCard.BorderSizePixel  = 0
	targetCard.BackgroundTransparency = 0.05
	Instance.new("UICorner", targetCard).CornerRadius = UDim.new(0, 10)
	local tcStroke = Instance.new("UIStroke", targetCard)
	tcStroke.Color     = Theme.AccentDim
	tcStroke.Thickness = 1

	local tcIcon = Instance.new("TextLabel", targetCard)
	tcIcon.Size              = UDim2.new(0, 28, 1, 0)
	tcIcon.Position          = UDim2.new(0, 8, 0, 0)
	tcIcon.BackgroundTransparency = 1
	tcIcon.Text              = "🎯"
	tcIcon.TextSize          = 16
	tcIcon.Font              = Enum.Font.Gotham

	local tcLabel = Instance.new("TextLabel", targetCard)
	tcLabel.Size              = UDim2.new(1, -44, 1, 0)
	tcLabel.Position          = UDim2.new(0, 36, 0, 0)
	tcLabel.BackgroundTransparency = 1
	tcLabel.Text              = "No target — type a name above"
	tcLabel.TextColor3        = Theme.TextMuted
	tcLabel.Font              = Enum.Font.GothamBold
	tcLabel.TextSize          = 13
	tcLabel.TextXAlignment    = Enum.TextXAlignment.Left

	local function RefreshTargetCard()
		local t = FindPlayerBySearch()
		if t then
			tcLabel.Text       = t.DisplayName .. "  (@" .. t.Name .. ")"
			tcLabel.TextColor3 = Theme.Success
			tcStroke.Color     = Theme.Success
		else
			if currentSearch == "" then
				tcLabel.Text = "No target — type a name above"
			else
				tcLabel.Text = "\"" .. currentSearch .. "\" — no match"
			end
			tcLabel.TextColor3 = Theme.TextMuted
			tcStroke.Color     = Theme.AccentDim
		end
	end

	RefreshTargetCard()

	-- Update card whenever search changes while in COMMANDS
	local tcConn = SearchBox:GetPropertyChangedSignal("Text"):Connect(function()
		if currentView == "COMMANDS" then
			RefreshTargetCard()
		end
	end)
	-- Clean up connection when tab is left (Clear() destroys all children, conn stays alive otherwise)
	targetCard.AncestryChanged:Connect(function()
		if not targetCard.Parent then tcConn:Disconnect() end
	end)

	-- Teleport yourself to the target
	CreateActionButton("Teleport to Target", Color3.fromRGB(100, 220, 255), function()
		local target = FindPlayerBySearch()
		if not target then return end
		local myChar = LocalPlayer.Character
		if not myChar then return end
		local myHRP = myChar:FindFirstChild("HumanoidRootPart")
		if target.Character and target.Character:FindFirstChild("HumanoidRootPart") and myHRP then
			myHRP.CFrame = target.Character.HumanoidRootPart.CFrame * CFrame.new(0, 0, 3)
		end
	end)

	-- Sit on target's head (Headsit)
	CreateActionButton("Sit on Target's Head", Color3.fromRGB(200, 160, 255), function()
		local target = FindPlayerBySearch()
		if not target then return end
		Flags.Headsit = true
		StartHeadsit(target)
	end)

	-- Stop Headsit
	CreateActionButton("Stop Headsit", Color3.fromRGB(130, 100, 180), function()
		Flags.Headsit = false
		if headsitConn then headsitConn:Disconnect() headsitConn = nil end
	end)

	-- Orbit around target (moves YOUR character in a circle around them)
	CreateActionButton("Orbit Target (enables Fly)", Color3.fromRGB(180, 130, 255), function()
		local target = FindPlayerBySearch()
		if not target or not target.Character then return end
		local myChar = LocalPlayer.Character
		if not myChar then return end
		local myHRP = myChar:FindFirstChild("HumanoidRootPart")
		if not myHRP then return end

		if not Flags.Fly then
			Flags.Fly = true
			StartFly()
		end

		local orbitConn
		local angle = 0
		local radius = 6
		orbitConn = RunService.Heartbeat:Connect(function(dt)
			if not Flags.Fly
				or not target.Character
				or not target.Character:FindFirstChild("HumanoidRootPart")
				or not myHRP or not myHRP.Parent
			then
				orbitConn:Disconnect()
				return
			end
			angle = angle + dt * 80
			local rad = math.rad(angle)
			local center = target.Character.HumanoidRootPart.Position
			myHRP.CFrame = CFrame.new(
				center + Vector3.new(math.cos(rad) * radius, 3, math.sin(rad) * radius),
				center
			)
		end)
		task.delay(15, function() if orbitConn then orbitConn:Disconnect() end end)
	end)

	-- Follow target continuously (moves your character toward them every frame)
	CreateActionButton("Follow Target (20s)", Color3.fromRGB(100, 255, 180), function()
		local target = FindPlayerBySearch()
		if not target then return end
		local myChar = LocalPlayer.Character
		if not myChar then return end
		local myHRP = myChar:FindFirstChild("HumanoidRootPart")
		if not myHRP then return end

		Flags.Noclip = true
		local followConn
		followConn = RunService.Heartbeat:Connect(function()
			if not target.Character
				or not target.Character:FindFirstChild("HumanoidRootPart")
				or not myHRP or not myHRP.Parent
			then
				followConn:Disconnect()
				Flags.Noclip = false
				return
			end
			local targetPos = target.Character.HumanoidRootPart.Position
			local myPos = myHRP.Position
			local dist = (targetPos - myPos).Magnitude
			if dist > 5 then
				local dir = (targetPos - myPos).Unit
				myHRP.CFrame = CFrame.new(myPos + dir * math.min(dist, 1.5), targetPos)
			end
		end)
		task.delay(20, function()
			if followConn then followConn:Disconnect() end
			Flags.Noclip = false
		end)
	end)

	-- Fling YOURSELF into the target at high speed
	CreateActionButton("Fling Into Target", Color3.fromRGB(255, 120, 60), function()
		local target = FindPlayerBySearch()
		if not target then return end
		local myChar = LocalPlayer.Character
		if not myChar then return end
		local myHRP = myChar:FindFirstChild("HumanoidRootPart")
		if not myHRP or not target.Character or not target.Character:FindFirstChild("HumanoidRootPart") then return end
		local dir = (target.Character.HumanoidRootPart.Position - myHRP.Position).Unit
		local bv = Instance.new("BodyVelocity")
		bv.MaxForce = Vector3.new(1e6, 1e6, 1e6)
		bv.Velocity = dir * 350 + Vector3.new(0, 80, 0)
		bv.Parent = myHRP
		game:GetService("Debris"):AddItem(bv, 0.3)
	end)

	-- Snap yourself to target's exact position repeatedly for 1s
	CreateActionButton("Snap to Target Position", Color3.fromRGB(255, 220, 80), function()
		local target = FindPlayerBySearch()
		if not target then return end
		local myChar = LocalPlayer.Character
		if not myChar then return end
		local myHRP = myChar:FindFirstChild("HumanoidRootPart")
		if not myHRP or not target.Character or not target.Character:FindFirstChild("HumanoidRootPart") then return end
		local snapConn
		local t = 0
		snapConn = RunService.Heartbeat:Connect(function(dt)
			t = t + dt
			if t > 1 or not target.Character or not target.Character:FindFirstChild("HumanoidRootPart") then
				snapConn:Disconnect() return
			end
			myHRP.CFrame = target.Character.HumanoidRootPart.CFrame
		end)
	end)

	-- ── WORLD (client-side only) ─────────────────────────────
	CreateSectionLabel("  WORLD  (client-side visuals only)")

	CreateActionButton("Gravity Off", Color3.fromRGB(160, 255, 200), function()
		workspace.Gravity = 5
	end)

	CreateActionButton("Gravity Moon", Color3.fromRGB(200, 200, 255), function()
		workspace.Gravity = 32
	end)

	CreateActionButton("Gravity Normal", Color3.fromRGB(160, 200, 255), function()
		workspace.Gravity = 196.2
	end)

	CreateActionButton("Delete Unlocked Parts Nearby", Theme.Danger, function()
		local char = LocalPlayer.Character
		if not char then return end
		local hrp = char:FindFirstChild("HumanoidRootPart")
		if not hrp then return end
		for _, obj in pairs(workspace:GetDescendants()) do
			if obj:IsA("BasePart") and not obj:IsDescendantOf(char) then
				local ok, dist = pcall(function()
					return (obj.Position - hrp.Position).Magnitude
				end)
				if ok and dist < 25 and not obj.Locked then
					pcall(function() obj:Destroy() end)
				end
			end
		end
	end)

	CreateActionButton("Invisible (Transparency All)", Color3.fromRGB(180, 180, 255), function()
		local char = LocalPlayer.Character
		if not char then return end
		for _, p in pairs(char:GetDescendants()) do
			if p:IsA("BasePart") or p:IsA("Decal") then
				p.Transparency = 1
			end
		end
	end)

	CreateActionButton("Visible (Reset Transparency)", Color3.fromRGB(200, 255, 200), function()
		local char = LocalPlayer.Character
		if not char then return end
		for _, p in pairs(char:GetDescendants()) do
			if p:IsA("BasePart") then
				p.Transparency = 0
			elseif p:IsA("Decal") then
				p.Transparency = 0
			end
		end
	end)
end

local function ShowPlayers()
	currentView = "PLAYERS"
	Clear()
	SearchBox.Visible = true
	Container.Position = UDim2.new(0, 0, 0, 52)
	Container.Size = UDim2.new(1, 0, 1, -52)
	HighlightTab(NavButtons["PLAYERS"])
	for _, p in pairs(Players:GetPlayers()) do
		if p.Name:lower():find(currentSearch:lower())
			or p.DisplayName:lower():find(currentSearch:lower())
		then
			local card = Instance.new("Frame", Container)
			card.Size             = UDim2.new(1, -10, 0, 58)
			card.BackgroundColor3 = Theme.SurfaceAlt
			card.BorderSizePixel  = 0
			Instance.new("UICorner", card).CornerRadius = UDim.new(0, 10)
			local cs = Instance.new("UIStroke", card)
			cs.Color     = Theme.Border
			cs.Thickness = 1

			local av = Instance.new("Frame", card)
			av.Size             = UDim2.new(0, 36, 0, 36)
			av.Position         = UDim2.new(0, 10, 0.5, -18)
			av.BackgroundColor3 = Theme.AccentDim
			av.BorderSizePixel  = 0
			Instance.new("UICorner", av).CornerRadius = UDim.new(1, 0)
			local avLbl = Instance.new("TextLabel", av)
			avLbl.Size              = UDim2.new(1, 0, 1, 0)
			avLbl.BackgroundTransparency = 1
			avLbl.Text              = string.upper(string.sub(p.DisplayName, 1, 1))
			avLbl.TextColor3        = Theme.Accent
			avLbl.Font              = Enum.Font.GothamBold
			avLbl.TextSize          = 16

			local nameL = Instance.new("TextLabel", card)
			nameL.Size              = UDim2.new(0.5, 0, 0.5, 0)
			nameL.Position          = UDim2.new(0, 56, 0, 6)
			nameL.BackgroundTransparency = 1
			nameL.Text              = p.DisplayName
			nameL.TextColor3        = Theme.Text
			nameL.Font              = Enum.Font.GothamBold
			nameL.TextSize          = 14
			nameL.TextXAlignment    = Enum.TextXAlignment.Left

			local tagL = Instance.new("TextLabel", card)
			tagL.Size              = UDim2.new(0.5, 0, 0.5, 0)
			tagL.Position          = UDim2.new(0, 56, 0.5, 0)
			tagL.BackgroundTransparency = 1
			tagL.Text              = "@" .. p.Name
			tagL.TextColor3        = Theme.TextMuted
			tagL.Font              = Enum.Font.Gotham
			tagL.TextSize          = 11
			tagL.TextXAlignment    = Enum.TextXAlignment.Left

			local gotoBtn = Instance.new("TextButton", card)
			gotoBtn.Size             = UDim2.new(0, 60, 0, 30)
			gotoBtn.Position         = UDim2.new(1, -68, 0.5, -15)
			gotoBtn.BackgroundColor3 = Theme.AccentDim
			gotoBtn.Text             = "GOTO →"
			gotoBtn.TextColor3       = Theme.Accent
			gotoBtn.Font             = Enum.Font.GothamBold
			gotoBtn.TextSize         = 12
			gotoBtn.BorderSizePixel  = 0
			Instance.new("UICorner", gotoBtn).CornerRadius = UDim.new(0, 7)
			gotoBtn.MouseEnter:Connect(function()
				TweenService:Create(gotoBtn, TweenInfo.new(0.15, Enum.EasingStyle.Quint), { BackgroundColor3 = Theme.Accent, TextColor3 = Color3.new(1,1,1), Size = UDim2.new(0, 64, 0, 30) }):Play()
			end)
			gotoBtn.MouseLeave:Connect(function()
				TweenService:Create(gotoBtn, TweenInfo.new(0.15, Enum.EasingStyle.Quint), { BackgroundColor3 = Theme.AccentDim, TextColor3 = Theme.Accent, Size = UDim2.new(0, 60, 0, 30) }):Play()
			end)
			gotoBtn.MouseButton1Click:Connect(function()
				if p.Character and p.Character:FindFirstChild("HumanoidRootPart")
					and LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
				then
					LocalPlayer.Character.HumanoidRootPart.CFrame = p.Character.HumanoidRootPart.CFrame
				end
			end)
		end
	end
end

-- =============================================
-- ADMIN DETECTION HELPERS
-- =============================================

-- Returns true if the player is likely an admin based on common signals
local function DetectAdminSignals(player)
	local signals = {}

	-- 1. Game creator
	if player.UserId == game.CreatorId then
		table.insert(signals, "Game Owner")
	end

	-- 2. Known admin tools loaded in their backpack / character
	local adminToolNames = {
		"Adonis", "HD Admin", "Infinite Yield", "Kohl's Admin",
		"Basic Admin", "ServerSided", "Admin Panel", "Remote Spy",
	}
	local function scanForAdmin(parent)
		if not parent then return end
		for _, obj in pairs(parent:GetChildren()) do
			for _, adminName in ipairs(adminToolNames) do
				if obj.Name:lower():find(adminName:lower()) then
					table.insert(signals, "Tool: " .. obj.Name)
				end
			end
		end
	end
	pcall(scanForAdmin, player.Backpack)
	pcall(scanForAdmin, player.Character)

	-- 3. PlayerGui contains admin-related GUIs
	local adminGuiNames = {
		"Adonis", "HD Admin", "Infinite Yield", "Admin", "Kohl",
	}
	pcall(function()
		for _, gui in pairs(player.PlayerGui:GetChildren()) do
			for _, n in ipairs(adminGuiNames) do
				if gui.Name:lower():find(n:lower()) then
				end
			end
		end
	end)

	-- 4. Check if player has a server-rank badge via GroupService (non-blocking, best effort)
	-- (skipped — would require async, shown as N/A)

	return signals
end

local function ShowMisc()
	currentView = "MISC"
	Clear()
	SearchBox.Visible = false
	Container.Position = UDim2.new(0, 0, 0, 0)
	Container.Size = UDim2.new(1, 0, 1, -12)
	HighlightTab(NavButtons["MISC"])

	CreateToggle("Freecam", "Freecam")
	CreateNumberControl("Freecam Speed", "FreecamSpeed", 10, 150, 5)

	-- ── TIME OF DAY ─────────────────────────────────────────

	-- Slider-style number control for hour (0–23)
	if not Flags.TimeOfDay then Flags.TimeOfDay = 12 end

	local timeRow = Instance.new("Frame", Container)
	timeRow.Size             = UDim2.new(1, -10, 0, 52)
	timeRow.BackgroundColor3 = Theme.SurfaceAlt
	timeRow.BorderSizePixel  = 0
	timeRow.BackgroundTransparency = 0.05
	Instance.new("UICorner", timeRow).CornerRadius = UDim.new(0, 10)
	local timeRowStroke = Instance.new("UIStroke", timeRow)
	timeRowStroke.Color     = Theme.Border
	timeRowStroke.Thickness = 1

	local timeLbl = Instance.new("TextLabel", timeRow)
	timeLbl.Size              = UDim2.new(0.55, 0, 1, 0)
	timeLbl.Position          = UDim2.new(0, 14, 0, 0)
	timeLbl.BackgroundTransparency = 1
	timeLbl.Text              = "🕐  Time of Day (hour)"
	timeLbl.TextColor3        = Theme.Text
	timeLbl.Font              = Enum.Font.Gotham
	timeLbl.TextSize          = 13
	timeLbl.TextXAlignment    = Enum.TextXAlignment.Left

	local function FormatHour(h)
		local suffix = h < 12 and "AM" or "PM"
		local display = h % 12
		if display == 0 then display = 12 end
		return string.format("%d:00 %s", display, suffix)
	end

	local timeValLbl = Instance.new("TextLabel", timeRow)
	timeValLbl.Size              = UDim2.new(0, 90, 1, 0)
	timeValLbl.Position          = UDim2.new(1, -180, 0, 0)
	timeValLbl.BackgroundTransparency = 1
	timeValLbl.Text              = FormatHour(Flags.TimeOfDay)
	timeValLbl.TextColor3        = Theme.Accent
	timeValLbl.Font              = Enum.Font.GothamBold
	timeValLbl.TextSize          = 13
	timeValLbl.TextXAlignment    = Enum.TextXAlignment.Right

	local timeMinus = Instance.new("TextButton", timeRow)
	timeMinus.Size             = UDim2.new(0, 28, 0, 28)
	timeMinus.Position         = UDim2.new(1, -78, 0.5, -14)
	timeMinus.BackgroundColor3 = Theme.AccentDim
	timeMinus.Text             = "−"
	timeMinus.TextColor3       = Theme.AccentGlow
	timeMinus.Font             = Enum.Font.GothamBold
	timeMinus.TextSize         = 16
	timeMinus.BorderSizePixel  = 0
	Instance.new("UICorner", timeMinus).CornerRadius = UDim.new(0, 7)

	local timePlus = Instance.new("TextButton", timeRow)
	timePlus.Size             = UDim2.new(0, 28, 0, 28)
	timePlus.Position         = UDim2.new(1, -44, 0.5, -14)
	timePlus.BackgroundColor3 = Theme.AccentDim
	timePlus.Text             = "+"
	timePlus.TextColor3       = Theme.AccentGlow
	timePlus.Font             = Enum.Font.GothamBold
	timePlus.TextSize         = 16
	timePlus.BorderSizePixel  = 0
	Instance.new("UICorner", timePlus).CornerRadius = UDim.new(0, 7)

	local function ApplyTime()
		local h = Flags.TimeOfDay
		game:GetService("Lighting").TimeOfDay = string.format("%02d:00:00", h)
		timeValLbl.Text = FormatHour(h)
	end

	timeMinus.MouseButton1Click:Connect(function()
		Flags.TimeOfDay = (Flags.TimeOfDay - 1) % 24
		ApplyTime()
	end)
	timePlus.MouseButton1Click:Connect(function()
		Flags.TimeOfDay = (Flags.TimeOfDay + 1) % 24
		ApplyTime()
	end)

	-- Preset buttons row
	local presetRow = Instance.new("Frame", Container)
	presetRow.Size             = UDim2.new(1, -10, 0, 40)
	presetRow.BackgroundTransparency = 1
	presetRow.BorderSizePixel  = 0

	local presets = {
		{ label = "🌅 Dawn",     hour = 6  },
		{ label = "☀️ Noon",     hour = 12 },
		{ label = "🌆 Dusk",     hour = 18 },
		{ label = "🌙 Midnight", hour = 0  },
	}

	for i, preset in ipairs(presets) do
		local btn = Instance.new("TextButton", presetRow)
		btn.Size             = UDim2.new(0.25, -6, 1, -6)
		btn.Position         = UDim2.new((i - 1) * 0.25, (i == 1) and 0 or 4, 0, 3)
		btn.BackgroundColor3 = Theme.AccentDim
		btn.Text             = preset.label
		btn.TextColor3       = Theme.AccentGlow
		btn.Font             = Enum.Font.GothamBold
		btn.TextSize         = 11
		btn.BorderSizePixel  = 0
		Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
		local bs = Instance.new("UIStroke", btn)
		bs.Color     = Theme.Accent
		bs.Thickness = 1
		bs.Transparency = 0.6
		btn.MouseEnter:Connect(function()
			TweenService:Create(btn, TweenInfo.new(0.12), { BackgroundColor3 = Theme.Accent, TextColor3 = Color3.new(1,1,1) }):Play()
			TweenService:Create(bs, TweenInfo.new(0.12), { Transparency = 0 }):Play()
		end)
		btn.MouseLeave:Connect(function()
			TweenService:Create(btn, TweenInfo.new(0.12), { BackgroundColor3 = Theme.AccentDim, TextColor3 = Theme.AccentGlow }):Play()
			TweenService:Create(bs, TweenInfo.new(0.12), { Transparency = 0.6 }):Play()
		end)
		btn.MouseButton1Click:Connect(function()
			Flags.TimeOfDay = preset.hour
			ApplyTime()
		end)
	end

	-- ── ADMIN LIST ──────────────────────────────────────────
	CreateSectionLabel("  ADMINS IN SERVER")

	local allPlayers = Players:GetPlayers()
	local anyFound = false

	for _, p in ipairs(allPlayers) do
		local signals = DetectAdminSignals(p)
		local isOwner = (p.UserId == game.CreatorId)
		local hasSignals = (#signals > 0)

		if hasSignals then
			anyFound = true

			local card = Instance.new("Frame", Container)
			card.Size             = UDim2.new(1, -10, 0, 64)
			card.BackgroundColor3 = Theme.SurfaceAlt
			card.BorderSizePixel  = 0
			card.BackgroundTransparency = 0.1
			Instance.new("UICorner", card).CornerRadius = UDim.new(0, 12)

			local cardStroke = Instance.new("UIStroke", card)
			cardStroke.Thickness = 1
			cardStroke.Color = isOwner and Color3.fromRGB(255, 200, 60) or Theme.Accent
			cardStroke.Transparency = 0.5

			-- Crown / badge dot
			local dot = Instance.new("Frame", card)
			dot.Size             = UDim2.new(0, 8, 0, 8)
			dot.Position         = UDim2.new(0, 12, 0.5, -4)
			dot.BackgroundColor3 = isOwner and Color3.fromRGB(255, 200, 60) or Theme.Accent
			dot.BorderSizePixel  = 0
			Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)

			-- Pulse the dot
			task.spawn(function()
				while card.Parent do
					TweenService:Create(dot, TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
						BackgroundTransparency = 0.7,
						Size = UDim2.new(0, 5, 0, 5),
						Position = UDim2.new(0, 13.5, 0.5, -2.5),
					}):Play()
					task.wait(0.9)
					if not card.Parent then break end
					TweenService:Create(dot, TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
						BackgroundTransparency = 0,
						Size = UDim2.new(0, 8, 0, 8),
						Position = UDim2.new(0, 12, 0.5, -4),
					}):Play()
					task.wait(0.9)
				end
			end)

			-- Player display name
			local nameL = Instance.new("TextLabel", card)
			nameL.Size              = UDim2.new(0.7, 0, 0.48, 0)
			nameL.Position          = UDim2.new(0, 28, 0, 6)
			nameL.BackgroundTransparency = 1
			nameL.Text              = p.DisplayName
			nameL.TextColor3        = isOwner and Color3.fromRGB(255, 210, 80) or Theme.Text
			nameL.Font              = Enum.Font.GothamBold
			nameL.TextSize          = 14
			nameL.TextXAlignment    = Enum.TextXAlignment.Left

			-- @username
			local tagL = Instance.new("TextLabel", card)
			tagL.Size              = UDim2.new(0.7, 0, 0.38, 0)
			tagL.Position          = UDim2.new(0, 28, 0.5, 2)
			tagL.BackgroundTransparency = 1
			tagL.Text              = "@" .. p.Name
			tagL.TextColor3        = Theme.TextMuted
			tagL.Font              = Enum.Font.Gotham
			tagL.TextSize          = 11
			tagL.TextXAlignment    = Enum.TextXAlignment.Left

			-- Admin reason badge (first signal shown)
			local reasonBadge = Instance.new("TextLabel", card)
			reasonBadge.Size              = UDim2.new(0, 120, 0, 22)
			reasonBadge.Position          = UDim2.new(1, -130, 0.5, -11)
			reasonBadge.BackgroundColor3  = isOwner
				and Color3.fromRGB(60, 45, 10)
				or Color3.fromRGB(30, 24, 60)
			reasonBadge.BorderSizePixel   = 0
			reasonBadge.Text              = signals[1]
			reasonBadge.TextColor3        = isOwner and Color3.fromRGB(255, 200, 60) or Theme.Accent
			reasonBadge.Font              = Enum.Font.GothamBold
			reasonBadge.TextSize          = 10
			reasonBadge.TextXAlignment    = Enum.TextXAlignment.Center
			Instance.new("UICorner", reasonBadge).CornerRadius = UDim.new(0, 6)
			local rbStroke = Instance.new("UIStroke", reasonBadge)
			rbStroke.Color       = isOwner and Color3.fromRGB(255, 200, 60) or Theme.Accent
			rbStroke.Thickness   = 1
			rbStroke.Transparency = 0.5

			-- Extra signals count bubble (if more than 1)
			if #signals > 1 then
				local extraBubble = Instance.new("TextLabel", card)
				extraBubble.Size              = UDim2.new(0, 26, 0, 18)
				extraBubble.Position          = UDim2.new(1, -32, 0.5, -9)
				extraBubble.BackgroundColor3  = Theme.AccentDim
				extraBubble.BorderSizePixel   = 0
				extraBubble.Text              = "+" .. (#signals - 1)
				extraBubble.TextColor3        = Theme.AccentGlow
				extraBubble.Font              = Enum.Font.GothamBold
				extraBubble.TextSize          = 10
				extraBubble.TextXAlignment    = Enum.TextXAlignment.Center
				Instance.new("UICorner", extraBubble).CornerRadius = UDim.new(0, 5)
			end

			-- Hover effect
			card.MouseEnter:Connect(function()
				TweenService:Create(cardStroke, TweenInfo.new(0.18), { Transparency = 0 }):Play()
				TweenService:Create(card, TweenInfo.new(0.18), { BackgroundTransparency = 0 }):Play()
			end)
			card.MouseLeave:Connect(function()
				TweenService:Create(cardStroke, TweenInfo.new(0.18), { Transparency = 0.5 }):Play()
				TweenService:Create(card, TweenInfo.new(0.18), { BackgroundTransparency = 0.1 }):Play()
			end)
		end
	end

	-- No admins found placeholder
	if not anyFound then
		local noAdminLbl = Instance.new("TextLabel", Container)
		noAdminLbl.Size              = UDim2.new(1, -10, 0, 48)
		noAdminLbl.BackgroundColor3  = Theme.SurfaceAlt
		noAdminLbl.BackgroundTransparency = 0.3
		noAdminLbl.BorderSizePixel   = 0
		noAdminLbl.Text              = "No admins detected in this server"
		noAdminLbl.TextColor3        = Theme.TextMuted
		noAdminLbl.Font              = Enum.Font.Gotham
		noAdminLbl.TextSize          = 13
		noAdminLbl.TextXAlignment    = Enum.TextXAlignment.Center
		Instance.new("UICorner", noAdminLbl).CornerRadius = UDim.new(0, 10)
	end

	-- Refresh button
	CreateActionButton("Refresh Admin List", Theme.AccentGlow, function()
		ShowMisc()
	end)
end

-- =============================================
-- SCRIPT HUB VIEW
-- =============================================
local function ShowScriptHub()
	currentView = "SCRIPTHUB"
	Clear()
	SearchBox.Visible = false
	Container.Position = UDim2.new(0, 0, 0, 0)
	Container.Size = UDim2.new(1, 0, 1, -12)
	HighlightTab(NavButtons["SCRIPTHUB"])

	for _, script in ipairs(ScriptHubScripts) do
		local card = Instance.new("Frame", Container)
		card.Size             = UDim2.new(1, -10, 0, 68)
		card.BackgroundColor3 = Theme.SurfaceAlt
		card.BorderSizePixel  = 0
		card.BackgroundTransparency = 0.1
		Instance.new("UICorner", card).CornerRadius = UDim.new(0, 12)
		local cs = Instance.new("UIStroke", card)
		cs.Color     = Theme.Border
		cs.Thickness = 1

		-- Color dot indicator
		local dot = Instance.new("Frame", card)
		dot.Size             = UDim2.new(0, 6, 0, 6)
		dot.Position         = UDim2.new(0, 14, 0.5, -3)
		dot.BackgroundColor3 = script.color
		dot.BorderSizePixel  = 0
		Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)

		-- Script name
		local nameL = Instance.new("TextLabel", card)
		nameL.Size              = UDim2.new(0.55, 0, 0.5, 0)
		nameL.Position          = UDim2.new(0, 28, 0, 8)
		nameL.BackgroundTransparency = 1
		nameL.Text              = script.name
		nameL.TextColor3        = Theme.Text
		nameL.Font              = Enum.Font.GothamBold
		nameL.TextSize          = 14
		nameL.TextXAlignment    = Enum.TextXAlignment.Left

		-- Description
		local descL = Instance.new("TextLabel", card)
		descL.Size              = UDim2.new(0.55, 0, 0.5, 0)
		descL.Position          = UDim2.new(0, 28, 0.5, 0)
		descL.BackgroundTransparency = 1
		descL.Text              = script.desc
		descL.TextColor3        = Theme.TextMuted
		descL.Font              = Enum.Font.Gotham
		descL.TextSize          = 11
		descL.TextXAlignment    = Enum.TextXAlignment.Left

		-- Execute button
		local execBtn = Instance.new("TextButton", card)
		execBtn.Size             = UDim2.new(0, 80, 0, 32)
		execBtn.Position         = UDim2.new(1, -96, 0.5, -16)
		execBtn.BorderSizePixel  = 0
		execBtn.Font             = Enum.Font.GothamBold
		execBtn.TextSize         = 13
		execBtn.Text             = "▶  RUN"
		execBtn.TextColor3       = script.color
		execBtn.BackgroundColor3 = Color3.fromRGB(
			math.floor(script.color.R * 255 * 0.14),
			math.floor(script.color.G * 255 * 0.14),
			math.floor(script.color.B * 255 * 0.14)
		)
		Instance.new("UICorner", execBtn).CornerRadius = UDim.new(0, 8)
		local es = Instance.new("UIStroke", execBtn)
		es.Color       = script.color
		es.Thickness   = 1
		es.Transparency = 0.55

		execBtn.MouseEnter:Connect(function()
			TweenService:Create(execBtn, TweenInfo.new(0.15, Enum.EasingStyle.Quint), {
				BackgroundColor3 = Color3.fromRGB(
					math.floor(script.color.R * 255 * 0.26),
					math.floor(script.color.G * 255 * 0.26),
					math.floor(script.color.B * 255 * 0.26)
				),
				Size = UDim2.new(0, 84, 0, 34),
				Position = UDim2.new(1, -98, 0.5, -17),
			}):Play()
			TweenService:Create(es, TweenInfo.new(0.15), { Transparency = 0 }):Play()
		end)
		execBtn.MouseLeave:Connect(function()
			TweenService:Create(execBtn, TweenInfo.new(0.15, Enum.EasingStyle.Quint), {
				BackgroundColor3 = Color3.fromRGB(
					math.floor(script.color.R * 255 * 0.14),
					math.floor(script.color.G * 255 * 0.14),
					math.floor(script.color.B * 255 * 0.14)
				),
				Size = UDim2.new(0, 80, 0, 32),
				Position = UDim2.new(1, -96, 0.5, -16),
			}):Play()
			TweenService:Create(es, TweenInfo.new(0.15), { Transparency = 0.55 }):Play()
		end)

		execBtn.MouseButton1Down:Connect(function()
			TweenService:Create(execBtn, TweenInfo.new(0.07), { Size = UDim2.new(0, 76, 0, 30), Position = UDim2.new(1, -94, 0.5, -15) }):Play()
		end)
		execBtn.MouseButton1Up:Connect(function()
			TweenService:Create(execBtn, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = UDim2.new(0, 80, 0, 32), Position = UDim2.new(1, -96, 0.5, -16) }):Play()
		end)

		execBtn.MouseButton1Click:Connect(function()
			-- Flash the card border on execute
			TweenService:Create(cs, TweenInfo.new(0.12), { Color = script.color, Transparency = 0 }):Play()
			task.delay(0.35, function()
				TweenService:Create(cs, TweenInfo.new(0.25), { Color = Theme.Border, Transparency = 0 }):Play()
			end)

			if script.inline then
				-- Inline scripts: loadstring the source string directly
				local ok, err = pcall(function()
					loadstring(script.source)()
				end)
				if not ok then
					warn("[ScriptHub] " .. script.name .. " error: " .. tostring(err))
				end
			else
				-- Remote scripts: fetch via HttpGet then execute
				local ok, result = pcall(function()
					local src = game:HttpGet(script.source)
					loadstring(src)()
				end)
				if not ok then
					warn("[ScriptHub] " .. script.name .. " error: " .. tostring(result))
				end
			end
		end)

		card.MouseEnter:Connect(function()
			TweenService:Create(cs, TweenInfo.new(0.18, Enum.EasingStyle.Quint), { Color = Theme.Accent, Transparency = 0.3 }):Play()
			TweenService:Create(card, TweenInfo.new(0.18), { BackgroundTransparency = 0 }):Play()
		end)
		card.MouseLeave:Connect(function()
			TweenService:Create(cs, TweenInfo.new(0.18, Enum.EasingStyle.Quint), { Color = Theme.Border, Transparency = 0 }):Play()
			TweenService:Create(card, TweenInfo.new(0.18), { BackgroundTransparency = 0.1 }):Play()
		end)
	end
end

local function ShowUser()
	currentView = "USER"
	Clear()
	SearchBox.Visible = false
	Container.Position = UDim2.new(0, 0, 0, 0)
	Container.Size = UDim2.new(1, 0, 1, -12)
	HighlightTab(NavButtons["USER"])
	CreateToggle("Fly  (WASD + Space + LCtrl)", "Fly")
	CreateToggle("Infinite Jump", "InfJump")
	CreateToggle("Noclip", "Noclip")
	CreateNumberControl("Player Speed", "WalkSpeed", 16, 250, 2)
	CreateNumberControl("Field of View", "FOV", 30, 120, 5)
end

local function ShowSettings()
	currentView = "SETTINGS"
	Clear()
	SearchBox.Visible = false
	Container.Position = UDim2.new(0, 0, 0, 0)
	Container.Size = UDim2.new(1, 0, 1, -12)
	HighlightTab(NavButtons["SETTINGS"])
	CreateKeybindControl("Minimize Shortcut", function() return MinimizeShortcut end)
end

-- =============================================
-- SIDEBAR NAV
-- =============================================
local function UpdateSuggestion()
	SuggestionLabel.Text = ""
	if currentView ~= "PLAYERS" and currentView ~= "COMMANDS" then return end
	local text = SearchBox.Text:lower()
	if text == "" then return end
	for _, p in pairs(Players:GetPlayers()) do
		if p.Name:lower():sub(1, #text) == text then
			SuggestionLabel.Text = p.Name
			return
		end
		if p.DisplayName:lower():sub(1, #text) == text then
			SuggestionLabel.Text = p.DisplayName
			return
		end
	end
end

SearchBox:GetPropertyChangedSignal("Text"):Connect(function()
	currentSearch = SearchBox.Text
	UpdateSuggestion()
	if currentView == "PLAYERS" then
		ShowPlayers()
	end
end)

local function AddNav(name, icon, y, func)
	local btn = Instance.new("TextButton", Sidebar)
	btn.Size             = UDim2.new(1, -24, 0, 44)
	btn.Position         = UDim2.new(0, 12, 0, y)
	btn.BackgroundColor3 = Theme.SurfaceAlt
	btn.TextColor3       = Theme.TextMuted
	btn.Text             = icon .. "   " .. name
	btn.Font             = Enum.Font.GothamBold
	btn.TextSize         = 13
	btn.BorderSizePixel  = 0
	btn.TextXAlignment   = Enum.TextXAlignment.Left
	btn.BackgroundTransparency = 0.1
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 10)
	Instance.new("UIPadding", btn).PaddingLeft = UDim.new(0, 14)

	local indicator = Instance.new("Frame", btn)
	indicator.Name             = "ActiveIndicator"
	indicator.Size             = UDim2.new(0, 3, 0.6, 0)
	indicator.Position         = UDim2.new(0, -1, 0.2, 0)
	indicator.BackgroundColor3 = Theme.Accent
	indicator.BorderSizePixel  = 0
	indicator.BackgroundTransparency = 1
	Instance.new("UICorner", indicator).CornerRadius = UDim.new(1, 0)

	local stroke = Instance.new("UIStroke", btn)
	stroke.Color       = Theme.Accent
	stroke.Thickness   = 1
	stroke.Transparency = 1

	btn.MouseEnter:Connect(function()
		local isActive = (btn.TextColor3 == Theme.AccentGlow)
		if not isActive then
			TweenService:Create(btn, TweenInfo.new(0.12, Enum.EasingStyle.Quint), { BackgroundColor3 = Theme.NavHover, TextColor3 = Theme.Text }):Play()
		end
	end)
	btn.MouseLeave:Connect(function()
		local isActive = (btn.TextColor3 == Theme.AccentGlow)
		if not isActive then
			TweenService:Create(btn, TweenInfo.new(0.12, Enum.EasingStyle.Quint), { BackgroundColor3 = Theme.SurfaceAlt, TextColor3 = Theme.TextMuted }):Play()
		end
	end)
	btn.MouseButton1Click:Connect(function()
		TweenService:Create(btn, TweenInfo.new(0.08), { Size = UDim2.new(1, -30, 0, 42) }):Play()
		task.delay(0.08, function()
			TweenService:Create(btn, TweenInfo.new(0.15, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = UDim2.new(1, -24, 0, 44) }):Play()
		end)
		func()
	end)
	NavButtons[name] = btn
end

-- Nav order: USER → VISUALS → COMMANDS → PLAYERS → MISC → SCRIPTHUB → SETTINGS
AddNav("USER",      "", 50,  ShowUser)
AddNav("VISUALS",   "", 106, ShowVisuals)
AddNav("COMMANDS",  "", 162, ShowCommands)
AddNav("PLAYERS",   "", 218, ShowPlayers)
AddNav("MISC",      "", 274, ShowMisc)
AddNav("SCRIPTHUB", "", 330, ShowScriptHub)
AddNav("SETTINGS",  "", 386, ShowSettings)

local div = Instance.new("Frame", Sidebar)
div.Size             = UDim2.new(1, -24, 0, 1)
div.Position         = UDim2.new(0, 12, 0, 442)
div.BackgroundColor3 = Theme.Border
div.BorderSizePixel  = 0

-- =============================================
-- KEYBIND LISTENER
-- =============================================
UserInputService.InputBegan:Connect(function(input)
	if bindingKey then
		if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode ~= Enum.KeyCode.Unknown then
			UpdateMinimizeShortcut(input.KeyCode)
		end
		bindingKey = false
		return
	end
	if input.KeyCode == MinimizeShortcut then
		ToggleMinimize()
	end
end)

-- Respawn safety
LocalPlayer.CharacterAdded:Connect(function(char)
	Flags.Fly      = false
	Flags.Noclip   = false
	Flags.Headsit  = false
	Flags.InfJump  = false
	fakeLagSavedPos = nil
	fakeLagTimer    = 0
	if char then
		local hum = char:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.WalkSpeed = Flags.WalkSpeed
		end
	end
end)

ShowVisuals()