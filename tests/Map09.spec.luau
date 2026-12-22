--!strict
-- Map 9 (tests/lib/MapChecks.luau says what is checked).

local MapChecks = require("./lib/MapChecks")
local T = require("./lib/TestKit")

MapChecks.run(9, 9)

return T.finish()
