# Changelog

## [Unreleased]

### Improved
- **Extra Sets and Custom Sets** The two pages now share the code that draws them, so a fix to one reaches the other. Nothing should look different.

### Fixed
- **Custom Sets search** Searching for a word such as raid, pvp or an expansion name now finds outfits with that word in their name, instead of an empty list.
- **Set Tracker** Looting and using items in a dungeon or raid no longer makes the open tracker read every set again each time, which could cause a stutter.
- **Sort Direction: Descending** The Sets and Extra Sets lists are now in the right order. Most longer lists came out jumbled.
- **Sets from a new expansion** Stay on the Sets lists when a patch adds an expansion the filter has no box for yet, instead of vanishing.
- **Heritage filter** Heritage armor is sorted under Heritage, and Darkmoon Faire and Legion Assault sets stay out of Raid, in every game language and not only English.
- **Outfit bar** Closes as a fight starts, instead of being stuck open until the fight ends.
- **Set piece alerts** Loot messages the game hides from addons are skipped instead of causing an error.

## [1.15.0] - 2026-12-02

### Added
- **WoW Forever** Lucky's Wardrobe now loads on WoW Forever. Features that need retail's set data or the Adventure Guide (Extra Sets, colour filters, the Set Tracker, tier token tooltips and Class Sets) are switched off there and listed last in settings under Not on WoW Forever.

### Improved
- **Patch 12.1.7** Updated for the new game patch, so the addon loads without being flagged out of date.
