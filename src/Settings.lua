-- Lucky's Wardrobe: Settings panel.
LuckysWardrobe = LuckysWardrobe or {}
LuckysWardrobe.Settings = {}

local settingsPanel

-- Named in each class's own colour, matching the instance list so the two read as
-- the same thing said twice.
local function classOptions()
    local options = {}
    for index, class in ipairs(LuckysWardrobe.Classes:All()) do
        options[index] = {
            key = class.file,
            label = LuckysWardrobe.Classes:Colour(class, class.name),
        }
    end
    return options
end

function LuckysWardrobe.Settings:Init(db)
    local S = LuckysWardrobe.Strings
    local panel = LuckySettings:NewRichPanel(S.addon.title, {
        addonFolder = "Luckys_Wardrobe",
        imagesRoot = "Images",
        devMode = {
            label = S.settings.devMode.label,
            desc = S.settings.devMode.desc,
            checked = function() return db.devMode end,
            onToggle = function(checked)
                db.devMode = checked
                LuckysWardrobe.DevLog(S.settings.devMode.enabled)
                -- The Items tab carries dev tags on its tiles, so a toggle
                -- with the transmogrifier open shows there and then.
                LuckysWardrobe.TransmogItems:Refresh()
            end,
        },
        -- The button seeds db.minimap when it is created, which happens after
        -- this panel is built, so a first run has no state to read and defaults
        -- to shown.
        minimapButton = {
            label = S.settings.minimapButton.label,
            desc = S.settings.minimapButton.desc,
            checked = function() return not (db.minimap or {}).hide end,
            onToggle = function(checked)
                if LuckysWardrobe.minimapButton then
                    LuckysWardrobe.minimapButton:SetShown_Persisted(checked)
                end
            end,
        },
    })
    settingsPanel = panel

    -- On WoW Forever, rows for what it lacks are held back and shown greyed out in
    -- one group at the bottom, under a heading naming their usual group.
    local forever = not LuckyUtils.IsMainline()
    local unavailableRows = {}
    local unavailableByTitle = {}

    local function mainlineOnly(group, title)
        if not forever then return group end
        if not unavailableByTitle[title] then
            unavailableRows[#unavailableRows + 1] = { "Section", title }
            -- Each original group's own sections are dropped; its heading is enough.
            unavailableByTitle[title] = setmetatable({}, { __index = function(_, method)
                return function(_, opts)
                    if method ~= "Section" then unavailableRows[#unavailableRows + 1] = { method, opts } end
                end
            end })
        end
        return unavailableByTitle[title]
    end

    -- Only Toggle and Select rows can be locked on their own; the rest are left
    -- out unless they sit under a locked row that locks them.
    local function addUnavailableGroup()
        if #unavailableRows == 0 then return end
        local group = panel:Group(S.settings.groups.notOnForever)
        for _, entry in ipairs(unavailableRows) do
            local method, opts = entry[1], entry[2]
            if method == "Section" then
                group:Section(opts)
            elseif opts.parent and group.byLabel[opts.parent] then
                group[method](group, opts)
            elseif method == "Toggle" or method == "Select" then
                opts.parent, opts.disabled = nil, true
                group[method](group, opts)
            end
        end
    end

    -- Dev Mode and the minimap button live in the title bar now, so this group
    -- exists to host the What's New list.
    panel:Group(S.settings.groups.whatsNew)

    local appearances = panel:Group(S.settings.groups.appearances)
    appearances:Toggle({
        label = S.settings.trackSets.label,
        desc = S.settings.trackSets.desc,
        checked = db.trackSetsOnShiftClick,
        onToggle = function(checked)
            db.trackSetsOnShiftClick = checked
        end,
    })
    appearances:Toggle({
        label = S.settings.markTracked.label,
        desc = S.settings.markTracked.desc,
        checked = db.markTrackedAppearances,
        onToggle = function(checked)
            db.markTrackedAppearances = checked
            LuckysWardrobe.TrackedAppearances:Refresh()
        end,
    })
    appearances:Toggle({
        label = S.settings.wowheadLink.label,
        desc = S.settings.wowheadLink.desc,
        checked = db.wowheadLinkOnAltClick,
        onToggle = function(checked)
            db.wowheadLinkOnAltClick = checked
        end,
    })
    mainlineOnly(appearances, S.settings.groups.appearances):Toggle({
        label = S.settings.raidSetGrid.label,
        desc = S.settings.raidSetGrid.desc,
        checked = db.raidSetGrid,
        onToggle = function(checked)
            db.raidSetGrid = checked
            LuckysWardrobe.RaidSetGrid:Refresh()
        end,
    })

    local tooltips = panel:Group(S.settings.groups.tooltips)
    tooltips:Toggle({
        label = S.settings.tooltipSetProgress.label,
        desc = S.settings.tooltipSetProgress.desc,
        image = "tooltips/show-set-information",
        imageSize = { 461, 399 },
        checked = db.tooltipSetProgress,
        onToggle = function(checked)
            db.tooltipSetProgress = checked
        end,
    })
    local retailTooltips = mainlineOnly(tooltips, S.settings.groups.tooltips)
    retailTooltips:Toggle({
        label = S.settings.tooltipTokenNeeds.label,
        desc = S.settings.tooltipTokenNeeds.desc,
        checked = db.tooltipTokenNeeds,
        onToggle = function(checked)
            db.tooltipTokenNeeds = checked
        end,
    })
    retailTooltips:Toggle({
        label = S.settings.tooltipTokenNeedsWithATT.label,
        desc = S.settings.tooltipTokenNeedsWithATT.desc,
        parent = S.settings.tooltipTokenNeeds.label,
        since = "1.14.0",
        checked = db.tooltipTokenNeedsWithATT,
        onToggle = function(checked)
            db.tooltipTokenNeedsWithATT = checked
        end,
    })
    tooltips:Toggle({
        label = S.settings.tooltipModel.label,
        desc = S.settings.tooltipModel.desc,
        image = "tooltips/show-a-preview-model",
        imageSize = { 635, 386 },
        checked = db.tooltipModel,
        onToggle = function(checked)
            db.tooltipModel = checked
            LuckysWardrobe.TooltipModel:Refresh()
        end,
    })
    tooltips:Toggle({
        label = S.settings.tooltipModelWornAndBags.label,
        desc = S.settings.tooltipModelWornAndBags.desc,
        parent = S.settings.tooltipModel.label,
        checked = db.tooltipModelWornAndBags,
        onToggle = function(checked)
            db.tooltipModelWornAndBags = checked
        end,
    })

    local transmog = panel:Group(S.settings.groups.transmog)

    transmog:Section(S.settings.sections.qualityOfLife)
    transmog:Toggle({
        label = S.settings.undoOnSecondClick.label,
        desc = S.settings.undoOnSecondClick.desc,
        since = "1.7.5",
        checked = db.undoOnSecondClick,
        onToggle = function(checked)
            db.undoOnSecondClick = checked
        end,
    })
    transmog:Toggle({
        label = S.settings.undoHidesSlot.label,
        desc = S.settings.undoHidesSlot.desc,
        parent = S.settings.undoOnSecondClick.label,
        since = "1.7.5",
        checked = db.undoHidesSlot,
        onToggle = function(checked)
            db.undoHidesSlot = checked
        end,
    })
    transmog:Toggle({
        label = S.settings.hideUnwearableSets.label,
        desc = S.settings.hideUnwearableSets.desc,
        -- The same switch sits in the Sets tab's own filter menu, so the panel
        -- reads it afresh rather than showing what it was last time.
        checked = function() return db.hideUnwearableSets end,
        onToggle = function(checked)
            db.hideUnwearableSets = checked
            LuckysWardrobe.TransmogSets:Refresh()
        end,
    })
    transmog:Toggle({
        label = S.settings.useOutfitBar.label,
        desc = S.settings.useOutfitBar.desc,
        since = "1.11.0",
        checked = db.useOutfitBar,
        onToggle = function(checked)
            db.useOutfitBar = checked
        end,
    })
    transmog:Toggle({
        label = S.settings.muteOutfitAnnouncements.label,
        desc = S.settings.muteOutfitAnnouncements.desc,
        since = "1.12.0",
        checked = db.muteOutfitAnnouncements,
        onToggle = function(checked)
            db.muteOutfitAnnouncements = checked
        end,
    })
    transmog:Toggle({
        label = S.settings.keepTransmogTab.label,
        desc = S.settings.keepTransmogTab.desc,
        checked = db.keepTransmogTab,
        onToggle = function(checked)
            db.keepTransmogTab = checked
        end,
    })
    transmog:Toggle({
        label = S.settings.showSetNames.label,
        desc = S.settings.showSetNames.desc,
        -- The filter menus at the transmogrifier turn this one too, so the row
        -- reads the setting each time the panel opens rather than at login.
        checked = function() return db.showSetNames end,
        onToggle = function(checked)
            db.showSetNames = checked
            LuckysWardrobe.TransmogSetNames:Refresh()
        end,
    })

    transmog:Section(S.settings.sections.situations)
    transmog:Toggle({
        label = S.settings.showSituationValues.label,
        desc = S.settings.showSituationValues.desc,
        image = "transmog/show-situation-values",
        imageSize = { 571, 222 },
        checked = db.showSituationValues,
        onToggle = function(checked)
            db.showSituationValues = checked
            LuckysWardrobe.SituationLabels:Refresh()
        end,
    })
    transmog:Toggle({
        label = S.settings.showSituationTooltips.label,
        desc = S.settings.showSituationTooltips.desc,
        image = "transmog/show-situation-tooltips",
        imageSize = { 558, 140 },
        checked = db.showSituationTooltips,
        onToggle = function(checked)
            db.showSituationTooltips = checked
            LuckysWardrobe.SituationLabels:Refresh()
        end,
    })
    transmog:Toggle({
        label = S.settings.showSituationPresetNames.label,
        desc = S.settings.showSituationPresetNames.desc,
        since = "1.7.5",
        checked = db.showSituationPresetNames,
        onToggle = function(checked)
            db.showSituationPresetNames = checked
            LuckysWardrobe.SituationLabels:Refresh()
        end,
    })
    transmog:Toggle({
        label = S.settings.showSituationPresetExtras.label,
        desc = S.settings.showSituationPresetExtras.desc,
        parent = S.settings.showSituationPresetNames.label,
        since = "1.7.5",
        checked = db.showSituationPresetExtras,
        onToggle = function(checked)
            db.showSituationPresetExtras = checked
            LuckysWardrobe.SituationLabels:Refresh()
        end,
    })
    transmog:Slider({
        label = S.settings.situationPresetExtraLimit.label,
        desc = S.settings.situationPresetExtraLimit.desc,
        parent = S.settings.showSituationPresetExtras.label,
        since = "1.7.5",
        min = 1,
        max = 5,
        suffix = " values",
        value = db.situationPresetExtraLimit,
        onChanged = function(value)
            db.situationPresetExtraLimit = value
            LuckysWardrobe.SituationLabels:Refresh()
        end,
    })

    -- The instance list and the loot alerts are two sides of one feature and share
    -- the threshold that decides what counts as close to finishing, so the threshold
    -- leads and neither side owns it.
    local setTracker = forever and mainlineOnly(nil, S.settings.groups.setTracker)
        or panel:Group(S.settings.groups.setTracker)
    local catalystAvailable = LuckysWardrobe.Catalyst:IsAvailable()
    -- Two settings in two different sections grey out together, and a greyed row
    -- says nothing about why until you hover it, so the group says it once up top.
    if not catalystAvailable then
        setTracker:Notice({ text = S.settings.catalystMissing })
    end

    setTracker:Section(S.settings.sections.whatToTrack)
    setTracker:Slider({
        label = S.settings.maxMissing.label,
        desc = S.settings.maxMissing.desc,
        min = 1,
        -- A raid set runs to nine pieces once the recoloured cloak, belt and boots
        -- are counted, so nine is what it takes to reach a set you own none of. A
        -- ceiling of eight put that set out of reach at every setting.
        max = 9,
        suffix = " pieces",
        value = db.instanceSetsMaxMissing,
        onChanged = function(value)
            db.instanceSetsMaxMissing = value
            LuckysWardrobe.SetCompletion:Refresh()
        end,
    })
    setTracker:Toggle({
        label = S.settings.includeCurrentTier.label,
        desc = S.settings.includeCurrentTier.desc,
        checked = db.includeCurrentTier,
        onToggle = function(checked)
            db.includeCurrentTier = checked
            LuckysWardrobe.SetCompletion:Refresh()
        end,
    })
    setTracker:Toggle({
        label = S.settings.includeOtherClassSets.label,
        desc = S.settings.includeOtherClassSets.desc,
        checked = db.includeOtherClassSets,
        onToggle = function(checked)
            db.includeOtherClassSets = checked
            LuckysWardrobe.SetCompletion:Refresh()
        end,
    })
    setTracker:MultiSelect({
        label = S.settings.setClasses.label,
        desc = S.settings.setClasses.desc,
        parent = S.settings.includeOtherClassSets.label,
        options = classOptions(),
        isChecked = function(classFile) return not db.hiddenSetClasses[classFile] end,
        onToggle = function(classFile, checked)
            if checked then
                db.hiddenSetClasses[classFile] = nil
            else
                db.hiddenSetClasses[classFile] = true
            end
            LuckysWardrobe.SetCompletion:Refresh()
        end,
    })
    setTracker:Section(S.settings.sections.inInstances)
    setTracker:Toggle({
        label = S.settings.showInstanceSets.label,
        desc = S.settings.showInstanceSets.desc,
        checked = db.showInstanceSets,
        onToggle = function(checked)
            db.showInstanceSets = checked
        end,
    })
    setTracker:Slider({
        label = S.settings.dwellSeconds.label,
        desc = S.settings.dwellSeconds.desc,
        parent = S.settings.showInstanceSets.label,
        min = 0,
        max = 15,
        suffix = "s",
        value = db.instanceSetsDwellSeconds,
        onChanged = function(value)
            db.instanceSetsDwellSeconds = value
        end,
    })
    setTracker:Toggle({
        label = S.settings.markCatalysable.label,
        desc = S.settings.markCatalysable.desc,
        requires = { addon = "TransmogUpgradeMaster" },
        disabled = not catalystAvailable,
        checked = db.markCatalysablePieces,
        onToggle = function(checked)
            db.markCatalysablePieces = checked
            LuckysWardrobe.SetCompletion:Refresh()
        end,
    })
    setTracker:Button({
        label = S.settings.resetPosition.label,
        desc = S.settings.resetPosition.desc,
        onClick = function()
            LuckysWardrobe.SetCompletion:ResetPosition()
        end,
    })

    setTracker:Section(S.settings.sections.whenYouLoot)
    setTracker:Toggle({
        label = S.settings.alertSetPiece.label,
        desc = S.settings.alertSetPiece.desc,
        checked = db.alertSetPieceLoot,
        onToggle = function(checked)
            db.alertSetPieceLoot = checked
        end,
    })
    setTracker:Toggle({
        label = S.settings.alertCatalyst.label,
        desc = S.settings.alertCatalyst.desc,
        requires = { addon = "TransmogUpgradeMaster" },
        disabled = not catalystAvailable,
        checked = db.alertCatalystLoot,
        onToggle = function(checked)
            db.alertCatalystLoot = checked
        end,
    })
    setTracker:Toggle({
        label = S.settings.alertSound.label,
        desc = S.settings.alertSound.desc,
        since = "1.7.0",
        checked = db.alertWithSound,
        onToggle = function(checked)
            db.alertWithSound = checked
        end,
    })
    setTracker:Toggle({
        label = S.settings.alertChat.label,
        desc = S.settings.alertChat.desc,
        since = "1.7.0",
        checked = db.alertWithChat,
        onToggle = function(checked)
            db.alertWithChat = checked
        end,
    })

    addUnavailableGroup()
    panel:Finalize()
    LuckyPromo:AddToRichGroup(panel.whatsNewGroup, "Luckys_Wardrobe")
end

function LuckysWardrobe.Settings:Open()
    if settingsPanel then settingsPanel:Open() end
end
