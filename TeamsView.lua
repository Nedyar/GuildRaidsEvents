-- TeamsView.lua: the Teams subtab of the Raids & Events tab (GuildTab.lua):
-- the guild's raid teams (Teams.lua) listed on the left, and the one
-- chosen on the right: its days, hour and raids, and its members in three
-- columns by role, as an event's view has them (EventView.lua), each with
-- its starters above and its bench below. Officers, its leaders and its
-- moderators add members by name, move them by dragging their name to
-- another column or part, and change them from their name's menu (a
-- right-click): role, starting or on the bench, leader or moderator (as
-- officers and leaders may name them), or out of the team. Settings
-- changes the name, days, hour and raids; only officers make and delete
-- teams (New team, under the tab; Delete team).
local _, ns = ...
local L = ns.L

local TeamsView = {}
ns.TeamsView = TeamsView

local Teams, Events, UI = ns.Teams, ns.Events, ns.UI

local LIST_WIDTH, ROW_HEIGHT = 140, 20
local COLUMN_WIDTH, COLUMN_GAP, NAME_HEIGHT = 146, 6, 16
local STARTER_NAMES, BENCH_NAMES = 7, 4  -- names each part shows at once; the rest when it scrolls
local NAME_LETTERS = 24                  -- a team's name
local MAX_RAIDS = 8                      -- raids the settings show
local MINUTE_STEP = 5
local LEADER_ICON = "|TInterface\\GroupFrame\\UI-Group-LeaderIcon:12:12|t "
local MODERATOR_ICON = "|TInterface\\GroupFrame\\UI-Group-AssistantIcon:12:12|t "

local view
local selectedID  -- the team shown

local function Selected()
    return Teams.Get(selectedID)
end

-- What it shows ------------------------------------------------------------------------------

-- The team's days and hour: "Thursday, Sunday · 21:00"; nil when it has
-- none.
function TeamsView.ScheduleText(team)
    local days = {}
    for offset = 0, 6 do
        local weekday = (CALENDAR_FIRST_WEEKDAY or 1) + offset
        weekday = (weekday - 1) % 7 + 1
        if Teams.RaidsOn(team, weekday) then
            days[#days + 1] = UI.WeekdayName(weekday)
        end
    end
    local parts = {}
    if #days > 0 then
        parts[#parts + 1] = table.concat(days, ", ")
    end
    if team.h then
        parts[#parts + 1] = UI.HourText(team.h * 3600 + (team.mi or 0) * 60)
    end
    return #parts > 0 and table.concat(parts, "  ·  ") or nil
end

-- The team's raids, with their places: "Zul'Gurub (2/3/15)".
function TeamsView.RaidsText(team)
    local raids = {}
    for place, slots in pairs(team.r or {}) do
        raids[#raids + 1] = ("%s (%d/%d/%d)"):format(UI.PlaceName(place) or "?", slots.t, slots.h, slots.d)
    end
    table.sort(raids)
    return #raids > 0 and table.concat(raids, ", ") or nil
end

-- A member's line: their rank's mark, and their name in their class
-- colour.
local function MemberText(team, guid)
    local entry = ns.Roster.members[guid]
    local name = UI.ClassColored(Events.MemberName(guid) or "?", entry and entry.c)
    local rank = team.l[guid]
    if rank == Teams.LEADER then
        return LEADER_ICON .. name
    elseif rank == Teams.MODERATOR then
        return MODERATOR_ICON .. name
    end
    return name
end

-- The team's members in one role and part, by name: { guid... }.
local function MembersIn(team, role, bench)
    local list = {}
    for guid, member in pairs(team.m) do
        if member.ro == role and (member.s == true) == bench then
            list[#list + 1] = guid
        end
    end
    table.sort(list, function(a, b)
        local ra, rb = team.l[a] or 0, team.l[b] or 0
        if ra ~= rb then
            return ra > rb
        end
        return (Events.MemberName(a) or a) < (Events.MemberName(b) or b)
    end)
    return list
end

-- Names: a tooltip, a menu, dragging ---------------------------------------------------------

local function ShowTooltip(button)
    local team = Selected()
    local member = team and team.m[button.guid]
    if not member then
        return
    end
    GameTooltip:SetOwner(button, "ANCHOR_CURSOR_RIGHT")
    GameTooltip:SetText(MemberText(team, button.guid), 1, 1, 1)
    GameTooltip:AddLine(("%s · %s"):format(UI.RoleName(member.ro), member.s and L["Bench"] or L["Starters"]),
        1, 0.82, 0, true)
    local rank = team.l[button.guid]
    if rank then
        GameTooltip:AddLine(rank == Teams.LEADER and L["Team leader"] or L["Team moderator"], 0.6, 0.8, 1, true)
    end
    if Teams.MayManage(team) then
        GameTooltip:AddLine(L["Right-click for its menu."], 0.5, 1, 0.5, true)
        GameTooltip:AddLine(L["Drag it to another column or part to move it."], 0.5, 1, 0.5, true)
    end
    GameTooltip:Show()
end

local function NameMenu(button)
    local team = Selected()
    local guid = button.guid
    local member = team and team.m[guid]
    if not member or not Teams.MayManage(team) then
        return
    end
    MenuUtil.CreateContextMenu(button, function(_, root)
        root:CreateTitle(Events.MemberName(guid) or "?")
        root:CreateTitle(L["Role"])
        for role = Events.TANK, Events.DAMAGE do
            root:CreateRadio(UI.RoleName(role), function()
                return member.ro == role
            end, function()
                Teams.SetMember(team.id, guid, role, member.s)
            end)
        end
        root:CreateDivider()
        for _, bench in ipairs({ false, true }) do
            root:CreateRadio(bench and L["Bench"] or L["Starters"], function()
                return (member.s == true) == bench
            end, function()
                Teams.SetMember(team.id, guid, member.ro, bench)
            end)
        end
        if Teams.MayRank(team) then
            root:CreateDivider()
            for _, rank in ipairs({ false, Teams.MODERATOR, Teams.LEADER }) do
                local text = rank == Teams.LEADER and L["Team leader"] or rank == Teams.MODERATOR and L["Team moderator"]
                    or L["Member"]
                root:CreateRadio(text, function()
                    return (team.l[guid] or false) == rank
                end, function()
                    Teams.SetRank(team.id, guid, rank or nil)
                end)
            end
        end
        root:CreateDivider()
        root:CreateButton(L["Out of the team"], function()
            Teams.SetMember(team.id, guid, nil)
        end)
    end)
end

local dragged  -- the GUID dragged, or nil
local ghost    -- the name under the cursor

-- The part the cursor is over: role, bench; or nil.
local function PartUnderCursor()
    for role, column in ipairs(view.Columns) do
        for _, part in ipairs({ column.Starters, column.Bench }) do
            if part:IsMouseOver() then
                return role, part == column.Bench
            end
        end
    end
end

local function LightParts()
    local role, bench = nil, nil
    if dragged then
        role, bench = PartUnderCursor()
    end
    for index, column in ipairs(view.Columns) do
        for _, part in ipairs({ column.Starters, column.Bench }) do
            local lit = index == role and (part == column.Bench) == bench
            part.Background:SetColorTexture(0, 0, 0, lit and 0.5 or 0.25)
        end
    end
end

local function FollowCursor(frame)
    local x, y = GetCursorPosition()
    local scale = UIParent:GetEffectiveScale()
    frame:ClearAllPoints()
    frame:SetPoint("LEFT", UIParent, "BOTTOMLEFT", x / scale + 12, y / scale)
    LightParts()
end

local function NameOnDragStart(button)
    if not Teams.MayManage(Selected()) then
        return
    end
    dragged = button.guid
    if not ghost then
        ghost = CreateFrame("Frame", nil, UIParent)
        ghost:SetFrameStrata("TOOLTIP")
        ghost:SetSize(1, 1)
        ghost.Text = ghost:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        ghost.Text:SetPoint("LEFT")
        ghost:SetScript("OnUpdate", FollowCursor)
    end
    ghost.Text:SetText(button.Text:GetText())
    FollowCursor(ghost)
    ghost:Show()
    GameTooltip_Hide()
end

local function NameOnDragStop()
    local guid = dragged
    local role, bench = nil, nil
    if guid then
        role, bench = PartUnderCursor()
    end
    dragged = nil
    if ghost then
        ghost:Hide()
    end
    LightParts()
    local team = Selected()
    local member = team and guid and team.m[guid]
    if member and role and (member.ro ~= role or (member.s == true) ~= bench) then
        Teams.SetMember(team.id, guid, role, bench)
    end
end

local function InitName(button, element)
    if not button.Text then
        button.Text = button:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
        button.Text:SetAllPoints()
        button.Text:SetJustifyH("LEFT")
        button.Text:SetWordWrap(false)
        local highlight = button:CreateTexture(nil, "HIGHLIGHT")
        highlight:SetAllPoints()
        highlight:SetColorTexture(1, 1, 1, 0.08)
        button:SetScript("OnEnter", ShowTooltip)
        button:SetScript("OnLeave", GameTooltip_Hide)
        button:RegisterForClicks("RightButtonUp")
        button:SetScript("OnClick", function(self, mouse)
            if mouse == "RightButton" then
                NameMenu(self)
            end
        end)
        button:RegisterForDrag("LeftButton")
        button:SetScript("OnDragStart", NameOnDragStart)
        button:SetScript("OnDragStop", NameOnDragStop)
    end
    button.guid = element.guid
    button.Text:SetText(element.text)
end

-- A list that scrolls when its names are more than it shows, with the
-- game's scroll bar (only then).
local function NameList(parent, initializer, extent)
    local scrollBox = CreateFrame("Frame", nil, parent, "WowScrollBoxList")
    local scrollBar = CreateFrame("EventFrame", nil, parent, "MinimalScrollBar")
    scrollBar:SetPoint("TOPLEFT", scrollBox, "TOPRIGHT", 4, 0)
    scrollBar:SetPoint("BOTTOMLEFT", scrollBox, "BOTTOMRIGHT", 4, 0)
    local list = CreateScrollBoxListLinearView(0, 0, 0, 0, 0)
    list:SetElementExtent(extent)
    list:SetElementInitializer("Button", initializer)
    ScrollUtil.InitScrollBoxListWithScrollBar(scrollBox, scrollBar, list)
    if ScrollUtil.AddManagedScrollBarVisibilityBehavior then
        ScrollUtil.AddManagedScrollBarVisibilityBehavior(scrollBox, scrollBar)
    end
    return scrollBox, scrollBar
end

-- A part of a column: its starters, or its bench.
local function CreatePart(column, names)
    local part = CreateFrame("Frame", nil, column)
    part:SetHeight(NAME_HEIGHT * (names + 1) + 6)
    part.Background = part:CreateTexture(nil, "BACKGROUND")
    part.Background:SetAllPoints()
    part.Background:SetColorTexture(0, 0, 0, 0.25)
    part.Label = part:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    part.Label:SetPoint("TOPLEFT", 6, -3)
    part.Label:SetPoint("RIGHT", -6, 0)
    part.Label:SetJustifyH("LEFT")
    part.ScrollBox, part.ScrollBar = NameList(part, InitName, NAME_HEIGHT)
    part.ScrollBox:SetPoint("TOPLEFT", 6, -3 - NAME_HEIGHT)
    part.ScrollBox:SetPoint("BOTTOMRIGHT", -16, 3)
    return part
end

local function CreateColumn(index, width)
    local column = CreateFrame("Frame", nil, view.Detail)
    column:SetWidth(width)
    column:SetPoint("TOPLEFT", view.Detail, "TOPLEFT", (index - 1) * (width + COLUMN_GAP), -52)
    column:SetPoint("BOTTOM", view.Detail, "BOTTOM", 0, 30)
    column.Header = column:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    column.Header:SetPoint("TOPLEFT", 2, 0)
    column.Header:SetPoint("RIGHT", -2, 0)
    column.Header:SetJustifyH("LEFT")
    column.Starters = CreatePart(column, STARTER_NAMES)
    column.Starters:SetPoint("TOPLEFT", 0, -16)
    column.Starters:SetPoint("RIGHT")
    column.Bench = CreatePart(column, BENCH_NAMES)
    column.Bench:SetPoint("TOPLEFT", column.Starters, "BOTTOMLEFT", 0, -4)
    column.Bench:SetPoint("RIGHT")
    column.Bench:SetPoint("BOTTOM")
    return column
end

-- The settings ----------------------------------------------------------------------------------
-- A small window over the view: the team's name, the days and hour it
-- raids, and its raids with their places.

local settings
local editing    -- { id, n, d, h, mi, r } as the window has them, until saved

local function RefreshSettings()
    for _, check in ipairs(settings.Days) do
        check:SetChecked(Teams.RaidsOn(editing, check.weekday))
    end
    settings.Hour:GenerateMenu()
    settings.Minute:GenerateMenu()
    local places = {}
    for place in pairs(editing.r) do
        places[#places + 1] = place
    end
    table.sort(places, function(a, b)
        return (UI.PlaceName(a) or "") < (UI.PlaceName(b) or "")
    end)
    for index, row in ipairs(settings.Raids) do
        local place = places[index]
        row:SetShown(place ~= nil)
        row.place = place
        if place then
            local slots = editing.r[place]
            row.Name:SetText(UI.PlaceName(place) or "?")
            row.Tanks:SetText(tostring(slots.t))
            row.Healers:SetText(tostring(slots.h))
            row.Damage:SetText(tostring(slots.d))
        end
    end
    settings.AddRaid:SetEnabled(#places < MAX_RAIDS)
    settings.AddRaid:GenerateMenu()
end

-- The window's places per role into editing.
local function TakeRaidBoxes()
    for _, row in ipairs(settings.Raids) do
        if row.place and editing.r[row.place] then
            local function Number(box)
                return math.max(0, math.min(math.floor(tonumber(box:GetText() or "") or 0), ns.Pack.LIMITS.slots))
            end
            editing.r[row.place] = { t = Number(row.Tanks), h = Number(row.Healers), d = Number(row.Damage) }
        end
    end
end

local function SaveSettings()
    TakeRaidBoxes()
    local name = strtrim(settings.Name:GetText() or "")
    if name == "" then
        settings.Error:SetText(L["Give the team a name."])
        return
    end
    local ok = Teams.Change(editing.id, function(copy)
        copy.n = name
        copy.d, copy.h, copy.mi = editing.d, editing.h, editing.h and editing.mi or nil
        copy.r = editing.r
    end)
    if not ok then
        settings.Error:SetText(L["Some text has characters the game does not allow."])
        return
    end
    settings:Hide()
end

local function NumberBox(parent, width)
    local box = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
    box:SetSize(width, 20)
    box:SetAutoFocus(false)
    box:SetNumeric(true)
    box:SetMaxLetters(2)
    box:SetScript("OnEnterPressed", box.ClearFocus)
    box:SetScript("OnEscapePressed", box.ClearFocus)
    return box
end

local function CreateSettings()
    settings = CreateFrame("Frame", nil, view, "TooltipBackdropTemplate")
    settings:SetSize(400, 330)
    settings:SetPoint("CENTER")
    settings:SetFrameStrata("FULLSCREEN_DIALOG")
    settings:EnableMouse(true)
    local background = settings:CreateTexture(nil, "BACKGROUND", nil, -8)
    background:SetPoint("TOPLEFT", 3, -3)
    background:SetPoint("BOTTOMRIGHT", -3, 3)
    background:SetColorTexture(0.06, 0.06, 0.08, 1)
    settings.Title = settings:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    settings.Title:SetPoint("TOPLEFT", 12, -10)
    settings.Title:SetText(L["Team settings"])

    local nameLabel = settings:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    nameLabel:SetPoint("TOPLEFT", 14, -32)
    nameLabel:SetText(L["Name"])
    settings.Name = CreateFrame("EditBox", nil, settings, "InputBoxTemplate")
    settings.Name:SetSize(220, 20)
    settings.Name:SetPoint("TOPLEFT", 20, -46)
    settings.Name:SetAutoFocus(false)
    settings.Name:SetMaxLetters(NAME_LETTERS)
    settings.Name:SetScript("OnEnterPressed", settings.Name.ClearFocus)
    settings.Name:SetScript("OnEscapePressed", function()
        settings:Hide()
    end)

    -- Its days, as the game's calendar starts the week, and its hour.
    local daysLabel = settings:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    daysLabel:SetPoint("TOPLEFT", 14, -74)
    daysLabel:SetText(L["Days"])
    settings.Days = {}
    for offset = 0, 6 do
        local weekday = ((CALENDAR_FIRST_WEEKDAY or 1) + offset - 1) % 7 + 1
        local check = CreateFrame("CheckButton", nil, settings, "UICheckButtonTemplate")
        check:SetSize(22, 22)
        check:SetPoint("TOPLEFT", 10 + offset * 54, -88)
        check.weekday = weekday
        check.Label = settings:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
        check.Label:SetPoint("LEFT", check, "RIGHT", 0, 0)
        check.Label:SetText(ns.Data.CutLetters(UI.WeekdayName(weekday), 3))
        check:SetScript("OnClick", function(self)
            editing.d = Teams.DaysWith(editing.d, self.weekday, self:GetChecked() == true)
        end)
        settings.Days[#settings.Days + 1] = check
    end
    local timeLabel = settings:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    timeLabel:SetPoint("TOPLEFT", 14, -116)
    timeLabel:SetText(L["Time"])
    settings.Hour = CreateFrame("DropdownButton", nil, settings, "WowStyle1DropdownTemplate")
    settings.Hour:SetWidth(70)
    settings.Hour:SetPoint("TOPLEFT", 12, -130)
    settings.Hour:SetupMenu(function(_, root)
        root:CreateRadio(L["None"], function()
            return editing ~= nil and editing.h == nil
        end, function()
            editing.h = nil
            settings.Minute:GenerateMenu()
        end)
        for hour = 0, 23 do
            root:CreateRadio(("%02d"):format(hour), function()
                return editing ~= nil and editing.h == hour
            end, function()
                editing.h, editing.mi = hour, editing.mi or 0
                settings.Minute:GenerateMenu()
            end)
        end
    end)
    settings.Minute = CreateFrame("DropdownButton", nil, settings, "WowStyle1DropdownTemplate")
    settings.Minute:SetWidth(70)
    settings.Minute:SetPoint("LEFT", settings.Hour, "RIGHT", 6, 0)
    settings.Minute:SetupMenu(function(_, root)
        for minute = 0, 60 - MINUTE_STEP, MINUTE_STEP do
            root:CreateRadio(("%02d"):format(minute), function()
                return editing ~= nil and editing.h ~= nil and (editing.mi or 0) == minute
            end, function()
                editing.mi = minute
                editing.h = editing.h or 21
                settings.Hour:GenerateMenu()
            end)
        end
    end)

    -- Its raids: each with its places per role, to take out with its
    -- cross; more from the list.
    local raidsLabel = settings:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    raidsLabel:SetPoint("TOPLEFT", 14, -162)
    raidsLabel:SetText(L["Raids"])
    for role, x in ipairs({ 196, 246, 296 }) do
        local header = settings:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
        header:SetPoint("TOPLEFT", x, -162)
        header:SetText(ns.Data.CutLetters(UI.RolesName(role), 4))
    end
    settings.Raids = {}
    for index = 1, MAX_RAIDS do
        local row = CreateFrame("Frame", nil, settings)
        row:SetSize(370, 18)
        row:SetPoint("TOPLEFT", 14, -176 - (index - 1) * 14)
        row.Name = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
        row.Name:SetPoint("LEFT")
        row.Name:SetWidth(170)
        row.Name:SetJustifyH("LEFT")
        row.Name:SetWordWrap(false)
        row.Tanks, row.Healers, row.Damage = NumberBox(row, 30), NumberBox(row, 30), NumberBox(row, 30)
        row.Tanks:SetPoint("LEFT", 186, 0)
        row.Healers:SetPoint("LEFT", 236, 0)
        row.Damage:SetPoint("LEFT", 286, 0)
        row.Remove = CreateFrame("Button", nil, row, "UIPanelCloseButtonNoScripts")
        row.Remove:SetSize(18, 18)
        row.Remove:SetPoint("LEFT", 330, 0)
        row.Remove:SetScript("OnClick", function(self)
            TakeRaidBoxes()
            editing.r[self:GetParent().place] = nil
            RefreshSettings()
        end)
        UI.SetTooltip(row.Remove, L["Take this raid out of the team's."])
        settings.Raids[index] = row
    end
    settings.AddRaid = CreateFrame("DropdownButton", nil, settings, "WowStyle1DropdownTemplate")
    settings.AddRaid:SetWidth(200)
    settings.AddRaid:SetPoint("TOPLEFT", 12, -176 - MAX_RAIDS * 14)
    settings.AddRaid:SetDefaultText(L["Add a raid"])
    settings.AddRaid:SetupMenu(function(_, root)
        for _, place in ipairs(UI.PlacesFor(Events.RAID)) do
            if not editing or not editing.r[place.id] then
                root:CreateButton(place.name, function()
                    TakeRaidBoxes()
                    editing.r[place.id] = { t = 2, h = 3, d = 5 }
                    RefreshSettings()
                end)
            end
        end
    end)

    settings.Error = settings:CreateFontString(nil, "ARTWORK", "GameFontRedSmall")
    settings.Error:SetPoint("BOTTOMLEFT", 14, 12)
    settings.Error:SetPoint("RIGHT", -180, 0)
    settings.Error:SetJustifyH("LEFT")
    settings.Cancel = UI.Button(settings, CANCEL or L["Cancel"], function()
        settings:Hide()
    end)
    settings.Cancel:SetPoint("BOTTOMRIGHT", -8, 8)
    settings.Save = UI.Button(settings, L["Save"], SaveSettings)
    settings.Save:SetPoint("RIGHT", settings.Cancel, "LEFT", -4, 0)
    settings:Hide()
end

-- Opens the settings of a team the player may manage.
function TeamsView.OpenSettings(id)
    local team = Teams.Get(id)
    if not view or not team or not Teams.MayManage(team) then
        return
    end
    if not settings then
        CreateSettings()
    end
    editing = { id = id, n = team.n, d = team.d or 0, h = team.h, mi = team.mi, r = {} }
    for place, slots in pairs(team.r) do
        editing.r[place] = { t = slots.t, h = slots.h, d = slots.d }
    end
    settings.Error:SetText("")
    settings.Name:SetText(editing.n)
    RefreshSettings()
    settings:Show()
    settings.Name:SetFocus()
    settings.Name:HighlightText()
end

-- The settings' window, for the tests.
function TeamsView.Settings()
    return settings
end

-- The list of teams -----------------------------------------------------------------------------

local function InitTeamRow(button, element)
    if not button.Text then
        button.Text = button:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
        button.Text:SetPoint("LEFT", 6, 0)
        button.Text:SetPoint("RIGHT", -4, 0)
        button.Text:SetJustifyH("LEFT")
        button.Text:SetWordWrap(false)
        button.Selected = button:CreateTexture(nil, "BACKGROUND")
        button.Selected:SetAllPoints()
        button.Selected:SetColorTexture(1, 0.82, 0, 0.18)
        local highlight = button:CreateTexture(nil, "HIGHLIGHT")
        highlight:SetAllPoints()
        highlight:SetColorTexture(1, 1, 1, 0.08)
        button:SetScript("OnClick", function(self)
            TeamsView.Select(self.id)
        end)
    end
    button.id = element.team.id
    button.Text:SetText(element.team.n)
    button.Selected:SetShown(element.team.id == selectedID)
end

-- Adds a guild member to the team shown, by name: as a starter dealing
-- damage, until moved.
local function AddMember()
    local team = Selected()
    local text = strtrim(view.Add:GetText() or "")
    if not team or text == "" then
        return
    end
    local guid = Events.FindMember(text)
    if not guid then
        view.AddError:SetText(L["No guild member is called %s."]:format(text))
        return
    end
    view.AddError:SetText("")
    if not team.m[guid] then
        Teams.SetMember(team.id, guid, Events.DAMAGE, false)
    end
    view.Add:SetText("")
end

function TeamsView.Create(parent)
    view = CreateFrame("Frame", nil, parent)
    view:SetAllPoints()
    view:Hide()

    -- The teams, on the left.
    local listFrame = CreateFrame("Frame", nil, view)
    listFrame:SetPoint("TOPLEFT")
    listFrame:SetPoint("BOTTOMLEFT")
    listFrame:SetWidth(LIST_WIDTH)
    local listBackground = listFrame:CreateTexture(nil, "BACKGROUND")
    listBackground:SetAllPoints()
    listBackground:SetColorTexture(0, 0, 0, 0.25)
    view.Teams = NameList(listFrame, InitTeamRow, ROW_HEIGHT)
    view.Teams:SetPoint("TOPLEFT", 2, -2)
    view.Teams:SetPoint("BOTTOMRIGHT", -14, 2)
    view.NoTeams = listFrame:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    view.NoTeams:SetPoint("TOPLEFT", 8, -8)
    view.NoTeams:SetPoint("RIGHT", -8, 0)
    view.NoTeams:SetJustifyH("LEFT")
    view.NoTeams:SetText(L["No teams yet."])

    -- The team chosen, on the right.
    view.Detail = CreateFrame("Frame", nil, view)
    view.Detail:SetPoint("TOPLEFT", listFrame, "TOPRIGHT", 8, 0)
    view.Detail:SetPoint("BOTTOMRIGHT")
    view.Title = view.Detail:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    view.Title:SetPoint("TOPLEFT", 2, -4)
    view.Title:SetJustifyH("LEFT")
    view.Title:SetWordWrap(false)
    view.Info = view.Detail:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    view.Info:SetPoint("TOPLEFT", view.Title, "BOTTOMLEFT", 0, -6)
    view.Info:SetPoint("RIGHT", -4, 0)
    view.Info:SetJustifyH("LEFT")
    view.Info:SetJustifyV("TOP")
    view.Info:SetHeight(24)
    view.Info:SetMaxLines(2)
    view.Delete = UI.Button(view.Detail, L["Delete team"], function()
        local team = Selected()
        if not team then
            return
        end
        local id = team.id
        StaticPopup_ShowCustomGenericConfirmation({
            text = "%s",
            text_arg1 = L["Delete %s for everyone? There is no getting it back."]:format(("|cffffd200%s|r"):format(team.n)),
            showAlert = true,
            callback = function()
                Teams.Delete(id)
            end,
        })
    end)
    view.Delete:SetPoint("TOPRIGHT", -2, -2)
    view.Settings = UI.Button(view.Detail, L["Settings"], function()
        local team = Selected()
        if team then
            TeamsView.OpenSettings(team.id)
        end
    end)
    view.Settings:SetPoint("RIGHT", view.Delete, "LEFT", -4, 0)
    view.Title:SetPoint("RIGHT", view.Settings, "LEFT", -8, 0)

    view.Columns = {}
    for role = Events.TANK, Events.DAMAGE do
        view.Columns[role] = CreateColumn(role, COLUMN_WIDTH)
    end

    -- Under the columns: a member added by name.
    view.AddLabel = view.Detail:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    view.AddLabel:SetPoint("BOTTOMLEFT", 2, 9)
    view.AddLabel:SetText(L["Add a member"])
    view.Add = CreateFrame("EditBox", nil, view.Detail, "InputBoxTemplate")
    view.Add:SetSize(150, 20)
    view.Add:SetPoint("LEFT", view.AddLabel, "RIGHT", 10, 0)
    view.Add:SetAutoFocus(false)
    view.Add:SetMaxLetters(48)
    view.Add:SetScript("OnEnterPressed", AddMember)
    view.Add:SetScript("OnEscapePressed", view.Add.ClearFocus)
    view.AddError = view.Detail:CreateFontString(nil, "ARTWORK", "GameFontRedSmall")
    view.AddError:SetPoint("LEFT", view.Add, "RIGHT", 8, 0)
    view.AddError:SetPoint("RIGHT", -2, 0)
    view.AddError:SetJustifyH("LEFT")
    view.AddError:SetWordWrap(false)
    return view
end

function TeamsView.Select(id)
    selectedID = id
    if view and view.AddError then
        view.AddError:SetText("")
    end
    TeamsView.Refresh()
end

function TeamsView.Selected()
    return selectedID
end

function TeamsView.Refresh()
    if not view or not view:IsShown() then
        return
    end
    local list = Teams.List()
    if not Teams.Get(selectedID) then
        selectedID = list[1] and list[1].id or nil
        if settings and settings:IsShown() then
            settings:Hide()
        end
    end
    local elements = {}
    for _, team in ipairs(list) do
        elements[#elements + 1] = { team = team }
    end
    view.Teams:SetDataProvider(CreateDataProvider(elements), ScrollBoxConstants and ScrollBoxConstants.RetainScrollPosition)
    view.NoTeams:SetShown(#list == 0)
    local team = Selected()
    view.Detail:SetShown(team ~= nil)
    if not team then
        return
    end
    local manager = Teams.MayManage(team)
    view.Title:SetText(team.n)
    local info = {}
    info[#info + 1] = TeamsView.ScheduleText(team) or L["No days set"]
    local raids = TeamsView.RaidsText(team)
    if raids then
        info[#info + 1] = raids
    end
    view.Info:SetText(table.concat(info, "  ·  "))
    view.Settings:SetShown(manager)
    view.Delete:SetShown(Teams.MayCreate())
    for _, widget in ipairs({ view.AddLabel, view.Add, view.AddError }) do
        widget:SetShown(manager)
    end
    for role, column in ipairs(view.Columns) do
        local starters, bench = MembersIn(team, role, false), MembersIn(team, role, true)
        column.Header:SetText(("%s %d"):format(UI.RolesName(role), #starters))
        for _, part in ipairs({ { column.Starters, starters, L["Starters"] }, { column.Bench, bench, L["Bench"] } }) do
            local frame, guids, label = part[1], part[2], part[3]
            frame.Label:SetText(("%s (%d)"):format(label, #guids))
            local names = {}
            for _, guid in ipairs(guids) do
                names[#names + 1] = { guid = guid, text = MemberText(team, guid) }
            end
            frame.ScrollBox:SetDataProvider(CreateDataProvider(names),
                ScrollBoxConstants and ScrollBoxConstants.RetainScrollPosition)
        end
    end
end

function TeamsView.Show()
    if view then
        view:Show()
        TeamsView.Refresh()
    end
end

function TeamsView.Hide()
    if view then
        view:Hide()
        if settings then
            settings:Hide()
        end
    end
end

function TeamsView.Shown()
    return view ~= nil and view:IsShown()
end
