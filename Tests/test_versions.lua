local H = ...

-- Members on the last release and members on this version share one guild:
-- both must keep talking. The release is taken from its git tag
-- (H.Release).
local RELEASE = "v0.1.0"

H.section("Versions: against " .. RELEASE)
local old = H.Release(RELEASE)
if not old then
    print("   NOTE: " .. RELEASE .. " could not be extracted with git: skipped")
    return
end
local OLD = { H.ADDONS[1], old }

local function Errors(world, label)
    H.eq(#world.errors, 0, "no errors: " .. label)
    for _, err in ipairs(world.errors) do
        print("   " .. err)
    end
    world.errors = {}
end

for _, case in ipairs({
    { "this version first, then " .. RELEASE, nil, OLD },
    { RELEASE .. " first, then this version", OLD, nil },
}) do
    local label, firstAddons, secondAddons = case[1], case[2], case[3]
    local world = H.NewWorld({ seed = #label, senderFormat = "short", strictWhispers = true })
    world.officerRanks = { [1] = true }
    local first = world:NewClient("First Member", { addons = firstAddons, rank = "Officer", rankIndex = 1 })
    local second = world:NewClient("Second Member", { addons = secondAddons, rank = "Officer", rankIndex = 1 })
    world:Login(first)
    world:RunFor(10)
    world:Login(second)
    world:RunFor(120)
    local current = firstAddons and second or first
    local release = firstAddons and first or second
    -- This version's officer makes a team, and an event of the team's (what
    -- only this version knows, at the end of its record).
    local teamID = current.ns.Teams.Create("Core")
    H.check(teamID ~= nil and current.ns.Teams.SetMember(teamID, release.guid, 1, false)
        and current.ns.Teams.SetRank(teamID, release.guid, current.ns.Teams.LEADER), label .. ": a team made")
    local key = current.ns.Events.Create({ ty = 0, ti = "Molten Core", tm = current.ns.Events.Now() + 3 * 86400, ml = 60,
        tq = teamID })
    H.check(key ~= nil and current.ns.Events.Get(key).tq == teamID, label .. ": an event of the team's")
    world:RunFor(150)
    local seen = release.ns.Events.Get(key)
    H.check(seen ~= nil and seen.ti == "Molten Core", label .. ": the release reads this version's record, the event in it")
    H.check(release.ns.Events.Answer(key, 1, 3), label .. ": the release's member signs up")
    world:RunFor(150)
    local signedUp = false
    for _, signUp in ipairs(current.ns.Events.SignUps(current.ns.Events.Get(key))) do
        signedUp = signedUp or (signUp.guid == release.guid and signUp.st == 1)
    end
    H.check(signedUp, label .. ": this version reads the release's record, the sign-up in it")
    H.check(current.ns.Events.IsModerator(current.ns.Events.Get(key), release.guid),
        label .. ": the team's leader, on the release, moderates its event once signed up")
    Errors(world, label)
end
