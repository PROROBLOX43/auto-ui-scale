-- LocalScript in StarterPlayer > StarterPlayerScripts
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local AutoUIScale = require(ReplicatedStorage:WaitForChild("AutoUIScale"))

AutoUIScale.start({
	designResolution = Vector2.new(1920, 1080), -- the size you built your UI at
	min = 0.35, -- never smaller than this (keeps text readable on tiny phones)
	max = 1.25, -- never bigger than this (stops UI ballooning on 4K screens)
	touchMultiplier = 1.15, -- phones/tablets get slightly bigger buttons
})

-- Optional: react to scale changes, e.g. to adjust a custom camera or 3D UI.
AutoUIScale.onChanged(function(scale)
	print("UI scale is now", scale)
end)
