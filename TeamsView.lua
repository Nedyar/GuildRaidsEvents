-- TeamsView.lua: the Teams subtab of the Raids & Events tab (GuildTab.lua):
-- the guild's teams (Teams.lua) listed on the left, and the one
-- chosen on the right: its schedule (places, days and hours), and its
-- members in three columns by role, as an event's view has them
-- (EventView.lua), each with its starters above and its bench below.
-- Officers, its leaders and its moderators add members by name, move them
-- by dragging their name to another column or part, and change them from
-- their name's menu (a right-click): role, starting or on the bench, leader
-- or moderator (as officers and leaders may name them), or out of the
-- team. Settings changes the name, the kinds of events it does (raids,
-- dungeons, PvP: one or more) and the schedule; only officers make and delete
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
local MAX_LINES = 8                      -- lines of the schedule the settings show
local MINUTE_STEP = 5
local MAX_SUGGESTIONS, SUGGESTION_HEIGHT, SUGGESTIONS_WIDTH = 8, 20, 190  -- names suggested over Add a member
local LEADER_ICON = "|TInterface\\GroupFrame\\UI-Group-LeaderIcon:12:12|t "
local MODERATOR_ICON = "|TInterface\\GroupFrame\\UI-Group-AssistantIcon:12:12|t "

local view
local selectedID  -- the team shown

local function Selected()
    return Teams.Get(selectedID)
end

-- What it shows ------------------------------------------------------------------------------

-- The lines of the team's schedule, each as what it has of a raid with its
-- places (each number after its role's icon), a weekday and an hour:
-- "Zul'Gurub ([tank]2 [healer]3 [damage]15) Monday 19:00", "Thursday", "20:30".
function TeamsView.LineTexts(team)
    local texts = {}
    for _, line in ipairs(team.e or {}) do
        local parts = {}
        if line.ii then
            parts[#parts + 1] = ("%s (%s)"):format(UI.PlaceName(line.ii) or "?", UI.PlacesText(line.sl))
        end
        if line.wd then
            parts[#parts + 1] = UI.WeekdayName(line.wd)
        end
        if line.tm then
            parts[#parts + 1] = UI.HourText(line.tm * 60)
        end
        texts[#texts + 1] = table.concat(parts, " ")
    end
    return texts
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
    UI.ColumnHeader(column, index, 2, 0)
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
-- A small window over the view: the team's name, and its schedule, one
-- table of lines, each with any of a raid (with its places per role, at
-- first as many as the raid takes: UI.DefaultPlaces), a weekday and an
-- hour. A raid may be on several lines (several days to finish it).

local SETTINGS_WIDTH, SETTINGS_HEIGHT = 556, 370
local LINE_TOP, LINE_STEP = -104, 26  -- the schedule's first line, and between lines
local NONE = "-"                      -- what a column of a line shows when it has nothing

local settings
local editing    -- { id, n, e } as the window has them, until saved

-- The weekdays as the game's calendar starts the week.
local function Weekdays()
    local days = {}
    for offset = 0, 6 do
        days[#days + 1] = ((CALENDAR_FIRST_WEEKDAY or 1) + offset - 1) % 7 + 1
    end
    return days
end

-- The line a row of the window shows.
local function LineOf(row)
    return editing and editing.e[row.index]
end

-- The window's places per role into editing.
local function TakeBoxes()
    local function Number(box)
        return math.max(0, math.min(math.floor(tonumber(box:GetText() or "") or 0), ns.Pack.LIMITS.slots))
    end
    for _, row in ipairs(settings.Lines) do
        local line = LineOf(row)
        if line and line.ii then
            line.sl = { t = Number(row.Tanks), h = Number(row.Healers), d = Number(row.Damage) }
        end
    end
end

local function RefreshSettings()
    for _, row in ipairs(settings.Lines) do
        local line = LineOf(row)
        row:SetShown(line ~= nil)
        if line then
            row.Raid.Refresh()
            row.Day:GenerateMenu()
            row.Hour:GenerateMenu()
            row.Minute:SetShown(line.tm ~= nil)
            row.Minute:GenerateMenu()
            for _, box in ipairs({ row.Tanks, row.Healers, row.Damage }) do
                box:SetShown(line.ii ~= nil)
            end
            if line.ii then
                row.Tanks:SetText(tostring(line.sl.t))
                row.Healers:SetText(tostring(line.sl.h))
                row.Damage:SetText(tostring(line.sl.d))
            end
        end
    end
    settings.AddLine:SetEnabled(#editing.e < MAX_LINES)
    settings.AddLine:ClearAllPoints()
    settings.AddLine:SetPoint("TOPLEFT", 12, LINE_TOP - #editing.e * LINE_STEP - 2)
end

-- Changes a row's line (after taking the places typed in), and shows it.
local function ChangeLine(row, change)
    local line = LineOf(row)
    if line then
        TakeBoxes()
        change(line)
        RefreshSettings()
    end
end

local function SaveSettings()
    TakeBoxes()
    local name = strtrim(settings.Name:GetText() or "")
    if name == "" then
        settings.Error:SetText(L["Give the team a name."])
        return
    elseif editing.k == 0 then
        settings.Error:SetText(L["Tick at least one type."])
        return
    end
    -- Lines with nothing chosen are left out.
    local lines = {}
    for _, line in ipairs(editing.e) do
        if line.ii or line.wd or line.tm then
            lines[#lines + 1] = line
        end
    end
    local ok = Teams.Change(editing.id, function(copy)
        copy.n = name
        copy.k = editing.k
        copy.e = Teams.CopyLines(lines)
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

local function Dropdown(row, width, x, generator)
    local dropdown = CreateFrame("DropdownButton", nil, row, "WowStyle1DropdownTemplate")
    dropdown:SetWidth(width)
    dropdown:SetPoint("LEFT", x, 0)
    dropdown:SetupMenu(generator)
    return dropdown
end

-- A row of the schedule: raid, weekday, hour and minute, places per role
-- (with a raid), and the cross that takes the line out.
local function CreateLineRow(index)
    local row = CreateFrame("Frame", nil, settings)
    row.index = index
    row:SetSize(SETTINGS_WIDTH, LINE_STEP - 2)
    row:SetPoint("TOPLEFT", 0, LINE_TOP - (index - 1) * LINE_STEP)
    -- The place, typed to search those of the kinds ticked as in the event
    -- form; "-" first for none.
    row.Raid = UI.PlacePicker(row, 140, 250, {
        Types = function()
            local types = {}
            for _, eventType in ipairs(Teams.KINDS) do
                if Teams.Does(editing, eventType) then
                    types[#types + 1] = eventType
                end
            end
            return types
        end,
        Chosen = function()
            return LineOf(row) and LineOf(row).ii
        end,
        Pick = function(place)
            ChangeLine(row, function(line)
                if not place then
                    line.ii, line.sl = nil, nil
                elseif line.ii ~= place.id then
                    line.ii, line.sl = place.id, UI.DefaultPlaces(place.id)
                end
            end)
        end,
        none = NONE,
    })
    row.Raid.Box:SetPoint("LEFT", 18, 0)
    row.Day = Dropdown(row, 100, 186, function(_, root)
        root:CreateRadio(NONE, function()
            return LineOf(row) ~= nil and LineOf(row).wd == nil
        end, function()
            ChangeLine(row, function(line)
                line.wd = nil
            end)
        end)
        for _, weekday in ipairs(Weekdays()) do
            root:CreateRadio(UI.WeekdayName(weekday), function()
                return LineOf(row) ~= nil and LineOf(row).wd == weekday
            end, function()
                ChangeLine(row, function(line)
                    line.wd = weekday
                end)
            end)
        end
    end)
    row.Hour = Dropdown(row, 56, 290, function(_, root)
        root:CreateRadio(NONE, function()
            return LineOf(row) ~= nil and LineOf(row).tm == nil
        end, function()
            ChangeLine(row, function(line)
                line.tm = nil
            end)
        end)
        for hour = 0, 23 do
            root:CreateRadio(("%02d"):format(hour), function()
                return LineOf(row) ~= nil and LineOf(row).tm ~= nil and math.floor(LineOf(row).tm / 60) == hour
            end, function()
                ChangeLine(row, function(line)
                    line.tm = hour * 60 + (line.tm or 0) % 60
                end)
            end)
        end
    end)
    row.Minute = Dropdown(row, 56, 350, function(_, root)
        for minute = 0, 60 - MINUTE_STEP, MINUTE_STEP do
            root:CreateRadio(("%02d"):format(minute), function()
                return LineOf(row) ~= nil and LineOf(row).tm ~= nil and LineOf(row).tm % 60 == minute
            end, function()
                ChangeLine(row, function(line)
                    if line.tm then
                        line.tm = math.floor(line.tm / 60) * 60 + minute
                    end
                end)
            end)
        end
    end)
    row.Tanks, row.Healers, row.Damage = NumberBox(row, 30), NumberBox(row, 30), NumberBox(row, 30)
    row.Tanks:SetPoint("LEFT", 418, 0)
    row.Healers:SetPoint("LEFT", 454, 0)
    row.Damage:SetPoint("LEFT", 490, 0)
    -- The game's red cross, as in other guild windows.
    row.Remove = CreateFrame("Button", nil, row)
    row.Remove:SetSize(14, 14)
    row.Remove:SetPoint("LEFT", 530, 0)
    row.Remove.Icon = row.Remove:CreateTexture(nil, "ARTWORK")
    row.Remove.Icon:SetAllPoints()
    row.Remove.Icon:SetAtlas("common-icon-redx")
    row.Remove:SetHighlightAtlas("common-icon-redx", "ADD")
    row.Remove:SetScript("OnClick", function()
        if LineOf(row) then
            TakeBoxes()
            table.remove(editing.e, row.index)
            RefreshSettings()
        end
    end)
    UI.SetTooltip(row.Remove, L["Take this line out."])
    return row
end

local function CreateSettings()
    settings = CreateFrame("Frame", nil, view, "TooltipBackdropTemplate")
    settings:SetSize(SETTINGS_WIDTH, SETTINGS_HEIGHT)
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

    -- The kinds of events it does, one or more, beside its name, in the
    -- game's words. Taking one out takes its places out of the lines.
    local kindsLabel = settings:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    kindsLabel:SetPoint("TOPLEFT", 270, -32)
    kindsLabel:SetText(L["Type"])
    settings.Kinds = {}
    local previous
    for _, eventType in ipairs(Teams.KINDS) do
        local check = CreateFrame("CheckButton", nil, settings, "UICheckButtonTemplate")
        check:SetSize(24, 24)
        if previous then
            check:SetPoint("LEFT", previous.Label, "RIGHT", 12, 0)
        else
            check:SetPoint("TOPLEFT", 264, -44)
        end
        check.Label = settings:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
        check.Label:SetPoint("LEFT", check, "RIGHT", 2, 0)
        check.Label:SetText(UI.TypeName(eventType))
        check.eventType = eventType
        check:SetScript("OnClick", function(self)
            TakeBoxes()
            local on = self:GetChecked() and true or false
            editing.k = Teams.KindsWith(editing.k, eventType, on)
            if not on then
                for _, line in ipairs(editing.e) do
                    if line.ii and UI.PlaceType(line.ii) == eventType then
                        line.ii, line.sl = nil, nil
                    end
                end
            end
            RefreshSettings()
        end)
        settings.Kinds[#settings.Kinds + 1] = check
        previous = check
    end

    -- Its schedule: the table's title and its columns' names, its lines,
    -- and a button for one more.
    local scheduleLabel = settings:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    scheduleLabel:SetPoint("TOPLEFT", 14, -74)
    scheduleLabel:SetText(("%s |cff808080%s|r"):format(L["Schedule"], L["(optional)"]))
    local headers = { { L["Instance"], 16 }, { L["Day"], 190 }, { L["Time"], 294 } }
    for _, header in ipairs(headers) do
        local text = settings:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
        text:SetPoint("TOPLEFT", header[2], -90)
        text:SetText(header[1])
    end
    -- Over each role's places, its icon, level with the other headers (the
    -- game's micro icons fill about half of their size).
    settings.RoleIcons = {}
    for role, x in ipairs({ 431, 467, 503 }) do
        local icon = settings:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
        icon:SetPoint("TOP", settings, "TOPLEFT", x, -82)
        icon:SetText(CreateAtlasMarkup(UI.RoleAtlas(role), UI.SETTINGS_ROLE_ICON, UI.SETTINGS_ROLE_ICON))
        settings.RoleIcons[role] = icon
    end
    settings.Lines = {}
    for index = 1, MAX_LINES do
        settings.Lines[index] = CreateLineRow(index)
    end
    settings.AddLine = UI.Button(settings, L["Add a line"], function()
        if #editing.e < MAX_LINES then
            TakeBoxes()
            editing.e[#editing.e + 1] = {}
            RefreshSettings()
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
    -- (Lines past those the window shows, kept as they are.)
    editing = { id = id, n = team.n, k = team.k or Teams.RAIDS, e = Teams.CopyLines(team.e) }
    settings.Error:SetText("")
    settings.Name:SetText(editing.n)
    for _, check in ipairs(settings.Kinds) do
        check:SetChecked(Teams.Does(editing, check.eventType))
    end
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

-- The guild's members not in the team whose name has the text typed (any
-- case, without a realm), as Bot'tar Sync's searches find theirs: the one
-- called so first, then those with a word that starts with it, then the
-- rest, each by name. nil while nothing is typed.
function TeamsView.Suggestions(team, text)
    local query = strtrim(text or ""):gsub("%-.*$", ""):lower()
    if query == "" then
        return nil
    end
    local exact, first, rest = {}, {}, {}
    for guid, entry in pairs(ns.Roster.members) do
        local name = type(entry.n) == "string" and entry.n:gsub("%-.*$", "") or nil
        if name and not (team and team.m[guid]) then
            local lower = name:lower()
            local at = lower:find(query, 1, true)
            local match = { guid = guid, name = name, class = entry.c, key = lower }
            if lower == query then
                exact[#exact + 1] = match
            elseif at == 1 or (at and lower:sub(at - 1, at - 1):find("[%s%._]")) then
                first[#first + 1] = match
            elseif at then
                rest[#rest + 1] = match
            end
        end
    end
    local function ByName(a, b)
        return a.key < b.key
    end
    table.sort(first, ByName)
    table.sort(rest, ByName)
    for _, list in ipairs({ first, rest }) do
        for _, match in ipairs(list) do
            exact[#exact + 1] = match
        end
    end
    return exact
end

-- The suggestions over the box, the chosen one marked (the first, until
-- the arrows choose another), and how many more there are.
local function UpdateSuggestions()
    local list = view.Suggestions
    local matches = TeamsView.Suggestions(Selected(), view.Add:GetText())
    list.matches = matches
    if not matches or #matches == 0 then
        list.selected = nil
        list:Hide()
        return
    end
    local shown = math.min(#matches, MAX_SUGGESTIONS)
    list.selected = math.max(1, math.min(list.selected or 1, shown))
    for index, row in ipairs(list.Rows) do
        local match = index <= shown and matches[index]
        row.match = match or nil
        if match then
            row.Text:SetText(UI.ClassColored(match.name, match.class))
            row.Selected:SetShown(index == list.selected)
        end
        row:SetShown(match and true or false)
    end
    local lines = shown
    if #matches > shown then
        list.More:SetText(L["%d more: keep typing."]:format(#matches - shown))
        list.More:SetPoint("TOPLEFT", 10, -6 - shown * SUGGESTION_HEIGHT)
        lines = shown + 1
    else
        list.More:SetText("")
    end
    list:SetHeight(lines * SUGGESTION_HEIGHT + 12)
    list:Show()
end

-- Up and down choose among the suggestions.
local function SuggestionArrow(_, key)
    local list = view.Suggestions
    local count = list:IsShown() and list.matches and math.min(#list.matches, MAX_SUGGESTIONS) or 0
    if count == 0 then
        return
    end
    if key == "UP" then
        list.selected = list.selected > 1 and list.selected - 1 or count
    elseif key == "DOWN" then
        list.selected = list.selected < count and list.selected + 1 or 1
    end
    UpdateSuggestions()
end

-- Adds a guild member to the team shown: as a starter dealing damage,
-- until moved. The box stays ready for the next.
local function AddGuid(team, guid)
    view.AddError:SetText("")
    if not team.m[guid] then
        Teams.SetMember(team.id, guid, Events.DAMAGE, false)
    end
    view.Add:SetText("")
    UpdateSuggestions()
end

-- Enter: the suggestion chosen, else the name typed.
local function AddMember()
    local team = Selected()
    local text = strtrim(view.Add:GetText() or "")
    if not team or text == "" then
        return
    end
    local list = view.Suggestions
    local chosen = list:IsShown() and list.matches and list.selected and list.matches[list.selected]
    if chosen then
        AddGuid(team, chosen.guid)
        return
    end
    local guid = Events.FindMember(text)
    if not guid then
        view.AddError:SetText(L["No guild member is called %s."]:format(text))
        return
    end
    AddGuid(team, guid)
end

-- The list of suggestions, over the box (it is at the window's bottom), on
-- the game's tooltip backdrop.
local function CreateSuggestions()
    local list = CreateFrame("Frame", nil, view.Detail, "TooltipBackdropTemplate")
    list:SetPoint("BOTTOMLEFT", view.Add, "TOPLEFT", -8, 2)
    list:SetWidth(SUGGESTIONS_WIDTH)
    list:SetFrameLevel(view.Detail:GetFrameLevel() + 20)
    list:EnableMouse(true)
    list:Hide()
    list.Rows = {}
    for index = 1, MAX_SUGGESTIONS do
        local row = CreateFrame("Button", nil, list)
        row:SetHeight(SUGGESTION_HEIGHT)
        row:SetPoint("TOPLEFT", 6, -6 - (index - 1) * SUGGESTION_HEIGHT)
        row:SetPoint("RIGHT", -6, 0)
        row.Text = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
        row.Text:SetPoint("LEFT", 4, 0)
        row.Text:SetPoint("RIGHT", -4, 0)
        row.Text:SetJustifyH("LEFT")
        row.Text:SetWordWrap(false)
        row.Selected = row:CreateTexture(nil, "BACKGROUND")
        row.Selected:SetAllPoints()
        row.Selected:SetTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
        row.Selected:SetBlendMode("ADD")
        row.Selected:SetAlpha(0.5)
        row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
        row:SetScript("OnClick", function(self)
            local team = Selected()
            if team and self.match then
                AddGuid(team, self.match.guid)
            end
        end)
        list.Rows[index] = row
    end
    list.More = list:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    view.Suggestions = list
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
    -- None yet: said in the middle, as the events' lists say theirs.
    view.NoTeams = view:CreateFontString(nil, "ARTWORK", "GameFontDisable")
    view.NoTeams:SetPoint("CENTER")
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
    -- Two lines, with the roles' icons in them, down to where the columns
    -- start.
    view.Info:SetHeight(26)
    view.Info:SetMaxLines(2)
    -- The whole schedule, a line each, when two lines cannot hold it.
    view.InfoHover = CreateFrame("Frame", nil, view.Detail)
    view.InfoHover:SetAllPoints(view.Info)
    view.InfoHover:EnableMouse(true)
    UI.SetTooltip(view.InfoHover, function()
        local team = Selected()
        return team and team.n or ""
    end, function()
        local team = Selected()
        local lines = team and TeamsView.LineTexts(team) or {}
        return #lines > 0 and table.concat(lines, "\n") or nil
    end)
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
    -- Suggestions as they type: the guild's members by that name.
    CreateSuggestions()
    -- After the template's own scripts (its highlight on focus).
    view.Add:HookScript("OnTextChanged", function(_, userInput)
        if userInput then
            view.Suggestions.selected = 1
        end
        UpdateSuggestions()
    end)
    view.Add:SetScript("OnArrowPressed", SuggestionArrow)
    view.Add:SetScript("OnEscapePressed", function(self)
        self:ClearFocus()
        view.Suggestions:Hide()
    end)
    -- Clicking elsewhere hides them; a click on one of them still takes it.
    view.Add:HookScript("OnEditFocusLost", function()
        if not view.Suggestions:IsMouseOver() then
            view.Suggestions:Hide()
        end
    end)
    view.Add:HookScript("OnEditFocusGained", UpdateSuggestions)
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
        view.Suggestions:Hide()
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
    local lines = TeamsView.LineTexts(team)
    view.Info:SetText(#lines > 0 and table.concat(lines, "  ·  ") or L["No schedule set"])
    view.Settings:SetShown(manager)
    view.Delete:SetShown(Teams.MayCreate())
    for _, widget in ipairs({ view.AddLabel, view.Add, view.AddError }) do
        widget:SetShown(manager)
    end
    -- Those already in the team, by a change from elsewhere, no longer
    -- suggested.
    if not manager then
        view.Suggestions:Hide()
    elseif view.Suggestions:IsShown() then
        UpdateSuggestions()
    end
    for role, column in ipairs(view.Columns) do
        local starters, bench = MembersIn(team, role, false), MembersIn(team, role, true)
        column.Header:SetText(UI.ColumnHeaderText(role, #starters))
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
