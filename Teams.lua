-- Teams.lua: the guild's teams (TeamsView.lua shows them), as every
-- client works them out from the members' records (tt, see Pack.lua).
--
--   - A team has a name, the kinds of events it does (raids, dungeons, PvP:
--     one or more), its members (each in a role, starting or on the bench;
--     anyone may be in several teams), its leaders and moderators, and its
--     schedule: lines, each with any of a place of those kinds (with its
--     places per role), a weekday and an hour (EventForm.lua fills a new
--     event of the team's with the next one).
--   - Only officers (the guild master and the ranks with the game's "Has
--     officer privileges") create and delete teams. Officers, its leaders
--     and its moderators change it; officers and its leaders name and take
--     back its leaders and moderators.
--   - A change travels as the whole team, in its maker's record; every
--     client replays everyone's in the order they were made, each counting
--     only if its maker might make it by then (a moderator's leaves the
--     leaders and moderators as they were). A deletion by an officer counts
--     whatever comes after it.
--   - So that a team does not go with the member who made it (they leave
--     the guild, or are an officer no more), each officer's client keeps
--     every team as it is in its own record too (Teams.Keep).
--   - An event of a team's (Events.lua): its leaders and moderators are
--     its moderators too, once they are in its list, as the game's
--     calendar lets a moderator be named only then.
local _, ns = ...

local Teams = {}
ns.Teams = Teams

local LIMITS = ns.Pack.LIMITS

Teams.MODERATOR, Teams.LEADER = 1, 2
Teams.LEVEL = 60  -- the minimum level of a team's events (but a dungeon's: its own)

-- The kinds of events a team may do: the event types (the game's numbers,
-- as Events.lua has them) of raids, dungeons and PvP. A team's (k) are a
-- bit for each, 2 ^ type; raids alone when it has none (as teams first were).
Teams.KINDS = { 0, 1, 2 }
Teams.RAIDS = 1  -- k with raids alone

local cache  -- { [id] = team }: the teams, until the data or the roster change

function Teams.Invalidate()
    cache = nil
end

-- Whether events of that type are one of the kinds the team does.
function Teams.Does(team, eventType)
    return Teams.IsKind(eventType) and math.floor((team.k or Teams.RAIDS) / 2 ^ eventType) % 2 == 1
end

-- Whether a team may do events of that type at all (not meetings, others).
function Teams.IsKind(eventType)
    return eventType == 0 or eventType == 1 or eventType == 2
end

-- Kinds k with eventType's added (on) or taken out.
function Teams.KindsWith(k, eventType, on)
    local bit = 2 ^ eventType
    local has = math.floor(k / bit) % 2 == 1
    if on and not has then
        return k + bit
    elseif not on and has then
        return k - bit
    end
    return k
end

-- The lines of a team's schedule ({ ii, sl, wd, tm }), copied.
function Teams.CopyLines(lines)
    local copy = {}
    for index, line in ipairs(lines or {}) do
        copy[index] = { ii = line.ii, wd = line.wd, tm = line.tm,
            sl = line.sl and { t = line.sl.t, h = line.sl.h, d = line.sl.d } or nil }
    end
    return copy
end

-- A team's fields, copied.
local function Copy(team)
    local copy = { n = team.n, k = team.k, e = Teams.CopyLines(team.e), l = {}, m = {} }
    for guid, rank in pairs(team.l or {}) do
        copy.l[guid] = rank
    end
    for guid, member in pairs(team.m or {}) do
        copy.m[guid] = { ro = member.ro, s = member.s }
    end
    return copy
end

-- Every record's versions of each team, replayed in the order they were
-- made (see the top of this file): { [id] = team }, a team being its
-- fields plus id, at (its last change counted) and x (deleted, those kept
-- apart).
local function Build()
    local teams, deleted = {}, {}
    local guild = ns.Data.CurrentGuild(false)
    if not guild then
        return teams, deleted
    end
    local versions = {}
    for guid, record in pairs(guild.members) do
        if not ns.Roster.ready or ns.Roster.members[guid] then
            for id, copy in pairs(record.tt or {}) do
                versions[id] = versions[id] or {}
                table.insert(versions[id], { by = guid, copy = copy })
            end
        end
    end
    for id, list in pairs(versions) do
        table.sort(list, function(a, b)
            if a.copy.at ~= b.copy.at then
                return a.copy.at < b.copy.at
            end
            return a.by < b.by
        end)
        local state, gone
        for _, version in ipairs(list) do
            local officer = ns.Rights.IsOfficer(version.by)
            if version.copy.x then
                if officer and state then
                    gone = version.copy.at
                    break
                end
            elseif not state then
                if officer then
                    state = Copy(version.copy)
                    state.at = version.copy.at
                end
            else
                local rank = state.l[version.by]
                if officer or rank then
                    local nextState = Copy(version.copy)
                    if not officer and rank ~= Teams.LEADER then
                        nextState.l = state.l
                    end
                    nextState.at = version.copy.at
                    state = nextState
                end
            end
        end
        if state then
            state.id = id
            if gone then
                state.x = gone
                deleted[id] = state
            else
                teams[id] = state
            end
        end
    end
    return teams, deleted
end

local deletedCache

function Teams.All()
    if not cache then
        cache, deletedCache = Build()
    end
    return cache
end

function Teams.Get(id)
    return id and Teams.All()[id] or nil
end

-- The teams by name, for lists: { team... }.
function Teams.List()
    local list = {}
    for _, team in pairs(Teams.All()) do
        list[#list + 1] = team
    end
    table.sort(list, function(a, b)
        local na, nb = a.n:lower(), b.n:lower()
        if na ~= nb then
            return na < nb
        end
        return a.id < b.id
    end)
    return list
end

-- Rights -----------------------------------------------------------------------------------------

function Teams.MayCreate(guid)
    return ns.Rights.IsOfficer(guid or ns.playerGUID)
end

-- Whether guid may change the team: an officer, one of its leaders or
-- moderators.
function Teams.MayManage(team, guid)
    guid = guid or ns.playerGUID
    return team ~= nil and (ns.Rights.IsOfficer(guid) or team.l[guid] ~= nil)
end

-- Whether guid may name or take back the team's leaders and moderators: an
-- officer or one of its leaders.
function Teams.MayRank(team, guid)
    guid = guid or ns.playerGUID
    return team ~= nil and (ns.Rights.IsOfficer(guid) or team.l[guid] == Teams.LEADER)
end

-- The player's changes ----------------------------------------------------------------------------

local function Own()
    return ns.Data.GetOwnRecord(true)
end

local function Touch(record)
    ns.Data.TouchOwn(record, "teams")
    Teams.Invalidate()
    ns.Events.Invalidate()
end

local function HasRoom(record, id)
    if record.tt == nil or record.tt[id] ~= nil then
        return true
    end
    local count = 0
    for _ in pairs(record.tt) do
        count = count + 1
    end
    return count < LIMITS.teams
end

-- Writes the team, changed by change(copy), as the player's version: newer
-- than the one it changes. Whether it did.
local function Write(team, change)
    local record = Own()
    if not record or not HasRoom(record, team.id) then
        return false
    end
    local copy = Copy(team)
    change(copy)
    copy.at = math.max(ns.Now(), (team.at or 0) + 1)
    if not ns.Data.CleanTeam(copy, ns.Now() + 1) then
        return false
    end
    record.tt = record.tt or {}
    record.tt[team.id] = copy
    Touch(record)
    return true
end

local lastID

-- A new team's ID: from the time, and the player's GUID, so that two
-- officers making one in the same second do not make one.
local function NewID()
    local number = math.max(ns.Now(), (lastID or 0) + 1)
    lastID = number
    return ns.Events.ToBase36(number) .. ns.Events.ToBase36(ns.Pack.Hash(ns.playerGUID) % 1296)
end

-- Creates a team, as an officer. Returns its ID, or nil.
function Teams.Create(name)
    name = type(name) == "string" and strtrim(name) or ""
    if not Teams.MayCreate() or name == "" then
        return nil
    end
    local id = NewID()
    if not Write({ id = id, n = name, k = Teams.RAIDS, e = {}, l = {}, m = {} }, function() end) then
        return nil
    end
    return id
end

-- Deletes a team, for everyone, as an officer. Whether it did.
function Teams.Delete(id)
    local team = Teams.Get(id)
    local record = Own()
    if not team or not record or not Teams.MayCreate() or not HasRoom(record, id) then
        return false
    end
    record.tt = record.tt or {}
    record.tt[id] = { at = math.max(ns.Now(), team.at + 1), x = true }
    Touch(record)
    return true
end

-- Changes a team the player may manage: change(copy) edits a copy of its
-- fields. Whether it did.
function Teams.Change(id, change)
    local team = Teams.Get(id)
    if not Teams.MayManage(team) then
        return false
    end
    return Write(team, change)
end

function Teams.SetName(id, name)
    name = type(name) == "string" and strtrim(name) or ""
    return name ~= "" and Teams.Change(id, function(copy)
        copy.n = name
    end)
end

-- The team's schedule: lines in order, each with any of a place (a raid, a
-- dungeon, a battleground) with its places per role (ii, sl = { t, h, d }),
-- a weekday (wd, 1 Sunday ... 7 Saturday, as Events.DateOf gives them) and
-- an hour (tm, minutes after midnight). A raid may be on several lines
-- (several days to finish it).
function Teams.SetLines(id, lines)
    return Teams.Change(id, function(copy)
        copy.e = Teams.CopyLines(lines)
    end)
end

-- A member of the team, in a role (Events.TANK...), starting or on the
-- bench; role nil takes them out of it (and their rank with them).
function Teams.SetMember(id, guid, role, bench)
    return Teams.Change(id, function(copy)
        if role then
            copy.m[guid] = { ro = role, s = bench == true or nil }
        else
            copy.m[guid] = nil
            copy.l[guid] = nil
        end
    end)
end

-- A member's rank in the team: Teams.LEADER, MODERATOR, or nil for none,
-- as an officer or one of its leaders.
function Teams.SetRank(id, guid, rank)
    local team = Teams.Get(id)
    if not Teams.MayRank(team) then
        return false
    end
    return Write(team, function(copy)
        copy.l[guid] = rank
    end)
end

-- What the team does when ---------------------------------------------------------------------

-- When a line with a weekday comes next after now (Events.Naive): that
-- day at its hour, once the hour is still to come; with no hour, that day
-- from today on (its midnight).
local function NextTime(line, now)
    local today = ns.Events.DateOf(now)
    local midnight = ns.Events.Naive(today.year, today.month, today.day, 0, 0)
    for ahead = 0, 7 do
        local day = midnight + ahead * 86400
        if ns.Events.DateOf(day).weekday == line.wd then
            local start = day + (line.tm or 0) * 60
            if not line.tm or start > now then
                return start
            end
        end
    end
end

-- The line of the team's schedule a new event of the team's is for, and
-- its day when it has one (Events.Naive, its midnight when it has no
-- hour): the one with a weekday that comes next; with none, the first.
-- Only lines of that place when place is given, and those fits(line) takes
-- when it is given. nil when there is none.
function Teams.NextLine(team, place, now, fits)
    now = now or ns.Events.Now()
    local best, bestStart, first
    for _, line in ipairs(team.e or {}) do
        if (not place or line.ii == place) and (not fits or fits(line)) then
            first = first or line
            local start = line.wd and NextTime(line, now)
            if start and (not bestStart or start < bestStart) then
                best, bestStart = line, start
            end
        end
    end
    return best or first, bestStart
end

-- Whether a place is on any line of the team's schedule.
function Teams.HasPlace(team, place)
    for _, line in ipairs(team.e or {}) do
        if line.ii == place then
            return true
        end
    end
    return false
end

-- Upkeep ------------------------------------------------------------------------------------------

-- An officer's client keeps every team as it is (and each one deleted, as
-- deleted) in its own record, so that a team stays while any officer runs
-- the addon. Written only when the record's is older.
function Teams.Keep()
    local record = ns.Data.GetOwnRecord(false)
    if not record or not ns.Roster.ready or not ns.Rights.IsOfficer(ns.playerGUID) then
        return
    end
    Teams.All()
    local changed = false
    for id, team in pairs(cache) do
        local own = record.tt and record.tt[id]
        if not own or own.x or own.at < team.at then
            local copy = Copy(team)
            copy.at = team.at
            record.tt = record.tt or {}
            record.tt[id] = copy
            changed = true
        end
    end
    for id, team in pairs(deletedCache) do
        local own = record.tt and record.tt[id]
        if not own or not own.x then
            record.tt = record.tt or {}
            record.tt[id] = { at = team.x, x = true }
            changed = true
        end
    end
    if changed then
        Touch(record)
    end
end

function Teams.Init()
    ns.On("DataChanged", Teams.Invalidate)
    ns.On("RosterUpdated", Teams.Invalidate)
    ns.On("EventsChanged", function()
        ns.Debounce("TeamsKeep", 5, Teams.Keep)
    end)
end
