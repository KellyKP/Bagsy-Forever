# Bagsy: Discovery Report and Implementation Map

> **v0.3.0 direction:** keep the vanilla window and chrome intact and add features around it. The custom frame, drawer, medallion and search art from earlier builds were dropped in favour of vanilla equivalents. The bag dock uses `LargeSideTabButtonTemplate`, `FlatPanelBackgroundTemplate` and the `ButtonFrameTemplateNoPortrait` NineSlice layout.

Source inspected: Blizzard UI source mirror, `forever` branch, client **1.60.1.71309**
(Interface 16001). Forever is the game type `camelot`, inside the Mainline UI family.
It loads `Mainline/ContainerFrame.lua` and then a small `Camelot/ContainerFrame.lua` override.
Line references below point at that branch.

---

## 1. Findings (spec section 32, items 1–20)

| # | Topic | What Forever actually has |
|---|-------|---------------------------|
| 1 | Combined Backpack frames/mixins | `ContainerFrameCombinedBags` (`ContainerFrameCombinedBagsMixin`, a `PortraitFrameFlatTemplate`). It owns a pool of `ContainerFrameItemButtonTemplate` buttons, `MoneyFrame`, `CountContainer.Count`, `SearchBoxIcon`, `PortraitButton`. Layout: `UpdateItemSlots` → `UpdateItemLayout` → `UpdateFrameSize`, with `ContainerFrame_GenerateFrame` as the entry point. 10 columns, 37 px slots, 5 px spacing. The Forever override uses the **bag's own icon for empty slots** in the combined view. |
| 2 | Controller bag navigation | SmartNavigation discovers every `Button` in a registered frame. The combined frame registers itself through `EventRegistry "ContainerFrame.OpenBag"` → `GamepadMode.FrameControlsManager:FrameShown`. Native bindings: D-pad = navigate, **A = Click**, **B = AttemptClose** (calls `SmartNavigationCloseHandler`). The combined frame adds a footer (`CreatePromptedBindingFooter`) with Manage Bag (Y), Select, Repair, Sell, Read, Open, Use, Equip, Collapse/Expand, More Actions, Search (View), Back. It also adds **LB/RB → previous/next bag button** (`Gamepad_SetCursorToBag`). |
| 3 | Inventory/container APIs | `C_Container.*` (GetContainerNumSlots, GetContainerNumFreeSlots → `free, bagFamily`, GetContainerItemInfo, PickupContainerItem, UseContainerItem, SortBags, SetItemSearch…), `PickupBagFromSlot`, `PutItemInBag`, `PutItemInBackpack`, `GetInventoryItemTexture`. Bag indexes: Backpack 0, Bag_1..Bag_4 = 1..4, ReagentBag 5, **Keyring −1** (`KEYRING_CONTAINER`, shown when CVar `showKeyring`). **No container data is a secret value**, so bag info stays readable in combat. |
| 4 | Bag assignment APIs | `C_Container.Get/SetBagSlotFlag(bag, Enum.BagSlotFlags.*)`. Forever offers exactly six assignment flags (`ContainerFrameUtil_EnumerateBagGearFilters`): Equipment, Consumables, Profession Goods, Junk, Quest Items, Reagents. Labels in `BAG_FILTER_LABELS`, icons in `BAG_FILTER_ICONS` (`bags-icon-*` atlases). The Backpack, reagent bag and profession bags cannot be assigned. |
| 5 | Ignore Cleanup | `C_Container.GetBackpackAutosortDisabled/SetBackpackAutosortDisabled` (backpack), `BagSlotFlags.DisableAutoSort` (bags). |
| 6 | Ignore Sell Junk | `C_Container.GetBackpackSellJunkDisabled/Set…` (backpack), `BagSlotFlags.ExcludeJunkSell` (bags). |
| 7 | Cleanup | `C_Container.SortBags()` with `SOUNDKIT.UI_BAG_SORTING_01`. It respects the flags above natively. The vanilla button uses atlases `bags-button-autosort-up/down`. |
| 8 | Search | The global `BagItemSearchBox` (`BagSearchBoxTemplate`). The game filters and fires `INVENTORY_SEARCH_UPDATE`. Buttons read `info.isFiltered` → `SetMatchesSearch`. In gamepad mode it is focused by the **View/Back (GAMEPAD_MENU_LEFT)** footer binding and gets its own footer. |
| 9 | New-item state/visuals | `C_NewItems.IsNewItem/RemoveNewItem`. Each button has `NewItemTexture` (`bags-glow-*` by quality), `flash` (`bags-glow-flash`) and `newitemglowAnim`. Handled by `UpdateNewItem`. |
| 10 | Bag-content highlight | `ContainerFrameCombinedBags:SetItemsMatchingBagHighlighted(bagID, bool)` shows each button's **`BagIndicator`**. In gamepad mode its atlas is `ItemSlotState_Focused`; with mouse/keyboard it is `Interface\Store\store-item-highlight`. It is triggered by `BagSlot.OnEnter/OnLeave`. |
| 11 | Item slot template | `ContainerFrameItemButtonTemplate`. In gamepad mode: `ItemSlotFrame_Default/Pressed/Disabled/Hover`, focus `ItemSlotState_Focused`. It also covers quest, junk, upgrade, cooldown, extended (authenticator) slot, and tooltips. `GetBagID()` returns `self.bagID or parent:GetID()`. |
| 12 | Bag slot templates | `GamepadBagBar` (Forever-only, parented to the combined frame) contains `GamepadBagSlotButtonTemplate` buttons for Backpack, Bag0–3, Reagent bag and Keyring. Atlases: `BagSlotFrame_Expanded_*` / `BagSlotFrame_Collapsed_*`. Native behavior: **A picks up or places a bag** (`PickupBagFromSlot` / `PutItemInBag`), Y opens the bag menu (assign / ignore / **Unequip Bag**), X collapses (`isCollapsed`). The count shows free slots. |
| 13 | Scrollbars | `MinimalScrollBar`, `WowScrollBox` exist. The vanilla combined bag **does not scroll**; it scales to fit (min 0.75). |
| 14 | Controller glyphs/prompts | `InputIconTextureFrameTemplate` with `:SetInputKey(GAMEPAD_FACE_BOTTOM …)` automatically follows the active controller icon set. The footer/input legend is Blizzard's. |
| 15 | Bag-related atlases (verified by use in Forever code) | `bags-icon-equipment/consumables/profession-goods/junk/questitem/reagents/multiple`, `bags-button-autosort-up/down`, `bags-glow-green/white/flash`, `bags-junkcoin`, `bags-roundhighlight`, `bag-arrow`, `ItemSlotFrame_*`, `ItemSlotState_Focused`, `BagSlotFrame_*`, `ui-hud-actionbar-iconframe-bags`. |
| 16 | Frame/border pieces | `PortraitFrameFlatTemplate` NineSlice. Dividers: `Options_HorizontalDivider`. Expand arrows: `Options_ListExpand_Right` / `Options_ListExpand_Right_Expanded`. Settings icon: `QuestLog-icon-setting`. Texture slicing: `Texture:SetTextureSliceMargins/SetTextureSliceMode`. |
| 17 | Protected actions/combat | `UseContainerItem` must run from a secure hardware path; Blizzard's own buttons and footer provide that. SmartNavigation's public setters are wrapped by `SecureHelper`: **addons may call them only while `C_RestrictedActions.IsAddOnRestrictionActive(Enum.AddOnRestrictionType.Combat)` is false**. `SelectButton` itself is secure-only. Addons move focus with `SmartNavigation:SetTargetButtonForFrame` (out of combat). Keys like `smartNavigationIgnored` and the custom cursor anchor are "settable without taint, only out of combat" through `SmartNavigation_*` helpers. |
| 18 | Events | `BAG_UPDATE`, `BAG_UPDATE_DELAYED`, `BAG_CONTAINER_UPDATE`, `BAG_SLOT_FLAGS_UPDATED`, `ITEM_LOCK_CHANGED`, `BAG_UPDATE_COOLDOWN`, `BAG_NEW_ITEMS_UPDATED`, `INVENTORY_SEARCH_UPDATE`, `PLAYER_REGEN_*`, `ADDON_RESTRICTION_STATE_CHANGED`. |
| 19 | Reagent/profession classification | **No API** sorts or groups reagents by profession. `SortBags` has no profession mode, and there is no reliable item→profession mapping without a hardcoded table. **Deferred** (see map). |
| 20 | Forever vs Retail differences | Keyring container (−1). `GamepadBagBar` inside the combined frame, with per-bag collapse. Gamepad-only footer prompts. Bag icon on empty combined slots. Four bag slots plus one reagent bag. Combat addon restrictions (`C_RestrictedActions`) gate SmartNavigation calls. Assignment flags limited to the six above (no expansion flags offered in the menu). |

## 2. Architecture decision

**Bagsy restyles and re-lays-out the vanilla `ContainerFrameCombinedBags`. It does not build a parallel item window.**

Why: controller item use (Use, Equip, Sell, Open, Read, Split, Destroy, Bind to Action Bar) goes through the vanilla footer's prompted bindings. Those are secure only because Blizzard created them. A separate addon window would have to re-create them, and its button presses would taint `UseContainerItem`, causing "Interface action blocked". The player-visible window is entirely Bagsy's chrome and layout. The working parts underneath are Blizzard's.

Taint rules the code follows:

* Only `hooksecurefunc` post-hooks and `HookScript`. **No fields are written onto Blizzard frames or buttons.** Addon state lives in addon tables.
* SmartNavigation is touched only through its public wrapped setters, and only outside the combat restriction. In combat, layout changes are queued and applied on `PLAYER_REGEN_ENABLED`.
* **No addon binding groups.** `GamepadMode.ActivateBindingGroup` inserts the set into the shared `InputBindingManager` stack. Blizzard's later rebinds walk that stack, so every key gets rebound from tainted code, and `SmartNavigation:Navigate()` (`EnsureIsSecure`) then drops D-pad input. This was the v0.1.0 D-pad bug. LB/RB now reuses vanilla's bag jump plus a post-hook redirect.
* **The vanilla footer always binds A** (`pickupAction` has default visibility ALWAYS). It only acts for item and bag buttons (`buttonContext` + `hasItem`/`isBag`), so addon buttons inside the bag window can never receive A. Setting those fields on addon buttons would taint the footer's per-selection binding rebuild, and with it the binding stack. Bagsy therefore exposes controller actions through vanilla buttons: the PortraitButton (Y → Combined Backpack menu, extended via `Menu.ModifyMenu`) and the GamepadBagBar buttons. Its own buttons are excluded with `SmartNavigation_MarkFrameIgnored`.
* **Menus and Settings from addon code are blocked in gamepad mode.** Opening a `Menu` from addon code runs FrameControlsManager's `MenuProxy.OnShow` handler tainted, so `SmartNavigation:SuspendCursor` (`EnsureIsSecure`) fails. `Settings.OpenToCategory` was likewise blocked in testing. Bagsy's own panel and dialog register through the wrapped `FrameControlsManager:FrameShown` instead.
* Bag flags are written straight through `C_Container`. Blizzard's own menu builders, which write into `ContainerFrameSettingsManager`, are not used.

## 3. Implementation map

### Reused directly from Blizzard
Item buttons (icon, count, quality, cooldown, lock, quest, junk, **new-item glow**, tooltip, pickup/drop, use, sell, compare). **`BagIndicator` bag-content highlight** (`SetItemsMatchingBagHighlighted`). `BagItemSearchBox` and its controller focus binding. The controller prompt footer and every item action. `GamepadBagBar` bag buttons (pick up, swap, equip, Y-menu, **Unequip Bag**, free-slot count). `C_Container.SortBags`. Bag assignment, Ignore Cleanup and Ignore Sell Junk state. MoneyFrame and token tracker. Vanilla fit-to-screen scaling and bottom-right anchoring. The Settings window and its controls. MenuUtil context menus, which are gamepad-navigable through FrameControlsManager.

### Recreated with Blizzard assets
Cleanup button (`bags-button-autosort-*`). Settings button (`QuestLog-icon-setting` on `ItemSlotFrame_*`). Drawer chevron (`bag-arrow`, rotated). Header content-type icons (`bags-icon-*`, otherwise the bag's real item icon). Dividers (`Options_HorizontalDivider`). The focused-header A-prompt (`InputIconTextureFrameTemplate`). The backpack icon (`Interface/Icons/Inv_misc_bag_08`, the vanilla combined-bag portrait).

### Implemented with supplied custom art (`Media/`)
`FrameMain.tga`: main dark leather frame (sliced). `DrawerPlate.tga`: lighter parchment drawer (sliced, ornaments kept). `HeaderNormal/HeaderFocus/HeaderMuted.tga`: section header plates. `ArrowExpanded/ArrowCollapsed.tga`: gold collapse triangles lifted from the supplied arrow buttons (they match the mockup; the vanilla boxed +/- did not). `Ring.tga`: medallion ring around the capacity control, centre cut out so the real icon shows. No text, counts, names or icons are baked into any texture.

### Deferred (API does not reliably support it)
* **Reagent Organization → Profession.** No API exists, and the spec forbids guessing or a hardcoded item database. The option is shown disabled with an explanation.
* **Scrolling inventory.** Vanilla scales instead. Re-parenting Blizzard item buttons into a scroll child would change `GetBagID()` fallbacks and SmartNavigation scroll handling. Collapsible sections are the space-management tool for v1.
* **Moving focus with LB/RB during combat.** SmartNavigation forbids addon focus changes then, so Bagsy opens the drawer and vanilla LB/RB walks the bags there.
* **Toggling vanilla's in-session bag collapse (`isCollapsed`).** Writing it from an addon would taint the bag frame's layout path. Bagsy's collapse is its own saved state. Vanilla's X-collapse on a drawer bag is still honoured (read-only).
