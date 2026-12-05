-- Adds transitions around slideFall (the game's airborne slide state):
-- from the air states into it, and from it to the air dash.
-- When they may fire is decided in r6/scripts/AerialSlide and by the game's
-- own dash rules.

local transitions = {
	{ state = "fall", target = "slideFall" },
	{ state = "jump", target = "slideFall" },
	{ state = "doubleJump", target = "slideFall" },
	{ state = "chargeJump", target = "slideFall" },
	{ state = "dodgeAir", target = "slideFall" },
	{ state = "slideFall", target = "dodge" },
}

registerForEvent("onInit", function()
	for _, entry in ipairs(transitions) do
		local base = "playerStateMachineLocomotion." .. entry.state
		local targets = TweakDB:GetFlat(base .. ".transitionTo")
		local conditions = TweakDB:GetFlat(base .. ".transitionCondition")

		-- The two lists are parallel: one condition per target.
		if targets and conditions and #targets == #conditions then
			local present = false
			for _, name in ipairs(targets) do
				if name == entry.target then present = true end
			end
			if not present then
				table.insert(targets, entry.target)
				-- Empty condition: only the target's own entry check applies.
				table.insert(conditions, "")
				TweakDB:SetFlat(base .. ".transitionTo", targets)
				TweakDB:SetFlat(base .. ".transitionCondition", conditions)
			end
			print("[AerialSlide] " .. entry.state .. " -> " .. entry.target .. ": "
				.. #TweakDB:GetFlat(base .. ".transitionTo") .. " targets, "
				.. #TweakDB:GetFlat(base .. ".transitionCondition") .. " conditions")
		else
			print("[AerialSlide] skipped " .. entry.state .. ": transition lists missing or uneven")
		end
	end
end)
