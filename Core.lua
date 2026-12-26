local ADDON_NAME = ...
local HEARTHSTONE_ID = 6948

local QUALITY_DEFAULTS = {
    [0] = true,  -- Poor (gray trash)
    [1] = false, -- Common (white)
    [2] = false, -- Uncommon (green)
    [3] = false, -- Rare (blue)
    [4] = false, -- Epic (purple)
}

local QUALITY_LABELS = {
    [0] = "Poor",
    [1] = "Common",
    [2] = "Uncommon",
    [3] = "Rare",
    [4] = "Epic",
}

local QUALITY_ALIASES = {
    poor = 0,
    gray = 0,
    grey = 0,
    trash = 0,
    common = 1,
    white = 1,
    uncommon = 2,
    green = 2,
    greens = 2,
    rare = 3,
    blue = 3,
    blues = 3,
    epic = 4,
    purple = 4,
    purples = 4,
}

local function EnsureDefaults()
    ReadyToGoForeverDB = ReadyToGoForeverDB or {}
    if type(ReadyToGoForeverDB.qualities) ~= "table" then
        ReadyToGoForeverDB.qualities = {}
    end
    for quality, defaultVal in pairs(QUALITY_DEFAULTS) do
        if ReadyToGoForeverDB.qualities[quality] == nil then
            ReadyToGoForeverDB.qualities[quality] = defaultVal
        end
    end
    ReadyToGoForeverDB.qualities[0] = true
end

local function FormatMoney(copper)
    copper = math.max(0, math.floor(copper or 0))
    local gold = math.floor(copper / 10000)
    local silver = math.floor((copper % 10000) / 100)
    if gold > 0 then
        return string.format("%dg %ds", gold, silver)
    end
    return string.format("%ds %dc", silver, copper % 100)
end

local function GetBagVendorTotal()
    local total = 0
    local allowed = ReadyToGoForeverDB.qualities
    for bag = 0, 4 do
        local slots = C_Container.GetContainerNumSlots(bag) or 0
        for slot = 1, slots do
            local info = C_Container.GetContainerItemInfo(bag, slot)
            if info and info.hyperlink then
                local itemQuality, _, _, _, _, _, _, _, sellPrice =
                    select(3, C_Item.GetItemInfo(info.hyperlink))
                if itemQuality and allowed[itemQuality] and sellPrice and sellPrice > 0 then
                    total = total + (sellPrice * (info.stackCount or 1))
                end
            end
        end
    end
    return total
end

local function GetEquippedRepairCost()
    local total = 0
    for slot = 1, 18 do
        local data = C_TooltipInfo.GetInventoryItem("player", slot)
        if data and data.repairCost and data.repairCost > 0 then
            total = total + data.repairCost
        end
    end
    return total
end

local function GetHearthStatus()
    if (C_Item.GetItemCount(HEARTHSTONE_ID) or 0) == 0 then
        return "No Hearth"
    end
    local startTime, duration = C_Container.GetItemCooldown(HEARTHSTONE_ID)
    if startTime and duration and duration > 0 then
        local remaining = (startTime + duration) - GetTime()
        if remaining > 1 then
            return string.format("Hearth %dm", math.ceil(remaining / 60))
        end
    end
    return "Hearth ready"
end

local function GetRepairText()
    return "Repair: " .. FormatMoney(GetEquippedRepairCost())
end

local function GetVendorSellText()
    return "Vendor Sell: " .. FormatMoney(GetBagVendorTotal())
end

local bar = CreateFrame("Frame", "ReadyToGoForeverBar", UIParent, "BackdropTemplate")
bar:SetSize(370, 26)
bar:SetPoint("TOP", UIParent, "TOP", 0, -24)
bar:SetBackdrop({
    bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    edgeSize = 10,
    insets = { left = 2, right = 2, top = 2, bottom = 2 },
})
bar:SetBackdropColor(0.05, 0.05, 0.08, 0.8)
bar:SetMovable(true)
bar:EnableMouse(true)
bar:RegisterForDrag("LeftButton")
bar:SetScript("OnDragStart", bar.StartMoving)
bar:SetScript("OnDragStop", bar.StopMovingOrSizing)

local label = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
label:SetPoint("CENTER")

local function BuildSummary()
    return string.format(
        "%s · %s · %s",
        GetVendorSellText(),
        GetRepairText(),
        GetHearthStatus()
    )
end

local function Refresh()
    if not ReadyToGoForeverDB or not ReadyToGoForeverDB.qualities then return end
    label:SetText(BuildSummary())
end

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("BAG_UPDATE_DELAYED")
events:RegisterEvent("BAG_UPDATE_COOLDOWN")
events:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
events:RegisterEvent("UPDATE_INVENTORY_DURABILITY")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:SetScript("OnEvent", function(self, event, arg1)
    if event == "ADDON_LOADED" then
        if arg1 ~= ADDON_NAME then return end
        EnsureDefaults()
        Refresh()
    elseif event == "BAG_UPDATE_DELAYED" then
        C_Timer.After(0.2, Refresh)
    else
        Refresh()
    end
end)

C_Timer.NewTicker(15, Refresh)

SLASH_READYTOGOFOREVER1 = "/rtg"
SLASH_READYTOGOFOREVER2 = "/readytogo"
SlashCmdList.READYTOGOFOREVER = function(msg)
    EnsureDefaults()
    local cmd, arg = (msg or ""):lower():match("^(%S*)%s*(.-)$")

    if cmd == "vpadd" or cmd == "vpremove" then
        local q = QUALITY_ALIASES[arg]
        if q == nil then
            print("ReadyToGo Forever vendor price: use /rtg vpadd|vpremove poor|common|uncommon|rare|epic")
            return
        end
        if cmd == "vpremove" and q == 0 then
            print("ReadyToGo Forever vendor price: Poor (gray) items are always included")
            return
        end
        local include = cmd == "vpadd"
        ReadyToGoForeverDB.qualities[q] = include
        print(string.format(
            "ReadyToGo Forever vendor price: %s items are now %s the total",
            QUALITY_LABELS[q],
            include and "included in" or "excluded from"
        ))
        Refresh()
    elseif cmd == "vplist" then
        local parts = {}
        for q = 0, 4 do
            local state = ReadyToGoForeverDB.qualities[q] and "ON" or "off"
            parts[#parts + 1] = string.format("%s=%s", QUALITY_LABELS[q], state)
        end
        print("ReadyToGo Forever vendor price quality filters: " .. table.concat(parts, ", "))
    else
        local bind = GetBindLocation() or "Unknown"
        print(string.format("ReadyToGo Forever (%s): %s", bind, BuildSummary()))
    end
end
