-- language: luau, file: src/main.luau, runtime: Roblox executor (identity >=8), target: Bee Swarm Simulator autofarm
-- Copyright (C) 2026-2027 Chris12089 / upgraded
-- SPDX-License-Identifier: AGPL-3.0-only

while not game:IsLoaded() do
	task.wait()
end

local Services = require("@s/services")
local Player = Services.LocalPlayer

Services.WaitWhile(function()
	local gui = Player.PlayerGui:FindFirstChild("LoadingScreenGui")
	local message = if gui then gui:FindFirstChild("LoadingMessage") else nil
	return not message or message:IsA("GuiObject") and message.Visible
end, 12)

if _G.loading then return end
_G.loading = true

local autoload_err: string?
local ok, initialized = xpcall(function()
	if not require("@s/checks/executor_support")() then
		return false
	end

	local LibraryConfigActions = require("@s/ui_config_actions")
	require("@s/movement/field").Load()

	local ConfigSchema = require("@s/ui_schema")
	local Config = require("@s/core/config")
	Config.GenerateDefaults(ConfigSchema)
	Config.GenerateDefaults(require("@s/ui_modals").Schemas)

	local LoadConfig = require("@s/features/config/files").LoadConfig
	autoload_err = require("@s/features/config/autoload").LoadPlayerConfig(LoadConfig)

	local Title = require("@s/build_title")
	local Library = require("@s/library")(Title)

	local Cleanup = require("@s/cleanup")
	Library.Screen.Destroying:Connect(function()
		Cleanup(Library.Screen)
	end)

	Library:Load(ConfigSchema)
	LibraryConfigActions(Library)
	return true
end, function(message)
	return debug.traceback(tostring(message), 2)
end)
_G.loading = nil

if not ok then
	error(initialized, 0)
elseif not initialized then
	return
end

if autoload_err then
	local notify = assert(require("@s/state").Notify)
	notify("Autofarm not started", `{autoload_err}\nLoad a config and set it as your autoload.`, {
		Type = "error",
		Persistent = true,
	})
end

local ClaimHive = require("@s/checks/hive")
ClaimHive()

if not require("@s/state").Active then
	return
end

require("@s/listeners")
require("@s/tasks/setup")
require("@s/tasks").Start()
