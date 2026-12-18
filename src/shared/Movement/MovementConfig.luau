--!strict
-- Movement numbers from the GDD movement table (studs and seconds). These are
-- starting values for grey-box tuning. Values marked "placeholder" are not in
-- the GDD and were chosen for M1; tune them in playtests.

-- Read-only: the table below is frozen.
export type Config = {
	read walkSpeed: number,
	read crouchSpeed: number,
	read sprintSpeed: number,
	read tacticalSprintSpeed: number,
	read tacticalSprintDuration: number,
	read tacticalSprintRecharge: number,
	read tacticalSprintToFireMultiplier: number,
	read doubleTapWindow: number,
	read sprintMinInput: number,
	read slideStartSpeed: number,
	read slideEndSpeed: number,
	read slideDuration: number,
	read slideCooldown: number,
	read slideFireWindow: number,
	read jumpHeight: number,
	read jumpCooldown: number,
	read landingSlowDuration: number,
	read landingSlowMultiplier: number,
	read speedBlendSeconds: number,
	read groundGraceSeconds: number,
}

local config: Config = {
	walkSpeed = 16,
	crouchSpeed = 8,
	sprintSpeed = 22,
	tacticalSprintSpeed = 26,
	tacticalSprintDuration = 3,
	tacticalSprintRecharge = 6,
	tacticalSprintToFireMultiplier = 1.5, -- placeholder: GDD says "longer"
	doubleTapWindow = 0.3, -- placeholder
	sprintMinInput = 0.5, -- placeholder: share of full stick needed to sprint
	slideStartSpeed = 30,
	slideEndSpeed = 14,
	slideDuration = 0.7,
	slideCooldown = 1,
	slideFireWindow = 0.3,
	jumpHeight = 3.5,
	jumpCooldown = 0.4,
	landingSlowDuration = 0.25,
	landingSlowMultiplier = 0.6, -- placeholder
	-- Brief 'not grounded' readings (ramps, small steps) shorter than this are
	-- ignored, unless the player jumped. Placeholder.
	groundGraceSeconds = 0.1,
	speedBlendSeconds = 0.15, -- GDD: transitions blend over 0.1–0.2 s
}

return table.freeze(config)
