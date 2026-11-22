-- luacheck: globals LuckysWardrobe LuckyUtils LuckySettings LuckyPromo LuckyStrings
--
-- Builds the settings panel against a recording fake, as retail and as WoW
-- Forever, to check where the rows for what Forever lacks end up.

local function newGroup(title)
    local group = { title = title, rows = {}, byLabel = {} }
    local function record(kind)
        return function(self, opts)
            local row = { kind = kind, opts = opts }
            self.rows[#self.rows + 1] = row
            if type(opts) == "table" and opts.label then self.byLabel[opts.label] = row end
            return self
        end
    end
    for _, kind in ipairs({ "Toggle", "Select", "Slider", "Button", "MultiSelect", "Notice", "Section" }) do
        group[kind] = record(kind)
    end
    return group
end

local groups
LuckySettings = { NewRichPanel = function()
    return {
        Group = function(_, title) local g = newGroup(title); groups[#groups + 1] = g; return g end,
        Finalize = function() end,
    }
end }
LuckyPromo = { AddToRichGroup = function() end }
LuckyStrings = { New = function(_, tbl) return tbl end }

local function build(mainline)
    groups = {}
    LuckyUtils = { IsMainline = function() return mainline end }
    LuckysWardrobe = nil
    dofile("src/Strings.lua")
    dofile("src/Defaults.lua")
    LuckysWardrobe.Classes = { All = function() return {} end }
    LuckysWardrobe.Catalyst = { IsAvailable = function() return false end }
    dofile("src/Settings.lua")
    LuckysWardrobe.Settings:Init(setmetatable({ hiddenSetClasses = {} }, { __index = LuckysWardrobe.DB_DEFAULTS }))
    local byTitle = {}
    for _, g in ipairs(groups) do byTitle[g.title] = g end
    return byTitle
end

local retail = build(true)
local S = LuckysWardrobe.Strings.settings
assert(not retail[S.groups.notOnForever], "retail has no Forever group")
assert(retail[S.groups.setTracker], "retail keeps the Set Tracker")
assert(retail[S.groups.appearances].byLabel[S.raidSetGrid.label], "retail keeps the raid grid in Appearances")
assert(retail[S.groups.tooltips].byLabel[S.tooltipTokenNeeds.label], "and token needs in Tooltips")

local forever = build(false)
local unavailable = groups[#groups]
assert(unavailable.title == S.groups.notOnForever, "Forever ends on the unavailable group")
assert(not forever[S.groups.setTracker], "the Set Tracker is not built on Forever")
assert(not forever[S.groups.appearances].byLabel[S.raidSetGrid.label], "the raid grid leaves Appearances")
assert(forever[S.groups.appearances].byLabel[S.trackSets.label], "while set tracking stays")
assert(not forever[S.groups.tooltips].byLabel[S.tooltipTokenNeeds.label], "token needs leave Tooltips")
assert(forever[S.groups.tooltips].byLabel[S.tooltipModel.label], "while the preview model stays")

for _, label in ipairs({ S.raidSetGrid.label, S.tooltipTokenNeeds.label, S.showInstanceSets.label, S.alertSetPiece.label }) do
    local row = unavailable.byLabel[label]
    assert(row and row.opts.disabled, label .. " is shown greyed out")
end
assert(unavailable.byLabel[S.tooltipTokenNeedsWithATT.label].opts.parent == S.tooltipTokenNeeds.label,
    "a child row stays under its greyed parent")
assert(not unavailable.byLabel[S.resetPosition.label], "buttons for a missing feature are left out")

print("Lucky's Wardrobe settings Forever test passed")
