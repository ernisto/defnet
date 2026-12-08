-- InstanceHandle stand-in: instances ship as a unique CollectionService tag,
-- so the client can find them, or wait for them to replicate
local CollectionService = game:GetService 'CollectionService'

-- defs
export type handle = string

-- vars
local tags: { [Instance]: handle } = setmetatable({}, { __mode = 'k' }) :: any
local next_tag = 0

-- functions
local function new(instance: Instance): handle
	local cached = tags[instance]
	if cached then return cached end

	next_tag += 1
	local tag = `defnet:{next_tag}`
	tags[instance] = tag
	CollectionService:AddTag(instance, tag)
	return tag
end

-- unknowns never hold strings (codec serializes them), so a string is always a handle
local function is(value: any): boolean
	return type(value) == 'string'
end

local function get(handle: handle): Instance?
	return CollectionService:GetTagged(handle)[1]
end

local function wait(handle: handle, timeout: number): Instance?
	local thread = coroutine.running()
	local conn = CollectionService:GetInstanceAddedSignal(handle):Once(function(instance: Instance)
		task.spawn(thread, instance)
	end)
	local timer = task.delay(timeout, task.spawn, thread, nil)

	local instance = coroutine.yield()
	conn:Disconnect()
	if instance then task.cancel(timer) end
	return instance
end

-- module
return table.freeze {
	new = new,
	is = is,
	get = get,
	wait = wait,
}
