Cobalt.PluginData = {
	Name = "Call Filter",
	Description = "Ignore specific calls within remotes by right-clicking them in the call list.",
	Author = "Plugin",
	Version = "1.0.0",
	Game = "*",
}

local ignoredCalls = {}

local function getCallKey(args)
	if type(args) == "table" then
		local first = args[1]
		if first ~= nil then
			return tostring(first)
		end
	end
	return nil
end

local cleanupInterceptor = Cobalt.Spy:InterceptExecutedCalls("All", function(info, instance, callType)
	local key = instance:GetFullName()
	local bucket = ignoredCalls[key]
	if not bucket then return end

	local argKey = getCallKey(info.Arguments)
	if argKey and bucket[argKey] then
		return false
	end
end)

local cleanupMenu = Cobalt.UI.ContextMenu:AddOption(
	"CallList",
	"ban",
	"Ignore Call",
	function(callInfo)
		local instance = callInfo.Instance
		if not instance then
			Cobalt.Sonner.error("Could not determine remote instance.")
			return
		end

		local instanceKey = instance:GetFullName()
		local argKey = getCallKey(callInfo.Arguments)

		if not argKey then
			Cobalt.Sonner.error("This call has no arguments to filter on.")
			return
		end

		if not ignoredCalls[instanceKey] then
			ignoredCalls[instanceKey] = {}
		end

		if ignoredCalls[instanceKey][argKey] then
			Cobalt.Sonner.success("Already ignoring: " .. argKey)
			return
		end

		ignoredCalls[instanceKey][argKey] = true
		Cobalt.Sonner.success('Now ignoring calls where first arg = "' .. argKey .. '"')
	end
)

local cleanupUnignoreMenu = Cobalt.UI.ContextMenu:AddOption(
	"CallList",
	"circle-check",
	"Unignore Call",
	function(callInfo)
		local instance = callInfo.Instance
		if not instance then return end

		local instanceKey = instance:GetFullName()
		local argKey = getCallKey(callInfo.Arguments)

		if not argKey then
			Cobalt.Sonner.error("No argument to unignore.")
			return
		end

		if ignoredCalls[instanceKey] and ignoredCalls[instanceKey][argKey] then
			ignoredCalls[instanceKey][argKey] = nil
			Cobalt.Sonner.success('Removed filter for "' .. argKey .. '"')
		else
			Cobalt.Sonner.error('"' .. argKey .. '" was not being ignored.')
		end
	end
)

local Settings = Cobalt.UI:CreatePluginSettings()

Settings:AddLabel("Active Filters", 14)
Settings:AddLabel("Right-click any call in the call list and select 'Ignore Call'. Future calls with the same first argument on that remote will be hidden.", 12)

Settings:CreateButton("Clear All Filters", function()
	ignoredCalls = {}
	Cobalt.Sonner.success("All call filters cleared.")
end)

Cobalt:BindToUnload(function()
	cleanupInterceptor()
	cleanupMenu()
	cleanupUnignoreMenu()
end)
