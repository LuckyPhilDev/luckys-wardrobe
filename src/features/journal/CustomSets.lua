-- luacheck: globals C_Transmog C_TransmogCollection Constants CreateDataProvider CreateScrollBoxListLinearView EventUtil INVSLOT_BACK INVSLOT_BODY INVSLOT_CHEST INVSLOT_FEET INVSLOT_HAND INVSLOT_HEAD INVSLOT_LEGS INVSLOT_MAINHAND INVSLOT_OFFHAND INVSLOT_SHOULDER INVSLOT_TABARD INVSLOT_WAIST INVSLOT_WRIST ScrollBoxConstants ScrollUtil WardrobeCollectionFrame

-- Lucky's Wardrobe: Custom Sets, a fourth Appearances subtab listing the outfits
-- you have saved at the transmogrifier. The transmogrifier shows them as a wall
-- of little models and only while you are standing at one; here they read the
-- way a collected set does, as a list you can search with the outfit on your
-- character beside it and every look it is made of underneath.
LuckysWardrobe = LuckysWardrobe or {}
LuckysWardrobe.CustomSets = {}

local CustomSets = LuckysWardrobe.CustomSets

-- The slots a saved outfit can carry a look in, in the order the transmogrifier
-- lists them, each with the global Blizzard localises its name into for the
-- tooltip's slot line. Weapons are in here where the armour sets the rest of the
-- addon deals in have none: an outfit is a whole character, weapons and all.
local SLOTS = {
    { id = INVSLOT_HEAD, name = "HEADSLOT" },
    { id = INVSLOT_SHOULDER, name = "SHOULDERSLOT" },
    { id = INVSLOT_BACK, name = "BACKSLOT" },
    { id = INVSLOT_CHEST, name = "CHESTSLOT" },
    { id = INVSLOT_BODY, name = "SHIRTSLOT" },
    { id = INVSLOT_TABARD, name = "TABARDSLOT" },
    { id = INVSLOT_WRIST, name = "WRISTSLOT" },
    { id = INVSLOT_HAND, name = "HANDSSLOT" },
    { id = INVSLOT_WAIST, name = "WAISTSLOT" },
    { id = INVSLOT_LEGS, name = "LEGSSLOT" },
    { id = INVSLOT_FEET, name = "FEETSLOT" },
    { id = INVSLOT_MAINHAND, name = "MAINHANDSLOT" },
    { id = INVSLOT_OFFHAND, name = "SECONDARYHANDSLOT" },
}

-- What the client puts in a slot an outfit says nothing about.
local NO_TRANSMOG = Constants.Transmog.NoTransmogID

local attachedWardrobe
local customPage

-- Pure catalogue logic. Everything below takes an injected resolver so the
-- rules stay testable outside the client.

--- What one saved outfit is made of: its looks in slot order, each with whether
--- it is one you own. A slot the outfit leaves alone is not a piece, and neither
--- is a deliberately hidden look like a hidden helm: neither is an appearance
--- there is anything to collect. A look the client has no answer for yet is left
--- out rather than guessed at, which is how the transmogrifier counts its own
--- custom set cards.
function CustomSets.BuildEntry(customSetID, resolver)
    local name, icon = resolver.setInfo(customSetID)
    local looks = resolver.setPieces(customSetID) or {}
    local pieces, collected = {}, 0

    local function addPiece(sourceID, slot, isSecondary)
        if not sourceID or sourceID == NO_TRANSMOG or resolver.isHiddenVisual(sourceID) then return end

        local isCollected = resolver.isCollected(sourceID)
        if isCollected == nil then return end

        pieces[#pieces + 1] = {
            slot = slot.name,
            sourceID = sourceID,
            state = isCollected and "collected" or "missing",
            isSecondary = isSecondary,
        }
        if isCollected then collected = collected + 1 end
    end

    for _, slot in ipairs(SLOTS) do
        local look = looks[slot.id]
        if look then
            addPiece(look.appearanceID, slot, false)
            -- The second look a slot can carry, which only a few slots take at
            -- all. A slot carrying the same look twice is wearing one look.
            if look.secondaryAppearanceID ~= look.appearanceID and resolver.canHaveSecondary(slot.id) then
                addPiece(look.secondaryAppearanceID, slot, true)
            end
        end
    end

    return {
        key = customSetID,
        name = name or "",
        icon = icon,
        pieces = pieces,
        -- What the client says the outfit wears, slot by slot, kept as it came
        -- so the model can be dressed in the whole of it. The pieces above are
        -- what there is to collect, which is not quite the same thing: a hidden
        -- slot is part of the look and nothing to collect, and a slot wearing
        -- two looks at once is one slot and two things to collect.
        looks = looks,
        collected = collected,
        total = #pieces,
    }
end

--- An outfit every look of which you own. One saved from nothing but hidden
--- slots has no look to own, so it is never complete.
function CustomSets.IsComplete(entry)
    return entry.total > 0 and entry.collected == entry.total
end

--- Every outfit you have saved, in the order the transmogrifier's own Custom
--- Sets tab puts them: the ones you own every look of first, then by name.
function CustomSets.BuildEntries(customSetIDs, resolver)
    local entries = {}
    for _, customSetID in ipairs(customSetIDs) do
        entries[#entries + 1] = CustomSets.BuildEntry(customSetID, resolver)
    end

    table.sort(entries, function(left, right)
        local leftComplete, rightComplete = CustomSets.IsComplete(left), CustomSets.IsComplete(right)
        if leftComplete ~= rightComplete then return leftComplete end
        if left.name ~= right.name then return left.name < right.name end
        return left.key < right.key
    end)
    return entries
end

--- Every look an outfit needs that you do not own: what a shift-click goes after
--- and what the row's own crosshair answers for.
function CustomSets.MissingSources(entry)
    local missing = {}
    for _, piece in ipairs(entry.pieces) do
        if piece.state == "missing" then missing[#missing + 1] = piece.sourceID end
    end
    return missing
end

--- The outfits whose name holds what was typed. The other set lists read a word
--- like "raid" or an expansion's name as a kind of set, which an outfit is not:
--- it only has the name you gave it.
function CustomSets.FilterEntries(entries, query)
    local typed = (query or ""):match("^%s*(.-)%s*$"):gsub("%s+", " "):lower()
    if typed == "" then return entries end

    local filtered = {}
    for _, entry in ipairs(entries) do
        if entry.name:lower():find(typed, 1, true) then filtered[#filtered + 1] = entry end
    end
    return filtered
end

-- Live glue from here down: everything below talks to the client.

function CustomSets.LiveResolver()
    return {
        setInfo = function(customSetID) return C_TransmogCollection.GetCustomSetInfo(customSetID) end,
        setPieces = function(customSetID)
            return C_TransmogCollection.GetCustomSetItemTransmogInfoList(customSetID)
        end,
        -- Nothing rather than false where the client has yet to answer, so a
        -- look it knows nothing about is left off the count instead of counted
        -- as one still to find.
        isCollected = function(sourceID)
            local info = C_TransmogCollection.GetAppearanceInfoBySource(sourceID)
            return info and info.appearanceIsCollected
        end,
        isHiddenVisual = function(sourceID) return C_TransmogCollection.IsAppearanceHiddenVisual(sourceID) end,
        canHaveSecondary = function(slotID) return C_Transmog.CanHaveSecondaryAppearanceForSlotID(slotID) end,
    }
end

-- A handful of outfits at most, so they are worked out afresh whenever the
-- collection or the outfits themselves change rather than kept in step piece by
-- piece.
local cachedEntries

function CustomSets.InvalidateEntries()
    cachedEntries = nil
end

function CustomSets.Entries()
    if not cachedEntries then
        cachedEntries = CustomSets.BuildEntries(
            C_TransmogCollection.GetCustomSets() or {}, CustomSets.LiveResolver())
    end
    return cachedEntries
end

-- Page UI. The Extra Sets layout, less everything a saved outfit has no answer
-- for: no expansion, no source, no colourways, and no class, since the outfits
-- you have saved are the same ones whichever class you are browsing.

function CustomSets:CreatePage(wardrobe)
    local S = LuckysWardrobe.Strings.customSets
    local ui = LuckysWardrobe.SetPage.Create(wardrobe, "LuckysWardrobeCustomSetsFrame", S)
    local page, model, searchBox = ui.page, ui.model, ui.searchBox

    function ui.Display(entry)
        ui.selected = entry
        ui.ShowDetails(entry ~= nil)
        if not entry then return end

        local redress = ui.NeedsDressing(entry.key)

        ui.countsText:ClearAllPoints()
        ui.countsText:SetPoint("TOP", ui.ShowName(entry.name), "BOTTOM", 0, -2)
        ui.countsText:SetFormattedText(S.counts, entry.collected, entry.total)

        -- Dressed from what the outfit itself says rather than from the pieces
        -- below it, so the model shows the look the way the transmogrifier does:
        -- a slot deliberately left bare stays bare, and a slot wearing two looks
        -- at once wears both. Slots the previews are told not to dress stay
        -- bare too; weapons have no checkbox and always go on.
        if redress then
            model:Undress()
            for _, slot in ipairs(SLOTS) do
                local look = entry.looks[slot.id]
                if look and LuckysWardrobe.PreviewSlots:IsInvSlotShown(slot.id) then
                    model:SetItemTransmogInfo(look, slot.id)
                end
            end
        end

        ui.ShowPieces(entry.pieces)
        if redress then ui.RefreshCamera() end
    end

    local view = CreateScrollBoxListLinearView()
    view:SetElementInitializer("WardrobeSetsScrollFrameButtonTemplate", function(button, entry)
        button.Name:SetText(entry.name)
        button.Label:SetText(S.counts:format(entry.collected, entry.total))

        local missing = CustomSets.MissingSources(entry)
        ui.FillRow(button, entry, {
            -- The icon the outfit was saved under, which is the one its own
            -- dropdown at the transmogrifier shows it by.
            icon = entry.icon,
            complete = CustomSets.IsComplete(entry),
            missing = missing,
            track = function() LuckysWardrobe.SetTracking:ToggleSources(missing, entry.name) end,
        })
        button.IconFrame:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(entry.name)
            GameTooltip:AddLine(S.counts:format(entry.collected, entry.total), 1, 1, 1)
            GameTooltip:Show()
        end)
    end)
    view:SetPadding(0, 0, 44, 0, 0)
    ScrollUtil.InitScrollBoxListWithScrollBar(ui.scrollBox, ui.scrollBar, view)

    local function refresh()
        local allEntries = CustomSets.Entries()
        local entries = CustomSets.FilterEntries(allEntries, searchBox:GetText())

        ui.KeepSelection(entries)

        ui.scrollBox:SetDataProvider(CreateDataProvider(entries), ScrollBoxConstants.RetainScrollPosition)
        ui.emptyText:SetText(#allEntries == 0 and S.empty or S.noResults)
        ui.emptyText:SetShown(#entries == 0)
        ui.Display(ui.selected)
    end

    -- Saving, renaming or deleting an outfit changes the list; collecting an
    -- appearance changes what the outfits on it are worth.
    local function rebuildNow()
        CustomSets.InvalidateEntries()
        refresh()
    end

    local queueRebuild = LuckysWardrobe.Utils.Debounced(LuckysWardrobe.Utils.REBUILD_DELAY_SECONDS, function()
        -- A page that has since closed rebuilds when it opens again.
        if page:IsShown() then rebuildNow() end
    end)

    searchBox:HookScript("OnTextChanged", refresh)
    page:SetScript("OnShow", function(self)
        self:RegisterEvent("TRANSMOG_COLLECTION_UPDATED")
        self:RegisterEvent("TRANSMOG_CUSTOM_SETS_CHANGED")
        rebuildNow()
    end)
    page:SetScript("OnHide", function(self)
        self:UnregisterEvent("TRANSMOG_COLLECTION_UPDATED")
        self:UnregisterEvent("TRANSMOG_CUSTOM_SETS_CHANGED")
        -- A page that leaves the screen mid-hover would otherwise keep the
        -- tooltip, and Tab would still be cycling it from another tab.
        ui.HidePieceTooltip()
    end)
    page:SetScript("OnEvent", queueRebuild)
    return page
end

function CustomSets:Attach(wardrobe)
    if attachedWardrobe or not wardrobe or not wardrobe.numTabs then return end

    attachedWardrobe = wardrobe
    customPage = self:CreatePage(wardrobe)
    -- Attached the way the Extra Sets tab is, outside Blizzard's tab state;
    -- the why lives with the registry in ExtraSets.
    LuckysWardrobe.ExtraSets.AddWardrobeTab(wardrobe, "LuckysWardrobeCustomSetsTab",
        LuckysWardrobe.Strings.customSets.tab, customPage, function()
            -- The outfits you have saved are the same ones whichever class the
            -- Sets tab is showing, so the class dropdown has nothing to say
            -- about this page.
            wardrobe.ClassDropdown:Hide()
        end, 2)
end

function CustomSets:Init()
    EventUtil.ContinueOnAddOnLoaded("Blizzard_Collections", function()
        CustomSets:Attach(WardrobeCollectionFrame)
    end)
end
