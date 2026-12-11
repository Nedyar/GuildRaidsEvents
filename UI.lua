-- UI.lua: what the addon's screens share: the names and icons of event
-- types, roles, answers and statuses (in the game's words when it has
-- them), dates, buttons, the notification mark, and which events the
-- player has not seen yet.
local _, ns = ...
local L = ns.L

local UI = {}
ns.UI = UI

local Events = ns.Events

-- The game's calendar icons of each event type.
UI.TYPE_ICONS = {
    [0] = "Interface\\LFGFrame\\LFGIcon-Raid",
    [1] = "Interface\\LFGFrame\\LFGIcon-Dungeon",
    [2] = "Interface\\Calendar\\UI-Calendar-Event-PVP",
    [3] = "Interface\\Calendar\\MeetingIcon",
    [4] = "Interface\\Calendar\\UI-Calendar-Event-Other",
}

function UI.TypeName(eventType)
    local names = {
        [0] = CALENDAR_TYPE_RAID or L["Raid"], [1] = CALENDAR_TYPE_DUNGEON or L["Dungeon"],
        [2] = CALENDAR_TYPE_PVP or L["PvP"], [3] = CALENDAR_TYPE_MEETING or L["Meeting"],
        [4] = CALENDAR_TYPE_OTHER or L["Other"],
    }
    return names[eventType] or names[4]
end

-- Where an event of each type takes place (Events ii): one of WoW
-- Forever's raids, dungeons or battlegrounds as its Group Finder lists them
-- (C_LFGList activities of the categories Raids 114, Dungeons 2 and PvP
-- 118), by activity ID, with the game's names in its language. The game's
-- calendar gives no list on WoW Forever (EventGetTextures came back empty,
-- and so did the Encounter Journal, build 71037). Activities that share a
-- name (a battleground's level brackets) are one; PvP also has world PvP
-- (UI.WORLD_PVP, no activity).
UI.WORLD_PVP = 999999
UI.CATEGORIES = { [0] = 114, [1] = 2, [2] = 118 }
local MAX_ACTIVITY = 4000  -- activity IDs looked at (WoW Forever's go up to about 2000)
local places               -- [event type] = { { id, name, level }... }, read once

local function ActivityName(info)
    local short, full = ns.Plain(info.shortName), ns.Plain(info.fullName)
    if type(short) == "string" and short ~= "" then
        return short
    end
    return type(full) == "string" and full ~= "" and full or nil
end

local function ReadPlaces()
    places = { [0] = {}, [1] = {}, [2] = {} }
    local byCategory, seen = {}, {}
    for eventType, category in pairs(UI.CATEGORIES) do
        byCategory[category] = eventType
        seen[eventType] = {}
    end
    for id = 1, C_LFGList and C_LFGList.GetActivityInfoTable and MAX_ACTIVITY or 0 do
        local info = ns.Try(C_LFGList.GetActivityInfoTable, id)
        local eventType = ns.CanRead(info) and byCategory[ns.Plain(info.categoryID)]
        local name = eventType and ActivityName(info)
        if name and not seen[eventType][name] then
            seen[eventType][name] = true
            local level = ns.Plain(info.minLevelSuggestion) or ns.Plain(info.minLevel) or 0
            local map = ns.Plain(info.mapID)
            table.insert(places[eventType], { id = id, name = name, level = type(level) == "number" and level or 0,
                map = type(map) == "number" and map or nil })
        end
    end
    for eventType, list in pairs(places) do
        table.sort(list, function(a, b)
            if eventType ~= Events.PVP and a.level ~= b.level then
                return a.level < b.level
            end
            return a.name < b.name
        end)
    end
    table.insert(places[Events.PVP], 1, { id = UI.WORLD_PVP, name = L["World PvP"], level = 0 })
end

-- Each place's icon, by its instance's map (the same in every language;
-- WoW Forever's Group Finder gives it, mapID): the game's own icons
-- (Interface\Icons), names from a library of the game's icon files, five
-- of them seen in game. A boss's for the classic dungeons and raids that
-- have one; else the zone's where it is (Ragefire Chasm: Durotar), or one
-- of its own (Ruins of Lordaeron: its tabard). Places that share a map
-- (Blackrock Spire) may have their own by activity (PLACE_ICON_ACTIVITIES).
UI.PLACE_ICONS = {
    -- Dungeons.
    [389] = "achievement_zone_durotar",                    -- Ragefire Chasm
    [43] = "achievement_boss_mutanus_the_devourer",        -- Wailing Caverns
    [36] = "achievement_boss_edwinvancleef",               -- The Deadmines
    [33] = "achievement_boss_archmagearugal",              -- Shadowfang Keep
    [48] = "achievement_boss_bazil_akumai",                -- Blackfathom Deeps
    [34] = "achievement_boss_bazil_thredd",                -- The Stockade
    [90] = "achievement_zone_dunmorogh",                   -- Gnomeregan
    [47] = "achievement_boss_charlgarazorflank",           -- Razorfen Kraul
    [189] = "achievement_zone_tirisfalglades_01",          -- Scarlet Monastery
    [129] = "achievement_boss_amnennar_the_coldbringer",   -- Razorfen Downs
    [70] = "achievement_boss_archaedas",                   -- Uldaman
    [209] = "achievement_boss_chiefukorzsandscalp",        -- Zul'Farrak
    [349] = "achievement_boss_princesstheradras",          -- Maraudon
    [109] = "achievement_boss_shadeoferanikus",            -- Sunken Temple
    [230] = "achievement_boss_emperordagranthaurissan",    -- Blackrock Depths
    [229] = "achievement_boss_generaldrakkisath",          -- Blackrock Spire
    [429] = "achievement_zone_feralas",                    -- Dire Maul
    [289] = "achievement_zone_westernplaguelands_01",      -- Scholomance
    [329] = "achievement_zone_easternplaguelands",         -- Stratholme
    [3065] = "achievement_zone_ironforge",                 -- Hall of Thanes
    [2999] = "inv_tabard_lordaeronc60_b_01",               -- Ruins of Lordaeron
    [2998] = "achievement_zone_wetlands_01",               -- Excavation Site: Wetlands
    [2959] = "spell_arcane_teleportdalaran",               -- City of Dalaran
    [2970] = "achievement_zone_stranglethorn_01",          -- The Drowned City
    [3039] = "inv_tabard_rivergladesc60_b_01",             -- Krol'dok Stronghold
    [2994] = "achievement_zone_dustwallowmarsh",           -- Alcaz Prison
    [2974] = "achievement_zone_azshara_01",                -- Blackmaw Hold
    [3001] = "achievement_zone_ungorocrater_01",           -- Shaper's Terrace
    [2784] = "achievement_zone_ashenvale_01",              -- Demon Fall Canyon
    -- Raids.
    [309] = "achievement_boss_hakkar",                     -- Zul'Gurub
    [249] = "achievement_boss_onyxia",                     -- Onyxia's Lair
    [409] = "achievement_boss_ragnaros",                   -- Molten Core
    [469] = "achievement_boss_nefarion",                   -- Blackwing Lair
    [509] = "achievement_boss_ossiriantheunscarred",       -- Ruins of Ahn'Qiraj
    [531] = "achievement_boss_cthun",                      -- Temple of Ahn'Qiraj
    [533] = "achievement_dungeon_naxxramas",               -- Naxxramas
    [2791] = "inv_misc_head_dragon_blue",                  -- Storm Cliffs (Azuregos)
    [2789] = "achievement_zone_blastedlands_01",           -- The Tainted Scar (Kazzak)
    [2832] = "achievement_emeraldnightmare_dragonsofnightmare", -- Nightmare Grove
    [2804] = "achievement_zone_silithus_01",               -- The Crystal Vale
    [2875] = "achievement_raid_karazhan",                  -- Karazhan Crypts
    [2856] = "inv_tabard_scarletcrusade_b_01",             -- Scarlet Enclave
    [2981] = "inv_tabard_raidhyjalc60_b_01_green",         -- Hyjal Summit
    [3052] = "inv_hand_1h_raidbarrowc60_d_01",             -- Barrow Caverns
    -- Battlegrounds, and world PvP.
    [489] = "achievement_bg_captureflag_wsg",              -- Warsong Gulch
    [529] = "achievement_bg_takexflags_ab",                -- Arathi Basin
    [30] = "achievement_bg_win_av_x_times",                -- Alterac Valley
    [2997] = "inv_tabard_darkspearc60",                    -- Islas Lanza Negra (the Darkspear's)
}
UI.WORLD_PVP_ICON = "achievement_bg_killingblow_most"
-- [activity ID] = icon, over its map's (WoW Forever's activity IDs, seen
-- in game).
UI.PLACE_ICON_ACTIVITIES = {
    [812] = "achievement_boss_overlord_wyrmthalak",  -- Lower Blackrock Spire (Upper's is its map's)
}

-- An event's icon: its place's, as the form, the list and the event's view
-- show it; its type's for one with no place (a meeting, another event) or
-- a place the list has no icon for.
function UI.EventIcon(eventType, place)
    return place and UI.PlaceIcon(place) or UI.TYPE_ICONS[eventType] or UI.TYPE_ICONS[Events.OTHER]
end

-- A place's icon (a texture path), or nil for one the list has none for.
function UI.PlaceIcon(id)
    local name = id == UI.WORLD_PVP and UI.WORLD_PVP_ICON or UI.PLACE_ICON_ACTIVITIES[id]
    if not name then
        local place = UI.FindPlace(id)
        name = place and place.map and UI.PLACE_ICONS[place.map]
    end
    return name and "Interface\\Icons\\" .. name or nil
end

-- The places an event type offers, { id, name, level, map }, the lowest
-- level first (an empty list for meetings and others).
function UI.PlacesFor(eventType)
    if not places then
        ReadPlaces()
    end
    return places[eventType] or {}
end

-- Forgets the list, for the tests.
function UI.ForgetPlaces()
    places = nil
end

-- A place's name, or nil for none.
function UI.PlaceName(id)
    if not id or id == 0 then
        return nil
    elseif id == UI.WORLD_PVP then
        return L["World PvP"]
    end
    local info = C_LFGList and ns.Try(C_LFGList.GetActivityInfoTable, id)
    local name = ns.CanRead(info) and ActivityName(info)
    return name or tostring(id)
end

-- How many players a place takes, as its Group Finder activity says
-- (maxNumPlayers); nil when it does not say.
function UI.PlaceSize(id)
    local info = id and C_LFGList and ns.Try(C_LFGList.GetActivityInfoTable, id)
    local size = ns.CanRead(info) and ns.Plain(info.maxNumPlayers)
    return type(size) == "number" and size > 0 and size or nil
end

-- Places per role for a place of that size (10 when the game does not say
-- it): a group of five or fewer (a dungeon), a tank, a healer and the rest
-- damage (5: 1/1/3); bigger, a tank per ten players (two at least), a
-- healer per four (rounded up), and the rest damage. 10: 2/3/5, 20:
-- 2/5/13, 40: 4/10/26.
function UI.DefaultPlaces(id)
    local size = math.min(UI.PlaceSize(id) or 10, 3 * ns.Pack.LIMITS.slots)
    if size <= 5 then
        return { t = 1, h = 1, d = math.max(size - 2, 0) }
    end
    local tanks = math.max(2, math.floor(size / 10))
    local healers = math.ceil(size / 4)
    return { t = tanks, h = healers, d = math.min(math.max(size - tanks - healers, 0), ns.Pack.LIMITS.slots) }
end

-- A place of the lists (UI.PlacesFor): { id, name, level } and its event
-- type; nil when it is in none.
function UI.FindPlace(id)
    for eventType in pairs(UI.CATEGORIES) do
        for _, place in ipairs(UI.PlacesFor(eventType)) do
            if place.id == id then
                return place, eventType
            end
        end
    end
end

function UI.PlaceType(id)
    local _, eventType = UI.FindPlace(id)
    return eventType
end

-- Text as a search compares it: in lower case, without the accents of
-- Latin letters.
local ACCENTS = {
    ["á"] = "a", ["à"] = "a", ["â"] = "a", ["ä"] = "a", ["ã"] = "a", ["é"] = "e", ["è"] = "e", ["ê"] = "e",
    ["ë"] = "e", ["í"] = "i", ["ì"] = "i", ["î"] = "i", ["ï"] = "i", ["ó"] = "o", ["ò"] = "o", ["ô"] = "o",
    ["ö"] = "o", ["õ"] = "o", ["ú"] = "u", ["ù"] = "u", ["û"] = "u", ["ü"] = "u", ["ñ"] = "n", ["ç"] = "c",
    ["Á"] = "a", ["É"] = "e", ["Í"] = "i", ["Ó"] = "o", ["Ú"] = "u", ["Ñ"] = "n", ["Ü"] = "u", ["ß"] = "ss",
}
function UI.SearchText(text)
    return (tostring(text):gsub("[\195][\128-\191]", ACCENTS):lower())
end

-- The places of a type whose name has the text searched (all of them for
-- an empty text).
function UI.FindPlaces(eventType, text)
    local wanted = UI.SearchText(strtrim(text or ""))
    local found = {}
    for _, place in ipairs(UI.PlacesFor(eventType)) do
        if wanted == "" or UI.SearchText(place.name):find(wanted, 1, true) then
            found[#found + 1] = place
        end
    end
    return found
end

-- A place's box, as the event form and a team's schedule have it: typed to
-- search the places of a type, those found listed under it; the arrow
-- beside it lists them all. A click on one, or Enter for the first, picks
-- it. Leaving the box without picking one puts back the one picked before.
-- options: { Types() = the event types whose places it lists, in order,
-- Chosen() = the place picked (an id, or nil), Pick(place) = picks one
-- (nil: none), First() = optional, { [id] = true } of places listed first
-- (a line under them, then the rest), none = with it, the list of them all
-- starts with a row of that text that picks none, and the box shows it
-- while none is picked }.
local PLACE_ROW, PLACE_ROWS = 18, 8  -- a place's row in the list, and the rows it shows at once
local BOX_INSET = 6                  -- an edit box's border starts left of its frame

function UI.PlacePicker(parent, width, listWidth, options)
    local picker = {}
    local box = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
    box:SetSize(width, 20)
    box:SetAutoFocus(false)
    box:SetMaxLetters(64)
    local list = CreateFrame("Frame", nil, parent, "TooltipBackdropTemplate")
    picker.Box, picker.List = box, list

    local function ShowText()
        box:SetText(UI.PlaceName(options.Chosen()) or options.none or "")
    end
    -- The rows for the text typed: { place } each, after { none = true }
    -- when nothing is typed; those of First() first, then { divider =
    -- true }, then the rest.
    local function Elements(text)
        local elements, rest = {}, {}
        if options.none and strtrim(text or "") == "" then
            elements[1] = { none = true }
        end
        local first = options.First and options.First() or {}
        local firstCount = 0
        for _, eventType in ipairs(options.Types()) do
            for _, place in ipairs(UI.FindPlaces(eventType, text)) do
                if first[place.id] then
                    elements[#elements + 1] = { place = place }
                    firstCount = firstCount + 1
                else
                    rest[#rest + 1] = { place = place }
                end
            end
        end
        if firstCount > 0 and #rest > 0 then
            elements[#elements + 1] = { divider = true }
        end
        for _, element in ipairs(rest) do
            elements[#elements + 1] = element
        end
        return elements
    end
    local function ShowPlaces(text)
        local elements = Elements(text)
        list.elements = elements
        list.ScrollBox:SetDataProvider(CreateDataProvider(elements))
        list.Empty:SetShown(#elements == 0)
        list:Show()
    end
    local function HidePlaces()
        list:Hide()
        ShowText()
    end
    function picker.Pick(place)
        options.Pick(place)
        HidePlaces()
        box:ClearFocus()
    end
    -- Shows the place picked, the list hidden.
    function picker.Refresh()
        HidePlaces()
    end
    function picker.SetEnabled(on)
        box:SetEnabled(on)
        box:SetAlpha(on and 1 or 0.5)
        picker.Arrow:SetEnabled(on)
    end
    -- The rows the list shows, for the tests.
    function picker.Rows()
        return list:IsShown() and list.elements or {}
    end

    box:SetScript("OnTextChanged", function(self, userInput)
        if userInput then
            ShowPlaces(self:GetText())
        end
    end)
    box:SetScript("OnEditFocusGained", function(self)
        self:HighlightText()
        ShowPlaces("")
    end)
    box:SetScript("OnEnterPressed", function(self)
        local first = Elements(self:GetText())[1]
        if first then
            picker.Pick(first.place)
        else
            HidePlaces()
            self:ClearFocus()
        end
    end)
    box:SetScript("OnEscapePressed", function(self)
        HidePlaces()
        self:ClearFocus()
    end)
    -- Left for somewhere else: the list goes, unless a click on it is on
    -- its way.
    box:SetScript("OnEditFocusLost", function()
        C_Timer.After(0.2, function()
            if list:IsShown() and not list:IsMouseOver() then
                HidePlaces()
            end
        end)
    end)

    local arrow = CreateFrame("Button", nil, parent)
    arrow:SetSize(24, 24)
    arrow:SetPoint("LEFT", box, "RIGHT", 2, 0)
    arrow:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Up")
    arrow:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Down")
    arrow:SetDisabledTexture("Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Disabled")
    arrow:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
    arrow:SetScript("OnClick", function()
        if list:IsShown() then
            HidePlaces()
        else
            ShowPlaces("")
        end
    end)
    picker.Arrow = arrow

    local function InitRow(row, element)
        if not row.Text then
            row.Text = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
            row.Text:SetPoint("LEFT", 6, 0)
            row.Text:SetPoint("RIGHT", -6, 0)
            row.Text:SetJustifyH("LEFT")
            row.Text:SetWordWrap(false)
            local highlight = row:CreateTexture(nil, "HIGHLIGHT")
            highlight:SetAllPoints()
            highlight:SetColorTexture(1, 1, 1, 0.15)
            row:SetScript("OnClick", function(self)
                self.picker.Pick(self.place)
            end)
            row.Divider = row:CreateTexture(nil, "ARTWORK")
            row.Divider:SetHeight(1)
            row.Divider:SetPoint("LEFT", 6, 0)
            row.Divider:SetPoint("RIGHT", -6, 0)
            row.Divider:SetColorTexture(1, 0.82, 0, 0.35)
        end
        row.picker, row.place = picker, element.place
        -- The line between the first ones and the rest: nothing to pick.
        row.Divider:SetShown(element.divider == true)
        row:EnableMouse(not element.divider)
        if element.divider then
            row.Text:SetText("")
            return
        elseif element.none then
            row.Text:SetText(options.none)
            return
        end
        local text = element.place.name
        if element.place.level > 0 then
            text = ("%s |cff888888(%d)|r"):format(text, element.place.level)
        end
        row.Text:SetText(text)
    end
    list:SetSize(listWidth, PLACE_ROW * PLACE_ROWS + 12)
    list:SetPoint("TOPLEFT", box, "BOTTOMLEFT", -BOX_INSET, -2)
    -- Over the window, and over what the window shows under the box (a
    -- team's next lines are in the window's own strata).
    list:SetFrameStrata("FULLSCREEN_DIALOG")
    list:SetFrameLevel(parent:GetFrameLevel() + 50)
    list:EnableMouse(true)
    local background = list:CreateTexture(nil, "BACKGROUND", nil, -8)
    background:SetPoint("TOPLEFT", 3, -3)
    background:SetPoint("BOTTOMRIGHT", -3, 3)
    background:SetColorTexture(0.06, 0.06, 0.08, 1)
    local scrollBox = CreateFrame("Frame", nil, list, "WowScrollBoxList")
    scrollBox:SetPoint("TOPLEFT", 6, -6)
    scrollBox:SetPoint("BOTTOMRIGHT", -20, 6)
    local scrollBar = CreateFrame("EventFrame", nil, list, "MinimalScrollBar")
    scrollBar:SetPoint("TOPLEFT", scrollBox, "TOPRIGHT", 4, 0)
    scrollBar:SetPoint("BOTTOMLEFT", scrollBox, "BOTTOMRIGHT", 4, 0)
    local view = CreateScrollBoxListLinearView(0, 0, 0, 0, 0)
    view:SetElementExtent(PLACE_ROW)
    view:SetElementInitializer("Button", InitRow)
    ScrollUtil.InitScrollBoxListWithScrollBar(scrollBox, scrollBar, view)
    list.ScrollBox = scrollBox
    list.Empty = list:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    list.Empty:SetPoint("CENTER")
    list.Empty:SetText(L["Nothing found."])
    list:Hide()
    return picker
end

-- An event's type, with its place: "Raid: Molten Core".
function UI.KindText(event)
    local place = UI.PlaceName(event.ii)
    if place then
        return ("%s: %s"):format(UI.TypeName(event.ty), place)
    end
    return UI.TypeName(event.ty)
end

function UI.RoleName(role)
    if role == Events.TANK then
        return TANK or L["Tank"]
    elseif role == Events.HEALER then
        return HEALER or L["Healer"]
    end
    return DAMAGER or L["Damage"]
end

-- The plural, for the columns of an event's sign-ups.
function UI.RolesName(role)
    if role == Events.TANK then
        return L["Tanks"]
    elseif role == Events.HEALER then
        return L["Healers"]
    end
    return L["Damage"]
end

-- The game's group finder's small role icons (groupfinder-icon-role-micro-*),
-- made for small sizes. Each is drawn in the middle of its square with a
-- clear margin around it: it fills about half of the square (seen in game:
-- 13 pixels of 26).
UI.SETTINGS_ROLE_ICON = 26  -- over the settings' places, alone: 13 pixels seen (liked in game)
UI.HEADER_ROLE_ICON = 20    -- left of a column's header: about 10 seen, as tall as its letters
UI.TEXT_ROLE_ICON = 12      -- inside a line of small text, without the margin
local ROLE_ICON_MARGIN = 0.22  -- of the square's side, left out each way inside a text

function UI.RoleAtlas(role)
    local name = role == Events.TANK and "tank" or role == Events.HEALER and "heal" or "dps"
    return "groupfinder-icon-role-micro-" .. name
end

-- A role's icon inside a text, size pixels: the atlas's square without its
-- clear margin (as Bot'tar Sync's title button crops one), so that it sits
-- in the line like a letter (with it, the line grew and the text rose
-- above the icon). The whole square if the game tells nothing of it.
function UI.RoleIcon(role, size)
    local atlas = UI.RoleAtlas(role)
    local info = C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(atlas)
    local file = info and (info.file or info.filename)
    if not file then
        return CreateAtlasMarkup(atlas, size, size)
    end
    local du, dv = info.rightTexCoord - info.leftTexCoord, info.bottomTexCoord - info.topTexCoord
    local function Texel(coord)
        return math.floor(coord * 10000 + 0.5)
    end
    return ("|T%s:%d:%d:0:0:10000:10000:%d:%d:%d:%d|t"):format(file, size, size,
        Texel(info.leftTexCoord + du * ROLE_ICON_MARGIN), Texel(info.rightTexCoord - du * ROLE_ICON_MARGIN),
        Texel(info.topTexCoord + dv * ROLE_ICON_MARGIN), Texel(info.bottomTexCoord - dv * ROLE_ICON_MARGIN))
end

-- A raid's places, each number after its role's icon.
function UI.PlacesText(places)
    local size = UI.TEXT_ROLE_ICON
    return ("%s%d %s%d %s%d"):format(UI.RoleIcon(Events.TANK, size), places.t, UI.RoleIcon(Events.HEALER, size), places.h,
        UI.RoleIcon(Events.DAMAGE, size), places.d)
end

-- A column's header, as both views have it, x and y from the column's top
-- left: its role's icon on the left, a texture of its own (inside the text
-- it would make the line taller), and the header's text after it.
function UI.ColumnHeader(column, role, x, y)
    column.RoleIcon = column:CreateTexture(nil, "ARTWORK")
    column.RoleIcon:SetAtlas(UI.RoleAtlas(role))
    column.RoleIcon:SetSize(UI.HEADER_ROLE_ICON, UI.HEADER_ROLE_ICON)
    column.RoleIcon:SetPoint("CENTER", column, "TOPLEFT", x + 6, y - 6)
    column.Header = column:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    column.Header:SetPoint("TOPLEFT", x + 14, y)
    column.Header:SetPoint("RIGHT", -x, 0)
    column.Header:SetJustifyH("LEFT")
end

-- Its text: the role's name, then a count.
function UI.ColumnHeaderText(role, count)
    return ("%s %s"):format(UI.RolesName(role), count)
end

function UI.AnswerName(answer)
    if answer == Events.SIGNED then
        return CALENDAR_STATUS_SIGNEDUP or L["Signed up"]
    elseif answer == Events.TENTATIVE then
        return CALENDAR_STATUS_TENTATIVE or L["Tentative"]
    end
    return L["Not coming"]
end

function UI.StatusName(status)
    if status == Events.CONFIRMED then
        return CALENDAR_STATUS_CONFIRMED or L["Confirmed"]
    elseif status == Events.STANDBY then
        return CALENDAR_STATUS_STANDBY or L["Standby"]
    elseif status == Events.OUT then
        return CALENDAR_STATUS_OUT or L["Out"]
    elseif status == Events.PROVISIONAL then
        return CALENDAR_STATUS_TENTATIVE or L["Tentative"]
    end
    return L["No status"]
end

-- A state's name (States.lua), as the game's calendar names it.
function UI.StateName(state)
    if state == "none" then
        return CALENDAR_STATUS_NOT_SIGNEDUP or L["Not signed up"]
    elseif state == "signed" then
        return UI.AnswerName(Events.SIGNED)
    elseif state == "tentative" then
        return UI.AnswerName(Events.TENTATIVE)
    end
    return UI.StatusName(ns.States.StatusOf(state))
end

-- Each state's colour, the game calendar's own (CALENDAR_INVITESTATUS_INFO)
-- when it has one; these where it does not.
local STATE_COLORS = {
    none = { 0.5, 0.5, 0.5 }, signed = { 0.1, 1, 0.1 }, tentative = { 1, 0.5, 0.25 }, confirmed = { 0.1, 1, 0.1 },
    standby = { 1, 0.5, 0.25 }, out = { 1, 0.1, 0.1 },
}

function UI.StateColor(state)
    local info = CALENDAR_INVITESTATUS_INFO and Enum.CalendarStatus
        and CALENDAR_INVITESTATUS_INFO[Enum.CalendarStatus[ns.States.CALENDAR_NAMES[state]]]
    local color = type(info) == "table" and info.color
    if type(color) == "table" and color.r then
        return { color.r, color.g, color.b }
    end
    return STATE_COLORS[state] or STATE_COLORS.signed
end

-- A title as the game's calendar shows a locked event's.
function UI.LockedTitle(title)
    local format = CALENDAR_VIEW_EVENTTITLE_LOCKED
    if type(format) ~= "string" or not format:find("%s", 1, true) then
        format = L["%s (Locked)"]
    end
    return format:format(title)
end

-- An event's title, as the game's calendar shows a locked one.
function UI.EventTitle(event)
    return event.lk and UI.LockedTitle(event.ti) or event.ti
end

-- The state of a sign-up (or of none) by its name, in its colour.
function UI.StateText(signUp)
    local state = ns.States.Of(signUp)
    return UI.Colored(UI.StateName(state), UI.StateColor(state))
end

function UI.Colored(text, color)
    return ("|cff%02x%02x%02x%s|r"):format(color[1] * 255, color[2] * 255, color[3] * 255, text)
end

function UI.ClassColored(name, class)
    local color = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
    if color and color.colorStr then
        return ("|c%s%s|r"):format(color.colorStr, name)
    end
    return name
end

local WEEKDAYS = { "Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday" }
local MONTHS = { "January", "February", "March", "April", "May", "June", "July", "August", "September", "October",
    "November", "December" }

function UI.WeekdayName(weekday)
    return _G["WEEKDAY_" .. WEEKDAYS[weekday]:upper()] or WEEKDAYS[weekday]
end

function UI.MonthName(month)
    return _G["MONTH_" .. MONTHS[month]:upper()] or MONTHS[month]
end

-- "Monday 24 November", from a time of the game's calendar.
function UI.DayText(naive)
    local date = Events.DateOf(naive)
    return L["%s %d %s"]:format(UI.WeekdayName(date.weekday), date.day, UI.MonthName(date.month))
end

-- "21:00".
function UI.HourText(naive)
    local date = Events.DateOf(naive)
    return ("%02d:%02d"):format(date.hour, date.minute)
end

-- "Monday 24 November, 21:00".
function UI.DateText(naive)
    return ("%s, %s"):format(UI.DayText(naive), UI.HourText(naive))
end

-- A button of the addon's window. Those that create or change an event in
-- the game's calendar (Create, Save, Create in calendar) call it first
-- thing in their click, the only time the game takes it.
function UI.Button(parent, text, onClick)
    local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    button:SetText(text)
    button:SetSize(math.max(button:GetTextWidth() + 28, 80), 22)
    button:SetMotionScriptsWhileDisabled(true)
    button:SetScript("OnClick", onClick)
    return button
end

function UI.SetTooltip(widget, title, text)
    widget:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(type(title) == "function" and title(self) or title, 1, 1, 1)
        local body = type(text) == "function" and text(self) or text
        if body then
            GameTooltip:AddLine(body, 1, 0.82, 0, true)
        end
        GameTooltip:Show()
    end)
    widget:SetScript("OnLeave", GameTooltip_Hide)
end

-- A window's title bar button with an icon, beside its close button, as
-- Bot'tar Sync's (the same look): the red frame of the game's close button,
-- with its pressed and highlight looks, as big as the window's close
-- button; its cross covered by its own plain red (a thin column of it,
-- stretched), and the icon on it, square, without the border the game's
-- icons carry. Placed left of close, as far from it as the game's buttons
-- are from each other.
local TITLE_FRAME, TITLE_PRESSED, TITLE_HIGHLIGHT = "RedButton-Exit", "RedButton-Exit-Pressed", "RedButton-Highlight"
local TITLE_SIZE = 24          -- when the window's close button has no size
local TITLE_RIM = 0.125        -- the frame's rim, part of the size: the red starts there
local TITLE_PLAIN = { 0.17, 0.22 }  -- a column of the frame with only red in it
local TITLE_ICON = 0.19        -- the margin around the icon, part of the size
local ICON_CROP = { 0.08, 0.92, 0.08, 0.92 }

local function HasAtlas(name)
    return C_Texture ~= nil and C_Texture.GetAtlasInfo ~= nil and C_Texture.GetAtlasInfo(name) ~= nil
end

function UI.TitleButton(parent, close, icon, title, line, onClick)
    local size = close and close.GetWidth and close:GetWidth() or 0
    size = size > 0 and size or TITLE_SIZE
    local button = CreateFrame("Button", nil, parent)
    button:SetSize(size, size)
    if close and close.GetFrameLevel then
        button:SetFrameLevel(close:GetFrameLevel())
    end
    local native = HasAtlas(TITLE_FRAME)
    local rim = math.floor(size * TITLE_RIM + 0.5)
    local margin = native and math.floor(size * TITLE_ICON + 0.5) or 1
    button.Frame = button:CreateTexture(nil, "BACKGROUND")
    button.Frame:SetAllPoints()
    if native then
        button.Frame:SetAtlas(TITLE_FRAME)
        button.Fill = button:CreateTexture(nil, "BORDER")
        button.Fill:SetPoint("TOPLEFT", rim, -rim)
        button.Fill:SetPoint("BOTTOMRIGHT", -rim, rim)
    else
        -- A thin dark border, should the game lack its red button.
        button.Frame:SetColorTexture(0, 0, 0, 1)
    end
    local function Fill(atlas)
        local info = button.Fill and C_Texture.GetAtlasInfo(atlas)
        local file = info and (info.file or info.filename)
        if not file then
            return
        end
        local du, dv = info.rightTexCoord - info.leftTexCoord, info.bottomTexCoord - info.topTexCoord
        button.Fill:SetTexture(file)
        button.Fill:SetTexCoord(info.leftTexCoord + du * TITLE_PLAIN[1], info.leftTexCoord + du * TITLE_PLAIN[2],
            info.topTexCoord + dv * TITLE_RIM, info.bottomTexCoord - dv * TITLE_RIM)
    end
    Fill(TITLE_FRAME)
    button.Icon = button:CreateTexture(nil, "ARTWORK")
    button.Icon:SetTexture(icon)
    button.Icon:SetTexCoord(unpack(ICON_CROP))
    local function PlaceIcon(offset)
        button.Icon:ClearAllPoints()
        button.Icon:SetPoint("TOPLEFT", margin + offset, -margin - offset)
        button.Icon:SetPoint("BOTTOMRIGHT", -margin + offset, margin - offset)
    end
    PlaceIcon(0)
    local highlight = button:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetAllPoints()
    if native and HasAtlas(TITLE_HIGHLIGHT) then
        highlight:SetAtlas(TITLE_HIGHLIGHT)
    else
        highlight:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
    end
    highlight:SetBlendMode("ADD")
    -- Pressed: the frame's pressed look, and the icon a pixel down and right.
    local pressed = native and HasAtlas(TITLE_PRESSED)
    button:SetScript("OnMouseDown", function()
        if pressed then
            button.Frame:SetAtlas(TITLE_PRESSED)
            Fill(TITLE_PRESSED)
        end
        PlaceIcon(1)
    end)
    button:SetScript("OnMouseUp", function()
        if pressed then
            button.Frame:SetAtlas(TITLE_FRAME)
            Fill(TITLE_FRAME)
        end
        PlaceIcon(0)
    end)
    button:SetScript("OnClick", onClick)
    button:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:SetText(title)
        GameTooltip:AddLine(line, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", GameTooltip_Hide)
    button:ClearAllPoints()
    if close then
        button:SetPoint("RIGHT", close, "LEFT", -2, 0)
    else
        button:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -30, -4)
    end
    return button
end

-- Blizzard's notification mark, as its Roster tab shows it for applicants:
-- centred on parent's top right corner (moved by x, y), on a frame of its
-- own, over parent. At the atlas's own size. Hidden at first.
function UI.NewMark(parent, x, y)
    local mark = CreateFrame("Frame", nil, parent)
    mark:SetSize(1, 1)
    mark:SetPoint("CENTER", parent, "TOPRIGHT", x or 0, y or 0)
    mark.Icon = mark:CreateTexture(nil, "OVERLAY")
    mark.Icon:SetAtlas("communities-icon-notification", true)
    mark.Icon:SetPoint("CENTER")
    mark:Hide()
    return mark
end

-- Events the player has not seen ----------------------------------------------------------------

-- OwnState().seen = { [key] = true }: events whose row the player saw.
local function Seen()
    local own = ns.Data.OwnState()
    own.seen = own.seen or {}
    return own.seen
end

function UI.MeetsLevel(event)
    return (event.ml or 0) == 0 or (UnitLevel("player") or 0) >= event.ml
end

-- An upcoming event the player may go to, has not answered and has not
-- seen in the list.
function UI.IsUnseen(event)
    if not ns.playerGUID or not ns.db or not UI.MeetsLevel(event) or Seen()[event.key] then
        return false
    end
    return Events.Mine(event) == nil
end

function UI.MarkSeen(key)
    if ns.playerGUID and ns.db and not Seen()[key] then
        Seen()[key] = true
        return true
    end
    return false
end

-- Forgets the events no longer listed.
function UI.TidySeen()
    if not ns.playerGUID or not ns.db then
        return
    end
    local seen = Seen()
    for key in pairs(seen) do
        if not Events.Get(key) then
            seen[key] = nil
        end
    end
end

-- How many upcoming events wait for the player: those not seen.
function UI.Waiting()
    local unseen = 0
    for _, event in ipairs(Events.List("upcoming")) do
        if UI.IsUnseen(event) then
            unseen = unseen + 1
        end
    end
    return unseen
end
