--!strict
-- Token-bucket rate limiter, one bucket per key (normally a player's UserId).
-- GDD, Security: each player has a budget per remote, refilled over time;
-- going over drops the call, and repeat abuse is counted so it can be logged.
-- The limiter owns its buckets; callers only pass keys and the current time.

local RateLimiter = {}

export type Params = {
	read capacity: number, -- largest burst allowed
	read refillPerSecond: number,
}

type Bucket = {
	tokens: number,
	updatedAt: number,
	refusals: number,
}

export type Limiter = {
	params: Params,
	buckets: { [string]: Bucket },
}

function RateLimiter.new(params: Params): Limiter
	assert(params.capacity >= 1, "capacity must be at least 1")
	assert(params.refillPerSecond > 0, "refillPerSecond must be positive")
	return { params = table.freeze(table.clone(params)), buckets = {} }
end

-- Returns true and spends a token if the key is within budget at time `now`.
function RateLimiter.tryConsume(limiter: Limiter, key: string, now: number): boolean
	local params = limiter.params
	local bucket = limiter.buckets[key]
	if not bucket then
		bucket = { tokens = params.capacity, updatedAt = now, refusals = 0 }
		limiter.buckets[key] = bucket
	end

	-- A clock that steps backwards must not mint tokens.
	local elapsed = math.max(0, now - bucket.updatedAt)
	bucket.tokens = math.min(params.capacity, bucket.tokens + elapsed * params.refillPerSecond)
	bucket.updatedAt = math.max(bucket.updatedAt, now)

	if bucket.tokens >= 1 then
		bucket.tokens -= 1
		return true
	end
	bucket.refusals += 1
	return false
end

function RateLimiter.refusals(limiter: Limiter, key: string): number
	local bucket = limiter.buckets[key]
	return if bucket then bucket.refusals else 0
end

function RateLimiter.forget(limiter: Limiter, key: string)
	limiter.buckets[key] = nil
end

return RateLimiter
