--[[
	AutoUIScale — make every ScreenGui fit phones, tablets, PCs and consoles.
	https://github.com/PROROBLOX43/auto-ui-scale  ·  MIT License

	You design your UI once, at one resolution (e.g. 1920x1080 in the Studio
	emulator). AutoUIScale adds a UIScale to every ScreenGui in PlayerGui and keeps
	it updated as the screen size changes, so the UI shrinks on phones and grows on
	big monitors without you touching a single frame.

	Usage (LocalScript in StarterPlayerScripts):
		local AutoUIScale = require(game.ReplicatedStorage.AutoUIScale)
		AutoUIScale.start()                       -- sensible defaults
		-- or
		AutoUIScale.start({ designResolution = Vector2.new(1280, 720), min = 0.4, max = 1.5 })

	Per-GUI control with attributes on the ScreenGui:
		AutoUIScale_Ignore   (bool)    skip this ScreenGui
		AutoUIScale_Multiplier (number) extra factor for this ScreenGui only, e.g. 1.2
]]

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

export type Config = {
	designResolution: Vector2?,
	min: number?,
	max: number?,
	mode: ("fit" | "width" | "height")?,
	touchMultiplier: number?,
	consoleMultiplier: number?,
	ignoreGuiInset: boolean?,
}

local AutoUIScale = {}

local DEFAULTS = {
	designResolution = Vector2.new(1920, 1080),
	min = 0.35,
	max = 1.25,
	mode = "fit",
	touchMultiplier = 1.15, -- phone UIs need slightly bigger buttons than a straight scale-down
	consoleMultiplier = 1.0,
	ignoreGuiInset = false,
}

local SCALE_NAME = "AutoUIScale"

local config = table.clone(DEFAULTS)
local running = false
local connections: { RBXScriptConnection } = {}
local currentScale = 1
local changedCallbacks: { (number) -> () } = {}

--[[
	Pure maths: the scale for a given viewport. Exposed for testing and for
	custom use (e.g. scaling a SurfaceGui or a BillboardGui yourself).
]]
function AutoUIScale.computeScale(viewport: Vector2, cfg: Config?): number
	local c = cfg or config
	local design = c.designResolution or DEFAULTS.designResolution
	if viewport.X <= 0 or viewport.Y <= 0 then
		return 1
	end
	local sx = viewport.X / design.X
	local sy = viewport.Y / design.Y
	local mode = c.mode or "fit"
	local s
	if mode == "width" then
		s = sx
	elseif mode == "height" then
		s = sy
	else
		s = math.min(sx, sy)
	end
	return math.clamp(s, c.min or DEFAULTS.min, c.max or DEFAULTS.max)
end

local function deviceMultiplier(): number
	if GuiService:IsTenFootInterface() then
		return config.consoleMultiplier
	end
	if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then
		return config.touchMultiplier
	end
	return 1
end

local function viewportSize(): Vector2
	local camera = workspace.CurrentCamera
	local size = camera and camera.ViewportSize or Vector2.new(1920, 1080)
	if config.ignoreGuiInset then
		return size
	end
	local topLeft, bottomRight = GuiService:GetGuiInset()
	return size - topLeft - bottomRight
end

local function applyTo(gui: Instance)
	if not gui:IsA("ScreenGui") then
		return
	end
	if gui:GetAttribute("AutoUIScale_Ignore") then
		local existing = gui:FindFirstChild(SCALE_NAME)
		if existing then
			existing:Destroy()
		end
		return
	end
	local uiScale = gui:FindFirstChild(SCALE_NAME)
	if not uiScale then
		-- Respect a UIScale the developer already added by hand.
		local manual = gui:FindFirstChildOfClass("UIScale")
		if manual then
			return
		end
		uiScale = Instance.new("UIScale")
		uiScale.Name = SCALE_NAME
		uiScale.Parent = gui
	end
	local multiplier = gui:GetAttribute("AutoUIScale_Multiplier")
	if type(multiplier) ~= "number" then
		multiplier = 1
	end
	;(uiScale :: UIScale).Scale = currentScale * multiplier
end

local function refreshAll()
	local player = Players.LocalPlayer
	local playerGui = player and player:FindFirstChildOfClass("PlayerGui")
	local newScale = AutoUIScale.computeScale(viewportSize()) * deviceMultiplier()
	newScale = math.clamp(newScale, config.min, config.max)
	local changed = math.abs(newScale - currentScale) > 1e-3
	currentScale = newScale
	if playerGui then
		for _, gui in playerGui:GetChildren() do
			applyTo(gui)
		end
	end
	if changed then
		for _, cb in changedCallbacks do
			task.spawn(cb, currentScale)
		end
	end
end

local function watchCamera(camera: Camera?)
	if camera then
		table.insert(connections, camera:GetPropertyChangedSignal("ViewportSize"):Connect(refreshAll))
	end
end

function AutoUIScale.start(userConfig: Config?)
	assert(game:GetService("RunService"):IsClient(), "AutoUIScale.start must be called from a LocalScript")
	if running then
		AutoUIScale.stop()
	end
	config = table.clone(DEFAULTS)
	for key, value in (userConfig or {}) :: any do
		assert(DEFAULTS[key] ~= nil, "AutoUIScale: unknown option '" .. tostring(key) .. "'")
		config[key] = value
	end
	running = true

	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")

	table.insert(connections, playerGui.ChildAdded:Connect(function(child)
		if child:IsA("ScreenGui") then
			applyTo(child)
			table.insert(connections, child.AttributeChanged:Connect(function()
				applyTo(child)
			end))
		end
	end))
	for _, gui in playerGui:GetChildren() do
		if gui:IsA("ScreenGui") then
			table.insert(connections, gui.AttributeChanged:Connect(function()
				applyTo(gui)
			end))
		end
	end

	watchCamera(workspace.CurrentCamera)
	table.insert(connections, workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		watchCamera(workspace.CurrentCamera)
		refreshAll()
	end))
	table.insert(connections, UserInputService.LastInputTypeChanged:Connect(refreshAll))

	refreshAll()
end

function AutoUIScale.stop()
	running = false
	for _, c in connections do
		c:Disconnect()
	end
	table.clear(connections)
end

-- The scale currently applied (before per-GUI multipliers).
function AutoUIScale.getScale(): number
	return currentScale
end

-- Called with the new scale whenever it changes. Returns a function that unsubscribes.
function AutoUIScale.onChanged(callback: (number) -> ()): () -> ()
	table.insert(changedCallbacks, callback)
	return function()
		local i = table.find(changedCallbacks, callback)
		if i then
			table.remove(changedCallbacks, i)
		end
	end
end

-- Force a re-apply, e.g. after you change attributes in bulk.
AutoUIScale.refresh = refreshAll

return AutoUIScale
