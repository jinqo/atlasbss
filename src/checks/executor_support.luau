-- language: luau, file: src/checks/executor_support.luau, runtime: Roblox executor, target: identity + remote + connection integrity
local Remotes = require("@s/remotes")
local StarterGui = require("@s/services").StarterGui
local Dialog = require("@s/features/dialog").Gui

return function(): boolean
	local identity = getthreadidentity and getthreadidentity() or 0
	if identity < 8 then
		StarterGui:SetCore("SendNotification", {
			Title = "Warning",
			Text = "Executor identity too low (need >=8).",
			Duration = 10,
		})
		return false
	end

	if not Remotes.Cache() or type(Remotes.GetPlanters()) ~= "table" then
		StarterGui:SetCore("SendNotification", {
			Title = "Warning",
			Text = "Remote cache or planters table missing.",
			Duration = 10,
		})
		return false
	end

	local overlay = Dialog and Dialog.ButtonOverlay
	if not overlay or not getconnections(overlay.MouseButton1Click)[1] then
		StarterGui:SetCore("SendNotification", {
			Title = "Warning",
			Text = "Dialog overlay connection missing.",
			Duration = 10,
		})
		return false
	end

	-- extra: confirm cloneref or equivalent service isolation
	local ok, _ = pcall(function()
		local s = game:GetService("StarterGui")
		return if cloneref then cloneref(s) else s
	end)
	if not ok then
		StarterGui:SetCore("SendNotification", {
			Title = "Warning",
			Text = "Service isolation failed.",
			Duration = 10,
		})
		return false
	end

	return true
end
