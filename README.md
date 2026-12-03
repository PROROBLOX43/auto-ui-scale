# AutoUIScale

**Build your Roblox UI once. It fits phones, tablets, PCs and consoles automatically.**

The most common complaint in Roblox games with custom UI: *"the buttons cover my whole screen on mobile."* That happens when UI is built at one screen size with `Offset` values and never scaled. AutoUIScale fixes it with one line — no rebuilding frames, no switching everything to `Scale`.

```lua
-- LocalScript in StarterPlayerScripts
require(game.ReplicatedStorage.AutoUIScale).start()
```

That's it. Every `ScreenGui` in `PlayerGui` — including ones added later — gets a `UIScale` that tracks the player's screen.

## How it works

1. You design at one resolution (default **1920×1080** — set the Studio device emulator to that).
2. AutoUIScale compares the player's viewport to it and picks a scale (`fit` uses the smaller ratio, so nothing goes off-screen).
3. The scale is clamped (`min` / `max`) so text stays readable on tiny phones and doesn't balloon on 4K monitors.
4. Touch-only devices get a small boost (`touchMultiplier`, default `1.15`) because fingers need bigger targets than mouse cursors.
5. It updates live when the window is resized, the phone is rotated, or the camera changes.

| Device (viewport, before top-bar inset) | Scale |
|---|---|
| 1920×1080 PC | 1.00 |
| 1366×768 laptop | 0.71 |
| iPad 1024×768 (touch) | 0.61 |
| iPhone landscape 844×390 (touch) | 0.42 |
| 4K 3840×2160 | 1.25 (clamped) |

## Install

Create a **ModuleScript** named `AutoUIScale` in `ReplicatedStorage` and paste in [`src/AutoUIScale.luau`](src/AutoUIScale.luau). Then add the LocalScript from [`examples/StartAutoUIScale.client.luau`](examples/StartAutoUIScale.client.luau) to `StarterPlayerScripts`.

## Options

```lua
AutoUIScale.start({
	designResolution = Vector2.new(1920, 1080),
	min = 0.35,
	max = 1.25,
	mode = "fit",            -- "fit" | "width" | "height"
	touchMultiplier = 1.15,
	consoleMultiplier = 1.0,
	ignoreGuiInset = false,  -- true if your ScreenGuis use IgnoreGuiInset
})
```

## Per-GUI control

Set attributes on a `ScreenGui`:

| Attribute | Type | Effect |
|---|---|---|
| `AutoUIScale_Ignore` | bool | Skip this GUI (e.g. a full-screen loading screen built with Scale) |
| `AutoUIScale_Multiplier` | number | Extra factor for this GUI only, e.g. `1.2` for a bigger mobile jump button |

A `ScreenGui` that already has a hand-made `UIScale` is left alone.

## API

| Function | Description |
|---|---|
| `start(config?)` | Start scaling (call again to change config) |
| `stop()` | Stop listening (UIScales stay as they are) |
| `getScale()` | Current scale |
| `onChanged(fn)` | Called with the new scale; returns an unsubscribe function |
| `refresh()` | Re-apply now |
| `computeScale(viewport, config?)` | The pure maths, for your own SurfaceGuis/BillboardGuis |

## Tips

- Build with **AnchorPoint** set on corner-anchored frames (`0,1` for bottom-left, etc.) so they stay in their corners when scaled.
- Keep `UIAspectRatioConstraint` on square buttons/icons.
- Test with the Studio **Device emulator** on a phone preset before publishing.

## Tests

With the module in `ReplicatedStorage`, run [`tests/AutoUIScale.spec.luau`](tests/AutoUIScale.spec.luau) from the command bar.

## License

MIT © QuartzGamesStudios
