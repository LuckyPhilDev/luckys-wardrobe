-- luacheck: globals AutoScalingFontStringMixin GetUICameraInfo IsUnitModelReadyForUI Mixin Model_ApplyUICamera PlaySound QUESTION_MARK_ICON SOUNDKIT WardrobeSetsDetailsModelMixin

-- Lucky's Wardrobe: the frame both of the addon's own Appearances pages are
-- built on. A list with a search box down the left, and on the right the chosen
-- set on your character with its name, its counts and its pieces over the top.
-- What goes in the list and what is said about a set is up to each page.
LuckysWardrobe = LuckysWardrobe or {}
LuckysWardrobe.SetPage = {}

local SetPage = LuckysWardrobe.SetPage

-- The smallest the Sets tab lets a set name shrink to before it gives up and
-- wraps it instead.
local NAME_MIN_LINE_HEIGHT = 16

-- How far above a row of piece icons the strip of art behind it starts.
local PIECE_ROW_BACKGROUND_RISE = 16

-- The top corner of the details pane, where the Sets tab parks its variant
-- dropdown. Here the preview slots button holds the corner, and a page with a
-- dropdown hangs it beside that.
local DETAILS_CORNER_X = -10
local DETAILS_CORNER_Y = -8

--- Builds the page's frames, hidden, and hands back the parts by name. The page
--- supplies ui.Display(entry), which is called with ui.selected whenever the
--- model has to be dressed again.
function SetPage.Create(wardrobe, frameName, strings)
    local page = CreateFrame("Frame", frameName, wardrobe)
    page:SetPoint("TOPLEFT", 4, -60)
    page:SetPoint("BOTTOMRIGHT", -6, 5)

    local ui = { page = page }

    local leftInset = CreateFrame("Frame", nil, page, "InsetFrameTemplate")
    leftInset:SetWidth(260)
    leftInset:SetPoint("TOPLEFT")
    leftInset:SetPoint("BOTTOMLEFT")

    local rightInset = CreateFrame("Frame", nil, page, "CollectionsBackgroundTemplate")
    rightInset:SetPoint("TOPLEFT", leftInset, "TOPRIGHT", 22, 0)
    rightInset:SetPoint("BOTTOMRIGHT")
    rightInset.BGCornerTopLeft:Hide()
    rightInset.BGCornerTopRight:Hide()

    local searchBox = CreateFrame("EditBox", nil, page, "SearchBoxTemplate")
    searchBox:SetSize(145, 20)
    searchBox:SetPoint("TOPLEFT", 15, -9)
    ui.searchBox = searchBox

    local listContainer = CreateFrame("Frame", nil, page)
    listContainer:SetSize(255, 499)
    listContainer:SetPoint("TOPLEFT", 3, -36)
    listContainer:SetFrameStrata("HIGH")

    local scrollBox = CreateFrame("Frame", nil, listContainer, "WowScrollBoxList")
    scrollBox:SetAllPoints()
    ui.scrollBox = scrollBox

    local scrollBar = CreateFrame("EventFrame", nil, listContainer, "MinimalScrollBar")
    scrollBar:SetPoint("TOPLEFT", scrollBox, "TOPRIGHT", 8, 31)
    scrollBar:SetPoint("BOTTOMLEFT", scrollBox, "BOTTOMRIGHT", 8, -1)
    ui.scrollBar = scrollBar

    ui.emptyText = leftInset:CreateFontString(nil, "OVERLAY", "GameFontDisable")
    ui.emptyText:SetPoint("CENTER")
    ui.emptyText:SetWidth(220)
    ui.emptyText:SetText(strings.empty)

    -- Being shown rebuilds the player's figure from scratch, and anything put
    -- on a figure still on its way is dropped, so a dress that lands while
    -- this is up has to be asked for again once the figure arrives.
    local modelLoading

    local model = CreateFrame("DressUpModel", nil, page)
    Mixin(model, WardrobeSetsDetailsModelMixin)
    model:SetPoint("TOPLEFT", rightInset, "TOPLEFT", 3, -3)
    model:SetPoint("BOTTOMRIGHT", rightInset, "BOTTOMRIGHT", -4, 3)
    model:SetScript("OnShow", function(self)
        modelLoading = true
        self.OnShow(self)
    end)
    model:SetScript("OnUpdate", model.OnUpdate)
    model:SetScript("OnMouseDown", model.OnMouseDown)
    model:SetScript("OnMouseUp", model.OnMouseUp)
    model:SetScript("OnMouseWheel", model.OnMouseWheel)
    ui.model = model

    -- Dressing the model is the most expensive thing a page does, and what a
    -- set is made of never changes on its own. Only a different set, or a model
    -- that has been rebuilt underneath us, is worth redressing for.
    local dressedKey

    local function redress()
        dressedKey = nil
        ui.Display(ui.selected)
    end

    -- The first dress after a show goes onto a figure that is still loading,
    -- and is dropped with it, so the set on screen is dressed again once the
    -- figure lands. A frame later rather than here: pieces put on while the
    -- load is still settling are wiped with it, the same reason the tooltip
    -- preview waits a frame before dressing. The loads that come of dressing
    -- are left alone, or every piece going on would strip and redress in a
    -- loop.
    model:SetScript("OnModelLoaded", function(self)
        self.OnModelLoaded(self)
        if not modelLoading then return end
        modelLoading = false
        C_Timer.After(0, redress)
    end)
    model:OnLoad()
    model:Hide()

    local detailsFrame = CreateFrame("Frame", nil, page)
    detailsFrame:SetPoint("TOPLEFT", rightInset, "TOPLEFT", 0, -3)
    detailsFrame:SetPoint("BOTTOMRIGHT", rightInset, "BOTTOMRIGHT", -3, 2)
    -- Relative to the model, not a fixed level: the model fills the same area
    -- and takes the mouse, so anything below it stops receiving hover.
    detailsFrame:SetFrameLevel(model:GetFrameLevel() + 10)
    detailsFrame:Hide()
    ui.detailsFrame = detailsFrame

    -- The Sets tab shrinks a long set name to keep it on one line, and only
    -- wraps it, smaller again, when even the smallest size will not fit. A saved
    -- outfit is named by whoever saved it, so the pages meet longer names than
    -- the game's own sets ever have.
    local nameText = detailsFrame:CreateFontString(nil, "OVERLAY", "Fancy24Font")
    nameText:SetPoint("TOP", 0, -37)
    nameText:SetWidth(380)
    nameText:SetTextColor(1, 0.82, 0)
    Mixin(nameText, AutoScalingFontStringMixin)
    nameText:SetMaxLines(1)
    nameText:SetMinLineHeight(NAME_MIN_LINE_HEIGHT)

    local longNameText = detailsFrame:CreateFontString(nil, "OVERLAY", "Fancy16Font")
    longNameText:SetPoint("TOP", 0, -30)
    longNameText:SetWidth(380)
    longNameText:SetTextColor(1, 0.82, 0)
    longNameText:SetMaxLines(2)
    longNameText:Hide()

    ui.countsText = detailsFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    ui.countsText:SetWidth(380)

    local modelFade = detailsFrame:CreateTexture(nil, "BACKGROUND")
    modelFade:SetAtlas("transmog-set-model-cutoff-fade")
    modelFade:SetHeight(178)
    modelFade:SetPoint("TOPLEFT", 2, 0)
    modelFade:SetPoint("TOPRIGHT")

    ui.previewSlotsButton = LuckysWardrobe.PreviewSlots:CreateButton(detailsFrame)
    ui.previewSlotsButton:SetPoint("TOPRIGHT", detailsFrame, "TOPRIGHT", DETAILS_CORNER_X, DETAILS_CORNER_Y)

    local detailsText = rightInset:CreateFontString(nil, "OVERLAY", "GameFontDisable")
    detailsText:SetPoint("CENTER")
    detailsText:SetWidth(340)
    detailsText:SetText(strings.select)

    -- A name that fits once shrunk stays on its one line; one that still will
    -- not fit wraps onto two smaller ones. Answers the line the rest of the
    -- details hang from, since the two sit at different heights.
    function ui.ShowName(name)
        nameText:SetText(name)
        local wrap = nameText:IsTruncated()
        nameText:SetShown(not wrap)
        longNameText:SetShown(wrap)
        if wrap then longNameText:SetText(name) end
        return wrap and longNameText or nameText
    end

    --- Shows the details pane for a set, or the prompt to choose one for nil.
    function ui.ShowDetails(shown)
        model:SetShown(shown)
        detailsFrame:SetShown(shown)
        detailsText:SetShown(not shown)
        if not shown then dressedKey = nil end
    end

    --- Whether the model has to be dressed to wear this set, which from here on
    --- it counts as wearing.
    function ui.NeedsDressing(key)
        local needed = dressedKey ~= key
        dressedKey = key
        return needed
    end

    function ui.RefreshCamera()
        local detailsCameraID = C_TransmogSets.GetCameraIDs()
        if not detailsCameraID then return end

        model:RefreshCamera()
        Model_ApplyUICamera(model, detailsCameraID)
        if model.cameraID ~= detailsCameraID then
            model.cameraID = detailsCameraID
            model.defaultPosX, model.defaultPosY, model.defaultPosZ, model.yaw = GetUICameraInfo(detailsCameraID)
        end
    end

    local itemFrames = {}
    local rowBackgrounds = {}

    -- One strip of Blizzard's icon-row art per row of pieces, built as the rows
    -- are needed. The art is a single strip, so a set wide enough to wrap gets
    -- another laid under each row rather than one row of pieces framed and the
    -- rest floating over the model.
    local function showRowBackground(row, y)
        local background = rowBackgrounds[row]
        if not background then
            background = detailsFrame:CreateTexture(nil, "BORDER")
            background:SetAtlas("transmog-set-iconrow-background", true)
            background:SetPoint("TOP", 0, y)
            rowBackgrounds[row] = background
        end
        background:Show()
    end

    local pieceTooltip, hidePieceTooltip = LuckysWardrobe.ExtraSets.PieceTooltips(page)
    local pieceClick =
        LuckysWardrobe.ExtraSets.PieceClicks(function() return ui.selected and ui.selected.name end)
    ui.HidePieceTooltip = hidePieceTooltip

    local function getItemFrame(index)
        if itemFrames[index] then return itemFrames[index] end

        local itemFrame = CreateFrame("Button", nil, detailsFrame)
        itemFrame:SetSize(32, 32)
        itemFrame:RegisterForClicks("LeftButtonUp")
        itemFrame.icon = itemFrame:CreateTexture(nil, "BORDER")
        itemFrame.icon:SetSize(28, 28)
        itemFrame.icon:SetPoint("CENTER")
        itemFrame.border = itemFrame:CreateTexture(nil, "OVERLAY")
        -- The border art is wider than the icon and off-centre within itself, so
        -- Blizzard hangs it by its right edge rather than its middle. Centring it
        -- instead leaves the frame sitting beside the icon it frames.
        itemFrame.border:SetPoint("RIGHT", itemFrame.icon, "CENTER", 20, 1)
        itemFrame:SetScript("OnEnter", pieceTooltip)
        itemFrame:SetScript("OnLeave", hidePieceTooltip)
        itemFrame:SetScript("OnClick", pieceClick)
        itemFrames[index] = itemFrame
        return itemFrame
    end

    --- Lays the pieces out under the name, as many as the pane has room for.
    --- Answers the places it filled and how many pieces it had to leave off.
    function ui.ShowPieces(pieces)
        for _, itemFrame in ipairs(itemFrames) do itemFrame:Hide() end
        for _, background in ipairs(rowBackgrounds) do background:Hide() end

        local places, leftOff = LuckysWardrobe.ExtraSets.PieceLayout(#pieces)
        for index, place in ipairs(places) do
            showRowBackground(place.row, place.y + PIECE_ROW_BACKGROUND_RISE)

            local piece = pieces[index]
            local itemFrame = getItemFrame(index)
            local collected = piece.state == "collected"
            local sourceID = piece.state ~= "unavailable" and piece.sourceID or nil
            itemFrame.piece = piece
            itemFrame.icon:SetTexture(
                sourceID and C_TransmogCollection.GetSourceIcon(sourceID) or QUESTION_MARK_ICON)
            itemFrame.icon:SetDesaturated(not collected)
            itemFrame.icon:SetAlpha(collected and 1 or 0.3)
            itemFrame.border:SetAtlas(collected and "loottab-set-itemborder-green" or "loottab-set-itemborder-white", true)
            itemFrame.border:SetDesaturated(not collected)
            -- The Sets tab fades the frame with the icon it holds, or an
            -- uncollected piece reads as a bright frame around nothing.
            itemFrame.border:SetAlpha(collected and 1 or 0.3)
            itemFrame:ClearAllPoints()
            itemFrame:SetPoint("TOP", detailsFrame, "TOP", place.x, place.y)
            itemFrame:Show()
            LuckysWardrobe.TrackedAppearances:Mark(itemFrame, sourceID)
        end
        return places, leftOff
    end

    local function selectEntry(entry)
        ui.Display(entry)
        scrollBox:ForEachFrame(function(button)
            local listed = button:GetElementData()
            button.SelectedTexture:SetShown(ui.selected and listed.key == ui.selected.key)
        end)
    end

    --- Fills in what every row of the list does alike. row says what is this
    --- page's own: icon, complete, missing (sources), and track() for a
    --- shift-click.
    function ui.FillRow(button, entry, row)
        LuckysWardrobe.Utils.ColourSetName(button, row.complete, entry.collected)
        button.IconFrame.Icon:SetTexture(row.icon or QUESTION_MARK_ICON)
        button.IconFrame.Icon:SetDesaturated(entry.collected == 0)
        button.IconFrame.Cover:SetShown(not row.complete)
        button.IconFrame.Favorite:Hide()
        button.New:Hide()
        LuckysWardrobe.TrackedAppearances:MarkSet(button, row.missing)
        button.SelectedTexture:SetShown(ui.selected and entry.key == ui.selected.key)

        local showProgress = not entry.loading and entry.collected > 0 and not row.complete
        button.ProgressBar:SetShown(showProgress)
        if showProgress then button.ProgressBar:SetWidth(204 * entry.collected / entry.total) end

        button:SetScript("OnClick", function(_, buttonName)
            if buttonName ~= "LeftButton" then return end
            if LuckysWardrobe.SetTracking:HandlesShiftClick(buttonName) then
                row.track()
                return
            end
            selectEntry(entry)
            PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
        end)
        button.IconFrame:SetScript("OnLeave", function() GameTooltip:Hide() end)
    end

    --- Holds on to the chosen set while the list changes around it, and falls
    --- back to the first one when it is no longer there.
    function ui.KeepSelection(entries)
        local selectedKey = ui.selected and ui.selected.key
        ui.selected = entries[1]
        for _, entry in ipairs(entries) do
            if entry.key == selectedKey then
                ui.selected = entry
                return
            end
        end
    end

    -- A changed slot choice outdates whatever the model is wearing, wherever
    -- it was changed from, so the memory of what it wears goes even while the
    -- page is off screen and the set on screen is dressed again on the spot.
    LuckysWardrobe.PreviewSlots:OnChanged(function()
        dressedKey = nil
        if page:IsShown() then ui.Display(ui.selected) end
    end)

    page.RefreshCameras = ui.RefreshCamera
    page.OnSearchUpdate = function() end
    -- Blizzard retries this every frame until it answers true, so it has to say
    -- no while the model is not ready rather than redressing on every frame.
    page.OnUnitModelChangedEvent = function()
        if not IsUnitModelReadyForUI("player") then return false end

        model:RefreshUnit()
        model.cameraID = nil
        model:UpdatePanAndZoomModelType()
        -- A fresh model wears nothing, whatever it was showing before.
        redress()
        return true
    end

    LuckysWardrobe.EllesmereSkin.Apply(function(skin)
        skin.Inset(leftInset)
        skin.Inset(rightInset)
        skin.EditBox(searchBox)
        skin.ScrollBar(scrollBar)
    end)

    page:Hide()
    return ui
end
