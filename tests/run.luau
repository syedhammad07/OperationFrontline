--!strict
-- Runs every tests/*.spec.luau file in its own Lune process.
-- Usage (from the project root): lune run tests/run
-- Exits non-zero if any spec fails, so it can gate commits and CI.

local fs = require("@lune/fs")
local process = require("@lune/process")

local specs: { string } = {}
for _, name in fs.readDir("tests") do
	if string.match(name, "%.spec%.luau$") then
		table.insert(specs, name)
	end
end
table.sort(specs)

local failed = 0
for _, name in specs do
	print(`\n== {name}`)
	local result = process.exec("lune", { "run", `tests/{name}` }, { stdio = "inherit" })
	if not result.ok then
		failed += 1
	end
end

print(`\n{#specs} spec file(s), {failed} failed`)
process.exit(if failed > 0 then 1 else 0)
