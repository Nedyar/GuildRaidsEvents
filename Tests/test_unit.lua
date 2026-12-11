-- Records (Pack.lua, Data.lua), times, how events and sign-ups are worked
-- out (Events.lua), the texts in every language and the release files.
local H = ...

local world = H.NewWorld({ seed = 1 })
local solo = world:NewClient("Solo Name", { rank = "Guild Master", rankIndex = 0 })
world:Login(solo)
world:RunFor(30)
local ns = solo.ns
local Pack, Data, Events = ns.Pack, ns.Data, ns.Events
local now = ns.Now()

H.section("Loading")
H.eq(#world.errors, 0, "no errors while loading and starting")
for _, err in ipairs(world.errors) do
    print("   " .. err)
end
H.check(type(GuildRaidsEvents) == "nil" and type(solo.env.GuildRaidsEvents) == "table", "the public API is a global of the game")

H.section("Times of the game's calendar")
H.eq(Events.Naive(1970, 1, 1, 0, 0), 0, "the start of 1970 is 0")
H.eq(Events.Naive(2000, 1, 1, 0, 0), 946684800, "a date as seconds, as if UTC (the Unix time of 2000-01-01 UTC)")
H.eq(Events.Naive(2026, 11, 24, 21, 30), 1795555800, "and with hours and minutes")
local date = Events.DateOf(Events.Naive(2024, 2, 29, 23, 45))
H.check(date.year == 2024 and date.month == 2 and date.day == 29 and date.hour == 23 and date.minute == 45,
    "and back, a leap day too")
H.eq(Events.DateOf(Events.Naive(2026, 11, 22, 12, 0)).weekday, 1, "22 November 2026 is a Sunday (1, as the game counts)")
H.eq(Events.DateOf(Events.Naive(2026, 11, 28, 12, 0)).weekday, 7, "and the 28th a Saturday")
for _, case in ipairs({ { 1999, 12, 31 }, { 2000, 3, 1 }, { 2100, 2, 28 }, { 2025, 1, 1 } }) do
    local back = Events.DateOf(Events.Naive(case[1], case[2], case[3], 0, 0))
    H.check(back.year == case[1] and back.month == case[2] and back.day == case[3],
        ("%04d-%02d-%02d survives the round trip"):format(case[1], case[2], case[3]))
end
H.eq(Events.Offset(), 0, "the calendar's clock and the server's agree here (both UTC)")
H.eq(Events.ToBase36(0), "0", "base 36: zero")
H.eq(Events.ToBase36(36 * 36 + 35), "10z", "base 36: digits and letters")

H.section("Pack: records")
local GUID = "Player-1-0000000A"
local start = Events.Naive(2026, 12, 1, 21, 0)
local record = {
    n = "Solo Name", rl = "TestRealm", t = now, av = 100,
    ev = {
        { id = "t2abc", ty = 0, ti = "Molten Core", tm = start, de = "Bring fire resistance.\nBe on time.",
          sl = { t = 2, h = 4, d = 14 }, ml = 60, ii = 839, wk = true, lk = true, ci = 2773004, at = now },
        { id = "t2abd", ty = 4, ti = "Fishing contest", tm = start + 86400, ml = 0, ci = 0, at = now - 10, x = true },
    },
    pe = { ["Player-1-0000000B/zz"] = { ty = 1, ti = "Scholomance", tm = start, ml = 0, at = now } },
    su = { ["Player-1-0000000B/zz"] = { st = 1, ro = 2, no = "late 10 min", at = now },
        ["Player-1-0000000A/t2abc"] = { st = 3, at = now } },
    ms = { ["Player-1-0000000A/t2abc"] = { ["Player-1-0000000C"] = { st = 2, at = now }, ["Player-1-0000000D"] = { st = 0, at = now } } },
    xs = { ["Player-1-0000000A/t2abc"] = { ["Player-1-0000000E"] = { st = 2, ro = 1, no = "from Discord", at = now } } },
    mo = { ["Player-1-0000000A/t2abc"] = { ["Player-1-0000000C"] = { on = true, at = now }, ["Player-1-0000000D"] = { on = false, at = now } } },
    ra = { ["Player-1-0000000A/t2abc"] = { ["Player-1-0000000C"] = { ro = 1, at = now }, ["Player-1-0000000D"] = { ro = 3, at = now } } },
    cs = {
        [2773004] = { at = now, cr = "Player-1-0000000A", l = { ["Player-1-00000010"] = { s = 6, m = false, r = now - 60 },
            ["Player-1-00000011"] = { s = 8, m = true, r = 0 } } },
        [2773005] = { at = now - 5, cr = "Player-1-0000000B", de = "Made in the calendar.", l = {} },
    },
    tt = {
        -- Zul'Gurub on Monday and Tuesday at 19:00, Thursday at no hour,
        -- 20:30 on no day, Onyxia on no day at no hour.
        t1abc = { at = now, n = "Thursday team", k = 3, e = {
                { ii = 836, sl = { t = 2, h = 3, d = 15 }, wd = 2, tm = 1140 },
                { ii = 836, sl = { t = 2, h = 3, d = 15 }, wd = 3, tm = 1140 },
                { wd = 5 }, { tm = 1230 }, { ii = 838, sl = { t = 4, h = 10, d = 26 } } },
            l = { ["Player-1-0000000C"] = 2, ["Player-1-0000000D"] = 1 },
            m = { ["Player-1-0000000C"] = { ro = 1 }, ["Player-1-0000000D"] = { ro = 3, s = true } } },
        t1abd = { at = now - 1, x = true },
        t1abe = { at = now - 2, n = "No schedule", e = {}, l = {}, m = {} },
    },
    et = { t2abc = "t1abc" },
    cf = { t = now, br = { "Player-1-0000000F" } },
}
local key, back = Pack.ReadRecord(Pack.Reader(Pack.RecordString(GUID, record)))
H.eq(key, GUID, "record key (the GUID)")
H.check(ns.Same(back, record), "record round trip, every field")
local bare = { n = "Solo Name", t = now, av = 100 }
_, back = Pack.ReadRecord(Pack.Reader(Pack.RecordString(GUID, bare)))
H.check(back.ev == nil and back.su == nil and back.ms == nil and back.xs == nil and back.cf == nil and back.pe == nil,
    "a record with nothing reads with nothing")
-- As the versions before teams, before lists read in the calendar,
-- before roles given, and before moderators, packed it (they end before
-- them: one byte each, an empty count).
local bareString = Pack.RecordString(GUID, bare)
local function Older(dropped)
    local bareReader = Pack.Reader(bareString)
    local bareLength = bareReader:UInt()
    local older = Pack.Writer()
    older:Str(bareString:sub(bareReader.pos, bareReader.pos + bareLength - 1 - dropped))
    return pcall(Pack.ReadRecord, Pack.Reader(older:Result()))
end
-- Teams as the first test builds packed them (days as bits, one hour for
-- them all or each day's, then raids with their places): each day and
-- each raid read as a line.
local emptyTeam = { n = "Solo Name", t = now, av = 100,
    tt = { t1old = { at = now, n = "Legacy team", e = {}, l = {}, m = {} } } }
local emptyReader = Pack.Reader(Pack.RecordString(GUID, emptyTeam))
local emptyLength = emptyReader:UInt()
local emptyBody = emptyReader.s:sub(emptyReader.pos, emptyReader.pos + emptyLength - 1)
local NEW_TEAM = "\8\11Legacy team\0\0\0"  -- lines, no lines, leaders, members
local teamAt = emptyBody:find(NEW_TEAM, 1, true)
local function Legacy(packed)
    local legacy = Pack.Writer()
    legacy:Str(emptyBody:sub(1, teamAt - 1) .. packed .. emptyBody:sub(teamAt + #NEW_TEAM))
    local ok, _, legacyBack = pcall(Pack.ReadRecord, Pack.Reader(legacy:Result()))
    return ok and legacyBack.tt.t1old.e
end
H.check(teamAt ~= nil, "(a team packed as lines found)")
-- Sunday and Thursday at 21:30; Zul'Gurub (836: 196 6), 2/3/15.
H.check(ns.Same(Legacy("\2\11Legacy team\17\21\30\1\196\6\2\3\15\0\0"),
    { { wd = 1, tm = 1290 }, { wd = 5, tm = 1290 }, { ii = 836, sl = { t = 2, h = 3, d = 15 } } }),
    "a team packed with one hour for all its days still reads, that hour on each")
-- Sunday at 21:30, Monday at no hour, Thursday at 19:00; no raids.
H.check(ns.Same(Legacy("\4\11Legacy team\19\21\30\255\19\0\0\0\0"),
    { { wd = 1, tm = 1290 }, { wd = 2 }, { wd = 5, tm = 1140 } }), "and one packed with each day's hour")
H.check(ns.Same(Legacy("\0\11Legacy team\0\0\0\0"), {}), "and one with nothing")
local olderOK, olderGUID, olderBack = Older(1)
H.check(olderOK and olderGUID == GUID and olderBack.et == nil, "a record packed before events' teams still reads")
olderOK, olderGUID, olderBack = Older(2)
H.check(olderOK and olderGUID == GUID and olderBack.tt == nil and olderBack.et == nil, "and one packed before teams")
olderOK, olderGUID, olderBack = Older(3)
H.check(olderOK and olderGUID == GUID and olderBack.cs == nil, "and one packed before lists read in the calendar")
olderOK, olderGUID, olderBack = Older(4)
H.check(olderOK and olderGUID == GUID and olderBack.ra == nil and olderBack.cs == nil,
    "and one packed before roles given")
olderOK, olderGUID, olderBack = Older(5)
H.check(olderOK and olderGUID == GUID and olderBack.mo == nil and olderBack.ra == nil,
    "and one packed before moderators")
-- A later version's extra fields are skipped, and the next record still reads.
local body = Pack.RecordString(GUID, record)
local reader = Pack.Reader(body)
local length = reader:UInt()
local longer = Pack.Writer()
longer:Str(body:sub(reader.pos, reader.pos + length - 1) .. "\1\2\3")
longer:Raw(Pack.RecordString("Player-1-0000000B", bare))
reader = Pack.Reader(longer:Result())
H.eq((Pack.ReadRecord(reader)), GUID, "a record with fields from a later version reads")
H.eq((Pack.ReadRecord(reader)), "Player-1-0000000B", "the record after it reads too")
local tooMany = H.DeepCopy(record)
for i = 3, Pack.LIMITS.events + 1 do
    tooMany.ev[i] = H.DeepCopy(record.ev[1])
    tooMany.ev[i].id = "x" .. i
end
H.check(not pcall(Pack.ReadRecord, Pack.Reader(Pack.RecordString(GUID, tooMany))), "too many events refused")
local longTitle = H.DeepCopy(record)
longTitle.ev[1].ti = ("x"):rep(Pack.LIMITS.title + 1)
H.check(not pcall(Pack.ReadRecord, Pack.Reader(Pack.RecordString(GUID, longTitle))), "an overlong title refused")

H.section("Data: checking records")
local clean = Data.CleanRecord(record, now)
H.check(clean ~= nil and ns.Same(clean.ev, record.ev) and ns.Same(clean.su, record.su) and ns.Same(clean.ms, record.ms)
    and ns.Same(clean.xs, record.xs) and ns.Same(clean.cf, record.cf) and ns.Same(clean.pe, record.pe),
    "a good record passes as it is")
local function Without(change)
    local copy = H.DeepCopy(record)
    change(copy)
    return Data.CleanRecord(copy, now)
end
H.eq(Data.CleanRecord(H.DeepCopy(record), now - 3600) and "kept" or "refused", "refused", "a record from the future refused")
H.eq(#Without(function(r) r.ev[1].ti = "Molten|cffff0000Core" end).ev, 1, "an event with an escape sequence left out")
H.eq(#Without(function(r) r.ev[1].ti = "" end).ev, 1, "an event without a title left out")
H.eq(#Without(function(r) r.ev[1].ty = 5 end).ev, 1, "an unknown type left out")
H.eq(#Without(function(r) r.ev[1].ii = 0.5 end).ev, 1, "a place that is no ID left out")
H.eq(#Without(function(r) r.ev[1].sl.t = Pack.LIMITS.slots + 1 end).ev, 1, "too many places left out")
H.eq(#Without(function(r) r.ev[1].tm = 12345 end).ev, 1, "an impossible start left out")
H.eq(#Without(function(r) r.ev[2].id = r.ev[1].id end).ev, 1, "two events with one ID: the second left out")
H.eq(#Without(function(r) r.ev[1].id = "bad id" end).ev, 1, "a bad ID left out")
H.check(Without(function(r) r.ev[1].de = "two\nlines" end).ev[1].de == "two\nlines", "new lines pass in a description")
H.eq(#Without(function(r) r.ev[1].de = "tab\there" end).ev, 1, "other control characters do not")
H.eq(Without(function(r) r.su["Player-1-0000000B/zz"].st = 4 end).su["Player-1-0000000B/zz"], nil, "an unknown answer left out")
H.eq(Without(function(r) r.su["Player-1-0000000B/zz"].ro = 4 end).su["Player-1-0000000B/zz"], nil, "an unknown role left out")
H.eq(Without(function(r) r.su["Player-1-0000000B/zz"].no = ("n"):rep(Pack.LIMITS.note + 1) end).su["Player-1-0000000B/zz"], nil,
    "an overlong note left out")
H.eq(Without(function(r) r.su["nokey"] = { st = 1, at = now } end).su["nokey"], nil, "an answer to a bad key left out")
H.eq(Without(function(r) r.ms["Player-1-0000000A/t2abc"]["Player-1-0000000C"].st = 9 end).ms["Player-1-0000000A/t2abc"]["Player-1-0000000C"],
    nil, "an unknown status left out")
H.eq(Without(function(r) r.su["Player-1-0000000B/zz"].at = now + 3600 end).su["Player-1-0000000B/zz"], nil,
    "an answer dated in the future left out")
H.eq(#Without(function(r) r.cf.br = { "Player-1-0000000F", "Player-1-0000000F", "nope" } end).cf.br, 1,
    "bridge characters: repeated and bad GUIDs left out")
H.check(ns.Same(clean.cs[2773005], record.cs[2773005]) and clean.cs[2773004].l["Player-1-00000010"].r == now - 60
    and clean.cs[2773004].l["Player-1-00000011"].r == nil, "lists read in the calendar pass (an unknown answer time: none)")
H.eq(Without(function(r) r.cs[2773004].l["Player-1-00000010"].s = 99 end).cs[2773004].l["Player-1-00000010"], nil,
    "a line with an unknown status left out")
H.eq(Without(function(r) r.cs[2773004].l["nope"] = { s = 6 } end).cs[2773004].l["nope"], nil, "a line with a bad GUID left out")
H.eq(Without(function(r) r.cs[2773004].at = now + 3600 end).cs[2773004], nil, "a list read in the future left out")
H.eq(Without(function(r) r.cs[2773004].cr = "nope" end).cs[2773004], nil, "a list with a bad creator left out")
H.eq(Without(function(r) r.cs[0.5] = r.cs[2773004] end).cs[0.5], nil, "a list of no calendar event left out")
H.check(ns.Same(clean.tt, record.tt) and ns.Same(clean.et, record.et), "teams and events' teams pass")
H.eq(Without(function(r) r.tt.t1abc.n = "" end).tt.t1abc, nil, "a team with no name left out")
local function LinesWithout(change)
    local lines = Without(function(r)
        change(r.tt.t1abc.e)
    end).tt.t1abc.e
    return #lines, lines
end
H.eq(Without(function(r) r.tt.t1abc.k = 8 end).tt.t1abc.k, nil, "kinds none of raids, dungeons and PvP left out (raids alone)")
H.eq(Without(function(r) r.tt.t1abc.k = 0 end).tt.t1abc.k, nil, "and no kind at all")
H.eq((LinesWithout(function(e) e[1].tm = 1440 end)), 4, "a line at no hour left out")
H.eq((LinesWithout(function(e) e[3].wd = 8 end)), 4, "a line on no weekday left out")
H.eq((LinesWithout(function(e) e[5].sl = nil end)), 4, "a raid with no places left out")
H.eq((LinesWithout(function(e) e[6] = {} end)), 5, "an empty line left out")
local _, placesOnDay = LinesWithout(function(e) e[3].sl = { t = 1, h = 1, d = 1 } end)
H.check(placesOnDay[3].wd == 5 and placesOnDay[3].sl == nil, "places with no raid left out, the line kept")
H.eq(Without(function(r) r.tt.t1abc.m["Player-1-0000000C"].ro = 4 end).tt.t1abc.m["Player-1-0000000C"], nil,
    "a member in no role left out")
H.eq(Without(function(r) r.tt.t1abc.l["Player-1-0000000C"] = 3 end).tt.t1abc.l["Player-1-0000000C"], nil,
    "an unknown rank left out")
H.eq(Without(function(r) r.et["bad id"] = "t1abc" end).et["bad id"], nil, "an event's team with a bad ID left out")

H.section("Places")
local UI = ns.UI
local dungeons = UI.PlacesFor(1)
H.eq(#dungeons, 5, "the dungeons of the game's Group Finder")
H.check(dungeons[1].name == "Sima Ígnea" and dungeons[2].name == "Wailing Caverns" and dungeons[3].name == "Scarlet Graveyard",
    "the lowest level first, by the short name when there is one")
H.check(dungeons[4].name == "Dire Maul (East)" and dungeons[5].name == "Scholomance", "the same level by name")
local pvp = UI.PlacesFor(2)
H.check(#pvp == 4 and pvp[1].id == UI.WORLD_PVP and pvp[2].name == "Alterac Valley", "world PvP, then each battleground once")
H.eq(UI.PlaceName(805), "Scarlet Graveyard", "a place's name comes from the game")
H.eq(UI.PlaceName(UI.WORLD_PVP), "World PvP", "world PvP")
H.eq(UI.PlaceName(nil), nil, "no place, no name")
H.eq(#UI.PlacesFor(3) + #UI.PlacesFor(4), 0, "none for meetings and other events")
H.eq(UI.KindText({ ty = 0, ii = 839 }), "Raid: Molten Core", "an event's type with its place")
H.eq(UI.KindText({ ty = 4 }), "Other", "or alone")
H.eq(UI.FindPlaces(1, "IGNEA")[1].name, "Sima Ígnea", "searching ignores case and accents")
H.eq(#UI.FindPlaces(1, "  "), 5, "an empty search finds all")
H.eq(#UI.FindPlaces(1, "zzz"), 0, "and one that matches nothing, none")

H.section("Events: an event as its organizer or a moderator left it")
-- A guild of five: the guild master (solo), a member who organizes, the
-- moderator they name, a bridge character and another member, whose
-- records are set by hand. (The moderator was an officer once: ranks give
-- nothing now.)
local officerKey, officer = world:AddMember("Officer Name", nil, { rank = "Officer", rankIndex = 1 })
local _, member = world:AddMember("Member Name", nil, { rank = "Member", rankIndex = 3 })
local _, bridge = world:AddMember("Bridge Name", nil, { rank = "Member", rankIndex = 3 })
local _, other = world:AddMember("Other Name", nil, { rank = "Member", rankIndex = 3 })
world.officerRanks = { [1] = true }
world:RosterChanged()
world:RunFor(5)
local guild = Data.CurrentGuild(true)
local base = { id = "e1", ty = 0, ti = "Molten Core", tm = Events.Now() + 3 * 86400, ml = 0, ci = 0, at = now - 100,
    sl = { t = 1, h = 1, d = 2 } }
guild.members[member] = { t = now, av = 100, n = "Member Name", ev = { base } }
Events.Invalidate()
local eventKey = member .. "/e1"
H.check(Events.Get(eventKey) ~= nil and Events.Get(eventKey).owner == member, "a member's event is the guild's, under its key")
guild.members[other] = { t = now, av = 100, n = "Other Name", pe = { [eventKey] = { ty = 0, ti = "Hacked", tm = base.tm, ml = 0, at = now } } }
Events.Invalidate()
H.eq(Events.Get(eventKey).ti, "Molten Core", "someone who is no moderator cannot change it")
guild.members[officer] = { t = now, av = 100, n = "Officer Name", pe = { [eventKey] = { ty = 0, ti = "Molten Core (moved)", tm = base.tm + 3600,
    ml = 0, at = now - 50, sl = { t = 1, h = 1, d = 2 } } } }
Events.Invalidate()
H.eq(Events.Get(eventKey).ti, "Molten Core", "not an officer either: ranks give nothing")
guild.members[member].mo = { [eventKey] = { [officer] = { on = true, at = now - 80 } } }
Events.Invalidate()
H.eq(Events.Get(eventKey).ti, "Molten Core", "named a moderator, but not in the event's list: nothing yet")
guild.members[officer].su = { [eventKey] = { st = 2, ro = 1, at = now - 90 } }
Events.Invalidate()
H.eq(Events.Get(eventKey).ti, "Molten Core (moved)", "in its list (tentative will do), a moderator's newer change counts")
H.eq(Events.Get(eventKey).by, officer, "and says who made it")
base.at = now - 10
base.ti = "Molten Core (organizer)"
Events.Invalidate()
H.eq(Events.Get(eventKey).ti, "Molten Core (organizer)", "the organizer's newer change wins in turn")
guild.members[officer].mo = { [eventKey] = { [other] = { on = true, at = now - 70 }, [member] = { on = false, at = now - 60 } } }
Events.Invalidate()
H.check(Events.Get(eventKey).md[other] and not Events.Get(eventKey).md[member],
    "a moderator names another; the organizer is never taken back")
guild.members[member].mo[eventKey][officer] = { on = false, at = now - 5 }
guild.members[officer].pe[eventKey].at = now
Events.Invalidate()
H.eq(Events.Get(eventKey).ti, "Molten Core (organizer)", "a moderator taken back no longer counts")
guild.members[officer].pe, guild.members[officer].mo, guild.members[member].mo = nil, nil, nil
-- Deleting it: for everyone, with no getting it back.
guild.members[other].pe = { [eventKey] = { ty = 0, ti = "Molten Core", tm = base.tm, ml = 0, at = now, x = true } }
Events.Invalidate()
H.check(Events.Get(eventKey) ~= nil and Events.Deleted()[eventKey] == nil, "someone who is no moderator cannot delete it")
guild.members[other].pe = nil
H.check(ns.Rights.IsOfficer(officer) and not ns.Rights.MayManage(officer, Events.Get(eventKey)), "an officer, no moderator")
guild.members[officer].pe = { [eventKey] = { ty = 0, ti = "Molten Core", tm = base.tm, ml = 0, at = now - 300, x = true } }
Events.Invalidate()
H.check(Events.Get(eventKey) == nil and Events.Deleted()[eventKey] ~= nil,
    "deletes it all the same, as the game's calendar lets officers (and only that)")
guild.members[officer].pe = nil
guild.members[member].mo = { [eventKey] = { [officer] = { on = true, at = now - 80 } } }
guild.members[officer].pe = { [eventKey] = { ty = 0, ti = "Molten Core", tm = base.tm, ml = 0, at = now - 200, x = true } }
Events.Invalidate()
H.check(Events.Get(eventKey) == nil and Events.Deleted()[eventKey] ~= nil, "a moderator's deletion counts, older than the organizer's change too")
H.eq(#Events.List("upcoming"), 0, "and the event is listed no more")
guild.members[officer].pe, guild.members[member].mo = nil, nil
base.x = true
Events.Invalidate()
H.check(Events.Get(eventKey) == nil and Events.Deleted()[eventKey] ~= nil, "an event 0.1.0's first builds cancelled is deleted now")
base.x = nil
Events.Invalidate()

H.section("Events: sign-ups and statuses")
local event
local function Refresh()
    Events.Invalidate()
    event = Events.Get(eventKey)
end
guild.members[solo.guid] = guild.members[solo.guid] or { t = now, av = 100 }
guild.members[solo.guid].su = { [eventKey] = { st = 1, ro = 1, at = now - 40 } }
guild.members[officer].su = { [eventKey] = { st = 1, ro = 1, no = "can heal too", at = now - 30 } }
guild.members[other].su = { [eventKey] = { st = 2, ro = 3, at = now - 20 } }
guild.members[member].su = { [eventKey] = { st = 1, ro = 3, at = now - 10 } }
Refresh()
local signUps = Events.SignUps(event)
H.eq(#signUps, 4, "four answers")
H.eq(signUps[1].guid, solo.guid, "in the order they came")
H.check(signUps[2].no == "can heal too" and signUps[2].name == "Officer Name", "with their note and name")
local counts = Events.Counts(signUps)
H.check(counts[1] == 2 and counts[2] == 0 and counts[3] == 1, "counted by role: those signed up or confirmed, not the tentative")
H.check(signUps[1].status == Events.NONE and signUps[2].status == Events.NONE and signUps[4].status == Events.NONE,
    "no status until one is given, places or not: nothing confirms by itself, as in the game's calendar")
guild.members[member].ms = { [eventKey] = { [officer] = { st = 1, at = now } } }
Refresh()
signUps = Events.SignUps(event)
H.eq(signUps[2].status, Events.CONFIRMED, "the organizer confirms the second tank")
H.eq(signUps[1].status, Events.NONE, "the first stays as they were")
guild.members[other].ms = { [eventKey] = { [solo.guid] = { st = 1, at = now + 1 } } }
Refresh()
H.eq(Events.SignUps(event)[1].status, Events.NONE, "a member who may not manage it gives no status")
guild.members[solo.guid].ms = { [eventKey] = { [officer] = { st = 3, at = now + 2 } } }
Refresh()
H.eq(Events.SignUps(event)[2].status, Events.CONFIRMED, "the guild master gives none either, by rank alone")
guild.members[member].mo = { [eventKey] = { [solo.guid] = { on = true, at = now - 60 } } }
Refresh()
signUps = Events.SignUps(event)
H.eq(signUps[2].status, Events.OUT, "named a moderator, their newer status wins")
H.eq(Events.Counts(signUps)[1], 1, "those out are not counted")

H.section("Events: sign-ups from outside the game")
guild.members[bridge] = { t = now, av = 100, n = "Bridge Name",
    xs = { [eventKey] = { [other] = { st = 1, ro = 2, no = "from Discord", at = now + 5 } } } }
Refresh()
local function Find(list, guid)
    for _, signUp in ipairs(list) do
        if signUp.guid == guid then
            return signUp
        end
    end
end
H.eq(Find(Events.SignUps(event), other).st, Events.TENTATIVE, "a character the guild master did not choose brings none in")
guild.members[solo.guid].cf = { t = now, br = { bridge } }
Refresh()
local brought = Find(Events.SignUps(event), other)
H.check(brought.st == Events.SIGNED and brought.ro == 2 and brought.external and brought.no == "from Discord",
    "a bridge character's newer sign-up counts, marked as from outside the game")
guild.members[other].su[eventKey] = { st = 3, at = now + 6 }
Refresh()
H.check(Find(Events.SignUps(event), other).st == Events.DECLINED and not Find(Events.SignUps(event), other).external,
    "the member's own newer answer wins in turn")
guild.members[officer].cf = { t = now + 10, br = {} }
Refresh()
H.check(ns.Rights.IsBridge(bridge), "the options of anyone but the guild master are left out")

H.section("Events: sign-ups made in the game's calendar")
-- Two members who never run the addon sign up in the calendar; the list
-- the bridge character's client read there says so.
local _, noAddon = world:AddMember("Calendar Name", nil, { rank = "Member", rankIndex = 3 })
local _, lateMember = world:AddMember("Late Name", nil, { rank = "Member", rankIndex = 3 })
world:RosterChanged()
world:RunFor(5)
local wasCI, wasStatuses, wasNamings = base.ci, guild.members[member].ms, guild.members[member].mo
base.ci = 2773100
local CI = base.ci
local S = { Signedup = 6, Tentative = 8, NotSignedup = 7, Confirmed = 3 }
guild.members[bridge].cs = { [CI] = { at = now + 20, cr = member, l = {
    [noAddon] = { s = S.Signedup, r = now - 500 }, [officer] = { s = S.Tentative }, [solo.guid] = { s = S.Signedup },
    [lateMember] = { s = S.NotSignedup },
} } }
Refresh()
local fromCalendar = Find(Events.SignUps(event), noAddon)
H.check(fromCalendar ~= nil and fromCalendar.calendar and fromCalendar.st == Events.SIGNED and fromCalendar.ro == nil
    and fromCalendar.name == "Calendar Name", "a member without the addon signed up in the calendar shows, marked so, with no role")
H.eq(Events.SignUps(event)[1].guid, noAddon, "in the order they answered there")
H.check(not Find(Events.SignUps(event), officer).calendar and Find(Events.SignUps(event), officer).st == Events.SIGNED,
    "a member whose answer is the addon's keeps it, whatever the calendar says")
H.check(not Find(Events.SignUps(event), solo.guid).calendar, "the player's own line is never taken from a list")
local soloAnswer = guild.members[solo.guid].su[eventKey]
guild.members[solo.guid].su[eventKey] = nil
Refresh()
H.eq(Events.Mine(event), nil, "not even with no answer of theirs: their client takes it in (CalendarMember.lua)")
guild.members[solo.guid].su[eventKey] = soloAnswer
Refresh()
H.eq(Find(Events.SignUps(event), lateMember), nil, "a line not signed up is no sign-up")
H.eq(Events.Counts(Events.SignUps(event))[3], 2, "counted like any other (damage, as they gave no role)")
guild.members[bridge].cs[CI].l[lateMember] = { s = S.Tentative }
guild.members[lateMember] = { t = now, av = 100, n = "Late Name", su = { [eventKey] = { st = Events.DECLINED, at = now + 30 } } }
Refresh()
H.eq(Find(Events.SignUps(event), lateMember).st, Events.DECLINED,
    "one who took their answer back after the list was read: not signed up")
guild.members[officer].cs = { [CI] = { at = now + 40, cr = member, l = {
    [noAddon] = { s = S.Signedup, r = now - 500 }, [lateMember] = { s = S.Tentative, r = now + 35 } } } }
Refresh()
local late = Find(Events.SignUps(event), lateMember)
H.check(late.calendar and late.st == Events.TENTATIVE and late.at == now + 35,
    "signed up in the calendar since (the addon off, say): tentative, from the newer list")
guild.members[officer].cs[CI].l[noAddon] = nil
Refresh()
H.eq(Find(Events.SignUps(event), noAddon), nil, "the newest list counts: gone from it, gone from the addon")
guild.members[officer].cs[CI].l[noAddon] = { s = S.Signedup, r = now - 500 }
guild.members[member].ms = { [eventKey] = { [noAddon] = { st = Events.CONFIRMED, at = now + 50 } } }
Refresh()
H.eq(Find(Events.SignUps(event), noAddon).status, Events.CONFIRMED, "the organizer gives them a status like anyone")
guild.members[member].mo = { [eventKey] = { [noAddon] = { on = true, at = now + 50 } } }
Refresh()
H.check(Events.IsModerator(event, noAddon), "and names them a moderator: in the list, they moderate")
guild.members[officer].cs[CI].l[noAddon] = nil
guild.members[bridge].cs = nil
Refresh()
H.check(not Events.IsModerator(event, noAddon), "out of it, no more")
H.check(Events.CalendarList(CI).by == officer and Events.CalendarList(CI).at == now + 40, "the newest list of each, and who read it")
-- The player's own lists: those someone read since go.
guild.members[solo.guid].cs = { [CI] = { at = now + 30, cr = member, l = {} } }
Events.Tidy()
H.eq(guild.members[solo.guid].cs, nil, "a list of the player's someone read since is dropped")
guild.members[solo.guid].cs = { [CI] = { at = now + 60, cr = member, l = {} }, [999] = { at = now - 2 * 86400, l = {} } }
Events.Tidy()
H.check(guild.members[solo.guid].cs[CI] ~= nil and guild.members[solo.guid].cs[999] == nil,
    "the newest is kept; one of no event known for a day is dropped")
guild.members[solo.guid].cs, guild.members[officer].cs, guild.members[lateMember] = nil, nil, nil
guild.members[member].ms, guild.members[member].mo = wasStatuses, wasNamings
base.ci = wasCI
Refresh()

H.section("Teams: who makes and changes them")
local Teams = ns.Teams
local function TeamVersion(by, at, name, ranks, x)
    guild.members[by].tt = { tm1 = x and { at = at, x = true } or { at = at, n = name, e = {}, l = ranks,
        m = { [member] = { ro = 1 }, [bridge] = { ro = 2, s = true } } } }
    Events.Invalidate()
end
TeamVersion(other, now - 50, "Not a team", { [other] = Teams.LEADER })
H.eq(Teams.Get("tm1"), nil, "a team made by someone who is no officer is none")
TeamVersion(officer, now - 40, "Core", { [member] = Teams.LEADER })
H.check(Teams.Get("tm1") ~= nil and Teams.Get("tm1").n == "Core" and Teams.Get("tm1").m[bridge].s,
    "an officer's is one (what came before it from someone else does not count)")
TeamVersion(member, now - 30, "Core B", { [member] = Teams.LEADER, [bridge] = Teams.MODERATOR })
H.check(Teams.Get("tm1").n == "Core B" and Teams.Get("tm1").l[bridge] == Teams.MODERATOR,
    "its leader changes it, and names a moderator")
TeamVersion(bridge, now - 20, "Core C", { [bridge] = Teams.LEADER })
H.check(Teams.Get("tm1").n == "Core C" and Teams.Get("tm1").l[bridge] == Teams.MODERATOR
    and Teams.Get("tm1").l[member] == Teams.LEADER, "its moderator changes it, but not its leaders and moderators")
TeamVersion(other, now - 10, "Hacked", { [other] = Teams.LEADER })
H.eq(Teams.Get("tm1").n, "Core C", "someone who is neither changes nothing")
TeamVersion(other, now - 5, nil, nil, true)
H.check(Teams.Get("tm1") ~= nil, "nor deletes it")
H.check(Teams.MayManage(Teams.Get("tm1"), bridge) and not Teams.MayRank(Teams.Get("tm1"), bridge)
    and Teams.MayRank(Teams.Get("tm1"), member) and not Teams.MayManage(Teams.Get("tm1"), other),
    "rights: moderators change it, leaders and officers name ranks")
-- Every officer's client keeps the teams: the officer who made it may stop
-- being one (or leave), the team stays.
Teams.Keep()
H.check(guild.members[solo.guid].tt and guild.members[solo.guid].tt.tm1 and guild.members[solo.guid].tt.tm1.n == "Core C",
    "the guild master's client keeps a copy")
world.officerRanks = {}
ns.Rights.ForgetRanks()
Events.Invalidate()
H.check(not ns.Rights.IsOfficer(officer) and Teams.Get("tm1") ~= nil and Teams.Get("tm1").n == "Core C",
    "the officer who made it is one no more: it stays, by the copy another officer keeps")
world.officerRanks = { [1] = true }
ns.Rights.ForgetRanks()
guild.members[solo.guid].tt.tm1 = { at = now - 25, x = true }
Events.Invalidate()
H.eq(Teams.Get("tm1"), nil, "an officer's deletion counts, older than changes made since too")
Teams.Keep()
H.check(guild.members[solo.guid].tt.tm1.x, "and is kept as such")
guild.members[solo.guid].tt = nil
TeamVersion(officer, now - 40, "Core", { [member] = Teams.LEADER, [bridge] = Teams.MODERATOR })
guild.members[member].tt, guild.members[bridge].tt, guild.members[other].tt = nil, nil, nil
Events.Invalidate()
-- When it raids.
-- Zul'Gurub on Mondays at 19:00 and Saturdays at 17:00, Thursdays at no
-- hour, 20:30 on no day; 22 November 2026 is a Sunday.
local ZG = { t = 2, h = 5, d = 13 }
local schedule = { e = { { ii = 836, sl = ZG, wd = 2, tm = 19 * 60 }, { ii = 836, sl = ZG, wd = 7, tm = 17 * 60 },
    { wd = 5 }, { tm = 20 * 60 + 30 } } }
local line, start = Teams.NextLine(schedule, nil, Events.Naive(2026, 11, 22, 12, 0))
H.check(line == schedule.e[1] and start == Events.Naive(2026, 11, 23, 19, 0), "its next line: Monday's, at its hour")
line, start = Teams.NextLine(schedule, nil, Events.Naive(2026, 11, 23, 18, 0))
H.check(line == schedule.e[1] and start == Events.Naive(2026, 11, 23, 19, 0), "on Monday before it, that one")
line, start = Teams.NextLine(schedule, nil, Events.Naive(2026, 11, 23, 20, 0))
H.check(line == schedule.e[3] and start == Events.Naive(2026, 11, 26, 0, 0), "after it, Thursday's, at no hour")
line, start = Teams.NextLine(schedule, 836, Events.Naive(2026, 11, 23, 20, 0))
H.check(line == schedule.e[2] and start == Events.Naive(2026, 11, 28, 17, 0), "Zul'Gurub's next: Saturday's")
line, start = Teams.NextLine(schedule, 836, Events.Naive(2026, 11, 28, 18, 0))
H.check(line == schedule.e[1] and start == Events.Naive(2026, 11, 30, 19, 0), "and after Saturday's, the next Monday's")
line, start = Teams.NextLine({ e = { { tm = 20 * 60 + 30 }, { ii = 838, sl = ZG } } }, nil, Events.Naive(2026, 11, 22, 12, 0))
H.check(line ~= nil and line.tm == 1230 and start == nil, "with no day on any line, the first line")
H.eq(Teams.NextLine(schedule, 838), nil, "none for a raid on no line")
H.check(Teams.HasPlace(schedule, 836) and not Teams.HasPlace(schedule, 838), "which places it has")
-- Each icon its own square of the sheet (Tests/game.lua), without its clear
-- margin, 12 pixels.
local zgPlaces = "|T4000000:12:12:0:0:10000:10000:550:1950:1100:3900|t2 |T4000000:12:12:0:0:10000:10000:3050:4450:1100:3900|t5 "
    .. "|T4000000:12:12:0:0:10000:10000:5550:6950:1100:3900|t13"
H.eq(ns.UI.PlacesText(ZG), zgPlaces, "a raid's places: each number after its role's icon, the group finder's")
H.check(ns.Same(ns.TeamsView.LineTexts(schedule), { "Zul'Gurub (" .. zgPlaces .. ") Monday 19:00",
    "Zul'Gurub (" .. zgPlaces .. ") Saturday 17:00", "Thursday", "20:30" }), "its lines as the view shows them")
local places = ns.UI.DefaultPlaces
H.check(ns.Same(places(838), { t = 4, h = 10, d = 26 }) and ns.Same(places(836), { t = 2, h = 5, d = 13 })
    and ns.Same(places(1000), { t = 2, h = 3, d = 5 }), "a raid's places at first: as many as it takes (40, 20; 10 if unknown)")
H.check(ns.Same(places(797), { t = 1, h = 1, d = 3 }), "a dungeon's, a group of five: a tank, a healer and three damage")
H.check(ns.UI.PlaceType(836) == 0 and ns.UI.PlaceType(797) == 1 and ns.UI.PlaceType(932) == 2
    and ns.UI.PlaceType(ns.UI.WORLD_PVP) == 2 and ns.UI.PlaceType(1000) == nil, "each place's type")
-- Each place's icon, by its map; none for one with no map in the list.
H.eq(ns.UI.PlaceIcon(838), "Interface\\Icons\\achievement_boss_onyxia", "a place's icon, by its map (Onyxia's Lair: 249)")
H.eq(ns.UI.PlaceIcon(796), nil, "none for a place whose map the list has not")
H.eq(ns.UI.PlaceIcon(ns.UI.WORLD_PVP), "Interface\\Icons\\achievement_bg_killingblow_most", "world PvP's")
ns.UI.PLACE_ICON_ACTIVITIES[836] = "inv_misc_head_dragon_01"
H.eq(ns.UI.PlaceIcon(836), "Interface\\Icons\\inv_misc_head_dragon_01", "an activity's own, over its map's")
ns.UI.PLACE_ICON_ACTIVITIES[836] = nil
H.eq(ns.UI.PlaceIcon(836), "Interface\\Icons\\achievement_boss_hakkar", "(Zul'Gurub's: 309)")
-- The kinds of events a team does.
H.check(Teams.Does({}, 0) and not Teams.Does({}, 1), "a team that says none does raids alone")
H.check(Teams.Does({ k = 6 }, 1) and Teams.Does({ k = 6 }, 2) and not Teams.Does({ k = 6 }, 0) and not Teams.Does({ k = 7 }, 3),
    "a bit for each kind; meetings and others are none")
H.check(Teams.KindsWith(1, 1, true) == 3 and Teams.KindsWith(3, 0, false) == 2 and Teams.KindsWith(3, 1, true) == 3
    and Teams.KindsWith(2, 0, false) == 2, "kinds added and taken out")
local mixed = { e = { { ii = 836, wd = 2 }, { ii = 797, wd = 4 }, { wd = 6 } } }
line = Teams.NextLine(mixed, nil, Events.Naive(2026, 11, 22, 12, 0), function(one)
    return not one.ii or ns.UI.PlaceType(one.ii) == 1
end)
H.check(line == mixed.e[2], "the next line of those it takes: a dungeon's (Wednesday), not Monday's raid")
-- An event of the team's: its leaders and moderators moderate it once in
-- its list.
local namedBefore, bridgeAnswers = guild.members[member].mo, guild.members[bridge].su
guild.members[member].et = { e1 = "tm1" }
guild.members[bridge].su = nil
Refresh()
H.check(event.tq == "tm1" and not Events.IsModerator(event, bridge), "the team's moderator, not in the event's list yet")
guild.members[bridge].su = { [eventKey] = { st = 1, ro = 2, at = now } }
Refresh()
H.check(Events.IsModerator(event, bridge), "signed up, they moderate it")
guild.members[member].mo = { [eventKey] = { [bridge] = { on = false, at = now } } }
Refresh()
H.check(not Events.IsModerator(event, bridge), "unless taken back since, as in the game's calendar")
guild.members[member].et, guild.members[member].mo, guild.members[bridge].su = nil, namedBefore, bridgeAnswers
guild.members[officer].tt = nil
Refresh()
-- The organizer of an event of a team they are in: signed up with their
-- role in the team, not their usual one.
local teamRole = ns.Roles.Default() == 1 and 2 or 1
guild.members[officer].tt = { tm9 = { at = now, n = "Core", e = {}, l = {}, m = { [solo.guid] = { ro = teamRole } } } }
Refresh()
local teamCreated = Events.Create({ ty = 0, ti = "Onyxia", tm = Events.Now() + 2 * 86400, de = "", ml = 60, tq = "tm9" })
local own = guild.members[solo.guid]
H.check(teamCreated ~= nil and own.su[teamCreated].ro == teamRole and ns.Roles.Default() ~= teamRole,
    "the organizer of an event of a team they are in: signed up with their team's role")
for index, one in ipairs(own.ev) do
    if solo.guid .. "/" .. one.id == teamCreated then
        table.remove(own.ev, index)
        own.et[one.id] = nil
        break
    end
end
own.su[teamCreated], own.ms[teamCreated] = nil, nil
guild.members[officer].tt = nil
Refresh()

H.section("Events: the player's own changes")
local created = Events.Create({ ty = 1, ti = "Scholomance", tm = Events.Now() + 86400, de = "", ml = 55, sl = { t = 1, h = 1, d = 3 } })
H.check(created ~= nil and Events.Get(created) ~= nil and Events.Get(created).owner == solo.guid, "creating an event")
H.check(Events.Get(created).de == nil and Events.Get(created).ci == 0, "with no description and not in the calendar yet")
H.check(Events.Change(created, { ty = 1, ti = "Scholomance!", tm = Events.Get(created).tm, ml = 55 }), "changing it")
H.check(Events.Get(created).ti == "Scholomance!" and Events.Get(created).sl == nil, "every field as the form left them")
H.check(Events.Delete(created), "deleting it")
H.check(Events.Get(created) == nil and Events.Deleted()[created] == nil, "it is gone from its organizer's record")
H.check(guild.members[solo.guid].su[created] == nil and guild.members[solo.guid].ms[created] == nil,
    "with their sign-up and the statuses they gave in it")
H.check(not Events.Change(created, { ty = 1, ti = "Scholomance", tm = Events.Now() + 86400, ml = 55 }), "and it cannot be changed again")
created = Events.Create({ ty = 1, ti = "Scholomance", tm = Events.Now() + 86400, de = "", ml = 55 })
H.check(Events.IsModerator(Events.Get(eventKey), solo.guid), "the guild master moderates a member's event")
H.check(Events.SetStatus(eventKey, solo.guid, Events.OUT), "a status out given them")
H.check(guild.members[solo.guid].su[eventKey] ~= nil and Events.IsModerator(Events.Get(eventKey), solo.guid),
    "leaves them in its list, a moderator still, as in the game's calendar")
H.check(Events.SetStatus(eventKey, solo.guid, Events.NONE), "(status taken back)")
H.check(Events.SetStatus(eventKey, member, Events.OUT), "a moderator gives the organizer a status too, as the game's calendar lets them")
local organizerLine
for _, signUp in ipairs(Events.SignUps(Events.Get(eventKey))) do
    if signUp.guid == member then
        organizerLine = signUp
    end
end
H.check(organizerLine ~= nil and organizerLine.status == Events.OUT, "out, and still in its list: the game keeps its creator")
H.check(Events.Change(eventKey, { ty = 0, ti = "Molten Core (by the master)", tm = event.tm, ml = 0 }), "a moderator (the guild master, named) changes a member's event")
H.check(guild.members[solo.guid].pe[eventKey] ~= nil and Events.Get(eventKey).ti == "Molten Core (by the master)",
    "in their own record")
H.check(not Events.Purge(eventKey), "nothing to take out of a record while it is not deleted")
H.check(Events.Delete(eventKey), "a moderator deletes it")
H.check(guild.members[solo.guid].pe[eventKey].x and Events.Get(eventKey) == nil and Events.Deleted()[eventKey] ~= nil,
    "in their own record too; it stays in its organizer's until their client takes it out")
H.check(not Events.Purge(eventKey) and #guild.members[member].ev == 1, "which only its organizer's does")
H.check(Events.Answer(created, Events.TENTATIVE, Events.HEALER, "  maybe  "), "answering")
local mine = Events.Mine(Events.Get(created))
H.check(mine and mine.st == Events.TENTATIVE and mine.ro == Events.HEALER and mine.no == "maybe", "the answer, its note trimmed")
-- The note's box takes 60 letters; with accents or ñ (2 bytes each in
-- UTF-8) they are more than 60 bytes, and such a note was dropped.
local longNote = ""
for _ = 1, Pack.LIMITS.noteLetters / 5 do
    longNote = longNote .. "ñáéí "
end
longNote = longNote:sub(1, -2) .. "ó"
H.check(#longNote > 60 and select(2, longNote:gsub("[%z\1-\127\194-\244][\128-\191]*", "")) == Pack.LIMITS.noteLetters,
    "a note of 60 letters with accents: more than 60 bytes")
H.check(Events.Answer(created, Events.SIGNED, Events.DAMAGE, longNote), "answering with it")
H.eq(Events.Mine(Events.Get(created)).no, longNote, "the whole note is kept")
local noteOK, _, noteBack = pcall(Pack.ReadRecord, Pack.Reader(Pack.RecordString(solo.guid, guild.members[solo.guid])))
H.check(noteOK and noteBack.su[created].no == longNote, "and reads back whole")
H.check(Events.Answer(created, Events.SIGNED, Events.DAMAGE, longNote .. "ñññ"), "answering with a longer one (another addon, say)")
H.eq(Events.Mine(Events.Get(created)).no, longNote, "it is cut to 60 letters, not dropped")
local answeredAt = Events.Mine(Events.Get(created)).at
H.check(Events.Answer(created, nil) and ns.States.Of(Events.Mine(Events.Get(created))) == "none", "taking it back")
local takenBack = guild.members[solo.guid].su[created]
H.check(takenBack.st == Events.DECLINED and takenBack.at > answeredAt,
    "it stays as not coming, with the time it was taken back")
H.check(Events.Answer(created, nil) and guild.members[solo.guid].su[created].at == takenBack.at,
    "taking back again changes nothing")
H.check(Events.SetStatus(created, member, Events.CONFIRMED), "giving a status in one's event")
-- Roles: the organizer (or a moderator) changes anyone's; a member, their own.
local function SignUpOf(key, guid)
    for _, signUp in ipairs(Events.SignUps(Events.Get(key))) do
        if signUp.guid == guid then
            return signUp
        end
    end
end
guild.members[member].su[created] = { st = 1, ro = 3, at = now }
guild.members[other].su[created] = { st = 1, ro = 3, at = now }
Events.Invalidate()
H.check(Events.SetRole(created, member, Events.TANK), "the organizer changes a sign-up's role")
H.eq(SignUpOf(created, member).ro, Events.TANK, "a tank now, for everyone")
H.eq(guild.members[member].su[created].at, now, "their answer untouched: the order they signed up in stays")
H.eq(Events.Counts(Events.SignUps(Events.Get(created)))[Events.TANK], 1, "and counted as one")
guild.members[member].su[created] = { st = 1, ro = 2, at = now + 50 }
Events.Invalidate()
H.eq(SignUpOf(created, member).ro, Events.HEALER, "the member's newer answer, with another role, wins in turn")
guild.members[other].ra = { [created] = { [member] = { ro = 1, at = now + 60 }, [other] = { ro = 2, at = now + 60 } } }
Events.Invalidate()
H.eq(SignUpOf(created, member).ro, Events.HEALER, "a member who does not manage it changes no one else's")
H.eq(SignUpOf(created, other).ro, Events.HEALER, "but their own, yes")
H.check(not Events.SetRole(created, member, 9), "no role that is not one")
H.check(Events.MayChangeRole(Events.Get(created), solo.guid) and Events.MayChangeRole(Events.Get(created), member),
    "the organizer may change their own and anyone's")
guild.members[other].ra, guild.members[other].su[created] = nil, nil
Events.Invalidate()
H.check(not Events.Create({ ty = 9, ti = "Bad", tm = Events.Now() + 86400 }), "an event with bad fields is not created")
local beforeMany = #guild.members[solo.guid].ev
local allMade = true
for i = 1, 25 do
    allMade = allMade and Events.Create({ ty = 4, ti = "Event " .. i, tm = Events.Now() + 86400 + i, ml = 0 }) ~= nil
end
H.check(allMade and #guild.members[solo.guid].ev == beforeMany + 25, "no limit of the addon's own on creating events")
-- An organizer is signed up and confirmed in each event of theirs: more
-- events than 0.1.0's first limits (40 with statuses, 60 answered) made the
-- record unreadable, so it was lost at the next login.
for i = 26, 75 do
    allMade = allMade and Events.Create({ ty = 4, ti = "Event " .. i, tm = Events.Now() + 86400 + i, ml = 0 }) ~= nil
end
local function CountOf(map)
    local count = 0
    for _ in pairs(map or {}) do
        count = count + 1
    end
    return count
end
local ownRecord = guild.members[solo.guid]
H.check(allMade and CountOf(ownRecord.ms) > 60 and CountOf(ownRecord.su) > 60,
    "many events, each with its organizer signed up and confirmed")
local readOK, readGUID, readBack = pcall(Pack.ReadRecord, Pack.Reader(Pack.RecordString(solo.guid, ownRecord)))
H.check(readOK and readGUID == solo.guid and CountOf(readBack.ms) == CountOf(ownRecord.ms)
    and CountOf(readBack.su) == CountOf(ownRecord.su), "the organizer's record still reads, every answer and status in it")
local loaded = readOK and Data.CleanRecord(readBack)
H.check(loaded and #loaded.ev == #ownRecord.ev and CountOf(loaded.ms) == CountOf(ownRecord.ms),
    "and loads again whole, as at the next login")
-- Nothing is ever written over the limits a record is read with.
local perEvent = Pack.LIMITS.perEvent
Pack.LIMITS.perEvent = CountOf(ownRecord.ms[created])
H.check(not Events.SetStatus(created, "Player-1-000000AB", Events.STANDBY), "a status over the limit of one event is refused")
H.check(Events.SetStatus(created, member, Events.STANDBY), "one already given still changes")
Pack.LIMITS.perEvent = perEvent
H.check(not Events.SetExternal(created, member, Events.SIGNED), "the guild master is no bridge character: nothing brought in")

H.section("Events: upkeep")
local record0 = guild.members[solo.guid]
record0.ev = {
    { id = "w1", ty = 0, ti = "Weekly raid", tm = Events.Now() - 4 * 3600, ml = 0, ci = 77, at = now - 1000, wk = true,
      lk = true },
    { id = "old", ty = 0, ti = "Old raid", tm = Events.Now() - 8 * 86400, ml = 0, ci = 0, at = now - 1000 },
}
record0.su = { ["Player-1-00000099/gone"] = { st = 1, at = now - 40 * 86400 }, ["Player-1-00000099/recent"] = { st = 1, at = now - 86400 } }
Events.Tidy()
local weekly = {}
for _, e in ipairs(record0.ev) do
    weekly[e.id] = e
end
H.eq(weekly.old, nil, "an event past a week is dropped")
H.check(weekly.w1 ~= nil and weekly.w1.wk and weekly.w1.nx, "a weekly event that started stays weekly, its next one made")
local nexts = {}
for id, e in pairs(weekly) do
    if id ~= "w1" then
        nexts[#nexts + 1] = e
    end
end
table.sort(nexts, function(a, b)
    return a.tm < b.tm
end)
local nextWeek = nexts[1]
H.check(#nexts == 2 and nextWeek.wk and nextWeek.tm == weekly.w1.tm + Events.WEEK and nextWeek.ci == 0
    and nexts[2].tm == nextWeek.tm + Events.WEEK, "next week's and the one after: always two to come, not in the calendar yet")
H.check(nextWeek ~= nil and not nextWeek.lk, "taking answers again, though last week's was locked")
H.eq(record0.su["Player-1-00000099/gone"], nil, "an answer to an event nobody knows of, a month old, is dropped")
H.check(record0.su["Player-1-00000099/recent"] ~= nil, "a recent one is kept")
local function Titled(title)
    local list = {}
    for _, e in ipairs(record0.ev) do
        if e.ti == title then
            list[#list + 1] = e
        end
    end
    table.sort(list, function(a, b)
        return a.tm < b.tm
    end)
    return list
end
local raidKey = Events.Create({ ty = 0, ti = "Raid night", tm = Events.Now() + 3 * 86400, ml = 0, wk = true })
local raids = Titled("Raid night")
H.check(raidKey ~= nil and #raids == 2 and raids[2].tm == raids[1].tm + Events.WEEK and raids[1].wk and raids[2].wk,
    "a weekly event created: next week's appears at once, weekly too")
H.check(raids[2].ci == 0 and Events.Get(solo.guid .. "/" .. raids[2].id) ~= nil, "an event of its own, not in the calendar yet")
Events.Tidy()
H.eq(#Titled("Raid night"), 2, "and no more until this week's starts")
H.check(Events.Change(raidKey, { ty = 0, ti = "Raid night", tm = raids[1].tm, ml = 0, wk = true }), "changing it")
Events.Tidy()
H.check(#Titled("Raid night") == 2 and Events.Get(raidKey).wk, "makes no other, and it stays weekly")
local farKey = Events.Create({ ty = 0, ti = "Far raid", tm = Events.Now() + 20 * 86400, ml = 0 })
H.eq(#Titled("Far raid"), 1, "an event not weekly is alone")
H.check(Events.Change(farKey, { ty = 0, ti = "Far raid", tm = Events.Now() + 20 * 86400, ml = 0, wk = true })
    and #Titled("Far raid") == 2, "made weekly when changed: next week's at once")

H.section("Roles: the default role, from the class and the specialization")
local roleWorld = H.NewWorld({ seed = 5 })
-- A druid: Feral (the second tree) in the first spec group, Restoration in the second.
local druid = roleWorld:NewClient("Druid Name", { rank = "Guild Master", rankIndex = 0, classID = 11, talents = {
    active = 1, groups = { [1] = { [201] = 5, [202] = 5, [101] = 3 }, [2] = { [301] = 5, [302] = 4 } } } })
local priest = roleWorld:NewClient("Priest Name", { rank = "Member", rankIndex = 3, classID = 5 })
roleWorld:Login(druid)
roleWorld:Login(priest)
roleWorld:RunFor(30)
local Roles, DE = druid.ns.Roles, druid.ns.Events
H.eq(Roles.ActiveTree(), 2, "the specialization: the tree with the most points of the active spec group")
H.eq(Roles.Default(), DE.TANK, "a feral druid tanks by default")
local druidKey = DE.Create({ ty = 0, ti = "Onyxia", tm = DE.Now() + 86400, ml = 0 })
H.eq(DE.Mine(DE.Get(druidKey)).ro, DE.TANK, "and organizes as a tank")
druid.talents.active = 2
H.eq(Roles.Default(), DE.HEALER, "with the other spec group, Restoration: a healer")
Roles.Remember(DE.DAMAGE)
H.eq(Roles.Default(), DE.DAMAGE, "the role chosen last is the default with that specialization")
druid.talents.active = 1
H.eq(Roles.Default(), DE.TANK, "and only with that one")
H.eq(priest.ns.Roles.ActiveTree(), nil, "no point spent: no specialization")
H.eq(priest.ns.Roles.Default(), DE.DAMAGE, "and damage by default")
H.eq(#roleWorld.errors, 0, "no errors working the role out")

H.section("States: one state, in the data and in the calendar")
local States, CS = ns.States, solo.env.Enum.CalendarStatus
local function MergeOf(answerSt, answerAt, statusSt, statusAt)
    return States.Merge({ st = answerSt, at = answerAt }, statusSt and { st = statusSt, at = statusAt } or nil)
end
local mergedSt, mergedStatus = MergeOf(Events.TENTATIVE, 10, Events.CONFIRMED, 20)
H.check(mergedSt == Events.SIGNED and mergedStatus == Events.CONFIRMED, "confirmed after answering tentative: signed up and confirmed")
mergedSt, mergedStatus = MergeOf(Events.TENTATIVE, 30, Events.CONFIRMED, 20)
H.check(mergedSt == Events.TENTATIVE and mergedStatus == Events.NONE, "tentative again after being confirmed: tentative, no status")
mergedSt, mergedStatus = MergeOf(Events.SIGNED, 30, Events.PROVISIONAL, 20)
H.check(mergedSt == Events.SIGNED and mergedStatus == Events.NONE, "signed up after being made tentative: signed up")
H.eq(States.Of(nil), "none", "no sign-up: none")
H.eq(States.Of({ st = Events.SIGNED, status = Events.PROVISIONAL }), "tentative", "made tentative: tentative")
H.eq(States.Of({ st = Events.SIGNED, status = Events.OUT }), "out", "left out: out")
H.eq(States.Of({ st = Events.DECLINED, status = Events.NONE }), "none", "not coming: none")
local roundTrip = true
for _, state in ipairs({ "signed", "tentative", "confirmed", "standby", "out" }) do
    roundTrip = roundTrip and States.FromCalendar(CS[States.CALENDAR_NAMES[state]]) == state
end
H.check(roundTrip, "each state to the calendar's status and back")
H.eq(States.FromCalendar(CS.NotSignedup), nil, "not signed up in the calendar gives no state to take")
H.check(States.CalendarAnswer(CS.Standby) == "signed" and States.CalendarAnswer(CS.Tentative) == "tentative"
    and States.CalendarAnswer(CS.NotSignedup) == "none", "a member's answer in the calendar: a status given counts as signed up")
H.check(States.OrganizerCalendarStatus(nil) == CS.Out
    and States.OrganizerCalendarStatus({ st = Events.SIGNED, status = Events.NONE }) == CS.Confirmed,
    "the organizer's line: no answer is Out, signed up with no status is Confirmed")
H.check(States.CalendarStatusOf({ st = Events.TENTATIVE, status = Events.NONE }) == nil
    and States.CalendarStatusOf({ st = Events.SIGNED, status = Events.NONE }) == CS.Signedup,
    "a member tentative by their own answer gets no status from the organizer")

H.section("Locales")
local function ReadKeys(paths)
    local keys = {}
    for _, file in ipairs(paths) do
        local handle = io.open(H.ADDON .. "/" .. file, "rb")
        local text = handle:read("*a")
        handle:close()
        for k in text:gmatch('L%["(.-)"%]') do
            keys[k] = true
        end
    end
    return keys
end
local codeFiles = {}
for _, file in ipairs(H.FILES) do
    if not file:find("^Locales/") then
        codeFiles[#codeFiles + 1] = file
    end
end
local codeKeys = ReadKeys(codeFiles)
H.check(next(codeKeys) ~= nil, "the code's texts are found")
local function Specifiers(text)
    local list = {}
    for spec in text:gmatch("%%[%d%.]*[sdf]") do
        list[#list + 1] = spec
    end
    return table.concat(list, " ")
end
for _, locale in ipairs({ "deDE", "esES", "esMX", "frFR", "itIT", "koKR", "ptBR", "ruRU", "zhCN", "zhTW" }) do
    local texts = {}
    local env = setmetatable({}, { __index = _G })
    local chunk = assert(loadfile(H.ADDON .. "/Locales/" .. locale .. ".lua"))
    setfenv(chunk, env)
    chunk("GuildRaidsEvents", { RegisterLocale = function(_, fill) fill(texts) end })
    local missing, extra, badSpecs = {}, {}, {}
    for k in pairs(codeKeys) do
        if texts[k] == nil and locale ~= "esMX" then
            missing[#missing + 1] = k
        end
    end
    for k, v in pairs(texts) do
        if not codeKeys[k] then
            extra[#extra + 1] = k
        elseif Specifiers(k) ~= Specifiers(v) then
            badSpecs[#badSpecs + 1] = k
        end
    end
    H.check(#missing == 0, locale .. " has every text" .. (#missing > 0 and (": missing " .. #missing .. ", first: " .. missing[1]) or ""))
    H.check(#extra == 0, locale .. " has no unused text" .. (#extra > 0 and (": " .. table.concat(extra, " | ")) or ""))
    H.check(#badSpecs == 0, locale .. " keeps the format specifiers" .. (#badSpecs > 0 and (": " .. table.concat(badSpecs, " | ")) or ""))
end

H.section("Release files")
local function Read(path)
    local handle = io.open(H.ADDON .. "/" .. path, "rb")
    if not handle then
        return nil
    end
    local text = handle:read("*a")
    handle:close()
    return text
end
local toc = Read("GuildRaidsEvents.toc")
local changelog = Read("CHANGELOG.md")
local tocVersion = toc:match("## Version: ([%d%.]+)")
H.check(changelog ~= nil and changelog:match("## ([%d%.]+)") == tocVersion, "the TOC version is the changelog's newest")
local announced = Read("Core.lua"):match('\nlocal ANNOUNCE_AS = "([%d%.]+)"')
if announced then
    print(("  NOTE: Core.lua tells the guild this is %s: set ANNOUNCE_AS to nil before tagging a release"):format(announced))
end
H.check(toc:find("## Dependencies: LibGuildSync", 1, true) ~= nil, "LibGuildSync is a dependency")
H.check(toc:find("## SavedVariables: GuildRaidsEventsDB", 1, true) ~= nil, "the saved variable is declared")
local pkgmeta = Read(".pkgmeta")
H.check(pkgmeta ~= nil and pkgmeta:find("package%-as: GuildRaidsEvents") ~= nil, ".pkgmeta packages the folder as GuildRaidsEvents")
H.check(pkgmeta ~= nil and pkgmeta:find("\n    %- Tests\n") ~= nil, ".pkgmeta leaves the tests out of the package")
H.check(pkgmeta ~= nil and pkgmeta:find("\n    %- Probe%.lua\n") ~= nil
    and toc:find("#@do-not-package@\nProbe.lua\n#@end-do-not-package@", 1, true) ~= nil,
    "the author's probe stays out of the package, file and TOC line")
H.check(pkgmeta ~= nil and pkgmeta:find("required%-dependencies:\n    %- lib%-guild%-sync\n") ~= nil,
    ".pkgmeta makes LibGuildSync a required relation on CurseForge")
for _, locale in ipairs({ "deDE", "esES", "esMX", "frFR", "itIT", "koKR", "ptBR", "ruRU", "zhCN", "zhTW" }) do
    H.check(toc:find("## Notes-" .. locale .. ": ", 1, true) ~= nil, "the TOC has notes in " .. locale)
end
H.check(toc:find("## Dependencies:", 1, true) and not toc:lower():find("bottar"), "the TOC names no other guild addon")
