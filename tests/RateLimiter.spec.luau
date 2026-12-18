--!strict
-- Per-player token bucket for remotes (GDD, Security: rate limiting).

local RateLimiter = require("../src/shared/Net/RateLimiter")
local T = require("./lib/TestKit")

T.describe("RateLimiter", function()
	T.it("allows a burst up to capacity, then refuses", function()
		local limiter = RateLimiter.new({ capacity = 3, refillPerSecond = 1 })
		local now = 100
		T.equal(RateLimiter.tryConsume(limiter, "p1", now), true)
		T.equal(RateLimiter.tryConsume(limiter, "p1", now), true)
		T.equal(RateLimiter.tryConsume(limiter, "p1", now), true)
		T.equal(RateLimiter.tryConsume(limiter, "p1", now), false)
	end)

	T.it("refills over time, never above capacity", function()
		local limiter = RateLimiter.new({ capacity = 2, refillPerSecond = 4 })
		RateLimiter.tryConsume(limiter, "p1", 0)
		RateLimiter.tryConsume(limiter, "p1", 0)
		T.equal(RateLimiter.tryConsume(limiter, "p1", 0.1), false)
		T.equal(RateLimiter.tryConsume(limiter, "p1", 0.25), true)
		T.equal(RateLimiter.tryConsume(limiter, "p1", 100), true)
		T.equal(RateLimiter.tryConsume(limiter, "p1", 100), true)
		T.equal(RateLimiter.tryConsume(limiter, "p1", 100), false)
	end)

	T.it("keeps a separate budget for each player", function()
		local limiter = RateLimiter.new({ capacity = 1, refillPerSecond = 1 })
		T.equal(RateLimiter.tryConsume(limiter, "p1", 0), true)
		T.equal(RateLimiter.tryConsume(limiter, "p2", 0), true)
		T.equal(RateLimiter.tryConsume(limiter, "p1", 0), false)
	end)

	T.it("counts refusals so repeat abuse can be logged", function()
		local limiter = RateLimiter.new({ capacity = 1, refillPerSecond = 0.001 })
		RateLimiter.tryConsume(limiter, "p1", 0)
		RateLimiter.tryConsume(limiter, "p1", 0)
		RateLimiter.tryConsume(limiter, "p1", 0)
		T.equal(RateLimiter.refusals(limiter, "p1"), 2)
	end)

	T.it("forgets a player who leaves", function()
		local limiter = RateLimiter.new({ capacity = 1, refillPerSecond = 0.001 })
		RateLimiter.tryConsume(limiter, "p1", 0)
		RateLimiter.forget(limiter, "p1")
		T.equal(RateLimiter.tryConsume(limiter, "p1", 0), true)
	end)

	T.it("does not let a clock that goes backwards create tokens", function()
		local limiter = RateLimiter.new({ capacity = 1, refillPerSecond = 1 })
		RateLimiter.tryConsume(limiter, "p1", 10)
		T.equal(RateLimiter.tryConsume(limiter, "p1", 5), false)
	end)
end)

return T.finish()
