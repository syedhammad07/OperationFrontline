--!strict
-- Minimal test kit for pure-Luau modules, run outside Studio with Lune.
-- Each spec file is its own Lune script and ends with `return T.finish()`,
-- which prints a summary and exits non-zero if anything failed.

local process = require("@lune/process")

local TestKit = {}

local currentSuite = ""
local passed = 0
local failures: { string } = {}

local function fail(message: string)
	error(message, 3)
end

function TestKit.describe(name: string, body: () -> ())
	currentSuite = name
	body()
	currentSuite = ""
end

function TestKit.it(name: string, body: () -> ())
	local ok, err = pcall(body)
	local label = `{currentSuite} > {name}`
	if ok then
		passed += 1
		print(`  PASS  {label}`)
	else
		table.insert(failures, `{label}\n        {err}`)
		print(`  FAIL  {label}\n        {err}`)
	end
end

function TestKit.equal(actual: any, expected: any)
	if actual ~= expected then
		fail(`expected {tostring(expected)}, got {tostring(actual)}`)
	end
end

function TestKit.near(actual: number, expected: number, tolerance: number)
	if math.abs(actual - expected) > tolerance then
		fail(`expected {expected} (within {tolerance}), got {actual}`)
	end
end

function TestKit.throws(body: () -> ())
	local ok = pcall(body)
	if ok then
		fail("expected an error, but none was raised")
	end
end

function TestKit.finish(): nil
	print(`\n{passed} passed, {#failures} failed`)
	process.exit(if #failures > 0 then 1 else 0)
	return nil
end

return TestKit
