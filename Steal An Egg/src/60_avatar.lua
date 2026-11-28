section("Avatar and tools")
toggle("Hide avatar locally", "localInvisible", function(enabled)
    if enabled and (flags.hideHead or flags.hideArms or flags.hideLegs or flags.hideTorso or flags.hideAccessories) then
        error("Disable individual avatar hiding first")
    end
    if not enabled then restoreVisibility() end
end)
