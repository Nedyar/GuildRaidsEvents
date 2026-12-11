<p align="center"><img src=".github/logo.png" alt="Guild Raids & Events logo" width="160"></p>

# Guild Raids & Events

An addon for WoW Forever (the `_forever_` client, 1.60.x) to organize your
guild's raids, dungeons and other events from a tab on the guild window,
linked to the game's calendar.

- **A Raids & Events tab** on the guild window, under Blizzard's own tabs
  (Chat, Roster, Guild Info...). It lists the guild's upcoming events, the
  soonest first, and those of the last week. Each row shows when the event
  is, its type and organizer, how many go in each role (signed up or
  confirmed: not those tentative, on standby or out), and your answer.
  **Calendar**, above it on the right (in an event's view too), opens or
  closes the game's calendar; and the calendar's window has a button with
  the tab's icon, beside its close button (its Filters moved left of it),
  that opens the guild window on the tab, or closes it.
- **An event's view**: click a row. Its sign-ups show in three columns, tanks,
  healers and damage, each name in its class colour, with its state
  (in the game calendar's colours: signed up and confirmed in green, standby
  and tentative in orange): confirmed
  first, then signed up, tentative and on standby; each column's count, as
  the rows', counts those signed up or confirmed; a column scrolls when they
  are more than it shows. Point at a name for its
  note. Those left out are listed under the columns.
  Under the columns, only signing up: not signed up, choose your role (at
  first the one your class and specialization stand for, the talent tree
  with the most points of your active spec group, a Feral druid tanking;
  then the one you chose last with that specialization) and write a short
  note if you like, on the left, and answer **Signed up** or **Tentative**,
  on the right; signed up in any way (a moderator too), only **Remove
  sign-up**, in the middle, as the game's calendar lets you: the event then
  leaves your calendar for about an hour (or until you log in again), and
  you sign up again once it is back (a moderator taken out is one no
  more). The organizer, whom the game keeps in their event, has nothing
  there. The buttons say so when they are off.
  Once signed up, a right-click on your own name gives its menu: your
  role, your note (**Edit note**) and, for the organizer and the
  moderators, your status (**Confirmed**, **Standby**, **Tentative** or
  **Out**; out, you stay in the event's list, as in the game). Your role
  you also change by dragging your name to another column.
- **Creating an event**: **New event**, under the list, for those whose
  guild rank may add guild events to the game's calendar. Give it a title,
  a type (raid, dungeon, PvP, meeting, other) and, for a raid or a dungeon,
  its instance, for PvP world PvP or a battleground (typed to search the
  game's Group Finder list, or picked from it); a day, picked in a
  month's calendar up to the last day the game's calendar takes, and a
  time; a description, places per role (or no limit), a minimum level,
  whether it repeats every week and whether it is locked. **Create** puts it in the game's calendar first,
  and the event comes into the addon once the calendar has it. The calendar
  has its own limit of events created; the addon has none: if the calendar
  refuses one, nothing comes into the addon, and Create and New event stay
  off, with the game's message, until one of your events leaves the
  calendar.
- **Confirmations**: the event's organizer and its moderators right-click a
  name for its menu: one of the game's statuses (confirmed, standby, out or
  tentative), the organizer's too, as in the game's calendar, and its role;
  or they drag the name to another column to change its role. Other members
  cannot change their own status, as in the game. They also change the
  event (**Edit**) or delete it (**Delete event**), as far as the game's
  calendar lets them. Nothing confirms by itself: the game's calendar has
  no such thing, so the addon would not agree with it.
- **Deleting an event**, as in the game's calendar: **Delete event**, once
  you confirm it, deletes it from the calendar first, then from the addon,
  for everyone. Its organizer and its moderators may, and so may the guild
  master and those whose rank has the game's officer privileges (on any
  event, as the game's calendar lets them; their rank gives them nothing
  else). There is no getting a deleted event back, and no list of them.
- **Moderators**, as in the game's calendar: the organizer names them from
  a name's menu (**Set moderator**), among those in the event's list, and a
  moderator may name or take back others too, never the organizer. One who
  takes their sign-up back leaves the event's list and is a moderator no
  more, and signing up again does not make them one
  again. They are marked as the game's calendar marks them, and kept in
  step with it both ways. A moderator's client keeps the event in step with
  the calendar as its organizer's does (the organizer's own status too),
  also while the organizer is away.
- **Locked events**: the game's **Lock event**, in the form. Members then
  cannot sign up, answer tentative or remove their sign-up, in the addon as
  in the game's calendar; the organizer still changes their own state and
  gives statuses. A locked event shows "(Locked)" after its title. Next
  week's event of a weekly one takes answers again.
- **The game's calendar, both ways**: each event is also a guild sign-up
  event in the calendar, and the two stay in step wherever a change is
  made, also with the calendar's window open. **Create**, **Save** and
  **Delete event** change the calendar with the same click, the calendar
  first: the addon takes the change only once the calendar has taken it,
  and when the game refuses it, nothing changes and the addon says why
  (**Save** stays off, saying why, while the game would not take it). What
  you change in the calendar's window (title, time, type, description,
  whether it is locked, the statuses of the sign-ups) comes into the addon;
  an event deleted there is deleted from the addon, for everyone, once the
  calendar's data comes again without it (while its organizer's addon is
  away, every other addon stops showing it as soon as its own calendar
  no longer has it); a guild event you create
  there comes into the addon as yours; a sign-up made there counts as made
  in the addon. Your own answer, and the confirmations of the events you
  organize, reach the calendar by themselves. When both sides changed the
  same thing, the calendar's wins.
- **Teams**, in the **Teams** subtab: the guild's teams on the left,
  the one chosen on the right, with its members in three columns by role,
  its starters above and its bench below. Officers make and delete teams
  (**New team**, **Delete team**). Officers, a team's leaders and its
  moderators add members by name (suggested as they type), move them by dragging their name to
  another column or part, and change them from their name's menu
  (right-click); officers and leaders name leaders and moderators. A team
  does raids, dungeons or PvP, one or more (**Settings**), and may have a
  schedule: a table of lines, each with any of a place of those kinds, a
  weekday and an hour (Zul'Gurub on Mondays at 19:00 and again on Tuesdays,
  Thursdays at no set hour, 20:30 on any day); its place is typed to search
  them, as in New event. A line with a place has its places per role, at
  first as many as the place takes (40 for Onyxia's Lair: 4 tanks, 10
  healers, 26 damage; a dungeon: a tank, a healer, three damage). Anyone may be in several
  teams.
- **Events of a team's**: **New event** has a Team list, with the teams
  that do events of its type (any for a meeting or another event). Picking
  one proposes the next line of its schedule for that type (its day, hour
  and place), level 60 (a dungeon's own level), and the place's places and
  its name as the title; the team's places come first in the list of places.
  The team's members sign up with the role they have in the team unless
  they choose another for the event, also when they sign up in the game's
  calendar, with the addon or without it. The event's view says whose
  it is and which of the team have not answered yet. The team's leaders
  (marked as the organizer) and moderators become the event's moderators
  once they sign up, in the game's calendar too (it names a moderator only
  among those in an event's list). Anyone in the guild may sign up, as the
  calendar lets them.
- **Members without the addon**: their sign-ups made in the game's calendar
  show in the event too, marked as such, as damage until the organizer or a
  moderator gives them a role, and count like any other. Any member's addon
  reads the events' lists in the calendar and shares them: the members
  online who have the addon take turns of two minutes to read each event,
  in a fixed order, so the turn always goes to the one who has gone
  longest without it (the others read it now and then, in case it does
  not), and a list goes to the guild only when it changed.
- **Events made without the addon**: a guild event someone creates in the
  game's calendar without the addon shows in everyone's list, as its
  creator's, with only what the calendar keeps (no places, level, place
  or weekly; its view says where it was made). Every
  addon knows it by its creator and its calendar event, so it never shows
  twice; if its creator starts using the addon, theirs takes it in as it
  is, with the sign-ups made meanwhile. Members sign up to it from the
  addon with their role and note; its moderators change it, give statuses
  and name moderators from the addon, in the calendar first, and officers
  may delete it, as the game's calendar lets them.
- **Weekly events**: an event that repeats every week comes with next week's
  at once, and the one after is made each time one starts, so there are
  always two to come. Each goes to the calendar with its **Create in
  calendar** button, in its view and on its row (the game lets an addon
  create a calendar event only inside a click of the player); the button is
  off while the game takes no new event, as its own Create button, or after
  it reported its limit, and an event it refuses stays, waiting.
- **Reminders**: before the events you signed up to (or are tentative for),
  a raid warning on the screen, a line in the chat and a sound. Choose 5,
  15, 30 or 60 minutes before, or none, in Options > AddOns > Guild Raids &
  Events.
- **The notification mark**, as the game shows its own, on the tab and on the
  micro menu's guild button, while an upcoming event waits for your answer
  (until you see it in the list); in the list, on the rows of those new
  when you opened the tab, until you point at them, answer them or open it
  again.

Everything travels between the members who have the addon, by hidden
addon messages, while any of them is online: what you missed reaches you
when you log in.

One more thing the game's calendar does, and the addon with it: guild
events take sign-ups, not invitations, so sign-ups made outside the game
stay in the addon.

## Installing

With the CurseForge app, install Guild Raids & Events: the app also installs
**LibGuildSync**, the shared code of the guild addons. By hand, copy the
`GuildRaidsEvents` and `LibGuildSync` folders into
`World of Warcraft\_forever_\Interface\AddOns\`.

## Commands

| Command | What it does |
|---|---|
| `/gevents` or `/gevents status` | What the addon knows and is doing |
| `/gevents sync` | Ask the guild for missing data now |
| `/gevents options` | Open the addon's options |
| `/gevents language [code\|auto]` | Language of the addon's texts |
| `/gevents debug` | Show the sync log in the chat |
| `/gevents reset` | Forget the data of your current guild |

`/guildevents` works too.

## For addon authors

Other addons use the global table `GuildRaidsEvents` (API.lua). It names no
other addon: an addon that brings in sign-ups made outside the game (from a
website or a chat bot, say) registers as a "bridge", the guild master
chooses in the options which characters may bring them in, and those
characters' clients add them by the name of the guild member who signed up.

| Function | What it does |
|---|---|
| `GuildRaidsEvents.API_VERSION` | `1` |
| `GuildRaidsEvents.RegisterBridge(name)` | Registers a bridge addon: the options then show the page of bridge characters |
| `GuildRaidsEvents.IsBridgeCharacter()` | Whether the current character may bring sign-ups in |
| `GuildRaidsEvents.GetEvents(which)` | `"upcoming"` (the default), `"past"` or `"all"`: a list of events |
| `GuildRaidsEvents.GetEvent(key)` | One event, or nil |
| `GuildRaidsEvents.SetExternalSignUp(key, characterName, status, role, note)` | Brings in a sign-up: status `"signedUp"`, `"tentative"`, `"declined"`, or nil to take it back; role `"tank"`, `"healer"` or `"damage"`. Returns true, or false and why: `"notReady"`, `"notBridge"`, `"noEvent"`, `"locked"` (the event takes no answers), `"notMember"`, `"badStatus"`, `"badRole"`, `"full"` (this character holds as many as its record can) |
| `GuildRaidsEvents.OnChange(callback)` | Calls `callback()` whenever the events change |

An event is `{ key, title, type, start, startUnix, description, organizer,
organizerGUID, slots, minLevel, weekly, locked, calendarID,
changed, signUps, madeInCalendar }`: `type` is `"raid"`, `"dungeon"`, `"pvp"`, `"meeting"`
or `"other"`; `start` is the game's calendar time (the server's) as seconds
as if it were UTC, and `startUnix` the same moment as a Unix time; `slots`
is `{ tank, healer, damage }`, or nil for no limit. A sign-up is `{ name,
guid, class, level, status, role, note, time, manage, external,
calendar }`: `manage` is `"confirmed"`, `"standby"`, `"out"`, `"tentative"`
or nil, `external` says it was brought in from outside the game, and
`calendar` that it was made in the game's calendar by a member without the
addon. The newest answer of a member counts, whether made in the game or
brought in.

## Tests

The tests run outside the game with Lua 5.1, from the addon's folder, with
the `LibGuildSync` folder next to it (its test harness is shared):

```
lua5.1 Tests\run.lua . Tests
```

`Tests/game.lua` simulates the game's calendar as WoW Forever behaves
(build 71037): creating and changing only inside a click, and what a
player does in the calendar's own window (`world:WindowEdit` and the like).
`/gevents probe` is the in-game test that found out how it behaves: it
creates a test event, signs up to it with another character, gives statuses
and deletes it, and says what worked. `Probe.lua` stays in the repository
but not in the released files (`.pkgmeta` and `#@do-not-package@` in the
TOC).

## Releasing

CurseForge packages every tagged commit pushed here.

1. Raise `## Version` in `GuildRaidsEvents.toc` and add that version's entry
   at the top of `CHANGELOG.md`. The tests check that both match. If
   `ANNOUNCE_AS` is set in `Core.lua` (a version tried in game while telling
   the guild it is the last release), set it to nil. The tests print a note
   while it is on.
2. Commit, tag the commit `v<version>` and push the tag:
   `git push origin v<version>`. A tag containing `beta` or `alpha` makes a
   beta or alpha file instead of a release.
3. CurseForge builds the zip as `.pkgmeta` says: the `GuildRaidsEvents`
   folder without the tests and the probe, with `CHANGELOG.md` as the
   file's changelog.

## License

MIT. See [LICENSE](LICENSE).
