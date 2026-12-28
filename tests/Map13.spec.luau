--!strict
-- Map 13 (tests/lib/MapChecks.luau says what is checked).

local MapChecks = require("./lib/MapChecks")
local T = require("./lib/TestKit")

MapChecks.run(13, 13)

return T.finish()
