--!strict
-- Music tracks (docs/M6_DESIGN.md, Settings). Free tracks from Roblox's
-- licensed partner libraries (APM and DistroKid), usable in any experience.
-- Each id was loaded in Studio on 2026-12-19 (AudioPlayer.IsReady, length
-- checked) before it went in this list.

local Music = {}

export type Track = {
	read id: string,
	read name: string,
	read asset: string,
	read seconds: number,
}

local function track(id: string, name: string, assetId: number, seconds: number): Track
	return table.freeze({ id = id, name = name, asset = `rbxassetid://{assetId}`, seconds = seconds })
end

Music.TRACKS = table.freeze({
	track("Exfiltrate", "Exfiltrate", 139980780754211, 149),
	track("GhostProtocol", "Ghost Protocol", 140658568629873, 147),
	track("SeekAndDestroy", "Seek & Destroy", 1845149698, 143),
	track("IntenseChase", "Intense Chase", 1848090337, 107),
	track("RunningFaster", "Running Faster", 1847683499, 138),
	track("Meltdown", "Meltdown", 1845092181, 86),
})

Music.DEFAULT = "Exfiltrate"

function Music.get(id: string): Track?
	for _, entry in Music.TRACKS do
		if entry.id == id then
			return entry
		end
	end
	return nil
end

-- The track after `id`, wrapping round; used to play the list in order.
function Music.after(id: string): Track
	for index, entry in Music.TRACKS do
		if entry.id == id then
			return Music.TRACKS[index % #Music.TRACKS + 1]
		end
	end
	return Music.TRACKS[1]
end

return Music
