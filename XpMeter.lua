print("Starting to load XpMeter")

if not XpMeterDB then
    XpMeterDB = {}
end

local function FormatNumber(n) -- credit http://richard.warburton.it
	local left,num,right = string.match(n,'^([^%d]*%d)(%d*)(.-)$')
	return left..(num:reverse():gsub('(%d%d%d)','%1.'):reverse())..right
end

-- Create the frame (small, transparent, headerless)
local XpMeterFrame = CreateFrame("Frame", "XpMeterFrame", UIParent, "BackdropTemplate")
XpMeterFrame:RegisterEvent("CHAT_MSG_COMBAT_XP_GAIN")
XpMeterFrame:RegisterEvent("PLAYER_LOGIN")
XpMeterFrame:SetScript("OnEvent", function(self, event, ...)
    if event == "CHAT_MSG_COMBAT_XP_GAIN" then
        local msg = tostring(...)
        HandleXpChatMessage(msg)
        return
    end
    if event == "PLAYER_LOGIN" then
        ResetSession()
        return
    end
end)

-- Positioning and sizing (compact, more transparent)
XpMeterFrame:SetSize(180, 116)
XpMeterFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
-- Subtle transparent backdrop (no border)
XpMeterFrame:SetBackdrop({ bgFile = "Interface\\ChatFrame\\ChatFrameBackground", edgeFile = nil, tile = false })
XpMeterFrame:SetBackdropColor(0, 0, 0, 0.12)
XpMeterFrame:SetBackdropBorderColor(0, 0, 0, 0) 

-- Make the frame draggable
XpMeterFrame:EnableMouse(true)
XpMeterFrame:SetMovable(true)
XpMeterFrame:RegisterForDrag("LeftButton")
XpMeterFrame:SetScript("OnDragStart", function(self)
	self:StartMoving()
end)
XpMeterFrame:SetScript("OnDragStop", function(self)
	self:StopMovingOrSizing()
end)
XpMeterFrame:SetScript("OnShow", function()
        PlaySound(808)
end)
XpMeterFrame:SetScript("OnHide", function()
        PlaySound(808)
end)

-- Helper to format seconds into HH:MM:SS
local function FormatSeconds(seconds)
    seconds = tonumber(seconds) or 0
    local h = math.floor(seconds / 3600)
    local m = math.floor((seconds % 3600) / 60)
    local s = seconds % 60
    return string.format("%02d:%02d:%02d", h, m, s)
end


-- Update elapsed timer every second
local function UpdateXpPerHour()
    if not XpMeterDB.loginGetTime or not XpMeterDB.totalSessionXp then
        if XpMeterFrame.xpPerHour then
            XpMeterFrame.xpPerHour:SetText("XP/hr: N/A")
        end
        return
    end
    local secs = math.floor(GetTime() - XpMeterDB.loginGetTime)
    if secs <= 0 then
        if XpMeterFrame.xpPerHour then
            XpMeterFrame.xpPerHour:SetText("XP/hr: N/A")
        end
        return
    end
    local xp = XpMeterDB.totalSessionXp or 0
    local rate = math.floor((xp * 3600) / secs + 0.5)
    local xpFromKills = XpMeterDB.totalSessionXpFromKills or 0
    local killRate = 0  
    killRate = math.floor((xpFromKills * 3600) / secs + 0.5)

    if XpMeterFrame.xpPerHour then
        XpMeterFrame.xpPerHour:SetText("XP/hr: " .. FormatNumber(rate) .. " (" .. FormatNumber(killRate) .. " from kills)")
    end
    
end



local function UpdateLevelInfo()
    local maxXP = UnitXPMax("player") or 0
    local curXP = UnitXP("player") or 0
    if maxXP == 0 then
        if XpMeterFrame.xpToLevel then XpMeterFrame.xpToLevel:SetText("To Level: N/A") end
        if XpMeterFrame.rested then XpMeterFrame.rested:SetText("Rested: N/A") end
        if XpMeterFrame.repsNeeded then XpMeterFrame.repsNeeded:SetText("Reps: N/A") end
        return
    end
    local toLevel = maxXP - curXP
    local pctMissing = math.floor((toLevel / maxXP) * 100 + 0.5)
    local curPct = math.floor((curXP / maxXP) * 100 + 0.5)
    local rested = GetXPExhaustion() or 0
    local restedPct = math.floor((rested / maxXP) * 100 + 0.5)
    if XpMeterFrame.xpToLevel then
        XpMeterFrame.xpToLevel:SetText("To Level: " .. FormatNumber(toLevel) .. " (" .. pctMissing .. "%)")
    end
    if XpMeterFrame.rested then
        XpMeterFrame.rested:SetText("Rested: " .. FormatNumber(rested) .. " (" .. restedPct .. "%)")
    end
    local last = XpMeterDB.lastXpEvent or 0
    local lastKill = XpMeterDB.lastXpKillEvent or 0
    if (last <= 0) then
        if XpMeterFrame.repsNeeded then XpMeterFrame.repsNeeded:SetText("Reps: N/A") end
    else
        if (lastKill <= 0) then
            if XpMeterFrame.repsNeeded then XpMeterFrame.repsNeeded:SetText("Reps: N/A") end
        else
            local reps = math.ceil(toLevel / last)
            local repsFromKill = math.ceil(toLevel / lastKill)
            if XpMeterFrame.repsNeeded then XpMeterFrame.repsNeeded:SetText("Reps: " .. reps .. " (From kill: " .. repsFromKill .. ")") end
        end
    end
    if XpMeterFrame.lastXpEvent then XpMeterFrame.lastXpEvent:SetText("Last XP: " .. (XpMeterDB.lastXpEvent or "None") .. " (From kill: " .. (XpMeterDB.lastXpKillEvent or "None") .. ")") end

end

do
    local elapsedAccumulator = 0
    XpMeterFrame:SetScript("OnUpdate", function(self, elapsed)
        elapsedAccumulator = elapsedAccumulator + elapsed
        if elapsedAccumulator >= 1 then
            elapsedAccumulator = 0
            if XpMeterDB.loginGetTime then
                local secs = math.floor(GetTime() - XpMeterDB.loginGetTime)
                if self.elapsed then
                    self.elapsed:SetText("Uptime " .. FormatSeconds(secs) .. "  (" .. date("%H:%M:%S", XpMeterDB.loginUnixTime) .. ")")
                end
                UpdateXpPerHour()
                UpdateLevelInfo()
            end
        end
    end)
end

XpMeterFrame.playerName = XpMeterFrame:CreateFontString(nil, "OVERLAY")
XpMeterFrame.playerName:SetPoint("TOPLEFT", XpMeterFrame, "TOPLEFT", 8, -6)
XpMeterFrame.playerName:SetFont("Fonts\\FRIZQT__.TTF", 10)
XpMeterFrame.playerName:SetText(UnitName("player") .. " (Level " .. UnitLevel("player") .. ")")

XpMeterFrame.lastXpEvent = XpMeterFrame:CreateFontString(nil, "OVERLAY")
XpMeterFrame.lastXpEvent:SetPoint("TOPLEFT", XpMeterFrame, "TOPLEFT", 8, -18)
XpMeterFrame.lastXpEvent:SetFont("Fonts\\FRIZQT__.TTF", 10)

XpMeterFrame.elapsed = XpMeterFrame:CreateFontString(nil, "OVERLAY")
XpMeterFrame.elapsed:SetPoint("TOPLEFT", XpMeterFrame, "TOPLEFT", 8, -30)
XpMeterFrame.elapsed:SetFont("Fonts\\FRIZQT__.TTF", 10)
XpMeterFrame.elapsed:SetText("Uptime: 00:00:00")

XpMeterFrame.xpPerHour = XpMeterFrame:CreateFontString(nil, "OVERLAY")
XpMeterFrame.xpPerHour:SetPoint("TOPLEFT", XpMeterFrame, "TOPLEFT", 8, -42)
XpMeterFrame.xpPerHour:SetFont("Fonts\\FRIZQT__.TTF", 10)
XpMeterFrame.xpPerHour:SetText("XP/hr: N/A")

XpMeterFrame.xpToLevel = XpMeterFrame:CreateFontString(nil, "OVERLAY")
XpMeterFrame.xpToLevel:SetPoint("TOPLEFT", XpMeterFrame, "TOPLEFT", 8, -54)
XpMeterFrame.xpToLevel:SetFont("Fonts\\FRIZQT__.TTF", 10)
XpMeterFrame.xpToLevel:SetText("To Level: N/A")

XpMeterFrame.rested = XpMeterFrame:CreateFontString(nil, "OVERLAY")
XpMeterFrame.rested:SetPoint("TOPLEFT", XpMeterFrame, "TOPLEFT", 8, -66)
XpMeterFrame.rested:SetFont("Fonts\\FRIZQT__.TTF", 10)
XpMeterFrame.rested:SetText("Rested: N/A")

XpMeterFrame.repsNeeded = XpMeterFrame:CreateFontString(nil, "OVERLAY")
XpMeterFrame.repsNeeded:SetPoint("TOPLEFT", XpMeterFrame, "TOPLEFT", 8, -78)
XpMeterFrame.repsNeeded:SetFont("Fonts\\FRIZQT__.TTF", 10)
XpMeterFrame.repsNeeded:SetText("Reps: N/A")

-- Small close button
local closeBtn = CreateFrame("Button", "XpMeterCloseButton", XpMeterFrame, "UIPanelButtonTemplate")
closeBtn:SetSize(50, 18)
closeBtn:SetText("Close")
closeBtn:SetPoint("BOTTOMRIGHT", XpMeterFrame, "BOTTOMRIGHT", -6, 6)
closeBtn:SetScript("OnClick", function()
    XpMeterFrame:Hide()
end)

-- Small Reset Session button (compact)
local resetBtn = CreateFrame("Button", "XpMeterResetButton", XpMeterFrame, "UIPanelButtonTemplate")
resetBtn:SetSize(50, 18)
resetBtn:SetPoint("BOTTOMLEFT", XpMeterFrame, "BOTTOMLEFT", 6, 6)
resetBtn:SetText("Reset")
resetBtn:SetScript("OnClick", function()
    ResetSession()
    UpdateXpPerHour()
    UpdateLevelInfo()
    print("XpMeter: session reset via button")
end)
resetBtn:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOPRIGHT")
    GameTooltip:SetText("Reset session (clears session XP and timers)")
    GameTooltip:Show()
end)
resetBtn:SetScript("OnLeave", function()
    GameTooltip:Hide()
end) 

function HandleXpChatMessage(msg)
    
    print("XpMeter received chat message: " .. msg)
    -- Example chat message: "You gain 1234 experience."
    local xpGained = string.match(msg, "gain (%d+) experience")
    local isAKill = string.match(msg, "dies, you gain")

    if xpGained then
        
        XpMeterDB.lastXpEvent = tonumber(xpGained)
        XpMeterDB.totalSessionXp = (XpMeterDB.totalSessionXp or 0) + tonumber(xpGained)
        if isAKill then
            XpMeterDB.killCount = (XpMeterDB.killCount or 0) + 1
            XpMeterDB.lastXpKillEvent = tonumber(xpGained)
            XpMeterDB.totalSessionXpFromKills = (XpMeterDB.totalSessionXpFromKills or 0) + tonumber(xpGained)
        end
        
        -- Update XP/hr immediately
        UpdateXpPerHour()
        UpdateLevelInfo()

        print("XP Gained: " .. xpGained)
        print("Total XP this session: " .. XpMeterDB.totalSessionXp)
        print("Total Kills this session: " .. XpMeterDB.killCount)
    end
end

function ResetSession()
    print("XpMeter session reset.")
    XpMeterDB.lastXpEvent = nil
    XpMeterDB.lastXpKillEvent = nil

    XpMeterDB.killCount = 0
    
    XpMeterDB.totalSessionXp = 0
    XpMeterDB.totalSessionXpFromKills = 0
    
    -- Record login time (Unix timestamp for display, and GetTime for elapsed)
    XpMeterDB.loginUnixTime = time()
    XpMeterDB.loginGetTime = GetTime()
    if XpMeterFrame.elapsed then
        local secs = 0
        XpMeterFrame.elapsed:SetText("Uptime " .. FormatSeconds(secs) .. "  (" .. date("%H:%M:%S", XpMeterDB.loginUnixTime) .. ")")
    end
    if XpMeterFrame.xpPerHour then
        XpMeterFrame.xpPerHour:SetText("XP/hr: N/A")
    end
    if XpMeterFrame.lastXpEvent then
        XpMeterFrame.lastXpEvent:SetText("Last XP Event: None")
    end
    if XpMeterFrame.xpToLevel then
        XpMeterFrame.xpToLevel:SetText("To Level: N/A")
    end
    if XpMeterFrame.rested then
        XpMeterFrame.rested:SetText("Rested: N/A")
    end
    -- Refresh computed displays
    UpdateXpPerHour()
    UpdateLevelInfo()
end

-- Slash command to toggle the frame
SLASH_XPMETER1 = "/xpmeter"
SlashCmdList["XPMETER"] = function()
    if XpMeterFrame:IsShown() then
        XpMeterFrame:Hide()
    else
        XpMeterFrame:Show()
    end
end

print("XpMeter loaded successfully")