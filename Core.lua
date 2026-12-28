local ADDON_NAME = ...
local HEARTHSTONE_ID = 6948
local MIN_HEARTHSTONE_COOLDOWN_DURATION = 60
local debugEnabled = false
local BAG_ICON = "|TInterface\\Icons\\INV_Misc_Bag_10:14:14|t"
local COIN_ICON = "|TInterface\\Icons\\INV_Misc_Coin_01:14:14|t"
local REPAIR_ICON = "|TInterface\\MerchantFrame\\UI-Merchant-RepairIcons:14:14:0:0:128:64:36:72:0:36|t"
local HEARTHSTONE_ICON = "|TInterface\\Icons\\INV_Misc_Rune_01:14:14|t"
local READY_ICON = "|TInterface\\RaidFrame\\ReadyCheck-Ready:14:14|t"
local NOT_READY_ICON = "|TInterface\\RaidFrame\\ReadyCheck-NotReady:14:14|t"
local BAR_MIN_WIDTH = 120
local BAR_HORIZONTAL_PADDING = 24

local function DebugLog(category, message)
    if debugEnabled then
        print(string.format("ReadyToGo Forever debug [%s]: %s", category, message))
    end
end

local function FormatCooldown(minutes)
    return string.format("|cFFFF4040%dm|r", minutes)
end

local DISPLAY_FORMATTERS = {
    compact = {
        value = function(icon, _, value)
            return icon .. " " .. value
        end,
        hearth = {
            missing = HEARTHSTONE_ICON .. " " .. NOT_READY_ICON,
            ready = HEARTHSTONE_ICON .. " " .. READY_ICON,
            cooldown = function(minutes)
                return HEARTHSTONE_ICON .. " " .. FormatCooldown(minutes)
            end,
        },
    },
    words = {
        value = function(_, label, value)
            return label .. ": " .. value
        end,
        hearth = {
            missing = "|cFFFF4040No Hearth|r",
            ready = "Hearth ready",
            cooldown = function(minutes)
                return "Hearth " .. FormatCooldown(minutes)
            end,
        },
    },
    expanded = {
        value = function(icon, label, value)
            return icon .. " " .. label .. ": " .. value
        end,
        hearth = {
            missing = HEARTHSTONE_ICON .. " |cFFFF4040No Hearth|r",
            ready = HEARTHSTONE_ICON .. " Hearth ready " .. READY_ICON,
            cooldown = function(minutes)
                return HEARTHSTONE_ICON .. " Hearth " .. FormatCooldown(minutes)
            end,
        },
    },
}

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
    if not DISPLAY_FORMATTERS[ReadyToGoForeverDB.displayMode] then
        ReadyToGoForeverDB.displayMode = "compact"
    end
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

local function ForEachBagSlot(callback)
    for bag = 0, 4 do
        local slots = C_Container.GetContainerNumSlots(bag) or 0
        for slot = 1, slots do
            callback(bag, slot)
        end
    end
end

local function GetBagVendorTotal()
    local total = 0
    local allowed = ReadyToGoForeverDB.qualities
    ForEachBagSlot(function(bag, slot)
        local info = C_Container.GetContainerItemInfo(bag, slot)
        if info and info.hyperlink then
            local itemQuality, _, _, _, _, _, _, _, sellPrice =
                select(3, C_Item.GetItemInfo(info.hyperlink))
            if itemQuality and allowed[itemQuality] and sellPrice and sellPrice > 0 then
                total = total + (sellPrice * (info.stackCount or 1))
            end
        end
    end)
    return total
end

local function GetRepairCost()
    local equippedTotal = 0
    local bagTotal = 0
    local itemCosts = {}
    for slot = 1, 18 do
        local data = C_TooltipInfo.GetInventoryItem("player", slot)
        if data and data.repairCost and data.repairCost > 0 then
            equippedTotal = equippedTotal + data.repairCost
            if debugEnabled then
                itemCosts[#itemCosts + 1] = string.format(
                    "equipped:%d=%s",
                    slot,
                    tostring(data.repairCost)
                )
            end
        end
    end
    ForEachBagSlot(function(bag, slot)
        local data = C_TooltipInfo.GetBagItem(bag, slot)
        if data and data.repairCost and data.repairCost > 0 then
            bagTotal = bagTotal + data.repairCost
            if debugEnabled then
                itemCosts[#itemCosts + 1] = string.format(
                    "bag:%d:%d=%s",
                    bag,
                    slot,
                    tostring(data.repairCost)
                )
            end
        end
    end)
    local total = equippedTotal + bagTotal
    if debugEnabled then
        DebugLog("repair", string.format(
            "items=%s equippedCopper=%s bagCopper=%s totalCopper=%s",
            #itemCosts > 0 and table.concat(itemCosts, ",") or "none",
            tostring(equippedTotal),
            tostring(bagTotal),
            tostring(total)
        ))
    end
    return total
end

local function GetHearthStatus(displayMode, refreshSource)
    local hearthFormatter = DISPLAY_FORMATTERS[displayMode].hearth
    local itemCount = C_Item.GetItemCount(HEARTHSTONE_ID) or 0
    if itemCount == 0 then
        DebugLog("hearth",
            string.format("inCombat=%s source=%s itemCount=0 cooldown=not-queried",
                tostring(InCombatLockdown()),
                tostring(refreshSource)
            )
        )
        return hearthFormatter.missing
    end
    local startTime, duration, enabled = C_Container.GetItemCooldown(HEARTHSTONE_ID)
    local remaining
    if startTime and duration and duration > 0 then
        remaining = (startTime + duration) - GetTime()
    end
    DebugLog("hearth",
        string.format(
            "inCombat=%s source=%s itemCount=%s start=%s duration=%s enabled=%s remaining=%s",
            tostring(InCombatLockdown()),
            tostring(refreshSource),
            tostring(itemCount),
            tostring(startTime),
            tostring(duration),
            tostring(enabled),
            tostring(remaining)
        )
    )
    if startTime and duration and duration >= MIN_HEARTHSTONE_COOLDOWN_DURATION then
        if remaining > 1 then
            return hearthFormatter.cooldown(math.ceil(remaining / 60))
        end
    end
    return hearthFormatter.ready
end

local function GetRepairText(displayMode)
    local repairCost = FormatMoney(GetRepairCost())
    return DISPLAY_FORMATTERS[displayMode].value(REPAIR_ICON, "Repair", repairCost)
end

local function GetVendorSellText(displayMode)
    local vendorTotal = FormatMoney(GetBagVendorTotal())
    return DISPLAY_FORMATTERS[displayMode].value(BAG_ICON .. COIN_ICON, "Vendor Sell", vendorTotal)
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

local function BuildSummary(refreshSource)
    local displayMode = ReadyToGoForeverDB.displayMode
    return string.format(
        "%s · %s · %s",
        GetVendorSellText(displayMode),
        GetRepairText(displayMode),
        GetHearthStatus(displayMode, refreshSource)
    )
end

local function Refresh(refreshSource)
    if not ReadyToGoForeverDB or not ReadyToGoForeverDB.qualities then return end
    local summary = BuildSummary(refreshSource)
    DebugLog("refresh", string.format(
        "source=%s inCombat=%s summary=%s",
        tostring(refreshSource),
        tostring(InCombatLockdown()),
        summary
    ))
    label:SetText(summary)
    bar:SetWidth(math.max(
        BAR_MIN_WIDTH,
        math.ceil(label:GetStringWidth()) + BAR_HORIZONTAL_PADDING
    ))
end

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("BAG_UPDATE_DELAYED")
events:RegisterEvent("BAG_UPDATE_COOLDOWN")
events:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
events:RegisterEvent("UPDATE_INVENTORY_DURABILITY")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED")
events:SetScript("OnEvent", function(self, event, arg1, arg2, arg3)
    if event == "ADDON_LOADED" then
        if arg1 ~= ADDON_NAME then return end
        EnsureDefaults()
        Refresh(event)
    elseif event == "BAG_UPDATE_DELAYED" then
        C_Timer.After(0.2, function()
            Refresh("BAG_UPDATE_DELAYED (0.2s delay)")
        end)
    elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
        if debugEnabled and arg1 == "player" then
            local source = string.format("%s spellID=%s", event, tostring(arg3))
            DebugLog("event", source)
            Refresh(source)
        end
    else
        Refresh(event)
    end
end)

C_Timer.NewTicker(15, function()
    Refresh("15-second ticker")
end)

local function PrintHelp()
    print("ReadyToGo Forever commands:")
    print("/rtg - show the current summary, followed by your Hearthstone bind location")
    print("/rtg vp add <quality> - include a quality in vendor value")
    print("/rtg vp remove <quality> - exclude a quality from vendor value")
    print("/rtg vp list - show included quality filters")
    print("/rtg display <compact|words|expanded> - set display mode")
    print("/rtg display list - show the current mode and available modes")
    print("/rtg debug [on|off] - toggle or set diagnostic logging")
    print("Qualities: poor/gray/grey/trash, common/white, uncommon/green/greens, rare/blue/blues, epic/purple/purples")
end

SLASH_READYTOGOFOREVER1 = "/rtg"
SLASH_READYTOGOFOREVER2 = "/readytogo"
SlashCmdList.READYTOGOFOREVER = function(msg)
    EnsureDefaults()
    local cmd, arg = (msg or ""):lower():match("^%s*(%S*)%s*(.-)%s*$")

    if cmd == "help" then
        PrintHelp()
    elseif cmd == "debug" then
        if arg == "" then
            debugEnabled = not debugEnabled
        elseif arg == "on" then
            debugEnabled = true
        elseif arg == "off" then
            debugEnabled = false
        else
            print("ReadyToGo Forever: use /rtg debug, /rtg debug on, or /rtg debug off")
            return
        end
        print("ReadyToGo Forever: diagnostic logging " ..
            (debugEnabled and "enabled" or "disabled"))
        if debugEnabled then
            Refresh("debug command")
        end
    elseif cmd == "vp" then
        local subcommand, qualityName = arg:match("^(%S+)%s*(.-)$")
        if subcommand == "add" or subcommand == "remove" then
            local quality = QUALITY_ALIASES[qualityName]
            if quality == nil then
                print("ReadyToGo Forever: invalid quality. Use /rtg help for valid qualities.")
                return
            end
            if subcommand == "remove" and quality == 0 then
                print("ReadyToGo Forever vendor price: Poor (gray) items are always included")
                return
            end
            local include = subcommand == "add"
            ReadyToGoForeverDB.qualities[quality] = include
            print(string.format(
                "ReadyToGo Forever vendor price: %s items are now %s the total",
                QUALITY_LABELS[quality],
                include and "included in" or "excluded from"
            ))
            Refresh("quality command")
        elseif subcommand == "list" and qualityName == "" then
            local parts = {}
            for quality = 0, 4 do
                local state = ReadyToGoForeverDB.qualities[quality] and "ON" or "off"
                parts[#parts + 1] = string.format("%s=%s", QUALITY_LABELS[quality], state)
            end
            print("ReadyToGo Forever vendor price quality filters: " .. table.concat(parts, ", "))
        else
            print("ReadyToGo Forever: invalid vendor-price command. Use /rtg help.")
        end
    elseif cmd == "display" then
        if arg == "list" then
            print(string.format(
                "ReadyToGo Forever display mode: %s. Available modes: compact, words, expanded",
                ReadyToGoForeverDB.displayMode
            ))
            return
        end
        if not DISPLAY_FORMATTERS[arg] then
            print("ReadyToGo Forever: invalid display command or mode. Use /rtg help.")
            return
        end
        ReadyToGoForeverDB.displayMode = arg
        print("ReadyToGo Forever display mode set to " .. arg)
        Refresh("display command")
    elseif cmd == "" then
        local bind = GetBindLocation() or "Unknown"
        print(string.format("ReadyToGo Forever: %s (%s)", BuildSummary("slash command"), bind))
    else
        print("ReadyToGo Forever: unknown command. Use /rtg help.")
    end
end
