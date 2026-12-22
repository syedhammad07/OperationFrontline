--!strict
-- Map 2 (tests/lib/MapChecks.luau says what is checked).

local MapChecks = require("./lib/MapChecks")
local T = require("./lib/TestKit")

MapChecks.run(2, 2)

return T.finish()
