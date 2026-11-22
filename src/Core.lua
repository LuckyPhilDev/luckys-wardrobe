-- Lucky's Wardrobe: Addon initialization.
LuckysWardrobe = LuckysWardrobe or {}

local ADDON_NAME = "Luckys_Wardrobe"

-- The minimap button, the slash command and the keybinding all open the outfits the
-- same way, and the keybinding reaches it by name out of the global namespace.
function LuckysWardrobe.OpenOutfits()
    if LuckysWardrobeDB.useOutfitBar then
        LuckysWardrobe.OutfitBar:Toggle()
    else
        LuckysWardrobe.OpenAnywhere:Toggle()
    end
end

local function initialize()
    -- WoW Forever has no Encounter Journal, and the bundled set data is retail's, which it does not load.
    local mainline = LuckyUtils.IsMainline()
    LuckysWardrobeDB = LuckysWardrobeDB or {}
    LuckyUtils.ApplyDefaults(LuckysWardrobeDB, LuckysWardrobe.DB_DEFAULTS)
    LuckysWardrobe.DevLog = LuckyLog:New(LuckysWardrobe.Strings.addon.prefix, function()
        return LuckysWardrobeDB.devMode
    end)

    LuckysWardrobe.AddonConflicts:Init()
    LuckysWardrobe.Welcome:Init(LuckysWardrobeDB)
    LuckysWardrobe.Settings:Init(LuckysWardrobeDB)
    LuckysWardrobe.PreviewSlots:Init(LuckysWardrobeDB)
    LuckysWardrobe.WardrobeKeys:Init()
    LuckysWardrobe.SetSearch:Init()
    LuckysWardrobe.SetsBrowser:Init()
    if mainline then
        LuckysWardrobe.ExtraSetsCatalog:Init()
        LuckysWardrobe.ExtraSets:Init()
    end
    LuckysWardrobe.CustomSets:Init()
    if mainline then
        LuckysWardrobe.RaidSets:Init()
        LuckysWardrobe.RaidSetGrid:Init(LuckysWardrobeDB)
    end
    LuckysWardrobe.TransmogSets:Init(LuckysWardrobeDB)
    LuckysWardrobe.TransmogItems:Init(LuckysWardrobeDB)
    LuckysWardrobe.TransmogSetNames:Init(LuckysWardrobeDB)
    if mainline then LuckysWardrobe.TransmogExtraSets:Init() end
    LuckysWardrobe.UndoAppearance:Init(LuckysWardrobeDB)
    LuckysWardrobe.SetTracking:Init(LuckysWardrobeDB)
    LuckysWardrobe.TrackedAppearances:Init(LuckysWardrobeDB)
    LuckysWardrobe.WowheadLink:Init(LuckysWardrobeDB)
    LuckysWardrobe.DressingRoom:Init(LuckysWardrobeDB)
    LuckysWardrobe.ItemTooltips:Init(LuckysWardrobeDB)
    LuckysWardrobe.TooltipModel:Init(LuckysWardrobeDB)
    if mainline then
        LuckysWardrobe.TokenTooltips:Init(LuckysWardrobeDB)
        LuckysWardrobe.SetCompletion:Init(LuckysWardrobeDB)
        LuckysWardrobe.LootAlerts:Init(LuckysWardrobeDB)
        LuckysWardrobe.Catalyst:Init()
    end
    LuckysWardrobe.Transmog:Init(LuckysWardrobeDB)
    LuckysWardrobe.SituationLabels:Init(LuckysWardrobeDB)
    LuckysWardrobe.SituationPresets:Init(LuckysWardrobeDB)
    LuckysWardrobe.OutfitBar:Init(LuckysWardrobeDB)
    LuckysWardrobe.OutfitAnnounce:Init(LuckysWardrobeDB)

    LuckysWardrobe.minimapButton = LuckyMinimap:Create({
        name = "LuckysWardrobeMinimapButton",
        tocname = ADDON_NAME,
        icon = "Interface\\AddOns\\Luckys_Wardrobe\\Images\\icon",
        dbKey = "minimap",
        db = LuckysWardrobeDB,
        defaultAngle = 160,
        onClick = function(_, mouseButton)
            if mouseButton == "RightButton" then
                LuckysWardrobe.Settings:Open()
            elseif mouseButton == "MiddleButton" then
                LuckysWardrobeDB.devMode = not LuckysWardrobeDB.devMode
                local S = LuckysWardrobe.Strings.settings.devMode
                LuckysWardrobe.Utils.Say(LuckysWardrobeDB.devMode and S.enabled or S.disabled)
                -- The Items tab carries dev tags on its tiles, so a toggle at
                -- the transmogrifier shows there and then.
                LuckysWardrobe.TransmogItems:Refresh()
            elseif IsShiftKeyDown() and mainline then
                LuckysWardrobe.SetCompletion:Toggle()
            else
                LuckysWardrobe.OpenOutfits()
            end
        end,
        tooltip = function(tooltip)
            local S = LuckysWardrobe.Strings.minimap
            tooltip:AddLine(LuckysWardrobe.Strings.addon.title)
            tooltip:AddLine(" ")
            tooltip:AddLine(S.leftClick, 0.91, 0.86, 0.78)
            if mainline then tooltip:AddLine(S.shiftClick, 0.91, 0.86, 0.78) end
            tooltip:AddLine(S.rightClick, 0.91, 0.86, 0.78)
            tooltip:AddLine(S.middleClick, 0.91, 0.86, 0.78)
            tooltip:AddLine(S.drag, 0.54, 0.49, 0.42)
        end,
    })
    LuckysWardrobe.DevLog(LuckysWardrobe.Strings.addon.initialized)

    -- Bound here rather than looked up at the keypress, the same as the login call.
    local warnOfConflicts = LuckysWardrobe.AddonConflicts.Warn
    SLASH_LUCKYSWARDROBE1 = "/wardrobe"
    SLASH_LUCKYSWARDROBE2 = "/lw"
    SlashCmdList.LUCKYSWARDROBE = function(message)
        local say = LuckysWardrobe.Utils.Say
        local command, argument = (message or ""):match("^%s*(%S*)%s*(.-)%s*$")
        command = command:lower()
        if not mainline and (command == "sets" or command == "scan" or command == "replay") then
            LuckysWardrobe.Settings:Open()
        elseif command == "sets" then
            LuckysWardrobe.SetCompletion:Toggle()
        elseif command == "outfits" then
            LuckysWardrobe.OpenOutfits()
        elseif command == "welcome" then
            if argument:lower() == "reset" then
                LuckysWardrobe.Welcome:Reset()
            else
                LuckysWardrobe.Welcome:Show()
            end
        elseif command == "conflicts" then
            if not warnOfConflicts() then
                say(LuckysWardrobe.Strings.addonConflicts.none)
            end
        elseif command == "preview" then
            local slot, facing, zoom, height, side =
                argument:match("^(%S*)%s*(%S*)%s*(%S*)%s*(%S*)%s*(%S*)$")
            if slot == "" then
                LuckysWardrobe.TooltipModel:PrintFraming()
            else
                LuckysWardrobe.TooltipModel:SetFraming(
                    slot, tonumber(facing), tonumber(zoom), tonumber(height), tonumber(side))
            end
        elseif command == "token" then
            LuckysWardrobe.TokenTooltips:PrintLast()
        elseif command == "scan" then
            LuckysWardrobe.SetCompletion:Diagnose()
        elseif command == "items" then
            LuckysWardrobe.TransmogItems:PrintDates(argument)
        elseif command == "roll" then
            LuckysWardrobe.Randomiser:PrintPools(argument)
        elseif command == "slots" then
            LuckysWardrobe.Randomiser:PrintSlots()
        elseif command == "replay" then
            LuckysWardrobe.SetCompletion:ReplayEntry()
        elseif command == "extrasets" then
            -- Set names have spaces, so the query keeps the rest of the line.
            local subcommand, query = argument:match("^(%S*)%s*(.-)$")
            subcommand = subcommand:lower()
            if subcommand == "find" and query ~= "" then
                LuckysWardrobe.ExtraSetsCatalog:PrintMatches(query)
            elseif subcommand == "looks" and query ~= "" then
                LuckysWardrobe.ExtraSets:PrintLooks(query)
            elseif subcommand == "variants" and query ~= "" then
                LuckysWardrobe.ExtraSets:PrintVariants(query)
            elseif subcommand == "colours" or subcommand == "colors" then
                LuckysWardrobe.ExtraSets:PrintColourFamilies()
            elseif subcommand == "pieces" then
                LuckysWardrobe.ExtraSets:PrintPieceReport()
            elseif subcommand == "perf" then
                if query:lower() == "reset" then
                    LuckysWardrobe.Perf:Reset()
                    say(LuckysWardrobe.Strings.perf.reset)
                else
                    LuckysWardrobe.Perf:PrintReport()
                end
            else
                LuckysWardrobe.ExtraSetsCatalog:PrintReport(subcommand == "full")
            end
        elseif command == "recolors" then
            local S = LuckysWardrobe.Strings.recolorGroups
            if argument:lower() == "probe" then
                LuckysWardrobe.RecolorGroups:PrintFunnel()
            elseif argument:lower() == "dump" then
                -- Names come from the item cache, so a cold client has to be
                -- asked for the data and given time to answer before the dump is
                -- worth reading. Waiting here beats asking a person to count
                -- seconds between two commands.
                local _, coverage = LuckysWardrobe.RecolorGroups.LiveAppearances()
                say(S.warming:format(#coverage.items))
                LuckysWardrobe.RecolorGroups:WarmItemNames(coverage.items, function()
                    local families, rejections =
                        LuckysWardrobe.RecolorGroups:DumpReport(LuckysWardrobeDB)
                    say(S.dumped:format(families, rejections))
                end)
            else
                LuckysWardrobe.RecolorGroups:PrintReport(argument:lower() == "full")
            end
        else
            LuckysWardrobe.Settings:Open()
        end
    end
end

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:SetScript("OnEvent", function(_, _, loadedAddon)
    if loadedAddon ~= ADDON_NAME then return end
    eventFrame:UnregisterEvent("ADDON_LOADED")
    initialize()
end)
