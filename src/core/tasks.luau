-- language: luau, file: src/core/tasks.luau, runtime: Roblox, target: task runner with identity preserve + jittered spawn
local State = require("@s/state")
local list: { [string]: thread? } = {}

local function Cancel(name: string)
	local t = list[name]
	if t then
		pcall(task.cancel, t)
		list[name] = nil
	end
end

local function Add<R...>(name: string, fn: () -> R...)
	Cancel(name)

	local t = coroutine.create(function()
		local identity = getthreadidentity()
		task.wait(math.random() * 0.015) -- micro jitter on start

		local ok, err = xpcall(function()
			fn()
			return nil
		end, function(message)
			return debug.traceback(tostring(message), 2)
		end)

		setthreadidentity(identity)

		if list[name] == coroutine.running() then
			list[name] = nil
		end

		if not ok then
			local notify = assert(State.Notify)
			notify(`Task Failed`, `{name}: {err}`, { Type = "error", Persistent = true })
		end
	end)

	list[name] = t
	task.spawn(t)
end

local function Get(name: string): thread?
	return list[name]
end

local function CancelAll()
	for name in list do
		Cancel(name)
	end
end

return {
	Add = Add,
	Get = Get,
	Cancel = Cancel,
	CancelAll = CancelAll,
}
