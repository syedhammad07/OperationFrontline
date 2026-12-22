--!strict
-- Map 1 (tests/lib/MapChecks.luau says what is checked).

local MapChecks = require("./lib/MapChecks")
local T = require("./lib/TestKit")

MapChecks.run(1, 1)

return T.finish()
