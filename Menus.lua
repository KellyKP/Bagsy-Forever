-- Bagsy: the Rename Bag dialog.
--
-- Assignment and the Ignore options live in BagOptions.lua (and Blizzard's own bag menus).

local _, ns = ...
local L = ns.L

--------------------------------------------------------------------------------
-- Rename dialog (Blizzard templates; registered with the gamepad frame manager)
--------------------------------------------------------------------------------

local dialog

local function CloseDialog()
	dialog:Hide()
end

local function AcceptDialog()
	ns.SetCustomName(dialog.bag, dialog.EditBox:GetText())
	dialog:Hide()
end

local function CreateDialog()
	dialog = CreateFrame("Frame", "BagsyRenameDialog", UIParent, "DefaultPanelFlatTemplate")
	dialog:SetSize(340, 150)
	dialog:SetPoint("CENTER", UIParent, "CENTER", 0, 120)
	dialog:SetClampedToScreen(true)
	dialog:SetFrameStrata("FULLSCREEN_DIALOG")
	dialog:EnableMouse(true)
	dialog:Hide()
	if dialog.TitleContainer and dialog.TitleContainer.TitleText then
		dialog.TitleContainer.TitleText:SetText(L.RENAME_BAG:gsub("%.%.%.$", ""))
	end

	dialog.Prompt = dialog:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	dialog.Prompt:SetPoint("TOPLEFT", 18, -34)
	dialog.Prompt:SetPoint("TOPRIGHT", -18, -34)
	dialog.Prompt:SetJustifyH("LEFT")
	dialog.Prompt:SetText(L.RENAME_PROMPT)

	local edit = CreateFrame("EditBox", nil, dialog, "InputBoxTemplate")
	edit:SetSize(290, 24)
	edit:SetPoint("TOP", dialog, "TOP", 0, -66)
	edit:SetAutoFocus(false)
	edit:SetMaxLetters(32)
	edit:SetScript("OnEnterPressed", AcceptDialog)
	edit:SetScript("OnEscapePressed", CloseDialog)
	dialog.EditBox = edit

	local accept = CreateFrame("Button", nil, dialog, "UIPanelButtonTemplate")
	accept:SetSize(120, 24)
	accept:SetPoint("BOTTOMRIGHT", dialog, "BOTTOM", -6, 14)
	accept:SetText(L.ACCEPT)
	accept:SetScript("OnClick", AcceptDialog)

	local cancel = CreateFrame("Button", nil, dialog, "UIPanelButtonTemplate")
	cancel:SetSize(120, 24)
	cancel:SetPoint("BOTTOMLEFT", dialog, "BOTTOM", 6, 14)
	cancel:SetText(L.CANCEL)
	cancel:SetScript("OnClick", CloseDialog)

	-- B on a controller: SmartNavigation calls this through its taint-safe optional-call helper.
	dialog.SmartNavigationCloseHandler = function()
		CloseDialog()
		return true
	end

	dialog:HookScript("OnShow", function(self)
		if GamepadMode and GamepadMode.FrameControlsManager and ns.IsGamepadUI() then
			GamepadMode.FrameControlsManager:FrameShown(self)
		end
	end)
	dialog:HookScript("OnHide", function(self)
		self.EditBox:ClearFocus()
		if GamepadMode and GamepadMode.FrameControlsManager and ns.IsGamepadUI() then
			GamepadMode.FrameControlsManager:FrameHidden(self)
		end
	end)
end

function ns:ShowRenameDialog(bag)
	if ns:IsRestricted() and ns.IsGamepadUI() then
		-- The frame manager will not take focus for addon frames in combat.
		ns:NotifyAfterCombat()
		return
	end
	if not dialog then
		CreateDialog()
	end
	dialog.bag = bag
	dialog.EditBox:SetText(ns.GetCustomName(bag) or "")
	dialog:Show()
	dialog.EditBox:SetFocus()
	dialog.EditBox:HighlightText()
end
