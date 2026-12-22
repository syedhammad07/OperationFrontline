--!strict
-- "+100 ENEMY DOWN" beside the crosshair: what each kill, headshot and assist
-- is worth, as it happens. Display only. The XP itself is paid by the server
-- when the match ends, from its own count.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)
local Xp = require(ReplicatedStorage.Shared.Progression.Xp)

local UiKit = require(script.Parent.UiKit)

local XpPops = {}

local SHOW_SECONDS = 1.6
local FADE_SECONDS = 0.4
local LINES = 4
local OBJECTIVE_TEXT: { [string]: string } = {
	ZoneCaptured = "ZONE TAKEN",
	ZoneLost = "ZONE CLEARED",
	FlagTaken = "FLAG TAKEN",
	FlagReturned = "FLAG RETURNED",
	FlagCaptured = "FLAG CAPTURED",
}

type Pop = { amount: number, text: string, untilAt: number }

local player = Players.LocalPlayer
local label: TextLabel
local pops: { Pop } = {}
local running = false

local function draw()
	local now = os.clock()
	while pops[1] and pops[1].untilAt <= now do
		table.remove(pops, 1)
	end
	local lines = {}
	for _, pop in pops do
		table.insert(lines, `<b>+{pop.amount}</b>  <font size="13">{pop.text}</font>`)
	end
	label.Text = table.concat(lines, "\n")
	local last = pops[#pops]
	label.TextTransparency = if last then math.clamp(1 - (last.untilAt - now) / FADE_SECONDS, 0, 1) else 1
	label.Visible = not UiKit.menuOpen()
end

function XpPops.show(amount: number, text: string)
	table.insert(pops, { amount = amount, text = text, untilAt = os.clock() + SHOW_SECONDS })
	if #pops > LINES then
		table.remove(pops, 1)
	end
	if running then
		return
	end
	running = true
	task.spawn(function()
		while #pops > 0 do
			draw()
			task.wait()
		end
		label.Visible = false
		running = false
	end)
end

-- Assists arrive as a count in the match's table of players.
local function watchAssists(row: Instance)
	local seen = row:GetAttribute("Assists")
	row:GetAttributeChangedSignal("Assists"):Connect(function()
		local count = row:GetAttribute("Assists")
		if typeof(count) == "number" and typeof(seen) == "number" and count > seen then
			XpPops.show(Xp.RULES.assist * (count - seen), "ASSIST")
		end
		seen = count
	end)
end

function XpPops.start()
	local gui = UiKit.screen("XpPops", 7)
	label = UiKit.text(
		gui,
		"Pops",
		UDim2.fromOffset(260, 90),
		UDim2.new(0.5, 48, 0.5, 26),
		17,
		Enum.TextXAlignment.Left
	)
	label.TextYAlignment = Enum.TextYAlignment.Top
	label.Visible = false
	UiKit.accented(label, "TextColor3")
	task.spawn(function()
		local match = UiKit.matchFolder()
		if not match then
			return -- test range: nothing earns XP
		end
		Remotes.event("KillFeed").OnClientEvent:Connect(function(...: unknown)
			local headshot, killerId, victimId = select(6, ...), select(9, ...), select(10, ...)
			local mine = killerId == player.UserId and victimId ~= player.UserId
			if mine and match:GetAttribute("Phase") == "Live" then
				XpPops.show(Xp.RULES.kill, "ENEMY DOWN")
				if headshot == true then
					XpPops.show(Xp.RULES.headshot, "HEADSHOT")
				end
			end
		end)
		Remotes.event("Objective").OnClientEvent:Connect(function(kind: unknown, _team, _zone, who: unknown)
			local worth = OBJECTIVE_TEXT[tostring(kind)]
			if worth and typeof(who) == "table" and table.find(who :: { number }, player.UserId) then
				XpPops.show((Xp.OBJECTIVES :: { [string]: number })[tostring(kind)], worth)
			end
		end)
		local roster = match:WaitForChild("Roster")
		local id = `p{player.UserId}`
		local row = roster:FindFirstChild(id)
		if row then
			watchAssists(row)
		end
		roster.ChildAdded:Connect(function(added)
			if added.Name == id then
				watchAssists(added)
			end
		end)
	end)
end

return XpPops
