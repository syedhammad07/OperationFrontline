--!strict
-- One command that runs every automated check. Run from the project root:
--   lune run scripts/check
-- Exits non-zero on the first failing step, so it can gate commits and CI.

local fs = require("@lune/fs")
local process = require("@lune/process")

-- build/ is gitignored, so a fresh clone does not have it and rojo will not create it.
if not fs.isDir("build") then
	fs.writeDir("build")
end

type Step = { name: string, program: string, args: { string } }

local steps: { Step } = {
	{ name = "format (stylua)", program = "stylua", args = { "--check", "src", "tests", "scripts" } },
	{ name = "lint (selene)", program = "selene", args = { "src" } },
	-- The sourcemap tells luau-lsp where each file lives in the DataModel; it is
	-- generated output (gitignored), so it is rebuilt on every run.
	{
		name = "sourcemap (rojo)",
		program = "rojo",
		args = { "sourcemap", "default.project.json", "-o", "sourcemap.json" },
	},
	-- types/roblox.d.luau is luau-lsp 1.71.0's "None" security definitions:
	-- the APIs a game script may call. Re-download it when luau-lsp is upgraded.
	{
		name = "types (luau-lsp, all of src)",
		program = "luau-lsp",
		args = {
			"analyze",
			"--platform=roblox",
			"--definitions=types/roblox.d.luau",
			"--sourcemap=sourcemap.json",
			"src",
		},
	},
	{ name = "unit tests (lune)", program = "lune", args = { "run", "tests/run" } },
	{
		name = "attachment table is current",
		program = "lune",
		args = { "run", "scripts/attachment-table", "--check" },
	},
	{
		name = "build (rojo)",
		program = "rojo",
		args = { "build", "default.project.json", "-o", "build/OperationFrontline.rbxl" },
	},
}

for _, step in steps do
	print(`\n>> {step.name}`)
	local result = process.exec(step.program, step.args, { stdio = "inherit" })
	if not result.ok then
		print(`\nFAILED: {step.name}`)
		process.exit(1)
	end
end

print("\nAll checks passed.")
