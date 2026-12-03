--[[
	AutoUIScale tests for the scale maths. Run from the Roblox Studio command bar
	with AutoUIScale (ModuleScript) in ReplicatedStorage.
	Prints "AutoUIScale: N passed, 0 failed".
]]

local AutoUIScale = require(game:GetService("ReplicatedStorage"):WaitForChild("AutoUIScale"))
local compute = AutoUIScale.computeScale

local passed, failed = 0, 0
local function test(name: string, fn: () -> ())
	local ok, err = pcall(fn)
	if ok then
		passed += 1
	else
		failed += 1
		warn("FAIL " .. name .. ": " .. tostring(err))
	end
end
local function near(a: number, b: number)
	assert(math.abs(a - b) < 1e-4, `expected {b}, got {a}`)
end

local cfg = { designResolution = Vector2.new(1920, 1080), min = 0.3, max = 2, mode = "fit" }

test("design resolution is 1", function()
	near(compute(Vector2.new(1920, 1080), cfg), 1)
end)

test("phone landscape scales down", function()
	-- iPhone 14 landscape-ish viewport
	near(compute(Vector2.new(844, 390), cfg), 390 / 1080)
end)

test("fit uses the smaller axis", function()
	near(compute(Vector2.new(3840, 1080), cfg), 1)
	near(compute(Vector2.new(960, 1080), cfg), 0.5)
end)

test("width and height modes", function()
	near(compute(Vector2.new(960, 2160), { designResolution = cfg.designResolution, min = 0.1, max = 3, mode = "width" }), 0.5)
	near(compute(Vector2.new(960, 2160), { designResolution = cfg.designResolution, min = 0.1, max = 3, mode = "height" }), 2)
end)

test("clamped to min and max", function()
	near(compute(Vector2.new(100, 100), cfg), 0.3)
	near(compute(Vector2.new(7680, 4320), cfg), 2)
end)

test("zero viewport is safe", function()
	near(compute(Vector2.new(0, 0), cfg), 1)
end)

print(`AutoUIScale: {passed} passed, {failed} failed`)
return failed
