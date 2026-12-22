--!strict
-- Map 6 (tests/lib/MapChecks.luau says what is checked).

local MapChecks = require("./lib/MapChecks")
local T = require("./lib/TestKit")

MapChecks.run(6, 6)

return T.finish()
