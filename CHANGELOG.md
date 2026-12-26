# Changelog

## 1.2.0

### New

- **By type layout:** a third inventory layout, beside By bag and Unified. Items are sorted into
  Quest, Equipment, Consumables, Trade Goods, Ammo, Keys, Junk and Other, with your empty slots
  at the bottom. The order holds still while your bags are open, so looting never moves things
  under the cursor, and sorts again the next time you open them. Fold a category away from its
  header (click, or A / Y with a controller); LB / RB jump between categories. Item tooltips
  say which bags hold the item.
- **Unify stacks:** several stacks of the same item show as one slot with the total in its
  corner, and its tooltip says how many bag spaces they use. By bag merges within each bag; By
  type and Unified merge across all your bags. On by default; switch it off on the General tab
  or in the cog menu (do that to rearrange those stacks).
- **Cog quick menu:** the settings cog in the title bar now opens a menu: pick the layout, turn
  Unify stacks on or off, show or open the bag dock, or go straight to any settings page.
- **RT jumps to the settings cog** with a controller, and RT again takes you back to where you
  were.
- **LT opens and closes the bag dock** with a controller, with the cursor on the first bag.
- **Hide the bag dock:** "Show the bag dock" on the Bag Dock tab. With it off there's no dock
  and no tab; LT, the cog menu or the dock key binding still bring it out for a moment.
- **Ammo counter looks:** Slot (as before, still the default), Plate (the icon and the full count
  on a dark plate) or Number (a small icon and a big count). Pick one on the Ammo tab, with a
  live preview.
- **Settings per character:** a hunter can have the ammo counter and a mage none. Your current
  settings are copied to each character the first time it logs in, so nothing changes until you
  change it. The welcome screen still shows once per account.
- Every new option can be switched off on its settings tab.

### Changed

- Quest item badges and progress now also cover ordinary items a quest asks you to collect,
  like a reagent or meat ("Crisp Spider Meat: 2/5"), not just items the game marks as quest
  items: a gold border and "?" with the count while you're collecting, green with a checkmark
  once you have enough. In the By type layout they're listed under Quest while the quest is in
  your log.
- The ammo counter now moves with **Shift-drag**, so a stray drag never moves it. This replaces
  the "Lock it in place" setting.

### Fixed

- Bag sections no longer slide up under the search box when another addon adds a line to the bag
  window (BootyBayBroker's bag value under the money, for example).
- When the bag dock lies along the top of the window, its tab now tucks behind the title bar
  instead of drawing over it.
- Bagsy's menus (bag options, the cog menu) and the rename box never go off screen: near an edge
  they open on the side that has room.

## 1.1.1

- When the bag window is too short for the bag dock (a backpack and little else), the dock lies
  along the window's top instead of hanging below it, sliding up from behind the title bar. Its
  tab sits at the right end, clear of the portrait. Taller windows keep the dock on the left.
- Quest item badges no longer mark an item "safe to remove" when its quest names it loosely:
  quest text rarely spells out a delivery item's full name ("A Letter to Grelin Whitebeard" is
  "this letter to Grelin Whitebeard"). A quest that names the item without "A"/"The", or names
  all its distinctive words, now counts.

## 1.1.0

- Quest item badges: a quest item you're still collecting gets a gold "?" next to Blizzard's
  gold border; one you have enough of for your quests gets a green border and a checkmark
  ("Ready to turn in" in its tooltip); one that no quest in your log needs any more gets a red
  border and a "?" ("safe to remove"). Items that start a quest keep Blizzard's "!". On by
  default; turn it off with "Quest item badges" in the settings.
- Quest progress on quest items: where the stack number goes, a quest item an objective counts
  shows that progress, "8/15", in green once complete. Turn it off with "Quest progress on
  items" in the settings.
- Ammo counter: for characters whose ranged weapon uses ammo, a movable on-screen badge shaped
  like an inventory slot: your ammo's icon with the total in the corner (shortened past 999, like
  1.3k, with the exact number in its tooltip). Yellow below 200, red below 50; with no ammo
  equipped, the empty ammo slot and a red 0. Drag it with the mouse; lock it or turn it off in
  the settings; `/bagsy ammo reset` or "Reset position" moves it back.
- Move the bag window by dragging its title bar. The move lasts until the window closes; it
  always opens in Blizzard's default spot. The Combined Backpack menu now opens from the
  portrait circle only, not from anywhere on the title bar.
- New settings window: tabs for General, Quest Items, Bag Dock, Ammo, Controller and Bags;
  switches and segmented choices with a short note under each; previews of the quest badges and
  the ammo counter; and a Bags page to rename bags and move them up or down. With a controller,
  LB / RB switch tabs, and the button hints use the game's own controller icons.
- Welcome screen, shown once (a few seconds after login, never in combat): what Bagsy does,
  and the main choices (layout, quest badges and progress, ammo counter, LB / RB). Bring it
  back with `/bagsy welcome` or "Show the welcome screen" on the settings' General tab.

## 1.0.0

First release.

- Blizzard's Combined Backpack with bag sections (or a unified grid), each headed by the bag's
  icon, name and used / total.
- Slide-out bag dock with its own art, opened with the backpack tab; the keyring sits on the key
  plate once a character has one.
- Bag options per bag (Assign To, Ignore Clean Up / Sell Junk, Move Up / Move Down, Rename,
  Empty & Unequip), styled like the game's menus and usable with a controller.
- Swap bags by drag and drop or Move Up / Down; names and assignments follow the bag.
- Empty & Unequip, also run by Blizzard's own Unequip on a bag that still holds items, with a
  room check first.
- Padlocks on locked items; `/bagsy locks`.
- Settings cog in the title bar; settings panel with bag names; key bindings.
- Full controller support: LB / RB jump between bags, headers and Bagsy's buttons act on A / Y.
