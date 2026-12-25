--!strict
-- Guns drawn in the menus. `still` is a picture for a card: Roblox draws a
-- ViewportFrame again only when something in it changes, so a list of them
-- costs almost nothing once built. `live` is the big one: it turns slowly,
-- can be dragged round and zoomed, and only runs while its screen is open.
-- Building is spread over frames through `queue`, and everything is thrown
-- away when the screen closes.

local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local GunModel = require(script.Parent.Parent.Weapons.GunModel)

local GunPreview = {}

export type Colors = GunModel.SkinColors
type Bounds = { low: Vector3, high: Vector3 }
export type Live = {
	frame: ViewportFrame,
	show: (id: string, attachments: { string }, colors: Colors?) -> (),
	focus: (slot: string?) -> (),
	start: () -> (),
	stop: () -> (),
}

local FIELD_OF_VIEW = 22 -- narrow, so long guns are not stretched
local HALF = math.tan(math.rad(FIELD_OF_VIEW / 2))
local SIDE = math.pi / 2 -- seen from its right, muzzle to the right
local CARD_YAW, CARD_PITCH = SIDE - 0.18, -0.12
local LIVE_YAW, LIVE_PITCH = SIDE - 0.3, -0.16
local SWAY, SWAY_SPEED = 0.5, 0.45
local DRAG_SPEED = 0.009
local MAX_PITCH = 1.2
local FOLLOW = 7 -- how quickly the camera settles, per second
local SLOT_ZOOM = 1.2
local SLOT_PULL = 0.4 -- how far the view moves towards the slot
local MIN_ZOOM, MAX_ZOOM = 0.8, 2.4
local KEY_LIGHT = Vector3.new(0.35, -0.9, -0.75) -- relative to the camera
-- Where each slot is along the gun, as a share of its length from the muzzle,
-- and how high (0 bottom, 1 top).
local SLOT_AT: { [string]: Vector2 } = {
	Muzzle = Vector2.new(0.08, 0.6),
	Barrel = Vector2.new(0.24, 0.6),
	Underbarrel = Vector2.new(0.36, 0.4),
	Optic = Vector2.new(0.55, 0.85),
	Magazine = Vector2.new(0.56, 0.3),
	Ammo = Vector2.new(0.56, 0.35),
	Stock = Vector2.new(0.88, 0.5),
}

local function newFrame(parent: Instance, name: string, size: UDim2, position: UDim2): ViewportFrame
	local frame = Instance.new("ViewportFrame")
	frame.Name = name
	frame.Size = size
	frame.Position = position
	frame.BackgroundTransparency = 1
	frame.BorderSizePixel = 0
	frame.Ambient = Color3.fromRGB(205, 208, 214)
	frame.LightColor = Color3.fromRGB(255, 246, 232)
	local camera = Instance.new("Camera")
	camera.FieldOfView = FIELD_OF_VIEW
	camera.Parent = frame
	frame.CurrentCamera = camera
	local sky = Instance.new("Sky") -- gives metal and glass something to reflect
	sky.Parent = frame
	frame.Parent = parent
	return frame
end

local function boundsOf(list: { GunModel.Built }): Bounds
	local low: Vector3, high: Vector3 = Vector3.one * math.huge, Vector3.one * -math.huge
	for _, built in list do
		local at, half = built.part.CFrame, built.part.Size / 2
		local x, y, z = at.RightVector * half.X, at.UpVector * half.Y, at.LookVector * half.Z
		local reach = x:Abs() + y:Abs() + z:Abs()
		low = low:Min(at.Position - reach) :: Vector3
		high = high:Max(at.Position + reach) :: Vector3
	end
	return { low = low, high = high }
end

local function fill(frame: ViewportFrame, list: { GunModel.Built }, colors: Colors?): Model
	GunModel.paint(list, colors)
	local model = Instance.new("Model")
	model.Name = "Gun"
	for _, built in list do
		built.part.Anchored = true
		built.part.Parent = model
	end
	model.Parent = frame
	return model
end

-- How far back the camera must be to fit these bounds, seen from the side.
local function distanceFor(bounds: Bounds, aspect: number, margin: number): number
	local size = bounds.high - bounds.low
	local tall, long = size.Y / 2, math.max(size.Z, size.X) / 2
	return math.max(tall / HALF, long / (HALF * aspect)) * margin + size.X / 2
end

local function aim(frame: ViewportFrame, target: Vector3, yaw: number, pitch: number, distance: number)
	local camera = frame.CurrentCamera
	if not camera then
		return
	end
	local at = CFrame.new(target)
		* CFrame.Angles(0, yaw, 0)
		* CFrame.Angles(pitch, 0, 0)
		* CFrame.new(0, 0, distance)
	camera.CFrame = at
	frame.LightDirection = at:VectorToWorldSpace(KEY_LIGHT)
end

local jobs: { () -> () } = {}
local working = false

-- Runs `job` soon, one a frame, so opening a screen never stalls the game.
function GunPreview.queue(job: () -> ())
	table.insert(jobs, job)
	if working then
		return
	end
	working = true
	task.spawn(function()
		while #jobs > 0 do
			local nextJob = table.remove(jobs, 1) :: () -> ()
			local ok, problem = pcall(nextJob)
			if not ok then
				warn(`[GunPreview] could not draw a preview: {problem}`)
			end
			task.wait()
		end
		working = false
	end)
end

function GunPreview.clearQueue()
	table.clear(jobs)
end

function GunPreview.slot(parent: Instance, name: string, size: UDim2, position: UDim2): ViewportFrame
	return newFrame(parent, name, size, position)
end

-- Draws a picture of these parts into an empty frame, once.
function GunPreview.still(frame: ViewportFrame, list: { GunModel.Built }, aspect: number, colors: Colors?)
	if #list == 0 then
		return
	end
	local bounds = boundsOf(list)
	fill(frame, list, colors)
	aim(frame, bounds.low:Lerp(bounds.high, 0.5), CARD_YAW, CARD_PITCH, distanceFor(bounds, aspect, 1.1))
end

function GunPreview.empty(frame: ViewportFrame)
	local old = frame:FindFirstChild("Gun")
	if old then
		old:Destroy()
	end
end

-- The big preview that turns.
function GunPreview.live(parent: Instance, name: string, size: UDim2, position: UDim2): Live
	local frame = newFrame(parent, name, size, position)
	frame.Active = true
	local bounds: Bounds = { low = -Vector3.one, high = Vector3.one }
	local shownId: string? = nil
	local slot: string? = nil
	local yaw, pitch, clock = LIVE_YAW, LIVE_PITCH, 0
	local turning, dragging = true, false
	local wheel, zoom, wantedZoom = 1, 1, 1
	local target = Vector3.zero
	local connections: { RBXScriptConnection } = {}

	local function wantedTarget(): Vector3
		local middle = bounds.low:Lerp(bounds.high, 0.5)
		local share = slot and SLOT_AT[slot]
		if not share then
			return middle
		end
		local size3 = bounds.high - bounds.low
		local there = bounds.low + Vector3.new(size3.X / 2, size3.Y * share.Y, size3.Z * share.X)
		return middle:Lerp(there, SLOT_PULL)
	end

	local function step(dt: number)
		if turning and not dragging then
			clock += dt
			yaw = LIVE_YAW + math.sin(clock * SWAY_SPEED) * SWAY
		end
		local pace = 1 - math.exp(-dt * FOLLOW)
		wantedZoom = wheel * (if slot then SLOT_ZOOM else 1)
		zoom += (wantedZoom - zoom) * pace
		target = target:Lerp(wantedTarget(), pace)
		local view = frame.AbsoluteSize
		local aspect = view.X / math.max(view.Y, 1)
		aim(frame, target, yaw, pitch, distanceFor(bounds, aspect, 1.12) / zoom)
	end

	local live: Live = {
		frame = frame,
		show = function(id, attachments, colors)
			local fitted = {}
			for _, attachment in attachments do
				fitted[attachment] = true
			end
			GunPreview.empty(frame)
			local list = GunModel.display(id, fitted, true)
			bounds = boundsOf(list)
			fill(frame, list, colors)
			if id ~= shownId then
				shownId = id
				clock, turning, wheel = 0, true, 1
				pitch, target = LIVE_PITCH, wantedTarget()
			end
		end,
		focus = function(wanted)
			slot = wanted
		end,
		start = function()
			if #connections > 0 then
				return
			end
			table.insert(connections, RunService.RenderStepped:Connect(step))
			table.insert(
				connections,
				frame.InputBegan:Connect(function(input)
					if
						input.UserInputType == Enum.UserInputType.MouseButton1
						or input.UserInputType == Enum.UserInputType.Touch
					then
						dragging, turning = true, false
					end
				end)
			)
			table.insert(
				connections,
				frame.InputChanged:Connect(function(input)
					if input.UserInputType == Enum.UserInputType.MouseWheel then
						wheel = math.clamp(wheel * (1 + input.Position.Z * 0.12), MIN_ZOOM, MAX_ZOOM)
					end
				end)
			)
			table.insert(
				connections,
				UserInputService.InputChanged:Connect(function(input)
					if
						dragging
						and (
							input.UserInputType == Enum.UserInputType.MouseMovement
							or input.UserInputType == Enum.UserInputType.Touch
						)
					then
						yaw -= input.Delta.X * DRAG_SPEED
						pitch = math.clamp(pitch - input.Delta.Y * DRAG_SPEED, -MAX_PITCH, MAX_PITCH)
					end
				end)
			)
			table.insert(
				connections,
				UserInputService.InputEnded:Connect(function(input)
					if
						input.UserInputType == Enum.UserInputType.MouseButton1
						or input.UserInputType == Enum.UserInputType.Touch
					then
						dragging = false
					end
				end)
			)
		end,
		stop = function()
			for _, connection in connections do
				connection:Disconnect()
			end
			table.clear(connections)
			dragging = false
			shownId = nil
			GunPreview.empty(frame)
		end,
	}
	return live
end

return GunPreview
