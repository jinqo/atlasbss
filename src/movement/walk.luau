-- language: luau, file: src/movement/walk.luau, runtime: Roblox, target: humanized WalkTo / WalkRoute with variable timing and micro-corrections
local State = require("@s/state")
local Context = State.Context

local Services = require("@s/services")
local UserInputService = Services.UserInputService
local Heartbeat = Services.RunService.Heartbeat
local PreRender = Services.RunService.PreRender

local function InAir(character: Model, humanoid: Humanoid): boolean
	if humanoid.Jump then
		return true
	end

	local state = humanoid:GetState()
	return state == Enum.HumanoidStateType.Freefall
		or state == Enum.HumanoidStateType.Landed
		or character:FindFirstChild("Glider") ~= nil
end

local function HorizontalDistanceSquared(from: Vector3, to: Vector3): number
	local dx, dz = to.X - from.X, to.Z - from.Z
	return dx * dx + dz * dz
end

local function Stopped(humanoid: Humanoid): boolean
	return humanoid.Health == 0 or Context.Cancelled == true
end

local function Jump()
	local disabled: { ConnectionGarbage? } = {}
	for _, v in getconnections(UserInputService.JumpRequest) do
		table.insert(disabled, v)
		v:Disable()
	end

	State.Humanoid.Jump = true
	task.defer(function()
		for _, v in disabled do
			if v then v:Enable() end
		end
	end)
end

local function WaitUntilLanded(character: Model, humanoid: Humanoid): boolean
	local end_time = os.clock() + 4.5

	while not Stopped(humanoid) and os.clock() < end_time do
		if not InAir(character, humanoid) then
			return true
		end
		Heartbeat:Wait()
	end

	return false
end

local function MoveTowardFor(humanoid: Humanoid, root: BasePart, target: Vector3, duration: number): boolean
	local x, z = target.X, target.Z
	local jitter = math.random() * 0.03 - 0.015

	while not Stopped(humanoid) do
		local pos = root.Position
		local dx, dz = x - pos.X, z - pos.Z

		if dx * dx + dz * dz < 16 or duration <= 0 then
			return true
		end

		local dir = Vector3.new(dx, 0, dz).Unit
		dir = Vector3.new(dir.X + jitter, 0, dir.Z + jitter).Unit
		humanoid:Move(dir, false)
		duration -= PreRender:Wait()
		if math.random() < 0.08 then
			task.wait(0.01 + math.random() * 0.02)
		end
	end

	return false
end

local STUCK_FRAMES = 7

local function WalkTo(
	humanoid: Humanoid,
	root: BasePart,
	target: Vector3,
	radius: number,
	spatial: boolean?,
	next_target: Vector3?,
	route_start_y: number?,
	farm_path: boolean?
): boolean
	local limit = radius * radius
	local bounded = not route_start_y and not farm_path
	local x, y, z = target.X, target.Y, target.Z
	local elapsed, stuck, stuck_frames = 0, 0, 0
	local last = root.Position
	local pos = last
	local micro_offset = Vector3.new(math.random() * 0.4 - 0.2, 0, math.random() * 0.4 - 0.2)

	while not Stopped(humanoid) and not (farm_path and Context.Cancelled2) do
		local dx, dz = (x + micro_offset.X) - pos.X, (z + micro_offset.Z) - pos.Z
		local dy = if spatial then y - pos.Y else 0
		local horizontal = dx * dx + dz * dz

		if horizontal + dy * dy < limit then
			return true
		end

		if next_target and route_start_y and route_start_y > pos.Y + 2 then
			if horizontal > HorizontalDistanceSquared(pos, next_target) then
				return true
			end
		end

		if (bounded and elapsed >= 6.5) or (stuck > 0.12 and stuck_frames >= STUCK_FRAMES) or horizontal == 0 then
			break
		end

		local dir = Vector3.new(dx, 0, dz).Unit
		if math.random() < 0.12 then
			dir = Vector3.new(dir.X + (math.random() * 0.06 - 0.03), 0, dir.Z + (math.random() * 0.06 - 0.03)).Unit
		end
		humanoid:Move(dir, false)

		local dt = PreRender:Wait()
		elapsed += dt

		pos = root.Position
		if elapsed > 0.22 and (pos - last).Magnitude < 0.12 then
			stuck += dt
			stuck_frames += 1

			if not bounded and stuck > 0.12 and stuck_frames >= STUCK_FRAMES then
				break
			end
		else
			last = pos
			stuck, stuck_frames = 0, 0
			if stuck_frames == 0 and math.random() < 0.05 then
				micro_offset = Vector3.new(math.random() * 0.3 - 0.15, 0, math.random() * 0.3 - 0.15)
			end
		end
	end

	return false
end

local function WalkRoute(
	humanoid: Humanoid,
	root: BasePart,
	target: Vector3,
	next_target: Vector3?,
	route_start_y: number,
	radius: number?
): boolean
	radius = radius or 4.2
	local reached = WalkTo(humanoid, root, target, radius, false, next_target, route_start_y)
	local misses = 0

	for _ = 1, 14 do
		local y = root.Position.Y
		if reached or misses >= 3 or Stopped(humanoid) or target.Y < y + 3 then
			break
		end

		if not InAir(root.Parent :: Model, humanoid) and target.Y > y + 1.5 then
			Jump()
			if WaitUntilLanded(root.Parent :: Model, humanoid) then
				misses = 0
			else
				misses += 1
			end
		else
			misses += 1
		end

		reached = WalkTo(humanoid, root, target, radius, false, next_target, route_start_y)
	end

	return reached
end

return {
	InAir = InAir,
	Jump = Jump,
	WaitUntilLanded = WaitUntilLanded,
	MoveTowardFor = MoveTowardFor,
	WalkTo = WalkTo,
	WalkRoute = WalkRoute,
}
